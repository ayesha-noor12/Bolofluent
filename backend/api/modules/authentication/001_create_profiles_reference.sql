-- Bolo Fluent: profiles table linked to Supabase Auth (run in Supabase SQL Editor)

create table if not exists public.profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  full_name     text,
  email         text,
  avatar_url    text,
  auth_provider text not null default 'email',
  -- Bolo Fluent fields (SRDS)
  role          text not null default 'learner' check (role in ('learner','admin')),
  city          text,
  is_adult      boolean not null default false,
  status        text not null default 'active' check (status in ('active','warned','suspended')),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- RLS: users read/update only their own row. No insert/delete policies (trigger + backend do that).
drop policy if exists "Users read own profile" on public.profiles;
create policy "Users read own profile" on public.profiles
  for select to authenticated using ((select auth.uid()) = id);

drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile" on public.profiles
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- Users must not change their own role/status/email/provider (service role can)
create or replace function public.protect_profile_columns()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is not null and (
       new.role is distinct from old.role
    or new.status is distinct from old.status
    or new.email is distinct from old.email
    or new.auth_provider is distinct from old.auth_provider
    or new.id is distinct from old.id) then
    raise exception 'You cannot change these profile fields';
  end if;
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists protect_profile_columns on public.profiles;
create trigger protect_profile_columns before update on public.profiles
  for each row execute function public.protect_profile_columns();

-- Create a profile automatically for every new auth user (email or Google)
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name, email, avatar_url, auth_provider, city, is_adult)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'),
    new.email,
    coalesce(new.raw_user_meta_data->>'avatar_url', new.raw_user_meta_data->>'picture'),
    coalesce(new.raw_app_meta_data->>'provider', 'email'),
    new.raw_user_meta_data->>'city',
    coalesce((new.raw_user_meta_data->>'is_adult')::boolean, false)
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Keep profile in sync when the auth user's email or metadata changes
create or replace function public.handle_user_updated()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  update public.profiles set
    email      = new.email,
    avatar_url = coalesce(avatar_url, new.raw_user_meta_data->>'avatar_url', new.raw_user_meta_data->>'picture'),
    full_name  = coalesce(full_name, new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'),
    updated_at = now()
  where id = new.id;
  return new;
end $$;

drop trigger if exists on_auth_user_updated on auth.users;
create trigger on_auth_user_updated after update of email, raw_user_meta_data on auth.users
  for each row execute function public.handle_user_updated();

-- Make an admin (run manually):
-- update public.profiles set role = 'admin' where email = 'you@example.com';
