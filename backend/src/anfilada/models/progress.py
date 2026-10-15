from uuid import UUID

from sqlalchemy import Float, ForeignKey, String, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from anfilada.db.base import Base, TimestampMixin


class ProgressEvent(Base, TimestampMixin):
    __tablename__ = "progress_event"

    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.id"), primary_key=True)
    idempotency_key: Mapped[UUID] = mapped_column(Uuid, primary_key=True)
    kind: Mapped[str] = mapped_column(String(16))
    target: Mapped[str] = mapped_column(String(256))
    score: Mapped[float] = mapped_column(Float)
