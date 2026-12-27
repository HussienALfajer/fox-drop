/* The reference page. Everything it shows is read from tokens.js or drawn by the phones' own functions; CHECK() proves it. */
/* global window, IntersectionObserver, addEventListener, document, getComputedStyle, innerHeight, innerWidth, location, matchMedia */
/* global $, $$, RS, S, SP, TOKENS, anim, art, calm, captain, cartbar, fBar, fHalf, fHero, fItem, fLive, fLives, fNav, fRow, fSwap, fTicket, fox, heart, ic, mixOrder */
/* global moveTab, nightArt, pill, reduceQuery, searchBox, setNum, setSpeed, summary, swapText, toneOf */
{ /* Its own scope: the prototype's scripts share their names with the page. */
const T = TOKENS;
const mode = () => document.body.dataset.mode;
const ROLES = Object.fromEntries(T.roles.flatMap((g) => Object.entries(g.items)));
const code = (n) => `<code dir="ltr">${n}</code>`;
const copy = (n) => `<button class="x-copy" data-copy="${n}">${code(n)}</button>`;
const each = (o, f) => Object.entries(o).map(([k, v], i) => f(k, v, i)).join('');

/* ---------- Colours ---------- */
const lum = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255).map((x) => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4)).reduce((a, x, i) => a + x * [0.2126, 0.7152, 0.0722][i], 0);
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
const cut = (n) => (Math.floor(n * 100) / 100).toFixed(2);
const now = (role) => getComputedStyle(document.body).getPropertyValue(`--${role}`).trim();
$('#x-roles').innerHTML = T.roles
  .map((g) => `<div><h3>${g.title}</h3>${g.rule ? `<p>${g.rule}.</p>` : ''}${each(g.items, (k, r) => `<div class="x-role"><span class="x-sw"><i style="background:${r.dayHex}"></i><i style="background:${r.nightHex}"></i></span><div>${copy(k)}<p>${r.use}</p></div><span class="x-hex"><bdi dir="ltr">${r.dayHex.toUpperCase()}</bdi><bdi dir="ltr">${r.nightHex.toUpperCase()}</bdi></span></div>`)}</div>`)
  .join('');
const contrast = () => {
  $('#x-contrast').innerHTML = `<thead><tr><th>مثال</th><th>أين</th><th>الآن</th><th>المطلوب</th><th>الحكم</th></tr></thead><tbody>${T.pairs
    .map((p) => {
      const r = ratio(now(p.text), now(p.on));
      const pass = p.exception ? '<span class="x-warn">استثناء</span>' : r >= p.need ? '<span class="x-ok">واضح</span>' : p.decor ? '<span class="x-warn">لا يكفي وحده</span>' : '<span class="x-bad">غير كافٍ</span>';
      const line = { outline: 2, line: 1, alarm: 2 }[p.text];
      const star = p.text === 'action';
      return `<tr><td><span class="x-try" style="background:var(--${p.on});${line ? `box-shadow:inset 0 0 0 ${line}px var(--${p.text})` : `color:var(--${p.text})`};${p.exception ? 'font:var(--type-name)' : ''}">${line ? '' : star ? ic('star') : 'شاورما 145'}</span></td><td>${p.what}${p.exception ? '<small>بقرار المالك: نص عريض قياسه 19 أو أكبر، في الفعل الرئيسي وحده</small>' : ''}${p.decor ? `<small>${p.decor}</small>` : ''}</td><td>${cut(r)}</td><td>${p.need}</td><td>${pass}</td></tr>`;
    })
    .join('')}</tbody>`;
};
const say = (y, n, t, d) => `<div><div class="x-pair">${y}${n}</div><p><b>${t}</b><small>${d}</small></p></div>`;
const cell = (cls, css, t) => `<span class="${cls}" style="${css}">${t}</span>`;
const D0 = (r) => ROLES[r].dayHex;
const N0 = (r) => ROLES[r].nightHex;
$('#x-rules').innerHTML = [
  say(cell('y', `background:${D0('canvas')};color:${D0('text')}`, 'عرض اليوم'), cell('n', `background:${D0('canvas')};color:${D0('action')}`, 'عرض اليوم'), 'البرتقالي ليس للكتابة نهاراً', `وضوحه على الخلفية ${cut(ratio(D0('action'), D0('canvas')))} فقط. مكانه الأزرار والأيقونات التي بجانبها نص.`),
  say(cell('y', `background:${N0('canvas')};color:${N0('text')}`, 'عرض الليلة'), cell('n', `background:${N0('canvas')};color:${D0('text')}`, 'عرض الليلة'), 'الأزرق ليس للكتابة ليلاً', `وضوحه على الأسود ${cut(ratio(D0('text'), N0('canvas')))}. العاجي يأخذ مكانه، ويبقى الأزرق في الرسوم والشعار.`),
  say(cell('y', `background:${D0('tint-ember')};color:${D0('text')}`, 'مشاوي'), cell('n', `background:${D0('tint-ember')};color:${D0('text-2')}`, 'مشاوي'), 'فوق لون المطعم نص أساسي فقط', `النص الثانوي ينزل هناك إلى ${cut(ratio(D0('text-2'), D0('tint-ember')))}.`),
  say(cell('y', `background:${D0('action')};color:#fff`, 'أضف إلى السلة'), cell('n', `background:${D0('action')};color:#fff;font:var(--type-caption)`, 'خصم على كل الطلبات'), 'الأبيض على البرتقالي استثناء', 'نص قصير عريض، قياسه 19 أو أكبر، في الفعل الرئيسي وحده.'),
].join('');

/* ---------- Layers and counts ---------- */
const bar = () => { S.cart = { s1: 1, s2: 1 }; const h = cartbar(); S.cart = {}; return h; };
$('#x-layers').innerHTML = [
  ['orange'], ['blue', 'ivory'],
].map((b, i) => {
  const role = ['action', 'text'][i];
  return `<div class="x-chain"><div><span class="x-sws">${b.map((x) => `<i style="background:${T.base[x]}"></i>`).join('')}</span><b>${['برتقالي', 'أزرق نهاراً، عاجي ليلاً'][i]}</b><small>قيمة</small></div>${ic('go')}<div>${code(role)}<b>${['الفعل الرئيسي', 'النص الأساسي'][i]}</b><small>دور</small></div>${ic('go')}<div>${i ? '<b style="font:var(--type-heading)">شاورما الزاوية</b>' : bar()}<small>مكوّن</small></div></div>`;
}).join('');
const n = (o) => Object.keys(o).length;
$('#x-count').innerHTML = [[n(T.base), 'لوناً أساسياً'], [n(ROLES), 'دوراً للون'], [n(T.type), 'مقاسات كتابة'], [n(T.space), 'مسافات'], [n(T.radius), 'زوايا'], [n(T.size), 'أحجام'], [n(T.duration) + n(T.spring), 'أزمنة ونوابض']].map(([a, b]) => `<div><dd>${b}</dd><dt>${a}</dt></div>`).join('');

/* ---------- Text, spaces, sizes, corners, lines ---------- */
const WEIGHT = { 400: 'عادي', 500: 'متوسط', 700: 'عريض' };
$('#x-type').innerHTML = each(T.type, (k, t) => `<div><span>${copy(`type-${k}`)}<small>${t.size} على سطر ${t.line}، ${WEIGHT[t.weight]}</small></span><span style="font:var(--type-${k})">${t.sample.replace(/\d+–\d+|\d+ ₺/, '<bdi dir="ltr">$&</bdi>')}</span><small>${t.use}</small></div>`);
const bars = (id, group, draw) => { $(id).innerHTML = each(T[group], (k, v) => `<div><i style="${draw(v.value)}"></i><span><b>${v.value}</b> ${copy(`${group === 'duration' ? 'time' : group}-${k}`)}<small>${v.use}</small></span></div>`); };
bars('#x-space', 'space', (v) => `width:${v}px`);
bars('#x-size', 'size', (v) => `width:${v}px;height:${v}px`);
bars('#x-times', 'duration', (v) => `--w:${(v / T.duration.close.value) * 100}`);
/* Each corner with what can stand inside it: the inner corner is the outer one less the gap. */
const INSIDE = { xl: ['lg', 'md'], lg: ['sm', 'md'] };
$('#x-corners').innerHTML = each(T.radius, (k, r) => {
  const [gap, inner] = INSIDE[k] || [];
  const g = gap ? T.space[gap].value : 0;
  return `<div><div class="x-shape" style="--g:${g}px;border-radius:var(--radius-${k})">${gap ? `<i style="border-radius:var(--radius-${inner})"></i>` : ''}</div><b>${k === 'full' ? 'كاملة' : r.value}</b> ${copy(`radius-${k}`)}<small>${r.use}</small>${gap ? `<small>هنا: مسافة ${g} وزاوية داخلية ${T.radius[inner].value}</small>` : ''}</div>`;
});
$('#x-lines').innerHTML = [['line', 'box-shadow:inset 0 0 0 1px var(--line)'], ['divider', 'background:none;border-radius:0;border-bottom:1px solid var(--divider)'], ['outline', 'box-shadow:inset 0 0 0 2px var(--outline)'], ['float', 'box-shadow:var(--edge),var(--float)']]
  .map(([k, css]) => `<div><i style="${css}"></i>${copy(k)}<small>${ROLES[k]?.use || 'ظل واحد فقط، لما يطفو فوق المحتوى: السلة والطلب النشط'}</small></div>`)
  .join('');

/* ---------- Motion ---------- */
$('#x-springs').innerHTML = each(T.spring, (k, s) => {
  const p = SP[k].easing.slice(7, -1).split(',').map(Number);
  const pts = p.map((y, i) => `${(i / (p.length - 1)) * 200},${100 - y * 76}`).join(' L');
  return `<button class="x-spring" data-spring="${k}" aria-label="شغّل ${k}"><svg viewBox="0 0 200 104" aria-hidden="true"><line x1="0" x2="200" y1="24" y2="24"/><path d="M${pts}"/></svg><span class="x-track"><i></i></span>${code(k)}<small>صلابة ${s.k}، تخميد ${s.c}، ${Math.round(SP[k].duration)} مللي ثانية</small><small>${s.use}</small></button>`;
});
const play = (b) => {
  const i = $('.x-track i', b);
  const far = i.parentElement.offsetWidth - 36;
  const go = b.dataset.at !== '1';
  b.dataset.at = go ? 1 : 0;
  const at = (x) => ({ transform: `translateX(${-x}px)` });
  i.style.transform = go ? at(far).transform : 'none';
  anim(i, go ? [at(0), at(far)] : [at(far), at(0)], { ...SP[b.dataset.spring] });
};

/* ---------- Components. A recipe row: what, where, which property, which token ---------- */
const br = RS.find((r) => r.id === 'br');
const cap = (t) => `<span class="x-cap">${t}</span>`;
const foot = (h, two) => `<div class="x-foot ${two ? 'two' : ''}"><div class="dock">${h}</div></div>`;
S.order = { s1: 1, s2: 1 };
const ring = $('.c-ring', Object.assign(document.createElement('div'), { innerHTML: mixOrder() })).outerHTML;
const plate = (stage, t, html) => `<div class="order" data-stage="${stage}" style="--tone:${stage === 6 ? 'var(--ok-ground)' : toneOf(RS[0])}">${ring.replace('<div class="sc">', `<div class="sc"><div class="sc-i">${html}</div>`)}<small>${t}</small></div>`;
const PARTS = [
  {
    id: 'button', t: 'الزر', d: 'أربع درجات، وواحد برتقالي في الشاشة.',
    h: `<button class="b1">تأكيد الطلب</button><div class="x-row"><button class="b2">مساعدة</button><button class="bp">اتصال</button><button class="b3">إلغاء الطلب</button></div>${cap('ينتظر، ثم معطّل')}<button class="b1" aria-label="جارٍ الإرسال"><span class="wait-dots"><i></i><i></i><i></i></span></button><button class="b1" disabled>أضف صنفاً أولاً</button>${cap('مضغوط: ينكمش قليلاً لحظة اللمس')}<button class="b1" style="scale:.96">تأكيد الطلب</button>${cap('أيقونة وحدها')}<div class="x-row"><button class="rb" aria-label="رجوع">${ic('back')}</button>${heart()}</div>`,
    r: [['أرضية الرئيسي', '.b1', 'ground', 'action'], ['نص الرئيسي', '.b1', 'ink', 'on-action'], ['خط الرئيسي', '.b1', 'type', 'type-name'], ['ارتفاع الرئيسي', '.b1', 'height', 'size-main'], ['زاوية الكل', '.b1', 'corner', 'radius-full'], ['ارتفاع الثانوي', '.b2', 'height', 'size-touch'], ['حد الثانوي', '.b2', 'edge', 'line'], ['أرضية المهم', '.bp', 'ground', 'pick'], ['نص الإلغاء', '.b3', 'ink', 'bad'], ['المعطّل', '.b1:disabled', 'ground', 'sunken']],
    y: 'اكتب الفعل نفسه: «تأكيد الطلب». والمعطّل يقول ما ينقصه.', n: 'لا زرّين برتقاليين في شاشة واحدة، عدا زر الإضافة بجانب كل وجبة.',
  },
  {
    id: 'qty', t: 'الكمية', d: 'زر الإضافة يتمدد ويصير عدّاداً في مكانه.',
    h: `<div class="x-row"><span class="qty" data-item="x" data-q="0"><button class="q-m" data-act="dec" aria-label="أنقص">${ic('minus', 18)}</button><span class="num" data-v="0" aria-label="0"></span><button class="q-p" data-act="add" aria-label="أضف">${ic('plus', 20)}</button></span><span class="qty" data-item="y" data-q="0" data-start="2"><button class="q-m" data-act="dec" aria-label="أنقص">${ic('minus', 18)}</button><span class="num" data-v="0" aria-label="0"></span><button class="q-p" data-act="add" aria-label="أضف">${ic('plus', 20)}</button></span></div>`,
    r: [['قبل الإضافة', '.qty[data-item=x]', 'ground', 'action'], ['بعدها', '.qty[data-item=y]', 'ground', 'surface'], ['مساحة اللمس', '.q-p', 'height', 'size-touch'], ['خط العدد', '.qty[data-item=y] .num', 'size', 'type-strong'], ['الزاوية', '.qty', 'corner', 'radius-full']],
    y: 'الوجبة تطير إلى السلة مع كل إضافة.', n: 'لا يظهر العدّاد لوجبة غير متوفرة. تُكتب مكانه «يتوفر غداً».',
  },
  {
    id: 'cats', t: 'أقسام القائمة', d: 'المؤشر يتمدد إلى القسم الجديد ثم يلحقه طرفه الآخر. وبجانبه زر يبحث في القائمة.',
    h: fBar(RS[0]),
    r: [['المؤشر', '.cpill', 'ground', 'pick'], ['نص المختار', '.on', 'ink', 'on-pick'], ['نص الباقي', 'button:not(.on)', 'ink', 'text'], ['الخط', 'button', 'type', 'type-strong'], ['ارتفاع اللمس', 'button', 'height', 'size-touch']],
    y: 'يبقى ثابتاً أعلى القائمة، ويتبع ما تقرؤه وأنت تنزل.', n: 'ليس للتنقل بين الشاشات. ذلك عمل الشريط السفلي.',
  },
  {
    id: 'field', t: 'البحث والحقل', d: 'شكل واحد للبحث وللكتابة. في صفحة المطعم يبدأ البحث زراً دائرياً، ويفتح هذا الشكل بعد الضغط.',
    h: `${searchBox('ابحث في القائمة')}${cap('حقل')}<div><label class="field"><input value="0944 000 000" inputmode="tel" dir="ltr" style="text-align:right" aria-label="رقم الهاتف"></label><p class="hint">نرسل إليه رمز التأكيد</p></div>${cap('فيه خطأ')}<div><label class="field" data-bad><input value="0944 000" inputmode="tel" dir="ltr" style="text-align:right" aria-label="رقم الهاتف، ناقص"></label><p class="hint" data-bad>${ic('alert', 18)}الرقم ناقص. اكتب عشرة أرقام.</p></div>`,
    r: [['الأرضية', '.search', 'ground', 'surface'], ['حد البحث', '.search', 'edge', 'line'], ['حد الحقل', '.field', 'edge', 'outline'], ['النص المؤقت', '.search', 'ink', 'text-2'], ['الارتفاع', '.search', 'height', 'size-touch'], ['حد الخطأ', '.field[data-bad]', 'edge', 'bad'], ['نص الخطأ', '.hint[data-bad]', 'ink', 'bad']],
    y: 'رسالة الخطأ تقول ما العمل، لا ما الخطأ فقط.', n: 'لا يكفي الحد الأحمر وحده بلا كلمة.',
  },
  {
    id: 'hero', t: 'بطاقة العرض', d: 'أول ما يراه الزبون: عرض واحد من مطعم واحد.',
    h: fHero(RS[0]),
    r: [['لون نوع الطعام، هنا الشاورما', '.hero', 'ground', 'tint-peach'], ['الزاوية', '.hero', 'corner', 'radius-xl'], ['الحشوة', '.hero', 'pad', 'space-lg'], ['العنوان', 'strong', 'type', 'type-title'], ['اللوح الداخلي', '.duo', 'corner', 'radius-md'], ['الشارة', '.chip', 'height', 'size-chip']],
    y: 'الأرضية واحد من ألوان tint الأربعة حسب نوع الطعام، وتبقى مع المطعم حتى شاشة الطلب.', n: 'لا أكثر من بطاقة عرض واحدة في الرئيسية.',
  },
  {
    id: 'half', t: 'بطاقتان متجاورتان', d: 'بابان سريعان: الأكثر طلباً، والعروض.',
    h: `<div class="halves" style="margin:0">${fHalf(RS[3], 'الأكثر طلباً')}${fHalf(RS[2], 'العروض')}</div>`,
    r: [['الزاوية', '.half', 'corner', 'radius-lg'], ['الحشوة', '.half', 'pad', 'space-lg'], ['بينهما', '.halves', 'gap', 'space-md'], ['الاسم', '.nm', 'type', 'type-name'], ['التسمية', '.half > span', 'type', 'type-label']],
    y: 'لونان مختلفان جنباً إلى جنب.', n: 'لا تُكتب فيها جملة طويلة. سطر واحد تحت الاسم.',
  },
  {
    id: 'row', t: 'صف المطعم', d: 'ثلاث حالات: مفتوح، وجديد بلا تقييم، ومغلق.',
    h: [RS[1], RS[2], RS[4]].map(fRow).join(''),
    r: [['الصورة', '.tile', 'height', 'size-tile'], ['زاويتها', '.tile', 'corner', 'radius-md'], ['بين الصورة والنص', '.row', 'gap', 'space-md'], ['الاسم', '.nm', 'type', 'type-strong'], ['التفاصيل', 'small', 'type', 'type-caption'], ['النجمة', '.rate .ic', 'ink', 'action'], ['الفاصل', '.row + .row', 'rule', 'divider']],
    y: 'المغلق يبقى في القائمة ويقول متى يفتح.', n: 'النجمة لا تظهر بلا رقم. المطعم الجديد يُكتب له «جديد».',
  },
  {
    id: 'dish', t: 'صف الوجبة', d: 'الاسم والوصف والسعر، وزر الإضافة في الطرف.',
    h: [RS[0].menu[0][1][0], RS[0].menu[0][1][1], RS[0].menu[1][1][2]].map(fItem(RS[0])).join(''),
    r: [['الصورة', '.tile', 'height', 'size-tile-lg'], ['زاويتها', '.tile', 'corner', 'radius-md'], ['الاسم', 'b', 'type', 'type-strong'], ['السعر', '.pr', 'type', 'type-strong'], ['الوصف', 'small', 'type', 'type-caption'], ['بين الأجزاء', '.it', 'gap', 'space-md']],
    y: 'غير المتوفر يبقى واضح القراءة، وصورته وحدها تبهت.', n: 'الوصف لا يتجاوز سطرين.',
  },
  {
    id: 'nav', t: 'الشريط السفلي', d: 'أربعة أقسام، وقطرة فوق المختار.', flush: 1,
    h: foot(fNav()),
    r: [['الأرضية', '.nav', 'ground', 'surface'], ['ارتفاع القسم', '.nav button', 'height', 'size-nav'], ['التسمية', '.nav button', 'type', 'type-label'], ['نص المختار', '.nav .on', 'ink', 'text'], ['نص الباقي', '.nav button:not(.on)', 'ink', 'text-2'], ['الأيقونة', '.nav .ic', 'width', 'size-icon'], ['القطرة', '.npill::before', 'ground', 'pick']],
    y: 'المختار يُعرف بثلاث علامات: القطرة، والأيقونة الممتلئة، ولون النص الأساسي.', n: 'لا زر خامس، ولا رقم فوق أيقونة.',
  },
  {
    id: 'bars', t: 'السلة والطلب النشط', d: 'شريطان فوق الأقسام، ولا يظهران بلا سبب.', flush: 1,
    h: `${foot(bar() + fNav(), 1)}${foot(fLive(RS[0], 1) + bar() + fNav(), 1)}${foot(fLives(2, 'لديك طلبان نشطان') + fNav(), 1)}`,
    r: [['أرضية السلة', '.cartbar', 'ground', 'action'], ['نص السلة', '.cartbar', 'type', 'type-name'], ['ارتفاع السلة', '.cartbar', 'height', 'size-main'], ['عدد الأصناف', '.cb-n', 'ground', 'pick'], ['أرضية الطلب', '.live', 'ground', 'surface'], ['حد الطلب', '.live', 'edge', 'outline'], ['حالة الطلب', '.live b', 'type', 'type-strong'], ['ارتفاع الطلب', '.live', 'height', 'size-main']],
    y: 'إن اجتمعا، فالطلب النشط فوق السلة. وإن تعددت الطلبات، فشريط واحد فيه عددها.', n: 'السلة الفارغة لا تترك مكاناً محجوزاً.',
  },
  {
    id: 'ticket', t: 'تذكرة المطعم', d: 'رأس صفحة المطعم، بحافة مقصوصة كالإيصال.',
    h: fTicket(RS[0]),
    r: [['لون نوع الطعام، هنا الشاورما', '.tk-g', 'ground', 'tint-peach'], ['الزاوية العليا', '.tk-g', 'corner', 'radius-xl'], ['الوقت', 'strong', 'type', 'type-display'], ['الاسم', '.nm', 'type', 'type-heading'], ['الشارة', '.chip', 'type', 'type-label']],
    y: 'الوقت أكبر من الاسم، لأنه سؤال الزبون الأول.', n: 'لا تُستعمل الحافة المقصوصة في مكان آخر.',
  },
  {
    id: 'plate', t: 'طبق الطلب', d: 'خمسة أجزاء حول الطبق، لكل مرحلة جزء.', flush: 1,
    h: `<div class="x-plates">${plate(1, 'التحضير', art('shawarma'))}${plate(4, 'في الطريق', '<span data-night>' + art('scooter') + '</span>')}${plate(6, 'تم التسليم', fox('order-stages/fox-order-delivered'))}</div>`,
    r: [['ما اكتمل', '[data-stage="1"] .c-seg.on', 'stroke', 'pick'], ['المرحلة الجارية', '[data-stage="1"] .c-fill', 'stroke', 'action'], ['ما بقي', '[data-stage="1"] .c-seg:not(.on)', 'stroke', 'outline'], ['بعد التسليم', '[data-stage="6"] .c-seg', 'stroke', 'ok']],
    y: 'الحلقة تتوقف قبل نهاية الجزء، ولا يكمله إلا انتقال المرحلة فعلاً.', n: 'لا يُكتب عدّاد دقائق داخلها. الوقت المتوقع في البطاقة تحتها.',
  },
  {
    id: 'cards', t: 'بطاقات الطلب', d: 'الكابتن، ثم ما طلبته وكم تدفع.',
    h: `${captain().replace('class="cap-c"', 'class="cap-c on"')}${summary()}`,
    r: [['الأرضية', '.sum', 'ground', 'surface'], ['الزاوية', '.sum', 'corner', 'radius-lg'], ['الحشوة', '.sum', 'pad', 'space-lg'], ['المجموع', '.tot', 'type', 'type-strong'], ['زر الاتصال', '.cap-c button', 'ground', 'pick'], ['ارتفاع الزر', '.cap-c button', 'height', 'size-touch']],
    y: 'الاتصال يظهر حين يستلم الكابتن الطلب، ويختفي بعد التسليم.', n: 'لا يوضع لوح داخل هذه البطاقات، والفاصل يكفي. اللوح الداخلي لبطاقة العرض وحدها.',
  },
  {
    id: 'sheet', t: 'الورقة', d: 'سؤال واحد وجواباه، يصعد من أسفل الشاشة.', flush: 1, dim: 1,
    h: `<div class="paper">${fSwap(RS[0], br)}</div>`,
    r: [['الأرضية', '.paper', 'ground', 'surface'], ['الزاوية العليا', '.paper', 'corner', 'radius-xl'], ['الحشوة', '.paper', 'pad', 'space-xl'], ['السؤال', 'h2', 'type', 'type-heading'], ['الشرح', 'p', 'ink', 'text-2']],
    y: 'الزر الأول يكرر كلمات السؤال: «سلة جديدة».', n: 'لا تُستعمل لخبر لا يحتاج جواباً.',
  },
  {
    id: 'msg', t: 'رسائل الحالة', d: 'نجاح، وتنبيه، وخطأ.',
    h: [['ok', 'check', 'تم التسليم', 'بالعافية!'], ['warn', 'clock', 'المطعم مزدحم الآن', 'قد يتأخر طلبك عشر دقائق.'], ['bad', 'alert', 'لم يصل طلبك إلى المطعم', 'تحقق من الاتصال ثم أعد الإرسال.']].map(([c, i, t, d]) => `<div class="msg ${c}">${ic(i)}<b>${t}</b><p>${d}</p></div>`).join(''),
    r: [['أرضية النجاح', '.ok', 'ground', 'ok-ground'], ['عنوان النجاح', '.ok b', 'ink', 'ok'], ['أرضية التنبيه', '.warn', 'ground', 'warn-ground'], ['عنوان التنبيه', '.warn b', 'ink', 'warn'], ['أرضية الخطأ', '.bad', 'ground', 'bad-ground'], ['عنوان الخطأ', '.bad b', 'ink', 'bad'], ['الزاوية', '.msg', 'corner', 'radius-lg']],
    y: 'ما حدث في السطر الأول، وما العمل في الثاني.', n: 'لا تُستعمل ألوانها للزينة أو للعروض.',
  },
  {
    id: 'empty', t: 'الفراغ والانتظار', d: 'الثعلب حين لا شيء، وأشكال هادئة حين يُحمَّل شيء.',
    h: `<div class="empty">${fox('scenes/fox-scene-empty-cart')}<h2>لا طلبات بعد</h2><p>أول طلب لك يظهر هنا.</p><button class="b1">تصفّح المطاعم</button></div>${cap('أثناء التحميل')}<div class="row" aria-hidden="true"><span class="bone" style="flex:none;width:60px;height:60px;border-radius:var(--radius-md)"></span><span><i class="bone" style="display:block;width:60%;height:16px"></i><i class="bone" style="display:block;width:40%;height:12px;margin-top:var(--space-sm)"></i></span></div>`,
    r: [['العنوان', 'h2', 'type', 'type-heading'], ['الشرح', '.empty p', 'ink', 'text-2'], ['شكل التحميل', '.bone', 'ground', 'divider'], ['زاوية الصورة', '.bone', 'corner', 'radius-md']],
    y: 'كل شاشة فارغة تقول ما الخطوة التالية، بزر واحد.', n: 'لا دائرة تدور في وسط الشاشة.',
  },
];
$('#x-parts').innerHTML = PARTS.map((p) => `<article class="x-part" id="c-${p.id}"><div class="x-stage ${p.flush ? 'flush' : ''} ${p.dim ? 'dim' : ''}">${p.h}</div><div><h3>${p.t}</h3><p class="x-p">${p.d}</p><table class="x-recipe"></table><div class="x-do"><p class="y">${ic('check')}<span>${p.y}</span></p><p class="n">${ic('close')}<span>${p.n}</span></p></div></div></article>`).join('');
$$('.x-stage [data-r]').forEach((e) => ['data-r', 'data-press', 'tabindex', 'role', 'aria-label'].forEach((k) => e.removeAttribute(k)));
$$('.x-plates .order').forEach((o) => { const s = +o.dataset.stage; $$('.c-seg', o).forEach((c, i) => c.classList.toggle('on', s === 6 || i < (s === 1 ? 1 : 2))); const f = $('.c-fill', o); f.style.strokeDashoffset = s === 1 ? -1.11 : -2.11; f.style.strokeDasharray = '.4 4.6'; f.style.opacity = s === 6 ? 0 : 1; });

/* What a token is worth right now, and what the drawn element really has. */
const hexOf = (rgb) => '#' + rgb.match(/\d+/g).slice(0, 3).map((x) => (+x).toString(16).padStart(2, '0')).join('');
const worth = (t) => {
  if (ROLES[t]) return now(t);
  const [g, ...rest] = t.split('-');
  const v = T[g][rest.join('-')];
  return g === 'type' ? `${v.size}/${v.line}/${v.weight}` : v.value;
};
const has = (root, sel, prop) => {
  const [q, pseudo] = sel.split('::');
  const e = $(q, root);
  if (!e) return 'missing';
  const s = getComputedStyle(e, pseudo && `::${pseudo}`);
  const px = (v) => Math.round(parseFloat(v) * 100) / 100;
  return {
    ground: () => hexOf(s.backgroundColor),
    ink: () => hexOf(s.color),
    stroke: () => hexOf(s.stroke),
    edge: () => hexOf(s.boxShadow),
    rule: () => hexOf(s.borderTopColor),
    type: () => `${px(s.fontSize)}/${px(s.lineHeight)}/${s.fontWeight}`,
    size: () => `${px(s.fontSize)}/${T.type.strong.line}/${s.fontWeight}`,
    corner: () => px(s.borderTopLeftRadius),
    height: () => Math.round(e.offsetHeight || e.getBoundingClientRect().height),
    width: () => Math.round(e.getBoundingClientRect().width),
    pad: () => px(s.paddingTop),
    gap: () => px(s.columnGap),
  }[prop]();
};
const recipes = () => PARTS.forEach((p) => {
  $(`#c-${p.id} .x-recipe`).innerHTML = p.r.map(([t, , , k]) => {
    const v = worth(k);
    return `<tr><td>${t}</td><td>${copy(k)}</td><td>${ROLES[k] ? `<bdi dir="ltr">${v.toUpperCase()}</bdi><i style="background:${v}"></i>` : `<bdi dir="ltr">${String(v).replace(/\/\d+$/, '').replace('/', ' / ')}</bdi>`}</td></tr>`;
  }).join('');
});
window.CHECK = () => PARTS.flatMap((p) => p.r.map(([t, sel, prop, k]) => [p.id, t, k, String(worth(k)), String(has($(`#c-${p.id} .x-stage`), sel, prop))]).filter((x) => x[3] !== x[4]));

/* ---------- Screens ---------- */
const SHOTS = [['home', 'الرئيسية'], ['rest', 'المطعم'], ['cart', 'إضافة وجبتين'], ['home-cart', 'الرئيسية ومعك سلة'], ['order', 'التحضير'], ['home-live', 'الرئيسية ولك طلب'], ['o4', 'في الطريق'], ['o6', 'التسليم']];
$('#x-reel').innerHTML = SHOTS.map(([k, t]) => `<li><figure><img data-shot="final-*-${k}" alt="${t}" loading="lazy"><figcaption>${t}</figcaption></figure></li>`).join('');

/* ---------- Day and night ---------- */
const paint = (m) => {
  document.body.dataset.mode = m;
  $$('[data-shot]').forEach((i) => (i.src = `shots/${i.dataset.shot.replace('*', m)}.jpg`));
  $$('[data-night]').forEach((e) => (e.innerHTML = m === 'night' ? nightArt('scooter') : art('scooter')));
  $$('#x-mode button').forEach((b) => b.setAttribute('aria-pressed', b.dataset.v === m));
  contrast();
  recipes();
};
paint('day');
$('#x-mode').addEventListener('click', (e) => {
  const m = e.target.dataset.v;
  if (!m || m === mode()) return;
  if (!document.startViewTransition || calm()) return paint(m);
  const r = e.target.getBoundingClientRect();
  const at = `${r.left + r.width / 2}px ${r.top + r.height / 2}px`;
  document.startViewTransition(() => paint(m)).ready.then(() => document.documentElement.animate({ clipPath: [`circle(0 at ${at})`, `circle(150vmax at ${at})`] }, { duration: 620, easing: 'cubic-bezier(.45,.05,.3,1)', pseudoElement: '::view-transition-new(root)' }));
});

/* ---------- The examples answer ---------- */
const count1 = (q, v) => { q.dataset.q = v; setNum($('.num', q), v); };
$$('.qty').forEach((q) => count1(q, +q.dataset.start || 0));
let toastT = 0;
const note = (t) => {
  $('.x-toast')?.remove();
  document.body.insertAdjacentHTML('beforeend', `<div class="x-toast" role="status">${t}</div>`);
  anim($('.x-toast'), [{ opacity: 0, transform: 'translateY(14px)' }, { opacity: 1, transform: 'none' }], { ...SP.soft });
  clearTimeout(toastT);
  toastT = setTimeout(() => $('.x-toast')?.remove(), 1800);
};
document.addEventListener('click', (e) => {
  const b = e.target.closest('button');
  if (!b || b.closest('#phone')) return;
  if (b.dataset.copy) return navigator.clipboard.writeText(`--${b.dataset.copy}`).then(() => note(`نُسخ <bdi dir="ltr">--${b.dataset.copy}</bdi>`), () => note('المتصفح منع النسخ. حدّد الاسم وانسخه.'));
  if (b.dataset.spring) return play(b);
  const act = b.dataset.act;
  if (act === 'add' || act === 'dec') { const q = b.closest('.qty'); count1(q, Math.max(0, Math.min(20, +q.dataset.q + (act === 'add' ? 1 : -1)))); }
  if (act === 'tab') moveTab(b.closest('.nav'), b);
  if (act === 'cat') { $('.on', b.parentElement).classList.remove('on'); b.classList.add('on'); pill(b.parentElement); }
  if (act === 'heart') { b.setAttribute('aria-pressed', b.getAttribute('aria-pressed') !== 'true'); anim($('svg', b), [{ transform: 'scale(.7)' }, { transform: 'none' }], { ...SP.settle }); }
});

/* ---------- The two phones ---------- */
{
  const frames = $$('iframe');
  const state = {};
  const tell = (act, v) => frames.forEach((f) => f.contentWindow.postMessage({ act, v }, '*'));
  const mark = (box, v) => $$(`${box} button`).forEach((b) => b.setAttribute('aria-pressed', b.dataset.v === v));
  const fit = () => {
    const main = $('main').clientWidth;
    const room = innerWidth > 1000 ? (main - 330) / 2 - 24 : innerWidth > 760 ? main / 2 - 30 : main - 20;
    document.documentElement.style.setProperty('--z', Math.max(0.6, Math.min(1, room / 390, (innerHeight - 130) / 844)).toFixed(3));
  };
  addEventListener('resize', fit);
  fit();
  addEventListener('message', (e) => {
    if (!frames.some((f) => f.contentWindow === e.source)) return;
    state[e.data.id] = e.data;
    const all = Object.values(state);
    swapText($('#x-play'), all.some((s) => s.playing) ? 'أوقف العرض' : 'شغّل الاثنين');
    if (all.every((s) => s.scr === all[0].scr)) mark('#x-scr', all[0].scr);
  });
  $('#x-play').addEventListener('click', () => {
    const on = Object.values(state).some((s) => s.playing);
    if (!on && matchMedia('(prefers-reduced-motion: reduce)').matches) tell('move');
    /* A phone that is already in the wanted state is left alone, so the two never drift apart. */
    frames.forEach((f, i) => !!state[i]?.playing === on && f.contentWindow.postMessage({ act: 'play' }, '*'));
  });
  $('#x-scr').addEventListener('click', (e) => e.target.dataset.v && tell('screen', e.target.dataset.v));
  $('#x-speed').addEventListener('click', (e) => {
    if (!e.target.dataset.v) return;
    tell('speed', e.target.dataset.v);
    setSpeed(+e.target.dataset.v);
    mark('#x-speed', e.target.dataset.v);
  });
}

/* ---------- The page's own list of sections ---------- */
$('#x-mark').src = `${location.protocol === 'file:' ? '../../../docs/brand/' : 'brand/'}logo/mark/mark-ivory.svg`;
const parts = $$('main > section');
$('#x-nav').innerHTML = parts.map((s) => `<a href="#${s.id}">${s.dataset.t}</a>`).join('');
const seen = new IntersectionObserver((list) => {
  const e = list.find((x) => x.isIntersecting);
  if (!e) return;
  $$('#x-nav a').forEach((a) => (a.hash === `#${e.target.id}` ? a.setAttribute('aria-current', 'true') : a.removeAttribute('aria-current')));
  const nav = $('#x-nav');
  const a = $('[aria-current]', nav);
  if (nav.scrollWidth > nav.clientWidth) nav.scrollTo({ left: a.offsetLeft - nav.clientWidth / 2 + a.offsetWidth / 2, behavior: 'smooth' });
}, { rootMargin: '-30% 0px -65% 0px' });
parts.forEach((s) => seen.observe(s));
const settle = () => $$('.x-stage :is(.cats, .nav)').forEach((c) => pill(c, true));
document.fonts.ready.then(settle);
addEventListener('resize', settle);
const quiet = () => document.documentElement.classList.toggle('calm', reduceQuery.matches);
reduceQuery.addEventListener('change', quiet);
quiet();
}
