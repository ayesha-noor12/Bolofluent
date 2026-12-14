"""Backup grammar checker: a Hugging Face T5 model that runs on our own server.

Used only when LanguageTool is not reachable (see fallback_engine.py).
Model: vennify/t5-base-grammar-correction (downloaded once into backend/ml/models/grammar_t5).

The model returns a CORRECTED sentence, not a list of mistakes. So we compare the
original and corrected sentence word by word (difflib) and turn every change into a
TextIssue with the same shape LanguageTool gives us. The writing module, weakness
detection and the learning plan therefore work exactly the same with either checker.
"""
import asyncio
import difflib
import re
import threading
from pathlib import Path

from app.ai.engine import AIServiceUnavailable, TextIssue

HUB_MODEL = "vennify/t5-base-grammar-correction"
PROMPT = "grammar: "                 # the prefix this model was trained with

SENTENCE = re.compile(r"[^.!?\n]+[.!?]*")
TOKEN = re.compile(r"\S+")
WORD_CHARS = re.compile(r"[^\w']")


# ---------- Turning a correction into issues (pure function, easy to test) ----------

def _bare(token: str) -> str:
    """The word without punctuation, e.g. 'day.' -> 'day'."""
    return WORD_CHARS.sub("", token)


def _category(old: str, new: str) -> tuple[str, str, str]:
    """Return (LanguageTool-style category, rule id, message) for one change."""
    old_w, new_w = _bare(old), _bare(new)
    if old_w and old_w.lower() == new_w.lower() and old_w != new_w:
        return "CASING", "HF_CASING", "Use a capital letter here."
    single_words = " " not in old.strip() and " " not in new.strip()
    if (single_words and old_w and new_w and old_w.lower() != new_w.lower()
            and difflib.SequenceMatcher(None, old_w.lower(), new_w.lower()).ratio() >= 0.75):
        return "TYPOS", "HF_SPELLING", f"Possible spelling mistake. Did you mean '{new_w}'?"
    if old_w == new_w:
        return "PUNCTUATION", "HF_PUNCTUATION", "Check the punctuation here."
    return "GRAMMAR", "HF_GRAMMAR", f"This may be incorrect. Try: '{new.strip()}'."


def issues_from_correction(original: str, corrected: str, base_offset: int = 0) -> list[TextIssue]:
    """Compare a sentence with its corrected version and list every change as an issue.

    Offsets point into the ORIGINAL text (base_offset = where the sentence starts).
    """
    old_tokens = list(TOKEN.finditer(original))
    new_tokens = [m.group() for m in TOKEN.finditer(corrected)]
    old_words = [m.group() for m in old_tokens]

    issues: list[TextIssue] = []
    matcher = difflib.SequenceMatcher(None, old_words, new_tokens, autojunk=False)
    for op, i1, i2, j1, j2 in matcher.get_opcodes():
        if op == "equal":
            continue
        inserted = " ".join(new_tokens[j1:j2])

        if op == "insert":
            # Nothing to underline in the original: attach the insertion to a neighbour word
            if i1 > 0:
                anchor = old_tokens[i1 - 1]
                start, end, old, new = anchor.start(), anchor.end(), anchor.group(), f"{anchor.group()} {inserted}"
            elif old_tokens:
                anchor = old_tokens[0]
                start, end, old, new = anchor.start(), anchor.end(), anchor.group(), f"{inserted} {anchor.group()}"
            else:
                continue
            category, rule, _ = "GRAMMAR", "HF_MISSING_WORD", ""
            message = f"A word may be missing. Try: '{new}'."
        else:
            start, end = old_tokens[i1].start(), old_tokens[i2 - 1].end()
            old = original[start:end]
            if op == "delete":
                # also remove the space after the deleted words, so no double space is left
                end = old_tokens[i2].start() if i2 < len(old_tokens) else end
                new = ""
                category, rule, message = "GRAMMAR", "HF_EXTRA_WORD", f"'{old.strip()}' is not needed here."
            else:                                          # replace
                issues.extend(_split_replace(old_tokens[i1:i2], new_tokens[j1:j2], original, base_offset))
                continue

        issues.append(TextIssue(
            offset=base_offset + start, length=end - start, message=message,
            rule_id=rule, tool_category=category, replacements=[new],
        ))
    return issues


def _issue(start: int, end: int, old: str, new: str, base_offset: int) -> TextIssue:
    category, rule, message = _category(old, new)
    return TextIssue(offset=base_offset + start, length=end - start, message=message,
                     rule_id=rule, tool_category=category, replacements=[new])


def _split_replace(old_tokens, new_words: list[str], original: str, base_offset: int) -> list[TextIssue]:
    """Split one changed group into smaller, clearer issues.

    - same number of words -> one issue per changed word ("freind" -> "friend" = spelling)
    - otherwise a word that only changed case at the start/end is its own issue
      ("i has" -> "I" = capital letter + grammar), the rest stays one grammar issue.
    """
    if len(old_tokens) == len(new_words):
        return [_issue(t.start(), t.end(), t.group(), w, base_offset)
                for t, w in zip(old_tokens, new_words) if t.group() != w]

    whole = _issue(old_tokens[0].start(), old_tokens[-1].end(),
                   original[old_tokens[0].start():old_tokens[-1].end()], " ".join(new_words), base_offset)
    issues: list[TextIssue] = []
    old_tokens, new_words = list(old_tokens), list(new_words)
    for at in (0, -1):                    # peel a case-only change off the front, then the back
        if old_tokens and new_words and len(old_tokens) > 1 and len(new_words) >= 1:
            t, w = old_tokens[at], new_words[at]
            if _bare(t.group()).lower() == _bare(w).lower() and _bare(w):
                if t.group() != w:
                    issues.append(_issue(t.start(), t.end(), t.group(), w, base_offset))
                old_tokens.pop(at)
                new_words.pop(at)
    if old_tokens:
        start, end = old_tokens[0].start(), old_tokens[-1].end()
        old = original[start:end]
        if new_words:
            issues.append(_issue(start, end, old, " ".join(new_words), base_offset))
        else:                             # everything left was removed
            issues.append(TextIssue(offset=base_offset + start, length=end - start + 1 if end < len(original) and original[end] == " " else end - start,
                                    message=f"'{old}' is not needed here.", rule_id="HF_EXTRA_WORD",
                                    tool_category="GRAMMAR", replacements=[""]))
    elif new_words:                       # only additions left: keep the whole group as one issue
        return [whole]
    return sorted(issues, key=lambda i: i.offset)


# ---------- The model ----------

class HFGrammarChecker:
    """Loads the T5 model the first time it is needed (loading takes a few seconds)."""

    def __init__(self, model_path: Path, allow_download: bool = False):
        self._path = model_path
        self._allow_download = allow_download
        self._model = None
        self._tokenizer = None
        self._lock = threading.Lock()

    @property
    def available(self) -> bool:
        """Can we use it? (installed libraries + downloaded model, or permission to download)."""
        try:
            import torch  # noqa: F401   (fails on Windows without the Visual C++ Redistributable)
            import transformers  # noqa: F401
        except (ImportError, OSError):
            return False
        return self._allow_download or (self._path / "config.json").exists()

    def _load(self):
        with self._lock:
            if self._model is None:
                from transformers import AutoModelForSeq2SeqLM, AutoTokenizer
                source = str(self._path) if (self._path / "config.json").exists() else HUB_MODEL
                self._tokenizer = AutoTokenizer.from_pretrained(source)
                self._model = AutoModelForSeq2SeqLM.from_pretrained(source)
                self._model.eval()
        return self._model, self._tokenizer

    def _correct_sentences(self, sentences: list[str]) -> list[str]:
        import torch
        model, tokenizer = self._load()
        inputs = tokenizer([PROMPT + s for s in sentences], return_tensors="pt",
                           padding=True, truncation=True, max_length=256)
        with torch.no_grad():
            outputs = model.generate(**inputs, max_new_tokens=256, num_beams=4)
        return tokenizer.batch_decode(outputs, skip_special_tokens=True)

    def check(self, text: str) -> list[TextIssue]:
        spans = [m for m in SENTENCE.finditer(text) if m.group().strip()]
        if not spans:
            return []
        try:
            corrected = self._correct_sentences([m.group().strip() for m in spans])
        except Exception as error:                       # model missing, out of memory...
            raise AIServiceUnavailable(f"Backup grammar model failed: {error}") from error

        issues: list[TextIssue] = []
        for match, fixed in zip(spans, corrected):
            sentence = match.group()
            lead = len(sentence) - len(sentence.lstrip())
            issues.extend(issues_from_correction(sentence.strip(), fixed, match.start() + lead))
        return issues

    async def check_async(self, text: str) -> list[TextIssue]:
        # The model is slow-ish CPU work: run it in a thread so the server stays responsive
        return await asyncio.to_thread(self.check, text)
