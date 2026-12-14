-- Talaash database. Paste into Supabase > SQL Editor > Run (once).

-- ---------- Tables ----------
create table if not exists public.profiles (
  id uuid primary key references auth.users on delete cascade,
  role text not null default 'player' check (role in ('player', 'academy', 'admin')),
  full_name text not null default '',
  phone text,
  age int check (age between 8 and 40),
  district text,
  lat double precision,
  lng double precision,
  bowling_arm text check (bowling_arm in ('right', 'left')),
  academy_name text,
  verified boolean not null default false,
  best_score int,
  created_at timestamptz not null default now()
);

create table if not exists public.analyses (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references public.profiles on delete cascade,
  video_path text not null,
  image_path text,
  status text not null default 'queued' check (status in ('queued', 'processing', 'done', 'failed')),
  stage text,
  talent_score int,
  result jsonb,
  error text,
  trial_id uuid,
  created_at timestamptz not null default now()
);
create index if not exists analyses_player_idx on public.analyses (player_id, created_at desc);

create table if not exists public.shortlists (
  academy_id uuid references public.profiles on delete cascade,
  player_id uuid references public.profiles on delete cascade,
  created_at timestamptz not null default now(),
  primary key (academy_id, player_id)
);

create table if not exists public.trials (
  id uuid primary key default gen_random_uuid(),
  academy_id uuid not null references public.profiles on delete cascade,
  player_id uuid not null references public.profiles on delete cascade,
  message text not null default '',
  drill text not null default 'Bowl 6 deliveries at full pace from your normal run-up.',
  status text not null default 'invited'
    check (status in ('invited', 'accepted', 'submitted', 'reviewed', 'declined')),
  analysis_id uuid references public.analyses on delete set null,
  feedback text,
  created_at timestamptz not null default now()
);

-- ---------- Helpers ----------
create or replace function public.my_role() returns text
language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid()
$$;

-- New sign-up -> profile row (role comes from sign-up metadata; admin can never be self-chosen)
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, role, full_name, academy_name)
  values (
    new.id,
    case when new.raw_user_meta_data->>'role' = 'academy' then 'academy' else 'player' end,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    new.raw_user_meta_data->>'academy_name'
  );
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Users cannot change their own role or verified flag
create or replace function public.protect_profile() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  -- auth.uid() is null for the backend (service role), which may update best_score
  if auth.uid() is not null and public.my_role() is distinct from 'admin' then
    new.role := old.role;
    new.verified := old.verified;
    new.best_score := old.best_score;
  end if;
  return new;
end $$;
drop trigger if exists protect_profile on public.profiles;
create trigger protect_profile before update on public.profiles
  for each row execute function public.protect_profile();

create or replace function public.refresh_best_score(p_player uuid) returns void
language sql security definer set search_path = public as $$
  update public.profiles
     set best_score = (select max(talent_score) from public.analyses
                        where player_id = p_player and status = 'done')
   where id = p_player
$$;

-- ---------- Row level security ----------
alter table public.profiles enable row level security;
alter table public.analyses enable row level security;
alter table public.shortlists enable row level security;
alter table public.trials enable row level security;

drop policy if exists "read profiles" on public.profiles;
create policy "read profiles" on public.profiles for select to authenticated
  using (id = auth.uid() or role in ('player', 'academy') or public.my_role() = 'admin');
drop policy if exists "update own profile" on public.profiles;
create policy "update own profile" on public.profiles for update to authenticated
  using (id = auth.uid() or public.my_role() = 'admin');

drop policy if exists "player owns analyses" on public.analyses;
create policy "player owns analyses" on public.analyses for all to authenticated
  using (player_id = auth.uid()) with check (player_id = auth.uid());
drop policy if exists "academies read results" on public.analyses;
create policy "academies read results" on public.analyses for select to authenticated
  using (status = 'done' and public.my_role() in ('academy', 'admin'));

drop policy if exists "academy shortlist" on public.shortlists;
create policy "academy shortlist" on public.shortlists for all to authenticated
  using (academy_id = auth.uid()) with check (academy_id = auth.uid() and public.my_role() = 'academy');

drop policy if exists "trial parties read" on public.trials;
create policy "trial parties read" on public.trials for select to authenticated
  using (academy_id = auth.uid() or player_id = auth.uid() or public.my_role() = 'admin');
drop policy if exists "academy creates trial" on public.trials;
create policy "academy creates trial" on public.trials for insert to authenticated
  with check (academy_id = auth.uid() and public.my_role() = 'academy');
drop policy if exists "trial parties update" on public.trials;
create policy "trial parties update" on public.trials for update to authenticated
  using (academy_id = auth.uid() or player_id = auth.uid());

-- ---------- Storage ----------
insert into storage.buckets (id, name, public) values ('videos', 'videos', false) on conflict do nothing;
insert into storage.buckets (id, name, public) values ('frames', 'frames', false) on conflict do nothing;

drop policy if exists "player uploads own videos" on storage.objects;
create policy "player uploads own videos" on storage.objects for insert to authenticated
  with check (bucket_id = 'videos' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "read videos and frames" on storage.objects;
create policy "read videos and frames" on storage.objects for select to authenticated
  using (bucket_id in ('videos', 'frames') and
         ((storage.foldername(name))[1] = auth.uid()::text or public.my_role() in ('academy', 'admin')));

-- ---------- Realtime (live progress in the app) ----------
do $$ begin
  alter publication supabase_realtime add table public.analyses;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.trials;
exception when duplicate_object then null; end $$;

-- Make yourself admin after signing up (replace the email):
-- update public.profiles set role = 'admin', verified = true
--  where id = (select id from auth.users where email = 'you@example.com');
