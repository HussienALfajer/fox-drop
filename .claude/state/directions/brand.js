/* The logo page's measured bars. The phones and the row of screens are in duel.js. */
/* global IntersectionObserver, document */
{
  /* Measured by tools/colours.mjs: ivory, blue, orange; then the figures shown, rounded so that they add up to 100. */
  const SHARE = [
    ['الهادئ', [80.4, 9.1, 10.5], [80, 9, 11]],
    ['أجرأ قليلاً', [50.5, 25.8, 23.7], [50, 26, 24]],
  ];
  const TONES = ['i', 'b', 'o'];
  document.querySelector('#bars').innerHTML = SHARE.map(
    ([name, v, t]) => `<div class="barw"><h3 class="in">${name}</h3><div class="meas" role="img" aria-label="عاجي ${t[0]}%، أزرق ${t[1]}%، برتقالي ${t[2]}%">${v.map((x, i) => `<span class="${TONES[i]}" data-w="${x}"><b><bdi dir="ltr">${t[i]}%</bdi></b></span>`).join('')}</div></div>`,
  ).join('');
  const seen = new IntersectionObserver((es) => es.forEach((e) => e.isIntersecting && e.target.querySelectorAll('span').forEach((s) => (s.style.width = `${s.dataset.w}%`))), { threshold: 0.3 });
  document.querySelectorAll('.meas').forEach((m) => seen.observe(m));
}
