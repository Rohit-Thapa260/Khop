import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, test } from 'node:test';
import { prisma } from '../src/db.js';
import { close, getApp, login, resetDb, sms } from './helpers.js';

describe('auth', () => {
  before(async () => { await getApp(); });
  beforeEach(resetDb);
  after(close);

  test('rejects an invalid phone number', async () => {
    const app = await getApp();
    const res = await app.inject({ method: 'POST', url: '/auth/otp/request', payload: { phone: '12345' } });
    assert.equal(res.statusCode, 400);
    assert.equal(res.json().error, 'validation_error');
  });

  test('stores the OTP hashed and sends it by SMS (non-demo number)', async () => {
    const app = await getApp();
    const res = await app.inject({ method: 'POST', url: '/auth/otp/request', payload: { phone: '+977 9841234567' } });
    assert.equal(res.statusCode, 200);
    const row = await prisma.otpCode.findFirstOrThrow({ where: { phone: '9841234567' } });
    assert.equal(sms.sent.length, 1);
    const code = sms.sent[0].body.match(/\d{6}/)![0];
    assert.notEqual(row.codeHash, code);
    assert.ok(!row.codeHash.includes(code));
    assert.ok(row.expiresAt.getTime() - Date.now() <= 5 * 60 * 1000 + 1000);

    const ok = await app.inject({ method: 'POST', url: '/auth/otp/verify', payload: { phone: '9841234567', code } });
    assert.equal(ok.statusCode, 200);
    assert.ok(ok.json().accessToken);
    assert.equal(ok.json().isNewUser, true);
  });

  test('a code works only once', async () => {
    const app = await getApp();
    await app.inject({ method: 'POST', url: '/auth/otp/request', payload: { phone: '9800000001' } });
    const first = await app.inject({ method: 'POST', url: '/auth/otp/verify', payload: { phone: '9800000001', code: '123456' } });
    assert.equal(first.statusCode, 200);
    const again = await app.inject({ method: 'POST', url: '/auth/otp/verify', payload: { phone: '9800000001', code: '123456' } });
    assert.equal(again.statusCode, 400);
  });

  test('locks the code after 5 wrong attempts', async () => {
    const app = await getApp();
    await app.inject({ method: 'POST', url: '/auth/otp/request', payload: { phone: '9800000001' } });
    const statuses: number[] = [];
    for (let i = 0; i < 5; i++) {
      const r = await app.inject({ method: 'POST', url: '/auth/otp/verify', payload: { phone: '9800000001', code: '000000' } });
      statuses.push(r.statusCode);
    }
    assert.deepEqual(statuses, [401, 401, 401, 401, 429]);
    // Even the right code no longer works.
    const r = await app.inject({ method: 'POST', url: '/auth/otp/verify', payload: { phone: '9800000001', code: '123456' } });
    assert.notEqual(r.statusCode, 200);
  });

  test('expired codes are refused', async () => {
    const app = await getApp();
    await app.inject({ method: 'POST', url: '/auth/otp/request', payload: { phone: '9800000001' } });
    await prisma.otpCode.updateMany({ data: { expiresAt: new Date(Date.now() - 1000) } });
    const r = await app.inject({ method: 'POST', url: '/auth/otp/verify', payload: { phone: '9800000001', code: '123456' } });
    assert.equal(r.statusCode, 400);
    assert.equal(r.json().error, 'otp_expired');
  });

  test('rate-limits OTP requests per phone', async () => {
    const app = await getApp();
    const codes: number[] = [];
    for (let i = 0; i < 4; i++) {
      codes.push((await app.inject({ method: 'POST', url: '/auth/otp/request', payload: { phone: '9800000002' } })).statusCode);
    }
    assert.deepEqual(codes, [200, 200, 200, 429]);
  });

  test('refresh tokens rotate, and reusing an old one revokes the family', async () => {
    const app = await getApp();
    const { refreshToken } = await login('9800000001');
    const r1 = await app.inject({ method: 'POST', url: '/auth/refresh', payload: { refreshToken } });
    assert.equal(r1.statusCode, 200);
    const next = r1.json().refreshToken;
    assert.notEqual(next, refreshToken);
    // Old token replayed: rejected and the new one stops working too.
    const replay = await app.inject({ method: 'POST', url: '/auth/refresh', payload: { refreshToken } });
    assert.equal(replay.statusCode, 401);
    const r2 = await app.inject({ method: 'POST', url: '/auth/refresh', payload: { refreshToken: next } });
    assert.equal(r2.statusCode, 401);
  });

  test('logout revokes the refresh token', async () => {
    const app = await getApp();
    const { refreshToken } = await login('9800000001');
    const out = await app.inject({ method: 'POST', url: '/auth/logout', payload: { refreshToken } });
    assert.equal(out.statusCode, 200);
    const r = await app.inject({ method: 'POST', url: '/auth/refresh', payload: { refreshToken } });
    assert.equal(r.statusCode, 401);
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
