"""Show the writing level classifier's results: prints the numbers and draws graphs.

Run from the backend folder:
    python -m ml.show_model_report              (saves the graphs and opens them)
    python -m ml.show_model_report --no-open    (only saves them)

It reads the results SAVED by ml/train_level_classifier.py; it does not train again,
so the dataset is not needed.
"""
import argparse
import json
import os
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.colors import LinearSegmentedColormap

MODELS_DIR = Path(__file__).resolve().parent / "models"
REPORT_PATH = MODELS_DIR / "level_classifier_report.json"
GRAPH_PATH = MODELS_DIR / "level_classifier_report.png"

INK, MUTED, GRID = "#191919", "#666666", "#e7e7e7"
BLUE, ORANGE = "#257de0", "#f47230"
BLUES = LinearSegmentedColormap.from_list("blues", ["#ffffff", "#84b9f3", "#257de0", "#0e3d7e"])
METRICS = [("accuracy", "Accuracy"), ("macro_f1", "Macro F1"), ("adjacent_accuracy", "Within one level")]


def per_level(matrix: np.ndarray):
    """Precision, recall and F1 of each level (rows = true, columns = predicted)."""
    correct = np.diag(matrix).astype(float)
    predicted, actual = matrix.sum(axis=0), matrix.sum(axis=1)
    precision = np.divide(correct, predicted, out=np.zeros_like(correct), where=predicted > 0)
    recall = np.divide(correct, actual, out=np.zeros_like(correct), where=actual > 0)
    total = precision + recall
    f1 = np.divide(2 * precision * recall, total, out=np.zeros_like(correct), where=total > 0)
    return precision, recall, f1


def grouped_bars(ax, groups, series, title):
    width, x = 0.36, np.arange(len(groups))
    for i, (name, values, color) in enumerate(series):
        bars = ax.bar(x + (i - 0.5) * (width + 0.03), np.array(values) * 100, width, label=name, color=color)
        ax.bar_label(bars, fmt="%.0f%%", padding=2, fontsize=9, color=INK)
    ax.set_xticks(x, groups)
    ax.set_ylim(0, 112)
    ax.set_yticks(range(0, 101, 20), [f"{v}%" for v in range(0, 101, 20)])
    ax.set_title(title, loc="left", fontsize=12, color=INK, pad=32)
    ax.grid(axis="y", color=GRID, linewidth=0.8)
    ax.set_axisbelow(True)
    ax.spines[["top", "right", "left"]].set_visible(False)
    ax.tick_params(colors=MUTED, length=0)
    ax.legend(loc="lower left", bbox_to_anchor=(0, 1.0), ncols=2, frameon=False, fontsize=9, labelcolor=MUTED)


def draw(report: dict, levels: list[str], matrix: np.ndarray, precision, recall) -> None:
    fig, (left, middle, right) = plt.subplots(1, 3, figsize=(17, 5.4), facecolor="white")

    grouped_bars(left, [label for _, label in METRICS], [
        (name.replace("_", " ").title().replace("Svm", "SVM"), [scores[key] for key, _ in METRICS], color)
        for (name, scores), color in zip(report["results"].items(), (BLUE, ORANGE))
    ], "Model comparison")

    grouped_bars(middle, levels, [("Precision", precision, BLUE), ("Recall", recall, ORANGE)],
                 "Best model: results for each level")

    right.imshow(matrix, cmap=BLUES, vmin=0)
    for row in range(len(levels)):
        for col in range(len(levels)):
            value = matrix[row, col]
            right.text(col, row, value, ha="center", va="center", fontsize=11,
                       color="white" if value > matrix.max() * 0.45 else INK)
    right.set_xticks(range(len(levels)), levels)
    right.set_yticks(range(len(levels)), levels)
    right.set_xlabel("Level the model predicted", color=MUTED)
    right.set_ylabel("True level", color=MUTED)
    right.set_title("Best model: confusion matrix (number of texts)", loc="left", fontsize=12, color=INK, pad=12)
    right.tick_params(colors=MUTED, length=0)
    right.spines[:].set_visible(False)

    fig.suptitle(f"Writing level classifier: tested on {report['test_size']} texts it had never seen",
                 x=0.01, ha="left", fontsize=14, color=INK)
    fig.tight_layout(w_pad=3)
    fig.savefig(GRAPH_PATH, dpi=150)
    plt.close(fig)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--no-open", action="store_true", help="save the graphs without opening them")
    args = parser.parse_args()

    report = json.loads(REPORT_PATH.read_text(encoding="utf8"))
    levels = report["confusion_matrix"]["labels"]
    matrix = np.array(report["confusion_matrix"]["matrix"])
    precision, recall, f1 = per_level(matrix)

    print(f"Trained on {report['train_size']} texts, tested on {report['test_size']} texts\n")
    print(f"{'Model':<22}" + "".join(f"{label:>18}" for _, label in METRICS))
    for name, scores in report["results"].items():
        print(f"{name:<22}" + "".join(f"{scores[key]:>18.1%}" for key, _ in METRICS))
    print(f"\nBest model: {report['best_model']}")
    print(f"SRDS target (at least 70% accuracy) met: {'yes' if report['srds_target_met'] else 'no'}\n")
    print(f"{'Level':<8}{'Precision':>11}{'Recall':>11}{'F1':>11}{'Texts':>8}")
    for i, level in enumerate(levels):
        print(f"{level:<8}{precision[i]:>11.1%}{recall[i]:>11.1%}{f1[i]:>11.1%}{matrix[i].sum():>8}")

    draw(report, levels, matrix, precision, recall)
    print(f"\nGraphs saved to {GRAPH_PATH}")
    if not args.no_open and hasattr(os, "startfile"):
        os.startfile(GRAPH_PATH)


if __name__ == "__main__":
    main()
