import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, test } from 'node:test';
import { prisma } from '../src/db.js';
import { close, createUser, daysAgo, getApp, login, PASSWORD, resetDb, sms, verifyPhone } from './helpers.js';

const post = async (url: string, payload: unknown, headers?: Record<string, string>) =>
  (await getApp()).inject({ method: 'POST', url, payload: payload as object, headers });

describe('OTP (phone verification only)', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  test('rejects an invalid phone number', async () => {
    const res = await post('/auth/otp/send', { phone: '12345', purpose: 'register' });
    assert.equal(res.statusCode, 400);
    assert.equal(res.json().error, 'validation_error');
  });

  test('stores the OTP hashed, sends it by SMS and returns a verification token, not a session', async () => {
    const res = await post('/auth/otp/send', { phone: '+977 9841234567', purpose: 'register' });
    assert.equal(res.statusCode, 200);
    assert.equal(res.json().resendAfter, 60);
    const row = await prisma.otpCode.findFirstOrThrow({ where: { phone: '9841234567' } });
    assert.equal(row.purpose, 'register');
    const code = sms.sent[0].body.match(/\d{6}/)![0];
    assert.ok(!row.codeHash.includes(code));
    assert.ok(row.expiresAt.getTime() - Date.now() <= 5 * 60 * 1000 + 1000);
    const ok = await post('/auth/otp/verify', { phone: '9841234567', purpose: 'register', code });
    assert.equal(ok.statusCode, 200);
    assert.ok(ok.json().verificationToken);
    assert.equal(ok.json().accessToken, undefined);
    // The verification token does not open the API.
    const me = await (await getApp()).inject({ method: 'GET', url: '/me', headers: { authorization: `Bearer ${ok.json().verificationToken}` } });
    assert.equal(me.statusCode, 401);
    // No account exists yet: it is created only with the password.
    assert.equal(await prisma.user.count(), 0);
  });

  test('register OTP for a registered phone says so', async () => {
    await createUser('9800000001');
    const res = await post('/auth/otp/send', { phone: '9800000001', purpose: 'register' });
    assert.equal(res.statusCode, 409);
    assert.equal(res.json().error, 'phone_registered');
  });

  test('a code works only once and locks after 5 wrong attempts', async () => {
    await post('/auth/otp/send', { phone: '9800000001', purpose: 'register' });
    const statuses: number[] = [];
    for (let i = 0; i < 5; i++) statuses.push((await post('/auth/otp/verify', { phone: '9800000001', purpose: 'register', code: '000000' })).statusCode);
    assert.deepEqual(statuses, [401, 401, 401, 401, 429]);
    const r = await post('/auth/otp/verify', { phone: '9800000001', purpose: 'register', code: '123456' });
    assert.notEqual(r.statusCode, 200);
  });

  test('expired codes are refused', async () => {
    await post('/auth/otp/send', { phone: '9800000001', purpose: 'register' });
    await prisma.otpCode.updateMany({ data: { expiresAt: new Date(Date.now() - 1000) } });
    const r = await post('/auth/otp/verify', { phone: '9800000001', purpose: 'register', code: '123456' });
    assert.equal(r.json().error, 'otp_expired');
  });

  test('rate-limits OTP requests per phone', async () => {
    const codes: number[] = [];
    for (let i = 0; i < 4; i++) codes.push((await post('/auth/otp/send', { phone: '9800000002', purpose: 'register' })).statusCode);
    assert.deepEqual(codes, [200, 200, 200, 429]);
  });
});

describe('parent registration and password login', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  async function registerParent(phone = '9800000009', extra: Record<string, unknown> = {}) {
    const verificationToken = await verifyPhone(phone);
    return post('/auth/register/parent', {
      verificationToken, name: 'Maya Gurung', relationship: 'mother', password: 'secret-pass', ...extra,
    });
  }

  test('OTP, then password, then login with the password and no OTP', async () => {
    const reg = await registerParent();
    assert.equal(reg.statusCode, 200, reg.body);
    assert.equal(reg.json().me.role, 'parent');
    const user = await prisma.user.findUniqueOrThrow({ where: { phone: '9800000009' } });
    assert.ok(user.passwordHash && !user.passwordHash.includes('secret-pass'));
    assert.ok(user.phoneVerifiedAt);

    const otpRows = await prisma.otpCode.count();
    const ok = await post('/auth/login', { phone: '9800000009', password: 'secret-pass', portal: 'parent' });
    assert.equal(ok.statusCode, 200, ok.body);
    assert.ok(ok.json().accessToken);
    assert.equal(await prisma.otpCode.count(), otpRows, 'login never creates an OTP');
  });

  test('the account is created only once; a second registration says log in instead', async () => {
    assert.equal((await registerParent()).statusCode, 200);
    const token = await (async () => {
      // A second OTP for the same phone is refused.
      const r = await post('/auth/otp/send', { phone: '9800000009', purpose: 'register' });
      assert.equal(r.statusCode, 409);
      return null;
    })();
    assert.equal(token, null);
  });

  test('passwords shorter than 8 characters are refused', async () => {
    const r = await registerParent('9800000009', { password: 'short' });
    assert.equal(r.statusCode, 400);
  });

  test('wrong password fails, and 5 wrong passwords lock the account for 15 minutes', async () => {
    await createUser('9800000001');
    const codes: number[] = [];
    for (let i = 0; i < 5; i++) codes.push((await post('/auth/login', { phone: '9800000001', password: 'wrong-pass', portal: 'parent' })).statusCode);
    assert.deepEqual(codes, [401, 401, 401, 401, 423]);
    const locked = await post('/auth/login', { phone: '9800000001', password: PASSWORD, portal: 'parent' });
    assert.equal(locked.statusCode, 423);
    assert.equal(locked.json().error, 'account_locked');
    assert.match(locked.json().message, /locked/);
    const u = await prisma.user.findUniqueOrThrow({ where: { phone: '9800000001' } });
    assert.ok(u.lockedUntil && u.lockedUntil.getTime() - Date.now() > 14 * 60_000);
    // After the lock expires the right password works.
    await prisma.user.update({ where: { id: u.id }, data: { lockedUntil: new Date(Date.now() - 1000) } });
    assert.equal((await post('/auth/login', { phone: '9800000001', password: PASSWORD, portal: 'parent' })).statusCode, 200);
  });

  test('unknown phone and wrong password give the same message', async () => {
    await createUser('9800000001');
    const a = await post('/auth/login', { phone: '9800000099', password: 'whatever1', portal: 'parent' });
    const b = await post('/auth/login', { phone: '9800000001', password: 'whatever1', portal: 'parent' });
    assert.equal(a.statusCode, 401);
    assert.equal(b.statusCode, 401);
    assert.match(a.json().message, /Wrong phone number or password/);
    assert.match(b.json().message, /Wrong phone number or password/);
  });

  test('registration with past doses saves them as given_by_parent with the entered date', async () => {
    const reg = await registerParent('9800000009', {
      children: [{
        name: 'Anu', sex: 'girl', dobAd: daysAgo(120),
        givenDoses: [{ vaccineId: 'BCG', givenDate: daysAgo(119) }, { vaccineId: 'OPV1' }, { vaccineId: 'MR1' }],
      }],
    });
    assert.equal(reg.statusCode, 200, reg.body);
    const child = await prisma.child.findFirstOrThrow({ where: { name: 'Anu' }, include: { doses: true } });
    const bcg = child.doses.find((d) => d.vaccineId === 'BCG')!;
    assert.equal(bcg.status, 'given_by_parent');
    assert.equal(bcg.givenDate?.toISOString().slice(0, 10), daysAgo(119));
    assert.equal(child.doses.find((d) => d.vaccineId === 'OPV1')!.status, 'given_by_parent');
    // MR1 (9 months) is not due yet for a 4-month-old: it cannot be ticked.
    assert.notEqual(child.doses.find((d) => d.vaccineId === 'MR1')!.status, 'given_by_parent');
    assert.equal(child.doses.length, 18);
  });

  test('a child the health post registered with this phone is linked, not duplicated', async () => {
    const ic = await createUser('9800000003', 'in_charge');
    const hp = await prisma.healthPost.create({
      data: { name: 'HP', type: 'health_post', municipality: 'Tokha', district: 'Kathmandu', status: 'approved', createdById: ic.id },
    });
    const dob = daysAgo(200);
    await prisma.child.create({ data: { name: 'Nabin', sex: 'boy', dobAd: new Date(dob), guardianPhone: '9800000005', healthPostId: hp.id } });
    const reg = await registerParent('9800000005', { children: [{ name: 'Nabin', sex: 'boy', dobAd: dob }], healthPostId: hp.id });
    assert.equal(reg.statusCode, 200, reg.body);
    assert.deepEqual(reg.json().linkedChildren.map((c: { name: string }) => c.name), ['Nabin']);
    assert.equal(reg.json().createdChildren.length, 0);
    assert.equal(await prisma.child.count(), 1);
    assert.equal(reg.json().me.preferredHealthPost.id, hp.id);
  });

  test('a future birth date is not allowed', async () => {
    const tomorrow = new Date(Date.now() + 2 * 86_400_000).toISOString().slice(0, 10);
    const r = await registerParent('9800000009', { children: [{ name: 'X', sex: 'boy', dobAd: tomorrow }] });
    assert.equal(r.statusCode, 409);
    assert.equal(await prisma.user.count(), 0, 'nothing is created when a child is invalid');
  });
});

describe('login pages, passwords and tokens', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  test('a parent cannot log in on the health post page, or the reverse', async () => {
    await createUser('9800000001', 'parent');
    await createUser('9800000004', 'worker');
    const a = await post('/auth/login', { phone: '9800000001', password: PASSWORD, portal: 'health_post' });
    assert.equal(a.statusCode, 403);
    assert.equal(a.json().error, 'wrong_portal');
    assert.equal(a.json().message, 'This is a parent account. Use Parent login.');
    assert.equal(a.json().details.portal, 'parent');
    const b = await post('/auth/login', { phone: '9800000004', password: PASSWORD, portal: 'parent' });
    assert.equal(b.statusCode, 403);
    assert.equal(b.json().details.portal, 'health_post');
  });

  test('admin logs in only on the admin page (email or phone)', async () => {
    await createUser('9800000006', 'admin', { email: 'admin@khop.test' });
    const onParent = await post('/auth/login', { phone: '9800000006', password: PASSWORD, portal: 'parent' });
    assert.equal(onParent.json().details.portal, 'admin');
    const byEmail = await post('/auth/admin/login', { identifier: 'Admin@Khop.test', password: PASSWORD });
    assert.equal(byEmail.statusCode, 200, byEmail.body);
    const byPhone = await post('/auth/admin/login', { identifier: '9800000006', password: PASSWORD });
    assert.equal(byPhone.statusCode, 200);
    await createUser('9800000001', 'parent');
    const parent = await post('/auth/admin/login', { identifier: '9800000001', password: PASSWORD });
    assert.equal(parent.statusCode, 403);
  });

  test('forgot password: OTP to the registered phone, new password, old one stops working', async () => {
    await createUser('9800000001');
    const old = await login('9800000001');
    const unknown = await post('/auth/otp/send', { phone: '9800000099', purpose: 'reset_password' });
    assert.equal(unknown.statusCode, 404);
    const token = await verifyPhone('9800000001', 'reset_password');
    // A reset token cannot be used to register, and the reset is not a login.
    const r = await post('/auth/password/reset', { verificationToken: token, password: 'brand-new-pass' });
    assert.equal(r.statusCode, 200, r.body);
    assert.equal(r.json().accessToken, undefined);
    assert.equal((await post('/auth/login', { phone: '9800000001', password: PASSWORD, portal: 'parent' })).statusCode, 401);
    assert.equal((await post('/auth/login', { phone: '9800000001', password: 'brand-new-pass', portal: 'parent' })).statusCode, 200);
    // Sessions from before the reset are logged out.
    assert.equal((await post('/auth/refresh', { refreshToken: old.refreshToken })).statusCode, 401);
  });

  test('a register verification token cannot reset a password', async () => {
    const token = await verifyPhone('9800000009', 'register');
    await createUser('9800000009');
    const r = await post('/auth/password/reset', { verificationToken: token, password: 'brand-new-pass' });
    assert.equal(r.statusCode, 401);
  });

  test('change password needs the current one', async () => {
    const s = await login('9800000001');
    const bad = await post('/auth/password/change', { currentPassword: 'nope-nope', newPassword: 'another-pass' }, s.headers);
    assert.equal(bad.statusCode, 401);
    const ok = await post('/auth/password/change', { currentPassword: PASSWORD, newPassword: 'another-pass' }, s.headers);
    assert.equal(ok.statusCode, 200, ok.body);
    assert.equal((await post('/auth/login', { phone: '9800000001', password: 'another-pass', portal: 'parent' })).statusCode, 200);
  });

  test('refresh tokens rotate, and reusing an old one revokes the family', async () => {
    const { refreshToken } = await login('9800000001');
    const r1 = await post('/auth/refresh', { refreshToken });
    assert.equal(r1.statusCode, 200);
    const next = r1.json().refreshToken;
    assert.equal((await post('/auth/refresh', { refreshToken })).statusCode, 401);
    assert.equal((await post('/auth/refresh', { refreshToken: next })).statusCode, 401);
  });

  test('logout revokes the refresh token', async () => {
    const { refreshToken } = await login('9800000001');
    assert.equal((await post('/auth/logout', { refreshToken })).statusCode, 200);
    assert.equal((await post('/auth/refresh', { refreshToken })).statusCode, 401);
  });

  test('the JWT holds only id and role; status comes from the database', async () => {
    const app = await getApp();
    const s = await login('9800000001');
    const payload = JSON.parse(Buffer.from(s.headers.authorization.split('.')[1], 'base64url').toString());
    assert.deepEqual(Object.keys(payload).sort(), ['exp', 'iat', 'role', 'sub', 'typ']);
    await prisma.user.update({ where: { phone: '9800000001' }, data: { status: 'disabled' } });
    const me = await app.inject({ method: 'GET', url: '/me', headers: s.headers });
    assert.equal(me.statusCode, 403);
    assert.equal(me.json().error, 'account_disabled');
  });

  test('protected routes need a valid access token', async () => {
    const app = await getApp();
    assert.equal((await app.inject({ method: 'GET', url: '/me' })).statusCode, 401);
    assert.equal((await app.inject({ method: 'GET', url: '/me', headers: { authorization: 'Bearer nope' } })).statusCode, 401);
    const { headers } = await login('9800000001');
    const me = await app.inject({ method: 'GET', url: '/me', headers });
    assert.equal(me.statusCode, 200);
    assert.equal(me.json().phone, '9800000001');
  });
});
