import { IsOptional, IsString, Length } from 'class-validator';

export class AiChatDto {
  @IsString()
  @Length(1, 2000)
  message: string;

  /** Continue an existing conversation; omit to start a new one. */
  @IsOptional()
  @IsString()
  conversationId?: string;
}
