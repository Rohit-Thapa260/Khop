import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, test } from 'node:test';
import { prisma } from '../src/db.js';
import { runReminders } from '../src/jobs/reminders.js';
import { addDays, addMonths, parseDateOnly, todayInNepal } from '../src/lib/dates.js';
import { buildSchedule } from '../src/lib/schedule.js';
import { VACCINES } from '../src/lib/vaccines.js';
import { close, daysAgo, getApp, login, resetDb, setupHealthPost, sms } from './helpers.js';

type DoseJson = { vaccineId: string; status: string; dueDate: string; verifiedBy: string | null };
const dose = (child: { doses: DoseJson[] }, id: string) => child.doses.find((d) => d.vaccineId === id)!;

describe('schedule engine', () => {
  test('builds 18 doses with NIP offsets', () => {
    const dob = parseDateOnly('2026-01-31');
    const plan = buildSchedule(dob, VACCINES);
    assert.equal(plan.length, 18);
    const due = (id: string) => plan.find((p) => p.vaccineId === id)!.dueDate.toISOString().slice(0, 10);
    assert.equal(due('BCG'), '2026-01-31');
    assert.equal(due('OPV1'), '2026-03-14'); // +42 days
    assert.equal(due('PENTA2'), '2026-04-11'); // +70 days
    assert.equal(due('FIPV2'), '2026-05-09'); // +98 days
    assert.equal(due('MR1'), '2026-10-31'); // +9 months
    assert.equal(due('JE'), '2027-01-31'); // +12 months
    assert.equal(due('TCV'), '2027-04-30'); // +15 months, clamped to 30 April
  });

  test('addMonths clamps to the end of shorter months', () => {
    assert.equal(addMonths(parseDateOnly('2026-01-31'), 1).toISOString().slice(0, 10), '2026-02-28');
  });
});

describe('dose status changes', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  async function scenario() {
    const app = await getApp();
    const hp = await setupHealthPost();
    const parent = await login('9800000001');
    const res = await app.inject({
      method: 'POST', url: '/children', headers: parent.headers,
      payload: { name: 'Aarav', sex: 'boy', dobAd: daysAgo(66), healthPostId: hp.post.id },
    });
    assert.equal(res.statusCode, 200, res.body);
    return { app, ...hp, parent, child: res.json() };
  }

  test('past doses start as missed, future ones as due', async () => {
    const { child } = await scenario();
    assert.equal(child.doses.length, 18);
    assert.equal(dose(child, 'BCG').status, 'missed');
    assert.equal(dose(child, 'OPV2').status, 'due');
    assert.equal(child.summary.nextDue.visit, 1);
  });

  test('parent marks -> light green; undo returns it; marking again is idempotent', async () => {
    const { app, parent, child } = await scenario();
    const mark = await app.inject({ method: 'POST', url: '/doses/mark', headers: parent.headers, payload: { childId: child.id, vaccineIds: ['BCG', 'OPV1'], givenDate: daysAgo(60) } });
    assert.equal(mark.statusCode, 200, mark.body);
    assert.equal(mark.json().updated, 2);
    assert.equal(dose(mark.json().child, 'BCG').status, 'given_by_parent');

    const again = await app.inject({ method: 'POST', url: '/doses/mark', headers: parent.headers, payload: { childId: child.id, vaccineIds: ['BCG'] } });
    assert.equal(again.json().updated, 0, 'offline retries do not change anything');

    const undo = await app.inject({ method: 'POST', url: '/doses/unmark', headers: parent.headers, payload: { childId: child.id, vaccineIds: ['OPV1'] } });
    assert.equal(undo.json().updated, 1);
    assert.equal(dose(undo.json().child, 'OPV1').status, 'missed');
  });

  test('future or before-birth dates are refused', async () => {
    const { app, parent, child } = await scenario();
    const tomorrow = addDays(todayInNepal(), 1).toISOString().slice(0, 10);
    const r1 = await app.inject({ method: 'POST', url: '/doses/mark', headers: parent.headers, payload: { childId: child.id, vaccineIds: ['BCG'], givenDate: tomorrow } });
    assert.equal(r1.statusCode, 400);
    const r2 = await app.inject({ method: 'POST', url: '/doses/mark', headers: parent.headers, payload: { childId: child.id, vaccineIds: ['BCG'], givenDate: daysAgo(100) } });
    assert.equal(r2.statusCode, 400);
  });

  test('staff verify a parent report -> solid green, parent is notified, undo no longer possible', async () => {
    const { app, parent, fchv, child } = await scenario();
    await app.inject({ method: 'POST', url: '/doses/mark', headers: parent.headers, payload: { childId: child.id, vaccineIds: ['BCG'] } });
    const dash = await app.inject({ method: 'GET', url: '/hp/dashboard', headers: fchv.headers });
    assert.equal(dash.json().counts.verify, 1);

    const v = await app.inject({ method: 'POST', url: '/doses/verify', headers: fchv.headers, payload: { childId: child.id, vaccineIds: ['BCG'], lotNumber: 'B123' } });
    assert.equal(v.statusCode, 200, v.body);
    const bcg = dose(v.json().child, 'BCG');
    assert.equal(bcg.status, 'verified');
    const row = await prisma.dose.findFirstOrThrow({ where: { childId: child.id, vaccineId: 'BCG' } });
    assert.equal(row.verifiedById, fchv.me.id);
    assert.equal(row.lotNumber, 'B123');
    assert.ok(await prisma.notification.findFirst({ where: { userId: parent.me.id, type: 'dose_verified' } }));

    const undo = await app.inject({ method: 'POST', url: '/doses/unmark', headers: parent.headers, payload: { childId: child.id, vaccineIds: ['BCG'] } });
    assert.equal(undo.json().updated, 0, 'verified records cannot be undone by the parent');
  });

  test('staff reject a parent report -> dose goes back to open', async () => {
    const { app, parent, fchv, child } = await scenario();
    await app.inject({ method: 'POST', url: '/doses/mark', headers: parent.headers, payload: { childId: child.id, vaccineIds: ['BCG'] } });
    const r = await app.inject({ method: 'POST', url: '/doses/reject', headers: fchv.headers, payload: { childId: child.id, vaccineIds: ['BCG'] } });
    assert.equal(r.statusCode, 200);
    assert.equal(dose(r.json().child, 'BCG').status, 'missed');
  });

  test('staff record a dose directly as verified', async () => {
    const { app, fchv, child } = await scenario();
    const r = await app.inject({ method: 'POST', url: '/doses/record', headers: fchv.headers, payload: { childId: child.id, vaccineIds: ['OPV1', 'PENTA1'], lotNumber: 'L9' } });
    assert.equal(r.statusCode, 200, r.body);
    assert.equal(dose(r.json().child, 'OPV1').status, 'verified');
    assert.equal(dose(r.json().child, 'PENTA1').status, 'verified');
  });

  test('a parent cannot verify their own report', async () => {
    const { app, parent, child } = await scenario();
    const r = await app.inject({ method: 'POST', url: '/doses/verify', headers: parent.headers, payload: { childId: child.id, vaccineIds: ['BCG'] } });
    assert.equal(r.statusCode, 403);
  });
});

describe('reminder job', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  test('sends a due reminder once (push/in-app + SMS) following settings', async () => {
    const app = await getApp();
    const parent = await login('9800000001');
    // OPV2 etc. due in exactly 3 days -> born 67 days ago.
    await app.inject({ method: 'POST', url: '/children', headers: parent.headers, payload: { name: 'Aarav', sex: 'boy', dobAd: daysAgo(67) } });
    sms.sent = [];
    const s1 = await runReminders();
    assert.equal(s1.notifications >= 1, true);
    const note = await prisma.notification.findFirstOrThrow({ where: { userId: parent.me.id, type: 'reminder_due' } });
    assert.match(note.titleEn, /in 3 days/);
    assert.ok(sms.sent.some((m) => m.phone === '9800000001' && m.body.includes('खोप')), 'Nepali SMS by default');

    const s2 = await runReminders();
    assert.equal(s2.notifications, 0, 'the same reminder is not sent twice');
  });

  test('respects sms_on = false', async () => {
    const app = await getApp();
    const parent = await login('9800000001');
    await app.inject({ method: 'PUT', url: '/reminder-settings', headers: parent.headers, payload: { smsOn: false } });
    await app.inject({ method: 'POST', url: '/children', headers: parent.headers, payload: { name: 'Aarav', sex: 'boy', dobAd: daysAgo(67) } });
    sms.sent = [];
    await runReminders();
    assert.equal(sms.sent.filter((m) => m.phone === '9800000001').length, 0);
  });

  test('marks passed due doses as missed', async () => {
    const app = await getApp();
    const parent = await login('9800000001');
    await app.inject({ method: 'POST', url: '/children', headers: parent.headers, payload: { name: 'Aarav', sex: 'boy', dobAd: daysAgo(10) } });
    await prisma.dose.updateMany({ data: { status: 'due' } });
    const s = await runReminders();
    assert.ok(s.markedMissed >= 1);
  });
});
