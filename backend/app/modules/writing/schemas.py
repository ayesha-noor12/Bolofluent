from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

LevelCode = Literal["A1", "A2", "B1", "B2", "C1"]


class TextCheckRequest(BaseModel):
    text: str = Field(min_length=1, max_length=3000)

    @field_validator("text")
    @classmethod
    def must_not_be_blank(cls, value: str) -> str:
        # Reject text that is only spaces, tabs or new lines
        if not value.strip():
            raise ValueError("Text cannot be empty.")
        # Return the ORIGINAL text (not stripped), so offsets match what the learner typed
        return value


class IssueOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    offset: int
    length: int
    category: str                               # spelling, grammar, punctuation...
    severity: Literal["error", "warning"]       # SRDS Table 5.3
    message: str
    suggestion: str | None                      # first suggested fix, if any


class TextCheckResponse(BaseModel):
    word_count: int
    score: int                       # 0–100
    estimated_level: str             # A1..C1 (SRDS 3.1.5)
    level_confidence: float          # 0.0–1.0
    level_source: str                # which model gave the level
    corrected_text: str              # learner's text with all fixes applied
    error_count: int
    warning_count: int
    issues: list[IssueOut]

class TopicOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    topic_id: int
    level: str
    prompt: str


class SubmissionCreate(TextCheckRequest):
    """Text + EITHER a chosen topic_id OR the learner's own topic_text (UC-04 step 1)."""
    topic_id: int | None = None
    topic_text: str | None = Field(default=None, max_length=300)

    @model_validator(mode="after")
    def needs_a_topic(self):
        has_own_topic = self.topic_text is not None and self.topic_text.strip() != ""
        if self.topic_id is None and not has_own_topic:
            raise ValueError("Choose a random topic or type your own topic.")
        return self


class SubmissionOut(TextCheckResponse):
    """Full result of one submission (also used for history detail)."""
    model_config = ConfigDict(from_attributes=True)
    submission_id: int
    topic: str
    text: str
    created_at: datetime


class SubmissionSummary(BaseModel):
    """One row in the history list."""
    model_config = ConfigDict(from_attributes=True)
    submission_id: int
    topic: str
    score: int
    estimated_level: str
    error_count: int
    warning_count: int
    created_at: datetime


class SubmissionPage(BaseModel):
    items: list[SubmissionSummary]
    total: int
    page: int
    page_size: int