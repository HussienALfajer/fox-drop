import { Writable } from 'node:stream';
import { DrizzleQueryError } from 'drizzle-orm';
import { pino } from 'pino';
import { describe, expect, it } from 'vitest';
import { loggerOptions, serializeRequest } from './logger-options.js';
import { REDACTED } from './redact.js';

function capture() {
  const lines: string[] = [];
  const stream = new Writable({
    write(chunk: Buffer, _encoding, done) {
      lines.push(chunk.toString());
      done();
    },
  });
  const logger = pino(loggerOptions('info'), stream);
  const line = () => lines.at(-1) ?? '';
  return { logger, line, json: () => JSON.parse(line()) as Record<string, unknown> };
}

const SECRETS =
  /482913|r-secret|a-secret|s-secret|f-secret|k-secret|t-secret|b-secret|963912345678|0912345678/;

describe('structured logs', () => {
  it('are JSON lines', () => {
    const { logger, json } = capture();

    logger.info({ orderId: 'abc' }, 'order placed');

    expect(json()).toMatchObject({ orderId: 'abc', msg: 'order placed' });
  });

  it('never contain codes or tokens, at any depth', () => {
    const { logger, line, json } = capture();

    logger.info({
      code: '482913',
      body: {
        otpCode: '482913',
        refresh_token: 'r-secret',
        nested: [{ fcmToken: 'f-secret' }],
        otpauthUri: 'otpauth://totp/x?secret=t-secret',
        backupCodes: ['b-secret'],
      },
      headers: {
        authorization: 'Bearer a-secret',
        cookie: 'sid=s-secret',
        'x-api-key': 'k-secret',
      },
    });

    expect(line()).not.toMatch(SECRETS);
    expect(json()).toMatchObject({ code: REDACTED, body: { otpCode: REDACTED } });
  });

  it('keep fields that only look like secrets', () => {
    const { logger, json } = capture();

    logger.info({ currencyCode: 'SYP', statusCode: 200 });

    expect(json()).toMatchObject({ currencyCode: 'SYP', statusCode: 200 });
  });

  it('never contain full phone numbers, in fields or in messages', () => {
    const { logger, line, json } = capture();

    logger.info({ phone: '+963912345678', mobile: 963912345678 }, 'code sent to 0912345678');

    expect(line()).not.toMatch(SECRETS);
    expect(json()).toMatchObject({ phone: '***78', mobile: '***78', msg: 'code sent to ***78' });
  });

  it.each([
    '+963912345678',
    '+963 912 345 678',
    '00963912345678',
    '963912345678',
    '0912345678',
    '0912-345-678',
    '963912345678@s.whatsapp.net',
    // One device of an account, as the WhatsApp library names it.
    '905321234567:3@s.whatsapp.net',
    '+44 7700 900123',
  ])('mask the phone number %s', (phone) => {
    const { logger, json } = capture();

    logger.info(`sending to ${phone}`);

    expect(json().msg).toMatch(/^sending to \*\*\*\d\d$/);
  });

  it('mask the number in a WhatsApp session’s address', () => {
    const { logger, json } = capture();

    logger.warn({ library: { address: '905321234567.0' } }, 'stored session is unreadable');

    expect(json().library).toEqual({ address: expect.stringMatching(/^\*\*\*\d\d$/) as string });
  });

  it('redact errors: message, stack and their own fields', () => {
    const { logger, line, json } = capture();
    const error = Object.assign(new Error('no user for +963912345678'), {
      detail: 'Key (phone)=(+963912345678) already exists',
      params: { code: '482913' },
      code: 'ECONNREFUSED',
    });

    logger.error(error);

    expect(line()).not.toMatch(SECRETS);
    expect(json()).toMatchObject({ err: { code: 'ECONNREFUSED' } });
  });

  it("redact a failed query's values and keep the query and its cause", () => {
    const { logger, line } = capture();
    const cause = new Error('connect ECONNREFUSED 127.0.0.1:5432');

    logger.error(
      new DrizzleQueryError(
        'select "id" where st_covers($1, $2)',
        [37.0463, 'شارع ١\n at the blue door', 36.5866],
        cause,
      ),
    );

    expect(line()).not.toMatch(/37\.0463|36\.5866|شارع/);
    expect(line()).toContain('st_covers($1, $2)');
    expect(line()).toContain('connect ECONNREFUSED 127.0.0.1:5432');
    expect(line()).toContain('logger-options.test.ts');
  });

  it('redact the fields of child loggers', () => {
    const { logger, line } = capture();

    logger.child({ phone: '+963912345678', token: 'a-secret' }).info('signed in');

    expect(line()).not.toMatch(SECRETS);
  });

  it('survive objects that refer to themselves', () => {
    const { logger, json } = capture();
    const order: Record<string, unknown> = { id: 'o-1' };
    order.self = order;

    logger.info({ order });

    expect(json()).toMatchObject({ order: { id: 'o-1' } });
  });

  it('log a request by its path only, without query or headers', () => {
    const request = {
      id: 'req-1',
      method: 'GET',
      url: '/v1/customer/orders?token=t-secret',
      headers: { authorization: 'Bearer a-secret' },
    };

    expect(serializeRequest(request)).toEqual({
      id: 'req-1',
      method: 'GET',
      path: '/v1/customer/orders',
    });
  });
});
