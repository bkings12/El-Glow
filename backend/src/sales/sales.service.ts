import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Sale, PaymentMethod, PaymentStatus } from '../entities/sale.entity';
import { CreateSaleDto } from './dto/create-sale.dto';
import { startOfDay, endOfDay } from 'date-fns';
import { MpesaService } from '../mpesa/mpesa.service';

@Injectable()
export class SalesService {
  constructor(
    @InjectRepository(Sale) private repo: Repository<Sale>,
    private mpesaService: MpesaService,
  ) {}

  async create(
    salonId: string,
    dto: CreateSaleDto,
    paymentMethod: PaymentMethod = PaymentMethod.CASH,
    paymentStatus: PaymentStatus = PaymentStatus.PAID,
    customerPhone?: string,
  ): Promise<Sale> {
    const method = paymentMethod ?? dto.paymentMethod ?? PaymentMethod.CASH;
    const sale = this.repo.create({
      salonId,
      serviceId: dto.serviceId ?? null,
      amount: String(dto.amount),
      paymentMethod: method,
      paymentStatus,
      customerPhone: customerPhone ?? null,
    });
    return this.repo.save(sale);
  }

  async findAllBySalon(
    salonId: string,
    from?: Date,
    to?: Date,
    take = 20,
    skip = 0,
  ): Promise<{ items: Sale[]; total: number }> {
    const countQb = this.repo
      .createQueryBuilder('sale')
      .where('sale.salon_id = :salonId', { salonId });
    if (from) countQb.andWhere('sale.created_at >= :from', { from });
    if (to) countQb.andWhere('sale.created_at <= :to', { to });
    const total = await countQb.getCount();

    const itemsQb = this.repo
      .createQueryBuilder('sale')
      .leftJoinAndSelect('sale.service', 'service')
      .where('sale.salon_id = :salonId', { salonId })
      .orderBy('sale.createdAt', 'DESC')
      .take(take)
      .skip(skip);
    if (from) itemsQb.andWhere('sale.created_at >= :from', { from });
    if (to) itemsQb.andWhere('sale.created_at <= :to', { to });
    const items = await itemsQb.getMany();

    return { items, total };
  }

  async findOne(id: string, salonId: string): Promise<Sale> {
    const sale = await this.repo.findOne({
      where: { id, salonId },
      relations: ['service'],
    });
    if (!sale) throw new NotFoundException('Sale not found');
    return sale;
  }

  async updatePaymentStatus(
    id: string,
    salonId: string,
    paymentStatus: PaymentStatus,
  ): Promise<Sale> {
    const sale = await this.findOne(id, salonId);
    sale.paymentStatus = paymentStatus;
    return this.repo.save(sale);
  }

  async getPaidAmountByDateRange(
    salonId: string,
    from: Date,
    to: Date,
  ): Promise<number> {
    const result = await this.repo
      .createQueryBuilder('sale')
      .select('COALESCE(SUM(CAST(sale.amount AS DECIMAL)), 0)', 'total')
      .where('sale.salon_id = :salonId', { salonId })
      .andWhere('sale.payment_status = :status', { status: PaymentStatus.PAID })
      .andWhere('sale.created_at BETWEEN :from AND :to', { from, to })
      .getRawOne<{ total: string }>();
    return parseFloat(result?.total ?? '0');
  }

  async getTodayPaidTotal(salonId: string): Promise<number> {
    const now = new Date();
    return this.getPaidAmountByDateRange(
      salonId,
      startOfDay(now),
      endOfDay(now),
    );
  }

  async createMpesaSale(
    salonId: string,
    dto: { amount: number; phone: string; serviceId?: string },
  ) {
    return this.mpesaService.initiateStkPush(
      salonId,
      dto.phone,
      dto.amount,
      dto.serviceId,
    );
  }
}
