import uuid
from uuid import UUID

from sqlalchemy import String, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from anfilada.db.base import Base, TimestampMixin


class User(Base, TimestampMixin):
    __tablename__ = "user"

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    email: Mapped[str] = mapped_column(String(320), unique=True, index=True)
    display_name: Mapped[str] = mapped_column(String(64))

    # Guests and accounts using only Yandex ID have no password.
    password_hash: Mapped[str | None] = mapped_column(String(128), default=None)
    yandex_id: Mapped[str | None] = mapped_column(String(64), unique=True, default=None)

    equipped_skin: Mapped[str] = mapped_column(String(64), default="vasily.default")
    locale: Mapped[str] = mapped_column(String(5), default="ru")
