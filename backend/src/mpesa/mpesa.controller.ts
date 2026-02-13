import { Controller, Post, Body, Req, Headers, RawBodyRequest } from '@nestjs/common';
import { Request } from 'express';
import { MpesaService } from './mpesa.service';
import { Public } from '../common/decorators/public.decorator';

@Controller('mpesa')
export class MpesaController {
  constructor(private mpesa: MpesaService) {}

  @Public()
  @Post('callback')
  async callback(
    @Body() body: Record<string, unknown>,
    @Req() req: RawBodyRequest<Request>,
    @Headers('x-mpesa-signature') signature?: string,
  ) {
    const payload = req.rawBody ? req.rawBody.toString() : JSON.stringify(body);
    const parsed = req.rawBody ? (JSON.parse(payload) as Record<string, unknown>) : body;
    if (signature && !this.mpesa.verifyWebhookSignature(payload, signature)) {
      return { ResultCode: 1, ResultDesc: 'Invalid signature' };
    }
    await this.mpesa.handleCallback(parsed);
    return { ResultCode: 0, ResultDesc: 'Success' };
  }
}
