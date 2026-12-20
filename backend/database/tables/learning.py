import uuid
from datetime import datetime

from sqlalchemy import JSON, DateTime, Enum, ForeignKey, Integer, String, UniqueConstraint, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from database.base import Base


class Level(Base):
    """One numbered level inside a CEFR band (ERD: LEVEL). e.g. B2 · position 3."""
    __tablename__ = "level"
    __table_args__ = (UniqueConstraint("skill", "cefr_code", "position"),)

    level_id: Mapped[int] = mapped_column(primary_key=True)
    skill: Mapped[str] = mapped_column(String(20), default="vocabulary")
    cefr_code: Mapped[str] = mapped_column(String(2))           # difficulty band: A1..C1
    position: Mapped[int] = mapped_column(Integer)              # 1..5 inside the band
    title: Mapped[str] = mapped_column(String(100), default="")
    pass_mark: Mapped[int] = mapped_column(Integer, default=70)  # SRDS 3.1.3: 70%

    lessons: Mapped[list["Lesson"]] = relationship(
        back_populates="level", order_by="Lesson.position")


class Lesson(Base):
    """A vocabulary or grammar lesson inside a level (ERD: LESSON)."""
    __tablename__ = "lesson"

    lesson_id: Mapped[int] = mapped_column(primary_key=True)
    level_id: Mapped[int] = mapped_column(ForeignKey("level.level_id", ondelete="CASCADE"), index=True)
    title: Mapped[str] = mapped_column(String(150))
    lesson_type: Mapped[str] = mapped_column(Enum("vocabulary", "grammar", name="lesson_type"))
    position: Mapped[int] = mapped_column(Integer)              # order inside the level
    content: Mapped[dict] = mapped_column(JSON)                 # words or grammar point

    level: Mapped[Level] = relationship(back_populates="lessons")


class LessonProgress(Base):
    """A learner finished a lesson (ERD: LESSON_PROGRESS)."""
    __tablename__ = "lesson_progress"
    __table_args__ = (UniqueConstraint("user_id", "lesson_id"),)

    progress_id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("profiles.user_id", ondelete="CASCADE"), index=True)
    lesson_id: Mapped[int] = mapped_column(ForeignKey("lesson.lesson_id", ondelete="CASCADE"))
    completed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())