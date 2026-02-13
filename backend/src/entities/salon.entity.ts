import {
  Entity,
  PrimaryGeneratedColumn,
  Column,
  CreateDateColumn,
  OneToMany,
  ManyToOne,
  JoinColumn,
} from 'typeorm';
import { User } from './user.entity';
import { Service } from './service.entity';
import { Sale } from './sale.entity';
import { Expense } from './expense.entity';
import { Purchase } from './purchase.entity';

@Entity('salons')
export class Salon {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column()
  name: string;

  @Column({ name: 'owner_id' })
  ownerId: string;

  @CreateDateColumn({ name: 'created_at' })
  createdAt: Date;

  @ManyToOne(() => User, { onDelete: 'CASCADE' })
  @JoinColumn({ name: 'owner_id' })
  owner: User;

  @OneToMany(() => User, (u) => u.salon)
  users: User[];

  @OneToMany(() => Service, (s) => s.salon)
  services: Service[];

  @OneToMany(() => Sale, (s) => s.salon)
  sales: Sale[];

  @OneToMany(() => Expense, (e) => e.salon)
  expenses: Expense[];

  @OneToMany(() => Purchase, (p) => p.salon)
  purchases: Purchase[];
}
