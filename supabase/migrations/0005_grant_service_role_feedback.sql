-- Additive migration 0005: Explicitly grant least-privilege SELECT/INSERT to
-- `service_role` on `public.feedback_submissions` so the `submit-feedback` Edge
-- Function can write rows and enforce the per-user hourly cap.
-- Strictly NO privileges granted to `public`, `anon`, or `authenticated`.

grant select, insert on table public.feedback_submissions to service_role;
