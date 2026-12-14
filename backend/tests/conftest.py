import uuid

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

import app.models  # noqa: F401  (registers all tables)
from app.ai.engine import AIEvaluationEngine, LevelEstimate, TextIssue
from app.ai.provider import get_ai_engine
from app.core.deps import get_current_user
from app.db.base import Base
from app.db.session import get_db
from app.main import app
from app.models.profile import Profile
from app.models.writing import WritingTopic

LEARNER_ID = uuid.UUID("00000000-0000-0000-0000-000000000001")
OTHER_LEARNER_ID = uuid.UUID("00000000-0000-0000-0000-000000000002")
LONG_TEXT = "i has went to school yesterday and " + "it was a good day for me. " * 6


class FakeEngine(AIEvaluationEngine):
    async def check_grammar(self, text):
        return [
            TextIssue(0, 1, "Capital I", "I_LOWERCASE", "CASING", ["I"]),
            TextIssue(2, 8, "Wrong verb", "HAVE_PART_AGREEMENT", "GRAMMAR", ["went"]),
        ]

    async def estimate_level(self, text):
        return LevelEstimate(level="A2", confidence=0.9, source="fake")


@pytest.fixture
def test_db():
    """A brand-new in-memory database for each test."""
    engine = create_engine(
        "sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine)
    TestingSession = sessionmaker(bind=engine, expire_on_commit=False)
    with TestingSession() as db:
        db.add_all([
            Profile(user_id=LEARNER_ID, full_name="Test Learner"),
            Profile(user_id=OTHER_LEARNER_ID, full_name="Other Learner"),
            WritingTopic(level="A2", prompt="Describe your best friend."),
            WritingTopic(level="B1", prompt="City or village?"),
        ])
        db.commit()
    return TestingSession


def login_as(TestingSession, user_id):
    """Make the API think this user is logged in."""
    def fake_current_user():
        with TestingSession() as db:
            return db.get(Profile, user_id)
    app.dependency_overrides[get_current_user] = fake_current_user


@pytest.fixture
def client(test_db):
    def override_get_db():
        db = test_db()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override_get_db
    app.dependency_overrides[get_ai_engine] = lambda: FakeEngine()
    login_as(test_db, LEARNER_ID)
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()