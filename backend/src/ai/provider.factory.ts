import { Provider } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { AiProvider } from './provider.interface';
import { GeminiProvider } from './providers/gemini.provider';
import { OpenAiProvider } from './providers/openai.provider';

/** Injection token for the active provider. */
export const AI_PROVIDER = 'AI_PROVIDER';

/**
 * Picks the implementation at boot from the AI_PROVIDER env var, so switching
 * model vendors is a configuration change, not a code change.
 */
export const aiProviderFactory: Provider = {
  provide: AI_PROVIDER,
  inject: [ConfigService],
  useFactory: (config: ConfigService): AiProvider => {
    const requested = (config.get<string>('AI_PROVIDER') ?? 'gemini').toLowerCase();

    switch (requested) {
      case 'gemini':
        return new GeminiProvider(config);
      case 'openai':
        return new OpenAiProvider(config);
      default:
        throw new Error(
          `Unknown AI_PROVIDER "${requested}". Supported values: gemini, openai.`,
        );
    }
  },
};
