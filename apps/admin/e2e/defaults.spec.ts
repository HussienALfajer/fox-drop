import { expect, type Page, test } from '@playwright/test';
import { fakeSession } from './session.js';

const cityId = '01900000-0000-7000-8000-0000000000c1';
const city = { id: cityId, code: 'AZ', name: 'أعزاز', timeZone: 'Asia/Damascus' };

const minimum = {
  key: 'merchant.default_min_order',
  template: 'merchant.default_min_order',
  parameter: null,
  group: 'restaurants',
  type: 'money',
  unit: null,
  scope: 'city',
  cityId,
  editRoles: ['OWN'],
  reasonRequired: true,
  beforeLaunch: true,
  default: null,
  value: null,
  isDefault: true,
};

// The city with TRY as its base, which money is typed in.
async function fakeCity(page: Page) {
  await page.route('**/v1/admin/cities', (route) => route.fulfill({ json: { cities: [city] } }));
  await page.route(`**/v1/admin/cities/${cityId}`, (route) =>
    route.fulfill({
      json: {
        city: { ...city, status: 'active' },
        currencies: [
          {
            code: 'TRY',
            name: 'ليرة تركية',
            symbol: '₺',
            displayOrder: 1,
            enabled: true,
            isBase: true,
          },
        ],
        otherCurrencies: [],
        baseLocked: false,
      },
    }),
  );
}

// AP §9.12.4 «الإعدادات الافتراضية» (slice 2.37c): OWN enters the default
// minimum order in the city's base currency, with the reason a money
// setting needs.
test('sets the default minimum order in the base currency', async ({ page }) => {
  await fakeSession(page, ['zones.read', 'settings.manage']);
  await fakeCity(page);
  await page.route('**/v1/admin/settings?*', (route) =>
    route.fulfill({ json: { settings: [minimum] } }),
  );
  const sent: unknown[] = [];
  await page.route('**/v1/admin/settings/merchant.default_min_order', (route) => {
    sent.push(route.request().postDataJSON());
    if (sent.length === 1) {
      return route.fulfill({ status: 400, json: { statusCode: 400, error: 'reason_required' } });
    }
    return route.fulfill({ json: { ...minimum, value: { amountMinor: 15000, currency: 'TRY' } } });
  });
  await page.goto('/');

  await page.getByRole('link', { name: 'الإعدادات الافتراضية' }).click();
  await expect(
    page.getByText('الحد الأدنى للطلب الافتراضي: لم تُحدَّد بعد (القيمة الافتراضية)'),
  ).toBeVisible();
  const form = page.getByRole('form', { name: 'الحد الأدنى للطلب الافتراضي' });
  await form.getByLabel('الحد الأدنى للطلب الافتراضي').fill('150');
  await form.getByRole('button').click();
  await expect(form.getByRole('alert')).toHaveText('اكتب السبب: هذا الإعداد يؤثر في المال.');
  await form.getByLabel('السبب').fill('قبل الإطلاق');
  await form.getByRole('button').click();
  await expect(form.getByRole('status')).toHaveText('حُفظ. يسري الآن.');
  expect(sent[1]).toEqual({
    cityId,
    value: { amountMinor: 15000, currency: 'TRY' },
    reason: 'قبل الإطلاق',
  });
});

// The platform's maximum order (slice D.20a; AP D29, §9.12.4): set, then 0,
// which is no maximum here and in «الإعدادات».
test('sets the maximum order, and 0 is no maximum on both settings pages', async ({ page }) => {
  await fakeSession(page, ['zones.read', 'settings.read', 'settings.manage']);
  await fakeCity(page);
  let current: Record<string, unknown> = {
    ...minimum,
    key: 'order.max_items_value',
    template: 'order.max_items_value',
    group: 'timers_limits',
  };
  await page.route('**/v1/admin/settings?*', (route) =>
    route.fulfill({ json: { settings: [current] } }),
  );
  const sent: unknown[] = [];
  await page.route('**/v1/admin/settings/order.max_items_value', (route) => {
    const body = route.request().postDataJSON() as { value: unknown };
    sent.push(body.value);
    current = { ...current, value: body.value, isDefault: false };
    return route.fulfill({ json: current });
  });
  await page.goto('/');

  await page.getByRole('link', { name: 'الإعدادات الافتراضية' }).click();
  const form = page.getByRole('form', { name: 'الحد الأعلى للطلب' });
  await expect(form.getByText('0 يعني بلا حد أعلى.')).toBeVisible();
  for (const [typed, shown] of [
    ['5000', 'الحد الأعلى للطلب: 5000.00 TRY'],
    ['0', 'الحد الأعلى للطلب: بلا حد أعلى'],
  ] as const) {
    await form.getByLabel('الحد الأعلى للطلب').fill(typed);
    await form.getByLabel('السبب').fill('حد جديد');
    await form.getByRole('button').click();
    await expect(form.getByText(shown, { exact: true })).toBeVisible();
  }
  expect(sent).toEqual([
    { amountMinor: 500_000, currency: 'TRY' },
    { amountMinor: 0, currency: null },
  ]);

  // The menu opens every group on the home page only.
  await page.goto('/');
  await page.getByRole('link', { name: 'الإعدادات', exact: true }).click();
  const general = page.getByRole('form', { name: 'الحد الأعلى لقيمة الطلب' });
  await expect(general).toContainText('القيمة الحالية: بلا حد أعلى');
  await expect(general.getByLabel('القيمة')).toHaveValue('0');
});
