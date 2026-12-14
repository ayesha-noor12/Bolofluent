from functools import lru_cache
from pathlib import Path

from app.ai.engine import AIEvaluationEngine
from app.ai.local_engine import LocalAIEngine
from app.core.config import settings

BACKEND_DIR = Path(__file__).resolve().parents[2]


@lru_cache
def get_ai_engine() -> AIEvaluationEngine:
    return LocalAIEngine(
        languagetool_url=settings.languagetool_url,
        level_model_path=BACKEND_DIR / settings.level_model_path,
    )