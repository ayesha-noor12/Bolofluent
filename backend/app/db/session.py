from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.core.config import settings

# The ENGINE manages a "pool" of open connections to MySQL and reuses them.
# pool_pre_ping=True: before using a connection, quickly check it's still alive
# (MySQL closes idle connections after a while).
engine = create_engine(settings.database_url, pool_pre_ping=True)

# A "factory" that makes new Session objects.
# A Session = one conversation with the database (queries + saving changes).
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


def get_db():
    """Give each request its own session, and always close it afterwards."""
    db = SessionLocal()
    try:
        yield db          # hand the session to the endpoint
    finally:
        db.close()        # runs after the request — even if there was an error