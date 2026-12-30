import 'reflect-metadata';
import { createHash, randomBytes, randomInt, randomUUID } from 'node:crypto';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import pg from 'pg';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { ApiModule } from '../../api.module.js';
import { startTestDatabase, type TestDatabase } from '../../database/test-database.js';
import { createApiApp } from '../../http/create-api-app.js';
import { startTestValkey, type TestValkey } from '../../valkey/test-valkey.js';
import { CaptainsService } from '../captains/index.js';
import { FxService } from '../fx/index.js';
import { GeoService, type Point } from '../geo/index.js';
import {
  CODE_SENDER,
  type DevelopmentCodeSender,
  MerchantAccountsService,
} from '../identity/index.js';
import { MerchantsService, RestaurantStatusService } from '../merchants/index.js';
import { SettingsService } from '../settings/index.js';
import { completeDetails } from './customer-details.fixture.js';

// Placing the order (CU §10.7; AP §8.1, §8.4, §8.6, §4.8; RA §7.4; D23),
// served by the API app on a fresh database. TRY is the base with a 5 TRY
// rounding unit; USD is accepted at 40 TRY. The delivery fee is a flat 40 TRY.
let database: TestDatabase;
let cache: TestValkey;
let app: NestFastifyApplication;
let sql: pg.Pool;
let azaz: string;
let fx: FxService;
let merchants: MerchantsService;

const system = { type: 'system', id: null, role: null } as const;
const change = { actor: system, context: { ipAddress: null, device: null }, reason: 'test' };
const fin = {
  actor: { type: 'admin', id: randomUUID(), role: 'FIN' },
  context: change.context,
} as const;
const tryAmount = (amount: bigint) => ({ amount, currency: 'TRY' });
const bySystem = { editor: 'system', context: change.context, reason: 'test' } as const;

function square({ latitude, longitude }: Point, half = 0.02): Point[] {
  return [
    { latitude: latitude - half, longitude: longitude - half },
    { latitude: latitude - half, longitude: longitude + half },
    { latitude: latitude + half, longitude: longitude + half },
    { latitude: latitude + half, longitude: longitude - half },
  ];
}

const centre = { latitude: 36.587, longitude: 37.046 };
const allWeek = [0, 1, 2, 3, 4, 5, 6].map((weekday) => ({ weekday, opensAt: 0, closesAt: 0 }));

let shawarma: string;
let meals: string;

async function restaurantWith(name: string): Promise<{ id: string; item: string }> {
  const id = await merchants.createRestaurant(
    azaz,
    {
      nameAr: name,
      location: centre,
      coverage: { kind: 'radius', radiusMetres: 1000 },
      minimumOrder: tryAmount(10_000n),
      commissionBp: 1500,
      defaultPrepMin: 20,
    },
    change,
  );
  await merchants.setAccountStatus(id, 'active', change);
  await merchants.setWeeklySchedule(id, allWeek, change);
  const category = await merchants.addCategory(id, { name: 'وجبات' }, change);
  const item = await merchants.addItem(
    id,
    { categoryId: category, name: 'شاورما', price: tryAmount(12_000n) },
    change,
  );
  return { id, item };
}

let restaurant: string;

beforeAll(async () => {
  [database, cache] = await Promise.all([startTestDatabase(), startTestValkey()]);
  process.env.DATABASE_URL = database.appUrl;
  process.env.VALKEY_URL = cache.url;
  process.env.IDENTITY_ENCRYPTION_KEY = randomBytes(32).toString('base64');
  process.env.FOX_DROP_ENVIRONMENT = 'development';
  sql = new pg.Pool({ connectionString: database.appUrl });
  app = await createApiApp(ApiModule);
  await app.init();
  await app.getHttpAdapter().getInstance().ready();
  const settings = app.get(SettingsService);
  azaz = (await sql.query("SELECT id FROM geo.cities WHERE code = 'AZ'")).rows[0].id;
  fx = app.get(FxService);
  await fx.setCityCurrency(azaz, { currency: 'TRY', displayOrder: 1, enabled: true }, change);
  await fx.setBaseCurrency(azaz, 'TRY', change);
  // AP §9.12.5: a pay table in force, which placing needs (captain_pay_unset).
  const payRate = {
    basePay: 2500n,
    includedMetres: 3000,
    perExtraKm: 500n,
    waitingPerMinute: 0n,
    minimumPay: 2500n,
  };
  await app.get(CaptainsService).setPayTable(
    azaz,
    {
      currency: 'TRY',
      rates: { walking: payRate, bicycle: payRate, motorbike: payRate, car: payRate },
    },
    change,
  );
  await fx.setCityCurrency(azaz, { currency: 'USD', displayOrder: 2, enabled: false }, change);
  await fx.setRate(azaz, 'USD', { value: '40', direction: 'base_per_unit' }, fin);
  await fx.setCityCurrency(azaz, { currency: 'USD', displayOrder: 2, enabled: true }, change);
  for (const [code, amountMinor] of [
    ['TRY', 500],
    ['USD', 50],
  ] as const) {
    await settings.update(
      'currency.<code>.rounding_unit',
      { cityId: azaz, parameter: code },
      { amountMinor },
      bySystem,
    );
  }
  // Every customer and restaurant user here signs in from one address.
  await settings.update('otp.ip_hourly_max', {}, 1000, bySystem);
  // The capacity check has its own tests (capacity-check.test.ts).
  await settings.update('dispatch.capacity_check', { cityId: azaz }, false, bySystem);
  const geo = app.get(GeoService);
  await geo.createZone(azaz, { name: 'المركز', area: square(centre), active: true }, change);
  await geo.setDeliveryFeeRule(
    azaz,
    { kind: 'flat', currency: 'TRY', flatFee: 4000n, minimumFee: null, freeDeliveryFrom: null },
    change,
  );
  merchants = app.get(MerchantsService);
  ({ id: restaurant, item: shawarma } = await restaurantWith('مطعم الاختبار'));
  meals = (await sql.query('SELECT category_id FROM merchants.items WHERE id = $1', [shawarma]))
    .rows[0].category_id;
}, 300_000);

afterAll(async () => {
  await app?.close();
  await sql?.end();
  await Promise.all([database?.stop(), cache?.stop()]);
});

// A new customer, signed in: the headers of its calls.
async function signedIn({ details = true } = {}): Promise<Record<string, string>> {
  const phone = `+9639${randomInt(100_000_000).toString().padStart(8, '0')}`;
  const deviceId = randomUUID();
  await app.inject({ method: 'POST', url: '/v1/customer/auth/code', payload: { phone, deviceId } });
  const code = app.get<DevelopmentCodeSender>(CODE_SENDER).lastCode(phone);
  const answer = await app.inject({
    method: 'POST',
    url: '/v1/customer/auth/sign-in',
    payload: { phone, deviceId, code },
  });
  const headers = { authorization: `Bearer ${answer.json().accessToken}` };
  if (details) await completeDetails(app, headers);
  return headers;
}

const accountOf = (headers: Record<string, string>): string =>
  JSON.parse(Buffer.from(headers.authorization!.split('.')[1]!, 'base64url').toString()).sub;

const unsaved = {
  location: centre,
  street: 'شارع السوق، بناء 4',
  floor: null,
  landmark: 'قرب جامع النور',
  contactPhone: null,
  recipientName: null,
  directions: null,
};

const cart = (itemId = shawarma, quantity = 2) => [
  { itemId, optionIds: [], quantity, note: null, knownUnitPrice: '12000' },
];

async function quoteOf(restaurantId = restaurant, lines = cart(), headers = {}) {
  const answer = await app.inject({
    method: 'POST',
    url: '/v1/customer/quote',
    headers,
    payload: { restaurantId, location: centre, lines, payIn: 'USD', appVersion: '1.0.0' },
  });
  return answer.json();
}

async function place(
  headers: Record<string, string>,
  extra: Record<string, unknown> = {},
  key: string = randomUUID(),
) {
  const restaurantId = (extra.restaurantId as string | undefined) ?? restaurant;
  const lines = (extra.lines as ReturnType<typeof cart> | undefined) ?? cart();
  const { version } = await quoteOf(restaurantId, lines);
  return app.inject({
    method: 'POST',
    url: '/v1/customer/orders',
    headers: { ...headers, 'idempotency-key': key },
    payload: {
      restaurantId,
      lines,
      payIn: 'USD',
      appVersion: '1.0.0',
      quoteVersion: version,
      addressId: null,
      unsavedAddress: unsaved,
      note: 'الرجاء الاتصال عند الوصول',
      ...extra,
    },
  });
}

const problemCodes = (refused: Awaited<ReturnType<typeof place>>): string[] =>
  refused.json().quote.problems.map((problem: { code: string }) => problem.code);

// An order leaves the restaurant's and the customer's active orders.
const end = (orderId: string) =>
  sql.query(
    "UPDATE ordering.orders SET status = 'cancelled', version = 2, cancelled_at = now(), cancel_reason = 'customer', food_prepared = false WHERE id = $1",
    [orderId],
  );

describe('POST /v1/customer/orders (CU §10.7)', () => {
  it('places the order as the quote priced it, numbered from 10001, with its snapshots', async () => {
    const headers = await signedIn();
    const quote = await quoteOf();
    const answer = await place(headers);
    expect(answer.statusCode).toBe(201);
    const { order } = answer.json();
    // The full fee is the quote's alone: the cart strikes it through (CU §10.2).
    const { fullDeliveryFee, ...orderMoney } = quote.money;
    expect(fullDeliveryFee).toBe('4000');
    expect(order).toMatchObject({
      status: 'placed',
      number: '10001',
      version: 1,
      restaurant: { id: restaurant, nameAr: 'مطعم الاختبار', nameEn: null },
      cancellation: null,
      currency: 'TRY',
      money: orderMoney,
      payIn: 'USD',
      note: 'الرجاء الاتصال عند الوصول',
      estimate: quote.estimate,
      lines: [
        { itemId: shawarma, name: 'شاورما', quantity: 2, unitPrice: '12000', lineTotal: '24000' },
      ],
      address: { neighbourhood: 'المركز', street: unsaved.street, landmark: unsaved.landmark },
    });
    // AP §8.4: 24 000 + 4 000 = 28 000, already on the 5 TRY unit.
    expect(order.money).toMatchObject({ itemsValue: '24000', deliveryFee: '4000', total: '28000' });
    const { rows } = await sql.query(
      'SELECT o.commission_bp, o.fee_rule_id, o.rate_snapshot, e.to_status, e.actor_type, e.version FROM ordering.orders o JOIN ordering.order_events e ON e.order_id = o.id WHERE o.id = $1',
      [order.id],
    );
    expect(rows).toHaveLength(1);
    expect(rows[0]).toMatchObject({
      commission_bp: 1500,
      fee_rule_id: (await sql.query('SELECT id FROM geo.fee_rules ORDER BY id DESC LIMIT 1'))
        .rows[0].id,
      to_status: 'placed',
      actor_type: 'customer',
      version: 1,
    });
    // AP §8.6: the rates it was placed with, the bigints as strings.
    expect(rows[0].rate_snapshot).toMatchObject({
      baseCurrency: 'TRY',
      currencies: expect.arrayContaining([
        expect.objectContaining({
          code: 'USD',
          rate: { numerator: expect.any(String), denominator: expect.any(String) },
        }),
      ]),
    });
    // D25: the first order locks the city's base currency.
    expect(await fx.baseLocked(azaz)).toBe(true);
    await end(order.id);
    const next = await place(headers);
    expect(next.json().order.number).toBe('10002');
    await end(next.json().order.id);
  });

  it('keeps a copy of a saved address, so editing or deleting it changes no order (Q6)', async () => {
    const headers = await signedIn();
    const saved = await app.inject({
      method: 'POST',
      url: '/v1/customer/addresses',
      headers: { ...headers, 'idempotency-key': randomUUID() },
      payload: { ...unsaved, label: 'home', customLabel: null, isDefault: true },
    });
    const addressId = saved.json().id;
    const answer = await place(headers, { addressId, unsavedAddress: null });
    expect(answer.statusCode).toBe(201);
    await app.inject({
      method: 'PUT',
      url: `/v1/customer/addresses/${addressId}`,
      headers,
      payload: { ...unsaved, street: 'شارع آخر', label: 'work', customLabel: null },
    });
    const { rows } = await sql.query(
      'SELECT address_id, label, street FROM ordering.orders WHERE id = $1',
      [answer.json().order.id],
    );
    expect(rows[0]).toEqual({ address_id: addressId, label: 'home', street: unsaved.street });
    await app.inject({ method: 'DELETE', url: `/v1/customer/addresses/${addressId}`, headers });
    const read = await app.inject({
      method: 'GET',
      url: `/v1/customer/orders/${answer.json().order.id}`,
      headers,
    });
    expect(read.json().order.address).toMatchObject({ label: 'home', street: unsaved.street });
    await end(answer.json().order.id);
  });

  it('keeps «الأهل» of the address it was placed to, after the address is renamed (U51)', async () => {
    const headers = await signedIn();
    const saved = await app.inject({
      method: 'POST',
      url: '/v1/customer/addresses',
      headers: { ...headers, 'idempotency-key': randomUUID() },
      payload: { ...unsaved, label: 'family', customLabel: null, isDefault: true },
    });
    const addressId = saved.json().id;
    const answer = await place(headers, { addressId, unsavedAddress: null });
    expect(answer.statusCode).toBe(201);
    const { id, address } = answer.json().order;
    expect(address).toMatchObject({ label: 'family', customLabel: null });
    await app.inject({
      method: 'PUT',
      url: `/v1/customer/addresses/${addressId}`,
      headers,
      payload: { ...unsaved, label: 'other', customLabel: 'المزرعة' },
    });
    const read = await app.inject({ method: 'GET', url: `/v1/customer/orders/${id}`, headers });
    expect(read.json().order.address).toMatchObject({ label: 'family', customLabel: null });
    await end(id);
  });

  it('refuses an unknown address with 404 unknown_address', async () => {
    const answer = await place(await signedIn(), { addressId: randomUUID(), unsavedAddress: null });
    expect(answer.statusCode).toBe(404);
    expect(answer.json().error).toBe('unknown_address');
  });

  it('refuses a stale quote version with 409 quote_changed and the new quote (Q10)', async () => {
    const headers = await signedIn();
    const answer = await place(headers, { quoteVersion: 'stale' });
    expect(answer.statusCode).toBe(409);
    expect(answer.json()).toMatchObject({ error: 'quote_changed', quote: await quoteOf() });
  });

  it('refuses once an exchange rate changed after the quote (AP §8.6)', async () => {
    const headers = await signedIn();
    const { version } = await quoteOf();
    await fx.setRate(azaz, 'USD', { value: '41', direction: 'base_per_unit' }, fin);
    const answer = await app.inject({
      method: 'POST',
      url: '/v1/customer/orders',
      headers: { ...headers, 'idempotency-key': randomUUID() },
      payload: {
        restaurantId: restaurant,
        lines: cart(),
        payIn: 'USD',
        appVersion: '1.0.0',
        quoteVersion: version,
        addressId: null,
        unsavedAddress: unsaved,
        note: null,
      },
    });
    expect(answer.statusCode).toBe(409);
    expect(answer.json().error).toBe('quote_changed');
    expect(answer.json().quote.version).not.toBe(version);
  });

  it('refuses a blocking problem with 409 order_blocked and keeps nothing', async () => {
    const headers = await signedIn();
    // E3, E4: no order, no outbox row and no timer.
    const counts = async () =>
      (
        await sql.query(
          "SELECT (SELECT count(*)::int FROM ordering.orders) + (SELECT count(*)::int FROM ordering.outbox) + (SELECT count(*)::int FROM pgboss.job WHERE name = 'ordering-merchant-auto-cancel') AS n",
        )
      ).rows[0].n;
    const before = await counts();
    const answer = await place(headers, { lines: cart(randomUUID()) });
    expect(answer.statusCode).toBe(409);
    expect(answer.json().error).toBe('order_blocked');
    expect(answer.json().quote.problems).toContainEqual(
      expect.objectContaining({ code: 'item_not_found', line: 0 }),
    );
    expect(await counts()).toBe(before);
  });

  it('refuses an order above the maximum, lowered after its quote too, and leaves a placed one alone (AP D29)', async () => {
    const { id, item } = await restaurantWith('مطعم بحد أعلى');
    const status = app.get(RestaurantStatusService);
    const lines = cart(item);
    await status.setMaximumOrder(id, tryAmount(24_000n), change);
    const placed = await place(await signedIn(), { restaurantId: id, lines });
    expect(placed.statusCode).toBe(201);

    // The customer confirms the quote they saw before the maximum went down.
    const headers = await signedIn();
    const { version, problems } = await quoteOf(id, lines);
    expect(problems).toEqual([]);
    await status.setMaximumOrder(id, tryAmount(23_999n), change);
    const refused = await place(headers, { restaurantId: id, lines, quoteVersion: version });
    expect(refused.statusCode).toBe(409);
    expect(refused.json()).toMatchObject({
      error: 'order_blocked',
      quote: {
        maximumOrder: { amount: '23999', currency: 'TRY', exceeded: true, excess: '1' },
      },
    });
    expect(problemCodes(refused)).toEqual(['above_maximum_order']);
    expect(refused.json().quote.version).not.toBe(version);
    const { rows } = await sql.query(
      'SELECT id, status, items_value FROM ordering.orders WHERE restaurant_id = $1',
      [id],
    );
    expect(rows).toEqual([{ id: placed.json().order.id, status: 'placed', items_value: '24000' }]);
    await end(placed.json().order.id);
  });

  it('refuses a note with a phone number (Q25) and a command without its key', async () => {
    const headers = await signedIn();
    expect((await place(headers, { note: 'اتصل 0991234567' })).statusCode).toBe(400);
    const answer = await app.inject({
      method: 'POST',
      url: '/v1/customer/orders',
      headers,
      payload: {},
    });
    expect(answer.statusCode).toBe(400);
  });

  it('needs a signed-in customer', async () => {
    const answer = await app.inject({ method: 'POST', url: '/v1/customer/orders', payload: {} });
    expect(answer.statusCode).toBe(401);
  });
});

describe('the active-order limits (D23, RA §7.4)', () => {
  it('lets a new account have one active order, shown in its quote (CU §5.5)', async () => {
    const headers = await signedIn();
    const first = await place(headers);
    expect(first.statusCode).toBe(201);
    const second = await place(headers);
    expect(second.statusCode).toBe(409);
    expect(second.json().error).toBe('order_blocked');
    expect(second.json().quote.problems).toContainEqual(
      expect.objectContaining({ code: 'one_order_at_a_time' }),
    );
    expect((await quoteOf(restaurant, cart(), headers)).problems).toContainEqual(
      expect.objectContaining({ code: 'one_order_at_a_time' }),
    );
    expect((await quoteOf()).problems).toEqual([]);
    await end(first.json().order.id);
    expect((await place(headers)).statusCode).toBe(201);
  });

  it('waits for the customer terms in force (CU §4.7)', async () => {
    // Details saved under an earlier version: a later one is accepted on its own.
    const headers = await signedIn({ details: false });
    await sql.query(
      "INSERT INTO customers.profiles (account_id, first_name, gender, terms_accepted_at) VALUES ($1, 'سامر', 'male', now())",
      [accountOf(headers)],
    );
    const blocked = await place(headers);
    expect(blocked.statusCode).toBe(409);
    expect(problemCodes(blocked)).toEqual(['terms_pending']);
    // A guest browses and sees the quote without it.
    expect((await quoteOf()).problems).toEqual([]);
    await app.inject({
      method: 'POST',
      url: '/v1/customer/terms/accept',
      headers,
      payload: { version: 1 },
    });
    const placed = await place(headers);
    expect(placed.statusCode).toBe(201);
    await end(placed.json().order.id);
  });

  it('never places two orders at once for a new account', async () => {
    const headers = await signedIn();
    const answers = await Promise.all([place(headers), place(headers), place(headers)]);
    expect(answers.map((answer) => answer.statusCode).sort()).toEqual([201, 409, 409]);
    await end(answers.find((answer) => answer.statusCode === 201)!.json().order.id);
  });

  it('gives a trusted account three active orders after three delivered', async () => {
    const headers = await signedIn();
    const placed: string[] = [];
    for (let index = 0; index < 3; index += 1) {
      const answer = await place(headers);
      placed.push(answer.json().order.id);
      // A delivered order was accepted and picked up (CHECKs).
      await sql.query(
        `UPDATE ordering.orders SET status = 'delivered', accepted_at = now(), prep_min = 20,
           promised_at = now(), search_start_at = now(), prep_late_alert_at = now(),
           ready_at = now(), picked_up_at = now(), ready_by_pickup = false,
           delivered_at = now(), outcome = 'normal'
         WHERE id = $1`,
        [answer.json().order.id],
      );
    }
    for (let index = 0; index < 3; index += 1) {
      expect((await place(headers)).statusCode).toBe(201);
    }
    const fourth = await place(headers);
    expect(fourth.json().quote.problems).toContainEqual(
      expect.objectContaining({ code: 'active_order_limit' }),
    );
    await sql.query(
      "UPDATE ordering.orders SET status = 'cancelled', cancelled_at = now(), cancel_reason = 'customer', food_prepared = false WHERE status = 'placed' AND restaurant_id = $1",
      [restaurant],
    );
  });

  it("never lets two customers take a restaurant's last place, and shows it busy", async () => {
    const { id, item } = await restaurantWith('مطعم بحد أقصى');
    await sql.query('UPDATE merchants.restaurants SET max_active_orders = 1 WHERE id = $1', [id]);
    const lines = cart(item);
    const customers = await Promise.all([signedIn(), signedIn(), signedIn()]);
    const answers = await Promise.all(
      customers.map((headers) => place(headers, { restaurantId: id, lines })),
    );
    expect(answers.map((answer) => answer.statusCode).sort()).toEqual([201, 409, 409]);
    expect(
      answers.filter((answer) => answer.statusCode === 409).map((answer) => answer.json().error),
    ).toEqual(['order_blocked', 'order_blocked']);
    expect((await merchants.storefrontState(id)).state.state).toBe('busy');
    const quote = await quoteOf(id, lines);
    expect(quote.restaurant.state).toBe('busy');
    expect(quote.problems).toContainEqual(expect.objectContaining({ code: 'restaurant_closed' }));
    await end(answers.find((answer) => answer.statusCode === 201)!.json().order.id);
    expect((await merchants.storefrontState(id)).state.state).toBe('open');
  });
});

describe('the Idempotency-Key (architecture §5.3)', () => {
  it('answers a repeat with the order it placed, and places it once', async () => {
    const headers = await signedIn();
    const key = randomUUID();
    const first = await place(headers, {}, key);
    const again = await place(headers, {}, key);
    expect(again.statusCode).toBe(201);
    expect(again.json()).toEqual(first.json());
    const { rows } = await sql.query(
      'SELECT count(*)::int AS n FROM ordering.orders WHERE customer_account_id = (SELECT customer_account_id FROM ordering.orders WHERE id = $1)',
      [first.json().order.id],
    );
    expect(rows[0].n).toBe(1);
    await end(first.json().order.id);
  });

  it('places one order for repeats sent together', async () => {
    const headers = await signedIn();
    const key = randomUUID();
    const answers = await Promise.all([place(headers, {}, key), place(headers, {}, key)]);
    expect(answers.map((answer) => answer.statusCode)).toEqual([201, 201]);
    expect(answers[0]!.json().order.id).toBe(answers[1]!.json().order.id);
    await end(answers[0]!.json().order.id);
  });

  it('refuses the key sent again with another command with 422', async () => {
    const headers = await signedIn();
    const key = randomUUID();
    const first = await place(headers, {}, key);
    const other = await place(headers, { note: 'بدون بصل' }, key);
    expect(other.statusCode).toBe(422);
    expect(other.json().error).toBe('idempotency_key_reused');
    await end(first.json().order.id);
  });

  it('refuses an item switched off after the quote with order_blocked, whatever the key', async () => {
    const headers = await signedIn();
    const { version } = await quoteOf();
    await merchants.setAvailability(
      restaurant,
      { type: 'category', id: meals },
      { available: false, until: 'turned_back_on' },
      change,
    );
    const answer = await app.inject({
      method: 'POST',
      url: '/v1/customer/orders',
      headers: { ...headers, 'idempotency-key': randomUUID() },
      payload: {
        restaurantId: restaurant,
        lines: cart(),
        payIn: null,
        appVersion: '1.0.0',
        quoteVersion: version,
        addressId: null,
        unsavedAddress: unsaved,
        note: null,
      },
    });
    expect(answer.statusCode).toBe(409);
    expect(answer.json().error).toBe('order_blocked');
    await merchants.setAvailability(
      restaurant,
      { type: 'category', id: meals },
      { available: true },
      change,
    );
  });
});

// CU §10.5 «كم سيكون معك؟» (U54; slice D.22a): the total of two shawarma is
// 28 000 TRY, or 7.00 USD by the 0.50 unit.
describe('how much the customer will have (CU §10.5, U54)', () => {
  const keptOf = async (orderId: string) =>
    (await sql.query('SELECT pay_in, pay_with FROM ordering.orders WHERE id = $1', [orderId]))
      .rows[0];
  const read = async (headers: Record<string, string>, orderId: string) =>
    (await app.inject({ method: 'GET', url: `/v1/customer/orders/${orderId}`, headers })).json()
      .order;

  it.each([
    ['above what is due in another currency', 'USD', '1000', '300'],
    ['exactly what is due in it', 'USD', '700', '0'],
    ['above the total in the base currency', 'TRY', '50000', '22000'],
    ['exactly the total', 'TRY', '28000', '0'],
  ])('keeps an amount %s, with its change', async (_, payIn, payWith, back) => {
    const headers = await signedIn();
    const answer = await place(headers, { payIn, payWith });
    expect(answer.statusCode).toBe(201);
    const { order } = answer.json();
    const shown = { amount: payWith, currency: payIn, change: back };
    expect(order.payWith).toEqual(shown);
    expect((await read(headers, order.id)).payWith).toEqual(shown);
    expect(await keptOf(order.id)).toEqual({ pay_in: payIn, pay_with: payWith });
    await end(order.id);
  });

  // An indication (U10): it never refuses an order.
  it.each([
    ['one unit under what is due in another currency', 'USD', '699', 'USD'],
    ['one unit under the total', 'TRY', '27999', 'TRY'],
    ['of 0', 'USD', '0', 'USD'],
    ['in a currency no longer accepted', 'SYP', '900000', null],
  ])('places the order without an amount %s', async (_, payIn, payWith, kept) => {
    const headers = await signedIn();
    const answer = await place(headers, { payIn, payWith });
    expect(answer.statusCode).toBe(201);
    expect(answer.json().order).toMatchObject({ payIn: kept, payWith: null });
    expect(await keptOf(answer.json().order.id)).toEqual({ pay_in: kept, pay_with: null });
    await end(answer.json().order.id);
  });

  it('places an order without the field, or with null, and keeps none', async () => {
    const headers = await signedIn();
    for (const extra of [{}, { payWith: null }, { payIn: null, payWith: null }]) {
      const answer = await place(headers, extra);
      expect(answer.statusCode).toBe(201);
      expect(answer.json().order.payWith).toBeNull();
      expect((await keptOf(answer.json().order.id)).pay_with).toBeNull();
      await end(answer.json().order.id);
    }
  });

  it.each([
    ['without its currency', { payIn: null, payWith: '1000' }],
    ['of 0 without its currency', { payIn: null, payWith: '0' }],
    ['with a minus', { payWith: '-1000' }],
    ['with letters', { payWith: 'abc' }],
    ['with a fraction', { payWith: '10.5' }],
    ['of Arabic digits', { payWith: '١٠٠٠' }],
    ['with a line break', { payWith: '1000\n' }],
    ['of nothing', { payWith: '' }],
    ['of 13 digits', { payWith: '1000000000000' }],
    ['that is a number', { payWith: 1000 }],
  ])('refuses an amount %s with 400', async (_, extra) => {
    const answer = await place(await signedIn(), extra);
    expect(answer.statusCode).toBe(400);
  });

  it('takes 12 digits', async () => {
    const headers = await signedIn();
    const answer = await place(headers, { payIn: 'TRY', payWith: '999999999999' });
    expect(answer.json().order.payWith).toEqual({
      amount: '999999999999',
      currency: 'TRY',
      change: '999999971999',
    });
    await end(answer.json().order.id);
  });

  it('places an order a code covers whole, with "0", and keeps none', async () => {
    const { id, item } = await restaurantWith('مطعم بلا رسوم');
    await app
      .get(GeoService)
      .setRestaurantFeeRule(
        azaz,
        id,
        { kind: 'flat', currency: 'TRY', flatFee: 0n, minimumFee: null, freeDeliveryFrom: null },
        change,
      );
    await sql.query(
      `INSERT INTO marketing.promo_codes (city_id, code, kind, percent_bp, currency, valid_from,
         valid_to, audience, restaurant_ids, zone_ids, funding, merchant_share_bp, visibility,
         created_by, updated_by)
       VALUES ($1, 'WHOLE', 'percentage', 10000, 'TRY', now() - interval '1 day',
         now() + interval '1 day', 'everyone', '{}', '{}', 'platform', 0, 'secret', $2, $2)`,
      [azaz, randomUUID()],
    );
    const lines = cart(item);
    for (const payWith of ['0', '1000']) {
      const headers = await signedIn();
      const quote = (
        await app.inject({
          method: 'POST',
          url: '/v1/customer/quote',
          headers,
          payload: {
            restaurantId: id,
            location: centre,
            lines,
            payIn: 'USD',
            appVersion: '1.0.0',
            code: 'WHOLE',
          },
        })
      ).json();
      expect(quote.money.total).toBe('0');
      const answer = await place(headers, {
        restaurantId: id,
        lines,
        code: 'WHOLE',
        quoteVersion: quote.version,
        payWith,
      });
      expect(answer.statusCode).toBe(201);
      expect(answer.json().order).toMatchObject({ payIn: 'USD', payWith: null });
      expect((await keptOf(answer.json().order.id)).pay_with).toBeNull();
      await end(answer.json().order.id);
    }
  });

  it('counts the change by the rates the order kept, whatever the city has now', async () => {
    const headers = await signedIn();
    const { order } = (await place(headers, { payWith: '1000' })).json();
    const dollar = (value: string) =>
      fx.setRate(
        azaz,
        'USD',
        { value, direction: 'base_per_unit' },
        { ...fin, confirmLargeChange: true },
      );
    await dollar('80');
    try {
      expect((await quoteOf()).payIn).toEqual({ currency: 'USD', amount: '350' });
      expect((await read(headers, order.id)).payWith).toEqual({
        amount: '1000',
        currency: 'USD',
        change: '300',
      });
    } finally {
      await dollar('40');
    }
    await end(order.id);
  });

  it('is no part of the quote or its version', async () => {
    const payload = {
      restaurantId: restaurant,
      location: centre,
      lines: cart(),
      payIn: 'USD',
      appVersion: '1.0.0',
    };
    const quote = (extra: object) =>
      app.inject({
        method: 'POST',
        url: '/v1/customer/quote',
        payload: { ...payload, ...extra },
      });
    expect((await quote({ payWith: '1000' })).json()).toEqual((await quote({})).json());
  });

  it('belongs to the key: the same again answers the order, another amount is 422', async () => {
    const headers = await signedIn();
    const key = randomUUID();
    const first = await place(headers, { payWith: '1000' }, key);
    const again = await place(headers, { payWith: '1000' }, key);
    expect(again.statusCode).toBe(201);
    expect(again.json()).toEqual(first.json());
    for (const extra of [{ payWith: '2000' }, { payWith: '0' }, { payWith: null }, {}]) {
      const other = await place(headers, extra, key);
      expect(other.statusCode).toBe(422);
      expect(other.json().error).toBe('idempotency_key_reused');
    }
    await end(first.json().order.id);
  });

  it('leaves the hash of a command without it as it was before the field', async () => {
    const headers = await signedIn();
    const session = JSON.parse(
      Buffer.from(headers.authorization!.split('.')[1]!, 'base64url').toString(),
    );
    const { rows: devices } = await sql.query(
      'SELECT device_id FROM identity.app_sessions WHERE account_id = $1',
      [session.sub],
    );
    const { version } = await quoteOf();
    // The command as the server hashed it before slice D.22a, key by key.
    const before = {
      accountId: session.sub,
      idempotencyKey: null,
      quoteVersion: version,
      request: {
        restaurantId: restaurant,
        lines: cart(),
        payIn: 'USD',
        appVersion: '1.0.0',
        code: null,
        deviceId: devices[0].device_id,
      },
      address: { fields: unsaved },
      note: 'الرجاء الاتصال عند الوصول',
    };
    const hash = createHash('sha256').update(JSON.stringify(before)).digest('hex');
    for (const extra of [{}, { payWith: null }]) {
      const key = randomUUID();
      const { order } = (await place(headers, extra, key)).json();
      const { rows } = await sql.query(
        'SELECT request_hash FROM ordering.idempotency_keys WHERE key = $1',
        [key],
      );
      expect(rows).toEqual([{ request_hash: hash }]);
      await end(order.id);
    }
  });
});

describe('«أكمل بياناتك» before the first order (CU §5.3)', () => {
  // The terms have a route of their own (CU §4.7), so accepting them does not
  // mean the details were completed: the app asks for both on one screen.
  it('refuses an order while the first name and the gender are missing', async () => {
    const headers = await signedIn({ details: false });
    const refused = await place(headers);
    expect(refused.statusCode).toBe(409);
    expect(refused.json().error).toBe('order_blocked');
    // The terms are pending too, and saving the details accepts them.
    expect(problemCodes(refused)).toEqual(['details_missing']);
    await app.inject({
      method: 'POST',
      url: '/v1/customer/terms/accept',
      headers,
      payload: { version: 1 },
    });
    const without = await place(headers);
    expect(without.statusCode).toBe(409);
    expect(problemCodes(without)).toEqual(['details_missing']);
    // A guest sees the quote without it.
    expect((await quoteOf()).problems).toEqual([]);

    await completeDetails(app, headers);
    const placed = await place(headers);
    expect(placed.statusCode).toBe(201);
    await end(placed.json().order.id);
  });
});

describe('placing, at the edges (CU §10.7, architecture §5.3)', () => {
  it('refuses a saved address of another customer with 404 unknown_address', async () => {
    const owner = await signedIn();
    const saved = await app.inject({
      method: 'POST',
      url: '/v1/customer/addresses',
      headers: { ...owner, 'idempotency-key': randomUUID() },
      payload: { ...unsaved, label: 'home', customLabel: null, isDefault: true },
    });
    const answer = await place(await signedIn(), {
      addressId: saved.json().id,
      unsavedAddress: null,
    });
    expect(answer.statusCode).toBe(404);
    expect(answer.json().error).toBe('unknown_address');
  });

  it('refuses rates that changed inside the transaction with quote_changed and keeps nothing', async () => {
    const headers = await signedIn();
    const original = fx.snapshotForOrder.bind(fx);
    const spy = vi.spyOn(fx, 'snapshotForOrder').mockImplementationOnce(async (cityId, tx) => {
      const snapshot = await original(cityId, tx);
      return {
        ...snapshot,
        currencies: snapshot.currencies.map((entry) =>
          entry.code === 'USD' ? { ...entry, rateVersionId: randomUUID() } : entry,
        ),
      };
    });
    const before = (await sql.query('SELECT count(*)::int AS n FROM ordering.orders')).rows[0].n;
    const answer = await place(headers);
    spy.mockRestore();
    expect(answer.statusCode).toBe(409);
    expect(answer.json()).toMatchObject({ error: 'quote_changed', quote: await quoteOf() });
    expect((await sql.query('SELECT count(*)::int AS n FROM ordering.orders')).rows[0].n).toBe(
      before,
    );
  });

  it('answers repeats sent together with one order when it fills the restaurant', async () => {
    const { id, item } = await restaurantWith('مطعم بمكان واحد');
    await sql.query('UPDATE merchants.restaurants SET max_active_orders = 1 WHERE id = $1', [id]);
    const headers = await signedIn();
    const key = randomUUID();
    const extra = { restaurantId: id, lines: cart(item) };
    const answers = await Promise.all([place(headers, extra, key), place(headers, extra, key)]);
    expect(answers.map((answer) => answer.statusCode)).toEqual([201, 201]);
    expect(answers[0]!.json().order.id).toBe(answers[1]!.json().order.id);
    await end(answers[0]!.json().order.id);
  });

  it('places a new order with a key older than 24 hours', async () => {
    const headers = await signedIn();
    const key = randomUUID();
    const first = await place(headers, {}, key);
    await end(first.json().order.id);
    await sql.query(
      "UPDATE ordering.idempotency_keys SET created_at = now() - interval '25 hours' WHERE key = $1",
      [key],
    );
    const again = await place(headers, {}, key);
    expect(again.statusCode).toBe(201);
    expect(again.json().order.id).not.toBe(first.json().order.id);
    await end(again.json().order.id);
  });

  it('keeps one key per account, so two customers may send the same', async () => {
    const key = randomUUID();
    const answers = [
      await place(await signedIn(), {}, key),
      await place(await signedIn(), {}, key),
    ];
    expect(answers.map((answer) => answer.statusCode)).toEqual([201, 201]);
    expect(answers[0]!.json().order.id).not.toBe(answers[1]!.json().order.id);
    for (const answer of answers) await end(answer.json().order.id);
  });

  it('answers a quote with a token that fails with 401, so the app refreshes it', async () => {
    const answer = await app.inject({
      method: 'POST',
      url: '/v1/customer/quote',
      headers: { authorization: 'Bearer nonsense' },
      payload: {
        restaurantId: restaurant,
        location: centre,
        lines: cart(),
        payIn: null,
        appVersion: '1.0.0',
      },
    });
    expect(answer.statusCode).toBe(401);
  });
});

// A signed-in restaurant user of the restaurant: the headers of its calls.
async function merchantSignedIn(
  restaurantId: string,
  role: 'owner' | 'cashier' = 'cashier',
): Promise<Record<string, string>> {
  const phone = `+9639${randomInt(100_000_000).toString().padStart(8, '0')}`;
  await app
    .get(MerchantAccountsService)
    .addAccount(restaurantId, { role, name: role, phone }, change);
  const deviceId = randomUUID();
  await app.inject({ method: 'POST', url: '/v1/merchant/auth/code', payload: { phone, deviceId } });
  const code = app.get<DevelopmentCodeSender>(CODE_SENDER).lastCode(phone);
  const answer = await app.inject({
    method: 'POST',
    url: '/v1/merchant/auth/sign-in',
    payload: { phone, deviceId, code },
  });
  return { authorization: `Bearer ${answer.json().accessToken}` };
}

describe("the order's reads, for the screens and the polling fallback (CU §4.3, §11; RA §4.3, §8)", () => {
  it("answers the customer's own order with its version, and 404 for another's", async () => {
    const headers = await signedIn();
    const { order: placed } = (await place(headers)).json();
    const read = await app.inject({
      method: 'GET',
      url: `/v1/customer/orders/${placed.id}`,
      headers,
    });
    expect(read.statusCode).toBe(200);
    expect(read.json().order).toEqual(placed);
    // CU §11.1: the total with its equivalents, by the order's own rates
    // (28 000 TRY at 40 TRY a dollar is 7.00 USD on the 0.50 unit).
    expect(placed.equivalents).toEqual([{ currency: 'USD', amount: '700' }]);

    const other = await signedIn();
    const refused = await app.inject({
      method: 'GET',
      url: `/v1/customer/orders/${placed.id}`,
      headers: other,
    });
    expect(refused.statusCode).toBe(404);
    expect(refused.json().error).toBe('unknown_order');
    const malformed = await app.inject({ method: 'GET', url: '/v1/customer/orders/x', headers });
    expect(malformed.statusCode).toBe(400);

    // CU §11.9: a cancelled order shows why, at its new version.
    await end(placed.id);
    const cancelled = (
      await app.inject({ method: 'GET', url: `/v1/customer/orders/${placed.id}`, headers })
    ).json().order;
    expect(cancelled).toMatchObject({
      status: 'cancelled',
      version: 2,
      // A cancellation without a customer text shows the generic apology.
      cancellation: {
        reason: 'customer',
        text: 'نعتذر، لم نتمكن من إكمال طلبك',
        at: expect.any(String),
      },
    });
  });

  it("lists the customer's orders until they end, for the active-order bar (CU §6)", async () => {
    const headers = await signedIn();
    const empty = await app.inject({ method: 'GET', url: '/v1/customer/orders/active', headers });
    expect(empty.json()).toEqual({ orders: [] });
    const settings = app.get(SettingsService);
    await settings.update('customer.new_max_active_orders', { cityId: azaz }, 2, bySystem);
    try {
      const older = (await place(headers)).json().order;
      const newer = (await place(headers)).json().order;
      const active = await app.inject({
        method: 'GET',
        url: '/v1/customer/orders/active',
        headers,
      });
      expect(active.json().orders.map((each: { id: string }) => each.id)).toEqual([
        newer.id,
        older.id,
      ]);
      await end(older.id);
      const left = await app.inject({ method: 'GET', url: '/v1/customer/orders/active', headers });
      expect(left.json().orders.map((each: { id: string }) => each.id)).toEqual([newer.id]);
      await end(newer.id);
    } finally {
      await settings.update('customer.new_max_active_orders', { cityId: azaz }, 1, bySystem);
    }
    const after = await app.inject({ method: 'GET', url: '/v1/customer/orders/active', headers });
    expect(after.json()).toEqual({ orders: [] });
  });

  it("answers the restaurant's board, oldest first, without the customer's total or address", async () => {
    const { id: own, item } = await restaurantWith('مطعم اللوحة');
    const lines = cart(item, 1);
    const cook = await merchantSignedIn(own);
    const completed = await signedIn();
    const saved = await app.inject({
      method: 'PUT',
      url: '/v1/customer/profile',
      headers: completed,
      payload: {
        firstName: 'سامر',
        lastName: 'الحلبي',
        gender: 'male',
        birthday: null,
        acceptTerms: true,
      },
    });
    expect(saved.statusCode).toBe(200);
    const first = (await place(completed, { restaurantId: own, lines })).json().order;
    const nameless = await signedIn();
    const second = (await place(nameless, { restaurantId: own, lines })).json().order;
    // As an order placed before the details were required (CU §5.3): its account
    // has no profile. The application role may not delete one, so it moves away.
    await sql.query(
      'UPDATE customers.profiles SET account_id = gen_random_uuid() WHERE account_id = $1',
      [accountOf(nameless)],
    );
    const elsewhere = (await place(await signedIn())).json().order;

    const board = await app.inject({ method: 'GET', url: '/v1/merchant/orders', headers: cook });
    expect(board.statusCode).toBe(200);
    const { orders } = board.json();
    expect(orders.map((each: { id: string }) => each.id)).toEqual([first.id, second.id]);
    expect(orders[1].customer).toEqual({ firstName: null, neighbourhood: 'المركز' });
    expect(orders[0]).toEqual({
      id: first.id,
      number: first.number,
      redeliveryOf: null,
      testOrder: false,
      status: 'placed',
      version: 1,
      placedAt: first.placedAt,
      // RA §8.2–8.3: order.merchant_accept_alert_min (3) and
      // order.merchant_auto_cancel_min (7) after placing.
      acceptAlertAt: new Date(Date.parse(first.placedAt) + 3 * 60_000).toISOString(),
      autoCancelAt: new Date(Date.parse(first.placedAt) + 7 * 60_000).toISOString(),
      acceptance: null,
      readyAt: null,
      // The first name only, never the last name (RA §8.4).
      customer: { firstName: 'سامر', neighbourhood: 'المركز' },
      note: 'الرجاء الاتصال عند الوصول',
      lines: [
        { itemId: item, name: 'شاورما', quantity: 1, options: [], note: null, lineTotal: '12000' },
      ],
      currency: 'TRY',
      itemsValue: '12000',
      // RA §8.4, R10: a cashier gets no owner lines.
      owner: null,
      // No captain before the search starts (RA §8.1).
      captainTrack: null,
      captain: null,
      captainArrival: null,
      itemReport: null,
      edits: [],
      cancellation: null,
      pickup: {
        request: null,
        pickedUpAt: null,
        readyNotPressed: false,
        disputeUntil: null,
        disputedAt: null,
      },
    });

    // RA §8.2: an order leaves the board when it ends.
    await end(first.id);
    const after = (
      await app.inject({ method: 'GET', url: '/v1/merchant/orders', headers: cook })
    ).json();
    expect(after.orders.map((each: { id: string }) => each.id)).toEqual([second.id]);
    await Promise.all([end(second.id), end(elsewhere.id)]);
  });

  it("refuses a terminated restaurant's board with 403 restaurant_terminated (RA §5.5)", async () => {
    const { id: closing } = await restaurantWith('مطعم يغلق');
    const owner = await merchantSignedIn(closing, 'owner');
    await merchants.setAccountStatus(closing, 'terminated', change);
    const answer = await app.inject({ method: 'GET', url: '/v1/merchant/orders', headers: owner });
    expect(answer.statusCode).toBe(403);
    expect(answer.json().error).toBe('restaurant_terminated');
  });
});
