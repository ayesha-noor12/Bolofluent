import pytest

from database.tables.learning import Lesson, Level
from database.tables.level_profile import LevelProfile
from tests.conftest import LEARNER_ID, OTHER_LEARNER_ID, login_as


@pytest.fixture
def levels(test_db):
    """A1 · 1 (2 lessons), A1 · 2 (1 lesson), B2 · 1 (1 lesson)."""
    with test_db() as db:
        a1_1 = Level(cefr_code="A1", position=1, title="Family")
        a1_2 = Level(cefr_code="A1", position=2, title="Food")
        b2_1 = Level(cefr_code="B2", position=1, title="Work")
        a1_1.lessons = [
            Lesson(title="Family words", lesson_type="vocabulary", position=1, content={"words": []}),
            Lesson(title="To be", lesson_type="grammar", position=2,
                   content={"explanation": "am/is/are", "examples": []}),
        ]
        a1_2.lessons = [Lesson(title="Food", lesson_type="vocabulary", position=1, content={"words": []})]
        b2_1.lessons = [Lesson(title="Workplace", lesson_type="vocabulary", position=1, content={"words": []})]
        db.add_all([a1_1, a1_2, b2_1])
        db.commit()
        return {
            "a1_l1": a1_1.lessons[0].lesson_id, "a1_l2": a1_1.lessons[1].lesson_id,
            "a1_level2": a1_2.lessons[0].lesson_id, "b2": b2_1.lessons[0].lesson_id,
        }


def place_learner_at(test_db, band):
    """Pretend placement gave this learner a vocabulary band."""
    with test_db() as db:
        db.add(LevelProfile(user_id=LEARNER_ID, vocab_level=band))
        db.commit()


def test_new_learner_starts_at_level_1_of_a1(client, levels):
    body = client.get("/lessons").json()
    assert (body["level_number"], body["cefr_band"], body["band_position"]) == (1, "A1", 1)
    assert [lesson["title"] for lesson in body["lessons"]] == ["Family words", "To be"]
    assert body["quiz_unlocked"] is False


def test_b2_learner_also_starts_at_level_1_but_with_b2_content(client, levels, test_db):
    place_learner_at(test_db, "B2")
    body = client.get("/lessons").json()
    assert (body["level_number"], body["cefr_band"]) == (1, "B2")
    assert body["lessons"][0]["title"] == "Workplace"


def test_quiz_unlocks_only_after_all_lessons(client, levels):
    first = client.post(f"/lessons/{levels['a1_l1']}/complete").json()
    assert (first["completed_count"], first["quiz_unlocked"]) == (1, False)
    second = client.post(f"/lessons/{levels['a1_l2']}/complete").json()
    assert (second["completed_count"], second["quiz_unlocked"]) == (2, True)


def test_completing_twice_counts_once(client, levels):
    client.post(f"/lessons/{levels['a1_l1']}/complete")
    again = client.post(f"/lessons/{levels['a1_l1']}/complete").json()
    assert again["completed_count"] == 1


def test_open_lesson_shows_content(client, levels):
    assert client.get(f"/lessons/{levels['a1_l2']}").json()["content"]["explanation"] == "am/is/are"


def test_next_level_lesson_is_locked(client, levels):
    assert client.get(f"/lessons/{levels['a1_level2']}").status_code == 403


def test_b2_learner_can_review_earlier_a1_lessons(client, levels, test_db):
    place_learner_at(test_db, "B2")
    assert client.get(f"/lessons/{levels['a1_l1']}").status_code == 200


def test_path_shows_current_and_locked_levels(client, levels):
    body = client.get("/lessons/path").json()
    assert body["cefr_band"] == "A1"
    assert [(lvl["level_number"], lvl["status"]) for lvl in body["levels"]] == [(1, "current"), (2, "locked")]


def test_unknown_lesson_gives_404(client, levels):
    assert client.post("/lessons/999/complete").status_code == 404


def test_progress_is_per_learner(client, levels, test_db):
    client.post(f"/lessons/{levels['a1_l1']}/complete")
    login_as(test_db, OTHER_LEARNER_ID)
    assert client.get("/lessons").json()["completed_count"] == 0