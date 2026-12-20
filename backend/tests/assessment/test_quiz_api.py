from datetime import timedelta

import pytest

from database.tables.assessment import Question, QuizAttempt
from database.tables.learning import Lesson, Level
from api.modules.assessment.service import utcnow
from tests.conftest import OTHER_LEARNER_ID, login_as


@pytest.fixture
def world(test_db):
    """Band A1 with 2 levels (1 lesson each, 3 questions each) + A2 level 1. Answer is always option 0."""
    with test_db() as db:
        a1_1 = Level(cefr_code="A1", position=1, title="Family")
        a1_2 = Level(cefr_code="A1", position=2, title="Food")
        a2_1 = Level(cefr_code="A2", position=1, title="Travel")
        for level, topic in ((a1_1, "Family"), (a1_2, "Food"), (a2_1, "Travel")):
            level.lessons = [Lesson(title=topic, lesson_type="vocabulary", position=1, content={"words": []})]
        db.add_all([a1_1, a1_2, a2_1])
        db.flush()
        for level in (a1_1, a1_2):
            for n in range(3):
                db.add(Question(level_id=level.level_id, lesson_id=level.lessons[0].lesson_id,
                                topic=level.title, prompt=f"{level.title} question {n}",
                                options=["right", "wrong", "wrong", "wrong"], answer_index=0))
        db.commit()
        return {"lesson_1": a1_1.lessons[0].lesson_id, "lesson_2": a1_2.lessons[0].lesson_id}


def start(client, quiz_type="level_end"):
    return client.post("/quiz-attempts", json={"quiz_type": quiz_type})


def answer_all(client, started, correct=True):
    answers = [{"question_id": q["question_id"], "chosen_index": 0 if correct else 1}
               for q in started["questions"]]
    return client.post(f"/attempts/{started['attempt_id']}/submit", json={"answers": answers})


def test_quiz_locked_until_all_lessons_done(client, world):
    assert start(client).status_code == 403


def test_start_sends_questions_without_answers(client, world):
    client.post(f"/lessons/{world['lesson_1']}/complete")
    response = start(client)
    assert response.status_code == 201
    question = response.json()["questions"][0]
    assert set(question) == {"question_id", "prompt", "options"}      # no answer key!


def test_passing_moves_to_next_level(client, world):
    client.post(f"/lessons/{world['lesson_1']}/complete")
    result = answer_all(client, start(client).json()).json()
    assert (result["status"], result["score"], result["new_level_number"]) == ("passed", 100, 2)
    current = client.get("/lessons").json()
    assert (current["level_number"], current["band_position"]) == (2, 2)


def test_failing_shows_weak_topics_and_keeps_level(client, world):
    client.post(f"/lessons/{world['lesson_1']}/complete")
    result = answer_all(client, start(client).json(), correct=False).json()
    assert (result["status"], result["weak_topics"], result["promoted"]) == ("failed", ["Family"], False)
    assert client.get("/lessons").json()["level_number"] == 1


def test_only_one_quiz_at_a_time(client, world):
    client.post(f"/lessons/{world['lesson_1']}/complete")
    start(client)
    assert start(client).status_code == 409


def test_no_heartbeat_for_45_seconds_terminates(client, world, test_db):
    client.post(f"/lessons/{world['lesson_1']}/complete")
    attempt_id = start(client).json()["attempt_id"]
    assert client.post(f"/attempts/{attempt_id}/heartbeat").json()["status"] == "in_progress"
    with test_db() as db:                                  # pretend the app went silent 60 s ago
        db.get(QuizAttempt, attempt_id).last_heartbeat = utcnow() - timedelta(seconds=60)
        db.commit()
    assert client.post(f"/attempts/{attempt_id}/heartbeat").status_code == 409


def test_time_up_expires_the_attempt(client, world, test_db):
    client.post(f"/lessons/{world['lesson_1']}/complete")
    started = start(client).json()
    with test_db() as db:
        db.get(QuizAttempt, started["attempt_id"]).deadline = utcnow() - timedelta(seconds=1)
        db.commit()
    assert answer_all(client, started).status_code == 409


def test_leaving_the_app_terminates_and_blocks_submit(client, world):
    client.post(f"/lessons/{world['lesson_1']}/complete")
    started = start(client).json()
    ended = client.post(f"/attempts/{started['attempt_id']}/terminate", json={"reason": "app_left"})
    assert ended.json()["status"] == "terminated"
    assert answer_all(client, started).status_code == 409


def test_checkpoint_after_last_level_moves_to_next_band(client, world):
    assert start(client, "checkpoint").status_code == 403                    # not yet
    client.post(f"/lessons/{world['lesson_1']}/complete")
    answer_all(client, start(client).json())                                 # pass level 1
    client.post(f"/lessons/{world['lesson_2']}/complete")
    last = answer_all(client, start(client).json()).json()                   # pass level 2 (last)
    assert last["checkpoint_unlocked"] is True
    result = answer_all(client, start(client, "checkpoint").json()).json()   # pass checkpoint
    assert (result["new_cefr_band"], result["new_level_number"]) == ("A2", 3)


def test_other_learner_cannot_use_my_attempt(client, world, test_db):
    client.post(f"/lessons/{world['lesson_1']}/complete")
    started = start(client).json()
    login_as(test_db, OTHER_LEARNER_ID)
    assert answer_all(client, started).status_code == 404