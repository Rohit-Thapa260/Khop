# Khop – progress log

Read with CLAUDE.md. Update at the end of every phase.

## Status

| Phase | State |
|---|---|
| 1 Foundation | done |
| 2 Auth + health posts | done (API + screens P1–P3, H1–H5, H11, R1–R3) |
| 3 Parent core | next |
| 4 FCHV / health post core | API done, screens to do |
| 5 Notifications | API done (job, events, list, settings), screens to do |
| 6 Remaining screens + Nepali pass | to do |
| 7 Hardening, release APK, stretch goals | to do |

## Done

### Phase 1 – Foundation
- Monorepo: `/api` (Fastify + Prisma + pg-boss, TypeScript), `/app` (Flutter), `docker-compose.yml`, `api/.env.example`.
- Prisma schema with all tables from the brief plus `reminder_dispatches` (de-duplicates reminders) and
  `vaccination_sessions` (stretch goal H12). Indexes as required. Migrations in `api/prisma/migrations`.
- Seed (`npm run db:seed`): fictitious users, Ward 5 Health Post (code 4F7K2Q), 4 children at different ages,
  notifications, chat messages, sessions. Dates are relative to today so the demo always shows due/overdue doses.
  Extra approved posts (Ward 4, Urban Health Centre, District Hospital) exist only so P12 "Health posts near you"
  has something to list; one pending post (Ward 9) lets you demo admin approval.
- `GET /health` endpoint.
- Flutter theme from Figma variables (`app/lib/core/theme`), Mukta font, 19 Figma icons as SVG,
  shared widgets in `app/lib/widgets` (KButton, ScheduleRow/DoseChip, NextDueCard, KBottomNav, LanguageSwitch,
  cards, form fields, loading/empty/error states). English + Nepali ARB files.

### Phase 2 – Auth and health posts
- API: OTP request/verify (hashed, 5 min, 5 attempts, 3 per 10 min and 10 per day per phone), JWT 15 min,
  rotating refresh tokens with reuse detection, logout revocation, `/me`, device registration.
- Health posts: register (R1, pending), admin approve/reject, join by code (H4), code lookup, staff list and
  approve/decline/remove (H11). Every route checks role + approved membership at an approved post.
- App: splash (P1/H1), login with role + language switch (P2/H2/N1), OTP with auto-submit and resend timer (P3/H3),
  join (H4), waiting (H5), register health post (R1), under review (R2), approved + share code (R3),
  staff requests (H11), simple admin approval screen. Router redirects users by role and membership status.

## How to test what exists
```bash
# Postgres: either docker compose up -d   (port 5432, see README)
# or the local cluster used during development (port 5434, see README "Without Docker")
cd api && npm install && npx prisma migrate deploy && npm run db:seed && npm run dev
npm test        # 29 integration tests (uses khop_test database, see .env.test)
cd ../app && flutter pub get && flutter run --dart-define=API_URL=http://<your-LAN-IP>:3000
```
Demo logins use OTP **123456**: 9800000001 Sita (parent), 9800000002 Rita (parent), 9800000003 Hari (in-charge),
9800000004 Kamala (FCHV), 9800000005 new parent with a registered child, 9800000006 admin, 9800000007 in-charge of
a pending post.

## Still to do
See the phase table above and the brief in CLAUDE.md.

## Things you need to supply
- **Firebase** (push notifications): create a Firebase project, add an Android app with package `np.khop.khop`,
  put `google-services.json` in `app/android/app/`, and put a service-account JSON on the server and set
  `FIREBASE_SERVICE_ACCOUNT` in `api/.env`. Without these the app builds and works; reminders still appear in the
  in-app list and go out by SMS, and pushes are only logged by the API.
- **SMS gateway key**: Sparrow SMS token in `SPARROW_TOKEN` and `SMS_PROVIDER=sparrow`. Default is the console
  provider (SMS text printed in the API log).
- **Hosting** for the API + Postgres if you want to demo away from your laptop (see README).

## Dependencies added beyond the brief (and why)
- `flutter_svg` – renders the exact stroke icons exported from the Figma Components frame (needed to match Figma).
- `url_launcher` – the Call button (tel:), the SMS app (sms:) and map directions; core to H7, H5 and P12.
- `drift_flutter`, `path_provider` – the standard way to open the drift SQLite database on Android.
- `intl` – required by flutter_localizations / gen-l10n for plurals and number formatting.
- `firebase_core` – required by firebase_messaging.
- API: `@fastify/jwt` (JWT signing/verification for Fastify), `firebase-admin` (sending FCM pushes from the server),
  `tsx` (run TypeScript in dev and tests). Tests use Node's built-in `node:test`, so no test framework was added.

## Notes and decisions
- Flutter 3.50 marks `package:flutter/material.dart` deprecated in favour of the new `material_ui` package, but
  go_router, printing and flutter_localizations still use `flutter/material`. Mixing both gives two separate
  Theme/Localizations trees, so the app uses `flutter/material` and silences the deprecation in analysis_options.
- Docker is not installed on the development machine, so development used a separate PostgreSQL 16 cluster in
  `api/.pg-data` on port 5434 (ignored by git). `docker-compose.yml` is the documented path for everyone else.
- The R1 "photo of official letter" tile explains that upload comes in a later version (avoids an image picker and
  file storage dependency); the facility code field is stored instead.
- Package versions pinned to known-stable majors: Prisma 6, pg-boss 10, Zod 3, TypeScript 5.9.
