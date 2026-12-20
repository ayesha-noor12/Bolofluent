"""Add starter writing topics (run once):   python -m database.seed_data.writing_topics"""
from database.connection import SessionLocal
from database.tables.writing import WritingTopic

TOPICS = {
    "A1": ["Describe your family.", "What do you do every morning?",
           "Write about your favourite food.", "Describe your house or flat."],
    "A2": ["Describe your best friend.", "Write about your last holiday.",
           "What do you like to do at the weekend?", "Describe your school or university."],
    "B1": ["Is it better to live in a city or a village? Why?",
           "Describe a problem you solved recently.",
           "Write about a person who inspires you.", "How do you use technology in your studies?"],
    "B2": ["Should university education be free for everyone?",
           "What are the advantages and disadvantages of social media?",
           "How can young people be encouraged to read more?", "Is online learning as good as classroom learning?"],
    "C1": ["To what extent should governments regulate artificial intelligence?",
           "Discuss the impact of globalisation on local cultures.",
           "Is economic growth compatible with protecting the environment?",
           "Evaluate the role of exams in measuring real ability."],
}


def main() -> None:
    with SessionLocal() as db:
        if db.query(WritingTopic).count() > 0:
            print("Topics already exist — nothing added.")
            return
        db.add_all(
            WritingTopic(level=level, prompt=prompt)
            for level, prompts in TOPICS.items() for prompt in prompts
        )
        db.commit()
        print(f"Added {sum(len(p) for p in TOPICS.values())} topics.")


if __name__ == "__main__":
    main()