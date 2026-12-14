# 1) IMPORTS — always at the top
from fastapi import Depends, FastAPI
from sqlalchemy import text
from sqlalchemy.orm import Session
from app.modules.learning.router import router as learning_router
from app.core.deps import get_current_user
from app.db.session import get_db
from app.models.profile import Profile
from app.modules.assessment.router import router as assessment_router
import httpx

from app.core.config import settings
from app.modules.writing.router import router as writing_router

# 2) CREATE THE APP — before any @app.get(...)
app = FastAPI(
    title="Bolo Fluent API",
    description="Backend for the Bolo Fluent English learning app",
    version="0.1.0",
)
app.include_router(writing_router)
app.include_router(learning_router)
app.include_router(assessment_router)

# 3) ENDPOINTS — after app exists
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

    all_ok = database == "ok" and languagetool == "ok"
    return {
        "status": "ok" if all_ok else "degraded",
        "database": database,
        "languagetool": languagetool,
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