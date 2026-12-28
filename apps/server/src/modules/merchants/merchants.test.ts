import 'reflect-metadata';
import { Test, type TestingModule } from '@nestjs/testing';
import pg from 'pg';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { startTestDatabase, type TestDatabase } from '../../database/test-database.js';
import { startTestValkey, type TestValkey } from '../../valkey/test-valkey.js';
import { type FxChange, FxRefusedError, FxService } from '../fx/index.js';
import { type GeoChange, GeoService, type Point } from '../geo/index.js';
import {
  type MerchantChange,
  MerchantsModule,
  MerchantsRefusedError,
  MerchantsService,
  type NewRestaurant,
} from './index.js';

// MerchantsService on a fresh database and Valkey: the restaurant record, its
// account status, hours, coverage, minimum order, commission and menu
// (AP §9.6, RA §7, §9, §10).
let database: TestDatabase;
let cache: TestValkey;
let moduleRef: TestingModule;
let merchants: MerchantsService;
let geo: GeoService;
let fx: FxService;
let sql: pg.Pool;

beforeAll(async () => {
  [database, cache] = await Promise.all([startTestDatabase(), startTestValkey()]);
  process.env.DATABASE_URL = database.appUrl;
  process.env.VALKEY_URL = cache.url;
  moduleRef = await Test.createTestingModule({ imports: [MerchantsModule] }).compile();
  await moduleRef.init();
  merchants = moduleRef.get(MerchantsService);
  geo = moduleRef.get(GeoService);
  fx = moduleRef.get(FxService);
  sql = new pg.Pool({ connectionString: database.appUrl });
}, 300_000);

afterAll(async () => {
  await moduleRef?.close();
  await sql?.end();
  await Promise.all([database?.stop(), cache?.stop()]);
});

const context = { ipAddress: '203.0.113.7', device: 'Firefox 140 on Windows' };
const change: MerchantChange & GeoChange = {
  actor: { type: 'admin', id: '0190f3a0-0000-7000-8000-0000000000a1', role: 'OWN' },
  context,
};
const fxSystem: FxChange = {
  actor: { type: 'system', id: null, role: null },
  context: { ipAddress: null, device: null },
};

// A square around a centre; half = 0.01° is about 2 km across.
function square({ latitude, longitude }: Point, half = 0.01): Point[] {
  return [
    { latitude: latitude - half, longitude: longitude - half },
    { latitude: latitude - half, longitude: longitude + half },
    { latitude: latitude + half, longitude: longitude + half },
    { latitude: latitude + half, longitude: longitude - half },
  ];
}

const pin = { latitude: 36.587, longitude: 37.046 };
let cities = 0;

// A new city with TRY as its base and one active zone around the pin.
async function city(): Promise<{ cityId: string; zoneId: string }> {
  cities += 1;
  const { rows } = await sql.query<{ id: string }>(
    'INSERT INTO geo.cities (code, name) VALUES ($1, $2) RETURNING id',
    [
      `M${String.fromCharCode(65 + Math.floor(cities / 26))}${String.fromCharCode(65 + (cities % 26))}`,
      `test city ${cities}`,
    ],
  );
  const cityId = rows[0]!.id;
  await fx.setCityCurrency(cityId, { currency: 'TRY', displayOrder: 1, enabled: true }, fxSystem);
  await fx.setCityCurrency(cityId, { currency: 'USD', displayOrder: 2, enabled: true }, fxSystem);
  await fx.setBaseCurrency(cityId, 'TRY', fxSystem);
  const zoneId = await geo.createZone(
    cityId,
    { name: 'centre', area: square(pin), active: true },
    change,
  );
  return { cityId, zoneId };
}

const restaurant: NewRestaurant = {
  nameAr: 'مطعم التجربة',
  location: pin,
  coverage: { kind: 'radius', radiusMetres: 1000 },
  minimumOrder: { amount: 10_000n, currency: 'TRY' },
  commissionBp: 1500,
  defaultPrepMin: 20,
};

const refusal = (refusal: string) =>
  expect.objectContaining({ name: 'MerchantsRefusedError', refusal });

describe('MerchantsService.createRestaurant (AP §9.6.3)', () => {
  it('creates a visible draft with its coverage, minimum order and commission', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    expect(await merchants.restaurant(id)).toMatchObject({
      id,
      cityId,
      nameAr: 'مطعم التجربة',
      accountStatus: 'draft',
      visible: true,
      coverage: { kind: 'radius', radiusMetres: 1000 },
      minimumOrder: { amount: 10_000n, currency: 'TRY' },
      commissionBp: 1500,
      defaultPrepMin: 20,
      schedule: [],
    });
    const { rows } = await sql.query(
      "SELECT actor_type, changes FROM audit.events WHERE target_id = $1 AND action = 'restaurant.create'",
      [id],
    );
    expect(rows).toMatchObject([
      {
        actor_type: 'admin',
        changes: { minimumOrder: { before: null, after: { amount: '10000', currency: 'TRY' } } },
      },
    ]);
  });

  it('refuses a prep time outside the chooser limits', async () => {
    const { cityId } = await city();
    for (const defaultPrepMin of [4, 91, 40_000]) {
      await expect(
        merchants.createRestaurant(cityId, { ...restaurant, defaultPrepMin }, change),
      ).rejects.toEqual(refusal('invalid_restaurant'));
    }
  });

  it('refuses a minimum order outside the city currencies, an empty name and a bad commission', async () => {
    const { cityId } = await city();
    await expect(
      merchants.createRestaurant(
        cityId,
        { ...restaurant, minimumOrder: { amount: 100n, currency: 'SYP' } },
        change,
      ),
    ).rejects.toEqual(refusal('not_in_base_currency'));
    await expect(
      merchants.createRestaurant(cityId, { ...restaurant, nameAr: '  ' }, change),
    ).rejects.toEqual(refusal('invalid_restaurant'));
    await expect(
      merchants.createRestaurant(cityId, { ...restaurant, commissionBp: 10_001 }, change),
    ).rejects.toEqual(refusal('invalid_commission'));
  });

  it("refuses coverage by zones that are not the city's", async () => {
    const { cityId } = await city();
    const other = await city();
    await expect(
      merchants.createRestaurant(
        cityId,
        { ...restaurant, coverage: { kind: 'zones', zoneIds: [other.zoneId] } },
        change,
      ),
    ).rejects.toEqual(refusal('invalid_coverage'));
    await expect(
      merchants.createRestaurant(
        cityId,
        { ...restaurant, coverage: { kind: 'radius', radiusMetres: 0 } },
        change,
      ),
    ).rejects.toBeInstanceOf(MerchantsRefusedError);
  });

  it('keeps the base currency from changing while a minimum order is in it', async () => {
    const { cityId } = await city();
    await merchants.createRestaurant(cityId, restaurant, change);
    await expect(fx.setBaseCurrency(cityId, 'USD', fxSystem)).rejects.toEqual(
      expect.objectContaining({ refusal: 'amounts_in_other_currency' }),
    );
    await expect(fx.setBaseCurrency(cityId, 'USD', fxSystem)).rejects.toBeInstanceOf(
      FxRefusedError,
    );
  });
});

describe('MerchantsService.covers (RA R13, owner decision 2026-11-06)', () => {
  it('covers a point inside the radius and inside an active zone', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    // About 550 m north of the pin.
    await expect(merchants.covers(id, { latitude: 36.592, longitude: 37.046 })).resolves.toBe(true);
    // About 1.1 km north: outside the 1 km radius, inside the zone.
    await expect(merchants.covers(id, { latitude: 36.597, longitude: 37.046 })).resolves.toBe(
      false,
    );
  });

  it('never covers a point outside every active zone, whatever the radius', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(
      cityId,
      { ...restaurant, coverage: { kind: 'radius', radiusMetres: 5000 } },
      change,
    );
    // About 2.2 km north, past the zone's edge.
    await expect(merchants.covers(id, { latitude: 36.607, longitude: 37.046 })).resolves.toBe(
      false,
    );
  });

  it('covers the points of its chosen zones only', async () => {
    const { cityId, zoneId } = await city();
    const north = { latitude: pin.latitude + 0.02, longitude: pin.longitude };
    await geo.createZone(cityId, { name: 'north', area: square(north), active: true }, change);
    const id = await merchants.createRestaurant(
      cityId,
      { ...restaurant, coverage: { kind: 'zones', zoneIds: [zoneId] } },
      change,
    );
    await expect(merchants.covers(id, { latitude: 36.596, longitude: 37.05 })).resolves.toBe(true);
    await expect(merchants.covers(id, north)).resolves.toBe(false);
  });
});

describe('MerchantsService.coveringRestaurants (CU §8.2)', () => {
  it('lists the active, visible restaurants that cover the point, by radius or zone', async () => {
    const { cityId, zoneId } = await city();
    const create = async (coverage: NewRestaurant['coverage'], status?: 'active') => {
      const id = await merchants.createRestaurant(cityId, { ...restaurant, coverage }, change);
      if (status) await merchants.setAccountStatus(id, status, change);
      return id;
    };
    const byRadius = await create({ kind: 'radius', radiusMetres: 1000 }, 'active');
    const byZone = await create({ kind: 'zones', zoneIds: [zoneId] }, 'active');
    const tooSmall = await create({ kind: 'radius', radiusMetres: 100 }, 'active');
    await create({ kind: 'radius', radiusMetres: 1000 });
    // About 500 m from the pin, inside the zone.
    const point = { latitude: pin.latitude + 0.0045, longitude: pin.longitude };
    const covering = await merchants.coveringRestaurants(cityId, point);
    expect(covering.sort()).toEqual([byRadius, byZone].sort());
    expect(covering).not.toContain(tooSmall);
    await expect(
      merchants.coveringRestaurants(cityId, { latitude: 36.607, longitude: 37.046 }),
    ).resolves.toEqual([]);
  });
});

describe('MerchantsService.setAccountStatus (AP §9.6.1)', () => {
  it('moves along the allowed changes and refuses the others', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await expect(merchants.setAccountStatus(id, 'suspended', change)).rejects.toEqual(
      refusal('status_change_not_allowed'),
    );
    await merchants.setAccountStatus(id, 'test', change);
    await merchants.setAccountStatus(id, 'active', change);
    await expect(merchants.setAccountStatus(id, 'suspended', change)).rejects.toEqual(
      refusal('reason_required'),
    );
    await merchants.setAccountStatus(id, 'suspended', { ...change, reason: 'price parity' });
    await expect(
      merchants.setAccountStatus(id, 'active', { ...change, reason: ' ' }),
    ).rejects.toEqual(refusal('reason_required'));
    const { rows } = await sql.query(
      'SELECT account_status, suspension_reason FROM merchants.restaurants WHERE id = $1',
      [id],
    );
    expect(rows).toEqual([{ account_status: 'suspended', suspension_reason: 'price parity' }]);
    await expect(merchants.setAccountStatus(id, 'terminated', change)).rejects.toEqual(
      refusal('reason_required'),
    );
    await merchants.setAccountStatus(id, 'terminated', { ...change, reason: 'contract ended' });
    await expect(
      merchants.setAccountStatus(id, 'active', { ...change, reason: 'back' }),
    ).rejects.toEqual(refusal('status_change_not_allowed'));
  });

  it('activates a draft directly, as the seed does', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await merchants.setAccountStatus(id, 'active', change);
    expect((await merchants.restaurant(id))?.accountStatus).toBe('active');
  });

  // CU §8.1 «جديد على FOX DROP» (slice 2.27b): the first activation only.
  it('keeps the first activation, through test mode and a reactivation', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await merchants.setAccountStatus(id, 'test', change);
    expect((await merchants.restaurant(id))?.activatedAt).toBeNull();
    await merchants.setAccountStatus(id, 'active', change);
    const first = (await merchants.restaurant(id))!.activatedAt;
    expect(first).toBeInstanceOf(Date);
    await merchants.setAccountStatus(id, 'suspended', { ...change, reason: 'price parity' });
    await merchants.setAccountStatus(id, 'active', { ...change, reason: 'back' });
    expect((await merchants.restaurant(id))!.activatedAt).toEqual(first);
  });
});

describe('MerchantsService hours and state (RA §7.1, §10)', () => {
  it('is open inside a period on the city clock, closed outside it and while a draft', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    // Friday 10:00–02:00 (2026-11-06 is a Friday).
    await merchants.setWeeklySchedule(id, [{ weekday: 5, opensAt: 600, closesAt: 120 }], change);
    const friday = (time: string) => new Date(`2026-11-06T${time}+03:00`);
    await expect(merchants.operatingState(id, friday('12:00:00'))).resolves.toEqual({
      state: 'draft',
    });
    await merchants.setAccountStatus(id, 'active', change);
    await expect(merchants.operatingState(id, friday('12:00:00'))).resolves.toEqual({
      state: 'open',
      busyExtraMin: null,
    });
    await expect(merchants.operatingState(id, friday('09:59:00'))).resolves.toEqual({
      state: 'closed',
    });
    await expect(
      merchants.operatingState(id, new Date('2026-11-07T01:30:00+03:00')),
    ).resolves.toMatchObject({ state: 'open' });
  });

  it('keeps every schedule version and reads the newest', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await merchants.setWeeklySchedule(id, [{ weekday: 1, opensAt: 600, closesAt: 900 }], change);
    await merchants.setWeeklySchedule(id, [{ weekday: 2, opensAt: 660, closesAt: 900 }], change);
    expect((await merchants.restaurant(id))?.schedule).toEqual([
      { weekday: 2, opensAt: 660, closesAt: 900 },
    ]);
    const { rows } = await sql.query(
      'SELECT count(*)::int AS count FROM merchants.weekly_schedules WHERE restaurant_id = $1',
      [id],
    );
    expect(rows).toEqual([{ count: 2 }]);
  });

  it('refuses overlapping or short periods', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await expect(
      merchants.setWeeklySchedule(
        id,
        [
          { weekday: 1, opensAt: 600, closesAt: 900 },
          { weekday: 1, opensAt: 800, closesAt: 1000 },
        ],
        change,
      ),
    ).rejects.toEqual(refusal('invalid_schedule'));
  });

  it('puts a holiday close and a pause in the state', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await merchants.setAccountStatus(id, 'active', change);
    await merchants.setWeeklySchedule(id, [{ weekday: 5, opensAt: 0, closesAt: 0 }], change);
    const noon = new Date('2026-11-06T12:00:00+03:00');
    await sql.query(
      "INSERT INTO merchants.pauses (restaurant_id, source, starts_at, ends_at) VALUES ($1, 'ops', '2026-11-06T11:00:00+03:00', '2026-11-06T13:00:00+03:00')",
      [id],
    );
    await expect(merchants.operatingState(id, noon)).resolves.toMatchObject({
      state: 'paused',
      source: 'ops',
    });
    await sql.query(
      "INSERT INTO merchants.holiday_closes (restaurant_id, starts_at, ends_at, set_by_type) VALUES ($1, '2026-11-06T00:00:00+03:00', '2026-11-08T00:00:00+03:00', 'admin')",
      [id],
    );
    await expect(merchants.operatingState(id, noon)).resolves.toEqual({
      state: 'holiday',
      until: new Date('2026-11-08T00:00:00+03:00'),
    });
  });
});

describe('MerchantsService.setCommission (AP §9.6.5, D16)', () => {
  // Readers ask with the server's clock, so a start «now» is on it too.
  it('is in force at once with the database clock ahead of the server’s', async () => {
    const { cityId } = await city();
    vi.useFakeTimers({ toFake: ['Date'], now: Date.now() - 5_000 });
    try {
      const id = await merchants.createRestaurant(cityId, restaurant, change);
      expect((await merchants.restaurant(id))?.commissionBp).toBe(1500);
      await merchants.setAccountStatus(id, 'active', change);
      await merchants.setCommission(id, { rateBp: 1300 }, { ...change, reason: 'renegotiated' });
      expect(await merchants.commissionSchedule(id, new Date())).toEqual({
        rateBp: 1300,
        next: null,
      });
    } finally {
      vi.useRealTimers();
    }
  });

  it('keeps the current commission until a later one takes effect', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await merchants.setAccountStatus(id, 'active', change);
    const from = new Date(Date.now() + 86_400_000);
    await merchants.setCommission(
      id,
      { rateBp: 1000, effectiveFrom: from },
      { ...change, reason: 'launch offer' },
    );
    expect((await merchants.restaurant(id))?.commissionBp).toBe(1500);
    expect((await merchants.restaurant(id, new Date(from.getTime() + 1)))?.commissionBp).toBe(1000);
    const { rows } = await sql.query(
      "SELECT changes FROM audit.events WHERE target_id = $1 AND action = 'restaurant.commission'",
      [id],
    );
    expect(rows[0].changes.rateBp).toEqual({ before: 1500, after: 1000 });
  });

  it('refuses a change without a reason or from a moment already past', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await merchants.setAccountStatus(id, 'active', change);
    await expect(merchants.setCommission(id, { rateBp: 1000 }, change)).rejects.toEqual(
      refusal('reason_required'),
    );
    await expect(
      merchants.setCommission(
        id,
        { rateBp: 1000, effectiveFrom: new Date(Date.now() - 60_000) },
        { ...change, reason: 'backdated' },
      ),
    ).rejects.toEqual(refusal('invalid_commission'));
  });

  // Slice 2.30c: a draft's commission is the wizard's step 4; a terminated
  // restaurant takes no new order.
  it('refuses a draft and a terminated restaurant', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    const reasoned = { ...change, reason: 'renegotiated' };
    await expect(merchants.setCommission(id, { rateBp: 1000 }, reasoned)).rejects.toEqual(
      refusal('not_a_draft'),
    );
    await merchants.setAccountStatus(id, 'active', change);
    await merchants.setAccountStatus(id, 'terminated', { ...change, reason: 'ended' });
    await expect(merchants.setCommission(id, { rateBp: 1000 }, reasoned)).rejects.toEqual(
      refusal('restaurant_terminated'),
    );
  });

  // RA §16 #33, §12.2 (slice 2.30c): the owners hear the rate and its start.
  it('records the change for the owners’ push, with its start', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await merchants.setAccountStatus(id, 'active', change);
    const from = new Date(Date.now() + 86_400_000);
    await merchants.setCommission(
      id,
      { rateBp: 1250, effectiveFrom: from },
      { ...change, reason: 'renegotiated' },
    );
    await merchants.setCommission(id, { rateBp: 1300 }, { ...change, reason: 'now' });
    const { rows } = await sql.query(
      "SELECT payload FROM merchants.state_outbox WHERE restaurant_id = $1 AND kind = 'commission_change' ORDER BY id",
      [id],
    );
    expect(rows.map((row) => row.payload.values.rateBp)).toEqual([1250, 1300]);
    expect(rows[0].payload.values.from).toBe(from.toISOString());
    expect(new Date(rows[1].payload.values.from).getTime()).toBeLessThanOrEqual(Date.now());
    const versions = await merchants.commissionVersions(id);
    expect(versions.map((version) => version.rateBp)).toEqual([1250, 1300, 1500]);
    expect(versions[0]).toMatchObject({ reason: 'renegotiated', changedByType: 'admin' });
  });
});

describe('MerchantsService account actions (AP §9.6.5, slice 2.30c)', () => {
  it('tells the restaurant of a suspension, a reactivation and a termination', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await merchants.setAccountStatus(id, 'active', change);
    await merchants.setAccountStatus(id, 'suspended', { ...change, reason: ' مخالفة ' });
    await merchants.setAccountStatus(id, 'active', { ...change, reason: 'fixed' });
    await merchants.setAccountStatus(id, 'terminated', { ...change, reason: 'ended' });
    const { rows } = await sql.query(
      'SELECT kind, payload FROM merchants.state_outbox WHERE restaurant_id = $1 ORDER BY id',
      [id],
    );
    expect(rows.map((row) => [row.kind, row.payload.values])).toEqual([
      ['suspended_by_operations', { reason: 'مخالفة' }],
      ['reactivated_by_operations', {}],
      ['terminated', {}],
    ]);
  });

  it('hides and shows a restaurant, once per change', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await merchants.setAccountStatus(id, 'active', change);
    expect(await merchants.coveringRestaurants(cityId, pin)).toEqual([id]);
    await merchants.setVisibility(id, false, change);
    await merchants.setVisibility(id, false, change);
    expect(await merchants.coveringRestaurants(cityId, pin)).toEqual([]);
    expect((await merchants.accountSettings(id))?.visible).toBe(false);
    await merchants.setVisibility(id, true, change);
    expect(await merchants.coveringRestaurants(cityId, pin)).toEqual([id]);
    const { rows } = await sql.query(
      "SELECT changes FROM audit.events WHERE target_id = $1 AND action = 'restaurant.visibility' ORDER BY occurred_at",
      [id],
    );
    expect(rows.map((row) => row.changes.visible.after)).toEqual([false, true]);
  });

  it('orders the customers’ list by the sort weight, the higher first', async () => {
    const { cityId } = await city();
    const first = await merchants.createRestaurant(cityId, restaurant, change);
    const second = await merchants.createRestaurant(cityId, restaurant, change);
    for (const id of [first, second]) await merchants.setAccountStatus(id, 'active', change);
    await merchants.setSortWeight(second, 10, change);
    expect(await merchants.coveringRestaurants(cityId, pin)).toEqual([second, first]);
    await expect(merchants.setSortWeight(first, 1001, change)).rejects.toEqual(
      refusal('invalid_sort_weight'),
    );
    await expect(merchants.setSortWeight(first, 1.5, change)).rejects.toEqual(
      refusal('invalid_sort_weight'),
    );
    await merchants.setAccountStatus(first, 'terminated', { ...change, reason: 'ended' });
    await expect(merchants.setSortWeight(first, 5, change)).rejects.toEqual(
      refusal('restaurant_terminated'),
    );
    await expect(merchants.setVisibility(first, false, change)).rejects.toEqual(
      refusal('restaurant_terminated'),
    );
  });
});

describe('MerchantsService menu (AP §9.6.6, RA §9)', () => {
  it('builds categories, items and option groups and reads them in order', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    const mains = await merchants.addCategory(id, { name: 'وجبات' }, change);
    const drinks = await merchants.addCategory(id, { name: 'مشروبات' }, change);
    const size = await merchants.addOptionGroup(
      id,
      {
        name: 'الحجم',
        minChoices: 1,
        maxChoices: 1,
        options: [
          { name: 'وسط', priceDelta: { amount: 0n, currency: 'TRY' } },
          { name: 'كبير', priceDelta: { amount: 2_000n, currency: 'TRY' } },
        ],
      },
      change,
    );
    await merchants.addItem(
      id,
      {
        categoryId: mains,
        name: 'شاورما',
        price: { amount: 12_000n, currency: 'TRY' },
        optionGroupIds: [size],
      },
      change,
    );
    await merchants.addItem(
      id,
      {
        categoryId: drinks,
        code: 'AYRAN',
        name: 'عيران',
        price: { amount: 2_500n, currency: 'TRY' },
      },
      change,
    );
    const menu = await merchants.menu(id);
    expect(menu.categories.map((category) => category.name)).toEqual(['وجبات', 'مشروبات']);
    expect(menu.categories[0]!.items).toMatchObject([
      {
        code: 'I0001',
        name: 'شاورما',
        price: { amount: 12_000n, currency: 'TRY' },
        available: true,
        optionGroups: [
          {
            name: 'الحجم',
            minChoices: 1,
            options: [
              { name: 'وسط', priceDelta: { amount: 0n, currency: 'TRY' } },
              { name: 'كبير', priceDelta: { amount: 2_000n, currency: 'TRY' } },
            ],
          },
        ],
      },
    ]);
    expect(menu.categories[1]!.items).toMatchObject([
      { code: 'AYRAN', price: { amount: 2_500n, currency: 'TRY' } },
    ]);
  });

  it('makes an item unavailable when its category or every option of a required group is', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    const category = await merchants.addCategory(id, { name: 'وجبات' }, change);
    const group = await merchants.addOptionGroup(
      id,
      {
        name: 'الخبز',
        minChoices: 1,
        maxChoices: 1,
        options: [{ name: 'صاج', priceDelta: { amount: 0n, currency: 'TRY' } }],
      },
      change,
    );
    await merchants.addItem(
      id,
      {
        categoryId: category,
        name: 'شاورما',
        price: { amount: 12_000n, currency: 'TRY' },
        optionGroupIds: [group],
      },
      change,
    );
    await sql.query('UPDATE merchants.options SET available = false WHERE group_id = $1', [group]);
    expect((await merchants.menu(id)).categories[0]!.items[0]!.available).toBe(false);
  });

  it('makes an item unavailable when a required group has fewer options left than its minimum', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    const category = await merchants.addCategory(id, { name: 'وجبات' }, change);
    const threeOptions = (name: string, minChoices: number) =>
      merchants.addOptionGroup(
        id,
        {
          name,
          minChoices,
          maxChoices: 3,
          options: ['أ', 'ب', 'ج'].map((option) => ({
            name: option,
            priceDelta: { amount: 0n, currency: 'TRY' },
          })),
        },
        change,
      );
    const two = await threeOptions('اختر صنفين', 2);
    const extras = await threeOptions('إضافات', 0);
    for (const [name, optionGroupIds] of [
      ['مشكل', [two]],
      ['مشكل كبير', [extras, two]],
      ['شاورما', [extras]],
    ] as const) {
      await merchants.addItem(
        id,
        {
          categoryId: category,
          name,
          price: { amount: 12_000n, currency: 'TRY' },
          optionGroupIds: [...optionGroupIds],
        },
        change,
      );
    }
    // Leaves the group its first options only.
    const leave = (group: string, count: number) =>
      sql.query(
        `UPDATE merchants.options SET available = id IN (
           SELECT id FROM merchants.options WHERE group_id = $1 ORDER BY position LIMIT $2
         ) WHERE group_id = $1`,
        [group, count],
      );
    const available = async () =>
      (await merchants.menu(id)).categories[0]!.items.map((item) => item.available);

    await leave(extras, 0);
    await leave(two, 2);
    expect(await available()).toEqual([true, true, true]);
    await leave(two, 1);
    expect(await available()).toEqual([false, false, true]);
  });

  it('reads each amount with its own currency, and generates codes past the ones entered', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    const category = await merchants.addCategory(id, { name: 'وجبات' }, change);
    await merchants.addItem(
      id,
      { categoryId: category, code: 'I0001', name: 'a', price: { amount: 500n, currency: 'USD' } },
      change,
    );
    await merchants.addItem(
      id,
      { categoryId: category, name: 'b', price: { amount: 100n, currency: 'TRY' } },
      change,
    );
    const items = (await merchants.menu(id)).categories[0]!.items;
    expect(items.map((item) => [item.code, item.price])).toEqual([
      ['I0001', { amount: 500n, currency: 'USD' }],
      ['I0002', { amount: 100n, currency: 'TRY' }],
    ]);
  });

  it('refuses a category window outside the day', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    await expect(
      merchants.addCategory(id, { name: 'فطور', window: { startsAt: 0, endsAt: 1500 } }, change),
    ).rejects.toEqual(refusal('invalid_menu'));
  });

  it('refuses a price of 0, a negative delta, a repeated code and another currency', async () => {
    const { cityId } = await city();
    const id = await merchants.createRestaurant(cityId, restaurant, change);
    const category = await merchants.addCategory(id, { name: 'وجبات' }, change);
    const item = (code: string, amount: bigint, currency = 'TRY') =>
      merchants.addItem(
        id,
        { categoryId: category, code, name: 'x', price: { amount, currency } },
        change,
      );
    await expect(item('A', 0n)).rejects.toEqual(refusal('invalid_menu'));
    await item('A', 100n);
    await expect(item('A', 100n)).rejects.toEqual(refusal('item_code_taken'));
    await expect(item('B', 100n, 'SYP')).rejects.toEqual(refusal('not_in_base_currency'));
    await expect(
      merchants.addOptionGroup(
        id,
        {
          name: 'إضافات',
          minChoices: 0,
          maxChoices: 2,
          options: [{ name: 'جبن', priceDelta: { amount: -1n, currency: 'TRY' } }],
        },
        change,
      ),
    ).rejects.toEqual(refusal('invalid_menu'));
  });
});
