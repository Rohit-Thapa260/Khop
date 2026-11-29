import { config } from '../config.js';
import { prisma } from '../db.js';
import { ConsoleSmsProvider } from './console.js';
import type { SmsProvider } from './provider.js';
import { SparrowSmsProvider } from './sparrow.js';

let provider: SmsProvider =
  config.SMS_PROVIDER === 'sparrow'
    ? new SparrowSmsProvider(config.SPARROW_TOKEN, config.SPARROW_FROM)
    : new ConsoleSmsProvider();

export const getSmsProvider = () => provider;
/** Tests swap in their own provider. */
export const setSmsProvider = (p: SmsProvider) => { provider = p; };

/** Sends an SMS and records the attempt in sms_log. Never throws. */
export async function sendSms(phone: string, body: string, kind: string, userId?: string): Promise<boolean> {
  try {
    await provider.send(phone, body);
    await prisma.smsLog.create({ data: { phone, body, kind, provider: provider.name, status: 'sent', userId } });
    return true;
  } catch (err) {
    await prisma.smsLog.create({
      data: { phone, body, kind, provider: provider.name, status: 'failed', error: String(err), userId },
    });
    return false;
  }
}
