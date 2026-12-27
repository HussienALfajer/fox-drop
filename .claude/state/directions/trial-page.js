/* The trial's page: two switches change every screen at once, and each screen has its own choice of state. */
/* global document, ResizeObserver */
const all = { mode: 'day', set: 'fix' };
const views = [...document.querySelectorAll('.t-view')];
const load = (v) => {
  const hash = `#${v.dataset.app},${all.mode},${all.set},${v.dataset.view}`;
  const f = v.firstElementChild;
  if (f.dataset.on) f.contentWindow.location.replace(`${f.dataset.on}${hash}`);
  else {
    f.dataset.on = new URL('trial-screen.html', document.baseURI).href;
    f.src = `trial-screen.html${hash}`;
  }
};
const fit = new ResizeObserver((list) => list.forEach(({ target: v }) => {
  const { w, h } = v.dataset;
  const z = v.clientWidth / w;
  v.style.height = `${h * z}px`;
  Object.assign(v.firstElementChild.style, { width: `${w}px`, height: `${h}px`, transform: `scale(${z})` });
}));
views.forEach((v) => { fit.observe(v); load(v); });
document.addEventListener('click', (e) => {
  const b = e.target.closest('button');
  if (!b) return;
  const { k, v, go } = b.dataset;
  if (k) {
    b.parentElement.querySelectorAll('button').forEach((x) => x.setAttribute('aria-pressed', x === b));
    all[k] = v;
    document.body.dataset[k] = v;
    views.forEach(load);
    return;
  }
  /* A finding's «أرني» opens the state it speaks of, like the choice above it */
  const part = b.closest('section');
  part.querySelectorAll('.t-seg [data-go]').forEach((x) => x.setAttribute('aria-pressed', x.dataset.go === go));
  part.querySelectorAll('.t-view').forEach((x) => { x.dataset.view = go; load(x); });
  if (b.matches('.t-see')) part.querySelector('.t-view').scrollIntoView({ block: 'nearest' });
});
document.querySelectorAll('.t-seg [data-go]:not([aria-pressed])').forEach((b) => b.setAttribute('aria-pressed', 'false'));
