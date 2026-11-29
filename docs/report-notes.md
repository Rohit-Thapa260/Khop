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
