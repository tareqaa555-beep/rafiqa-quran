import {
  Body,
  Controller,
  Get,
  Injectable,
  Module,
  Param,
  Patch,
  Post,
  Put,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { JwtGuard as JwtAuthGuard } from '../auth/jwt-auth.guard';
import { PrismaModule } from '../prisma/prisma.module';

export type NotifyCategory =
  | 'wird'
  | 'recitation'
  | 'request'
  | 'halaqa'
  | 'test'
  | 'ai'
  | 'achievement'
  | 'khatma'
  | 'challenge'
  | 'welcome';

const PREF_FIELD: Record<NotifyCategory, string> = {
  wird: 'dailyWird',
  recitation: 'recitationReminder',
  request: 'newRequests',
  halaqa: 'halaqaReminder',
  test: 'tests',
  ai: 'aiTips',
  achievement: 'achievements',
  khatma: 'khatma',
  challenge: 'challenges',
  welcome: 'welcome',
};

@Injectable()
export class NotificationsService {
  constructor(private readonly prisma: PrismaService) {}

  /** The member's preferences, created with defaults on first use. */
  async prefs(userId: string) {
    const existing = await this.prisma.notificationPreference.findUnique({ where: { userId } });
    if (existing) return existing;
    return this.prisma.notificationPreference.create({ data: { userId } });
  }

  async updatePrefs(userId: string, patch: Record<string, unknown>) {
    await this.prefs(userId);
    const allowed = [
      'dailyWird',
      'recitationReminder',
      'newRequests',
      'halaqaReminder',
      'tests',
      'aiTips',
      'achievements',
      'khatma',
      'challenges',
      'welcome',
      'quietStart',
      'quietEnd',
      'timezone',
    ];
    const data: Record<string, unknown> = {};
    for (const k of allowed) if (k in patch) data[k] = patch[k];
    return this.prisma.notificationPreference.update({ where: { userId }, data });
  }

  /** True when the current local time sits inside the member's quiet hours. */
  private inQuietHours(pref: any): boolean {
    if (!pref.quietStart || !pref.quietEnd) return false;
    let hhmm: string;
    try {
      hhmm = new Intl.DateTimeFormat('en-GB', {
        timeZone: pref.timezone || 'Asia/Aden',
        hour: '2-digit',
        minute: '2-digit',
        hour12: false,
      }).format(new Date());
    } catch {
      hhmm = new Date().toISOString().slice(11, 16);
    }
    const now = Number(hhmm.replace(':', ''));
    const start = Number(String(pref.quietStart).replace(':', ''));
    const end = Number(String(pref.quietEnd).replace(':', ''));
    return start <= end ? now >= start && now < end : now >= start || now < end;
  }

  /**
   * Sends a notification tied to a real event, respecting the member's category
   * settings, quiet hours and de-duplication.
   */
  async notify(params: {
    userId: string;
    category: NotifyCategory;
    type: string;
    title: string;
    body: string;
    dedupeKey?: string;
  }) {
    const pref: any = await this.prefs(params.userId);
    const field = PREF_FIELD[params.category];
    if (field && pref[field] === false) return null;
    if (this.inQuietHours(pref)) {
      return this.prisma.notification.create({
        data: {
          userId: params.userId,
          type: params.type,
          category: params.category,
          title: params.title,
          body: params.body,
          dedupeKey: params.dedupeKey,
          scheduledFor: new Date(Date.now() + 60 * 60 * 1000),
        },
      });
    }
    if (params.dedupeKey) {
      const dup = await this.prisma.notification.findUnique({ where: { dedupeKey: params.dedupeKey } });
      if (dup) return dup;
    }
    return this.prisma.notification.create({
      data: {
        userId: params.userId,
        type: params.type,
        category: params.category,
        title: params.title,
        body: params.body,
        dedupeKey: params.dedupeKey,
        sentAt: new Date(),
      },
    });
  }

  async list(userId: string, unreadOnly = false) {
    return this.prisma.notification.findMany({
      where: { userId, ...(unreadOnly ? { readAt: null } : {}) },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  async markRead(userId: string, id?: string) {
    if (id) {
      return this.prisma.notification.updateMany({ where: { id, userId }, data: { readAt: new Date() } });
    }
    return this.prisma.notification.updateMany({ where: { userId, readAt: null }, data: { readAt: new Date() } });
  }
}

@Controller('notifications')
@UseGuards(JwtAuthGuard)
export class NotificationsController {
  constructor(private readonly service: NotificationsService) {}

  @Get()
  list(@Req() req: any, @Query('unread') unread?: string) {
    return this.service.list(req.user.id, unread === '1' || unread === 'true');
  }

  @Post(':id/read')
  read(@Param('id') id: string, @Req() req: any) {
    return this.service.markRead(req.user.id, id);
  }

  @Post('read-all')
  readAll(@Req() req: any) {
    return this.service.markRead(req.user.id);
  }

  @Get('preferences')
  prefs(@Req() req: any) {
    return this.service.prefs(req.user.id);
  }

  @Put('preferences')
  update(@Req() req: any, @Body() body: Record<string, unknown>) {
    return this.service.updatePrefs(req.user.id, body);
  }
}

@Module({
  imports: [PrismaModule],
  controllers: [NotificationsController],
  providers: [NotificationsService],
  exports: [NotificationsService],
})
export class NotificationsModule {}
