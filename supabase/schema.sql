-- FIELDOPS Supabase schema and Row Level Security (RLS)
-- Run this in the Supabase SQL Editor after creating your project.

-- =============================================================================
-- 1. PROFILES / USERS (extends auth.users)
-- =============================================================================
-- Create public.users for app profile (id matches auth.users.id)
create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  name text,
  email text not null,
  role text not null default 'worker' check (role in ('admin', 'worker')),
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Trigger: create profile on signup
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.users (id, email, name, role)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'name', new.email),
    coalesce(new.raw_user_meta_data->>'role', 'worker')
  );
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- RLS: users can read/update/insert own row (insert needed for signup profile creation)
alter table public.users enable row level security;

create policy "Users can read own profile"
  on public.users for select
  using (auth.uid() = id);

-- Allow reading profile by email (e.g. when profile row has different id after duplicate-email)
create policy "Users can read own profile by email"
  on public.users for select
  using (email = (select email from auth.users where id = auth.uid()));

create policy "Users can insert own profile"
  on public.users for insert
  with check (auth.uid() = id);

create policy "Users can update own profile"
  on public.users for update
  using (auth.uid() = id);

-- Allow updating profile row by email to set id = auth.uid() (link profile after duplicate-email)
create policy "Users can update own profile by email"
  on public.users for update
  using (email = (select email from auth.users where id = auth.uid()));

-- Required: allow app role to access table (otherwise "permission denied for table users")
grant usage on schema public to anon, authenticated;
grant all on table public.users to anon, authenticated;

-- =============================================================================
-- 2. JOBS
-- =============================================================================
-- Workers only see jobs where assigned_to = their auth.uid(). Assign jobs by
-- setting assigned_to to the worker's UUID (from Authentication → Users).
create table if not exists public.jobs (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  latitude double precision,
  longitude double precision,
  status text not null default 'pending' check (status in ('pending', 'in_progress', 'completed')),
  assigned_to uuid references public.users(id) on delete set null,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

alter table public.jobs enable row level security;

-- Workers: only jobs assigned to them
create policy "Workers see assigned jobs"
  on public.jobs for select
  using (assigned_to = auth.uid());

-- Admins: see all jobs (so "My Jobs" shows full list for admin role)
create policy "Admins see all jobs"
  on public.jobs for select
  using (
    exists (select 1 from public.users where id = auth.uid() and role = 'admin')
  );

-- Workers: can update only their assigned jobs (e.g. status)
create policy "Workers update assigned jobs"
  on public.jobs for update
  using (assigned_to = auth.uid());

grant all on table public.jobs to anon, authenticated;

-- =============================================================================
-- 3. JOB PHOTOS
-- =============================================================================
create table if not exists public.job_photos (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs(id) on delete cascade,
  image_url text not null,
  type text not null default 'before' check (type in ('before', 'after')),
  created_at timestamptz default now()
);

alter table public.job_photos enable row level security;

-- Workers: only photos for jobs assigned to them
create policy "Workers see photos of assigned jobs"
  on public.job_photos for select
  using (
    exists (
      select 1 from public.jobs
      where jobs.id = job_photos.job_id and jobs.assigned_to = auth.uid()
    )
  );

create policy "Workers insert photos for assigned jobs"
  on public.job_photos for insert
  with check (
    exists (
      select 1 from public.jobs
      where jobs.id = job_photos.job_id and jobs.assigned_to = auth.uid()
    )
  );

grant all on table public.job_photos to anon, authenticated;

-- =============================================================================
-- 4. JOB EVENTS (activity timeline)
-- =============================================================================
-- event_type: job_created, worker_assigned, worker_arrived, before_photo_uploaded,
--             job_started, after_photo_uploaded, job_completed
create table if not exists public.job_events (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs(id) on delete cascade,
  user_id uuid references public.users(id) on delete set null,
  event_type text not null,
  created_at timestamptz default now()
);

create index if not exists idx_job_events_job_id on public.job_events(job_id);
create index if not exists idx_job_events_created_at on public.job_events(created_at desc);

alter table public.job_events enable row level security;

-- Workers: see events only for jobs assigned to them
create policy "Workers see events of assigned jobs"
  on public.job_events for select
  using (
    exists (
      select 1 from public.jobs
      where jobs.id = job_events.job_id and jobs.assigned_to = auth.uid()
    )
  );

-- Workers: insert events only for jobs assigned to them
create policy "Workers insert events for assigned jobs"
  on public.job_events for insert
  with check (
    exists (
      select 1 from public.jobs
      where jobs.id = job_events.job_id and jobs.assigned_to = auth.uid()
    )
  );

grant all on table public.job_events to anon, authenticated;

-- =============================================================================
-- 5. STORAGE BUCKET (job_photos)
-- =============================================================================
-- Create bucket in Dashboard: Storage -> New bucket -> "job_photos"
-- Then add policy (Storage policies in Dashboard or via SQL):

-- insert policy: authenticated users can upload to job_photos/{job_id}/{type}/
-- select policy: authenticated users can read from job_photos/

-- Example policy (run in SQL or use Dashboard):
-- insert into storage.buckets (id, name, public) values ('job_photos', 'job_photos', true);
-- create policy "Authenticated upload job photos"
--   on storage.objects for insert to authenticated
--   with check (bucket_id = 'job_photos');
-- create policy "Public read job photos"
--   on storage.objects for select to public
--   using (bucket_id = 'job_photos');
