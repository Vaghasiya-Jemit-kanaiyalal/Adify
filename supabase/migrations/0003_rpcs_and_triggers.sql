-- PosterMint Migration 0003: Atomic RPCs & Integrity Triggers

-- 1. Auto-create profile when a new auth user signs up (phone synced server-side, S-06)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, phone, updated_at)
  values (new.id, coalesce(new.phone, ''), now())
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2. Keep profiles.phone strictly synced from auth.users.phone
create or replace function public.sync_user_phone()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.phone is distinct from old.phone then
    update public.profiles
      set phone = coalesce(new.phone, ''), updated_at = now()
      where id = new.id;
  end if;
  return new;
end;
$$;

drop trigger if exists on_auth_user_phone_updated on auth.users;
create trigger on_auth_user_phone_updated
  after update of phone on auth.users
  for each row execute function public.sync_user_phone();

-- 3. Immutable published template_versions (S-15)
create or replace function public.prevent_published_template_mutation()
returns trigger
language plpgsql
as $$
begin
  if old.status = 'published' then
    raise exception 'Published template_versions rows are immutable (template_id=%, version=%)',
      old.template_id, old.version;
  end if;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_template_versions_immutable on public.template_versions;
create trigger trg_template_versions_immutable
  before update or delete on public.template_versions
  for each row execute function public.prevent_published_template_mutation();

-- 4. Server-side updated_at trigger
create or replace function public.set_server_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_server_updated_at();

drop trigger if exists trg_businesses_updated_at on public.businesses;
create trigger trg_businesses_updated_at
  before update on public.businesses
  for each row execute function public.set_server_updated_at();

-- 5. Atomic save_design RPC (enforces optimistic revision lock S-09 + premium entitlement S-18)
create or replace function public.save_design(
  p_id uuid,
  p_title text,
  p_template_id text,
  p_template_version integer,
  p_document jsonb,
  p_expected_revision integer default null
)
returns public.designs
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_existing public.designs;
  v_is_premium boolean;
  v_tpl_status text;
  v_saved public.designs;
  v_asset_id text;
begin
  if v_uid is null then
    raise exception 'UNAUTHENTICATED' using errcode = '42501';
  end if;

  if pg_column_size(p_document) > 262144 then
    raise exception 'DOCUMENT_TOO_LARGE' using errcode = '22023';
  end if;

  -- Verify template exists and is published
  select t.is_premium, tv.status
    into v_is_premium, v_tpl_status
    from public.templates t
    join public.template_versions tv
      on tv.template_id = t.id and tv.version = p_template_version
    where t.id = p_template_id;

  if v_tpl_status is distinct from 'published' then
    raise exception 'TEMPLATE_NOT_PUBLISHED' using errcode = '42501';
  end if;

  -- Check referenced user asset ownership if provided inside document->imageAssetIds
  if jsonb_typeof(p_document -> 'imageAssetIds') = 'object' then
    for v_asset_id in
      select value from jsonb_each_text(p_document -> 'imageAssetIds')
    loop
      if v_asset_id ~* '://|\.\.' then
        raise exception 'INVALID_ASSET_REF' using errcode = '22023';
      end if;
      if not exists (
        select 1 from public.user_assets ua
        where ua.id::text = v_asset_id and ua.owner_id = v_uid and ua.status = 'ready'
      ) and not exists (
        select 1 from public.public_assets pa
        where pa.id::text = v_asset_id
      ) then
        raise exception 'FOREIGN_ASSET_REF' using errcode = '42501';
      end if;
    end loop;
  end if;

  select * into v_existing from public.designs where id = p_id for update;

  if found then
    if v_existing.user_id <> v_uid then
      raise exception 'FORBIDDEN_DESIGN' using errcode = '42501';
    end if;
    if p_expected_revision is null or v_existing.revision <> p_expected_revision then
      raise exception 'REVISION_CONFLICT' using errcode = '40001';
    end if;
    update public.designs
      set title = left(coalesce(nullif(btrim(p_title), ''), 'Untitled'), 120),
          document = p_document,
          revision = v_existing.revision + 1,
          updated_at = now()
      where id = p_id
      returning * into v_saved;
  else
    -- S-18: New design referencing a premium template requires active entitlement
    if v_is_premium and not public.has_active_pro(v_uid) then
      raise exception 'ENTITLEMENT_REQUIRED' using errcode = '42501';
    end if;
    insert into public.designs (
      id, user_id, title, template_id, template_version, document, revision, updated_at
    ) values (
      p_id, v_uid, left(coalesce(nullif(btrim(p_title), ''), 'Untitled'), 120),
      p_template_id, p_template_version, p_document, 1, now()
    ) returning * into v_saved;
  end if;

  return v_saved;
end;
$$;

revoke all on function public.save_design(uuid, text, text, integer, jsonb, integer) from public;
grant execute on function public.save_design(uuid, text, text, integer, jsonb, integer) to authenticated;

-- 6. Withdraw DPDP consent RPC
create or replace function public.withdraw_consent(p_consent_id uuid)
returns public.consents
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_row public.consents;
begin
  if v_uid is null then
    raise exception 'UNAUTHENTICATED' using errcode = '42501';
  end if;
  update public.consents
    set withdrawn_at = now()
    where id = p_consent_id and user_id = v_uid and withdrawn_at is null
    returning * into v_row;
  if not found then
    raise exception 'CONSENT_NOT_FOUND' using errcode = 'P0002';
  end if;
  return v_row;
end;
$$;

revoke all on function public.withdraw_consent(uuid) from public;
grant execute on function public.withdraw_consent(uuid) to authenticated;
