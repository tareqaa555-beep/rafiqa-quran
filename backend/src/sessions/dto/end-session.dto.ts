import { IsOptional, IsString, MaxLength } from 'class-validator';

export class EndSessionDto {
  /** Optional summary / evaluation written by whoever ends the session. */
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  notes?: string;
}
