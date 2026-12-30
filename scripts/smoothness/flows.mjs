// What measure.mjs presses, screen by screen, as a person would reach it. A new
// screen adds a flow of a few lines. The places are those of a screen 1080 wide
// and 2340 high; a text is looked for instead, wherever it stands.
//
// A flow never presses what leaves the app (a call, WhatsApp, a store) or asks
// the phone for a permission.
import { cooking, longMenu, noAddresses, riding, session, takes } from './answers.mjs';

const swipe = (from, to, ms) => `input swipe 577 ${from} 577 ${to} ${ms}`;

/** A step: its name, a shell line or a text to press, and how long to look at it. */
const step = (name, does, ms = 1100) => ({ name, does, ms });
/** A step on the way to what is measured. */
const way = (does, ms = 1400) => ({ does, ms });
const back = 'input keyevent 4';
const tab = {
  home: 'input tap 931 2171',
  search: 'input tap 681 2171',
  orders: 'input tap 425 2171',
  account: 'input tap 172 2171',
};
const cartBar = 'input tap 540 1966';
const down = way(swipe(1743, 700, 600), 900);
/** By what its card says: the name alone is also on a past order's. */
const firstCard = /^شاورما الزاوية، شاورما/;
const scroll = step(
  'scroll',
  [swipe(1743, 703, 600), swipe(1743, 703, 600), swipe(703, 1743, 600), swipe(703, 1743, 600)].join(
    '; ',
  ),
  700,
);
const fling = step(
  'fling',
  [swipe(1743, 843, 80), swipe(1743, 843, 80), swipe(843, 1743, 80), swipe(843, 1743, 80)].join(
    '; sleep 0.5; ',
  ),
  1200,
);

export const flows = {
  /**
   * How long to look at the start of the app: the opening scene, and the home
   * after it. It needs no local server, and a refused refresh leaves the phone's
   * own session as it is.
   */
  opening: { opens: 4000, extra: [{ path: /\/auth\//, status: 500 }, ...session] },
  home: { steps: [scroll, fling, step('pull', swipe(700, 1700, 350), 1600)] },
  category: { steps: [down, step('choose', /^برغر/), step('all', /^الكل/)] },
  restaurant: {
    steps: [
      down,
      step('open', firstCard, 1600),
      scroll,
      fling,
      step('choose', /^الوجبات/, 1500),
      step('find', 'ابحث في القائمة', 1500),
      step('keys-away', back),
      step('found', back),
      step('close', back, 1300),
    ],
  },
  menu: {
    extra: [longMenu(0), ...session],
    steps: [
      down,
      step('open', firstCard, 2000),
      scroll,
      fling,
      step('choose', /^الوجبات/, 1500),
      step('close', back, 1300),
    ],
  },
  sections: {
    steps: [down, step('open', /عرض الكل: الأقرب/, 1700), scroll, step('close', back, 1300)],
  },
  item: {
    steps: [
      down,
      way(firstCard, 1600),
      down,
      step('open', /^شاورما دجاج عربي 1/, 1500),
      step('miss', /^أضف/, 1800),
      step('size', /كبير$/, 700),
      scroll,
      fling,
      step('close', back, 1300),
      way(/^شاورما دجاج عربي 1/, 1500),
      way(/كبير$/, 700),
      step('add', /^أضف/, 1500),
    ],
  },
  counter: {
    steps: [
      down,
      way(firstCard, 1600),
      down,
      step('first', /^أضف برغر لحم دبل 2/, 1500),
      step('more', /^زد برغر لحم دبل 2/, 1200),
      step('less', /^أنقص برغر لحم دبل 2/, 1200),
      step('last-off', /^احذف برغر لحم دبل 2/, 1300),
      step('close', back, 1300),
    ],
  },
  note: {
    steps: [
      down,
      way(firstCard, 1600),
      down,
      way(/^برغر/, 1500),
      step('write', /بدون بصل/, 1500),
      step('letters', 'input text b; input text u; input text r', 900),
      step('keys-away', back),
      step('close', back, 1300),
    ],
  },
  /**
   * Over a cart of «شاورما الزاوية», put in it by hand: four lines, whose first
   * brings a free delivery with one more. Each round leaves it as it was.
   */
  cart: {
    steps: [
      step('open-home', cartBar, 1500),
      step('close-home', back, 1300),
      down,
      way(firstCard, 1600),
      step('open', /^السلة، العدد/, 1500),
      step('free', /^زد /, 1500),
      step('not-free', /^أنقص /, 1500),
      step('remove', /^احذف /, 1500),
      step('undo', 'تراجع', 1500),
      scroll,
      step('close', back, 1300),
    ],
  },
  /** The same cart, with its last line gone from the menu. */
  cartwaits: {
    extra: [{ path: /\/customer\/quote/, method: 'POST', made: 'quote', lastGone: true }],
    steps: [way(cartBar, 1800), step('review', /^راجع/, 1600), step('close', back, 1300)],
  },
  checkout: {
    steps: [
      way(cartBar, 1500),
      step('open', /^متابعة/, 1800),
      scroll,
      step('code', /^تطبيق/, 1500),
      step('code-off', /^إزالة/, 1500),
      way(swipe(1743, 1043, 600), 900),
      // The phone may remember one.
      way(/^لم أحدد/, 1300),
      step('currency', /دولار أمريكي$/, 1300),
      step('currency-off', /^لم أحدد/, 1300),
      way(swipe(1043, 1743, 600), 900),
      step('close', back, 1300),
      step('close-cart', back, 1300),
    ],
  },
  /** The same cart, for a place that is not saved: its form, and what is missing in it. */
  checkoutform: {
    extra: [noAddresses],
    steps: [
      way(cartBar, 1500),
      way(/^متابعة/, 1800),
      way(swipe(1743, 1343, 600), 900),
      step('recipient', /شخص آخر يستلم$/, 1300),
      step('missing', /^تأكيد الطلب/, 1700),
    ],
  },
  /**
   * An order that is sent, to the made-up answers only. It leaves the cart empty, so
   * each round fills it first, and the flows over a cart run before this one.
   */
  sent: {
    extra: [...takes],
    steps: [
      down,
      way(firstCard, 1600),
      down,
      // The cart made by hand may hold it already.
      way(/^(أضف|زد) برغر لحم دبل 2/, 1500),
      way(/^السلة، العدد/, 1500),
      way(/^متابعة/, 1800),
      step('send', /^تأكيد الطلب/, 2600),
      scroll,
      step('close', back, 1300),
    ],
  },
  search: {
    steps: [
      step('tab', tab.search, 1800),
      way('input text b; input text u; input text r', 1800),
      step('keys-away', back),
      scroll,
      fling,
    ],
  },
  orders: { steps: [step('tab', tab.orders, 1500), scroll, fling] },
  active: {
    running: [cooking],
    steps: [
      step('open', /بيت المشاوي/, 1600),
      scroll,
      step('cancel', 'إلغاء الطلب', 1400),
      step('cancel-away', back),
      step('close', back, 1300),
    ],
  },
  ride: {
    running: [riding],
    steps: [step('open', /بيت المشاوي/, 2600), step('close', back, 1300)],
  },
  account: {
    steps: [
      step('tab', tab.account),
      scroll,
      step('addresses', 'عناويني', 1400),
      step('addresses-back', back, 1200),
      step('codes', 'أكوادي', 1400),
      step('codes-back', back, 1200),
    ],
  },
  profile: {
    steps: [
      way(tab.account),
      way('بياناتي'),
      step('birthday', /^تاريخ الميلاد/, 1300),
      step('wheel', 'input swipe 577 2000 577 1800 120', 1300),
      step('birthday-away', back, 1000),
    ],
  },
  suggest: {
    extra: [{ path: /\/customer\/search/, method: 'GET', body: { restaurants: [], items: [] } }],
    steps: [
      way(tab.search, 1800),
      way('input text z; input text z', 1500),
      step('open', 'لم تجده؟ أخبرنا', 1500),
      way('ملاحظة (اختياري)'),
      step('keys-away', back),
      step('close', back, 1200),
    ],
  },
  place: { steps: [step('open', 'input tap 700 190', 1200), step('close', back, 1300)] },
  tabs: {
    steps: ['search', 'orders', 'account', 'home'].map((name) => step(name, tab[name], 1300)),
  },
};
