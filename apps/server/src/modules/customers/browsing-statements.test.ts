import 'reflect-metadata';
import { randomBytes, randomUUID } from 'node:crypto';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { Valkey } from 'iovalkey';
import pg from 'pg';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { ApiModule } from '../../api.module.js';
import type { Database } from '../../database/database.js';
import { DATABASE } from '../../database/database.module.js';
import { startTestDatabase, type TestDatabase } from '../../database/test-database.js';
import { createApiApp } from '../../http/create-api-app.js';
import { startTestValkey, type TestValkey } from '../../valkey/test-valkey.js';
import { CategoriesService } from '../content/index.js';
import { FxService } from '../fx/index.js';
import { type DeliveryFeeRule, GeoService, type Point } from '../geo/index.js';
import { MerchantsService } from '../merchants/index.js';

// The home, a category page and the search read all their restaurants at once
// (CU §8.1–8.3): the SQL statements of a request do not grow with the
// restaurants, and each restaurant still gets its own state, fee, estimate
// and menu. On a fresh database; no OSRM runs, so distances are the straight
// line × 1.3.
let database: TestDatabase;
let cache: TestValkey;
let settingsCache: Valkey;
let app: NestFastifyApplication;
let sql: pg.Pool;
let merchants: MerchantsService;
let geo: GeoService;
let azaz: string;
let zone: string;
let category: string;

const system = { type: 'system', id: null, role: null } as const;
const change = { actor: system, context: { ipAddress: null, device: null }, reason: 'test' };
const tryAmount = (amount: bigint) => ({ amount, currency: 'TRY' });
const centre = { latitude: 36.587, longitude: 37.046 };
const allWeek = [0, 1, 2, 3, 4, 5, 6].map((weekday) => ({ weekday, opensAt: 0, closesAt: 0 }));
const at = `latitude=${centre.latitude}&longitude=${centre.longitude}`;

function square({ latitude, longitude }: Point, half = 0.02): Point[] {
  return [
    { latitude: latitude - half, longitude: longitude - half },
    { latitude: latitude - half, longitude: longitude + half },
    { latitude: latitude + half, longitude: longitude + half },
    { latitude: latitude + half, longitude: longitude - half },
  ];
}

const rule = { currency: 'TRY', minimumFee: null, freeDeliveryFrom: null } as const;
const bands = (near: bigint): DeliveryFeeRule => ({
  ...rule,
  kind: 'distance_bands',
  bands: [
    { upToMetres: 500, fee: near },
    { upToMetres: null, fee: near + 1000n },
  ],
});

// One restaurant of every kind the reads tell apart, each with what its card
// must show.
interface Kind {
  name: string;
  state: string;
  fee: string | null;
  message?: string;
  busyMode?: boolean;
  // Hundreds of metres north of the point.
  steps?: number;
  zones?: boolean;
  open?: boolean;
  feeRule?: DeliveryFeeRule;
  maxActiveOrders?: number;
  // Orders waiting on it (RA §7.4).
  orders?: number;
  sql?: string;
}
const kinds: Kind[] = [
  { name: 'مفتوح', state: 'open', fee: '3000' },
  { name: 'بعيد', state: 'open', fee: '4000', steps: 9 },
  { name: 'بمناطق', state: 'open', fee: '1000', zones: true, feeRule: bands(1000n) },
  { name: 'دون الحد', state: 'open', fee: '3000', maxActiveOrders: 2, orders: 1 },
  {
    name: 'عند الحد',
    state: 'busy',
    fee: '700',
    feeRule: { ...rule, kind: 'flat', flatFee: 700n },
    maxActiveOrders: 2,
    orders: 2,
  },
  {
    name: 'رسم بعملة أخرى',
    state: 'open',
    fee: null,
    feeRule: { ...rule, currency: 'USD', kind: 'flat', flatFee: 100n },
  },
  { name: 'مغلق', state: 'closed', fee: '3000', open: false },
  {
    name: 'متوقف',
    state: 'paused',
    fee: '3000',
    message: 'صيانة',
    sql: "INSERT INTO merchants.pauses (restaurant_id, source, starts_at, message, reason) VALUES ($1, 'ops', now() - interval '1 minute', 'صيانة', 'test')",
  },
  {
    name: 'في عطلة',
    state: 'holiday',
    fee: '3000',
    message: 'عطلة العيد',
    sql: "INSERT INTO merchants.holiday_closes (restaurant_id, starts_at, ends_at, message, set_by_type) VALUES ($1, now() - interval '1 minute', now() + interval '2 days', 'عطلة العيد', 'admin')",
  },
  {
    name: 'مزدحم',
    state: 'open',
    fee: '3000',
    busyMode: true,
    sql: "UPDATE merchants.restaurants SET busy_extra_min = 15, busy_until = now() + interval '1 hour' WHERE id = $1",
  },
];

async function addOneOfEachKind(round: number): Promise<void> {
  for (const kind of kinds) {
    const id = await merchants.createRestaurant(
      azaz,
      {
        nameAr: `${kind.name} ${round}`,
        categoryIds: [category],
        location: { ...centre, latitude: centre.latitude + (kind.steps ?? 0) * 0.0009 },
        coverage: kind.zones
          ? { kind: 'zones', zoneIds: [zone] }
          : { kind: 'radius', radiusMetres: 3000 },
        minimumOrder: tryAmount(10_000n),
        commissionBp: 1500,
        defaultPrepMin: 20,
      },
      change,
    );
    await merchants.setAccountStatus(id, 'active', change);
    if (kind.open !== false) await merchants.setWeeklySchedule(id, allWeek, change);
    if (kind.feeRule) await geo.setRestaurantFeeRule(azaz, id, kind.feeRule, change);
    if (kind.maxActiveOrders) {
      await sql.query('UPDATE merchants.restaurants SET max_active_orders = $2 WHERE id = $1', [
        id,
        kind.maxActiveOrders,
      ]);
    }
    for (let order = 0; order < (kind.orders ?? 0); order += 1) await insertOrder(id);
    if (kind.sql) await sql.query(kind.sql, [id]);
    const size = await merchants.addOptionGroup(
      id,
      {
        name: `الحجم ${kind.name} ${round}`,
        minChoices: 1,
        maxChoices: 1,
        options: [
          { name: 'وسط', priceDelta: tryAmount(500n) },
          { name: 'كبير', priceDelta: tryAmount(2_000n) },
        ],
      },
      change,
    );
    const meals = await merchants.addCategory(id, { name: 'وجبات' }, change);
    for (const [name, optionGroupIds] of [
      ['شاورما', [size]],
      ['شاورما بلا خيارات', []],
      ['عيران', []],
    ] as const) {
      await merchants.addItem(
        id,
        {
          categoryId: meals,
          name: `${name} ${kind.name} ${round}`,
          price: tryAmount(12_000n),
          optionGroupIds: [...optionGroupIds],
        },
        change,
      );
    }
  }
}

function insertOrder(restaurantId: string): Promise<unknown> {
  return sql.query(
    `INSERT INTO ordering.orders (id, placed_at, city_id, number, customer_account_id, restaurant_id, status, version, currency, items_value, delivery_fee, discount, rounding, total, delivery_free, fee_rule_id, commission_bp, rate_snapshot, estimate_from_min, estimate_to_min, location, zone_id, neighbourhood, street, landmark)
     VALUES ($1, now(), $2, 10001, $3, $4, 'placed', 1, 'TRY', 20000, 4000, 0, 0, 24000, false, $5, 1500, '{}', 30, 40, ST_SetSRID(ST_MakePoint(37.05, 36.59), 4326), $6, 'أعزاز', 'شارع', 'جامع')`,
    [randomUUID(), azaz, randomUUID(), restaurantId, randomUUID(), zone],
  );
}

beforeAll(async () => {
  [database, cache] = await Promise.all([startTestDatabase(), startTestValkey()]);
  process.env.DATABASE_URL = database.appUrl;
  process.env.VALKEY_URL = cache.url;
  process.env.IDENTITY_ENCRYPTION_KEY = randomBytes(32).toString('base64');
  process.env.FOX_DROP_ENVIRONMENT = 'development';
  sql = new pg.Pool({ connectionString: database.appUrl });
  settingsCache = new Valkey(cache.url);
  app = await createApiApp(ApiModule);
  await app.init();
  await app.getHttpAdapter().getInstance().ready();
  merchants = app.get(MerchantsService);
  geo = app.get(GeoService);
  azaz = (await sql.query("SELECT id FROM geo.cities WHERE code = 'AZ'")).rows[0].id;
  const fx = app.get(FxService);
  await fx.setCityCurrency(azaz, { currency: 'TRY', displayOrder: 1, enabled: true }, change);
  await fx.setCityCurrency(azaz, { currency: 'USD', displayOrder: 2, enabled: true }, change);
  await fx.setBaseCurrency(azaz, 'TRY', change);
  await geo.createZone(azaz, { name: 'المركز', area: square(centre), active: true }, change);
  zone = (await geo.zoneAt(azaz, centre))!.id;
  await geo.setDeliveryFeeRule(azaz, bands(3000n), change);
  category = (await app.get(CategoriesService).create('مشاوي', 'system')).id;
  await addOneOfEachKind(1);
}, 120_000);

afterAll(async () => {
  settingsCache?.disconnect();
  await sql?.end();
  await app?.close();
  await cache?.stop();
  await database?.stop();
});

async function get(path: string) {
  const response = await app.inject({ method: 'GET', url: `/v1/customer/${path}` });
  expect(response.statusCode).toBe(200);
  return response.json();
}

// The statements a request sends, with no setting cached: a settings read of
// each restaurant would show too. Counted on the pool's own connections, so a
// read inside a transaction counts as well.
async function statementsOf(path: string): Promise<number> {
  await settingsCache.flushall();
  const { pool } = app.get<Database>(DATABASE);
  const used = new Set<unknown>();
  const acquired = (client: pg.PoolClient) => used.add(client);
  pool.on('acquire', acquired);
  const query = vi.spyOn(pg.Client.prototype, 'query');
  try {
    await get(path);
    return query.mock.contexts.filter((client) => used.has(client)).length;
  } finally {
    query.mockRestore();
    pool.off('acquire', acquired);
  }
}

describe('browsing many restaurants', () => {
  const list = `restaurants?${at}`;
  const search = `search?${at}&q=${encodeURIComponent('شاورما')}`;

  it('sends the same statements however many restaurants there are', async () => {
    const first = (await get(list)).restaurants[0].id;
    const paths = {
      home: `${list}&home=true`,
      category: `${list}&categoryId=${category}`,
      similar: `${list}&similarTo=${first}`,
      search,
    };
    const statements = async () => {
      const counts: Record<string, number> = {};
      for (const [name, path] of Object.entries(paths)) counts[name] = await statementsOf(path);
      return counts;
    };
    const before = await statements();
    for (const [name, count] of Object.entries(before)) expect(count, name).toBeGreaterThan(0);
    await addOneOfEachKind(2);
    await addOneOfEachKind(3);
    expect((await get(paths.home)).restaurants).toHaveLength(3 * kinds.length);
    expect(await statements()).toEqual(before);
  }, 60_000);

  it('gives each restaurant its own state and fee', async () => {
    const { restaurants } = await get(list);
    for (const kind of kinds) {
      const cards = restaurants.filter((card: { nameAr: string }) =>
        card.nameAr.startsWith(`${kind.name} `),
      );
      expect(cards.length).toBeGreaterThan(0);
      for (const card of cards) {
        expect(card, card.nameAr).toMatchObject({
          state: {
            state: kind.state,
            message: kind.message ?? null,
            busyMode: kind.busyMode ?? false,
          },
          deliveryFee:
            kind.fee === null ? null : { fee: { amount: kind.fee, currency: 'TRY' }, free: false },
        });
      }
    }
  });

  it("shows the card and the items the restaurant's own page shows", async () => {
    const { restaurants } = await get(list);
    const { items } = await get(search);
    expect(items).toHaveLength(Math.min(50, 2 * restaurants.length));
    for (const card of restaurants) {
      const page = await get(`restaurants/${card.id}?${at}`);
      expect(page).toMatchObject(card);
      const found = items.filter((item: { restaurantId: string }) => item.restaurantId === card.id);
      const shown = page.menu.flatMap((each: { items: unknown[] }) => each.items);
      expect(shown).toHaveLength(3);
      for (const item of found) {
        const { restaurantId, restaurantName, restaurantState, ...rest } = item;
        expect(restaurantId).toBe(card.id);
        expect(restaurantName).toBe(card.nameAr);
        expect(restaurantState).toEqual(card.state);
        expect(rest.name).toContain(card.nameAr);
        expect(shown).toContainEqual(rest);
      }
    }
  });
});
