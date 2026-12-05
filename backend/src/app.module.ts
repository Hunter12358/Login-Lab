import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { TypeOrmModule, type TypeOrmModuleOptions } from '@nestjs/typeorm';
import { mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { AuthModule } from './auth/auth.module.js';
import { DashboardModule } from './dashboard/dashboard.module.js';
import { validateEnvironment } from './config/environment.js';
import { EventsModule } from './events/events.module.js';
import { HealthController } from './health/health.controller.js';
import { User } from './database/entities/user.entity.js';
import { SimulationsModule } from './simulations/simulations.module.js';
import { DemoUserSeeder } from './users/demo-user-seeder.service.js';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true, validate: validateEnvironment }),
    TypeOrmModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService): TypeOrmModuleOptions => {
        const path = config.getOrThrow<string>('DATABASE_PATH');
        if (path !== ':memory:') mkdirSync(dirname(resolve(path)), { recursive: true });

        return {
          type: 'better-sqlite3' as const,
          database: path === ':memory:' ? path : resolve(path),
          autoLoadEntities: true,
          synchronize:
            config.get<string>('NODE_ENV') !== 'production' &&
            config.get<boolean>('DATABASE_SYNCHRONIZE', true),
        } as TypeOrmModuleOptions;
      },
    }),
    TypeOrmModule.forFeature([User]),
    AuthModule,
    SimulationsModule,
    EventsModule,
    DashboardModule,
  ],
  controllers: [HealthController],
  providers: [DemoUserSeeder],
})
export class AppModule {}
