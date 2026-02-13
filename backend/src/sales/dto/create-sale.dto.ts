import { IsNumber, Min, IsOptional, IsUUID, IsEnum } from 'class-validator';
import { PaymentMethod } from '../../entities/sale.entity';

export class CreateSaleDto {
  @IsNumber()
  @Min(0)
  amount: number;

  @IsUUID()
  @IsOptional()
  serviceId?: string;

  @IsEnum(PaymentMethod)
  @IsOptional()
  paymentMethod?: PaymentMethod;
}
