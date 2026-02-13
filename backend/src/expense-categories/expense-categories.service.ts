import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { ExpenseCategory } from '../entities/expense-category.entity';

@Injectable()
export class ExpenseCategoriesService {
  constructor(
    @InjectRepository(ExpenseCategory) private repo: Repository<ExpenseCategory>,
  ) {}

  async create(salonId: string, name: string): Promise<ExpenseCategory> {
    const cat = this.repo.create({ salonId, name });
    return this.repo.save(cat);
  }

  async findAllBySalon(salonId: string): Promise<ExpenseCategory[]> {
    return this.repo.find({
      where: { salonId },
      order: { name: 'ASC' },
    });
  }

  async update(id: string, salonId: string, name: string): Promise<ExpenseCategory> {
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
