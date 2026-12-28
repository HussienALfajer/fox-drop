import 'reflect-metadata';
import { randomUUID } from 'node:crypto';
import { Test, type TestingModule } from '@nestjs/testing';
import pg from 'pg';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { DATABASE } from '../../database/database.module.js';
import type { Database } from '../../database/database.js';
import { startTestDatabase, type TestDatabase } from '../../database/test-database.js';
import { startTestValkey, type TestValkey } from '../../valkey/test-valkey.js';
import { type FxChange, FxService } from '../fx/index.js';
import { type JournalType, LedgerService } from '../ledger/index.js';
import { type Vehicle, vehicles } from '../settings/index.js';
import {
  type CaptainChange,
  CaptainsModule,
  CaptainsRefusedError,
  CaptainsService,
  type NewCaptain,
  type PayRate,
  type PayTableAnnounced,
} from './index.js';
import { LivePositions } from './live-positions.js';

// CaptainsService on a fresh database and Valkey: the captain record, its
// status and cash limit, the pay table, and going online and offline with the
// checks of CA §7.2 (AP §8.5.3–8.5.4, §9.7, §9.12.5).
let database: TestDatabase;
let cache: TestValkey;
let moduleRef: TestingModule;
let captains: CaptainsService;
let ledger: LedgerService;
let fx: FxService;
let db: Database['db'];
let sql: pg.Pool;

beforeAll(async () => {
  [database, cache] = await Promise.all([startTestDatabase(), startTestValkey()]);
  process.env.DATABASE_URL = database.appUrl;
  process.env.VALKEY_URL = cache.url;
  moduleRef = await Test.createTestingModule({ imports: [CaptainsModule] }).compile();
  await moduleRef.init();
  captains = moduleRef.get(CaptainsService);
  ledger = moduleRef.get(LedgerService);
  fx = moduleRef.get(FxService);
  ({ db } = moduleRef.get<Database>(DATABASE, { strict: false }));
  sql = new pg.Pool({ connectionString: database.appUrl });
}, 300_000);

afterAll(async () => {
  await moduleRef?.close();
  await sql?.end();
  await Promise.all([database?.stop(), cache?.stop()]);
});

const context = { ipAddress: '203.0.113.7', device: 'Firefox 140 on Windows' };
const change: CaptainChange = {
  actor: { type: 'admin', id: '0190f3a0-0000-7000-8000-0000000000a1', role: 'OWN' },
  context,
  reason: 'اختبار',
};
const fxSystem: FxChange = {
  actor: { type: 'system', id: null, role: null },
  context: { ipAddress: null, device: null },
};
const day = 86_400_000;
const device = { appVersion: '1.0.0', simulatedLocation: false, termsPending: false };

let cities = 0;

// A new city with TRY as its base and, when asked, USD at 40 TRY.
async function city({ usd = false } = {}): Promise<string> {
  cities += 1;
  const { rows } = await sql.query<{ id: string }>(
    'INSERT INTO geo.cities (code, name) VALUES ($1, $2) RETURNING id',
    [
      `C${String.fromCharCode(65 + Math.floor(cities / 26))}${String.fromCharCode(65 + (cities % 26))}`,
      `test city ${cities}`,
    ],
  );
  const cityId = rows[0]!.id;
  await fx.setCityCurrency(cityId, { currency: 'TRY', displayOrder: 1, enabled: true }, fxSystem);
  await fx.setBaseCurrency(cityId, 'TRY', fxSystem);
  if (usd) {
    await fx.setCityCurrency(
      cityId,
      { currency: 'USD', displayOrder: 2, enabled: false },
      fxSystem,
    );
    await fx.setRate(
      cityId,
      'USD',
      { value: '40', direction: 'base_per_unit' },
      {
        ...fxSystem,
        actor: { type: 'admin', id: '0190f3a0-0000-7000-8000-0000000000f1', role: 'FIN' },
      },
    );
    await fx.setCityCurrency(cityId, { currency: 'USD', displayOrder: 2, enabled: true }, fxSystem);
  }
  return cityId;
}

const motorbike: NewCaptain = {
  name: 'أحمد محمد علي',
  vehicle: 'motorbike',
  plateNumber: '123456',
  custodyLimit: { amount: 300_000n, currency: 'TRY' },
};

async function captain(overrides: Partial<NewCaptain> = {}, options = { usd: false }) {
  const cityId = await city(options);
  const id = await captains.createCaptain(cityId, { ...motorbike, ...overrides }, change);
  return { cityId, id };
}

// Cash in the captain's hands: + collected from a customer, − paid to a
// restaurant or handed in at the desk.
async function custody(
  cityId: string,
  captainId: string,
  type: JournalType,
  amount: bigint,
  currency = 'TRY',
) {
  await db.transaction(async (tx) => {
    const account = await ledger.openAccount(
      { cityId, purpose: 'captain.custody', ownerId: captainId, currency },
      tx,
    );
    const desk = type === 'custody.hand_in';
    const counter = await ledger.openAccount(
      desk
        ? { cityId, purpose: 'platform.cash', ownerId: randomUUID(), currency }
        : { cityId, purpose: 'platform.order_clearing', ownerId: null, currency },
      tx,
    );
    await ledger.post(
      {
        cityId,
        type,
        source: desk ? null : { kind: 'order', id: randomUUID() },
        actor: { type: 'system', id: null },
        entries: [
          { accountId: account, currency, amount },
          { accountId: counter, currency, amount: -amount },
        ],
      },
      tx,
    );
  });
}

const rate: PayRate = {
  basePay: 2_500n,
  includedMetres: 3_000,
  perExtraKm: 500n,
  waitingPerMinute: 0n,
  minimumPay: 2_500n,
};
const everyVehicle = (value: PayRate) =>
  Object.fromEntries(vehicles.map((vehicle) => [vehicle, value])) as Record<Vehicle, PayRate>;

describe('CaptainsService.createCaptain', () => {
  it('adds an active captain with its vehicle and cash limit, audited', async () => {
    const { id } = await captain();
    expect(await captains.captain(id, new Date())).toMatchObject({
      name: 'أحمد محمد علي',
      vehicle: 'motorbike',
      plateNumber: '123456',
      status: 'active',
      suspension: null,
      custodyLimit: { amount: 300_000n, currency: 'TRY' },
    });
    const { rows } = await sql.query(
      "SELECT changes FROM audit.events WHERE action = 'captain.create' AND target_id = $1",
      [id],
    );
    expect(rows[0].changes.custodyLimit).toEqual({
      before: null,
      after: { amount: '300000', currency: 'TRY' },
    });
  });

  it('refuses a motor vehicle without its plate, and a cash limit outside the base', async () => {
    const cityId = await city();
    await expect(
      captains.createCaptain(cityId, { ...motorbike, plateNumber: ' ' }, change),
    ).rejects.toMatchObject({ refusal: 'invalid_captain' });
    await expect(
      captains.createCaptain(
        cityId,
        { ...motorbike, custodyLimit: { amount: 1_000n, currency: 'USD' } },
        change,
      ),
    ).rejects.toMatchObject({ refusal: 'not_in_base_currency' });
    await expect(
      captains.createCaptain(
        cityId,
        { ...motorbike, custodyLimit: { amount: 0n, currency: 'TRY' } },
        change,
      ),
    ).rejects.toMatchObject({ refusal: 'invalid_captain' });
    expect(
      await captains.createCaptain(
        cityId,
        { ...motorbike, vehicle: 'walking', plateNumber: null },
        change,
      ),
    ).toEqual(expect.any(String));
  });
});

describe('CaptainsService.setStatus', () => {
  it('suspends with a reason and an end, reactivates, and ends at termination', async () => {
    const { id } = await captain();
    const now = new Date();
    const until = new Date(now.getTime() + day);
    await expect(
      captains.setStatus(id, 'suspended', { ...change, reason: ' ' }, now),
    ).rejects.toMatchObject({ refusal: 'reason_required' });
    await captains.setStatus(id, 'suspended', { ...change, reason: 'تأخر متكرر', until }, now);
    expect((await captains.captain(id, new Date()))?.suspension).toEqual({
      reason: 'تأخر متكرر',
      until,
    });
    await captains.setStatus(id, 'active', change, now);
    expect((await captains.captain(id, new Date()))?.suspension).toBeNull();
    await captains.setStatus(id, 'terminated', change, now);
    await expect(captains.setStatus(id, 'active', change, now)).rejects.toMatchObject({
      refusal: 'status_change_not_allowed',
    });
  });

  // CA §14 #23 (slice 2.16): who hears that a peak window started.
  it('lists the active captains of a city, a suspension past its end included', async () => {
    const { cityId, id: active } = await captain();
    const now = new Date();
    const suspended = await captains.createCaptain(cityId, motorbike, change);
    const ended = await captains.createCaptain(cityId, motorbike, change);
    const terminated = await captains.createCaptain(cityId, motorbike, change);
    await captains.setStatus(suspended, 'suspended', { ...change, reason: 'يوم' }, now);
    await captains.setStatus(
      ended,
      'suspended',
      { ...change, reason: 'ساعة', until: new Date(now.getTime() + 1000) },
      now,
    );
    await captains.setStatus(terminated, 'terminated', change, now);
    const later = new Date(now.getTime() + 2000);
    expect((await captains.activeCaptainIds(cityId, later)).sort()).toEqual([active, ended].sort());
  });

  it('reads a suspension past its end as active, and replaces a suspension', async () => {
    const { id } = await captain();
    const now = new Date();
    const until = new Date(now.getTime() + day);
    await captains.setStatus(id, 'suspended', { ...change, reason: 'يوم', until }, now);
    await captains.setStatus(id, 'suspended', { ...change, reason: 'سبعة أيام' }, now);
    expect((await captains.captain(id, now))?.suspension).toEqual({
      reason: 'سبعة أيام',
      until: null,
    });
    const later = new Date(now.getTime() + 2 * day);
    await captains.setStatus(id, 'suspended', { ...change, reason: 'يوم', until: later }, now);
    const after = new Date(later.getTime() + 1);
    expect(await captains.captain(id, after)).toMatchObject({ status: 'active', suspension: null });
    // The next step of the ladder needs no reactivation first (AP §9.7.6).
    await captains.setStatus(id, 'suspended', { ...change, reason: 'المرحلة التالية' }, after);
    expect((await captains.captain(id, after))?.status).toBe('suspended');
  });

  it('sets an online captain offline at once', async () => {
    const { id } = await captain();
    const now = new Date();
    await captains.goOnline(id, device, now);
    await captains.setStatus(id, 'suspended', change, new Date(now.getTime() + 1_000));
    expect((await captains.state(id, new Date(now.getTime() + 2_000))).availability).toEqual({
      state: 'suspended',
      reason: 'اختبار',
      until: null,
    });
    const { rows } = await sql.query(
      'SELECT end_reason FROM captains.online_periods WHERE captain_id = $1',
      [id],
    );
    expect(rows).toEqual([{ end_reason: 'suspended' }]);
  });
});

describe('CaptainsService.setCustodyLimit', () => {
  it('changes the limit at once with a reason, audited', async () => {
    const { id } = await captain();
    await expect(
      captains.setCustodyLimit(
        id,
        { amount: 500_000n, currency: 'TRY' },
        { ...change, reason: '' },
      ),
    ).rejects.toMatchObject({ refusal: 'reason_required' });
    await captains.setCustodyLimit(id, { amount: 500_000n, currency: 'TRY' }, change);
    expect((await captains.captain(id, new Date()))?.custodyLimit).toEqual({
      amount: 500_000n,
      currency: 'TRY',
    });
    const { rows } = await sql.query(
      "SELECT changes FROM audit.events WHERE action = 'captain.custody_limit' AND target_id = $1",
      [id],
    );
    expect(rows[0].changes.custodyLimit).toEqual({
      before: { amount: '300000', currency: 'TRY' },
      after: { amount: '500000', currency: 'TRY' },
    });
  });
});

// CA §4.5, §15, AP §9.7.4 (slice 2.43): the last device check, per phone.
describe('the device check', () => {
  it('keeps the last check of the phone that ran it', async () => {
    const { id } = await captain();
    expect(await captains.deviceCheck(id, 'phone-1')).toBeNull();
    const first = await captains.recordDeviceCheck(id, 'phone-1', [
      'test_offer',
      'notifications',
      'test_offer',
    ]);
    expect(first).toMatchObject({
      deviceId: 'phone-1',
      passed: false,
      failed: ['notifications', 'test_offer'],
    });
    expect(await captains.deviceCheck(id, 'phone-1')).toEqual(first);
    // Another phone has run none; the panel reads the last whatever the phone.
    expect(await captains.deviceCheck(id, 'phone-2')).toBeNull();
    expect(await captains.deviceCheck(id)).toEqual(first);
    const second = await captains.recordDeviceCheck(id, 'phone-2', []);
    expect(second).toMatchObject({ passed: true, failed: [] });
    expect(await captains.deviceCheck(id, 'phone-1')).toBeNull();
    await expect(
      sql.query('UPDATE captains.captains SET device_check_failed = NULL WHERE id = $1', [id]),
    ).rejects.toThrow(/captains_device_check_complete/);
  });
});

describe('CaptainsService.setPayTable', () => {
  // Readers ask with the server's clock, so a start «now» is on it too.
  it('starts the first table at once with the database clock ahead of the server’s', async () => {
    const cityId = await city();
    vi.useFakeTimers({ toFake: ['Date'], now: Date.now() - 5_000 });
    try {
      const first = await captains.setPayTable(
        cityId,
        { currency: 'TRY', rates: everyVehicle(rate) },
        change,
      );
      expect((await captains.payTable(cityId, new Date()))?.id).toBe(first);
    } finally {
      vi.useRealTimers();
    }
  });

  it('starts the first table now and every later one 7 days or more after', async () => {
    const cityId = await city();
    const first = await captains.setPayTable(
      cityId,
      { currency: 'TRY', rates: everyVehicle(rate) },
      change,
    );
    const now = new Date();
    expect(await captains.payTable(cityId, now)).toMatchObject({
      id: first,
      currency: 'TRY',
      rates: { motorbike: rate, walking: rate },
    });

    const raised = { ...rate, basePay: 3_000n };
    await expect(
      captains.setPayTable(
        cityId,
        {
          currency: 'TRY',
          rates: everyVehicle(raised),
          effectiveFrom: new Date(now.getTime() + day),
        },
        change,
      ),
    ).rejects.toMatchObject({ refusal: 'invalid_pay_table' });
    const second = await captains.setPayTable(
      cityId,
      { currency: 'TRY', rates: everyVehicle(raised) },
      change,
    );
    expect((await captains.payTable(cityId, new Date(now.getTime() + 6 * day)))?.id).toBe(first);
    expect(await captains.payTable(cityId, new Date(now.getTime() + 8 * day))).toMatchObject({
      id: second,
      rates: { car: raised },
    });
  });

  it('refuses a table without every vehicle, without a reason or outside the base', async () => {
    const cityId = await city();
    const noCar: Partial<Record<Vehicle, PayRate>> = everyVehicle(rate);
    delete noCar.car;
    await expect(
      captains.setPayTable(
        cityId,
        { currency: 'TRY', rates: noCar as Record<Vehicle, PayRate> },
        change,
      ),
    ).rejects.toMatchObject({ refusal: 'invalid_pay_table' });
    await expect(
      captains.setPayTable(
        cityId,
        { currency: 'TRY', rates: everyVehicle({ ...rate, basePay: -1n }) },
        change,
      ),
    ).rejects.toMatchObject({ refusal: 'invalid_pay_table' });
    await expect(
      captains.setPayTable(
        cityId,
        { currency: 'TRY', rates: everyVehicle(rate) },
        { ...change, reason: null },
      ),
    ).rejects.toMatchObject({ refusal: 'reason_required' });
    await expect(
      captains.setPayTable(cityId, { currency: 'USD', rates: everyVehicle(rate) }, change),
    ).rejects.toMatchObject({ refusal: 'not_in_base_currency' });
    expect(await captains.payTable(cityId, new Date())).toBeNull();
  });

  it('answers a repeat of the newest version at the same start with that version', async () => {
    const cityId = await city();
    const first = await captains.setPayTable(
      cityId,
      { currency: 'TRY', rates: everyVehicle(rate) },
      change,
    );
    const start = new Date(Date.now() + 8 * day);
    const raised = { currency: 'TRY', rates: everyVehicle({ ...rate, basePay: 3_000n }) };
    const second = await captains.setPayTable(cityId, { ...raised, effectiveFrom: start }, change);
    expect(await captains.setPayTable(cityId, { ...raised, effectiveFrom: start }, change)).toBe(
      second,
    );
    // Another start or other rates is a new version.
    const third = await captains.setPayTable(
      cityId,
      { ...raised, effectiveFrom: new Date(start.getTime() + day) },
      change,
    );
    expect(new Set([first, second, third]).size).toBe(3);
  });

  it('announces in its transaction a table that starts later, not one starting now', async () => {
    const cityId = await city();
    const heard: PayTableAnnounced[] = [];
    captains.onPayTableAnnounced(async (tx, announced) => {
      if (announced.cityId !== cityId) return;
      // In the publishing transaction: the version is already there.
      const { rows } = await tx.execute<{ count: number }>(
        `SELECT count(*)::int AS count FROM captains.pay_tables WHERE id = '${announced.tableId}'`,
      );
      expect(rows[0]!.count).toBe(1);
      heard.push(announced);
    });
    await captains.setPayTable(cityId, { currency: 'TRY', rates: everyVehicle(rate) }, change);
    expect(heard).toEqual([]);
    // The city's captains hear it, a suspended one too, a terminated one not.
    const active = { id: await captains.createCaptain(cityId, motorbike, change) };
    const ended = await captains.createCaptain(
      cityId,
      { ...motorbike, plateNumber: 'B 2' },
      change,
    );
    await captains.setStatus(ended, 'terminated', change, new Date());
    const suspended = await captains.createCaptain(
      cityId,
      { ...motorbike, plateNumber: 'B 3' },
      change,
    );
    await captains.setStatus(suspended, 'suspended', { ...change, until: null }, new Date());
    const start = new Date(Date.now() + 8 * day);
    const id = await captains.setPayTable(
      cityId,
      { currency: 'TRY', rates: everyVehicle(rate), effectiveFrom: start },
      change,
    );
    expect(heard).toEqual([
      {
        cityId,
        tableId: id,
        effectiveFrom: start,
        timeZone: expect.any(String),
        captainIds: expect.any(Array),
        at: expect.any(Date),
      },
    ]);
    expect([...heard[0]!.captainIds].sort()).toEqual([active.id, suspended].sort());
    // A repeat is not announced again.
    await captains.setPayTable(
      cityId,
      { currency: 'TRY', rates: everyVehicle(rate), effectiveFrom: start },
      change,
    );
    expect(heard).toHaveLength(1);
  });

  it('lists the versions newest first, each with its state', async () => {
    const cityId = await city();
    const now = new Date();
    const first = await captains.setPayTable(
      cityId,
      { currency: 'TRY', rates: everyVehicle(rate) },
      change,
    );
    const start = new Date(now.getTime() + 8 * day);
    const replaced = await captains.setPayTable(
      cityId,
      { currency: 'TRY', rates: everyVehicle(rate), effectiveFrom: start },
      change,
    );
    const announced = await captains.setPayTable(
      cityId,
      {
        currency: 'TRY',
        rates: everyVehicle({ ...rate, minimumPay: 9_000n }),
        effectiveFrom: start,
      },
      { ...change, reason: 'رفع الحد الأدنى' },
    );
    // The first starts when it is saved, after `now`: read as of a moment
    // after the saves.
    const versions = await captains.payTableVersions(cityId, new Date());
    expect(versions.map((version) => [version.id, version.state])).toEqual([
      [announced, 'announced'],
      [replaced, 'replaced'],
      [first, 'in_force'],
    ]);
    expect(versions[0]).toMatchObject({
      currency: 'TRY',
      effectiveFrom: start,
      editorId: change.actor.id,
      reason: 'رفع الحد الأدنى',
      rates: { car: { ...rate, minimumPay: 9_000n } },
    });
    // Once the new one starts, the first has ended.
    const later = await captains.payTableVersions(cityId, new Date(start.getTime() + 1));
    expect(later.map((version) => version.state)).toEqual(['in_force', 'replaced', 'ended']);
  });
});

describe('going online and offline (CA §7.2, §7.5)', () => {
  it('goes online once, and offline with no cash to hand in', async () => {
    const { id } = await captain();
    const now = new Date();
    expect((await captains.goOnline(id, device, now)).availability).toEqual({
      state: 'online_available',
      since: now,
    });
    const later = new Date(now.getTime() + 10_000);
    expect((await captains.goOnline(id, device, later)).availability).toEqual({
      state: 'online_available',
      since: now,
    });
    expect(await captains.goOffline(id, later)).toEqual({ handIn: null });
    expect((await captains.state(id, later)).availability).toEqual({
      state: 'offline',
      offersExpired: null,
    });
  });

  it('reminds of the cash held when going offline', async () => {
    const { cityId, id } = await captain();
    await custody(cityId, id, 'custody.collect', 41_000n);
    const now = new Date();
    await captains.goOnline(id, device, now);
    expect(await captains.goOffline(id, now)).toEqual({
      handIn: { amount: 41_000n, currency: 'TRY' },
    });
  });

  it('refuses at the cash limit and warns from 80% of it', async () => {
    const { cityId, id } = await captain();
    await custody(cityId, id, 'custody.collect', 240_000n);
    const now = new Date();
    expect((await captains.state(id, now)).custody).toMatchObject({
      usage: { amount: 240_000n, currency: 'TRY' },
      warn: true,
    });
    await custody(cityId, id, 'custody.collect', 60_000n);
    const refused = await captains.goOnline(id, device, now).catch((error: unknown) => error);
    expect(refused).toBeInstanceOf(CaptainsRefusedError);
    expect((refused as CaptainsRefusedError).blocks).toEqual([
      { kind: 'cash_limit', limit: 300_000n },
    ]);
  });

  it('counts a pickup payment against the cash collected, never below zero usage', async () => {
    const { cityId, id } = await captain();
    await custody(cityId, id, 'custody.pay_merchant', -400_000n);
    const now = new Date();
    expect((await captains.state(id, now)).custody.usage.amount).toBe(0n);
    expect((await captains.goOnline(id, device, now)).availability.state).toBe('online_available');
  });

  it('refuses cash due from a closed day until it is handed in (AP §8.5.4)', async () => {
    const { cityId, id } = await captain();
    await custody(cityId, id, 'custody.collect', 41_000n);
    // Two days later the last cutoff is after the collection.
    const later = new Date(Date.now() + 2 * day);
    const refused = await captains.goOnline(id, device, later).catch((error: unknown) => error);
    expect((refused as CaptainsRefusedError).blocks).toEqual([
      {
        kind: 'closed_due',
        amount: 41_000n,
        cutoff: (await captains.state(id, later)).custody.lastCutoff,
      },
    ]);
    await custody(cityId, id, 'custody.hand_in', -41_000n);
    expect((await captains.state(id, later)).custody.closedDue.amount).toBe(0n);
    expect((await captains.goOnline(id, device, later)).availability.state).toBe(
      'online_available',
    );
  });

  it('refuses a suspended captain, a terminated one and a simulated location', async () => {
    const { id } = await captain();
    const now = new Date();
    const blocks = (promise: Promise<unknown>) =>
      promise.then(
        () => [],
        (error: CaptainsRefusedError) => error.blocks.map((block) => block.kind),
      );
    expect(
      await blocks(captains.goOnline(id, { ...device, simulatedLocation: true }, now)),
    ).toEqual(['simulated_location']);
    await captains.setStatus(id, 'suspended', change, now);
    expect(await blocks(captains.goOnline(id, device, now))).toEqual(['suspended']);
    await captains.setStatus(id, 'terminated', change, now);
    expect(await blocks(captains.goOnline(id, device, now))).toEqual(['contract_ended']);
  });

  it('counts every currency at its current rate and nets them in closed_due (AP §8.5.4)', async () => {
    const { cityId, id } = await captain({}, { usd: true });
    // Paid a restaurant 400 TRY, collected 10 USD (400 TRY) from the customer.
    await custody(cityId, id, 'custody.pay_merchant', -40_000n);
    await custody(cityId, id, 'custody.collect', 1_000n, 'USD');
    const later = new Date(Date.now() + 2 * day);
    const { custody: held } = await captains.state(id, later);
    // Usage is the positive positions only; closed_due nets them.
    expect(held.usage).toEqual({ amount: 40_000n, currency: 'TRY' });
    expect(held.closedDue).toEqual({ amount: 0n, currency: 'TRY' });
    expect((await captains.goOnline(id, device, later)).availability.state).toBe(
      'online_available',
    );
    // A disabled currency still counts, and going offline still works.
    await fx.setCityCurrency(
      cityId,
      { currency: 'USD', displayOrder: 2, enabled: false },
      fxSystem,
    );
    expect((await captains.state(id, later)).custody.usage.amount).toBe(40_000n);
    expect(await captains.goOffline(id, later)).toEqual({
      handIn: { amount: 40_000n, currency: 'TRY' },
    });
  });

  it('blocks on a closed day due in another currency', async () => {
    const { cityId, id } = await captain({}, { usd: true });
    await custody(cityId, id, 'custody.collect', 500n, 'USD');
    const refused = await captains
      .goOnline(id, device, new Date(Date.now() + 2 * day))
      .catch((error: unknown) => error);
    expect((refused as CaptainsRefusedError).blocks).toMatchObject([
      { kind: 'closed_due', amount: 20_000n },
    ]);
  });

  it('splits each currency into its part from closed days and from today, for the desk (AP §9.10.3)', async () => {
    const { cityId, id } = await captain({}, { usd: true });
    await custody(cityId, id, 'custody.collect', 1_000n, 'USD');
    await custody(cityId, id, 'custody.collect', 41_000n);
    const now = new Date();
    expect((await captains.deskCustody(id, now)).custody.currencies).toEqual([
      { currency: 'TRY', balance: 41_000n, closedDue: 0n, today: 41_000n, balanceInBase: 41_000n },
      { currency: 'USD', balance: 1_000n, closedDue: 0n, today: 1_000n, balanceInBase: 40_000n },
    ]);
    // After the next cutoff the same cash is due from a closed day.
    const later = new Date(now.getTime() + 2 * day);
    const desk = await captains.deskLock(id, later);
    expect(desk.captain).toMatchObject({ id, cityId, status: 'active' });
    const locked = await db.transaction((tx) => desk.lock(tx));
    expect(locked.currencies).toEqual([
      { currency: 'TRY', balance: 41_000n, closedDue: 41_000n, today: 0n, balanceInBase: 41_000n },
      { currency: 'USD', balance: 1_000n, closedDue: 1_000n, today: 0n, balanceInBase: 40_000n },
    ]);
    expect(locked.closedDue.amount).toBe(81_000n);
  });

  it('finds the captains of a city by a part of their name', async () => {
    const { cityId, id } = await captain({ name: 'سامر خالد الحسن' });
    expect(await captains.findByName(cityId, 'خالد', 10)).toEqual([
      { id, cityId, name: 'سامر خالد الحسن', status: 'active' },
    ]);
    expect(await captains.findByName(cityId, '%', 10)).toEqual([]);
  });

  it('converts a cash limit set in another of the city currencies', async () => {
    const { cityId, id } = await captain(
      { custodyLimit: { amount: 7_500n, currency: 'USD' } },
      { usd: true },
    );
    await custody(cityId, id, 'custody.collect', 300_000n);
    expect((await captains.state(id, new Date())).custody).toMatchObject({
      usage: { amount: 300_000n, currency: 'TRY' },
      limit: { amount: 300_000n, currency: 'TRY' },
    });
  });

  it('refuses an unknown captain', async () => {
    await expect(captains.state(randomUUID(), new Date())).rejects.toMatchObject({
      refusal: 'unknown_captain',
    });
  });
});

describe('the cash limit warning (CA §10.4, AP §8.5.3)', () => {
  const warned: string[] = [];
  beforeAll(() => {
    captains.onAvailabilityChanged((_tx, change) => {
      if (change.kind === 'custody_warning') warned.push(change.captainId);
      return Promise.resolve();
    });
  });
  const warningsOf = (id: string) => warned.filter((captainId) => captainId === id).length;

  it('warns once each time usage rises past captain.custody_warn_pct', async () => {
    // The limit is 3 000 ₺, so the warning is at 2 400 ₺.
    const { cityId, id } = await captain();
    let at = Date.now();
    const sweep = () => captains.sweepCustodyWarnings(cityId, new Date((at += 60_000)));
    await custody(cityId, id, 'custody.collect', 230_000n);
    await sweep();
    expect(warningsOf(id)).toBe(0);

    await custody(cityId, id, 'custody.collect', 20_000n);
    await sweep();
    expect(warningsOf(id)).toBe(1);
    expect((await captains.state(id, new Date(at))).custody.warn).toBe(true);

    // Up again, still past it: no second warning.
    await custody(cityId, id, 'custody.collect', 10_000n);
    await sweep();
    await sweep();
    expect(warningsOf(id)).toBe(1);

    // Down below it, then up past it again: a second warning.
    await custody(cityId, id, 'custody.hand_in', -100_000n);
    await sweep();
    expect(warningsOf(id)).toBe(1);
    await custody(cityId, id, 'custody.collect', 100_000n);
    await sweep();
    expect(warningsOf(id)).toBe(2);
    const { rows } = await sql.query<{ cleared: boolean }>(
      'SELECT cleared_at IS NOT NULL AS cleared FROM captains.custody_warnings WHERE captain_id = $1 ORDER BY warned_at',
      [id],
    );
    expect(rows).toEqual([{ cleared: true }, { cleared: false }]);
  });

  it('leaves out a terminated captain', async () => {
    const { cityId, id } = await captain();
    await custody(cityId, id, 'custody.collect', 290_000n);
    await captains.setStatus(id, 'terminated', change, new Date());
    await captains.sweepCustodyWarnings(cityId, new Date());
    expect(warningsOf(id)).toBe(0);
  });
});

describe('the hand-in reminders (CA §10.3, AP §8.5.4)', () => {
  it('names the cash to hand in, whether some is from today, and the end of the offers after the cutoff', async () => {
    const { cityId, id } = await captain();
    const quiet = await captains.createCaptain(cityId, { ...motorbike, name: 'ثاني' }, change);
    const start = new Date();
    await captains.goOnline(id, device, start);
    await custody(cityId, id, 'custody.collect', 41_000n);
    const today = await captains.cashReminders(cityId, start, { evening: true });
    expect(today.find((reminder) => reminder.captainId === id)).toEqual({
      captainId: id,
      handIn: { amount: 41_000n, currency: 'TRY' },
      heldToday: true,
      remitBy: null,
    });
    expect(today.find((reminder) => reminder.captainId === quiet)).toEqual({
      captainId: quiet,
      handIn: null,
      heldToday: false,
      remitBy: null,
    });

    // Online across the next cutoff with that cash due: offers continue for
    // captain.remit_online_grace_hours (4), then stop.
    const cutoff = (await captains.state(id, new Date(start.getTime() + day))).custody.lastCutoff;
    const after = new Date(cutoff.getTime() + 60_000);
    const [reminder] = (await captains.cashReminders(cityId, after, { evening: false })).filter(
      (line) => line.captainId === id,
    );
    expect(reminder).toEqual({
      captainId: id,
      handIn: { amount: 41_000n, currency: 'TRY' },
      heldToday: false,
      remitBy: new Date(cutoff.getTime() + 4 * 3_600_000),
    });
    expect((await captains.state(id, after)).remitBy).toEqual(reminder!.remitBy);
    const late = new Date(cutoff.getTime() + 4 * 3_600_000);
    expect((await captains.state(id, late)).remitBy).toBeNull();
    // Outside the evening's window and the offers after a cutoff: nothing read.
    expect(await captains.cashReminders(cityId, late, { evening: false })).toEqual([]);
    expect((await captains.state(id, late)).availability).toMatchObject({
      state: 'not_receiving_offers',
      reasons: ['closed_due'],
    });
  });
});

describe('hand-in grace (AP §8.5.4)', () => {
  const heard: { kind: string; captainId: string; until?: Date }[] = [];
  beforeAll(() => {
    captains.onAvailabilityChanged((_tx, change) => {
      if (change.kind === 'hand_in_grace') heard.push(change);
      return Promise.resolve();
    });
  });
  const fin: CaptainChange = { ...change, reason: 'المكتب مغلق اليوم' };
  const blocked = async (id: string, at: Date) =>
    captains.goOnline(id, device, at).then(
      () => null,
      (error: unknown) => (error as CaptainsRefusedError).blocks?.map((block) => block.kind),
    );

  it('lifts the block of one captain until the next cutoff, the custody staying due', async () => {
    const { cityId, id } = await captain();
    await custody(cityId, id, 'custody.collect', 41_000n);
    const later = new Date(Date.now() + 2 * day);
    expect(await blocked(id, later)).toEqual(['closed_due']);

    const grace = await captains.grantGrace(id, fin, later);
    const { lastCutoff } = (await captains.state(id, later)).custody;
    expect(grace).toMatchObject({ bulk: false, reason: 'المكتب مغلق اليوم' });
    expect(grace.until.getTime()).toBe(lastCutoff.getTime() + day);
    expect((await captains.state(id, later)).handInGrace).toEqual(grace);
    expect((await captains.goOnline(id, device, later)).availability.state).toBe(
      'online_available',
    );
    expect((await captains.state(id, later)).custody.closedDue.amount).toBe(41_000n);
    expect(heard).toContainEqual(expect.objectContaining({ captainId: id, until: grace.until }));
    const audit = await sql.query(
      "SELECT changes FROM audit.events WHERE action = 'captain.hand_in_grace' AND target_id = $1",
      [id],
    );
    expect(audit.rows).toHaveLength(1);

    // A repeat before the cutoff answers the same grace.
    expect(await captains.grantGrace(id, fin, new Date(later.getTime() + 60_000))).toEqual(grace);

    await captains.goOffline(id, later);
    const afterCutoff = new Date(grace.until.getTime() + 60_000);
    expect(await blocked(id, afterCutoff)).toEqual(['closed_due']);
    expect((await captains.state(id, afterCutoff)).handInGrace).toBeNull();
  });

  it('needs a reason and cash due from a closed day', async () => {
    const { cityId, id } = await captain();
    const refusal = (promise: Promise<unknown>) =>
      promise.then(
        () => null,
        (error: unknown) => (error as CaptainsRefusedError).refusal,
      );
    expect(await refusal(captains.grantGrace(id, fin, new Date()))).toBe('nothing_due');
    await custody(cityId, id, 'custody.collect', 41_000n);
    const later = new Date(Date.now() + 2 * day);
    expect(await refusal(captains.grantGrace(id, { ...fin, reason: '  ' }, later))).toBe(
      'reason_required',
    );
    expect(await refusal(captains.grantGrace(randomUUID(), fin, later))).toBe('unknown_captain');
  });

  it('grants every captain of the city one business day, telling those blocked', async () => {
    const { cityId, id: first } = await captain();
    const second = await captains.createCaptain(cityId, { ...motorbike, name: 'ثاني' }, change);
    const clear = await captains.createCaptain(cityId, { ...motorbike, name: 'ثالث' }, change);
    await custody(cityId, first, 'custody.collect', 41_000n);
    await custody(cityId, second, 'custody.collect', 5_000n);
    const later = new Date(Date.now() + 2 * day);

    const { grace, captainIds } = await captains.grantBulkGrace(cityId, fin, later);
    expect(grace).toMatchObject({ bulk: true, reason: 'المكتب مغلق اليوم' });
    expect(new Set(captainIds)).toEqual(new Set([first, second]));
    expect(heard.filter((each) => each.captainId === clear)).toEqual([]);
    for (const id of [first, second]) {
      expect((await captains.goOnline(id, device, later)).availability.state).toBe(
        'online_available',
      );
    }
    const audit = await sql.query(
      "SELECT changes FROM audit.events WHERE action = 'captain.bulk_hand_in_grace' AND target_id = $1",
      [cityId],
    );
    expect(audit.rows).toHaveLength(1);
    // A captain of another city is not covered.
    const other = await captain();
    await custody(other.cityId, other.id, 'custody.collect', 1_000n);
    expect(await blocked(other.id, later)).toEqual(['closed_due']);
  });
});

describe('CaptainsService.eligibleNear (AP §9.12.6)', () => {
  const restaurant = { latitude: 36.587, longitude: 37.046 };
  const near = { latitude: 36.588, longitude: 37.047 };
  const online = async (
    point: { latitude: number; longitude: number },
    simulatedLater = false,
    inCity?: string,
  ) => {
    const { cityId, id } = inCity
      ? { cityId: inCity, id: await captains.createCaptain(inCity, motorbike, change) }
      : await captain();
    const now = new Date();
    await captains.goOnline(id, device, now);
    const points = [{ ...point, accuracyMetres: 8, recordedAt: now, simulated: false }];
    if (simulatedLater) {
      points.push({
        ...point,
        accuracyMetres: 8,
        recordedAt: new Date(now.getTime() + 1),
        simulated: true,
      });
    }
    await captains.recordLocations(id, points, new Date(now.getTime() + 2));
    return { cityId, id };
  };

  it('finds an online captain near the restaurant, and none once offline', async () => {
    const { cityId, id } = await online(near);
    expect(await captains.eligibleNear(cityId, restaurant, 500, new Date())).toBe(true);
    await captains.goOffline(id, new Date());
    expect(await captains.eligibleNear(cityId, restaurant, 500, new Date())).toBe(false);
  });

  it('gives the nearest eligible captain with its vehicle and position, for the search start', async () => {
    const { cityId, id } = await online(near);
    const nearest = await captains.nearestEligible(cityId, restaurant, 500, new Date());
    expect(nearest).toMatchObject({ captainId: id, vehicle: 'motorbike' });
    expect(nearest!.position.latitude).toBeCloseTo(near.latitude, 5);
    expect(nearest!.position.longitude).toBeCloseTo(near.longitude, 5);
    await captains.goOffline(id, new Date());
    expect(await captains.nearestEligible(cityId, restaurant, 500, new Date())).toBeNull();
  });

  it('reads the locations when Valkey cannot answer (architecture §5.7)', async () => {
    const { cityId, id } = await online(near);
    const positions = moduleRef.get(LivePositions);
    const spy = vi.spyOn(positions, 'near').mockResolvedValue(null);
    try {
      const nearest = await captains.nearestEligible(cityId, restaurant, 500, new Date());
      expect(nearest).toMatchObject({ captainId: id });
      expect(nearest!.position.latitude).toBeCloseTo(near.latitude, 5);
      expect(await captains.eligibleNear(cityId, restaurant, 500, new Date())).toBe(true);
      // About 5.5 km away is outside the 3 km radius there too.
      expect(
        await captains.eligibleNear(
          cityId,
          { latitude: 36.587, longitude: 37.108 },
          500,
          new Date(),
        ),
      ).toBe(false);
      await captains.goOffline(id, new Date());
      expect(await captains.eligibleNear(cityId, restaurant, 500, new Date())).toBe(false);
    } finally {
      spy.mockRestore();
    }
  });

  it('leaves out a position older than 10 minutes', async () => {
    const { cityId } = await online(near);
    const later = new Date(Date.now() + 11 * 60_000);
    expect(await captains.eligibleNear(cityId, restaurant, 500, later)).toBe(false);
  });

  it('leaves out an online captain who receives no offers (a simulated location)', async () => {
    const { cityId } = await online(near, true);
    expect(await captains.eligibleNear(cityId, restaurant, 500, new Date())).toBe(false);
  });

  it('makes a captain with an active order busy: no offers, and no going offline (CA §7.1, §15)', async () => {
    const { cityId, id } = await online(near);
    captains.useActiveOrders((ids) => Promise.resolve(new Set(ids.filter((each) => each === id))));
    try {
      expect((await captains.state(id, new Date())).availability.state).toBe('busy');
      expect(await captains.nearestEligible(cityId, restaurant, 500, new Date())).toBeNull();
      const [seen] = (await captains.candidates(cityId, restaurant, 500, new Date())).filter(
        (each) => each.captainId === id,
      );
      expect(seen?.reasons).toEqual(['busy']);
      await expect(captains.goOffline(id, new Date())).rejects.toMatchObject({
        refusal: 'active_order',
      });
    } finally {
      captains.useActiveOrders(() => Promise.resolve(new Set()));
    }
    await captains.goOffline(id, new Date());
  });

  it('lists every online captain of the city with why it cannot take the trip (AP §9.3.2)', async () => {
    const { cityId, id } = await online(near);
    // About 5.5 km east, beyond the 3 km search radius.
    const far = await online({ latitude: 36.587, longitude: 37.108 }, false, cityId);
    const simulated = await online(near, true, cityId);
    try {
      const mine = async (tripMetres: number) =>
        new Map(
          (await captains.candidates(cityId, restaurant, tripMetres, new Date())).map((each) => [
            each.captainId,
            each,
          ]),
        );
      const listed = await mine(500);
      expect(listed.get(id)).toMatchObject({ name: expect.any(String), vehicle: 'motorbike' });
      expect(listed.get(id)!.reasons).toEqual([]);
      expect(listed.get(id)!.straightMetres).toBeGreaterThan(100);
      expect(listed.get(id)!.straightMetres).toBeLessThan(200);
      expect(listed.get(far.id)!.reasons).toEqual(['out_of_range']);
      expect(listed.get(simulated.id)!.reasons).toEqual(['simulated_location']);
      // Nearest first.
      const order = [...listed.keys()];
      expect(order.indexOf(id)).toBeLessThan(order.indexOf(far.id));
      // A motorbike takes trips up to dispatch.max_distance_km.motorbike (10 km).
      expect((await mine(12_000)).get(id)!.reasons).toEqual(['vehicle_not_allowed']);
    } finally {
      for (const each of [id, far.id, simulated.id]) await captains.goOffline(each, new Date());
    }
  });
});

// CA §7.3, §7.6, K13, K18 (slice 2.13a): last-order mode, asked by the
// captain or set by a force offline or a suspension during an order, ends
// the online period once the order left the captain.
describe('last-order mode and force offline', () => {
  const active = new Set<string>();
  const changes: { kind: string; captainId: string; atOnce?: boolean; reason?: string }[] = [];
  beforeAll(() => {
    captains.onAvailabilityChanged((_tx, change) => {
      changes.push(change);
      return Promise.resolve();
    });
  });

  async function onOrder() {
    const { id } = await captain();
    await captains.goOnline(id, device, new Date());
    active.add(id);
    captains.useActiveOrders((ids) =>
      Promise.resolve(new Set(ids.filter((each) => active.has(each)))),
    );
    return id;
  }

  async function leaves(id: string, now = new Date()) {
    active.delete(id);
    const after = await db.transaction((tx) => captains.afterOrderLeft(tx, id, now));
    await after();
  }

  async function endReason(id: string) {
    const { rows } = await sql.query<{ end_reason: string | null }>(
      'SELECT end_reason FROM captains.online_periods WHERE captain_id = $1 ORDER BY started_at DESC LIMIT 1',
      [id],
    );
    return rows[0]?.end_reason ?? null;
  }

  it('turns on with an order, is never offered, and goes offline when the order leaves', async () => {
    const id = await onOrder();
    const state = await captains.setLastOrder(id, true, new Date());
    expect(state.availability).toMatchObject({ state: 'last_order', by: 'captain', reason: null });
    // An order that leaves while another stays changes nothing.
    await db.transaction(async (tx) => (await captains.afterOrderLeft(tx, id, new Date()))());
    expect((await captains.state(id, new Date())).availability.state).toBe('last_order');
    await leaves(id);
    expect((await captains.state(id, new Date())).availability).toEqual({
      state: 'offline',
      offersExpired: null,
    });
    expect(await endReason(id)).toBe('last_order');
    expect(changes.at(-1)).toMatchObject({ kind: 'offline_after_order', captainId: id });
  });

  it('can be cancelled by the captain before the order ends', async () => {
    const id = await onOrder();
    await captains.setLastOrder(id, true, new Date());
    expect((await captains.setLastOrder(id, false, new Date())).availability.state).toBe('busy');
    await leaves(id);
    expect((await captains.state(id, new Date())).availability.state).toBe('online_available');
    await captains.goOffline(id, new Date());
  });

  it('needs an order to turn on, and the captain online', async () => {
    const { id } = await captain();
    await expect(captains.setLastOrder(id, true, new Date())).rejects.toMatchObject({
      refusal: 'not_online',
    });
    await captains.goOnline(id, device, new Date());
    await expect(captains.setLastOrder(id, true, new Date())).rejects.toMatchObject({
      refusal: 'no_active_order',
    });
    await captains.goOffline(id, new Date());
  });

  it('forces an online captain offline at once with the reason (AP §9.7.5)', async () => {
    const { id } = await captain();
    await captains.goOnline(id, device, new Date());
    await expect(
      captains.forceOffline(id, { ...change, reason: ' ' }, new Date()),
    ).rejects.toMatchObject({ refusal: 'reason_required' });
    await captains.forceOffline(id, { ...change, reason: 'تأخر في التسليم' }, new Date());
    expect((await captains.state(id, new Date())).availability).toEqual({
      state: 'offline',
      offersExpired: null,
    });
    expect(await endReason(id)).toBe('forced');
    expect(changes.at(-1)).toMatchObject({
      kind: 'forced_offline',
      captainId: id,
      atOnce: true,
      reason: 'تأخر في التسليم',
    });
  });

  it('puts a captain on an order in last-order mode instead (K18), which they cannot cancel', async () => {
    const id = await onOrder();
    await captains.setLastOrder(id, true, new Date());
    await captains.forceOffline(id, { ...change, reason: 'تأخر في التسليم' }, new Date());
    expect((await captains.state(id, new Date())).availability).toMatchObject({
      state: 'last_order',
      by: 'forced',
      reason: 'تأخر في التسليم',
    });
    expect(changes.at(-1)).toMatchObject({ kind: 'forced_offline', atOnce: false });
    await expect(captains.setLastOrder(id, false, new Date())).rejects.toMatchObject({
      refusal: 'last_order_not_yours',
    });
    await expect(captains.goOffline(id, new Date())).rejects.toMatchObject({
      refusal: 'active_order',
    });
    await leaves(id);
    expect(await endReason(id)).toBe('forced');
  });

  it('keeps a captain suspended during an order tracked until it ends (K18)', async () => {
    const id = await onOrder();
    const now = new Date();
    await captains.setStatus(id, 'suspended', { ...change, until: null }, now);
    expect((await captains.state(id, now)).availability).toMatchObject({
      state: 'last_order',
      by: 'suspended',
      reason: 'اختبار',
    });
    await leaves(id);
    expect((await captains.state(id, new Date())).availability.state).toBe('suspended');
    expect(await endReason(id)).toBe('suspended');
  });

  it('lifts the suspension mode when the captain is reactivated or the suspension ends', async () => {
    const id = await onOrder();
    const now = new Date();
    await captains.setStatus(id, 'suspended', { ...change, until: null }, now);
    await captains.setStatus(id, 'active', change, now);
    expect((await captains.state(id, now)).availability.state).toBe('busy');
    const until = new Date(now.getTime() + 60_000);
    await captains.setStatus(id, 'suspended', { ...change, until }, now);
    await leaves(id, new Date(until.getTime() + 1_000));
    expect((await captains.state(id, new Date(until.getTime() + 1_000))).availability.state).toBe(
      'online_available',
    );
    await captains.goOffline(id, new Date(until.getTime() + 1_000));
  });

  it('keeps a captain terminated during an order tracked until it ends (K18)', async () => {
    const id = await onOrder();
    await captains.setStatus(id, 'terminated', change, new Date());
    expect((await captains.state(id, new Date())).availability).toMatchObject({
      state: 'last_order',
      by: 'terminated',
    });
    await leaves(id);
    expect((await captains.state(id, new Date())).availability).toEqual({
      state: 'offline',
      offersExpired: null,
    });
    expect(await endReason(id)).toBe('terminated');
  });

  it('writes nothing for a repeated force offline, and a suspension never lifts it', async () => {
    const id = await onOrder();
    await captains.forceOffline(id, { ...change, reason: 'السبب الأول' }, new Date());
    const heard = changes.length;
    await captains.forceOffline(id, { ...change, reason: 'السبب الثاني' }, new Date());
    expect(changes.length).toBe(heard);
    const now = new Date();
    await captains.setStatus(id, 'suspended', { ...change, until: null }, now);
    await captains.setStatus(id, 'active', change, now);
    expect((await captains.state(id, now)).availability).toMatchObject({
      state: 'last_order',
      by: 'forced',
      reason: 'السبب الأول',
    });
    await leaves(id);
    expect(await endReason(id)).toBe('forced');
  });

  it('shows a captain whose suspension lapsed during the order as busy', async () => {
    const id = await onOrder();
    const now = new Date();
    const until = new Date(now.getTime() + 60_000);
    await captains.setStatus(id, 'suspended', { ...change, until }, now);
    expect((await captains.state(id, new Date(until.getTime() + 1))).availability.state).toBe(
      'busy',
    );
    await leaves(id, new Date(until.getTime() + 1));
    await captains.goOffline(id, new Date(until.getTime() + 1));
  });
});
