import { describe, expect, it, vi } from 'vitest';

vi.mock('./api.js', () => ({ api: {} }));
vi.mock('./session.js', () => ({ can: () => false }));

const { maxActiveOrders, maximumNow, pauseBody, stateKey } = await import('./restaurant-status.js');

// AP D29, §9.6.4: the maximum order in force and where it comes from.
describe('maximumNow', () => {
  const lira = (amount: string) => ({ amount, currency: 'TRY' });
  const now = (
    own: object | null,
    platform: object | null,
    minimum: object | null = lira('10000'),
    base: string | null = 'TRY',
  ) =>
    maximumNow({
      maximumOrder: { own, platform },
      minimumOrder: minimum,
      pickupBaseCurrency: base === null ? null : { currency: base, name: base },
    } as never);
  const plain = { otherCurrency: null, belowMinimum: null };

  it('holds the restaurant’s own value over the platform’s, or none', () => {
    expect(now(lira('50000'), lira('20000'))).toEqual({
      source: 'own',
      money: lira('50000'),
      ...plain,
    });
    expect(now(null, lira('20000'))).toEqual({
      source: 'platform',
      money: lira('20000'),
      ...plain,
    });
    expect(now(null, null)).toEqual({ source: 'none', money: null, ...plain });
  });

  it('says when the own value is in another currency, so the platform’s holds', () => {
    const own = { amount: '9000', currency: 'USD' };
    expect(now(own, lira('20000'))).toEqual({
      source: 'platform',
      money: lira('20000'),
      otherCurrency: own,
      belowMinimum: null,
    });
    expect(now(own, null)).toMatchObject({ source: 'none', otherCurrency: own });
  });

  it('warns when the maximum in force is under the minimum order, in one currency only', () => {
    expect(now(null, lira('9999'))).toMatchObject({ belowMinimum: lira('10000') });
    expect(now(null, lira('10000'))).toMatchObject({ belowMinimum: null });
    // Amounts are compared as whole numbers, not as texts.
    expect(now(null, lira('90000'), lira('100000'))).toMatchObject({
      belowMinimum: lira('100000'),
    });
    expect(now(null, lira('5'), { amount: '10', currency: 'USD' })).toMatchObject({
      belowMinimum: null,
    });
    expect(now(null, lira('5'), null)).toMatchObject({ belowMinimum: null });
  });
});

// AP §9.6.5: the panel's pause, maximum and state labels.
describe('pauseBody', () => {
  const form = { until: '', message: '  ', reason: ' عطل ' };

  it('sends a fixed length, until resumed, or a time on the city’s clock', () => {
    expect(pauseBody({ ...form, length: '30' }, 'Asia/Damascus')).toEqual({
      minutes: 30,
      until: null,
      message: null,
      reason: 'عطل',
    });
    expect(pauseBody({ ...form, length: 'resumed' }, 'Asia/Damascus')).toMatchObject({
      minutes: null,
      until: null,
    });
    expect(
      pauseBody({ ...form, length: 'until', until: '2026-11-10T18:30' }, 'Asia/Damascus'),
    ).toMatchObject({ minutes: null, until: '2026-11-10T15:30:00.000Z' });
  });

  it('refuses a time it cannot read', () => {
    expect(pauseBody({ ...form, length: 'until', until: '' }, 'Asia/Damascus')).toBeNull();
  });
});

describe('maxActiveOrders', () => {
  it('is off when empty, 1 to 50 otherwise', () => {
    expect(maxActiveOrders('')).toBeNull();
    expect(maxActiveOrders('5')).toBe(5);
    for (const value of ['0', '51', '2.5', 'x']) expect(maxActiveOrders(value)).toBeUndefined();
  });
});

describe('stateKey', () => {
  it('names a pause by who set it (RA Appendix B)', () => {
    expect(stateKey({ state: 'paused', pauseSource: 'ops' })).toBe('pausedByOperations');
    expect(stateKey({ state: 'paused', pauseSource: 'auto' })).toBe('autoPaused');
    expect(stateKey({ state: 'paused', pauseSource: 'restaurant' })).toBe('paused');
    expect(stateKey({ state: 'holiday', pauseSource: null })).toBe('holiday');
  });
});
