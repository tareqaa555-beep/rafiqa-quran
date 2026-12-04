import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  HalaqaStatus,
  HalaqaMemberRole,
  RequestStatus,
  Session,
  SessionKind,
} from '@prisma/client';
import { randomBytes } from 'crypto';
import { PrismaService } from '../prisma/prisma.service';
import { EndSessionDto } from './dto/end-session.dto';
import { StartSessionDto } from './dto/start-session.dto';

export interface SessionRequestContext {
  id: string;
  ownerId: string;
  partnerId: string | null;
  status: RequestStatus;
}

export interface SessionHalaqaContext {
  id: string;
  teacherId: string;
  status: HalaqaStatus;
  members: Array<{ userId: string; role: HalaqaMemberRole }>;
}

export interface SessionWithContext extends Session {
  request: SessionRequestContext | null;
  halaqa: SessionHalaqaContext | null;
}

export interface StartSessionResult {
  sessionId: string;
  kind: SessionKind;
  roomName: string;
  /**
   * Placeholder for a LiveKit access token. LiveKit is intentionally not
   * integrated yet; replace this with a real token minted server-side
   * (LIVEKIT_API_KEY / LIVEKIT_API_SECRET) before shipping real calls.
   */
  token: string;
  startedAt: string;
}

const contextInclude = {
  request: { select: { id: true, ownerId: true, partnerId: true, status: true } },
  halaqa: {
    select: {
      id: true,
      teacherId: true,
      status: true,
      members: { select: { userId: true, role: true } },
    },
  },
} as const;

@Injectable()
export class SessionsService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Opens a room for a request or a halaqa and returns the room name plus a
   * placeholder token. Only participants of the parent request/halaqa may open
   * a session.
   */
  async start(userId: string, dto: StartSessionDto): Promise<StartSessionResult> {
    if (dto.kind === SessionKind.REQUEST) {
      if (!dto.requestId) {
        throw new BadRequestException('requestId is required for REQUEST sessions');
      }
      const request = await this.prisma.recitationRequest.findUnique({
        where: { id: dto.requestId },
      });
      if (!request) {
        throw new NotFoundException('Request not found');
      }
      if (request.ownerId !== userId && request.partnerId !== userId) {
        throw new ForbiddenException('You are not a participant of this request');
      }
    } else {
      if (!dto.halaqaId) {
        throw new BadRequestException('halaqaId is required for HALAQA sessions');
      }
      const halaqa = await this.prisma.halaqa.findUnique({
        where: { id: dto.halaqaId },
        include: { members: { select: { userId: true } } },
      });
      if (!halaqa) {
        throw new NotFoundException('Halaqa not found');
      }
      const isParticipant =
        halaqa.teacherId === userId || halaqa.members.some((m) => m.userId === userId);
      if (!isParticipant) {
        throw new ForbiddenException('You are not a member of this halaqa');
      }
    }

    const session = await this.prisma.session.create({
      data: {
        kind: dto.kind,
        roomName: this.buildRoomName(dto.kind),
        requestId: dto.kind === SessionKind.REQUEST ? dto.requestId : null,
        halaqaId: dto.kind === SessionKind.HALAQA ? dto.halaqaId : null,
      },
    });

    return {
      sessionId: session.id,
      kind: session.kind,
      roomName: session.roomName,
      token: this.placeholderToken(session.roomName, userId),
      startedAt: session.startedAt.toISOString(),
    };
  }

  /** Ends a session (idempotent) and stores optional notes. */
  async end(id: string, userId: string, dto: EndSessionDto): Promise<SessionWithContext> {
    const session = await this.prisma.session.findUnique({
      where: { id },
      include: contextInclude,
    });

    if (!session) {
      throw new NotFoundException('Session not found');
    }
    this.assertParticipant(session, userId);

    if (session.endedAt) {
      return session;
    }

    return this.prisma.session.update({
      where: { id },
      data: {
        endedAt: new Date(),
        notes: dto.notes ?? session.notes,
      },
      include: contextInclude,
    });
  }

  private assertParticipant(session: SessionWithContext, userId: string): void {
    if (session.kind === SessionKind.REQUEST) {
      const request = session.request;
      if (!request || (request.ownerId !== userId && request.partnerId !== userId)) {
        throw new ForbiddenException('You are not a participant of this session');
      }
      return;
    }

    const halaqa = session.halaqa;
    const isMember = halaqa?.members.some((m) => m.userId === userId) ?? false;
    if (!halaqa || (halaqa.teacherId !== userId && !isMember)) {
      throw new ForbiddenException('You are not a member of this halaqa');
    }
  }

  private buildRoomName(kind: SessionKind): string {
    // LiveKit room names must be URL-safe: rafiqa-request-<hex>
    return `rafiqa-${kind.toLowerCase()}-${randomBytes(8).toString('hex')}`;
  }

  private placeholderToken(roomName: string, userId: string): string {
    const payload = { room: roomName, identity: userId, iss: 'rafiqa-dev' };
    return `dev-placeholder.${Buffer.from(JSON.stringify(payload), 'utf8').toString('base64url')}`;
  }
}
