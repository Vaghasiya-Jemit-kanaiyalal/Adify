-- PosterMint pgTAP Negative Security Test Suite (S-01 through S-18)
-- Run against a local Supabase Postgres instance: `supabase test db`

begin;
select plan(14);

-- Seed two test users, one free template, one paid template, one draft template
insert into auth.users (id, phone) values
  ('11111111-1111-1111-1111-111111111111', '+919000000001'),
  ('22222222-2222-2222-2222-222222222222', '+919000000002');

insert into public.templates (id, category, format, latest_version, is_premium, status) values
  ('tpl_free', 'fast_food', 'visiting_card', 1, false, 'published'),
  ('tpl_pro', 'fast_food', 'poster_a4', 1, true, 'published'),
  ('tpl_draft', 'fast_food', 'poster_a4', 1, false, 'draft');

insert into public.template_versions (template_id, version, schema, status) values
  ('tpl_free', 1, '{"schemaVersion":1}'::jsonb, 'published'),
  ('tpl_pro', 1, '{"schemaVersion":1}'::jsonb, 'published'),
  ('tpl_draft', 1, '{"schemaVersion":1}'::jsonb, 'draft');

insert into public.palettes (template_id, colors) values
  ('tpl_draft', '{"primary":"#111111"}'::jsonb),
  ('tpl_free', '{"primary":"#B91C1C"}'::jsonb);

-- Act as User A
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';

-- 1. S-06: User A cannot update profiles.phone
select throws_ok(
  $$update public.profiles set phone = '+919999999999' where id = '11111111-1111-1111-1111-111111111111'$$,
  '42501',
  null,
  'S-06: User cannot mutate profiles.phone'
);

-- 2. S-07: User A cannot read palette of draft template
select is(
  (select count(*)::int from public.palettes where template_id = 'tpl_draft'),
  0,
  'S-07: Draft template palettes are hidden'
);

-- 3. S-03: Free User A cannot read paid template_versions schema
select is(
  (select count(*)::int from public.template_versions where template_id = 'tpl_pro'),
  0,
  'S-03: Free user cannot read premium template schema'
);

-- 4. S-18: Free User A cannot create design referencing premium template
select throws_ok(
  $$select public.save_design('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Hack', 'tpl_pro', 1, '{}'::jsonb, null)$$,
  '42501',
  null,
  'S-18: Free user blocked from creating design on paid template'
);

-- 5. S-05: User A cannot insert into public_assets
select throws_ok(
  $$insert into public.public_assets (storage_path, source, license, mime_type, width, height) values ('x/y.png','postermint_curated','cc0','image/png',100,100)$$,
  '42501',
  null,
  'S-05: User cannot insert into public_assets'
);

-- 6. S-08: User A cannot self-mark user_assets as ready
select throws_ok(
  $$insert into public.user_assets (owner_id, storage_path, mime_type, bytes, status) values ('11111111-1111-1111-1111-111111111111','11111111-1111-1111-1111-111111111111/a.png','image/png',100,'ready')$$,
  '42501',
  null,
  'S-08: User cannot self-insert ready user_assets'
);

-- 7. S-01: User A cannot read purchases table
select throws_ok(
  $$select count(*) from public.purchases$$,
  '42501',
  null,
  'S-01: purchases table is server-only'
);

-- 8. S-01: User A cannot self-grant entitlement
select throws_ok(
  $$insert into public.entitlements (user_id, plan, status) values ('11111111-1111-1111-1111-111111111111','pro','active')$$,
  '42501',
  null,
  'S-01: User cannot self-write entitlements'
);

-- 9. S-09: Valid save_design succeeds at revision 1, stale revision fails
select isnt(
  (select id from public.save_design('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'My Card', 'tpl_free', 1, '{}'::jsonb, null)),
  null,
  'S-09: Valid free design saved at revision 1'
);

select throws_ok(
  $$select public.save_design('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Stale', 'tpl_free', 1, '{}'::jsonb, 99)$$,
  '40001',
  null,
  'S-09: Stale revision rejected with conflict'
);

-- 10. Cross-user IDOR: Switch to User B — cannot see User A design
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
select is(
  (select count(*)::int from public.designs where id = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'),
  0,
  'IDOR: User B cannot read User A design'
);

-- 11. S-15: Published template_versions cannot be mutated even by service/postgres
reset role;
select throws_ok(
  $$update public.template_versions set schema = '{}'::jsonb where template_id = 'tpl_free' and version = 1$$,
  null,
  null,
  'S-15: Published template_versions row is immutable'
);

-- 12. Owner-only inbox: authenticated users cannot read or insert feedback_submissions directly
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
select throws_ok(
  $$select count(*) from public.feedback_submissions$$,
  '42501',
  null,
  'Owner-only inbox: authenticated user cannot read feedback_submissions'
);
select throws_ok(
  $$insert into public.feedback_submissions (kind, category, message, app_language) values ('feedback', 'general', 'direct bypass', 'en')$$,
  '42501',
  null,
  'Owner-only inbox: authenticated user cannot bypass Edge Function to insert feedback'
);

select * from finish();
rollback;
