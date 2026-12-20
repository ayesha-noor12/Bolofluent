"""Train the writing level classifier (SRDS 3.3.3, target ≥70% accuracy — SRDS 4.3.3).

Run from the backend folder:
    python -m ml.train_level_classifier --data ml/models/data/cefr_leveled_texts.csv
"""
import argparse
import json
import sys
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
from sklearn.calibration import CalibratedClassifierCV
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix, f1_score
from sklearn.model_selection import train_test_split
from sklearn.svm import LinearSVC

from api.ai.level_features import LEVELS, build_pipeline

ML_DIR = Path(__file__).resolve().parent
MODEL_PATH = ML_DIR / "models" / "level_classifier.joblib"
REPORT_PATH = ML_DIR / "models" / "level_classifier_report.json"
TEST_SPLIT_PATH = ML_DIR / "data" / "test_split.csv"     # reused in 12B to compare models fairly


def load_data(path: str, text_col: str, label_col: str) -> pd.DataFrame:
    df = pd.read_csv(path)
    df = df[[text_col, label_col]].dropna()
    df.columns = ["text", "label"]
    df["text"] = df["text"].astype(str).str.strip()
    df["label"] = df["label"].astype(str).str.strip().str.upper().replace({"C2": "C1"})
    df = df[df["label"].isin(LEVELS) & (df["text"].str.len() > 0)]
    return df.drop_duplicates(subset="text").reset_index(drop=True)


def adjacent_accuracy(y_true, y_pred) -> float:
    """Share of predictions that are correct OR only one level away (e.g. B1 vs B2)."""
    index = {level: i for i, level in enumerate(LEVELS)}
    return float(np.mean([abs(index[t] - index[p]) <= 1 for t, p in zip(y_true, y_pred)]))


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")       # Windows cannot always print symbols like ≥
    TEST_SPLIT_PATH.parent.mkdir(parents=True, exist_ok=True)

    parser = argparse.ArgumentParser()
    parser.add_argument("--data", required=True)
    parser.add_argument("--text-col", default="text")
    parser.add_argument("--label-col", default="label")
    args = parser.parse_args()

    df = load_data(args.data, args.text_col, args.label_col)
    print(f"Texts after cleaning: {len(df)}")
    print("Texts per level:\n", df["label"].value_counts().reindex(LEVELS), "\n")

    # 80% to learn from, 20% kept hidden to test on. stratify = same level mix in both.
    train_df, test_df = train_test_split(
        df, test_size=0.2, stratify=df["label"], random_state=42
    )
    test_df.to_csv(TEST_SPLIT_PATH, index=False)

    candidates = {
        "logistic_regression": LogisticRegression(max_iter=3000, class_weight="balanced"),
        "linear_svm": CalibratedClassifierCV(LinearSVC(class_weight="balanced"), cv=3),
    }

    results = {}
    trained = {}
    for name, model in candidates.items():
        pipeline = build_pipeline(model)
        pipeline.fit(train_df["text"], train_df["label"])
        predictions = pipeline.predict(test_df["text"])

        results[name] = {
            "accuracy": round(accuracy_score(test_df["label"], predictions), 4),
            "macro_f1": round(f1_score(test_df["label"], predictions, average="macro"), 4),
            "adjacent_accuracy": round(adjacent_accuracy(test_df["label"], predictions), 4),
        }
        trained[name] = (pipeline, predictions)
        print(f"{name}: {results[name]}")

    # Keep the model with the best accuracy
    best_name = max(results, key=lambda n: results[n]["accuracy"])
    best_pipeline, best_predictions = trained[best_name]

    print(f"\nBest model: {best_name}")
    print(classification_report(test_df["label"], best_predictions, labels=LEVELS))
    matrix = confusion_matrix(test_df["label"], best_predictions, labels=LEVELS)
    print("Confusion matrix (rows = true level, columns = predicted level):")
    print(pd.DataFrame(matrix, index=LEVELS, columns=LEVELS))

    target_met = results[best_name]["accuracy"] >= 0.70
    print(f"\nSRDS target (≥70% accuracy) met: {target_met}")

    MODEL_PATH.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(best_pipeline, MODEL_PATH)
    REPORT_PATH.write_text(json.dumps({
        "best_model": best_name,
        "results": results,
        "srds_target_met": target_met,
        "train_size": len(train_df),
        "test_size": len(test_df),
        "confusion_matrix": {"labels": LEVELS, "matrix": matrix.tolist()},
    }, indent=2))
    print(f"\nSaved model → {MODEL_PATH}\nSaved report → {REPORT_PATH}")


if __name__ == "__main__":
    main()