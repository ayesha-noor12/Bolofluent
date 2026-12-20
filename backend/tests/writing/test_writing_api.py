from sqlalchemy import select

from database.tables.writing import Weakness
from tests.conftest import LONG_TEXT, OTHER_LEARNER_ID, login_as


def submit(client, **extra):
    return client.post("/writing/submissions", json={"text": LONG_TEXT, **extra})


def test_random_topic_uses_default_level(client):
    response = client.get("/writing/topics/random")
    assert response.status_code == 200
    assert response.json()["level"] == "A2"          # default_writing_level


def test_random_topic_for_requested_level(client):
    assert client.get("/writing/topics/random?level=B1").json()["prompt"] == "City or village?"


def test_random_topic_missing_level_gives_404(client):
    assert client.get("/writing/topics/random?level=C1").status_code == 404


def test_submission_is_checked_and_saved(client):
    response = submit(client, topic_id=1)
    assert response.status_code == 201
    body = response.json()
    assert body["topic"] == "Describe your best friend."
    assert body["error_count"] == 2
    assert body["corrected_text"].startswith("I went to school")


def test_submission_with_own_topic(client):
    response = submit(client, topic_text="My dream job")
    assert response.status_code == 201
    assert response.json()["topic"] == "My dream job"


def test_submission_needs_a_topic(client):
    assert submit(client).status_code == 422


def test_unknown_topic_gives_404(client):
    assert submit(client, topic_id=999).status_code == 404


def test_history_and_detail(client):
    created = submit(client, topic_id=1).json()
    history = client.get("/writing/submissions").json()
    assert history["total"] == 1
    detail = client.get(f"/writing/submissions/{created['submission_id']}").json()
    assert len(detail["issues"]) == 2


def test_errors_update_weakness_profile(client, test_db):
    submit(client, topic_id=1)
    submit(client, topic_id=1)
    with test_db() as db:
        grammar = db.scalars(select(Weakness).where(Weakness.category == "grammar")).one()
    assert grammar.frequency == 2           # one grammar error × two submissions


def test_learner_cannot_see_another_learners_submission(client, test_db):
    created = submit(client, topic_id=1).json()
    login_as(test_db, OTHER_LEARNER_ID)
    assert client.get(f"/writing/submissions/{created['submission_id']}").status_code == 404
    assert client.get("/writing/submissions").json()["total"] == 0