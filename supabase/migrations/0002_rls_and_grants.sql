-- PosterMint Migration 0002: Strict RLS Policies, Grants & Storage Rules

-- Helper function checking active server-verified Pro entitlement
create or replace function public.has_active_pro(p_uid uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.entitlements e
    where e.user_id = p_uid
      and e.plan = 'pro'
      and e.status in ('active', 'grace')
      and (e.expires_at is null or e.expires_at > now())
  );
$$;

revoke all on function public.has_active_pro(uuid) from public;
grant execute on function public.has_active_pro(uuid) to authenticated, service_role;

-- Enable & FORCE RLS on EVERY table
alter table public.profiles enable row level security;
alter table public.profiles force row level security;
alter table public.consents enable row level security;
alter table public.consents force row level security;
alter table public.public_assets enable row level security;
alter table public.public_assets force row level security;
alter table public.user_assets enable row level security;
alter table public.user_assets force row level security;
alter table public.businesses enable row level security;
alter table public.businesses force row level security;
alter table public.templates enable row level security;
alter table public.templates force row level security;
alter table public.template_versions enable row level security;
alter table public.template_versions force row level security;
alter table public.palettes enable row level security;
alter table public.palettes force row level security;
alter table public.designs enable row level security;
alter table public.designs force row level security;
alter table public.entitlements enable row level security;
alter table public.entitlements force row level security;
alter table public.purchases enable row level security;
alter table public.purchases force row level security;
alter table public.rtdn_events enable row level security;
alter table public.rtdn_events force row level security;
alter table public.admin_users enable row level security;
alter table public.admin_users force row level security;
alter table public.admin_audit_logs enable row level security;
alter table public.admin_audit_logs force row level security;
alter table public.deletion_jobs enable row level security;
alter table public.deletion_jobs force row level security;

-- Explicit least-privilege REVOKEs (defense in depth alongside RLS)
revoke all on public.purchases, public.rtdn_events, public.admin_users,
  public.admin_audit_logs, public.deletion_jobs from anon, authenticated;

revoke insert, update, delete on public.entitlements, public.templates,
  public.template_versions, public.palettes, public.public_assets from anon, authenticated;

-- Column-level lock: users cannot spoof profiles.phone or profiles.id (S-06)
revoke update on public.profiles from authenticated;
grant update (name, language) on public.profiles to authenticated;

-- Column-level lock: users cannot self-mark user_assets.status = 'ready' or spoof dimensions (S-08)
revoke update on public.user_assets from authenticated;
grant select, insert, delete on public.user_assets to authenticated;

-- profiles
create policy profiles_select_own on public.profiles
  for select to authenticated using (id = auth.uid());
create policy profiles_update_own on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- consents (append-only; withdraw via RPC)
create policy consents_select_own on public.consents
  for select to authenticated using (user_id = auth.uid());
create policy consents_insert_own on public.consents
  for insert to authenticated with check (user_id = auth.uid() and withdrawn_at is null);

-- public_assets
create policy public_assets_read_all on public.public_assets
  for select to anon, authenticated using (true);

-- user_assets (strictly owner-only, pending only on client insert)
create policy user_assets_select_own on public.user_assets
  for select to authenticated using (owner_id = auth.uid());
create policy user_assets_insert_own on public.user_assets
  for insert to authenticated with check (
    owner_id = auth.uid()
    and status = 'pending'
    and storage_path like (auth.uid()::text || '/%')
  );
create policy user_assets_delete_own on public.user_assets
  for delete to authenticated using (owner_id = auth.uid());

-- businesses
create policy businesses_all_own on public.businesses
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- templates (published metadata only)
create policy templates_read_published on public.templates
  for select to anon, authenticated using (status = 'published');

-- template_versions (S-03: free published OR active pro OR owns existing design referencing version)
create policy template_versions_read_gated on public.template_versions
  for select to authenticated using (
    status = 'published'
    and exists (
      select 1 from public.templates t
      where t.id = template_versions.template_id
        and t.status = 'published'
        and (
          t.is_premium = false
          or public.has_active_pro(auth.uid())
          or exists (
            select 1 from public.designs d
            where d.user_id = auth.uid()
              and d.template_id = template_versions.template_id
              and d.template_version = template_versions.version
          )
        )
    )
  );

-- palettes (S-07: parent template must be published)
create policy palettes_read_published on public.palettes
  for select to anon, authenticated using (
    exists (
      select 1 from public.templates t
      where t.id = palettes.template_id and t.status = 'published'
    )
  );

-- designs (direct client INSERT/UPDATE blocked; use save_design RPC for S-09/S-18 checks)
revoke insert, update on public.designs from authenticated;
create policy designs_select_own on public.designs
  for select to authenticated using (user_id = auth.uid());
create policy designs_delete_own on public.designs
  for delete to authenticated using (user_id = auth.uid());

-- entitlements (owner read only)
create policy entitlements_select_own on public.entitlements
  for select to authenticated using (user_id = auth.uid());

-- Storage buckets (templates public read, user-photos PRIVATE, NO SVG uploads, S-08)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('templates', 'templates', true, 5242880, array['image/webp', 'image/png', 'image/jpeg', 'font/ttf', 'font/woff2']),
  ('user-photos', 'user-photos', false, 10485760, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- Storage RLS for user-photos: strictly scoped to {auth.uid()}/ prefix
create policy user_photos_select_own on storage.objects
  for select to authenticated using (
    bucket_id = 'user-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy user_photos_insert_own on storage.objects
  for insert to authenticated with check (
    bucket_id = 'user-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy user_photos_delete_own on storage.objects
  for delete to authenticated using (
    bucket_id = 'user-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
