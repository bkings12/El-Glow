import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { PurchaseCategory } from '../entities/purchase-category.entity';

@Injectable()
export class PurchaseCategoriesService {
  constructor(
    @InjectRepository(PurchaseCategory) private repo: Repository<PurchaseCategory>,
  ) {}

  async create(salonId: string, name: string): Promise<PurchaseCategory> {
    const cat = this.repo.create({ salonId, name });
    return this.repo.save(cat);
  }

  async findAllBySalon(salonId: string): Promise<PurchaseCategory[]> {
    return this.repo.find({
      where: { salonId },
      order: { name: 'ASC' },
    });
  }

  async update(id: string, salonId: string, name: string): Promise<PurchaseCategory> {
    const cat = await this.repo.findOne({ where: { id, salonId } });
    if (!cat) throw new NotFoundException('Category not found');
    cat.name = name;
    return this.repo.save(cat);
  }

  async remove(id: string, salonId: string): Promise<void> {
    const cat = await this.repo.findOne({ where: { id, salonId } });
    if (!cat) throw new NotFoundException('Category not found');
    await this.repo.remove(cat);
  }
}
