import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { APP_GUARD } from '@nestjs/core';
import { getDatabaseConfig } from './config/database.config';
import { JwtAuthGuard } from './common/guards/jwt-auth.guard';
import { AuthModule } from './auth/auth.module';
import { SalonsModule } from './salons/salons.module';
import { ServicesModule } from './services-module/services.module';
import { SalesModule } from './sales/sales.module';
import { ExpensesModule } from './expenses/expenses.module';
import { PurchasesModule } from './purchases/purchases.module';
import { ReportsModule } from './reports/reports.module';
import { SmsModule } from './sms/sms.module';
import { JobsModule } from './jobs/jobs.module';
import { MpesaModule } from './mpesa/mpesa.module';
import { ExpenseCategoriesModule } from './expense-categories/expense-categories.module';
import { PurchaseCategoriesModule } from './purchase-categories/purchase-categories.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true, envFilePath: ['.env', '.env.local'] }),
    TypeOrmModule.forRootAsync({
      useFactory: getDatabaseConfig,
    }),
    AuthModule,
    SalonsModule,
    ServicesModule,
    SalesModule,
    ExpensesModule,
    PurchasesModule,
    ReportsModule,
    SmsModule,
    JobsModule,
    MpesaModule,
    ExpenseCategoriesModule,
    PurchaseCategoriesModule,
  ],
  providers: [
    { provide: APP_GUARD, useClass: JwtAuthGuard },
  ],
})
export class AppModule {}
