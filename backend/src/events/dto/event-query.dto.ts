import { Transform, Type } from 'class-transformer';
import { IsBoolean, IsIn, IsInt, IsOptional, IsString, Length, Max, Min } from 'class-validator';

const EVENT_OUTCOMES = ['success', 'failure', 'challenged', 'blocked'] as const;

export class EventQueryDto {
  @IsOptional()
  @IsString()
  @Length(1, 40)
  eventType?: string;

  @IsOptional()
  @IsIn(EVENT_OUTCOMES)
  outcome?: (typeof EVENT_OUTCOMES)[number];

  @IsOptional()
  @Transform(({ value }) =>
    value === 'true' ? true : value === 'false' ? false : value,
  )
  @IsBoolean()
  isSimulation?: boolean;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page = 1;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  limit = 50;
}
