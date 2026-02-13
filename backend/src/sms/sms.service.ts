import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
// eslint-disable-next-line @typescript-eslint/no-var-requires
const AfricasTalking = require('africastalking');
import { SmsLog } from '../entities/sms-log.entity';

export interface SendSmsOptions {
  phone: string;
  message: string;
}

@Injectable()
export class SmsService {
  private readonly logger = new Logger(SmsService.name);
  private readonly client: { SMS: { send: (opts: { to: string[]; message: string }) => Promise<unknown> } } | null = null;
  private readonly enabled: boolean;

  constructor(
    private config: ConfigService,
    @InjectRepository(SmsLog) private smsLogRepo: Repository<SmsLog>,
  ) {
    const apiKey = this.config.get<string>('AFRICAS_TALKING_API_KEY', '');
    const username = this.config.get<string>('AFRICAS_TALKING_USERNAME', 'sandbox');
    this.enabled = Boolean(apiKey);
    if (this.enabled) {
      this.client = AfricasTalking({ apiKey, username });
    } else {
      this.logger.warn('Africa\'s Talking not configured; SMS will be logged only.');
    }
  }

  async send(options: SendSmsOptions): Promise<SmsLog> {
    const log = this.smsLogRepo.create({
      phone: this.normalizePhone(options.phone),
      message: options.message,
      status: 'pending',
    });
    await this.smsLogRepo.save(log);

    try {
      if (this.client) {
        const sms = this.client.SMS;
        const result = await sms.send({
          to: [log.phone],
          message: options.message,
        });
        log.status = 'sent';
        log.providerResponse = result as unknown as Record<string, unknown>;
      } else {
        log.status = 'skipped';
        log.providerResponse = { reason: 'SMS not configured' };
      }
    } catch (err) {
      this.logger.error(`SMS send failed: ${err}`);
      log.status = 'failed';
      log.providerResponse = { error: String(err) };
    }
    return this.smsLogRepo.save(log);
  }

  getPaymentReceivedTemplate(amount: string, receiptNumber: string): string {
    return `You paid KES ${amount} for salon service. Receipt: ${receiptNumber}. Thank you!`;
  }

  private normalizePhone(phone: string): string {
    const digits = phone.replace(/\D/g, '');
    if (digits.length === 9 && digits.startsWith('7')) return `+254${digits}`;
    if (digits.length === 10 && digits.startsWith('0')) return `+254${digits.slice(1)}`;
    return digits.startsWith('254') ? `+${digits}` : `+254${digits}`;
  }
}
