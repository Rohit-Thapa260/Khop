import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, test } from 'node:test';
import { prisma } from '../src/db.js';
import { close, getApp, healthPostFields, login, resetDb, setupHealthPost, sms, verifyPhone } from './helpers.js';

describe('staff: in-charge adds workers', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  test('in-charge adds a worker; the worker logs in with the temporary password and must change it', async () => {
    const app = await getApp();
    const { incharge, post } = await setupHealthPost();
    const add = await app.inject({
      method: 'POST', url: `/health-posts/${post.id}/staff`, headers: incharge.headers,
      payload: { name: 'Suman Karki', phone: '9800000011', title: 'health_worker', sendSms: true },
    });
    assert.equal(add.statusCode, 200, add.body);
    const temp = add.json().tempPassword as string;
    assert.ok(temp.length >= 8);
    assert.equal(add.json().worker.title, 'health_worker');
    assert.ok(sms.sent.some((s) => s.phone === '9800000011' && s.body.includes(temp)));
    const u = await prisma.user.findUniqueOrThrow({ where: { phone: '9800000011' } });
    assert.equal(u.role, 'worker');
    assert.equal(u.mustChangePassword, true);

    const l = await app.inject({ method: 'POST', url: '/auth/login', payload: { phone: '9800000011', password: temp, portal: 'health_post' } });
    assert.equal(l.statusCode, 200, l.body);
    assert.equal(l.json().me.mustChangePassword, true);
    const h = { authorization: `Bearer ${l.json().accessToken}` };
    // Blocked until the password is changed.
    const blocked = await app.inject({ method: 'GET', url: '/hp/dashboard', headers: h });
    assert.equal(blocked.statusCode, 403);
    assert.equal(blocked.json().error, 'password_change_required');
    const ch = await app.inject({ method: 'POST', url: '/auth/password/change', headers: h, payload: { currentPassword: temp, newPassword: 'my-own-pass' } });
    assert.equal(ch.statusCode, 200, ch.body);
    assert.equal(ch.json().me.mustChangePassword, false);
    const h2 = { authorization: `Bearer ${ch.json().accessToken}` };
    assert.equal((await app.inject({ method: 'GET', url: '/hp/dashboard', headers: h2 })).statusCode, 200);
  });

  test('a worker cannot add staff, and an in-charge cannot add staff to another post', async () => {
    const app = await getApp();
    const { fchv, incharge, post } = await setupHealthPost();
    const r = await app.inject({
      method: 'POST', url: `/health-posts/${post.id}/staff`, headers: fchv.headers,
      payload: { name: 'X Y', phone: '9800000011', title: 'fchv' },
    });
    assert.equal(r.statusCode, 403);
    assert.equal((await app.inject({ method: 'GET', url: `/health-posts/${post.id}/staff`, headers: fchv.headers })).statusCode, 403);
    const other = await prisma.healthPost.create({
      data: { ...(healthPostFields({ name: 'Other' }) as never), status: 'approved', createdById: incharge.me.id },
    });
    const cross = await app.inject({
      method: 'POST', url: `/health-posts/${other.id}/staff`, headers: incharge.headers,
      payload: { name: 'X Y', phone: '9800000011', title: 'fchv' },
    });
    assert.equal(cross.statusCode, 403);
  });

  test('nobody can self-register as a worker', async () => {
    const app = await getApp();
    const token = await verifyPhone('9800000011');
    // There is no worker registration route, and the old join-by-code routes are gone.
    for (const url of ['/auth/register/worker', '/health-posts/join']) {
      const r = await app.inject({ method: 'POST', url, payload: { verificationToken: token, password: 'abcdefgh', code: 'ABCDEF' } });
      assert.equal(r.statusCode, 404, url);
    }
    // The parent registration always creates a parent.
    const p = await app.inject({
      method: 'POST', url: '/auth/register/parent',
      payload: { verificationToken: token, name: 'Suman', relationship: 'other', password: 'abcdefgh', role: 'worker' },
    });
    assert.equal(p.json().me.role, 'parent');
  });

  test('deactivate logs the worker out and blocks login; reactivate and reset password work', async () => {
    const app = await getApp();
    const { fchv, incharge, post } = await setupHealthPost();
    const id = fchv.me.id;
    const d = await app.inject({ method: 'PATCH', url: `/health-posts/${post.id}/staff/${id}`, headers: incharge.headers, payload: { action: 'deactivate' } });
    assert.equal(d.statusCode, 200, d.body);
    assert.equal(d.json().worker.status, 'disabled');
    assert.equal((await app.inject({ method: 'GET', url: '/hp/dashboard', headers: fchv.headers })).json().error, 'membership_disabled');
    assert.equal((await app.inject({ method: 'POST', url: '/auth/refresh', payload: { refreshToken: fchv.refreshToken } })).statusCode, 401);
    const l = await app.inject({ method: 'POST', url: '/auth/login', payload: { phone: '9800000004', password: 'password123', portal: 'health_post' } });
    assert.equal(l.statusCode, 403);
    assert.equal(l.json().error, 'membership_disabled');

    await app.inject({ method: 'PATCH', url: `/health-posts/${post.id}/staff/${id}`, headers: incharge.headers, payload: { action: 'reactivate' } });
    const reset = await app.inject({ method: 'PATCH', url: `/health-posts/${post.id}/staff/${id}`, headers: incharge.headers, payload: { action: 'reset_password' } });
    assert.ok(reset.json().tempPassword);
    const l2 = await app.inject({ method: 'POST', url: '/auth/login', payload: { phone: '9800000004', password: reset.json().tempPassword, portal: 'health_post' } });
    assert.equal(l2.statusCode, 200);
    assert.equal(l2.json().me.mustChangePassword, true);
  });

  test('a worker cannot be added with a phone that already has an account', async () => {
    const app = await getApp();
    const { incharge, post } = await setupHealthPost();
    await login('9800000001');
    const r = await app.inject({
      method: 'POST', url: `/health-posts/${post.id}/staff`, headers: incharge.headers,
      payload: { name: 'Sita', phone: '9800000001', title: 'fchv' },
    });
    assert.equal(r.statusCode, 409);
  });
});
