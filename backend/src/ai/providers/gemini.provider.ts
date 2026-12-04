import { ConfigService } from '@nestjs/config';
import type {
  AiChatMessage,
  AiChatResult,
  AiProvider,
  AiTranscriptionResult,
} from '../provider.interface';

interface GeminiPart {
  text?: string;
}

interface GeminiResponse {
  candidates?: Array<{ content?: { parts?: GeminiPart[] } }>;
  usageMetadata?: { totalTokenCount?: number };
  error?: { message?: string };
}

const DEFAULT_BASE_URL = 'https://generativelanguage.googleapis.com/v1beta';
const DEFAULT_MODEL = 'gemini-1.5-flash';

/**
 * Google Gemini implementation.
 * Docs: https://ai.google.dev/api/generate-content
 */
export class GeminiProvider implements AiProvider {
  readonly name = 'gemini';

  private readonly apiKey?: string;
  private readonly model: string;
  private readonly baseUrl: string;

  constructor(config: ConfigService) {
    this.apiKey = config.get<string>('GEMINI_API_KEY');
    this.model = config.get<string>('GEMINI_MODEL') ?? DEFAULT_MODEL;
    this.baseUrl = config.get<string>('GEMINI_BASE_URL') ?? DEFAULT_BASE_URL;
  }

  async chat(messages: AiChatMessage[]): Promise<AiChatResult> {
    const key = this.requireKey();

    const systemText = messages
      .filter((m) => m.role === 'system')
      .map((m) => m.content)
      .join('\n\n');

    const contents = messages
      .filter((m) => m.role !== 'system')
      .map((m) => ({
        // Gemini calls the assistant side "model".
        role: m.role === 'assistant' ? 'model' : 'user',
        parts: [{ text: m.content }],
      }));

    const body: Record<string, unknown> = {
      contents,
      generationConfig: { temperature: 0.4, maxOutputTokens: 2048 },
    };
    if (systemText) {
      body.systemInstruction = { parts: [{ text: systemText }] };
    }

    const data = await this.post(key, `${this.model}:generateContent`, body);
    const content = this.extractText(data);

    if (!content) {
      throw new Error('Gemini returned an empty response');
    }

    return { content, tokens: data.usageMetadata?.totalTokenCount ?? 0 };
  }

  async transcribe(audioUrl: string): Promise<AiTranscriptionResult> {
    const key = this.requireKey();

    const body: Record<string, unknown> = {
      contents: [
        {
          role: 'user',
          parts: [
            { fileData: { fileUri: audioUrl, mimeType: 'audio/mpeg' } },
            {
              text: 'حوّلي التلاوة التالية إلى نص عربي كما هي، دون تصحيح أو إضافة أو حذف.',
            },
          ],
        },
      ],
      generationConfig: { temperature: 0 },
    };

    const data = await this.post(key, `${this.model}:generateContent`, body);
    const text = this.extractText(data);

    if (!text) {
      throw new Error('Gemini returned an empty transcription');
    }

    return { text, tokens: data.usageMetadata?.totalTokenCount ?? 0 };
  }

  private requireKey(): string {
    if (!this.apiKey) {
      throw new Error(
        'GEMINI_API_KEY is not configured. Set it in the server environment (never in the mobile app).',
      );
    }
    return this.apiKey;
  }

  private async post(
    key: string,
    action: string,
    body: Record<string, unknown>,
  ): Promise<GeminiResponse> {
    const url = `${this.baseUrl}/models/${action}?key=${encodeURIComponent(key)}`;
    const response = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });

    const data = (await response.json()) as GeminiResponse;

    if (!response.ok) {
      const detail = data.error?.message ?? 'unknown error';
      throw new Error(`Gemini request failed (${response.status}): ${detail}`);
    }

    return data;
  }

  private extractText(data: GeminiResponse): string {
    const parts = data.candidates?.[0]?.content?.parts ?? [];
    return parts
      .map((part) => part.text ?? '')
      .join('')
      .trim();
  }
}
