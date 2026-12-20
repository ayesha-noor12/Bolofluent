import uuid

from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy import Boolean, ForeignKey, Integer, String
from database.base import Base


class LevelProfile(Base):
    """A learner's levels (ERD: LEVEL_PROFILE). One row per learner."""
    __tablename__ = "level_profile"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("profiles.user_id", ondelete="CASCADE"), primary_key=True)

    # Separate CEFR levels per skill (SRDS 3.1.2) — set by placement
    vocab_level: Mapped[str | None] = mapped_column(String(2))
    writing_level: Mapped[str | None] = mapped_column(String(2))
    speaking_level: Mapped[str | None] = mapped_column(String(2))

    # Learning path position: which numbered level I'm on, and my personal level counter
    current_level_id: Mapped[int | None] = mapped_column(
        ForeignKey("level.level_id", ondelete="SET NULL"))
    level_number: Mapped[int] = mapped_column(Integer, default=1)    # "Level 1, 2, 3…" shown to me
    course_completed: Mapped[bool] = mapped_column(Boolean, default=False)   # passed the C1 checkpoint
    xp: Mapped[int] = mapped_column(Integer, default=0)