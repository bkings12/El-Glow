import { createParamDecorator, ExecutionContext } from '@nestjs/common';

export const SalonId = createParamDecorator(
  (data: unknown, ctx: ExecutionContext): string => {
    const request = ctx.switchToHttp().getRequest<{ user?: { salonId: string } }>();
    const user = request.user;
    if (!user?.salonId) {
      throw new Error('SalonId not found on user');
    }
    return user.salonId;
  },
);
