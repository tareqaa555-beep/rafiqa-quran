import { Body, Controller, Get, Injectable, Module, Param, Post, Query, Req, UseGuards } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';
import { NotificationsModule, NotificationsService } from '../notifications/notifications.module';

@Injectable()
export class CommunityService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifications: NotificationsService,
  ) {}

  /** A member who needs someone now: her partners are told, first to answer takes it. */
  async emergency(userId: string, note: string) {
    const created = await this.prisma.emergencyRequest.create({
      data: { userId, note: note ? String(note).slice(0, 200) : null },
    });
    const partners = await this.prisma.recitationRequest.findMany({
      where: { ownerId: userId, partnerId: { not: null } },
      select: { partnerId: true },
    });
    const ids = Array.from(new Set(partners.map((p) => p.partnerId).filter(Boolean) as string[]));
    for (const id of ids.slice(0, 20)) {
      await this.notifications
        .notify({
          userId: id,
          category: 'recitation',
          type: 'EMERGENCY',
          title: 'رفيقة تحتاجك الآن',
          body: note || 'تطلب رفيقة تسمّع لها الآن.',
          dedupeKey: 'emg:' + created.id + ':' + id,
        })
        .catch(() => undefined);
    }
    return { ...created, notified: ids.length };
  }

  openEmergency() {
    return this.prisma.emergencyRequest.findMany({
      where: { status: 'OPEN' },
      orderBy: { createdAt: 'desc' },
      take: 10,
    });
  }

  async answer(userId: string, id: string) {
    const row = await this.prisma.emergencyRequest.findUnique({ where: { id } });
    if (!row) throw new Error('الطلب غير موجود');
    const updated = await this.prisma.emergencyRequest.update({ where: { id }, data: { status: 'TAKEN', answeredBy: userId } });
    await this.notifications
      .notify({
        userId: row.userId,
        category: 'recitation',
        type: 'EMERGENCY_TAKEN',
        title: 'في واحدة جاية تسمّعك',
        body: 'قبلت رفيقة طلبك، افتحي الغرفة المباشرة.',
        dedupeKey: 'emgt:' + id,
      })
      .catch(() => undefined);
    return updated;
  }

  /** Family khatma: a shared Quran completion split into juz. */
  async createKhatma(userId: string, name: string, juzCount: number) {
    const count = Math.min(30, Math.max(1, Number(juzCount || 30)));
    return this.prisma.khatma.create({ data: { ownerId: userId, name: String(name || 'ختمة العائلة'), juzCount: count } });
  }

  khatmas(userId: string) {
    return this.prisma.khatma.findMany({
      where: { OR: [{ ownerId: userId }, { parts: { some: { userId } } }] },
      orderBy: { createdAt: 'desc' },
      include: { parts: true },
    });
  }

  async joinKhatma(userId: string, id: string, juz: number) {
    await this.prisma.khatmaPart.upsert({
      where: { khatmaId_juz: { khatmaId: id, juz: Number(juz) } },
      update: { userId },
      create: { khatmaId: id, juz: Number(juz), userId },
    });
    return this.prisma.khatma.findUnique({ where: { id }, include: { parts: true } });
  }

  /** Where a word appears in the Quran, verse by verse. */
  async search(word: string) {
    const q = String(word || '').trim();
    if (q.length < 2) throw new Error('اكتبي كلمة أطول');
    const res = await fetch('https://api.alquran.cloud/v1/search/' + encodeURIComponent(q) + '/all/ar');
    const data: any = await res.json();
    const matches = (data?.data?.matches || []).slice(0, 20).map((m: any) => ({
      sura: m.surah?.number,
      suraName: m.surah?.name,
      ayah: m.numberInSurah,
      text: m.text,
    }));
    return { word: q, count: data?.data?.count || 0, matches };
  }
}

@Controller('community')
@UseGuards(JwtGuard)
export class CommunityController {
  constructor(private readonly service: CommunityService) {}

  @Post('emergency')
  emergency(@Req() req: any, @Body() body: { note?: string }) {
    return this.service.emergency(req.user.id, body.note || '');
  }

  @Get('emergency')
  openEmergency() {
    return this.service.openEmergency();
  }

  @Post('emergency/:id/answer')
  answer(@Req() req: any, @Param('id') id: string) {
    return this.service.answer(req.user.id, id);
  }

  @Get('khatma')
  khatmas(@Req() req: any) {
    return this.service.khatmas(req.user.id);
  }

  @Post('khatma')
  create(@Req() req: any, @Body() body: { name?: string; juzCount?: number }) {
    return this.service.createKhatma(req.user.id, body.name || '', Number(body.juzCount || 30));
  }

  @Post('khatma/:id/part')
  join(@Req() req: any, @Param('id') id: string, @Body() body: { juz: number }) {
    return this.service.joinKhatma(req.user.id, id, body.juz);
  }

  @Get('search')
  search(@Query('word') word: string) {
    return this.service.search(word);
  }
}

@Module({
  imports: [PrismaModule, NotificationsModule],
  controllers: [CommunityController],
  providers: [CommunityService],
})
export class CommunityModule {}
