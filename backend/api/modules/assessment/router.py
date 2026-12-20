from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from api.core.config import settings
from api.core.deps import get_current_user
from database.connection import get_db
from database.tables.profile import Profile
from api.modules.assessment import service
from api.modules.assessment.schemas import (
    AttemptStartOut, AttemptStatusOut, QuestionOut, QuizResultOut,
    StartQuizRequest, SubmitRequest, TerminateRequest,
)
from api.modules.assessment.service import (
    AttemptClosed, AttemptInProgress, AttemptNotFound, NoQuestions, QuizLocked,
)
from api.modules.learning.service import LevelNotFound

router = APIRouter(tags=["Quizzes"])

ENDED_MESSAGES = {
    "terminated": "This quiz ended because you left the app or stopped responding.",
    "expired": "Time is up for this quiz.",
    "passed": "This quiz is already finished.",
    "failed": "This quiz is already finished.",
}


def _status_out(attempt) -> AttemptStatusOut:
    seconds_left = int((service._aware(attempt.deadline) - service.utcnow()).total_seconds())
    return AttemptStatusOut(attempt_id=attempt.attempt_id, status=attempt.status,
                            seconds_left=max(0, seconds_left))


def _closed(error: AttemptClosed) -> HTTPException:
    return HTTPException(status.HTTP_409_CONFLICT, ENDED_MESSAGES.get(error.status, "This quiz has ended."))


@router.post("/quiz-attempts", response_model=AttemptStartOut, status_code=status.HTTP_201_CREATED)
def start_quiz(body: StartQuizRequest, user: Profile = Depends(get_current_user),
               db: Session = Depends(get_db)):
    """UC-03 step 4: start a level quiz or checkpoint test."""
    try:
        attempt, level, number, questions = service.start_attempt(db, user, body.quiz_type)
    except QuizLocked as error:
        raise HTTPException(status.HTTP_403_FORBIDDEN, str(error))
    except AttemptInProgress:
        raise HTTPException(status.HTTP_409_CONFLICT, "You already have a quiz in progress.")
    except (NoQuestions, LevelNotFound):
        raise HTTPException(status.HTTP_404_NOT_FOUND, "This quiz has no questions yet.")
    return AttemptStartOut(
        attempt_id=attempt.attempt_id,
        quiz_type=body.quiz_type,
        cefr_band=level.cefr_code,
        level_number=number,
        deadline=attempt.deadline,
        heartbeat_interval_sec=settings.heartbeat_interval_sec,
        questions=[QuestionOut(question_id=q.question_id, prompt=q.prompt, options=q.options)
                   for q in questions],
    )


@router.post("/attempts/{attempt_id}/heartbeat", response_model=AttemptStatusOut)
def send_heartbeat(attempt_id: int, user: Profile = Depends(get_current_user),
                   db: Session = Depends(get_db)):
    """SRDS 3.1.4: the app says 'still here' every 15 s."""
    try:
        return _status_out(service.heartbeat(db, user, attempt_id))
    except AttemptNotFound:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Quiz attempt not found.")
    except AttemptClosed as error:
        raise _closed(error)


@router.post("/attempts/{attempt_id}/terminate", response_model=AttemptStatusOut)
def end_quiz(attempt_id: int, body: TerminateRequest, user: Profile = Depends(get_current_user),
             db: Session = Depends(get_db)):
    """UC-03 A1: the learner left the app → the quiz ends as failed."""
    try:
        return _status_out(service.terminate(db, user, attempt_id, body.reason))
    except AttemptNotFound:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Quiz attempt not found.")


@router.post("/attempts/{attempt_id}/submit", response_model=QuizResultOut)
def submit_quiz(attempt_id: int, body: SubmitRequest, user: Profile = Depends(get_current_user),
                db: Session = Depends(get_db)):
    """UC-03 steps 5–7: grade on the server, promote at 70%."""
    answers = {answer.question_id: answer.chosen_index for answer in body.answers}
    try:
        return service.submit(db, user, attempt_id, answers)
    except AttemptNotFound:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Quiz attempt not found.")
    except AttemptClosed as error:
        raise _closed(error)