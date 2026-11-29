import type { SmsProvider } from './provider.js';

/**
 * Sparrow SMS (Nepal) gateway. Docs: https://docs.sparrowsms.com/ — POST /v2/sms/ with
 * token, from, to, text. Requires a token and an approved sender identity.
 */
export class SparrowSmsProvider implements SmsProvider {
  readonly name = 'sparrow';
  constructor(private token: string, private from: string) {
    if (!token) throw new Error('SPARROW_TOKEN is required when SMS_PROVIDER=sparrow');
  }
  async send(phone: string, body: string) {
    const res = await fetch('https://api.sparrowsms.com/v2/sms/', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ token: this.token, from: this.from, to: phone, text: body }),
    });
    if (!res.ok) throw new Error(`Sparrow SMS failed: ${res.status} ${await res.text()}`);
  }
}
