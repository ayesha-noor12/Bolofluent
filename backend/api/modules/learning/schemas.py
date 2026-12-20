from typing import Literal

from pydantic import BaseModel


class LessonSummary(BaseModel):
    lesson_id: int
    title: str
    lesson_type: Literal["vocabulary", "grammar"]
    position: int
    completed: bool


class LessonDetail(LessonSummary):
    content: dict                  # words or grammar point


class LevelProgress(BaseModel):
    completed_count: int
    total_count: int
    quiz_unlocked: bool            # SRDS 3.1.3: only after ALL lessons are done


class CurrentLevelOut(LevelProgress):
    level_number: int              # my personal counter: Level 1, 2, 3…
    cefr_band: str                 # content difficulty: A1..C1
    level_title: str
    band_position: int             # 1..5 inside the band
    levels_in_band: int
    checkpoint_next: bool          # True on the last level → after its quiz comes the checkpoint test
    lessons: list[LessonSummary]


class PathLevel(BaseModel):
    level_number: int
    band_position: int
    title: str
    status: Literal["done", "current", "locked"]


class LearningPathOut(BaseModel):
    cefr_band: str
    levels: list[PathLevel]