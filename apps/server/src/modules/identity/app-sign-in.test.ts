import 'reflect-metadata';
import { randomBytes, randomInt, randomUUID } from 'node:crypto';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { decodeProtectedHeader } from 'jose';
import pg from 'pg';
import { afterAll, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { Valkey } from 'iovalkey';
import { ApiModule } from '../../api.module.js';
import { startTestDatabase, type TestDatabase } from '../../database/test-database.js';
import { createApiApp } from '../../http/create-api-app.js';
import { startTestValkey, type TestValkey } from '../../valkey/test-valkey.js';
import { type SettingKey, SettingsService } from '../settings/index.js';
import { AppSessionsService, RefreshRefusedError } from './app-sessions.service.js';
import {
  AppSignInService,
  CodeRequestRefusedError,
  SignInCodeRefusedError,
} from './app-sign-in.service.js';
import { APP_CHECK_VERIFIER, type AppCheckVerifier } from './app-check.js';
import { CODE_SENDER, type DevelopmentCodeSender } from './code-sender.js';
import { ACCESS_TOKEN_MINUTES, KEY_ROTATION_DAYS } from './app-signing-keys.js';

// App phone sign-in (architecture §8.3.1–8.3.2, §15.1) on a fresh database and
// Valkey, served by the API app as in production, as the application role.
let database: TestDatabase;
let cache: TestValkey;
let app: NestFastifyApplication;
let sql: pg.Pool;
let valkey: Valkey;
let signIn: AppSignInService;
let sessions: AppSessionsService;
let settings: SettingsService;
let sender: DevelopmentCodeSender;

const context = { ipAddress: '203.0.113.9', device: 'FOX DROP customer 1.0 (Android 15)' };
const MINUTE = 60_000;

beforeAll(async () => {
  [database, cache] = await Promise.all([startTestDatabase(), startTestValkey()]);
  process.env.DATABASE_URL = database.appUrl;
  process.env.VALKEY_URL = cache.url;
  process.env.IDENTITY_ENCRYPTION_KEY = randomBytes(32).toString('base64');
  process.env.FOX_DROP_ENVIRONMENT = 'development';
  sql = new pg.Pool({ connectionString: database.appUrl });
  valkey = new Valkey(cache.url);
  app = await createApiApp(ApiModule);
  await app.init();
  await app.getHttpAdapter().getInstance().ready();
  signIn = app.get(AppSignInService);
  sessions = app.get(AppSessionsService);
  settings = app.get(SettingsService);
  sender = app.get(CODE_SENDER);
}, 300_000);

afterAll(async () => {
  await app?.close();
  valkey?.disconnect();
  await sql?.end();
  await Promise.all([database?.stop(), cache?.stop()]);
});

beforeEach(async () => {
  await valkey.flushall();
});

// A Syrian mobile no other test uses.
function newPhone(): string {
  return `+9639${randomInt(100_000_000).toString().padStart(8, '0')}`;
}

// A German mobile no other test uses (CU U3: any country).
function newGermanPhone(): string {
  return `+49151${randomInt(100_000_000).toString().padStart(8, '0')}`;
}

async function changeSetting(key: SettingKey, value: number | boolean) {
  await settings.update(key, {}, value, {
    editor: { id: '0190f3a0-0000-7000-8000-000000000001', roles: ['OWN'] },
    context,
    reason: 'test',
  });
}

function request(phone: string, deviceId: string, now: Date, ipAddress = context.ipAddress) {
  return signIn.requestCode({ party: 'customer', phone, deviceId }, { ...context, ipAddress }, now);
}

async function refusal(promise: Promise<unknown>): Promise<unknown> {
  try {
    await promise;
  } catch (error) {
    if (error instanceof CodeRequestRefusedError) {
      return { refusal: error.refusal, retryAfterSec: error.retryAfterSec };
    }
    if (error instanceof SignInCodeRefusedError) {
      return { refusal: error.refusal, attemptsLeft: error.attemptsLeft };
    }
    if (error instanceof RefreshRefusedError) return { refusal: 'refresh' };
    throw error;
  }
  return 'accepted';
}

async function signedIn(phone = newPhone(), deviceId = randomUUID(), now = new Date()) {
  await request(phone, deviceId, now);
  const code = sender.lastCode(phone)!;
  return signIn.signIn({ party: 'customer', phone, deviceId, code }, context, now);
}

describe('the sign-in code (architecture §8.3.2)', () => {
  it('is 6 digits, stored only as a keyed hash with the number, device and expiry', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    const now = new Date();
    const answer = await request(phone, deviceId, now);
    expect(answer).toEqual({
      channel: 'whatsapp',
      resendAfterSec: 60,
      expiresAt: new Date(now.getTime() + 5 * MINUTE),
    });
    const code = sender.lastCode(phone)!;
    expect(code).toMatch(/^\d{6}$/);
    const { rows } = await sql.query('SELECT * FROM identity.app_sign_in_codes');
    const stored = JSON.stringify(rows);
    expect(stored).not.toContain(phone);
    expect(stored).not.toContain(phone.slice(1));
    const row = rows.find((r) => r.device_id === deviceId)!;
    // No column holds the code; it is a 64-hex hash. A substring check of six
    // random digits against every row's hashes could match by chance.
    expect(Object.values(row)).not.toContain(code);
    expect(row.code_hash).toMatch(/^[0-9a-f]{64}$/);
    expect(row.expires_at).toEqual(new Date(now.getTime() + 5 * MINUTE));
  });

  it('signs in with the right code once, and never again with it', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    const now = new Date();
    await request(phone, deviceId, now);
    const code = sender.lastCode(phone)!;
    const result = await signIn.signIn({ party: 'customer', phone, deviceId, code }, context, now);
    expect(result.newAccount).toBe(true);
    expect(result.accessToken).toBeTruthy();
    expect(result.refreshToken).toBeTruthy();
    expect(
      await refusal(signIn.signIn({ party: 'customer', phone, deviceId, code }, context, now)),
    ).toEqual({ refusal: 'code_expired', attemptsLeft: 0 });
  });

  it('signs an existing account in again, without a new account', async () => {
    const phone = newPhone();
    const first = await signedIn(phone, randomUUID(), new Date(Date.now() - 2 * MINUTE));
    const again = await signedIn(phone);
    expect(again.newAccount).toBe(false);
    expect(again.accountId).toBe(first.accountId);
  });

  it('refuses it after otp.validity_min', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    const now = new Date();
    await request(phone, deviceId, now);
    const code = sender.lastCode(phone)!;
    const later = new Date(now.getTime() + 5 * MINUTE);
    expect(
      await refusal(signIn.signIn({ party: 'customer', phone, deviceId, code }, context, later)),
    ).toEqual({ refusal: 'code_expired', attemptsLeft: 0 });
  });

  it('refuses it from another device', async () => {
    const phone = newPhone();
    const now = new Date();
    await request(phone, randomUUID(), now);
    const code = sender.lastCode(phone)!;
    expect(
      await refusal(
        signIn.signIn({ party: 'customer', phone, deviceId: randomUUID(), code }, context, now),
      ),
    ).toEqual({ refusal: 'code_expired', attemptsLeft: 0 });
  });

  it('ends after otp.max_attempts wrong codes, the right one included after', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    const now = new Date();
    await request(phone, deviceId, now);
    const code = sender.lastCode(phone)!;
    const wrong = code === '000000' ? '000001' : '000000';
    const answers = [];
    for (let attempt = 0; attempt < 5; attempt += 1) {
      answers.push(
        await refusal(
          signIn.signIn({ party: 'customer', phone, deviceId, code: wrong }, context, now),
        ),
      );
    }
    // Slice D.11a (owner's answer (b)): the attempt that reaches
    // otp.max_attempts, and every one after, says the attempts are used up.
    expect(answers).toEqual([
      ...[4, 3, 2, 1].map((attemptsLeft) => ({ refusal: 'wrong_code', attemptsLeft })),
      { refusal: 'attempts_used', attemptsLeft: 0 },
    ]);
    expect(
      await refusal(signIn.signIn({ party: 'customer', phone, deviceId, code }, context, now)),
    ).toEqual({ refusal: 'attempts_used', attemptsLeft: 0 });
  });

  it('opens a new code after the attempts are used up, with its own attempts', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    const now = new Date();
    await request(phone, deviceId, now);
    const wrongFor = (code: string) => (code === '000000' ? '000001' : '000000');
    const first = sender.lastCode(phone)!;
    for (let attempt = 0; attempt < 5; attempt += 1) {
      await refusal(
        signIn.signIn({ party: 'customer', phone, deviceId, code: wrongFor(first) }, context, now),
      );
    }
    const later = new Date(now.getTime() + 2 * MINUTE);
    await request(phone, deviceId, later);
    const second = sender.lastCode(phone)!;
    expect(
      await refusal(
        signIn.signIn(
          { party: 'customer', phone, deviceId, code: wrongFor(second) },
          context,
          later,
        ),
      ),
    ).toEqual({ refusal: 'wrong_code', attemptsLeft: 4 });
  });

  it('answers code_expired, not attempts_used, for a used-up code of another device', async () => {
    const phone = newPhone();
    const now = new Date();
    const deviceId = randomUUID();
    await request(phone, deviceId, now);
    const code = sender.lastCode(phone)!;
    const wrong = code === '000000' ? '000001' : '000000';
    for (let attempt = 0; attempt < 5; attempt += 1) {
      await refusal(
        signIn.signIn({ party: 'customer', phone, deviceId, code: wrong }, context, now),
      );
    }
    expect(
      await refusal(
        signIn.signIn({ party: 'customer', phone, deviceId: randomUUID(), code }, context, now),
      ),
    ).toEqual({ refusal: 'code_expired', attemptsLeft: 0 });
  });

  it('keeps one active code per number: a new request ends the old one', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    const now = new Date();
    await request(phone, deviceId, now);
    const first = sender.lastCode(phone)!;
    const later = new Date(now.getTime() + MINUTE);
    await request(phone, deviceId, later);
    const second = sender.lastCode(phone)!;
    if (first !== second) {
      expect(
        await refusal(
          signIn.signIn({ party: 'customer', phone, deviceId, code: first }, context, later),
        ),
      ).toMatchObject({ refusal: 'wrong_code' });
    }
    const { rows } = await sql.query(
      'SELECT count(*)::int AS open FROM identity.app_sign_in_codes WHERE ended_at IS NULL AND device_id = $1',
      [deviceId],
    );
    expect(rows[0].open).toBe(1);
    expect(
      (await signIn.signIn({ party: 'customer', phone, deviceId, code: second }, context, later))
        .accessToken,
    ).toBeTruthy();
  });

  it('waits otp.resend_after_sec between two codes to one number', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    const now = new Date();
    await request(phone, deviceId, now);
    expect(await refusal(request(phone, deviceId, new Date(now.getTime() + 20_000)))).toEqual({
      refusal: 'resend_wait',
      retryAfterSec: 40,
    });
    expect(await refusal(request(phone, deviceId, new Date(now.getTime() + 60_000)))).toBe(
      'accepted',
    );
  });

  it('reads the code settings at each request', async () => {
    await changeSetting('otp.validity_min', 2);
    await changeSetting('otp.max_attempts', 1);
    try {
      const phone = newPhone();
      const deviceId = randomUUID();
      const now = new Date();
      expect((await request(phone, deviceId, now)).expiresAt).toEqual(
        new Date(now.getTime() + 2 * MINUTE),
      );
      const code = sender.lastCode(phone)!;
      const wrong = code === '000000' ? '000001' : '000000';
      expect(
        await refusal(
          signIn.signIn({ party: 'customer', phone, deviceId, code: wrong }, context, now),
        ),
        // Slice D.11a: the one attempt allowed used the code up.
      ).toEqual({ refusal: 'attempts_used', attemptsLeft: 0 });
    } finally {
      await changeSetting('otp.validity_min', 5);
      await changeSetting('otp.max_attempts', 5);
    }
  });

  it('answers alike whether the number has an account or not', async () => {
    const known = newPhone();
    await signedIn(known, randomUUID(), new Date(Date.now() - 2 * MINUTE));
    const now = new Date();
    const forKnown = await request(known, randomUUID(), now);
    const forNew = await request(newPhone(), randomUUID(), now);
    expect(forKnown).toEqual(forNew);
  });
});

describe('the request limits (architecture §8.3.3 item 2, AP Appendix A)', () => {
  it('allows otp.number_hourly_max codes per number per hour', async () => {
    const phone = newPhone();
    const start = new Date();
    for (let i = 0; i < 3; i += 1) {
      await request(phone, randomUUID(), new Date(start.getTime() + i * 2 * MINUTE));
    }
    expect(
      await refusal(request(phone, randomUUID(), new Date(start.getTime() + 10 * MINUTE))),
    ).toEqual({ refusal: 'hourly_limit', retryAfterSec: 50 * 60 });
    expect(
      await refusal(request(phone, randomUUID(), new Date(start.getTime() + 60 * MINUTE))),
    ).toBe('accepted');
  });

  it('allows otp.number_daily_max codes per number per day', async () => {
    const phone = newPhone();
    const start = new Date();
    for (let i = 0; i < 6; i += 1) {
      await request(phone, randomUUID(), new Date(start.getTime() + i * 61 * MINUTE));
    }
    const day = new Date(start.getTime() + 7 * 61 * MINUTE);
    expect(await refusal(request(phone, randomUUID(), day))).toMatchObject({
      refusal: 'daily_limit',
    });
  });

  // Owner decision 2026-11-24: a number outside Syria and Turkey gets
  // otp.number_daily_max_abroad codes a day.
  it('allows otp.number_daily_max_abroad codes per day to a number abroad', async () => {
    const abroad = newGermanPhone();
    const syrian = newPhone();
    const start = new Date();
    for (let i = 0; i < 3; i += 1) {
      const at = new Date(start.getTime() + i * 61 * MINUTE);
      await request(abroad, randomUUID(), at);
      await request(syrian, randomUUID(), at);
    }
    const fourth = new Date(start.getTime() + 3 * 61 * MINUTE);
    expect(await refusal(request(abroad, randomUUID(), fourth))).toMatchObject({
      refusal: 'daily_limit',
    });
    expect(await refusal(request(syrian, randomUUID(), fourth))).toBe('accepted');
  });

  it('reads otp.number_daily_max_abroad at each request', async () => {
    const abroad = newGermanPhone();
    const start = new Date();
    await changeSetting('otp.number_daily_max_abroad', 1);
    try {
      await request(abroad, randomUUID(), start);
      expect(
        await refusal(request(abroad, randomUUID(), new Date(start.getTime() + 61 * MINUTE))),
      ).toMatchObject({ refusal: 'daily_limit' });
    } finally {
      await changeSetting('otp.number_daily_max_abroad', 3);
    }
  });

  it('allows otp.device_daily_max codes per device per day', async () => {
    const deviceId = randomUUID();
    const now = new Date();
    for (let i = 0; i < 6; i += 1) await request(newPhone(), deviceId, now);
    expect(await refusal(request(newPhone(), deviceId, now))).toMatchObject({
      refusal: 'daily_limit',
    });
  });

  it('allows otp.ip_hourly_max requests per IP address per hour, refused ones included', async () => {
    await changeSetting('otp.ip_hourly_max', 3);
    try {
      const now = new Date();
      const phone = newPhone();
      await request(phone, randomUUID(), now, '198.51.100.4');
      await refusal(request(phone, randomUUID(), now, '198.51.100.4'));
      await request(newPhone(), randomUUID(), now, '198.51.100.4');
      expect(await refusal(request(newPhone(), randomUUID(), now, '198.51.100.4'))).toMatchObject({
        refusal: 'ip_limit',
      });
      expect(await refusal(request(newPhone(), randomUUID(), now, '198.51.100.5'))).toBe(
        'accepted',
      );
    } finally {
      await changeSetting('otp.ip_hourly_max', 30);
    }
  });
});

// Slice D.16a (owner decisions 2026-11-28, 2026-12-25): one count of the codes
// to every number outside Syria and Turkey, for the three apps together.
describe('the cap on codes abroad (otp.abroad_daily_max, architecture §8.3.3 item 2)', () => {
  const HOUR = 60 * MINUTE;

  async function withCap(max: number, run: () => Promise<void>) {
    await changeSetting('otp.abroad_daily_max', max);
    try {
      await run();
    } finally {
      await changeSetting('otp.abroad_daily_max', 100);
    }
  }

  it('holds across numbers, devices, addresses and apps, with the time until a place opens', async () => {
    await withCap(2, async () => {
      const start = new Date();
      await request(newGermanPhone(), randomUUID(), start, '198.51.100.20');
      await signIn.requestCode(
        { party: 'captain', phone: newGermanPhone(), deviceId: randomUUID(), join: true },
        { ...context, ipAddress: '198.51.100.21' },
        new Date(start.getTime() + HOUR),
      );
      const later = new Date(start.getTime() + 2 * HOUR);
      expect(
        await refusal(request(newGermanPhone(), randomUUID(), later, '198.51.100.22')),
      ).toEqual({ refusal: 'abroad_limit', retryAfterSec: 22 * 60 * 60 });
      // A rolling day: the first code's place opens 24 hours after it.
      const nextDay = new Date(start.getTime() + 24 * HOUR);
      expect(await refusal(request(newGermanPhone(), randomUUID(), nextDay))).toBe('accepted');
      expect(await refusal(request(newGermanPhone(), randomUUID(), nextDay))).toMatchObject({
        refusal: 'abroad_limit',
      });
    });
  });

  it('leaves Syria and Turkey alone, and does not count them', async () => {
    await withCap(1, async () => {
      const now = new Date();
      const turkish = `+90532${randomInt(10_000_000).toString().padStart(7, '0')}`;
      await request(newPhone(), randomUUID(), now);
      expect(await refusal(request(newGermanPhone(), randomUUID(), now))).toBe('accepted');
      expect(await refusal(request(newGermanPhone(), randomUUID(), now))).toMatchObject({
        refusal: 'abroad_limit',
      });
      expect(await refusal(request(newPhone(), randomUUID(), now))).toBe('accepted');
      expect(await refusal(request(turkish, randomUUID(), now))).toBe('accepted');
    });
  });

  it("answers the person's own limit first when both are reached", async () => {
    await withCap(3, async () => {
      const phone = newGermanPhone();
      const start = new Date();
      for (let i = 0; i < 3; i += 1) {
        await request(phone, randomUUID(), new Date(start.getTime() + i * 61 * MINUTE));
      }
      const later = new Date(start.getTime() + 4 * HOUR);
      expect(await refusal(request(phone, randomUUID(), later))).toMatchObject({
        refusal: 'daily_limit',
      });
      expect(await refusal(request(newGermanPhone(), randomUUID(), later))).toMatchObject({
        refusal: 'abroad_limit',
      });
    });
  });

  it('takes nothing from the person when it refuses', async () => {
    const phone = newGermanPhone();
    const deviceId = randomUUID();
    const now = new Date();
    await withCap(1, async () => {
      await request(newGermanPhone(), randomUUID(), now);
      for (let i = 0; i < 4; i += 1) {
        expect(await refusal(request(phone, deviceId, now))).toMatchObject({
          refusal: 'abroad_limit',
        });
      }
    });
    // Neither the resend wait nor the hourly limit was spent.
    expect(await refusal(request(phone, deviceId, now))).toBe('accepted');
  });

  it('gives a place back when no code was sent', async () => {
    await withCap(1, async () => {
      const now = new Date();
      const send = vi.spyOn(sender, 'send');
      try {
        send.mockResolvedValueOnce('not_on_whatsapp');
        expect(await refusal(request(newGermanPhone(), randomUUID(), now))).toMatchObject({
          refusal: 'not_on_whatsapp',
        });
        send.mockResolvedValueOnce('unavailable');
        expect(await refusal(request(newGermanPhone(), randomUUID(), now))).toMatchObject({
          refusal: 'unavailable',
        });
      } finally {
        send.mockRestore();
      }
      expect(await refusal(request(newGermanPhone(), randomUUID(), now))).toBe('accepted');
    });
  });

  it('answers a number of no captain as any other, so it tells nothing (§8.3.2)', async () => {
    await withCap(1, async () => {
      const now = new Date();
      const unknownCaptain = () =>
        signIn.requestCode(
          { party: 'captain', phone: newGermanPhone(), deviceId: randomUUID() },
          context,
          now,
        );
      expect(await refusal(unknownCaptain())).toBe('accepted');
      expect(await refusal(unknownCaptain())).toMatchObject({ refusal: 'abroad_limit' });
    });
  });

  // D.16a's security review; owner decision 2026-12-25.
  it("counts a captain's sign-in apart, so requests that send nothing close no other app", async () => {
    await withCap(2, async () => {
      const now = new Date();
      const captain = (join?: boolean) =>
        signIn.requestCode(
          { party: 'captain', phone: newGermanPhone(), deviceId: randomUUID(), join },
          context,
          now,
        );
      await captain();
      await captain();
      expect(await refusal(captain())).toMatchObject({ refusal: 'abroad_limit' });
      // The customers' count is untouched; «انضم ككابتن», which sends to any
      // number, shares it.
      expect(await refusal(request(newGermanPhone(), randomUUID(), now))).toBe('accepted');
      expect(await refusal(captain(true))).toBe('accepted');
      expect(await refusal(captain(true))).toMatchObject({ refusal: 'abroad_limit' });
      expect(await refusal(request(newGermanPhone(), randomUUID(), now))).toMatchObject({
        refusal: 'abroad_limit',
      });
    });
  });

  it('lets no more than the cap through at once', async () => {
    await withCap(3, async () => {
      const now = new Date();
      const answers = await Promise.all(
        Array.from({ length: 10 }, () => refusal(request(newGermanPhone(), randomUUID(), now))),
      );
      expect(answers.filter((answer) => answer === 'accepted')).toHaveLength(3);
      expect(
        answers.filter((answer) => (answer as { refusal?: string }).refusal === 'abroad_limit'),
      ).toHaveLength(7);
    });
  });

  it('applies a changed setting at the next request', async () => {
    const now = new Date();
    await request(newGermanPhone(), randomUUID(), now);
    await withCap(1, async () => {
      expect(await refusal(request(newGermanPhone(), randomUUID(), now))).toMatchObject({
        refusal: 'abroad_limit',
      });
      await changeSetting('otp.abroad_daily_max', 2);
      expect(await refusal(request(newGermanPhone(), randomUUID(), now))).toBe('accepted');
    });
  });

  it('answers 429 with abroad_limit and Retry-After on the route', async () => {
    await withCap(1, async () => {
      await request(newGermanPhone(), randomUUID(), new Date());
      const response = await app.inject({
        method: 'POST',
        url: '/v1/customer/auth/code',
        payload: { phone: newGermanPhone(), deviceId: randomUUID() },
      });
      expect(response.statusCode).toBe(429);
      expect(response.json()).toMatchObject({ error: 'abroad_limit' });
      const retryAfter = Number(response.headers['retry-after']);
      expect(retryAfter).toBeGreaterThan(23 * 60 * 60);
      expect(retryAfter).toBeLessThanOrEqual(24 * 60 * 60);
    });
  });
});

describe('the request limits under parallel requests', () => {
  it('let no more than otp.ip_hourly_max through at once', async () => {
    await changeSetting('otp.ip_hourly_max', 3);
    try {
      const now = new Date();
      const answers = await Promise.all(
        Array.from({ length: 8 }, () =>
          refusal(request(newPhone(), randomUUID(), now, '198.51.100.8')),
        ),
      );
      expect(answers.filter((answer) => answer === 'accepted')).toHaveLength(3);
    } finally {
      await changeSetting('otp.ip_hourly_max', 30);
    }
  });

  it('let no more than otp.device_daily_max through for one device at once', async () => {
    const deviceId = randomUUID();
    const now = new Date();
    const answers = await Promise.all(
      Array.from({ length: 10 }, () => refusal(request(newPhone(), deviceId, now))),
    );
    expect(answers.filter((answer) => answer === 'accepted')).toHaveLength(6);
  });

  it('count no code that was not sent, and keep the open one', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    const start = new Date();
    await request(phone, deviceId, start);
    const first = sender.lastCode(phone)!;
    const send = vi.spyOn(sender, 'send');
    send.mockResolvedValueOnce('not_on_whatsapp');
    send.mockResolvedValueOnce('unavailable');
    expect(await refusal(request(phone, deviceId, new Date(start.getTime() + MINUTE)))).toEqual({
      refusal: 'not_on_whatsapp',
      retryAfterSec: undefined,
    });
    expect(await refusal(request(phone, deviceId, new Date(start.getTime() + 2 * MINUTE)))).toEqual(
      { refusal: 'unavailable', retryAfterSec: undefined },
    );
    send.mockRestore();
    // Two more codes fit in the hour: the two refused sends did not count.
    for (const minutes of [3, 4]) {
      expect(
        await refusal(request(phone, deviceId, new Date(start.getTime() + minutes * MINUTE))),
      ).toBe('accepted');
    }
    // The first code stayed open until the next one was sent.
    const { rows } = await sql.query(
      "SELECT count(*)::int AS replaced FROM identity.app_sign_in_codes WHERE device_id = $1 AND end_reason = 'replaced'",
      [deviceId],
    );
    expect(rows[0].replaced).toBe(2);
    expect(first).toMatch(/^\d{6}$/);
  });

  it('answer a refused send on the route', async () => {
    const send = vi.spyOn(sender, 'send');
    try {
      send.mockResolvedValueOnce('not_on_whatsapp');
      const notOnWhatsApp = await app.inject({
        method: 'POST',
        url: '/v1/customer/auth/code',
        payload: { phone: newPhone(), deviceId: randomUUID() },
      });
      expect(notOnWhatsApp.statusCode).toBe(400);
      expect(notOnWhatsApp.json()).toMatchObject({ error: 'not_on_whatsapp' });
      send.mockResolvedValueOnce('unavailable');
      const unavailable = await app.inject({
        method: 'POST',
        url: '/v1/customer/auth/code',
        payload: { phone: newPhone(), deviceId: randomUUID() },
      });
      expect(unavailable.statusCode).toBe(503);
      expect(unavailable.json()).toMatchObject({ error: 'unavailable' });
    } finally {
      send.mockRestore();
    }
  });
});

describe('App Check on the code request (architecture §8.3.3 item 1)', () => {
  function codeRoute(
    party: 'customer' | 'merchant' | 'captain',
    headers: Record<string, string> = {},
    extra: Record<string, string> = {},
  ) {
    return app.inject({
      method: 'POST',
      url: `/v1/${party}/auth/code`,
      headers,
      payload: { phone: newPhone(), deviceId: randomUUID(), ...extra },
    });
  }

  async function withAppCheck(run: (verify: ReturnType<typeof vi.spyOn>) => Promise<void>) {
    const verify = vi.spyOn(app.get<AppCheckVerifier>(APP_CHECK_VERIFIER), 'verify');
    await changeSetting('otp.app_check_required', true);
    try {
      await run(verify);
    } finally {
      verify.mockRestore();
      await changeSetting('otp.app_check_required', false);
    }
  }

  it('checks nothing while the setting is off', async () => {
    const verify = vi.spyOn(app.get<AppCheckVerifier>(APP_CHECK_VERIFIER), 'verify');
    try {
      expect((await codeRoute('customer')).statusCode).toBe(200);
      expect(verify).not.toHaveBeenCalled();
    } finally {
      verify.mockRestore();
    }
  });

  it('refuses every app without a valid token while the setting is on', async () => {
    await withAppCheck(async () => {
      for (const party of ['customer', 'merchant', 'captain'] as const) {
        const missing = await codeRoute(party);
        expect(missing.statusCode).toBe(403);
        expect(missing.json()).toMatchObject({ error: 'app_check_failed' });
        const invalid = await codeRoute(party, { 'x-firebase-appcheck': 'not.a.token' });
        expect(invalid.statusCode).toBe(403);
        expect(invalid.json()).toMatchObject({ error: 'app_check_failed' });
      }
    });
  });

  it('sends the code once the header carries a valid token', async () => {
    await withAppCheck(async (verify) => {
      verify.mockResolvedValue(true);
      const response = await codeRoute('customer', { 'x-firebase-appcheck': 'valid-token' });
      expect(response.statusCode).toBe(200);
      expect(verify).toHaveBeenCalledWith('valid-token', expect.any(Date));
      expect(
        (await codeRoute('captain', { 'x-firebase-appcheck': 'valid-token' })).statusCode,
      ).toBe(200);
    });
  });

  it('takes no App Check token from the restaurant app on Windows, which signs instead (slice 2.44)', async () => {
    await withAppCheck(async (verify) => {
      // An unregistered PC is refused like a missing token; a registered
      // one's signature is proved in windows-devices.test.ts.
      const windows = await codeRoute('merchant', {}, { platform: 'windows' });
      expect(windows.statusCode).toBe(403);
      expect(windows.json()).toMatchObject({ error: 'app_check_failed' });
      expect(verify).not.toHaveBeenCalled();
      const android = await codeRoute('merchant', {}, { platform: 'android' });
      expect(android.json()).toMatchObject({ error: 'app_check_failed' });
      // The customer and captain bodies take no platform.
      const customer = await codeRoute('customer', {}, { platform: 'windows' });
      expect(customer.json()).toMatchObject({ error: 'app_check_failed' });
      expect(verify).toHaveBeenCalledTimes(2);
    });
  });

  it('counts a refused request towards the IP limit', async () => {
    await withAppCheck(async () => {
      await changeSetting('otp.ip_hourly_max', 2);
      try {
        const now = new Date();
        const ipAddress = '198.51.100.77';
        for (let i = 0; i < 2; i += 1) {
          await expect(request(newPhone(), randomUUID(), now, ipAddress)).rejects.toMatchObject({
            refusal: 'app_check_failed',
          });
        }
        await expect(request(newPhone(), randomUUID(), now, ipAddress)).rejects.toMatchObject({
          refusal: 'ip_limit',
        });
      } finally {
        await changeSetting('otp.ip_hourly_max', 30);
      }
    });
  });
});

describe('the tokens (architecture §15.1)', () => {
  it('gives a 15-minute access token signed with the current key', async () => {
    const now = new Date();
    const result = await signedIn(newPhone(), randomUUID(), now);
    expect(result.accessTokenExpiresAt).toEqual(
      new Date(Math.floor(now.getTime() / 1000) * 1000 + ACCESS_TOKEN_MINUTES * MINUTE),
    );
    const session = await sessions.authenticate('customer', result.accessToken, now);
    expect(session).toMatchObject({ accountId: result.accountId });
    const expired = new Date(now.getTime() + ACCESS_TOKEN_MINUTES * MINUTE + 1000);
    expect(await sessions.authenticate('customer', result.accessToken, expired)).toBeNull();
    expect(await sessions.authenticate('customer', `${result.accessToken}x`, now)).toBeNull();
  });

  it('rotates the signing key every 30 days, and the old one verifies its tokens until they expire', async () => {
    await signedIn();
    const { rows: keys } = await sql.query(
      'SELECT max(created_at) AS created_at FROM identity.app_signing_keys',
    );
    const rotation = new Date(keys[0].created_at.getTime() + KEY_ROTATION_DAYS * 24 * 60 * MINUTE);
    const late = await signedIn(newPhone(), randomUUID(), new Date(rotation.getTime() - 1000));
    const after = await sessions.refresh(late.refreshToken, rotation);
    expect(decodeProtectedHeader(after.accessToken).kid).not.toBe(
      decodeProtectedHeader(late.accessToken).kid,
    );
    // The token the old key signed just before the rotation still verifies.
    expect(await sessions.authenticate('customer', late.accessToken, rotation)).not.toBeNull();
    expect(await sessions.authenticate('customer', after.accessToken, rotation)).not.toBeNull();
    const { rows } = await sql.query('SELECT private_key_encrypted FROM identity.app_signing_keys');
    expect(rows.length).toBeGreaterThanOrEqual(2);
    for (const row of rows) expect(row.private_key_encrypted).not.toContain('PRIVATE KEY');
  });

  it('rotates the refresh token on every use, and a reused one ends the session', async () => {
    const now = new Date();
    const first = await signedIn(newPhone(), randomUUID(), now);
    const second = await sessions.refresh(first.refreshToken, now);
    expect(second.refreshToken).not.toBe(first.refreshToken);
    const third = await sessions.refresh(second.refreshToken, now);
    expect(await refusal(sessions.refresh(first.refreshToken, now))).toEqual({
      refusal: 'refresh',
    });
    // The whole family is revoked, the newest token included.
    expect(await refusal(sessions.refresh(third.refreshToken, now))).toEqual({
      refusal: 'refresh',
    });
    const { rows } = await sql.query('SELECT token_hash FROM identity.app_refresh_tokens');
    const stored = JSON.stringify(rows);
    for (const token of [first, second, third]) expect(stored).not.toContain(token.refreshToken);
  });

  // Owner decision 2026-11-05: a refresh whose answer was lost on a weak
  // network may be retried with the same token for 10 seconds.
  it('answers a retried refresh within 10 seconds, and replaces the lost token', async () => {
    const now = new Date();
    const first = await signedIn(newPhone(), randomUUID(), now);
    const lost = await sessions.refresh(first.refreshToken, now);
    const retried = await sessions.refresh(first.refreshToken, new Date(now.getTime() + 5_000));
    const again = await sessions.refresh(first.refreshToken, new Date(now.getTime() + 10_000));
    expect(new Set([lost, retried, again].map((tokens) => tokens.refreshToken)).size).toBe(3);
    const next = await sessions.refresh(again.refreshToken, new Date(now.getTime() + 10_000));
    expect(await sessions.authenticate('customer', next.accessToken, now)).not.toBeNull();
    // Past the grace, the same retry is a reuse and ends the session.
    expect(
      await refusal(sessions.refresh(first.refreshToken, new Date(now.getTime() + 20_000))),
    ).toEqual({ refusal: 'refresh' });
    expect(await refusal(sessions.refresh(next.refreshToken, now))).toEqual({
      refusal: 'refresh',
    });
  });

  it('ends the session when a used token comes back after 10 seconds', async () => {
    const now = new Date();
    const first = await signedIn(newPhone(), randomUUID(), now);
    const second = await sessions.refresh(first.refreshToken, now);
    expect(
      await refusal(sessions.refresh(first.refreshToken, new Date(now.getTime() + 10_001))),
    ).toEqual({ refusal: 'refresh' });
    expect(await refusal(sessions.refresh(second.refreshToken, now))).toEqual({
      refusal: 'refresh',
    });
  });

  it('gives no grace to a token whose successor was used', async () => {
    const now = new Date();
    const first = await signedIn(newPhone(), randomUUID(), now);
    const second = await sessions.refresh(first.refreshToken, now);
    const third = await sessions.refresh(second.refreshToken, new Date(now.getTime() + 1_000));
    expect(
      await refusal(sessions.refresh(first.refreshToken, new Date(now.getTime() + 2_000))),
    ).toEqual({ refusal: 'refresh' });
    expect(await sessions.authenticate('customer', third.accessToken, now)).toBeNull();
  });

  it('ends the session when a token replaced by a retry is presented', async () => {
    const now = new Date();
    const first = await signedIn(newPhone(), randomUUID(), now);
    const lost = await sessions.refresh(first.refreshToken, now);
    const retried = await sessions.refresh(first.refreshToken, new Date(now.getTime() + 1_000));
    const session = (await sessions.authenticate('customer', retried.accessToken, now))!;
    expect(await refusal(sessions.refresh(lost.refreshToken, now))).toEqual({
      refusal: 'refresh',
    });
    expect(await refusal(sessions.refresh(retried.refreshToken, now))).toEqual({
      refusal: 'refresh',
    });
    const { rows } = await sql.query('SELECT end_reason FROM identity.app_sessions WHERE id = $1', [
      session.id,
    ]);
    expect(rows[0].end_reason).toBe('refresh_reuse');
  });

  it('takes a retry and a refresh with the lost token in turns, never failing', async () => {
    const now = new Date();
    const first = await signedIn(newPhone(), randomUUID(), now);
    const lost = await sessions.refresh(first.refreshToken, now);
    const later = new Date(now.getTime() + 1_000);
    const answers = await Promise.all([
      refusal(sessions.refresh(first.refreshToken, later)),
      refusal(sessions.refresh(lost.refreshToken, later)),
    ]);
    // Either order is valid: the lost token was used first, so the retry is a
    // reuse; or the retry replaced it, so it is presented superseded.
    expect(answers.filter((answer) => answer === 'accepted')).toHaveLength(1);
    expect(answers).toContainEqual({ refusal: 'refresh' });
  });

  it('answers two concurrent refreshes with one token, leaving one live token', async () => {
    const now = new Date();
    const first = await signedIn(newPhone(), randomUUID(), now);
    const answers = await Promise.all([
      sessions.refresh(first.refreshToken, now),
      sessions.refresh(first.refreshToken, now),
    ]);
    expect(answers[0].refreshToken).not.toBe(answers[1].refreshToken);
    const session = (await sessions.authenticate('customer', answers[0].accessToken, now))!;
    const { rows } = await sql.query(
      'SELECT count(*)::int AS live FROM identity.app_refresh_tokens WHERE session_id = $1 AND used_at IS NULL AND superseded_at IS NULL',
      [session.id],
    );
    expect(rows[0].live).toBe(1);
  });

  it('signs out one device, or every device of the account', async () => {
    const phone = newPhone();
    const now = new Date();
    const phoneA = await signedIn(phone, randomUUID(), new Date(now.getTime() - 4 * MINUTE));
    const phoneB = await signedIn(phone, randomUUID(), new Date(now.getTime() - 2 * MINUTE));
    const phoneC = await signedIn(phone, randomUUID(), now);
    const sessionA = (await sessions.authenticate('customer', phoneA.accessToken, now))!;
    await sessions.signOut(sessionA, now);
    expect(await refusal(sessions.refresh(phoneA.refreshToken, now))).toEqual({
      refusal: 'refresh',
    });
    const sessionB = (await sessions.authenticate('customer', phoneB.accessToken, now))!;
    expect(await sessions.authenticate('customer', phoneA.accessToken, now)).toBeNull();
    expect(await sessions.signOutEverywhere(sessionB, now)).toBe(2);
    for (const device of [phoneB, phoneC]) {
      expect(await refusal(sessions.refresh(device.refreshToken, now))).toEqual({
        refusal: 'refresh',
      });
      // At once, not when the access token expires (CU §5.4).
      expect(await sessions.authenticate('customer', device.accessToken, now)).toBeNull();
    }
  });

  it('ends the earlier session of a device that signs in again', async () => {
    const deviceId = randomUUID();
    const first = await signedIn(newPhone(), deviceId, new Date(Date.now() - 2 * MINUTE));
    await signedIn(newPhone(), deviceId);
    expect(await refusal(sessions.refresh(first.refreshToken, new Date()))).toEqual({
      refusal: 'refresh',
    });
  });
});

describe('the customer sign-in routes', () => {
  it('request a code, sign in, refresh, read the session and sign out everywhere', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    const code = await app.inject({
      method: 'POST',
      url: '/v1/customer/auth/code',
      payload: { phone, deviceId },
    });
    expect(code.statusCode).toBe(200);
    expect(code.json()).toMatchObject({ channel: 'whatsapp', resendAfterSec: 60 });

    const wrong = await app.inject({
      method: 'POST',
      url: '/v1/customer/auth/sign-in',
      payload: { phone, deviceId, code: sender.lastCode(phone) === '000000' ? '000001' : '000000' },
    });
    expect(wrong.statusCode).toBe(400);
    expect(wrong.json()).toMatchObject({ error: 'wrong_code', attemptsLeft: 4 });

    const signInResponse = await app.inject({
      method: 'POST',
      url: '/v1/customer/auth/sign-in',
      payload: { phone, deviceId, code: sender.lastCode(phone) },
    });
    expect(signInResponse.statusCode).toBe(200);
    const tokens = signInResponse.json<{ accessToken: string; refreshToken: string }>();
    expect(signInResponse.json()).toMatchObject({ newAccount: true });

    const refreshed = await app.inject({
      method: 'POST',
      url: '/v1/customer/auth/refresh',
      payload: { refreshToken: tokens.refreshToken },
    });
    expect(refreshed.statusCode).toBe(200);
    const next = refreshed.json<{ accessToken: string; refreshToken: string }>();

    const session = await app.inject({
      method: 'GET',
      url: '/v1/customer/auth/session',
      headers: { authorization: `Bearer ${next.accessToken}` },
    });
    expect(session.statusCode).toBe(200);
    expect(session.json()).toMatchObject({ accountId: signInResponse.json().accountId });

    const everywhere = await app.inject({
      method: 'POST',
      url: '/v1/customer/auth/sign-out-everywhere',
      headers: { authorization: `Bearer ${next.accessToken}` },
    });
    expect(everywhere.statusCode).toBe(200);
    const ended = await app.inject({
      method: 'GET',
      url: '/v1/customer/auth/session',
      headers: { authorization: `Bearer ${next.accessToken}` },
    });
    expect(ended.statusCode).toBe(401);
    const after = await app.inject({
      method: 'POST',
      url: '/v1/customer/auth/refresh',
      payload: { refreshToken: next.refreshToken },
    });
    expect(after.statusCode).toBe(401);
  });

  it('refuses a missing or malformed token, and a number that is no mobile', async () => {
    const none = await app.inject({ method: 'GET', url: '/v1/customer/auth/session' });
    expect(none.statusCode).toBe(401);
    const junk = await app.inject({
      method: 'GET',
      url: '/v1/customer/auth/session',
      headers: { authorization: 'Bearer junk' },
    });
    expect(junk.statusCode).toBe(401);
    for (const phone of [
      '+493012345678',
      '+963812345678',
      '+963112345678',
      '0912345678',
      '+90412345678',
    ]) {
      const response = await app.inject({
        method: 'POST',
        url: '/v1/customer/auth/code',
        payload: { phone, deviceId: randomUUID() },
      });
      expect(response.statusCode).toBe(400);
    }
  });

  it('signs in a mobile of another country (CU U3)', async () => {
    const phone = newGermanPhone();
    const deviceId = randomUUID();
    const code = await app.inject({
      method: 'POST',
      url: '/v1/customer/auth/code',
      payload: { phone, deviceId },
    });
    expect(code.statusCode).toBe(200);
    const response = await app.inject({
      method: 'POST',
      url: '/v1/customer/auth/sign-in',
      payload: { phone, deviceId, code: sender.lastCode(phone) },
    });
    expect(response.statusCode).toBe(200);
    expect(response.json()).toMatchObject({ newAccount: true });
  });

  it('answers used-up attempts with 400 attempts_used', async () => {
    const phone = newPhone();
    const deviceId = randomUUID();
    await request(phone, deviceId, new Date());
    const wrong = sender.lastCode(phone) === '000000' ? '000001' : '000000';
    let response;
    for (let attempt = 0; attempt < 6; attempt += 1) {
      response = await app.inject({
        method: 'POST',
        url: '/v1/customer/auth/sign-in',
        payload: { phone, deviceId, code: wrong },
      });
    }
    expect(response!.statusCode).toBe(400);
    expect(response!.json()).toMatchObject({ error: 'attempts_used', attemptsLeft: 0 });
  });

  it('answers the daily limit with 429 and its refusal', async () => {
    const deviceId = randomUUID();
    for (let i = 0; i < 6; i += 1) await request(newPhone(), deviceId, new Date());
    const response = await app.inject({
      method: 'POST',
      url: '/v1/customer/auth/code',
      payload: { phone: newPhone(), deviceId },
    });
    expect(response.statusCode).toBe(429);
    expect(response.json()).toMatchObject({ error: 'daily_limit' });
    expect(Number(response.headers['retry-after'])).toBeGreaterThan(0);
  });
});
