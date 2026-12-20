"""lock learning plan tables (Row Level Security), like every other table

The initial migration turned RLS on for all tables that existed then, so they can't be
read through Supabase's public Data API. These two tables were added later.

Revision ID: c5e7a9b1d3f2
Revises: b2d4f6a8c0e1
Create Date: 2026-12-15 01:00:00

"""
from typing import Sequence, Union

from alembic import op


revision: str = 'c5e7a9b1d3f2'
down_revision: Union[str, Sequence[str], None] = 'b2d4f6a8c0e1'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

TABLES = ("learning_plan", "plan_task")


def upgrade() -> None:
    if op.get_bind().dialect.name != 'postgresql':
        return
    for table in TABLES:
        op.execute(f"ALTER TABLE public.{table} ENABLE ROW LEVEL SECURITY")


def downgrade() -> None:
    if op.get_bind().dialect.name != 'postgresql':
        return
    for table in TABLES:
        op.execute(f"ALTER TABLE public.{table} DISABLE ROW LEVEL SECURITY")
