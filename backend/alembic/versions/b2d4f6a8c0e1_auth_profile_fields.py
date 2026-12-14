"""authentication module: profile fields, own-row access rules and Supabase triggers

Ports the login module's 001_create_profiles.sql onto the backend's `profiles`
table (primary key `user_id`), so there is ONE profiles table for the whole app.

Revision ID: b2d4f6a8c0e1
Revises: a7c3e91b2d40
Create Date: 2026-12-14 18:00:00

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = 'b2d4f6a8c0e1'
down_revision: Union[str, Sequence[str], None] = 'a7c3e91b2d40'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('profiles', sa.Column('email', sa.String(length=255), nullable=True))
    op.add_column('profiles', sa.Column('avatar_url', sa.String(length=500), nullable=True))
    op.add_column('profiles', sa.Column('auth_provider', sa.String(length=20),
                                        server_default='email', nullable=False))

    if op.get_bind().dialect.name != 'postgresql':
        return      # the rest is Supabase (PostgreSQL) only

    # Learners may read/update ONLY their own profile through Supabase (used by /api/profile)
    op.execute("""
        DROP POLICY IF EXISTS "Users read own profile" ON public.profiles;
        CREATE POLICY "Users read own profile" ON public.profiles
          FOR SELECT TO authenticated USING ((SELECT auth.uid()) = user_id);

        DROP POLICY IF EXISTS "Users update own profile" ON public.profiles;
        CREATE POLICY "Users update own profile" ON public.profiles
          FOR UPDATE TO authenticated
          USING ((SELECT auth.uid()) = user_id) WITH CHECK ((SELECT auth.uid()) = user_id);
    """)

    # Learners must not change their own role / status / email / provider
    op.execute("""
        CREATE OR REPLACE FUNCTION public.protect_profile_columns()
        RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
        BEGIN
          IF auth.uid() IS NOT NULL AND (
               NEW.role IS DISTINCT FROM OLD.role
            OR NEW.status IS DISTINCT FROM OLD.status
            OR NEW.email IS DISTINCT FROM OLD.email
            OR NEW.auth_provider IS DISTINCT FROM OLD.auth_provider
            OR NEW.user_id IS DISTINCT FROM OLD.user_id) THEN
            RAISE EXCEPTION 'You cannot change these profile fields';
          END IF;
          NEW.updated_at := now();
          RETURN NEW;
        END $$;

        DROP TRIGGER IF EXISTS protect_profile_columns ON public.profiles;
        CREATE TRIGGER protect_profile_columns BEFORE UPDATE ON public.profiles
          FOR EACH ROW EXECUTE FUNCTION public.protect_profile_columns();
    """)

    # Every new Supabase user (email or Google) gets a profile automatically
    op.execute("""
        CREATE OR REPLACE FUNCTION public.handle_new_user()
        RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
        BEGIN
          INSERT INTO public.profiles
            (user_id, full_name, email, avatar_url, auth_provider, city, is_adult, role, status)
          VALUES (
            NEW.id,
            COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', 'Learner'),
            NEW.email,
            COALESCE(NEW.raw_user_meta_data->>'avatar_url', NEW.raw_user_meta_data->>'picture'),
            COALESCE(NEW.raw_app_meta_data->>'provider', 'email'),
            NEW.raw_user_meta_data->>'city',
            COALESCE((NEW.raw_user_meta_data->>'is_adult')::boolean, false),
            'learner', 'active'
          )
          ON CONFLICT (user_id) DO NOTHING;
          RETURN NEW;
        END $$;

        DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
        CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users
          FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
    """)

    # Keep the profile in step when the Supabase user's email or details change
    op.execute("""
        CREATE OR REPLACE FUNCTION public.handle_user_updated()
        RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
        BEGIN
          UPDATE public.profiles SET
            email      = NEW.email,
            avatar_url = COALESCE(avatar_url, NEW.raw_user_meta_data->>'avatar_url',
                                  NEW.raw_user_meta_data->>'picture'),
            updated_at = now()
          WHERE user_id = NEW.id;
          RETURN NEW;
        END $$;

        DROP TRIGGER IF EXISTS on_auth_user_updated ON auth.users;
        CREATE TRIGGER on_auth_user_updated AFTER UPDATE OF email, raw_user_meta_data ON auth.users
          FOR EACH ROW EXECUTE FUNCTION public.handle_user_updated();
    """)


def downgrade() -> None:
    if op.get_bind().dialect.name == 'postgresql':
        op.execute("""
            DROP TRIGGER IF EXISTS on_auth_user_updated ON auth.users;
            DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
            DROP TRIGGER IF EXISTS protect_profile_columns ON public.profiles;
            DROP FUNCTION IF EXISTS public.handle_user_updated();
            DROP FUNCTION IF EXISTS public.handle_new_user();
            DROP FUNCTION IF EXISTS public.protect_profile_columns();
            DROP POLICY IF EXISTS "Users update own profile" ON public.profiles;
            DROP POLICY IF EXISTS "Users read own profile" ON public.profiles;
        """)
    op.drop_column('profiles', 'auth_provider')
    op.drop_column('profiles', 'avatar_url')
    op.drop_column('profiles', 'email')
