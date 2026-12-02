import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, test } from 'node:test';
import { prisma } from '../src/db.js';
import { close, getApp, login, resetDb } from './helpers.js';

// Regression: after the admin approved a health post, the in-charge still could not get in.
describe('health post approval (regression)', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  async function registerPost() {
    const app = await getApp();
    const ic = await login('9800000007', 'staff');
    const res = await app.inject({
      method: 'POST', url: '/health-posts', headers: ic.headers,
      payload: { name: 'Ward 9 Health Post', inchargeName: 'Gita Thapa', municipality: 'Tokha', district: 'Kathmandu' },
    });
    assert.equal(res.statusCode, 200, res.body);
    return { ic, postId: res.json().id as string };
  }

  test('pending post: the in-charge is blocked from health post routes', async () => {
    const app = await getApp();
    const { ic } = await registerPost();
    const r = await app.inject({ method: 'GET', url: '/hp/dashboard', headers: ic.headers });
    assert.equal(r.statusCode, 403);
  });

  test('approved post: the in-charge logs in again and uses health post routes', async () => {
    const app = await getApp();
    const { ic, postId } = await registerPost();
    await prisma.user.create({ data: { phone: '9800000006', name: 'Admin', role: 'admin' } });
    const admin = await login('9800000006');
    const ok = await app.inject({ method: 'POST', url: `/admin/health-posts/${postId}/approve`, headers: admin.headers, payload: {} });
    assert.equal(ok.statusCode, 200, ok.body);

    // The old token works immediately (status is read from the database, not the token).
    const dash1 = await app.inject({ method: 'GET', url: '/hp/dashboard', headers: ic.headers });
    assert.equal(dash1.statusCode, 200, dash1.body);

    // Logging in again with the default "Parent" option must not turn the in-charge into a parent.
    const again = await login('9800000007', 'parent');
    assert.equal(again.me.role, 'staff');
    assert.equal(again.me.memberships[0].healthPost.status, 'approved');
    const dash2 = await app.inject({ method: 'GET', url: '/hp/dashboard', headers: again.headers });
    assert.equal(dash2.statusCode, 200, dash2.body);
  });

  test('rejected post stays blocked', async () => {
    const app = await getApp();
    const { ic, postId } = await registerPost();
    await prisma.user.create({ data: { phone: '9800000006', name: 'Admin', role: 'admin' } });
    const admin = await login('9800000006');
    await app.inject({ method: 'POST', url: `/admin/health-posts/${postId}/reject`, headers: admin.headers, payload: { reason: 'Wrong ward' } });
    const r = await app.inject({ method: 'GET', url: '/hp/dashboard', headers: ic.headers });
    assert.equal(r.statusCode, 403);
  });
});
