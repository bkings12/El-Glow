import { Injectable, UnauthorizedException, ConflictException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import * as bcrypt from 'bcrypt';
import { User, UserRole } from '../entities/user.entity';
import { Salon } from '../entities/salon.entity';
import { LoginDto } from './dto/login.dto';
import { RegisterDto } from './dto/register.dto';

@Injectable()
export class AuthService {
  constructor(
    @InjectRepository(User) private userRepo: Repository<User>,
    @InjectRepository(Salon) private salonRepo: Repository<Salon>,
    private jwt: JwtService,
  ) {}

  async register(dto: RegisterDto) {
    const existing = await this.userRepo.findOne({ where: { phone: dto.phone } });
    if (existing) throw new ConflictException('Phone already registered');

    const salon = this.salonRepo.create({ name: dto.salonName });
    await this.salonRepo.save(salon);

    const hash = await bcrypt.hash(dto.password, 10);
    const user = this.userRepo.create({
      salonId: salon.id,
      role: UserRole.OWNER,
      phone: dto.phone,
      email: dto.email ?? null,
      passwordHash: hash,
    });
    await this.userRepo.save(user);

    salon.ownerId = user.id;
    await this.salonRepo.save(salon);

    return this.issueToken(user);
  }

  async login(dto: LoginDto) {
    const user = await this.userRepo.findOne({
      where: { phone: dto.phone },
      select: ['id', 'salonId', 'role', 'phone', 'email', 'passwordHash'],
    });
    if (!user) throw new UnauthorizedException('Invalid credentials');

    const ok = await bcrypt.compare(dto.password, user.passwordHash);
    if (!ok) throw new UnauthorizedException('Invalid credentials');

    return this.issueToken(user);
  }

  private issueToken(user: Pick<User, 'id' | 'salonId' | 'role' | 'phone'>) {
    const payload = { sub: user.id, salonId: user.salonId, role: user.role, phone: user.phone };
    const accessToken = this.jwt.sign(payload);
    return {
      accessToken,
      user: {
        id: user.id,
        salonId: user.salonId,
        role: user.role,
        phone: user.phone,
      },
    };
  }
}
