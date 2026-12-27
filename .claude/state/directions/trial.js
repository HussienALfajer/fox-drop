/* The trial of the approved values on three work screens: the captain's active order, the restaurant's incoming orders and the
   panel's operations room. One file draws all three from tokens.css. It is a drawing: nothing here goes into the apps.
   The wording is the specs' and the apps' own (CA §9, RA §8, AP §9.2 and §9.3); the people and the orders are invented. */
/* global document, IC, ic, location, window, addEventListener */
Object.assign(IC, {
  grid: '<path d="M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z"/>',
  cols: '<path d="M4 4.500h4v15H4zM10 4.500h4v10h-4zM16 4.500h4v12h-4z"/>',
  map: '<path d="M9 4.500l6 2.500 5-2.500v13L15 20l-6-2.500L4 20V7Z"/><path d="M9 4.500v13M15 7v13"/>',
  store: '<path d="M5 11.500v8h14v-8"/><path d="M4 9l1.500-4.500h13L20 9a2.700 2.700 0 0 1-5.300 0 2.700 2.700 0 0 1-5.400 0A2.700 2.700 0 0 1 4 9Z"/>',
  users: '<circle cx="9" cy="8.500" r="3.500"/><path d="M3 19.500c.6-3.500 3-5.500 6-5.500s5.400 2 6 5.500"/><path d="M15.500 5.500a3.200 3.200 0 0 1 0 6M17.500 14.500c2 .8 3.100 2.500 3.500 5"/>',
  chat: '<path d="M4 5.500h16v11h-8L8 20v-3.500H4Z"/>',
  wallet: '<path d="M4 7.500h16V19H4Z"/><path d="M4 7.500l11-3v3M15.800 13.200v.1"/>',
  horn: '<path d="M4 10v4h3l9 4.500v-13L7 10Z"/><path d="M19.500 10v4"/>',
  file: '<path d="M6 3.500h8l4 4v13H6Z"/><path d="M9 12h6M9 15.500h6"/>',
  gear: '<circle cx="12" cy="12" r="3.500"/><path d="M12 3.500v3M12 17.500v3M3.500 12h3M17.500 12h3M6 6l2 2M16 16l2 2M18 6l-2 2M8 16l-2 2"/>',
  shield: '<path d="M12 3.500l7 2.500v5.500c0 4.500-3 7.500-7 9-4-1.500-7-4.500-7-9V6Z"/><path d="M9 12l2.200 2.200L15 10"/>',
  chart: '<path d="M4.500 4v15.500H20"/><path d="M8.500 16v-4M12.500 16V8M16.500 16v-6"/>',
  bell: '<path d="M6 16.500V11a6 6 0 0 1 12 0v5.500l1.500 1.500h-15Z"/><path d="M10.500 21h3"/>',
  route: '<path d="M20 4L4 10.500l7 2.500 2.500 7Z"/>',
  list: '<path d="M5 6.500h14M5 12h14M5 17.500h9"/>',
  power: '<path d="M12 4v8"/><path d="M7.500 6.500a7.500 7.500 0 1 0 9 0"/>',
  more: '<path d="M6 12v.1M12 12v.1M18 12v.1"/>',
  tri: '<path d="M12 4.500l8.500 15h-17Z"/><path d="M12 10v4.500M12 17v.1"/>',
  cash: '<path d="M3.500 6.500h17v11h-17Z"/><circle cx="12" cy="12" r="2.500"/>',
});
const $ = (s, e = document) => e.querySelector(s);
const root = $('#app');
const fd = document.body;

/* ---------- Pieces ---------- */
const n = (v) => Number(v).toLocaleString('en-US', { maximumFractionDigits: 1 });
const sum = (v, sign = '₺') => `<bdi class="sum" dir="ltr">${n(v)} ${sign}</bdi>`;
const SYP = 'ل.س';
const syp = (v) => `<span class="sum">${n(v)} ${SYP}</span>`;
const clock = (s) => `${Math.floor(Math.abs(s) / 60)}:${String(Math.abs(s) % 60).padStart(2, '0')}`;
/* A running time: `up` counts from the past, otherwise it counts down. */
const run = (s, up = false) => `<bdi class="run" dir="ltr" data-s="${s}" data-up="${up ? 1 : ''}">${clock(s)}</bdi>`;
const tag = (kind, text, icon) => `<span class="tag ${kind}">${icon ? ic(icon, 18) : ''}${text}</span>`;
const note = (kind, icon, text, more = '') => `<div class="note ${kind}">${ic(icon, 24)}<p>${text}</p>${more}</div>`;
const btn = (cls, text, icon, act = '', more = '') => `<button class="b ${cls}" ${act ? `data-act="${act}"` : ''} ${more}>${icon ? ic(icon, 24) : ''}<span>${text}</span></button>`;

/* ---------- The captain's active order (CA §9) ---------- */
const VIEWS = {
  captain: ['far', 's1', 's2', 'pay', 'wait', 's3', 's3n', 's4'],
  restaurant: ['board', 'new'],
  panel: ['open', 'board'],
};
const STEPS = ['إلى المطعم', 'عند المطعم', 'إلى الزبون', 'عند الزبون'];
const ITEMS = [
  ['2', 'وجبة بروستد', 'الحجم: عائلي · إضافة: ثوم', 'بدون مخلل'],
  ['1', 'بطاطا كبيرة', '', ''],
  ['1', 'سلطة سيزر', 'الصلصة: على جنب', ''],
  ['2', 'عيران', '', ''],
];
const roads = (home) => `<svg class="map" viewBox="0 18 390 160" preserveAspectRatio="xMidYMid meet" role="img" aria-label="${home ? 'الطريق إلى الزبون' : 'الطريق إلى المطعم'}">
<rect width="390" height="230" fill="var(--m-land)"/><g fill="var(--m-block)"><rect x="-10" y="-10" width="92" height="74" rx="10"/><rect x="104" y="-10" width="96" height="74" rx="10"/><rect x="222" y="-10" width="82" height="74" rx="10"/><rect x="326" y="-10" width="80" height="74" rx="10"/><rect x="-10" y="86" width="92" height="62" rx="10"/><rect x="222" y="86" width="82" height="62" rx="10"/><rect x="326" y="86" width="80" height="62" rx="10"/><rect x="-10" y="170" width="92" height="70" rx="10"/><rect x="104" y="170" width="200" height="70" rx="10"/><rect x="326" y="170" width="80" height="70" rx="10"/></g>
<rect x="104" y="86" width="96" height="62" rx="10" fill="var(--m-park)"/><g fill="var(--m-tree)"><circle cx="126" cy="106" r="8"/><circle cx="168" cy="124" r="10"/><circle cx="140" cy="130" r="6"/></g>
<path d="${home ? 'M93 159V87Q93 75 105 75H199Q211 75 211 87V147Q211 159 223 159H315' : 'M315 159H223Q211 159 211 147V87Q211 75 199 75H93'}" fill="none" stroke="var(--m-route)" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>
<g transform="translate(${home ? '315 159' : '93 75'})"><path d="M0 0s-20-17-20-33a20 20 0 0 1 40 0C20-17 0 0 0 0Z" fill="var(--m-pin)" stroke="var(--m-block)" stroke-width="2"/><g transform="translate(-10 -43) scale(.833)" fill="none" stroke="var(--m-mark)" stroke-width="2.400" stroke-linecap="round" stroke-linejoin="round">${home ? IC.home : IC.store}</g></g>
<g transform="translate(${home ? '93 159' : '315 159'})"><circle r="19" fill="var(--m-me)" stroke="var(--m-block)" stroke-width="3"/><g transform="translate(-12 -12)" fill="none" stroke="var(--m-me-ink)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${IC.bike}</g></g></svg>`;

const S = { ticks: new Set(), prep: 20, got: '20 $', filter: '', sel: '1041', tab: 'new', gone: {} };
const capTop = (at) => `<header class="c-top"><div class="c-bar"><h1>الطلب <bdi>#1042</bdi></h1>${btn('low', 'مشكلة', 'help', 'problem')}${btn('sos', 'طوارئ', 'tri', 'sos')}</div>
<ol class="c-steps">${STEPS.map((s, i) => `<li class="${i < at ? 'done' : i === at ? 'now' : ''}" ${i === at ? 'aria-current="step"' : ''}><i>${i < at ? ic('check', 18) : ''}</i><span>${s}</span></li>`).join('')}</ol></header>`;
const doIt = (text, on = true, act = 'next') => `<button class="b do ${act === 'early' ? 'early' : ''}" data-act="${act}" ${on ? '' : 'disabled'}><span>${text}</span></button>`;
const amount = (label, v, more = '') => `<div class="c-sum"><span>${label}${more ? `<small>${more}</small>` : ''}</span><b class="big">${sum(v)}</b></div>`;
const OTHER = `${sum(15.5, '$')} · ${syp(185500)}`; /* 640 at 41.20 and 290, rounded to 0.5 and 500 (domain 06) */

const CAPTAIN = {
  far: () => CAPTAIN.s1(false),
  s1: (near = true) => [0, `<div class="c-map">${roads(false)}</div>
    <section class="box"><div class="c-eta"><b class="big">${near ? '1' : '6'} <small>د</small></b><p>${near ? 'على بعد <bdi dir="ltr">80</bdi> م' : 'الوصول حوالي <bdi dir="ltr">8:21</bdi> م'}</p></div>
      <h2>شاورما الزاوية</h2><p class="dim">حي الشهداء، مقابل صيدلية الأمل</p>
      <div class="c-tags">${tag('warn', 'قيد التحضير — جاهز بعد 8 د', 'clock')}</div></section>
    <section class="box">${amount('تدفع للمطعم', 590, 'الأصناف: 4')}</section>
    <div class="two">${btn(near ? 'low' : 'mid', 'ابدأ الملاحة', 'route', near ? '' : 'near')}${btn('low', 'اتصال بالمطعم', 'phone')}</div>`,
    near ? `<p class="c-ask">هل وصلت إلى المطعم؟</p>${doIt('وصلت إلى المطعم')}` : `<p class="c-ask">اقترب من المطعم لتأكيد الوصول</p>${doIt('وصلت إلى المطعم', false)}`],
  s2: () => {
    const all = S.ticks.size === ITEMS.length;
    return [1, `${note('ok', 'check', '<b>الطلب جاهز</b>', `<span class="c-wait">تنتظر منذ ${run(252, true)}</span>`)}
      <section class="box list"><p class="dim">بعد تأكيد الأصناف يصبح أي نقص من مسؤوليتك</p>
      ${ITEMS.map(([q, name, opt, memo], i) => `<button class="tick" role="checkbox" aria-checked="${S.ticks.has(i)}" data-act="tick" data-i="${i}"><i>${ic('check', 18)}</i><span><b><bdi>${q}</bdi> × ${name}</b>${opt ? `<small>${opt}</small>` : ''}${memo ? `<small class="memo">ملاحظة: ${memo}</small>` : ''}</span></button>`).join('')}</section>
      ${all ? `<section class="box">${amount('ادفع للمطعم', 590)}${btn('low wide', 'تقسيم المبلغ أو تعديله', 'cash')}</section>` : ''}`,
      `${all ? '' : `<p class="c-ask">أكّد الأصناف كلها ليظهر مبلغ الدفع</p>`}${doIt('دفعت للمطعم واستلمت الطلب', all)}`];
  },
  wait: () => [1, `<section class="c-hold"><b class="big">${run(48)}</b><h2>بانتظار تأكيد المطعم</h2><p>إن لم يرد خلال دقيقة يُؤكَّد الاستلام تلقائياً.</p></section>
    <section class="box">${amount('دفعت للمطعم', 590)}</section>
    <section class="box row"><div><h2>شاورما الزاوية</h2><p class="dim">الأصناف: 4، أكّدتها كلها</p></div>${btn('low', 'اتصال', 'phone')}</section>`, doIt('بانتظار تأكيد المطعم', false)],
  /* Farther than 200 m the button still works, but asks for a reason first (CA §9.6) */
  s3n: () => CAPTAIN.s3(true),
  s3: (near = false) => [2, `<div class="c-map">${roads(true)}</div>
    <section class="box"><div class="c-eta"><b class="big">${near ? '1' : '9'} <small>د</small></b><p>التسليم المتوقع قبل <bdi dir="ltr">8:45</bdi> م</p></div>
      <h2>أم عمر</h2><p>حي الشهداء، بناء السلام، الطابق: 3</p><p class="dim">قرب جامع النور، المدخل من الشارع الخلفي</p>
      <p class="memo">ملاحظة: لا ترن الجرس، الطفل نائم</p></section>
    <section class="box">${amount('تقبض من الزبون', 640, OTHER)}<p class="c-pay">الزبون سيدفع بـ دولار أمريكي</p></section>
    ${btn(`${near ? 'low' : 'mid'} wide`, 'ابدأ الملاحة', 'route', near ? '' : 'near')}<div class="two">${btn('low', 'اتصال بالزبون', 'phone')}${btn('low', 'واتساب الزبون', 'chat')}</div>`, doIt('وصلت', true, near ? 'next' : 'early')],
  s4: () => {
    const [v, back] = { '20 $': [824, 185], '15.5 $': [640, 0], '640 ₺': [640, 0], [`185,500 ${SYP}`]: [640, 0] }[S.got];
    return [3, `<section class="box">${amount('المبلغ المطلوب', 640, OTHER)}</section>
    <section class="box"><h2>المبلغ المقبوض</h2>
      <div class="c-quick">${['15.5 $', '640 ₺', `185,500 ${SYP}`].map((t) => `<button class="b low" data-act="got" data-v="${t}" aria-pressed="${S.got === t}"><bdi dir="${t.includes(SYP) ? 'rtl' : 'ltr'}">${t}</bdi></button>`).join('')}</div>
      <label class="field"><bdi dir="${S.got.includes(SYP) ? 'rtl' : 'ltr'}">${S.got}</bdi><span class="dim">يعادل ${sum(v)}</span></label>
      <div class="c-back"><span>الباقي للزبون</span><b>${sum(back)}</b></div>
      <p class="dim">إذا ترك لك الزبون الباقي إكرامية فهو لك، سجّله كأنك أعدته</p></section>
    ${btn('low wide', 'الزبون لا يرد', 'phone')}`, doIt('تم التسليم')];
  },
  pay: () => {
    if (!S.ticks.size) ITEMS.forEach((_, i) => S.ticks.add(i));
    return CAPTAIN.s2();
  },
};
const captain = (view) => {
  const [at, body, foot] = CAPTAIN[view]();
  return `<div class="cap" data-view="${view}">${capTop(at)}<main class="c-body">${body}</main><footer class="c-foot">${foot}</footer></div>`;
};

/* ---------- The restaurant's orders (RA §8.2, §8.3) ---------- */
const NEW = [
  { id: 1047, ago: 4, items: 2, text: ['1 × شاورما دجاج عربي', '1 × عيران'], left: 204, late: true },
  { id: 1048, ago: 1, items: 4, text: ['2 × وجبة بروستد', '1 × بطاطا كبيرة', '1 × سلطة سيزر'], left: 372 },
]; /* Oldest first (RA §8.2) */
const BOARD = [
  ['new', 'جديدة', 1, () => NEW.filter((o) => !S.gone[o.id]).map((o) => card(o, `<p class="r-say">يُلغى تلقائياً خلال</p>${run(o.left)}`, btn('do', `قبول — ${S.prep} د`, '', 'accept', `data-id="${o.id}"`), o.late ? tag('late', 'تأخرتم في الرد', 'tri') : ''))],
  ['prep', 'قيد التحضير', 1, () => [
    card({ id: 1045, ago: 26, items: 2, text: ['3 × سندويش بطاطا', '1 × كولا'], late: true }, `<p class="r-say">متأخر</p>${run(245, true)}`, btn('then', 'الطلب جاهز', '', 'ready'), '', ['bike', 'وصل الكابتن — ينتظر منذ 3 د', 'warn']),
    card({ id: 1046, ago: 12, items: 3, text: ['1 × مشاوي مشكّلة كيلو', '2 × حمّص', '2 × عيران'] }, `<p class="r-say">متبقٍ</p>${run(400)}`, btn('then', 'الطلب جاهز', '', 'ready'), tag('info', 'معدّل', 'file'), ['bike', 'الكابتن سامر في الطريق — يصل خلال 9 د']),
    ...Object.keys(S.gone).map((id) => card({ ...NEW.find((o) => o.id === +id), late: false }, `<p class="r-say">متبقٍ</p>${run(S.gone[id] * 60)}`, btn('then', 'الطلب جاهز', '', 'ready'), '', ['clock', 'بانتظار كابتن'])),
  ]],
  ['ready', 'جاهزة', 0, () => [
    card({ id: 1042, ago: 31, items: 4, text: ['2 × وجبة بروستد', '1 × بطاطا كبيرة', '1 × سلطة سيزر'] }, `<p class="r-say">يُؤكَّد تلقائياً خلال</p>${run(48)}`, btn('do', 'تأكيد الاستلام', '', 'confirm'), '', ['cash', 'الكابتن يطلب تأكيد الاستلام', 'warn']),
    card({ id: 1044, ago: 22, items: 1, text: ['1 × صاج لحمة'] }, `<p class="r-say">جاهز منذ</p>${run(130, true)}`, '', '', ['clock', 'بانتظار كابتن']),
  ]],
  ['gone', 'مع الكابتن', 0, () => [
    card({ id: 1040, ago: 38, items: 1, text: ['2 × شاورما لحمة'] }, `<p class="r-say">استُلم منذ</p>${run(420, true)}`, '', '', ['bike', 'مع الكابتن خالد']),
    card({ id: 1039, ago: 44, items: 2, text: ['4 × فلافل', '2 × فول'] }, `<p class="r-say">استُلم منذ</p>${run(840, true)}`, '', '', ['bike', 'مع الكابتن عمر']),
  ]],
];
const card = (o, time, main, badge = '', who = null) => `<article class="box r-card ${o.late ? 'late' : ''}"><header><b><bdi>#${o.id}</bdi></b><small>منذ ${o.ago} د</small></header>
<div class="r-time">${time}</div>${badge ? `<div>${badge}</div>` : ''}<p>${o.text.map((t, i) => `<span class="keep">${t}${i < o.text.length - 1 ? '،' : ''}</span>`).join(' ')}</p><small>الأصناف: ${o.items}</small>${who ? `<p class="r-who ${who[2] || ''}">${ic(who[0], 18)}<span>${who[1]}</span></p>` : ''}${main}</article>`;
const PLACES = [['orders', 'الطلبات'], ['list', 'القائمة'], ['power', 'الحالة'], ['more', 'المزيد']];
const prompt = () => `<div class="scrim"><section class="r-new" role="dialog" aria-modal="true" aria-label="طلب جديد">
  <header><h2>طلب جديد <bdi>#1048</bdi></h2><div class="r-left"><span>يُلغى تلقائياً خلال</span><b class="big">${run(372)}</b></div></header>
  <div class="r-what"><ul>${ITEMS.map(([q, name, opt, memo]) => `<li><b><bdi>${q}</bdi> × ${name}</b>${opt ? `<small>${opt}</small>` : ''}${memo ? `<small class="memo">ملاحظة: ${memo}</small>` : ''}</li>`).join('')}</ul>
    ${note('warn', 'file', 'ملاحظة الزبون: أرجو إرسال أدوات مائدة لشخصين')}</div>
  <div class="r-do"><p class="r-worth"><b class="big">${sum(590)}</b><span>يدفعها لك الكابتن عند الاستلام</span></p>
    <h3>وقت التحضير</h3><div class="r-min" role="radiogroup" aria-label="وقت التحضير بالدقائق">${[10, 15, 20, 30, 45].map((m) => `<button class="b low" role="radio" aria-checked="${S.prep === m}" data-act="prep" data-v="${m}">${m}</button>`).join('')}</div>
    <div class="r-step">${btn('low sq', '', 'minus', 'less', 'aria-label="أنقص 5 دقائق"')}<b><bdi>${S.prep}</bdi> د</b>${btn('low sq', '', 'plus', 'plus', 'aria-label="أضف 5 دقائق"')}</div>
    <div class="r-end">${btn('do', `قبول — ${S.prep} د`, '', 'accept', 'data-id="1048"')}${btn('no', 'رفض', '', 'close')}</div></div></section></div>`;
const restaurant = (view) => `<div class="res" data-view="${view}">
  <nav class="r-nav" aria-label="أقسام التطبيق">${PLACES.map(([i, t], k) => `<button class="${k ? '' : 'on'}" ${k ? '' : 'aria-current="page"'}>${ic(i, 24)}<span>${t}</span></button>`).join('')}</nav>
  <header class="r-top"><div class="r-name"><h1>شاورما الزاوية</h1><span class="r-net"><i class="dot ok"></i>متصل</span></div><button class="b low r-state"><i class="dot warn"></i><span>وضع الضغط <bdi dir="ltr">+10</bdi> د</span></button>${btn('low', 'الدعم', 'help', '', 'aria-label="الدعم"')}</header>
  <div class="r-tabs" role="tablist">${BOARD.map(([k, t, , f]) => `<button role="tab" aria-selected="${S.tab === k}" data-act="tab" data-v="${k}">${t} <b>${f().length}</b></button>`).join('')}</div>
  <main class="r-cols">${BOARD.map(([k, t, late, f]) => `<section class="r-col ${S.tab === k ? 'on' : ''}"><h2>${t} <b>${f().length}</b>${late ? `<small class="bad">متأخرة: ${late}</small>` : ''}</h2>${f().join('')}</section>`).join('')}</main>
  ${view === 'new' ? prompt() : ''}</div>`;

/* ---------- The panel's operations room (AP §9.2, §9.3, §7) ---------- */
const MODULES = [['grid', 'لوحة التحكم'], ['cols', 'غرفة العمليات'], ['map', 'الخريطة الحية'], ['orders', 'سجل الطلبات'], ['store', 'المطاعم'], ['bike', 'الكباتن'], ['users', 'الزبائن'], ['help', 'الدعم'], ['wallet', 'المالية'], ['horn', 'التسويق'], ['pin', 'المناطق والتسعير'], ['file', 'المحتوى'], ['gear', 'الإعدادات'], ['user', 'فريق الإدارة'], ['shield', 'سجل التدقيق'], ['chart', 'التقارير']];
/* number, restaurant, neighbourhood, seconds in the state, the limit's colour, captain, total, badges */
const LIVE = [
  ['بانتظار المطعم', [['1048', 'شاورما الزاوية', 'حي الشهداء', 48, 'ok', '', 640, []], ['1047', 'شاورما الزاوية', 'حي الزراعة', 236, 'bad', '', 215, ['زبون جديد']], ['1049', 'فرن البلد', 'حي المحطة', 20, 'ok', '', 180, []]]],
  ['قيد التحضير', [['1045', 'شاورما الزاوية', 'حي المحطة', 1445, 'bad', 'سامر', 310, []], ['1046', 'مشاوي الديوان', 'حي الشهداء', 1000, 'warn', 'ياسر', 1240, ['معدّل', 'ملاحظة']], ['1050', 'بيتزا ساحة', 'حي الزراعة', 260, 'ok', 'عمر', 420, []], ['1051', 'بروستد هاوس', 'حي المشفى', 130, 'ok', '', 505, ['ملاحظة']]]],
  ['جاهز', [['1041', 'مشاوي الديوان', 'حي المشفى', 1010, 'bad', '', 890, ['بحاجة لتعيين']], ['1042', 'شاورما الزاوية', 'حي الشهداء', 300, 'ok', 'خالد', 640, ['بانتظار تأكيد الاستلام']]]],
  ['مع الكابتن', [['1040', 'بيتزا ساحة', 'حي الزراعة', 1180, 'warn', 'بشار', 365, ['كود خصم']], ['1038', 'فرن البلد', 'حي المحطة', 520, 'ok', 'حسن', 150, []], ['1037', 'بروستد هاوس', 'حي الشهداء', 410, 'ok', 'عمار', 720, ['لها تذكرة']]]],
  ['الكابتن وصل', [['1036', 'شاورما الزاوية', 'حي المشفى', 95, 'ok', 'أنس', 275, []]]],
];
const KIND = { 'بحاجة لتعيين': 'bad', 'بانتظار تأكيد الاستلام': 'warn', 'زبون جديد': 'info', 'معدّل': 'info', 'لها تذكرة': 'info', 'كود خصم': '', 'ملاحظة': '' };
const SLA = { ok: 'ضمن الحد', warn: 'قارب الحد', bad: 'تجاوز الحد' };
const tile = ([id, shop, area, s, sla, who, total, tags]) => `<button class="p-card" data-act="open" data-id="${id}" aria-pressed="${S.sel === id}"><span class="p-1"><b><bdi>#${id}</bdi></b><span class="p-sla ${sla}" title="${SLA[sla]}"><span class="plain">${ic('clock', 18)}</span><span class="shape">${ic({ ok: 'check', warn: 'clock', bad: 'tri' }[sla], 18)}</span>${run(s, true)}</span></span>
<span class="p-2">${shop}</span><small>${area}</small><span class="p-1">${who ? `<span>${who}</span>` : '<b class="none">بلا كابتن</b>'}${sum(total)}</span>${tags.length ? `<span class="p-tags">${tags.map((t) => tag(KIND[t], t)).join('')}</span>` : ''}</button>`;
const PLATES = { 'شاورما الزاوية': ['وجبة بروستد', 'بطاطا كبيرة'], 'مشاوي الديوان': ['مشاوي مشكّلة كيلو', 'حمّص'], 'فرن البلد': ['مناقيش جبنة', 'فطاير سبانخ'], 'بيتزا ساحة': ['بيتزا خضار كبيرة', 'بيتزا جبنة صغيرة'], 'بروستد هاوس': ['وجبة بروستد عائلية', 'بطاطا كبيرة'] };
const LATE = ['مطعم لم يقبل', 'تحضير متأخر', 'جاهز بلا كابتن', 'توصيل متأخر', 'زبون لا يرد'];
const LOG = [['7:51', 'وصل الطلب إلى المطعم', 'النظام'], ['7:52', 'قبِل المطعم الطلب، التحضير 20 د', 'محمد، كاشير'], ['8:14', 'الطلب جاهز', 'محمد، كاشير'], ['8:22', 'أكّد المطعم الاستلام', 'محمد، كاشير'], ['8:31', 'وصل الكابتن إلى الزبون', 'الكابتن']];
const detail = () => {
  const at = Math.max(0, LIVE.findIndex(([, all]) => all.some((c) => c[0] === S.sel)));
  const [id, shop, area, , sla, who, total] = LIVE[at][1].find((c) => c[0] === S.sel) || LIVE[at][1][0];
  /* What operations may do depends on the status (AP §9.3.2) */
  const acts = [
    at === 0 && btn('do', 'قبول نيابة عن المطعم', 'check'),
    at > 0 && at < 3 && !who && btn('do', 'تعيين كابتن', 'bike'),
    at === 0 && btn('low', 'رفض نيابة عن المطعم'),
    at > 0 && at < 3 && who && btn('low', 'سحب وإعادة تعيين', 'bike'),
    at > 2 && btn('low', 'تسليم لكابتن آخر', 'bike'),
    at > 2 && btn('low', 'تحديد النتيجة', 'file'),
    at > 0 && at < 4 && btn('low', 'تعديل الوقت', 'clock'),
    at < 3 && btn('low', 'تعديل الطلب', 'file'),
    at < 3 && btn('no', 'إلغاء الطلب'),
  ];
  return `<aside class="p-side" aria-label="تفاصيل الطلب"><header><h2><bdi>#${id}</bdi></h2>${sla === 'bad' ? tag('bad', LATE[at], 'tri') : tag('', LIVE[at][0])}<button class="b low sq" data-act="shut" aria-label="إغلاق">${ic('close', 24)}</button></header>
  <ol class="p-path">${LIVE.map(([t], i) => `<li class="${i <= at ? 'done' : ''}"><i></i><span>${t}</span></li>`).join('')}</ol>
  <p class="p-when"><span>التسليم المتوقع <b><bdi dir="ltr">8:35</bdi> م</b></span>${sla === 'bad' ? '<span class="bad">يتأخر 12 د تقريباً</span>' : '<span>ضمن الوقت</span>'}</p>
  <div class="p-acts">${acts.filter(Boolean).join('')}</div>
  <dl class="p-who"><div><dt>الزبون</dt><dd><b>ليلى حمدان</b><span><bdi dir="ltr">+963 9•• ••• •27</bdi> <button class="link">إظهار</button></span></dd></div><div><dt>العنوان</dt><dd>${area}، بناء الياسمين، الطابق 2</dd></div><div><dt>المطعم</dt><dd><button class="link">${shop}</button> <span>مفتوح</span></dd></div><div><dt>الكابتن</dt><dd>${who ? `<button class="link">${who}</button> <span>دراجة نارية</span>` : '<b class="none">بلا كابتن</b>'}</dd></div></dl>
  <table class="p-money"><caption>الأصناف</caption>${PLATES[shop].map((t, i) => `<tr><td><bdi>1</bdi> × ${t}${i ? '' : '<small>إضافة: ثوم</small>'}</td><td>${sum(i ? 60 : total - 110)}</td></tr>`).join('')}</table>
  <table class="p-money sums"><caption>الحساب</caption><tr><td>قيمة الأصناف</td><td>${sum(total - 50)}</td></tr><tr><td>رسوم التوصيل</td><td>${sum(50)}</td></tr><tr><th>مجموع الزبون</th><th>${sum(total)}</th></tr></table>
  <h3>السجل</h3><ol class="p-log">${LOG.slice(0, at + 1).reverse().map(([t, x, by]) => `<li><bdi dir="ltr">${t}</bdi><span>${x}<small>${by}</small></span></li>`).join('')}</ol></aside>`;
};
const select = (label, v) => `<button class="b low p-sel" aria-haspopup="listbox"><small>${label}</small><span>${v}</span>${ic('down', 18)}</button>`;
const panel = (view) => `<div class="pan" data-view="${view}">
  <nav class="p-nav" aria-label="أقسام اللوحة"><p class="p-logo">فوكس دروب</p>${MODULES.map(([i, t], k) => `<button class="${k === 1 ? 'on' : ''}" ${k === 1 ? 'aria-current="page"' : ''}>${ic(i, 18)}<span>${t}</span></button>`).join('')}</nav>
  <header class="p-top">${select('المدينة', 'اعزاز')}${tag('ok', 'المنصة تعمل', 'check')}${tag('', 'التوزيع: مختلط')}<label class="field">${ic('search', 18)}<input placeholder="رقم الطلب، مطعم، كابتن، هاتف"></label><button class="b low sq p-bell" aria-label="التنبيهات المفتوحة: 3">${ic('bell', 24)}<b>3</b></button><button class="b low sq" aria-label="حسابي">${ic('user', 24)}</button></header>
  <main class="p-main"><div class="p-head"><h1>غرفة العمليات</h1>${select('المطعم', 'الكل')}${select('الكابتن', 'الكل')}${select('الحي', 'الكل')}${['المتأخر فقط', 'بلا كابتن فقط', 'لها تذكرة'].map((t) => `<button class="b low" data-act="filter" data-v="${t}" aria-pressed="${S.filter === t}">${t}</button>`).join('')}</div>
  <div class="p-cols">${LIVE.map(([t, all]) => {
    const list = all.filter(([, , , , sla, who, , tags]) => ({ '': true, 'المتأخر فقط': sla === 'bad', 'بلا كابتن فقط': !who, 'لها تذكرة': tags.includes('لها تذكرة') })[S.filter]);
    const late = list.filter((c) => c[4] === 'bad').length;
    return `<section class="p-col"><h2>${t} <b>${list.length}</b>${late ? `<small class="bad">متأخر ${late}</small>` : ''}</h2><div>${list.map(tile).join('') || '<p class="dim">لا طلبات.</p>'}</div></section>`;
  }).join('')}</div></main>${view === 'open' ? detail() : ''}</div>`;

/* ---------- Drawing and the few taps that change something ---------- */
const DRAW = { captain, restaurant, panel };
let now = {};
const read = () => {
  const [app, mode, set, view] = location.hash.slice(1).split(',');
  const a = DRAW[app] ? app : 'captain';
  return { app: a, mode: mode || 'day', set: set || 'as', view: VIEWS[a].includes(view) ? view : VIEWS[a][a === 'captain' ? 1 : 0] };
};
const go = (view) => location.replace(`#${now.app},${now.mode},${now.set},${view}`);
const calm = window.matchMedia('(prefers-reduced-motion: reduce)');
const draw = (enter = false) => {
  const keep = [...document.querySelectorAll('.c-body, .p-side, .r-cols')].map((e) => e.scrollTop);
  root.innerHTML = DRAW[now.app](now.view);
  const next = [...document.querySelectorAll('.c-body, .p-side, .r-cols')];
  if (!enter) next.forEach((e, i) => (e.scrollTop = keep[i] || 0));
  else if (!calm.matches) $('.c-body, .r-new, .p-side')?.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 180 });
};
const sync = () => {
  const next = read();
  const again = next.app !== now.app || next.view !== now.view;
  now = next;
  Object.assign(fd.dataset, { mode: now.mode, set: now.set, app: now.app });
  if (again) draw(true);
};
let hush;
const say = (text) => {
  $('.toast')?.remove();
  root.insertAdjacentHTML('beforeend', `<p class="toast" role="status">${text}</p>`);
  clearTimeout(hush);
  hush = setTimeout(() => $('.toast')?.remove(), 3200);
};
const NEXT = { s1: 's2', s2: 'wait', pay: 'wait', wait: 's3', s3n: 's4', s4: 'far' };
const ACT = {
  near: () => go(now.view === 'far' ? 's1' : 's3n'),
  early: () => say('ما زلت بعيداً عن الزبون. سيُطلب منك السبب قبل تسجيل الوصول'),
  next: () => { if (now.view === 's4') S.ticks.clear(); go(NEXT[now.view]); },
  tick: (e) => { const i = +e.dataset.i; if (!S.ticks.delete(i)) S.ticks.add(i); if (now.view === 'pay') go('s2'); draw(); },
  got: (e) => { S.got = e.dataset.v; draw(); },
  sos: () => say('اضغط مطوّلاً ثانيتين للاتصال بالعمليات وإرسال موقعك'),
  prep: (e) => { S.prep = +e.dataset.v; draw(); },
  less: () => { S.prep = Math.max(5, S.prep - 5); draw(); },
  plus: () => { S.prep = Math.min(90, S.prep + 5); draw(); },
  accept: (e) => { S.gone[e.dataset.id] = S.prep; if (now.view === 'new') go('board'); draw(); },
  close: () => go('board'),
  tab: (e) => { S.tab = e.dataset.v; draw(); },
  filter: (e) => { S.filter = S.filter === e.dataset.v ? '' : e.dataset.v; draw(); },
  open: (e) => { S.sel = e.dataset.id; go('open'); draw(); },
  shut: () => { S.sel = ''; go('board'); },
};
addEventListener('click', (e) => { const b = e.target.closest('[data-act]'); if (b && ACT[b.dataset.act]) ACT[b.dataset.act](b); });
addEventListener('hashchange', sync);
setInterval(() => document.querySelectorAll('.run').forEach((e) => { const s = Math.max(0, +e.dataset.s + (e.dataset.up ? 1 : -1)); e.dataset.s = s; e.textContent = clock(s); }), 1000);
sync();
