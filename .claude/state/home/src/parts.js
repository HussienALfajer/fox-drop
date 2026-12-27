/* The parts drawn in this round: the loader, the foods' movements, and the directions of the two cards. */
/* global STAGE, art, ic, FOX, MARK, PHOTO, food, STATUS, STATUS2, byId, clamp, document */
document.documentElement.style.setProperty('--mark', `url("${MARK}")`);
/* «في الطريق»: the mark, faint, fills from below, goes faint and fills again. */
const LOAD = '<span class="ld" aria-hidden="true"><i></i><i></i></span>';
const LOOK = { bar: 'light', go: 'hop' };

/* A value on a drawn line of moments, softly between them. */
const kf = (l, t) => {
  for (let i = 1; i < l.length; i++) {
    if (t > l[i][0]) continue;
    const [a, x] = l[i - 1];
    const [b, y] = l[i];
    const q = clamp((t - a) / (b - a));
    return x + (y - x) * q * q * (3 - 2 * q);
  }
  return l.at(-1)[1];
};
const JUMP = [[0, 0], [0.14, 0.18], [0.42, -1], [0.66, 0], [0.78, -0.2], [0.9, 0], [1, 0]];
const SWING = [[0, 0], [0.18, -1], [0.44, 0.8], [0.66, -0.4], [0.84, 0.15], [1, 0]];
const late = (t, by) => clamp((t - by) / (1 - by));
/* One movement for each food, from what it is: it is the part that would move in the hand. */
const FOODS = {
  shawarma: (e, t) => (e.all('p-pop', `0 ${kf(JUMP, t) * 12}px`), e.root(kf(SWING, t) * 7)),
  burger: (e, t) => (e.all('p-lift', `0 ${kf(JUMP, t) * 16}px`, kf(SWING, t) * 5), e.root(0, 1 + kf([[0, 0], [0.14, -0.06], [0.4, 0.03], [0.68, -0.07], [0.84, 0.02], [1, 0]], t))),
  kebab: (e, t) => e.each('p-skew', (i) => `0 ${kf(JUMP, late(t, i * 0.14)) * 13}px`),
  pizza: (e, t) => (e.root(kf(SWING, t) * 9, 1, kf(JUMP, t) * 7), e.all('p-drip', '0 0', 0, `1 ${1 + kf([[0, 0], [0.45, 0.7], [0.75, 0.15], [1, 0]], t)}`)),
  falafel: (e, t) => (e.all('p-pop', `0 ${kf(JUMP, t) * 15}px`, kf(SWING, t) * 6), e.root(kf(SWING, t) * 3)),
  knafeh: (e, t) => (e.all('p-pop', `0 ${kf([[0, 0], [0.3, -20], [0.62, 0], [0.76, -4], [0.9, 0], [1, 0]], t)}px`), e.all('p-drip', '0 0', 0, `1 ${1 + kf([[0, 0], [0.5, 0], [0.72, 0.6], [1, 0]], t)}`)),
  chicken: (e, t) => (e.all('p-pop', `0 ${kf(JUMP, t) * 13}px`), e.root(kf(SWING, t) * 6)),
  juice: (e, t) => (e.all('p-straw', '0 0', kf(SWING, t) * 17), e.root(kf(SWING, t) * -6), e.all('p-sway', '0 0', kf([[0, 0], [0.8, 180], [1, 180]], t)), e.each('p-bub circle', (i) => `0 ${-kf([[0, 0], [0.75, 24], [0.76, 0], [1, 0]], late(t, i * 0.1))}px`)),
};
const playFood = (svg, kind, t) => {
  const q = (c) => svg.querySelectorAll(`.${c}`);
  const set = (x, tr, r, s) => ((x.style.translate = tr), (x.style.rotate = r ? `${r}deg` : ''), (x.style.scale = s || ''));
  FOODS[kind]({
    all: (c, tr, r, s) => q(c).forEach((x) => set(x, tr, r, s)),
    each: (c, f) => q(c).forEach((x, i) => set(x, f(i))),
    root: (r, s = 1, y = 0) => ((svg.style.rotate = `${r}deg`), (svg.style.scale = `${2 - s} ${s}`), (svg.style.translate = `0 ${y * 0.45}px`)),
  }, t);
  q('p-spark').forEach((x, i) => (x.style.scale = kf([[0, 1], [0.25 + i * 0.1, 0], [0.6 + i * 0.1, 1.5], [1, 1]], t)));
  if (t === 1) for (const x of [svg, ...svg.querySelectorAll('[style]')]) x.style.translate = x.style.rotate = x.style.scale = '';
};

/* The order's fox: what he does in each stage goes on for as long as the stage does (the owner, 2026-12-27).
   He stays one drawing; what he holds or stands beside moves on its own. The movements are in the styles. */
const TRIP = ['waiting', 'cooking', 'ready', 'riding', 'at-door'];
const HEAD = ['smile', 'cooking', 'delivering', 'riding', 'happy'];
const tripFox = (st) => `<span class="doer a-${TRIP[st]}">${STAGE[TRIP[st]].map(([n, src]) => (n.startsWith('wheel') ? `<span class="${n}"><img src="${src}" alt=""></span>` : `<img class="${n}" src="${src}" alt="">`)).join('')}</span>`;
/* The running order: the state, when, how much, and it opens its page. */
const tripCard = ({ r, st, sub, sum, bar }) => `<span class="band"><i class="disc"></i><i class="gr"></i><span class="when"><small>${sub.k}</small><b class="sw"><i>${sub.v}</i></b></span><span class="fx">${tripFox(st)}</span></span><span class="tb"><small class="ell">طلبك من ${r.n}</small><b class="sw stt"><i class="ell">${STATUS[st]}</i></b>${bar}<span class="of"><span class="due">المبلغ نقداً <b>${sum}</b></span><span class="go">تتبع الطلب${ic('chevronLeft', 18)}</span></span></span>`;

/* A cover is the restaurant's own photo; without one, its food on a plate of its colour. */
const cover = (r) => `<span class="cv${PHOTO[r.a] ? ' ph0t' : ''}" style="background:var(--color-tint-${r.t})">${PHOTO[r.a] ? `<img src="${PHOTO[r.a]}" alt="">` : r.a ? `<i class="plate"></i><img src="${food(r.a)}" alt="">` : `<span class="no"><img src="${MARK}" alt=""></span>`}</span>`;
const restCard = ({ r, badge, logo, rating, money }) => `<span class="pic">${cover(r)}${badge ? '' : `<span class="tm0">${ic('clock', 18)}<span><bdi dir="ltr">${r.e}</bdi> د</span></span>`}</span>${logo}<span class="tx0"><span class="tt"><b class="ell">${r.n}</b>${rating}</span><span class="cs ell">${r.c}</span>${badge || `<span class="ln0">${ic('scooter', 18)}<span>توصيل ${r.f ? money(r.f) : '<b class="ok">مجاني</b>'}</span></span>`}</span>`;
const empty = (fox, title, sub, act2) => `<div class="none"><span class="sc0"><i></i><img src="${FOX[fox]}" alt=""></span><div><b>${title}</b>${sub ? `<p>${sub}</p>` : ''}</div>${act2}</div>`;
