/* Motion engine: Design Sea's rules (springs, shared elements, crossfades, staggers) on the Web Animations API. */
/* global window, CSSAnimation, CSSTransition, addEventListener, document, getComputedStyle, matchMedia, removeEventListener, requestAnimationFrame */
const reduceQuery = matchMedia('(prefers-reduced-motion: reduce)');
const M = { speed: 1, force: false };
const calm = () => reduceQuery.matches && !M.force;
const wait = (ms) => new Promise((r) => setTimeout(r, calm() ? Math.min(ms, 60) : ms / M.speed));

/* A damped spring from rest, sampled into a CSS linear() easing. */
function spring(k, c) {
  let x = 0;
  let v = 0;
  let t = 0;
  let calmFor = 0;
  const dt = 1 / 480;
  const pts = [0];
  while (t < 2 && calmFor < 0.03) {
    v += (k * (1 - x) - c * v) * dt;
    x += v * dt;
    t += dt;
    pts.push(x);
    calmFor = Math.abs(1 - x) < 0.002 && Math.abs(v) < 0.05 ? calmFor + dt : 0;
  }
  const n = 44;
  const s = Array.from({ length: n + 1 }, (_, i) => pts[Math.round((i / n) * (pts.length - 1))].toFixed(4));
  s[n] = '1';
  return { easing: `linear(${s.join(',')})`, duration: t * 1000 };
}
const SP = {
  follow: spring(900, 50),
  settle: spring(280, 22),
  soft: spring(260, 24),
  lead: spring(620, 36),
  trail: spring(190, 19),
  pop: spring(520, 16),
  sheet: spring(200, 27),
};
const OUT = 'cubic-bezier(.22,.75,.2,1)';

function anim(el, frames, o = {}) {
  if (!el) return Promise.resolve();
  const opt = { duration: 400, easing: OUT, fill: 'backwards', ...o };
  if (calm()) Object.assign(opt, { duration: 1, delay: 0 });
  const a = el.animate(frames, opt);
  a.playbackRate = M.speed;
  return a.finished.catch(() => {});
}
function setSpeed(s) {
  M.speed = s;
  document.documentElement.style.setProperty('--sp', String(1 / s));
  document.getAnimations().forEach((a) => (a.playbackRate = a instanceof CSSAnimation || a instanceof CSSTransition ? 1 : s));
}

/* Numbers roll digit by digit; the digits have a fixed width, so nothing jitters. */
const numHtml = (v, key = '') =>
  `<span class="num" ${key ? `data-num="${key}"` : ''} data-v="${v}" aria-label="${v}">${digits(v)}</span>`;
const digits = (v) =>
  String(v)
    .split('')
    .map((d) =>
      /\d/.test(d)
        ? `<i class="dg"><b style="transform:translateY(${-d * 10}%)">${'0123456789'
            .split('')
            .map((n) => `<u>${n}</u>`)
            .join('')}</b></i>`
        : `<i class="dt">${d}</i>`,
    )
    .join('');
function setNum(el, v) {
  if (!el || el.dataset.v === String(v)) return;
  const old = el.dataset.v;
  el.dataset.v = v;
  el.setAttribute('aria-label', v);
  const nw = String(v);
  const w0 = el.offsetWidth;
  el.innerHTML = digits(v);
  const cols = [...el.children];
  cols.forEach((c, i) => {
    if (!c.classList.contains('dg')) return;
    const from = old[old.length - (nw.length - i)];
    const f = /\d/.test(from) ? +from : 0;
    const to = +nw[i];
    if (f === to && from !== undefined) return;
    anim(c.firstChild, [{ transform: `translateY(${-f * 10}%)` }, { transform: `translateY(${-to * 10}%)` }], {
      ...SP.sheet,
      delay: (nw.length - 1 - i) * 35,
    });
    if (from === undefined) anim(c, [{ opacity: 0 }, { opacity: 1 }], { duration: 240 });
  });
  const w1 = el.offsetWidth;
  if (w0 !== w1) anim(el, [{ width: w0 + 'px' }, { width: w1 + 'px' }], { duration: 260 });
}
const money = (v, key) => `<bdi class="money" dir="ltr">${numHtml(v, key)}<s>₺</s></bdi>`;
const plain = (v) => `<bdi class="money" dir="ltr">${v}<s>₺</s></bdi>`;
const eta = (r) => `<span class="eta"><bdi dir="ltr">${r}</bdi> د</span>`;

/* Text never snaps: the old line leaves up while the new one arrives. */
function swapText(el, html) {
  if (!el || el.dataset.h === html) return;
  const first = el.dataset.h === undefined;
  el.dataset.h = html;
  if (first) {
    el.innerHTML = html;
    return;
  }
  const ghost = document.createElement('span');
  ghost.className = 'ghost';
  ghost.innerHTML = el.innerHTML;
  ghost.setAttribute('aria-hidden', 'true');
  el.style.position = 'relative';
  el.innerHTML = `<span class="fresh">${html}</span>`;
  el.appendChild(ghost);
  anim(ghost, [{ opacity: 1, transform: 'none' }, { opacity: 0, transform: 'translateY(-10px)' }], { duration: 180 }).then(() => ghost.remove());
  anim(el.firstChild, [{ opacity: 0, transform: 'translateY(12px)' }, { opacity: 1, transform: 'none' }], { duration: 320, delay: 110 });
}

/* Container transform. `card` lives in the lower screen, `top` is the screen it becomes. */
function textRect(el) {
  const r = document.createRange();
  r.selectNodeContents(el);
  return r.getBoundingClientRect();
}
function makeRect(phone) {
  const p = phone.getBoundingClientRect();
  const s = p.width / phone.offsetWidth;
  return (b) => ({ x: (b.left - p.left) / s, y: (b.top - p.top) / s, w: b.width / s, h: b.height / s });
}
async function morph(phone, card, top, open) {
  const rel = makeRect(phone);
  const ov = document.createElement('div');
  ov.className = 'ov';
  phone.insertBefore(ov, top);
  const sp = open ? SP.sheet : { easing: 'cubic-bezier(.3,.7,.15,1)', duration: 460, delay: 50 };
  const order = (a, b) => (open ? [a, b] : [b, a]);
  const jobs = [];
  /* The screen below fades as a whole, so the growing page never slices through its content. */
  const low = card.closest('.scr');
  phone.style.background = getComputedStyle(top).backgroundColor;
  jobs.push(anim(low, order({ opacity: 1 }, { opacity: 0 }), { duration: open ? 130 : 260, delay: open ? 0 : 70, easing: 'linear', fill: 'both' }));
  const cr = rel(card.getBoundingClientRect());
  const ccs = getComputedStyle(card);
  const pw = phone.offsetWidth;
  const ph = phone.offsetHeight;

  /* The page itself grows out of the card. */
  const page = document.createElement('div');
  page.className = 'ov-page';
  page.style.background = getComputedStyle(top).backgroundColor;
  ov.appendChild(page);
  const geo = (r, rad) => ({ left: r.x + 'px', top: r.y + 'px', width: r.w + 'px', height: r.h + 'px', borderRadius: rad });
  jobs.push(anim(page, order(geo(cr, ccs.borderRadius), geo({ x: 0, y: 0, w: pw, h: ph }, '0px')), { ...sp, fill: 'both' }));
  jobs.push(anim(page, order({ opacity: 0 }, { opacity: 1 }), { duration: open ? 80 : 170, delay: open ? 0 : 130, easing: 'linear', fill: 'both' }));

  /* What the card holds and the page does not: it fades with the card. */
  const rest = card.cloneNode(true);
  rest.classList.add('ov-card');
  Object.assign(rest.style, { left: cr.x + 'px', top: cr.y + 'px', width: cr.w + 'px', height: cr.h + 'px', margin: 0, background: 'none', boxShadow: 'none', visibility: 'visible' });

  const keep = [];
  const shared = [...top.querySelectorAll('[data-s]')];
  for (const el of shared) {
    const key = el.dataset.s;
    const mate = card.dataset.s === key ? card : card.querySelector(`[data-s="${key}"]`);
    if (!mate) continue;
    keep.push(el);
    const kind = el.dataset.k;
    if (kind === 'box') {
      const g = document.createElement('div');
      g.className = 'ov-box';
      const a = getComputedStyle(mate);
      const b = getComputedStyle(el);
      g.style.backgroundImage = b.backgroundImage;
      g.style.backgroundSize = b.backgroundSize;
      ov.appendChild(g);
      const fa = geo(rel(mate.getBoundingClientRect()), a.borderRadius);
      const fb = geo(rel(el.getBoundingClientRect()), b.borderRadius);
      jobs.push(anim(g, order(fa, fb), { ...sp, fill: 'both' }));
      /* The colour settles early, so the growing shape never passes through muddy tones for long. */
      jobs.push(anim(g, order({ backgroundColor: a.backgroundColor }, { backgroundColor: b.backgroundColor }), { duration: 60, delay: open ? 0 : 60, easing: 'linear', fill: 'both' }));
    } else {
      const txt = kind === 'txt';
      const ra = rel(txt ? textRect(mate) : mate.getBoundingClientRect());
      const rb = rel(txt ? textRect(el) : el.getBoundingClientRect());
      const big = rb.w * rb.h >= ra.w * ra.h ? el : mate;
      const rBig = big === el ? rb : ra;
      const cs = getComputedStyle(big);
      const g = big.cloneNode(true);
      g.classList.add('ov-el');
      Object.assign(g.style, { left: rBig.x + 'px', top: rBig.y + 'px', width: txt ? 'max-content' : rBig.w + 'px', height: txt ? 'auto' : rBig.h + 'px', font: cs.font, lineHeight: txt ? rBig.h + 'px' : cs.lineHeight, whiteSpace: 'nowrap', margin: 0, padding: 0, visibility: 'visible' });
      ov.appendChild(g);
      const fit = (r) => {
        const s = txt ? r.h / rBig.h : r.w / rBig.w;
        return `translate(${r.x + r.w / 2 - rBig.x - rBig.w / 2}px,${r.y + r.h / 2 - rBig.y - rBig.h / 2}px) scale(${s})`;
      };
      const fs = (e) => parseFloat(getComputedStyle(e).fontSize);
      const sc = txt ? fs(big === el ? mate : el) / fs(big) : 0;
      const small = big === el ? ra : rb;
      const tSmall = txt
        ? `translate(${small.x + small.w / 2 - rBig.x - rBig.w / 2}px,${small.y + small.h / 2 - rBig.y - rBig.h / 2}px) scale(${sc})`
        : fit(small);
      const A = { transform: big === el ? tSmall : 'none', color: getComputedStyle(mate).color };
      const B = { transform: big === el ? 'none' : tSmall, color: getComputedStyle(el).color };
      jobs.push(anim(g, order(A, B), { ...sp, fill: 'both' }));
    }
  }
  rest.querySelectorAll('[data-s]').forEach((e) => {
    if (keep.some((k) => k.dataset.s === e.dataset.s)) e.style.visibility = 'hidden';
  });
  ov.appendChild(rest);
  /* The card's own headline leaves first, so the travelling name never crosses it. */
  if (open) rest.querySelectorAll('strong').forEach((e) => jobs.push(anim(e, [{ opacity: 1 }, { opacity: 0 }], { duration: 45, easing: 'linear', fill: 'both' })));
  jobs.push(anim(rest, order({ opacity: 1 }, { opacity: 0 }), { duration: open ? 130 : 180, delay: open ? 0 : 290, easing: 'linear', fill: 'both' }));

  keep.forEach((e) => (e.style.visibility = 'hidden'));
  card.style.visibility = 'hidden';
  top.classList.add('clear');
  top.style.visibility = 'visible';

  /* The rest of the page: arrives in a stagger, leaves together. */
  const ins = [...top.querySelectorAll('[data-in]')].filter((e) => !keep.includes(e));
  if (open) {
    ins.forEach((e, i) =>
      jobs.push(anim(e, [{ opacity: 0, transform: 'translateY(18px)' }, { opacity: 1, transform: 'none' }], { duration: 380, delay: 150 + Math.min(i, 9) * 34 + (+e.dataset.late || 0) })),
    );
  } else ins.forEach((e) => jobs.push(anim(e, [{ opacity: 1 }, { opacity: 0 }], { duration: 50, easing: 'linear', fill: 'both' })));
  const longest = open ? Math.max(sp.duration, 640) : 530;
  await wait(longest);
  low.getAnimations().forEach((a) => a.cancel());
  phone.style.background = '';
  keep.forEach((e) => (e.style.visibility = ''));
  card.style.visibility = '';
  top.classList.remove('clear');
  if (!open) top.style.visibility = 'hidden';
  ov.remove();
}

/* The dish flies to the cart on an arc and shrinks. */
async function fly(phone, src, target) {
  if (!src || !target || calm()) return;
  const rel = makeRect(phone);
  const a = rel(src.getBoundingClientRect());
  const b = rel(target.getBoundingClientRect());
  const x = document.createElement('div');
  x.className = 'fly';
  Object.assign(x.style, { left: a.x + 'px', top: a.y + 'px', width: a.w + 'px', height: a.h + 'px' });
  const y = document.createElement('div');
  const ob = src.querySelector('svg,img') || src;
  y.appendChild(ob.cloneNode(true));
  x.appendChild(y);
  phone.appendChild(x);
  const dx = b.x + b.w / 2 - a.x - a.w / 2;
  const dy = b.y + b.h / 2 - a.y - a.h / 2;
  const end = Math.min(0.42, 34 / a.w);
  const d = 620;
  anim(x, [{ transform: 'none' }, { transform: `translateX(${dx}px)` }], { duration: d, easing: 'cubic-bezier(.45,.05,.6,.95)', fill: 'both' });
  anim(
    y,
    [
      { transform: 'none', easing: 'cubic-bezier(.2,.7,.4,1)' },
      { transform: 'translateY(-46px) scale(1.080) rotate(-10deg)', offset: 0.32, easing: 'cubic-bezier(.55,0,.85,.5)' },
      { transform: `translateY(${dy}px) scale(${end}) rotate(24deg)` },
    ],
    { duration: d, fill: 'both' },
  );
  await wait(d - 20);
  x.remove();
}
const pop = (el, s = 1.120) => anim(el, [{ transform: 'scale(1)' }, { transform: `scale(${s})`, offset: 0.25 }, { transform: 'scale(1)' }], { duration: 420, easing: 'cubic-bezier(.3,1.400,.5,1)' });
function burst(phone, el, colors) {
  if (calm() || !el) return;
  const r = makeRect(phone)(el.getBoundingClientRect());
  for (let i = 0; i < 16; i++) {
    const p = document.createElement('i');
    p.className = 'bit';
    p.style.cssText = `left:${r.x + r.w / 2}px;top:${r.y + r.h / 2}px;background:${colors[i % colors.length]};${i % 3 ? '' : 'border-radius:2px;width:6px;height:12px'}`;
    phone.appendChild(p);
    const a = (i / 16) * 6.283 + (i % 2) * 0.2;
    const d = r.w * 0.55 + (i % 4) * 22;
    anim(
      p,
      [
        { transform: 'translate(-50%,-50%) scale(.4)', opacity: 1 },
        { transform: `translate(${Math.cos(a) * d}px,${Math.sin(a) * d}px) rotate(${i * 47}deg) scale(1)`, opacity: 1, offset: 0.6 },
        { transform: `translate(${Math.cos(a) * d * 1.100}px,${Math.sin(a) * d + 46}px) rotate(${i * 80}deg) scale(.6)`, opacity: 0 },
      ],
      { duration: 980 + (i % 4) * 90, fill: 'both' },
    ).then(() => p.remove());
  }
}

/* Every press answers: shrink at once, come back on a spring. */
document.addEventListener('pointerdown', (e) => {
  const el = e.target.closest('[data-press],button');
  if (el && !el.disabled) pressDown(el);
});
function pressDown(el) {
  if (calm()) return;
  const s = el.offsetWidth > 220 ? 0.975 : el.offsetWidth > 90 ? 0.955 : 0.88;
  el.animate([{ scale: 1 }, { scale: s }], { duration: window.TOKENS?.duration.press.value || 110, easing: 'ease-out', fill: 'forwards' });
  const up = () => {
    el.animate([{ scale: s }, { scale: 1 }], { ...SP.settle }).finished.catch(() => {});
    el.getAnimations().forEach((a) => a.effect.getTiming().fill === 'forwards' && a.effect.getKeyframes().some((k) => k.scale) && a.cancel());
    ['pointerup', 'pointercancel'].forEach((t) => removeEventListener(t, up));
  };
  ['pointerup', 'pointercancel'].forEach((t) => addEventListener(t, up));
}

/* A marker rides along the route while the line fills behind it. */
function ride(root, ms, from = 0, to = 1, instant = false) {
  root.querySelectorAll('.map').forEach((map) => {
    const path = map.querySelector('.route');
    const rider = map.querySelector('.rider');
    const len = path.getTotalLength();
    const put = (p) => {
      const q = path.getPointAtLength(len * p);
      rider.setAttribute('transform', `translate(${q.x} ${q.y})`);
      path.style.strokeDasharray = `${p} 1.100`;
    };
    const id = (map.rideId = (map.rideId || 0) + 1);
    if (instant || calm()) return put(instant ? from : to);
    let p = 0;
    let last = performance.now();
    const step = (now) => {
      if (map.rideId !== id || !map.isConnected) return;
      p = Math.min(1, p + ((now - last) * M.speed) / ms);
      last = now;
      const e = p < 0.5 ? 2 * p * p : 1 - (-2 * p + 2) ** 2 / 2;
      put(from + (to - from) * e);
      if (p < 1) requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  });
}

/* What the later scripts use. */
Object.assign(window, { setSpeed, setNum, money, plain, eta, swapText, morph, fly, pop, burst, ride });
