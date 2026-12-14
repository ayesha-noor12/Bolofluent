import asyncio

import pytest

from app.ai.engine import AIEvaluationEngine, LevelEstimate, TextIssue
from app.modules.writing.service import WritingValidationError, check_text

LONG_TEXT = "i has went to school yesterday and " + "it was a good day for me. " * 6


class FakeEngine(AIEvaluationEngine):
    """Pretends to be the AI engine, so the test needs no LanguageTool and no model."""

    async def check_grammar(self, text: str) -> list[TextIssue]:
        return [
            TextIssue(offset=0, length=1, message="Capital I", rule_id="I_LOWERCASE",
                      tool_category="CASING", replacements=["I"]),
            TextIssue(offset=2, length=8, message="Wrong verb", rule_id="HAVE_PART_AGREEMENT",
                      tool_category="GRAMMAR", replacements=["went"]),
        ]

    async def estimate_level(self, text: str) -> LevelEstimate:
        return LevelEstimate(level="A2", confidence=0.9, source="fake")


def test_service_combines_issues_score_correction_and_level():
    result = asyncio.run(check_text(LONG_TEXT, FakeEngine()))
    assert result.error_count == 2
    assert result.warning_count == 0
    assert result.corrected_text.startswith("I went to school")
    assert result.estimated_level == "A2"
    assert 0 <= result.score <= 100


def test_service_rejects_short_text():
    with pytest.raises(WritingValidationError):
        asyncio.run(check_text("too short", FakeEngine()))