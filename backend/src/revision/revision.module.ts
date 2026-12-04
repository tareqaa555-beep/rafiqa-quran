import {
  Body,
  Controller,
  Get,
  Injectable,
  Module,
  Param,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';

const INTERVALS = [1, 3, 7, 14, 30];

/** Spaced revision built from what the member already completed, plus her mistake log. */
@Injectable()
export class RevisionService {
  constructor(private readonly prisma: PrismaService) {}

  async schedule(userId: string) {
    const days = await this.prisma.planDay.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 60,
    });
    const now = Date.now();
    const due = [];
    for (const day of days) {
      const ageDays = Math.floor((now - new Date(day.createdAt).getTime()) / 86400000);
      const step = INTERVALS.filter((i) => ageDays >= i);
      if (!step.length) continue;
      const interval = step[step.length - 1];
      due.push({
        ayahFrom: day.ayahFrom,
        ayahTo: day.ayahTo,
        ageDays,
        interval,
        due: ageDays >= interval,
        strength: Math.min(100, Math.round((interval / 30) * 100)),
      });
    }
    const fresh = due.filter((d) => d.ageDays < 30);
    return {
      today: fresh.filter((d) => d.ageDays >= 1).slice(0, 5),
      items: fresh,
      note: 'الورد القديم يتثبت بالمراجعة: بعد يوم، ثم ثلاثة، ثم أسبوعاً، ثم أسبوعين، ثم شهراً.',
    };
  }

  mistakes(userId: string) {
    return this.prisma.mistake.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  async addMistake(userId: string, body: any) {
    return this.prisma.mistake.create({
      data: {
        userId,
        sura: Number(body.sura || 1),
        ayah: Number(body.ayah || 1),
        kind: ['HIFZ', 'TAJWEED', 'TARTEEL'].includes(body.kind) ? body.kind : 'HIFZ',
        note: body.note ? String(body.note).slice(0, 300) : null,
      },
    });
  }

  async resolve(userId: string, id: string) {
    await this.prisma.mistake.updateMany({ where: { id, userId }, data: { resolved: true } });
    return { ok: true };
  }

  async stats(userId: string) {
    const [total, open, days] = await Promise.all([
      this.prisma.mistake.count({ where: { userId } }),
      this.prisma.mistake.count({ where: { userId, resolved: false } }),
      this.prisma.planDay.count({ where: { userId } }),
    ]);
    return { mistakes: total, openMistakes: open, completedDays: days };
  }
}

@Controller('revision')
@UseGuards(JwtGuard)
export class RevisionController {
  constructor(private readonly service: RevisionService) {}

  @Get('schedule')
  schedule(@Req() req: any) {
    return this.service.schedule(req.user.id);
  }

  @Get('mistakes')
  mistakes(@Req() req: any) {
    return this.service.mistakes(req.user.id);
  }

  @Post('mistakes')
  add(@Req() req: any, @Body() body: any) {
    return this.service.addMistake(req.user.id, body);
  }

  @Post('mistakes/:id/resolve')
  resolve(@Req() req: any, @Param('id') id: string) {
    return this.service.resolve(req.user.id, id);
  }

  @Get('stats')
  stats(@Req() req: any) {
    return this.service.stats(req.user.id);
  }
}

@Module({
  imports: [PrismaModule],
  controllers: [RevisionController],
  providers: [RevisionService],
  exports: [RevisionService],
})
export class RevisionModule {}
