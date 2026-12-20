"""Performance data collection, AI weakness detection and the skill profile (SRDS 3.1.9).

This module only READS what the other modules saved (writing submissions + issues,
quiz attempts + answers, lesson progress, the weakness counters). It never changes them.

How a weakness is detected
--------------------------
1) Collect every mistake from the last `weakness_window_days`.
2) Give each one a weight that halves every `weakness_half_life_days` (recent = more important).
3) Turn the weighted counts into a RATE, so a learner who practises a lot is not punished:
     writing    → errors per 100 words written
     vocabulary → share of quiz answers on that topic that were wrong
4) Map the rate to one 0–100 score, so writing and quiz weaknesses can be ranked together.
5) Compare the newer half of the window with the older half to get a trend.
"""
import uuid
from collections import defaultdict
from dataclasses import dataclass, field
from datetime import UTC, datetime, timedelta

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from api.core.config import settings
from database.tables.assessment import AttemptAnswer, Question, QuizAttempt
from database.tables.learning import LessonProgress
from database.tables.level_profile import LevelProfile
from database.tables.profile import Profile
from database.tables.writing import Weakness, WritingSubmission

# 5 errors of one kind per 100 words is already very weak → score 100
WRITING_RATE_FOR_MAX_SCORE = 5.0

# Short, actionable explanations shown with each weakness
TIPS = {
    "spelling": "Read your text again slowly and learn the words you misspelled.",
    "capitalisation": "Start every sentence, name and 'I' with a capital letter.",
    "grammar": "Check that subject and verb agree and that you use the right tense.",
    "wrong_word": "Learn commonly confused pairs such as their/there and then/than.",
}
DEFAULT_TIP = "Review this topic's lesson and try its quiz again."


def utcnow() -> datetime:
    return datetime.now(UTC)


def _aware(moment: datetime) -> datetime:
    """Some databases return times without a timezone; ours are always stored in UTC."""
    return moment if moment.tzinfo else moment.replace(tzinfo=UTC)


def _weight(moment: datetime, now: datetime) -> float:
    age_days = max(0.0, (now - _aware(moment)).total_seconds() / 86400)
    return 0.5 ** (age_days / settings.weakness_half_life_days)


def _severity(score: float) -> str:
    if score >= 60:
        return "high"
    if score >= 30:
        return "medium"
    return "low"


def _trend(older_rate: float | None, newer_rate: float | None) -> str:
    if older_rate is None or newer_rate is None:
        return "new"
    if newer_rate < older_rate * 0.8:
        return "improving"
    if newer_rate > older_rate * 1.2:
        return "worsening"
    return "stable"


@dataclass
class DetectedWeakness:
    skill: str
    category: str
    score: float              # 0–100, higher = weaker
    severity: str             # low / medium / high
    trend: str                # improving / stable / worsening / new
    recent_mistakes: int      # mistakes inside the window (not weighted)
    total_mistakes: int       # all-time count from the weakness profile
    tip: str
    examples: list[str] = field(default_factory=list)


# ---------- 1) Performance data collection ----------

@dataclass
class _Bucket:
    """Weighted mistakes and exposure for one (skill, category)."""
    mistakes: float = 0.0
    exposure: float = 0.0
    raw_mistakes: int = 0
    old_mistakes: int = 0
    old_exposure: float = 0.0
    new_mistakes: int = 0
    new_exposure: float = 0.0
    examples: list[str] = field(default_factory=list)


def _collect_writing(db: Session, user_id: uuid.UUID, since: datetime, middle: datetime,
                     now: datetime) -> dict[str, _Bucket]:
    submissions = db.scalars(
        select(WritingSubmission).where(
            WritingSubmission.user_id == user_id, WritingSubmission.created_at >= since)
    ).all()

    buckets: dict[str, _Bucket] = defaultdict(_Bucket)
    total_words = old_words = new_words = 0.0
    for submission in submissions:
        weight = _weight(submission.created_at, now)
        is_new = _aware(submission.created_at) >= middle
        total_words += submission.word_count * weight
        if is_new:
            new_words += submission.word_count
        else:
            old_words += submission.word_count

        for issue in submission.issues:
            if issue.severity != "error":            # SRDS Table 5.3: only errors are weaknesses
                continue
            bucket = buckets[issue.category]
            bucket.mistakes += weight
            bucket.raw_mistakes += 1
            if is_new:
                bucket.new_mistakes += 1
            else:
                bucket.old_mistakes += 1
            if len(bucket.examples) < 3:
                wrong = submission.text[issue.offset:issue.offset + issue.length]
                fix = f" → {issue.suggestion}" if issue.suggestion else ""
                bucket.examples.append(f"{wrong}{fix}")

    # Every writing category is "exposed" to all the words written
    for bucket in buckets.values():
        bucket.exposure = total_words
        bucket.old_exposure = old_words
        bucket.new_exposure = new_words
    return buckets


def _collect_quizzes(db: Session, user_id: uuid.UUID, since: datetime, middle: datetime,
                     now: datetime) -> dict[str, _Bucket]:
    rows = db.execute(
        select(Question.topic, Question.prompt, AttemptAnswer.is_correct, QuizAttempt.started_at)
        .join(AttemptAnswer, AttemptAnswer.question_id == Question.question_id)
        .join(QuizAttempt, QuizAttempt.attempt_id == AttemptAnswer.attempt_id)
        .where(
            QuizAttempt.user_id == user_id,
            QuizAttempt.started_at >= since,
            QuizAttempt.status.in_(["passed", "failed"]),
            Question.topic != "",
        )
    ).all()

    buckets: dict[str, _Bucket] = defaultdict(_Bucket)
    for topic, prompt, is_correct, started_at in rows:
        weight = _weight(started_at, now)
        is_new = _aware(started_at) >= middle
        bucket = buckets[topic]
        bucket.exposure += weight
        if is_new:
            bucket.new_exposure += 1
        else:
            bucket.old_exposure += 1
        if not is_correct:
            bucket.mistakes += weight
            bucket.raw_mistakes += 1
            if is_new:
                bucket.new_mistakes += 1
            else:
                bucket.old_mistakes += 1
            if len(bucket.examples) < 3:
                bucket.examples.append(prompt)
    return buckets


# ---------- 2) AI weakness detection ----------

def detect_weaknesses(db: Session, user: Profile, now: datetime | None = None) -> list[DetectedWeakness]:
    """All current weaknesses, weakest first."""
    now = now or utcnow()
    window = timedelta(days=settings.weakness_window_days)
    since = now - window
    middle = now - window / 2

    totals = {
        (row.skill, row.category): row.frequency
        for row in db.scalars(select(Weakness).where(Weakness.user_id == user.user_id))
    }

    found: list[DetectedWeakness] = []

    for category, bucket in _collect_writing(db, user.user_id, since, middle, now).items():
        if bucket.exposure <= 0:
            continue
        rate = bucket.mistakes / bucket.exposure * 100                  # per 100 words
        score = min(100.0, rate / WRITING_RATE_FOR_MAX_SCORE * 100)
        old = bucket.old_mistakes / bucket.old_exposure * 100 if bucket.old_exposure else None
        new = bucket.new_mistakes / bucket.new_exposure * 100 if bucket.new_exposure else None
        found.append(DetectedWeakness(
            skill="writing", category=category, score=round(score, 1), severity=_severity(score),
            trend=_trend(old, new), recent_mistakes=bucket.raw_mistakes,
            total_mistakes=totals.get(("writing", category), bucket.raw_mistakes),
            tip=TIPS.get(category, DEFAULT_TIP), examples=bucket.examples,
        ))

    for topic, bucket in _collect_quizzes(db, user.user_id, since, middle, now).items():
        answered = bucket.new_exposure + bucket.old_exposure
        if answered < settings.weakness_min_quiz_answers or bucket.exposure <= 0:
            continue
        score = bucket.mistakes / bucket.exposure * 100                 # % wrong
        old = bucket.old_mistakes / bucket.old_exposure if bucket.old_exposure else None
        new = bucket.new_mistakes / bucket.new_exposure if bucket.new_exposure else None
        found.append(DetectedWeakness(
            skill="vocabulary", category=topic, score=round(score, 1), severity=_severity(score),
            trend=_trend(old, new), recent_mistakes=bucket.raw_mistakes,
            total_mistakes=totals.get(("vocabulary", topic), bucket.raw_mistakes),
            tip=DEFAULT_TIP, examples=bucket.examples,
        ))

    found = [w for w in found if w.score >= settings.weakness_min_score]
    found.sort(key=lambda w: (w.score, w.recent_mistakes), reverse=True)
    return found


def top_weaknesses(db: Session, user: Profile, now: datetime | None = None) -> list[DetectedWeakness]:
    return detect_weaknesses(db, user, now)[: settings.plan_top_weaknesses]


# ---------- 3) Personalized skill profile ----------

def _score_trend(scores: list[int]) -> str:
    """scores are newest first. Compare the last 3 with the 3 before them."""
    if len(scores) < 2:
        return "new"
    newer, older = scores[:3], scores[3:6] or scores[-1:]
    diff = sum(newer) / len(newer) - sum(older) / len(older)
    if diff >= 5:
        return "improving"
    if diff <= -5:
        return "worsening"
    return "stable"


def skill_profile(db: Session, user: Profile, now: datetime | None = None) -> dict:
    now = now or utcnow()
    levels = db.get(LevelProfile, user.user_id)

    # Writing
    writing_scores = list(db.scalars(
        select(WritingSubmission.score)
        .where(WritingSubmission.user_id == user.user_id)
        .order_by(WritingSubmission.created_at.desc(), WritingSubmission.submission_id.desc())
        .limit(10)
    ))
    writing_count = db.scalar(select(func.count()).select_from(WritingSubmission)
                              .where(WritingSubmission.user_id == user.user_id))
    writing_last = db.scalar(select(func.max(WritingSubmission.created_at))
                             .where(WritingSubmission.user_id == user.user_id))
    latest_estimate = db.scalar(
        select(WritingSubmission.estimated_level)
        .where(WritingSubmission.user_id == user.user_id)
        .order_by(WritingSubmission.created_at.desc(), WritingSubmission.submission_id.desc())
        .limit(1))

    # Vocabulary (lessons + quizzes)
    quiz_scores = list(db.scalars(
        select(QuizAttempt.score)
        .where(QuizAttempt.user_id == user.user_id, QuizAttempt.score.is_not(None))
        .order_by(QuizAttempt.started_at.desc(), QuizAttempt.attempt_id.desc())
        .limit(10)
    ))
    quiz_count = db.scalar(select(func.count()).select_from(QuizAttempt).where(
        QuizAttempt.user_id == user.user_id, QuizAttempt.status.in_(["passed", "failed"])))
    lessons_done = db.scalar(select(func.count()).select_from(LessonProgress)
                             .where(LessonProgress.user_id == user.user_id))
    vocab_last = max(
        [t for t in (
            db.scalar(select(func.max(QuizAttempt.started_at)).where(QuizAttempt.user_id == user.user_id)),
            db.scalar(select(func.max(LessonProgress.completed_at))
                      .where(LessonProgress.user_id == user.user_id)),
        ) if t is not None],
        key=_aware, default=None)

    weaknesses = detect_weaknesses(db, user, now)

    def _skill(name, level, scores, activity_count, last, extra):
        mine = [w for w in weaknesses if w.skill == name]
        return {
            "skill": name,
            "level": level,
            "average_score": round(sum(scores) / len(scores), 1) if scores else None,
            "recent_scores": list(reversed(scores)),          # oldest → newest, for charts
            "trend": _score_trend(scores),
            "activity_count": activity_count,
            "last_activity": _aware(last) if last else None,
            "weak_areas": [w.category for w in mine[:3]],
            **extra,
        }

    skills = [
        _skill("vocabulary", levels.vocab_level if levels else None, quiz_scores, quiz_count,
               vocab_last, {"lessons_completed": lessons_done}),
        _skill("writing", (levels.writing_level if levels else None) or latest_estimate,
               writing_scores, writing_count, writing_last,
               {"latest_estimated_level": latest_estimate}),
        _skill("speaking", levels.speaking_level if levels else None, [], 0, None, {}),
    ]

    practised = [s for s in skills if s["average_score"] is not None]
    strongest = max(practised, key=lambda s: s["average_score"])["skill"] if practised else None
    weakest = min(practised, key=lambda s: s["average_score"])["skill"] if len(practised) > 1 else None

    return {
        "skills": skills,
        "strongest_skill": strongest,
        "weakest_skill": weakest,
        "top_weaknesses": weaknesses[: settings.plan_top_weaknesses],
        "xp": levels.xp if levels else 0,
        "generated_at": now,
    }
