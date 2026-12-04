import { Type } from 'class-transformer';
import {
  IsInt,
  IsOptional,
  IsString,
  Length,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export class CreateHalaqaDto {
  @IsString()
  @Length(3, 120)
  title: string;

  /** تخصص الحلقة: حفظ، تجويد، مراجعة ... */
  @IsOptional()
  @IsString()
  @MaxLength(80)
  specialty?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(10)
  level?: number;

  /** The spec allows at most 10 learners per halaqa (plus the teacher). */
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(10)
  maxLearners?: number;

  @IsString()
  @Length(3, 200)
  schedule: string;
}
