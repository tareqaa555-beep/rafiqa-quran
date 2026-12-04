import {
  Body,
  Controller,
  Get,
  Injectable,
  Module,
  Param,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';

/**
 * Signalling for a one-to-one audio/video meeting between two members.
 * The call itself is peer to peer (WebRTC); only the offers, answers and
 * ICE candidates travel through here, and they are deleted once delivered.
 */
@Injectable()
export class RtcService {
  constructor(private readonly prisma: PrismaService) {}

  async offer(userId: string, sessionId: string, payload: string) {
    const session = await this.prisma.session.findUnique({
      where: { id: sessionId },
      include: { request: true },
    });
    if (!session) throw new Error('الجلسة غير موجودة');
    const participants = [session.request?.ownerId, session.request?.partnerId].filter(Boolean) as string[];
    if (participants.length && !participants.includes(userId)) throw new Error('لست طرفاً في هذه الجلسة');
    await this.prisma.rtcSignal.deleteMany({ where: { sessionId, kind: 'offer' } });
    return this.prisma.rtcSignal.create({ data: { sessionId, fromUserId: userId, kind: 'offer', payload } });
  }

  async signal(userId: string, sessionId: string, kind: string, payload: string) {
    return this.prisma.rtcSignal.create({
      data: { sessionId, fromUserId: userId, kind: kind === 'offer' ? 'offer' : kind === 'answer' ? 'answer' : 'ice', payload },
    });
  }

  /** Signals for this member that came from the other side and were not read yet. */
  async poll(userId: string, sessionId: string) {
    const rows = await this.prisma.rtcSignal.findMany({
      where: { sessionId, fromUserId: { not: userId }, consumedAt: null },
      orderBy: { createdAt: 'asc' },
      take: 50,
    });
    if (rows.length) {
      await this.prisma.rtcSignal.updateMany({
        where: { id: { in: rows.map((r) => r.id) } },
        data: { consumedAt: new Date() },
      });
    }
    return rows.map((r) => ({ kind: r.kind, payload: r.payload }));
  }

  async leave(sessionId: string) {
    await this.prisma.rtcSignal.deleteMany({ where: { sessionId } });
    return { ok: true };
  }
}

@Controller('rtc')
@UseGuards(JwtGuard)
export class RtcController {
  constructor(private readonly service: RtcService) {}

  @Post(':sessionId/signal')
  signal(@Param('sessionId') sessionId: string, @Req() req: any, @Body() body: { kind: string; payload: string }) {
    if (body.kind === 'offer') return this.service.offer(req.user.id, sessionId, body.payload);
    return this.service.signal(req.user.id, sessionId, body.kind, body.payload);
  }

  @Get(':sessionId/signals')
  poll(@Param('sessionId') sessionId: string, @Req() req: any) {
    return this.service.poll(req.user.id, sessionId);
  }

  @Post(':sessionId/leave')
  leave(@Param('sessionId') sessionId: string) {
    return this.service.leave(sessionId);
  }
}

@Module({
  imports: [PrismaModule],
  controllers: [RtcController],
  providers: [RtcService],
})
export class RtcModule {}
