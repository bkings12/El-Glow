import { MigrationInterface, QueryRunner } from 'typeorm';

export class ExpenseAndPurchaseCategories1739400000000 implements MigrationInterface {
  name = 'ExpenseAndPurchaseCategories1739400000000';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      CREATE TABLE "expense_categories" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "salon_id" uuid NOT NULL,
        "name" character varying NOT NULL,
        CONSTRAINT "PK_expense_categories" PRIMARY KEY ("id")
      );
    `);
    await queryRunner.query(`
      CREATE TABLE "purchase_categories" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "salon_id" uuid NOT NULL,
        "name" character varying NOT NULL,
        CONSTRAINT "PK_purchase_categories" PRIMARY KEY ("id")
      );
    `);
    await queryRunner.query(`
      ALTER TABLE "expense_categories" ADD CONSTRAINT "FK_expense_categories_salon" FOREIGN KEY ("salon_id") REFERENCES "salons"("id") ON DELETE CASCADE;
    `);
    await queryRunner.query(`
      ALTER TABLE "purchase_categories" ADD CONSTRAINT "FK_purchase_categories_salon" FOREIGN KEY ("salon_id") REFERENCES "salons"("id") ON DELETE CASCADE;
    `);
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`ALTER TABLE "purchase_categories" DROP CONSTRAINT "FK_purchase_categories_salon";`);
    await queryRunner.query(`ALTER TABLE "expense_categories" DROP CONSTRAINT "FK_expense_categories_salon";`);
    await queryRunner.query(`DROP TABLE "purchase_categories";`);
    await queryRunner.query(`DROP TABLE "expense_categories";`);
  }
}
