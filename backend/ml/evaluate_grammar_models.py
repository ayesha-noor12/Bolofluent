"""STEP 3 - Test the grammar checkers on unseen learner sentences and draw the graphs.

Run from the backend folder (start Docker first, so LanguageTool is included):
    python -m ml.evaluate_grammar_models                  (300 sentences per level)
    python -m ml.evaluate_grammar_models --per-level 50   (quick look)
    python -m ml.evaluate_grammar_models --graphs-only    (redraw from saved results)

How the score works: we list the word changes the human expert made and the word changes
the checker made, then compare the two lists.
    precision = of the checker's changes, how many did the expert make too?
    recall    = of the expert's changes, how many did the checker find?
    F0.5      = both in one number; precision counts more, because telling a learner
                that a correct sentence is wrong is worse than missing a mistake
There is often more than one good correction, but we only have one expert answer, so these
scores are strict. They are our own word-level scores, not the official ERRANT scores:
use them to compare these checkers with each other, not with published papers.
"""
import argparse
import csv
import difflib
import json
import os
import random
import re
import sys
import time
from pathlib import Path

ML_DIR = Path(__file__).resolve().parent
TEST_PATH = ML_DIR / "data" / "grammar" / "test.csv"
MODELS_DIR = ML_DIR / "models"
REPORT_PATH = MODELS_DIR / "grammar_report.json"
GRAPH_PATH = MODELS_DIR / "grammar_report.png"
SAMPLES_PATH = MODELS_DIR / "grammar_samples.csv"
HISTORY_PATH = MODELS_DIR / "grammar_t5_finetuned" / "training_history.json"

PROMPT = "grammar: "
TOKEN = re.compile(r"\w+(?:['’]\w+)*|[^\w\s]")
LEVELS = {"A": "A (beginner)", "B": "B (intermediate)", "C": "C (advanced)"}
COLORS = {"LanguageTool": "#257de0", "Hugging Face (original)": "#f47230", "Our trained model": "#00b894"}
INK, MUTED, GRID = "#191919", "#666666", "#e7e7e7"


# ---------- scoring ----------

def edits(before: str, after: str) -> set:
    """The word changes that turn `before` into `after`."""
    old, new = TOKEN.findall(before), TOKEN.findall(after)
    found = set()
    for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, old, new, autojunk=False).get_opcodes():
        if op == "equal":
            continue
        if op == "replace" and i2 - i1 == j2 - j1:         # word for word: one change per word
            found |= {(i1 + k, i1 + k + 1, (new[j1 + k],)) for k in range(i2 - i1)}
        else:
            found.add((i1, i2, tuple(new[j1:j2])))
    return found


def score(rows: list[dict], answers: list[str]) -> dict:
    right = made = expected = false_alarms = clean = 0
    for row, answer in zip(rows, answers):
        ours, expert = edits(row["wrong"], answer), edits(row["wrong"], row["correct"])
        right, made, expected = right + len(ours & expert), made + len(ours), expected + len(expert)
        if not expert:
            clean += 1
            false_alarms += bool(ours)
    precision = right / made if made else 0.0
    recall = right / expected if expected else 0.0
    f05 = 1.25 * precision * recall / (0.25 * precision + recall) if right else 0.0
    return {"precision": round(precision, 4), "recall": round(recall, 4), "f05": round(f05, 4),
            "false_alarm_rate": round(false_alarms / clean, 4) if clean else 0.0}


# ---------- the checkers ----------

def languagetool(sentences: list[str]) -> list[str]:
    import httpx
    url = os.environ.get("LANGUAGETOOL_URL", "http://localhost:8010").rstrip("/") + "/v2/check"
    fixed = []
    with httpx.Client(timeout=30) as client:
        for text in sentences:
            response = client.post(url, data={"text": text, "language": "en-US"})
            response.raise_for_status()
            limit = len(text)
            # same rule as the app: first suggestion, from the end to the start, skip overlaps
            for match in sorted(response.json()["matches"], key=lambda m: -m["offset"]):
                end = match["offset"] + match["length"]
                if match["replacements"] and end <= limit:
                    text = text[:match["offset"]] + match["replacements"][0]["value"] + text[end:]
                    limit = match["offset"]
            fixed.append(text)
    return fixed


def t5(path: Path, sentences: list[str], batch_size: int = 16) -> list[str]:
    import torch
    from transformers import AutoModelForSeq2SeqLM, AutoTokenizer
    device = "cuda" if torch.cuda.is_available() else "cpu"
    tokenizer = AutoTokenizer.from_pretrained(path)
    model = AutoModelForSeq2SeqLM.from_pretrained(path).to(device).eval()
    order = sorted(range(len(sentences)), key=lambda i: len(sentences[i]))   # similar lengths together
    fixed = [""] * len(sentences)
    for start in range(0, len(order), batch_size):
        part = order[start:start + batch_size]
        inputs = tokenizer([PROMPT + sentences[i] for i in part], return_tensors="pt", padding=True,
                           truncation=True, max_length=256).to(device)
        with torch.no_grad():
            output = model.generate(**inputs, max_new_tokens=256, num_beams=4)   # same as the app
        for i, text in zip(part, tokenizer.batch_decode(output, skip_special_tokens=True)):
            fixed[i] = text
        print(f"\r  {min(start + batch_size, len(order))}/{len(order)}", end="", flush=True)
    print()
    return fixed


# ---------- graphs ----------

def draw(report: dict) -> None:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    import numpy as np

    names = list(report["models"])
    training = report.get("training")
    fig, axes = plt.subplots(1, 3 if training else 2, figsize=(18 if training else 13, 5.4), facecolor="white")

    def style(ax, title):
        ax.set_title(title, loc="left", fontsize=12, color=INK, pad=12)
        ax.grid(axis="y", color=GRID, linewidth=0.8)
        ax.set_axisbelow(True)
        ax.spines[["top", "right", "left"]].set_visible(False)
        ax.tick_params(colors=MUTED, length=0)

    def bars(ax, groups, value, title):
        x, width = np.arange(len(groups)), 0.8 / len(names)
        top = 0
        for i, name in enumerate(names):
            heights = [value(name, group) * 100 for group in groups]
            top = max(top, *heights)
            drawn = ax.bar(x + (i - (len(names) - 1) / 2) * width, heights, width * 0.92,
                           color=COLORS[name], label=name)
            ax.bar_label(drawn, fmt="%.0f%%", padding=2, fontsize=9, color=INK)
        ax.set_ylim(0, min(112, top * 1.2))
        ax.yaxis.set_major_formatter(lambda v, _: f"{v:.0f}%")
        style(ax, title)

    metrics = {"precision": "Precision", "recall": "Recall", "f05": "F0.5",
               "false_alarm_rate": "False alarms\n(lower is better)"}
    bars(axes[0], list(metrics), lambda name, key: report["models"][name]["overall"][key], "Which checker is best?")
    axes[0].set_xticks(range(len(metrics)), metrics.values())
    bars(axes[1], list(LEVELS), lambda name, level: report["models"][name]["by_level"][level]["f05"],
         "F0.5 score by learner level")
    axes[1].set_xticks(range(len(LEVELS)), LEVELS.values())

    if training:
        history = training["history"]
        ax = axes[2]
        ax.plot([h["epoch"] for h in history], [h["validation_loss"] for h in history],
                color="#257de0", marker="o", linewidth=2, label="Validation (unseen) sentences")
        trained = [h for h in history if h["train_loss"] is not None]
        ax.plot([h["epoch"] for h in trained], [h["train_loss"] for h in trained],
                color="#f47230", marker="o", linewidth=2, label="Training sentences")
        ax.set_xticks([h["epoch"] for h in history])
        ax.set_xlabel("Epoch (0 = before training)", color=MUTED)
        ax.legend(frameon=False, fontsize=9, labelcolor=MUTED)
        style(ax, "Training loss (lower is better)")

    handles, labels = axes[0].get_legend_handles_labels()
    fig.suptitle(f"Grammar checkers tested on {report['sentences']} unseen learner sentences",
                 x=0.01, ha="left", fontsize=14, color=INK)
    fig.legend(handles, labels, loc="upper left", bbox_to_anchor=(0.005, 0.945), ncols=3, frameon=False,
               fontsize=10, labelcolor=MUTED)
    fig.tight_layout(w_pad=3, rect=(0, 0, 1, 0.92))
    fig.savefig(GRAPH_PATH, dpi=150)
    plt.close(fig)


def show(report: dict) -> None:
    print(f"\nTested on {report['sentences']} sentences")
    print(f"{'Checker':<26}{'Precision':>11}{'Recall':>9}{'F0.5':>8}{'False alarms':>14}{'Sec/sentence':>14}")
    for name, result in report["models"].items():
        o = result["overall"]
        print(f"{name:<26}{o['precision']:>11.1%}{o['recall']:>9.1%}{o['f05']:>8.1%}"
              f"{o['false_alarm_rate']:>14.1%}{result['seconds_per_sentence']:>14.2f}")
    draw(report)
    print(f"\nGraphs: {GRAPH_PATH}")


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser()
    parser.add_argument("--per-level", type=int, default=300, help="test sentences for each level")
    parser.add_argument("--graphs-only", action="store_true")
    args = parser.parse_args()
    if args.graphs_only:
        return show(json.loads(REPORT_PATH.read_text(encoding="utf8")))

    with open(TEST_PATH, newline="", encoding="utf8") as file:
        everything = list(csv.DictReader(file))
    rows = []
    for level in LEVELS:
        group = [row for row in everything if row["level"] == level]
        rows += random.Random(42).sample(group, min(args.per_level, len(group)))
    sentences = [row["wrong"] for row in rows]

    checkers = {
        "LanguageTool": languagetool,
        "Hugging Face (original)": lambda s: t5(MODELS_DIR / "grammar_t5", s),
        "Our trained model": lambda s: t5(MODELS_DIR / "grammar_t5_finetuned", s),
    }
    report = {"sentences": len(rows), "models": {}}
    answers = {}
    for name, check in checkers.items():
        folder = {"Hugging Face (original)": "grammar_t5", "Our trained model": "grammar_t5_finetuned"}.get(name)
        if folder and not (MODELS_DIR / folder / "config.json").exists():
            print(f"{name}: skipped, ml/models/{folder} does not exist yet")
            continue
        print(f"{name}...")
        started = time.time()
        try:
            answers[name] = check(sentences)
        except Exception as error:
            if name != "LanguageTool":
                raise
            print(f"  skipped, LanguageTool did not answer (is Docker running?): {error}")
            continue
        report["models"][name] = {
            "overall": score(rows, answers[name]),
            "by_level": {level: score(*zip(*[(r, a) for r, a in zip(rows, answers[name]) if r["level"] == level]))
                         for level in LEVELS},
            "seconds_per_sentence": round((time.time() - started) / len(rows), 3),
        }
    if not report["models"]:
        raise SystemExit("No checker could be tested.")
    if "Our trained model" in report["models"] and HISTORY_PATH.exists():
        report["training"] = json.loads(HISTORY_PATH.read_text(encoding="utf8"))

    REPORT_PATH.write_text(json.dumps(report, indent=2), encoding="utf8")
    with open(SAMPLES_PATH, "w", newline="", encoding="utf-8-sig") as file:
        writer = csv.writer(file)
        writer.writerow(["level", "learner wrote", "expert correction", *answers])
        writer.writerows([r["level"], r["wrong"], r["correct"], *fixed] for r, *fixed in zip(rows, *answers.values()))
    show(report)
    print(f"Every sentence with every answer (opens in Excel): {SAMPLES_PATH}")


if __name__ == "__main__":
    main()
