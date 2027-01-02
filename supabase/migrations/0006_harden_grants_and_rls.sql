-- Additive migration 0006: Tighten table privileges & force RLS on feedback_submissions.
-- Removes unused TRUNCATE/REFERENCES/TRIGGER privileges from anon & authenticated
-- on all public tables, and enables FORCE ROW LEVEL SECURITY on feedback_submissions.

alter table public.feedback_submissions force row level security;

revoke truncate, references, trigger on all tables in schema public from anon, authenticated;
revoke all on table public.feedback_submissions from public, anon, authenticated;
