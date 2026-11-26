"""Organizer drafts, immutable releases and participation."""

import sqlalchemy as sa
from alembic import op

revision = "0003"
down_revision = "63523565fb71"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "organized_quest",
        sa.Column("id", sa.Uuid(), primary_key=True),
        sa.Column("owner_id", sa.Uuid(), sa.ForeignKey("user.id"), nullable=False),
        sa.Column("revision", sa.Integer(), nullable=False),
        sa.Column("draft", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_organized_quest_owner_id", "organized_quest", ["owner_id"])
    op.create_table(
        "quest_release",
        sa.Column("code", sa.String(32), primary_key=True),
        sa.Column("quest_id", sa.Uuid(), sa.ForeignKey("organized_quest.id"), nullable=False),
        sa.Column("revision", sa.Integer(), nullable=False),
        sa.Column("snapshot", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("quest_id", "revision"),
    )
    op.create_index("ix_quest_release_quest_id", "quest_release", ["quest_id"])
    op.create_table(
        "quest_enrollment",
        sa.Column("code", sa.String(32), sa.ForeignKey("quest_release.code"), primary_key=True),
        sa.Column("user_id", sa.Uuid(), sa.ForeignKey("user.id"), primary_key=True),
        sa.Column("completed", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )


def downgrade() -> None:
    op.drop_table("quest_enrollment")
    op.drop_table("quest_release")
    op.drop_table("organized_quest")
