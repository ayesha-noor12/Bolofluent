from ml.evaluate_grammar_models import edits, score
from ml.grammar_data import sentence_pairs


def essay(text, *changes):
    return {"text": text, "edits": [[0, [list(c) for c in changes]]]}


def test_expert_edits_are_applied_to_the_right_sentence():
    pairs = sentence_pairs(essay("I has a dog. He are nice.", (2, 5, "have"), (16, 19, "is")))
    assert pairs == [("I has a dog.", "I have a dog."), ("He are nice.", "He is nice.")]


def test_sentence_without_a_given_correction_is_left_out():
    assert sentence_pairs(essay("I has a dog. He is nice.", (2, 5, None))) == [("He is nice.", "He is nice.")]


def test_edit_across_two_sentences_is_not_cut():
    pairs = sentence_pairs(essay("I was sad. Because it rained.", (9, 18, " because")))
    assert pairs == [("I was sad. Because it rained.", "I was sad because it rained.")]


def test_perfect_and_useless_checkers():
    rows = [{"wrong": "I has a dog.", "correct": "I have a dog."}, {"wrong": "He is nice.", "correct": "He is nice."}]
    assert score(rows, [r["correct"] for r in rows]) == {
        "precision": 1.0, "recall": 1.0, "f05": 1.0, "false_alarm_rate": 0.0}
    assert score(rows, [r["wrong"] for r in rows])["f05"] == 0.0


def test_false_alarm_is_counted():
    rows = [{"wrong": "He is nice.", "correct": "He is nice."}]
    assert score(rows, ["He was nice."])["false_alarm_rate"] == 1.0


def test_same_text_has_no_edits():
    assert edits("I don't know.", "I don't know.") == set()
