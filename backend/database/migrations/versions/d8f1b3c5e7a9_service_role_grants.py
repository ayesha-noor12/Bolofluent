"""let Supabase's service_role (used by the backend login code) use our tables

Tables made by Alembic are not automatically granted to Supabase's roles, so
reading/writing profiles through the Supabase client failed with
"permission denied for table profiles". service_role is the backend-only key
(it is never sent to the browser), and it bypasses Row Level Security.

Revision ID: d8f1b3c5e7a9
Revises: c5e7a9b1d3f2
Create Date: 2026-12-17 19:00:00

"""
from typing import Sequence, Union

from alembic import op


revision: str = 'd8f1b3c5e7a9'
down_revision: Union[str, Sequence[str], None] = 'c5e7a9b1d3f2'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.execute("GRANT USAGE ON SCHEMA public TO service_role")
    op.execute("GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO service_role")
    op.execute("GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO service_role")
    # tables created later by Alembic get the same rights automatically
    op.execute("ALTER DEFAULT PRIVILEGES IN SCHEMA public "
               "GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO service_role")
    op.execute("ALTER DEFAULT PRIVILEGES IN SCHEMA public "
               "GRANT USAGE, SELECT ON SEQUENCES TO service_role")


def downgrade() -> None:
    op.execute("ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM service_role")
    op.execute("ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM service_role")
    op.execute("REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM service_role")
    op.execute("REVOKE SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM service_role")
