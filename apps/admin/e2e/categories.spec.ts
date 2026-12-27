import { expect, type Page, test } from '@playwright/test';
import { fakeSession } from './session.js';

// AP §9.13 «التصنيفات», «الرسم في التطبيق» (slice D.18a): the panel chooses
// which of the customer app's drawings a category has.

const drawn = {
  id: '01900000-0000-7000-8000-0000000000e1',
  name: 'شاورما',
  imageKey: null,
  drawing: 'shawarma' as string | null,
  active: true,
};
const plain = {
  id: '01900000-0000-7000-8000-0000000000e2',
  name: 'مأكولات بحرية',
  imageKey: null,
  drawing: null as string | null,
  active: true,
};

// The categories page over a fake server that keeps what is saved, or
// refuses every save; `sent` holds the bodies of the saves.
async function open(
  page: Page,
  categories: (typeof drawn)[],
  { refusal, permission = 'content.categories' }: { refusal?: string; permission?: string } = {},
) {
  const sent: unknown[] = [];
  let kept = categories;
  await fakeSession(page, [permission]);
  await page.route('**/v1/admin/content/categories', (route) =>
    route.fulfill({ json: { categories: kept } }),
  );
  await page.route('**/v1/admin/content/categories/*', (route) => {
    const id = new URL(route.request().url()).pathname.split('/').at(-1);
    const body = route.request().postDataJSON();
    sent.push(body);
    if (refusal) {
      return route.fulfill({ status: 400, json: { statusCode: 400, error: refusal } });
    }
    kept = kept.map((entry) => (entry.id === id ? { ...entry, ...body } : entry));
    return route.fulfill({ json: kept.find((entry) => entry.id === id)! });
  });
  await page.goto('/categories');
  return sent;
}

const drawingOf = (page: Page, name: string) =>
  page.getByRole('region', { name }).getByLabel('الرسم في التطبيق');
const save = (page: Page, name: string) =>
  page.getByRole('region', { name }).getByRole('button', { name: 'حفظ', exact: true }).click();

test('shows the saved drawing, saves another and clears it', async ({ page }) => {
  const sent = await open(page, [drawn, plain]);
  const shawarma = drawingOf(page, 'شاورما');
  await expect(shawarma).toHaveValue('shawarma');
  await expect(drawingOf(page, 'مأكولات بحرية')).toHaveValue('');
  await expect(shawarma.locator('option')).toHaveText([
    'بلا رسم: تظهر الصورة المرفوعة',
    'شاورما',
    'برغر',
    'مشاوي',
    'بيتزا',
    'فلافل',
    'حلويات',
    'دجاج',
    'عصائر',
  ]);

  await shawarma.selectOption({ label: 'برغر' });
  await save(page, 'شاورما');
  await expect(page.getByRole('region', { name: 'شاورما' }).getByRole('status')).toHaveText('حُفظ');
  await expect(shawarma).toHaveValue('burger');

  await shawarma.selectOption({ label: 'بلا رسم: تظهر الصورة المرفوعة' });
  await save(page, 'شاورما');
  await expect.poll(() => sent.length).toBe(2);
  await expect(shawarma).toBeEnabled();
  await expect(shawarma).toHaveValue('');
  expect(sent).toEqual([
    { name: 'شاورما', active: true, drawing: 'burger' },
    { name: 'شاورما', active: true, drawing: null },
  ]);

  await page.reload();
  await expect(shawarma).toHaveValue('');
});

test('sends no drawing with an edit that did not change it', async ({ page }) => {
  // A drawing of a server newer than this page: kept, and never sent back.
  const sent = await open(page, [{ ...drawn, drawing: 'sushi' }]);
  const select = drawingOf(page, 'شاورما');
  await expect(select).toHaveValue('sushi');
  await expect(select.locator('option:checked')).toHaveText('رسم لا تعرفه هذه الصفحة');

  const row = page.getByRole('region', { name: 'شاورما' });
  await row.getByLabel('اسم التصنيف').fill('شاورما عربي');
  await save(page, 'شاورما');
  await expect(page.getByRole('region', { name: 'شاورما عربي' })).toBeVisible();
  await expect(drawingOf(page, 'شاورما عربي')).toHaveValue('sushi');
  await page.getByRole('button', { name: 'حذف', exact: true }).click();
  await expect(page.getByText('(محذوف)')).toBeVisible();
  expect(sent).toEqual([
    { name: 'شاورما عربي', active: true },
    { name: 'شاورما عربي', active: false },
  ]);
});

test('says why a drawing was refused and keeps the choice', async ({ page }) => {
  await open(page, [drawn], { refusal: 'invalid_value' });
  await drawingOf(page, 'شاورما').selectOption({ label: 'عصائر' });
  await save(page, 'شاورما');
  await expect(page.getByRole('region', { name: 'شاورما' }).getByRole('alert')).toContainText(
    'والرسم من القائمة',
  );
  await expect(drawingOf(page, 'شاورما')).toHaveValue('juice');
});

test('gives OPS the names without the choice', async ({ page }) => {
  await open(page, [drawn], { permission: 'content.read' });
  await expect(page.getByRole('heading', { name: 'شاورما' })).toBeVisible();
  await expect(page.getByLabel('الرسم في التطبيق')).toHaveCount(0);
});
