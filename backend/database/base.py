from sqlalchemy.orm import DeclarativeBase


class Base(DeclarativeBase):
    """Every table class inherits from Base.
    Base keeps a list (Base.metadata) of all tables — Alembic reads that list."""
    pass