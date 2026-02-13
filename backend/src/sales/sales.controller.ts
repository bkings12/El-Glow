import {
  Controller,
  Get,
  Post,
  Body,
  Param,
  Query,
  UseGuards,
} from '@nestjs/common';
import { SalesService } from './sales.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { SalonId } from '../common/decorators/salon-id.decorator';
import { CreateSaleDto } from './dto/create-sale.dto';
import { CreateMpesaSaleDto } from './dto/create-mpesa-sale.dto';

@Controller('sales')
@UseGuards(JwtAuthGuard)
export class SalesController {
  constructor(private sales: SalesService) {}

  @Post()
  create(@SalonId() salonId: string, @Body() dto: CreateSaleDto) {
    return this.sales.create(salonId, dto, dto.paymentMethod);
  }

  @Post('mpesa')
  createMpesaSale(
    @SalonId() salonId: string,
    @Body() dto: CreateMpesaSaleDto,
  ) {
    return this.sales.createMpesaSale(salonId, {
      amount: dto.amount,
      phone: dto.phone,
      serviceId: dto.serviceId,
    });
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
    return this.sales.findAllBySalon(salonId, fromDate, toDate, take, skip);
  }

  @Get(':id')
  findOne(@Param('id') id: string, @SalonId() salonId: string) {
    return this.sales.findOne(id, salonId);
  }
}
