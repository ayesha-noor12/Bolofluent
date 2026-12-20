"""Add the levels (5 per CEFR band) and starter lessons (run once):
    python -m database.seed_data.lessons
"""
from api.ai.level_features import LEVELS
from api.core.config import settings
from database.connection import SessionLocal
from database.tables.learning import Lesson, Level


def word(w, meaning, example):
    return {"word": w, "meaning": meaning, "example": example}


def grammar(explanation, examples):
    return {"explanation": explanation, "examples": examples}


# (band, position) → (level title, [(lesson title, type, content), ...])
CONTENT = {
    ("A1", 1): ("Me and my family", [
        ("Family words", "vocabulary", {"words": [
            word("mother", "your female parent", "My mother is a teacher."),
            word("brother", "a boy with the same parents as you", "I have one brother."),
            word("grandfather", "the father of your mother or father", "My grandfather is 70."),
        ]}),
        ("Describing people", "vocabulary", {"words": [
            word("tall", "higher than most people", "My father is tall."),
            word("kind", "nice and caring to others", "My sister is very kind."),
            word("young", "not old", "My cousin is young."),
        ]}),
        ("Verb 'to be'", "grammar", grammar(
            "Use am with I, is with he/she/it, and are with you/we/they.",
            ["I am a student.", "She is happy.", "They are at home."])),
    ]),
    ("A1", 2): ("Food and home", [
        ("Food and drink", "vocabulary", {"words": [
            word("bread", "a food made from flour and baked", "I eat bread for breakfast."),
            word("water", "the clear drink from rain and rivers", "Please give me some water."),
            word("rice", "small white grains you cook", "We eat rice every day."),
        ]}),
        ("In the house", "vocabulary", {"words": [
            word("kitchen", "the room where you cook", "My mother is in the kitchen."),
            word("bedroom", "the room where you sleep", "My bedroom is small."),
            word("table", "furniture you eat or work at", "The book is on the table."),
        ]}),
        ("There is / there are", "grammar", grammar(
            "Use 'there is' for one thing and 'there are' for many things.",
            ["There is a cat in the garden.", "There are two chairs in the room."])),
    ]),
    ("B2", 1): ("Work and study", [
        ("Workplace vocabulary", "vocabulary", {"words": [
            word("deadline", "the latest time something must be finished", "The deadline is Friday."),
            word("negotiate", "discuss to reach an agreement", "We negotiated a better salary."),
            word("colleague", "a person you work with", "My colleague helped me with the report."),
        ]}),
        ("Academic words", "vocabulary", {"words": [
            word("assess", "judge the quality of something", "Teachers assess our essays."),
            word("significant", "large or important", "There was a significant improvement."),
            word("approach", "a way of dealing with something", "We need a new approach."),
        ]}),
        ("Present perfect vs past simple", "grammar", grammar(
            "Use the present perfect for experiences or results connected to now; "
            "use the past simple for finished times in the past.",
            ["I have worked here for three years.", "I worked in Lahore in 2020."])),
    ]),
}


def main() -> None:
    with SessionLocal() as db:
        if db.query(Level).count() > 0:
            print("Levels already exist — nothing added.")
            return
        for band in LEVELS:
            for position in range(1, settings.levels_per_band + 1):
                title, lessons = CONTENT.get((band, position), (f"{band} · Unit {position}", []))
                level = Level(skill="vocabulary", cefr_code=band, position=position, title=title)
                for index, (lesson_title, lesson_type, content) in enumerate(lessons, start=1):
                    level.lessons.append(Lesson(
                        title=lesson_title, lesson_type=lesson_type, position=index, content=content))
                db.add(level)
        db.commit()
        print(f"Added {len(LEVELS) * settings.levels_per_band} levels with starter lessons.")


if __name__ == "__main__":
    main()