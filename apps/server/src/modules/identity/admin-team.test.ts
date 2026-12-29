import 'reflect-metadata';
import { randomBytes, randomUUID } from 'node:crypto';
import { Get, Module } from '@nestjs/common';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { Valkey } from 'iovalkey';
import { generate, generateSecret } from 'otplib';
import pg from 'pg';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { ApiModule } from '../../api.module.js';
import { createDatabase, type Database } from '../../database/database.js';
import { startTestDatabase, type TestDatabase } from '../../database/test-database.js';
import { RequirePermission } from '../../http/access.js';
import { createApiApp } from '../../http/create-api-app.js';
import { createOpenApiDocument } from '../../http/openapi.js';
import { AdminController, ROUTE_GROUPS } from '../../http/route-groups.js';
import { startTestValkey, type TestValkey } from '../../valkey/test-valkey.js';
import { adminRoles } from '../settings/index.js';
import { AdminSessionsService } from './admin-sessions.service.js';
import { AdminSetupService } from './admin-setup.service.js';
import { AdminSignInService } from './admin-sign-in.service.js';
import { AdminTeamService } from './admin-team.service.js';
import { type AdminPermission, adminPermissions } from './permissions.js';
import { ADMIN_SESSION_COOKIE } from './route-access.guard.js';
import { adminAccountRoles, adminAccounts } from './schema.js';
import { hashPassword, IdentitySecrets } from './secrets.js';

// Routes that exist only in this test: one that declares no access, and two
// that need a permission of OPS and of FIN, for the union of two roles.
@AdminController('test-access')
class AccessTestController {
  @Get('undeclared')
  undeclared() {
    return {};
  }

  @Get('operations')
  @RequirePermission('operations.manage')
  operations() {
    return {};
  }

  @Get('finance')
  @RequirePermission('finance.manage')
  finance() {
    return {};
  }
}

@Module({ imports: [ApiModule], controllers: [AccessTestController] })
class TestApiModule {}

let database: TestDatabase;
let cache: TestValkey;
let app: NestFastifyApplication;
let sql: pg.Pool;
let valkey: Valkey;
let db: Database;
let sessions: AdminSessionsService;
let setup: AdminSetupService;
let signIn: AdminSignInService;
let team: AdminTeamService;
let passwordHash: string;

const key = randomBytes(32);
const secrets = new IdentitySecrets(key);
const context = { ipAddress: '203.0.113.9', device: 'Firefox 140 on Windows' };
const password = 'correct horse battery';

beforeAll(async () => {
  [database, cache] = await Promise.all([startTestDatabase(), startTestValkey()]);
  process.env.DATABASE_URL = database.appUrl;
  process.env.VALKEY_URL = cache.url;
  process.env.IDENTITY_ENCRYPTION_KEY = key.toString('base64');
  sql = new pg.Pool({ connectionString: database.appUrl });
  valkey = new Valkey(cache.url);
  db = createDatabase(database.appUrl);
  app = await createApiApp(TestApiModule);
  await app.init();
  await app.getHttpAdapter().getInstance().ready();
  sessions = app.get(AdminSessionsService);
  setup = app.get(AdminSetupService);
  signIn = app.get(AdminSignInService);
  team = app.get(AdminTeamService);
  passwordHash = await hashPassword(password);
}, 300_000);

afterAll(async () => {
  await app?.close();
  valkey?.disconnect();
  await db?.pool.end();
  await sql?.end();
  await Promise.all([database?.stop(), cache?.stop()]);
});

beforeEach(async () => {
  await valkey.flushall();
});

let accounts = 0;
function newEmail(): string {
  accounts += 1;
  return `team${accounts}@example.test`;
}

// An account that has finished its setup, holding these roles.
async function activeUser(roles: string[]) {
  const secret = generateSecret();
  const email = newEmail();
  const [account] = await db.db
    .insert(adminAccounts)
    .values({
      name: `User ${accounts}`,
      email,
      status: 'active',
      passwordHash,
      totpSecretEncrypted: secrets.encrypt(secret),
    })
    .returning({ id: adminAccounts.id });
  await db.db
    .insert(adminAccountRoles)
    .values(roles.map((roleCode) => ({ accountId: account!.id, roleCode })));
  return { accountId: account!.id, email, secret };
}

async function signedIn(accountId: string, now = new Date()) {
  const { token, session } = await sessions.start(db.db, accountId, context, now);
  return { token, session, cookies: { [ADMIN_SESSION_COOKIE]: token } };
}

async function owner() {
  const user = await activeUser(['OWN']);
  return { ...user, ...(await signedIn(user.accountId)) };
}

function totpCode(secret: string, at: Date): Promise<string> {
  return generate({ secret, epoch: Math.floor(at.getTime() / 1000) });
}

async function auditEvents(targetId: string) {
  const { rows } = await sql.query(
    `SELECT action, actor_id, actor_role FROM audit.events WHERE target_id = $1 ORDER BY occurred_at, id`,
    [targetId],
  );
  return rows;
}

// AP §6.2–6.3 as the owner wrote them. Each role's permissions, OWN aside:
// OWN holds every permission.
const specifiedGrants: Record<string, AdminPermission[]> = {
  OPS: [
    'dashboard.read',
    'dashboard.manage',
    'operations.read',
    'operations.manage',
    'operations.compensate',
    'live_map.read',
    'live_map.manage',
    'order_history.read',
    'order_history.manage',
    'restaurants.read',
    'restaurants.manage',
    'restaurants.create',
    'restaurants.menus',
    'captains.read',
    'captains.manage',
    'customers.read',
    'customers.manage',
    'customers.compensate',
    'support.read',
    'support.manage',
    'marketing.read',
    'zones.read',
    'content.read',
    'reports.operations',
    'customers.reveal_phone',
    'emergency_stop.toggle',
    'dispatch.switch_mode',
    'restaurants.activate',
    'menus.edit_prices',
    'orders.handover_after_pickup',
    'orders.confirm_pickup',
    'orders.act_for_captain',
    'captains.release_device',
    'support.resolve_pickup_dispute',
    'menus.review_change_requests',
    'restaurants.owner_accounts',
    'customers.close_account',
    'customers.clear_strikes',
    'customers.block',
    'captains.suspend',
    'exports.phone_numbers',
    'sign_in.emergency_code',
    'customers.sign_out_everywhere',
  ],
  SUP: [
    'dashboard.read',
    'operations.read',
    'operations.compensate',
    'live_map.read',
    'order_history.read',
    'restaurants.read',
    'captains.read',
    'customers.read',
    'customers.compensate',
    'support.read',
    'support.manage',
    'content.faqs',
    'reports.support',
    'customers.reveal_phone',
    'customers.close_account',
    'customers.clear_strikes',
    'exports.phone_numbers',
    'customers.sign_out_everywhere',
  ],
  FIN: [
    'dashboard.read',
    'operations.read',
    'order_history.read',
    'order_history.financial_correction',
    'restaurants.statements',
    'captains.money',
    'customers.read',
    'customers.dues',
    'support.read',
    'support.resolve_pickup_dispute',
    'finance.read',
    'finance.manage',
    'marketing.read_costs',
    'zones.read',
    'reports.financial',
    'captains.cash_limit',
    'cash_desk.record',
    'captains.hand_in_grace',
    'ledger.manual_adjustment',
    'fx.edit_rates',
  ],
  DATA: ['restaurants.create', 'restaurants.menus', 'marketing.banners', 'content.categories'],
};

function grantsOf(role: string): string[] {
  return role === 'OWN' ? [...adminPermissions].sort() : [...specifiedGrants[role]!].sort();
}

describe('roles and permissions as data (AP §6.1–6.3)', () => {
  it('are the five roles, the listed permissions and the matrix of AP §6', async () => {
    const roles = await sql.query('SELECT code FROM identity.admin_roles ORDER BY code');
    expect(roles.rows.map((row) => row.code)).toEqual([...adminRoles].sort());
    const permissions = await sql.query(
      'SELECT code FROM identity.admin_permissions ORDER BY code',
    );
    expect(permissions.rows.map((row) => row.code)).toEqual([...adminPermissions].sort());
    expect(new Set(adminPermissions).size).toBe(adminPermissions.length);
    for (const role of adminRoles) {
      const grants = await sql.query(
        'SELECT permission_code FROM identity.admin_role_permissions WHERE role_code = $1 ORDER BY permission_code',
        [role],
      );
      expect(grants.rows.map((row) => row.permission_code)).toEqual(grantsOf(role));
    }
    expect((await team.roleMatrix()).map((row) => row.role).sort()).toEqual([...adminRoles].sort());
  });

  it('cannot be changed by the application role', async () => {
    for (const statement of [
      "INSERT INTO identity.admin_roles (code) VALUES ('X')",
      "UPDATE identity.admin_permissions SET code = code WHERE code = 'finance.read'",
      "INSERT INTO identity.admin_role_permissions VALUES ('DATA', 'finance.read')",
      "DELETE FROM identity.admin_role_permissions WHERE role_code = 'DATA'",
    ]) {
      await expect(sql.query(statement)).rejects.toThrow(/permission denied/);
    }
  });

  it('give a user with two roles the union of both (AP §6.1)', async () => {
    const user = await activeUser(['OPS', 'FIN']);
    const { session } = await signedIn(user.accountId);
    expect(session.roles).toEqual(['FIN', 'OPS']);
    expect(session.permissions).toEqual(
      [...new Set([...grantsOf('OPS'), ...grantsOf('FIN')])].sort(),
    );
  });
});

// What each route needs. A route missing here fails the matrix, so every new
// route declares its access in this test too (architecture §15.2). A settings
// route needs a session and one of the setting's Appendix A edit roles (owner
// decision 2026-11-05); the matrix calls them with dispatch.mode (OWN, OPS),
// and the list with any setting (OWN, OPS for dispatch.mode, FIN for the
// currencies). An app route needs the app's bearer token, which no admin has.
type Access =
  | 'public'
  | 'session'
  | 'app_session'
  | 'undeclared'
  | AdminPermission
  | { editRoles: string[] }
  | { anyOf: AdminPermission[] };
const settingRoles = { editRoles: ['OWN', 'OPS'] };
const routeAccess: Record<string, Access> = {
  'GET /v1/admin/status': 'public',
  'GET /v1/merchant/status': 'public',
  'GET /v1/captain/status': 'public',
  'GET /v1/customer/status': 'public',
  'GET /v1/merchant/contact': 'public',
  'GET /v1/captain/contact': 'public',
  'GET /v1/customer/contact': 'public',
  'GET /v1/merchant/content': 'public',
  'GET /v1/captain/content': 'public',
  'GET /v1/customer/content': 'public',
  'GET /v1/merchant/terms': 'public',
  'GET /v1/captain/terms': 'public',
  'GET /v1/customer/terms': 'public',
  'POST /v1/merchant/terms/accept': 'app_session',
  'POST /v1/captain/terms/accept': 'app_session',
  'POST /v1/customer/terms/accept': 'app_session',
  'GET /v1/customer/account-state': 'app_session',
  'POST /v1/customer/account/close-code': 'app_session',
  'POST /v1/customer/account/close': 'app_session',
  'POST /v1/admin/customers/search': 'customers.read',
  'GET /v1/admin/customers/{customerId}': 'customers.read',
  'POST /v1/admin/customers/{customerId}/block': 'customers.block',
  'POST /v1/admin/customers/{customerId}/unblock': 'customers.block',
  'POST /v1/admin/customers/{customerId}/trust': 'customers.manage',
  'POST /v1/admin/customers/{customerId}/notes': 'customers.read',
  'POST /v1/admin/customers/{customerId}/test-account': 'customers.test_account',
  'POST /v1/admin/customers/{customerId}/change-phone': 'customers.manage',
  'POST /v1/admin/customers/{customerId}/sign-out-everywhere': 'customers.sign_out_everywhere',
  'POST /v1/admin/customers/{customerId}/lift-device-block': 'customers.lift_device_block',
  'POST /v1/admin/customers/{customerId}/close': 'customers.close_account',
  'POST /v1/admin/customers/{customerId}/clear-strikes': 'customers.clear_strikes',
  'POST /v1/admin/customers/{customerId}/end-review-stop': 'customers.clear_strikes',
  'GET /v1/admin/content/terms': 'content.read',
  'POST /v1/admin/content/terms/{audience}': 'content.manage',
  'GET /v1/customer/platform': 'public',
  'GET /v1/merchant/platform': 'public',
  'GET /v1/captain/platform': 'public',
  'POST /v1/admin/uploads': {
    anyOf: [
      'restaurants.manage',
      'restaurants.create',
      'restaurants.menus',
      'content.categories',
      'marketing.banners',
      'captains.manage',
    ],
  },
  'GET /v1/admin/restaurants': { anyOf: ['restaurants.read', 'restaurants.menus'] },
  'GET /v1/admin/restaurants/{restaurantId}/images': {
    anyOf: ['restaurants.read', 'restaurants.menus'],
  },
  'PUT /v1/admin/restaurants/{restaurantId}/logo': {
    anyOf: ['restaurants.manage', 'restaurants.create'],
  },
  'PUT /v1/admin/restaurants/{restaurantId}/cover': {
    anyOf: ['restaurants.manage', 'restaurants.create'],
  },
  'PUT /v1/admin/restaurants/{restaurantId}/items/{itemId}/photo': 'restaurants.menus',
  'GET /v1/admin/restaurants/{restaurantId}/categories': {
    anyOf: ['restaurants.read', 'restaurants.manage', 'restaurants.create'],
  },
  'PUT /v1/admin/restaurants/{restaurantId}/categories': {
    anyOf: ['restaurants.manage', 'restaurants.create'],
  },
  'GET /v1/admin/restaurant-drafts': { anyOf: ['restaurants.read', 'restaurants.create'] },
  'GET /v1/admin/restaurant-drafts/choices': {
    anyOf: ['restaurants.read', 'restaurants.create'],
  },
  'GET /v1/admin/restaurant-drafts/{restaurantId}': {
    anyOf: ['restaurants.read', 'restaurants.create'],
  },
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/basics': 'restaurants.create',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/location': 'restaurants.create',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/operations': 'restaurants.create',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/commission': 'restaurants.commission',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/contract': 'restaurants.create',
  'POST /v1/admin/restaurant-drafts/{restaurantId}/contract/confirm': 'restaurants.manage',
  'GET /v1/admin/restaurant-drafts/{restaurantId}/menu': {
    anyOf: ['restaurants.read', 'restaurants.menus'],
  },
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/categories/{categoryId}':
    'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/items/{itemId}': 'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/category-order': 'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/categories/{categoryId}/item-order':
    'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/availability': 'restaurants.menus',
  'POST /v1/admin/restaurant-drafts/{restaurantId}/menu/bulk-price/preview': 'restaurants.menus',
  'POST /v1/admin/restaurant-drafts/{restaurantId}/menu/bulk-price': 'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/bulk-availability': 'restaurants.menus',
  'GET /v1/admin/restaurant-drafts/{restaurantId}/menu/import-template': 'restaurants.menus',
  'POST /v1/admin/restaurant-drafts/{restaurantId}/menu/import/dry-run': 'restaurants.menus',
  'POST /v1/admin/restaurant-drafts/{restaurantId}/menu/import': 'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/option-groups/{groupId}':
    'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/option-groups/{groupId}/options/{optionId}':
    'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/option-groups/{groupId}/option-order':
    'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/option-groups/{groupId}/items':
    'restaurants.menus',
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu/items/{itemId}/option-groups':
    'restaurants.menus',
  'GET /v1/admin/restaurant-drafts/{restaurantId}/checklist': {
    anyOf: ['restaurants.read', 'restaurants.create'],
  },
  'PUT /v1/admin/restaurant-drafts/{restaurantId}/menu-images-waiver':
    'restaurants.waive_menu_images',
  'POST /v1/admin/restaurant-drafts/{restaurantId}/test-mode': 'restaurants.activate',
  'POST /v1/admin/restaurant-drafts/{restaurantId}/activate': 'restaurants.activate',
  'GET /v1/admin/restaurants/{restaurantId}/accounts': {
    anyOf: ['restaurants.read', 'restaurants.owner_accounts'],
  },
  'POST /v1/admin/restaurants/{restaurantId}/accounts': 'restaurants.owner_accounts',
  'POST /v1/admin/restaurants/{restaurantId}/accounts/{accountId}/remove':
    'restaurants.owner_accounts',
  'GET /v1/admin/restaurants/{restaurantId}/devices': 'restaurants.read',
  'POST /v1/admin/restaurants/{restaurantId}/devices/sign-out': 'restaurants.owner_accounts',
  'GET /v1/customer/categories': 'public',
  'GET /v1/admin/content/categories': { anyOf: ['content.read', 'content.categories'] },
  'POST /v1/admin/content/categories': 'content.categories',
  'POST /v1/admin/content/categories/order': 'content.categories',
  'PUT /v1/admin/content/categories/{categoryId}': 'content.categories',
  'PUT /v1/admin/content/categories/{categoryId}/image': 'content.categories',
  'GET /v1/admin/restaurants/{restaurantId}/status': 'restaurants.read',
  'POST /v1/admin/restaurants/{restaurantId}/status/pause': 'restaurants.manage',
  'POST /v1/admin/restaurants/{restaurantId}/status/resume': 'restaurants.manage',
  'DELETE /v1/admin/restaurants/{restaurantId}/status/busy-mode': 'restaurants.manage',
  'PUT /v1/admin/restaurants/{restaurantId}/holiday-close': 'restaurants.manage',
  'DELETE /v1/admin/restaurants/{restaurantId}/holiday-close': 'restaurants.manage',
  'PUT /v1/admin/restaurants/{restaurantId}/max-active-orders': 'restaurants.manage',
  'PUT /v1/admin/restaurants/{restaurantId}/maximum-order': 'restaurants.manage',
  'PUT /v1/admin/restaurants/{restaurantId}/pickup-currencies': 'restaurants.manage',
  'GET /v1/admin/restaurants/{restaurantId}/account': 'restaurants.read',
  'POST /v1/admin/restaurants/{restaurantId}/suspend': 'restaurants.manage',
  'POST /v1/admin/restaurants/{restaurantId}/reactivate': 'restaurants.manage',
  'PUT /v1/admin/restaurants/{restaurantId}/visibility': 'restaurants.manage',
  'PUT /v1/admin/restaurants/{restaurantId}/sort-weight': 'restaurants.manage',
  'POST /v1/admin/restaurants/{restaurantId}/commission': 'restaurants.commission',
  'POST /v1/admin/restaurants/{restaurantId}/terminate': 'restaurants.terminate',
  'GET /v1/admin/restaurants/{restaurantId}/overview': 'restaurants.read',
  'GET /v1/admin/restaurants/{restaurantId}/orders': 'restaurants.read',
  'GET /v1/admin/restaurants/{restaurantId}/notes': 'restaurants.read',
  'POST /v1/admin/restaurants/{restaurantId}/notes': 'restaurants.read',
  'GET /v1/admin/restaurants/{restaurantId}/change-log': 'restaurants.read',
  'GET /v1/admin/audit-log': 'audit_log.read',
  'GET /v1/admin/menu-change-requests': 'menus.review_change_requests',
  'GET /v1/admin/menu-change-requests/{requestId}': 'menus.review_change_requests',
  'POST /v1/admin/menu-change-requests/{requestId}/approve': 'menus.review_change_requests',
  'POST /v1/admin/menu-change-requests/{requestId}/reject': 'menus.review_change_requests',
  'GET /v1/admin/restaurants/{restaurantId}/menu/customer-preview': {
    anyOf: ['restaurants.read', 'restaurants.menus'],
  },
  'GET /v1/admin/restaurants/{restaurantId}/menu/price-log': {
    anyOf: ['restaurants.read', 'restaurants.menus'],
  },
  'PUT /v1/admin/restaurants/{restaurantId}/profile/basics': 'restaurants.manage',
  'PUT /v1/admin/restaurants/{restaurantId}/profile/location': 'restaurants.manage',
  'PUT /v1/admin/restaurants/{restaurantId}/profile/operations': 'restaurants.manage',
  'POST /v1/admin/restaurant-list': 'restaurants.read',
  'POST /v1/admin/captain-list': { anyOf: ['captains.read', 'captains.money'] },
  'GET /v1/admin/captains/{captainId}/profile': { anyOf: ['captains.read', 'captains.money'] },
  'GET /v1/admin/captains/{captainId}/phone': 'captains.manage',
  'GET /v1/admin/captains/{captainId}/orders': { anyOf: ['captains.read', 'captains.money'] },
  'GET /v1/admin/captains/{captainId}/offers': { anyOf: ['captains.read', 'captains.money'] },
  'GET /v1/admin/captains/{captainId}/notes': { anyOf: ['captains.read', 'captains.money'] },
  'POST /v1/admin/captains/{captainId}/notes': { anyOf: ['captains.read', 'captains.money'] },
  'GET /v1/admin/captains/{captainId}/change-log': { anyOf: ['captains.read', 'captains.money'] },
  'POST /v1/admin/captains/{captainId}/message': 'captains.manage',
  'POST /v1/admin/captains/{captainId}/status': 'captains.suspend',
  'PUT /v1/admin/captains/{captainId}/cash-limit': 'captains.cash_limit',
  'GET /v1/admin/captains/{captainId}/violations': 'captains.read',
  'POST /v1/admin/captains/{captainId}/violations': 'captains.manage',
  'GET /v1/admin/emergency-stop': 'session',
  'POST /v1/admin/emergency-stop': 'emergency_stop.toggle',
  'POST /v1/admin/emergency-stop/resume': 'emergency_stop.toggle',
  'POST /v1/admin/search': 'session',
  'GET /v1/customer/emergency-stop': 'public',
  'GET /v1/merchant/emergency-stop': 'app_session',
  'GET /v1/captain/emergency-stop': 'app_session',
  'GET /v1/admin/content/reasons': 'content.read',
  'POST /v1/admin/content/reasons/{list}': 'content.manage',
  'PUT /v1/admin/content/reasons/{list}/{code}': 'content.manage',
  'POST /v1/admin/content/reasons/{list}/order': 'content.manage',
  'GET /v1/admin/content/faqs': { anyOf: ['content.read', 'content.faqs'] },
  'PUT /v1/admin/content/faqs/{audience}': 'content.faqs',
  'GET /v1/admin/content/canned-replies': {
    anyOf: ['content.read', 'content.faqs', 'support.read'],
  },
  'PUT /v1/admin/content/canned-replies': 'content.faqs',
  'GET /v1/admin/content/texts': 'content.read',
  'PUT /v1/admin/content/work-rules': 'content.manage',
  'PUT /v1/admin/content/contact': 'content.manage',
  'GET /v1/admin/content/notifications': 'content.read',
  'PUT /v1/admin/content/notifications/{key}': 'content.manage',
  'POST /v1/admin/auth/setup/totp': 'public',
  'POST /v1/admin/auth/setup/complete': 'public',
  'POST /v1/admin/auth/sign-in': 'public',
  'GET /v1/admin/auth/session': 'session',
  'GET /v1/admin/cities': 'session',
  'GET /v1/admin/cities/all': 'zones.read',
  'GET /v1/admin/cities/{cityId}': 'zones.read',
  'PUT /v1/admin/cities/{cityId}': 'zones.manage',
  'PUT /v1/admin/cities/{cityId}/currencies/{currency}': 'zones.manage',
  'PUT /v1/admin/cities/{cityId}/base-currency': 'zones.manage',
  'GET /v1/admin/cities/{cityId}/zones': 'zones.read',
  'PUT /v1/admin/cities/{cityId}/zones/{zoneId}': 'zones.manage',
  'GET /v1/admin/cities/{cityId}/office': 'zones.read',
  'PUT /v1/admin/cities/{cityId}/office': 'zones.manage',
  'GET /v1/admin/delivery-fees': 'zones.read',
  'PUT /v1/admin/delivery-fees': 'pricing.edit_pay_tables',
  'PUT /v1/admin/delivery-fees/restaurants/{restaurantId}': 'pricing.edit_pay_tables',
  'GET /v1/admin/delivery-fees/preview': 'zones.read',
  'GET /v1/admin/pay-tables': 'zones.read',
  'PUT /v1/admin/pay-tables': 'pricing.edit_pay_tables',
  'GET /v1/admin/pay-tables/preview': 'zones.read',
  'GET /v1/admin/alerts': 'session',
  'POST /v1/admin/alerts/{alertId}/acknowledge': 'session',
  'POST /v1/admin/realtime/token': 'session',
  'POST /v1/admin/auth/sign-out': 'session',
  'GET /v1/admin/team/users': 'admin_team.manage',
  'POST /v1/admin/team/users': 'admin_team.manage',
  'PUT /v1/admin/team/users/{accountId}/roles': 'admin_team.manage',
  'POST /v1/admin/team/users/{accountId}/disable': 'admin_team.manage',
  'POST /v1/admin/team/users/{accountId}/enable': 'admin_team.manage',
  'POST /v1/admin/team/users/{accountId}/sign-out': 'admin_team.manage',
  'POST /v1/admin/team/users/{accountId}/totp-reset': 'admin_team.manage',
  'POST /v1/admin/team/users/{accountId}/setup-link': 'admin_team.manage',
  'GET /v1/admin/team/roles': 'admin_team.manage',
  'GET /v1/admin/otp-sender-numbers': 'settings.read',
  'PUT /v1/admin/otp-sender-numbers/{numberId}/status': 'settings.manage',
  'POST /v1/admin/otp-sender-numbers/{numberId}/disable': 'settings.manage',
  'POST /v1/admin/emergency-sign-in-codes': 'sign_in.emergency_code',
  'GET /v1/admin/captains/{captainId}/device': 'captains.manage',
  'POST /v1/admin/captains/{captainId}/release-device': 'captains.manage',
  'GET /v1/admin/captain-applications': 'captains.read',
  'GET /v1/admin/captain-applications/{applicationId}': 'captains.read',
  'POST /v1/admin/captain-applications/{applicationId}/documents/{documentId}/review':
    'captains.manage',
  'PUT /v1/admin/captain-applications/{applicationId}/documents/{kind}': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/document-requests': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/notes': 'captains.manage',
  'PUT /v1/admin/captain-applications/{applicationId}/interview': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/training-passed': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/reject': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/waitlist': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/back-from-waitlist': 'captains.manage',
  'PUT /v1/admin/captain-applications/{applicationId}/kit': 'captains.manage',
  'PUT /v1/admin/captain-applications/{applicationId}/contract': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/activate': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/confirm-probation': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/terminate': 'captains.manage',
  'PUT /v1/admin/captain-applications/{applicationId}/offboarding/kit': 'captains.manage',
  'POST /v1/admin/captain-applications/{applicationId}/offboarding/close': 'captains.manage',
  'GET /v1/admin/captains/{captainId}/availability': 'captains.manage',
  'GET /v1/admin/ratings/restaurants/{restaurantId}': 'restaurants.read',
  'GET /v1/admin/ratings/captains': 'captains.read',
  'GET /v1/admin/ratings/captains/{captainId}': 'captains.read',
  'POST /v1/admin/captains/{captainId}/force-offline': 'captains.manage',
  'POST /v1/admin/captains/{captainId}/hand-in-grace': 'captains.hand_in_grace',
  'POST /v1/admin/captains/hand-in-grace': 'captains.bulk_hand_in_grace',
  'GET /v1/admin/live-map': 'live_map.read',
  'GET /v1/admin/peak-bonus': 'zones.read',
  'PUT /v1/admin/peak-bonus': 'pricing.edit_pay_tables',
  'GET /v1/admin/promo-codes': {
    anyOf: ['marketing.read', 'marketing.read_costs', 'marketing.manage'],
  },
  'POST /v1/admin/promo-codes': 'marketing.manage',
  'POST /v1/admin/promo-codes/batch': 'marketing.manage',
  'PUT /v1/admin/promo-codes/{codeId}': 'marketing.manage',
  'POST /v1/admin/promo-codes/{codeId}/pause': 'marketing.manage',
  'POST /v1/admin/promo-codes/{codeId}/resume': 'marketing.manage',
  'POST /v1/admin/promo-codes/{codeId}/extend': 'marketing.manage',
  'GET /v1/admin/promo-codes/{codeId}/report': {
    anyOf: ['marketing.read', 'marketing.read_costs', 'marketing.manage'],
  },
  'GET /v1/admin/home-sections': { anyOf: ['marketing.read', 'marketing.manage'] },
  'POST /v1/admin/home-sections': 'marketing.manage',
  'POST /v1/admin/home-sections/order': 'marketing.manage',
  'POST /v1/admin/home-sections/visibility': 'marketing.manage',
  'PUT /v1/admin/home-sections/{sectionId}': 'marketing.manage',
  'POST /v1/admin/home-sections/{sectionId}/remove': 'marketing.manage',
  'GET /v1/admin/banners': { anyOf: ['marketing.read', 'marketing.manage', 'marketing.banners'] },
  'POST /v1/admin/banners': 'marketing.banners',
  'PUT /v1/admin/banners/{bannerId}': 'marketing.banners',
  'POST /v1/admin/banners/order': 'marketing.banners',
  'POST /v1/admin/banners/{bannerId}/remove': 'marketing.banners',
  'GET /v1/admin/mass-pushes': { anyOf: ['marketing.read', 'marketing.manage'] },
  'GET /v1/admin/mass-pushes/audience': 'marketing.manage',
  'POST /v1/admin/mass-pushes': 'marketing.manage',
  'POST /v1/admin/mass-pushes/{massPushId}/cancel': 'marketing.manage',
  'GET /v1/admin/compensations': 'compensation.approve_above_cap',
  'POST /v1/admin/compensations/{compensationId}/approve': 'compensation.approve_above_cap',
  'POST /v1/admin/compensations/{compensationId}/reject': 'compensation.approve_above_cap',
  'GET /v1/admin/orders/{orderId}/compensations': 'operations.read',
  'POST /v1/admin/orders/{orderId}/compensations': 'operations.compensate',
  'GET /v1/admin/tickets': 'support.read',
  'GET /v1/admin/tickets/types': 'support.read',
  'GET /v1/admin/tickets/assignees': 'support.read',
  'POST /v1/admin/tickets/parties/search': 'support.manage',
  'POST /v1/admin/tickets': 'support.manage',
  'GET /v1/admin/tickets/{ticketId}': 'support.read',
  'POST /v1/admin/tickets/{ticketId}/notes': 'support.manage',
  'PUT /v1/admin/tickets/{ticketId}/assignee': 'support.manage',
  'PUT /v1/admin/tickets/{ticketId}/status': 'support.manage',
  'POST /v1/admin/tickets/{ticketId}/correction-preview': 'support.resolve_pickup_dispute',
  'POST /v1/admin/tickets/{ticketId}/money-preview': 'support.manage',
  'POST /v1/admin/tickets/{ticketId}/resolve': {
    anyOf: ['support.manage', 'support.resolve_pickup_dispute'],
  },
  'POST /v1/admin/tickets/{ticketId}/close': {
    anyOf: ['support.manage', 'support.resolve_pickup_dispute'],
  },
  'GET /v1/admin/orders/{orderId}/tickets': 'support.read',
  'POST /v1/admin/orders/{orderId}/tickets': 'support.manage',
  'POST /v1/admin/order-history': 'order_history.read',
  'POST /v1/admin/order-history/exports': 'order_history.read',
  'GET /v1/admin/orders/{orderId}/financial-corrections': 'order_history.read',
  'POST /v1/admin/orders/{orderId}/financial-corrections': 'order_history.financial_correction',
  'POST /v1/admin/cash-desk/captains/search': 'cash_desk.record',
  'GET /v1/admin/cash-desk/captains/{captainId}': 'cash_desk.record',
  'GET /v1/admin/cash-desk/sessions/current': 'cash_desk.record',
  'GET /v1/admin/cash-desk/sessions': 'cash_desk.record',
  'POST /v1/admin/cash-desk/sessions': 'cash_desk.record',
  'POST /v1/admin/cash-desk/sessions/{sessionId}/close': 'cash_desk.record',
  'POST /v1/admin/cash-desk/hand-ins': 'cash_desk.record',
  'GET /v1/admin/cash-desk/deposits': 'cash_desk.record',
  'POST /v1/admin/cash-desk/deposits': 'cash_desk.record',
  'GET /v1/admin/cash-desk/deposit-refunds': 'cash_desk.record',
  'POST /v1/admin/cash-desk/deposit-refunds': 'cash_desk.record',
  'PUT /v1/admin/cash-desk/deposits/{applicationId}/cash-limit': 'captains.cash_limit',
  'POST /v1/admin/cash-desk/conversions/quote': 'cash_desk.record',
  'GET /v1/admin/cash-desk/receipts/{receiptId}': 'cash_desk.record',
  'GET /v1/admin/cash-desk/balances': 'finance.read',
  'GET /v1/admin/exchange-rates': 'finance.read',
  'GET /v1/admin/exchange-rates/history': 'finance.read',
  'PUT /v1/admin/exchange-rates': 'fx.edit_rates',
  'GET /v1/admin/manual-entries': 'ledger.manual_adjustment',
  'POST /v1/admin/manual-entries': 'ledger.manual_adjustment',
  'POST /v1/admin/manual-entries/reversals': 'ledger.manual_adjustment',
  'POST /v1/admin/manual-entries/parties/search': 'ledger.manual_adjustment',
  'GET /v1/admin/manual-entries/account': 'ledger.manual_adjustment',
  'GET /v1/admin/cash-desk/settlements': 'cash_desk.record',
  'POST /v1/admin/cash-desk/settlements/preview': 'cash_desk.record',
  'POST /v1/admin/cash-desk/settlements': 'cash_desk.record',
  'GET /v1/admin/cash-desk/statements/{statementId}': 'cash_desk.record',
  'GET /v1/admin/cash-desk/restaurants': 'cash_desk.record',
  'GET /v1/admin/cash-desk/merchant-statements/{statementId}': 'cash_desk.record',
  'POST /v1/admin/cash-desk/restaurant-settlements/preview': 'cash_desk.record',
  'POST /v1/admin/cash-desk/restaurant-settlements': 'cash_desk.record',
  'GET /v1/admin/cash-desk/restaurant-receipts/{receiptId}': 'cash_desk.record',
  'GET /v1/admin/cash-desk/visitors': 'cash_desk.record',
  'POST /v1/admin/cash-desk/customer-dues/preview': 'cash_desk.record',
  'POST /v1/admin/cash-desk/customer-dues': 'cash_desk.record',
  'GET /v1/admin/cash-desk/customer-receipts/{receiptId}': 'cash_desk.record',
  'GET /v1/admin/cash-desk/customers/{customerId}/receipts': 'cash_desk.record',
  'GET /v1/admin/restaurant-statements/restaurants': 'restaurants.statements',
  'GET /v1/admin/restaurant-statements': 'restaurants.statements',
  'POST /v1/admin/restaurant-statements/exports': 'restaurants.statements',
  'GET /v1/admin/exports/{exportId}': {
    anyOf: [
      'restaurants.statements',
      'finance.read',
      'order_history.read',
      'reports.all',
      'reports.operations',
      'reports.support',
      'reports.financial',
    ],
  },
  'GET /v1/admin/reports/{report}': {
    anyOf: ['reports.all', 'reports.operations', 'reports.support', 'reports.financial'],
  },
  'POST /v1/admin/reports/{report}/exports': {
    anyOf: ['reports.all', 'reports.operations', 'reports.support', 'reports.financial'],
  },
  'GET /v1/admin/daily-report': 'finance.read',
  'GET /v1/admin/dashboard': 'dashboard.read',
  'POST /v1/admin/daily-report/exports': 'finance.read',
  'GET /v1/admin/cost-report': 'finance.read',
  'GET /v1/admin/lost-demand': { anyOf: ['reports.operations', 'reports.all'] },
  'POST /v1/admin/cost-report/exports': 'finance.read',
  'GET /v1/admin/settings': { editRoles: ['OWN', 'OPS', 'FIN'] },
  'GET /v1/admin/settings/dispatch-mode': 'session',
  'PUT /v1/admin/settings/{key}': settingRoles,
  'POST /v1/admin/settings/{key}/reset': settingRoles,
  'GET /v1/admin/settings/{key}/history': settingRoles,
  'POST /v1/customer/auth/code': 'public',
  'POST /v1/customer/auth/sign-in': 'public',
  'POST /v1/customer/auth/refresh': 'public',
  'GET /v1/customer/auth/session': 'app_session',
  'POST /v1/customer/auth/sign-out': 'app_session',
  'POST /v1/customer/auth/sign-out-everywhere': 'app_session',
  'GET /v1/customer/location': 'public',
  'POST /v1/customer/zone-votes': 'public',
  'GET /v1/customer/restaurants': 'public',
  'GET /v1/customer/search': 'public',
  'POST /v1/customer/restaurant-suggestions': 'public',
  'GET /v1/customer/favourites': 'app_session',
  'PUT /v1/customer/favourites/{restaurantId}': 'app_session',
  'DELETE /v1/customer/favourites/{restaurantId}': 'app_session',
  'GET /v1/customer/restaurants/{restaurantId}': 'public',
  'POST /v1/customer/quote': 'public',
  'POST /v1/customer/orders': 'app_session',
  'GET /v1/customer/orders': 'app_session',
  'GET /v1/customer/orders/active': 'app_session',
  'GET /v1/customer/orders/{orderId}': 'app_session',
  'GET /v1/customer/orders/{orderId}/route': 'app_session',
  'POST /v1/customer/orders/{orderId}/answer-ping': 'app_session',
  'POST /v1/customer/orders/{orderId}/captain-call': 'app_session',
  'POST /v1/customer/orders/{orderId}/cancel': 'app_session',
  'POST /v1/customer/orders/{orderId}/report': 'app_session',
  'POST /v1/customer/orders/{orderId}/rating': 'app_session',
  'POST /v1/customer/restaurants/{restaurantId}/price-report': 'app_session',
  'POST /v1/customer/uploads/report-photo': 'app_session',
  'POST /v1/customer/realtime/token': 'app_session',
  'GET /v1/customer/notifications': 'app_session',
  'POST /v1/customer/push-receipts': 'public',
  'GET /v1/customer/promo-codes': 'app_session',
  'PUT /v1/customer/push-token': 'app_session',
  'GET /v1/customer/profile': 'app_session',
  'PUT /v1/customer/profile': 'app_session',
  'GET /v1/customer/addresses': 'app_session',
  'POST /v1/customer/addresses': 'app_session',
  'PUT /v1/customer/addresses/{addressId}': 'app_session',
  'PUT /v1/customer/addresses/{addressId}/default': 'app_session',
  'DELETE /v1/customer/addresses/{addressId}': 'app_session',
  'POST /v1/merchant/auth/code': 'public',
  'POST /v1/merchant/auth/sign-in': 'public',
  'POST /v1/merchant/auth/windows-registration': 'public',
  'POST /v1/merchant/auth/portal/code': 'public',
  'POST /v1/merchant/auth/portal/sign-in': 'public',
  'GET /v1/merchant/auth/portal/session': 'app_session',
  'POST /v1/merchant/auth/portal/sign-out': 'app_session',
  'POST /v1/merchant/auth/refresh': 'public',
  'GET /v1/merchant/auth/session': 'app_session',
  'PUT /v1/merchant/auth/device': 'app_session',
  'GET /v1/merchant/staff': 'app_session',
  'POST /v1/merchant/staff': 'app_session',
  'POST /v1/merchant/staff/{accountId}/remove': 'app_session',
  'GET /v1/merchant/devices': 'app_session',
  'PUT /v1/merchant/devices/{deviceId}/name': 'app_session',
  'POST /v1/merchant/devices/{deviceId}/sign-out': 'app_session',
  'POST /v1/merchant/devices/windows-pairing': 'app_session',
  'GET /v1/merchant/portal-sessions': 'app_session',
  'POST /v1/merchant/portal-sessions/{sessionId}/sign-out': 'app_session',
  'PUT /v1/merchant/device': 'app_session',
  'PUT /v1/merchant/device/check': 'app_session',
  'POST /v1/merchant/auth/sign-out': 'app_session',
  'GET /v1/merchant/restaurant': 'app_session',
  'GET /v1/merchant/restaurant/status': 'app_session',
  'POST /v1/merchant/restaurant/status/pause': 'app_session',
  'POST /v1/merchant/restaurant/status/resume': 'app_session',
  'PUT /v1/merchant/restaurant/status/busy-mode': 'app_session',
  'GET /v1/merchant/restaurant/hours': 'app_session',
  'PUT /v1/merchant/restaurant/hours': 'app_session',
  'PUT /v1/merchant/restaurant/order-settings': 'app_session',
  'PUT /v1/merchant/restaurant/holiday-close': 'app_session',
  'DELETE /v1/merchant/restaurant/holiday-close': 'app_session',
  'GET /v1/merchant/settings/pickup-currencies': 'app_session',
  'PUT /v1/merchant/settings/pickup-currencies': 'app_session',
  'GET /v1/merchant/menu': 'app_session',
  'GET /v1/merchant/orders': 'app_session',
  'GET /v1/merchant/orders/history': 'app_session',
  'GET /v1/merchant/orders/{orderId}': 'app_session',
  'GET /v1/merchant/account': 'app_session',
  'GET /v1/merchant/account/overdue': 'app_session',
  'GET /v1/merchant/ratings': 'app_session',
  'GET /v1/merchant/figures': 'app_session',
  'GET /v1/merchant/statements': 'app_session',
  'GET /v1/merchant/statements/{statementId}': 'app_session',
  'GET /v1/merchant/receipts': 'app_session',
  'GET /v1/merchant/receipts/{receiptId}': 'app_session',
  'POST /v1/merchant/exports/report': 'app_session',
  'POST /v1/merchant/exports/order-history': 'app_session',
  'POST /v1/merchant/exports/statement': 'app_session',
  'GET /v1/merchant/exports/{exportId}': 'app_session',
  'POST /v1/merchant/orders/{orderId}/accept': 'app_session',
  'POST /v1/merchant/orders/{orderId}/ready': 'app_session',
  'PUT /v1/merchant/menu/availability': 'app_session',
  'PUT /v1/merchant/menu/items/{itemId}/price': 'app_session',
  'PUT /v1/merchant/menu/options/{optionId}/price': 'app_session',
  'PUT /v1/merchant/menu/items/{itemId}/hidden': 'app_session',
  'PUT /v1/merchant/menu/categories/{categoryId}/hidden': 'app_session',
  'PUT /v1/merchant/menu/categories/{categoryId}/window': 'app_session',
  'PUT /v1/merchant/menu/category-order': 'app_session',
  'PUT /v1/merchant/menu/categories/{categoryId}/item-order': 'app_session',
  'POST /v1/merchant/menu/bulk-price/preview': 'app_session',
  'POST /v1/merchant/menu/bulk-price': 'app_session',
  'GET /v1/merchant/menu/price-log': 'app_session',
  'GET /v1/merchant/menu/customer-preview': 'app_session',
  'PUT /v1/merchant/menu/requests/categories/{categoryId}': 'app_session',
  'PUT /v1/merchant/menu/requests/items/{itemId}': 'app_session',
  'PUT /v1/merchant/menu/requests/items/{itemId}/text': 'app_session',
  'PUT /v1/merchant/menu/requests/items/{itemId}/photo': 'app_session',
  'PUT /v1/merchant/menu/requests/option-groups/{groupId}': 'app_session',
  'POST /v1/merchant/menu/requests/{requestId}/withdraw': 'app_session',
  'POST /v1/merchant/uploads/item-photo': 'app_session',
  'POST /v1/merchant/realtime/token': 'app_session',
  'PUT /v1/merchant/push-token': 'app_session',
  'POST /v1/captain/auth/code': 'public',
  'POST /v1/captain/auth/sign-in': 'public',
  'POST /v1/captain/auth/refresh': 'public',
  'GET /v1/captain/auth/session': 'app_session',
  'POST /v1/captain/auth/sign-out': 'app_session',
  'GET /v1/captain/application': 'app_session',
  'GET /v1/captain/application/zones': 'app_session',
  'PUT /v1/captain/application/personal': 'app_session',
  'PUT /v1/captain/application/vehicle': 'app_session',
  'POST /v1/captain/application/documents/upload': 'app_session',
  'PUT /v1/captain/application/documents/{kind}': 'app_session',
  'POST /v1/captain/application/submit': 'app_session',
  'GET /v1/captain/availability': 'app_session',
  'POST /v1/captain/availability/online': 'app_session',
  'POST /v1/captain/availability/offline': 'app_session',
  'POST /v1/captain/availability/last-order': 'app_session',
  'GET /v1/captain/settings/carried-currencies': 'app_session',
  'PUT /v1/captain/settings/carried-currencies': 'app_session',
  'GET /v1/captain/settings/max-pickup-amount': 'app_session',
  'GET /v1/captain/peak-bonus': 'app_session',
  'GET /v1/captain/contract': 'app_session',
  'GET /v1/captain/documents': 'app_session',
  'POST /v1/captain/documents/upload': 'app_session',
  'PUT /v1/captain/documents/{kind}': 'app_session',
  'GET /v1/captain/custody': 'app_session',
  'GET /v1/captain/earnings': 'app_session',
  'GET /v1/captain/statements': 'app_session',
  'GET /v1/captain/statements/{statementId}': 'app_session',
  'PUT /v1/captain/settings/max-pickup-amount': 'app_session',
  'GET /v1/captain/device/check': 'app_session',
  'PUT /v1/captain/device/check': 'app_session',
  'POST /v1/captain/location': 'app_session',
  'GET /v1/captain/offers/current': 'app_session',
  'POST /v1/captain/realtime/token': 'app_session',
  'PUT /v1/captain/push-token': 'app_session',
  'POST /v1/captain/offers/{offerId}/accept': 'app_session',
  'POST /v1/captain/offers/{offerId}/decline': 'app_session',
  'GET /v1/captain/orders/active': 'app_session',
  'GET /v1/captain/orders/history': 'app_session',
  'POST /v1/captain/orders/{orderId}/arrive': 'app_session',
  'POST /v1/captain/orders/{orderId}/arrive-at-customer': 'app_session',
  'POST /v1/captain/orders/{orderId}/deliver': 'app_session',
  'POST /v1/admin/orders/{orderId}/record-arrival': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/change-time': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/no-answer/wait': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/item-report/close': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/accept': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/reject': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/cancel': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/cancel-preview': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/reassign': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/reassign-preview': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/outcome': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/outcome-preview': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/outcome-change': 'orders.change_outcome',
  'POST /v1/admin/orders/{orderId}/outcome-change-preview': 'orders.change_outcome',
  'POST /v1/admin/orders/{orderId}/resolve-shortfall': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/shortfall-preview': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/edit': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/edit-preview': 'operations.manage',
  'POST /v1/merchant/orders/{orderId}/acknowledge-edit': 'app_session',
  'POST /v1/merchant/orders/{orderId}/acknowledge-cancellation': 'app_session',
  'POST /v1/captain/orders/{orderId}/acknowledge-cancellation': 'app_session',
  'POST /v1/captain/orders/{orderId}/acknowledge-outcome': 'app_session',
  'POST /v1/captain/orders/{orderId}/acknowledge-withdrawal': 'app_session',
  'POST /v1/captain/orders/{orderId}/acknowledge-handover': 'app_session',
  'POST /v1/captain/orders/{orderId}/receive-handover': 'app_session',
  'POST /v1/captain/orders/{orderId}/cannot-complete': 'app_session',
  'POST /v1/captain/orders/{orderId}/cannot-complete/withdraw': 'app_session',
  'POST /v1/captain/orders/{orderId}/ping-customer': 'app_session',
  'POST /v1/captain/orders/{orderId}/customer-contact': 'app_session',
  'POST /v1/captain/orders/{orderId}/customer-not-answering': 'app_session',
  'POST /v1/captain/orders/{orderId}/emergency': 'app_session',
  'POST /v1/merchant/orders/{orderId}/reject': 'app_session',
  'POST /v1/merchant/orders/{orderId}/item-report': 'app_session',
  'POST /v1/merchant/orders/{orderId}/problem': 'app_session',
  'POST /v1/merchant/reports': 'app_session',
  'GET /v1/merchant/reports': 'app_session',
  'POST /v1/merchant/uploads/report-photo': 'app_session',
  'POST /v1/captain/uploads/report-photo': 'app_session',
  'POST /v1/captain/reports': 'app_session',
  'GET /v1/captain/reports': 'app_session',
  'GET /v1/captain/ratings': 'app_session',
  'GET /v1/captain/performance': 'app_session',
  'GET /v1/captain/profile': 'app_session',
  'GET /v1/captain/pay-table': 'app_session',
  'GET /v1/captain/pay-table/calculate': 'app_session',
  'POST /v1/captain/violations/{violationId}/appeal': 'app_session',
  'GET /v1/captain/orders/{orderId}/route': 'app_session',
  'POST /v1/captain/orders/{orderId}/problem': 'app_session',
  'POST /v1/merchant/orders/{orderId}/item-report/withdraw': 'app_session',
  'POST /v1/merchant/orders/{orderId}/captain-call': 'app_session',
  'POST /v1/admin/orders/{orderId}/resend-notification': {
    anyOf: ['operations.manage', 'operations.compensate'],
  },
  'POST /v1/admin/orders/{orderId}/record-delivery': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/outcome-payment': 'operations.manage',
  'POST /v1/captain/orders/{orderId}/outcome-payment': 'app_session',
  'POST /v1/captain/orders/{orderId}/pickup-request': 'app_session',
  'POST /v1/merchant/orders/{orderId}/pickup/confirm': 'app_session',
  'POST /v1/merchant/orders/{orderId}/pickup/dispute': 'app_session',
  'POST /v1/merchant/orders/{orderId}/pickup/incomplete': 'app_session',
  'POST /v1/admin/orders/{orderId}/confirm-pickup': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/assign': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/handover': 'operations.manage',
  'POST /v1/admin/orders/{orderId}/manual-dispatch': 'operations.manage',
  'GET /v1/admin/orders/{orderId}/captains': 'operations.manage',
  'GET /v1/admin/orders/{orderId}/offers': 'operations.read',
  'GET /v1/admin/orders': 'operations.read',
  'GET /v1/admin/orders/shortfalls': 'operations.read',
  'GET /v1/admin/orders/{orderId}': 'operations.read',
  'GET /v1/admin/test-access/undeclared': 'undeclared',
  'GET /v1/admin/test-access/operations': 'operations.manage',
  'GET /v1/admin/test-access/finance': 'finance.manage',
};

// Each call is valid, so only its access can refuse it: an account that does
// not exist, and dispatch.mode set to its default, which changes nothing.
function routes(cityId: string = randomUUID()): {
  method: string;
  path: string;
  url: string;
  payload: object;
}[] {
  const document = createOpenApiDocument(app);
  return Object.entries(document.paths).flatMap(([path, item]) =>
    (['get', 'put', 'post', 'delete', 'patch'] as const).flatMap((method) =>
      item[method]
        ? [
            {
              method: method.toUpperCase(),
              path,
              url:
                path.replace('{accountId}', randomUUID()).replace('{key}', 'dispatch.mode') +
                (path.startsWith('/v1/admin/settings') && method === 'get'
                  ? `?cityId=${cityId}`
                  : ''),
              payload: path.startsWith('/v1/admin/settings')
                ? { cityId, ...(method === 'put' && { value: 'manual' }) }
                : {},
            },
          ]
        : [],
    ),
  );
}

describe('every route with every role (architecture §15.2, AP §14 item 2)', () => {
  // It builds the whole OpenAPI document (about 2 s alone, more than 5 s
  // under the full parallel run of `pnpm verify`), so it has its own budget.
  it('declares its access in this test', { timeout: 30_000 }, () => {
    const found = routes().map((route) => `${route.method} ${route.path}`);
    expect(found.sort()).toEqual(Object.keys(routeAccess).sort());
    for (const route of found) {
      expect(ROUTE_GROUPS.some((group) => route.includes(`/v1/${group}/`))).toBe(true);
    }
  });

  // One test per caller, so each has its own time budget as routes are added
  // and a failure names the caller.
  const callers = [null, ...adminRoles.map((role) => [role]), ['OPS', 'FIN']].map((roles) => ({
    caller: roles?.join('+') ?? 'nobody',
    roles,
  }));

  it.each(callers)(
    'answers $caller 401 without a session, 403 without the permission, and lets the rest through',
    async ({ caller, roles }) => {
      const azaz: string = (await sql.query("SELECT id FROM geo.cities WHERE code = 'AZ'")).rows[0]
        .id;
      const outcomes: string[] = [];
      const expected: string[] = [];
      for (const route of routes(azaz)) {
        const access = routeAccess[`${route.method} ${route.path}`]!;
        // A fresh session per call, so a sign-out route ends only its own.
        const cookies = roles ? (await signedIn((await activeUser(roles)).accountId)).cookies : {};
        const response = await app.inject({
          method: route.method as 'GET',
          url: route.url,
          cookies,
          ...(route.method === 'GET' ? {} : { payload: route.payload }),
        });
        const permissions = (roles ?? []).flatMap(grantsOf);
        const want =
          access === 'public'
            ? 'through'
            : access === 'undeclared'
              ? '403'
              : !roles || access === 'app_session'
                ? '401'
                : typeof access === 'object'
                  ? (
                      'anyOf' in access
                        ? access.anyOf.some((permission) => permissions.includes(permission))
                        : roles.some((role) => access.editRoles.includes(role))
                    )
                    ? 'through'
                    : '403'
                  : access === 'session' || permissions.includes(access)
                    ? 'through'
                    : '403';
        const got =
          response.statusCode === 401 ? '401' : response.statusCode === 403 ? '403' : 'through';
        outcomes.push(`${caller} ${route.method} ${route.path}: ${got}`);
        expected.push(`${caller} ${route.method} ${route.path}: ${want}`);
      }
      expect(outcomes).toEqual(expected);
    },
    60_000,
  );
});

describe('the admin team (AP §5.2–5.3, §9.15)', () => {
  it('creates a user with a setup link that sets the password and TOTP', async () => {
    const own = await owner();
    const email = newEmail();
    const response = await app.inject({
      method: 'POST',
      url: '/v1/admin/team/users',
      cookies: own.cookies,
      payload: { name: 'Lina', email: email.toUpperCase(), roles: ['OPS', 'FIN'] },
    });
    expect(response.statusCode).toBe(201);
    const { accountId, setupToken } = response.json<{ accountId: string; setupToken: string }>();

    const now = new Date();
    const { secret } = await setup.startTotpEnrolment(setupToken, now);
    await setup.completeSetup(
      { token: setupToken, password, code: await totpCode(secret, now) },
      context,
      now,
    );
    const at = new Date(now.getTime() + 60_000);
    const { session } = await signIn.signIn(
      { login: email, password, code: await totpCode(secret, at) },
      context,
      at,
    );
    expect(session).toMatchObject({ accountId, roles: ['FIN', 'OPS'] });
    // Owner decision 2026-11-05: every role the actor held, sorted.
    expect(await auditEvents(accountId)).toEqual([
      { action: 'admin_account.create', actor_id: own.accountId, actor_role: 'OWN' },
      { action: 'admin_account.setup', actor_id: accountId, actor_role: 'FIN,OPS' },
    ]);

    const again = await app.inject({
      method: 'POST',
      url: '/v1/admin/team/users',
      cookies: own.cookies,
      payload: { name: 'Lina again', email, roles: ['SUP'] },
    });
    expect(again.statusCode).toBe(409);
    const noName = await app.inject({
      method: 'POST',
      url: '/v1/admin/team/users',
      cookies: own.cookies,
      payload: { name: 'Nobody', roles: ['SUP'] },
    });
    expect(noName.statusCode).toBe(400);
  });

  it('lists the users with their roles and open sessions', async () => {
    const own = await owner();
    const user = await activeUser(['SUP', 'DATA']);
    const { session } = await signedIn(user.accountId);
    const response = await app.inject({
      method: 'GET',
      url: '/v1/admin/team/users',
      cookies: own.cookies,
    });
    expect(response.statusCode).toBe(200);
    const listed = response
      .json<{ users: { id: string }[] }>()
      .users.find((row) => row.id === user.accountId);
    expect(listed).toMatchObject({
      email: user.email,
      roles: ['DATA', 'SUP'],
      status: 'active',
      totpEnrolled: true,
      lastSignInAt: session.signedInAt.toISOString(),
      openSessions: [{ id: session.id, ipAddress: context.ipAddress, userAgent: context.device }],
    });
  });

  it('changes roles, which apply at the next request', async () => {
    const own = await owner();
    const user = await activeUser(['SUP']);
    const { token } = await signedIn(user.accountId);
    await team.changeRoles(user.accountId, ['FIN', 'OPS'], own.session, context);
    expect(await sessions.authenticate(token)).toMatchObject({ roles: ['FIN', 'OPS'] });
    const { rows } = await sql.query(
      `SELECT role_code, revoked_at IS NOT NULL AS revoked FROM identity.admin_account_roles
        WHERE account_id = $1 ORDER BY role_code`,
      [user.accountId],
    );
    expect(rows).toEqual([
      { role_code: 'FIN', revoked: false },
      { role_code: 'OPS', revoked: false },
      { role_code: 'SUP', revoked: true },
    ]);
    const events = await sql.query(
      `SELECT changes FROM audit.events WHERE target_id = $1 AND action = 'admin_account.roles_change'`,
      [user.accountId],
    );
    expect(events.rows).toEqual([
      { changes: { roles: { before: ['SUP'], after: ['FIN', 'OPS'] } } },
    ]);
  });

  it('disables a user, ending their sessions at once, and enables them again', async () => {
    const own = await owner();
    const user = await activeUser(['OPS']);
    const { token } = await signedIn(user.accountId);
    const response = await app.inject({
      method: 'POST',
      url: `/v1/admin/team/users/${user.accountId}/disable`,
      cookies: own.cookies,
    });
    expect(response.statusCode).toBe(200);
    expect(await sessions.authenticate(token)).toBeNull();
    const ended = await sql.query(
      'SELECT end_reason FROM identity.admin_sessions WHERE account_id = $1',
      [user.accountId],
    );
    expect(ended.rows).toEqual([{ end_reason: 'account_disabled' }]);
    const at = new Date();
    await expect(
      signIn.signIn(
        { login: user.email, password, code: await totpCode(user.secret, at) },
        context,
        at,
      ),
    ).rejects.toMatchObject({ refusal: 'invalid' });

    await team.enable(user.accountId, own.session, context);
    const later = new Date(at.getTime() + 60_000);
    await expect(
      signIn.signIn(
        { login: user.email, password, code: await totpCode(user.secret, later) },
        context,
        later,
      ),
    ).resolves.toMatchObject({ session: { accountId: user.accountId } });
    expect((await auditEvents(user.accountId)).map((event) => event.action)).toEqual([
      'admin_account.disable',
      'admin_account.enable',
    ]);
  });

  it('forces a user out of every session', async () => {
    const own = await owner();
    const user = await activeUser(['FIN']);
    const first = await signedIn(user.accountId);
    const second = await signedIn(user.accountId);
    const response = await app.inject({
      method: 'POST',
      url: `/v1/admin/team/users/${user.accountId}/sign-out`,
      cookies: own.cookies,
    });
    expect(response.statusCode).toBe(200);
    expect(await sessions.authenticate(first.token)).toBeNull();
    expect(await sessions.authenticate(second.token)).toBeNull();
    const events = await sql.query(
      `SELECT changes FROM audit.events WHERE target_id = $1 AND action = 'admin_account.force_sign_out'`,
      [user.accountId],
    );
    expect(events.rows).toEqual([{ changes: { sessionsEnded: { before: null, after: 2 } } }]);
  });

  it('resets TOTP: the old codes stop, and the user enrols again with their password', async () => {
    const own = await owner();
    const user = await activeUser(['OPS']);
    const { token } = await signedIn(user.accountId);
    const response = await app.inject({
      method: 'POST',
      url: `/v1/admin/team/users/${user.accountId}/totp-reset`,
      cookies: own.cookies,
    });
    expect(response.statusCode).toBe(200);
    const { setupToken } = response.json<{ setupToken: string }>();
    expect(await sessions.authenticate(token)).toBeNull();

    const now = new Date();
    await expect(
      signIn.signIn(
        { login: user.email, password, code: await totpCode(user.secret, now) },
        context,
        now,
      ),
    ).rejects.toMatchObject({ refusal: 'invalid' });

    const { secret } = await setup.startTotpEnrolment(setupToken, now);
    const code = await totpCode(secret, now);
    await expect(
      setup.completeSetup({ token: setupToken, password: 'wrong password!', code }, context, now),
    ).rejects.toMatchObject({ refusal: 'password_invalid' });
    const failures = await sql.query(
      'SELECT failed_attempts FROM identity.admin_accounts WHERE id = $1',
      [user.accountId],
    );
    expect(failures.rows).toEqual([{ failed_attempts: 1 }]);

    const backupCodes = await setup.completeSetup(
      { token: setupToken, password, code },
      context,
      now,
    );
    expect(backupCodes).toHaveLength(10);
    const at = new Date(now.getTime() + 60_000);
    await expect(
      signIn.signIn({ login: user.email, password, code: await totpCode(secret, at) }, context, at),
    ).resolves.toMatchObject({ session: { accountId: user.accountId } });
    expect((await auditEvents(user.accountId)).map((event) => event.action)).toEqual([
      'admin_account.totp_reset',
      'admin_account.totp_enrol',
    ]);
  });

  it('revokes the unused backup codes at a TOTP reset', async () => {
    const own = await owner();
    const user = await activeUser(['OPS']);
    const now = new Date();
    // A real setup, so the account has backup codes.
    const { setupToken } = await team.resetTotp(user.accountId, own.session, context, now);
    const { secret } = await setup.startTotpEnrolment(setupToken, now);
    const [backupCode] = await setup.completeSetup(
      { token: setupToken, password, code: await totpCode(secret, now) },
      context,
      now,
    );
    await team.resetTotp(user.accountId, own.session, context, now);
    await expect(
      signIn.signIn({ login: user.email, password, code: backupCode! }, context, now),
    ).rejects.toMatchObject({ refusal: 'invalid' });
    const { rows } = await sql.query(
      `SELECT count(*)::int AS revoked FROM identity.admin_backup_codes
        WHERE account_id = $1 AND revoked_at IS NOT NULL`,
      [user.accountId],
    );
    expect(rows).toEqual([{ revoked: 10 }]);
  });

  // Owner decision 2026-11-05: the platform never has no active OWN.
  it('never leaves the platform without an active OWN, nor lets a user disable themselves', async () => {
    // Every other active OWN out of the way first, so this one is the last.
    await sql.query(
      `UPDATE identity.admin_accounts SET status = 'disabled'
        WHERE status = 'active' AND id IN (SELECT account_id FROM identity.admin_account_roles WHERE role_code = 'OWN')`,
    );
    const own = await owner();
    const self = (refusal: string) => expect.objectContaining({ refusal });
    await expect(team.disable(own.accountId, own.session, context)).rejects.toEqual(
      self('own_account'),
    );
    await expect(team.changeRoles(own.accountId, ['OPS'], own.session, context)).rejects.toEqual(
      self('last_owner'),
    );
    await expect(team.resetTotp(own.accountId, own.session, context)).rejects.toEqual(
      self('last_owner'),
    );

    const second = await owner();
    await team.changeRoles(own.accountId, ['OPS', 'OWN'], own.session, context);
    await team.disable(own.accountId, second.session, context);
    await expect(team.disable(second.accountId, second.session, context)).rejects.toEqual(
      self('own_account'),
    );
    const response = await app.inject({
      method: 'PUT',
      url: `/v1/admin/team/users/${second.accountId}/roles`,
      cookies: second.cookies,
      payload: { roles: ['FIN'] },
    });
    expect(response.statusCode).toBe(409);
    expect(response.json()).toMatchObject({ error: 'last_owner' });
  });

  it('answers 404 for an account that does not exist', async () => {
    const own = await owner();
    const response = await app.inject({
      method: 'POST',
      url: `/v1/admin/team/users/${randomUUID()}/sign-out`,
      cookies: own.cookies,
    });
    expect(response.statusCode).toBe(404);
  });

  it('lets only one of two OWNs disabling each other at once succeed', async () => {
    await sql.query(
      `UPDATE identity.admin_accounts SET status = 'disabled'
        WHERE status = 'active' AND id IN (SELECT account_id FROM identity.admin_account_roles WHERE role_code = 'OWN')`,
    );
    const first = await owner();
    const second = await owner();
    const results = await Promise.allSettled([
      team.disable(second.accountId, first.session, context),
      team.disable(first.accountId, second.session, context),
    ]);
    expect(results.filter((result) => result.status === 'fulfilled')).toHaveLength(1);
    const [refused] = results.filter((result) => result.status === 'rejected');
    // The loser is either the last OWN or no longer allowed to act.
    expect(['last_owner', 'actor_not_allowed']).toContain(
      (refused!.reason as { refusal: string }).refusal,
    );
    const { rows } = await sql.query(
      `SELECT count(*)::int AS owners FROM identity.admin_accounts a
         JOIN identity.admin_account_roles r ON r.account_id = a.id AND r.revoked_at IS NULL
        WHERE r.role_code = 'OWN' AND a.status = 'active'`,
    );
    expect(rows).toEqual([{ owners: 1 }]);
  });

  it('refuses an actor who lost admin_team.manage after the guard let them in', async () => {
    const own = await owner();
    const other = await owner();
    await team.changeRoles(own.accountId, ['OPS'], other.session, context);
    const user = await activeUser(['SUP']);
    await expect(team.forceSignOut(user.accountId, own.session, context)).rejects.toMatchObject({
      refusal: 'actor_not_allowed',
    });
  });

  it('reissues the setup link of a pending user, and a disable ends the open links', async () => {
    const own = await owner();
    const created = await team.create(
      { name: 'Sami', email: newEmail(), phone: '+963944000123', roles: ['DATA'] },
      own.session,
      context,
    );
    const reissued = await app.inject({
      method: 'POST',
      url: `/v1/admin/team/users/${created.accountId}/setup-link`,
      cookies: own.cookies,
    });
    expect(reissued.statusCode).toBe(200);
    const { setupToken } = reissued.json<{ setupToken: string }>();
    await expect(setup.startTotpEnrolment(created.setupToken)).rejects.toMatchObject({
      refusal: 'link_invalid',
    });

    await team.disable(created.accountId, own.session, context);
    await team.enable(created.accountId, own.session, context);
    const { rows } = await sql.query(
      'SELECT status, phone_encrypted FROM identity.admin_accounts WHERE id = $1',
      [created.accountId],
    );
    expect(rows[0].status).toBe('pending');
    expect(rows[0].phone_encrypted).not.toContain('944000123');
    await expect(setup.startTotpEnrolment(setupToken)).rejects.toMatchObject({
      refusal: 'link_invalid',
    });

    // The tokens are only in the answers, never stored or audited in clear.
    const stored = await sql.query(
      `SELECT (SELECT json_agg(l) FROM identity.admin_setup_links l WHERE l.account_id = $1)::text AS links,
              (SELECT json_agg(e) FROM audit.events e WHERE e.target_id = $1::text)::text AS events`,
      [created.accountId],
    );
    for (const token of [created.setupToken, setupToken]) {
      expect(stored.rows[0].links).not.toContain(token);
      expect(stored.rows[0].events).not.toContain(token);
    }
    expect(stored.rows[0].events).not.toContain('944000123');
    expect((await auditEvents(created.accountId)).map((event) => event.action)).toEqual([
      'admin_account.create',
      'admin_account.setup_link_reissue',
      'admin_account.disable',
      'admin_account.enable',
    ]);

    const active = await activeUser(['OPS']);
    await expect(
      team.reissueSetupLink(active.accountId, own.session, context),
    ).rejects.toMatchObject({ refusal: 'wrong_status' });
  });

  it('enables a disabled user back to the TOTP enrolment it was waiting for', async () => {
    const own = await owner();
    const user = await activeUser(['FIN']);
    await team.resetTotp(user.accountId, own.session, context);
    await team.disable(user.accountId, own.session, context);
    await team.enable(user.accountId, own.session, context);
    const { rows } = await sql.query('SELECT status FROM identity.admin_accounts WHERE id = $1', [
      user.accountId,
    ]);
    expect(rows).toEqual([{ status: 'totp_reset' }]);
  });

  it('locks the account after admin.login_max_attempts wrong passwords at a TOTP re-enrolment', async () => {
    const own = await owner();
    const user = await activeUser(['OPS']);
    const now = new Date();
    const { setupToken } = await team.resetTotp(user.accountId, own.session, context, now);
    const { secret } = await setup.startTotpEnrolment(setupToken, now);
    const code = await totpCode(secret, now);
    const wrong = { token: setupToken, password: 'wrong password!', code };
    for (const refusal of [
      'password_invalid',
      'password_invalid',
      'password_invalid',
      'password_invalid',
      'account_locked',
    ]) {
      await expect(setup.completeSetup(wrong, context, now)).rejects.toMatchObject({ refusal });
    }
    // Locked: the right password is refused too until the lockout ends.
    await expect(
      setup.completeSetup({ token: setupToken, password, code }, context, now),
    ).rejects.toMatchObject({ refusal: 'account_locked' });
    expect((await auditEvents(user.accountId)).map((event) => event.action)).toContain(
      'admin_account.lock',
    );
  });

  it('takes a setup link only for a pending account and a reset link only after a reset', async () => {
    const own = await owner();
    const created = await team.create(
      { name: 'Rami', email: newEmail(), phone: null, roles: ['SUP'] },
      own.session,
      context,
    );
    // A pending account's link cannot serve once its status no longer fits.
    await sql.query(
      `UPDATE identity.admin_setup_links SET purpose = 'totp_reset' WHERE account_id = $1`,
      [created.accountId],
    );
    await expect(setup.startTotpEnrolment(created.setupToken)).rejects.toMatchObject({
      refusal: 'link_invalid',
    });

    const user = await activeUser(['OPS']);
    const { setupToken } = await team.resetTotp(user.accountId, own.session, context);
    await sql.query(
      `UPDATE identity.admin_setup_links SET purpose = 'setup' WHERE account_id = $1`,
      [user.accountId],
    );
    await expect(setup.startTotpEnrolment(setupToken)).rejects.toMatchObject({
      refusal: 'link_invalid',
    });
  });
});
