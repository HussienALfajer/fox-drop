import 'reflect-metadata';
import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { admin, app, cashier, customerOrder, placedOrder } from './order-edits.fixture.js';

// CU §10.5 (slice D.22a): nothing is due on an order that ended before its
// pickup, so there is no change to bring. The order's total stays 280.00.
describe('what the customer would have paid with, once the order ended', () => {
  const paying = { payIn: 'TRY', payWith: '30000' };
  const shown = { amount: '30000', currency: 'TRY', change: '2000' };

  it.each([
    [
      'cancelled by operations',
      'cancelled',
      async (id: string) =>
        (await admin(['OPS'])).cancel(id, {
          cancellation: 'emergency',
          responsible: 'platform',
          foodPrepared: false,
          compensateCaptain: false,
          cash: null,
          reason: 'ملاحظة',
        }),
    ],
    [
      'cancelled by the customer',
      'cancelled',
      (id: string, customer: Record<string, string>) =>
        app.inject({
          method: 'POST',
          url: `/v1/customer/orders/${id}/cancel`,
          headers: { ...customer, 'idempotency-key': randomUUID() },
          payload: { reason: 'changed_mind', note: null },
        }),
    ],
    [
      'rejected by the restaurant',
      'rejected',
      async (id: string) =>
        app.inject({
          method: 'POST',
          url: `/v1/merchant/orders/${id}/reject`,
          headers: { ...(await cashier()), 'idempotency-key': randomUUID() },
          payload: { reason: 'too_busy', items: [], busyExtraMin: null, pauseMin: null },
        }),
    ],
  ])('is no longer shown on an order %s', async (_, status, end) => {
    const order = await placedOrder(undefined, paying);
    const ops = await admin(['OPS']);
    expect((await customerOrder(order.customer, order.id)).payWith).toEqual(shown);
    expect((await ops.detail(order.id)).customer.payWith).toEqual(shown);

    expect((await end(order.id, order.customer)).statusCode).toBe(200);
    const after = await customerOrder(order.customer, order.id);
    expect(after).toMatchObject({ status, payIn: 'TRY', payWith: null });
    expect((await ops.detail(order.id)).customer.payWith).toBeNull();
  });
});
