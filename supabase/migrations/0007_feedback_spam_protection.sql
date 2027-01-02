-- Additive migration 0007: Privacy-preserving guest spam protection for feedback_submissions.
-- Stores ONLY keyed SHA-256 hashes (never raw IP addresses).

alter table public.feedback_submissions
  add column if not exists ip_hash text check (ip_hash is null or char_length(ip_hash) = 64),
  add column if not exists dedupe_hash text check (dedupe_hash is null or char_length(dedupe_hash) = 64);

create index if not exists idx_feedback_submissions_ip_created
  on public.feedback_submissions (ip_hash, created_at desc)
  where ip_hash is not null;

create index if not exists idx_feedback_submissions_dedupe_created
  on public.feedback_submissions (dedupe_hash, created_at desc)
  where dedupe_hash is not null;

-- Keep strict least-privilege grants (server-only service_role; zero anon/authenticated access).
revoke all on table public.feedback_submissions from public, anon, authenticated;
grant select, insert on table public.feedback_submissions to service_role;
