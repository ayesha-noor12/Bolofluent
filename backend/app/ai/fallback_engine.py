import logging

from app.ai.engine import AIEvaluationEngine, AIServiceUnavailable, LevelEstimate, TextIssue
from app.ai.hf_grammar import HFGrammarChecker

logger = logging.getLogger("app.ai")


class FallbackAIEngine(AIEvaluationEngine):
    """LanguageTool first; if it is down, the self-hosted Hugging Face model takes over.

    Everything else (level estimation, and later speech etc.) goes to the main engine.
    """

    def __init__(self, main: AIEvaluationEngine, backup: HFGrammarChecker):
        self.main = main
        self.backup = backup
        self.last_grammar_source = "languagetool"     # shown in /health

    async def check_grammar(self, text: str) -> list[TextIssue]:
        try:
            issues = await self.main.check_grammar(text)
            self.last_grammar_source = "languagetool"
            return issues
        except AIServiceUnavailable:
            if not self.backup.available:
                raise
            logger.warning("LanguageTool unreachable; using the Hugging Face backup model")
            issues = await self.backup.check_async(text)
            self.last_grammar_source = "huggingface_backup"
            return issues

    async def estimate_level(self, text: str) -> LevelEstimate:
        return await self.main.estimate_level(text)
