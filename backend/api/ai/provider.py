from functools import lru_cache
from pathlib import Path

from api.ai.engine import AIEvaluationEngine
from api.ai.hf_grammar import HFGrammarChecker
from api.ai.local_engine import LocalAIEngine
from api.core.config import settings

BACKEND_DIR = Path(__file__).resolve().parents[2]


@lru_cache
def get_ai_engine() -> AIEvaluationEngine:
    return LocalAIEngine(
        grammar=HFGrammarChecker(BACKEND_DIR / settings.grammar_model_path),
        level_model_path=BACKEND_DIR / settings.level_model_path,
    )
