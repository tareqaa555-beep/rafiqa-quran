import {
  BadRequestException,
  Body,
  Controller,
  Get,
  Injectable,
  Module,
  NotFoundException,
  Param,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';
import { NotificationsModule, NotificationsService } from '../notifications/notifications.module';

const MAX_B64 = 6 * 1024 * 1024; // ~6MB of base64 audio

@Injectable()
export class RecordingsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifications: NotificationsService,
  ) {}

  async create(userId: string, body: any) {
    const data = String(body.audio || '');
    if (!data.startsWith('data:audio')) throw new BadRequestException('الملف ليس تسجيلاً صوتياً');
    if (data.length > MAX_B64) throw new BadRequestException('التسجيل طويل جداً، اجعليه أقصر من ثلاث دقائق');
    const recording = await this.prisma.recording.create({
      data: {
        userId,
        sessionId: body.sessionId || null,
        url: data,
        durationSec: Number(body.durationSec || 0),
        surahFrom: Number(body.sura || 1),
        ayahFrom: Number(body.ayahFrom || 1),
        ayahTo: Number(body.ayahTo || body.ayahFrom || 1),
      },
    });
    if (body.requestId) {
      const request = await this.prisma.recitationRequest.findUnique({ where: { id: body.requestId } });
      if (request && request.partnerId && request.partnerId !== userId) {
        await this.notifications
          .notify({
            userId: request.partnerId,
            category: 'recitation',
            type: 'RECORDING_RECEIVED',
            title: 'وصل تسجيل تسميع',
            body: 'رفيقتك أرسلت تسجيلاً ينتظر ملاحظتك.',
            dedupeKey: 'rec:' + recording.id,
          })
          .catch(() => undefined);
      }
    }
    return recording;
  }

  mine(userId: string) {
    return this.prisma.recording.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 30,
      select: { id: true, surahFrom: true, ayahFrom: true, ayahTo: true, durationSec: true, reviewNotes: true, createdAt: true },
    });
  }

  /** Recordings waiting for this member's review as a partner. */
  async toReview(userId: string) {
    const requests = await this.prisma.recitationRequest.findMany({
      where: { partnerId: userId },
      select: { ownerId: true },
    });
    const owners = Array.from(new Set(requests.map((r) => r.ownerId)));
    if (!owners.length) return [];
    return this.prisma.recording.findMany({
      where: { userId: { in: owners }, reviewNotes: null },
      orderBy: { createdAt: 'desc' },
      take: 20,
      select: { id: true, userId: true, surahFrom: true, ayahFrom: true, ayahTo: true, durationSec: true, createdAt: true, url: true },
    });
  }

  async addNotes(userId: string, id: string, notes: string) {
    const rec = await this.prisma.recording.findUnique({ where: { id } });
    if (!rec) throw new NotFoundException('التسجيل غير موجود');
    const updated = await this.prisma.recording.update({ where: { id }, data: { reviewNotes: notes } });
    await this.notifications
      .notify({
        userId: rec.userId,
        category: 'recitation',
        type: 'RECORDING_REVIEWED',
        title: 'وصلت ملاحظة على تسميعك',
        body: 'افتحي تسجيلك واقرئي ملاحظة رفيقتك.',
        dedupeKey: 'rev:' + id + ':' + userId,
      })
      .catch(() => undefined);
    return updated;
  }

  async get(id: string) {
    const rec = await this.prisma.recording.findUnique({ where: { id } });
    if (!rec) throw new NotFoundException('التسجيل غير موجود');
    return rec;
  }
}

@Controller('recordings')
@UseGuards(JwtGuard)
export class RecordingsController {
  constructor(private readonly service: RecordingsService) {}

  @Post()
  create(@Req() req: any, @Body() body: any) {
    return this.service.create(req.user.id, body);
  }

  @Get('mine')
  mine(@Req() req: any) {
    return this.service.mine(req.user.id);
  }

  @Get('to-review')
  toReview(@Req() req: any) {
    return this.service.toReview(req.user.id);
  }

  @Get(':id')
  get(@Param('id') id: string) {
    return this.service.get(id);
  }

  @Post(':id/notes')
  notes(@Param('id') id: string, @Req() req: any, @Body() body: { notes: string }) {
    return this.service.addNotes(req.user.id, id, String(body.notes || ''));
  }
}

@Module({
  imports: [PrismaModule, NotificationsModule],
  controllers: [RecordingsController],
  providers: [RecordingsService],
})
export class RecordingsModule {}
