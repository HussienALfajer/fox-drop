import { randomUUID } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import pg from 'pg';
import { PgBoss } from 'pg-boss';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createJobQueue, QUEUES } from '../jobs/job-queue.js';
import { createDatabase, type Database } from './database.js';
import { runMigrations } from './migrate.js';
import { startTestDatabase, type TestDatabase } from './test-database.js';

let database: TestDatabase;
let app: Database;

beforeAll(async () => {
  database = await startTestDatabase();
  app = createDatabase(database.appUrl);
}, 300_000);

afterAll(async () => {
  await app?.pool.end();
  await database?.stop();
});

async function appQuery(text: string) {
  return app.pool.query(text);
}

// What a migration does to a row from before it: `before` puts the table back
// as it was and adds the row, then the migration's own file runs, and `read`
// answers the row. All of it is rolled back.
async function migratedRow(file: string, before: string[], read: string): Promise<unknown> {
  const sql = await readFile(new URL(`../../migrations/${file}`, import.meta.url), 'utf8');
  const migrator = new pg.Client({ connectionString: database.migratorUrl });
  await migrator.connect();
  try {
    await migrator.query('BEGIN');
    for (const statement of [...before, ...sql.split('--> statement-breakpoint')]) {
      await migrator.query(statement);
    }
    const { rows } = await migrator.query(read);
    await migrator.query('ROLLBACK');
    return rows;
  } finally {
    await migrator.end();
  }
}

describe('migrations on a fresh database', () => {
  it('seed Azaz with a UUIDv7 key', async () => {
    const { rows } = await appQuery('SELECT id, code, name, time_zone, status FROM geo.cities');

    expect(rows).toEqual([
      {
        id: expect.stringMatching(/^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab]/),
        code: 'AZ',
        name: 'أعزاز',
        time_zone: 'Asia/Damascus',
        status: 'active',
      },
    ]);
  });

  it('apply nothing on a second run, even two at once', async () => {
    await Promise.all([runMigrations(database.migratorUrl), runMigrations(database.migratorUrl)]);

    const { rows } = await appQuery('SELECT count(*)::int AS count FROM geo.cities');
    expect(rows[0].count).toBe(1);
  });

  it('have only the extensions production has', async () => {
    const { rows } = await appQuery('SELECT extname FROM pg_extension ORDER BY extname');
    expect(rows.map((row) => row.extname)).toEqual(['plpgsql', 'postgis']);
  });

  it('give the application role PostGIS', async () => {
    const { rows } = await appQuery(
      'SELECT ST_Contains(ST_MakeEnvelope(0, 0, 2, 2, 4326), ST_SetSRID(ST_MakePoint(1, 1), 4326)) AS inside',
    );
    expect(rows[0].inside).toBe(true);
  });
});

describe('the application role', () => {
  it('adds and changes rows', async () => {
    await appQuery("INSERT INTO geo.cities (code, name) VALUES ('TS', 'test city')");
    await appQuery("UPDATE geo.cities SET status = 'inactive' WHERE code = 'TS'");

    const { rows } = await appQuery("SELECT status FROM geo.cities WHERE code = 'TS'");
    expect(rows[0].status).toBe('inactive');
  });

  it.each([
    ['delete a row', "DELETE FROM geo.cities WHERE code = 'TS'", /permission denied/],
    ['create a table', 'CREATE TABLE geo.extra (id int)', /permission denied/],
    ['alter a table', 'ALTER TABLE geo.cities ADD COLUMN extra int', /must be owner/],
    ['drop a table', 'DROP TABLE geo.cities', /must be owner/],
    ['create a schema', 'CREATE SCHEMA extra', /permission denied/],
    ['create a table in public', 'CREATE TABLE public.extra (id int)', /permission denied/],
    [
      'read the migration journal',
      'SELECT * FROM drizzle.__drizzle_migrations',
      /permission denied/,
    ],
  ])('cannot %s', async (_, statement, error) => {
    await expect(appQuery(statement)).rejects.toThrow(error);
  });
});

describe('the audit log (AP §9.16)', () => {
  const currentPartition = `audit.events_${new Date().toISOString().slice(0, 7).replace('-', '_')}`;

  it('has a partition for this month and the next', async () => {
    const { rows } = await appQuery(
      "SELECT inhrelid::regclass::text AS name FROM pg_inherits WHERE inhparent = 'audit.events'::regclass ORDER BY 1",
    );
    expect(rows).toHaveLength(2);
    expect(rows[0].name).toBe(currentPartition);
  });

  it('takes an event from the application role and reads it back', async () => {
    await appQuery(
      "INSERT INTO audit.events (actor_type, kind, action, target_type, target_id) VALUES ('system', 'write', 'test.write', 'city', 'AZ')",
    );

    const { rows } = await appQuery(
      `SELECT id, action FROM ${currentPartition} WHERE action = 'test.write'`,
    );
    expect(rows).toEqual([
      { id: expect.stringMatching(/^[0-9a-f]{8}-[0-9a-f]{4}-7/), action: 'test.write' },
    ]);
  });

  it('lets the application role create the coming partitions again', async () => {
    await appQuery('SELECT audit.create_month_partitions()');
  });

  it.each([
    ['an admin without an id', "'admin', NULL, 'write', NULL"],
    ['the system with an id', "'system', '0190f3a0-0000-7000-8000-000000000001', 'write', NULL"],
    ['a view with changes', "'system', NULL, 'view', '{}'"],
  ])('refuses %s', async (_, values) => {
    await expect(
      appQuery(
        `INSERT INTO audit.events (actor_type, actor_id, kind, changes, action, target_type, target_id) VALUES (${values}, 'test.refused', 'city', 'AZ')`,
      ),
    ).rejects.toThrow(/violates check constraint/);
  });

  it.each([
    ['change an event', "UPDATE audit.events SET reason = 'x'"],
    ['change an event in its partition', `UPDATE ${currentPartition} SET reason = 'x'`],
    ['delete an event', 'DELETE FROM audit.events'],
    ['delete an event from its partition', `DELETE FROM ${currentPartition}`],
    ['empty the log', 'TRUNCATE audit.events'],
    ['empty a partition', `TRUNCATE ${currentPartition}`],
    [
      'create a partition',
      "CREATE TABLE audit.events_2099_01 PARTITION OF audit.events FOR VALUES FROM ('2099-01-01') TO ('2099-02-01')",
    ],
  ])('refuses the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied|must be owner/);
  });
});

describe('the ledger (architecture §5.6)', () => {
  const currentPartition = `ledger.entries_${new Date().toISOString().slice(0, 7).replace('-', '_')}`;
  const city = "'0190f3a0-0000-7000-8000-0000000000c1'";

  it('has an entries partition for this month and the next', async () => {
    const { rows } = await appQuery(
      "SELECT inhrelid::regclass::text AS name FROM pg_inherits WHERE inhparent = 'ledger.entries'::regclass ORDER BY 1",
    );
    expect(rows).toHaveLength(2);
    expect(rows[0].name).toBe(currentPartition);
  });

  // A journal and its entries, posted in one transaction as LedgerService posts them.
  const delivery = `(SELECT id FROM ledger.accounts WHERE city_id = ${city} AND purpose = 'platform.revenue_delivery')`;
  const clearing = `(SELECT id FROM ledger.accounts WHERE city_id = ${city} AND purpose = 'platform.order_clearing')`;
  const journal = (id: string) =>
    `INSERT INTO ledger.journals (id, city_id, type, source_kind, source_id, actor_type)
       VALUES ('${id}', ${city}, 'platform.revenue_delivery', 'order', uuidv7(), 'system')`;
  const entry = (journalId: string, account: string, amount: number, currency = 'TRY') =>
    `INSERT INTO ledger.entries (journal_id, city_id, account_id, currency, amount)
       VALUES ('${journalId}', ${city}, ${account}, '${currency}', ${amount})`;

  async function inTransaction(...statements: string[]): Promise<void> {
    const client = await app.pool.connect();
    try {
      await client.query('BEGIN');
      for (const statement of statements) await client.query(statement);
      await client.query('COMMIT');
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  it('takes an account, a journal and its entries from the application role', async () => {
    await appQuery(
      `INSERT INTO ledger.accounts (city_id, purpose, currency)
         VALUES (${city}, 'platform.revenue_delivery', 'TRY'), (${city}, 'platform.order_clearing', 'TRY')`,
    );
    const id = randomUUID();
    await inTransaction(journal(id), entry(id, delivery, -40), entry(id, clearing, 40));

    const { rows } = await appQuery(
      `SELECT sum(amount)::int AS total, count(*)::int AS lines FROM ${currentPartition} WHERE journal_id = '${id}'`,
    );
    expect(rows[0]).toEqual({ total: 0, lines: 2 });
  });

  it('refuses at commit a journal that does not balance to zero', async () => {
    const id = randomUUID();
    await expect(
      inTransaction(journal(id), entry(id, delivery, -40), entry(id, clearing, 30)),
    ).rejects.toThrow(/does not balance to zero/);
  });

  it('refuses at commit a journal without two entries', async () => {
    await expect(inTransaction(journal(randomUUID()))).rejects.toThrow(/fewer than two entries/);
  });

  it('refuses an entry on a journal posted in an earlier transaction', async () => {
    const id = randomUUID();
    await inTransaction(journal(id), entry(id, delivery, -40), entry(id, clearing, 40));

    await expect(inTransaction(entry(id, delivery, -5), entry(id, clearing, 5))).rejects.toThrow(
      /joins only a journal posted in its transaction/,
    );
  });

  it('refuses an entry in another currency than its account', async () => {
    const id = randomUUID();
    await expect(
      inTransaction(journal(id), entry(id, delivery, -40, 'USD'), entry(id, clearing, 40, 'USD')),
    ).rejects.toThrow(/entries_account/);
  });

  it('lets the application role create the coming partitions again', async () => {
    await appQuery('SELECT ledger.create_month_partitions()');
  });

  it.each([
    [
      'an unknown account purpose',
      "INSERT INTO ledger.accounts (city_id, purpose, currency) VALUES (CITY, 'platform.wallet', 'TRY')",
    ],
    [
      'a captain account without its captain',
      "INSERT INTO ledger.accounts (city_id, purpose, currency) VALUES (CITY, 'captain.custody', 'TRY')",
    ],
    [
      'a currency that is not a code',
      "INSERT INTO ledger.accounts (city_id, purpose, currency) VALUES (CITY, 'platform.test_cost', 'lira')",
    ],
    [
      'an unknown journal type',
      "INSERT INTO ledger.journals (city_id, type, actor_type) VALUES (CITY, 'custody.gift', 'system')",
    ],
    [
      'a manual correction without a reason',
      "INSERT INTO ledger.journals (city_id, type, actor_type, actor_id) VALUES (CITY, 'earn.adjustment', 'admin', uuidv7())",
    ],
    [
      'a manual bonus without a reason',
      "INSERT INTO ledger.journals (city_id, type, actor_type, actor_id) VALUES (CITY, 'earn.bonus', 'admin', uuidv7())",
    ],
    [
      'a source without its id',
      "INSERT INTO ledger.journals (city_id, type, source_kind, actor_type) VALUES (CITY, 'earn.order_pay', 'order', 'system')",
    ],
  ])('refuses %s', async (_, statement) => {
    await expect(appQuery(statement.replace('CITY', city))).rejects.toThrow(
      /violates check constraint/,
    );
  });

  it.each([
    ['change an account', "UPDATE ledger.accounts SET currency = 'USD'"],
    ['delete an account', 'DELETE FROM ledger.accounts'],
    ['change a journal', "UPDATE ledger.journals SET reason = 'x'"],
    ['delete a journal', 'DELETE FROM ledger.journals'],
    ['change an entry', 'UPDATE ledger.entries SET amount = 1'],
    ['change an entry in its partition', `UPDATE ${currentPartition} SET amount = 1`],
    ['delete an entry', 'DELETE FROM ledger.entries'],
    ['delete an entry from its partition', `DELETE FROM ${currentPartition}`],
    ['empty the entries', 'TRUNCATE ledger.entries'],
    ['empty a partition', `TRUNCATE ${currentPartition}`],
    [
      'create a partition',
      "CREATE TABLE ledger.entries_2099_01 PARTITION OF ledger.entries FOR VALUES FROM ('2099-01-01') TO ('2099-02-01')",
    ],
  ])('refuses the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied|must be owner/);
  });
});

describe('the settings tables (AP §4.4)', () => {
  const editor = "'0190f3a0-0000-7000-8000-000000000001', '{OWN}'";

  it('keep one stored value per key and scope, global included', async () => {
    await appQuery("INSERT INTO settings.values (key, value) VALUES ('test.global', '1')");

    await expect(
      appQuery("INSERT INTO settings.values (key, value) VALUES ('test.global', '2')"),
    ).rejects.toThrow(/values_key_city/);
  });

  it('let the application role change a stored value', async () => {
    await appQuery("UPDATE settings.values SET value = '3' WHERE key = 'test.global'");
  });

  it('refuse a value on a row reset to the default', async () => {
    await expect(
      appQuery(
        "INSERT INTO settings.values (key, value, is_default) VALUES ('test.reset', '1', true)",
      ),
    ).rejects.toThrow(/values_default_has_no_value/);
  });

  it('take a change from the application role', async () => {
    await appQuery(
      `INSERT INTO settings.changes (key, action, before, after, editor_id, editor_roles) VALUES ('test.global', 'update', '1', '3', ${editor})`,
    );
  });

  it.each([
    ['change a change', "UPDATE settings.changes SET reason = 'x'"],
    ['delete a change', 'DELETE FROM settings.changes'],
    ['delete a stored value', 'DELETE FROM settings.values'],
  ])('refuse the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied/);
  });
});

describe('the zones and fee tables (AP §9.12.2–9.12.3)', () => {
  const azaz = "(SELECT id FROM geo.cities WHERE code = 'AZ')";

  it('take a zone polygon and refuse one that crosses itself', async () => {
    await appQuery(
      `INSERT INTO geo.zones (city_id, name, area, active) VALUES (${azaz}, 'test square', ST_GeomFromText('POLYGON((37 36, 37.01 36, 37.01 36.01, 37 36.01, 37 36))', 4326), true)`,
    );
    await expect(
      appQuery(
        `INSERT INTO geo.zones (city_id, name, area, active) VALUES (${azaz}, 'test bow tie', ST_GeomFromText('POLYGON((37 36, 37.01 36.01, 37.01 36, 37 36.01, 37 36))', 4326), true)`,
      ),
    ).rejects.toThrow(/zones_area_valid/);
  });

  it('take a fee rule with its bands and refuse a flat rule without its fee', async () => {
    const { rows } = await appQuery(
      `INSERT INTO geo.fee_rules (city_id, kind, currency) VALUES (${azaz}, 'distance_bands', 'TRY') RETURNING id`,
    );
    await appQuery(
      `INSERT INTO geo.fee_bands (rule_id, position, up_to_metres, fee) VALUES ('${rows[0].id}', 0, NULL, 4000)`,
    );
    await expect(
      appQuery(
        `INSERT INTO geo.fee_rules (city_id, kind, currency) VALUES (${azaz}, 'flat', 'TRY')`,
      ),
    ).rejects.toThrow(/fee_rules_flat_fee/);
  });

  it("take a restaurant's return to the city's rule, without a currency, and refuse one with", async () => {
    await appQuery(
      `INSERT INTO geo.restaurant_fee_rules (city_id, restaurant_id, kind) VALUES (${azaz}, uuidv7(), 'city_rule')`,
    );
    await expect(
      appQuery(
        `INSERT INTO geo.restaurant_fee_rules (city_id, restaurant_id, kind, currency) VALUES (${azaz}, uuidv7(), 'city_rule', 'TRY')`,
      ),
    ).rejects.toThrow(/restaurant_fee_rules_currency/);
    await expect(
      appQuery(
        `INSERT INTO geo.restaurant_fee_rules (city_id, restaurant_id, kind, flat_fee) VALUES (${azaz}, uuidv7(), 'flat', 100)`,
      ),
    ).rejects.toThrow(/restaurant_fee_rules_currency/);
  });

  it.each([
    ['change a fee rule', "UPDATE geo.fee_rules SET reason = 'x'"],
    ['change a fee band', 'UPDATE geo.fee_bands SET fee = 1'],
    ['change a restaurant fee rule', "UPDATE geo.restaurant_fee_rules SET reason = 'x'"],
    ['change a restaurant fee band', 'UPDATE geo.restaurant_fee_bands SET fee = 1'],
    ['delete a zone', 'DELETE FROM geo.zones'],
  ])('refuse the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied/);
  });
});

describe('the merchants tables (AP §9.6, RA §9–10)', () => {
  const azaz = "(SELECT id FROM geo.cities WHERE code = 'AZ')";
  const restaurant = (coverage: string) =>
    `INSERT INTO merchants.restaurants (city_id, name_ar, location, coverage_kind, coverage_radius_metres, minimum_order, minimum_order_currency, default_prep_min) VALUES (${azaz}, 'test', ST_SetSRID(ST_MakePoint(37.05, 36.59), 4326), ${coverage}, 10000, 'TRY', 20) RETURNING id`;

  it('take a restaurant with its commission and refuse a radius coverage without its radius', async () => {
    const { rows } = await appQuery(restaurant("'radius', 3000"));
    await appQuery(
      `INSERT INTO merchants.commission_rates (restaurant_id, rate_bp, effective_from, changed_by_type) VALUES ('${rows[0].id}', 1500, now(), 'system')`,
    );
    await expect(appQuery(restaurant("'radius', NULL"))).rejects.toThrow(
      /restaurants_coverage_radius/,
    );
    await expect(appQuery(restaurant("'zones', 3000"))).rejects.toThrow(
      /restaurants_coverage_radius/,
    );
  });

  it("take a restaurant's own maximum order, above 0 and with its currency, or none (AP D29)", async () => {
    const { rows } = await appQuery(restaurant("'radius', 3000"));
    const maximum = (amount: string, currency: string) =>
      appQuery(
        `UPDATE merchants.restaurants SET maximum_order = ${amount}, maximum_order_currency = ${currency} WHERE id = '${rows[0].id}'`,
      );
    await maximum('50000', "'TRY'");
    await expect(maximum('50000', 'NULL')).rejects.toThrow(/restaurants_maximum_order/);
    await expect(maximum('NULL', "'TRY'")).rejects.toThrow(/restaurants_maximum_order/);
    await expect(maximum('0', "'TRY'")).rejects.toThrow(/restaurants_maximum_order/);
    await maximum('NULL', 'NULL');
  });

  it('refuse a restaurant pause without an end', async () => {
    const { rows } = await appQuery(restaurant("'radius', 3000"));
    await expect(
      appQuery(
        `INSERT INTO merchants.pauses (restaurant_id, source, starts_at) VALUES ('${rows[0].id}', 'restaurant', now())`,
      ),
    ).rejects.toThrow(/pauses_restaurant_ends/);
    await appQuery(
      `INSERT INTO merchants.pauses (restaurant_id, source, starts_at) VALUES ('${rows[0].id}', 'ops', now())`,
    );
  });

  it('refuse a second pending change request for the same field', async () => {
    const { rows } = await appQuery(restaurant("'radius', 3000"));
    const request = `INSERT INTO merchants.change_requests (restaurant_id, target_type, target_id, field, pending_value, requested_by_id) VALUES ('${rows[0].id}', 'item', '0190f3a0-0000-7000-8000-0000000000b1', 'name', '"x"', '0190f3a0-0000-7000-8000-0000000000b2')`;
    await appQuery(request);
    await expect(appQuery(request)).rejects.toThrow(/change_requests_one_pending/);
  });

  it.each([
    ['change a commission version', 'UPDATE merchants.commission_rates SET rate_bp = 1'],
    ['change a schedule version', 'UPDATE merchants.weekly_schedules SET changed_by_id = NULL'],
    ['change an opening period', 'UPDATE merchants.opening_periods SET opens_at = 0'],
    ['change the price log', 'UPDATE merchants.price_changes SET new_price = 1'],
    ['change a restaurant note', "UPDATE merchants.restaurant_notes SET body = 'x'"],
    ['change a captain note', "UPDATE captains.notes SET body = 'x'"],
    ['delete a restaurant', 'DELETE FROM merchants.restaurants'],
  ])('refuse the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied/);
  });
});

describe('the captains tables (AP §9.7, §9.12.5; CA §7)', () => {
  const azaz = "(SELECT id FROM geo.cities WHERE code = 'AZ')";
  const captain = (vehicle: string, plate: string) =>
    `INSERT INTO captains.captains (city_id, name, vehicle, plate_number, custody_limit, custody_limit_currency) VALUES (${azaz}, 'كابتن اختبار', '${vehicle}', ${plate}, 300000, 'TRY') RETURNING id`;

  it('take a captain and refuse a motor vehicle without its plate', async () => {
    await appQuery(captain('motorbike', "'12345'"));
    await appQuery(captain('walking', 'NULL'));
    await expect(appQuery(captain('car', 'NULL'))).rejects.toThrow(/captains_plate_number/);
  });

  it('refuse a suspension without its reason', async () => {
    const { rows } = await appQuery(captain('walking', 'NULL'));
    await expect(
      appQuery(`UPDATE captains.captains SET status = 'suspended' WHERE id = '${rows[0].id}'`),
    ).rejects.toThrow(/captains_suspension/);
  });

  it('keep one open online period per captain', async () => {
    const { rows } = await appQuery(captain('walking', 'NULL'));
    const open = `INSERT INTO captains.online_periods (captain_id, started_at) VALUES ('${rows[0].id}', now())`;
    await appQuery(open);
    await expect(appQuery(open)).rejects.toThrow(/online_periods_one_open/);
  });

  const thisMonth = `captains.locations_${new Date().toISOString().slice(0, 7).replace('-', '_')}`;

  it('have a locations partition for last month, this month and the next', async () => {
    const { rows } = await appQuery(
      "SELECT count(*)::int AS n FROM pg_inherits WHERE inhparent = 'captains.locations'::regclass",
    );
    expect(rows).toEqual([{ n: 3 }]);
  });

  it('keep one row per captain and recorded time', async () => {
    const point = `INSERT INTO captains.locations (captain_id, city_id, recorded_at, received_at, location, accuracy_metres, simulated) VALUES ('0190f3a0-0000-7000-8000-0000000000c1', ${azaz}, date_trunc('hour', now()), now(), ST_SetSRID(ST_MakePoint(37.05, 36.59), 4326), 8, false)`;
    await appQuery(point);
    await expect(appQuery(point)).rejects.toThrow(/duplicate key/);
  });

  it.each([
    ['change a location', 'UPDATE captains.locations SET simulated = true'],
    ['change a location partition', `UPDATE ${thisMonth} SET simulated = true`],
    ['delete a location', 'DELETE FROM captains.locations'],
    ['change a pay table version', "UPDATE captains.pay_tables SET reason = 'x'"],
    ['change a pay rate', 'UPDATE captains.pay_rates SET base_pay = 1'],
    ['change a peak bonus version', 'UPDATE captains.peak_bonus_versions SET enabled = true'],
    ['change a hand-in grace', "UPDATE captains.hand_in_graces SET reason = 'x'"],
    ['move a custody warning', 'UPDATE captains.custody_warnings SET warned_at = now()'],
    ['change a peak window', 'UPDATE captains.peak_bonus_windows SET amount = 1'],
    ['change an application event', "UPDATE captains.application_events SET note = 'x'"],
    ['delete a captain', 'DELETE FROM captains.captains'],
  ])('refuse the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied/);
  });
});

describe('the customers tables and the zone votes (CU §5.3, §7.2–7.3)', () => {
  const azaz = "(SELECT id FROM geo.cities WHERE code = 'AZ')";
  const address = (accountId: string, extra: string) =>
    `INSERT INTO customers.addresses (account_id, city_id, location, label, custom_label, street, landmark, contact_phone_encrypted, recipient_name, is_default) VALUES ('${accountId}', ${azaz}, ST_SetSRID(ST_MakePoint(37.05, 36.59), 4326), ${extra})`;

  it('take a profile and refuse another gender value', async () => {
    const profile = (gender: string) =>
      `INSERT INTO customers.profiles (account_id, first_name, gender, terms_accepted_at) VALUES ('${randomUUID()}', 'أحمد', '${gender}', now())`;
    await appQuery(profile('male'));
    await expect(appQuery(profile('other'))).rejects.toThrow(/profiles_gender_values/);
  });

  it('keep one default address per account, a custom name with «آخر» and a recipient with another number', async () => {
    const accountId = randomUUID();
    await appQuery(address(accountId, "'home', NULL, 'شارع', 'جامع', NULL, NULL, true"));
    await expect(
      appQuery(address(accountId, "'work', NULL, 'شارع', 'جامع', NULL, NULL, true")),
    ).rejects.toThrow(/addresses_one_default/);
    await expect(
      appQuery(address(accountId, "'other', NULL, 'شارع', 'جامع', NULL, NULL, false")),
    ).rejects.toThrow(/addresses_custom_label/);
    await expect(
      appQuery(address(accountId, "'home', NULL, 'شارع', 'جامع', 'v1.x', NULL, false")),
    ).rejects.toThrow(/addresses_recipient/);
  });

  it('take «الأهل», which has no name of its own, and refuse an unknown label (CU U51)', async () => {
    const labelled = (label: string, name: string) =>
      appQuery(address(randomUUID(), `'${label}', ${name}, 'شارع', 'جامع', NULL, NULL, true`));
    await labelled('family', 'NULL');
    await expect(labelled('family', "'بيت أهلي'")).rejects.toThrow(/addresses_custom_label/);
    await expect(labelled('parents', 'NULL')).rejects.toThrow(/addresses_label_values/);
  });

  it('keep an address from before «الأهل» as it is', async () => {
    const accountId = randomUUID();
    const rows = await migratedRow(
      '0155_customers_family_label.sql',
      [
        'ALTER TABLE customers.addresses DROP CONSTRAINT addresses_label_values',
        // The rows of the tests before: the old check refuses their label.
        "UPDATE customers.addresses SET label = 'home' WHERE label = 'family'",
        "ALTER TABLE customers.addresses ADD CONSTRAINT addresses_label_values CHECK (label IN ('home', 'work', 'other'))",
        address(accountId, "'other', 'بيت أهلي', 'شارع', 'جامع', NULL, NULL, true"),
      ],
      `SELECT label, custom_label, street FROM customers.addresses WHERE account_id = '${accountId}'`,
    );
    expect(rows).toEqual([{ label: 'other', custom_label: 'بيت أهلي', street: 'شارع' }]);
  });

  it('take a vote with or without a city', async () => {
    const vote = (city: string) =>
      `INSERT INTO geo.zone_votes (city_id, device_id, location) VALUES (${city}, '${randomUUID()}', ST_SetSRID(ST_MakePoint(37.1, 36.6), 4326))`;
    await appQuery(vote(azaz));
    await appQuery(vote('NULL'));
  });

  it.each([
    ['delete an address', 'DELETE FROM customers.addresses'],
    ['delete a profile', 'DELETE FROM customers.profiles'],
    ['delete a vote', 'DELETE FROM geo.zone_votes'],
  ])('refuse the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied/);
  });
});

describe('the ordering tables (AP §8.1, §4.8; architecture §5.5)', () => {
  const azaz = "(SELECT id FROM geo.cities WHERE code = 'AZ')";
  const suffix = new Date().toISOString().slice(0, 7).replace('-', '_');
  const order = (id: string, extra: { total?: string; note?: string; phone?: string } = {}) =>
    `INSERT INTO ordering.orders (id, placed_at, city_id, number, customer_account_id, restaurant_id, status, version, currency, items_value, delivery_fee, discount, rounding, total, delivery_free, fee_rule_id, commission_bp, rate_snapshot, note, estimate_from_min, estimate_to_min, location, zone_id, neighbourhood, street, landmark, contact_phone_encrypted, recipient_name) VALUES ('${id}', now(), ${azaz}, 10001, '${randomUUID()}', '${randomUUID()}', 'placed', 1, 'TRY', 20000, 4000, 0, 0, ${extra.total ?? '24000'}, false, '${randomUUID()}', 1500, '{}', ${extra.note ?? 'NULL'}, 30, 40, ST_SetSRID(ST_MakePoint(37.05, 36.59), 4326), '${randomUUID()}', 'أعزاز', 'شارع', 'جامع', ${extra.phone ?? 'NULL'}, NULL)`;
  const placedAt = (id: string) => `(SELECT placed_at FROM ordering.orders WHERE id = '${id}')`;
  // The same order with the columns of checkout's choices (slice D.22a).
  const chosen = (id: string, label: string, payIn: string, payWith: string) =>
    order(id)
      .replace('recipient_name) VALUES', 'recipient_name, label, pay_in, pay_with) VALUES')
      .replace(/\)$/, `, ${label}, ${payIn}, ${payWith})`);

  // The table is partitioned: each case on the parent, and on the month's
  // partition itself.
  it.each([
    ['the orders', 'ordering.orders'],
    ["the month's partition", `ordering.orders_${suffix}`],
  ])(
    'take «الأهل» and what the customer will have in %s, and refuse what neither may be (CU U51, U54)',
    async (_, table) => {
      const add = (label: string, payIn: string, payWith: string, id: string = randomUUID()) =>
        appQuery(chosen(id, label, payIn, payWith).replace('ordering.orders', table));
      const id = randomUUID();
      await add("'family'", "'USD'", '1000', id);
      await add('NULL', "'USD'", 'NULL');
      const { rows } = await appQuery(
        `SELECT label, pay_in, pay_with FROM ordering.orders_${suffix} WHERE id = '${id}'`,
      );
      expect(rows).toEqual([{ label: 'family', pay_in: 'USD', pay_with: '1000' }]);
      // The table's own grants cover the column.
      await appQuery(`UPDATE ${table} SET pay_with = NULL WHERE id = '${id}'`);
      await expect(add("'parents'", 'NULL', 'NULL')).rejects.toThrow(/orders_label_values/);
      await expect(add('NULL', 'NULL', '1000')).rejects.toThrow(/orders_pay_with/);
      await expect(add('NULL', "'USD'", '0')).rejects.toThrow(/orders_pay_with/);
      await expect(add('NULL', "'USD'", '-1')).rejects.toThrow(/orders_pay_with/);
    },
  );

  it('keep an order from before the amount as it is, with none', async () => {
    const id = randomUUID();
    const rows = await migratedRow(
      '0156_ordering_pay_with.sql',
      [
        'ALTER TABLE ordering.orders DROP COLUMN pay_with',
        'ALTER TABLE ordering.orders DROP CONSTRAINT orders_label_values',
        "UPDATE ordering.orders SET label = 'home' WHERE label = 'family'",
        "ALTER TABLE ordering.orders ADD CONSTRAINT orders_label_values CHECK (label IS NULL OR label IN ('home', 'work', 'other'))",
        order(id)
          .replace('recipient_name) VALUES', 'recipient_name, label, pay_in) VALUES')
          .replace(/\)$/, ", 'work', 'USD')"),
      ],
      `SELECT label, pay_in, pay_with, total FROM ordering.orders WHERE id = '${id}'`,
    );
    expect(rows).toEqual([{ label: 'work', pay_in: 'USD', pay_with: null, total: '24000' }]);
  });

  it('have a partition of the orders, lines and events for this month and the next', async () => {
    const { rows } = await appQuery(
      "SELECT inhparent::regclass::text AS parent, count(*)::int AS n FROM pg_inherits WHERE inhparent IN ('ordering.orders'::regclass, 'ordering.order_lines'::regclass, 'ordering.order_events'::regclass) GROUP BY 1 ORDER BY 1",
    );
    expect(rows).toEqual([
      { parent: 'ordering.order_events', n: 2 },
      { parent: 'ordering.order_lines', n: 2 },
      { parent: 'ordering.orders', n: 2 },
    ]);
  });

  it('keep a rating as sent, one per order and party (CU §12.1, Q16; slice 2.26a)', async () => {
    const id = randomUUID();
    await appQuery(order(id));
    const rating = (party: string, captain: string, stars = 4, comment = 'NULL') =>
      appQuery(
        `INSERT INTO ordering.ratings (order_id, order_placed_at, city_id, customer_id, party, restaurant_id, captain_id, stars, reasons, comment, test_order, at) VALUES ('${id}', ${placedAt(id)}, ${azaz}, '${randomUUID()}', '${party}', '${randomUUID()}', ${captain}, ${stars}, '[]', ${comment}, false, now())`,
      );
    await expect(rating('restaurant', 'NULL', 6)).rejects.toThrow(/ratings_stars/);
    await expect(rating('captain', 'NULL')).rejects.toThrow(/ratings_party/);
    await expect(rating('restaurant', 'NULL', 4, "''")).rejects.toThrow(/ratings_comment/);
    await rating('restaurant', 'NULL');
    await expect(rating('restaurant', 'NULL')).rejects.toThrow(/ratings_one_per_party/);
    await rating('captain', `'${randomUUID()}'`);
    await expect(
      appQuery(`UPDATE ordering.ratings SET stars = 5 WHERE order_id = '${id}'`),
    ).rejects.toThrow(/permission denied/);
  });

  it('take an order with its line and event, and refuse money that does not add up', async () => {
    const id = randomUUID();
    await appQuery(order(id));
    await appQuery(
      `INSERT INTO ordering.order_lines (order_id, order_placed_at, position, city_id, item_id, item_name, quantity, options, unit_price, line_total) VALUES ('${id}', ${placedAt(id)}, 0, ${azaz}, '${randomUUID()}', 'شاورما', 2, '[]', 10000, 20000)`,
    );
    await appQuery(
      `INSERT INTO ordering.order_events (order_id, order_placed_at, version, city_id, at, to_status, actor_type) VALUES ('${id}', ${placedAt(id)}, 1, ${azaz}, now(), 'placed', 'customer')`,
    );
    await appQuery(
      `UPDATE ordering.orders SET status = 'cancelled', version = 2, cancelled_at = now(), cancel_reason = 'customer', food_prepared = false WHERE id = '${id}'`,
    );
    await expect(appQuery(order(randomUUID(), { total: '25000' }))).rejects.toThrow(/orders_money/);
    await expect(
      appQuery(
        `INSERT INTO ordering.order_lines (order_id, order_placed_at, position, city_id, item_id, item_name, quantity, options, unit_price, line_total) VALUES ('${id}', ${placedAt(id)}, 1, ${azaz}, '${randomUUID()}', 'شاورما', 2, '[]', 10000, 10000)`,
      ),
    ).rejects.toThrow(/order_lines_money/);
  });

  // AP §9.9.3 (slice 2.23d): a free re-delivery's customer pays 0.
  it('take a free re-delivery at a total of 0 with its link, and refuse an incomplete one', async () => {
    const redelivery = (link: string) =>
      `INSERT INTO ordering.orders (id, placed_at, city_id, number, customer_account_id, restaurant_id, status, version, currency, items_value, delivery_fee, discount, rounding, total, delivery_free, fee_rule_id, commission_bp, rate_snapshot, estimate_from_min, estimate_to_min, location, zone_id, neighbourhood, street, landmark, redelivery_of_id, redelivery_of_placed_at, redelivery_of_number, redelivery_ticket_id, redelivery_responsible, redelivery_charge_pay, redelivery_captain_id) VALUES ('${randomUUID()}', now(), ${azaz}, 10002, '${randomUUID()}', '${randomUUID()}', 'placed', 1, 'TRY', 12000, 0, 0, 0, 0, false, '${randomUUID()}', 1500, '{}', 30, 40, ST_SetSRID(ST_MakePoint(37.05, 36.59), 4326), '${randomUUID()}', 'أعزاز', 'شارع', 'جامع', ${link})`;
    const link = (responsible: string, chargePay: string, captain: string) =>
      `'${randomUUID()}', now(), 10001, '${randomUUID()}', '${responsible}', ${chargePay}, ${captain}`;
    await appQuery(redelivery(link('captain', 'true', `'${randomUUID()}'`)));
    await appQuery(redelivery(link('platform', 'false', 'NULL')));
    await expect(appQuery(redelivery(link('platform', 'true', 'NULL')))).rejects.toThrow(
      /orders_redelivery/,
    );
    await expect(appQuery(redelivery(link('captain', 'false', 'NULL')))).rejects.toThrow(
      /orders_redelivery/,
    );
    await expect(appQuery(redelivery(link('customer', 'false', 'NULL')))).rejects.toThrow(
      /orders_redelivery/,
    );
    await expect(appQuery(redelivery(`NULL, NULL, NULL, NULL, NULL, NULL, NULL`))).rejects.toThrow(
      /orders_money/,
    );
  });

  it('refuse a note over 200 characters and another number without its recipient', async () => {
    await expect(appQuery(order(randomUUID(), { note: `'${'م'.repeat(201)}'` }))).rejects.toThrow(
      /orders_note/,
    );
    await expect(appQuery(order(randomUUID(), { phone: "'v1.x'" }))).rejects.toThrow(
      /orders_recipient/,
    );
  });

  it('let the application role create the coming partitions again', async () => {
    await appQuery('SELECT ordering.create_month_partitions()');
  });

  it('let the application role mark an outbox row published or its pushes queued, and change nothing else', async () => {
    const { rows } = await appQuery(
      `INSERT INTO ordering.outbox (created_at, city_id, type, order_id, order_version, payload) VALUES (now(), ${azaz}, 'order.placed', '${randomUUID()}', 1, '{}') RETURNING id`,
    );
    await appQuery(`UPDATE ordering.outbox SET published_at = now() WHERE id = ${rows[0].id}`);
    await appQuery(`UPDATE ordering.outbox SET push_queued_at = now() WHERE id = ${rows[0].id}`);
    await expect(
      appQuery(`UPDATE ordering.outbox SET type = 'x' WHERE id = ${rows[0].id}`),
    ).rejects.toThrow(/permission denied/);
  });

  it('let the application role mark an alert outbox row published and change nothing else', async () => {
    const { rows } = await appQuery(
      `INSERT INTO notifications.alert_outbox (created_at, city_id, type, alert_id, payload) VALUES (now(), NULL, 'alert.raised', '${randomUUID()}', '{}') RETURNING id`,
    );
    await appQuery(
      `UPDATE notifications.alert_outbox SET published_at = now() WHERE id = ${rows[0].id}`,
    );
    await expect(
      appQuery(
        `UPDATE notifications.alert_outbox SET type = 'alert.resolved' WHERE id = ${rows[0].id}`,
      ),
    ).rejects.toThrow(/permission denied/);
    await expect(
      appQuery(
        `INSERT INTO notifications.alert_outbox (created_at, type, alert_id, payload) VALUES (now(), 'alert.closed', '${randomUUID()}', '{}')`,
      ),
    ).rejects.toThrow(/alert_outbox_type/);
  });

  it('let the application role mark a platform outbox row published, for its two apps only', async () => {
    const { rows } = await appQuery(
      `INSERT INTO notifications.platform_outbox (created_at, city_id, type, apps, ops, payload) VALUES (now(), NULL, 'platform.app_changed', ARRAY['merchant'], false, '{}') RETURNING id`,
    );
    await appQuery(
      `UPDATE notifications.platform_outbox SET published_at = now() WHERE id = ${rows[0].id}`,
    );
    await expect(
      appQuery(`UPDATE notifications.platform_outbox SET ops = true WHERE id = ${rows[0].id}`),
    ).rejects.toThrow(/permission denied/);
    await expect(
      appQuery(
        `INSERT INTO notifications.platform_outbox (created_at, type, apps, ops, payload) VALUES (now(), 'x', ARRAY['customer'], false, '{}')`,
      ),
    ).rejects.toThrow(/platform_outbox_apps/);
  });

  it('let the application role mark a restaurant state change relayed, and change nothing else', async () => {
    const { rows } = await appQuery(
      `INSERT INTO merchants.state_outbox (created_at, restaurant_id, city_id, kind, payload) VALUES (now(), '${randomUUID()}', '${randomUUID()}', 'paused', '{}') RETURNING id`,
    );
    await appQuery(`UPDATE merchants.state_outbox SET relayed_at = now() WHERE id = ${rows[0].id}`);
    await expect(
      appQuery(`UPDATE merchants.state_outbox SET kind = 'resumed' WHERE id = ${rows[0].id}`),
    ).rejects.toThrow(/permission denied/);
  });

  it("keep a customer's late-cancellation strikes unchanged and one open review stop that only ends", async () => {
    const account = randomUUID();
    const order = randomUUID();
    const { rows } = await appQuery(
      `INSERT INTO customers.late_cancel_strikes (customer_account_id, order_id, city_id, at) VALUES ('${account}', '${order}', '${randomUUID()}', now()) RETURNING id`,
    );
    await expect(
      appQuery(
        `INSERT INTO customers.late_cancel_strikes (customer_account_id, order_id, city_id, at) VALUES ('${account}', '${order}', '${randomUUID()}', now())`,
      ),
    ).rejects.toThrow(/late_cancel_strikes_order/);
    await expect(
      appQuery(`UPDATE customers.late_cancel_strikes SET at = now() WHERE id = '${rows[0].id}'`),
    ).rejects.toThrow(/permission denied/);
    const stop = () =>
      appQuery(
        `INSERT INTO customers.review_stops (customer_account_id, started_at, order_id) VALUES ('${account}', now(), '${order}') RETURNING id`,
      );
    const { rows: stops } = await stop();
    await expect(stop()).rejects.toThrow(/review_stops_one_open/);
    await expect(
      appQuery(`UPDATE customers.review_stops SET started_at = now() WHERE id = '${stops[0].id}'`),
    ).rejects.toThrow(/permission denied/);
    await expect(
      appQuery(`UPDATE customers.review_stops SET ended_at = now() WHERE id = '${stops[0].id}'`),
    ).rejects.toThrow(/review_stops_end/);
    await appQuery(
      `UPDATE customers.review_stops SET ended_at = now(), ended_by = '${randomUUID()}', end_note = 'راجعنا' WHERE id = '${stops[0].id}'`,
    );
    const { rows: open } = await stop();
    await expect(
      appQuery(`UPDATE customers.review_stops SET end_note = 'x' WHERE id = '${open[0].id}'`),
    ).rejects.toThrow(/review_stops_end_note/);
  });

  it("keep a customer's strike clears, trust marks, test-account flags and notes unchanged (slice 2.25b)", async () => {
    const account = randomUUID();
    const { rows: clears } = await appQuery(
      `INSERT INTO customers.strike_clears (customer_account_id, at, by, note) VALUES ('${account}', now(), '${randomUUID()}', 'راجعنا') RETURNING id`,
    );
    await expect(
      appQuery(`UPDATE customers.strike_clears SET at = now() WHERE id = '${clears[0].id}'`),
    ).rejects.toThrow(/permission denied/);
    await expect(
      appQuery(
        `INSERT INTO customers.trust_marks (customer_account_id, trusted, at, by, note) VALUES ('${account}', true, now(), '${randomUUID()}', '')`,
      ),
    ).rejects.toThrow(/trust_marks_note/);
    const { rows: marks } = await appQuery(
      `INSERT INTO customers.trust_marks (customer_account_id, trusted, at, by, note) VALUES ('${account}', true, now(), '${randomUUID()}', 'زبون معروف') RETURNING id`,
    );
    await expect(
      appQuery(`UPDATE customers.trust_marks SET trusted = false WHERE id = '${marks[0].id}'`),
    ).rejects.toThrow(/permission denied/);
    const { rows: flags } = await appQuery(
      `INSERT INTO customers.test_account_flags (customer_account_id, flagged, at, by) VALUES ('${account}', true, now(), '${account}') RETURNING id`,
    );
    await expect(
      appQuery(
        `UPDATE customers.test_account_flags SET flagged = false WHERE id = '${flags[0].id}'`,
      ),
    ).rejects.toThrow(/permission denied/);
    // Slice 2.25d: «فك حظر الجهاز», append-only, with its reason.
    await expect(
      appQuery(
        `INSERT INTO customers.device_lifts (device_id, at, by, note) VALUES ('${randomUUID()}', now(), '${account}', '')`,
      ),
    ).rejects.toThrow(/device_lifts_note/);
    const { rows: lifts } = await appQuery(
      `INSERT INTO customers.device_lifts (device_id, at, by, note) VALUES ('${randomUUID()}', now(), '${account}', 'بيع الهاتف') RETURNING id`,
    );
    await expect(
      appQuery(`UPDATE customers.device_lifts SET note = 'x' WHERE id = '${lifts[0].id}'`),
    ).rejects.toThrow(/permission denied/);
    const note = () =>
      appQuery(
        `INSERT INTO customers.notes (customer_account_id, body, author_id, created_at, idempotency_key, request_hash) VALUES ('${account}', 'يفضل الاتصال', '${account}', now(), 'k', 'h') RETURNING id`,
      );
    const { rows: noted } = await note();
    await expect(note()).rejects.toThrow(/notes_key/);
    await expect(
      appQuery(`UPDATE customers.notes SET body = 'x' WHERE id = '${noted[0].id}'`),
    ).rejects.toThrow(/permission denied/);
    // Slice 2.28a: the lost demand, append-only.
    const city = randomUUID();
    await expect(
      appQuery(
        `INSERT INTO customers.search_misses (city_id, zone_id, query, normalized, at) VALUES ('${city}', '${city}', '', '', now())`,
      ),
    ).rejects.toThrow(/search_misses_query/);
    const { rows: misses } = await appQuery(
      `INSERT INTO customers.search_misses (city_id, zone_id, query, normalized, at) VALUES ('${city}', '${city}', 'سوشي', 'سوشي', now()) RETURNING id`,
    );
    await expect(
      appQuery(`UPDATE customers.search_misses SET query = 'x' WHERE id = '${misses[0].id}'`),
    ).rejects.toThrow(/permission denied/);
    const suggest = (name: string, note: string) =>
      appQuery(
        `INSERT INTO customers.restaurant_suggestions (city_id, zone_id, restaurant_name, note, at, idempotency_key, request_hash) VALUES ('${city}', '${city}', '${name}', ${note}, now(), 'suggestion-key', 'h') RETURNING id`,
      );
    await expect(suggest('', 'null')).rejects.toThrow(/restaurant_suggestions_name/);
    await expect(suggest('مطعم', `''`)).rejects.toThrow(/restaurant_suggestions_note/);
    const { rows: suggested } = await suggest('مطعم السوشي', 'null');
    await expect(suggest('مطعم السوشي', 'null')).rejects.toThrow(/restaurant_suggestions_key/);
    await expect(
      appQuery(
        `UPDATE customers.restaurant_suggestions SET note = 'x' WHERE id = '${suggested[0].id}'`,
      ),
    ).rejects.toThrow(/permission denied/);
    // Slice 2.28b: a favourite per account and restaurant, removed by its
    // removed_at and never deleted.
    const favourite = (account: string) =>
      appQuery(
        `INSERT INTO customers.favourites (account_id, restaurant_id, added_at) VALUES ('${account}', '${city}', now())`,
      );
    await favourite(city);
    await expect(favourite(city)).rejects.toThrow(/favourites_account_id_restaurant_id_pk/);
    await expect(
      appQuery(
        `UPDATE customers.favourites SET removed_at = added_at - interval '1 second' WHERE account_id = '${city}'`,
      ),
    ).rejects.toThrow(/favourites_removed_after_added/);
    await expect(
      appQuery(`DELETE FROM customers.favourites WHERE account_id = '${city}'`),
    ).rejects.toThrow(/permission denied/);
    await expect(
      appQuery(
        `UPDATE customers.favourites SET restaurant_id = '${randomUUID()}' WHERE account_id = '${city}'`,
      ),
    ).rejects.toThrow(/permission denied/);
  });

  it("keep a customer's blocks as they started, one open at a time, the dues kind never ending", async () => {
    const account = randomUUID();
    const admin = randomUUID();
    const block = (kind: string, extra = '') =>
      appQuery(
        `INSERT INTO customers.blocks (customer_account_id, kind, reason, reason_label, customer_text, note, started_at, started_by, idempotency_key, request_hash${extra === '' ? '' : ', ' + extra.split('|')[0]}) VALUES ('${account}', '${kind}', 'abuse', 'إساءة', 'مخالفة شروط الاستخدام', 'سبب', now(), '${admin}', '${randomUUID()}', 'h'${extra === '' ? '' : ', ' + extra.split('|')[1]}) RETURNING id`,
      );
    await expect(block('until')).rejects.toThrow(/blocks_until/);
    await expect(block('dues')).rejects.toThrow(/blocks_dues/);
    const dues = `city_id, dues_amount, dues_currency, dues_journal_id|'${randomUUID()}', 500, 'TRY', '${randomUUID()}'`;
    const { rows: charged } = await block('dues', dues);
    await block('dues', dues);
    const { rows } = await block('indefinite');
    await expect(block('until', `until|now() + interval '1 day'`)).rejects.toThrow(
      /blocks_one_open/,
    );
    await expect(
      appQuery(`UPDATE customers.blocks SET note = 'x' WHERE id = '${rows[0].id}'`),
    ).rejects.toThrow(/permission denied/);
    await expect(
      appQuery(`UPDATE customers.blocks SET ended_at = now() WHERE id = '${charged[0].id}'`),
    ).rejects.toThrow(/blocks_dues/);
    await expect(
      appQuery(`UPDATE customers.blocks SET ended_by = '${admin}' WHERE id = '${rows[0].id}'`),
    ).rejects.toThrow(/blocks_end/);
    await appQuery(
      `UPDATE customers.blocks SET ended_at = now(), ended_by = '${admin}', end_note = 'فك' WHERE id = '${rows[0].id}'`,
    );
    await block('until', `until|now() + interval '1 day'`);
  });

  it('keep an emergency stop as it started, one open per city, and its attempts unchanged', async () => {
    const admin = randomUUID();
    const start = (city: string) =>
      appQuery(
        `INSERT INTO ordering.emergency_stops (city_id, started_at, started_by, internal_reason, browse_message, delay_notice, customer_reason) VALUES (${city}, now(), '${admin}', 'r', 'b', 'd', 'c') RETURNING id`,
      );
    const city = `'${randomUUID()}'`;
    const { rows } = await start(city);
    await expect(start(city)).rejects.toThrow(/emergency_stops_one_open/);
    await expect(
      appQuery(
        `UPDATE ordering.emergency_stops SET browse_message = 'x' WHERE id = '${rows[0].id}'`,
      ),
    ).rejects.toThrow(/permission denied/);
    await expect(
      appQuery(
        `UPDATE ordering.emergency_stops SET ended_at = now(), end_kind = 'automatic', ended_by = '${admin}' WHERE id = '${rows[0].id}'`,
      ),
    ).rejects.toThrow(/emergency_stops_end/);
    await appQuery(
      `INSERT INTO ordering.emergency_stop_attempts (stop_id, customer_account_id, at) VALUES ('${rows[0].id}', '${admin}', now())`,
    );
    await expect(
      appQuery(
        `UPDATE ordering.emergency_stop_attempts SET at = now() WHERE stop_id = '${rows[0].id}'`,
      ),
    ).rejects.toThrow(/permission denied/);
    await appQuery(
      `UPDATE ordering.emergency_stops SET ended_at = now(), end_kind = 'manual', ended_by = '${admin}' WHERE id = '${rows[0].id}'`,
    );
    await start(city);
  });

  it("install pg-boss as the migration role, with the application role's rows only", async () => {
    const { rows } = await appQuery(
      "SELECT name FROM pgboss.queue WHERE name LIKE 'ordering-%' ORDER BY name",
    );
    expect(rows).toEqual([
      { name: 'ordering-emergency-resume' },
      { name: 'ordering-late-apology' },
      { name: 'ordering-late-code' },
      { name: 'ordering-merchant-auto-cancel' },
      { name: 'ordering-order-alerts' },
      { name: 'ordering-outbox-relay' },
      { name: 'ordering-pickup-auto-confirm' },
      { name: 'ordering-search-start' },
    ]);
    await expect(appQuery('CREATE TABLE pgboss.extra (id int)')).rejects.toThrow(
      /permission denied/,
    );
    await expect(appQuery('UPDATE pgboss.version SET version = 0')).rejects.toThrow(
      /permission denied/,
    );
  });

  it('let the application role send, work and maintain jobs', async () => {
    const boss: PgBoss = createJobQueue(database.appUrl, false);
    boss.on('error', () => undefined);
    await boss.start();
    try {
      const id = await boss.send(QUEUES.merchantAutoCancel, { test: true });
      const [job] = await boss.fetch(QUEUES.merchantAutoCancel);
      expect(job?.id).toBe(id);
      await boss.complete(QUEUES.merchantAutoCancel, id!);
      // A whole maintenance pass, as the worker runs it.
      await boss.supervise();
    } finally {
      await boss.stop({ graceful: false });
    }
  });

  it.each([
    ['change an order event', "UPDATE ordering.order_events SET reason = 'x'"],
    ['change an order event partition', `UPDATE ordering.order_events_${suffix} SET reason = 'x'`],
    ['delete an order', 'DELETE FROM ordering.orders'],
    ['delete an order line', 'DELETE FROM ordering.order_lines'],
    ['delete an idempotency key', 'DELETE FROM ordering.idempotency_keys'],
  ])('refuse the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied/);
  });
});

describe('the identity tables (AP §5.1–5.2)', () => {
  it('refuse an admin account without an email or a phone', async () => {
    await expect(
      appQuery("INSERT INTO identity.admin_accounts (roles) VALUES ('{OWN}')"),
    ).rejects.toThrow(/admin_accounts_has_sign_in_name/);
  });

  it('refuse an active admin account without a password and a TOTP secret', async () => {
    await expect(
      appQuery(
        "INSERT INTO identity.admin_accounts (email, roles, status) VALUES ('a@example.test', '{OWN}', 'active')",
      ),
    ).rejects.toThrow(/admin_accounts_active_is_set_up/);
  });

  it('keep one account per email', async () => {
    await appQuery(
      "INSERT INTO identity.admin_accounts (email, roles) VALUES ('owner@example.test', '{OWN}')",
    );
    await expect(
      appQuery(
        "INSERT INTO identity.admin_accounts (email, roles) VALUES ('owner@example.test', '{OPS}')",
      ),
    ).rejects.toThrow(/admin_accounts_email_unique/);
  });

  it('let the application role end a session', async () => {
    await appQuery(
      "INSERT INTO identity.admin_sessions (account_id, token_hash) SELECT id, 'h1' FROM identity.admin_accounts WHERE email = 'owner@example.test'",
    );
    await appQuery(
      "UPDATE identity.admin_sessions SET ended_at = now(), end_reason = 'sign_out' WHERE token_hash = 'h1'",
    );
  });

  it.each([
    ['delete an account', 'DELETE FROM identity.admin_accounts'],
    ['delete a session', 'DELETE FROM identity.admin_sessions'],
    ['delete a backup code', 'DELETE FROM identity.admin_backup_codes'],
    ['delete a setup link', 'DELETE FROM identity.admin_setup_links'],
    ['delete a sign-in code', 'DELETE FROM identity.app_sign_in_codes'],
    ['delete a customer account', 'DELETE FROM identity.customer_accounts'],
    ['delete an app session', 'DELETE FROM identity.app_sessions'],
    ['delete a refresh token', 'DELETE FROM identity.app_refresh_tokens'],
    ['delete a signing key', 'DELETE FROM identity.app_signing_keys'],
    ['delete a restaurant user', 'DELETE FROM identity.merchant_accounts'],
    ['delete a restaurant device', 'DELETE FROM merchants.devices'],
    ['delete a sending number', 'DELETE FROM identity.otp_sender_numbers'],
    ['delete a sending session key', 'DELETE FROM identity.otp_sender_credentials'],
    ['delete an on-WhatsApp check', 'DELETE FROM identity.otp_whatsapp_numbers'],
    ['delete the daily counts of a sending number', 'DELETE FROM identity.otp_sender_daily_counts'],
  ])('refuse the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied/);
  });
});

describe('the sending numbers (architecture §8.3.3 items 10–11)', () => {
  it('refuse a disconnected number without its time, and an active one with it', async () => {
    await expect(
      appQuery(
        "INSERT INTO identity.otp_sender_numbers (phone_encrypted, phone_hash, status, paired_at) VALUES ('e', 'h', 'disconnected', now())",
      ),
    ).rejects.toThrow(/otp_sender_numbers_disconnected_at/);
    await expect(
      appQuery(
        "INSERT INTO identity.otp_sender_numbers (phone_encrypted, phone_hash, status, paired_at, disconnected_at) VALUES ('e', 'h', 'active', now(), now())",
      ),
    ).rejects.toThrow(/otp_sender_numbers_disconnected_at/);
  });

  it('refuse a state outside the list', async () => {
    await expect(
      appQuery(
        "INSERT INTO identity.otp_sender_numbers (phone_encrypted, phone_hash, status, paired_at) VALUES ('e', 'h', 'paused', now())",
      ),
    ).rejects.toThrow(/otp_sender_numbers_status_values/);
  });

  it('keep the time WhatsApp banned a number', async () => {
    await expect(
      appQuery(
        "INSERT INTO identity.otp_sender_numbers (phone_encrypted, phone_hash, status, paired_at) VALUES ('e', 'h', 'banned', now())",
      ),
    ).rejects.toThrow(/otp_sender_numbers_disconnected_at/);
    await appQuery(
      "INSERT INTO identity.otp_sender_numbers (phone_encrypted, phone_hash, status, paired_at, disconnected_at, warmup_started_at) VALUES ('e', 'h', 'banned', now(), now(), now())",
    );
  });

  it('refuse a warming number without its warm-up start, and an active one with it', async () => {
    await expect(
      appQuery(
        "INSERT INTO identity.otp_sender_numbers (phone_encrypted, phone_hash, status, paired_at) VALUES ('e', 'h', 'warming', now())",
      ),
    ).rejects.toThrow(/otp_sender_numbers_warmup/);
    await expect(
      appQuery(
        "INSERT INTO identity.otp_sender_numbers (phone_encrypted, phone_hash, status, paired_at, warmup_started_at) VALUES ('e', 'h', 'active', now(), now())",
      ),
    ).rejects.toThrow(/otp_sender_numbers_warmup/);
  });

  it('refuse a throttled number without its end and earlier state', async () => {
    const throttled = (columns: string, values: string) =>
      appQuery(
        `INSERT INTO identity.otp_sender_numbers (phone_encrypted, phone_hash, status, paired_at${columns}) VALUES ('e', 'h', 'throttled', now()${values})`,
      );
    await expect(throttled('', '')).rejects.toThrow(/otp_sender_numbers_throttled/);
    await expect(throttled(', throttled_until', ', now()')).rejects.toThrow(
      /otp_sender_numbers_throttled/,
    );
    await expect(
      throttled(', throttled_until, throttled_from', ", now(), 'standby'"),
    ).rejects.toThrow(/otp_sender_numbers_throttled/);
    await throttled(', throttled_until, throttled_from', ", now(), 'active'");
    await expect(
      appQuery(
        "INSERT INTO identity.otp_sender_numbers (phone_encrypted, phone_hash, status, paired_at, throttled_until, throttled_from) VALUES ('e', 'h', 'active', now(), now(), 'active')",
      ),
    ).rejects.toThrow(/otp_sender_numbers_throttled/);
  });
});

describe('the app sign-in tables (architecture §8.3.2, §15.1)', () => {
  const code = (phoneHash: string) =>
    `INSERT INTO identity.app_sign_in_codes (party, phone_hash, device_id, code_hash, expires_at) VALUES ('customer', '${phoneHash}', 'd1', 'c1', now())`;

  it('keep one open code per number', async () => {
    await appQuery(code('p1'));
    await expect(appQuery(code('p1'))).rejects.toThrow(/app_sign_in_codes_open_per_number/);
    await appQuery(
      "UPDATE identity.app_sign_in_codes SET ended_at = now(), end_reason = 'replaced' WHERE phone_hash = 'p1'",
    );
    await appQuery(code('p1'));
  });

  it('keep one active customer account per number', async () => {
    const account =
      "INSERT INTO identity.customer_accounts (phone_encrypted, phone_hash) VALUES ('e', 'p2')";
    await appQuery(account);
    await expect(appQuery(account)).rejects.toThrow(/customer_accounts_active_phone/);
  });

  it("free a closed account's number, and close only with its moment (D19)", async () => {
    const account =
      "INSERT INTO identity.customer_accounts (phone_encrypted, phone_hash) VALUES ('e', 'p4')";
    await appQuery(account);
    await expect(
      appQuery("UPDATE identity.customer_accounts SET status = 'closed' WHERE phone_hash = 'p4'"),
    ).rejects.toThrow(/customer_accounts_closed/);
    await appQuery(
      "UPDATE identity.customer_accounts SET status = 'closed', closed_at = now() WHERE phone_hash = 'p4'",
    );
    await appQuery(account);
  });

  it('refuse a party no app signs in with yet', async () => {
    await expect(appQuery(code('p3').replace("'customer'", "'courier'"))).rejects.toThrow(
      /app_sign_in_codes_party_values/,
    );
  });
});

describe('the cash desk tables (AP §9.10.3, §4.8)', () => {
  const azaz = "(SELECT id FROM geo.cities WHERE code = 'AZ')";
  const session = (accountId: string) =>
    `INSERT INTO cashdesk.drawer_sessions (city_id, admin_account_id, kind, opened_at) VALUES (${azaz}, '${accountId}', 'office', now()) RETURNING id`;

  it('keep one open office session per user, and a float of zero or more', async () => {
    const accountId = randomUUID();
    const { rows } = await appQuery(session(accountId));
    await expect(appQuery(session(accountId))).rejects.toThrow(/drawer_sessions_one_open/);
    await expect(
      appQuery(
        `INSERT INTO cashdesk.drawer_session_currencies (session_id, currency, opening_float) VALUES ('${rows[0].id}', 'TRY', -1)`,
      ),
    ).rejects.toThrow(/drawer_session_currencies_float/);
    await appQuery(
      `UPDATE cashdesk.drawer_sessions SET closed_at = now(), close_note = 'ok' WHERE id = '${rows[0].id}'`,
    );
    await appQuery(session(accountId));
    await expect(
      appQuery(`UPDATE cashdesk.drawer_sessions SET closed_at = NULL WHERE id = '${rows[0].id}'`),
    ).rejects.toThrow(/a closed drawer session is never changed/);
  });

  it('number receipts once per city, year and sequence', async () => {
    const { rows } = await appQuery(session(randomUUID()));
    const receipt = (number: string, sequence: number) =>
      `INSERT INTO cashdesk.receipts (city_id, year, sequence, number, type, session_id, admin_account_id, captain_id, captain_name, created_at) VALUES (${azaz}, 2099, ${sequence}, '${number}', 'captain_hand_in', '${rows[0].id}', '${randomUUID()}', '${randomUUID()}', 'كابتن', now())`;
    await appQuery(receipt('AZ-2099-000001', 1));
    await expect(appQuery(receipt('AZ-2099-000001b', 1))).rejects.toThrow(
      /receipts_city_year_sequence/,
    );
  });

  it("names exactly one party on a receipt, and a restaurant's line its base value", async () => {
    const { rows } = await appQuery(session(randomUUID()));
    const restaurantReceipt = (sequence: number, columns: string, values: string) =>
      `INSERT INTO cashdesk.receipts (city_id, year, sequence, number, type, session_id, admin_account_id, ${columns}, created_at) VALUES (${azaz}, 2098, ${sequence}, 'AZ-2098-${sequence}', 'merchant_settlement', '${rows[0].id}', '${randomUUID()}', ${values}, now()) RETURNING id`;
    const restaurant = 'restaurant_id, restaurant_name, due_before, due_currency';
    const { rows: issued } = await appQuery(
      restaurantReceipt(1, restaurant, `'${randomUUID()}', 'مطعم', 6000, 'TRY'`),
    );
    await expect(
      appQuery(
        restaurantReceipt(
          2,
          `captain_id, captain_name, ${restaurant}`,
          `'${randomUUID()}', 'كابتن', '${randomUUID()}', 'مطعم', 6000, 'TRY'`,
        ),
      ),
    ).rejects.toThrow(/receipts_party/);
    await expect(
      appQuery(restaurantReceipt(3, 'captain_id, captain_name', `'${randomUUID()}', 'كابتن'`)),
    ).rejects.toThrow(/receipts_party/);
    await expect(
      appQuery(
        restaurantReceipt(4, restaurant, `'${randomUUID()}', 'مطعم', 6000, 'TRY'`).replace(
          'merchant_settlement',
          'x',
        ),
      ),
    ).rejects.toThrow(/receipts_type_values/);
    // A customer's dues payment (slice 2.25a) names the customer alone.
    const customer = 'customer_id, customer_name, due_before, due_currency';
    const duesReceipt = (sequence: number, columns: string, values: string) =>
      restaurantReceipt(sequence, columns, values).replace(
        'merchant_settlement',
        'customer_dues_payment',
      );
    await appQuery(duesReceipt(5, customer, `'${randomUUID()}', 'زبون', 5000, 'TRY'`));
    await expect(
      appQuery(duesReceipt(6, restaurant, `'${randomUUID()}', 'مطعم', 6000, 'TRY'`)),
    ).rejects.toThrow(/receipts_party/);
    await expect(
      appQuery(
        restaurantReceipt(
          7,
          `customer_id, customer_name, ${restaurant}`,
          `'${randomUUID()}', 'زبون', '${randomUUID()}', 'مطعم', 6000, 'TRY'`,
        ),
      ),
    ).rejects.toThrow(/receipts_party/);
    const line = (values: string) =>
      `INSERT INTO cashdesk.receipt_lines (receipt_id, currency, expected, base_amount, amount, journal_id) VALUES ('${issued[0].id}', ${values}, '${randomUUID()}')`;
    await appQuery(line("'USD', NULL, 3000, 2"));
    await expect(appQuery(line("'TRY', NULL, NULL, 3000"))).rejects.toThrow(
      /receipt_lines_expected_or_base/,
    );
    await expect(appQuery(line("'EUR', 3000, 3000, 3000"))).rejects.toThrow(
      /receipt_lines_expected_or_base/,
    );
  });

  it('keeps one office and one field session open per user', async () => {
    const accountId = randomUUID();
    await appQuery(session(accountId));
    const field = session(accountId).replace("'office'", "'field'");
    await appQuery(field);
    await expect(appQuery(field)).rejects.toThrow(/drawer_sessions_one_open/);
    await expect(appQuery(session(randomUUID()).replace("'office'", "'safe'"))).rejects.toThrow(
      /drawer_sessions_kind_values/,
    );
  });

  it('names the visitor on a field visit receipt only, and a method at the office by default', async () => {
    const { rows } = await appQuery(session(randomUUID()));
    const restaurantReceipt = (sequence: number, columns: string, values: string) =>
      `INSERT INTO cashdesk.receipts (city_id, year, sequence, number, type, session_id, admin_account_id, restaurant_id, restaurant_name, due_before, due_currency${columns}, created_at) VALUES (${azaz}, 2097, ${sequence}, 'AZ-2097-${sequence}', 'merchant_settlement', '${rows[0].id}', '${randomUUID()}', '${randomUUID()}', 'مطعم', 6000, 'TRY'${values}, now()) RETURNING method`;
    const visitor = `, '${randomUUID()}', 'زائر'`;
    expect((await appQuery(restaurantReceipt(1, '', ''))).rows[0].method).toBe('office');
    await appQuery(
      restaurantReceipt(2, ', method, visitor_id, visitor_name', `, 'field'${visitor}`),
    );
    await expect(appQuery(restaurantReceipt(3, ', method', ", 'field'"))).rejects.toThrow(
      /receipts_visitor/,
    );
    await expect(
      appQuery(
        restaurantReceipt(
          7,
          ', method, visitor_id, visitor_name',
          `, 'field', '${randomUUID()}', ''`,
        ),
      ),
    ).rejects.toThrow(/receipts_visitor/);
    await expect(
      appQuery(restaurantReceipt(4, ', visitor_id, visitor_name', visitor)),
    ).rejects.toThrow(/receipts_visitor/);
    await expect(appQuery(restaurantReceipt(5, ', method', ", 'phone'"))).rejects.toThrow(
      /receipts_method_values/,
    );
    await expect(
      appQuery(
        `INSERT INTO cashdesk.receipts (city_id, year, sequence, number, type, session_id, admin_account_id, captain_id, captain_name, method, visitor_id, visitor_name, created_at) VALUES (${azaz}, 2097, 6, 'AZ-2097-6', 'captain_hand_in', '${rows[0].id}', '${randomUUID()}', '${randomUUID()}', 'كابتن', 'field'${visitor}, now())`,
      ),
    ).rejects.toThrow(/receipts_visitor/);
  });

  it('keeps a restaurant statement sums and one per restaurant and cutoff', async () => {
    const restaurant = randomUUID();
    const statement = (cutoff: string, totalDue: number) =>
      `INSERT INTO cashdesk.merchant_statements (city_id, restaurant_id, restaurant_name, cutoff, created_at, currency, orders, items_value, commission, discount_share, exceptions, week_total, previous_due, paid, earlier_unpaid, total_due, journal_ids) VALUES (${azaz}, '${restaurant}', 'مطعم', '${cutoff}', now(), 'TRY', 1, 40000, 6000, 0, 0, 6000, 1000, 1000, 0, ${totalDue}, '{}')`;
    await appQuery(statement('2099-01-03T03:00:00Z', 6000));
    await expect(appQuery(statement('2099-01-03T03:00:00Z', 6000))).rejects.toThrow(
      /merchant_statements_restaurant_cutoff/,
    );
    await expect(appQuery(statement('2099-01-10T03:00:00Z', 5000))).rejects.toThrow(
      /merchant_statements_sums/,
    );
  });

  it("keeps one customer report per order and a price report's fields together", async () => {
    const order = randomUUID();
    let next = 900_000;
    const ticket = (source: string, columns = '', values = '', type = 'missing_item') => {
      next += 1;
      return `INSERT INTO support.tickets (city_id, number, source, party, party_id, order_id, order_number, order_active, type_code, type_label, description, status, sla_kind, sla_due_at, opened_by, opened_at, updated_at, idempotency_key, request_hash${columns}) VALUES (${azaz}, ${next}, '${source}', 'customer', '${randomUUID()}', ${type === 'price_difference' ? 'NULL, NULL' : `'${order}', 10001`}, false, '${type}', 'نوع', '', 'new', 'resolution', now(), '${randomUUID()}', now(), now(), '${randomUUID()}', ''${values})`;
    };
    await appQuery(ticket('customer_report', ', photo_keys', `, '["tickets/photos/a.jpg"]'`));
    await expect(appQuery(ticket('customer_report'))).rejects.toThrow(/tickets_customer_report/);
    await appQuery(ticket('manual'));
    await expect(appQuery(ticket('price_report'))).rejects.toThrow(/tickets_app_sources/);
    await appQuery(
      ticket(
        'price_report',
        ', restaurant_id, shop_price, shop_price_currency',
        `, '${randomUUID()}', 1500, 'TRY'`,
        'price_difference',
      ),
    );
    await expect(
      appQuery(
        ticket(
          'price_report',
          ', restaurant_id, shop_price',
          `, '${randomUUID()}', 1500`,
          'price_difference',
        ),
      ),
    ).rejects.toThrow(/tickets_price_report/);
    await expect(
      appQuery(
        ticket(
          'price_report',
          ', restaurant_id, shop_price, shop_price_currency',
          `, '${randomUUID()}', 0, 'TRY'`,
          'price_difference',
        ),
      ),
    ).rejects.toThrow(/tickets_price_report/);
  });

  it("keeps the restaurant app's tickets the restaurant's and a data change's subject", async () => {
    let next = 950_000;
    const ticket = (
      source: string,
      party: string,
      withOrder: boolean,
      type: string,
      subject: string | null = null,
    ) => {
      next += 1;
      return `INSERT INTO support.tickets (city_id, number, source, party, party_id, order_id, order_number, order_active, type_code, type_label, description, status, sla_kind, sla_due_at, opened_by, opened_at, updated_at, idempotency_key, request_hash, request_subject) VALUES (${azaz}, ${next}, '${source}', '${party}', '${randomUUID()}', ${withOrder ? `'${randomUUID()}', 10001` : 'NULL, NULL'}, false, '${type}', 'نوع', '', 'new', 'resolution', now(), '${randomUUID()}', now(), now(), '${randomUUID()}', '', ${subject === null ? 'NULL' : `'${subject}'`})`;
    };
    await appQuery(ticket('merchant_report', 'restaurant', false, 'finance_inquiry'));
    await appQuery(ticket('merchant_report', 'restaurant', false, 'data_change', 'coverage'));
    await appQuery(ticket('order_problem', 'restaurant', true, 'captain_late'));
    await expect(
      appQuery(ticket('merchant_report', 'customer', false, 'finance_inquiry')),
    ).rejects.toThrow(/tickets_merchant_sources/);
    await expect(
      appQuery(ticket('order_problem', 'restaurant', false, 'captain_late')),
    ).rejects.toThrow(/tickets_merchant_sources/);
    await expect(
      appQuery(ticket('merchant_report', 'restaurant', false, 'finance_inquiry', 'coverage')),
    ).rejects.toThrow(/tickets_merchant_sources/);
    await expect(
      appQuery(ticket('merchant_report', 'restaurant', false, 'data_change', 'menu')),
    ).rejects.toThrow(/tickets_request_subject_values/);
  });

  it("keeps the captain app's tickets the captain's, a problem on its order", async () => {
    let next = 960_000;
    const ticket = (source: string, party: string, withOrder: boolean) => {
      next += 1;
      return `INSERT INTO support.tickets (city_id, number, source, party, party_id, order_id, order_number, order_active, type_code, type_label, description, status, sla_kind, sla_due_at, opened_by, opened_at, updated_at, idempotency_key, request_hash) VALUES (${azaz}, ${next}, '${source}', '${party}', '${randomUUID()}', ${withOrder ? `'${randomUUID()}', 10001` : 'NULL, NULL'}, false, 'other', 'نوع', '', 'new', 'resolution', now(), '${randomUUID()}', now(), now(), '${randomUUID()}', '')`;
    };
    await appQuery(ticket('captain_report', 'captain', false));
    await appQuery(ticket('captain_problem', 'captain', true));
    await expect(appQuery(ticket('captain_report', 'restaurant', false))).rejects.toThrow(
      /tickets_captain_sources/,
    );
    await expect(appQuery(ticket('captain_problem', 'captain', false))).rejects.toThrow(
      /tickets_captain_sources/,
    );
  });

  it.each([
    ['change a receipt', "UPDATE cashdesk.receipts SET captain_name = 'x'"],
    ['change a receipt line', 'UPDATE cashdesk.receipt_lines SET amount = 1'],
    ['change a receipt conversion', 'UPDATE cashdesk.receipt_conversions SET to_amount = 1'],
    ['change a statement', 'UPDATE cashdesk.statements SET paid = 1'],
    ['change a restaurant statement', 'UPDATE cashdesk.merchant_statements SET paid = 1'],
    [
      'change a restaurant statement line',
      'UPDATE cashdesk.merchant_statement_lines SET amount = 1',
    ],
    ['change a manual entry', "UPDATE cashdesk.manual_entries SET reason = 'x'"],
    ['delete a manual entry', 'DELETE FROM cashdesk.manual_entries'],
    ['delete a session', 'DELETE FROM cashdesk.drawer_sessions'],
    ['delete a receipt', 'DELETE FROM cashdesk.receipts'],
    ['change a ticket note', "UPDATE support.ticket_notes SET body = 'x'"],
    ['change a ticket number', 'UPDATE support.tickets SET number = 1'],
    ['change a ticket party', 'UPDATE support.tickets SET party_id = city_id'],
    ['change the dispute of a ticket', 'UPDATE support.tickets SET pickup_dispute_id = city_id'],
    ['change the restaurant of a ticket', 'UPDATE support.tickets SET restaurant_id = city_id'],
    ['delete a ticket', 'DELETE FROM support.tickets'],
    ['change the photos of a report', "UPDATE support.tickets SET photo_keys = '[]'"],
    ['change the items of a report', "UPDATE support.tickets SET reported_lines = '[]'"],
    ['change the shop price of a report', 'UPDATE support.tickets SET shop_price = 1'],
  ])('refuse the application role to %s', async (_, statement) => {
    await expect(appQuery(statement)).rejects.toThrow(/permission denied/);
  });
});
