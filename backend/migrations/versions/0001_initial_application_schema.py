"""initial application schema"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0001"
down_revision: str | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "course",
        sa.Column("slug", sa.String(length=128), nullable=False),
        sa.Column("place", sa.String(length=64), nullable=False),
        sa.Column("title_ru", sa.String(length=200), nullable=False),
        sa.Column("title_en", sa.String(length=200), nullable=False),
        sa.Column("summary_ru", sa.String(length=1000), nullable=False),
        sa.Column("summary_en", sa.String(length=1000), nullable=False),
        sa.Column("estimated_minutes", sa.Integer(), nullable=False),
        sa.PrimaryKeyConstraint("slug"),
    )
    op.create_index(op.f("ix_course_place"), "course", ["place"], unique=False)
    op.create_table(
        "user",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("email", sa.String(length=320), nullable=False),
        sa.Column("display_name", sa.String(length=64), nullable=False),
        sa.Column("password_hash", sa.String(length=128), nullable=True),
        sa.Column("yandex_id", sa.String(length=64), nullable=True),
        sa.Column("equipped_skin", sa.String(length=64), nullable=False),
        sa.Column("locale", sa.String(length=5), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("yandex_id"),
    )
    op.create_index(op.f("ix_user_email"), "user", ["email"], unique=True)
    op.create_table(
        "battle",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("code", sa.String(length=6), nullable=False),
        sa.Column("course_slug", sa.String(length=128), nullable=False),
        sa.Column(
            "mode", sa.Enum("ASYNC", "LIVE", name="battlemode", native_enum=False), nullable=False
        ),
        sa.Column(
            "status",
            sa.Enum(
                "WAITING", "ACTIVE", "FINISHED", "CANCELLED", name="battlestatus", native_enum=False
            ),
            nullable=False,
        ),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("finished_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["course_slug"],
            ["course.slug"],
        ),
        sa.ForeignKeyConstraint(
            ["created_by"],
            ["user.id"],
        ),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_battle_code"), "battle", ["code"], unique=True)
    op.create_index(op.f("ix_battle_course_slug"), "battle", ["course_slug"], unique=False)
    op.create_table(
        "hall",
        sa.Column("slug", sa.String(length=128), nullable=False),
        sa.Column("course_slug", sa.String(length=128), nullable=False),
        sa.Column("position", sa.Integer(), nullable=False),
        sa.Column("number", sa.String(length=16), nullable=False),
        sa.Column("title_ru", sa.String(length=200), nullable=False),
        sa.Column("title_en", sa.String(length=200), nullable=False),
        sa.Column("blurb_ru", sa.String(length=2000), nullable=False),
        sa.Column("blurb_en", sa.String(length=2000), nullable=False),
        sa.Column("panorama_url", sa.String(length=500), nullable=True),
        sa.Column("source_url", sa.String(length=500), nullable=False),
        sa.ForeignKeyConstraint(
            ["course_slug"],
            ["course.slug"],
        ),
        sa.PrimaryKeyConstraint("slug"),
    )
    op.create_index(op.f("ix_hall_course_slug"), "hall", ["course_slug"], unique=False)
    op.create_table(
        "ledger_entry",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("idempotency_key", sa.String(length=64), nullable=False),
        sa.Column(
            "kind",
            sa.Enum(
                "HALL_CHECKIN_PHYSICAL",
                "HALL_CHECKIN_VIRTUAL",
                "EXERCISE_CORRECT",
                "QUEST_SOLVED",
                "COURSE_COMPLETED",
                "DUEL_WON",
                "DUEL_PLAYED",
                "SHOP_PURCHASE",
                "CORRECTION",
                "ADVENTURE_TASK",
                "CHALLENGE_BONUS",
                name="eventkind",
                native_enum=False,
            ),
            nullable=False,
        ),
        sa.Column(
            "currency", sa.Enum("XP", "COINS", name="currency", native_enum=False), nullable=False
        ),
        sa.Column("amount", sa.Integer(), nullable=False),
        sa.Column("subject", sa.String(length=128), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["user.id"],
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "idempotency_key", "currency", name="uq_ledger_idem"),
    )
    op.create_index(op.f("ix_ledger_entry_user_id"), "ledger_entry", ["user_id"], unique=False)
    op.create_table(
        "progress_event",
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("idempotency_key", sa.Uuid(), nullable=False),
        sa.Column("kind", sa.String(length=16), nullable=False),
        sa.Column("target", sa.String(length=256), nullable=False),
        sa.Column("score", sa.Float(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["user.id"],
        ),
        sa.PrimaryKeyConstraint("user_id", "idempotency_key"),
    )
    op.create_table(
        "battle_answer",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("battle_id", sa.Uuid(), nullable=False),
        sa.Column("round_index", sa.Integer(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("value", sa.Integer(), nullable=False),
        sa.Column("points", sa.Integer(), nullable=False),
        sa.Column("answered_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("idempotency_key", sa.String(length=64), nullable=True),
        sa.ForeignKeyConstraint(
            ["battle_id"],
            ["battle.id"],
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["user.id"],
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("battle_id", "round_index", "user_id", name="uq_battle_answer"),
    )
    op.create_index(
        op.f("ix_battle_answer_battle_id"), "battle_answer", ["battle_id"], unique=False
    )
    op.create_table(
        "battle_player",
        sa.Column("battle_id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("joined_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("score", sa.Integer(), nullable=False),
        sa.Column("finished", sa.Boolean(), nullable=False),
        sa.ForeignKeyConstraint(
            ["battle_id"],
            ["battle.id"],
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["user.id"],
        ),
        sa.PrimaryKeyConstraint("battle_id", "user_id"),
    )
    op.create_index(op.f("ix_battle_player_user_id"), "battle_player", ["user_id"], unique=False)
    op.create_table(
        "battle_round",
        sa.Column("battle_id", sa.Uuid(), nullable=False),
        sa.Column("index", sa.Integer(), nullable=False),
        sa.Column(
            "kind", sa.Enum("YEAR", "CHOICE", name="roundkind", native_enum=False), nullable=False
        ),
        sa.Column("question", sa.JSON(), nullable=False),
        sa.Column("answer", sa.Integer(), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("resolved_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(
            ["battle_id"],
            ["battle.id"],
        ),
        sa.PrimaryKeyConstraint("battle_id", "index"),
    )
    op.create_table(
        "checkin_question",
        sa.Column("id", sa.Integer(), autoincrement=True, nullable=False),
        sa.Column("hall_slug", sa.String(length=128), nullable=False),
        sa.Column("prompt_ru", sa.String(length=500), nullable=False),
        sa.Column("prompt_en", sa.String(length=500), nullable=False),
        sa.Column("answer", sa.String(length=64), nullable=False),
        sa.ForeignKeyConstraint(
            ["hall_slug"],
            ["hall.slug"],
        ),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(
        op.f("ix_checkin_question_hall_slug"), "checkin_question", ["hall_slug"], unique=False
    )
    op.create_table(
        "guess_year_exercise",
        sa.Column("id", sa.String(length=128), nullable=False),
        sa.Column("course_slug", sa.String(length=128), nullable=False),
        sa.Column("hall_slug", sa.String(length=128), nullable=False),
        sa.Column("prompt_ru", sa.String(length=500), nullable=False),
        sa.Column("prompt_en", sa.String(length=500), nullable=False),
        sa.Column("range_start", sa.Integer(), nullable=False),
        sa.Column("range_end", sa.Integer(), nullable=False),
        sa.Column("answer_year", sa.Integer(), nullable=False),
        sa.Column("picture_file", sa.String(length=200), nullable=True),
        sa.ForeignKeyConstraint(
            ["course_slug"],
            ["course.slug"],
        ),
        sa.ForeignKeyConstraint(
            ["hall_slug"],
            ["hall.slug"],
        ),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(
        op.f("ix_guess_year_exercise_course_slug"),
        "guess_year_exercise",
        ["course_slug"],
        unique=False,
    )
    op.create_index(
        op.f("ix_guess_year_exercise_hall_slug"), "guess_year_exercise", ["hall_slug"], unique=False
    )
    op.create_table(
        "hall_visit",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("hall_slug", sa.String(length=128), nullable=False),
        sa.Column(
            "mode",
            sa.Enum("PHYSICAL", "VIRTUAL", name="visitmode", native_enum=False),
            nullable=False,
        ),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("idempotency_key", sa.String(length=64), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["hall_slug"],
            ["hall.slug"],
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["user.id"],
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "hall_slug", name="uq_hall_visit"),
    )
    op.create_index(op.f("ix_hall_visit_hall_slug"), "hall_visit", ["hall_slug"], unique=False)
    op.create_index(op.f("ix_hall_visit_user_id"), "hall_visit", ["user_id"], unique=False)
    op.create_table(
        "quest",
        sa.Column("id", sa.String(length=128), nullable=False),
        sa.Column("course_slug", sa.String(length=128), nullable=False),
        sa.Column("hall_slug", sa.String(length=128), nullable=False),
        sa.Column(
            "mode", sa.Enum("HALL", "ANYWHERE", name="questmode", native_enum=False), nullable=False
        ),
        sa.Column("prompt_ru", sa.String(length=500), nullable=False),
        sa.Column("prompt_en", sa.String(length=500), nullable=False),
        sa.Column("options", sa.JSON(), nullable=False),
        sa.Column("answer_index", sa.Integer(), nullable=False),
        sa.Column("story_ru", sa.String(length=2000), nullable=False),
        sa.Column("story_en", sa.String(length=2000), nullable=False),
        sa.Column("picture_file", sa.String(length=200), nullable=True),
        sa.ForeignKeyConstraint(
            ["course_slug"],
            ["course.slug"],
        ),
        sa.ForeignKeyConstraint(
            ["hall_slug"],
            ["hall.slug"],
        ),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_quest_course_slug"), "quest", ["course_slug"], unique=False)
    op.create_index(op.f("ix_quest_hall_slug"), "quest", ["hall_slug"], unique=False)
    op.create_table(
        "quest_completion",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("quest_id", sa.String(length=128), nullable=False),
        sa.Column("idempotency_key", sa.String(length=64), nullable=False),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["quest_id"],
            ["quest.id"],
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["user.id"],
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "quest_id", name="uq_quest_completion"),
    )
    op.create_index(
        op.f("ix_quest_completion_quest_id"), "quest_completion", ["quest_id"], unique=False
    )
    op.create_index(
        op.f("ix_quest_completion_user_id"), "quest_completion", ["user_id"], unique=False
    )


def downgrade() -> None:
    op.drop_index(op.f("ix_quest_completion_user_id"), table_name="quest_completion")
    op.drop_index(op.f("ix_quest_completion_quest_id"), table_name="quest_completion")
    op.drop_table("quest_completion")
    op.drop_index(op.f("ix_quest_hall_slug"), table_name="quest")
    op.drop_index(op.f("ix_quest_course_slug"), table_name="quest")
    op.drop_table("quest")
    op.drop_index(op.f("ix_hall_visit_user_id"), table_name="hall_visit")
    op.drop_index(op.f("ix_hall_visit_hall_slug"), table_name="hall_visit")
    op.drop_table("hall_visit")
    op.drop_index(op.f("ix_guess_year_exercise_hall_slug"), table_name="guess_year_exercise")
    op.drop_index(op.f("ix_guess_year_exercise_course_slug"), table_name="guess_year_exercise")
    op.drop_table("guess_year_exercise")
    op.drop_index(op.f("ix_checkin_question_hall_slug"), table_name="checkin_question")
    op.drop_table("checkin_question")
    op.drop_table("battle_round")
    op.drop_index(op.f("ix_battle_player_user_id"), table_name="battle_player")
    op.drop_table("battle_player")
    op.drop_index(op.f("ix_battle_answer_battle_id"), table_name="battle_answer")
    op.drop_table("battle_answer")
    op.drop_table("progress_event")
    op.drop_index(op.f("ix_ledger_entry_user_id"), table_name="ledger_entry")
    op.drop_table("ledger_entry")
    op.drop_index(op.f("ix_hall_course_slug"), table_name="hall")
    op.drop_table("hall")
    op.drop_index(op.f("ix_battle_course_slug"), table_name="battle")
    op.drop_index(op.f("ix_battle_code"), table_name="battle")
    op.drop_table("battle")
    op.drop_index(op.f("ix_user_email"), table_name="user")
    op.drop_table("user")
    op.drop_index(op.f("ix_course_place"), table_name="course")
    op.drop_table("course")
