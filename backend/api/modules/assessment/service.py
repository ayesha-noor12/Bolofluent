import random
from collections import Counter
from datetime import UTC, datetime, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from api.ai.level_features import LEVELS
from api.core.config import settings
from database.tables.assessment import AttemptAnswer, Question, Quiz, QuizAttempt
from database.tables.learning import Level
from database.tables.level_profile import LevelProfile
from database.tables.profile import Profile
from database.tables.writing import Weakness
from api.modules.learning import service as learning


class QuizLocked(Exception):
    """Table 5.1 R1: the quiz may not start yet."""


class AttemptInProgress(Exception):
    """The learner already has a running attempt."""


class NoQuestions(Exception):
    pass


class AttemptNotFound(Exception):
    pass


class AttemptClosed(Exception):
    """The attempt is no longer running (terminated, expired, passed or failed)."""

    def __init__(self, status: str):
        super().__init__(status)
        self.status = status


def utcnow() -> datetime:
    return datetime.now(UTC)


def _aware(moment: datetime) -> datetime:
    """Databases may return times without a timezone; ours are always stored in UTC."""
    return moment if moment.tzinfo else moment.replace(tzinfo=UTC)


# ---------- Integrity rules (SRDS 3.1.4, Algorithm 5.6.2, Table 5.2) ----------

def _close(db: Session, attempt: QuizAttempt, status: str, reason: str, now: datetime) -> None:
    attempt.status = status
    attempt.end_reason = reason
    attempt.finished_at = now
    db.commit()


def _ensure_active(db: Session, attempt: QuizAttempt, now: datetime) -> None:
    """Check the attempt is still allowed to continue. If not, close it and raise."""
    if attempt.status != "in_progress":
        raise AttemptClosed(attempt.status)
    if now > _aware(attempt.deadline):                                    # UC-03 A2
        _close(db, attempt, "expired", "time_up", now)
        raise AttemptClosed("expired")
    silence = (now - _aware(attempt.last_heartbeat)).total_seconds()
    if silence > settings.heartbeat_timeout_sec:                          # 3.1.4: 45 s
        _close(db, attempt, "terminated", "heartbeat_timeout", now)
        raise AttemptClosed("terminated")


def _get_attempt(db: Session, user: Profile, attempt_id: int) -> QuizAttempt:
    attempt = db.get(QuizAttempt, attempt_id)
    if attempt is None or attempt.user_id != user.user_id:
        raise AttemptNotFound()
    return attempt


# ---------- Starting a quiz ----------

def _level_quiz_passed(db: Session, user: Profile, level: Level) -> bool:
    found = db.scalar(
        select(QuizAttempt.attempt_id).join(Quiz, Quiz.quiz_id == QuizAttempt.quiz_id).where(
            QuizAttempt.user_id == user.user_id,
            QuizAttempt.status == "passed",
            Quiz.quiz_type == "level_end",
            Quiz.level_id == level.level_id,
        ).limit(1)
    )
    return found is not None


def _get_or_create_quiz(db: Session, quiz_type: str, level: Level) -> Quiz:
    if quiz_type == "level_end":
        where = [Quiz.quiz_type == "level_end", Quiz.level_id == level.level_id]
    else:
        where = [Quiz.quiz_type == "checkpoint", Quiz.cefr_code == level.cefr_code]
    quiz = db.scalars(select(Quiz).where(*where)).first()
    if quiz is None:
        is_level_quiz = quiz_type == "level_end"
        quiz = Quiz(
            quiz_type=quiz_type,
            level_id=level.level_id if is_level_quiz else None,
            cefr_code=level.cefr_code,
            duration_sec=settings.quiz_duration_sec if is_level_quiz else settings.checkpoint_duration_sec,
            question_count=settings.quiz_question_count if is_level_quiz else settings.checkpoint_question_count,
            pass_mark=level.pass_mark if is_level_quiz else settings.checkpoint_pass_mark,
        )
        db.add(quiz)
        db.flush()          # get quiz_id now (saved for real at the next commit)
    return quiz


def _question_pool(db: Session, quiz: Quiz) -> list[Question]:
    if quiz.quiz_type == "level_end":
        return list(db.scalars(select(Question).where(Question.level_id == quiz.level_id)))
    # checkpoint: questions from ALL levels of the band
    return list(db.scalars(
        select(Question).join(Level, Level.level_id == Question.level_id)
        .where(Level.cefr_code == quiz.cefr_code)
    ))


def start_attempt(db: Session, user: Profile, quiz_type: str, now: datetime | None = None):
    now = now or utcnow()

    # Only one running attempt at a time (old ones may have timed out by now)
    for running in db.scalars(select(QuizAttempt).where(
            QuizAttempt.user_id == user.user_id, QuizAttempt.status == "in_progress")).all():
        try:
            _ensure_active(db, running, now)
        except AttemptClosed:
            continue
        raise AttemptInProgress()

    level, number = learning.get_current_level(db, user)

    if quiz_type == "level_end":
        done, total = learning.level_progress(db, user, level)
        if not learning.quiz_unlocked(done, total):                        # Table 5.1 R1
            raise QuizLocked("Finish all lessons of this level first.")
    else:  # checkpoint
        is_last_level = level.position == learning.levels_in_band(db, level.cefr_code)
        if not (is_last_level and _level_quiz_passed(db, user, level)):
            raise QuizLocked("Pass the quiz of the last level in this band first.")

    quiz = _get_or_create_quiz(db, quiz_type, level)
    pool = _question_pool(db, quiz)
    if not pool:
        raise NoQuestions()
    chosen = random.sample(pool, min(quiz.question_count, len(pool)))     # random set, random order

    attempt = QuizAttempt(
        user_id=user.user_id,
        quiz_id=quiz.quiz_id,
        status="in_progress",
        question_ids=[question.question_id for question in chosen],
        started_at=now,
        deadline=now + timedelta(seconds=quiz.duration_sec),
        last_heartbeat=now,
    )
    db.add(attempt)
    db.commit()
    db.refresh(attempt)
    return attempt, level, number, chosen


# ---------- While the quiz runs ----------

def heartbeat(db: Session, user: Profile, attempt_id: int, now: datetime | None = None) -> QuizAttempt:
    now = now or utcnow()
    attempt = _get_attempt(db, user, attempt_id)
    _ensure_active(db, attempt, now)
    attempt.last_heartbeat = now
    db.commit()
    return attempt


def terminate(db: Session, user: Profile, attempt_id: int, reason: str,
              now: datetime | None = None) -> QuizAttempt:
    """SRDS 3.1.4 / UC-03 A1: the app reports the learner left → attempt ends (counted as failed)."""
    now = now or utcnow()
    attempt = _get_attempt(db, user, attempt_id)
    if attempt.status == "in_progress":
        _close(db, attempt, "terminated", reason, now)
    return attempt


# ---------- Finishing: grade + promote ----------

def _record_weaknesses(db: Session, user: Profile, topics: Counter) -> None:
    for topic, count in topics.items():
        weakness = db.scalars(select(Weakness).where(
            Weakness.user_id == user.user_id, Weakness.skill == "vocabulary",
            Weakness.category == topic)).first()
        if weakness is None:
            weakness = Weakness(user_id=user.user_id, skill="vocabulary", category=topic, frequency=0)
            db.add(weakness)
        weakness.frequency += count


def _promote(db: Session, user: Profile, quiz: Quiz) -> dict:
    level, number = learning.get_current_level(db, user)
    profile = db.get(LevelProfile, user.user_id)
    if profile is None:
        profile = LevelProfile(user_id=user.user_id, vocab_level=level.cefr_code, level_number=number)
        db.add(profile)
    if profile.current_level_id is None:
        profile.current_level_id = level.level_id

    if quiz.quiz_type == "level_end":
        next_level = db.scalars(select(Level).where(
            Level.skill == "vocabulary", Level.cefr_code == level.cefr_code,
            Level.position == level.position + 1)).first()
        if next_level is not None:                       # move to the next level in the band
            profile.current_level_id = next_level.level_id
            profile.level_number = number + 1
            return {"promoted": True, "new_level_number": number + 1, "new_cefr_band": level.cefr_code}
        return {"checkpoint_unlocked": True}             # last level → checkpoint test is next

    # checkpoint passed → first level of the next band
    band_index = LEVELS.index(level.cefr_code)
    if band_index + 1 < len(LEVELS):
        next_band = LEVELS[band_index + 1]
        first = learning.first_level_of_band(db, next_band)
        if first is not None:
            profile.current_level_id = first.level_id
            profile.vocab_level = next_band
            profile.level_number = number + 1
            return {"promoted": True, "new_level_number": number + 1, "new_cefr_band": next_band}
    profile.course_completed = True                      # passed C1 → course complete
    return {"course_completed": True}


def submit(db: Session, user: Profile, attempt_id: int, answers: dict[int, int],
           now: datetime | None = None) -> dict:
    """Grade on the server (SRDS 3.1.3) and promote at the pass mark (Table 5.1)."""
    now = now or utcnow()
    attempt = _get_attempt(db, user, attempt_id)
    _ensure_active(db, attempt, now)                     # rejects terminated / expired / timed-out
    quiz = db.get(Quiz, attempt.quiz_id)

    questions = {q.question_id: q for q in db.scalars(
        select(Question).where(Question.question_id.in_(attempt.question_ids)))}
    correct = 0
    wrong_topics: Counter = Counter()
    for question_id in attempt.question_ids:             # only questions THIS attempt received
        question = questions[question_id]
        chosen = answers.get(question_id)
        is_correct = chosen is not None and chosen == question.answer_index
        db.add(AttemptAnswer(attempt_id=attempt.attempt_id, question_id=question_id,
                             chosen_index=chosen, is_correct=is_correct))
        if is_correct:
            correct += 1
        elif question.topic:
            wrong_topics[question.topic] += 1

    total = len(attempt.question_ids)
    score = round(100 * correct / total) if total else 0
    passed = score >= quiz.pass_mark
    attempt.score = score
    attempt.status = "passed" if passed else "failed"
    attempt.finished_at = now
    _record_weaknesses(db, user, wrong_topics)
    outcome = _promote(db, user, quiz) if passed else {}
    db.commit()

    return {
        "attempt_id": attempt.attempt_id,
        "status": attempt.status,
        "score": score,
        "pass_mark": quiz.pass_mark,
        "correct_count": correct,
        "total": total,
        "weak_topics": list(wrong_topics),
        "promoted": outcome.get("promoted", False),
        "new_level_number": outcome.get("new_level_number"),
        "new_cefr_band": outcome.get("new_cefr_band"),
        "checkpoint_unlocked": outcome.get("checkpoint_unlocked", False),
        "course_completed": outcome.get("course_completed", False),
    }