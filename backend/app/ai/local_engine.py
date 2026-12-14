from pathlib import Path

import httpx
import joblib

from app.ai.engine import AIEvaluationEngine, AIServiceUnavailable, LevelEstimate, TextIssue
from app.ai.level_features import LEVELS, readability_features


class LocalAIEngine(AIEvaluationEngine):
    """The real engine: uses our self-hosted AI services."""

    def __init__(self, languagetool_url: str, level_model_path: Path):
        self._check_url = languagetool_url.rstrip("/") + "/v2/check"
        # Load the trained model ONCE when the app starts (loading is slow, predicting is fast)
        self._level_model = joblib.load(level_model_path) if level_model_path.exists() else None

    # ---------- Grammar (LanguageTool) ----------

    async def check_grammar(self, text: str) -> list[TextIssue]:
        form = {"text": text, "language": "en-US"}

        # Try up to 2 times (a short network hiccup should not fail the learner)
        for attempt in (1, 2):
            try:
                async with httpx.AsyncClient(timeout=10) as client:
                    response = await client.post(self._check_url, data=form)
                    response.raise_for_status()      # 4xx/5xx → error
                return self._to_issues(response.json())
            except httpx.HTTPError:
                if attempt == 2:
                    raise AIServiceUnavailable("LanguageTool is not reachable")

    # LanguageTool files some capital-letter rules under TYPOS (spelling), e.g. "i" -> "I".
    # For learners that is a capital-letter mistake, so we move them to CASING.
    CASING_RULES = {"I_LOWERCASE", "EN_I_LOWERCASE", "LC_AFTER_PERIOD"}

    @staticmethod
    def _category(rule: dict) -> str:
        if rule["id"] in LocalAIEngine.CASING_RULES:
            return "CASING"
        return rule["category"]["id"]

    @staticmethod
    def _to_issues(data: dict) -> list[TextIssue]:
        """Convert LanguageTool's JSON into our TextIssue objects."""
        issues = []
        for match in data.get("matches", []):
            issues.append(
                TextIssue(
                    offset=match["offset"],
                    length=match["length"],
                    message=match["message"],
                    rule_id=match["rule"]["id"],
                    tool_category=LocalAIEngine._category(match["rule"]),
                    replacements=[r["value"] for r in match.get("replacements", [])][:3],
                )
            )
        return issues

    # ---------- Level (our scikit-learn classifier) ----------

    async def estimate_level(self, text: str) -> LevelEstimate:
        if self._level_model is None:
            return self._rule_based_level(text)

        probabilities = self._level_model.predict_proba([text])[0]
        best = int(probabilities.argmax())
        return LevelEstimate(
            level=str(self._level_model.classes_[best]),
            confidence=round(float(probabilities[best]), 3),
            source="custom_classifier",
        )

    @staticmethod
    def _rule_based_level(text: str) -> LevelEstimate:
        """Simple backup if the model file is missing: longer sentences/words → higher level."""
        avg_sentence, avg_word, _, _ = readability_features([text])[0]
        difficulty = avg_sentence / 25 + (avg_word - 3.5) / 3        # rough 0..~2 score
        index = max(0, min(len(LEVELS) - 1, int(difficulty * 2.5)))
        return LevelEstimate(level=LEVELS[index], confidence=0.3, source="rule_based_backup")