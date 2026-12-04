import {
  Body,
  CanActivate,
  Controller,
  Delete,
  ExecutionContext,
  ForbiddenException,
  Get,
  Injectable,
  Module,
  Param,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';
import { NotificationsModule, NotificationsService } from '../notifications/notifications.module';

/** Allows only members whose role is ADMIN. */
@Injectable()
export class AdminGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest();
    if (!req.user || req.user.role !== 'ADMIN') {
      throw new ForbiddenException('هذه الصفحة للمشرفات فقط');
    }
    return true;
  }
}

@Injectable()
export class AdminService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifications: NotificationsService,
  ) {}

  // ---------------------------------------------------------------- banners
  listBanners() {
    return this.prisma.banner.findMany({ orderBy: [{ order: 'asc' }, { createdAt: 'desc' }] });
  }

  createBanner(body: any) {
    return this.prisma.banner.create({
      data: {
        title: String(body.title || 'بدون عنوان'),
        description: body.description ?? null,
        buttonText: body.buttonText ?? null,
        imageUrl: body.imageUrl ?? null,
        targetRoute: body.targetRoute ?? null,
        startAt: body.startAt ? new Date(body.startAt) : null,
        endAt: body.endAt ? new Date(body.endAt) : null,
        order: Number(body.order ?? 0),
        active: body.active !== false,
      },
    });
  }

  updateBanner(id: string, body: any) {
    const data: any = { ...body };
    delete data.id;
    if (data.startAt) data.startAt = new Date(data.startAt);
    if (data.endAt) data.endAt = new Date(data.endAt);
    if (data.order !== undefined) data.order = Number(data.order);
    return this.prisma.banner.update({ where: { id }, data });
  }

  deleteBanner(id: string) {
    return this.prisma.banner.delete({ where: { id } });
  }

  async bannerStats() {
    const banners = await this.prisma.banner.findMany({ orderBy: { views: 'desc' } });
    return banners.map((b) => ({
      id: b.id,
      title: b.title,
      views: b.views,
      clicks: b.clicks,
      ctr: b.views ? Math.round((b.clicks / b.views) * 1000) / 10 : 0,
      active: b.active,
    }));
  }

  // ----------------------------------------------------------- daily content
  listDaily(take = 30) {
    return this.prisma.dailyContent.findMany({ orderBy: { day: 'desc' }, take: Number(take) || 30 });
  }

  createDaily(body: any) {
    const day = body.day ? new Date(body.day) : new Date();
    day.setUTCHours(0, 0, 0, 0);
    return this.prisma.dailyContent.create({
      data: {
        day,
        sura: Number(body.sura),
        ayahFrom: Number(body.ayahFrom),
        ayahTo: Number(body.ayahTo ?? body.ayahFrom),
        ayahText: String(body.ayahText),
        tadabbur: body.tadabbur ?? null,
        word: body.word ?? null,
        wordMeaning: body.wordMeaning ?? null,
        question: body.question ?? null,
        challengeText: body.challengeText ?? null,
        sourceName: body.sourceName || 'تفسير السعدي',
        sourceRef: body.sourceRef ?? null,
        active: body.active !== false,
      },
    });
  }

  updateDaily(id: string, body: any) {
    const data: any = { ...body };
    delete data.id;
    if (data.day) {
      data.day = new Date(data.day);
      data.day.setUTCHours(0, 0, 0, 0);
    }
    return this.prisma.dailyContent.update({ where: { id }, data });
  }

  deleteDaily(id: string) {
    return this.prisma.dailyContent.delete({ where: { id } });
  }

  // ------------------------------------------------------------- challenges
  listChallenges() {
    return this.prisma.challenge.findMany({
      orderBy: { createdAt: 'desc' },
      include: { _count: { select: { participants: true } } },
    });
  }

  createChallenge(body: any) {
    return this.prisma.challenge.create({
      data: {
        type: String(body.type || 'WIRD'),
        title: String(body.title || 'تحدي جديد'),
        description: body.description ?? null,
        goal: Number(body.goal ?? 7),
        goalUnit: body.goalUnit || 'يوم',
        durationDays: Number(body.durationDays ?? 7),
        rules: body.rules ?? null,
        startsAt: body.startsAt ? new Date(body.startsAt) : new Date(),
        endsAt: body.endsAt ? new Date(body.endsAt) : null,
        active: body.active !== false,
      },
    });
  }

  updateChallenge(id: string, body: any) {
    const data: any = { ...body };
    delete data.id;
    if (data.startsAt) data.startsAt = new Date(data.startsAt);
    if (data.endsAt) data.endsAt = new Date(data.endsAt);
    return this.prisma.challenge.update({ where: { id }, data });
  }

  deleteChallenge(id: string) {
    return this.prisma.challenge.delete({ where: { id } });
  }

  // --------------------------------------------------------------- messages
  listMessages() {
    return this.prisma.inAppMessage.findMany({ orderBy: [{ trigger: 'asc' }, { order: 'asc' }] });
  }

  createMessage(body: any) {
    return this.prisma.inAppMessage.create({
      data: {
        trigger: String(body.trigger || 'WELCOME'),
        title: String(body.title || ''),
        body: String(body.body || ''),
        active: body.active !== false,
        order: Number(body.order ?? 0),
      },
    });
  }

  updateMessage(id: string, body: any) {
    const data: any = { ...body };
    delete data.id;
    if (data.order !== undefined) data.order = Number(data.order);
    return this.prisma.inAppMessage.update({ where: { id }, data });
  }

  deleteMessage(id: string) {
    return this.prisma.inAppMessage.delete({ where: { id } });
  }

  // ---------------------------------------------------------- notifications
  async broadcast(body: { title: string; body: string; category?: any }) {
    const users = await this.prisma.user.findMany({ select: { id: true } });
    let sent = 0;
    for (const u of users) {
      const created = await this.notifications.notify({
        userId: u.id,
        category: body.category || 'wird',
        type: 'ADMIN_BROADCAST',
        title: body.title,
        body: body.body,
      });
      if (created) sent += 1;
    }
    return { sent, total: users.length };
  }

  // ------------------------------------------------------------------ stats
  async overview() {
    const [members, requests, halaqat, challenges, banners] = await Promise.all([
      this.prisma.user.count(),
      this.prisma.recitationRequest.count(),
      this.prisma.halaqa.count(),
      this.prisma.challenge.count(),
      this.prisma.banner.count(),
    ]);
    return { members, requests, halaqat, challenges, banners };
  }
}

@Controller('admin')
@UseGuards(JwtGuard, AdminGuard)
export class AdminController {
  constructor(private readonly service: AdminService) {}

  @Get('overview')
  overview() {
    return this.service.overview();
  }

  @Get('banners')
  banners() {
    return this.service.listBanners();
  }

  @Post('banners')
  createBanner(@Body() body: any) {
    return this.service.createBanner(body);
  }

  @Patch('banners/:id')
  updateBanner(@Param('id') id: string, @Body() body: any) {
    return this.service.updateBanner(id, body);
  }

  @Delete('banners/:id')
  deleteBanner(@Param('id') id: string) {
    return this.service.deleteBanner(id);
  }

  @Get('banners/stats')
  bannerStats() {
    return this.service.bannerStats();
  }

  @Get('daily')
  daily(@Query('take') take?: string) {
    return this.service.listDaily(Number(take) || 30);
  }

  @Post('daily')
  createDaily(@Body() body: any) {
    return this.service.createDaily(body);
  }

  @Patch('daily/:id')
  updateDaily(@Param('id') id: string, @Body() body: any) {
    return this.service.updateDaily(id, body);
  }

  @Delete('daily/:id')
  deleteDaily(@Param('id') id: string) {
    return this.service.deleteDaily(id);
  }

  @Get('challenges')
  challenges() {
    return this.service.listChallenges();
  }

  @Post('challenges')
  createChallenge(@Body() body: any) {
    return this.service.createChallenge(body);
  }

  @Patch('challenges/:id')
  updateChallenge(@Param('id') id: string, @Body() body: any) {
    return this.service.updateChallenge(id, body);
  }

  @Delete('challenges/:id')
  deleteChallenge(@Param('id') id: string) {
    return this.service.deleteChallenge(id);
  }

  @Get('messages')
  messages() {
    return this.service.listMessages();
  }

  @Post('messages')
  createMessage(@Body() body: any) {
    return this.service.createMessage(body);
  }

  @Patch('messages/:id')
  updateMessage(@Param('id') id: string, @Body() body: any) {
    return this.service.updateMessage(id, body);
  }

  @Delete('messages/:id')
  deleteMessage(@Param('id') id: string) {
    return this.service.deleteMessage(id);
  }

  @Post('notifications/broadcast')
  broadcast(@Body() body: any) {
    return this.service.broadcast(body);
  }
}

@Module({
  imports: [PrismaModule, NotificationsModule],
  controllers: [AdminController],
  providers: [AdminService, AdminGuard],
})
export class AdminModule {}
