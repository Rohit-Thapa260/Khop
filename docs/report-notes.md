# Notes for the implementation section of the report

Short paragraphs to adapt (rewrite in your own words before submitting).

## Phase 1 – Foundation
The project is a monorepo with a Flutter client (`/app`) and a Node.js/TypeScript API (`/api`) backed by
PostgreSQL through the Prisma ORM. The design tokens from the Figma file (colours, Mukta type scale, spacing) were
translated into a Flutter theme and a set of shared widgets (buttons, the schedule row/dose chip in four states,
the "Next due" card, bottom navigation and the language switch), so every screen reuses the same components as
the prototype. The 18-dose NIP schedule is stored as data (`vaccines` table with day or month offsets) instead of
being hard-coded in screens, which keeps the schedule engine testable and easy to update.

## Phase 2 – Authentication and health posts
Users sign in with a phone number and a 6-digit SMS code; codes are stored only as HMAC hashes, expire after five
minutes, allow five attempts and are rate-limited per phone. The API issues a 15-minute JWT and a rotating refresh
token whose reuse revokes the whole token family, a defence against stolen tokens. Health posts follow the
three-step governance flow from the design: an in-charge registers the post, an administrator approves it, and
staff join with a six-character code but cannot see any child record until the in-charge approves them;
these rules are enforced on the server for every route and covered by integration tests.

## Phase 3 – Parent core
The schedule engine turns a single birth date into the 18 NIP doses using day offsets for the weeks-based visits
and calendar-month arithmetic (clamped to month ends) for 9, 12 and 15 months; parents can enter the date in
Bikram Sambat or AD, and the app converts BS to AD with nepali_utils because `dob_ad` is the source of truth.
Marking doses as given creates the "light green" parent record; the request is idempotent and, when the phone is
offline, it is stored in a drift (SQLite) queue and replayed later, while the screen immediately shows the dose
as "Marked by you · waiting to sync". Parents can undo their own marks but never a verified record.

## Phase 4 – FCHV and health post core
The FCHV "Today" dashboard groups doses into overdue, due this week and parent reports to verify, with one-tap
Call, SMS and Mark-given actions on every card, mirroring the task-oriented design from the report. Verification
turns parent marks into solid-green records (with an optional lot number) and notifies the parent; staff can also
reject a report or record doses directly, and every action is restricted on the server to approved staff of the
child's own health post. SMS templates are generated on the server in Nepali and English with Bikram Sambat dates.

## Phase 5 – Notifications
A pg-boss job runs daily at 08:00 Nepal time: it marks passed doses as missed and sends due and overdue reminders
by push, SMS or both according to each parent's reminder settings, using a `reminder_dispatches` table with a
unique key so a reminder is never sent twice even if the job re-runs. Event notifications (dose verified, staff
approved, health post approved) are stored bilingually and pushed through Firebase Cloud Messaging in the user's
language; the notification's `route` field tells the app which screen to open when it is tapped.

## Phase 6 – Remaining screens and Nepali
The vaccine card mirrors the paper card and exports an A4 PDF with the pdf/printing packages, shareable through
any app on the phone. Every string is in English and Nepali ARB files, numbers switch to Devanagari digits and
dates are shown in Bikram Sambat; screens were rendered in widget tests with the real Mukta font and compared with
the Figma frames. Each data screen has loading (skeleton), empty, error-with-retry and offline ("showing saved
data") states.

## Phase 7 – Hardening, release and stretch goals
The API has 36 integration tests that run against a separate PostgreSQL database and cover authentication
(hashing, expiry, attempt limits, refresh-token rotation and reuse detection), role and membership permissions,
dose status transitions and the reminder job; Flutter widget tests cover the login and Home screens. A route-by-route
security review led to two fixes (only guardians may move a child between health posts, and OTP requests are also
limited per IP to prevent SMS pumping), and a scripted walkthrough of the report's test tasks T1–T6 passes end to end.
As stretch goals, parents can chat with their health post, staff can plan vaccination sessions and notify all
expected parents by SMS, and in-charges get a monthly report that can be shared as a PDF.

## v3 – Usability pass (UI only)
The v3 pass changed how screens look, not what they do. Text is never smaller than 13 sp and body text has a line
height of at least 1.4, so Nepali matras are not clipped on cheap phones, and placeholder grey was darkened to
pass WCAG AA (a unit test checks every text/background pair). Status is no longer shown by colour alone: every badge
pairs its colour with an icon and a word (tick = done, clock = marked by the parent and waiting for the health post,
calendar = due, warning = overdue), which helps colour-blind users and anyone reading in bright sunlight. The FCHV
dashboard tiles changed from coloured numbers on dark tiles to light tinted tiles with dark text and an icon, so
overdue counts can be read at a glance during a busy session. Home now has a labelled "Add a child" chip and an
unread count on the notification bell, and widget tests confirm Home, Schedule and Dashboard still fit at 1.3x and
1.5x phone text size in both languages.

Screens to re-screenshot for the report (before → after):
- H6 Dashboard (EN/NE): dark stat tiles → light tiles with icons; overdue pills show a warning icon.
- P6 Home (EN/NE): dashed + circle → "Add a child" chip; bell dot → unread count; "In 4 days" pill has a calendar.
- P7 Schedule: overdue rows red with a warning marker (were amber); "Marked by you" rows use a clock.
- H13 Reports: stat tiles light; overdue tile red.
- Children, Record a dose, Verify, Staff, Admin, Pending: status pills gained icons.
- All screens: slightly taller line spacing; bottom navigation labels 13 sp.

## How Claude Code was used (for the report's statement on generative AI)
The app was built with Claude Code (Anthropic) following a written brief: it read the design report and the Figma
file through the Figma MCP server, generated the monorepo, schema, API, Flutter screens and tests phase by phase,
ran the tests and builds, and fixed the errors it found. Design decisions, the brief, the Figma design and the
evaluation remain the student's own work; all generated code was reviewed and tested. (Edit this paragraph to
describe your own review and changes.)
