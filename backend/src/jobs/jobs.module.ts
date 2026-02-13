import { Module } from '@nestjs/common';
import { BullModule } from '@nestjs/bullmq';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { SmsProcessor } from './sms.processor';

const QUEUES = ['sms'] as const;

@Module({
  imports: [
    BullModule.forRootAsync({
      imports: [ConfigModule],
      useFactory: (config: ConfigService) => {
        const password = config.get<string>('REDIS_PASSWORD');
        return {
          connection: {
            host: config.get<string>('REDIS_HOST') ?? 'localhost',
            port: config.get<number>('REDIS_PORT') ?? 6379,
            ...(password ? { password } : {}),
          },
        };
      },
      inject: [ConfigService],
    }),
    ...QUEUES.map((name) => BullModule.registerQueue({ name })),
  ],
  providers: [SmsProcessor],
  exports: [BullModule],
})
export class JobsModule {}
