import { IsString, IsNotEmpty, IsNumber, Min } from 'class-validator';

export class CreatePurchaseDto {
  @IsString()
  @IsNotEmpty()
  item: string;

  @IsNumber()
  @Min(1)
  quantity: number;

  @IsNumber()
  @Min(0)
  totalCost: number;
}
