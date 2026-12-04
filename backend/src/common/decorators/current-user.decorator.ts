import { createParamDecorator, ExecutionContext } from '@nestjs/common';

/** Shape attached to the request by JwtGuard. */
export interface AuthUser {
  id: string;
  phone: string;
  role: string;
}

/**
 * Usage: `me(@CurrentUser() user: AuthUser)`
 * Only meaningful on routes protected by JwtGuard.
 */
export const CurrentUser = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): AuthUser =>
    ctx.switchToHttp().getRequest<{ user: AuthUser }>().user,
);
