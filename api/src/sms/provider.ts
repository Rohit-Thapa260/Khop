export interface SmsProvider {
  readonly name: string;
  send(phone: string, body: string): Promise<void>;
}
