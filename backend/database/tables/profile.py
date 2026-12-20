import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, Enum, String, Uuid, func
from sqlalchemy.orm import Mapped, mapped_column

from database.base import Base


class Profile(Base):
    """Our app data for each user. Login data (email, password) lives in Supabase's auth.users."""

    __tablename__ = "profiles"

    # Same UUID as auth.users.id — so one profile per Supabase user.
    # The foreign key to auth.users is added in the migration (see 8.6),
    # because auth.users belongs to Supabase, not to our models.
    user_id: Mapped[uuid.UUID] = mapped_column(Uuid, primary_key=True)

    full_name: Mapped[str] = mapped_column(String(100))          # SRDS 3.1.1: register with name

    # Filled by the authentication module (email/password or Google sign-in)
    email: Mapped[str | None] = mapped_column(String(255))
    avatar_url: Mapped[str | None] = mapped_column(String(500))
    auth_provider: Mapped[str] = mapped_column(String(20), default="email", server_default="email")

    role: Mapped[str] = mapped_column(
        Enum("learner", "admin", name="user_role"), default="learner"
    )                                                            # SRDS 3.1.1: separate roles

    status: Mapped[str] = mapped_column(
        Enum("active", "suspended", name="user_status"), default="active"
    )                                                            # SRDS UC-09: admin can suspend

    is_adult: Mapped[bool] = mapped_column(Boolean, default=False)  # SRDS 4.2.1: 18+ for peers
    city: Mapped[str | None] = mapped_column(String(100))        # SRDS 3.1.7 / 4.2.1: nearest location

    # timezone=True → stored as "timestamptz" (PostgreSQL's recommended time type)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )

    def __repr__(self) -> str:
        return f"<Profile user_id={self.user_id} role={self.role}>"