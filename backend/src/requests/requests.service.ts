import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { RecitationRequest, RequestStatus } from '@prisma/client';
import { PublicUser } from '../common/types/public-user';
import { PrismaService } from '../prisma/prisma.service';
import { NotificationsService } from '../notifications/notifications.module';
import { CreateRequestDto } from './dto/create-request.dto';

export interface RequestWithPeople extends RecitationRequest {
  owner: PublicUser;
  partner: PublicUser | null;
}

/** Shared inclusion so every request response has the same shape. */
const peopleInclude = {
  owner: { select: { id: true, name: true, city: true, level: true, verified: true } },
  partner: { select: { id: true, name: true, city: true, level: true, verified: true } },
} as const;

@Injectable()
export class RequestsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifications: NotificationsService,
  ) {}

  /** Creates an OPEN request owned by the current user. */
  async create(ownerId: string, dto: CreateRequestDto): Promise<RequestWithPeople> {
    if (dto.ayahTo < dto.ayahFrom) {
      throw new BadRequestException('ayahTo must be greater than or equal to ayahFrom');
    }

    const scheduledAt = dto.scheduledAt ? new Date(dto.scheduledAt) : null;
    if (scheduledAt && Number.isNaN(scheduledAt.getTime())) {
      throw new BadRequestException('scheduledAt is not a valid date');
    }

    return this.prisma.recitationRequest.create({
      data: {
        ownerId,
        type: dto.type,
        mediaMode: dto.mediaMode,
        sura: dto.sura,
        suraTo: dto.suraTo ?? dto.sura,
        ayahFrom: dto.ayahFrom,
        ayahTo: dto.ayahTo,
        scheduledAt,
      },
      include: peopleInclude,
    });
  }

  /** Open requests, newest first (the "الطلبات المتاحة" screen). */
  findOpen(): Promise<RequestWithPeople[]> {
    return this.prisma.recitationRequest.findMany({
      where: { status: RequestStatus.OPEN },
      orderBy: { createdAt: 'desc' },
      include: peopleInclude,
    });
  }

  /** Requests created by the current user. */
  findMine(ownerId: string): Promise<RequestWithPeople[]> {
    return this.prisma.recitationRequest.findMany({
      where: { ownerId },
      orderBy: { createdAt: 'desc' },
      include: peopleInclude,
    });
  }

  /**
   * Accepts an open request. The update is conditional on the request still
   * being OPEN, so two partners cannot accept the same request concurrently.
   */
  async accept(id: string, partnerId: string): Promise<RequestWithPeople> {
    const request: RecitationRequest | null = await this.prisma.recitationRequest.findUnique({
      where: { id },
    });

    if (!request) {
      throw new NotFoundException('Request not found');
    }
    if (request.ownerId === partnerId) {
      throw new BadRequestException('You cannot accept your own request');
    }
    if (request.status !== RequestStatus.OPEN) {
      throw new ConflictException('Request is no longer open');
    }

    const updated = await this.prisma.recitationRequest.updateMany({
      where: { id, status: RequestStatus.OPEN },
      data: { status: RequestStatus.ACCEPTED, partnerId },
    });

    if (updated.count === 0) {
      throw new ConflictException('Request was just accepted by someone else');
    }

    // Let the owner know immediately (push/websocket delivery is a later step).
    await this.prisma.notification.create({
      data: {
        userId: request.ownerId,
        type: 'REQUEST_ACCEPTED',
        title: 'تم قبول طلب التسميع',
        body: 'قبلت إحدى الأخوات طلبك، يمكنك الآن بدء غرفة التسميع.',
      },
    });

    const accepted = await this.prisma.recitationRequest.findUnique({
      where: { id },
      include: peopleInclude,
    });

    if (!accepted) {
      throw new NotFoundException('Request not found');
    }
    return accepted;
  }
}
