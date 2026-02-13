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
import { PurchaseCategoriesService } from './purchase-categories.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { SalonId } from '../common/decorators/salon-id.decorator';

@Controller('purchase-categories')
@UseGuards(JwtAuthGuard)
export class PurchaseCategoriesController {
  constructor(private service: PurchaseCategoriesService) {}

  @Post()
  create(@SalonId() salonId: string, @Body() body: { name: string }) {
    return this.service.create(salonId, body.name);
  }

  @Get()
  findAll(@SalonId() salonId: string) {
    return this.service.findAllBySalon(salonId);
  }

  @Patch(':id')
  update(
    @Param('id') id: string,
    @SalonId() salonId: string,
    @Body() body: { name: string },
  ) {
    return this.service.update(id, salonId, body.name);
  }

  @Delete(':id')
  remove(@Param('id') id: string, @SalonId() salonId: string) {
    return this.service.remove(id, salonId);
  }
}
