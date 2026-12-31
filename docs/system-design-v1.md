# PosterMint: System Design v1.1 (Hardened & Modular)

> Official app/repo name: **PosterMint** (earlier working title: DukaanKit)
> Baseline date: 31 December 2026 | Platform: Android first | Category: Fast food | Languages: English, Hindi, Gujarati
>
> Numbers marked as **target** are goals to test on hardware, not measured results.
> Every change from the original v1 draft is traced to an attacker-view finding in [security-audit-proof.md](file:///d:/APPLICATIONS/PosterMint/docs/security-audit-proof.md).

## 1. Scope & Targets
- **MVP**: phone OTP login, business profile, template gallery, offline-capable editor with photo upload, PNG & print PDF export, sharing, cloud save, Google Play subscription.
- **Later**: AI copywriting, background removal, print ordering, iOS, reseller accounts.
- **Targets**: gallery opens `< 2 s` on a 3 GB RAM phone, edits feel instant, export `< 5 s`, crash-free sessions `> 99.5%`, editor works offline.

## 2. Architecture
```text
Flutter app
  UI -> state (Riverpod) -> repository contracts
  data adapters (Supabase remote, Drift local cache, secure storage)
  packages/renderer (pure Dart schema validator, layout, painter)
  export engine (background isolate -> PNG / raster-in-PDF -> temp FileProvider)
        | HTTPS (TLS, cleartext disabled) + short-lived JWT + Play Integrity (sensitive calls)
Supabase (separate dev / staging / prod projects)
  Auth (phone OTP via SMS provider, country allowlist + rate limits + spend cap)
  Postgres + RLS (USING + WITH CHECK) + explicit REVOKEs + triggers
  Storage + CDN (public templates/fonts bucket; PRIVATE user photos bucket)
  Edge Functions (verify-purchase, play-notifications, publish-template,
                  prepare-upload / finalize-upload, save-design RPC, delete-account)
        |
Google Play Billing + RTDN Pub/Sub (OIDC-verified) + crash/analytics (PII-redacted)
```
- **Key decision**: Render and export on the phone (zero per-export cost, works offline).
- **Accepted MVP trade-off**: A modified APK could remove the client-side watermark. Mitigated (not eliminated) by server-gating premium template schema downloads and keeping billing/entitlements server-authoritative.

## 3. Modular Repository Structure
```text
packages/
  renderer/              # Pure Dart package — NO Flutter UI, Supabase, Drift, or HTTP imports
    lib/schema/          # Strict validator, bounds, font/bind allowlists, contrast token resolver
    lib/layout/          # Text fitting (bounded iterations), box math, bleed geometry
    lib/painter/         # Abstract canvas/scene graph commands
    test/                # Unit + fuzz tests (runs via `dart test` standalone)

lib/
  core/                  # theme, router, typed errors, l10n (en/hi/gu), logger (PII redaction)
  data/
    contracts/           # Abstract repository interfaces & domain models (no Supabase types)
    remote/              # Supabase API adapters, signed URL client, Edge Function callers
    local/               # Drift DB, offline template cache, Keystore secure token storage
    repositories/        # Orchestration (offline-first, sync, cache invalidation on logout)
  features/
    auth/                # Phone OTP flow, consent capture, session lifecycle
    profile/             # Business profile & menu editor
    gallery/             # Paginated templates, category/format filters, WebP thumbnails
    editor/              # Canvas host, contextual bottom sheet, undo/redo stack
    export/              # Isolate renderer adapter, PDF wrapper, temp file cleanup, share sheet
    billing/             # Play Billing client adapter, entitlement display, sub management link

supabase/
  migrations/            # Versioned SQL migrations only (no manual prod schema edits)
  functions/
    _shared/             # Auth/JWT helpers, strict schema validator, idempotency, error redaction
    verify-purchase/
    play-notifications/
    publish-template/
    finalize-upload/     # Magic bytes, dimension cap, EXIF/GPS strip + re-encode
    delete-account/      # Idempotent DPDP erasure pipeline
  tests/                 # Automated cross-user RLS negative tests, RPC & replay tests

scripts/
  check_boundaries.dart  # CI check blocking forbidden cross-layer imports
```

**Hard Rule**: `features/*` depend only on `core/*`, `data/contracts/*`, and Riverpod providers — **never** on `supabase_flutter` or `data/remote/*`. `packages/renderer/` has zero network, DB, or Material UI dependencies.

## 4. Hardened Data Model (Versioned Migrations)
All tables enable RLS (`ALTER TABLE ... ENABLE ROW LEVEL SECURITY; FORCE ROW LEVEL SECURITY;`) and apply explicit `REVOKE` before granting minimum privileges.

| Table | Main fields | Access & Integrity Rules |
|---|---|---|
| `profiles` | `id (= auth.uid() PK)`, `name`, `phone (sync-only)`, `language`, `updated_at` | Owner `SELECT`/`UPDATE` (`name`, `language` only). `phone` synced strictly from `auth.users.phone` via trigger; client cannot mutate `id`/`phone`. |
| `consents` | `id`, `user_id`, `policy_version`, `purpose`, `granted_at (DB now())`, `withdrawn_at` | Owner `SELECT`/`INSERT` (`user_id = auth.uid()`, append-only, server sets `granted_at`); `withdrawn_at` set via RPC. Required for India DPDP audit trail. |
| `businesses` | `id`, `user_id`, `name`, `address`, `logo_asset_id`, `brand_colors`, `menu`, `updated_at` | Owner `USING`/`WITH CHECK` (`user_id = auth.uid()`). Size/count CHECK constraints on `menu` & `brand_colors`. |
| `templates` | `id`, `category`, `format`, `latest_version`, `thumb_path`, `is_premium`, `status`, `created_at` | `SELECT` only when `status = 'published'`. Admin write via `publish-template` only. Metadata + WebP thumbnail only (no full paid schema here). |
| `template_versions` | `(template_id, version) PK`, `schema`, `schema_version`, `status`, `published_at` | **Immutable** once `status = 'published'` (DB trigger blocks `UPDATE`/`DELETE`). `SELECT` requires parent published AND (`is_premium = false` OR server-verified active entitlement OR owning an existing design referencing it). |
| `palettes` | `id`, `template_id`, `colors` | `SELECT` only if parent `templates.status = 'published'`. |
| `designs` | `id`, `user_id`, `template_id`, `template_version`, `document`, `revision`, `updated_at` | Owner `USING`/`WITH CHECK`. **New design creation via `save_design` verifies `is_premium = false` OR active entitlement** (prevents free unlock of paid `template_versions`). `revision` integer starts at 1; server sets `updated_at = now()`. `pg_column_size(document) <= 262144` (256 KB). Image refs restricted to owned `user_assets` or allowlisted `public_assets`. |
| `public_assets` | `id`, `path`, `source`, `license`, `width`, `height`, `mime_type` | Public `SELECT`; **admin/service write only**. Users can never publish into this table. |
| `user_assets` | `id`, `owner_id`, `storage_path`, `mime_type`, `bytes`, `width`, `height`, `status`, `created_at` | Strictly owner-only (`owner_id = auth.uid()`). `storage_path` must start with `{auth.uid()}/`. `status`, `mime_type`, `bytes`, `width`, `height` are **server-written only** via `finalize-upload` (client cannot self-mark `ready`). |
| `entitlements` | `user_id PK`, `plan`, `status`, `expires_at`, `source_env`, `updated_at` | Owner `SELECT` only. **All writes `REVOKE`d** from `anon`/`authenticated`; server `service_role` only. |
| `purchases` | `id`, `user_id (nullable post-delete)`, `product_id`, `token_hash UNIQUE`, `order_id UNIQUE`, `encrypted_token (Vault/KMS key)`, `state`, `environment`, `acknowledged_at`, `updated_at` | **Server-only** (`REVOKE ALL` from `anon`/`authenticated`). `UNIQUE(token_hash)` & `UNIQUE(order_id)` prevent cross-account replay. |
| `rtdn_events` | `message_id PK`, `token_hash`, `event_type`, `processed_at` | Server-only idempotency log for Google Pub/Sub RTDN notifications. |
| `admin_users` | `user_id PK`, `role`, `created_at` | Server-only RBAC source of truth (never `user_metadata`). |
| `admin_audit_logs` | `id`, `actor_id`, `action`, `target_type`, `target_id`, `diff_summary`, `created_at` | Server-only append-only audit log. |
| `deletion_jobs` | `id`, `user_id`, `status`, `step`, `error_code`, `created_at`, `completed_at` | Server-only resumable DPDP erasure tracking (purged of PII on completion). |

**Indexes**:
- `templates (category, format, status)`
- `designs (user_id, updated_at DESC)`
- `user_assets (owner_id, status, created_at DESC)`
- `purchases (user_id, state)` and unique indexes on `token_hash`, `order_id`
- `consents (user_id, policy_version)`

## 5. Template Format (Validated & Deterministic)
```json
{
  "schemaVersion": 1,
  "size": {"w": 89, "h": 51, "unit": "mm", "bleed": 3},
  "colors": {"primary": "#B91C1C", "accent": "#FACC15", "text": "#FFFFFF"},
  "layers": [
    {"type": "image", "bind": "photo", "box": [0.58, 0, 0.42, 1], "fit": "cover"},
    {"type": "text", "bind": "business.name", "box": [0.06, 0.3, 0.48, 0.2], "color": "$primaryText", "font": "Baloo", "maxLines": 2, "autoFit": true}
  ]
}
```
- **Hard validator limits** (enforced identically in `publish-template` AND `packages/renderer`):
  - Max layers: `64`; max JSON nesting depth: `8`; max template bytes: `64 KB`.
  - Numeric values must be finite (`!isNaN && !isInfinite`); `box` values clamped/validated against safe bounds (`-0.2..1.2` for bleed allowance, `w > 0`, `h > 0`).
  - `type`, `fit`, `bind`, `unit`, and `font` must match strict allowlists (no font file path traversal, no external URLs).
  - Colors must match `^#[0-9A-Fa-f]{6}$` or allowed derived tokens (`$primaryText`, `$accentText`, etc.).
  - Derived token `$primaryText`: deterministic WCAG 2.1 relative luminance contrast pick between `#000000` and `#FFFFFF` (always picks whichever yields higher contrast ratio, guaranteed `>= 4.5:1` for any RGB color).
  - Text bounds: max input length `500` chars per layer; `autoFit` uses bounded binary search (max `16` iterations) so malicious strings cannot hang the UI thread.
- Saved designs pin `(template_id, template_version)` pointing to immutable `template_versions`.

## 6. Hardened API Surface
| Operation | Method | Security & Integrity Rule |
|---|---|---|
| List templates | Supabase query (`templates`) | Paginated (`limit <= 30`), `status = 'published'` only; returns metadata + WebP thumbnail. |
| Fetch template schema | Supabase query (`template_versions`) | Immutable row; premium templates require server-verified active entitlement (or existing owned design). |
| Save design | Postgres RPC (`save_design`) | Authenticated owner; atomic optimistic lock checks `expected_revision` (rejects mismatch with `409`); server sets `updated_at = now()`; enforces 256 KB & layer/asset-ref validation. |
| Prepare photo upload | Edge Function (`prepare-upload`) or Storage policy | Auth required; server generates `{auth.uid()}/{uuid}.{ext}` (ignores client filename); short TTL signed upload URL (`<= 120 s`); allowed MIME only (`image/jpeg`, `image/png`, `image/webp` — **no SVG**); per-user size/rate quota. |
| Finalize photo upload | Edge Function (`finalize-upload`) | Verifies magic bytes, decodes image with pixel cap (e.g. `4096 x 4096`, blocks image bombs), **strips EXIF/GPS via re-encode**, writes clean copy, marks `user_assets.status = 'ready'`, deletes raw upload. |
| Verify purchase | Edge Function (`verify-purchase`) | Valid user JWT; checks `packageName` + `productId` allowlist; verifies directly with Google Play Developer API; rejects wrong `environment` (sandbox in prod); verifies `obfuscatedAccountId` matches hashed `auth.uid()`; atomic `UNIQUE(token_hash)` replay guard; **server-side acknowledge** with retry queue before 3-day auto-refund deadline. |
| Play notifications | Edge Function (`play-notifications`) | **Verifies Google Cloud Pub/Sub OIDC JWT** (signature, `iss`, `aud`, dedicated push `email`, `email_verified`); deduplicates `messageId` in `rtdn_events`; **always re-fetches state from Google Play API** (never trusts push body). |
| Publish template | Edge Function (`publish-template`) | Checks `admin_users` table (never `user_metadata`) + requires MFA (`aal2`); runs strict JSON schema validator; inserts new immutable `template_versions` row; logs to `admin_audit_logs`. |
| Delete account | Edge Function (`delete-account`) | Requires recent re-auth (`iat` freshness window); enqueues idempotent `deletion_jobs`: revoke sessions -> delete user storage prefix -> delete PII rows (`profiles`, `businesses`, `designs`, `user_assets`) -> unlink `purchases` while retaining non-reversible `token_hash`/`order_id` for anti-fraud & tax records -> delete `auth.users` row. Warns user to cancel active Play Store subscription (app cannot auto-cancel Play Billing on account delete). |

## 7. UI Design System
- Chrome: white and dark-grey surfaces with one brand color, indigo `#4338CA`. Templates provide visual variety.
- Type: Noto Sans family covering EN, HI, GU. Sizes: `12, 14, 16, 20, 28`.
- Spacing: `4, 8, 12, 16, 24`. Radius: `8` (controls), `16` (sheets).
- Navigation: Home, Templates, My designs, Profile.
- Editor: canvas on top, contextual tools in bottom sheet, undo/redo always visible.
- Accessibility: `48 dp` touch targets, readable contrast, scalable text.

## 8. Export & Print
- Renders the same scene graph at `300 DPI` inside a **background isolate** (keeps UI responsive; disposes `ui.Image`/bitmaps immediately to protect 3 GB RAM devices).
- Visiting card with 3 mm bleed: `95 x 57 mm`, ~`1122 x 673 px`.
- Hindi/Gujarati shaping can break in PDF vector text engines, so MVP embeds a high-res raster image in the PDF. Text is non-vector; CMYK and sharpness require a printer proof.
- Exports write to app-private temp cache (`getTemporaryDirectory()`), sanitize filenames (`DukaanKit_<safe_slug>_<ts>.<ext>`), share strictly via scoped Android `FileProvider` URI, and clean up temp files on completion/startup.

## 9. Security, Privacy & Device Hardening
- **DB**: `ENABLE` + `FORCE ROW LEVEL SECURITY` on every table; automated negative tests prove User A cannot read/write/delete User B's rows or unpublished/premium schemas.
- **Keys & Secrets**: Zero `service_role` keys, Play API credentials, or keystore passwords in client code, git, or public CI logs. App receives only public Supabase URL + anon key via build-time config.
- **Auth / Anti-SMS-Pumping**: Country code allowlist (`+91` MVP), per-phone/IP/device rate limits, Play Integrity / App Check + daily SMS spend cap & circuit breaker, short OTP TTL, max verify attempts, uniform error messages (no account enumeration).
- **Android Hardening**: `android:usesCleartextTraffic="false"`, `android:allowBackup="false"`, explicit `data_extraction_rules.xml`, release builds with `--obfuscate --split-debug-info`, auth tokens strictly in Keystore-backed `flutter_secure_storage` (never `SharedPreferences`), strict **wipe of user-scoped Drift DB, image cache & temp exports on logout/account switch**.
- **Privacy & India DPDP**: Minimum data collection, versioned consent recorded in `consents` (localized EN/HI/GU), server-side EXIF/GPS stripping, PII-free structured logs/analytics/crash breadcrumbs (redact phone, JWT, OTP, purchase token, full address), documented retention policy, DPDP deletion workflow.

## 10. Reliability, CI & Operations
- Separate `dev`, `staging`, and `prod` Supabase projects, Play Billing tracks, and signing keys (zero cross-environment token acceptance).
- CI on every merge: `dart format --output=none --set-exit-if-changed`, `flutter analyze`, `scripts/check_boundaries.dart`, `packages/renderer` standalone tests, secret scan (`gitleaks`), Supabase SQL migration lint + RLS negative-test suite, signed build.
- Staged Play Store rollout with rollback plan.
- Daily DB backup with **monthly restore drill** tested into an isolated environment.
- Alerts: Edge Function 5xx, OTP spend/failure spikes, purchase verify/ack failures (SLA alert well before 3-day auto-refund), RTDN dead-letter queue, backup failures.

## 11. Testing
- Unit & fuzz tests for `packages/renderer` (bounds, NaN/Inf, extreme strings, autoFit convergence, `$primaryText` contrast ratio).
- Golden image tests for every template in English, Hindi, and Gujarati with long names.
- Automated Supabase RLS & Edge Function security tests (cross-user IDOR, unpublished palette leak, premium schema gate, forged RTDN JWT, duplicate purchase replay, stale `revision` 409, SVG upload rejection, EXIF stripping check, JSON bomb rejection).
- Integration tests: login -> consent -> gallery -> edit -> export.
- Manual testing on one 3 GB RAM Android device + real physical print proofs.

## 12. Scale & Cost
- Main drivers: OTP SMS (with pumping guardrails), storage, egress, Postgres plan.
- Compress/re-encode user photos server-side (max `2048 px` long edge default), cache templates locally, serve thumbnails as WebP.
- Check provider pricing pre-launch and configure hard billing/spend alerts.
- Add a separate server renderer only if low-end Android devices fail export reliability targets.

## 13. Build Plan & Exit Checks
| Phase | Deliverable | Move ahead when |
|---|---|---|
| 1 | `packages/renderer`, 3 templates, validator + unit/golden tests | 3 languages render/print accurately; boundary check passes |
| 2 | Profile, gallery, DPDP consent, offline Drift cache | New user makes a design unaided; logout wipe verified |
| 3 | Editor (undo/redo), isolate export, temp file cleanup | Low-end 3 GB RAM phone meets latency & crash targets |
| 4 | Phone OTP login, anti-pumping limits, cloud sync RPC, upload EXIF pipeline | Automated RLS + upload + IDOR negative tests pass |
| 5 | Play Billing, `verify-purchase`, OIDC `play-notifications`, replay guard | Test purchases, renewals, cancels, replays & refunds pass |
| 6 | Admin `publish-template` (MFA), `delete-account`, beta (20 shops) | 20 shops use it, some pay, restore drill & alerts live |
