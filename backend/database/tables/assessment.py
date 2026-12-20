import uuid
from datetime import datetime

from sqlalchemy import JSON, Boolean, DateTime, Enum, ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column

from database.base import Base


class Quiz(Base):
    """A quiz definition (ERD: QUIZ). Created automatically the first time it is needed."""
    __tablename__ = "quiz"

    quiz_id: Mapped[int] = mapped_column(primary_key=True)
    quiz_type: Mapped[str] = mapped_column(
        Enum("level_end", "checkpoint", "placement", name="quiz_type"))
    level_id: Mapped[int | None] = mapped_column(ForeignKey("level.level_id", ondelete="CASCADE"))
    cefr_code: Mapped[str | None] = mapped_column(String(2))     # band (for checkpoint tests)
    duration_sec: Mapped[int] = mapped_column(Integer)
    question_count: Mapped[int] = mapped_column(Integer)
    pass_mark: Mapped[int] = mapped_column(Integer)


class Question(Base):
    """A multiple-choice question (ERD: QUESTION). The answer never leaves the server."""
    __tablename__ = "question"

    question_id: Mapped[int] = mapped_column(primary_key=True)
    level_id: Mapped[int] = mapped_column(ForeignKey("level.level_id", ondelete="CASCADE"), index=True)
    lesson_id: Mapped[int | None] = mapped_column(ForeignKey("lesson.lesson_id", ondelete="SET NULL"))
    topic: Mapped[str] = mapped_column(String(30), default="")   # shown as a "weak topic"
    prompt: Mapped[str] = mapped_column(String(300))
    options: Mapped[list] = mapped_column(JSON)                  # ["is", "am", "are", "be"]
    answer_index: Mapped[int] = mapped_column(Integer)           # ERD: answer_key (0 = first option)


class QuizAttempt(Base):
    """One try at a quiz (ERD: QUIZ_ATTEMPT). States follow SRDS Fig 5.13."""
    __tablename__ = "quiz_attempt"

    attempt_id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("profiles.user_id", ondelete="CASCADE"), index=True)
    quiz_id: Mapped[int] = mapped_column(ForeignKey("quiz.quiz_id", ondelete="CASCADE"))
    status: Mapped[str] = mapped_column(Enum(
        "in_progress", "terminated", "expired", "passed", "failed", name="attempt_status"))
    end_reason: Mapped[str | None] = mapped_column(String(30))   # app_left, timeout, time_up…
    question_ids: Mapped[list] = mapped_column(JSON)             # which questions THIS attempt got
    score: Mapped[int | None] = mapped_column(Integer)
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    deadline: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    last_heartbeat: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    finished_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class AttemptAnswer(Base):
    """What the learner chose for one question (ERD: ATTEMPT_ANSWER)."""
    __tablename__ = "attempt_answer"

    answer_id: Mapped[int] = mapped_column(primary_key=True)
    attempt_id: Mapped[int] = mapped_column(
        ForeignKey("quiz_attempt.attempt_id", ondelete="CASCADE"), index=True)
    question_id: Mapped[int] = mapped_column(ForeignKey("question.question_id", ondelete="CASCADE"))
    chosen_index: Mapped[int | None] = mapped_column(Integer)    # None = not answered
    is_correct: Mapped[bool] = mapped_column(Boolean)