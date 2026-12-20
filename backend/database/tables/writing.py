import uuid
from datetime import datetime

from sqlalchemy import (
    Boolean, DateTime, Enum, Float, ForeignKey, Integer, String, Text, UniqueConstraint, func,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from database.base import Base


class WritingTopic(Base):
    """Topics for 'Random topic' (SRDS 3.1.5). Admins manage them later (UC-09)."""
    __tablename__ = "writing_topic"

    topic_id: Mapped[int] = mapped_column(primary_key=True)
    level: Mapped[str] = mapped_column(String(2), index=True)          # A1..C1
    prompt: Mapped[str] = mapped_column(String(300))
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)


class WritingSubmission(Base):
    """One piece of writing + its results (ERD: WRITING_SUBMISSION)."""
    __tablename__ = "writing_submission"

    submission_id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("profiles.user_id", ondelete="CASCADE"), index=True)
    topic_id: Mapped[int | None] = mapped_column(
        ForeignKey("writing_topic.topic_id", ondelete="SET NULL"))
    topic: Mapped[str] = mapped_column(String(300))       # the topic text (own or chosen)
    text: Mapped[str] = mapped_column(Text)               # what the learner wrote
    corrected_text: Mapped[str] = mapped_column(Text)
    word_count: Mapped[int] = mapped_column(Integer)
    score: Mapped[int] = mapped_column(Integer)
    estimated_level: Mapped[str] = mapped_column(String(2))
    level_confidence: Mapped[float] = mapped_column(Float)
    level_source: Mapped[str] = mapped_column(String(30))
    error_count: Mapped[int] = mapped_column(Integer)
    warning_count: Mapped[int] = mapped_column(Integer)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), index=True)

    # Python-side link to its issues: submission.issues → list of WritingIssue
    issues: Mapped[list["WritingIssue"]] = relationship(
        back_populates="submission", cascade="all, delete-orphan", order_by="WritingIssue.offset")


class WritingIssue(Base):
    """One mistake inside a submission (ERD: WRITING_ISSUE)."""
    __tablename__ = "writing_issue"

    issue_id: Mapped[int] = mapped_column(primary_key=True)
    submission_id: Mapped[int] = mapped_column(
        ForeignKey("writing_submission.submission_id", ondelete="CASCADE"), index=True)
    offset: Mapped[int] = mapped_column(Integer)
    length: Mapped[int] = mapped_column(Integer)
    category: Mapped[str] = mapped_column(String(30))
    severity: Mapped[str] = mapped_column(Enum("error", "warning", name="issue_severity"))
    message: Mapped[str] = mapped_column(Text)
    suggestion: Mapped[str | None] = mapped_column(String(200))

    submission: Mapped[WritingSubmission] = relationship(back_populates="issues")


class Weakness(Base):
    """How often a learner makes each type of mistake (ERD: WEAKNESS, SRDS 3.1.9)."""
    __tablename__ = "weakness"
    __table_args__ = (UniqueConstraint("user_id", "skill", "category"),)

    weakness_id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("profiles.user_id", ondelete="CASCADE"), index=True)
    skill: Mapped[str] = mapped_column(String(20))         # "writing" (later: speaking, chat)
    category: Mapped[str] = mapped_column(String(30))      # spelling, grammar...
    frequency: Mapped[int] = mapped_column(Integer, default=0)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now())


