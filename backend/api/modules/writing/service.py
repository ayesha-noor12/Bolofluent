from api.ai.engine import AIEvaluationEngine
from api.core.config import settings
from api.modules.writing.issue_rules import classify
from api.modules.writing.schemas import IssueOut, TextCheckResponse
from api.modules.writing.text_tools import build_corrected_text, calculate_score, count_words
import uuid
from collections import Counter
from database.tables.level_profile import LevelProfile
from database.tables.writing import Weakness, WritingIssue, WritingSubmission, WritingTopic
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from database.tables.profile import Profile
from database.tables.level_profile import LevelProfile
from database.tables.writing import Weakness, WritingIssue, WritingSubmission, WritingTopic
from api.modules.writing.schemas import SubmissionCreate

class WritingValidationError(Exception):
    """The text breaks a writing rule (too short / too long)."""
class TopicNotFound(Exception):
    """The chosen topic_id does not exist."""

async def check_text(text: str, engine: AIEvaluationEngine) -> TextCheckResponse:
    # 1) Word limits (UC-04 A1: too short → ask for more)
    word_count = count_words(text)
    if word_count < settings.writing_min_words:
        raise WritingValidationError(
            f"Please write at least {settings.writing_min_words} words. "
            f"You have written {word_count}."
        )
    if word_count > settings.writing_max_words:
        raise WritingValidationError(
            f"Please keep your text under {settings.writing_max_words} words. "
            f"You have written {word_count}."
        )

    # 2) Find issues with the AI engine, mark each as error or warning (Table 5.3)
    raw_issues = await engine.check_grammar(text)
    issues: list[IssueOut] = []
    for raw in raw_issues:
        category, severity = classify(raw)
        issues.append(
            IssueOut(
                offset=raw.offset,
                length=raw.length,
                category=category,
                severity=severity,
                message=raw.message,
                suggestion=raw.replacements[0] if raw.replacements else None,
            )
        )

    error_count = sum(1 for issue in issues if issue.severity == "error")
    warning_count = len(issues) - error_count
    level = await engine.estimate_level(text)

    # 3) Corrected text + score
    return TextCheckResponse(
        word_count=word_count,
        score=calculate_score(
            word_count, error_count, warning_count,
            settings.score_error_weight, settings.score_warning_weight,
        ),
        estimated_level=level.level,
        level_confidence=level.confidence,
        level_source=level.source,
        corrected_text=build_corrected_text(text, issues),
        error_count=error_count,
        warning_count=warning_count,
        issues=issues,
    )
def get_writing_level(db: Session, user: Profile) -> str:
    profile = db.get(LevelProfile, user.user_id)
    if profile is not None and profile.writing_level:
        return profile.writing_level
    return settings.default_writing_level


def get_random_topic(db: Session, level: str) -> WritingTopic | None:
    statement = (
        select(WritingTopic)
        .where(WritingTopic.level == level, WritingTopic.is_active.is_(True))
        .order_by(func.random())          # shuffle, then take the first
        .limit(1)
    )
    return db.scalars(statement).first()


async def create_submission(
    db: Session, user: Profile, body: SubmissionCreate, engine: AIEvaluationEngine
) -> WritingSubmission:
    # 1) Which topic?
    if body.topic_id is not None:
        topic = db.get(WritingTopic, body.topic_id)
        if topic is None:
            raise TopicNotFound()
        topic_text = topic.prompt
    else:
        topic_text = body.topic_text.strip()

    # 2) Check the text (Steps 10–12: issues, score, corrected text, level)
    result = await check_text(body.text, engine)

    # 3) Save the submission and its issues together
    submission = WritingSubmission(
        user_id=user.user_id,
        topic_id=body.topic_id,
        topic=topic_text,
        text=body.text,
        corrected_text=result.corrected_text,
        word_count=result.word_count,
        score=result.score,
        estimated_level=result.estimated_level,
        level_confidence=result.level_confidence,
        level_source=result.level_source,
        error_count=result.error_count,
        warning_count=result.warning_count,
        issues=[WritingIssue(**issue.model_dump()) for issue in result.issues],
    )
    db.add(submission)

    # 4) Update the weakness profile (SRDS Table 5.3: only ERRORS are added)
    _update_weaknesses(db, user.user_id, result.issues)

    db.commit()               # everything above is saved at once — or nothing is
    db.refresh(submission)
    return submission


def _update_weaknesses(db: Session, user_id: uuid.UUID, issues) -> None:
    error_counts = Counter(issue.category for issue in issues if issue.severity == "error")
    for category, count in error_counts.items():
        weakness = db.scalars(
            select(Weakness).where(
                Weakness.user_id == user_id,
                Weakness.skill == "writing",
                Weakness.category == category,
            )
        ).first()
        if weakness is None:
            weakness = Weakness(user_id=user_id, skill="writing", category=category, frequency=0)
            db.add(weakness)
        weakness.frequency += count


def list_submissions(db: Session, user: Profile, page: int, page_size: int):
    mine = WritingSubmission.user_id == user.user_id
    total = db.scalar(select(func.count()).select_from(WritingSubmission).where(mine))
    items = db.scalars(
        select(WritingSubmission)
        .where(mine)
        .order_by(WritingSubmission.created_at.desc(), WritingSubmission.submission_id.desc())
        .offset((page - 1) * page_size)
        .limit(page_size)
    ).all()
    return items, total


def get_submission(db: Session, user: Profile, submission_id: int) -> WritingSubmission | None:
    submission = db.get(WritingSubmission, submission_id)
    if submission is None or submission.user_id != user.user_id:
        return None               # someone else's submission → behave as if it doesn't exist
    return submission