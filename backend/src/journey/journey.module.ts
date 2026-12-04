import { Controller, Get, Injectable, Module, Req, UseGuards } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';

const BADGES = [
  { key: 'first_step', title: 'أول خطوة', desc: 'أتممت أول ورد لك', need: (s: any) => s.days >= 1 },
  { key: 'week', title: 'أسبوع ثبات', desc: 'سبعة أيام من الورد', need: (s: any) => s.days >= 7 },
  { key: 'month', title: 'شهر مع القرآن', desc: 'ثلاثون يوماً من الورد', need: (s: any) => s.days >= 30 },
  { key: 'reciter', title: 'صوتك مسموع', desc: 'أرسلت أول تسميع مسجل', need: (s: any) => s.recordings >= 1 },
  { key: 'reviewed', title: 'تسمّع لغيرك', desc: 'كتبت ملاحظة لرفيقة', need: (s: any) => s.reviews >= 1 },
  { key: 'fixed', title: 'أثبتّ ما ضعف', desc: 'أتممت مراجعة عشر أخطاء', need: (s: any) => s.resolvedMistakes >= 10 },
  { key: 'challenger', title: 'في الميدان', desc: 'انضممت لتحدٍّ', need: (s: any) => s.challenges >= 1 },
  { key: 'companion', title: 'رفيقة درب', desc: 'قُبل لك طلب تسميع', need: (s: any) => s.accepted >= 1 },
];

/** Numbers and badges for the member's journey screen. */
@Injectable()
export class JourneyService {
  constructor(private readonly prisma: PrismaService) {}

  async overview(userId: string) {
    const partners = await this.prisma.recitationRequest.findMany({
      where: { partnerId: userId },
      select: { ownerId: true },
    });
    const owners = Array.from(new Set(partners.map((r) => r.ownerId)));
    const [days, recordings, reviews, resolvedMistakes, challenges, accepted, openMistakes] = await Promise.all([
      this.prisma.planDay.count({ where: { userId } }),
      this.prisma.recording.count({ where: { userId } }),
      owners.length
        ? this.prisma.recording.count({ where: { userId: { in: owners }, reviewNotes: { not: null } } })
        : Promise.resolve(0),
      this.prisma.mistake.count({ where: { userId, resolved: true } }),
      this.prisma.challengeParticipant.count({ where: { userId } }),
      this.prisma.recitationRequest.count({ where: { ownerId: userId, status: 'ACCEPTED' } }),
      this.prisma.mistake.count({ where: { userId, resolved: false } }),
    ]);
    const stats = { days, recordings, reviews, resolvedMistakes, challenges, accepted, openMistakes };
    return {
      stats,
      badges: BADGES.map((b) => ({ key: b.key, title: b.title, desc: b.desc, earned: b.need(stats) })),
      earned: BADGES.filter((b) => b.need(stats)).length,
      total: BADGES.length,
    };
  }
}

@Controller('journey')
@UseGuards(JwtGuard)
export class JourneyController {
  constructor(private readonly service: JourneyService) {}

  @Get()
  overview(@Req() req: any) {
    return this.service.overview(req.user.id);
  }
}

@Module({
  imports: [PrismaModule],
  controllers: [JourneyController],
  providers: [JourneyService],
})
export class JourneyModule {}
