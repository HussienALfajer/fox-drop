/* Two live phones driven by one set of controls: used by the logo page and the Figma page. */
/* global addEventListener, document, innerHeight, innerWidth, location, matchMedia */
{
  const $ = (q) => document.querySelector(q);
  const $$ = (q) => [...document.querySelectorAll(q)];
  const LOGO = `${location.protocol === 'file:' ? '../../../docs/brand/' : 'brand/'}logo/`;
  $('#lockup').src = `${LOGO}lockups/lockup-horizontal-arabic.svg`;
  $('#mark').src = `${LOGO}mark/mark-ivory.svg`;

  /* The phones keep their real size and are scaled to the room there is. */
  const fit = () => {
    const room = innerWidth > 1160 ? (innerWidth / 2 - 330) / 412 : innerWidth > 760 ? (innerWidth / 2 - 60) / 412 : (innerWidth - 44) / 412;
    const tall = (innerHeight - (innerWidth > 1160 ? 150 : 215)) / 866;
    document.documentElement.style.setProperty('--z', Math.max(0.56, Math.min(1, room, tall)).toFixed(3));
  };
  addEventListener('resize', fit);
  fit();

  const frames = $$('iframe');
  const tell = (act, v) => frames.forEach((f) => f.contentWindow.postMessage({ act, v }, '*'));
  const state = {};
  const mark = (box, v) => $$(`${box} button`).forEach((b) => { b.classList.toggle('on', b.dataset.v === v); b.setAttribute('aria-pressed', b.dataset.v === v); });
  addEventListener('message', (e) => {
    if (!frames.some((f) => f.contentWindow === e.source)) return;
    state[e.data.id] = e.data;
    const all = Object.values(state);
    $('#play').textContent = all.some((s) => s.playing) ? 'أوقف العرض' : 'شغّل الاثنين';
    if (all.length && all.every((s) => s.scr === all[0].scr)) mark('#scr', all[0].scr);
  });
  $('#play').addEventListener('click', () => {
    const on = Object.values(state).some((s) => s.playing);
    /* A phone that is already in the wanted state is left alone, so the two never drift apart. */
    if (!on && matchMedia('(prefers-reduced-motion: reduce)').matches) tell('move');
    frames.forEach((f, i) => !!state[i]?.playing === on && f.contentWindow.postMessage({ act: 'play' }, '*'));
  });
  $('#scr').addEventListener('click', (e) => e.target.dataset.v && tell('screen', e.target.dataset.v));
  $('#speed').addEventListener('click', (e) => {
    if (!e.target.dataset.v) return;
    tell('speed', e.target.dataset.v);
    mark('#speed', e.target.dataset.v);
  });

  /* A row of the six main screens of each phone. */
  const STOPS = [['home', 'الرئيسية'], ['rest', 'المطعم'], ['cart', 'السلة'], ['order', 'التحضير'], ['o4', 'في الطريق'], ['o6', 'التسليم']];
  const trip = $('#trip');
  trip.innerHTML = JSON.parse(trip.dataset.rows)
    .map(([k, t, cls]) => `<div class="reel ${cls}"><div class="in"><h2>${t}</h2><ul>${STOPS.map(([s, n]) => `<li><figure><img src="shots/${k}-${s}.jpg" alt="${n}" loading="lazy"><figcaption>${n}</figcaption></figure></li>`).join('')}</ul></div></div>`)
    .join('');
}
