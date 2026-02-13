import { Controller, Get, UseGuards } from '@nestjs/common';
import { SalonsService } from './salons.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { SalonId } from '../common/decorators/salon-id.decorator';

@Controller('salons')
@UseGuards(JwtAuthGuard)
export class SalonsController {
  constructor(private salons: SalonsService) {}

  @Get('me')
  getMySalon(@SalonId() salonId: string) {
    return this.salons.getMySalon(salonId);
  }
}
