import { z } from 'zod';

const schema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().default(3000),
  HOST: z.string().default('0.0.0.0'),
  DATABASE_URL: z.string().min(1),
  JWT_SECRET: z.string().min(16),
  OTP_PEPPER: z.string().min(8),
  REFRESH_PEPPER: z.string().min(8),
  DEMO_PHONES: z.string().default(''),
  SMS_PROVIDER: z.enum(['console', 'sparrow']).default('console'),
  SPARROW_TOKEN: z.string().optional().default(''),
  SPARROW_FROM: z.string().optional().default('InfoSMS'),
  FIREBASE_SERVICE_ACCOUNT: z.string().optional().default(''),
  REMINDER_CRON: z.string().default('0 8 * * *'),
  TZ_NAME: z.string().default('Asia/Kathmandu'),
  OTP_IP_LIMIT_PER_HOUR: z.coerce.number().int().min(0).default(30),
  // The only admin account is created by the seed from these values (no public admin registration).
  ADMIN_PHONE: z.string().optional().default(''),
  ADMIN_EMAIL: z.string().optional().default(''),
  ADMIN_PASSWORD: z.string().optional().default(''),
  BCRYPT_ROUNDS: z.coerce.number().int().min(4).max(15).default(10),
});

const parsed = schema.safeParse(process.env);
if (!parsed.success) {
  console.error('Invalid environment configuration:', parsed.error.flatten().fieldErrors);
  process.exit(1);
}
if (parsed.data.NODE_ENV === 'production' && /change-me/.test(parsed.data.JWT_SECRET)) {
  console.error('Refusing to start in production with the example JWT_SECRET.');
  process.exit(1);
}

export const config = {
  ...parsed.data,
  demoPhones: new Set(
    parsed.data.DEMO_PHONES.split(',').map((p) => p.trim()).filter(Boolean),
  ),
  isProd: parsed.data.NODE_ENV === 'production',
  accessTokenTtlSec: 15 * 60,
  refreshTokenTtlDays: 30,
  otpTtlSec: 5 * 60,
  otpMaxAttempts: 5,
  otpMaxPerWindow: 3, // per phone
  otpWindowSec: 10 * 60,
  otpMaxPerDay: 10,
  demoOtp: '123456',
  resendAfterSec: 60,
  verificationTokenTtlSec: 15 * 60,
  maxFailedLogins: 5,
  lockMinutes: 15,
  minPasswordLength: 8,
};
