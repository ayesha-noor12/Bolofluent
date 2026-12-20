from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from api.core.deps import get_current_user
from database.connection import get_db
from database.tables.profile import Profile
from api.modules.learning import service
from api.modules.learning.schemas import (
    CurrentLevelOut, LearningPathOut, LessonDetail, LessonSummary, LevelProgress, PathLevel,
)
from api.modules.learning.service import LessonLocked, LessonNotFound, LevelNotFound

router = APIRouter(prefix="/lessons", tags=["Learning"])

LOCKED = "Finish your current level first."


def _summary(lesson, completed: bool) -> LessonSummary:
    return LessonSummary(
        lesson_id=lesson.lesson_id, title=lesson.title, lesson_type=lesson.lesson_type,
        position=lesson.position, completed=completed,
    )


@router.get("", response_model=CurrentLevelOut)
def my_current_level(user: Profile = Depends(get_current_user), db: Session = Depends(get_db)):
    """UC-03 step 1: my current level with its lessons in order."""
    try:
        info = service.current_level_overview(db, user)
    except LevelNotFound as error:
        raise HTTPException(status.HTTP_404_NOT_FOUND, f"No levels for {error} yet.")
    level, done = info["level"], info["done"]
    return CurrentLevelOut(
        level_number=info["level_number"],
        cefr_band=level.cefr_code,
        level_title=level.title,
        band_position=level.position,
        levels_in_band=info["levels_in_band"],
        checkpoint_next=info["checkpoint_next"],
        lessons=[_summary(lesson, lesson.lesson_id in done) for lesson in level.lessons],
        completed_count=len(done),
        total_count=len(level.lessons),
        quiz_unlocked=service.quiz_unlocked(len(done), len(level.lessons)),
    )


@router.get("/path", response_model=LearningPathOut)
def my_learning_path(user: Profile = Depends(get_current_user), db: Session = Depends(get_db)):
    """SRDS 3.3.1: level path — done / current / locked levels of my band."""
    try:
        band, levels = service.learning_path(db, user)
    except LevelNotFound as error:
        raise HTTPException(status.HTTP_404_NOT_FOUND, f"No levels for {error} yet.")
    return LearningPathOut(cefr_band=band, levels=[PathLevel(**item) for item in levels])


@router.get("/{lesson_id}", response_model=LessonDetail)
def open_lesson(lesson_id: int, user: Profile = Depends(get_current_user), db: Session = Depends(get_db)):
    """UC-03 step 2: study one lesson."""
    try:
        lesson, completed = service.get_lesson(db, user, lesson_id)
    except LessonNotFound:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Lesson not found.")
    except LessonLocked:
        raise HTTPException(status.HTTP_403_FORBIDDEN, LOCKED)
    return LessonDetail(**_summary(lesson, completed).model_dump(), content=lesson.content)


@router.post("/{lesson_id}/complete", response_model=LevelProgress)
def finish_lesson(lesson_id: int, user: Profile = Depends(get_current_user), db: Session = Depends(get_db)):
    """UC-03 steps 2–3: mark a lesson done; tells the app if the level quiz unlocked."""
    try:
        done, total = service.complete_lesson(db, user, lesson_id)
    except LessonNotFound:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Lesson not found.")
    except LessonLocked:
        raise HTTPException(status.HTTP_403_FORBIDDEN, LOCKED)
    return LevelProgress(completed_count=done, total_count=total,
                         quiz_unlocked=service.quiz_unlocked(done, total))