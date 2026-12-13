# Import every model so Alembic (and tests) can see all tables.
from app.models.profile import Profile  # noqa: F401
from app.models.level_profile import LevelProfile  # noqa: F401
from app.models.learning import Lesson, LessonProgress, Level  # noqa: F401
from app.models.writing import (  # noqa: F401
    Weakness, WritingIssue, WritingSubmission, WritingTopic,
)
from app.models.assessment import AttemptAnswer, Question, Quiz, QuizAttempt  # noqa: F401