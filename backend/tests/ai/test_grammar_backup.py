import asyncio

import pytest

from app.ai.engine import AIEvaluationEngine, AIServiceUnavailable, LevelEstimate, TextIssue
from app.ai.fallback_engine import FallbackAIEngine
from app.ai.hf_grammar import issues_from_correction
from app.modules.writing.issue_rules import classify


def apply(text, issues):
    """Apply suggestions from the end, like the writing module does."""
    for issue in sorted(issues, key=lambda i: i.offset, reverse=True):
        text = text[:issue.offset] + issue.replacements[0] + text[issue.offset + issue.length:]
    return text


# ---------- turning a corrected sentence into issues ----------

def test_grammar_spelling_and_capital_letters_are_found():
    original = "i has went to school with my freind."
    corrected = "I went to school with my friend."
    issues = issues_from_correction(original, corrected)

    categories = sorted(classify(i)[0] for i in issues)
    assert categories == ["capitalisation", "grammar", "spelling"]
    assert apply(original, issues) == corrected
    assert all(classify(i)[1] == "error" for i in issues)       # all feed the weakness profile


def test_offsets_point_into_the_full_text():
    text = "It was fine. me and him goes home."
    start = text.index("me")
    issues = issues_from_correction(text[start:], "He and I go home.", base_offset=start)
    assert all(i.offset >= start for i in issues)
    assert apply(text, issues) == "It was fine. He and I go home."


def test_missing_word_is_inserted():
    issues = issues_from_correction("She going to school.", "She is going to school.")
    assert len(issues) == 1
    assert issues[0].replacements == ["She is"]


def test_correct_sentence_has_no_issues():
    assert issues_from_correction("I like football.", "I like football.") == []


# ---------- switching to the backup ----------

class DownEngine(AIEvaluationEngine):
    async def check_grammar(self, text):
        raise AIServiceUnavailable("down")

    async def estimate_level(self, text):
        return LevelEstimate("A2", 0.9, "fake")


class UpEngine(DownEngine):
    async def check_grammar(self, text):
        return [TextIssue(0, 1, "Capital I", "LT", "CASING", ["I"])]


class FakeBackup:
    def __init__(self, available=True):
        self.available = available
        self.calls = 0

    async def check_async(self, text):
        self.calls += 1
        return [TextIssue(0, 1, "from backup", "HF_CASING", "CASING", ["I"])]


def test_backup_used_when_languagetool_is_down():
    backup = FakeBackup()
    engine = FallbackAIEngine(DownEngine(), backup)
    issues = asyncio.run(engine.check_grammar("i am here"))
    assert issues[0].message == "from backup"
    assert engine.last_grammar_source == "huggingface_backup"


def test_backup_not_used_when_languagetool_works():
    backup = FakeBackup()
    engine = FallbackAIEngine(UpEngine(), backup)
    asyncio.run(engine.check_grammar("i am here"))
    assert backup.calls == 0
    assert engine.last_grammar_source == "languagetool"


def test_error_if_both_are_unavailable():
    engine = FallbackAIEngine(DownEngine(), FakeBackup(available=False))
    with pytest.raises(AIServiceUnavailable):
        asyncio.run(engine.check_grammar("i am here"))


def test_level_still_comes_from_main_engine():
    engine = FallbackAIEngine(DownEngine(), FakeBackup())
    assert asyncio.run(engine.estimate_level("text")).source == "fake"


# ---------- LanguageTool category fix ----------

def test_lowercase_i_counts_as_capital_letter_not_spelling():
    from app.ai.local_engine import LocalAIEngine
    data = {"matches": [
        {"offset": 0, "length": 1, "message": "Use I", "replacements": [{"value": "I"}],
         "rule": {"id": "I_LOWERCASE", "category": {"id": "TYPOS"}}},
        {"offset": 5, "length": 6, "message": "Spelling", "replacements": [{"value": "friend"}],
         "rule": {"id": "MORFOLOGIK_RULE_EN_US", "category": {"id": "TYPOS"}}},
    ]}
    first, second = LocalAIEngine._to_issues(data)
    assert classify(first)[0] == "capitalisation"
    assert classify(second)[0] == "spelling"
