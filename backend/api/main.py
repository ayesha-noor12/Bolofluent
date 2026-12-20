# 1) IMPORTS — always at the top
import logging
from fastapi import Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import RedirectResponse
from pydantic import ValidationError
from sqlalchemy import text
from sqlalchemy.orm import Session

from api.ai.provider import get_ai_engine
from api.core.config import settings
from api.core.deps import get_current_user
from database.connection import get_db
from database.tables.profile import Profile

# One import per module (folder names match the FYP proposal modules)
from api.modules.authentication import errors as auth_errors
from api.modules.authentication.config import get_settings as get_auth_settings
from api.modules.authentication.profile_router import router as profile_router
from api.modules.authentication.router import router as auth_router
from api.modules.learning.router import router as learning_router
from api.modules.assessment.router import router as assessment_router
from api.modules.writing.router import router as writing_router
from api.modules.weakness_detection_and_learning_plan.router import router as learning_plan_router

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
logger = logging.getLogger("api.main")

# 2) CREATE THE APP — before any @app.get(...)
app = FastAPI(
    title="Bolo Fluent API",
    description="Backend for the Bolo Fluent English learning app",
    version="0.1.0",
)

# CORS: only matters if a browser (e.g. Flutter web) calls the API. The phone app doesn't need it.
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

    # Our grammar model (python -m ml.download_grammar_model)
    engine = get_ai_engine()
    grammar_model = "ready" if engine.grammar.available else "not installed"

    all_ok = database == "ok" and grammar_model == "ready"
    return {
        "status": "ok" if all_ok else "degraded",
        "database": database,
        "grammar_model": grammar_model,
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