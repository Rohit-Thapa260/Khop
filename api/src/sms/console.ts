import type { SmsProvider } from './provider.js';

/** Default provider: prints the SMS to the server log instead of sending it. */
export class ConsoleSmsProvider implements SmsProvider {
  readonly name = 'console';
  public sent: { phone: string; body: string }[] = [];
  async send(phone: string, body: string) {
    this.sent.push({ phone, body });
    if (process.env.NODE_ENV !== 'test') console.log(`[SMS -> ${phone}] ${body}`);
  }
}
