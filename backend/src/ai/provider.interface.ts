/**
 * Provider abstraction («رفيقتي الذكية»).
 *
 * Every AI capability must go through this interface so models can be swapped
 * without touching the mobile app or the rest of the backend. API keys are read
 * from environment variables on the server only — never sent to clients.
 */

export type AiRole = 'system' | 'user' | 'assistant';

export interface AiChatMessage {
  role: AiRole;
  content: string;
}

export interface AiChatResult {
  /** Assistant text in Arabic. */
  content: string;
  /** Total tokens reported by the provider (0 when unknown). */
  tokens: number;
}

export interface AiTranscriptionResult {
  /** Raw speech-to-text output. Must be compared with the approved Quran text
   *  by a dedicated comparison engine before any correction is shown. */
  text: string;
  tokens: number;
}

export interface AiProvider {
  /** 'gemini' | 'openai' — used for logs and cost bookkeeping. */
  readonly name: string;

  /** Conversational teacher, memorisation tests, plans, teacher assistance. */
  chat(messages: AiChatMessage[]): Promise<AiChatResult>;

  /** Speech to text for recitation review (phase 2). */
  transcribe(audioUrl: string): Promise<AiTranscriptionResult>;
}
