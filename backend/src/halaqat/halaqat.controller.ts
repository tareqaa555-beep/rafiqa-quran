import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { HalaqaMember } from '@prisma/client';
import { JwtGuard } from '../auth/jwt-auth.guard';
import { AuthUser, CurrentUser } from '../common/decorators/current-user.decorator';
import { CreateHalaqaDto } from './dto/create-halaqa.dto';
import { HalaqaDetail, HalaqaSummary, HalaqatService } from './halaqat.service';

@UseGuards(JwtGuard)
@Controller('halaqa')
export class HalaqatController {
  constructor(private readonly halaqatService: HalaqatService) {}

  /** POST /api/halaqa — open a new halaqa (the caller becomes its teacher) */
  @Post()
  create(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateHalaqaDto,
  ): Promise<HalaqaSummary> {
    return this.halaqatService.create(user.id, dto);
  }

  /** GET /api/halaqa — open halaqat with member counts */
  @Get()
  findAll(): Promise<HalaqaSummary[]> {
    return this.halaqatService.findAll();
  }

  /** GET /api/halaqa/:id — halaqa with roster */
  @Get(':id')
  findOne(@Param('id') id: string): Promise<HalaqaDetail> {
    return this.halaqatService.findOne(id);
  }

  /** POST /api/halaqa/:id/join — 409 when the 10-learner cap is reached */
  @Post(':id/join')
  join(@CurrentUser() user: AuthUser, @Param('id') id: string): Promise<HalaqaMember> {
    return this.halaqatService.join(id, user.id);
  }
}
