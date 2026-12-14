from functools import lru_cache
from pathlib import Path

from app.ai.engine import AIEvaluationEngine
from app.ai.fallback_engine import FallbackAIEngine
from app.ai.hf_grammar import HFGrammarChecker
from app.ai.local_engine import LocalAIEngine
from app.core.config import settings

BACKEND_DIR = Path(__file__).resolve().parents[2]


@lru_cache
def get_ai_engine() -> AIEvaluationEngine:
    main = LocalAIEngine(
        languagetool_url=settings.languagetool_url,
        level_model_path=BACKEND_DIR / settings.level_model_path,
    )
    if not settings.grammar_backup_enabled:
        return main
    # If LanguageTool is down, the downloaded Hugging Face model checks grammar instead
    backup = HFGrammarChecker(BACKEND_DIR / settings.grammar_backup_model_path)
    return FallbackAIEngine(main, backup)
