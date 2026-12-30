// Made-up answers for the screens that measure.mjs opens: long lists, photos and
// options, the same in every run. Whatever would change the account, an order
// or anything else on the server is refused here and never reaches it.

const uid = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
const lira = (amount) => ({ amount: String(amount), currency: 'TRY' });
export const minutesAgo = (minutes) => new Date(Date.now() - minutes * 60_000).toISOString();
const inDays = (days) => minutesAgo(-days * 1440);
const times = (length, make) => Array.from({ length }, (_, i) => make(i));

const categories = [
  ['شاورما', 'shawarma'],
  ['برغر', 'burger'],
  ['مشاوي', 'kebab'],
  ['بيتزا', 'pizza'],
  ['فلافل', 'falafel'],
  ['حلويات', 'knafeh'],
  ['دجاج', 'chicken'],
  ['عصائر', 'juice'],
  ['سلطات', null],
].map(([name, drawing], n) => ({ id: uid(100 + n), name, drawing, imageKey: null }));

const restaurants = [
  ['شاورما الزاوية', ['شاورما'], 4.8, 25, 0, true],
  ['برغر الساحة', ['برغر', 'دجاج'], 4.7, 20, 1500, true],
  ['بيت المشاوي', ['مشاوي'], 4.6, 35, 2000, true],
  ['فرن السوق', ['بيتزا', 'مشاوي'], null, 30, 1500, true],
  ['فلافل الخير', ['فلافل', 'شاورما'], 4.5, 20, 0, false],
  ['حلويات القلعة', ['حلويات'], 4.9, 30, 1500, false],
  ['دجاج المدينة', ['دجاج', 'مشاوي'], 4.3, 40, 2000, false, 'busy'],
  ['مطبخ الخضرة للوجبات المنزلية والحلويات الشامية', ['سلطات'], null, 35, 1500, false, 'paused'],
  ['عصائر الربيع', ['عصائر'], 4.4, 20, 1500, false, 'closed'],
].map(([nameAr, names, rating, fromMin, fee, photo, state = 'open'], n) => {
  const own = names.map((name) => {
    const { id } = categories.find((category) => category.name === name);
    return { id, name };
  });
  return {
    id: uid(200 + n),
    nameAr,
    nameEn: null,
    category: names[0],
    categories: own,
    logoKey: null,
    coverKey: photo ? `cover-${n}` : null,
    rating,
    ratingCount: rating && 40,
    testMode: false,
    estimate: { fromMin, toMin: fromMin + 10 },
    deliveryFee: { fee: lira(fee), free: fee === 0 },
    state: {
      state,
      busyMode: false,
      until: null,
      opensAt: state === 'closed' ? inDays(1) : null,
      message: null,
    },
    favourite: n === 5,
  };
});

const section = (kind, places = [], title = null) => ({
  kind,
  title,
  restaurantIds: places.map((n) => restaurants[n].id),
});
const banner = (n, title, target, more) => ({
  id: uid(300 + n),
  title,
  imageKey: `banner-${n}`,
  target,
  restaurantIds: [],
  categoryId: null,
  code: null,
  ...more,
});
const home = {
  restaurants,
  sections: [
    section('banners'),
    section('categories'),
    section('nearest', [0, 1, 4, 3, 8]),
    section('offers', [3, 2]),
    section('most_ordered', [0, 5, 1, 6]),
    section('new', [3, 7]),
    section('custom', [5, 2], 'سهرة نهاية الأسبوع'),
  ],
  banners: [
    banner(1, 'توصيل مجاني من شاورما الزاوية', 'restaurant', {
      restaurantIds: [restaurants[0].id],
    }),
    banner(2, 'أسبوع البيتزا', 'category', { categoryId: categories[3].id }),
  ],
};

const dishes = [
  'شاورما دجاج عربي',
  'برغر لحم دبل',
  'بيتزا خضار كبيرة',
  'كباب حلبي',
  'شيش طاووق',
  'فتوش',
  'بطاطا مقلية',
  'عصير برتقال',
  'كنافة نابلسية',
  'وجبة عائلية مشكلة',
];
const option = (id, name, delta, available = true) => ({
  id: uid(id),
  name,
  priceDelta: lira(delta),
  available,
});
export const item = (i) => ({
  id: uid(2000 + i),
  name: `${dishes[i % 10]} ${i + 1}`,
  description: 'مع الثوم والمخلل والخبز الطازج، تكفي شخصًا واحدًا',
  photoKey: `item-${i % 4}`,
  price: lira(12000 + i * 500),
  fromPrice: null,
  available: i % 9 !== 8,
  unavailableReason: i % 9 === 8 ? 'tomorrow' : null,
  optionGroups:
    i % 3 !== 0
      ? []
      : [
          {
            id: uid(3000 + i),
            name: 'الحجم',
            minChoices: 1,
            maxChoices: 1,
            options: ['وسط', 'كبير'].map((name, k) => option(4000 + i * 10 + k, name, k * 3000)),
          },
          {
            id: uid(3500 + i),
            name: 'الإضافات',
            minChoices: 0,
            maxChoices: 4,
            options: ['جبنة', 'ثوم', 'مخلل', 'بطاطا', 'فطر', 'حار'].map((name, k) =>
              option(5000 + i * 10 + k, name, 1000, k !== 4),
            ),
          },
        ],
});
/** What asks for a restaurant's page, and the usual page with `more` in it. */
export const pagePath = (n) => new RegExp(`/customer/restaurants/${restaurants[n].id}(\\?|$)`);
export const pageOf = (n, more = {}) => ({
  path: pagePath(n),
  method: 'GET',
  body: { ...page(restaurants[n]), ...more },
});
/** A menu of 150 items in 10 categories, in place of the usual 60 in 5. */
export const longMenu = (n) =>
  pageOf(n, {
    menu: [
      'السندويش',
      'الوجبات',
      'المشاوي',
      'المقبلات الباردة',
      'السلطات',
      'الشوربات',
      'المعجنات',
      'الفطور',
      'الحلويات',
      'المشروبات',
    ].map((name, c) => ({
      id: uid(1950 + c),
      name,
      window: null,
      items: times(15, (i) => item(c * 15 + i)),
    })),
  });
const page = (restaurant) => ({
  ...restaurant,
  description: 'مطعم عائلي منذ 1998',
  coverKey: restaurant.coverKey ?? 'cover-0',
  logoKey: 'cover-2',
  minimumOrder: lira(10000),
  freeDeliveryFrom: lira(60000),
  schedule: times(7, (weekday) => ({ weekday, opensAt: 600, closesAt: 1380 })),
  deliversHere: true,
  menu: ['الأكثر طلبًا', 'السندويش', 'الوجبات', 'المقبلات', 'المشروبات'].map((name, c) => ({
    id: uid(1900 + c),
    name,
    window: null,
    items: times(12, (i) => item(c * 12 + i)),
  })),
});

const named = ({ id, nameAr }) => ({ id, nameAr, nameEn: null });
const line = (name, price, position, quantity) => ({
  position,
  itemId: uid(700 + position),
  name,
  quantity,
  note: null,
  options: [],
  unitPrice: String(price),
  lineTotal: String(price * quantity),
  added: false,
  quantityBefore: null,
});
export const order = (n, status, restaurant, minutes = 12) => ({
  id: uid(n),
  number: String(10000 + n),
  lateApologyAt: null,
  redeliveryOf: null,
  status,
  version: 1,
  placedAt: minutesAgo(minutes),
  promisedAt: status === 'placed' ? null : minutesAgo(-22),
  cancellation: null,
  rejection: null,
  outcome: null,
  delivery: null,
  itemReport: null,
  doorPing: null,
  restaurant: named(restaurants[restaurant]),
  captain:
    status === 'picked_up' || status === 'arrived'
      ? { firstName: 'سامر', vehicle: 'motorbike', atRestaurant: false, canCall: true }
      : null,
  currency: 'TRY',
  money: {
    itemsValue: '59500',
    deliveryFee: '1500',
    deliveryFree: false,
    discount: '0',
    rounding: '0',
    total: '61000',
  },
  promoCode: null,
  equivalents: [],
  lines: [line('وجبة شاورما دبل', 24000, 0, 2), line('بطاطا', 5000, 1, 1)],
  removedLines: [],
  timeline: [],
  orderAgain: status === 'delivered',
  edited: false,
  payIn: null,
  note: null,
  estimate: { fromMin: 25, toMin: 35 },
  address: {
    location: { latitude: 36.59, longitude: 37.046 },
    neighbourhood: 'الحي الشمالي',
    label: null,
    customLabel: null,
    street: 'شارع القلعة، بناء 4',
    floor: null,
    landmark: 'قرب جامع النور',
    recipientName: null,
    directions: null,
  },
});
export const cooking = order(601, 'placed', 2);
export const riding = order(602, 'picked_up', 2);
const delivered = {
  ...order(501, 'delivered', 0, 90),
  report: null,
  reportUntil: inDays(1),
  redeliveries: [],
  lateCode: null,
  rating: { until: inDays(3), captainRatable: true, restaurant: null, captain: null },
};
const past = (n, restaurant, days, names) => ({
  id: uid(n),
  number: String(10000 + n),
  restaurant: named(restaurants[restaurant]),
  placedAt: inDays(-days),
  status: 'delivered',
  active: false,
  total: lira(53000),
  redelivery: false,
  lines: names.map((name) => ({ name, quantity: 1 })),
  orderAgain: true,
});
const orders = [
  past(501, 0, 1, ['وجبة شاورما دبل', 'بطاطا']),
  past(502, 1, 3, ['برغر دبل', 'بطاطا', 'كولا']),
  ...times(24, (i) => past(800 + i, i % 9, i + 4, ['وجبة شاورما دبل', 'كولا'])),
];

const reasons = (...labels) =>
  labels.map((label, i) => ({ code: `r${i}`, label, note: i === 2 ? 'optional' : 'none' }));
const content = {
  reasons: {
    customer_cancel: reasons('غيّرت رأيي', 'العنوان خطأ', 'سبب آخر'),
    customer_problem: reasons('صنف ناقص', 'صنف خاطئ', 'مشكلة أخرى'),
    order_note: reasons('بدون بصل', 'اتصل عند الوصول', 'لا تقرع الجرس'),
    restaurant_rating_low: reasons('بارد', 'ناقص', 'تأخر'),
    restaurant_rating_mid: reasons('مقبول', 'بارد قليلًا', 'صغير'),
    restaurant_rating_high: reasons('لذيذ', 'ساخن', 'كمية جيدة'),
    captain_rating_low: reasons('تأخر', 'غير لطيف', 'لم يجد العنوان'),
    captain_rating_mid: reasons('مقبول', 'تأخر قليلًا', 'أخرى'),
    captain_rating_high: reasons('سريع', 'لطيف', 'حذر'),
  },
  faq: times(14, (i) => ({
    question: `سؤال شائع رقم ${i + 1}: كيف أطلب؟`,
    answer: 'اختر المطعم، ثم الأصناف، ثم أكد الطلب. نتصل بك إن احتجنا إلى توضيح.'.repeat(2),
  })),
};
const address = (i) => ({
  id: uid(5000 + i),
  isDefault: i === 0,
  location: { latitude: 36.5866 + i / 1000, longitude: 37.0463 },
  label: ['home', 'work', 'other', 'family'][i % 4],
  customLabel: i % 4 === 2 ? 'بيت جدي' : null,
  neighbourhood: 'الحي الشمالي',
  street: `شارع القلعة، بناء ${i + 1}`,
  floor: '2',
  landmark: 'قرب جامع النور',
  contactPhone: null,
  recipientName: null,
  directions: null,
});
const code = (i, ended) => ({
  code: `FOX${100 + i}`,
  kind: ['percentage', 'fixed_amount', 'free_delivery'][i % 3],
  percentBp: i % 3 === 0 ? 1000 : null,
  amount: i % 3 === 1 ? '5000' : null,
  maxDiscount: i % 3 === 0 ? '8000' : null,
  minOrder: '20000',
  restaurants: [],
  zones: [],
  hours: null,
  validTo: inDays(5),
  usesLeft: 1,
  ended: ended ? { reason: i % 2 ? 'used' : 'expired', at: inDays(-3) } : null,
});
const quote = {
  version: 'q1',
  restaurant: {
    id: restaurants[2].id,
    state: 'open',
    busyMode: false,
    until: null,
    opensAt: null,
    message: null,
  },
  lines: [],
  currency: 'TRY',
  money: {
    itemsValue: '48000',
    deliveryFee: '1500',
    fullDeliveryFee: '1500',
    deliveryFree: false,
    discount: '0',
    rounding: '0',
    total: '49500',
  },
  equivalents: [{ amount: '1500', currency: 'USD' }],
  payIn: null,
  estimate: { fromMin: 25, toMin: 35 },
  minimumOrder: { ...lira(10000), reached: true, missing: '0' },
  maximumOrder: null,
  freeDelivery: { threshold: '60000', reached: false, missing: '12000' },
  rates: [],
  promoCode: null,
  availableCodes: [],
  suggestedCode: null,
  problems: [],
};

/** The quote of what was sent, at the prices the app knows: the cart's amounts follow its lines. */
export const quoteOf = ({ restaurantId, lines, code = null }, { lastGone = false } = {}) => {
  const gone = lastGone ? lines.length - 1 : -1;
  const value = lines.reduce(
    (sum, each, at) => (at === gone ? sum : sum + Number(each.knownUnitPrice) * each.quantity),
    0,
  );
  const [least, free, fee] = [10000, 60000, 1500];
  const paid = value >= free ? 0 : fee;
  const saves = Math.min(Math.round(value / 5), 6000);
  const off = code === 'FOX20' ? saves : 0;
  const total = value + paid - off;
  const refused = {
    code: 'promo_code',
    refusal: 'unknown_code',
    line: null,
    optionIds: [],
    opensAt: null,
    message: null,
  };
  return {
    ...quote,
    restaurant: { ...quote.restaurant, id: restaurantId },
    lines: lines.map(({ itemId, quantity, note = null, knownUnitPrice }, at) => ({
      itemId,
      name: null,
      quantity,
      note,
      options: [],
      unitPrice: at === gone ? null : knownUnitPrice,
      lineTotal: at === gone ? null : `${Number(knownUnitPrice) * quantity}`,
    })),
    problems: [
      ...(gone < 0
        ? []
        : [{ code: 'item_unavailable', line: gone, optionIds: [], opensAt: null, message: null }]),
      ...(code === null || code === 'FOX20' ? [] : [refused]),
    ],
    promoCode: off
      ? { code, kind: 'percentage', discount: `${off}`, fixedAmountAboveItems: false }
      : null,
    availableCodes: [
      {
        code: 'FOX20',
        personal: false,
        kind: 'percentage',
        percentBp: 2000,
        amount: null,
        maxDiscount: '6000',
        minOrder: null,
        hours: null,
        validTo: inDays(5),
        discount: `${saves}`,
        missing: null,
      },
    ],
    suggestedCode: code === null ? { code: 'FOX20', discount: `${saves}` } : null,
    equivalents: [
      { amount: `${Math.ceil(total / 43 / 50) * 50}`, currency: 'USD' },
      { amount: `${Math.ceil((total * 2.8) / 1000) * 1000}`, currency: 'SYP' },
    ],
    money: {
      ...quote.money,
      itemsValue: `${value}`,
      discount: `${off}`,
      deliveryFee: `${paid}`,
      fullDeliveryFee: `${fee}`,
      deliveryFree: paid === 0,
      total: `${total}`,
    },
    minimumOrder: {
      ...lira(least),
      reached: value >= least,
      missing: `${Math.max(0, least - value)}`,
    },
    freeDelivery: {
      threshold: `${free}`,
      reached: value >= free,
      missing: `${Math.max(0, free - value)}`,
    },
  };
};

const answer = (path, body, method = 'GET') => ({ path: new RegExp(path), method, body });

const tokens = {
  accessToken: 'made-up',
  accessTokenExpiresAt: inDays(30),
  refreshToken: 'made-up',
};
/**
 * A made-up account, any code signs it in, and what else the server itself
 * answers for measure.mjs. Before [answers], no server is needed.
 */
export const session = [
  answer('/auth/code', { channel: 'whatsapp', resendAfterSec: 60, expiresAt: inDays(1) }, 'POST'),
  answer('/auth/sign-in', { accountId: uid(1), newAccount: false, ...tokens }, 'POST'),
  answer('/auth/refresh', tokens, 'POST'),
  answer('/auth/session', { accountId: uid(1), sessionId: uid(2) }),
  answer('/customer/profile', {
    completed: true,
    profile: { firstName: 'ليلى', lastName: null, gender: 'female', birthday: null },
    phone: '+963944123456',
  }),
  answer('/customer/platform', {
    updateNeed: 'none',
    maintenance: false,
    hours: { open: true, opensAt: null },
  }),
  answer('/customer/emergency-stop', {
    active: false,
    startedAt: null,
    browseMessage: null,
    delayNotice: null,
  }),
];

/** An account without a saved address. */
export const noAddresses = answer('/customer/addresses', { addresses: [] });

const taken = order(603, 'placed', 0, 0);
/** An order is taken, and waits for its restaurant: nothing reaches the server. */
export const takes = [
  answer('/customer/orders$', { order: taken }, 'POST'),
  answer(`/customer/orders/${taken.id}$`, { order: taken }),
];

/**
 * What is answered in place of the server, the first match first, while
 * [running] are the orders on their way: { path, method, body | merge | refuse }.
 */
export const answers = ({ running = [], extra = [] } = {}) => [
  ...extra,
  { path: /\/customer\/quote/, method: 'POST', made: 'quote' },
  answer('/customer/favourites/', { restaurantId: restaurants[0].id, favourite: true }, null),
  answer('/customer/content', content),
  answer('/customer/addresses', { addresses: times(6, address) }),
  answer('/customer/promo-codes', {
    currency: 'TRY',
    codes: times(24, (i) => code(i, i >= 12)),
  }),
  answer('/customer/favourites', {
    restaurants: restaurants.map((each) => ({ ...each, favourite: true })),
  }),
  answer('/customer/search', {
    restaurants,
    items: times(24, (i) => ({
      ...item(i),
      restaurantId: restaurants[2].id,
      restaurantName: restaurants[2].nameAr,
      restaurantState: restaurants[2].state,
    })),
  }),
  answer('/customer/notifications', {
    notifications: times(24, (i) => ({
      id: `n-${i}`,
      at: inDays(-i / 4),
      body: 'طلبك في الطريق إليك مع سامر، جهّز المبلغ من فضلك',
      data: {},
    })),
  }),
  answer('/customer/terms', {
    version: 2,
    body: 'تحكم هذه الشروط استخدامك لتطبيق فوكس دروب. '.repeat(120),
    publishedAt: inDays(-9),
    pending: false,
  }),
  answer('/customer/location', { state: 'served', zone: { id: uid(77), name: 'الحي الشمالي' } }),
  answer('/orders/active', { orders: running }),
  answer('/customer/orders/[^/]+/route', {
    captain: { latitude: 36.587, longitude: 37.045, recordedAt: minutesAgo(0) },
    destination: { latitude: 36.59, longitude: 37.046 },
    route: null,
  }),
  ...[...running, delivered].map((each) => answer(`/customer/orders/${each.id}$`, { order: each })),
  answer('/customer/orders/[^/?]+$', { order: delivered }),
  answer('/customer/orders(\\?|$)', { orders, next: null }),
  ...restaurants.map((each) => answer(`/customer/restaurants/${each.id}(\\?|$)`, page(each))),
  answer('/restaurants\\?', home),
  answer('/categories', { categories }),
  answer('/contact', { phone: '+963944000000', whatsapp: '+963944000000' }),
  answer('/account-state', { reviewStop: false, block: null, dues: null, office: null }),
  { path: /\/platform/, method: 'GET', merge: { hours: { open: true, opensAt: null } } },
  // The session is read and renewed on the server; nothing else is written there.
  { path: /\/customer\/auth\/(?!sign-out)/, method: null },
  { path: /./, method: 'POST|PUT|PATCH|DELETE', refuse: true },
];
