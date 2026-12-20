from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, computed_field

Trend = Literal["improving", "stable", "worsening", "new"]


class WeaknessOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    skill: str
    category: str
    score: float                          # 0–100, higher = weaker
    severity: Literal["low", "medium", "high"]
    trend: Trend
    recent_mistakes: int
    total_mistakes: int
    tip: str
    examples: list[str]


class WeaknessReport(BaseModel):
    weaknesses: list[WeaknessOut]
    window_days: int


class SkillOut(BaseModel):
    skill: str
    level: str | None
    average_score: float | None
    recent_scores: list[int]              # oldest → newest
    trend: Trend
    activity_count: int
    last_activity: datetime | None
    weak_areas: list[str]
    lessons_completed: int | None = None
    latest_estimated_level: str | None = None


class SkillProfileOut(BaseModel):
    skills: list[SkillOut]
    strongest_skill: str | None
    weakest_skill: str | None
    top_weaknesses: list[WeaknessOut]
    xp: int
    generated_at: datetime


class PlanTaskOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    task_id: int
    position: int
    task_type: Literal["lesson", "writing", "quiz", "review"]
    skill: str
    category: str | None
    title: str
    description: str
    lesson_id: int | None
    target_count: int
    done_count: int
    completed_at: datetime | None

    @computed_field
    @property
    def is_done(self) -> bool:
        return self.done_count >= self.target_count

    @computed_field
    @property
    def route(self) -> str:
        """Where the app should go when the learner opens the task (UC-08 step 5)."""
        if self.lesson_id is not None:
            return f"/lessons/{self.lesson_id}"
        return {"writing": "/writing", "quiz": "/lessons"}.get(self.task_type, "/lessons")


class FocusOut(BaseModel):
    skill: str
    category: str
    score: float
    severity: str


class PlanOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    plan_id: int
    is_starter: bool
    focus: list[FocusOut]
    created_at: datetime
    expires_at: datetime
    tasks: list[PlanTaskOut]

    @computed_field
    @property
    def progress_percent(self) -> int:
        if not self.tasks:
            return 0
        return round(100 * sum(t.is_done for t in self.tasks) / len(self.tasks))
