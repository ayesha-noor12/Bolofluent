from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from api.core.config import settings
from api.core.deps import get_current_user
from database.connection import get_db
from database.tables.profile import Profile
from api.modules.weakness_detection_and_learning_plan import analytics, plan_service
from api.modules.weakness_detection_and_learning_plan.schemas import PlanOut, PlanTaskOut, SkillProfileOut, WeaknessReport

router = APIRouter(tags=["Weaknesses & learning plan"])


@router.get("/progress/weaknesses", response_model=WeaknessReport)
def my_weaknesses(user: Profile = Depends(get_current_user), db: Session = Depends(get_db)):
    """SRDS 3.1.9: my weaknesses from all activities, weakest first."""
    return WeaknessReport(
        weaknesses=analytics.detect_weaknesses(db, user),
        window_days=settings.weakness_window_days,
    )


@router.get("/progress/skill-profile", response_model=SkillProfileOut)
def my_skill_profile(user: Profile = Depends(get_current_user), db: Session = Depends(get_db)):
    """My personal skill profile: level, scores, trend and weak areas per skill."""
    return analytics.skill_profile(db, user)


@router.get("/plans/current", response_model=PlanOut)
def my_current_plan(user: Profile = Depends(get_current_user), db: Session = Depends(get_db)):
    """UC-08: my weekly plan (a new one is made if the old one is 7+ days old)."""
    return plan_service.get_current_plan(db, user)


@router.post("/plans/regenerate", response_model=PlanOut, status_code=status.HTTP_201_CREATED)
def regenerate_plan(user: Profile = Depends(get_current_user), db: Session = Depends(get_db)):
    """Make a fresh plan now from my latest weaknesses."""
    plan_service.generate_plan(db, user)
    return plan_service.get_current_plan(db, user)


@router.post("/plans/tasks/{task_id}/complete", response_model=PlanTaskOut)
def complete_task(task_id: int, user: Profile = Depends(get_current_user),
                  db: Session = Depends(get_db)):
    """Tick a review task. Other tasks complete automatically from real activity."""
    try:
        return plan_service.complete_task(db, user, task_id)
    except plan_service.TaskNotFound:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Task not found.")
    except plan_service.TaskAutoTracked:
        raise HTTPException(status.HTTP_409_CONFLICT,
                            "This task completes automatically when you do the activity.")
