# Import every model so Alembic (and tests) can see all tables.
from database.tables.profile import Profile  # noqa: F401
from database.tables.level_profile import LevelProfile  # noqa: F401
from database.tables.learning import Lesson, LessonProgress, Level  # noqa: F401
from database.tables.writing import (  # noqa: F401
    Weakness, WritingIssue, WritingSubmission, WritingTopic,
)
from database.tables.assessment import AttemptAnswer, Question, Quiz, QuizAttempt  # noqa: F401
from database.tables.learning_plan import LearningPlan, PlanTask  # noqa: F401