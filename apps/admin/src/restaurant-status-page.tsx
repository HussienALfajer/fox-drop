import { useQuery } from '@tanstack/react-query';
import { getRouteApi } from '@tanstack/react-router';
import { type FormEvent, useState } from 'react';
import { useTranslation } from 'react-i18next';
import type { City } from './cities.js';
import { decimalOf, formatDateTime, formatMoney } from './format.js';
import { useOpsChannel } from './live.js';
import { RestaurantAccountSection } from './restaurant-account-page.js';
import {
  canChangeRestaurantStatus,
  maximumNow,
  type PauseLength,
  type RestaurantStatus,
  restaurantStatusQuery,
  type StatusResult,
  stateKey,
  useEndBusyMode,
  useEndHolidayClose,
  useHolidayClose,
  usePauseRestaurant,
  useResumeRestaurant,
  useSetMaxActiveOrders,
  useSetMaximumOrder,
  useSetPickupCurrencies,
} from './restaurant-status.js';

const signedIn = getRouteApi('/signed-in');

const lengths = [
  ['15', 'restaurantStatus.pause.min15'],
  ['30', 'restaurantStatus.pause.min30'],
  ['60', 'restaurantStatus.pause.min60'],
  ['until', 'restaurantStatus.pause.untilTime'],
  ['resumed', 'restaurantStatus.pause.untilResumed'],
] as const satisfies readonly (readonly [PauseLength, string])[];

// AP §9.6.5, slice 2.6b: a restaurant's state and the panel's actions on it,
// with its account (slice 2.30c); the profile's «الحالة» tab (slice 2.30d).
// Live over the city's channel. Unstyled until the design.
export function RestaurantStatusSection({
  restaurantId,
  city,
}: {
  restaurantId: string;
  city: City;
}) {
  const { t } = useTranslation();
  const { session } = signedIn.useRouteContext();
  useOpsChannel(city.id);
  const status = useQuery(restaurantStatusQuery(restaurantId));
  if (status.isPending) return <p role="status">{t('status.loading')}</p>;
  if (status.isError) return <p role="alert">{t('common.failed')}</p>;
  const editable = canChangeRestaurantStatus(session);
  return (
    <>
      <Now status={status.data} city={city} />
      {editable && <Actions status={status.data} restaurantId={restaurantId} city={city} />}
      <RestaurantAccountSection restaurantId={restaurantId} city={city} session={session} />
    </>
  );
}

function Now({ status, city }: { status: RestaurantStatus; city: City }) {
  const { t } = useTranslation();
  const time = (at: string) => formatDateTime(at, city.timeZone);
  return (
    <section aria-label={status.nameAr}>
      <h2>{status.nameAr}</h2>
      <p>{t('restaurantStatus.now', { state: t(`restaurantStatus.state.${stateKey(status)}`) })}</p>
      {status.heldPauseSource && (
        <>
          {/* AP §9.6.5: an operations or auto pause holds while closed too. */}
          {status.state !== 'paused' && (
            <p>
              {t('restaurantStatus.pauseHeld', {
                state: t(
                  `restaurantStatus.state.${stateKey({ state: 'paused', pauseSource: status.heldPauseSource })}`,
                ),
              })}
            </p>
          )}
          <p>
            {status.heldPauseUntil
              ? t('restaurantStatus.until', { time: time(status.heldPauseUntil) })
              : t('restaurantStatus.untilResumed')}
          </p>
          {status.pauseMessage && (
            <p>{t('restaurantStatus.pauseMessage', { message: status.pauseMessage })}</p>
          )}
          {status.pauseReason && (
            <p>{t('restaurantStatus.pauseReason', { reason: status.pauseReason })}</p>
          )}
        </>
      )}
      {status.opensAt && <p>{t('restaurantStatus.opensAt', { time: time(status.opensAt) })}</p>}
      {status.closesAt && <p>{t('restaurantStatus.closesAt', { time: time(status.closesAt) })}</p>}
      {status.busyMode && (
        <p>
          {t('restaurantStatus.busyMode', {
            minutes: status.busyMode.extraMin,
            time: time(status.busyMode.until),
          })}
        </p>
      )}
      {status.maxActiveOrders !== null && (
        <p>
          {t('restaurantStatus.activeOrders', {
            count: status.activeOrders ?? 0,
            max: status.maxActiveOrders,
          })}
        </p>
      )}
      <MaximumNow status={status} />
      {status.pickupBaseCurrency && (
        <p>
          {t('restaurantStatus.pickupCurrenciesNow', {
            currencies: [
              status.pickupBaseCurrency.name,
              ...status.pickupCurrencyChoices
                .filter((choice) => status.pickupCurrencies.includes(choice.currency))
                .map((choice) => choice.name),
            ].join('، '),
          })}
        </p>
      )}
      {status.holiday && (
        <>
          <p>
            {t('restaurantStatus.holidayAt', {
              from: time(status.holiday.startsAt),
              to: time(status.holiday.endsAt),
            })}
          </p>
          {status.holiday.message && (
            <p>{t('restaurantStatus.holidayMessage', { message: status.holiday.message })}</p>
          )}
        </>
      )}
    </section>
  );
}

// AP D29, §9.6.4: the maximum order in force, and what keeps it from working
// as set.
function MaximumNow({ status }: { status: RestaurantStatus }) {
  const { t } = useTranslation();
  const { source, money, otherCurrency, belowMinimum } = maximumNow(status);
  return (
    <>
      <p>
        {t(`restaurantStatus.maximumNow.${source}`, { amount: money ? formatMoney(money) : '' })}
      </p>
      {otherCurrency && (
        <p>
          {t('restaurantStatus.maximumNow.otherCurrency', { amount: formatMoney(otherCurrency) })}
        </p>
      )}
      {belowMinimum && (
        <p>
          {t('restaurantStatus.maximumNow.belowMinimum', { minimum: formatMoney(belowMinimum) })}
        </p>
      )}
    </>
  );
}

function Outcome({
  pending,
  failed,
  result,
}: {
  pending: boolean;
  failed: boolean;
  result: StatusResult | undefined;
}) {
  const { t } = useTranslation();
  if (pending) return <p role="status">{t('status.loading')}</p>;
  if (failed) return <p role="alert">{t('common.failed')}</p>;
  if (result?.status === 'refused') {
    return <p role="alert">{t(`restaurantStatus.refused.${result.refusal}`)}</p>;
  }
  if (result?.status === 'done') return <p role="status">{t('restaurantStatus.done')}</p>;
  return null;
}

function Actions({
  status,
  restaurantId,
  city,
}: {
  status: RestaurantStatus;
  restaurantId: string;
  city: City;
}) {
  const { t } = useTranslation();
  const resume = useResumeRestaurant(restaurantId);
  const endBusy = useEndBusyMode(restaurantId);
  const endHoliday = useEndHolidayClose(restaurantId);
  return (
    <>
      {status.heldPauseSource && (
        <section>
          <button type="button" disabled={resume.isPending} onClick={() => resume.mutate()}>
            {t('restaurantStatus.resume')}
          </button>
          <Outcome pending={resume.isPending} failed={resume.isError} result={resume.data} />
        </section>
      )}
      {status.busyMode && (
        <section>
          <button type="button" disabled={endBusy.isPending} onClick={() => endBusy.mutate()}>
            {t('restaurantStatus.endBusyMode')}
          </button>
          <Outcome pending={endBusy.isPending} failed={endBusy.isError} result={endBusy.data} />
        </section>
      )}
      <PauseForm restaurantId={restaurantId} city={city} />
      <HolidayForm restaurantId={restaurantId} city={city} />
      {status.holiday && (
        <section>
          <button type="button" disabled={endHoliday.isPending} onClick={() => endHoliday.mutate()}>
            {t('restaurantStatus.holiday.end')}
          </button>
          <Outcome
            pending={endHoliday.isPending}
            failed={endHoliday.isError}
            result={endHoliday.data}
          />
        </section>
      )}
      <MaxForm restaurantId={restaurantId} current={status.maxActiveOrders} />
      {status.pickupBaseCurrency && (
        <MaximumOrderForm
          restaurantId={restaurantId}
          base={status.pickupBaseCurrency}
          own={status.maximumOrder.own}
          platform={status.maximumOrder.platform}
          minimum={status.minimumOrder}
        />
      )}
      {status.pickupBaseCurrency && (
        <PickupCurrenciesForm
          restaurantId={restaurantId}
          base={status.pickupBaseCurrency.name}
          accepted={status.pickupCurrencies}
          choices={status.pickupCurrencyChoices}
        />
      )}
    </>
  );
}

function PauseForm({ restaurantId, city }: { restaurantId: string; city: City }) {
  const { t } = useTranslation();
  const pause = usePauseRestaurant(restaurantId, city.timeZone);
  const [length, setLength] = useState<PauseLength>('30');
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    const text = (name: string) => String(form.get(name) ?? '');
    pause.mutate({
      length,
      until: text('until'),
      message: text('message'),
      reason: text('reason'),
    });
  }
  return (
    <form onSubmit={submit} aria-label={t('restaurantStatus.pause.title')}>
      <h3>{t('restaurantStatus.pause.title')}</h3>
      <fieldset disabled={pause.isPending}>
        <legend>{t('restaurantStatus.pause.length')}</legend>
        {lengths.map(([value, key]) => (
          <label key={value}>
            <input
              type="radio"
              name="length"
              value={value}
              checked={length === value}
              onChange={() => setLength(value)}
            />
            {t(key)}
          </label>
        ))}
        {length === 'until' && (
          <label>
            {t('restaurantStatus.pause.time')}
            <input name="until" type="datetime-local" required />
          </label>
        )}
        <label>
          {t('restaurantStatus.pause.message')}
          <input name="message" maxLength={100} />
        </label>
        <label>
          {t('restaurantStatus.pause.reason')}
          <input name="reason" required maxLength={500} />
        </label>
        <button type="submit">{t('restaurantStatus.pause.submit')}</button>
      </fieldset>
      <Outcome pending={pause.isPending} failed={pause.isError} result={pause.data} />
    </form>
  );
}

function HolidayForm({ restaurantId, city }: { restaurantId: string; city: City }) {
  const { t } = useTranslation();
  const close = useHolidayClose(restaurantId, city.timeZone);
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    const text = (name: string) => String(form.get(name) ?? '');
    close.mutate({
      startsAt: text('startsAt'),
      endsAt: text('endsAt'),
      message: text('message'),
      reason: text('reason'),
    });
  }
  return (
    <form onSubmit={submit} aria-label={t('restaurantStatus.holiday.title')}>
      <h3>{t('restaurantStatus.holiday.title')}</h3>
      <fieldset disabled={close.isPending}>
        <label>
          {t('restaurantStatus.holiday.startsAt')}
          <input name="startsAt" type="datetime-local" />
        </label>
        <label>
          {t('restaurantStatus.holiday.endsAt')}
          <input name="endsAt" type="datetime-local" required />
        </label>
        <label>
          {t('restaurantStatus.holiday.message')}
          <input name="message" maxLength={100} />
        </label>
        <label>
          {t('restaurantStatus.holiday.reason')}
          <input name="reason" required maxLength={500} />
        </label>
        <button type="submit">{t('restaurantStatus.holiday.submit')}</button>
      </fieldset>
      <Outcome pending={close.isPending} failed={close.isError} result={close.data} />
    </form>
  );
}

function MaxForm({ restaurantId, current }: { restaurantId: string; current: number | null }) {
  const { t } = useTranslation();
  const set = useSetMaxActiveOrders(restaurantId);
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    set.mutate(String(new FormData(event.currentTarget).get('max') ?? ''));
  }
  return (
    <form onSubmit={submit} aria-label={t('restaurantStatus.max.title')}>
      <h3>{t('restaurantStatus.max.title')}</h3>
      <p>{t('restaurantStatus.max.explain')}</p>
      <fieldset disabled={set.isPending}>
        <label>
          {t('restaurantStatus.max.label')}
          <input name="max" type="number" min={1} max={50} defaultValue={current ?? ''} />
        </label>
        <button type="submit">{t('restaurantStatus.max.submit')}</button>
      </fieldset>
      <Outcome pending={set.isPending} failed={set.isError} result={set.data} />
    </form>
  );
}

// AP D29, §9.6.5 (slice D.20a): the restaurant's own maximum order in the
// base currency, in place of the platform's, or back to it.
function MaximumOrderForm({
  restaurantId,
  base,
  own,
  platform,
  minimum,
}: {
  restaurantId: string;
  base: { currency: string; name: string };
  own: RestaurantStatus['maximumOrder']['own'];
  platform: RestaurantStatus['maximumOrder']['platform'];
  minimum: RestaurantStatus['minimumOrder'];
}) {
  const { t } = useTranslation();
  const set = useSetMaximumOrder(restaurantId, base.currency);
  const shown = own?.currency === base.currency ? decimalOf(own.amount, own.currency) : '';
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    set.mutate(String(new FormData(event.currentTarget).get('maximum') ?? ''));
  }
  return (
    <form onSubmit={submit} aria-label={t('restaurantStatus.maximumOrder.title')}>
      <h3>{t('restaurantStatus.maximumOrder.title')}</h3>
      <p>{t('restaurantStatus.maximumOrder.explain')}</p>
      {/* Compared only in one currency, as the server does. */}
      {minimum.currency === base.currency && (
        <p>{t('restaurantStatus.maximumOrder.atLeast', { minimum: formatMoney(minimum) })}</p>
      )}
      {own !== null && (
        <p>
          {platform === null
            ? t('restaurantStatus.maximumOrder.platformNone')
            : t('restaurantStatus.maximumOrder.platform', { amount: formatMoney(platform) })}
        </p>
      )}
      <fieldset disabled={set.isPending}>
        <label>
          {t('restaurantStatus.maximumOrder.label', { currency: base.name })}
          {/* The value in force again after each change. */}
          <input key={shown} name="maximum" dir="ltr" inputMode="decimal" defaultValue={shown} />
        </label>
        <button type="submit">{t('restaurantStatus.maximumOrder.submit')}</button>
        {own !== null && (
          <button type="button" onClick={() => set.mutate(null)}>
            {t('restaurantStatus.maximumOrder.back')}
          </button>
        )}
      </fieldset>
      <Outcome pending={set.isPending} failed={set.isError} result={set.data} />
    </form>
  );
}

// RA §12.7, AP §9.6.4 «العملات التي تقبلها من الكابتن»: changed on the
// restaurant's request; the base is fixed.
function PickupCurrenciesForm({
  restaurantId,
  base,
  accepted,
  choices,
}: {
  restaurantId: string;
  base: string;
  accepted: string[];
  choices: { currency: string; name: string }[];
}) {
  const { t } = useTranslation();
  const set = useSetPickupCurrencies(restaurantId);
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    set.mutate(choices.map((choice) => choice.currency).filter((code) => form.get(code) !== null));
  }
  return (
    <form onSubmit={submit} aria-label={t('restaurantStatus.pickupCurrencies.title')}>
      <h3>{t('restaurantStatus.pickupCurrencies.title')}</h3>
      <p>{t('restaurantStatus.pickupCurrencies.explain')}</p>
      <fieldset disabled={set.isPending}>
        <label>
          <input type="checkbox" checked disabled />
          {t('restaurantStatus.pickupCurrencies.base', { currency: base })}
        </label>
        {choices.length === 0 && <p>{t('restaurantStatus.pickupCurrencies.none')}</p>}
        {choices.map(({ currency, name }) => (
          <label key={currency}>
            <input name={currency} type="checkbox" defaultChecked={accepted.includes(currency)} />
            {name}
          </label>
        ))}
        {choices.length > 0 && (
          <button type="submit">{t('restaurantStatus.pickupCurrencies.submit')}</button>
        )}
      </fieldset>
      <Outcome pending={set.isPending} failed={set.isError} result={set.data} />
    </form>
  );
}
