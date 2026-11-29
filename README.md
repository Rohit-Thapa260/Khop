# Khop (खोप)

A bilingual (English / नेपाली) childhood vaccination app for Nepal: parents get the 18-dose national schedule,
reminders and a digital vaccine card; FCHVs and health posts see who is due or overdue, contact families and
verify doses.

```
/app   Flutter app (Android first)
/api   Node.js 20 + TypeScript API (Fastify, Prisma, PostgreSQL 16, pg-boss)
/docs  architecture.md (Mermaid diagrams), report-notes.md, figma-nodes.md
```

## Run it locally

Requirements: Node.js 20+, Flutter 3.50+, Android SDK, and either Docker or a local PostgreSQL 16.

```bash
# 1. Database
docker compose up -d                      # Postgres on localhost:5432 (also creates khop_test)

# 2. API
cd api
cp .env.example .env                      # then change the three secrets
npm install
npx prisma migrate deploy
npm run db:seed                           # fictitious demo data
npm run dev                               # http://0.0.0.0:3000  (GET /health)

# 3. App on an Android phone over USB (USB debugging on, phone and laptop on the same Wi-Fi)
cd ../app
flutter pub get
flutter run --dart-define=API_URL=http://<your-laptop-LAN-IP>:3000
```

### Without Docker
Use any PostgreSQL 16: create databases `khop` and `khop_test` and set `DATABASE_URL` in `api/.env`
(and `api/.env.test` for tests, copy `.env` and change the database name to `khop_test` and `NODE_ENV=test`).

### Tests
```bash
cd api && npm test            # integration tests: auth, permissions, dose status changes, reminder job
cd app && flutter test        # widget tests
```

### Demo logins (development only, OTP 123456)
| Phone | Who |
|---|---|
| 9800000001 | Sita Shrestha – parent of Aarav (9 weeks) and Anu (22 months) |
| 9800000002 | Rita Magar – parent of Prakriti (overdue) |
| 9800000003 | Hari Prasad Adhikari – in-charge, Ward 5 Health Post (code 4F7K2Q) |
| 9800000004 | Kamala Tamang – FCHV |
| 9800000005 | New parent – "We found your child" (Nabin) |
| 9800000006 | Khop admin – approves health posts |
| 9800000007 | In-charge of a health post waiting for approval |

All people and records in the seed are fictitious.

See `PROGRESS.md` for status, what you must configure (Firebase, SMS gateway) and design decisions.
