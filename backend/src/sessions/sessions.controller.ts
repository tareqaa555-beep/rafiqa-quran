import { Body, Controller, Param, Post, UseGuards } from '@nestjs/common';
import { JwtGuard } from '../auth/jwt-auth.guard';
import { AuthUser, CurrentUser } from '../common/decorators/current-user.decorator';
import { EndSessionDto } from './dto/end-session.dto';
import { StartSessionDto } from './dto/start-session.dto';
import {
  SessionWithContext,
  SessionsService,
  StartSessionResult,
} from './sessions.service';

@UseGuards(JwtGuard)
@Controller('sessions')
export class SessionsController {
  constructor(private readonly sessionsService: SessionsService) {}

  /** POST /api/sessions/start — returns room name + placeholder token */
  @Post('start')
  start(
    @CurrentUser() user: AuthUser,
    @Body() dto: StartSessionDto,
  ): Promise<StartSessionResult> {
    return this.sessionsService.start(user.id, dto);
  }

  /** POST /api/sessions/:id/end */
  @Post(':id/end')
  end(
    @CurrentUser() user: AuthUser,
    @Param('id') id: string,
    @Body() dto: EndSessionDto,
  ): Promise<SessionWithContext> {
    return this.sessionsService.end(id, user.id, dto);
  }
}
