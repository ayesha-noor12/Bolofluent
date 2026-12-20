"""Everything about the database lives in this folder.

    connection.py   connects to the database (engine, SessionLocal, get_db)
    base.py         Base class that every table inherits from
    tables/         one file per group of tables (profiles, lessons, quizzes, writing, learning plan)
    migrations/     Alembic scripts that create / change the tables  ->  alembic upgrade head
    seed_data/      starter content, run once:
                        python -m database.seed_data.lessons
                        python -m database.seed_data.questions
                        python -m database.seed_data.writing_topics
"""
