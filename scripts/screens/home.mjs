// The home's states (CU §6.2, §8.1; slices D.18c to D.18e). What a state is made
// of is in run.mjs.
import { minutesAgo, order } from '../smoothness/answers.mjs';
import { asks, down, press, pull, to } from './steps.mjs';

const NEAREST = /^الأقرب إليك/;
const COOKING = /المطعم يحضّر طلبك/;
const account = (more) => ({
  path: /\/account-state/,
  body: { reviewStop: false, block: null, dues: null, office: null, ...more },
});
const restaurants = /\/restaurants\?/;

const cooking = order(601, 'accepted', 2);
const riding = order(602, 'picked_up', 0);
const arrived = order(603, 'arrived', 7);

export default {
  opened: NEAREST,
  states: {
    guest: { guest: true, shows: 'تسجيل الدخول' },
    top: { shows: NEAREST },
    sections: { steps: [to(/^الأكثر طلباً/)], shows: /^الأكثر طلباً/ },
    end: { steps: [down(14)], shows: /عصائر الربيع/ },
    loading: {
      empty: true,
      answers: [{ path: restaurants, delay: 120_000 }],
      shows: 'جارٍ تحميل المطاعم',
    },
    failed: {
      empty: true,
      answers: [{ path: restaurants, status: 503 }],
      shows: 'تعذّر تحميل المطاعم',
    },
    offline: { kept: true, answers: [{ path: restaurants, drop: true }], shows: /هذا آخر ما حُفظ/ },
    category: { steps: [press(/^مشاوي/)], shows: /بيت المشاوي/ },
    'no-match': {
      steps: [press(/^مشاوي/), press('توصيل مجاني')],
      shows: 'لا يوجد مطعم بهذه التصفية الآن',
    },
    stop: {
      answers: [
        {
          path: /\/emergency-stop/,
          body: {
            active: true,
            startedAt: minutesAgo(10),
            browseMessage: 'توقفنا مؤقتاً بسبب العاصفة. تصفّح المطاعم الآن، واطلب حين نعود.',
            delayNotice: 'قد يتأخر طلبك بسبب العاصفة',
          },
        },
      ],
      shows: /بسبب العاصفة/,
    },
    blocked: {
      answers: [account({ block: { until: null, reason: 'طلبات متكررة لم تُستلم' } })],
      shows: /طلبات متكررة/,
    },
    dues: {
      answers: [account({ dues: { amount: '41000', currency: 'TRY' } })],
      shows: /^حسابك محظور/,
    },
    review: { answers: [account({ reviewStop: true })], shows: /حتى مراجعة فريق الدعم/ },
    hours: {
      answers: [
        {
          path: /\/platform/,
          body: {
            updateNeed: 'none',
            maintenance: false,
            hours: { open: false, opensAt: minutesAgo(-600) },
          },
        },
      ],
      shows: /^نستقبل الطلبات من/,
    },
    placed: { running: [order(604, 'placed', 1, 2)], shows: /بانتظار تأكيد المطعم/ },
    cooking: { running: [cooking], shows: COOKING },
    ready: { running: [order(605, 'ready', 4)], shows: /طلبك جاهز/ },
    riding: { running: [riding], shows: /في الطريق إليك/ },
    door: { running: [arrived], shows: /الكابتن عند الباب/ },
    'two-orders': { running: [riding, cooking], shows: /في الطريق إليك/ },
    'order-bar': { running: [cooking], steps: [down(2)], shows: COOKING },
  },
  moves: {
    'category-opens': { shows: NEAREST, does: press(/^مشاوي/) },
    pull: { shows: NEAREST, does: asks(restaurants, pull) },
    'order-opens': { running: [cooking], shows: COOKING, does: press(COOKING) },
  },
};
