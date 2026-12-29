// The states of a restaurant's page (CU §9.1 to §9.3, §9.5; slice D.19c). What a
// state is made of is in run.mjs. Two are only in the app's tests: no delivery
// place, since the page is then reached from outside the app, and the heart of a
// guest, whose sign-in has pictures of its own.
import { item, minutesAgo, pageOf, pagePath } from '../smoothness/answers.mjs';
import { down, press, to } from './steps.mjs';

/** Its card: the name alone is also on a past order's. */
const NAME = /^شاورما الزاوية، شاورما/;
const LONG_NAME = 'مطعم ومشاوي بيت العائلة الحلبية الأصيلة للمأكولات الشرقية والغربية';
const PRICES = 'نفس أسعار المحل';
const SEARCH = 'ابحث في القائمة';

const lira = (amount) => ({ amount: String(amount), currency: 'TRY' });
const off = (unavailableReason) => ({ available: false, unavailableReason });
/** Every kind of row. Some names are in Latin letters too: a phone types no others from here. */
const menu = [
  [
    'الأكثر طلباً',
    [{ badge: 'most_ordered' }, { badge: 'spicy' }, { badge: 'new', photoKey: null }],
  ],
  ['الوجبات العائلية', [{ fromPrice: lira(24000) }, off('tomorrow'), off(null), {}]],
  ['الفطور', [off('window'), { ...off('window'), photoKey: null }], { startsAt: 360, endsAt: 720 }],
  [
    'المشروبات',
    [
      { ...off('tomorrow'), name: 'كولا Cola كبيرة' },
      { name: 'كولا Cola' },
      { name: 'كولا Cola بدون سكر', photoKey: null },
      { description: null },
    ],
  ],
].map(([name, rows, window = null], c) => ({
  id: `00000000-0000-4000-8000-00000000190${c}`,
  name,
  window,
  items: rows.map((row, i) => ({ ...item(c * 10 + i), available: true, ...row })),
}));
/** The page, with `more` in it. The usual delivery there is free. */
const page = (more) =>
  pageOf(0, { deliveryFee: { fee: lira(1500), free: false }, ratingCount: 128, menu, ...more });
const inState = (state, more) => ({
  state: { state, busyMode: false, until: null, opensAt: null, message: null, ...more },
});

const opens = [to(NAME), press(NAME)];
const at = (more, shows = PRICES, ...steps) => ({
  answers: [page(more)],
  steps: [...opens, ...steps],
  shows,
});
const types = (text) => (phone) => phone.type(text);

const long = {
  nameAr: LONG_NAME,
  rating: 4.6,
  ratingCount: 12845,
  testMode: true,
  estimate: { fromMin: 105, toMin: 120 },
  deliveryFee: { fee: lira(12500000), free: false },
  minimumOrder: lira(125000000),
  freeDeliveryFrom: lira(500000000),
  menu: [
    {
      ...menu[0],
      name: 'المشاوي الحلبية على الفحم الطبيعي',
      items: menu[0].items.map((row) => ({
        ...row,
        name: 'صحن العائلة الكبير من المشاوي الحلبية المشكّلة مع الأرز والخبز الساخن',
        price: lira(145000000),
        optionGroups: [],
      })),
    },
    ...menu.slice(1),
  ],
};
/** A day without hours, and one that closes between two periods. */
const week = [0, 1, 2, 3, 4, 6].flatMap((weekday) =>
  weekday === 4
    ? [
        { weekday, opensAt: 600, closesAt: 900 },
        { weekday, opensAt: 1080, closesAt: 1500 },
      ]
    : [{ weekday, opensAt: 600, closesAt: 1380 }],
);
/** From the item's page. */
const ADD = /^أضف —/;
const adds = [to(/^برغر لحم دبل 2/), press(/^برغر لحم دبل 2/), press(ADD)];

/** «+» on its row (12500), and again. */
const PLUS = /^أضف برغر لحم دبل 2/;
const AGAIN = 'زد برغر لحم دبل 2';
const plus = [to(PLUS), press(PLUS)];
const again = (times) => Array.from({ length: times }, () => press(AGAIN));
const LONG_PLUS = /^أضف صحن العائلة/;
const longAgain = Array.from({ length: 2 }, () => press(/^زد صحن العائلة/));
const IN_CART = 'الكمية 1';
/** The page's message is over the menu's foot by then, and the bar says it. */
const away = async (phone) => {
  await phone.seen(PRICES); // it is there before it can be moved
  await phone.still();
  down()(phone);
};

/** The cart of another restaurant first, then this page. */
const OTHER = /^برغر الساحة، /;
const withOther = (more, shows, ...steps) => ({
  answers: [page(more), pageOf(1, { menu, nameAr: LONG_NAME })],
  steps: [to(OTHER), press(OTHER), ...plus, press('رجوع'), ...opens, ...steps],
  shows,
});

export default {
  opened: /^الأقرب إليك/,
  states: {
    open: at({}),
    'no-photo': at({ coverKey: null, logoKey: null, rating: null, ratingCount: null }, /^جديد/),
    free: at({ deliveryFee: { fee: lira(0), free: true } }, /^مجاني/),
    long: at(long, PRICES),
    'busy-mode': at(inState('open', { busyMode: true }), /وقتاً أطول/),
    busy: at(inState('busy'), /مشغول حالياً/),
    paused: at(inState('paused', { until: minutesAgo(-25) }), /يعود خلال/),
    'paused-team': at(
      inState('paused', { message: 'توقف قصير لأعمال صيانة في المطبخ' }),
      /أعمال صيانة/,
    ),
    closed: at(inState('closed', { opensAt: minutesAgo(-900) }), /^مغلق/),
    holiday: at(
      inState('holiday', { until: minutesAgo(-4320), message: 'كل عام وأنتم بخير' }),
      /كل عام وأنتم بخير/,
    ),
    'not-here': at({ deliversHere: false, deliveryFee: null }, /لا يوصل إلى هذا العنوان/),
    'busy-not-here': at(
      { ...inState('busy'), deliversHere: false, deliveryFee: null },
      /لا يوصل إلى هذا العنوان/,
    ),
    menu: at({}, /^الوجبات/, press(/^الوجبات/)),
    end: at({}, /بدون سكر/, down(7)),
    search: at({}, '3 أصناف', press(SEARCH), types('cola')),
    'search-all': at({}, 'إغلاق البحث', press(SEARCH)),
    'search-none': at({}, 'عرض كل القائمة', press(SEARCH), types('tuna')),
    hours: at({ schedule: week }, /\(اليوم\)/, press('أوقات العمل')),
    prices: at({}, /أبلغ عن سعر مختلف/, press(PRICES)),
    cart: at({ freeDeliveryFrom: null }, /^السلة/, ...adds),
    below: at({ minimumOrder: lira(20000) }, IN_CART, ...plus),
    'to-free': at({}, 'الكمية 2', ...plus, ...again(1)),
    'near-free': at({ freeDeliveryFrom: lira(30000) }, 'الكمية 2', ...plus, ...again(1)),
    reached: at({ freeDeliveryFrom: lira(20000) }, 'الكمية 2', ...plus, ...again(1)),
    'long-cart': at(long, 'الكمية 3', to(LONG_PLUS), press(LONG_PLUS), ...longAgain),
    'with-choices': at(
      {},
      /في السلة 1$/,
      to(/^شاورما دجاج عربي 1/),
      press(/^شاورما دجاج عربي 1/),
      press(/وسط$/),
      press(ADD),
    ),
    other: withOther({}, /^سلة مطعم ومشاوي/),
    ask: withOther({}, 'سلة جديدة', ...plus),
    'other-shut': withOther(
      inState('closed', { opensAt: minutesAgo(-900) }),
      /^سلة مطعم ومشاوي/,
      away,
    ),
    'held-busy': at(inState('busy'), /مشغول حالياً/, away),
    'held-paused': at(inState('paused', { until: minutesAgo(-25) }), /يعود خلال/, away),
    'held-closed': at(inState('closed', { opensAt: minutesAgo(-900) }), /^مغلق/, away),
    'held-not-here': at(
      { deliversHere: false, deliveryFee: null },
      /لا يوصل إلى هذا العنوان/,
      away,
    ),
    loading: {
      answers: [{ path: pagePath(0), delay: 120_000 }],
      steps: opens,
      shows: 'جارٍ تحميل القائمة',
    },
    failed: {
      answers: [{ path: pagePath(0), status: 503 }],
      steps: opens,
      shows: 'تعذّر تحميل قائمة المطعم',
    },
    gone: {
      answers: [{ path: pagePath(0), status: 404 }],
      steps: opens,
      shows: 'المطعم غير متاح حالياً',
    },
    stop: {
      answers: [
        page({}),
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
      steps: opens,
      shows: PRICES,
    },
  },
  moves: {
    // Its card has no logo in the answers: the page has the same one here.
    opens: {
      answers: [page({ logoKey: null })],
      steps: [to(NAME)],
      shows: NAME,
      does: press(NAME),
    },
    category: { ...at({}), does: press(/^الوجبات/) },
    'search-opens': { ...at({}), does: press(SEARCH) },
    'search-closes': { ...at({}, 'إغلاق البحث', press(SEARCH)), does: press('إغلاق البحث') },
    closes: { ...at({ logoKey: null }), does: press('رجوع') },
    'first-item': { ...at({}, ADD, ...adds.slice(0, 2)), does: adds[2] },
    'first-plus': { ...at({}, PLUS, to(PLUS)), does: press(PLUS) },
    'reaches-free': {
      ...at({ freeDeliveryFrom: lira(20000) }, IN_CART, ...plus),
      does: again(1)[0],
      least: 8,
    },
    'last-off': {
      ...at({}, IN_CART, ...plus),
      does: press('احذف برغر لحم دبل 2'),
    },
  },
};
