import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Service } from '../entities/service.entity';
import { CreateServiceDto } from './dto/create-service.dto';
import { UpdateServiceDto } from './dto/update-service.dto';

@Injectable()
export class ServicesService {
  constructor(@InjectRepository(Service) private repo: Repository<Service>) {}

  async create(salonId: string, dto: CreateServiceDto): Promise<Service> {
    const service = this.repo.create({
      salonId,
      name: dto.name,
      price: String(dto.price),
    });
    return this.repo.save(service);
  }

  async findAllBySalon(salonId: string): Promise<Service[]> {
    return this.repo.find({
      where: { salonId },
      order: { name: 'ASC' },
    });
  }

  async findOne(id: string, salonId: string): Promise<Service> {
    const service = await this.repo.findOne({ where: { id, salonId } });
    if (!service) throw new NotFoundException('Service not found');
    return service;
  }

  async update(id: string, salonId: string, dto: UpdateServiceDto): Promise<Service> {
    const service = await this.findOne(id, salonId);
    if (dto.name !== undefined) service.name = dto.name;
    if (dto.price !== undefined) service.price = String(dto.price);
    return this.repo.save(service);
  }

  async remove(id: string, salonId: string): Promise<void> {
    const service = await this.findOne(id, salonId);
    await this.repo.remove(service);
  }
}
