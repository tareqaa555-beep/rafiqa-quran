import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { User } from '@prisma/client';
import { AuthUser, CurrentUser } from '../common/decorators/current-user.decorator';
import { AuthService, RequestOtpResult, VerifyOtpResult } from './auth.service';
import { RequestOtpDto } from './dto/request-otp.dto';
import { VerifyOtpDto } from './dto/verify-otp.dto';
import { JwtGuard } from './jwt-auth.guard';

@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  /** POST /api/auth/request-otp */
  @Post('request-otp')
  requestOtp(@Body() dto: RequestOtpDto): Promise<RequestOtpResult> {
    return this.authService.requestOtp(dto.phone);
  }

  /** POST /api/auth/verify-otp */
  @Post('verify-otp')
  verifyOtp(@Body() dto: VerifyOtpDto): Promise<VerifyOtpResult> {
    return this.authService.verifyOtp(dto.phone, dto.code);
  }

  /** GET /api/auth/me */
  @UseGuards(JwtGuard)
  @Get('me')
  me(@CurrentUser() user: AuthUser): Promise<User> {
    return this.authService.me(user.id);
  }
}
