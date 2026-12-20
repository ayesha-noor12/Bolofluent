from abc import ABC
from dataclasses import dataclass, field


@dataclass
class TextIssue:
    """One mistake found in a text (independent of which AI tool found it)."""
    offset: int                 # position of the first wrong character (0 = first)
    length: int                 # how many characters are wrong
    message: str                # explanation for the learner
    rule_id: str                # the checker's own rule name, e.g. "HE_VERB_AGR"
    tool_category: str          # the checker's own category, e.g. "GRAMMAR"
    replacements: list[str] = field(default_factory=list)   # suggested fixes

@dataclass
class LevelEstimate:
    level: str          # "A1" .. "C1"
    confidence: float   # 0.0 – 1.0 (how sure the model is)
    source: str         # which model answered, e.g. "custom_classifier"

class AIServiceUnavailable(Exception):
    """Raised when an AI service (e.g. the grammar model) cannot be reached."""


class AIEvaluationEngine(ABC):
    """SRDS 4.3.4 / Class diagram: the ONE interface all modules use for AI.
    Modules never call the grammar model, Whisper or the LLM directly.
    Methods not built yet raise NotImplementedError."""

    async def check_grammar(self, text: str) -> list[TextIssue]:
        raise NotImplementedError

    async def estimate_level(self, text: str) -> LevelEstimate:
        raise NotImplementedError

    async def transcribe(self, audio: bytes) -> str:
        raise NotImplementedError      # speaking module (Whisper)

    async def score_pronunciation(self, audio: bytes, text: str) -> dict:
        raise NotImplementedError      # pronunciation module (wav2vec2 + MFA)

    async def evaluate_chat(self, messages: list[dict]) -> dict:
        raise NotImplementedError      # peer module

    async def explain(self, result: dict) -> str:
        raise NotImplementedError      # explainable feedback