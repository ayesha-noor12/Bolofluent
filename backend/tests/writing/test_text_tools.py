from app.modules.writing.schemas import IssueOut
from app.modules.writing.text_tools import build_corrected_text, calculate_score, count_words


def make_issue(offset: int, length: int, suggestion: str | None) -> IssueOut:
    """Small helper to create a fake issue for tests."""
    return IssueOut(
        offset=offset, length=length, category="grammar",
        severity="error", message="test", suggestion=suggestion,
    )


# ---------- count_words ----------

def test_count_words_ignores_lone_punctuation():
    assert count_words("Hello , world !") == 2


def test_count_words_keeps_apostrophes():
    assert count_words("I don't know") == 3


# ---------- build_corrected_text ----------

def test_corrected_text_applies_all_fixes():
    text = "i has went home"
    issues = [
        make_issue(0, 1, "I"),          # "i"        → "I"
        make_issue(2, 8, "went"),       # "has went" → "went"
    ]
    assert build_corrected_text(text, issues) == "I went home"


def test_corrected_text_skips_issue_without_suggestion():
    assert build_corrected_text("hello", [make_issue(0, 5, None)]) == "hello"


def test_corrected_text_skips_overlapping_fix():
    text = "abcdef"
    issues = [
        make_issue(2, 3, "X"),          # "cde" → "X"   (applied, it's later)
        make_issue(1, 2, "Y"),          # "bc"  overlaps "cde" → skipped
    ]
    assert build_corrected_text(text, issues) == "abXf"


# ---------- calculate_score ----------

def test_score_is_100_without_mistakes():
    assert calculate_score(50, 0, 0, 5.0, 2.0) == 100


def test_score_example_from_viva_notes():
    # (5×2 + 2×1) × (100/50) = 24 → 100 − 24 = 76
    assert calculate_score(50, 2, 1, 5.0, 2.0) == 76


def test_score_never_below_zero():
    assert calculate_score(30, 100, 100, 5.0, 2.0) == 0