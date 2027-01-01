-- Additive migration 0004: Private owner-only feedback & GO Poster Pro interest inbox.
-- Strictly server-only: anon and authenticated users have ZERO SELECT/INSERT/UPDATE/DELETE access.
-- All submissions enter via the validated `submit-feedback` Edge Function (`service_role`).

create table if not exists public.feedback_submissions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  kind text not null check (kind in ('feedback', 'pro_interest')),
  category text not null default 'general'
    check (category in ('general', 'bug', 'feature', 'template', 'pro_interest')),
  message text not null check (char_length(message) between 1 and 500),
  contact text check (contact is null or char_length(contact) <= 100),
  app_language text not null default 'en' check (app_language in ('en', 'hi', 'gu')),
  created_at timestamptz not null default now()
);

create index if not exists idx_feedback_submissions_created_at
  on public.feedback_submissions (created_at desc);

alter table public.feedback_submissions enable row level security;

revoke all on table public.feedback_submissions from public, anon, authenticated;
