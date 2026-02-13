import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { PurchaseCategory } from '../entities/purchase-category.entity';
import { PurchaseCategoriesController } from './purchase-categories.controller';
import { PurchaseCategoriesService } from './purchase-categories.service';

@Module({
  imports: [TypeOrmModule.forFeature([PurchaseCategory])],
  controllers: [PurchaseCategoriesController],
  providers: [PurchaseCategoriesService],
  exports: [PurchaseCategoriesService],
})
export class PurchaseCategoriesModule {}
