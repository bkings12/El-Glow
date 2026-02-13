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
import { ExpensesService } from './expenses.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { SalonId } from '../common/decorators/salon-id.decorator';
import { CreateExpenseDto } from './dto/create-expense.dto';
import { UpdateExpenseDto } from './dto/update-expense.dto';

@Controller('expenses')
@UseGuards(JwtAuthGuard)
export class ExpensesController {
  constructor(private expenses: ExpensesService) {}

  @Post()
  create(@SalonId() salonId: string, @Body() dto: CreateExpenseDto) {
    return this.expenses.create(salonId, dto);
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
    return this.expenses.findAllBySalon(salonId, fromDate, toDate, take, skip);
  }

  @Get(':id')
  findOne(@Param('id') id: string, @SalonId() salonId: string) {
    return this.expenses.findOne(id, salonId);
  }

  @Patch(':id')
  update(
    @Param('id') id: string,
    @SalonId() salonId: string,
    @Body() dto: UpdateExpenseDto,
  ) {
    return this.expenses.update(id, salonId, dto);
  }

  @Delete(':id')
  remove(@Param('id') id: string, @SalonId() salonId: string) {
    return this.expenses.remove(id, salonId);
  }
}
