"""learning plan and plan tasks (SRDS 3.1.9, UC-08)

Revision ID: a7c3e91b2d40
Revises: 679f74ab8518
Create Date: 2026-12-14 12:00:00

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = 'a7c3e91b2d40'
down_revision: Union[str, Sequence[str], None] = '679f74ab8518'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'learning_plan',
        sa.Column('plan_id', sa.Integer(), nullable=False),
        sa.Column('user_id', sa.Uuid(), nullable=False),
        sa.Column('is_starter', sa.Boolean(), nullable=False),
        sa.Column('focus', sa.JSON(), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('expires_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('is_active', sa.Boolean(), nullable=False),
        sa.ForeignKeyConstraint(['user_id'], ['profiles.user_id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('plan_id'),
    )
    op.create_index(op.f('ix_learning_plan_user_id'), 'learning_plan', ['user_id'])
    op.create_index(op.f('ix_learning_plan_created_at'), 'learning_plan', ['created_at'])

    op.create_table(
        'plan_task',
        sa.Column('task_id', sa.Integer(), nullable=False),
        sa.Column('plan_id', sa.Integer(), nullable=False),
        sa.Column('position', sa.Integer(), nullable=False),
        sa.Column('task_type', sa.Enum('lesson', 'writing', 'quiz', 'review', name='plan_task_type'),
                  nullable=False),
        sa.Column('skill', sa.String(length=20), nullable=False),
        sa.Column('category', sa.String(length=30), nullable=True),
        sa.Column('title', sa.String(length=150), nullable=False),
        sa.Column('description', sa.Text(), nullable=False),
        sa.Column('lesson_id', sa.Integer(), nullable=True),
        sa.Column('target_count', sa.Integer(), nullable=False),
        sa.Column('done_count', sa.Integer(), nullable=False),
        sa.Column('priority', sa.Float(), nullable=False),
        sa.Column('completed_at', sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(['plan_id'], ['learning_plan.plan_id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['lesson_id'], ['lesson.lesson_id'], ondelete='SET NULL'),
        sa.PrimaryKeyConstraint('task_id'),
    )
    op.create_index(op.f('ix_plan_task_plan_id'), 'plan_task', ['plan_id'])


def downgrade() -> None:
    op.drop_index(op.f('ix_plan_task_plan_id'), table_name='plan_task')
    op.drop_table('plan_task')
    op.drop_index(op.f('ix_learning_plan_created_at'), table_name='learning_plan')
    op.drop_index(op.f('ix_learning_plan_user_id'), table_name='learning_plan')
    op.drop_table('learning_plan')
    sa.Enum(name='plan_task_type').drop(op.get_bind(), checkfirst=True)
