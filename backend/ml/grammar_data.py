"""STEP 1 - Prepare the data for the grammar model (LLM) training.

    python ml/grammar_data.py

Downloads the Cambridge Write & Improve corpus (W&I+LOCNESS v2.1): real texts by English
learners, corrected by human experts. Non-commercial research/education use only. Cite:
Yannakoudakis et al. (2018), Applied Measurement in Education, 31:3, 251-267.

Output in ml/data/grammar/: train.csv, validation.csv, test.csv (wrong, correct, level).
- test       = the corpus's official "dev" essays. NEVER used in training.
- validation = 5% of the training ESSAYS (whole essays, so no essay is in two files).
"""
import csv
import io
import json
import random
import re
import tarfile
import urllib.request
from pathlib import Path

URL = "https://www.cl.cam.ac.uk/research/nl/bea2019st/data/wi+locness_v2.1.bea19.tar.gz"
DATA_DIR = Path(__file__).resolve().parent / "data" / "grammar"
LEVELS = "ABC"                                   # A = beginner, B = intermediate, C = advanced
BOUNDARY = re.compile(r"(?<=[.!?])\s+|\s*\n\s*")  # where one sentence ends and the next starts
MAX_WORDS = 60


def sentence_pairs(essay: dict) -> list[tuple[str, str]]:
    """Cut an essay into (wrong sentence, corrected sentence) pairs.

    The corpus stores edits as [start, end, replacement] positions in the essay."""
    text = essay["text"]
    edits = sorted(essay["edits"][0][1], key=lambda e: (e[0], e[1]))

    # Cut at sentence ends, but never in the middle of an edit
    cuts = [(0, 0)]
    for match in BOUNDARY.finditer(text):
        if not any(start < match.end() and end > match.start() for start, end, _ in edits):
            cuts.append(match.span())
    cuts.append((len(text), len(text)))

    pairs = []
    for (_, begin), (finish, _) in zip(cuts, cuts[1:]):
        inside = [e for e in edits if begin <= e[0] and e[1] <= finish]
        if any(replacement is None for _, _, replacement in inside):
            continue                             # the expert marked an error but gave no correction
        wrong = text[begin:finish]
        correct = wrong
        for start, end, replacement in reversed(inside):
            correct = correct[:start - begin] + replacement + correct[end - begin:]
        wrong, correct = " ".join(wrong.split()), " ".join(correct.split())
        if 2 <= len(wrong.split()) <= MAX_WORDS and correct:
            pairs.append((wrong, correct))
    return pairs


def save(name: str, rows: list[tuple[str, str, str]]) -> None:
    with open(DATA_DIR / f"{name}.csv", "w", newline="", encoding="utf8") as file:
        writer = csv.writer(file)
        writer.writerow(["wrong", "correct", "level"])
        writer.writerows(rows)
    with_errors = sum(wrong != correct for wrong, correct, _ in rows)
    print(f"{name:<11}{len(rows):>7} sentences, {with_errors / len(rows):.0%} contain mistakes")


def main() -> None:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    print("Downloading the learner corpus (6 MB)...")
    with urllib.request.urlopen(URL, timeout=120) as response:
        archive = tarfile.open(fileobj=io.BytesIO(response.read()), mode="r:gz")

    def essays(level: str, part: str) -> list[dict]:
        lines = archive.extractfile(f"wi+locness/json/{level}.{part}.json").read().decode("utf8")
        return [json.loads(line) for line in lines.splitlines() if line.strip()]

    rows: dict[str, list] = {"train": [], "validation": [], "test": []}
    rng = random.Random(42)
    for level in LEVELS:
        training = essays(level, "train")
        rng.shuffle(training)
        held_out = len(training) // 20
        for name, group in (("validation", training[:held_out]), ("train", training[held_out:]),
                            ("test", essays(level, "dev"))):
            rows[name] += [(wrong, correct, level) for essay in group
                           for wrong, correct in sentence_pairs(essay)]

    # A short sentence such as "Dear Sir," can appear in many essays: keep test sentences unseen
    test_sentences = {wrong for wrong, _, _ in rows["test"]}
    for name in ("train", "validation"):
        rows[name] = [row for row in rows[name] if row[0] not in test_sentences]
    for name, data in rows.items():
        save(name, data)
    print(f"Saved in {DATA_DIR}")


if __name__ == "__main__":
    main()
