import { CanActivate, ExecutionContext, Injectable, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import type { Request } from 'express';
import type { AuthUser } from '../common/decorators/current-user.decorator';

/** Payload signed at login. */
export interface JwtPayload {
  sub: string;
  phone: string;
  role: string;
}

type AuthedRequest = Request & { user?: AuthUser };

/**
 * Verifies the `Authorization: Bearer <token>` header and attaches the user
 * ({ id, phone, role }) to the request.
 */
@Injectable()
export class JwtGuard implements CanActivate {
  constructor(private readonly jwtService: JwtService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<AuthedRequest>();
    const token = this.extractToken(request);

    if (!token) {
      throw new UnauthorizedException('Missing bearer token');
    }

    try {
      const payload = await this.jwtService.verifyAsync<JwtPayload>(token);
      if (!payload.sub) {
        throw new UnauthorizedException('Malformed token');
      }
      request.user = { id: payload.sub, phone: payload.phone, role: payload.role };
    } catch {
      throw new UnauthorizedException('Invalid or expired token');
    }

    return true;
  }

  private extractToken(request: AuthedRequest): string | undefined {
    const header = request.headers.authorization;
    if (!header) return undefined;
    const [type, token] = header.split(' ');
    return type === 'Bearer' && token ? token : undefined;
  }
}
