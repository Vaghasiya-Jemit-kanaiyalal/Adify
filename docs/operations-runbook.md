# PosterMint Operations & Launch Runbook (Phase 6)

## 1. Environments (Strict Separation)
Maintain 3 isolated Supabase projects, Play Billing tracks, and signing keys:
- `dev` — local testing, sandbox billing tokens allowed (`APP_ENV=staging`).
- `staging` — closed QA track, license testers only (`APP_ENV=staging`).
- `prod` — production Play Store track (`APP_ENV=production`, rejects test purchases).

Inject client config strictly via build-time defines (never commit `.env` or keys):
```bash
flutter build appbundle --release \
  --obfuscate --split-debug-info=split-debug-info \
  --dart-define=SUPABASE_URL=https://<project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<public-anon-key>
```

Required Edge Function secrets (set via `supabase secrets set` only):
- `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`
- `ANDROID_PACKAGE_NAME=com.postermint.app`
- `APP_ENV=production`
- `GOOGLE_PLAY_ACCESS_TOKEN` (short-lived OAuth token minted from service account)
- `PUBSUB_PUSH_AUDIENCE`, `PUBSUB_PUSH_SA_EMAIL`

## 2. Backups & Monthly Restore Drill
- Enable daily automated Postgres backups in Supabase (plus PITR before scaling).
- **Monthly drill**: restore latest backup into an isolated scratch project, run `supabase/tests/rls_security_test.sql`, verify row counts, record completion date, and destroy the scratch project.

## 3. Monitoring & Alert Thresholds
- **Purchase acknowledgment SLA**: alert immediately if any active `purchases` row has `acknowledged_at IS NULL` older than **12 hours** (well before Google's **3-day auto-refund**).
- **OTP spend / SMS pumping**: restrict allowed country codes to `+91`, enable Play Integrity / App Check + CAPTCHA, set provider daily spend cap + circuit breaker alert at 70%.
- **Edge Function errors**: alert on >1% 5xx rate over 5 min (`verify-purchase`, `play-notifications`, `delete-account`, `finalize-upload`).
- **RTDN dead-letter queue**: alert on any failed Pub/Sub delivery.

## 4. Staged Play Store Rollout & Rollback
1. Internal test (team) → Closed beta (**20 fast-food shops**).
2. Production staged rollout: `5% → 25% → 50% → 100%` (hold 24 h per stage; target crash-free sessions `> 99.5%`).
3. Rollback plan: halt rollout immediately in Play Console, revert offending Edge Function deployment, apply forward-only SQL migration (never mutate published `template_versions`).

## 5. Pre-Launch Hardware & Print Checklist
- [ ] Test gallery open `< 2 s`, editor responsiveness, and 300 DPI export `< 5 s` on a physical **3 GB RAM Android device**.
- [ ] Physical printer proof of English, Hindi, and Gujarati on all 3 starter formats (check CMYK color shift, conjunct shaping, 3 mm bleed trim).
- [ ] Verify `supabase test db` passes all 12 pgTAP security checks.
- [ ] Verify Google Play test purchases, renewals, cancellations, refunds, and cross-account replay rejections.
- [ ] Verify DPDP notice text & grievance contact URL reviewed for India launch.
