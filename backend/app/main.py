# 1) IMPORTS — always at the top
import logging
from pathlib import Path

import httpx
from fastapi import Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import RedirectResponse
from fastapi.staticfiles import StaticFiles
from pydantic import ValidationError
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.ai.provider import get_ai_engine
from app.core.config import settings
from app.core.deps import get_current_user
from app.db.session import get_db
from app.models.profile import Profile

# One import per module (folder names match the FYP proposal modules)
from app.modules.authentication import errors as auth_errors
from app.modules.authentication.config import get_settings as get_auth_settings
from app.modules.authentication.profile_router import router as profile_router
from app.modules.authentication.router import router as auth_router
from app.modules.learning.router import router as learning_router
from app.modules.assessment.router import router as assessment_router
from app.modules.writing.router import router as writing_router
from app.modules.weakness_detection_and_learning_plan.router import router as learning_plan_router

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
logger = logging.getLogger("app.main")

# 2) CREATE THE APP — before any @app.get(...)
app = FastAPI(
    title="Bolo Fluent API",
    description="Backend for the Bolo Fluent English learning app",
    version="0.1.0",
)

# CORS: lets a browser front end (e.g. Flutter web) call the API. The phone app doesn't need it.
try:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=get_auth_settings().cors_origins,
        allow_credentials=True,
        allow_methods=["GET", "POST", "PATCH", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type"],
    )
except ValidationError:
    logger.warning("Login settings (SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY) are missing in .env; "
                   "login endpoints will not work until they are added.")

auth_errors.register_exception_handlers(app)

app.include_router(auth_router)            # Authentication (login, Google, logout, password reset)
app.include_router(profile_router)         # Authentication (my profile)
app.include_router(learning_router)        # Placement & Level-Based Learning
app.include_router(assessment_router)      # Vocabulary, Grammar & Quizzes
app.include_router(writing_router)         # AI Speaking & Writing Practice (writing)
app.include_router(learning_plan_router)   # Weakness Detection & Learning Plan

# Temporary test front end (BoloFluent/dummy_frontend), opened at /app.
# Delete that folder when the real Flutter app is merged; this line then does nothing.
DUMMY_FRONTEND = Path(__file__).resolve().parents[2] / "dummy_frontend"
if DUMMY_FRONTEND.is_dir():
    app.mount("/app", StaticFiles(directory=DUMMY_FRONTEND, html=True), name="dummy_frontend")

# 3) ENDPOINTS — after app exists
@app.get("/", include_in_schema=False)
def home():
    """Opening the server address shows the API docs."""
    return RedirectResponse("/docs")

@app.get("/health")
def health(db: Session = Depends(get_db)):
    # Database check
    try:
        db.execute(text("SELECT 1"))
        database = "ok"
    except Exception:
        database = "unreachable"

    # LanguageTool check
    try:
        httpx.get(f"{settings.languagetool_url}/v2/languages", timeout=2).raise_for_status()
        languagetool = "ok"
    except httpx.HTTPError:
        languagetool = "unreachable"

    # Backup grammar model (used when LanguageTool is down)
    engine = get_ai_engine()
    backup = getattr(engine, "backup", None)
    grammar_backup = "ready" if backup is not None and backup.available else "not installed"

    all_ok = database == "ok" and languagetool == "ok"
    return {
        "status": "ok" if all_ok else "degraded",
        "database": database,
        "languagetool": languagetool,
        "grammar_backup": grammar_backup,
    }


@app.get("/hello/{name}")
def say_hello(name: str):
    return {"message": f"Hello {name}, welcome to Bolo Fluent!"}


@app.get("/me")
def read_me(user: Profile = Depends(get_current_user)):
    """Who am I? (for testing the login contract)"""
    return {
        "user_id": str(user.user_id),
        "full_name": user.full_name,
        "role": user.role,
        "status": user.status,
    }