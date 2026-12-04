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
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { JwtGuard as JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaModule } from '../prisma/prisma.module';
import { ContentSeed } from './content.seed';

/** Content & engagement: daily Quranic content, banners, challenges, in-app messages. */
@Injectable()
export class ContentService {
  constructor(private readonly prisma: PrismaService) {}

  private startOfDay(d = new Date()): Date {
    const x = new Date(d);
    x.setUTCHours(0, 0, 0, 0);
    return x;
  }

  /** Today's Quranic content. Falls back to the latest published day so the section is never empty. */
  async today() {
    const day = this.startOfDay();
    const exact = await this.prisma.dailyContent.findUnique({ where: { day } });
    if (exact && exact.active) return exact;
    return this.prisma.dailyContent.findFirst({
      where: { active: true, day: { lte: day } },
      orderBy: { day: 'desc' },
    });
  }

  async banners(userId?: string) {
    const now = new Date();
    const list = await this.prisma.banner.findMany({
      where: {
        active: true,
        AND: [
          { OR: [{ startAt: null }, { startAt: { lte: now } }] },
          { OR: [{ endAt: null }, { endAt: { gte: now } }] },
        ],
      },
      orderBy: [{ order: 'asc' }, { createdAt: 'desc' }],
    });
    if (list.length) {
      await this.prisma.banner.updateMany({
        where: { id: { in: list.map((b) => b.id) } },
        data: { views: { increment: 1 } },
      });
      await this.prisma.bannerEvent.createMany({
        data: list.map((b) => ({ bannerId: b.id, userId, type: 'VIEW' })),
      });
    }
    return list;
  }

  async trackClick(id: string, userId?: string) {
    const banner = await this.prisma.banner.findUnique({ where: { id } });
    if (!banner) throw new NotFoundException('البانر غير موجود');
    await this.prisma.banner.update({ where: { id }, data: { clicks: { increment: 1 } } });
    await this.prisma.bannerEvent.create({ data: { bannerId: id, userId, type: 'CLICK' } });
    return { ok: true, targetRoute: banner.targetRoute };
  }

  async challenges(userId?: string) {
    const list = await this.prisma.challenge.findMany({
      where: { active: true },
      orderBy: { createdAt: 'desc' },
      include: { participants: userId ? { where: { userId } } : false, _count: { select: { participants: true } } },
    });
    return list.map((c: any) => ({
      ...c,
      joined: !!(c.participants && c.participants.length),
      myProgress: c.participants && c.participants[0] ? c.participants[0].progress : 0,
      participantCount: c._count ? c._count.participants : 0,
      participants: undefined,
      _count: undefined,
    }));
  }

  async join(id: string, userId: string) {
    const challenge = await this.prisma.challenge.findUnique({ where: { id } });
    if (!challenge || !challenge.active) throw new NotFoundException('التحدي غير متاح');
    return this.prisma.challengeParticipant.upsert({
      where: { challengeId_userId: { challengeId: id, userId } },
      update: {},
      create: { challengeId: id, userId },
    });
  }

  async progress(id: string, userId: string, amount = 1) {
    const row = await this.prisma.challengeParticipant.findUnique({
      where: { challengeId_userId: { challengeId: id, userId } },
    });
    if (!row) throw new BadRequestException('انضمي للتحدي أولاً');
    const challenge = await this.prisma.challenge.findUnique({ where: { id } });
    const progress = Math.min(challenge!.goal, row.progress + Math.max(1, amount));
    return this.prisma.challengeParticipant.update({
      where: { id: row.id },
      data: { progress, completedAt: progress >= challenge!.goal ? new Date() : null },
    });
  }

  async messages(userId: string) {
    const triggers = await this.activeTriggersFor(userId);
    const msgs = await this.prisma.inAppMessage.findMany({
      where: { active: true, trigger: { in: triggers } },
      orderBy: { order: 'asc' },
    });
    for (const m of msgs) {
      await this.prisma.messageDelivery
        .create({ data: { messageId: m.id, userId } })
        .catch(() => undefined);
    }
    return msgs;
  }

  /** Which interactive messages apply to this member right now, based on real activity. */
  private async activeTriggersFor(userId: string): Promise<string[]> {
    const triggers = ['WELCOME'];
    const [requests, done] = await Promise.all([
      this.prisma.recitationRequest.count({ where: { ownerId: userId } }),
      this.prisma.recitationRequest.count({ where: { ownerId: userId, status: 'COMPLETED' } }),
    ]);
    if (requests > 0) triggers.push('FIRST_SESSION');
    if (done >= 3) triggers.push('SURA_DONE');
    const challenges = await this.prisma.challengeParticipant.findMany({ where: { userId } });
    if (challenges.some((c) => !c.completedAt)) triggers.push('GOAL_MISSED');
    if (challenges.some((c) => c.completedAt)) triggers.push('KHATMA_DONE');
    return triggers;
  }
}

@Controller('content')
export class ContentController {
  constructor(private readonly service: ContentService) {}

  @Get('today')
  today() {
    return this.service.today();
  }

  @Get('banners')
  @UseGuards(JwtAuthGuard)
  banners(@Req() req: any) {
    return this.service.banners(req.user?.id);
  }

  @Post('banners/:id/click')
  @UseGuards(JwtAuthGuard)
  click(@Param('id') id: string, @Req() req: any) {
    return this.service.trackClick(id, req.user?.id);
  }

  @Get('challenges')
  @UseGuards(JwtAuthGuard)
  challenges(@Req() req: any) {
    return this.service.challenges(req.user?.id);
  }

  @Post('challenges/:id/join')
  @UseGuards(JwtAuthGuard)
  join(@Param('id') id: string, @Req() req: any) {
    return this.service.join(id, req.user.id);
  }

  @Post('challenges/:id/progress')
  @UseGuards(JwtAuthGuard)
  progress(@Param('id') id: string, @Req() req: any, @Body() body: { amount?: number }) {
    return this.service.progress(id, req.user.id, body?.amount ?? 1);
  }

  @Get('messages')
  @UseGuards(JwtAuthGuard)
  messages(@Req() req: any) {
    return this.service.messages(req.user.id);
  }
}

@Module({
  imports: [PrismaModule],
  controllers: [ContentController],
  providers: [ContentService, ContentSeed],
  exports: [ContentService],
})
export class ContentModule {}
