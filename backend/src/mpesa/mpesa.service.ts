import { Injectable, Logger, BadRequestException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { InjectQueue } from '@nestjs/bullmq';
import { Queue } from 'bullmq';
import * as crypto from 'crypto';
import { MpesaTransaction, MpesaTransactionStatus } from '../entities/mpesa-transaction.entity';
import { Sale, PaymentMethod, PaymentStatus } from '../entities/sale.entity';
import { SmsService } from '../sms/sms.service';

const SMS_QUEUE = 'sms';

export interface StkPushResult {
  saleId: string;
  checkoutRequestId: string;
  merchantRequestId: string;
  message: string;
}

export interface MpesaCallbackBody {
  Body?: {
    stkCallback?: {
      MerchantRequestID: string;
      CheckoutRequestID: string;
      ResultCode: number;
      ResultDesc?: string;
      CallbackMetadata?: {
        Item: Array<{ Name: string; Value: string | number }>;
      };
    };
  };
}

@Injectable()
export class MpesaService {
  private readonly logger = new Logger(MpesaService.name);
  private readonly baseUrl: string;
  private readonly consumerKey: string;
  private readonly consumerSecret: string;
  private readonly shortCode: string;
  private readonly passKey: string;
  private readonly callbackUrl: string;

  constructor(
    private config: ConfigService,
    @InjectRepository(MpesaTransaction) private mpesaRepo: Repository<MpesaTransaction>,
    @InjectRepository(Sale) private saleRepo: Repository<Sale>,
    @InjectQueue(SMS_QUEUE) private smsQueue: Queue,
    private smsService: SmsService,
  ) {
    const isSandbox = this.config.get<string>('MPESA_SANDBOX', 'true') === 'true';
    this.baseUrl = isSandbox
      ? 'https://sandbox.safaricom.co.ke'
      : 'https://api.safaricom.co.ke';
    this.consumerKey = this.config.get<string>('MPESA_CONSUMER_KEY', '');
    this.consumerSecret = this.config.get<string>('MPESA_CONSUMER_SECRET', '');
    this.shortCode = this.config.get<string>('MPESA_SHORTCODE', '');
    this.passKey = this.config.get<string>('MPESA_PASSKEY', '');
    this.callbackUrl = this.config.get<string>('MPESA_CALLBACK_URL', '');
  }

  private async getAccessToken(): Promise<string> {
    const auth = Buffer.from(`${this.consumerKey}:${this.consumerSecret}`).toString('base64');
    const res = await fetch(`${this.baseUrl}/oauth/v1/generate?grant_type=client_credentials`, {
      method: 'GET',
      headers: { Authorization: `Basic ${auth}` },
    });
    if (!res.ok) {
      const text = await res.text();
      this.logger.error(`M-Pesa token failed: ${res.status} ${text}`);
      throw new BadRequestException('M-Pesa authentication failed');
    }
    const data = (await res.json()) as { access_token: string };
    return data.access_token;
  }

  async initiateStkPush(
    salonId: string,
    phone: string,
    amount: number,
    serviceId?: string,
  ): Promise<StkPushResult> {
    const sale = this.saleRepo.create({
      salonId,
      serviceId: serviceId ?? null,
      amount: String(amount),
      paymentMethod: PaymentMethod.MPESA,
      paymentStatus: PaymentStatus.PENDING,
      customerPhone: this.normalizePhone(phone),
    });
    await this.saleRepo.save(sale);

    const token = await this.getAccessToken();
    const timestamp = new Date().toISOString().replace(/[-:T.Z]/g, '').slice(0, 14);
    const password = Buffer.from(`${this.shortCode}${this.passKey}${timestamp}`).toString('base64');
    const normalizedPhone = this.normalizePhone(phone);

    const payload = {
      BusinessShortCode: this.shortCode,
      Password: password,
      Timestamp: timestamp,
      TransactionType: 'CustomerPayBillOnline',
      Amount: Math.round(amount),
      PartyA: normalizedPhone,
      PartyB: this.shortCode,
      PhoneNumber: normalizedPhone,
      CallBackURL: this.callbackUrl,
      AccountReference: `SALON-${sale.id.slice(0, 8)}`,
      TransactionDesc: 'Salon payment',
    };

    const res = await fetch(`${this.baseUrl}/mpesa/stkpush/v1/processrequest`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payload),
    });

    const data = (await res.json()) as {
      MerchantRequestID?: string;
      CheckoutRequestID?: string;
      errorCode?: string;
      errorMessage?: string;
    };

    if (!res.ok || data.errorCode) {
      sale.paymentStatus = PaymentStatus.FAILED;
      await this.saleRepo.save(sale);
      this.logger.warn(`STK Push failed: ${data.errorMessage ?? res.statusText}`);
      throw new BadRequestException(data.errorMessage ?? 'STK Push failed');
    }

    const mpesaTx = this.mpesaRepo.create({
      phone: normalizedPhone,
      amount: String(amount),
      checkoutRequestId: data.CheckoutRequestID!,
      merchantRequestId: data.MerchantRequestID ?? null,
      status: MpesaTransactionStatus.PENDING,
      saleId: sale.id,
    });
    await this.mpesaRepo.save(mpesaTx);

    return {
      saleId: sale.id,
      checkoutRequestId: data.CheckoutRequestID!,
      merchantRequestId: data.MerchantRequestID ?? '',
      message: 'STK push sent. Customer should enter PIN on phone.',
    };
  }

  async handleCallback(rawBody: Record<string, unknown>): Promise<void> {
    const body = rawBody as MpesaCallbackBody;
    const stk = body.Body?.stkCallback;
    if (!stk) {
      this.logger.warn('M-Pesa callback missing stkCallback');
      return;
    }

    const checkoutRequestId = stk.CheckoutRequestID;
    const existing = await this.mpesaRepo.findOne({ where: { checkoutRequestId } });
    if (!existing) {
      this.logger.warn(`M-Pesa callback for unknown checkout: ${checkoutRequestId}`);
      return;
    }

    if (existing.status !== MpesaTransactionStatus.PENDING) {
      this.logger.log(`Idempotent: already processed ${checkoutRequestId}`);
      return;
    }

    existing.rawCallback = rawBody as Record<string, unknown>;
    let receiptNumber: string | null = null;
    let success = stk.ResultCode === 0;

    if (success && stk.CallbackMetadata?.Item) {
      for (const item of stk.CallbackMetadata.Item) {
        if (item.Name === 'MpesaReceiptNumber') receiptNumber = String(item.Value);
      }
    }

    existing.receiptNumber = receiptNumber;
    existing.status = success ? MpesaTransactionStatus.SUCCESS : MpesaTransactionStatus.FAILED;
    await this.mpesaRepo.save(existing);

    if (existing.saleId) {
      const sale = await this.saleRepo.findOne({ where: { id: existing.saleId } });
      if (sale) {
        sale.paymentStatus = success ? PaymentStatus.PAID : PaymentStatus.FAILED;
        await this.saleRepo.save(sale);
        if (success && sale.customerPhone) {
          await this.smsQueue.add(
            'send-payment-receipt',
            {
              phone: sale.customerPhone,
              amount: sale.amount,
              receiptNumber: receiptNumber ?? 'N/A',
              saleId: sale.id,
            },
            { attempts: 3, backoff: { type: 'exponential', delay: 2000 } },
          );
        }
      }
    }
  }

  verifyWebhookSignature(payload: string, signature: string): boolean {
    const secret = this.config.get<string>('MPESA_INITIATOR_SECRET', '');
    if (!secret) return true;
    const expected = crypto.createHmac('sha256', secret).update(payload).digest('base64');
    return crypto.timingSafeEqual(Buffer.from(signature), Buffer.from(expected));
  }

  private normalizePhone(phone: string): string {
    const digits = phone.replace(/\D/g, '');
    if (digits.length === 9 && digits.startsWith('7')) return `254${digits}`;
    if (digits.length === 10 && digits.startsWith('0')) return `254${digits.slice(1)}`;
    return digits.startsWith('254') ? digits : `254${digits}`;
  }
}
