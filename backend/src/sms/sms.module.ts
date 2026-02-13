import { Module, Global } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { SmsLog } from '../entities/sms-log.entity';
import { SmsService } from './sms.service';

@Global()
@Module({
  imports: [ConfigModule, TypeOrmModule.forFeature([SmsLog])],
  providers: [SmsService],
  exports: [SmsService],
})
export class SmsModule {}
