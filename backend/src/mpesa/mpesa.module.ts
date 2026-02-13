import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { MpesaTransaction } from '../entities/mpesa-transaction.entity';
import { Sale } from '../entities/sale.entity';
import { MpesaService } from './mpesa.service';
import { MpesaController } from './mpesa.controller';
import { SmsModule } from '../sms/sms.module';
import { JobsModule } from '../jobs/jobs.module';

@Module({
  imports: [
    ConfigModule,
    TypeOrmModule.forFeature([MpesaTransaction, Sale]),
    SmsModule,
    JobsModule,
  ],
  controllers: [MpesaController],
  providers: [MpesaService],
  exports: [MpesaService],
})
export class MpesaModule {}
