import { useQuery } from '@tanstack/react-query';
import { getRouteApi, Link } from '@tanstack/react-router';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { type Paper, type Receipt, type ReceiptType, useReceipt } from './cash-desk.js';
import { citiesQuery } from './cities.js';
import { formatDateTime, formatMoney } from './format.js';
import './receipt-print.css';

const route = getRouteApi('/signed-in/cash-desk/receipts/$receiptId');

export const receiptTypeKeys = {
  captain_hand_in: 'cashDesk.receiptType.captain_hand_in',
  captain_reimbursement: 'cashDesk.receiptType.captain_reimbursement',
  captain_payout: 'cashDesk.receiptType.captain_payout',
  captain_earnings_collection: 'cashDesk.receiptType.captain_earnings_collection',
  captain_deposit: 'cashDesk.receiptType.captain_deposit',
  captain_deposit_refund: 'cashDesk.receiptType.captain_deposit_refund',
} as const satisfies Record<ReceiptType, string>;

const paperClasses = { thermal: 'paper-thermal', a4: 'paper-a4' } as const satisfies Record<
  Paper,
  string
>;

// AP §9.10.3: the receipt, printed on an 80 mm thermal roll or on A4. The
// print stylesheet only sets the paper and hides the rest of the page; the
// receipt's look waits for the design (owner decision 2026-11-12).
export function ReceiptPage() {
  const { t } = useTranslation();
  const { receiptId } = route.useParams();
  const receipt = useReceipt(receiptId);
  const cities = useQuery(citiesQuery);
  const [paper, setPaper] = useState<Paper>('thermal');

  function print(choice: Paper) {
    setPaper(choice);
    // After React has applied the paper's class.
    requestAnimationFrame(() => window.print());
  }

  const city = cities.data?.find((each) => each.id === receipt.data?.cityId);
  return (
    <main>
      <p className="no-print">
        <Link to="/cash-desk">{t('cashDesk.title')}</Link>
      </p>
      {receipt.isError || cities.isError ? (
        <p role="alert">{t('common.failed')}</p>
      ) : !receipt.data || !city ? (
        <p role="status">{t('status.loading')}</p>
      ) : (
        <>
          <p className="no-print">
            <button type="button" onClick={() => print('thermal')}>
              {t('cashDesk.receipt.printThermal')}
            </button>{' '}
            <button type="button" onClick={() => print('a4')}>
              {t('cashDesk.receipt.printA4')}
            </button>
          </p>
          <ReceiptView receipt={receipt.data} timeZone={city.timeZone} paper={paper} />
        </>
      )}
    </main>
  );
}

function ReceiptView({
  receipt,
  timeZone,
  paper,
}: {
  receipt: Receipt;
  timeZone: string;
  paper: Paper;
}) {
  const { t } = useTranslation();
  // Where the roll is too narrow the currency goes under its number: with
  // Intl's no-break space the last column would pass the edge and be cut.
  const cell = (amount: string, currency: string) =>
    formatMoney({ amount, currency }).replace('\u00a0', ' ');
  return (
    <article
      className={['receipt', paperClasses[paper]].join(' ')}
      aria-labelledby="receipt-number"
    >
      <h1>{t('app.name')}</h1>
      <h2 id="receipt-number">{t('cashDesk.receipt.number', { number: receipt.number })}</h2>
      <p>{t(receiptTypeKeys[receipt.type])}</p>
      <p>{formatDateTime(receipt.createdAt, timeZone)}</p>
      <p>{t('cashDesk.receipt.captain', { name: receipt.captainName })}</p>
      <p>{t('cashDesk.receipt.cashier', { name: receipt.cashierName ?? '' })}</p>
      {receipt.conversions.map((each) => (
        <p key={each.from}>
          {t('cashDesk.receipt.conversion', {
            amount: formatMoney({ amount: each.amount, currency: each.from }),
            converted: formatMoney({ amount: each.converted, currency: each.to }),
          })}
        </p>
      ))}
      <table>
        <thead>
          <tr>
            <th scope="col">{t('cashDesk.currency')}</th>
            <th scope="col">
              {receipt.conversions.length > 0
                ? t('cashDesk.receipt.expectedAfterConversion')
                : receipt.type === 'captain_payout' ||
                    receipt.type === 'captain_earnings_collection'
                  ? t('cashDesk.receipt.expectedEarnings')
                  : receipt.type === 'captain_deposit'
                    ? t('cashDesk.receipt.expectedDeposit')
                    : receipt.type === 'captain_deposit_refund'
                      ? t('cashDesk.receipt.expectedDepositRefund')
                      : t('cashDesk.receipt.expected')}
            </th>
            <th scope="col">
              {receipt.type === 'captain_hand_in' ||
              receipt.type === 'captain_earnings_collection' ||
              receipt.type === 'captain_deposit'
                ? t('cashDesk.receipt.received')
                : t('cashDesk.receipt.paid')}
            </th>
            <th scope="col">{t('cashDesk.receipt.remaining')}</th>
          </tr>
        </thead>
        <tbody>
          {receipt.lines.map((line) => (
            <tr key={line.currency}>
              <th scope="row">{line.currency}</th>
              <td>
                {cell(
                  // The refund's line expects what the platform owed, below
                  // zero from the captain's side: shown as the deposit held.
                  receipt.type === 'captain_deposit_refund'
                    ? (-BigInt(line.expected)).toString()
                    : line.expected,
                  line.currency,
                )}
              </td>
              <td>{cell(line.amount, line.currency)}</td>
              <td>{cell(line.remaining, line.currency)}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </article>
  );
}
