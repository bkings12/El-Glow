import { IsString, IsOptional, IsNumber, Min } from 'class-validator';

export class UpdateExpenseDto {
  @IsString()
  @IsOptional()
  category?: string;

  @IsNumber()
  @Min(0)
  @IsOptional()
  amount?: number;

  @IsString()
  @IsOptional()
  paymentMethod?: string;

  @IsString()
  @IsOptional()
  description?: string;
}
