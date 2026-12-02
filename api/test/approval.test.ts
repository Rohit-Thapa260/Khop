import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, test } from 'node:test';
import { prisma } from '../src/db.js';
import { close, createUser, getApp, healthPostFields, login, resetDb, sms, verifyPhone } from './helpers.js';

// Regression for the v1 bug: after the admin approved a health post, the in-charge still could not get in.
describe('health post registration and admin approval', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  async function registerPost() {
    const app = await getApp();
    const verificationToken = await verifyPhone('9800000010');
    const res = await app.inject({
      method: 'POST', url: '/auth/register/health-post',
      payload: { verificationToken, inchargeName: 'Gita Thapa', password: 'incharge-pass', post: healthPostFields() },
    });
    assert.equal(res.statusCode, 200, res.body);
    const body = res.json();
    return {
      headers: { authorization: `Bearer ${body.accessToken}` },
      me: body.me,
      postId: body.me.membership.healthPost.id as string,
    };
  }
  const icLogin = async () =>
    (await getApp()).inject({ method: 'POST', url: '/auth/login', payload: { phone: '9800000010', password: 'incharge-pass', portal: 'health_post' } });

  test('registration creates a pending post, an in_charge user and an in_charge membership', async () => {
    const { me, postId } = await registerPost();
    assert.equal(me.role, 'in_charge');
    assert.equal(me.membership.role, 'in_charge');
    assert.equal(me.membership.status, 'active');
    const post = await prisma.healthPost.findUniqueOrThrow({ where: { id: postId } });
    assert.equal(post.status, 'pending');
    assert.equal(post.type, 'health_post');
  });

  test('pending post: the in-charge can log in but is blocked from health post routes with a clear message', async () => {
    const app = await getApp();
    await registerPost();
    const l = await icLogin();
    assert.equal(l.statusCode, 200, l.body);
    const r = await app.inject({ method: 'GET', url: '/hp/dashboard', headers: { authorization: `Bearer ${l.json().accessToken}` } });
    assert.equal(r.statusCode, 403);
    assert.equal(r.json().error, 'health_post_pending');
    assert.match(r.json().message, /waiting for admin approval/);
  });

  test('approve, then the in-charge logs in and calls a health post route successfully', async () => {
    const app = await getApp();
    const { headers: oldHeaders, postId } = await registerPost();
    await createUser('9800000006', 'admin');
    const admin = await login('9800000006');
    // A non-admin cannot approve.
    const nope = await app.inject({ method: 'POST', url: `/admin/health-posts/${postId}/approve`, headers: oldHeaders });
    assert.equal(nope.statusCode, 403);
    const ok = await app.inject({ method: 'POST', url: `/admin/health-posts/${postId}/approve`, headers: admin.headers });
    assert.equal(ok.statusCode, 200, ok.body);

    const post = await prisma.healthPost.findUniqueOrThrow({ where: { id: postId } });
    assert.equal(post.status, 'approved');
    assert.ok(post.approvedAt);
    assert.equal(post.approvedById, admin.me.id);

    // Token issued while pending works immediately: status is read from the database.
    assert.equal((await app.inject({ method: 'GET', url: '/hp/dashboard', headers: oldHeaders })).statusCode, 200);
    // Fresh login.
    const l = await icLogin();
    assert.equal(l.statusCode, 200);
    assert.equal(l.json().me.membership.healthPost.status, 'approved');
    const dash = await app.inject({ method: 'GET', url: '/hp/dashboard', headers: { authorization: `Bearer ${l.json().accessToken}` } });
    assert.equal(dash.statusCode, 200, dash.body);
    const staff = await app.inject({ method: 'GET', url: `/health-posts/${postId}/staff`, headers: { authorization: `Bearer ${l.json().accessToken}` } });
    assert.equal(staff.statusCode, 200);

    // Push/in-app notification and SMS to the in-charge.
    assert.ok(await prisma.notification.findFirst({ where: { type: 'hp_approved' } }));
    assert.ok(sms.sent.some((s) => s.phone === '9800000010' && /approved/.test(s.body)));
  });

  test('reject needs a reason; the in-charge sees it, edits and resubmits', async () => {
    const app = await getApp();
    const { headers, postId } = await registerPost();
    await createUser('9800000006', 'admin');
    const admin = await login('9800000006');
    const noReason = await app.inject({ method: 'POST', url: `/admin/health-posts/${postId}/reject`, headers: admin.headers, payload: {} });
    assert.equal(noReason.statusCode, 400);
    const rej = await app.inject({ method: 'POST', url: `/admin/health-posts/${postId}/reject`, headers: admin.headers, payload: { reason: 'Ward number does not match' } });
    assert.equal(rej.statusCode, 200);

    const blocked = await app.inject({ method: 'GET', url: '/hp/dashboard', headers });
    assert.equal(blocked.json().error, 'health_post_rejected');
    const me = await app.inject({ method: 'GET', url: '/me', headers });
    assert.equal(me.json().membership.healthPost.status, 'rejected');
    assert.equal(me.json().membership.healthPost.rejectionReason, 'Ward number does not match');
    assert.ok(sms.sent.some((s) => /Ward number does not match/.test(s.body)));

    const again = await app.inject({ method: 'PUT', url: `/health-posts/${postId}`, headers, payload: healthPostFields({ ward: 8 }) });
    assert.equal(again.statusCode, 200, again.body);
    assert.equal(again.json().status, 'pending');
    assert.equal(again.json().rejectionReason, null);
    assert.ok(await prisma.notification.findFirst({ where: { userId: admin.me.id, type: 'hp_submitted' } }));
  });

  test('suspended post: staff cannot log in, and existing sessions are blocked', async () => {
    const app = await getApp();
    const { postId } = await registerPost();
    await createUser('9800000006', 'admin');
    const admin = await login('9800000006');
    await app.inject({ method: 'POST', url: `/admin/health-posts/${postId}/approve`, headers: admin.headers });
    const before = await icLogin();
    const h = { authorization: `Bearer ${before.json().accessToken}` };
    const s = await app.inject({ method: 'POST', url: `/admin/health-posts/${postId}/suspend`, headers: admin.headers, payload: { reason: 'Under audit' } });
    assert.equal(s.statusCode, 200, s.body);
    const l = await icLogin();
    assert.equal(l.statusCode, 403);
    assert.equal(l.json().error, 'health_post_suspended');
    assert.equal((await app.inject({ method: 'GET', url: '/hp/dashboard', headers: h })).json().error, 'health_post_suspended');
    assert.equal((await app.inject({ method: 'POST', url: '/auth/refresh', payload: { refreshToken: before.json().refreshToken } })).statusCode, 401);
  });

  test('admin lists posts by status with counts, and sees the detail with the in-charge', async () => {
    const app = await getApp();
    const { postId } = await registerPost();
    await createUser('9800000006', 'admin');
    const admin = await login('9800000006');
    const list = await app.inject({ method: 'GET', url: '/admin/health-posts?status=pending', headers: admin.headers });
    assert.equal(list.json().counts.pending, 1);
    assert.equal(list.json().items[0].inCharge.phone, '9800000010');
    const detail = await app.inject({ method: 'GET', url: `/admin/health-posts/${postId}`, headers: admin.headers });
    assert.equal(detail.json().inCharge.name, 'Gita Thapa');
    assert.equal(detail.json().address, 'Jhor Road');
  });

  test('admin resets an in-charge password; non-admins cannot call admin routes', async () => {
    const app = await getApp();
    const { me, headers } = await registerPost();
    for (const [method, url] of [['GET', '/admin/health-posts'], ['POST', `/admin/users/${me.id}/reset-password`]] as const) {
      assert.equal((await app.inject({ method, url, headers })).statusCode, 403);
    }
    const parent = await login('9800000001');
    assert.equal((await app.inject({ method: 'GET', url: '/admin/health-posts', headers: parent.headers })).statusCode, 403);
    await createUser('9800000006', 'admin');
    const admin = await login('9800000006');
    const r = await app.inject({ method: 'POST', url: `/admin/users/${me.id}/reset-password`, headers: admin.headers, payload: {} });
    assert.equal(r.statusCode, 200);
    const l = await app.inject({ method: 'POST', url: '/auth/login', payload: { phone: '9800000010', password: r.json().tempPassword, portal: 'health_post' } });
    assert.equal(l.statusCode, 200);
    assert.equal(l.json().me.mustChangePassword, true);
  });
});
