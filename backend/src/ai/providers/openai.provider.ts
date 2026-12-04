import { ConfigService } from '@nestjs/config';
import type {
  AiChatMessage,
  AiChatResult,
  AiProvider,
  AiTranscriptionResult,
} from '../provider.interface';

interface OpenAiChatResponse {
  choices?: Array<{ message?: { content?: string | null } }>;
  usage?: { total_tokens?: number };
  error?: { message?: string };
}

interface OpenAiTranscriptionResponse {
  text?: string;
  error?: { message?: string };
}

const DEFAULT_BASE_URL = 'https://api.openai.com/v1';
const DEFAULT_MODEL = 'gpt-4o-mini';
const DEFAULT_TRANSCRIBE_MODEL = 'whisper-1';

/**
 * OpenAI implementation (chat completions + whisper transcription).
 * Docs: https://platform.openai.com/docs/api-reference
 */
export class OpenAiProvider implements AiProvider {
  readonly name = 'openai';

  private readonly apiKey?: string;
  private readonly model: string;
  private readonly transcribeModel: string;
  private readonly baseUrl: string;

  constructor(config: ConfigService) {
    this.apiKey = config.get<string>('OPENAI_API_KEY');
    this.model = config.get<string>('OPENAI_MODEL') ?? DEFAULT_MODEL;
    this.transcribeModel =
      config.get<string>('OPENAI_TRANSCRIBE_MODEL') ?? DEFAULT_TRANSCRIBE_MODEL;
    this.baseUrl = config.get<string>('OPENAI_BASE_URL') ?? DEFAULT_BASE_URL;
  }

  async chat(messages: AiChatMessage[]): Promise<AiChatResult> {
    const key = this.requireKey();

    const response = await fetch(`${this.baseUrl}/chat/completions`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${key}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: this.model,
        temperature: 0.4,
        messages: messages.map((m) => ({ role: m.role, content: m.content })),
      }),
    });

    const data = (await response.json()) as OpenAiChatResponse;

    if (!response.ok) {
      throw new Error(
        `OpenAI request failed (${response.status}): ${data.error?.message ?? 'unknown error'}`,
      );
    }

    const content = data.choices?.[0]?.message?.content?.trim() ?? '';
    if (!content) {
      throw new Error('OpenAI returned an empty response');
    }

    return { content, tokens: data.usage?.total_tokens ?? 0 };
  }

  async transcribe(audioUrl: string): Promise<AiTranscriptionResult> {
    const key = this.requireKey();

    // OpenAI needs the audio bytes, not a URL: download the recording first.
    const audioResponse = await fetch(audioUrl);
    if (!audioResponse.ok) {
      throw new Error(`Unable to download recording (${audioResponse.status})`);
    }
    const buffer = Buffer.from(await audioResponse.arrayBuffer());
    const contentType = audioResponse.headers.get('content-type') ?? 'audio/mpeg';

    const form = new FormData();
    form.append('file', new Blob([buffer], { type: contentType }), 'recitation.mp3');
    form.append('model', this.transcribeModel);
    form.append('language', 'ar');
    form.append('response_format', 'json');

    const response = await fetch(`${this.baseUrl}/audio/transcriptions`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${key}` },
      body: form,
    });

    const data = (await response.json()) as OpenAiTranscriptionResponse;

    if (!response.ok) {
      throw new Error(
        `OpenAI transcription failed (${response.status}): ${data.error?.message ?? 'unknown error'}`,
      );
    }

    return { text: (data.text ?? '').trim(), tokens: 0 };
  }

  private requireKey(): string {
    if (!this.apiKey) {
      throw new Error(
        'OPENAI_API_KEY is not configured. Set it in the server environment (never in the mobile app).',
      );
    }
    return this.apiKey;
  }
}
