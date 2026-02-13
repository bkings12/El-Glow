import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Body,
  Param,
  Query,
  UseGuards,
} from '@nestjs/common';
import { PurchasesService } from './purchases.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { SalonId } from '../common/decorators/salon-id.decorator';
import { CreatePurchaseDto } from './dto/create-purchase.dto';
import { UpdatePurchaseDto } from './dto/update-purchase.dto';

@Controller('purchases')
@UseGuards(JwtAuthGuard)
export class PurchasesController {
  constructor(private purchases: PurchasesService) {}

  @Post()
  create(@SalonId() salonId: string, @Body() dto: CreatePurchaseDto) {
    return this.purchases.create(salonId, dto);
  }

  @Get()
  findAll(
    @SalonId() salonId: string,
    @Query('from') from?: string,
    @Query('to') to?: string,
    @Query('limit') limit?: string,
    @Query('offset') offset?: string,
  ) {
    const fromDate = from ? new Date(from) : undefined;
    const toDate = to ? new Date(to) : undefined;
    const take = limit != null ? Math.min(parseInt(limit, 10) || 20, 100) : 20;
    const skip = offset != null ? Math.max(0, parseInt(offset, 10)) : 0;
    return this.purchases.findAllBySalon(salonId, fromDate, toDate, take, skip);
  }

  @Get(':id')
  findOne(@Param('id') id: string, @SalonId() salonId: string) {
    return this.purchases.findOne(id, salonId);
  }

  @Patch(':id')
  update(
    @Param('id') id: string,
    @SalonId() salonId: string,
    @Body() dto: UpdatePurchaseDto,
  ) {
    return this.purchases.update(id, salonId, dto);
  }

  @Delete(':id')
  remove(@Param('id') id: string, @SalonId() salonId: string) {
    return this.purchases.remove(id, salonId);
  }
}
