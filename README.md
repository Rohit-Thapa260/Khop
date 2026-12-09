# Khop (खोप)

A bilingual (English / नेपाली) childhood vaccination app for Nepal: parents get the 18-dose national schedule,
reminders and a digital vaccine card; FCHVs and health posts see who is due or overdue, contact families and
verify doses. CIS099-2 Mobile Application Development, Option 1.

```
/app    Flutter app (Android first): Riverpod, go_router, Dio, drift, nepali_utils, firebase_messaging, pdf
/api    Node.js 20+ / TypeScript API: Fastify, Zod, Prisma, PostgreSQL 16, pg-boss
/docs   architecture.md (Mermaid diagrams), report-notes.md, figma-nodes.md
```

## 1. Run it locally

Requirements: Node.js 20+, Flutter 3.50+ with the Android SDK, and Docker (or any PostgreSQL 16).

```bash
# Database (Postgres 16 on localhost:5432, also creates the khop_test database)
docker compose up -d

# API
cd api
cp .env.example .env          # then replace the three change-me secrets
npm install
npx prisma migrate deploy
npm run db:seed               # fictitious demo data
npm run dev                   # http://0.0.0.0:3000 , check: curl http://localhost:3000/health
```

### Run the app on your Android phone over USB
1. On the phone: Settings → About phone → tap *Build number* 7 times, then Developer options → *USB debugging* on.
2. Connect the phone by USB and accept the "Allow USB debugging" prompt. `flutter devices` should list it.
3. Put the phone and the laptop on the **same Wi-Fi**, and find the laptop's IP (`ipconfig` on Windows, the IPv4
   address of the Wi-Fi adapter, e.g. 192.168.1.126). Allow Node.js through the Windows firewall (private networks)
   when asked.
4. Run:
```bash
cd app
flutter pub get
flutter run --dart-define=API_URL=http://192.168.1.126:3000      # use your laptop's IP
```
Without a phone, an Android emulator works with the default `API_URL` (`http://10.0.2.2:3000`).

### Without Docker
Create databases `khop` and `khop_test` in any PostgreSQL 16 and set `DATABASE_URL` in `api/.env`.
For the tests, copy `api/.env` to `api/.env.test`, change the database name to `khop_test`, set `NODE_ENV=test`
and `OTP_IP_LIMIT_PER_HOUR=0`.

### Tests
```bash
cd api && npm test                       # 36 integration tests: auth, permissions, doses, reminders, chat, sessions
node scripts/walkthrough.mjs             # T1–T6 against a running API with fresh seed data
cd app && flutter test                   # widget tests (login, Home); screen renders: flutter test tool/screenshots_test.dart --update-goldens
```

### Demo logins (development only, OTP **123456**)
| Phone | Who |
|---|---|
| 9800000001 | Sita Shrestha – parent of Aarav (9 weeks) and Anu (22 months) |
| 9800000002 | Rita Magar – parent of Prakriti (14-week doses overdue) |
| 9800000003 | Hari Prasad Adhikari – in-charge, Ward 5 Health Post (join code 4F7K2Q) |
| 9800000004 | Kamala Tamang – FCHV, Ward 5 Health Post |
| 9800000005 | New parent: Nabin was registered with this number → "We found your child" |
| 9800000006 | Khop admin – approves health post registrations |
| 9800000007 | Gita Thapa – in-charge of Ward 9 Health Post, waiting for approval |

All people and records in the seed are fictitious. Demo OTPs are disabled when `NODE_ENV=production`.

## 2. Things you set up yourself

**Firebase (push notifications)** – optional; without it everything works and reminders still arrive by SMS and
in the in-app list.
1. https://console.firebase.google.com → Add project → Add app → Android, package name `np.khop.khop`.
2. Download `google-services.json` into `app/android/app/` (git-ignored). The Gradle plugin is applied
   automatically when the file exists. Rebuild the app.
3. Project settings → Service accounts → *Generate new private key*. Save the JSON outside the repo and set
   `FIREBASE_SERVICE_ACCOUNT=/full/path/to/key.json` in `api/.env`. Restart the API.
4. Log in on the phone as the demo parent (allow notifications), then `cd api && npm run push:test` sends a
   real push through `notify()`; tapping it opens the child's schedule.

**SMS gateway (Sparrow SMS, Nepal)** – optional; by default SMS text is printed in the API log.
Get a token and an approved sender ID from https://sparrowsms.com, then in `api/.env`:
`SMS_PROVIDER=sparrow`, `SPARROW_TOKEN=...`, `SPARROW_FROM=...`.

**Hosting** (to demo without your laptop): any Node host plus managed PostgreSQL 16, for example Render or Railway.
Set the same env vars (`NODE_ENV=production`, strong secrets, `DATABASE_URL`), run `npm ci && npm run build &&
npx prisma migrate deploy`, start with `node dist/server.js`. Use HTTPS and rebuild the app with
`--dart-define=API_URL=https://your-api`. In production, remove `android:usesCleartextTraffic="true"` from
`AndroidManifest.xml` (it is only there so the app can reach the laptop over plain HTTP).

**Release APK**: `app/android/key.properties` + `app/android/khop-release.jks` were generated locally
(git-ignored). Keep a backup; without them you cannot publish updates signed with the same key.
```bash
cd app && flutter build apk --release --dart-define=API_URL=http://<laptop-IP>:3000
# output: app/build/app/outputs/flutter-apk/app-release.apk
```

## 3. Manual test script (tasks T1–T6 from the design report)
Start fresh: `cd api && npm run db:seed`, keep `npm run dev` running, open the app.

| Task | Steps | Expected result |
|---|---|---|
| **T1** Find when and where the next vaccines are due | Log in as **9800000001** (Parent / guardian, OTP 123456). | Home shows **Next due · 10-week vaccines**, "In 4 days", the BS date and Ward 5 Health Post, with OPV 2 · Penta 2 · PCV 2 · Rota 2. *Directions* opens maps. |
| **T2** Mark the 10-week vaccines as given | Tap the Next due card (or Schedule → the amber 10-week row). Keep the pre-ticked doses, date = today, tap **Save as given**. | Snackbar "4 doses marked as given" with **Undo**. The row turns light green with "Marked by you". Try airplane mode: it saves on the phone and shows "waiting to sync", then syncs when back online. |
| **T3** Turn on an SMS reminder | Home → **Remind me** (or Profile → Reminders). Switch on *SMS to …*, choose नेपाली. | Toggles save immediately; the green **SMS preview** shows the Nepali text with the BS date. `npm run reminders:run` prints the SMS in the API log on the right day. |
| **T4** Find the nearest health post | Profile → My health post (or Home → Directions without a health post). | **Health posts near you**: Ward 5 Health Post first (Registered, next session, *Get directions*, *Call*), then other posts. |
| **T5** Find overdue children and SMS one parent | Log out, log in as **9800000004** (Health post / FCHV). | Dashboard **Overdue** tab lists Prakriti Magar "12 days late". Tap **SMS** → Nepali overdue template → **Send SMS** (text appears in the API log) or *Call*. |
| **T6** Verify a parent's report | Dashboard → **To verify** tab (Aarav, after T2) → **Verify** → optional lot number → **Verify**. | Aarav's doses turn solid green; Sita gets a "verified" notification (Notifications list, and a push if Firebase is set up) and can no longer undo them. |

Extra flows worth showing: 9800000005 sees **We found your child**; 9800000007 is "under review" until
9800000006 (admin) approves the post, then gets the join code screen; a new FCHV joins with code **4F7K2Q** and
9800000003 approves them in **Staff requests**; the Nepali language switch on the login screen and in Profile.

## 4. Zip the project for submission
Exclude dependencies, build output and secrets (`node_modules`, `build`, `.dart_tool`, `.env*`, keystore):
```powershell
# PowerShell, from the folder that contains KHOP
cd KHOP
git archive --format=zip --output ..\Khop-source.zip HEAD
```
`git archive` only includes committed files, so `.env`, `.env.test`, `key.properties`, `*.jks`,
`google-services.json`, `node_modules`, `build`, `.dart_tool` and `api/.pg-data` are left out automatically
(the design report PDF is also git-ignored; attach it separately if needed). Check the zip before submitting.

See `PROGRESS.md` for what was built in each phase, decisions and known limitations.
