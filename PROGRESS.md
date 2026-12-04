# Khop – progress log

Read with CLAUDE.md. Update at the end of every phase.

## Status

| Phase | State |
|---|---|
| 1 Foundation | done |
| 2 Auth + health posts | done (API + screens P1–P3, H1–H5, H11, R1–R3) |
| 3 Parent core | done (P4–P8, P11; offline queue) |
| 4 FCHV / health post core | done (H6–H10, H14, H15) |
| 5 Notifications | done (FCM registration, daily job, events, P9, P10, tap routing) |
| 6 Remaining screens + Nepali pass | done (P12, P13, P16 + PDF, Nepali strings, states) |
| 7 Hardening, release APK, stretch goals | done (tests, security review, T1–T6 walkthrough, signed APK, chat, sessions, reports) |
| v2 Login, registration and roles | API + app done and tested; docs + rest of manual walkthrough still to do (see "v2 progress") |
| v3 Usability (UI only) | done: theme/contrast, badges, stat tiles, Home chip + badges, large-text tests (see "v3 UX audit") |

## v2 audit (2 Dec 2026, before any v2 change)

**What exists today**
- Roles: `users.role` is `parent | staff | admin`; the health post role lives in `staff_memberships.role`
  (`incharge | fchv | health_worker`) with a `pending | approved | rejected` self-join status.
- Auth: OTP-only. `POST /auth/otp/request` + `/auth/otp/verify` log the user in and **create the account on first
  OTP**. No passwords. JWT (15 min) carries `sub` + `role`; `authenticate` trusts the role in the token;
  `requireAdmin` checks the token role. Refresh tokens rotate with reuse detection (kept in v2).
- Staff onboarding: any user logs in as "Health post / FCHV", types the post's 6-character join code (H4), waits
  (H5) and the in-charge approves the request (H11). Health post registration (R1) is a form shown after OTP login;
  admin approves on a single pending list (`/admin`), R3 shows the join code.
- `health_posts` has `post_type` (free text), `join_code`, `status pending|approved|rejected`, `approved_at`, no
  `approved_by`, no address, no suspended state.
- App: login screen with a Parent / Health post toggle (P2/H2) → OTP (P3/H3) → router `homeFor()` decides the
  home from the cached `/me`. No landing page, no admin login page, no password fields.

**Approval bug: real cause (reproduced against the API)**
1. `/auth/otp/verify` **rewrites `users.role`** to whatever option is selected on the login screen. The login
   screen defaults to "Parent / guardian", so an in-charge who logs in without switching becomes a `parent`
   and the router sends them to "Add your child" even though their post is approved
   (`9800000007` + role `parent` → `role: parent`, membership still there).
2. The app keeps the `/me` it got while the post was pending. The approval push opens `/hp/registered`, and
   "Go to dashboard" → `/hp` is redirected back to `/hp/review` because the router's `activeMembership` comes
   from that stale cached session. Only "Check again" or restarting the app re-reads `/me`.
3. The JWT carries the role, so after (1) the old token keeps the old role until it expires, and `requireAdmin`
   trusts it. Approval itself only updated `health_posts` (the membership was pre-approved), not in a transaction
   with the in-charge's membership/user, and approved_by was not recorded.

**v2 progress (2 Dec 2026)**
- Done: approval bug fix, API auth v2 (58 API tests pass, T1-T6 walkthrough passes), app v2 screens
  (34 widget tests pass, flutter analyze clean).
- Emulator walkthrough passed: landing, wrong-page login message + button, worker login, Exit Khop?, logout to
  landing, pending in-charge -> admin approves -> Check status -> dashboard (no reinstall), Staff, add worker
  (temp password + SMS), worker first login forced password change, parent registration steps 1-4 (already
  registered -> Log in instead, OTP, approved health post list, matched child note).
- Bug found and fixed in the walkthrough: after logout the next account briefly saw the previous user's
  cached dashboard; providers holding user data are now invalidated whenever the signed-in user changes.
- Still to do: finish manual checks (registration steps 5-6, health post registration, admin reject +
  resubmit in the UI, real phone), update CLAUDE.md, docs/architecture.md (Mermaid), docs/report-notes.md, README
  demo logins.

**What v2 changes**
- Four roles on the user: `parent | in_charge | worker | admin`; `staff_memberships` gets `role in_charge|worker`,
  `title fchv|health_worker`, `status active|disabled`, `added_by`. Self-join (H4, H5, H11 requests) and
  `join_code` are removed.
- Login = phone (or admin email) + password (bcrypt), per-portal role checks, 5-try lockout for 15 min,
  must-change-password for workers. OTP only verifies a phone at registration and for "Forgot password".
- JWT holds id + role only; every request reloads the user, role, status and membership from the database.
- Approval in one transaction (post + in-charge membership + user), push + SMS on approve/reject, reject reason,
  resubmit, suspend. Pending screen with Check status + pull-to-refresh.
- New app screens: landing page, parent/health-post/admin login, forgot password, 6-step parent registration
  (with past doses), 3-step health post registration, pending/rejected + resubmit, change password,
  staff list + add worker, admin tabs + detail. Navigation pass (back buttons, Exit Khop?, discard dialogs).
- Schema migration, new seed with passwords, new API tests and widget tests.

## v3 UX audit (4 Dec 2026, before any v3 change)

Scope set by the owner for this pass: **UI only, no change to how the app works.** Every v3 item that changes
behaviour (what a tap does, what is saved, new flows or dependencies) is skipped and listed below.

**Hand-made screens kept as they are:** landing (two role cards + Admin login), Parent / Health post / Admin login,
parent registration (phone → OTP with on-screen code in dev → details → children), health post registration,
Forgot password. Only theme-level items (text size, line height, contrast) reach these screens.

**Already done before v3:** one theme for text styles (`KText`), 48 dp targets on buttons/chips/icon buttons,
skeleton loading on Home/Dashboard, empty states with icon + action, pull to refresh on Home and Dashboard,
tappable stat tiles that switch the dashboard tab, child chips with name + age, labels above form fields,
+977 phone prefix, six-box OTP, BS/AD date toggle, Record a dose as the bottom-right floating button,
semantics labels on icon buttons, offline / "waiting to sync" banner.

**Will change (visual only):**
1. Theme: minimum 13 sp everywhere (bottom nav labels were 12), line height ≥ 1.4 on all body/label text so
   Devanagari matras are not clipped, darker hint and helper greys to pass WCAG AA, contrast unit test.
2. Status badges: one `StatusPill` with colour + icon + word on every screen; overdue in red with a warning icon,
   "marked by you" with a clock icon. New stroke icons `alert` and `clock` in the Figma icon style.
3. Dashboard stat tiles: light tinted tiles (red / amber / green) with dark text and an icon.
4. Home: "+" chip gets the text "Add a child"; message and notification buttons get tooltips and a count badge
   instead of a dot (also on the dashboard).
5. Text-scale check: Home and Dashboard render at 1.3x and 1.5x without overflow (widget test).

**Skipped because they change functionality (owner's rule):** vaccine info bottom sheets (new content/flow),
red Overdue Home card with Call button, hiding "Remind me" when reminders are on, first-run coach marks,
phone auto-format while typing, SMS autofill (new dependency), DOB picker defaults, Undo snackbars instead of
confirmation dialogs, new connectivity-based offline banner and "not synced" icons on staff doses, pre-ticked
doses / "Save 3 doses" / wrong-dose guard, search matching guardian name and recent children, hide-on-scroll
FAB, pull to refresh on screens that do not have it, scroll-to-first-error, changing "Mark as given" wording
(owner asked for no change to flows; the button text is part of the parent's flow).

**v3 done (4 Dec 2026), one commit each:** theme type scale + AA contrast + `test/theme_test.dart`; status badges
with icon + word (`alert`, `clock` icons added); light dashboard/report stat tiles; Home "Add a child" chip, unread
count badges and tooltips; `test/ui_v3_test.dart` (badges, tiles, Home/Schedule/Dashboard at 1.3x and 1.5x in
EN and NE). `flutter analyze` clean, 81 app tests pass. Not done yet: check on a real phone in bright light and
with TalkBack (needs the phone).

### Skipped to keep manual changes / owner's UI-only rule
- Every behaviour item listed in the v3 audit above (owner: "I don't want anything to change of the functionality").
- Login and registration screens: no layout change; they only inherit the theme (line height, hint colour).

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

### Phase 3 – Parent core
- P4 child found + link, P5 add child (BS/AD date picker), P6 Home (Next due card, progress, coming up),
  P7 schedule (two greens, filters, child switcher, undo by tapping a "Marked by you" visit),
  P8 mark-as-given bottom sheet (pre-ticked doses, today's date, place, undo from the snackbar), P11 My children.
- Offline: reads come from the drift cache with an "Offline — showing saved data" banner; marks and undos are
  queued in drift and replayed on resume, every 30 s, and after any successful request.

### Phase 4 – FCHV / health post core
- H6 dashboard (stats, overdue/due/verify tabs, Call/SMS/Mark given, Record-a-dose button, staff-request banner
  for in-charges), H7 contact sheet (call, Nepali/English templates: overdue, session day, write my own; send via
  the server gateway or the phone's SMS app), H8 verify / not given, H9 record a dose (search, pre-ticked, lot),
  H10 register child (SMS invite), H14 children list (search, filters), H15 child profile.

### Phase 5 – Notifications
- FCM token registered after login (`POST /devices`), removed on logout; foreground pushes show a snackbar,
  taps open `data.route`. Daily pg-boss job at 08:00 Asia/Kathmandu (`npm run reminders:run` runs it now).
- Event notifications: dose verified, report rejected, staff request/approved/declined, health post
  approved/declined. P9 list with unread dots + mark all read, unread badge on the bell, P10 settings with the
  live SMS preview from the server.

### Phase 6 – Remaining screens and Nepali
- P12 health posts (own post first with directions/call/next session; others; set as my health post),
  P13 profile (name edit, language switch, reminders, logout), P16 vaccine card + PDF share.
- Nepali: all strings in `app_ne.arb`, Devanagari digits, BS dates; overlines drop letter-spacing for Devanagari.
- Widget-test renders in `app/tool/goldens/` (EN + NE) used to compare with Figma.

### Phase 7 – Hardening, release and stretch goals
- Tests: 36 API integration tests (auth, permissions, dose status changes, reminder job, chat, sessions, reports,
  hardening) and Flutter widget tests for Login and Home, plus screen renders (EN/NE) in `app/tool/goldens`.
- Security review of every route. Fixed: only the guardian can rename/move a child (staff could move a child to
  another post); OTP requests are now also limited per IP (`OTP_IP_LIMIT_PER_HOUR`, default 30) to stop SMS
  pumping. Confirmed: every staff route requires an approved membership at an approved post; parents only see
  their own children (404, no enumeration); errors never leak internals; logs redact the Authorization header.
- `api/scripts/walkthrough.mjs` runs T1–T6 against the API: all six pass with the seed data.
- Signed release APK: keystore `app/android/khop-release.jks` + `key.properties` (git-ignored, back them up).
  Launcher icon from the Figma brand mark (`app/tool/icon_test.dart` + `make_icons.py`).
- Stretch goals: chat parent ↔ health post (P14, P15, H16, H17; 15 s polling + push), vaccination sessions with
  expected children and "SMS all parents" (H12), monthly reports with PDF (H13).

## How to test what exists
```bash
# Postgres: either docker compose up -d   (port 5432, see README)
# or the local cluster used during development (port 5434, see README "Without Docker")
cd api && npm install && npx prisma migrate deploy && npm run db:seed && npm run dev
npm test        # 29 API integration tests (uses khop_test database, see .env.test)
cd ../app && flutter pub get && flutter run --dart-define=API_URL=http://<your-LAN-IP>:3000
```
Demo logins use OTP **123456**: 9800000001 Sita (parent), 9800000002 Rita (parent), 9800000003 Hari (in-charge),
9800000004 Kamala (FCHV), 9800000005 new parent with a registered child, 9800000006 admin, 9800000007 in-charge of
a pending post.

## Still to do (by you, Dec 7–10)
- Real-phone test of T1–T6 and the demo video (see README section 3 for the script).
- Firebase project + `google-services.json` and the service-account key if you want real pushes.
- Sparrow SMS token if you want real SMS.
- Have a fluent Nepali speaker check the Nepali strings in `app/lib/l10n/app_ne.arb` (constraint in the report).
- User evaluation (5–10 participants, SUS).

## Known limitations
- No GPS in P12 (no location plugin); the map tile opens the phone's maps app.
- Photo upload (R1 letter, P8 card photo) is not implemented; the tiles explain this.
- The PDF vaccine card is English-only (pdf package cannot shape Devanagari conjuncts); the in-app card is bilingual.
- Chat refreshes by polling every 15 s while open (and instantly via push when Firebase is configured).
- The per-IP OTP limiter is in memory (fine for one API instance).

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
  `tsx` (run TypeScript in dev and tests).
- v2, API: `bcryptjs` – password hashing (bcrypt, cost 10; tests use 4). Chosen over `argon2` because it is pure
  JavaScript: no native build step on Windows or on a small Node host, and bcrypt is the algorithm the brief allows. Tests use Node's built-in `node:test`, so no test framework was added.

## Notes and decisions
- The Android emulator on the development machine (Android 37 image) kept losing its package service, so
  screens were checked by rendering them in widget tests (`flutter test tool/screenshots_test.dart --update-goldens`)
  with the real fonts and icons. Please do the real-phone check (T1–T6) yourself.
- P12 has no GPS (no location plugin): posts are ordered with the parent's own post first; the map tile opens the
  phone's maps app. The vaccine card PDF is in English because the pdf package cannot shape Devanagari conjuncts;
  the in-app card is bilingual.
- Flutter 3.50 marks `package:flutter/material.dart` deprecated in favour of the new `material_ui` package, but
  go_router, printing and flutter_localizations still use `flutter/material`. Mixing both gives two separate
  Theme/Localizations trees, so the app uses `flutter/material` and silences the deprecation in analysis_options.
- Docker is not installed on the development machine, so development used a separate PostgreSQL 16 cluster in
  `api/.pg-data` on port 5434 (ignored by git). `docker-compose.yml` is the documented path for everyone else.
- The R1 "photo of official letter" tile explains that upload comes in a later version (avoids an image picker and
  file storage dependency); the facility code field is stored instead.
- Package versions pinned to known-stable majors: Prisma 6, pg-boss 10, Zod 3, TypeScript 5.9.
