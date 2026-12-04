import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { AiController } from './ai.controller';
import { AiService } from './ai.service';
import { aiProviderFactory } from './provider.factory';

@Module({
  imports: [ConfigModule],
  controllers: [AiController],
  providers: [AiService, aiProviderFactory],
  exports: [AiService],
})
export class AiModule {}
