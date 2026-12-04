import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import {
  Halaqa,
  HalaqaMember,
  HalaqaMemberRole,
  HalaqaStatus,
  Role,
} from '@prisma/client';
import { PublicTeacher } from '../common/types/public-user';
import { PrismaService } from '../prisma/prisma.service';
import { CreateHalaqaDto } from './dto/create-halaqa.dto';

export interface HalaqaSummary extends Halaqa {
  teacher: PublicTeacher;
  _count: { members: number };
}

export interface HalaqaMemberWithUser extends HalaqaMember {
  user: PublicTeacher;
}

export interface HalaqaDetail extends Halaqa {
  teacher: PublicTeacher;
  members: HalaqaMemberWithUser[];
}

const teacherSelect = { id: true, name: true, city: true, level: true } as const;

@Injectable()
export class HalaqatService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * A teacher opens a halaqa. The teacher is registered as a member with the
   * TEACHER role, so the member list is the room roster and the learner cap
   * only counts LEARNER rows.
   */
  async create(teacherId: string, dto: CreateHalaqaDto): Promise<HalaqaSummary> {
    const halaqaId = await this.prisma.$transaction(async (tx) => {
      const created = await tx.halaqa.create({
        data: {
          teacherId,
          title: dto.title,
          specialty: dto.specialty,
          level: dto.level,
          maxLearners: dto.maxLearners ?? 10,
          schedule: dto.schedule,
        },
      });

      await tx.halaqaMember.create({
        data: { halaqaId: created.id, userId: teacherId, role: HalaqaMemberRole.TEACHER },
      });

      // Opening the first halaqa turns a learner into a teacher.
      await tx.user.updateMany({
        where: { id: teacherId, role: Role.LEARNER },
        data: { role: Role.TEACHER },
      });

      return created.id;
    });

    const halaqa = await this.prisma.halaqa.findUnique({
      where: { id: halaqaId },
      include: { teacher: { select: teacherSelect }, _count: { select: { members: true } } },
    });

    if (!halaqa) {
      throw new NotFoundException('Halaqa not found');
    }
    return halaqa;
  }

  /** All halaqat that are still open to join, newest first. */
  findAll(): Promise<HalaqaSummary[]> {
    return this.prisma.halaqa.findMany({
      where: { status: { in: [HalaqaStatus.OPEN, HalaqaStatus.ACTIVE] } },
      orderBy: { createdAt: 'desc' },
      include: { teacher: { select: teacherSelect }, _count: { select: { members: true } } },
    });
  }

  /** Halaqa with its roster, for the management screen. */
  async findOne(id: string): Promise<HalaqaDetail> {
    const halaqa = await this.prisma.halaqa.findUnique({
      where: { id },
      include: {
        teacher: { select: teacherSelect },
        members: {
          include: { user: { select: teacherSelect } },
          orderBy: { joinedAt: 'asc' },
        },
      },
    });

    if (!halaqa) {
      throw new NotFoundException('Halaqa not found');
    }
    return halaqa;
  }

  /**
   * Joins a halaqa as a learner. Returns 409 when the 10-learner cap is
   * reached, and is idempotent for members who already joined.
   */
  async join(halaqaId: string, userId: string): Promise<HalaqaMember> {
    return this.prisma.$transaction(async (tx) => {
      const halaqa: Halaqa | null = await tx.halaqa.findUnique({ where: { id: halaqaId } });
      if (!halaqa) {
        throw new NotFoundException('Halaqa not found');
      }
      if (halaqa.status === HalaqaStatus.CLOSED) {
        throw new ConflictException('الحلقة مغلقة ولا تقبل انضماماً جديداً');
      }

      const existing = await tx.halaqaMember.findUnique({
        where: { halaqaId_userId: { halaqaId, userId } },
      });
      if (existing) {
        return existing;
      }

      const learnerCount = await tx.halaqaMember.count({
        where: { halaqaId, role: HalaqaMemberRole.LEARNER },
      });
      if (learnerCount >= halaqa.maxLearners) {
        throw new ConflictException(
          `الحلقة مكتملة (الحد الأقصى ${halaqa.maxLearners} متعلمة)`,
        );
      }

      const member = await tx.halaqaMember.create({
        data: { halaqaId, userId, role: HalaqaMemberRole.LEARNER },
      });

      await tx.notification.create({
        data: {
          userId: halaqa.teacherId,
          type: 'HALAQA_JOIN',
          title: 'انضمام إلى حلقتك',
          body: 'انضمت متعلمة جديدة إلى الحلقة.',
        },
      });

      return member;
    });
  }
}
