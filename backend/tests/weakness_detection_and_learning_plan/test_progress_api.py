from datetime import UTC, datetime, timedelta

from sqlalchemy import select

from app.models.learning import Lesson, LessonProgress, Level
from app.modules.weakness_detection_and_learning_plan.models import LearningPlan
from app.modules.weakness_detection_and_learning_plan import analytics
from tests.conftest import LEARNER_ID, LONG_TEXT, OTHER_LEARNER_ID, login_as


def write(client, times=1):
    for _ in range(times):
        assert client.post("/writing/submissions",
                           json={"text": LONG_TEXT, "topic_id": 1}).status_code == 201


def add_lessons(test_db):
    with test_db() as db:
        level = Level(skill="vocabulary", cefr_code="A1", position=1, title="A1 · 1")
        db.add(level)
        db.flush()
        db.add_all([
            Lesson(level_id=level.level_id, title="Greetings", lesson_type="vocabulary",
                   position=1, content={}),
            Lesson(level_id=level.level_id, title="Present simple", lesson_type="grammar",
                   position=2, content={}),
        ])
        db.commit()


# ---------- Weakness detection ----------

def test_no_activity_means_no_weaknesses(client):
    body = client.get("/progress/weaknesses").json()
    assert body["weaknesses"] == []
    assert body["window_days"] == 30


def test_writing_errors_become_weaknesses(client):
    write(client, 2)
    weaknesses = client.get("/progress/weaknesses").json()["weaknesses"]
    categories = {w["category"] for w in weaknesses}
    assert categories == {"capitalisation", "grammar"}
    grammar = next(w for w in weaknesses if w["category"] == "grammar")
    assert grammar["skill"] == "writing"
    assert grammar["recent_mistakes"] == 2
    assert grammar["total_mistakes"] == 2
    assert grammar["examples"][0].endswith("→ went")
    assert grammar["tip"]


def test_old_mistakes_count_less():
    now = datetime.now(UTC)
    assert analytics._weight(now, now) == 1
    assert round(analytics._weight(now - timedelta(days=14), now), 2) == 0.5


def test_weaknesses_are_private(client, test_db):
    write(client)
    login_as(test_db, OTHER_LEARNER_ID)
    assert client.get("/progress/weaknesses").json()["weaknesses"] == []


# ---------- Skill profile ----------

def test_skill_profile_shape(client):
    write(client, 2)
    profile = client.get("/progress/skill-profile").json()
    skills = {s["skill"]: s for s in profile["skills"]}
    assert set(skills) == {"vocabulary", "writing", "speaking"}
    assert skills["writing"]["activity_count"] == 2
    assert len(skills["writing"]["recent_scores"]) == 2
    assert skills["writing"]["latest_estimated_level"] == "A2"
    assert "grammar" in skills["writing"]["weak_areas"]
    assert profile["strongest_skill"] == "writing"
    assert len(profile["top_weaknesses"]) == 2


# ---------- Learning plan ----------

def test_new_learner_gets_starter_plan(client, test_db):
    add_lessons(test_db)
    plan = client.get("/plans/current").json()
    assert plan["is_starter"] is True
    assert plan["focus"] == []
    types = [t["task_type"] for t in plan["tasks"]]
    assert types == ["lesson", "lesson", "writing", "quiz"]
    assert plan["tasks"][0]["route"] == f"/lessons/{plan['tasks'][0]['lesson_id']}"


def test_plan_targets_top_weaknesses(client, test_db):
    add_lessons(test_db)
    write(client, 2)
    plan = client.post("/plans/regenerate").json()
    assert plan["is_starter"] is False
    assert {f["category"] for f in plan["focus"]} == {"capitalisation", "grammar"}
    grammar_lesson = [t for t in plan["tasks"] if t["category"] == "grammar" and t["task_type"] == "lesson"]
    assert grammar_lesson and grammar_lesson[0]["title"] == "Lesson: Present simple"
    assert len(plan["tasks"]) <= 6


def test_same_plan_is_returned_within_a_week(client):
    first = client.get("/plans/current").json()
    assert client.get("/plans/current").json()["plan_id"] == first["plan_id"]


def test_old_plan_is_replaced(client, test_db):
    first = client.get("/plans/current").json()
    with test_db() as db:
        plan = db.get(LearningPlan, first["plan_id"])
        plan.created_at = datetime.now(UTC) - timedelta(days=8)
        plan.expires_at = datetime.now(UTC) - timedelta(days=1)
        db.commit()
    second = client.get("/plans/current").json()
    assert second["plan_id"] != first["plan_id"]


def test_progress_tracks_real_activity(client, test_db):
    add_lessons(test_db)
    plan = client.get("/plans/current").json()
    writing_task = next(t for t in plan["tasks"] if t["task_type"] == "writing")
    lesson_task = plan["tasks"][0]

    write(client)
    with test_db() as db:
        db.add(LessonProgress(user_id=LEARNER_ID, lesson_id=lesson_task["lesson_id"]))
        db.commit()

    tasks = {t["task_id"]: t for t in client.get("/plans/current").json()["tasks"]}
    assert tasks[writing_task["task_id"]]["is_done"] is True
    assert tasks[lesson_task["task_id"]]["is_done"] is True


def test_only_review_tasks_are_ticked_by_hand(client):
    plan = client.get("/plans/current").json()
    writing_task = next(t for t in plan["tasks"] if t["task_type"] == "writing")
    response = client.post(f"/plans/tasks/{writing_task['task_id']}/complete")
    assert response.status_code == 409


def test_cannot_tick_someone_elses_task(client, test_db):
    plan = client.get("/plans/current").json()
    login_as(test_db, OTHER_LEARNER_ID)
    response = client.post(f"/plans/tasks/{plan['tasks'][0]['task_id']}/complete")
    assert response.status_code == 404


# ---------- Plan quality ----------

def test_writing_weaknesses_share_one_writing_task_and_a_drill(client, test_db):
    add_lessons(test_db)
    write(client, 2)
    tasks = client.post("/plans/regenerate").json()["tasks"]
    writing = [t for t in tasks if t["task_type"] == "writing"]
    assert len(writing) == 1                              # not one per weakness
    drill = next(t for t in tasks if t["title"] == "Fix your own mistakes")
    assert "→ went" in drill["description"]               # built from the learner's own mistakes
    assert "capital letter" in drill["description"]
    lessons = [t for t in tasks if t["task_type"] == "lesson" and t["category"]]
    assert all(t["title"] == "Lesson: Present simple" for t in lessons)   # only a relevant lesson


def test_low_scores_get_a_foundation_plan(client, test_db):
    from app.models.writing import WritingSubmission
    write(client, 2)
    with test_db() as db:
        for submission in db.scalars(select(WritingSubmission)):
            submission.score = 0
        db.commit()
    tasks = client.post("/plans/regenerate").json()["tasks"]
    writing = next(t for t in tasks if t["task_type"] == "writing")
    assert writing["title"].startswith("Write 3 short texts")
    assert writing["target_count"] == 3
