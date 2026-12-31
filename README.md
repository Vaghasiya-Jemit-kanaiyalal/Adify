# PosterMint

Android-first fast-food poster, visiting card, and social story maker supporting **English, Hindi, and Gujarati**.

> Earlier working title in initial design draft: DukaanKit. App ID: `com.postermint.app`.

## Architecture
- **`packages/renderer/`** — Pure-Dart template validator, WCAG contrast resolver, 300 DPI bleed layout engine, bounded `autoFit`, scene graph, and filename sanitizer (zero Flutter/Supabase/Drift/HTTP dependencies).
- **`lib/core/`** — Design system (`#4338CA` indigo), EN/HI/GU localization, typed errors, and PII-redacting logger.
- **`lib/data/`** — Strict repository contracts (`contracts/`), Drift SQLite offline cache & Keystore secure token store (`local/`), Supabase adapters (`remote/`), and orchestration (`repositories/`).
- **`lib/features/`** — `home`, `gallery`, `editor` (undo/redo + palette + photo), `export` (300 DPI PNG & raster-in-PDF + `FileProvider` share + temp cleanup), `designs`, `profile`, `consent` (DPDP), `auth` (`+91` OTP), `billing` (Play Billing status).
- **`supabase/`** — Versioned hardened SQL migrations (`migrations/`), pgTAP RLS negative test suite (`tests/`), and Deno Edge Functions (`functions/`).
- **`assets/templates/`** — 3 validated fast-food starter templates (`visiting_card_burger.json`, `offer_poster_momos.json`, `social_story_pizza.json`).
- **`scripts/check_boundaries.dart`** — Mechanical CI guard enforcing module import boundaries.

## Quick Commands
```bash
# Pure-Dart renderer tests
cd packages/renderer && dart test && cd ../..

# App tests & boundary checks
flutter test
dart run scripts/check_boundaries.dart

# Secret scan
gitleaks detect --no-git --source . --config .gitleaks.toml --redact

# Supabase RLS tests (requires Docker + local Supabase CLI)
supabase test db
```

## Security & Operations
- Architecture spec: [docs/system-design-v1.md](docs/system-design-v1.md)
- Red-team audit & proof log: [docs/security-audit-proof.md](docs/security-audit-proof.md)
- Launch & operations runbook: [docs/operations-runbook.md](docs/operations-runbook.md)
- Never commit `.env`, keystores, `google-services.json`, or `service_role` keys.
