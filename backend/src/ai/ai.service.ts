import {
  ForbiddenException,
  HttpException,
  HttpStatus,
  Inject,
  Injectable,
  Logger,
  NotFoundException,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  AiConversation,
  AiMessage,
  AiMessageRole,
  AiUsage,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AI_PROVIDER } from './provider.factory';
import type { AiChatMessage, AiChatResult, AiProvider } from './provider.interface';
import { RAFIQA_SYSTEM_PROMPT } from './prompts/system-prompt';

const DEFAULT_DAILY_MESSAGE_LIMIT = 20;
const MAX_HISTORY_MESSAGES = 20;

export interface AiUsageSummary {
  day: string;
  messagesUsed: number;
  dailyLimit: number;
  tokens: number;
  costCents: number;
}

export interface AiChatResponse {
  conversationId: string;
  reply: string;
  provider: string;
  usage: AiUsageSummary;
}

export interface ConversationSummary extends AiConversation {
  _count: { messages: number };
}

export interface ConversationWithMessages extends AiConversation {
  messages: AiMessage[];
}

@Injectable()
export class AiService {
  private readonly logger = new Logger(AiService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
    @Inject(AI_PROVIDER) private readonly provider: AiProvider,
  ) {}

  /**
   * POST /api/ai/chat — one user turn plus the assistant reply.
   * Enforces the per-user daily message budget before spending any tokens.
   */
  async chat(userId: string, message: string, conversationId?: string): Promise<AiChatResponse> {
    await this.enforceDailyLimit(userId);

    const conversation = await this.resolveConversation(userId, conversationId);
    const history = await this.loadHistory(conversation.id);

    const messages: AiChatMessage[] = [
      { role: 'system', content: RAFIQA_SYSTEM_PROMPT },
      ...history,
      { role: 'user', content: message },
    ];

    let result: AiChatResult;
    try {
      result = await this.provider.chat(messages);
    } catch (error) {
      const detail = error instanceof Error ? error.message : 'unknown provider error';
      this.logger.error(`AI chat failed for user ${userId}: ${detail}`);
      throw new ServiceUnavailableException(
        `تعذر الوصول إلى رفيقتي الذكية حالياً: ${detail}`,
      );
    }

    // Persist the turn only after a successful answer, so a failed call never
    // leaves a dangling question in the history.
    await this.prisma.aiMessage.create({
      data: { conversationId: conversation.id, role: AiMessageRole.user, content: message },
    });
    await this.prisma.aiMessage.create({
      data: {
        conversationId: conversation.id,
        role: AiMessageRole.assistant,
        content: result.content,
      },
    });

    const usage = await this.recordUsage(userId, result.tokens);

    return {
      conversationId: conversation.id,
      reply: result.content,
      provider: this.provider.name,
      usage: this.toUsageSummary(usage),
    };
  }

  /** Recent conversations for the AI screen. */
  listConversations(userId: string): Promise<ConversationSummary[]> {
    return this.prisma.aiConversation.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 50,
      include: { _count: { select: { messages: true } } },
    });
  }

  /** One conversation with its full message log (owner only). */
  async getConversation(userId: string, id: string): Promise<ConversationWithMessages> {
    const conversation = await this.prisma.aiConversation.findUnique({
      where: { id },
      include: { messages: { orderBy: { createdAt: 'asc' } } },
    });

    if (!conversation) {
      throw new NotFoundException('Conversation not found');
    }
    if (conversation.userId !== userId) {
      throw new ForbiddenException('This conversation belongs to another user');
    }
    return conversation;
  }

  /** Today's usage vs. the configured limit. */
  async getUsage(userId: string): Promise<AiUsageSummary> {
    const day = this.today();
    const usage = await this.prisma.aiUsage.findUnique({
      where: { userId_day: { userId, day } },
    });

    return this.toUsageSummary(
      usage ?? {
        id: '',
        userId,
        day,
        messages: 0,
        tokens: 0,
        costCents: 0,
        updatedAt: new Date(),
      },
    );
  }

  // -------------------------------------------------------------------------
  // Internals
  // -------------------------------------------------------------------------

  private async resolveConversation(
    userId: string,
    conversationId?: string,
  ): Promise<AiConversation> {
    if (!conversationId) {
      return this.prisma.aiConversation.create({
        data: { userId, title: 'محادثة جديدة' },
      });
    }

    const existing = await this.prisma.aiConversation.findUnique({
      where: { id: conversationId },
    });
    if (!existing) {
      throw new NotFoundException('Conversation not found');
    }
    if (existing.userId !== userId) {
      throw new ForbiddenException('This conversation belongs to another user');
    }
    return existing;
  }

  private async loadHistory(conversationId: string): Promise<AiChatMessage[]> {
    const rows = await this.prisma.aiMessage.findMany({
      where: { conversationId },
      orderBy: { createdAt: 'desc' },
      take: MAX_HISTORY_MESSAGES,
    });

    return rows.reverse().map((row) => ({
      role: row.role === AiMessageRole.assistant ? 'assistant' : 'user',
      content: row.content,
    }));
  }

  private async enforceDailyLimit(userId: string): Promise<void> {
    const day = this.today();
    const limit = this.dailyLimit();
    const usage = await this.prisma.aiUsage.findUnique({
      where: { userId_day: { userId, day } },
    });

    if (usage && usage.messages >= limit) {
      throw new HttpException(
        `بلغتِ الحد اليومي لرسائل رفيقتي الذكية (${limit} رسالة في اليوم). جرّبي غداً بإذن الله.`,
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
  }

  private async recordUsage(userId: string, tokens: number): Promise<AiUsage> {
    const day = this.today();

    return this.prisma.aiUsage.upsert({
      where: { userId_day: { userId, day } },
      create: {
        userId,
        day,
        messages: 1,
        tokens,
        costCents: this.estimateCostCents(tokens),
      },
      update: {
        messages: { increment: 1 },
        tokens: { increment: tokens },
        costCents: { increment: this.estimateCostCents(tokens) },
      },
    });
  }

  private toUsageSummary(usage: AiUsage): AiUsageSummary {
    return {
      day: usage.day,
      messagesUsed: usage.messages,
      dailyLimit: this.dailyLimit(),
      tokens: usage.tokens,
      costCents: usage.costCents,
    };
  }

  /** UTC calendar day (YYYY-MM-DD) used as the budget bucket. */
  private today(): string {
    return new Date().toISOString().slice(0, 10);
  }

  private dailyLimit(): number {
    const raw = this.config.get<string>('AI_DAILY_MESSAGE_LIMIT');
    const parsed = raw ? Number.parseInt(raw, 10) : Number.NaN;
    return Number.isFinite(parsed) && parsed > 0 ? parsed : DEFAULT_DAILY_MESSAGE_LIMIT;
  }

  /** Conservative upper bound used for the cost counter (1 cent / 1K tokens). */
  private estimateCostCents(tokens: number): number {
    return Math.ceil((tokens / 1000) * 1);
  }
}
