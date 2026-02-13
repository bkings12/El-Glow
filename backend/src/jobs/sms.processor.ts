import { Processor, WorkerHost } from '@nestjs/bullmq';
import { Logger } from '@nestjs/common';
import { Job } from 'bullmq';
import { SmsService } from '../sms/sms.service';

export interface SendPaymentReceiptPayload {
  phone: string;
  amount: string;
  receiptNumber: string;
  saleId: string;
}

@Processor('sms')
export class SmsProcessor extends WorkerHost {
  private readonly logger = new Logger(SmsProcessor.name);

  constructor(private smsService: SmsService) {
    super();
  }

  async process(job: Job<SendPaymentReceiptPayload | Record<string, unknown>>): Promise<unknown> {
    if (job.name === 'send-payment-receipt') {
      const payload = job.data as SendPaymentReceiptPayload;
      const message = this.smsService.getPaymentReceivedTemplate(
        payload.amount,
        payload.receiptNumber,
      );
      await this.smsService.send({ phone: payload.phone, message });
      this.logger.log(`Payment receipt SMS sent for sale ${payload.saleId}`);
      return { sent: true };
    }
    return {};
  }
}
