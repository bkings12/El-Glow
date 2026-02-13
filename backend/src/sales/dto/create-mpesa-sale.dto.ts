import { IsNumber, Min, IsOptional, IsUUID, IsString, Matches } from 'class-validator';

export class CreateMpesaSaleDto {
  @IsNumber()
  @Min(1)
  amount: number;

  @IsString()
  @Matches(/^(\+?254|0)[17]\d{8}$/, {
    message: 'Phone must be a valid Kenyan number (e.g. 254712345678)',
  })
  phone: string;

  @IsUUID()
  @IsOptional()
  serviceId?: string;
}
