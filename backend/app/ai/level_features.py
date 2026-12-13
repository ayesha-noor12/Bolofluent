import re

import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.pipeline import FeatureUnion, Pipeline
from sklearn.preprocessing import FunctionTransformer, StandardScaler

# SRDS: levels A1 to C1 (C2 texts are merged into C1)
LEVELS = ["A1", "A2", "B1", "B2", "C1"]

WORD_PATTERN = re.compile(r"[A-Za-z']+")
SENTENCE_END = re.compile(r"[.!?]+")


def readability_features(texts) -> np.ndarray:
    """4 numbers per text that describe how 'difficult' it looks."""
    rows = []
    for text in texts:
        words = WORD_PATTERN.findall(text)
        n_words = len(words) or 1
        n_sentences = max(1, len([s for s in SENTENCE_END.split(text) if s.strip()]))

        avg_sentence_length = len(words) / n_sentences              # words per sentence
        avg_word_length = sum(len(w) for w in words) / n_words      # letters per word
        type_token_ratio = len({w.lower() for w in words}) / n_words  # vocabulary variety
        long_word_ratio = sum(1 for w in words if len(w) >= 7) / n_words

        rows.append([avg_sentence_length, avg_word_length, type_token_ratio, long_word_ratio])
    return np.array(rows)


def build_pipeline(model) -> Pipeline:
    """Text → numbers (3 feature groups) → model. One object does everything."""
    features = FeatureUnion([
        ("word_tfidf", TfidfVectorizer(
            ngram_range=(1, 2), min_df=2, max_features=30000, sublinear_tf=True)),
        ("char_tfidf", TfidfVectorizer(
            analyzer="char_wb", ngram_range=(2, 4), min_df=2, max_features=30000, sublinear_tf=True)),
        ("readability", Pipeline([
            ("calculate", FunctionTransformer(readability_features)),
            ("scale", StandardScaler()),
        ])),
    ])
    return Pipeline([("features", features), ("model", model)])