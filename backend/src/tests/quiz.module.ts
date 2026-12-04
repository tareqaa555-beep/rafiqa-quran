import { Controller, Get, Injectable, Module, Query, Req, UseGuards } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';

/** Builds a fill-the-next-ayah quiz from the real Quran text. */
@Injectable()
export class QuizService {
  constructor(private readonly prisma: PrismaService) {}

  private async ayahs(sura: number): Promise<string[]> {
    const cached = await this.prisma.quranSura.findUnique({ where: { sura } });
    if (cached) return JSON.parse(cached.ayahs);
    const res = await fetch(`https://api.alquran.cloud/v1/surah/${sura}/quran-uthmani`);
    const data: any = await res.json();
    const list: string[] = (data?.data?.ayahs || []).map((a: any) => String(a.text));
    const basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
    if (sura !== 1 && sura !== 9 && list[0] && list[0].startsWith(basmala)) list[0] = list[0].slice(basmala.length).trim();
    if (!list.length) throw new Error('تعذر جلب نص السورة');
    await this.prisma.quranSura.create({ data: { sura, ayahs: JSON.stringify(list), source: 'api.alquran.cloud/quran-uthmani' } });
    return list;
  }

  async quiz(sura: number, from: number, to: number, count = 5) {
    const ayahs = await this.ayahs(sura);
    const start = Math.max(1, from);
    const end = Math.min(ayahs.length, to);
    const questions = [];
    const pool = [];
    for (let i = start; i <= end; i++) pool.push(i);
    const picks = pool.sort(() => Math.random() - 0.5).slice(0, Math.min(count, pool.length));
    for (const i of picks) {
      if (i >= ayahs.length) continue;
      const correct = ayahs[i];
      const wrong = pool.filter((k) => k !== i).sort(() => Math.random() - 0.5).slice(0, 2).map((k) => ayahs[k]);
      if (wrong.length < 2) continue;
      const options = [correct, ...wrong].sort(() => Math.random() - 0.5);
      questions.push({
        prompt: ayahs[i - 1],
        promptAyah: i,
        options,
        correct: options.indexOf(correct),
      });
    }
    return { sura, from: start, to: end, questions };
  }
}

@Controller('tests')
@UseGuards(JwtGuard)
export class QuizController {
  constructor(private readonly service: QuizService) {}

  @Get('quiz')
  quiz(@Query('sura') sura: string, @Query('from') from: string, @Query('to') to: string, @Query('count') count: string) {
    return this.service.quiz(Number(sura || 1), Number(from || 1), Number(to || 7), Number(count || 5));
  }
}

@Module({
  imports: [PrismaModule],
  controllers: [QuizController],
  providers: [QuizService],
})
export class QuizModule {}
