from sqlalchemy import func, select
from sqlalchemy.orm import Session

from api.ai.level_features import LEVELS
from api.core.config import settings
from database.tables.learning import Lesson, LessonProgress, Level
from database.tables.level_profile import LevelProfile
from database.tables.profile import Profile


class LevelNotFound(Exception):
    """No levels exist yet for this CEFR band."""


class LessonNotFound(Exception):
    pass


class LessonLocked(Exception):
    """The lesson belongs to a level the learner has not reached yet."""



def _order(level: Level) -> tuple[int, int]:
    """Global order of levels: first by CEFR band, then by position (A1·1 < A1·5 < A2·1 …)."""
    return LEVELS.index(level.cefr_code), level.position


def _first_level_of_band(db: Session, cefr: str) -> Level | None:
    return db.scalars(
        select(Level)
        .where(Level.skill == "vocabulary", Level.cefr_code == cefr)
        .order_by(Level.position)
        .limit(1)
    ).first()


def get_current_level(db: Session, user: Profile) -> tuple[Level, int]:
    """Return (the level I'm on, my personal level number)."""
    profile = db.get(LevelProfile, user.user_id)

    # 1) Already on the path → use it
    if profile is not None and profile.current_level_id is not None:
        level = db.get(Level, profile.current_level_id)
        if level is not None:
            return level, profile.level_number

    # 2) Not started yet → Level 1 = first level of my placement band (or the default)
    band = profile.vocab_level if profile is not None and profile.vocab_level else settings.default_vocab_level
    level = _first_level_of_band(db, band)
    if level is None:
        raise LevelNotFound(band)
    return level, profile.level_number if profile is not None else 1


def _completed_ids(db: Session, user: Profile, lesson_ids: list[int]) -> set[int]:
    if not lesson_ids:
        return set()
    return set(db.scalars(
        select(LessonProgress.lesson_id).where(
            LessonProgress.user_id == user.user_id,
            LessonProgress.lesson_id.in_(lesson_ids),
        )
    ))


def _levels_in_band(db: Session, cefr: str) -> int:
    return db.scalar(
        select(func.count()).select_from(Level)
        .where(Level.skill == "vocabulary", Level.cefr_code == cefr)
    )


def quiz_unlocked(completed: int, total: int) -> bool:
    """SRDS 3.1.3 / Table 5.1 R1: the level quiz opens only when ALL lessons are done."""
    return total > 0 and completed == total


def current_level_overview(db: Session, user: Profile) -> dict:
    level, number = get_current_level(db, user)
    done = _completed_ids(db, user, [lesson.lesson_id for lesson in level.lessons])
    in_band = _levels_in_band(db, level.cefr_code)
    return {
        "level": level,
        "level_number": number,
        "done": done,
        "levels_in_band": in_band,
        "checkpoint_next": level.position == in_band,
    }


def get_lesson(db: Session, user: Profile, lesson_id: int) -> tuple[Lesson, bool]:
    lesson = db.get(Lesson, lesson_id)
    if lesson is None:
        raise LessonNotFound()
    current, _ = get_current_level(db, user)
    if _order(lesson.level) > _order(current):       # later levels stay locked
        raise LessonLocked()
    return lesson, bool(_completed_ids(db, user, [lesson_id]))


def complete_lesson(db: Session, user: Profile, lesson_id: int) -> tuple[int, int]:
    lesson, already_done = get_lesson(db, user, lesson_id)
    if not already_done:
        db.add(LessonProgress(user_id=user.user_id, lesson_id=lesson_id))
        db.commit()
    level_lesson_ids = [item.lesson_id for item in lesson.level.lessons]
    return len(_completed_ids(db, user, level_lesson_ids)), len(level_lesson_ids)

# ---------- Used by the assessment (quiz) module ----------

def level_progress(db: Session, user: Profile, level: Level) -> tuple[int, int]:
    """(lessons I completed, total lessons) for one level."""
    ids = [lesson.lesson_id for lesson in level.lessons]
    return len(_completed_ids(db, user, ids)), len(ids)


def levels_in_band(db: Session, cefr: str) -> int:
    return _levels_in_band(db, cefr)


def first_level_of_band(db: Session, cefr: str) -> Level | None:
    return _first_level_of_band(db, cefr)

def learning_path(db: Session, user: Profile) -> tuple[str, list[dict]]:
    """All levels of my current band with done / current / locked."""
    current, number = get_current_level(db, user)
    band_levels = db.scalars(
        select(Level)
        .where(Level.skill == "vocabulary", Level.cefr_code == current.cefr_code)
        .order_by(Level.position)
    ).all()

    path = []
    for level in band_levels:
        if level.position < current.position:
            status = "done"
        elif level.position == current.position:
            status = "current"
        else:
            status = "locked"
        path.append({
            # my personal number for each level, counted from the current one
            "level_number": number + (level.position - current.position),
            "band_position": level.position,
            "title": level.title,
            "status": status,
        })
    return current.cefr_code, path