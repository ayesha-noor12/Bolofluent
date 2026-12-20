import asyncio
from pathlib import Path

import pytest

from api.ai.engine import AIServiceUnavailable, TextIssue
from api.ai.local_engine import LocalAIEngine
from api.ai.hf_grammar import issues_from_correction
from api.modules.writing.issue_rules import classify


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


# ---------- the engine uses our T5 model ----------

class FakeGrammar:
    def __init__(self, available=True):
        self.available = available

    async def check_async(self, text):
        return [TextIssue(0, 1, "Use a capital letter here.", "HF_CASING", "CASING", ["I"])]


def make_engine(grammar):
    return LocalAIEngine(grammar=grammar, level_model_path=Path("does-not-exist.joblib"))


def test_grammar_comes_from_the_t5_model():
    issues = asyncio.run(make_engine(FakeGrammar()).check_grammar("i am here"))
    assert issues[0].rule_id == "HF_CASING"
    assert classify(issues[0])[0] == "capitalisation"


def test_clear_error_if_model_not_downloaded():
    with pytest.raises(AIServiceUnavailable):
        asyncio.run(make_engine(FakeGrammar(available=False)).check_grammar("i am here"))


def test_level_still_works_without_level_model_file():
    level = asyncio.run(make_engine(FakeGrammar()).estimate_level("I like my cat. It is small."))
    assert level.source == "rule_based_backup"
