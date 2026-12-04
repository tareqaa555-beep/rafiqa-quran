import { Module } from '@nestjs/common';
import { HalaqatController } from './halaqat.controller';
import { HalaqatService } from './halaqat.service';

@Module({
  controllers: [HalaqatController],
  providers: [HalaqatService],
  exports: [HalaqatService],
})
export class HalaqatModule {}
