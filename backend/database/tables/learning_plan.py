import uuid
from datetime import datetime

from sqlalchemy import JSON, Boolean, DateTime, Enum, Float, ForeignKey, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from database.base import Base


class LearningPlan(Base):
    """A learner's weekly plan (SRDS 3.1.9, UC-08). A new one is made when the old one is 7+ days old."""
    __tablename__ = "learning_plan"

    plan_id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("profiles.user_id", ondelete="CASCADE"), index=True)
    is_starter: Mapped[bool] = mapped_column(Boolean, default=False)   # UC-08 A1: no mistakes yet
    focus: Mapped[list] = mapped_column(JSON)       # top weaknesses the plan targets
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)

    tasks: Mapped[list["PlanTask"]] = relationship(
        back_populates="plan", cascade="all, delete-orphan", order_by="PlanTask.position")


class PlanTask(Base):
    """One task in a plan, aimed at one weakness (or a general task)."""
    __tablename__ = "plan_task"

    task_id: Mapped[int] = mapped_column(primary_key=True)
    plan_id: Mapped[int] = mapped_column(
        ForeignKey("learning_plan.plan_id", ondelete="CASCADE"), index=True)
    position: Mapped[int] = mapped_column(Integer)
    task_type: Mapped[str] = mapped_column(
        Enum("lesson", "writing", "quiz", "review", name="plan_task_type"))
    skill: Mapped[str] = mapped_column(String(20))              # vocabulary / writing / speaking
    category: Mapped[str | None] = mapped_column(String(30))    # the weakness it targets
    title: Mapped[str] = mapped_column(String(150))
    description: Mapped[str] = mapped_column(Text)
    lesson_id: Mapped[int | None] = mapped_column(ForeignKey("lesson.lesson_id", ondelete="SET NULL"))
    target_count: Mapped[int] = mapped_column(Integer, default=1)
    done_count: Mapped[int] = mapped_column(Integer, default=0)
    priority: Mapped[float] = mapped_column(Float, default=0.0)  # weakness score it came from
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    plan: Mapped[LearningPlan] = relationship(back_populates="tasks")
