-- Run this ONCE in Supabase: SQL Editor → New query → paste → Run
-- Fixes "permission denied for table users" (42501)

-- 1. Schema usage
GRANT USAGE ON SCHEMA public TO anon, authenticated;

-- 2. Table access (RLS will still restrict which rows they see)
GRANT ALL ON TABLE public.users TO anon, authenticated;
GRANT ALL ON TABLE public.jobs TO anon, authenticated;
GRANT ALL ON TABLE public.job_photos TO anon, authenticated;

-- 3. If you use storage, ensure bucket policies exist (see schema.sql storage section)
