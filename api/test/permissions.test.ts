import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, test } from 'node:test';
import { prisma } from '../src/db.js';
import { close, daysAgo, getApp, login, resetDb, setupHealthPost } from './helpers.js';

describe('permissions', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  async function parentWithChild(phone = '9800000001') {
    const app = await getApp();
    const p = await login(phone);
    const res = await app.inject({
      method: 'POST', url: '/children', headers: p.headers,
      payload: { name: 'Aarav', sex: 'boy', dobAd: daysAgo(66) },
    });
    assert.equal(res.statusCode, 200, res.body);
    return { ...p, child: res.json() };
  }

  test('a parent cannot see another parent\'s child', async () => {
    const app = await getApp();
    const a = await parentWithChild('9800000001');
    const b = await login('9800000002');
    const r = await app.inject({ method: 'GET', url: `/children/${a.child.id}`, headers: b.headers });
    assert.equal(r.statusCode, 404);
    const list = await app.inject({ method: 'GET', url: '/children', headers: b.headers });
    assert.equal(list.json().items.length, 0);
    const mark = await app.inject({
      method: 'POST', url: '/doses/mark', headers: b.headers, payload: { childId: a.child.id, vaccineIds: ['BCG'] },
    });
    assert.equal(mark.statusCode, 404);
  });

  test('a parent cannot use staff routes', async () => {
    const app = await getApp();
    const a = await parentWithChild();
    for (const [method, url] of [['GET', '/hp/dashboard'], ['GET', '/hp/children'], ['GET', `/hp/children/${a.child.id}/contact`]] as const) {
      const r = await app.inject({ method, url, headers: a.headers });
      assert.ok([403, 404].includes(r.statusCode), `${url} -> ${r.statusCode}`);
    }
    const verify = await app.inject({ method: 'POST', url: '/doses/verify', headers: a.headers, payload: { childId: a.child.id, vaccineIds: ['BCG'] } });
    assert.ok([403, 404].includes(verify.statusCode));
  });

  test('staff only see children of their own health post', async () => {
    const app = await getApp();
    const { fchv, post } = await setupHealthPost();
    const parent = await parentWithChild();
    // Child not at this health post yet.
    const r1 = await app.inject({ method: 'GET', url: `/children/${parent.child.id}`, headers: fchv.headers });
    assert.equal(r1.statusCode, 404);
    await prisma.child.update({ where: { id: parent.child.id }, data: { healthPostId: post.id } });
    const r2 = await app.inject({ method: 'GET', url: `/children/${parent.child.id}`, headers: fchv.headers });
    assert.equal(r2.statusCode, 200);
  });

  test('a parent can link only children registered with their own number', async () => {
    const app = await getApp();
    const { fchv } = await setupHealthPost();
    const reg = await app.inject({
      method: 'POST', url: '/hp/children', headers: fchv.headers,
      payload: { name: 'Nabin Gurung', sex: 'boy', dobAd: daysAgo(280), guardianName: 'Maya Gurung', guardianPhone: '9800000005' },
    });
    assert.equal(reg.statusCode, 200, reg.body);
    const stranger = await login('9800000002');
    const bad = await app.inject({ method: 'POST', url: '/children/link', headers: stranger.headers, payload: { childIds: [reg.json().id] } });
    assert.equal(bad.statusCode, 403);
    const maya = await login('9800000005');
    assert.equal(maya.me.pendingChildMatches, 1);
    const matches = await app.inject({ method: 'GET', url: '/children/matches', headers: maya.headers });
    assert.equal(matches.json().items.length, 1);
    const ok = await app.inject({ method: 'POST', url: '/children/link', headers: maya.headers, payload: { childIds: [reg.json().id] } });
    assert.equal(ok.statusCode, 200);
    assert.equal((await app.inject({ method: 'GET', url: `/children/${reg.json().id}`, headers: maya.headers })).statusCode, 200);
  });
});

describe('route hardening', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  test('staff cannot move a child to another health post', async () => {
    const app = await getApp();
    const { fchv, post } = await setupHealthPost();
    const parent = await login('9800000001');
    const c = await app.inject({ method: 'POST', url: '/children', headers: parent.headers, payload: { name: 'Aarav', sex: 'boy', dobAd: daysAgo(66), healthPostId: post.id } });
    const r = await app.inject({ method: 'PATCH', url: `/children/${c.json().id}`, headers: fchv.headers, payload: { healthPostId: null } });
    assert.equal(r.statusCode, 403);
    const ok = await app.inject({ method: 'PATCH', url: `/children/${c.json().id}`, headers: parent.headers, payload: { name: 'Aarav S' } });
    assert.equal(ok.statusCode, 200);
  });

  test('validation errors never leak internals', async () => {
    const app = await getApp();
    const parent = await login('9800000001');
    const r = await app.inject({ method: 'GET', url: '/children/not-a-uuid', headers: parent.headers });
    assert.equal(r.statusCode, 400);
    assert.ok(!/prisma|stack|at /i.test(r.body));
  });
});
