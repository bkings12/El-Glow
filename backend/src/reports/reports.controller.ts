import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ReportsService } from './reports.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { SalonId } from '../common/decorators/salon-id.decorator';

@Controller('reports')
@UseGuards(JwtAuthGuard)
export class ReportsController {
  constructor(private reports: ReportsService) {}

  @Get('home')
  getHomeSummary(@SalonId() salonId: string) {
    return this.reports.getHomeSummary(salonId);
  }

  @Get('services')
  getServiceStats(
    @SalonId() salonId: string,
    @Query('from') from?: string,
    @Query('to') to?: string,
  ) {
    const fromDate = from ? new Date(from) : undefined;
    const toDate = to ? new Date(to) : undefined;
    return this.reports.getServiceStats(salonId, fromDate, toDate);
  }

  @Get('profit/daily')
  getDailyProfit(
    @SalonId() salonId: string,
    @Query('date') date?: string,
  ) {
    const d = date ? new Date(date) : new Date();
    return this.reports.getDailyProfit(salonId, d);
  }

  @Get('profit/weekly')
  getWeeklyProfit(
    @SalonId() salonId: string,
    @Query('date') date?: string,
  ) {
    const d = date ? new Date(date) : new Date();
    return this.reports.getWeeklyProfit(salonId, d);
  }

  @Get('profit/monthly')
  getMonthlyProfit(
    @SalonId() salonId: string,
    @Query('date') date?: string,
  ) {
    const d = date ? new Date(date) : new Date();
    return this.reports.getMonthlyProfit(salonId, d);
  }
}
