import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Expense } from '../entities/expense.entity';
import { CreateExpenseDto } from './dto/create-expense.dto';
import { UpdateExpenseDto } from './dto/update-expense.dto';
import { startOfDay, endOfDay } from 'date-fns';

@Injectable()
export class ExpensesService {
  constructor(@InjectRepository(Expense) private repo: Repository<Expense>) {}

  async create(salonId: string, dto: CreateExpenseDto): Promise<Expense> {
    const expense = this.repo.create({
      salonId,
      category: dto.category,
      amount: String(dto.amount),
      paymentMethod: dto.paymentMethod,
      description: dto.description ?? null,
    });
    return this.repo.save(expense);
  }

  async findAllBySalon(
    salonId: string,
    from?: Date,
    to?: Date,
    take = 20,
    skip = 0,
  ): Promise<{ items: Expense[]; total: number }> {
    const qb = this.repo
      .createQueryBuilder('expense')
      .where('expense.salon_id = :salonId', { salonId })
      .orderBy('expense.created_at', 'DESC');
    if (from) qb.andWhere('expense.created_at >= :from', { from });
    if (to) qb.andWhere('expense.created_at <= :to', { to });
    const total = await qb.getCount();
    const items = await qb.take(take).skip(skip).getMany();
    return { items, total };
  }

  async findOne(id: string, salonId: string): Promise<Expense> {
    const expense = await this.repo.findOne({ where: { id, salonId } });
    if (!expense) throw new NotFoundException('Expense not found');
    return expense;
  }

  async update(id: string, salonId: string, dto: UpdateExpenseDto): Promise<Expense> {
    const expense = await this.findOne(id, salonId);
    if (dto.category !== undefined) expense.category = dto.category;
    if (dto.amount !== undefined) expense.amount = String(dto.amount);
    if (dto.paymentMethod !== undefined) expense.paymentMethod = dto.paymentMethod;
    if (dto.description !== undefined) expense.description = dto.description;
    return this.repo.save(expense);
  }

  async remove(id: string, salonId: string): Promise<void> {
    const expense = await this.findOne(id, salonId);
    await this.repo.remove(expense);
  }

  async getTotalByDateRange(salonId: string, from: Date, to: Date): Promise<number> {
    const result = await this.repo
      .createQueryBuilder('expense')
      .select('COALESCE(SUM(CAST(expense.amount AS DECIMAL)), 0)', 'total')
      .where('expense.salon_id = :salonId', { salonId })
      .andWhere('expense.created_at BETWEEN :from AND :to', { from, to })
      .getRawOne<{ total: string }>();
    return parseFloat(result?.total ?? '0');
  }

  async getTodayTotal(salonId: string): Promise<number> {
    const now = new Date();
    return this.getTotalByDateRange(salonId, startOfDay(now), endOfDay(now));
  }
}
