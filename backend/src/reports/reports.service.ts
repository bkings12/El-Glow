import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import {
  startOfDay,
  endOfDay,
  startOfWeek,
  endOfWeek,
  startOfMonth,
  endOfMonth,
  subDays,
} from 'date-fns';
import { Sale, PaymentStatus } from '../entities/sale.entity';
import { Expense } from '../entities/expense.entity';
import { Purchase } from '../entities/purchase.entity';

export interface ProfitSummary {
  income: number;
  expenses: number;
  purchases: number;
  profit: number;
  from: string;
  to: string;
}

export interface HomeSummary {
  todayIncome: number;
  todayExpenses: number;
  todayPurchases: number;
  todayProfit: number;
  dailyProfit: ProfitSummary;
  weeklyProfit: ProfitSummary;
  monthlyProfit: ProfitSummary;
}

@Injectable()
export class ReportsService {
  constructor(
    @InjectRepository(Sale) private saleRepo: Repository<Sale>,
    @InjectRepository(Expense) private expenseRepo: Repository<Expense>,
    @InjectRepository(Purchase) private purchaseRepo: Repository<Purchase>,
  ) {}

  async getPaidSalesTotal(salonId: string, from: Date, to: Date): Promise<number> {
    const result = await this.saleRepo
      .createQueryBuilder('sale')
      .select('COALESCE(SUM(CAST(sale.amount AS DECIMAL)), 0)', 'total')
      .where('sale.salon_id = :salonId', { salonId })
      .andWhere('sale.payment_status = :status', { status: PaymentStatus.PAID })
      .andWhere('sale.created_at BETWEEN :from AND :to', { from, to })
      .getRawOne<{ total: string }>();
    return parseFloat(result?.total ?? '0');
  }

  async getExpensesTotal(salonId: string, from: Date, to: Date): Promise<number> {
    const result = await this.expenseRepo
      .createQueryBuilder('expense')
      .select('COALESCE(SUM(CAST(expense.amount AS DECIMAL)), 0)', 'total')
      .where('expense.salon_id = :salonId', { salonId })
      .andWhere('expense.created_at BETWEEN :from AND :to', { from, to })
      .getRawOne<{ total: string }>();
    return parseFloat(result?.total ?? '0');
  }

  async getPurchasesTotal(salonId: string, from: Date, to: Date): Promise<number> {
    const result = await this.purchaseRepo
      .createQueryBuilder('purchase')
      .select('COALESCE(SUM(CAST(purchase.total_cost AS DECIMAL)), 0)', 'total')
      .where('purchase.salon_id = :salonId', { salonId })
      .andWhere('purchase.created_at BETWEEN :from AND :to', { from, to })
      .getRawOne<{ total: string }>();
    return parseFloat(result?.total ?? '0');
  }

  async getProfitSummary(
    salonId: string,
    from: Date,
    to: Date,
  ): Promise<ProfitSummary> {
    const [income, expenses, purchases] = await Promise.all([
      this.getPaidSalesTotal(salonId, from, to),
      this.getExpensesTotal(salonId, from, to),
      this.getPurchasesTotal(salonId, from, to),
    ]);
    const profit = income - expenses - purchases;
    return {
      income,
      expenses,
      purchases,
      profit,
      from: from.toISOString(),
      to: to.toISOString(),
    };
  }

  async getDailyProfit(salonId: string, date?: Date): Promise<ProfitSummary> {
    const d = date ?? new Date();
    const from = startOfDay(d);
    const to = endOfDay(d);
    return this.getProfitSummary(salonId, from, to);
  }

  async getWeeklyProfit(salonId: string, date?: Date): Promise<ProfitSummary> {
    const d = date ?? new Date();
    const from = startOfWeek(d, { weekStartsOn: 1 });
    const to = endOfWeek(d, { weekStartsOn: 1 });
    return this.getProfitSummary(salonId, from, to);
  }

  async getMonthlyProfit(salonId: string, date?: Date): Promise<ProfitSummary> {
    const d = date ?? new Date();
    const from = startOfMonth(d);
    const to = endOfMonth(d);
    return this.getProfitSummary(salonId, from, to);
  }

  /** Revenue and count per service (for charts). Defaults to current month. */
  async getServiceStats(
    salonId: string,
    from?: Date,
    to?: Date,
  ): Promise<{ serviceId: string; serviceName: string; count: number; revenue: number }[]> {
    const start = from ?? startOfMonth(new Date());
    const end = to ?? endOfMonth(new Date());
    const qb = this.saleRepo
      .createQueryBuilder('sale')
      .leftJoin('sale.service', 'service')
      .select('service.id', 'serviceId')
      .addSelect('service.name', 'serviceName')
      .addSelect('COUNT(sale.id)', 'count')
      .addSelect('COALESCE(SUM(CAST(sale.amount AS DECIMAL)), 0)', 'revenue')
      .where('sale.salon_id = :salonId', { salonId })
      .andWhere('sale.payment_status = :status', { status: PaymentStatus.PAID })
      .andWhere('sale.created_at BETWEEN :start AND :end', { start, end })
      .groupBy('service.id')
      .addGroupBy('service.name')
      .orderBy('revenue', 'DESC');
    const rows = await qb.getRawMany<{ serviceId: string; serviceName: string; count: string; revenue: string }>();
    return rows.map((r) => ({
      serviceId: r.serviceId ?? '',
      serviceName: r.serviceName ?? 'Other',
      count: parseInt(r.count, 10) || 0,
      revenue: parseFloat(r.revenue ?? '0'),
    }));
  }

  async getHomeSummary(salonId: string): Promise<HomeSummary> {
    const now = new Date();
    const todayFrom = startOfDay(now);
    const todayTo = endOfDay(now);

    const [todayIncome, todayExpenses, todayPurchases, dailyProfit, weeklyProfit, monthlyProfit] =
      await Promise.all([
        this.getPaidSalesTotal(salonId, todayFrom, todayTo),
        this.getExpensesTotal(salonId, todayFrom, todayTo),
        this.getPurchasesTotal(salonId, todayFrom, todayTo),
        this.getDailyProfit(salonId, now),
        this.getWeeklyProfit(salonId, now),
        this.getMonthlyProfit(salonId, now),
      ]);

    const todayProfit = todayIncome - todayExpenses - todayPurchases;

    return {
      todayIncome,
      todayExpenses,
      todayPurchases,
      todayProfit,
      dailyProfit,
      weeklyProfit,
      monthlyProfit,
    };
  }
}
