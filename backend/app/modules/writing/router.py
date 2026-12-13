from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.ai.engine import AIEvaluationEngine, AIServiceUnavailable
from app.ai.provider import get_ai_engine
from app.core.deps import get_current_user
from app.db.session import get_db
from app.models.profile import Profile
from app.modules.writing import service
from app.modules.writing.schemas import (
    LevelCode, SubmissionCreate, SubmissionOut, SubmissionPage,
    TextCheckRequest, TextCheckResponse, TopicOut,
)
from app.modules.writing.service import TopicNotFound, WritingValidationError

router = APIRouter(prefix="/writing", tags=["Writing practice"])

AI_UNAVAILABLE = "The grammar checker is starting or unavailable. Please try again in a minute."


@router.get("/topics/random", response_model=TopicOut)
def random_topic(
    level: LevelCode | None = None,
    user: Profile = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """A random topic for the learner's writing level (or the level asked for)."""
    chosen_level = level or service.get_writing_level(db, user)
    topic = service.get_random_topic(db, chosen_level)
    if topic is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, f"No topics for level {chosen_level} yet.")
    return topic


@router.post("/submissions", response_model=SubmissionOut, status_code=status.HTTP_201_CREATED)
async def create_submission(
    body: SubmissionCreate,
    user: Profile = Depends(get_current_user),
    db: Session = Depends(get_db),
    engine: AIEvaluationEngine = Depends(get_ai_engine),
):
    """UC-04: check the text and save the submission, its issues and weaknesses."""
    try:
        return await service.create_submission(db, user, body, engine)
    except WritingValidationError as error:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, str(error))
    except TopicNotFound:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "That topic does not exist.")
    except AIServiceUnavailable:
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, AI_UNAVAILABLE)


@router.get("/submissions", response_model=SubmissionPage)
def my_submissions(
    page: int = Query(1, ge=1),
    page_size: int = Query(10, ge=1, le=50),
    user: Profile = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """My writing history, newest first."""
    items, total = service.list_submissions(db, user, page, page_size)
    return SubmissionPage(items=items, total=total, page=page, page_size=page_size)


@router.get("/submissions/{submission_id}", response_model=SubmissionOut)
def one_submission(
    submission_id: int,
    user: Profile = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """One of MY submissions, with all its issues."""
    submission = service.get_submission(db, user, submission_id)
    if submission is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Submission not found.")
    return submission


@router.post("/check", response_model=TextCheckResponse)
async def check_text(body: TextCheckRequest, engine: AIEvaluationEngine = Depends(get_ai_engine)):
    """TEMPORARY: check without saving (works before Supabase is connected). Remove later."""
    try:
        return await service.check_text(body.text, engine)
    except WritingValidationError as error:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, str(error))
    except AIServiceUnavailable:
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, AI_UNAVAILABLE)