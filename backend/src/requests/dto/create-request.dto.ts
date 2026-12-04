import { MediaMode, RequestType } from '@prisma/client';
import { Type } from 'class-transformer';
import { IsEnum, IsISO8601, IsInt, IsOptional, Max, Min } from 'class-validator';

/**
 * A shared-recitation request: which sura/ayat, memorisation or revision,
 * audio or video, and when the owner would like to recite.
 */
export class CreateRequestDto {
  @IsEnum(RequestType)
  type: RequestType;

  @IsEnum(MediaMode)
  mediaMode: MediaMode;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(114)
  sura: number;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(114)
  suraTo?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(5)
  @Max(120)
  durationMin?: number;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(286)
  ayahFrom: number;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(286)
  ayahTo: number;

  /** ISO-8601 datetime; optional. */
  @IsOptional()
  @IsISO8601()
  scheduledAt?: string;
}
