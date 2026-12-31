-- PosterMint Migration 0001: Hardened Initial Schema
-- Covers S-01 through S-18 from docs/security-audit-proof.md

create extension if not exists "pgcrypto";

-- 1. profiles (id = auth.uid(); phone strictly synced from auth.users)
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '' check (char_length(name) <= 120),
  phone text not null default '',
  language text not null default 'en' check (language in ('en', 'hi', 'gu')),
  updated_at timestamptz not null default now()
);

-- 2. consents (India DPDP append-only consent audit trail, S-14)
create table public.consents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  policy_version text not null check (char_length(policy_version) <= 20),
  purpose text not null check (char_length(purpose) <= 80),
  granted_at timestamptz not null default now(),
  withdrawn_at timestamptz
);
create index idx_consents_user_policy on public.consents (user_id, policy_version);

-- 3. public_assets (admin/service-write only; prevents user->public hijack, S-05)
create table public.public_assets (
  id uuid primary key default gen_random_uuid(),
  storage_path text not null unique,
  source text not null check (source in ('postermint_curated', 'licensed_stock')),
  license text not null check (char_length(license) <= 120),
  mime_type text not null check (mime_type in ('image/jpeg', 'image/png', 'image/webp')),
  width integer not null check (width > 0 and width <= 4096),
  height integer not null check (height > 0 and height <= 4096),
  created_at timestamptz not null default now()
);

-- 4. user_assets (strictly owner-only; metadata/status server-written via finalize-upload, S-05, S-08)
create table public.user_assets (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  storage_path text not null unique check (
    storage_path like (owner_id::text || '/%')
    and position('..' in storage_path) = 0
  ),
  mime_type text not null check (mime_type in ('image/jpeg', 'image/png', 'image/webp')),
  bytes integer not null check (bytes > 0 and bytes <= 10485760),
  width integer check (width is null or (width > 0 and width <= 4096)),
  height integer check (height is null or (height > 0 and height <= 4096)),
  status text not null default 'pending' check (status in ('pending', 'ready', 'rejected')),
  created_at timestamptz not null default now()
);
create index idx_user_assets_owner_status on public.user_assets (owner_id, status, created_at desc);

-- 5. businesses
create table public.businesses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) <= 120),
  address text not null default '' check (char_length(address) <= 300),
  logo_asset_id uuid references public.user_assets(id) on delete set null,
  brand_colors jsonb not null default '{}'::jsonb check (pg_column_size(brand_colors) <= 4096),
  menu jsonb not null default '[]'::jsonb check (pg_column_size(menu) <= 32768),
  updated_at timestamptz not null default now()
);
create index idx_businesses_user on public.businesses (user_id);

-- 6. templates (metadata + thumbnail only; paid schema lives in gated template_versions, S-03)
create table public.templates (
  id text primary key check (char_length(id) <= 80),
  category text not null check (char_length(category) <= 40),
  format text not null check (format in ('visiting_card', 'poster_a4', 'social_story', 'menu_card')),
  latest_version integer not null default 1 check (latest_version >= 1),
  thumb_path text not null default '',
  is_premium boolean not null default false,
  status text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  created_at timestamptz not null default now()
);
create index idx_templates_cat_fmt_status on public.templates (category, format, status);

-- 7. template_versions (immutable once published, S-03, S-15)
create table public.template_versions (
  template_id text not null references public.templates(id) on delete restrict,
  version integer not null check (version >= 1),
  schema jsonb not null check (pg_column_size(schema) <= 65536),
  schema_version integer not null default 1 check (schema_version = 1),
  status text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  published_at timestamptz,
  primary key (template_id, version)
);

-- 8. palettes (SELECT restricted to published parent templates, S-07)
create table public.palettes (
  id uuid primary key default gen_random_uuid(),
  template_id text not null references public.templates(id) on delete cascade,
  colors jsonb not null check (pg_column_size(colors) <= 4096)
);
create index idx_palettes_template on public.palettes (template_id);

-- 9. designs (optimistic lock integer revision + 256 KB cap, S-09, S-18)
create table public.designs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null default 'Untitled' check (char_length(title) <= 120),
  template_id text not null,
  template_version integer not null,
  document jsonb not null check (pg_column_size(document) <= 262144),
  revision integer not null default 1 check (revision >= 1),
  updated_at timestamptz not null default now(),
  foreign key (template_id, template_version) references public.template_versions(template_id, version)
);
create index idx_designs_user_updated on public.designs (user_id, updated_at desc);

-- 10. entitlements (owner SELECT only; server write only)
create table public.entitlements (
  user_id uuid primary key references auth.users(id) on delete cascade,
  plan text not null default 'free' check (plan in ('free', 'pro')),
  status text not null default 'inactive' check (status in ('inactive', 'active', 'grace', 'canceled', 'expired')),
  expires_at timestamptz,
  source_env text not null default 'production' check (source_env in ('sandbox', 'production')),
  updated_at timestamptz not null default now()
);

-- 11. purchases (server-only; UNIQUE token_hash & order_id prevent replay, S-01, S-12)
create table public.purchases (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  product_id text not null check (char_length(product_id) <= 100),
  token_hash text not null unique,
  order_id text not null unique,
  encrypted_token text not null,
  state text not null check (state in ('pending', 'active', 'canceled', 'expired', 'refunded', 'revoked')),
  environment text not null check (environment in ('sandbox', 'production')),
  acknowledged_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_purchases_user_state on public.purchases (user_id, state);

-- 12. rtdn_events (idempotency log for Google Play Pub/Sub, S-02)
create table public.rtdn_events (
  message_id text primary key,
  token_hash text,
  event_type text not null,
  processed_at timestamptz not null default now()
);

-- 13. admin_users (server-only RBAC source of truth; NEVER trust user_metadata, S-04)
create table public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('admin', 'publisher')),
  created_at timestamptz not null default now()
);

-- 14. admin_audit_logs (append-only server log, S-04)
create table public.admin_audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid not null,
  action text not null,
  target_type text not null,
  target_id text not null,
  diff_summary jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- 15. deletion_jobs (resumable DPDP erasure tracking, S-12)
create table public.deletion_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  status text not null default 'queued' check (status in ('queued', 'in_progress', 'completed', 'failed')),
  step text not null default 'init',
  error_code text,
  created_at timestamptz not null default now(),
  completed_at timestamptz
);
