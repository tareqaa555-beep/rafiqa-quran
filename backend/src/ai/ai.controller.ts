import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { JwtGuard } from '../auth/jwt-auth.guard';
import { AuthUser, CurrentUser } from '../common/decorators/current-user.decorator';
import {
  AiChatResponse,
  AiService,
  AiUsageSummary,
  ConversationSummary,
  ConversationWithMessages,
} from './ai.service';
import { AiChatDto } from './dto/ai-chat.dto';

@UseGuards(JwtGuard)
@Controller('ai')
export class AiController {
  constructor(private readonly aiService: AiService) {}

  /** POST /api/ai/chat — the smart teacher («رفيقتي الذكية») */
  @Post('chat')
  chat(@CurrentUser() user: AuthUser, @Body() dto: AiChatDto): Promise<AiChatResponse> {
    return this.aiService.chat(user.id, dto.message, dto.conversationId);
  }

  /** GET /api/ai/conversations */
  @Get('conversations')
  listConversations(@CurrentUser() user: AuthUser): Promise<ConversationSummary[]> {
    return this.aiService.listConversations(user.id);
  }

  /** GET /api/ai/conversations/:id */
  @Get('conversations/:id')
  getConversation(
    @CurrentUser() user: AuthUser,
    @Param('id') id: string,
  ): Promise<ConversationWithMessages> {
    return this.aiService.getConversation(user.id, id);
  }

  /** GET /api/ai/usage — today's messages vs. the daily limit */
  @Get('usage')
  getUsage(@CurrentUser() user: AuthUser): Promise<AiUsageSummary> {
    return this.aiService.getUsage(user.id);
  }
}
