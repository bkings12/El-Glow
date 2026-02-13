import { IsString, IsOptional, IsNumber, Min } from 'class-validator';

export class UpdatePurchaseDto {
  @IsString()
  @IsOptional()
  item?: string;

  @IsNumber()
  @Min(1)
  @IsOptional()
  quantity?: number;

  @IsNumber()
  @Min(0)
  @IsOptional()
  totalCost?: number;
}
