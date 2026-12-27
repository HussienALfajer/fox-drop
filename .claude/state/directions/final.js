/* The final direction: Figma's colours, one scale for each kind of value, and a new bottom of the screen.
   Four tabs on the edge, as the spec asks; the cart and the active order are bars above them, there only when they have something to say.
   Loaded after mix.js; its two entries replace those. */
/* global window, document, $, $$, D, L, NAV, PLACE, RS, S, SP, STEP_OF, TOKENS, anim, art, back:writable, backBtn, boot:writable, cardAttr, cartbar, cats, change */
/* global count, epoch:writable, eta, fox, heart, ic, info, jump:writable, layer, makeRect, mark, menuRows, mixOrder, mixStage, morph, near, nm, orderR, phone, pic, pill */
/* global plain, plan, qty, rate, ready, setStage, shutSheet, spring, stageText, syncCart, toast, ui */

/* The springs come from the tokens too. */
for (const [k, s] of Object.entries(TOKENS.spring)) SP[k] = spring(s.k, s.c);

const TINTS = { a: 'peach', b: 'ember', c: 'butter', d: 'sky' };
const toneOf = (r) => (TINTS[r.tone] ? `var(--tint-${TINTS[r.tone]})` : 'var(--sunken)');

const fHero = (r) =>
  `<div class="hero t-${r.tone}" ${cardAttr(r)} data-s="box"><small data-s="name" data-k="txt">${r.name}</small><strong>توصيل مجاني</strong><span class="chip">${rate(r)}${r.cats}</span>${pic(r.art, 1)}<div class="duo"><span>${ic('clock')}<small>يصلك خلال</small><b>${eta(r.eta)}</b></span><span>${ic('bag')}<small>الحد الأدنى</small><b>${plain(r.min)}</b></span></div></div>`;
const fHalf = (r, title) =>
  `<div class="half t-${r.tone}" ${cardAttr(r)} data-s="box"><span>${title}${ic('go', 18)}</span>${nm(r)}<small>${r.deal || `${r.short} · ${eta(r.eta)}`}</small>${pic(r.art, 1)}</div>`;
const fRow = (r) =>
  `<div class="row ${r.closed ? 'shut' : ''}" ${cardAttr(r)}><span class="tile t-${r.tone}" data-s="box"></span>${pic(r.art, 1)}<span>${nm(r)}<small>${r.closed || `${r.short} · ${r.fee ? `توصيل ${plain(r.fee)}` : 'توصيل مجاني'}`}</small></span><span class="end">${rate(r)}<small>${r.closed ? '' : eta(r.eta)}</small></span></div>`;
const fItem = (r) => (it) =>
  `<div class="it ${it.off ? 'na' : ''}" data-it><span class="tile t-${r.tone}">${pic(it.art)}</span><span class="it-t"><b>${it.name}</b><small>${it.desc}</small><span class="pr">${plain(it.price)}</span></span>${qty(it, r.closed)}</div>`;
const fTicket = (r) =>
  `<div class="tk"><span class="tk-g t-${r.tone}" data-s="box" data-k="box"></span>${pic(r.art, 1)}${nm(r, 'h1')}<strong data-in data-late="150">${eta(r.eta)}</strong><span class="chip" data-in data-late="130">${r.cats}</span><i class="tk-s t-${r.tone}" data-in></i></div>`;
/* One line of short promises; it scrolls sideways when a restaurant has more of them. */
const fPerks = (r) =>
  `<div class="perks" data-in>${r.fee ? `<span>${ic('bike', 18)}توصيل مجاني للطلبات من ${plain(r.free)} فأكثر</span>` : ''}<span>${ic('tag', 18)}نفس أسعار المحل</span><button data-act="soon">${ic('clock', 18)}أوقات العمل${ic('go', 18)}</button></div>`;
const fNav = (on = 0) =>
  `<nav class="nav" aria-label="أقسام التطبيق"><span class="npill"></span>${NAV.map(([k, t], i) => `<button class="${i === on ? 'on' : ''}" data-act="tab" ${i === on ? 'aria-current="page"' : ''}>${ic(k)}<span>${t}</span></button>`).join('')}</nav>`;
/* The active order, pinned above the tabs while it lasts (CU §6.1). */
const fLive = (r, stage) =>
  `<button class="live" data-act="live" data-s="cart" style="--p:${(STEP_OF[stage] + 0.5) / 5}"><span class="lv-p"><span class="t-${r.tone}">${art(r.art)}</span></span><span class="lv-t"><small>طلبك من ${r.name}</small><b>${stageText(stage, r)[0]}</b></span>${ic('go', 18)}</button>`;
/* Several orders at once: their count, and the list they open (the list itself is not drawn yet). */
const fLives = (n, words) =>
  `<button class="live" data-act="live-list"><span class="lv-n">${n}</span><span class="lv-t"><small>اضغط لعرضها</small><b>${words}</b></span>${ic('go', 18)}</button>`;

const fHome = () => `<div class="scroll"><header class="h-top"><span class="h-logo">${mark('ivory')}</span><button class="h-adr" data-act="soon"><small>التوصيل إلى</small><b>${PLACE}${ic('down', 18)}</b></button><button class="rb" data-act="soon" aria-label="البحث">${ic('search')}</button></header>
  ${fHero(RS[0])}<div class="halves">${fHalf(RS[3], 'الأكثر طلباً')}${fHalf(RS[2], 'العروض')}</div>
  <div class="sh"><h2>الأقرب إليك</h2><button data-act="soon">الكل</button></div>${near.map(fRow).join('')}</div>
  <div class="dock">${cartbar()}${fNav()}</div>`;
const fBar = (r) => `<div class="m-bar" data-in>${cats(r)}<button class="rb" data-act="soon" aria-label="ابحث في القائمة">${ic('search')}</button></div>`;
const fRest = (r) =>`<div class="bar" data-in>${backBtn()}<b class="tb">${r.name}</b>${heart()}</div><div class="scroll">${fTicket(r)}
  <dl class="facts" data-in>${info(r).map(([k, v]) => `<div><dt>${k}</dt><dd>${v}</dd></div>`).join('')}</dl>${fPerks(r)}${fBar(r)}
  ${menuRows(r, fItem(r))}</div>${cartbar()}`;
/* The order's parts start while the home screen is still leaving, so no empty screen shows between the two. */
const fOrder = () => mixOrder().replaceAll(' data-in', ' data-in data-late="-100"');

/* ---------- The active order's bar ---------- */
let live = null;
const showLive = () => {
  const dock = $('.dock', L.home);
  $('.live', dock)?.remove();
  if (!live) return;
  dock.insertAdjacentHTML('afterbegin', fLive(orderR(), live));
  anim($('.live', dock), [{ opacity: 0, transform: 'translateY(60px) scale(.9)' }, { opacity: 1, transform: 'none' }], { ...SP.soft });
};
const back0 = back;
back = async () => {
  if (S.busy) return;
  const left = S.scr === 'order' ? S.stage : null;
  await back0();
  if (left === null || S.scr !== 'home') return;
  live = left < 6 ? left : null;
  showLive();
};
async function openLive(bar) {
  if (S.busy) return;
  S.busy = true;
  const my = epoch;
  const stage = live;
  L.order = layer('order inst', D[S.d].order(orderR()));
  ready(L.order);
  setStage(stage, true);
  L.order.style.visibility = 'hidden';
  await morph(phone, bar, L.order, true);
  if (my !== epoch) return;
  L.order.classList.remove('inst');
  L.home.style.visibility = 'hidden';
  S.scr = 'order';
  S.busy = false;
  ui();
  plan();
}
/* A new start, or a jump from the page's controls, leaves no old order behind. */
const boot0 = boot;
boot = (...a) => {
  live = null;
  boot0(...a);
  phone.dataset.mode = D[S.d].mode;
};
const jump0 = jump;
jump = (scr) => {
  live = null;
  $('.live', L.home)?.remove();
  jump0(scr);
};

/* ---------- Tabs: the drop goes to the tab, and comes back, since the other three screens are not drawn ---------- */
let tabT = 0;
const moveTab = (nav, b) => {
  const old = $('.on', nav);
  if (old === b) return;
  old.classList.remove('on');
  old.removeAttribute('aria-current');
  b.classList.add('on');
  b.setAttribute('aria-current', 'page');
  pill(nav);
  anim($('.ic', b), [{ transform: 'translateY(0)' }, { transform: 'translateY(-4px)', offset: 0.3 }, { transform: 'none' }], { ...SP.settle });
};
const tab = (b) => {
  const nav = b.closest('.nav');
  moveTab(nav, b);
  clearTimeout(tabT);
  if (nav.closest('#phone') && b !== $('button', nav)) {
    toast(`شاشة «${b.textContent}» لم تُرسم بعد`);
    tabT = setTimeout(() => nav.isConnected && moveTab(nav, $('button', nav)), 1500);
  }
};

/* ---------- A dish from another restaurant asks before it empties the cart (CU §10.1) ---------- */
const fSwap = (a, b) =>
  `${fox('heads/fox-head-smile')}<h2>تبدأ سلة جديدة؟</h2><p>سلتك فيها أصناف من ${a.name}. هل تفرغها وتبدأ سلة جديدة من ${b.name}؟</p><button class="b1" data-act="fresh">سلة جديدة</button><button class="b2" data-act="shut">إلغاء</button>`;
let wanted = null;
function askSwap(btn, a, b) {
  wanted = btn;
  const el = document.createElement('div');
  el.className = 'm-sheet';
  el.innerHTML = `<i class="m-shade" data-act="shut"></i><section role="dialog" aria-modal="true" aria-label="تبدأ سلة جديدة؟" tabindex="-1">${fSwap(a, b)}</section>`;
  phone.appendChild(el);
  anim($('.m-shade', el), [{ opacity: 0 }, { opacity: 1 }], { duration: 180, easing: 'linear' });
  anim($('section', el), [{ transform: 'translateY(100%)' }, { transform: 'none' }], { ...SP.sheet });
  /* The sheet takes the focus, not the button that empties the cart. */
  $('section', el).focus({ preventScroll: true });
}
phone.addEventListener('scroll', (e) => e.target.closest('.order')?.classList.toggle('scrolled', e.target.scrollTop > 8), { capture: true, passive: true });
phone.addEventListener('click', (e) => {
  const a = e.target.closest('[data-act]');
  if (a?.dataset.act === 'live') openLive(a);
  if (a?.dataset.act === 'tab') tab(a);
  if (a?.dataset.act === 'fresh') {
    shutSheet();
    S.cart = {};
    syncCart();
    if (wanted?.isConnected) change(wanted, 1);
  }
});

/* A role's value, for the few places that need the colour itself. */
const ROLE = Object.assign({}, ...TOKENS.roles.map((g) => g.items));
const hex = (role, mode) => ROLE[role][`${mode}Hex`];
/* By night the scooter's nearly black parts (the drawing's own colour) take the secondary text's colour. */
const nightArt = (k) => (k === 'scooter' ? art(k).replaceAll('#14221e', hex('text-2', 'night')) : art(k));
const party = (mode) => [hex('action', mode), hex('text', mode), hex('ok', 'night')];
/* The cart bar belongs to both screens: it glides between its two places instead of showing twice.
   Going back, the home list first scrolls the card clear of the bars, so it lands where it can be seen. */
const glide = (open) => (home, card) => {
  const rel = makeRect(phone);
  const top = (e) => rel(e.getBoundingClientRect()).y;
  const under = open || !card ? 0 : top(card) + card.offsetHeight + 12 - top($('.dock', home));
  if (under > 0) $('.scroll', home).scrollTop += under;
  const a = $('.cartbar:not([hidden])', home);
  const b = L.rest?.isConnected && $('.cartbar:not([hidden])', L.rest);
  if (!a || !b) return;
  const far = { transform: `translateY(${top(a) - top(b)}px)` };
  const rest = { transform: 'none' };
  a.style.visibility = 'hidden';
  const how = open ? SP.sheet : { duration: TOKENS.duration.close.value, delay: 50, easing: 'cubic-bezier(.3,.7,.15,1)', fill: 'both' };
  anim(b, open ? [far, rest] : [rest, far], { ...how }).then(() => (a.style.visibility = ''));
};
const finalBase = { leave: glide(true), enter: glide(false), order: fOrder, home: fHome, rest: fRest, nameAt: 150, swap: askSwap, tour: '.row[data-r=br]', sample: ['sh', { s1: 1, s2: 1 }], cls: 'fd' };
D.splice(
  0,
  D.length,
  { ...finalBase, name: 'النهائي، نهار', key: 'final-day', mode: 'day', stage: mixStage(toneOf, 'var(--ok-ground)', party('day')) },
  { ...finalBase, name: 'النهائي، ليل', key: 'final-night', mode: 'night', stage: mixStage(toneOf, 'var(--ok-ground)', party('night'), nightArt) },
);
window.MIX_NOTES = D.map(() => ({ pg: hex('canvas', 'day'), ink: hex('text', 'day'), sw: [], idea: '', move: '', weak: '' }));

/* What the reference page draws its examples with: the same markup as the phones. */
Object.assign(window, { fBar, fHero, fHalf, fRow, fItem, fTicket, fNav, fLive, fLives, fSwap, moveTab, count, $$, nightArt, toneOf });
