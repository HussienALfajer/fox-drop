import { expect, test } from '@playwright/test';
import { fakeSession } from './session.js';

const cityId = '01900000-0000-7000-8000-0000000000c1';
const captainId = '01900000-0000-7000-8000-0000000000a1';
const sessionId = '01900000-0000-7000-8000-0000000000d1';
const receiptId = '01900000-0000-7000-8000-0000000000e1';
const cities = {
  cities: [{ id: cityId, code: 'AZ', name: 'أعزاز', timeZone: 'Asia/Damascus' }],
};

const drawer = {
  id: sessionId,
  cityId,
  adminAccountId: '01900000-0000-7000-8000-000000000001',
  adminName: 'أمين الصندوق',
  kind: 'office',
  openedAt: '2026-11-12T06:00:00.000Z',
  closedAt: null,
  closeNote: null,
  currencies: [
    { currency: 'TRY', openingFloat: '50000', expected: '50000', counted: null, variance: null },
  ],
};

const receipt = {
  id: receiptId,
  cityId,
  number: 'AZ-2026-000001',
  type: 'captain_hand_in',
  sessionId,
  cashierId: drawer.adminAccountId,
  cashierName: 'أمين الصندوق',
  captainId,
  captainName: 'سامر خالد الحسن',
  createdAt: '2026-11-12T07:00:00.000Z',
  conversions: [],
  lines: [{ currency: 'TRY', expected: '41000', amount: '40000', remaining: '1000' }],
};

// AP §9.10.3 «الصندوق»: open the drawer with a float, find a captain, hand
// in part of their custody, and open the receipt to print.
test('opens the drawer, records a hand-in and shows the receipt', async ({ page }) => {
  // The permission alone: a role that receives no alerts keeps the sound
  // banner off the page.
  await fakeSession(page, ['cash_desk.record']);
  await page.route('**/v1/admin/cities', (route) => route.fulfill({ json: cities }));
  let open = false;
  let opened: unknown = null;
  await page.route('**/v1/admin/cash-desk/sessions/current*', (route) =>
    route.fulfill({ json: { session: open ? drawer : null, field: null, currencies: ['TRY'] } }),
  );
  await page.route('**/v1/admin/cash-desk/sessions', (route) => {
    opened = route.request().postDataJSON();
    open = true;
    return route.fulfill({ status: 201, json: drawer });
  });
  await page.route('**/v1/admin/cash-desk/captains/search', (route) =>
    route.fulfill({
      json: { captains: [{ id: captainId, name: 'سامر خالد الحسن', status: 'active' }] },
    }),
  );
  await page.route(`**/v1/admin/cash-desk/captains/${captainId}`, (route) =>
    route.fulfill({
      json: {
        id: captainId,
        name: 'سامر خالد الحسن',
        status: 'active',
        usage: { amount: '41000', currency: 'TRY' },
        limit: { amount: '300000', currency: 'TRY' },
        closedDue: { amount: '41000', currency: 'TRY' },
        lastCutoff: '2026-11-12T03:00:00.000Z',
        currencies: [
          {
            currency: 'TRY',
            balance: '41000',
            closedDue: '41000',
            today: '0',
            balanceInBase: '41000',
          },
        ],
        handInGrace: null,
        closedDueBlocks: true,
      },
    }),
  );
  let handIn: { body: unknown; key: string | undefined } | null = null;
  await page.route('**/v1/admin/cash-desk/hand-ins', (route) => {
    handIn = {
      body: route.request().postDataJSON(),
      key: route.request().headers()['idempotency-key'],
    };
    return route.fulfill({ status: 201, json: { receipts: [receipt] } });
  });
  await page.route(`**/v1/admin/cash-desk/receipts/${receiptId}`, (route) =>
    route.fulfill({ json: receipt }),
  );
  await page.goto('/');

  await page.getByRole('link', { name: 'الصندوق' }).click();
  await page.getByLabel('المبلغ الافتتاحي (TRY)').fill('500');
  await page.getByRole('button', { name: 'فتح الصندوق' }).click();
  expect(opened).toEqual({
    cityId,
    kind: 'office',
    floats: [{ currency: 'TRY', amount: '50000' }],
  });

  await page.getByLabel('ابحث عن الكابتن بالاسم أو الرقم').fill('سامر');
  await page.getByRole('button', { name: 'سامر خالد الحسن' }).click();
  await page.getByLabel('المستلَم من الكابتن (TRY)').fill('400');
  await page.getByRole('button', { name: 'مراجعة' }).click();
  await expect(page.getByText('استلام')).toBeVisible();
  await page.getByRole('button', { name: 'تأكيد وإصدار الإيصال' }).click();
  await expect(page.getByRole('link', { name: 'صدر الإيصال AZ-2026-000001' })).toBeVisible();
  expect(handIn!.body).toEqual({ captainId, lines: [{ currency: 'TRY', amount: '40000' }] });
  expect(handIn!.key).toBeTruthy();

  await page.getByRole('link', { name: 'صدر الإيصال AZ-2026-000001' }).click();
  await expect(page.getByRole('heading', { name: 'إيصال AZ-2026-000001' })).toBeVisible();
  await expect(page.getByText('تسليم نقد')).toBeVisible();
  await expect(page.getByRole('button', { name: 'طباعة 80 مم' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'طباعة A4' })).toBeVisible();
});

// The size of each page of a PDF, in whole millimetres.
function pagesOf(pdf: Buffer) {
  const boxes = pdf.toString('latin1').matchAll(/\/MediaBox\s*\[0 0 ([\d.]+) ([\d.]+)\]/g);
  return [...boxes].map(([, width, height]) =>
    [width, height].map((points) => Math.round((Number(points) / 72) * 25.4)),
  );
}

// AP §9.10.3: «طباعة A4» prints on A4 whatever the browser's own paper is,
// and «طباعة 80 مم» on the printer's roll, whose length is the driver's.
test('prints a receipt on the paper of its button', async ({ page }) => {
  await fakeSession(page, ['cash_desk.record']);
  await page.route('**/v1/admin/cities', (route) => route.fulfill({ json: cities }));
  const lines = [
    { currency: 'TRY', expected: '1234500', amount: '1230000', remaining: '4500' },
    { currency: 'SYP', expected: '1250000000', amount: '600000000', remaining: '650000000' },
  ];
  await page.route(`**/v1/admin/cash-desk/receipts/${receiptId}`, (route) =>
    route.fulfill({ json: { ...receipt, lines } }),
  );
  await page.goto(`/cash-desk/receipts/${receiptId}`);

  await page.getByRole('button', { name: 'طباعة A4' }).click();
  await expect(page.getByRole('article')).toHaveClass(/paper-a4/);
  expect(pagesOf(await page.pdf({ preferCSSPageSize: true }))).toEqual([[210, 297]]);

  await page.getByRole('button', { name: 'طباعة 80 مم' }).click();
  await expect(page.getByRole('article')).toHaveClass(/paper-thermal/);
  const roll = { width: '80mm', height: '150mm' };
  expect(pagesOf(await page.pdf({ ...roll, preferCSSPageSize: true }))).toEqual([[80, 150]]);

  // A table wider than the roll loses its last column, «المتبقي», in print.
  await page.emulateMedia({ media: 'print' });
  const paper = await page.getByRole('article').boundingBox();
  const table = await page.getByRole('table').boundingBox();
  expect(table!.width).toBeLessThanOrEqual(paper!.width);
  // A row never splits between two pages.
  await expect(page.getByRole('row').last()).toHaveCSS('break-inside', 'avoid');
});

// AP §9.10.3 «زيارة ميدانية» (slice 2.19c): a field session opens with a
// zero float from a phone and closes on its count at the office.
test('opens a field session on a phone and closes it at the office', async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 812 });
  await fakeSession(page, ['cash_desk.record']);
  await page.route('**/v1/admin/cities', (route) => route.fulfill({ json: cities }));
  const field = {
    ...drawer,
    id: '01900000-0000-7000-8000-0000000000d2',
    kind: 'field',
    currencies: [
      { currency: 'TRY', openingFloat: '0', expected: '20000', counted: null, variance: null },
    ],
  };
  let open = false;
  const posted: unknown[] = [];
  await page.route('**/v1/admin/cash-desk/sessions/current*', (route) =>
    route.fulfill({ json: { session: null, field: open ? field : null, currencies: ['TRY'] } }),
  );
  await page.route('**/v1/admin/cash-desk/sessions', (route) => {
    posted.push(route.request().postDataJSON());
    open = true;
    return route.fulfill({ status: 201, json: field });
  });
  await page.route(`**/v1/admin/cash-desk/sessions/${field.id}/close`, (route) => {
    posted.push(route.request().postDataJSON());
    open = false;
    return route.fulfill({ json: { ...field, closedAt: '2026-11-12T12:00:00.000Z' } });
  });

  await page.goto('/cash-desk');
  await page.getByRole('button', { name: 'فتح جلسة ميدانية' }).click();
  await expect(page.getByRole('heading', { name: 'إقفال الجلسة الميدانية' })).toBeVisible();
  await page
    .getByRole('region', { name: 'الجلسة الميدانية' })
    .getByLabel('النقد المعدود (TRY)')
    .fill('200');
  await page.getByRole('button', { name: 'إقفال الجلسة الميدانية' }).click();
  await expect(page.getByRole('button', { name: 'فتح جلسة ميدانية' })).toBeVisible();
  expect(posted).toEqual([
    { cityId, kind: 'field', floats: [] },
    { counted: [{ currency: 'TRY', amount: '20000' }], note: null },
  ]);
  expect(await page.evaluate<number>('document.documentElement.scrollWidth')).toBeLessThanOrEqual(
    375,
  );
});

test('keeps the desk from a role that does not record at it', async ({ page }) => {
  await fakeSession(page, ['operations.read']);
  await page.goto('/cash-desk');
  await expect(page).toHaveURL(/\/$/);
  await expect(page.getByRole('link', { name: 'الصندوق' })).toHaveCount(0);
});
