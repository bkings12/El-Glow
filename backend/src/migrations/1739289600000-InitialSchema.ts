import { MigrationInterface, QueryRunner } from 'typeorm';

export class InitialSchema1739289600000 implements MigrationInterface {
  name = 'InitialSchema1739289600000';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`CREATE EXTENSION IF NOT EXISTS "uuid-ossp";`);
    await queryRunner.query(`
      CREATE TYPE "users_role_enum" AS ENUM('owner', 'staff');
    `);
    await queryRunner.query(`
      CREATE TABLE "salons" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "name" character varying NOT NULL,
        "owner_id" uuid,
        "created_at" TIMESTAMP NOT NULL DEFAULT now(),
        CONSTRAINT "PK_salons" PRIMARY KEY ("id")
      );
    `);
    await queryRunner.query(`
      CREATE TABLE "users" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "salon_id" uuid NOT NULL,
        "role" "users_role_enum" NOT NULL DEFAULT 'staff',
        "phone" character varying NOT NULL,
        "email" character varying,
        "passwordHash" character varying NOT NULL,
        "created_at" TIMESTAMP NOT NULL DEFAULT now(),
        CONSTRAINT "PK_users" PRIMARY KEY ("id")
      );
    `);
    await queryRunner.query(`
      CREATE TABLE "services" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "salon_id" uuid NOT NULL,
        "name" character varying NOT NULL,
        "price" decimal(12,2) NOT NULL,
        CONSTRAINT "PK_services" PRIMARY KEY ("id")
      );
    `);
    await queryRunner.query(`
      CREATE TYPE "sales_payment_method_enum" AS ENUM('cash', 'mpesa', 'card');
    `);
    await queryRunner.query(`
      CREATE TYPE "sales_payment_status_enum" AS ENUM('pending', 'paid', 'failed');
    `);
    await queryRunner.query(`
      CREATE TABLE "sales" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "salon_id" uuid NOT NULL,
        "service_id" uuid,
        "amount" decimal(12,2) NOT NULL,
        "payment_method" "sales_payment_method_enum" NOT NULL,
        "payment_status" "sales_payment_status_enum" NOT NULL DEFAULT 'pending',
        "customer_phone" character varying,
        "created_at" TIMESTAMP NOT NULL DEFAULT now(),
        CONSTRAINT "PK_sales" PRIMARY KEY ("id")
      );
    `);
    await queryRunner.query(`
      CREATE TABLE "expenses" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "salon_id" uuid NOT NULL,
        "category" character varying NOT NULL,
        "amount" decimal(12,2) NOT NULL,
        "payment_method" character varying(50) NOT NULL,
        "description" character varying,
        "created_at" TIMESTAMP NOT NULL DEFAULT now(),
        CONSTRAINT "PK_expenses" PRIMARY KEY ("id")
      );
    `);
    await queryRunner.query(`
      CREATE TABLE "purchases" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "salon_id" uuid NOT NULL,
        "item" character varying NOT NULL,
        "quantity" integer NOT NULL DEFAULT 1,
        "total_cost" decimal(12,2) NOT NULL,
        "created_at" TIMESTAMP NOT NULL DEFAULT now(),
        CONSTRAINT "PK_purchases" PRIMARY KEY ("id")
      );
    `);
    await queryRunner.query(`
      CREATE TYPE "mpesa_transactions_status_enum" AS ENUM('pending', 'success', 'failed');
    `);
    await queryRunner.query(`
      CREATE TABLE "mpesa_transactions" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "phone" character varying NOT NULL,
        "amount" decimal(12,2) NOT NULL,
        "checkout_request_id" character varying NOT NULL,
        "merchant_request_id" character varying,
        "receipt_number" character varying,
        "status" "mpesa_transactions_status_enum" NOT NULL DEFAULT 'pending',
        "sale_id" uuid,
        "raw_callback" jsonb,
        "created_at" TIMESTAMP NOT NULL DEFAULT now(),
        CONSTRAINT "PK_mpesa_transactions" PRIMARY KEY ("id"),
        CONSTRAINT "UQ_mpesa_checkout" UNIQUE ("checkout_request_id"),
        CONSTRAINT "UQ_mpesa_sale" UNIQUE ("sale_id")
      );
    `);
    await queryRunner.query(`
      CREATE TABLE "sms_logs" (
        "id" uuid NOT NULL DEFAULT uuid_generate_v4(),
        "phone" character varying NOT NULL,
        "message" text NOT NULL,
        "status" character varying(50) NOT NULL DEFAULT 'pending',
        "provider_response" jsonb,
        "sent_at" TIMESTAMP NOT NULL DEFAULT now(),
        CONSTRAINT "PK_sms_logs" PRIMARY KEY ("id")
      );
    `);
    await queryRunner.query(`
      ALTER TABLE "users" ADD CONSTRAINT "FK_users_salon" FOREIGN KEY ("salon_id") REFERENCES "salons"("id") ON DELETE CASCADE;
    `);
    await queryRunner.query(`
      ALTER TABLE "salons" ADD CONSTRAINT "FK_salons_owner" FOREIGN KEY ("owner_id") REFERENCES "users"("id") ON DELETE CASCADE;
    `);
    await queryRunner.query(`
      ALTER TABLE "services" ADD CONSTRAINT "FK_services_salon" FOREIGN KEY ("salon_id") REFERENCES "salons"("id") ON DELETE CASCADE;
    `);
    await queryRunner.query(`
      ALTER TABLE "sales" ADD CONSTRAINT "FK_sales_salon" FOREIGN KEY ("salon_id") REFERENCES "salons"("id") ON DELETE CASCADE;
    `);
    await queryRunner.query(`
      ALTER TABLE "sales" ADD CONSTRAINT "FK_sales_service" FOREIGN KEY ("service_id") REFERENCES "services"("id") ON DELETE SET NULL;
    `);
    await queryRunner.query(`
      ALTER TABLE "expenses" ADD CONSTRAINT "FK_expenses_salon" FOREIGN KEY ("salon_id") REFERENCES "salons"("id") ON DELETE CASCADE;
    `);
    await queryRunner.query(`
      ALTER TABLE "purchases" ADD CONSTRAINT "FK_purchases_salon" FOREIGN KEY ("salon_id") REFERENCES "salons"("id") ON DELETE CASCADE;
    `);
    await queryRunner.query(`
      ALTER TABLE "mpesa_transactions" ADD CONSTRAINT "FK_mpesa_sale" FOREIGN KEY ("sale_id") REFERENCES "sales"("id") ON DELETE SET NULL;
    `);
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`ALTER TABLE "mpesa_transactions" DROP CONSTRAINT "FK_mpesa_sale"`);
    await queryRunner.query(`ALTER TABLE "purchases" DROP CONSTRAINT "FK_purchases_salon"`);
    await queryRunner.query(`ALTER TABLE "expenses" DROP CONSTRAINT "FK_expenses_salon"`);
    await queryRunner.query(`ALTER TABLE "sales" DROP CONSTRAINT "FK_sales_service"`);
    await queryRunner.query(`ALTER TABLE "sales" DROP CONSTRAINT "FK_sales_salon"`);
    await queryRunner.query(`ALTER TABLE "services" DROP CONSTRAINT "FK_services_salon"`);
    await queryRunner.query(`ALTER TABLE "salons" DROP CONSTRAINT "FK_salons_owner"`);
    await queryRunner.query(`ALTER TABLE "users" DROP CONSTRAINT "FK_users_salon"`);
    await queryRunner.query(`DROP TABLE "sms_logs"`);
    await queryRunner.query(`DROP TABLE "mpesa_transactions"`);
    await queryRunner.query(`DROP TYPE "mpesa_transactions_status_enum"`);
    await queryRunner.query(`DROP TABLE "purchases"`);
    await queryRunner.query(`DROP TABLE "expenses"`);
    await queryRunner.query(`DROP TABLE "sales"`);
    await queryRunner.query(`DROP TYPE "sales_payment_status_enum"`);
    await queryRunner.query(`DROP TYPE "sales_payment_method_enum"`);
    await queryRunner.query(`DROP TABLE "services"`);
    await queryRunner.query(`DROP TABLE "salons"`);
    await queryRunner.query(`DROP TABLE "users"`);
    await queryRunner.query(`DROP TYPE "users_role_enum"`);
  }
}
