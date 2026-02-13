import { MigrationInterface, QueryRunner } from 'typeorm';

export class AddPochiLaBiasharaPaymentMethod1739500000000 implements MigrationInterface {
  name = 'AddPochiLaBiasharaPaymentMethod1739500000000';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`
      ALTER TYPE "sales_payment_method_enum" ADD VALUE IF NOT EXISTS 'pochi_la_biashara';
    `);
  }

  public async down(): Promise<void> {
    // PostgreSQL does not support removing an enum value easily; leave as-is.
  }
}
