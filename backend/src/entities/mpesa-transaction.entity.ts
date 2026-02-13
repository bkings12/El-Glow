import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  CreateDateColumn,
  OneToOne,
  JoinColumn,
} from 'typeorm';
import { Sale } from './sale.entity';

export enum MpesaTransactionStatus {
  PENDING = 'pending',
  SUCCESS = 'success',
  FAILED = 'failed',
}

@Entity('mpesa_transactions')
export class MpesaTransaction {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ type: 'varchar' })
  phone: string;

  @Column({ type: 'decimal', precision: 12, scale: 2 })
  amount: string;

  @Column({ name: 'checkout_request_id', type: 'varchar', unique: true })
  checkoutRequestId: string;

  @Column({ name: 'merchant_request_id', type: 'varchar', nullable: true })
  merchantRequestId: string | null;

  @Column({ name: 'receipt_number', type: 'varchar', nullable: true })
  receiptNumber: string | null;

  @Column({
    type: 'enum',
    enum: MpesaTransactionStatus,
    default: MpesaTransactionStatus.PENDING,
  })
  status: MpesaTransactionStatus;

  @Column({ name: 'sale_id', type: 'uuid', nullable: true, unique: true })
  saleId: string | null;

  @Column({ name: 'raw_callback', type: 'jsonb', nullable: true })
  rawCallback: Record<string, unknown> | null;

  @CreateDateColumn({ name: 'created_at' })
  createdAt: Date;

  @OneToOne(() => Sale, (s) => s.mpesaTransaction, { onDelete: 'SET NULL' })
  @JoinColumn({ name: 'sale_id' })
  sale: Sale | null;
}
