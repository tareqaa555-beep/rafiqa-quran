import { Injectable, NotFoundException } from '@nestjs/common';
import { Achievement, User, UserAchievement } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { UpdateProfileDto } from './dto/update-profile.dto';

export interface UserAchievementWithBadge extends UserAchievement {
  achievement: Achievement;
}

/** Profile payload for the profile & achievements screen. */
export interface UserProfile extends User {
  achievements: UserAchievementWithBadge[];
  _count: {
    requests: number;
    recordings: number;
    halaqaMembers: number;
  };
}

@Injectable()
export class UsersService {
  constructor(private readonly prisma: PrismaService) {}

  async findById(id: string): Promise<User> {
    const user = await this.prisma.user.findUnique({ where: { id } });
    if (!user) {
      throw new NotFoundException('User not found');
    }
    return user;
  }

  async getProfile(id: string): Promise<UserProfile> {
    const user = await this.prisma.user.findUnique({
      where: { id },
      include: {
        achievements: { include: { achievement: true } },
        _count: { select: { requests: true, recordings: true, halaqaMembers: true } },
      },
    });

    if (!user) {
      throw new NotFoundException('User not found');
    }
    return user;
  }

  async updateProfile(id: string, dto: UpdateProfileDto): Promise<User> {
    await this.findById(id);
    return this.prisma.user.update({
      where: { id },
      data: {
        name: dto.name,
        city: dto.city,
        level: dto.level,
      },
    });
  }
}
