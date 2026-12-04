import { Body, Controller, Get, Injectable, Module, Param, Post, Req, UseGuards } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PrismaModule } from '../prisma/prisma.module';
import { JwtGuard } from '../auth/jwt-auth.guard';

const BASMALA = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

/** Quran text with the member's own memorised marks on top of it. */
@Injectable()
export class QuranService {
  constructor(private readonly prisma: PrismaService) {}

  async sura(userId: string, n: number) {
    const cached = await this.prisma.quranSura.findUnique({ where: { sura: n } });
    let ayahs: string[];
    if (cached) {
      ayahs = JSON.parse(cached.ayahs);
    } else {
      const res = await fetch(`https://api.alquran.cloud/v1/surah/${n}/quran-uthmani`);
      const data: any = await res.json();
      ayahs = (data?.data?.ayahs || []).map((a: any) => String(a.text));
      if (!ayahs.length) throw new Error('تعذر جلب نص السورة');
      await this.prisma.quranSura.create({ data: { sura: n, ayahs: JSON.stringify(ayahs), source: 'api.alquran.cloud/quran-uthmani' } });
    }
    if (n !== 1 && n !== 9 && ayahs[0] && ayahs[0].startsWith(BASMALA)) {
      ayahs[0] = ayahs[0].slice(BASMALA.length).trim();
    }
    const marks = await this.prisma.memorizedAyah.findMany({ where: { userId, sura: n } });
    return {
      sura: n,
      ayahs: ayahs.map((text, i) => ({ ayah: i + 1, text })),
      memorized: marks.map((m) => m.ayah).sort((a, b) => a - b),
      source: 'api.alquran.cloud/quran-uthmani',
    };
  }

  /** Recitation audio for a whole sura from a public edition. */
  async libraryAudio(sura: number, edition = 'ar.alafasy') {
    const res = await fetch('https://api.alquran.cloud/v1/surah/' + sura + '/' + edition);
    const data: any = await res.json();
    const ayahs = (data?.data?.ayahs || []).map((a: any) => ({ ayah: a.numberInSurah, url: a.audio }));
    return { sura, edition, ayahs };
  }

  async mark(userId: string, body: any) {
    const sura = Number(body.sura || 1);
    const ayah = Number(body.ayah || 1);
    if (body.memorized === false) {
      await this.prisma.memorizedAyah.deleteMany({ where: { userId, sura, ayah } });
      return { ok: true, memorized: false };
    }
    await this.prisma.memorizedAyah.upsert({
      where: { userId_sura_ayah: { userId, sura, ayah } },
      update: {},
      create: { userId, sura, ayah },
    });
    return { ok: true, memorized: true };
  }
}

@Controller('quran')
@UseGuards(JwtGuard)
export class QuranController {
  constructor(private readonly service: QuranService) {}

  @Get('sura/:n')
  sura(@Req() req: any, @Param('n') n: string) {
    return this.service.sura(req.user.id, Number(n));
  }

  @Get('audio/:sura')
  audio(@Param('sura') sura: string) {
    return this.service.libraryAudio(Number(sura || 1));
  }

  @Post('mark')
  mark(@Req() req: any, @Body() body: any) {
    return this.service.mark(req.user.id, body);
  }
}

@Module({
  imports: [PrismaModule],
  controllers: [QuranController],
  providers: [QuranService],
})
export class QuranModule {}
