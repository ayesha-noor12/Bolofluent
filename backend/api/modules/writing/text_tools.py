import re

from api.modules.writing.schemas import IssueOut

# A "word" = letters, digits or apostrophes together (so "don't" is one word,
# and a lone "," is not counted as a word).
WORD_PATTERN = re.compile(r"[A-Za-z0-9']+")


def count_words(text: str) -> int:
    return len(WORD_PATTERN.findall(text))


def build_corrected_text(text: str, issues: list[IssueOut]) -> str:
    """Apply each issue's suggested fix to the text.

    We go from the END of the text to the START. Changing a later part
    does not move the positions (offsets) of earlier parts, so every
    offset stays correct. If two issues overlap, we keep only the later one.
    """
    result = text
    last_fixed_start = len(text)      # start of the most recently applied fix

    for issue in sorted(issues, key=lambda i: i.offset, reverse=True):
        if issue.suggestion is None:
            continue                  # nothing to apply
        end = issue.offset + issue.length
        if end > last_fixed_start:
            continue                  # overlaps a fix we already applied → skip
        result = result[: issue.offset] + issue.suggestion + result[end:]
        last_fixed_start = issue.offset

    return result


def calculate_score(
    word_count: int,
    error_count: int,
    warning_count: int,
    error_weight: float,
    warning_weight: float,
) -> int:
    """Score 0–100.

    score = 100 − (error_weight × errors + warning_weight × warnings) × (100 / words)

    "× (100 / words)" turns mistakes into "mistakes per 100 words",
    so a long text is not punished just for being long.
    """
    if word_count == 0:
        return 0
    penalty = (error_weight * error_count + warning_weight * warning_count) * (100 / word_count)
    score = 100 - penalty
    return round(max(0, min(100, score)))     # keep it between 0 and 100