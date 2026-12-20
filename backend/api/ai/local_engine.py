from pathlib import Path

import joblib

from api.ai.engine import AIEvaluationEngine, AIServiceUnavailable, LevelEstimate, TextIssue
from api.ai.hf_grammar import HFGrammarChecker
from api.ai.level_features import LEVELS, readability_features


class LocalAIEngine(AIEvaluationEngine):
    """The real engine: everything runs on our own server, no outside services.

    Grammar → our T5 grammar model (ml/models/grammar_t5)
    Level   → our scikit-learn level classifier (ml/models/level_classifier.joblib)
    """

    def __init__(self, grammar: HFGrammarChecker, level_model_path: Path):
        self.grammar = grammar
        # Load the trained model ONCE when the app starts (loading is slow, predicting is fast)
        self._level_model = joblib.load(level_model_path) if level_model_path.exists() else None

    # ---------- Grammar (our T5 model) ----------

    async def check_grammar(self, text: str) -> list[TextIssue]:
        if not self.grammar.available:
            raise AIServiceUnavailable(
                "Grammar model not installed. Run: python -m ml.download_grammar_model")
        return await self.grammar.check_async(text)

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
