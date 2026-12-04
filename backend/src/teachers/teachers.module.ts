import { Body, Controller, Get, Injectable, Module, Param, Post, Req, UseGuards } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';
import { NotificationsModule, NotificationsService } from '../notifications/notifications.module';

const ACADEMY = [
  { key: 'basics', title: 'أساسيات الحفظ', desc: 'كيف تبدأين، مقدار يومي واقعي، وطريقة تثبيت الورد.', lessons: ['اختيار المقدار', 'التكرار المتدرج', 'الربط بين الورد الجديد والقديم'] },
  { key: 'tajweed', title: 'مدخل التجويد', desc: 'أحكام النون والميم والمدود بأسلوب مبسط للمبتدئات.', lessons: ['المدود', 'النون الساكنة', 'الميم الساكنة', 'القلب والإخفاء'] },
  { key: 'mutashabihat', title: 'المتشابهات', desc: 'كيف تفرقين بين الآيات المتشابهة وتثبتينها.', lessons: ['السبب في التشابه', 'التجميع الموضوعي', 'التدريب على المواضع'] },
  { key: 'teacher', title: 'تدريب المعلمات', desc: 'أدب التسميع، تصحيح بلا كسر، ومتابعة رفيقاتك.', lessons: ['نبرة التصحيح', 'متى تصححين ومتى تسكتين', 'خطط المتابعة'] },
];

const WAQF = [
  { title: 'الوقف اللازم', desc: 'يجب الوقف عليه، والوصل يفسد المعنى.' },
  { title: 'الوقف الممنوع', desc: 'لا يجوز الوقف عليه لأن المعنى يتعلق بما بعده.' },
  { title: 'الوقف الجائز', desc: 'يجوز الوقف والوصل مع رجحان أحدهما.' },
  { title: 'علامات الوقف في المصحف', desc: 'م، لا، ج، قلى، صلى: معانيها وكيف تقرئينها.' },
];

@Injectable()
export class TeachersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifications: NotificationsService,
  ) {}

  async become(userId: string, body: any) {
    return this.prisma.teacherProfile.upsert({
      where: { userId },
      update: {
        bio: body.bio ? String(body.bio).slice(0, 400) : undefined,
        city: body.city ? String(body.city).slice(0, 80) : undefined,
        specialty: body.specialty ? String(body.specialty).slice(0, 80) : undefined,
        active: true,
      },
      create: {
        userId,
        bio: body.bio ? String(body.bio).slice(0, 400) : null,
        city: body.city ? String(body.city).slice(0, 80) : null,
        specialty: body.specialty ? String(body.specialty).slice(0, 80) : null,
      },
    });
  }

  async list(city?: string, specialty?: string) {
    return this.prisma.teacherProfile.findMany({
      where: {
        active: true,
        ...(city ? { city } : {}),
        ...(specialty ? { specialty } : {}),
      },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  async requestIjaza(userId: string, sura: number, teacherId?: string) {
    const created = await this.prisma.ijazaRequest.create({
      data: { userId, sura: Number(sura || 1), teacherId: teacherId || null },
    });
    if (teacherId) {
      await this.notifications
        .notify({
          userId: teacherId,
          category: 'recitation',
          type: 'IJAZA_REQUEST',
          title: 'طلب إجازة جديد',
          body: 'رفيقة تطلب إجازة في سورة ' + sura + '.',
          dedupeKey: 'ijz:' + created.id,
        })
        .catch(() => undefined);
    }
    return created;
  }

  myIjaza(userId: string) {
    return this.prisma.ijazaRequest.findMany({ where: { userId }, orderBy: { createdAt: 'desc' }, take: 20 });
  }

  async answerIjaza(teacherId: string, id: string, accept: boolean) {
    const row = await this.prisma.ijazaRequest.findUnique({ where: { id } });
    if (!row) throw new Error('الطلب غير موجود');
    const updated = await this.prisma.ijazaRequest.update({
      where: { id },
      data: { status: accept ? 'ACCEPTED' : 'DECLINED', teacherId },
    });
    await this.notifications
      .notify({
        userId: row.userId,
        category: 'recitation',
        type: accept ? 'IJAZA_ACCEPTED' : 'IJAZA_DECLINED',
        title: accept ? 'قُبل طلب إجازتك' : 'اعتذرت المعلمة',
        body: accept ? 'تواصلي مع معلمتك لتحديد الجلسة.' : 'اختاري معلمة أخرى من الشبكة.',
        dedupeKey: 'ijza:' + id,
      })
      .catch(() => undefined);
    return updated;
  }

  academy() {
    return { courses: ACADEMY, waqf: WAQF };
  }
}

@Controller('teachers')
@UseGuards(JwtGuard)
export class TeachersController {
  constructor(private readonly service: TeachersService) {}

  @Post('me')
  become(@Req() req: any, @Body() body: any) {
    return this.service.become(req.user.id, body);
  }

  @Get()
  list() {
    return this.service.list();
  }

  @Post('ijaza')
  ijaza(@Req() req: any, @Body() body: { sura: number; teacherId?: string }) {
    return this.service.requestIjaza(req.user.id, body.sura, body.teacherId);
  }

  @Get('ijaza/mine')
  mine(@Req() req: any) {
    return this.service.myIjaza(req.user.id);
  }

  @Post('ijaza/:id/answer')
  answer(@Req() req: any, @Param('id') id: string, @Body() body: { accept: boolean }) {
    return this.service.answerIjaza(req.user.id, id, !!body.accept);
  }

  @Get('academy')
  academy() {
    return this.service.academy();
  }
}

@Module({
  imports: [PrismaModule, NotificationsModule],
  controllers: [TeachersController],
  providers: [TeachersService],
})
export class TeachersModule {}
