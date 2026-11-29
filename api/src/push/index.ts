import { readFileSync } from 'node:fs';
import { config } from '../config.js';
import { prisma } from '../db.js';

type PushMessage = { title: string; body: string; data: Record<string, string> };
type Sender = (tokens: string[], msg: PushMessage) => Promise<string[]>; // returns invalid tokens

let sender: Sender | null = null;

async function initFirebase(): Promise<Sender | null> {
  if (!config.FIREBASE_SERVICE_ACCOUNT) return null;
  const { initializeApp, cert } = await import('firebase-admin/app');
  const { getMessaging } = await import('firebase-admin/messaging');
  const account = JSON.parse(readFileSync(config.FIREBASE_SERVICE_ACCOUNT, 'utf8'));
  initializeApp({ credential: cert(account) });
  const messaging = getMessaging();
  return async (tokens, msg) => {
    const res = await messaging.sendEachForMulticast({
      tokens,
      notification: { title: msg.title, body: msg.body },
      data: msg.data,
      android: { priority: 'high', notification: { channelId: 'khop_reminders' } },
    });
    return res.responses
      .map((r, i) => (!r.success && /registration-token-not-registered|invalid-argument/.test(r.error?.code ?? '') ? tokens[i] : null))
      .filter((t): t is string => !!t);
  };
}

let initPromise: Promise<void> | null = null;
const ensureInit = () =>
  (initPromise ??= initFirebase().then((s) => {
    sender = s;
    if (!s && config.NODE_ENV !== 'test') console.log('[push] FIREBASE_SERVICE_ACCOUNT not set; pushes are logged only');
  }));

/** Sends a push to all of a user's devices. Never throws; returns true if at least one device exists. */
export async function pushToUser(userId: string, msg: PushMessage): Promise<boolean> {
  await ensureInit();
  const devices = await prisma.device.findMany({ where: { userId } });
  if (devices.length === 0) return false;
  const tokens = devices.map((d) => d.fcmToken);
  if (!sender) {
    if (config.NODE_ENV !== 'test') console.log(`[PUSH -> ${userId}] ${msg.title}: ${msg.body}`);
    return true;
  }
  try {
    const invalid = await sender(tokens, msg);
    if (invalid.length) await prisma.device.deleteMany({ where: { fcmToken: { in: invalid } } });
  } catch (err) {
    console.error('[push] send failed', err);
  }
  return true;
}
