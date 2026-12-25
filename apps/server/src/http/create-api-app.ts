import { networkInterfaces } from 'node:os';
import fastifyCookie from '@fastify/cookie';
import { Module, type Type } from '@nestjs/common';
import { APP_FILTER, NestFactory, Reflector } from '@nestjs/core';
import { FastifyAdapter, type NestFastifyApplication } from '@nestjs/platform-fastify';
import { Logger } from 'nestjs-pino';
import { ZodSerializerInterceptor, ZodValidationPipe } from 'nestjs-zod';
import { LoggingModule } from '../logging/logging.module.js';
import { ErrorTrackingFilter } from '../observability/error-tracking.js';
import { trustedProxies } from './trusted-proxies.js';

export async function createApiApp(module: Type): Promise<NestFastifyApplication> {
  @Module({
    imports: [LoggingModule, module],
    // Reports every 500 to Sentry, then answers as Nest's own filter does
    // (architecture §16).
    providers: [{ provide: APP_FILTER, useClass: ErrorTrackingFilter }],
  })
  class RootModule {}

  // nginx replaces X-Forwarded-For with the client address it sees, and the
  // header is believed from nginx's address only (architecture §15.5). Never
  // `true`: a client could then pick its own address for the limits, the
  // sessions and the audit log. Never a hop count: Fastify ignores one, and
  // every client would share nginx's address.
  const adapter = new FastifyAdapter({ trustProxy: trustedProxies(networkInterfaces()) });
  const app = await NestFactory.create<NestFastifyApplication>(RootModule, adapter, {
    bufferLogs: true,
    abortOnError: false,
  });
  app.useLogger(app.get(Logger));
  // Reads and sets the admin session cookie (architecture §10.3).
  await app.register(fastifyCookie);
  app.setGlobalPrefix('v1');
  app.useGlobalPipes(new ZodValidationPipe());
  // Responses declared with @ZodResponse are parsed by their schema, so a
  // route cannot return more or other than its documented model.
  app.useGlobalInterceptors(new ZodSerializerInterceptor(app.get(Reflector)));

  // The apps compute their clock offset from this header (RA §4.7), so it is
  // set as late as possible and on every response, errors included.
  app
    .getHttpAdapter()
    .getInstance()
    .addHook('onSend', async (_request, reply) => {
      reply.header('Server-Time', String(Date.now()));
    });

  return app;
}
