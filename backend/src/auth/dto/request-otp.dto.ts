import { IsString, Matches } from 'class-validator';

/**
 * Phone-first signup (owner decision: no email accounts).
 * Accepts local Yemeni numbers (7XXXXXXXX) or E.164 with a leading +.
 */
export class RequestOtpDto {
  @IsString()
  @Matches(/^\+?[0-9]{7,15}$/, {
    message: 'phone must be a valid international phone number',
  })
  phone: string;
}
