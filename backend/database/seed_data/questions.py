"""Create quiz questions from the lessons (run once, after database.seed_data.lessons):
    python -m database.seed_data.questions
"""
import random

from database.connection import SessionLocal
from database.tables.assessment import Question
from database.tables.learning import Level

# Grammar questions written by hand: lesson title → [(prompt, options, correct index)]
GRAMMAR = {
    "Verb 'to be'": [
        ("She ___ happy.", ["am", "is", "are", "be"], 1),
        ("They ___ at home.", ["is", "am", "are", "was"], 2),
        ("I ___ a student.", ["am", "is", "are", "be"], 0),
    ],
    "There is / there are": [
        ("___ a cat in the garden.", ["There are", "There is", "It is", "They are"], 1),
        ("___ two chairs in the room.", ["There is", "It are", "There are", "They is"], 2),
    ],
    "Present perfect vs past simple": [
        ("I ___ in Lahore in 2020.", ["have worked", "worked", "work", "am working"], 1),
        ("She ___ here for three years.", ["worked", "works", "has worked", "is work"], 2),
    ],
}


def main() -> None:
    rng = random.Random(42)                       # same questions every run (reproducible)
    with SessionLocal() as db:
        if db.query(Question).count() > 0:
            print("Questions already exist — nothing added.")
            return
        added = 0
        for level in db.query(Level).all():
            all_meanings = [w["meaning"] for lesson in level.lessons
                            for w in lesson.content.get("words", [])]
            for lesson in level.lessons:
                topic = lesson.title[:30]
                # Vocabulary → "What does X mean?" with 3 wrong meanings from the same level
                for word in lesson.content.get("words", []):
                    wrong = [m for m in all_meanings if m != word["meaning"]]
                    if len(wrong) < 3:
                        continue
                    options = rng.sample(wrong, 3) + [word["meaning"]]
                    rng.shuffle(options)
                    db.add(Question(level_id=level.level_id, lesson_id=lesson.lesson_id, topic=topic,
                                    prompt=f'What does "{word["word"]}" mean?', options=options,
                                    answer_index=options.index(word["meaning"])))
                    added += 1
                # Grammar → hand-written questions
                for prompt, options, answer in GRAMMAR.get(lesson.title, []):
                    db.add(Question(level_id=level.level_id, lesson_id=lesson.lesson_id, topic=topic,
                                    prompt=prompt, options=options, answer_index=answer))
                    added += 1
        db.commit()
        print(f"Added {added} questions.")


if __name__ == "__main__":
    main()