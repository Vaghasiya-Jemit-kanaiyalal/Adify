# PosterMint / DukaanKit — Project Rules (Workspace-Only)

These rules apply **only inside this repository** (`PosterMint` / DukaanKit). Do not copy them to global agent settings.

## 1. Strict Modularity Rules
Keep boundaries hard and independently testable:
- `packages/renderer/` (or isolated pure-Dart module): **zero** imports of `supabase_flutter`, `drift`, `http`, `dio`, `package:flutter/material.dart`, or platform plugins. Input is validated schema + typed bindings + fonts/decoded images; output is scene graph / render commands.
- `lib/core/`: theme, router, typed errors, localization (EN/HI/GU), security/redaction helpers, logging wrapper. No feature imports.
- `lib/data/`: abstract repository contracts (`repositories/`), remote Supabase adapters (`remote/`), local Drift cache (`local/`), DTO mappers. **Never** return raw Supabase responses or untrusted JSON maps to UI.
- `lib/features/<feature>/`: auth, profile, gallery, editor, export, billing. Features depend on Riverpod providers and repository interfaces — **never** import `supabase_flutter`, raw SQL, or `data/remote/*` directly.
- `supabase/`: versioned SQL migrations (`migrations/`), RLS negative tests (`tests/`), Edge Functions (`functions/<name>/`) with strict shared schema validation (`_shared/`). Every schema change is a new versioned migration.
- Enforce import boundaries mechanically via script/CI as soon as Dart/Flutter code exists — never rely on memory alone.

## 2. Attacker-Mindset ("Chor ke Najariye Se") Security Gate
On **every** prompt that designs, adds, edits, or reviews anything in this project, inspect the work like an attacker trying to steal data, bypass payments, crash low-end phones, drain SMS/storage budgets, or leak secrets:
1. **Auth & Identity**: Can a user spoof `user_id`, `phone`, `role`, or `app_metadata`? Are `user_metadata` claims ever trusted for authz? Are OTP endpoints protected against SMS pumping, enumeration, and brute force?
2. **RLS & Data Access (IDOR)**: Does **every** table have RLS enabled with explicit `USING` **and** `WITH CHECK`? Can User A read/write/delete User B's rows, palettes of unpublished templates, or another user's storage paths? Are server-only tables revoked from `anon` and `authenticated`?
3. **Secrets & Logs**: Are `service_role` keys, Play Store credentials, signing keys, OTPs, JWTs, purchase tokens, or PII ever in client code, git, builds, logs, analytics, or crash reports?
4. **Billing & Entitlements**: Can a purchase token be replayed across accounts, forged via an unauthenticated webhook, bypassed with a sandbox token in prod, or left unacknowledged past 3 days? Is entitlement strictly server-written?
5. **Uploads & Untrusted Inputs**: Are MIME types (no SVG uploads), magic bytes, byte sizes, pixel dimensions, path prefixes (`{uid}/{uuid}`), EXIF/GPS stripping, and JSON schema bounds/nesting enforced server-side?
6. **Offline / Device Storage**: Is Android backup disabled? Are tokens in Keystore-backed secure storage? Is all user-scoped local DB/cache/temp export wiped on logout/account switch? Are temp files restricted via `FileProvider` and deleted after use?
7. **Availability & Abuse**: Can a huge JSONB `document`, excessive layers, infinite auto-fit loop, stale `updated_at` forgery, or unauthenticated endpoint cause OOM/crash on a 3 GB RAM phone or cost spike?
8. **DPDP & Privacy**: Is consent recorded (versioned, timestamped, withdrawable)? Does account deletion remove PII + storage files idempotently without erasing anti-fraud `token_hash` or tax records?

**Fix Mandate**: If any real leak or boundary violation is found within scope, **fix it before finishing** (do not merely list it as a note).

## 3. Silent Self-Audit & On-Demand Proof
Run the modularity and attacker-mindset security audit **internally on every prompt** (and fix any real leak or boundary violation before finishing).
- **Do NOT append a "Security & Modularity Proof" block to responses unless the user explicitly asks for it.**
- Keep normal responses short-to-medium: **what we did** + **what's next**.
- Update `docs/security-audit-proof.md` whenever a real leak is found and fixed, or a new verification test is executed.
- Always stay honest when reporting verification: never claim unrun tests passed.

## 4. Language & Honesty Rules
- Targets are goals, not measured facts until benchmarked on hardware.
- Accepted trade-offs (e.g., client-side watermark bypass risk in MVP) must remain explicitly documented in `docs/security-audit-proof.md`, never silently hidden.
