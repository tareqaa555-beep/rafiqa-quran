import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { JwtGuard } from '../auth/jwt-auth.guard';
import { AuthUser, CurrentUser } from '../common/decorators/current-user.decorator';
import { CreateRequestDto } from './dto/create-request.dto';
import { RequestWithPeople, RequestsService } from './requests.service';

@UseGuards(JwtGuard)
@Controller('requests')
export class RequestsController {
  constructor(private readonly requestsService: RequestsService) {}

  /** POST /api/requests */
  @Post()
  create(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateRequestDto,
  ): Promise<RequestWithPeople> {
    return this.requestsService.create(user.id, dto);
  }

  /** GET /api/requests — open requests, newest first */
  @Get()
  findOpen(): Promise<RequestWithPeople[]> {
    return this.requestsService.findOpen();
  }

  /** GET /api/requests/mine — requests created by the caller */
  @Get('mine')
  findMine(@CurrentUser() user: AuthUser): Promise<RequestWithPeople[]> {
    return this.requestsService.findMine(user.id);
  }

  /** POST /api/requests/:id/accept */
  @Post(':id/accept')
  accept(
    @CurrentUser() user: AuthUser,
    @Param('id') id: string,
  ): Promise<RequestWithPeople> {
    return this.requestsService.accept(id, user.id);
  }
}
