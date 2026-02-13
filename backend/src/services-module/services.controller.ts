import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Body,
  Param,
  UseGuards,
} from '@nestjs/common';
import { ServicesService } from './services.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { SalonId } from '../common/decorators/salon-id.decorator';
import { CreateServiceDto } from './dto/create-service.dto';
import { UpdateServiceDto } from './dto/update-service.dto';

@Controller('services')
@UseGuards(JwtAuthGuard)
export class ServicesController {
  constructor(private services: ServicesService) {}

  @Post()
  create(@SalonId() salonId: string, @Body() dto: CreateServiceDto) {
    return this.services.create(salonId, dto);
  }

  @Get()
  findAll(@SalonId() salonId: string) {
    return this.services.findAllBySalon(salonId);
  }

  @Get(':id')
  findOne(@Param('id') id: string, @SalonId() salonId: string) {
    return this.services.findOne(id, salonId);
  }

  @Patch(':id')
  update(
    @Param('id') id: string,
    @SalonId() salonId: string,
    @Body() dto: UpdateServiceDto,
  ) {
    return this.services.update(id, salonId, dto);
  }

  @Delete(':id')
  remove(@Param('id') id: string, @SalonId() salonId: string) {
    return this.services.remove(id, salonId);
  }
}
