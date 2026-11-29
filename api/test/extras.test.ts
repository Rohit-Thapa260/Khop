import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, test } from 'node:test';
import { prisma } from '../src/db.js';
import { addDays, todayInNepal } from '../src/lib/dates.js';
import { close, daysAgo, getApp, login, resetDb, setupHealthPost, sms } from './helpers.js';

describe('chat, sessions and reports', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  async function scenario() {
    const app = await getApp();
    const hp = await setupHealthPost();
    const parent = await login('9800000001');
    const child = await app.inject({
      method: 'POST', url: '/children', headers: parent.headers,
      payload: { name: 'Aarav', sex: 'boy', dobAd: daysAgo(66), healthPostId: hp.post.id },
    });
    return { app, ...hp, parent, child: child.json() };
  }

  test('parent and staff can chat; strangers cannot read the thread', async () => {
    const { app, parent, fchv, post } = await scenario();
    const q = `healthPostId=${post.id}&parentUserId=${parent.me.id}`;
    const send = await app.inject({ method: 'POST', url: '/messages', headers: parent.headers, payload: { healthPostId: post.id, parentUserId: parent.me.id, body: 'Can we come at 1 PM?' } });
    assert.equal(send.statusCode, 200, send.body);
    const reply = await app.inject({ method: 'POST', url: '/messages', headers: fchv.headers, payload: { healthPostId: post.id, parentUserId: parent.me.id, body: 'Yes, 1 PM is fine.' } });
    assert.equal(reply.statusCode, 200);
    assert.ok(await prisma.notification.findFirst({ where: { userId: parent.me.id, type: 'message' } }));

    const thread = await app.inject({ method: 'GET', url: `/messages?${q}`, headers: parent.headers });
    assert.equal(thread.json().items.length, 2);

    const stranger = await login('9800000002');
    const r = await app.inject({ method: 'GET', url: `/messages?${q}`, headers: stranger.headers });
    assert.equal(r.statusCode, 403);
    // A stranger cannot post into someone else's thread either.
    const w = await app.inject({ method: 'POST', url: '/messages', headers: stranger.headers, payload: { healthPostId: post.id, parentUserId: parent.me.id, body: 'hi' } });
    assert.equal(w.statusCode, 403);
  });

  test('staff inbox lists the parent thread with unread count', async () => {
    const { app, parent, fchv, post } = await scenario();
    await app.inject({ method: 'POST', url: '/messages', headers: parent.headers, payload: { healthPostId: post.id, parentUserId: parent.me.id, body: 'Hello' } });
    const inbox = await app.inject({ method: 'GET', url: '/hp/messages/threads', headers: fchv.headers });
    assert.equal(inbox.json().items[0].unread, 1);
  });

  test('sessions: create, expected children and notify parents once', async () => {
    const { app, fchv } = await scenario();
    const date = addDays(todayInNepal(), 5).toISOString().slice(0, 10);
    const c = await app.inject({ method: 'POST', url: '/hp/sessions', headers: fchv.headers, payload: { date, startTime: '10:00', endTime: '14:00', place: 'Ward 5 Health Post' } });
    assert.equal(c.statusCode, 200, c.body);
    const list = await app.inject({ method: 'GET', url: '/hp/sessions', headers: fchv.headers });
    assert.equal(list.json().items[0].expectedChildren, 1);
    sms.sent = [];
    const n1 = await app.inject({ method: 'POST', url: `/hp/sessions/${c.json().id}/notify`, headers: fchv.headers });
    assert.equal(n1.json().notified, 1);
    assert.equal(sms.sent.length, 1);
    const n2 = await app.inject({ method: 'POST', url: `/hp/sessions/${c.json().id}/notify`, headers: fchv.headers });
    assert.equal(n2.statusCode, 429);
  });

  test('reports count verified doses of the month', async () => {
    const { app, fchv, child } = await scenario();
    await app.inject({ method: 'POST', url: '/doses/record', headers: fchv.headers, payload: { childId: child.id, vaccineIds: ['BCG', 'OPV1'] } });
    const r = await app.inject({ method: 'GET', url: '/hp/reports', headers: fchv.headers });
    assert.equal(r.statusCode, 200, r.body);
    assert.equal(r.json().dosesGiven, 2);
    assert.ok(r.json().byVaccine.some((v: { nameEn: string; count: number }) => v.nameEn === 'BCG' && v.count === 1));
  });

  test('parents cannot use session or report routes', async () => {
    const { app, parent } = await scenario();
    assert.equal((await app.inject({ method: 'GET', url: '/hp/sessions', headers: parent.headers })).statusCode, 403);
    assert.equal((await app.inject({ method: 'GET', url: '/hp/reports', headers: parent.headers })).statusCode, 403);
  });
});
