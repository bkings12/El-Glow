import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Purchase } from '../entities/purchase.entity';
import { CreatePurchaseDto } from './dto/create-purchase.dto';
import { UpdatePurchaseDto } from './dto/update-purchase.dto';
import { startOfDay, endOfDay } from 'date-fns';

@Injectable()
export class PurchasesService {
  constructor(@InjectRepository(Purchase) private repo: Repository<Purchase>) {}

  async create(salonId: string, dto: CreatePurchaseDto): Promise<Purchase> {
    const purchase = this.repo.create({
      salonId,
      item: dto.item,
      quantity: dto.quantity,
      totalCost: String(dto.totalCost),
    });
    return this.repo.save(purchase);
  }

  async findAllBySalon(
    salonId: string,
    from?: Date,
    to?: Date,
    take = 20,
    skip = 0,
  ): Promise<{ items: Purchase[]; total: number }> {
    const qb = this.repo
      .createQueryBuilder('purchase')
      .where('purchase.salon_id = :salonId', { salonId })
      .orderBy('purchase.created_at', 'DESC');
    if (from) qb.andWhere('purchase.created_at >= :from', { from });
    if (to) qb.andWhere('purchase.created_at <= :to', { to });
    const total = await qb.getCount();
    const items = await qb.take(take).skip(skip).getMany();
    return { items, total };
  }

  async findOne(id: string, salonId: string): Promise<Purchase> {
    const purchase = await this.repo.findOne({ where: { id, salonId } });
    if (!purchase) throw new NotFoundException('Purchase not found');
    return purchase;
  }

  async update(id: string, salonId: string, dto: UpdatePurchaseDto): Promise<Purchase> {
    const purchase = await this.findOne(id, salonId);
    if (dto.item !== undefined) purchase.item = dto.item;
    if (dto.quantity !== undefined) purchase.quantity = dto.quantity;
    if (dto.totalCost !== undefined) purchase.totalCost = String(dto.totalCost);
    return this.repo.save(purchase);
  }

  async remove(id: string, salonId: string): Promise<void> {
    const purchase = await this.findOne(id, salonId);
    await this.repo.remove(purchase);
  }

  async getTotalCostByDateRange(salonId: string, from: Date, to: Date): Promise<number> {
    const result = await this.repo
      .createQueryBuilder('purchase')
      .select('COALESCE(SUM(CAST(purchase.total_cost AS DECIMAL)), 0)', 'total')
      .where('purchase.salon_id = :salonId', { salonId })
      .andWhere('purchase.created_at BETWEEN :from AND :to', { from, to })
      .getRawOne<{ total: string }>();
    return parseFloat(result?.total ?? '0');
  }

  async getTodayTotal(salonId: string): Promise<number> {
    const now = new Date();
    return this.getTotalCostByDateRange(salonId, startOfDay(now), endOfDay(now));
  }
}
