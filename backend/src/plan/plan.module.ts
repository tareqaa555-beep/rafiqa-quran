import {
  Body,
  Controller,
  Get,
  Injectable,
  Module,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';

/** A member's own memorisation plan; the daily wird is derived from it. */
@Injectable()
export class PlanService {
  constructor(private readonly prisma: PrismaService) {}

  async current(userId: string) {
    return this.prisma.studyPlan.findFirst({
      where: { userId, active: true },
      orderBy: { createdAt: 'desc' },
    });
  }

  /** Creates a new plan and retires the previous one. */
  async create(userId: string, dto: any) {
    const from = Number(dto.ayahFrom ?? 1);
    const to = Number(dto.ayahTo ?? 5);
    const perDay = Math.max(1, Number(dto.ayahsPerDay ?? 5));
    await this.prisma.studyPlan.updateMany({ where: { userId, active: true }, data: { active: false } });
    return this.prisma.studyPlan.create({
      data: {
        userId,
        sura: Number(dto.sura ?? 1),
        ayahFrom: from,
        ayahTo: Math.max(from, to),
        ayahsPerDay: perDay,
        daysPerWeek: Math.min(7, Math.max(1, Number(dto.daysPerWeek ?? 6))),
        type: dto.type === 'MURAJAA' ? 'MURAJAA' : 'HIFZ',
        minutes: Number(dto.minutes ?? 15),
      },
    });
  }

  /** Today's portion, how far the member has come, and whether it is done. */
  async today(userId: string) {
    const plan = await this.current(userId);
    if (!plan) return { plan: null, today: null };
    const start = new Date(plan.createdAt);
    start.setHours(0, 0, 0, 0);
    const now = new Date();
    now.setHours(0, 0, 0, 0);
    const dayIndex = Math.floor((now.getTime() - start.getTime()) / 86400000);
    const doneCount = await this.prisma.planDay.count({ where: { planId: plan.id } });

    const offset = doneCount * plan.ayahsPerDay;
    const ayahFrom = plan.ayahFrom + offset;
    if (ayahFrom > plan.ayahTo) {
      return { plan, today: null, finished: true, dayIndex, doneCount };
    }
    const ayahTo = Math.min(plan.ayahFrom + offset + plan.ayahsPerDay - 1, plan.ayahTo);
    const doneToday = await this.prisma.planDay.findFirst({
      where: { planId: plan.id, ayahFrom, ayahTo },
    });
    return {
      plan,
      dayIndex,
      doneCount,
      totalAyahs: plan.ayahTo - plan.ayahFrom + 1,
      today: { sura: plan.sura, ayahFrom, ayahTo, minutes: plan.minutes, type: plan.type, done: !!doneToday },
    };
  }

  async complete(userId: string) {
    const state = await this.today(userId);
    if (!state.plan || !state.today) return state;
    const existing = await this.prisma.planDay.findFirst({
      where: { planId: state.plan.id, ayahFrom: state.today.ayahFrom, ayahTo: state.today.ayahTo },
    });
    if (!existing) {
      await this.prisma.planDay.create({
        data: { planId: state.plan.id, userId, ayahFrom: state.today.ayahFrom, ayahTo: state.today.ayahTo },
      });
    }
    return this.today(userId);
  }
}

@Controller('plan')
@UseGuards(JwtGuard)
export class PlanController {
  constructor(private readonly service: PlanService) {}

  @Get('me')
  current(@Req() req: any) {
    return this.service.current(req.user.id);
  }

  @Post()
  create(@Req() req: any, @Body() body: any) {
    return this.service.create(req.user.id, body);
  }

  @Get('today')
  today(@Req() req: any) {
    return this.service.today(req.user.id);
  }

  @Post('today/complete')
  complete(@Req() req: any) {
    return this.service.complete(req.user.id);
  }
}

@Module({
  imports: [PrismaModule],
  controllers: [PlanController],
  providers: [PlanService],
  exports: [PlanService],
})
export class PlanModule {}
