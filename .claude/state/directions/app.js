/* Sample data, the shared pieces and the prototype's behaviour. Each direction only draws. */
/* global window, document, location, getComputedStyle */
/* global M, SP, anim, burst, calm, eta, fly, ic, money, morph, numHtml, plain, pop, ride, setNum, stopTour, swapText, ui */
const BRAND = location.protocol === 'file:' ? '../../../docs/brand/' : 'brand/';
const fox = (p, cls = '') => `<img class="fox ${cls}" src="${BRAND}character/${p}.svg" alt="" draggable="false">`;
const mark = (n, cls = '') => `<img class="mark ${cls}" src="${BRAND}logo/mark/mark-${n}.svg" alt="">`;

const I = (id, name, desc, price, k, off) => ({ id, name, desc, price, art: k, off });
const RS = [
  {
    id: 'sh', name: 'شاورما الزاوية', cats: 'شاورما · سندويش', short: 'شاورما', rate: '4.8', n: 312, eta: '25–35', fee: 0, min: 100, free: 300, art: 'shawarma', tone: 'a',
    menu: [
      ['الأكثر طلباً', [I('s1', 'شاورما عربي', 'مقطّعة مع ثوم ومخلل وبطاطا', 145, 'shawarma'), I('s2', 'وجبة بروستد', 'أربع قطع مع ثوم وخبز', 210, 'chicken'), I('s3', 'بطاطا مقلية', 'علبة وسط مع كاتشب', 55, 'fries')]],
      ['سندويش', [I('s4', 'سندويش شاورما', 'خبز صاج، ثوم، مخلل', 75, 'shawarma'), I('s5', 'برغر دجاج', 'صدر مقرمش وجبنة', 95, 'burger'), I('s6', 'سندويش فلافل', 'طحينة وخضار', 45, 'falafel', 'يتوفر غداً')]],
      ['مشروبات', [I('s7', 'عصير برتقال', 'طازج، 400 مل', 50, 'juice')]],
    ],
  },
  {
    id: 'ms', name: 'بيت المشاوي', cats: 'مشاوي · مقبلات', short: 'مشاوي', rate: '4.6', n: 188, eta: '35–45', fee: 20, min: 150, free: 500, art: 'kebab', tone: 'b', deal: 'خصم 20% · رمز AZ20',
    menu: [
      ['مشاوي', [I('m1', 'كباب حلبي', 'ثلاثة أسياخ مع خبز', 240, 'kebab'), I('m2', 'شيش طاووق', 'سيخان مع ثوم', 215, 'kebab'), I('m3', 'فروج مشوي', 'نصف فروج مع بطاطا', 190, 'chicken')]],
      ['مقبلات', [I('m4', 'فتوش', 'خضار ودبس رمان', 60, 'salad'), I('m5', 'فلافل', 'ثماني حبات مع طحينة', 50, 'falafel')]],
      ['مشروبات', [I('m6', 'عصير برتقال', 'طازج، 400 مل', 50, 'juice')]],
    ],
  },
  {
    id: 'pz', name: 'فرن السوق', cats: 'بيتزا · معجنات', short: 'بيتزا', rate: null, n: 0, eta: '30–40', fee: 15, min: 80, free: 350, art: 'pizza', tone: 'c', deal: 'خصم 15% · رمز AZ15',
    menu: [
      ['بيتزا', [I('p1', 'بيتزا بيبروني', 'وسط، ثماني قطع', 185, 'pizza'), I('p2', 'بيتزا خضار', 'فليفلة وزيتون وفطر', 160, 'pizza')]],
      ['جانبية', [I('p3', 'بطاطا مقلية', 'علبة وسط', 55, 'fries'), I('p4', 'سلطة', 'خضار الموسم', 60, 'salad')]],
      ['مشروبات', [I('p5', 'عصير برتقال', 'طازج، 400 مل', 50, 'juice')]],
    ],
  },
  {
    id: 'br', name: 'برغر الساحة', cats: 'برغر · بطاطا', short: 'برغر', rate: '4.7', n: 96, eta: '20–30', fee: 15, min: 90, free: 400, art: 'burger', tone: 'd',
    menu: [
      ['برغر', [I('b1', 'برغر لحم', 'لحم، جبنة، صوص الساحة', 130, 'burger'), I('b2', 'برغر مزدوج', 'قطعتا لحم وجبنة مضاعفة', 190, 'burger')]],
      ['جانبية', [I('b3', 'بطاطا مقلية', 'علبة كبيرة', 65, 'fries'), I('b4', 'قطع دجاج', 'ست قطع مقرمشة', 90, 'chicken')]],
      ['مشروبات', [I('b5', 'عصير برتقال', 'طازج، 400 مل', 50, 'juice')]],
    ],
  },
  {
    id: 'kn', name: 'حلويات الياسمين', cats: 'كنافة · حلويات', short: 'حلويات', rate: '4.9', n: 241, eta: '25–35', fee: 15, min: 70, free: 300, art: 'knafeh', tone: 'e', closed: 'مغلق — يفتح غداً 10:00 ص',
    menu: [['حلويات', [I('k1', 'كنافة بالجبن', 'صحن مع قطر وفستق', 85, 'knafeh')]]],
  },
];
const byId = (id) => RS.find((r) => r.id === id);
const itemsOf = (r) => r.menu.flatMap((m) => m[1]);
const PLACE = 'البيت، حي المحطة';
const CAPTAIN = 'أحمد';
const DUE = '7:45 م';

/* 0 placed · 1 accepted · 2 captain assigned · 3 ready · 4 picked up · 5 at the door · 6 delivered */
const STEPS = ['تأكيد المطعم', 'التحضير', 'في الطريق', 'عند الباب', 'التسليم'];
const STEP_OF = [0, 1, 1, 1, 2, 3, 4];
const stageText = (n, r) =>
  [
    ['بانتظار تأكيد المطعم', `أرسلنا طلبك إلى ${r.name}`],
    ['المطعم يحضّر طلبك', 'وافق المطعم على طلبك'],
    ['المطعم يحضّر طلبك', `الكابتن ${CAPTAIN} في طريقه إلى المطعم`],
    ['طلبك جاهز', 'الكابتن يستلم طلبك الآن'],
    ['في الطريق إليك', `الكابتن ${CAPTAIN} استلم طلبك`],
    ['الكابتن عند الباب', `الكابتن ${CAPTAIN} بانتظارك`],
    ['تم التسليم', 'بالعافية!'],
  ][n];

/* Shared pieces: same content everywhere, dressed by each direction's CSS. */
const rate = (r) => (r.rate ? `<span class="rate">${ic('star', 15)}<b>${r.rate}</b></span>` : `<span class="rate new">جديد</span>`);
const fee = (r) => (r.fee ? `<span class="fee">توصيل ${plain(r.fee)}</span>` : `<span class="fee free">توصيل مجاني</span>`);
const heart = () => `<button class="heart" data-act="heart" aria-label="أضف إلى المفضلة" aria-pressed="false">${ic('heart', 20)}</button>`;
const backBtn = () => `<button class="rb" data-act="back" aria-label="رجوع">${ic('back')}</button>`;
const qty = (it, closed) =>
  it.off || closed
    ? `<span class="off">${it.off || 'مغلق'}</span>`
    : `<span class="qty" data-item="${it.id}" data-q="${S.cart[it.id] || 0}"><button class="q-m" data-act="dec" aria-label="أنقص ${it.name}">${ic('minus', 18)}</button>${numHtml(S.cart[it.id] || 0)}<button class="q-p" data-act="add" aria-label="أضف ${it.name}">${ic('plus', 20)}</button></span>`;
const cats = (r) =>
  `<div class="cats" data-in>${r.menu.map((m, i) => `<button data-act="cat" data-i="${i}" class="${i ? '' : 'on'}">${m[0]}</button>`).join('')}<span class="cpill"></span></div>`;
const cartbar = (cls = '', inner) =>
  `<button class="cartbar ${cls}" data-act="cart" data-s="cart" ${count() ? '' : 'hidden'}>${inner || `<span class="cb-n">${numHtml(count(), 'count')}</span><span class="cb-t">السلة</span><span class="cb-s">${money(sum(), 'sum')}</span>`}</button>`;
const steps = () => `<ol class="steps" data-in>${STEPS.map((s) => `<li><i>${ic('check', 14)}</i><span>${s}</span></li>`).join('')}</ol>`;
const rv = (from, to, html, cls = '') => `<div class="rv ${cls}" data-from="${from}" data-to="${to}"><div>${html}</div></div>`;
const captain = () =>
  `<div class="cap"><span class="cap-f">${fox('heads/fox-head-riding')}</span><span class="cap-t"><b>الكابتن ${CAPTAIN}</b><small>دراجة نارية</small></span><span class="cap-c" data-from="4" data-to="5"><button data-act="call" aria-label="اتصال بالكابتن">${ic('phone', 20)}<span>اتصال</span></button></span></div>`;
const lines = () => {
  const r = orderR();
  const all = itemsOf(r);
  const c = Object.keys(S.order).length ? S.order : {};
  return all.filter((i) => c[i.id]).map((i) => ({ ...i, q: c[i.id] }));
};
const summary = () => {
  const r = orderR();
  const ls = lines();
  const t = orderTotal();
  return `<section class="sum" data-in><h3>${r.name}</h3>${ls
    .map((l) => `<p><span><bdi dir="ltr">${l.q}×</bdi> ${l.name}</span>${plain(l.q * l.price)}</p>`)
    .join('')}<p><span>رسوم التوصيل</span>${orderFee() ? plain(orderFee()) : '<em>مجاني</em>'}</p><p class="tot"><span>المجموع<small>نقداً عند الاستلام</small></span><span>${plain(t)}<small><bdi dir="ltr">${(t / 42).toFixed(2)} $</bdi></small></span></p><p class="adr">${ic('pin', 18)}<span>${PLACE}</span></p></section>`;
};
const actions = () =>
  `<div class="acts" data-in><button class="b2" data-act="help">${ic('help', 20)}<span>مساعدة</span></button><span class="b-x" data-from="0" data-to="0"><button class="b3" data-act="cancel">إلغاء الطلب</button></span></div>`;
const NAV = [['home', 'الرئيسية'], ['search', 'البحث'], ['orders', 'طلباتي'], ['user', 'حسابي']];

const S = { d: 0, cart: {}, rid: null, order: {}, orid: null, stage: 0, scr: 'home', busy: false, auto: true };
const D = [];
const count = () => Object.values(S.cart).reduce((a, b) => a + b, 0);
const curR = () => byId(S.rid) || RS[0];
const orderR = () => byId(S.orid) || RS[0];
/* One cart, from one restaurant, kept while the customer looks at others. */
const cartR = () => RS.find((r) => itemsOf(r).some((i) => S.cart[i.id])) || curR();
const sum = () => itemsOf(cartR()).reduce((a, i) => a + (S.cart[i.id] || 0) * i.price, 0);
const orderFood = () => lines().reduce((a, l) => a + l.q * l.price, 0);
/* Delivery is free from the amount the restaurant's page promises. */
const orderFee = () => (orderR().free && orderFood() >= orderR().free ? 0 : orderR().fee);
const orderTotal = () => orderFood() + orderFee();

const $ = (q, r = document) => r.querySelector(q);
const $$ = (q, r = document) => [...r.querySelectorAll(q)];
const phone = $('#phone');
let L = {};
let srcCard = null;
let stageTimer = 0;
let epoch = 0;

function layer(name, html) {
  const el = document.createElement('div');
  el.className = `scr ${name}`;
  el.innerHTML = html;
  phone.appendChild(el);
  return el;
}
function boot(d, scr = 'home') {
  epoch++;
  clearTimeout(stageTimer);
  Object.assign(S, { d, cart: {}, rid: null, order: {}, orid: null, stage: 0, scr: 'home', busy: false });
  phone.className = `phone ${D[d].cls || `d${d + 1}`}`;
  phone.innerHTML = '<i class="isle"></i>';
  L = {};
  L.home = layer('home', D[d].home());
  ready(L.home);
  D[d].homeReady?.(L.home);
  if (scr !== 'home') jump(scr);
  else ui();
}
function jump(scr) {
  clearTimeout(stageTimer);
  epoch++;
  S.busy = false;
  $$('.ov,.fly,.bit,.m-sheet', phone).forEach((e) => e.remove());
  ['rest', 'order'].forEach((k) => {
    L[k]?.remove();
    delete L[k];
  });
  L.home.style.visibility = '';
  $$('[style*="visibility"]', L.home).forEach((e) => (e.style.visibility = ''));
  srcCard = null;
  S.scr = scr;
  if (scr === 'rest') {
    S.rid = S.rid && !curR().closed ? S.rid : 'sh';
    L.rest = layer('rest', D[S.d].rest(curR()));
    ready(L.rest);
    restReady();
    srcCard = $(`[data-r="${S.rid}"]`, L.home);
  }
  if (scr === 'order') {
    prepareOrder();
    L.order = layer('order', D[S.d].order(orderR()));
    ready(L.order);
    setStage(0, true);
  }
  if (scr !== 'home') L.home.style.visibility = 'hidden';
  if (scr !== 'home') anim(L[scr], [{ opacity: 0 }, { opacity: 1 }], { duration: 260 });
  ui();
}
function ready(root) {
  $$('.cats,.nav', root).forEach((c) => pill(c, true));
  $$('img', root).forEach((i) => (i.draggable = false));
}
function prepareOrder() {
  const [id, items] = D[S.d].sample || ['sh', { s1: 1, s7: 2 }];
  const r = count() ? cartR() : byId(id);
  S.orid = r.id;
  S.order = count() ? { ...S.cart } : { ...items };
}

/* The selection pill stretches: its leading edge is quicker than its trailing one. */
function pill(box, instant) {
  const on = $('.on', box);
  const p = $('.cpill,.npill', box);
  if (!on || !p) return;
  const a = { l: p.offsetLeft, r: box.scrollWidth - p.offsetLeft - p.offsetWidth };
  const b = { l: on.offsetLeft, r: box.scrollWidth - on.offsetLeft - on.offsetWidth };
  p.style.left = b.l + 'px';
  p.style.width = on.offsetWidth + 'px';
  p.style.right = 'auto';
  if (instant) return;
  const W = box.scrollWidth;
  const toLeft = b.l < a.l;
  const kf = [];
  const f = (sp, t) => {
    const m = sp.easing.slice(7, -1).split(',');
    const i = Math.min(m.length - 1, (t / sp.duration) * (m.length - 1));
    const lo = Math.floor(i);
    return +m[lo] + (+m[Math.min(lo + 1, m.length - 1)] - +m[lo]) * (i - lo);
  };
  const T = SP.trail.duration;
  for (let i = 0; i <= 30; i++) {
    const t = (i / 30) * T;
    const l = a.l + (b.l - a.l) * f(toLeft ? SP.lead : SP.trail, t);
    const r = a.r + (b.r - a.r) * f(toLeft ? SP.trail : SP.lead, t);
    kf.push({ left: l + 'px', width: Math.max(20, W - l - r) + 'px' });
  }
  anim(p, kf, { duration: T, easing: 'linear' });
}

async function openRest(card) {
  if (S.busy) return;
  S.busy = true;
  const my = epoch;
  const rid = card.dataset.r;
  S.rid = rid;
  srcCard = card;
  L.rest?.remove();
  L.rest = layer('rest', D[S.d].rest(curR()));
  ready(L.rest);
  L.rest.style.visibility = 'hidden';
  D[S.d].leave?.(L.home, card);
  await morph(phone, card, L.rest, true);
  if (my !== epoch) return;
  L.home.style.visibility = 'hidden';
  S.scr = 'rest';
  S.busy = false;
  restReady();
  ui();
}
function restReady() {
  const sc = $('.scroll', L.rest);
  const secs = $$('[data-sec]', L.rest);
  const box = $('.cats', L.rest);
  if (!sc || !box) return;
  const pick = () => {
    L.rest.classList.toggle('scrolled', sc.scrollTop > (D[S.d].nameAt || 235));
    if (sc.dataset.lock) return;
    const top = box.getBoundingClientRect().bottom + 30;
    let i = 0;
    secs.forEach((s, k) => s.getBoundingClientRect().top < top && (i = k));
    if (sc.scrollTop + sc.clientHeight > sc.scrollHeight - 4 && sc.scrollTop > 40) i = secs.length - 1;
    const b = $$('button', box)[i];
    if (!b.classList.contains('on')) {
      $('.on', box).classList.remove('on');
      b.classList.add('on');
      pill(box);
    }
  };
  sc.addEventListener('scroll', pick, { passive: true });
}
async function back() {
  if (S.busy) return;
  const my = epoch;
  S.busy = true;
  clearTimeout(stageTimer);
  const from = S.scr;
  const top = L[from];
  L.home.style.visibility = 'visible';
  if (from === 'order') L.rest?.remove();
  D[S.d].enter?.(L.home, srcCard);
  if (from === 'rest' && srcCard) await morph(phone, srcCard, top, false);
  else {
    await anim(top, [{ transform: 'none', opacity: 1 }, { transform: 'translateY(40px) scale(.97)', opacity: 0 }], { duration: 300, fill: 'both' });
  }
  if (my !== epoch) return;
  top.remove();
  delete L[from];
  if (from === 'order') delete L.rest;
  S.scr = 'home';
  S.busy = false;
  syncCart();
  ui();
}
async function openCart(bar) {
  if (S.busy || !count()) return;
  S.busy = true;
  const my = epoch;
  prepareOrder();
  const from = L[S.scr];
  L.order = layer('order inst', D[S.d].order(orderR()));
  ready(L.order);
  setStage(0, true);
  L.order.style.visibility = 'hidden';
  await morph(phone, bar, L.order, true);
  if (my !== epoch) return;
  L.order.classList.remove('inst');
  from.style.visibility = 'hidden';
  S.cart = {};
  syncCart();
  S.scr = 'order';
  S.busy = false;
  ui();
  plan();
}
function syncCart() {
  $$('.cartbar', phone).forEach((b) => {
    const has = count() > 0;
    if (has && b.hidden) {
      b.hidden = false;
      $$('[data-num]', b).forEach((n) => setNum(n, n.dataset.num === 'sum' ? sum() : count()));
      anim(b, [{ opacity: 0, transform: 'translateY(60px) scale(.9)' }, { opacity: 1, transform: 'none' }], { ...SP.soft });
    } else if (!has && !b.hidden) {
      anim(b, [{ opacity: 1, transform: 'none' }, { opacity: 0, transform: 'translateY(40px) scale(.94)' }], { duration: 200 }).then(() => count() || (b.hidden = true));
    }
    if (has) $$('[data-num]', b).forEach((n) => setNum(n, n.dataset.num === 'sum' ? sum() : count()));
    b.classList.toggle('has', has);
  });
  $$('.qty', phone).forEach((q) => {
    const v = S.cart[q.dataset.item] || 0;
    q.dataset.q = v;
    if (v) setNum($('.num', q), v);
  });
  $$('[data-badge]', phone).forEach((b) => {
    b.hidden = !count();
    if (count()) b.textContent = count();
  });
}
function change(btn, by) {
  const q = btn.closest('.qty');
  const id = q.dataset.item;
  /* A dish from another restaurant starts a new cart: a direction that draws the question asks first. */
  if (by > 0 && count() && cartR() !== curR()) {
    if (D[S.d].swap) return D[S.d].swap(btn, cartR(), curR());
    S.cart = {};
  }
  const v = Math.max(0, Math.min(20, (S.cart[id] || 0) + by));
  if (v) S.cart[id] = v;
  else delete S.cart[id];
  const src = btn.closest('[data-it]')?.querySelector('[data-pic]');
  if (by > 0) {
    const first = count() === 1;
    syncCart();
    const bar = $('.cartbar', L[S.scr]);
    fly(phone, src, $('.cb-n', bar) || bar).then(() => {
      pop($('.cb-n', bar) || bar, 1.250);
      D[S.d].added?.(L[S.scr], first);
    });
    if (src && !calm()) anim($('svg', src), [{ transform: 'scale(.6)', opacity: 0 }, { transform: 'none', opacity: 1 }], { ...SP.settle, delay: 120 });
  } else syncCart();
}

/* Order stages. */
function setStage(n, instant) {
  const root = L.order;
  if (!root) return;
  const prev = S.stage;
  S.stage = n;
  root.dataset.stage = n;
  const r = orderR();
  const [t, s] = stageText(n, r);
  $$('[data-o=title]', root).forEach((e) => swapText(e, t));
  $$('[data-o=sub]', root).forEach((e) => swapText(e, s));
  $$('[data-o=time]', root).forEach((e) => swapText(e, n === 0 ? eta(r.eta) : n === 5 ? plain(orderTotal()) : DUE));
  $$('[data-o=tl]', root).forEach((e) => swapText(e, n === 0 ? 'الوقت المتوقع' : n === 5 ? 'المبلغ المطلوب' : n === 6 ? 'وصل في' : 'يصل حوالي'));
  const st = STEP_OF[n];
  $$('.steps li', root).forEach((li, i) => {
    li.classList.toggle('done', i < st || n === 6);
    li.classList.toggle('now', i === st && n < 6);
    li.toggleAttribute('aria-current', i === st);
  });
  root.style.setProperty('--p', st / 4);
  $$('[data-from]', root).forEach((e) => e.classList.toggle('on', n >= +e.dataset.from && n <= +e.dataset.to));
  if (instant) ride(root, 0, 0, 0, true);
  if (n === 4) setTimeout(() => S.stage === 4 && L.order === root && ride(root, 4600), calm() ? 0 : 450);
  if (n >= 5) ride(root, 0, 1, 1, true);
  D[S.d].stage?.(root, n, prev, instant);
  if (!instant) plan();
  ui();
}
function plan() {
  clearTimeout(stageTimer);
  if (!S.auto || S.scr !== 'order' || S.stage >= 6) return;
  const hold = [2600, 2600, 2600, 2400, 5600, 3200][S.stage];
  const my = epoch;
  stageTimer = setTimeout(() => my === epoch && setStage(S.stage + 1), hold / M.speed);
}
/* A scene swap used by several directions: the old picture leaves, the new one lands. */
function scene(box, html, key, instant, enter) {
  if (!box || box.dataset.k === key) return;
  box.dataset.k = key;
  const old = box.firstElementChild;
  const nw = document.createElement('div');
  nw.className = 'sc-i';
  nw.innerHTML = html;
  box.appendChild(nw);
  if (instant) return old?.remove();
  if (old) anim(old, [{ opacity: 1, transform: 'none' }, { opacity: 0, transform: 'translateX(-46px) scale(.8) rotate(-6deg)' }], { duration: 260, fill: 'both' }).then(() => old.remove());
  anim(nw, enter || [{ opacity: 0, transform: 'translateX(60px) scale(.7) rotate(8deg)' }, { opacity: 1, transform: 'none' }], { ...SP.settle, delay: 120 });
}

let toastT = 0;
function toast(t) {
  let e = $('.toast', phone);
  if (!e) {
    e = document.createElement('div');
    e.className = 'toast';
    e.setAttribute('role', 'status');
    phone.appendChild(e);
  }
  e.textContent = t;
  anim(e, [{ opacity: 0, transform: 'translate(50%,14px) scale(.95)' }, { opacity: 1, transform: 'translate(50%,0)' }], { ...SP.soft });
  clearTimeout(toastT);
  toastT = setTimeout(() => anim(e, [{ opacity: 1 }, { opacity: 0 }], { duration: 180 }).then(() => e.remove()), 1900);
}

phone.addEventListener('click', (e) => {
  if (e.isTrusted) stopTour();
  const a = e.target.closest('[data-act]');
  const act = a?.dataset.act;
  if (S.busy) return;
  if (act === 'heart') {
    const on = a.getAttribute('aria-pressed') !== 'true';
    a.setAttribute('aria-pressed', on);
    anim($('svg', a), [{ transform: 'scale(1)' }, { transform: 'scale(.7)', offset: 0.2 }, { transform: 'scale(1.300)', offset: 0.5 }, { transform: 'scale(1)' }], { duration: 460 });
    if (on) burst(phone, a, ['#ff6e31', '#ffc83d', '#ff8fa3']);
    return;
  }
  if (act === 'add') return change(a, 1);
  if (act === 'dec') return change(a, -1);
  if (act === 'back') return back();
  if (act === 'cart' && !count() && D[S.d].empty) return D[S.d].empty();
  if (act === 'cart') return count() ? openCart(a.closest('[data-s=cart]') || a) : toast('سلتك فارغة. افتح مطعماً وأضف وجبة.');
  if (act === 'cat') {
    const box = a.closest('.cats');
    const sc = $('.scroll', L[S.scr]);
    $('.on', box)?.classList.remove('on');
    a.classList.add('on');
    pill(box);
    const sec = $$('[data-sec]', L[S.scr])[a.dataset.i];
    if (sec) {
      sc.dataset.lock = 1;
      const s = phone.getBoundingClientRect().width / phone.offsetWidth;
      const y = sc.scrollTop + (sec.getBoundingClientRect().top - sc.getBoundingClientRect().top) / s - (box.offsetHeight + 2 + (parseFloat(getComputedStyle(box).top) || 0));
      sc.scrollTo({ top: y, behavior: calm() ? 'auto' : 'smooth' });
      setTimeout(() => delete sc.dataset.lock, 700);
    }
    return;
  }
  if (act === 'call') return toast('يفتح لوحة الاتصال بالكابتن');
  if (act === 'help') return toast('تفتح ورقة المساعدة: اتصال وواتساب');
  if (act === 'cancel') return toast('يسأل عن السبب ثم يؤكد الإلغاء');
  if (act === 'soon') return toast('هذه الشاشة خارج النموذج');
  const card = e.target.closest('[data-r]');
  if (card && S.scr === 'home') openRest(card);
});
phone.addEventListener('keydown', (e) => {
  const c = e.target.closest('[data-r]');
  if (c && e.target === c && (e.key === 'Enter' || e.key === ' ')) {
    e.preventDefault();
    openRest(c);
  }
});

/* What the later scripts use. */
Object.assign(window, { STEP_OF, mark, rate, fee, heart, backBtn, qty, cats, cartbar, steps, rv, captain, summary, actions, NAV, boot, scene });
