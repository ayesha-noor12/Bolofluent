"""Personalized weekly learning plan (SRDS 3.1.9, UC-08 steps 3–5 and A1).

- GET current plan: if there is none, or it is 7+ days old, a new one is generated
  from the learner's top weaknesses (or a starter plan from placement levels).
- Task progress is read from what the learner actually did after the plan was made
  (writing submissions, finished quizzes, completed lessons), so the other modules
  don't need to know plans exist.
"""
from datetime import datetime, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import settings
from app.models.assessment import QuizAttempt
from app.models.learning import Lesson, LessonProgress, Level
from app.models.level_profile import LevelProfile
from app.models.profile import Profile
from app.modules.weakness_detection_and_learning_plan.models import LearningPlan, PlanTask
from app.models.writing import WritingSubmission
from app.modules.learning import service as learning
from app.modules.weakness_detection_and_learning_plan.analytics import DetectedWeakness, _aware, top_weaknesses, utcnow

# Writing mistakes that a grammar lesson helps with; the rest get a vocabulary lesson
GRAMMAR_CATEGORIES = {"grammar", "wrong_word"}

CATEGORY_LABELS = {
    "spelling": "spelling",
    "capitalisation": "capital letters",
    "grammar": "grammar",
    "wrong_word": "word choice",
}


# The rule for each writing weakness, shown in the "Fix your own mistakes" task
RULES = {
    "capitalisation": "Start every sentence with a capital letter, and always write 'I' as a capital.",
    "grammar": "The verb must match its subject: I have / he has / we have; I go / he goes; it was / they were. "
               "After 'has/have' use the past participle (has gone, not has went).",
    "spelling": "Learn the correct spelling of each word you got wrong; say it letter by letter.",
    "wrong_word": "Some words sound alike but mean different things: its/it's, their/there, then/than.",
}

# What to check before submitting the next text
CHECKS = {
    "capitalisation": "every sentence and every 'I' starts with a capital letter",
    "grammar": "each verb matches its subject (he goes, we have, it was)",
    "spelling": "words you are not sure of are spelled correctly",
    "wrong_word": "you used the right word (its/it's, their/there)",
}


class TaskNotFound(Exception):
    pass


class TaskAutoTracked(Exception):
    """Only 'review' tasks are ticked by hand; the rest complete from real activity."""


# ---------- Building a plan ----------

def _current_level(db: Session, user: Profile) -> Level | None:
    try:
        level, _ = learning.get_current_level(db, user)
        return level
    except learning.LevelNotFound:
        return None


def _open_lessons(db: Session, user: Profile, level: Level | None) -> list[Lesson]:
    """Lessons of my current level that I have not finished, in order."""
    if level is None:
        return []
    done = set(db.scalars(select(LessonProgress.lesson_id).where(LessonProgress.user_id == user.user_id)))
    return [lesson for lesson in level.lessons if lesson.lesson_id not in done]


class _PlanBuilder:
    def __init__(self, db: Session, user: Profile):
        self.db = db
        self.user = user
        self.level = _current_level(db, user)
        self.open_lessons = _open_lessons(db, user, self.level)
        self.tasks: list[PlanTask] = []
        self.used_lessons: set[int] = set()

    def full(self) -> bool:
        return len(self.tasks) >= settings.plan_max_tasks

    def add(self, **fields) -> None:
        if self.full():
            return
        if fields.get("lesson_id") is not None:
            if fields["lesson_id"] in self.used_lessons:
                return
            self.used_lessons.add(fields["lesson_id"])
        self.tasks.append(PlanTask(position=len(self.tasks) + 1, **fields))

    def next_open_lesson(self, lesson_type: str | None = None) -> Lesson | None:
        for lesson in self.open_lessons:
            if lesson.lesson_id in self.used_lessons:
                continue
            if lesson_type is None or lesson.lesson_type == lesson_type:
                return lesson
        return None

    # --- tasks for writing weaknesses (all of them together) ---

    def for_writing(self, weaknesses: list[DetectedWeakness], struggling: bool) -> None:
        """Three focused tasks instead of one 'write 2 texts' task per weakness:

        1) fix your own mistakes (a drill built from the learner's real errors + the rule)
        2) a grammar lesson, only if a grammar weakness exists and a grammar lesson is open
        3) ONE writing task with a checklist for every weak area; shorter texts for
           learners who are struggling (low recent scores)
        """
        if not weaknesses:
            return
        top = max(w.score for w in weaknesses)
        labels = [CATEGORY_LABELS.get(w.category, w.category) for w in weaknesses]

        # 1) Correction drill from their own mistakes
        lines = []
        for w in weaknesses:
            label = CATEGORY_LABELS.get(w.category, w.category)
            rule = RULES.get(w.category, w.tip)
            examples = "; ".join(w.examples[:3])
            lines.append(f"{label.capitalize()}: {rule}" + (f" Your mistakes: {examples}." if examples else ""))
        self.add(
            task_type="review", skill="writing", category=weaknesses[0].category,
            title="Fix your own mistakes",
            description="Read each rule, then rewrite the sentences with your mistakes correctly in your notebook. "
                        + " ".join(lines),
            priority=top,
        )

        # 2) A grammar lesson only when it actually teaches what went wrong
        if any(w.category in GRAMMAR_CATEGORIES for w in weaknesses):
            lesson = self.next_open_lesson("grammar")
            if lesson is not None:
                self.add(
                    task_type="lesson", skill="vocabulary", category="grammar",
                    title=f"Lesson: {lesson.title}", lesson_id=lesson.lesson_id,
                    description="A grammar rule that helps with the verb mistakes in your writing.",
                    priority=top,
                )

        # 3) One writing task with a checklist
        checklist = " ".join(f"✓ {CHECKS[w.category]}" for w in weaknesses if w.category in CHECKS)
        if struggling:
            title = f"Write {settings.plan_foundation_texts} short texts ({settings.writing_min_words}–50 words)"
            intro = "Use short, simple sentences (one idea per sentence). Before you submit, check:"
            target = settings.plan_foundation_texts
        else:
            title = "Write 2 texts and watch your " + ", ".join(labels)
            intro = "Before you submit, check:"
            target = 2
        self.add(
            task_type="writing", skill="writing", category=weaknesses[0].category,
            title=title, description=f"{intro} {checklist}".strip(),
            target_count=target, priority=top,
        )

    def for_vocabulary(self, weakness: DetectedWeakness) -> None:
        # Quiz question topics are the first 30 characters of their lesson's title
        lesson = self.db.scalars(
            select(Lesson).where(Lesson.title.startswith(weakness.category)).limit(1)).first()
        if lesson is not None:
            self.add(
                task_type="review", skill="vocabulary", category=weakness.category,
                title=f"Review: {lesson.title}", lesson_id=lesson.lesson_id,
                description=f"You missed {weakness.recent_mistakes} question(s) on this topic recently. "
                            "Go through the lesson again, then tick this task.",
                priority=weakness.score,
            )
        else:
            self.add(
                task_type="review", skill="vocabulary", category=weakness.category,
                title=f"Review the topic '{weakness.category}'",
                description=weakness.tip, priority=weakness.score,
            )

    # --- general tasks ---

    def general(self, starter: bool) -> None:
        lesson = self.next_open_lesson()
        if lesson is not None:
            self.add(task_type="lesson", skill="vocabulary", title=f"Lesson: {lesson.title}",
                     lesson_id=lesson.lesson_id, description="Continue your learning path.")
        if starter:
            second = self.next_open_lesson()
            if second is not None:
                self.add(task_type="lesson", skill="vocabulary", title=f"Lesson: {second.title}",
                         lesson_id=second.lesson_id, description="Continue your learning path.")
        if not any(t.task_type == "writing" for t in self.tasks):
            levels = self.db.get(LevelProfile, self.user.user_id)
            band = (levels.writing_level if levels else None) or settings.default_writing_level
            self.add(task_type="writing", skill="writing", title="Write a short text on a random topic",
                     description=f"Pick a random {band} topic and write at least "
                                 f"{settings.writing_min_words} words. Your mistakes help shape next week's plan.",
                     target_count=1)
        self.add(task_type="quiz", skill="vocabulary", title="Take your level quiz",
                 description="Finish the lessons of your level, then take its quiz.", target_count=1)


def _struggling(db: Session, user: Profile) -> bool:
    """Low recent writing scores → a gentler 'foundation' plan (shorter texts, basics first)."""
    scores = list(db.scalars(
        select(WritingSubmission.score)
        .where(WritingSubmission.user_id == user.user_id)
        .order_by(WritingSubmission.created_at.desc(), WritingSubmission.submission_id.desc())
        .limit(5)))
    return bool(scores) and sum(scores) / len(scores) < settings.plan_foundation_score


def generate_plan(db: Session, user: Profile, now: datetime | None = None) -> LearningPlan:
    """Make a new active plan (and close the old one)."""
    now = now or utcnow()
    for old in db.scalars(select(LearningPlan).where(
            LearningPlan.user_id == user.user_id, LearningPlan.is_active.is_(True))):
        old.is_active = False

    weaknesses = top_weaknesses(db, user, now)
    builder = _PlanBuilder(db, user)
    builder.for_writing([w for w in weaknesses if w.skill == "writing"], _struggling(db, user))
    for weakness in weaknesses:
        if weakness.skill != "writing":
            builder.for_vocabulary(weakness)
    builder.general(starter=not weaknesses)

    plan = LearningPlan(
        user_id=user.user_id,
        is_starter=not weaknesses,                  # UC-08 A1
        focus=[{"skill": w.skill, "category": w.category, "score": w.score, "severity": w.severity}
               for w in weaknesses],
        created_at=now,
        expires_at=now + timedelta(days=settings.plan_length_days),
        is_active=True,
        tasks=builder.tasks,
    )
    db.add(plan)
    db.commit()
    db.refresh(plan)
    return plan


# ---------- Tracking progress ----------

def _sync_progress(db: Session, user: Profile, plan: LearningPlan, now: datetime) -> None:
    """Update done_count from real activity since the plan started."""
    # Small grace: activity rows get their time from the DATABASE clock (sometimes rounded
    # to whole seconds), the plan from the app clock.
    start = plan.created_at - timedelta(seconds=5)
    writings = list(db.scalars(select(WritingSubmission.created_at).where(
        WritingSubmission.user_id == user.user_id, WritingSubmission.created_at >= start)))
    quizzes = list(db.scalars(select(QuizAttempt.finished_at).where(
        QuizAttempt.user_id == user.user_id, QuizAttempt.started_at >= start,
        QuizAttempt.status.in_(["passed", "failed"]))))
    finished_lessons = set(db.scalars(select(LessonProgress.lesson_id).where(
        LessonProgress.user_id == user.user_id)))

    # Each writing / quiz counts once, filling tasks in plan order
    available = {"writing": len(writings), "quiz": len(quizzes)}
    changed = False
    for task in plan.tasks:
        if task.task_type in available:
            done = min(task.target_count, available[task.task_type])
            available[task.task_type] -= done
        elif task.task_type == "lesson":
            done = 1 if task.lesson_id in finished_lessons else 0
        else:                                           # review → ticked by hand
            continue
        if done != task.done_count:
            task.done_count = done
            task.completed_at = now if done >= task.target_count else None
            changed = True
    if changed:
        db.commit()


def get_current_plan(db: Session, user: Profile, now: datetime | None = None) -> LearningPlan:
    """UC-08 step 4: show the plan, creating a new one if the old one is 7+ days old."""
    now = now or utcnow()
    plan = db.scalars(
        select(LearningPlan)
        .where(LearningPlan.user_id == user.user_id, LearningPlan.is_active.is_(True))
        .order_by(LearningPlan.created_at.desc())
        .limit(1)
    ).first()
    if plan is None or _aware(plan.expires_at) <= now:
        plan = generate_plan(db, user, now)
    _sync_progress(db, user, plan, now)
    return plan


def complete_task(db: Session, user: Profile, task_id: int, now: datetime | None = None) -> PlanTask:
    task = db.get(PlanTask, task_id)
    if task is None or task.plan.user_id != user.user_id:
        raise TaskNotFound()
    if task.task_type != "review":
        raise TaskAutoTracked()
    task.done_count = task.target_count
    task.completed_at = now or utcnow()
    db.commit()
    db.refresh(task)
    return task
