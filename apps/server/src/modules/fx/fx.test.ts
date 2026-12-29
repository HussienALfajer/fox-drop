import 'reflect-metadata';
import { Test, type TestingModule } from '@nestjs/testing';
import pg from 'pg';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { createDatabase, type Database } from '../../database/database.js';
import { startTestDatabase, type TestDatabase } from '../../database/test-database.js';
import { startTestValkey, type TestValkey } from '../../valkey/test-valkey.js';
import { SettingRefusedError, SettingsService } from '../settings/index.js';
import { type FxChange, FxModule, FxRefusedError, FxService } from './index.js';

// The fx module on a fresh database and Valkey, connected as the
// application role, as the server connects (AP §8.6).
let database: TestDatabase;
let cache: TestValkey;
let sql: pg.Pool;
let db: Database;
let moduleRef: TestingModule;
let fx: FxService;
let settings: SettingsService;

beforeAll(async () => {
  [database, cache] = await Promise.all([startTestDatabase(), startTestValkey()]);
  process.env.DATABASE_URL = database.appUrl;
  process.env.VALKEY_URL = cache.url;
  sql = new pg.Pool({ connectionString: database.appUrl });
  db = createDatabase(database.appUrl);
  moduleRef = await Test.createTestingModule({ imports: [FxModule] }).compile();
  await moduleRef.init();
  fx = moduleRef.get(FxService);
  settings = moduleRef.get(SettingsService);
}, 300_000);

afterAll(async () => {
  await moduleRef?.close();
  await db?.pool.end();
  await sql?.end();
  await Promise.all([database?.stop(), cache?.stop()]);
});

const finId = '0190f3a0-0000-7000-8000-0000000000f1';
const context = { ipAddress: '203.0.113.7', device: 'Firefox 140 on Windows' };
const fin: FxChange = { actor: { type: 'admin', id: finId, role: 'FIN' }, context };
const system: FxChange = {
  actor: { type: 'system', id: null, role: null },
  context: { ipAddress: null, device: null },
};
const usdRate = { value: '41.20', direction: 'base_per_unit' } as const;

let cities = 0;

const letter = (n: number) => String.fromCharCode(65 + Math.floor(n));

// A new city, so each test starts without currencies.
async function city(): Promise<string> {
  cities += 1;
  const { rows } = await sql.query(
    'INSERT INTO geo.cities (code, name) VALUES ($1, $2) RETURNING id',
    [`Q${letter(cities / 26)}${letter(cities % 26)}`, `test city ${cities}`],
  );
  return rows[0].id;
}

function accept(cityId: string, currency: string, displayOrder: number, enabled: boolean) {
  return fx.setCityCurrency(cityId, { currency, displayOrder, enabled }, system);
}

// A city with TRY as its base and, when asked, USD at 41.20 TRY.
async function lira(options: { usd?: boolean } = {}): Promise<string> {
  const cityId = await city();
  await accept(cityId, 'TRY', 1, true);
  await fx.setBaseCurrency(cityId, 'TRY', system);
  if (options.usd) {
    await accept(cityId, 'USD', 2, false);
    await fx.setRate(cityId, 'USD', usdRate, fin);
    await accept(cityId, 'USD', 2, true);
  }
  return cityId;
}

function setRounding(cityId: string, code: string, amountMinor: number) {
  return settings.update(
    'currency.<code>.rounding_unit',
    { cityId, parameter: code },
    { amountMinor },
    { editor: { id: finId, roles: ['FIN'] }, context, reason: 'Smallest note in use' },
  );
}

async function refusal(action: Promise<unknown>): Promise<string> {
  const error = await action.then(
    () => null,
    (caught: unknown) => caught,
  );
  if (error instanceof FxRefusedError || error instanceof SettingRefusedError) {
    return error.refusal;
  }
  throw error ?? new Error('expected a refusal');
}

describe('currencies', () => {
  it('are seeded as data with their Arabic name, symbol and ISO decimals', async () => {
    const rows = (await fx.currencies()).map(({ code, nameAr, symbol, decimals, status }) => ({
      code,
      nameAr,
      symbol,
      decimals,
      status,
    }));
    expect(rows).toEqual([
      { code: 'SYP', nameAr: 'ليرة سورية', symbol: 'ل.س', decimals: 2, status: 'active' },
      { code: 'TRY', nameAr: 'ليرة تركية', symbol: '₺', decimals: 2, status: 'active' },
      { code: 'USD', nameAr: 'دولار أمريكي', symbol: '$', decimals: 2, status: 'active' },
    ]);
  });

  it('refuses a currency that is not supported', async () => {
    expect(await refusal(accept(await city(), 'EUR', 1, true))).toBe('unknown_currency');
  });
});

describe("a city's currencies", () => {
  it('lists them in display order with the base marked', async () => {
    const cityId = await lira({ usd: true });
    await accept(cityId, 'SYP', 0, false);

    expect(await fx.cityCurrencies(cityId)).toEqual([
      { currency: 'SYP', displayOrder: 0, enabled: false, isBase: false },
      { currency: 'TRY', displayOrder: 1, enabled: true, isBase: true },
      { currency: 'USD', displayOrder: 2, enabled: true, isBase: false },
    ]);
  });

  it('enables another currency only with a rate against the base', async () => {
    expect(await refusal(accept(await lira(), 'USD', 2, true))).toBe('rate_missing');
  });

  it('keeps the base currency enabled', async () => {
    expect(await refusal(accept(await lira(), 'TRY', 1, false))).toBe('base_disabled');
  });

  it('records each change in the audit log, and nothing for no change', async () => {
    const cityId = await lira();
    await accept(cityId, 'TRY', 1, true);
    const { rows } = await sql.query(
      `SELECT action, actor_type, target_id FROM audit.events
        WHERE city_id = $1 ORDER BY occurred_at, id`,
      [cityId],
    );
    expect(rows).toEqual([
      { action: 'city_currency.set', actor_type: 'system', target_id: 'TRY' },
      { action: 'base_currency.set', actor_type: 'system', target_id: cityId },
    ]);
  });
});

describe('rates', () => {
  it('stores each change as a new version and serves the newest', async () => {
    const cityId = await lira({ usd: true });
    // «1 TRY = 0.0245 USD»
    const second = await fx.setRate(
      cityId,
      'USD',
      { value: '0.0245', direction: 'units_per_base' },
      { ...fin, reason: 'Morning rate' },
    );

    const { rows } = await sql.query(
      'SELECT rate_numerator, rate_denominator FROM fx.rate_versions WHERE city_id = $1 ORDER BY id',
      [cityId],
    );
    expect(rows).toEqual([
      { rate_numerator: '206', rate_denominator: '5' },
      { rate_numerator: '2000', rate_denominator: '49' },
    ]);
    expect(await fx.currentRates(cityId)).toEqual([
      {
        currency: 'USD',
        baseCurrency: 'TRY',
        rate: { numerator: 2000n, denominator: 49n },
        versionId: second,
        editorId: finId,
        reason: 'Morning rate',
        setAt: expect.any(Date),
      },
    ]);
    const { rows: audit } = await sql.query(
      "SELECT actor_id, changes FROM audit.events WHERE city_id = $1 AND action = 'rate.set' ORDER BY occurred_at, id",
      [cityId],
    );
    expect(audit.at(-1)).toEqual({
      actor_id: finId,
      changes: { rate: { before: '206/5', after: '2000/49' } },
    });
  });

  it('can never be changed or removed by the application role', async () => {
    await lira({ usd: true });
    await expect(sql.query("UPDATE fx.rate_versions SET reason = 'x'")).rejects.toThrow(
      /permission denied/,
    );
    await expect(sql.query('DELETE FROM fx.rate_versions')).rejects.toThrow(/permission denied/);
  });

  it('needs a second confirmation for a change above fx.large_change_confirm_pct', async () => {
    const cityId = await lira({ usd: true });
    // 41.20 → 45.33 moves 10.02 %, above the default 10 %.
    const large = { value: '45.33', direction: 'base_per_unit' } as const;
    expect(await refusal(fx.setRate(cityId, 'USD', large, fin))).toBe('large_change_unconfirmed');
    // 41.20 → 45.32 moves exactly 10 %.
    await fx.setRate(cityId, 'USD', { value: '45.32', direction: 'base_per_unit' }, fin);
    await fx.setRate(
      cityId,
      'USD',
      { value: '30', direction: 'base_per_unit' },
      {
        ...fin,
        confirmLargeChange: true,
      },
    );
    expect((await fx.currentRates(cityId))[0]!.rate).toEqual({ numerator: 30n, denominator: 1n });
  });

  it('measures a large change in the direction the rate was entered', async () => {
    const cityId = await lira();
    await accept(cityId, 'SYP', 2, false);
    await fx.setRate(cityId, 'SYP', { value: '290', direction: 'units_per_base' }, fin);
    // 290 → 320 SYP per TRY moves 10.3 %, though the TRY per SYP moves 9.4 %.
    const larger = { value: '320', direction: 'units_per_base' } as const;
    expect(await refusal(fx.setRate(cityId, 'SYP', larger, fin))).toBe('large_change_unconfirmed');
  });

  it('keeps its history, newest first', async () => {
    const cityId = await lira({ usd: true });
    await fx.setRate(cityId, 'USD', { value: '41.50', direction: 'base_per_unit' }, fin);
    expect((await fx.rateHistory(cityId, 'USD')).map((version) => version.rate)).toEqual([
      { numerator: 83n, denominator: 2n },
      { numerator: 206n, denominator: 5n },
    ]);
  });

  it('records the same rate again as a new version, which confirms it (AP §9.1.3)', async () => {
    const cityId = await lira({ usd: true });
    const [current] = await fx.currentRates(cityId);
    // «41.2» is the same rate as «41.20»: the market did not move.
    const again = await fx.setRate(
      cityId,
      'USD',
      { value: '41.2', direction: 'base_per_unit' },
      fin,
    );
    expect(again).not.toBe(current!.versionId);
    expect((await fx.currentRates(cityId))[0]!.setAt.getTime()).toBeGreaterThanOrEqual(
      current!.setAt.getTime(),
    );
    expect(await fx.rateHistory(cityId, 'USD')).toHaveLength(2);
    const { rows } = await sql.query(
      "SELECT count(*)::int AS n FROM audit.events WHERE city_id = $1 AND action = 'rate.set'",
      [cityId],
    );
    expect(rows[0].n).toBe(2);
  });

  it('is refused for the base, outside the city, from the system and when malformed', async () => {
    const cityId = await lira();
    expect(await refusal(fx.setRate(cityId, 'TRY', usdRate, fin))).toBe('invalid_rate');
    expect(await refusal(fx.setRate(cityId, 'USD', usdRate, fin))).toBe('not_city_currency');
    expect(await refusal(fx.setRate(cityId, 'USD', usdRate, system))).toBe('editor_required');
    await accept(cityId, 'USD', 2, false);
    const malformed = { value: '41,20', direction: 'base_per_unit' } as const;
    expect(await refusal(fx.setRate(cityId, 'USD', malformed, fin))).toBe('invalid_rate');
    expect(await refusal(fx.setRate(await city(), 'USD', usdRate, fin))).toBe('no_base_currency');
  });
});

describe('the exchange rates screen', () => {
  it('lists every currency of the city with its rate, rounding rule and age', async () => {
    const cityId = await lira({ usd: true });
    await accept(cityId, 'SYP', 3, false);
    await setRounding(cityId, 'USD', 50);
    const [usd] = await fx.currentRates(cityId);
    const board = await fx.exchangeRates(cityId, usd!.setAt);
    expect(board).toMatchObject({ baseCurrency: 'TRY', staleAlertHours: 24, largeChangePct: 10 });
    expect(board.currencies).toEqual([
      expect.objectContaining({
        currency: 'TRY',
        nameAr: 'ليرة تركية',
        isBase: true,
        enabled: true,
        rate: null,
        stale: false,
        roundingUnitMinor: null,
        roundingMode: 'nearest',
      }),
      expect.objectContaining({
        currency: 'USD',
        isBase: false,
        enabled: true,
        rate: usd,
        stale: false,
        roundingUnitMinor: 50n,
      }),
      expect.objectContaining({ currency: 'SYP', enabled: false, rate: null, stale: false }),
    ]);
  });

  it('marks an enabled rate older than fx.stale_alert_hours as stale', async () => {
    const cityId = await lira({ usd: true });
    const [usd] = await fx.currentRates(cityId);
    const hours = (n: number) => new Date(usd!.setAt.getTime() + n * 3_600_000);
    expect(await fx.staleRates(cityId, hours(24))).toEqual([]);
    expect(await fx.staleRates(cityId, hours(24.01))).toEqual([usd]);
    const board = await fx.exchangeRates(cityId, hours(25));
    expect(board.currencies.find((entry) => entry.currency === 'USD')!.stale).toBe(true);
    // A disabled currency's rate is used by nothing, so it is never stale.
    await accept(cityId, 'USD', 2, false);
    expect(await fx.staleRates(cityId, hours(25))).toEqual([]);
  });
});

describe('the base currency', () => {
  it('waits for the city amounts to be in the new base currency', async () => {
    const cityId = await lira({ usd: true });
    await settings.update(
      'captain.remit_tolerance',
      { cityId },
      { amountMinor: 500, currency: 'TRY' },
      { editor: { id: finId, roles: ['OWN'] }, context, reason: 'Small change' },
    );
    expect(await refusal(fx.setBaseCurrency(cityId, 'USD', system))).toBe(
      'amounts_in_other_currency',
    );
    expect(await fx.baseCurrency(cityId)).toBe('TRY');
  });

  it("waits for the platform's maximum order, which goes to none and is set again after (AP D29)", async () => {
    const cityId = await lira({ usd: true });
    const maximum = (amountMinor: number, currency: string | null) =>
      settings.update(
        'order.max_items_value',
        { cityId },
        { amountMinor, currency },
        { editor: { id: finId, roles: ['OWN'] }, context, reason: 'The base currency moves' },
      );
    await maximum(500_000, 'TRY');
    expect(await refusal(fx.setBaseCurrency(cityId, 'USD', system))).toBe(
      'amounts_in_other_currency',
    );
    // 0 is no maximum, and an amount in no currency.
    await maximum(0, null);
    await fx.setBaseCurrency(cityId, 'USD', system);
    await maximum(12_500, 'USD');
    expect(await settings.get('order.max_items_value', { cityId })).toEqual({
      amountMinor: 12_500,
      currency: 'USD',
    });
  });

  it('never brings back the rates of an earlier base', async () => {
    const cityId = await lira({ usd: true });
    await fx.setBaseCurrency(cityId, 'USD', system);
    await fx.setBaseCurrency(cityId, 'TRY', system);

    expect(await fx.currentRates(cityId)).toEqual([]);
    expect(await refusal(accept(cityId, 'USD', 2, true))).toBe('rate_missing');
    // The history keeps every version.
    expect(await fx.rateHistory(cityId, 'USD')).toHaveLength(1);
  });

  it('moves before the first order, leaving the old rates behind', async () => {
    const cityId = await lira({ usd: true });
    await fx.setBaseCurrency(cityId, 'USD', system);

    expect(await fx.baseCurrency(cityId)).toBe('USD');
    // TRY's rate was never set against USD, so TRY waits for one.
    expect(await fx.cityCurrencies(cityId)).toEqual([
      { currency: 'TRY', displayOrder: 1, enabled: false, isBase: false },
      { currency: 'USD', displayOrder: 2, enabled: true, isBase: true },
    ]);
    expect(await fx.currentRates(cityId)).toEqual([]);
  });

  it('is one of the city currencies', async () => {
    expect(await refusal(fx.setBaseCurrency(await lira(), 'SYP', system))).toBe(
      'not_city_currency',
    );
  });

  it('is locked by the first order and never changes after it', async () => {
    const cityId = await lira();
    await accept(cityId, 'SYP', 2, false);
    await setRounding(cityId, 'TRY', 500);

    await db.db.transaction((tx) => fx.snapshotForOrder(cityId, tx));

    expect(await refusal(fx.setBaseCurrency(cityId, 'SYP', system))).toBe('base_locked');
    await db.db.transaction((tx) => fx.snapshotForOrder(cityId, tx));
    expect(await fx.baseCurrency(cityId)).toBe('TRY');
  });

  it('stays free when the order that took the snapshot rolls back', async () => {
    const cityId = await lira();
    await accept(cityId, 'SYP', 2, false);
    await setRounding(cityId, 'TRY', 500);

    await expect(
      db.db.transaction(async (tx) => {
        await fx.snapshotForOrder(cityId, tx);
        throw new Error('the order failed');
      }),
    ).rejects.toThrow('the order failed');

    await fx.setBaseCurrency(cityId, 'SYP', system);
    expect(await fx.baseCurrency(cityId)).toBe('SYP');
  });
});

describe('the rules the database keeps', () => {
  it('never changes a locked base, whatever the caller', async () => {
    const cityId = await lira();
    await accept(cityId, 'SYP', 2, false);
    await setRounding(cityId, 'TRY', 500);
    await db.db.transaction((tx) => fx.snapshotForOrder(cityId, tx));

    for (const change of ["currency = 'SYP'", 'locked_at = NULL', 'epoch = epoch + 1']) {
      await expect(
        sql.query(`UPDATE fx.city_bases SET ${change} WHERE city_id = $1`, [cityId]),
      ).rejects.toThrow(/locked since its first order/);
    }
  });

  it("never changes a currency's decimals, only its status", async () => {
    await expect(
      sql.query("UPDATE fx.currencies SET decimals = 0 WHERE code = 'SYP'"),
    ).rejects.toThrow(/permission denied/);
    await sql.query("UPDATE fx.currencies SET status = 'active' WHERE code = 'SYP'");
  });
});

describe('changes running together', () => {
  // A transaction held open until release() is called.
  function heldOrder(cityId: string) {
    let release!: () => void;
    const released = new Promise<void>((resolve) => (release = resolve));
    let snapshotTaken!: () => void;
    const taken = new Promise<void>((resolve) => (snapshotTaken = resolve));
    const done = db.db.transaction(async (tx) => {
      await fx.snapshotForOrder(cityId, tx);
      snapshotTaken();
      await released;
    });
    return { taken, release, done };
  }

  // Waits until a transaction of this test file's database waits for a lock
  // that another holds: the condition a test of a lock needs, not a time.
  async function waitingForALock(): Promise<void> {
    await vi.waitFor(
      async () => {
        const { rows } = await sql.query<{ waiting: number }>(
          `SELECT count(*)::int AS waiting FROM pg_stat_activity
           WHERE datname = current_database() AND wait_event_type = 'Lock'`,
        );
        expect(rows[0]!.waiting).toBeGreaterThan(0);
      },
      { timeout: 10_000, interval: 20 },
    );
  }

  // Whether the promise settles before `ms` pass: a bound for one that must
  // not wait (it fails rather than hangs), never a pause.
  async function settledWithin(promise: Promise<unknown>, ms: number): Promise<boolean> {
    const timeout = new Promise<false>((resolve) => setTimeout(() => resolve(false), ms));
    return Promise.race([
      promise.then(
        () => true,
        () => true,
      ),
      timeout,
    ]);
  }

  it('lets orders take their snapshot side by side', async () => {
    const cityId = await lira();
    await setRounding(cityId, 'TRY', 500);
    // The city's first order writes the lock.
    await db.db.transaction((tx) => fx.snapshotForOrder(cityId, tx));

    const held = heldOrder(cityId);
    await held.taken;
    const second = db.db.transaction((tx) => fx.snapshotForOrder(cityId, tx));
    expect(await settledWithin(second, 2_000)).toBe(true);
    held.release();
    await held.done;
  });

  it('makes a base change wait for an open order, then refuses it', async () => {
    const cityId = await lira();
    await accept(cityId, 'SYP', 2, false);
    await setRounding(cityId, 'TRY', 500);
    const order = heldOrder(cityId);
    await order.taken;

    const change = refusal(fx.setBaseCurrency(cityId, 'SYP', system));
    await waitingForALock();
    // A settled promise's callback runs before a timer of 0 ms.
    expect(await settledWithin(change, 0)).toBe(false);
    order.release();
    await order.done;
    expect(await change).toBe('base_locked');
  });
});

describe('the rate snapshot', () => {
  it('keeps every enabled currency with its rate version and rounding rule', async () => {
    const cityId = await lira({ usd: true });
    await accept(cityId, 'SYP', 3, false);
    await setRounding(cityId, 'TRY', 500);
    await setRounding(cityId, 'USD', 50);
    await settings.update('currency.<code>.rounding_mode', { cityId, parameter: 'USD' }, 'up', {
      editor: { id: finId, roles: ['FIN'] },
      context,
      reason: 'Never short',
    });
    const [usd] = await fx.currentRates(cityId);

    expect(await fx.snapshot(cityId)).toEqual({
      cityId,
      baseCurrency: 'TRY',
      takenAt: expect.any(Date),
      currencies: [
        {
          code: 'TRY',
          decimals: 2,
          rate: { numerator: 1n, denominator: 1n },
          rateVersionId: null,
          roundingUnitMinor: 500n,
          roundingMode: 'nearest',
        },
        {
          code: 'USD',
          decimals: 2,
          rate: { numerator: 206n, denominator: 5n },
          rateVersionId: usd!.versionId,
          roundingUnitMinor: 50n,
          roundingMode: 'up',
        },
      ],
    });
  });

  it('is refused while a currency has no rounding unit (owner decision 2026-11-05)', async () => {
    const cityId = await lira({ usd: true });
    await setRounding(cityId, 'TRY', 500);
    expect(await refusal(fx.snapshot(cityId))).toBe('rounding_unit_missing');
  });

  it('is refused for a city without a base currency', async () => {
    const cityId = await city();
    expect(await refusal(fx.snapshot(cityId))).toBe('no_base_currency');
    expect(await refusal(db.db.transaction((tx) => fx.snapshotForOrder(cityId, tx)))).toBe(
      'no_base_currency',
    );
  });
});

describe('the current value in the base', () => {
  it('converts every currency with a rate, a disabled one included, and no rounding unit needed', async () => {
    const cityId = await lira({ usd: true });
    await accept(cityId, 'USD', 2, false);
    const { base, toBase } = await fx.currentValue(cityId);
    expect(base).toBe('TRY');
    // 10 USD at 41.20 TRY.
    expect(toBase(1_000n, 'USD')).toBe(41_200n);
    expect(toBase(-1_000n, 'USD')).toBe(-41_200n);
    expect(toBase(500n, 'TRY')).toBe(500n);
  });

  it('refuses a currency without a rate, and a city without a base', async () => {
    const cityId = await lira();
    const { toBase } = await fx.currentValue(cityId);
    expect(() => toBase(1_000n, 'USD')).toThrow(FxRefusedError);
    expect(await refusal(fx.currentValue(await city()))).toBe('no_base_currency');
  });
});

describe('the value in the base at a moment (AP §9.10.1)', () => {
  it("converts at a journal's rate version, else at the rate in force at the moment", async () => {
    const cityId = await lira({ usd: true });
    const [first] = await fx.currentRates(cityId);
    const between = new Date();
    await fx.setRate(
      cityId,
      'USD',
      { value: '42.00', direction: 'base_per_unit' },
      { ...fin, confirmLargeChange: true },
    );
    const { base, toBase } = await fx.valueAt(cityId, between, [first!.versionId]);
    expect(base).toBe('TRY');
    expect(toBase(1_000n, 'USD', first!.versionId)).toBe(41_200n);
    expect(toBase(1_000n, 'USD', null)).toBe(41_200n);
    expect(toBase(500n, 'TRY', null)).toBe(500n);
    const later = await fx.valueAt(cityId, new Date(Date.now() + 1_000), []);
    expect(later.toBase(-1_000n, 'USD', null)).toBe(-42_000n);
  });

  it('refuses a currency with no rate by then, and a city without a base', async () => {
    const cityId = await lira();
    const { toBase } = await fx.valueAt(cityId, new Date(), []);
    expect(() => toBase(1_000n, 'USD', null)).toThrow(FxRefusedError);
    expect(await refusal(fx.valueAt(await city(), new Date(), []))).toBe('no_base_currency');
  });
});

describe('the settings, through the city currencies', () => {
  const owner = { editor: { id: finId, roles: ['OWN'] as const }, context, reason: 'Set' };

  it('take a currency key only for a currency of the city, enabled or not', async () => {
    const cityId = await lira();
    await accept(cityId, 'SYP', 2, false);
    await setRounding(cityId, 'SYP', 50_000);
    expect(await refusal(setRounding(cityId, 'USD', 50))).toBe('wrong_currency');
  });

  it('take a city amount only in its base currency', async () => {
    const cityId = await lira();
    const tolerance = (currency: string) =>
      settings.update('captain.remit_tolerance', { cityId }, { amountMinor: 500, currency }, owner);
    expect(await refusal(tolerance('USD'))).toBe('wrong_currency');
    await tolerance('TRY');
    expect(await settings.get('captain.remit_tolerance', { cityId })).toEqual({
      amountMinor: 500,
      currency: 'TRY',
    });
    expect(
      await refusal(
        settings.update(
          'captain.remit_tolerance',
          { cityId: await city() },
          { amountMinor: 500, currency: 'TRY' },
          owner,
        ),
      ),
    ).toBe('wrong_currency');
  });

  it('list a currency key once per currency of the city', async () => {
    const cityId = await lira();
    await accept(cityId, 'SYP', 2, false);
    const keys = (await settings.list(cityId, ['FIN'])).map((entry) => entry.key);
    expect(keys).toEqual([
      'currency.<code>.rounding_unit',
      'currency.SYP.rounding_unit',
      'currency.TRY.rounding_unit',
      'currency.<code>.rounding_mode',
      'currency.SYP.rounding_mode',
      'currency.TRY.rounding_mode',
    ]);
  });
});
