/* The chosen mix: the first direction's home, restaurant and motion, with the order on a plate, in FOX DROP's colours.
   Two strengths of orange: calm and bold. Loaded after dirs.js; its two entries replace the first five. */
/* global window, document, $, $$, D, PLACE, RS, SP, STEPS, STEP_OF, actions, anim, art, backBtn, burst, captain, cardAttr, eta, fox, ic */
/* global makeRect, mapSvg, mark, nav, near, nm, orderR, orderTotal, phone, pic, plain, rate, rv, steps, summary, swapText */
const ORANGE = '#ff6e31';
const BLUE = '#03428e';

const mixHome = (bold) => () => {
  const h = RS[0];
  const half = (r, t, cls) =>
    `<div class="a-half t-${cls}" ${cardAttr(r)} data-s="box"><span class="a-hh"><b>${t}</b>${ic('go', 18)}</span>${nm(r)}<small>${r.deal || `${r.short} · ${eta(r.eta)}`}</small>${pic(r.art, 1)}</div>`;
  const row = (r) =>
    `<div class="a-row ${r.closed ? 'shut' : ''}" ${cardAttr(r)}><span class="a-tile t-${r.tone}" data-s="box"></span>${pic(r.art, 1)}<span class="a-rt">${nm(r)}<small>${r.closed || `${r.short} · ${r.fee ? `توصيل ${plain(r.fee)}` : 'توصيل مجاني'}`}</small></span><span class="a-re">${rate(r)}<small>${r.closed ? '' : eta(r.eta)}</small></span></div>`;
  return `<div class="scroll"><header class="a-top"><span class="a-logo">${mark('ivory')}</span><button class="a-word" data-act="soon"><small>التوصيل إلى</small><b>${PLACE}${ic('down', 16)}</b></button><button class="rb" data-act="soon" aria-label="البحث">${ic('search')}</button></header>
    <div class="a-hero m-hero" ${cardAttr(h)} data-s="box"><small data-s="name" data-k="txt">${h.name}</small><strong>${bold ? 'توصيل <br>مجاني' : 'توصيل مجاني'}</strong><span class="a-chip">${rate(h)}${h.cats}</span>${pic(h.art, 1)}<div class="a-duo"><span><i>${ic('clock', 18)}</i><small>يصلك خلال</small><b>${eta(h.eta)}</b></span><span><i>${ic('bag', 18)}</i><small>الحد الأدنى</small><b>${plain(h.min)}</b></span></div></div>
    <div class="a-halves">${half(RS[3], 'الأكثر طلباً', 'd')}${half(RS[2], 'العروض', 'c')}</div>
    <div class="sh"><h2>الأقرب إليك</h2><button data-act="soon">الكل</button></div>
    <div class="a-list">${near.map(row).join('')}</div></div>
    ${nav('a-nav', `<button class="a-mid" data-act="cart" data-s="cart" aria-label="السلة">${ic('bag')}<em data-badge hidden></em></button>`)}`;
};

const mixOrder = () => `<div class="c-bg" data-s="cart" data-k="box"></div><i class="m-wash"></i><div class="scroll"><div class="bar" data-in>${backBtn()}<b>طلبك <bdi dir="ltr">#10423</bdi></b><button class="rb" data-act="help" aria-label="مساعدة">${ic('help')}</button></div>
    <div class="c-ring" data-in><svg viewBox="0 0 300 300" aria-hidden="true">${[0, 1, 2, 3, 4].map((i) => `<circle class="c-seg" cx="150" cy="150" r="136" pathLength="5" stroke-dashoffset="${-i - 0.11}"/>`).join('')}<circle class="c-fill" cx="150" cy="150" r="136" pathLength="5"/></svg><div class="c-plate"></div><div class="sc"></div></div>
    <p class="m-st" data-in data-o="nth"></p><h1 data-in data-o="title"></h1><p class="c-sub" data-in data-o="sub"></p>
    <div class="m-two" data-in><span><small data-o="tl"></small><strong data-o="time"></strong></span><span><small data-o="nl"></small><strong data-o="next"></strong></span></div>${steps()}
    ${rv(6, 6, `<button class="b1" data-act="back"><span>العودة إلى الرئيسية</span></button>`)}${rv(2, 5, captain())}${rv(4, 5, `<div class="mapb">${mapSvg()}</div>`)}${summary()}${actions()}</div>`;

/* How long each step takes in this demo. The ring's current part fills over it and stops short: only the next stage completes it. */
const FILL = [2600, 7600, 7600, 7600, 5600, 3200];
const mixStage = (tint, end, bits, draw = art) => (root, n, prev, inst) => {
  const r = orderR();
  const st = STEP_OF[n];
  const dish = art(r.art);
  const [key, html] = [
    ['wait', fox('order-stages/fox-order-waiting')],
    ['dish', dish],
    ['dish', dish],
    ['bag', art('bag')],
    ['scooter', draw('scooter')],
    ['door', draw('door')],
    ['done', fox('order-stages/fox-order-delivered')],
  ][n];
  window.scene($('.sc', root), html, key, inst, [{ opacity: 0, transform: 'scale(.4) rotate(-120deg)' }, { opacity: 1, transform: 'none' }]);
  root.style.setProperty('--tone', n === 6 && inst ? end : tint(r));
  root.style.setProperty('--end', end);
  if (n === 6 && !inst) {
    /* The last colour opens as a circle from the plate, so the two never mix into a muddy tone. */
    const c = makeRect(phone)($('.c-plate', root).getBoundingClientRect());
    const from = `at ${c.x + c.w / 2}px ${c.y + c.h / 2}px)`;
    anim($('.m-wash', root), [{ clipPath: `circle(${c.w / 2}px ${from}` }, { clipPath: `circle(900px ${from}` }], { duration: 620, easing: 'cubic-bezier(.45,.05,.3,1)', fill: 'both' });
  }
  $$('.c-seg', root).forEach((s, i) => s.classList.toggle('on', i < st || n === 6));
  const fill = $('.c-fill', root);
  if (n === 6) fill.style.opacity = 0;
  else if (fill.dataset.st !== String(st)) {
    fill.dataset.st = st;
    fill.style.opacity = 1;
    fill.style.strokeDashoffset = -st - 0.11;
    fill.getAnimations().forEach((a) => a.cancel());
    anim(fill, [{ strokeDasharray: '0.06 4.94' }, { strokeDasharray: '0.58 4.42' }], { duration: FILL[n], easing: 'linear', fill: 'both' });
  }
  swapText($('[data-o=nth]', root), `المرحلة ${st + 1} من 5`);
  swapText($('[data-o=nl]', root), n === 6 ? 'دفعت نقداً' : 'بعدها');
  swapText($('[data-o=next]', root), n === 6 ? plain(orderTotal()) : STEPS[st + 1]);
  if (n === 6 && !inst) setTimeout(() => burst(phone, $('.sc', root), bits), 380);
};

/* The empty cart: the fox in a sheet that rises from the bottom. */
function emptyCart() {
  const el = document.createElement('div');
  el.className = 'm-sheet';
  el.innerHTML = `<i class="m-shade" data-act="shut"></i><section role="dialog" aria-modal="true" aria-label="السلة فارغة">${fox('scenes/fox-scene-empty-cart')}<h2>سلتك فارغة</h2><p>اختر مطعماً وأضف وجبتك الأولى.</p><button class="b1" data-act="shut">تصفّح المطاعم</button></section>`;
  phone.appendChild(el);
  anim($('.m-shade', el), [{ opacity: 0 }, { opacity: 1 }], { duration: 220, easing: 'linear' });
  anim($('section', el), [{ transform: 'translateY(100%)' }, { transform: 'none' }], { ...SP.sheet });
  $('.b1', el).focus({ preventScroll: true });
}
function shutSheet() {
  const el = $('.m-sheet', phone);
  if (!el) return;
  anim($('.m-shade', el), [{ opacity: 1 }, { opacity: 0 }], { duration: 200, easing: 'linear', fill: 'both' });
  anim($('section', el), [{ transform: 'none' }, { transform: 'translateY(100%)' }], { duration: 240, easing: 'cubic-bezier(.5,0,.8,.4)', fill: 'both' }).then(() => {
    el.remove();
    $('.a-mid', phone)?.focus({ preventScroll: true });
  });
}
phone.addEventListener('click', (e) => e.target.closest('[data-act=shut]') && shutSheet());
phone.addEventListener('keydown', (e) => e.key === 'Escape' && shutSheet());

const first = D[0];
const TINT = { sh: '#ffd7b0', ms: '#ffc7b5', pz: '#ffe6a3', br: '#cde0fb', kn: '#f9d6e0' };
const shared = { rest: first.rest, order: mixOrder, empty: emptyCart, tour: '.a-row[data-r=br]', sample: ['br', { b1: 1, b3: 1 }] };
D.splice(
  0,
  D.length,
  {
    ...shared,
    name: 'البرتقالي الهادئ',
    key: 'calm',
    cls: 'd1 mx mx-a',
    home: mixHome(false),
    stage: mixStage((r) => TINT[r.id], ORANGE, [BLUE, '#fff', '#ffe6a3', '#cde0fb']),
  },
  {
    ...shared,
    name: 'البرتقالي الأجرأ',
    key: 'bold',
    cls: 'd1 mx mx-b',
    home: mixHome(true),
    rest: (r) => first.rest(r).replace('class="bar"', 'class="bar over"'),
    stage: mixStage(() => ORANGE, BLUE, [ORANGE, '#fff', '#ffd15c', '#9cc6ff']),
  },
);
window.MIX_NOTES = [
  {
    pg: '#f1ebdf',
    ink: '#0b2350',
    sw: ['#ff6e31', '#03428e', '#ffd7b0', '#ffe6a3', '#cde0fb'],
    idea: 'ورق دافئ وبطاقة برتقالية واحدة تقود العين. الأزرق لكل ما يُضغط، ولكل مطعم لونه الهادئ.',
    move: 'افتح «برغر الساحة» من القائمة: لونه الأزرق الفاتح يصير تذكرة، ثم يملأ شاشة الطلب. عند التسليم فقط تصير الشاشة برتقالية.',
    weak: 'أقل لفتاً للنظر من بعيد. من يرى شاشة المطعم وحدها قد يتذكر الأزرق قبل البرتقالي.',
  },
  {
    pg: '#ffd9c6',
    ink: '#0b2350',
    sw: ['#ff6e31', '#03428e', '#ffbd8a', '#ffd768', '#a9ccff'],
    idea: 'البرتقالي يملأ أعلى الشاشة بلا إطار، وهو لون الخطوة التالية دائماً: السلة والاتصال والعودة. لون المطعم أيضاً يصل إلى الحواف.',
    move: 'أضف وجبتين وافتح السلة: الزر البرتقالي يكبر حتى يصير شاشة الطلب كلها. عند التسليم تنقلب زرقاء.',
    weak: 'البرتقالي يملأ شاشة الطلب كلها، فيصعب أن ينبّه إلى شيء عاجل. ويحتاج انضباطاً في بقية الشاشات حتى لا يُتعب العين.',
  },
];
