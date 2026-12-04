import { SessionKind } from '@prisma/client';
import { IsEnum, IsOptional, IsString } from 'class-validator';

export class StartSessionDto {
  @IsEnum(SessionKind)
  kind: SessionKind;

  /** Required when kind = REQUEST. */
  @IsOptional()
  @IsString()
  requestId?: string;

  /** Required when kind = HALAQA. */
  @IsOptional()
  @IsString()
  halaqaId?: string;
}
