import { User } from '@prisma/client';

/**
 * Fields of a user that other members may see.
 * Phone numbers are deliberately excluded: they are personal data in a
 * women-only community and must never be exposed by list endpoints.
 */
export type PublicUser = Pick<User, 'id' | 'name' | 'city' | 'level' | 'verified'>;

/** Lighter card used for teachers (verification handled separately). */
export type PublicTeacher = Pick<User, 'id' | 'name' | 'city' | 'level'>;
