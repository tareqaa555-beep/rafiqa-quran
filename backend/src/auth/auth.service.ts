import {
  Injectable,
  Logger,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { User } from '@prisma/client';
import * as bcrypt from 'bcrypt';
import { randomInt } from 'crypto';
import { PrismaService } from '../prisma/prisma.service';

const OTP_TTL_MS = 5 * 60 * 1000; // 5 minutes

export interface RequestOtpResult {
  sent: boolean;
  devCode?: string;
}

export interface VerifyOtpResult {
  token: string;
  user: User;
}

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwtService: JwtService,
    private readonly config: ConfigService,
  ) {}

  /**
   * Creates a 6-digit code, stores only its bcrypt hash and expires it after
   * 5 minutes. The plain code is returned exclusively when OTP_DEV_MODE=true.
   * TODO: plug the SMS gateway here (Yemeni operators / Twilio) — the provider
   * call must stay server-side.
   */
  async requestOtp(phone: string): Promise<RequestOtpResult> {
    const code = this.generateCode();
    const codeHash = await bcrypt.hash(code, 10);
    const expiresAt = new Date(Date.now() + OTP_TTL_MS);

    // Invalidate older live codes so only the newest one works.
    await this.prisma.otpCode.updateMany({
      where: { phone, consumed: false },
      data: { consumed: true },
    });

    await this.prisma.otpCode.create({
      data: { phone, codeHash, expiresAt },
    });

    const devMode = this.isDevMode();
    if (devMode) {
      this.logger.log(`OTP for ${phone}: ${code} (dev mode)`);
      return { sent: true, devCode: code };
    }

    this.logger.log(`OTP issued for ${phone}`);
    return { sent: true };
  }

  /**
   * Verifies the newest live code for the phone, marks it consumed and returns
   * a JWT. The user row is created on first successful verification.
   */
  async verifyOtp(phone: string, code: string): Promise<VerifyOtpResult> {
    // The owner's account is promoted to ADMIN so the content panel is reachable.
    if (process.env.ADMIN_PHONE) {
      const digits = phone.replace(/\D/g, '');
      const admin = process.env.ADMIN_PHONE.replace(/\D/g, '');
      if (digits.endsWith(admin.slice(-9))) {
        await this.prisma.user.updateMany({ where: { phone }, data: { role: 'ADMIN' } });
      }
    }

    const otp = await this.prisma.otpCode.findFirst({
      where: {
        phone,
        consumed: false,
        expiresAt: { gt: new Date() },
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!otp) {
      throw new UnauthorizedException('No active code for this phone, request a new one');
    }

    const valid = await bcrypt.compare(code, otp.codeHash);
    if (!valid) {
      throw new UnauthorizedException('Invalid code');
    }

    await this.prisma.otpCode.update({
      where: { id: otp.id },
      data: { consumed: true },
    });

    let user = await this.prisma.user.findUnique({ where: { phone } });
    if (!user) {
      user = await this.prisma.user.create({
        data: { phone, verified: true },
      });
    } else if (!user.verified) {
      user = await this.prisma.user.update({
        where: { id: user.id },
        data: { verified: true },
      });
    }

    const token = await this.jwtService.signAsync({
      sub: user.id,
      phone: user.phone,
      role: user.role,
    });

    return { token, user };
  }

  /** Current user for GET /api/auth/me. */
  async me(userId: string): Promise<User> {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new UnauthorizedException('User no longer exists');
    }
    return user;
  }

  private generateCode(): string {
    return randomInt(0, 1_000_000).toString().padStart(6, '0');
  }

  private isDevMode(): boolean {
    return this.config.get<string>('OTP_DEV_MODE') === 'true';
  }
}
