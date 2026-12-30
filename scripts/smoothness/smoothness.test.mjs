import assert from 'node:assert/strict';
import { test } from 'node:test';

import { answers, quoteOf, takes } from './answers.mjs';
import { stats, table } from './frames.mjs';
import { guarded } from './phone.mjs';
import { answerServer } from './server.mjs';

const frames = (count, build, raster) => Array.from({ length: count }, () => ({ build, raster }));

test('a frame is late by its build or by its raster', () => {
  const { share, result } = stats([...frames(90, 3, 4), ...frames(5, 9, 4), ...frames(5, 3, 9)]);
  assert.equal(share, 10);
  assert.equal(result, '**hitches**');
});

test('the results are those of the study', () => {
  assert.equal(stats(frames(100, 3, 4)).result, 'smooth');
  assert.equal(stats([...frames(99, 3, 4), ...frames(1, 3, 20)]).result, 'one slow frame');
  assert.equal(stats([...frames(965, 3, 4), ...frames(35, 3, 9)]).result, '**hitches**');
  assert.equal(stats(frames(39, 9, 9)).result, 'too few frames to judge');
  assert.equal(stats([]).result, 'too few frames to judge');
  assert.match(
    table([['cart/open', frames(100, 3, 4)]]),
    /\| `cart\/open` \| 100 \| 3\.0 \/ 3\.0 \| 4\.0 \/ 4\.0 \| 0\.0% \| smooth \|$/,
  );
});

test('the phone checks which app is in front before each press', () => {
  const line = guarded('input tap 1 2; sleep 0.5; input swipe 1 2 3 4');
  assert.match(line, /g; input tap 1 2; sleep 0\.5; g; input swipe 1 2 3 4$/);
});

test('the made-up quote follows the lines that were sent', async () => {
  const server = await answerServer();
  server.answer(answers());
  const ask = async (quantity) => {
    const response = await fetch(`http://127.0.0.1:${server.port}/v1/customer/quote`, {
      method: 'POST',
      body: JSON.stringify({
        restaurantId: 'r',
        lines: [{ itemId: 'i', quantity, knownUnitPrice: '20000' }],
      }),
    });
    const { money, freeDelivery } = await response.json();
    return [money.itemsValue, money.deliveryFee, money.total, freeDelivery.missing];
  };
  try {
    assert.deepEqual(await ask(1), ['20000', '1500', '21500', '40000']);
    assert.deepEqual(await ask(3), ['60000', '0', '60000', '0']);
  } finally {
    await server.close();
  }
});

test('the made-up quote can say that the last line is gone', () => {
  const line = { itemId: 'i', quantity: 1, knownUnitPrice: '20000' };
  const { money, lines, problems } = quoteOf(
    { restaurantId: 'r', lines: [line, line] },
    { lastGone: true },
  );
  assert.equal(money.itemsValue, '20000');
  assert.deepEqual(
    lines.map(({ lineTotal }) => lineTotal),
    ['20000', null],
  );
  assert.deepEqual(
    problems.map(({ code, line: at }) => [code, at]),
    [['item_unavailable', 1]],
  );
});

test('the made-up quote suggests one code, takes it, and refuses another', () => {
  const sent = {
    restaurantId: 'r',
    lines: [{ itemId: 'i', quantity: 1, knownUnitPrice: '20000' }],
  };
  assert.equal(quoteOf(sent).suggestedCode.code, 'FOX20');
  const taken = quoteOf({ ...sent, code: 'FOX20' });
  assert.deepEqual(
    [taken.promoCode.discount, taken.money.discount, taken.money.total],
    ['4000', '4000', '17500'],
  );
  assert.equal(taken.suggestedCode, null);
  const { problems, promoCode } = quoteOf({ ...sent, code: 'FOX99' });
  assert.deepEqual([problems[0].refusal, promoCode], ['unknown_code', null]);
});

test('an order that is sent is taken here, and read as it was taken', async () => {
  const server = await answerServer();
  server.answer(answers({ extra: takes }));
  const at = `http://127.0.0.1:${server.port}/v1/customer/orders`;
  try {
    const { order } = await (await fetch(at, { method: 'POST', body: '{}' })).json();
    assert.equal(order.status, 'placed');
    const read = await (await fetch(`${at}/${order.id}`)).json();
    assert.equal(read.order.id, order.id);
    assert.equal((await fetch(`${at}/${order.id}/cancel`, { method: 'POST' })).status, 503);
  } finally {
    await server.close();
  }
});

test('nothing is written on the server', () => {
  const rules = answers();
  const first = (method, url) =>
    rules.find((rule) => rule.path.test(url) && (!rule.method || rule.method.includes(method)));
  for (const [method, url] of [
    ['POST', '/v1/customer/orders'],
    ['POST', '/v1/customer/orders/1/cancel'],
    ['PUT', '/v1/customer/profile'],
    ['DELETE', '/v1/customer/addresses/1'],
    ['POST', '/v1/customer/account/close'],
    ['POST', '/v1/customer/auth/sign-out'],
    ['POST', '/v1/customer/auth/sign-out-everywhere'],
  ])
    assert.equal(first(method, url)?.refuse, true, `${method} ${url}`);
  assert.equal(first('POST', '/v1/customer/auth/refresh').refuse, undefined);
});
