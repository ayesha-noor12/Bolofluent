from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field


class StartQuizRequest(BaseModel):
    quiz_type: Literal["level_end", "checkpoint"]


class QuestionOut(BaseModel):
    """What the app sees. NOTE: no answer field — SRDS 3.1.3."""
    question_id: int
    prompt: str
    options: list[str]


class AttemptStartOut(BaseModel):
    attempt_id: int
    quiz_type: str
    cefr_band: str
    level_number: int
    deadline: datetime
    heartbeat_interval_sec: int
    questions: list[QuestionOut]


class AttemptStatusOut(BaseModel):
    attempt_id: int
    status: str
    seconds_left: int


class TerminateRequest(BaseModel):
    reason: Literal["app_left", "inactive_timeout", "user_quit"] = "app_left"


class AnswerIn(BaseModel):
    question_id: int
    chosen_index: int = Field(ge=0)


class SubmitRequest(BaseModel):
    answers: list[AnswerIn]


class QuizResultOut(BaseModel):
    attempt_id: int
    status: Literal["passed", "failed"]
    score: int
    pass_mark: int
    correct_count: int
    total: int
    weak_topics: list[str]
    promoted: bool
    new_level_number: int | None
    new_cefr_band: str | None
    checkpoint_unlocked: bool
    course_completed: bool