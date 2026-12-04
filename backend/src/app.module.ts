import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { AiModule } from './ai/ai.module';
import { AdminModule } from './admin/admin.module';
import { AuthModule } from './auth/auth.module';
import { ContentModule } from './content/content.module';
import { NotificationsModule } from './notifications/notifications.module';
import { HealthController } from './health/health.controller';
import { HalaqatModule } from './halaqat/halaqat.module';
import { PlanModule } from './plan/plan.module';
import { PrismaModule } from './prisma/prisma.module';
import { RequestsModule } from './requests/requests.module';
import { RecordingsModule } from './recordings/recordings.module';
import { CommunityModule } from './community/community.module';
import { JourneyModule } from './journey/journey.module';
import { QuranModule } from './quran/quran.module';
import { QuizModule } from './tests/quiz.module';
import { RevisionModule } from './revision/revision.module';
import { TeachersModule } from './teachers/teachers.module';
import { RtcModule } from './rtc/rtc.module';
import { SessionsModule } from './sessions/sessions.module';
import { UsersModule } from './users/users.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    PrismaModule,
    AuthModule,
    UsersModule,
    RequestsModule,
    HalaqatModule,
    SessionsModule,
    AiModule,
    ContentModule,
    NotificationsModule,
    AdminModule,
    PlanModule,
    RtcModule,
    RecordingsModule,
    RevisionModule,
    JourneyModule,
    QuizModule,
    QuranModule,
    CommunityModule,
    TeachersModule,
  ],
  controllers: [HealthController],
})
export class AppModule {}
