import 'reflect-metadata';
import { randomBytes, randomUUID } from 'node:crypto';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { Valkey } from 'iovalkey';
import pg from 'pg';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { ApiModule } from '../../api.module.js';
import type { Database } from '../../database/database.js';
import { DATABASE } from '../../database/database.module.js';
import { stateReads, statementsOf } from '../../database/statements.fixture.js';
import { startTestDatabase, type TestDatabase } from '../../database/test-database.js';
import { createApiApp } from '../../http/create-api-app.js';
import { startTestValkey, type TestValkey } from '../../valkey/test-valkey.js';
import { FxService } from '../fx/index.js';
import { GeoService } from '../geo/index.js';
import {
  ADMIN_SESSION_COOKIE,
  AdminSessionsService,
  CODE_SENDER,
  type DevelopmentCodeSender,
} from '../identity/index.js';
import { type AccountStatus, MerchantsService } from '../merchants/index.js';

// The panel's restaurant list, live map and dashboard strip (AP §9.6.2,
// §9.4, §9.1.1) and the customer's «أكوادي» (CU §12.4) read their
// restaurants at once: the SQL statements do not grow with the restaurants,
// and each restaurant still gets its own state. On a fresh database.
let database: TestDatabase;
let cache: TestValkey;
let settingsCache: Valkey;
let app: NestFastifyApplication;
let sql: pg.Pool;
let merchants: MerchantsService;
let azaz: string;
let zone: string;
let cookies: Record<string, string>;
let customer: Record<string, string>;

const system = { type: 'system', id: null, role: null } as const;
const change = { actor: system, context: { ipAddress: null, device: null }, reason: 'test' };
const centre = { latitude: 36.587, longitude: 37.046 };
const allWeek = [0, 1, 2, 3, 4, 5, 6].map((weekday) => ({ weekday, opensAt: 0, closesAt: 0 }));

// One restaurant of every kind the reads tell apart, with what each shows:
// the list's state, the map's (null: not on it) and whether «أكوادي» names it.
interface Kind {
  name: string;
  listed: string | null;
  mapped: string | null;
  named: boolean;
  status?: AccountStatus;
  open?: boolean;
  // Orders waiting on it, at its maximum (RA §7.4).
  orders?: number;
  sql?: string;
}
const kinds: Kind[] = [
  { name: 'مفتوح', listed: 'open', mapped: 'open', named: true },
  { name: 'عند الحد', listed: 'busy', mapped: 'busy', named: true, orders: 2 },
  { name: 'مغلق', listed: 'closed', mapped: 'closed', named: true, open: false },
  {
    name: 'متوقف',
    listed: 'paused',
    mapped: 'paused',
    named: true,
    sql: "INSERT INTO merchants.pauses (restaurant_id, source, starts_at, reason) VALUES ($1, 'ops', now() - interval '1 minute', 'test')",
  },
  {
    name: 'في عطلة',
    listed: 'closed',
    mapped: 'holiday',
    named: true,
    sql: "INSERT INTO merchants.holiday_closes (restaurant_id, starts_at, ends_at, set_by_type) VALUES ($1, now() - interval '1 minute', now() + interval '2 days', 'admin')",
  },
  { name: 'تجريبي', listed: 'open', mapped: 'open', named: false, status: 'test' },
  { name: 'معلّق', listed: null, mapped: 'suspended', named: false, status: 'suspended' },
  { name: 'منتهٍ', listed: null, mapped: null, named: false, status: 'terminated' },
  { name: 'مسودة', listed: null, mapped: null, named: false, status: 'draft' },
];

let rounds = 0;
async function addOneOfEachKind(): Promise<void> {
  rounds += 1;
  for (const kind of kinds) {
    const id = await merchants.createRestaurant(
      azaz,
      {
        nameAr: `${kind.name} ${rounds}`,
        location: centre,
        coverage: { kind: 'zones', zoneIds: [zone] },
        minimumOrder: { amount: 10_000n, currency: 'TRY' },
        commissionBp: 1500,
        defaultPrepMin: 20,
      },
      change,
    );
    const status = kind.status ?? 'active';
    if (status === 'suspended' || status === 'terminated') {
      await merchants.setAccountStatus(id, 'active', change);
    }
    if (status !== 'draft') await merchants.setAccountStatus(id, status, change);
    if (kind.open !== false && (status === 'active' || status === 'test')) {
      await merchants.setWeeklySchedule(id, allWeek, change);
    }
    if (kind.orders) {
      await sql.query('UPDATE merchants.restaurants SET max_active_orders = $2 WHERE id = $1', [
        id,
        kind.orders,
      ]);
      for (let order = 0; order < kind.orders; order += 1) await insertOrder(id);
    }
    if (kind.sql) await sql.query(kind.sql, [id]);
  }
  // The code works in every restaurant there is.
  await sql.query(
    'UPDATE marketing.promo_codes SET restaurant_ids = (SELECT array_agg(id) FROM merchants.restaurants)',
  );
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
  azaz = (await sql.query("SELECT id FROM geo.cities WHERE code = 'AZ'")).rows[0].id;
  const fx = app.get(FxService);
  await fx.setCityCurrency(azaz, { currency: 'TRY', displayOrder: 1, enabled: true }, change);
  await fx.setBaseCurrency(azaz, 'TRY', change);
  const area = [
    { latitude: 36.567, longitude: 37.026 },
    { latitude: 36.567, longitude: 37.066 },
    { latitude: 36.607, longitude: 37.066 },
    { latitude: 36.607, longitude: 37.026 },
  ];
  zone = await app.get(GeoService).createZone(azaz, { name: 'المركز', area, active: true }, change);
  await sql.query(
    `INSERT INTO marketing.promo_codes (city_id, code, kind, percent_bp, max_discount, currency,
       valid_from, valid_to, audience, restaurant_ids, zone_ids, funding, merchant_share_bp,
       visibility, created_by, updated_by)
     VALUES ($1, 'EVERY', 'percentage', 1000, 3000, 'TRY', now() - interval '1 day',
       now() + interval '30 days', 'everyone', '{}', '{}', 'platform', 0, 'visible', $2, $2)`,
    [azaz, randomUUID()],
  );
  [cookies, customer] = [await signInAdmin(), await signInCustomer()];
  await addOneOfEachKind();
}, 120_000);

afterAll(async () => {
  settingsCache?.disconnect();
  await sql?.end();
  await app?.close();
  await cache?.stop();
  await database?.stop();
});

// A session of operations: it reads the list, the map and the dashboard.
async function signInAdmin(): Promise<Record<string, string>> {
  const { rows } = await sql.query(
    `INSERT INTO identity.admin_accounts (name, email, status, password_hash, totp_secret_encrypted)
     VALUES ('Admin', 'statements@example.test', 'active', 'not used', 'not used') RETURNING id`,
  );
  await sql.query(
    "INSERT INTO identity.admin_account_roles (account_id, role_code) VALUES ($1, 'OPS')",
    [rows[0].id],
  );
  const { token } = await app
    .get(AdminSessionsService)
    .start(
      app.get<Database>(DATABASE).db,
      rows[0].id,
      { ipAddress: '203.0.113.9', device: 'test' },
      new Date(),
    );
  return { [ADMIN_SESSION_COOKIE]: token };
}

async function signInCustomer(): Promise<Record<string, string>> {
  const sender = { phone: '+963911000001', deviceId: randomUUID() };
  await app.inject({ method: 'POST', url: '/v1/customer/auth/code', payload: sender });
  const code = app.get<DevelopmentCodeSender>(CODE_SENDER).lastCode(sender.phone);
  const answer = await app.inject({
    method: 'POST',
    url: '/v1/customer/auth/sign-in',
    payload: { ...sender, code },
  });
  return { authorization: `Bearer ${answer.json().accessToken}` };
}

async function answered(request: Parameters<NestFastifyApplication['inject']>[0]) {
  const response = await app.inject(request);
  expect(response.statusCode, response.body).toBe(200);
  return response.json();
}

const reads = {
  list: () =>
    answered({
      method: 'POST',
      url: '/v1/admin/restaurant-list',
      cookies,
      payload: { cityId: azaz, status: null, categoryId: null, zoneId: null, q: null },
    }),
  map: () => answered({ method: 'GET', url: `/v1/admin/live-map?cityId=${azaz}`, cookies }),
  dashboard: () => answered({ method: 'GET', url: `/v1/admin/dashboard?cityId=${azaz}`, cookies }),
  codes: () =>
    answered({
      method: 'GET',
      url: `/v1/customer/promo-codes?latitude=${centre.latitude}&longitude=${centre.longitude}`,
      headers: customer,
    }),
};

// With no setting cached: a settings read of each restaurant would show too.
async function statements(read: () => Promise<unknown>): Promise<string[]> {
  await settingsCache.flushall();
  return statementsOf(app.get<Database>(DATABASE).pool, read);
}

describe('reading many restaurants', () => {
  it('sends the same statements however many restaurants there are', async () => {
    const counts = async () => ({
      map: (await statements(reads.map)).length,
      dashboard: (await statements(reads.dashboard)).length,
      codes: (await statements(reads.codes)).length,
      // The list still reads each restaurant's zone, commission and balance
      // on its own (docs/backlog.md): its states alone are counted.
      listStates: stateReads(await statements(reads.list)),
    });
    const before = await counts();
    for (const [name, count] of Object.entries(before)) expect(count, name).toBeGreaterThan(0);
    await addOneOfEachKind();
    await addOneOfEachKind();
    expect((await reads.list()).restaurants).toHaveLength(3 * kinds.length);
    expect(await counts()).toEqual(before);
  }, 60_000);

  it('gives each restaurant its own state', async () => {
    const { restaurants } = await reads.list();
    const map = await reads.map();
    const [code] = (await reads.codes()).codes;
    const strip: Record<string, number> = {};
    for (const kind of kinds) {
      for (let round = 1; round <= rounds; round += 1) {
        const nameAr = `${kind.name} ${round}`;
        const row = restaurants.find((each: { nameAr: string }) => each.nameAr === nameAr);
        expect(row, nameAr).toMatchObject({ state: kind.listed });
        const mapped = map.restaurants.find((each: { id: string }) => each.id === row.id);
        expect(mapped?.state ?? null, nameAr).toBe(kind.mapped);
        const named = code.restaurants.some((each: { id: string }) => each.id === row.id);
        expect(named, nameAr).toBe(kind.named);
        if (kind.mapped !== null) strip[kind.mapped] = (strip[kind.mapped] ?? 0) + 1;
      }
    }
    expect((await reads.dashboard()).status.restaurants).toEqual(strip);
  });

  it('keeps the map and the dashboard when the states cannot be read', async () => {
    const failing = vi
      .spyOn(merchants, 'storefrontStates')
      .mockRejectedValue(new Error('no states'));
    try {
      const map = await reads.map();
      expect(map.restaurants).toEqual([]);
      expect(map.orders).toHaveLength(2 * rounds);
      const { status } = await reads.dashboard();
      expect(Object.values(status.restaurants).every((count) => count === 0)).toBe(true);
    } finally {
      failing.mockRestore();
    }
  });
});
