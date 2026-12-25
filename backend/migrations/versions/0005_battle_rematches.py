"""One private rematch invitation per completed battle."""

import sqlalchemy as sa
from alembic import op

revision = "0005"
down_revision = "0004"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("battle", sa.Column("rematch_by", sa.Uuid(), nullable=True))
    op.add_column("battle", sa.Column("rematch_code", sa.String(6), nullable=True))


def downgrade() -> None:
    op.drop_column("battle", "rematch_code")
    op.drop_column("battle", "rematch_by")
