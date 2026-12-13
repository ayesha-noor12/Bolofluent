from app.ai.engine import TextIssue

# SRDS Table 5.3 — Decision Table for Writing Issue Type
# R1: spelling or capitalisation      → ERROR (red)    + add to weakness profile
# R2: grammar or wrong-word           → ERROR (red)    + add to weakness profile
# R3: punctuation, style, repetition  → WARNING (amber)

# LanguageTool category  →  our category   (all of these are ERRORS)
ERROR_CATEGORIES = {
    "TYPOS": "spelling",
    "CASING": "capitalisation",
    "GRAMMAR": "grammar",
    "CONFUSED_WORDS": "wrong_word",
}

# LanguageTool category  →  our category   (all of these are WARNINGS)
WARNING_CATEGORIES = {
    "PUNCTUATION": "punctuation",
    "TYPOGRAPHY": "punctuation",
    "STYLE": "style",
    "REDUNDANCY": "style",
    "PLAIN_ENGLISH": "style",
    "REPETITIONS": "repetition",
    "REPETITIONS_STYLE": "repetition",
}


def classify(issue: TextIssue) -> tuple[str, str]:
    """Return (category, severity) for one issue, following Table 5.3."""
    # Repeated words ("fun fun") come from LanguageTool's MISC category,
    # so we recognise them by rule name first.
    if "REPEAT" in issue.rule_id:
        return "repetition", "warning"

    if issue.tool_category in ERROR_CATEGORIES:
        return ERROR_CATEGORIES[issue.tool_category], "error"

    if issue.tool_category in WARNING_CATEGORIES:
        return WARNING_CATEGORIES[issue.tool_category], "warning"

    # Not covered by Table 5.3 → treat as a warning (safe default)
    return "other", "warning"