import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Salon } from '../entities/salon.entity';

@Injectable()
export class SalonsService {
  constructor(@InjectRepository(Salon) private repo: Repository<Salon>) {}

  async findOneById(id: string, salonId: string): Promise<Salon> {
    const salon = await this.repo.findOne({
      where: { id: salonId },
      relations: ['owner'],
    });
    if (!salon) throw new NotFoundException('Salon not found');
    if (salon.id !== salonId) throw new NotFoundException('Salon not found');
    return salon;
  }

  async getMySalon(salonId: string): Promise<{ id: string; name: string }> {
    const salon = await this.repo.findOne({ where: { id: salonId } });
    if (!salon) throw new NotFoundException('Salon not found');
    return { id: salon.id, name: salon.name };
  }
}
