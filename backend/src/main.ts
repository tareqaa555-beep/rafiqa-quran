import 'reflect-metadata';
import { Logger, ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';

/**
 * Application bootstrap.
 * - every route lives under /api
 * - input is validated and stripped of unknown fields
 * - CORS is open so the Flutter app (and the admin panel) can call the API
 */
async function bootstrap(): Promise<void> {
  const app = await NestFactory.create(AppModule, {
    logger: ['error', 'warn', 'log'],
  });

  app.setGlobalPrefix('api');

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      transform: true,
      forbidNonWhitelisted: false,
    }),
  );

  app.enableCors({
    origin: true,
    credentials: true,
    methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE', 'OPTIONS'],
  });

  const port = Number.parseInt(process.env.PORT ?? '3000', 10) || 3000;

  // 0.0.0.0 so the service is reachable from a container / reverse proxy.
  await app.listen(port, '0.0.0.0');

  Logger.log(`رفيقة القرآن API listening on http://0.0.0.0:${port}/api`, 'Bootstrap');
}

void bootstrap();
