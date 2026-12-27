/* The page: tabs, notes, speed, the automatic tour. */
/* global window, PointerEvent,addEventListener, dispatchEvent, document, history, innerHeight, innerWidth, location, scrollTo */
/* global $, $$, D, L, M, S, boot, calm, jump, makeRect, phone, pill, plan, pressDown, reduceQuery, setSpeed, setStage, wait */
const NOTES = window.MIX_NOTES || [
  { pg: '#ecece8', ink: '#14221e', sw: ['#bfee92', '#c6e2ff', '#ffcab1', '#ffe0a8', '#14221e'], idea: 'بنية Mintday نفسها على الطعام: بطاقة كبيرة، بطاقتان ملونتان، قائمة بيضاء هادئة، وزر داكن واحد. الألوان والزوايا والأزمنة كما قستها عندهم.', move: 'اضغط صفاً من القائمة: المربع الملوّن يكبر ويصير تذكرة المطعم، والرسمة والاسم يسافران معه.', weak: 'جميل، لكنه لا يقول إنه فوكس دروب. لون العلامة وثعلبها شبه غائبين.' },
  { pg: '#ffd9c4', ink: '#06224f', sw: ['#ff6e31', '#03428e', '#fffaed', '#ffd9b8', '#ffe39f'], idea: 'ثعلبك هو من يستقبلك ويطبخ ويوصل. البرتقالي والأزرق من شعارك، والطلب تذكرة ورقية لها ثقبان وختم.', move: 'أضف وجبة: الثعلب يقفز في شريط السلة. ثم افتح السلة: الشريط يصير تذكرة، والثعلب يبدّل عمله مع كل مرحلة.', weak: 'الشخصية تحتاج رسوماً جديدة لكل حالة، وظهورها الكثير قد يُتعب من يطلب كل يوم.' },
  { pg: '#f3e3cd', ink: '#1c1410', sw: ['#ffd48a', '#c4ec9a', '#ffb59c', '#b9dcff', '#ffc9dc'], idea: 'طبق واحد يملأ الشاشة ويصبغها بلونه. تمرّر فيتدحرج الطبق ويتبدل العالم كله.', move: 'اسحب الأطباق يميناً ويساراً، ثم افتح واحداً. في الطلب تكتمل حلقة حول الصحن.', weak: 'يعرض مطعماً واحداً في كل لحظة، فالمقارنة أبطأ. ويحتاج صور وجبات مقصوصة الخلفية.' },
  { pg: '#d5e8f6', ink: '#23304d', sw: ['#a9d8ff', '#ff6e31', '#ffd58a', '#a6d7b0', '#23304d'], idea: 'المطاعم دكاكين في شارع حيّك. لكل مطعم مظلته ولونه، والأصناف واقفة على رفوفه.', move: 'اضغط دكاناً: مظلته تنفرد فوق الشاشة. وفي الطلب تقطع الدراجة الشارع والكاميرا تتبعها حتى بابك.', weak: 'الأثقل رسماً وتنفيذاً. مع عشرات المطاعم يصير الشارع طويلاً، فيبقى للمختارة منها.' },
  { pg: '#e7e9ee', ink: '#0c1424', sw: ['#0c1424', '#ff6e31', '#f3f4f7', '#ffffff'], idea: 'أبيض وأرقام كبيرة وشريط واحد حي أسفل الشاشة. الأسرع لمن يعرف ما يريد، والأخف على هاتف ضعيف.', move: 'جرّب التصنيفات: الصفوف تنزلق إلى أماكنها. ثم أضف وجبة وافتح السلة: الشريط يكبر ويصير شاشة الطلب.', weak: 'أقل دفئاً ومفاجأة من البقية، والثعلب والرسوم دورهما فيه صغير.' },
];
const SCR = { home: 'الرئيسية', rest: 'المطعم', order: 'الطلب' };
function ui() {
  $$('#scr button').forEach((b) => b.classList.toggle('on', b.dataset.k === S.scr));
  const nx = $('#next');
  nx.hidden = S.scr !== 'order' || S.stage >= 6;
  $('#hold').hidden = S.scr !== 'order';
  $('#hold').textContent = S.auto ? 'أوقف التقدّم' : 'تابع التقدّم';
}
function choose(d, scr) {
  stopTour();
  const n = NOTES[d];
  $$('#tabs button').forEach((b, i) => {
    b.classList.toggle('on', i === d);
    b.setAttribute('aria-pressed', i === d);
  });
  document.documentElement.style.setProperty('--pg', n.pg);
  document.documentElement.style.setProperty('--ink', n.ink);
  $('#name').textContent = D[d].name;
  $('#idea').textContent = n.idea;
  $('#move').textContent = n.move;
  $('#weak').textContent = n.weak;
  $('#sw').innerHTML = n.sw.map((c) => `<i style="background:${c}"></i>`).join('');
  boot(d, scr);
  pill($('#tabs'), !choose.ran);
  choose.ran = true;
  const on = $('#tabs .on');
  const t = $('#tabs');
  t.scrollTo({ left: on.offsetLeft - t.clientWidth / 2 + on.offsetWidth / 2, behavior: 'smooth' });
  try {
    history.replaceState(null, '', `#d${d + 1}`);
  } catch {
    /* A sandboxed frame may refuse history changes; the page works without them. */
  }
}

/* The tour drives the real prototype with a visible pointer. */
let tour = 0;
function stopTour() {
  if (!tour) return;
  tour = 0;
  $('.ptr', phone)?.remove();
  $('#play').textContent = 'شغّل العرض';
}
async function runTour() {
  stopTour();
  const id = (tour = Date.now());
  $('#play').textContent = 'أوقف العرض';
  S.auto = true;
  boot(S.d);
  const ok = () => tour === id;
  const p = document.createElement('i');
  p.className = 'ptr';
  phone.appendChild(p);
  let at = { x: phone.offsetWidth * 0.5, y: phone.offsetHeight * 0.92 };
  p.style.transform = `translate(${at.x}px,${at.y}px)`;
  const idle = async () => {
    for (let i = 0; i < 60 && S.busy && ok(); i++) await wait(60);
  };
  const tap = async (q) => {
    if (!ok()) return;
    await idle();
    const el = typeof q === 'string' ? $(q, L[S.scr]) : q;
    if (!el || !ok()) return;
    const r = makeRect(phone)(el.getBoundingClientRect());
    const to = { x: r.x + r.w / 2, y: r.y + Math.min(r.h / 2, 120) };
    phone.appendChild(p);
    const a = p.animate([{ transform: `translate(${at.x}px,${at.y}px)` }, { transform: `translate(${to.x}px,${to.y}px)` }], { duration: calm() ? 1 : 620, easing: 'cubic-bezier(.4,.1,.2,1)' });
    a.playbackRate = M.speed;
    p.style.transform = `translate(${to.x}px,${to.y}px)`;
    at = to;
    await a.finished.catch(() => {});
    if (!ok()) return;
    p.animate([{ scale: 1 }, { scale: 0.7 }, { scale: 1 }], { duration: 300 });
    pressDown(el.closest('[data-press],button') || el);
    await wait(130);
    dispatchEvent(new PointerEvent('pointerup'));
    if (ok()) el.click();
  };
  await wait(900);
  if (S.d === 2) {
    const c = $('.c-car', L.home);
    for (const i of [1, 2, 0]) {
      if (!ok()) return;
      c.scrollTo({ left: -i * c.clientWidth, behavior: calm() ? 'auto' : 'smooth' });
      await wait(1050);
    }
  }
  if (S.d === 4) {
    await tap('[data-f="برغر"]');
    await wait(1200);
    await tap('[data-f="الكل"]');
    await wait(1100);
  }
  const first = D[S.d].tour || ['.a-row[data-r=br]', '.b-card[data-r=sh]', '.c-sl[data-r=sh]', '.e-shop[data-r=sh]', '.f-row[data-r=sh]'][S.d];
  if ((S.d === 1 || D[S.d].tour) && ok()) {
    $('.scroll', L.home).scrollTo({ top: 230, behavior: calm() ? 'auto' : 'smooth' });
    await wait(800);
  }
  await tap(first);
  await wait(1500);
  if (!ok()) return;
  await tap('[data-act=back]');
  await wait(1100);
  await tap(first);
  await wait(1300);
  if (!ok()) return;
  const sc = $('.scroll', L.rest);
  sc?.scrollTo({ top: [330, 330, 190, 330, 300][S.d], behavior: calm() ? 'auto' : 'smooth' });
  await wait(900);
  const adds = ok() ? $$('.q-p', L.rest) : [];
  for (const b of [adds[0], adds[1], adds[0]]) {
    await tap(b);
    await wait(950);
  }
  await tap('.cartbar');
  if (ok()) {
    await wait(700);
    stopTour();
  }
}

{
  $('#tabs').insertAdjacentHTML('beforeend', D.map((d, i) => `<button data-i="${i}">${d.name}</button>`).join(''));
  $('#tabs').addEventListener('click', (e) => e.target.dataset.i && choose(+e.target.dataset.i));
  $('#scr').innerHTML = Object.entries(SCR).map(([k, v]) => `<button data-k="${k}">${v}</button>`).join('');
  $('#scr').addEventListener('click', (e) => {
    const k = e.target.dataset.k;
    if (!k) return;
    stopTour();
    jump(k);
    if (k === 'order') plan();
  });
  $('#next').addEventListener('click', () => setStage(Math.min(6, S.stage + 1)));
  $('#hold').addEventListener('click', () => {
    S.auto = !S.auto;
    plan();
    ui();
  });
  $('#play').addEventListener('click', () => (tour ? stopTour() : runTour()));
  $('#slow').addEventListener('click', (e) => {
    const s = e.target.dataset.s;
    if (!s) return;
    $$('#slow button').forEach((b) => b.classList.toggle('on', b === e.target));
    setSpeed(+s);
    plan();
  });
  const calmUi = () => {
    document.documentElement.classList.toggle('calm', calm());
    $('#rm').hidden = !reduceQuery.matches || M.force;
  };
  $('#rmgo').addEventListener('click', () => {
    M.force = true;
    calmUi();
  });
  reduceQuery.addEventListener('change', calmUi);
  calmUi();
  const fit = () => {
    const z = innerWidth <= 760 ? 1 : Math.max(0.62, Math.min(1, (innerHeight - 124) / 862));
    document.documentElement.style.setProperty('--z', z);
  };
  addEventListener('resize', fit);
  fit();
  $('#grid').innerHTML = D.map(
    (d, i) => `<div><h3>${d.name}</h3>${Object.keys(SCR).map((k) => `<button class="mini" data-d="${i}" data-k="${k}" aria-label="${d.name}، ${SCR[k]}"><img src="shots/${d.key || `d${i + 1}`}-${k}.jpg" alt="" loading="lazy"></button>`).join('')}</div>`,
  ).join('');
  $('#grid').addEventListener('click', (e) => {
    const b = e.target.closest('.mini');
    if (!b) return;
    choose(+b.dataset.d, b.dataset.k);
    if (b.dataset.k === 'order') plan();
    scrollTo({ top: 0, behavior: calm() ? 'auto' : 'smooth' });
  });
  const h = /^#d([1-5])$/.exec(location.hash);
  const start = () => choose(h && D[h[1] - 1] ? h[1] - 1 : 0);
  start();
  document.fonts?.ready.then(() => {
    pill($('#tabs'), true);
    $$('.cats,.nav', phone).forEach((c) => pill(c, true));
  });
}
