/* Object-led illustrations: flat, one light from the top left, parts that move on their own.
   No ids inside, so a drawing can appear many times on the page. */
const svg = (inner, cls = '') =>
  `<svg class="ob ${cls}" viewBox="0 0 120 120" aria-hidden="true" focusable="false">${inner}</svg>`;
const shade = (w = 34, y = 110) => `<ellipse class="p-sh" cx="60" cy="${y}" rx="${w}" ry="4.5" fill="#1a1410" opacity=".13"/>`;
const spark = (x, y, s = 1, d = 0) =>
  `<path class="p-spark" style="animation-delay:${d}s" transform="translate(${x} ${y}) scale(${s})" d="M0-6Q.8-.8 6 0Q.8.8 0 6Q-.8.8-6 0Q-.8-.8 0-6Z" fill="#fff"/>`;
const steam = (x, y) =>
  `<g fill="none" stroke="#fff" stroke-width="3.4" stroke-linecap="round"><path class="p-steam" d="M${x} ${y}q-5-6 0-12t0-12"/><path class="p-steam s2" d="M${x + 13} ${y - 2}q-5-6 0-12t0-12"/></g>`;

const ART = {
  shawarma: () =>
    svg(
      `${shade(28)}<g transform="rotate(14 60 66)">
      <g class="p-pop"><path d="M40 32c0-9 9-15 20-15s21 6 21 15l-3 12H43Z" fill="#7a3f22"/>
      <path d="M41 31c3-8 9-6 11-10 4 3 7-3 11 0 4-2 7 2 10 3 3 2 6 5 6 9l-6 6H44Z" fill="#a85a30"/>
      <path d="M44 27c4-5 7-2 10-5l3 7-9 6Z" fill="#c97a45"/><path d="M62 24c5-2 9 1 12 5l-5 6-8-3Z" fill="#c97a45"/>
      <circle cx="54" cy="29" r="5.5" fill="#ef4e36"/><circle cx="54" cy="29" r="3.2" fill="#ff7a5e"/>
      <path d="M66 34c2-8 10-10 14-7 0 6-4 10-9 11Z" fill="#6fb84a"/><path d="M39 35c0-6 4-9 8-8 1 5-1 9-4 11Z" fill="#83cb59"/>
      <path d="M48 34q6-5 12 0t12-1" fill="none" stroke="#fff6df" stroke-width="3.4" stroke-linecap="round"/></g>
      <path d="M38 36q22 9 44 0l-5 62q-17 8-34 0Z" fill="#f6cd8b"/><path d="M69 39q8-1 13-3l-5 62q-5 2-11 3Z" fill="#e3a75a"/>
      <path d="M45 48l12 6M46 58l9 4" stroke="#c98a42" stroke-width="3" stroke-linecap="round"/>
      <path d="M38 62l6 5 6-5 7 5 7-5 7 5 7-6-3 38q-16 8-34 0Z" fill="#fffaf0"/>
      <path d="M71 66l7-6-3 38q-5 2-11 3l3-38Z" fill="#eadfca"/>
      <path d="M41.500 78q18 6 36 0l-.8 8q-17 6-34.400 0Z" fill="#ff6e31"/><path d="M69 80q5-1 8.500-2l-.8 8q-4 1.600-8.700 2.300Z" fill="#dc5520"/>
      </g>${spark(22, 34, 1)}${spark(98, 28, 0.7, 0.8)}`,
      'ob-shawarma',
    ),
  burger: () =>
    svg(
      `${shade(38)}<path d="M22 86h76v6a13 13 0 0 1-13 13H35a13 13 0 0 1-13-13Z" fill="#f0ad52"/><path d="M78 86h20v6a13 13 0 0 1-13 13H70q8-6 8-19Z" fill="#d98d34"/>
      <path d="M18 78a7 7 0 0 1 7-7h70a7 7 0 0 1 0 15H25a7 7 0 0 1-7-8Z" fill="#7a3d22"/><path d="M80 71h15a7 7 0 0 1 0 15H74q6-6 6-15Z" fill="#5f2c17"/>
      <path d="M22 70h76l-14 5-8 9-9-9H22Z" fill="#ffcf3f"/><path d="M84 70h14l-14 5Z" fill="#eeb21f"/>
      <g class="p-lift"><rect x="24" y="61" width="72" height="8" rx="4" fill="#ef4e36"/><path d="M76 61h16a4 4 0 0 1 0 8H72Z" fill="#cf3820"/>
      <path d="M17 58q5-6 11 0t11 0 11 0 11 0 11 0 11 0 11 0 9-1q2 7-6 8H24q-9 0-7-7Z" fill="#7ac74f"/><path d="M83 58q6 6 11 0t9-1q2 7-6 8H79Z" fill="#5fa93a"/>
      <path d="M21 55c0-22 17-35 39-35s39 13 39 35a3 3 0 0 1-3 3H24a3 3 0 0 1-3-3Z" fill="#f6b75c"/><path d="M72 22c16 4 27 16 27 33a3 3 0 0 1-3 3H76c7-10 6-24-4-36Z" fill="#e0953b"/>
      <path d="M31 41c4-8 11-12 19-13" fill="none" stroke="#ffd999" stroke-width="5" stroke-linecap="round"/>
      <g fill="#fff3d6"><ellipse cx="58" cy="32" rx="3.200" ry="2" transform="rotate(-20 58 32)"/><ellipse cx="72" cy="36" rx="3.200" ry="2" transform="rotate(24 72 36)"/><ellipse cx="50" cy="43" rx="3.200" ry="2" transform="rotate(12 50 43)"/><ellipse cx="66" cy="46" rx="3.200" ry="2"/><ellipse cx="83" cy="47" rx="3.200" ry="2" transform="rotate(38 83 47)"/></g></g>${spark(16, 30, 0.9)}${spark(106, 26, 0.7, 0.9)}`,
      'ob-burger',
    ),
  pizza: () =>
    svg(
      `${shade(30)}<g class="p-sway"><path d="M22 34q38-20 76 0L64 104q-4 6-8 0Z" fill="#ffc83d"/><path d="M80 28q10 2 18 6L64 104q-2 3-4 3 14-38 20-79Z" fill="#f2ac22"/>
      <path class="p-drip" d="M38 66q-2 14 2 17t6-3l-1-2ZM74 78q1 14-3 15t-4-5Z" fill="#ffc83d"/>
      <path d="M17 35c-2-7 2-12 8-14q35-15 70 0c6 2 10 7 8 14-2 6-8 7-13 5q-30-11-60 0c-5 2-11 1-13-5Z" fill="#dd8a35"/><path d="M20 31c0-4 3-6 7-8q33-13 66 0c3 1 6 3 7 6q-9-5-14-6-26-7-52 0-9 3-14 8Z" fill="#f3ad58"/>
      <g><circle cx="46" cy="50" r="8.500" fill="#d9402b"/><circle cx="44.500" cy="48.500" r="5.500" fill="#ee5f47"/><circle cx="73" cy="52" r="8.500" fill="#d9402b"/><circle cx="71.500" cy="50.500" r="5.500" fill="#ee5f47"/><circle cx="60" cy="76" r="8" fill="#d9402b"/><circle cx="58.500" cy="74.500" r="5" fill="#ee5f47"/></g>
      <path d="M57 44q6-7 11-3-2 7-11 3ZM52 64q-7 1-8-5 6-3 8 5ZM70 66q3-6 9-3-2 6-9 3Z" fill="#4f9e3c"/></g>${spark(18, 62, 0.9)}${spark(102, 66, 0.7, 0.7)}`,
      'ob-pizza',
    ),
  kebab: () =>
    svg(
      `${shade(42)}<path d="M14 88q0-6 6-6h80q6 0 6 6v6q0 10-10 10H24q-10 0-10-10Z" fill="#c98a52"/><path d="M86 82h14q6 0 6 6v6q0 10-10 10H80q8-8 6-22Z" fill="#ab6d38"/><path d="M24 90h44" stroke="#e0a870" stroke-width="3" stroke-linecap="round"/>
      <path d="M18 82q8-12 22-9 14-8 28-2 16-7 34 11Z" fill="#f8dcae"/><path d="M68 71q16-7 34 11H74q2-6-6-11Z" fill="#eabf82"/>
      ${[0, 1, 2]
        .map(
          (i) => `<g class="p-skew s${i}" transform="translate(${i * 19 - 14} ${i % 2 ? -4 : 0})"><path d="M36 84L62 20" stroke="#8d9099" stroke-width="3" stroke-linecap="round"/>
        <g transform="rotate(22.100 49 52)"><rect x="41" y="26" width="16" height="13" rx="6" fill="${i === 1 ? '#a9512b' : '#8c3f20'}"/><rect x="40" y="40" width="18" height="11" rx="5.500" fill="${i === 1 ? '#8c3f20' : '#ef4e36'}"/><rect x="41" y="52" width="16" height="13" rx="6" fill="${i === 1 ? '#ef4e36' : '#a9512b'}"/><rect x="41" y="66" width="16" height="12" rx="6" fill="#8c3f20"/>
        <path d="M44 30h6M44 56h6M44 70h6" stroke="#fff" stroke-opacity=".32" stroke-width="2.600" stroke-linecap="round"/></g></g>`,
        )
        .join('')}<path d="M88 78q9-14 18-8-2 12-18 8Z" fill="#6fb84a"/><path d="M14 78q2-13 13-10 1 10-13 10Z" fill="#83cb59"/>${steam(24, 44)}`,
      'ob-kebab',
    ),
  falafel: () =>
    svg(
      `${shade(34)}${steam(54, 28)}<g class="p-pop"><circle cx="38" cy="54" r="13" fill="#a8662f"/><circle cx="35" cy="50" r="7" fill="#c5813f"/><circle cx="82" cy="53" r="13" fill="#935425"/><circle cx="79" cy="49" r="7" fill="#b9743a"/><circle cx="60" cy="46" r="14.500" fill="#b06c32"/><circle cx="56" cy="41" r="8" fill="#d1904d"/>
      <g fill="#7a4319"><circle cx="64" cy="50" r="1.700"/><circle cx="67" cy="42" r="1.500"/><circle cx="41" cy="58" r="1.500"/><circle cx="85" cy="56" r="1.600"/><circle cx="58" cy="54" r="1.500"/></g>
      <path d="M46 60q-9-10-3-17 9 4 8 16ZM70 60q0-13 9-15 4 9-4 16Z" fill="#6fb84a"/></g>
      <path d="M16 60h88c0 24-16 44-44 44S16 84 16 60Z" fill="#fff"/><path d="M80 60h24c0 24-16 44-44 44q22-16 20-44Z" fill="#e2e6ee"/><path d="M16 60h88q0 5-1 9H17q-1-4-1-9Z" fill="#2f74e0"/><path d="M80 60h24q0 5-1 9H80Z" fill="#1f59b8"/>
      <path d="M28 78q4 12 14 18" fill="none" stroke="#dfe7f5" stroke-width="4" stroke-linecap="round"/>`,
      'ob-falafel',
    ),
  knafeh: () =>
    svg(
      `${shade(44)}<ellipse cx="60" cy="93" rx="48" ry="13" fill="#e4e8f0"/><ellipse cx="60" cy="90" rx="48" ry="13" fill="#fff"/><ellipse cx="60" cy="90" rx="36" ry="8.500" fill="#eef1f6"/>
      <path d="M26 60l34 15v17L26 77Z" fill="#fff3d3"/><path d="M60 75l34-15v17L60 92Z" fill="#f3d999"/><path d="M26 60l34 15v6L26 66ZM60 75l34-15v6L60 81Z" fill="#e9862a"/><path class="p-drip" d="M44 71q-1 14 3 15t4-12ZM72 73q0 11 3 11t3-13Z" fill="#fff7e2"/>
      <path d="M26 60l34-15 34 15-34 15Z" fill="#ff9d3a"/><path d="M60 45l34 15-34 15Z" fill="#f58a22"/><g stroke="#ffc47d" stroke-width="2" stroke-linecap="round"><path d="M38 58l8-3M46 63l9-4M58 53l7 3M70 60l8-3M56 68l8-3"/></g>
      <g class="p-pop"><path d="M60 46q-10 6-7 13 7 3 14-1 3-8-7-12Z" fill="#7cb342"/><path d="M61 48q6 3 5 9-5 3-9 2 6-4 4-11Z" fill="#5d9130"/><circle cx="45" cy="59" r="2.500" fill="#7cb342"/><circle cx="76" cy="62" r="2.500" fill="#7cb342"/><circle cx="62" cy="68" r="2.200" fill="#8fc456"/></g>${spark(24, 38, 1)}${spark(97, 40, 0.8, 0.8)}`,
      'ob-knafeh',
    ),
  juice: () =>
    svg(
      `${shade(24)}<g class="p-straw"><path d="M64 50L75 12l13-4" fill="none" stroke="#ff5b45" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/><path d="M70 30l1.500-5" stroke="#fff" stroke-width="6"/></g>
      <path d="M34 34h52l-7 66q-1 7-8 7H49q-7 0-8-7Z" fill="#e9f3fb"/><path d="M36 48q12-6 24 0t24 0l-5 51q-1 5-7 5H48q-6 0-7-5Z" fill="#ffab2e"/><path d="M72 50q6 1 12-2l-5 51q-1 5-7 5h-9q8-24 9-54Z" fill="#f28e14"/>
      <g fill="#fff" opacity=".55"><rect x="45" y="54" width="13" height="13" rx="3.500" transform="rotate(-14 51 60)"/><rect x="60" y="64" width="12" height="12" rx="3.500" transform="rotate(18 66 70)"/></g>
      <g class="p-bub" fill="#ffe0a3"><circle cx="52" cy="88" r="2.500"/><circle cx="64" cy="92" r="2"/><circle cx="58" cy="80" r="1.800"/></g><path d="M42 42l5 52" stroke="#fff" stroke-width="4" stroke-linecap="round" opacity=".8"/>
      <g class="p-sway"><circle cx="88" cy="38" r="15" fill="#f79a1c"/><circle cx="88" cy="38" r="12" fill="#ffd68a"/><g fill="#ffab2e"><path d="M88 36l-4-9q4-2 8 0ZM90 37l5-8q4 3 5 7ZM90 40l10 0q-1 5-5 7ZM88 40l4 9q-4 2-8 0ZM86 39l-5 8q-4-3-5-7ZM86 37l-10-1q1-4 5-7Z"/></g></g>${spark(24, 40, 0.9)}`,
      'ob-juice',
    ),
  chicken: () =>
    svg(
      `${shade(30)}<g class="p-pop"><g transform="rotate(-20 40 40)"><rect x="35" y="8" width="8" height="18" rx="4" fill="#fff3dc"/><circle cx="35.500" cy="9" r="4.500" fill="#fff3dc"/><circle cx="42.500" cy="9" r="4.500" fill="#fff3dc"/><path d="M39 20c12 0 16 14 16 26H24c0-12 4-26 15-26Z" fill="#d9812f"/><path d="M33 27q-5 6-5 14" fill="none" stroke="#f3a955" stroke-width="4" stroke-linecap="round"/></g>
      <g transform="rotate(18 82 40)"><rect x="77" y="8" width="8" height="18" rx="4" fill="#fff3dc"/><circle cx="77.500" cy="9" r="4.500" fill="#fff3dc"/><circle cx="84.500" cy="9" r="4.500" fill="#fff3dc"/><path d="M81 20c12 0 16 14 16 26H66c0-12 4-26 15-26Z" fill="#c26d22"/><path d="M75 27q-5 6-5 14" fill="none" stroke="#e09343" stroke-width="4" stroke-linecap="round"/></g>
      <path d="M60 24c14 0 19 12 19 26H41c0-14 5-26 19-26Z" fill="#e08a36"/><path d="M52 31q-6 5-6 13" fill="none" stroke="#f8b967" stroke-width="4.500" stroke-linecap="round"/></g>
      <path d="M26 46h68l-8 54q-1 7-8 7H42q-7 0-8-7Z" fill="#fff"/><path d="M39 46h13l2 61H42q-2 0-4-1ZM67 46h13l-4 61H65Z" fill="#ee4a35"/><path d="M80 46h14l-8 54q-1 7-8 7h-6q7-26 8-61Z" fill="#000" opacity=".09"/><path d="M23 44a5 5 0 0 1 5-5h64a5 5 0 0 1 0 11H28a5 5 0 0 1-5-6Z" fill="#fff"/><path d="M80 39h12a5 5 0 0 1 0 11H78Z" fill="#e3dfd8"/>
      <circle cx="60" cy="78" r="13" fill="#fff"/><path d="M60 70q9 1 8 8-1 7-8 9-7-2-8-9-1-7 8-8Z" fill="#ffb52e"/>`,
      'ob-chicken',
    ),
  fries: () =>
    svg(
      `${shade(26)}<g class="p-pop" fill="#ffc93c"><rect x="36" y="26" width="9" height="46" rx="2.500" transform="rotate(-9 40 50)"/><rect x="47" y="16" width="9" height="52" rx="2.500" transform="rotate(-3 51 42)" fill="#ffd768"/><rect x="58" y="22" width="9" height="48" rx="2.500" transform="rotate(4 62 46)"/><rect x="69" y="18" width="9" height="50" rx="2.500" transform="rotate(8 73 43)" fill="#f4b41f"/><rect x="78" y="32" width="8" height="38" rx="2.500" transform="rotate(14 82 51)"/><rect x="29" y="36" width="8" height="34" rx="2.500" transform="rotate(-15 33 53)" fill="#f4b41f"/></g>
      <path d="M28 52q32 18 64 0l-8 50q-1 5-6 5H42q-5 0-6-5Z" fill="#ee4a35"/><path d="M76 59q9-2 16-7l-8 50q-1 5-6 5h-9q7-20 7-48Z" fill="#c93320"/><circle cx="58" cy="84" r="10" fill="#ffd768"/>`,
      'ob-fries',
    ),
  salad: () =>
    svg(
      `${shade(34)}<g class="p-pop"><path d="M22 58q-8-20 12-24 6-14 20-6 16-10 24 6 22 0 20 24Z" fill="#7ac74f"/><path d="M78 34q22 0 20 24H74q10-10 4-24Z" fill="#5fa93a"/><path d="M34 34q6 8 4 22M58 28q-2 12 2 28M82 38q-8 8-8 18" stroke="#a6e07f" stroke-width="3" fill="none" stroke-linecap="round"/><circle cx="46" cy="46" r="9" fill="#ef4e36"/><circle cx="46" cy="46" r="5.500" fill="#ff8a73"/><circle cx="76" cy="50" r="8" fill="#ef4e36"/><circle cx="76" cy="50" r="4.800" fill="#ff8a73"/><circle cx="62" cy="40" r="7" fill="#e8f5d3"/><circle cx="62" cy="40" r="4" fill="#c7e6a0"/></g>
      <path d="M16 58h88c0 26-16 46-44 46S16 84 16 58Z" fill="#ffcf8f"/><path d="M80 58h24c0 26-16 46-44 46q22-16 20-46Z" fill="#eeb066"/><path d="M27 72q4 14 14 21" fill="none" stroke="#ffe2ba" stroke-width="4" stroke-linecap="round"/>`,
      'ob-salad',
    ),
  bag: () =>
    svg(
      `${shade(32)}<g class="p-pop"><path d="M40 40c-6-14 4-22 10-14 4-12 18-8 15 2 8-6 17 2 11 12Z" fill="#7ac74f"/><g transform="rotate(12 74 30)"><rect x="66" y="12" width="17" height="40" rx="8" fill="#f3b765"/><path d="M71 20l7 4M71 28l7 4" stroke="#cf8b38" stroke-width="2.500" stroke-linecap="round"/></g></g>
      <path d="M28 42l4-6 5 6 5-6 5 6 5-6 5 6 5-6 5 6 5-6 5 6 5-6 5 6 5-6 4 6-3 58q0 7-7 7H38q-7 0-7-7Z" fill="#ffd9a0"/><path d="M78 42l4-6 5 6 5-6 4 6-3 58q0 7-7 7H72q7-28 6-65Z" fill="#edb972"/>
      <g class="p-tag"><rect x="42" y="58" width="30" height="30" rx="9" fill="#ff6e31"/><path d="M57 66c5 0 8 3.500 8 7.500 0 5-8 10-8 10s-8-5-8-10c0-4 3-7.500 8-7.500Z" fill="#fffaed"/><circle cx="57" cy="73.500" r="2.800" fill="#ff6e31"/></g>${spark(18, 40, 1)}${spark(104, 30, 0.8, 0.8)}`,
      'ob-bag',
    ),
  pot: () =>
    svg(
      `${shade(38)}${steam(46, 24)}<g class="p-lid"><rect x="54" y="32" width="12" height="8" rx="4" fill="#14221e"/><path d="M26 50q4-12 34-12t34 12Z" fill="#ff8a5c"/><path d="M74 40q17 3 20 10H76Z" fill="#e2602c"/></g>
      <rect x="10" y="60" width="16" height="9" rx="4.500" fill="#14221e"/><rect x="94" y="60" width="16" height="9" rx="4.500" fill="#14221e"/><path d="M22 52h76v36q0 16-16 16H38q-16 0-16-16Z" fill="#ff6e31"/><path d="M80 52h18v36q0 16-16 16H66q14-14 14-52Z" fill="#d95318"/><rect x="19" y="49" width="82" height="7" rx="3.500" fill="#ffa57e"/><path d="M32 66v18" stroke="#ffb08d" stroke-width="5" stroke-linecap="round"/>`,
      'ob-pot',
    ),
  scooter: () =>
    svg(
      `<ellipse cx="60" cy="104" rx="48" ry="4" fill="#1a1410" opacity=".13"/><g class="p-ride"><rect x="72" y="30" width="36" height="32" rx="7" fill="#ff6e31"/><path d="M96 30h5q7 0 7 7v18q0 7-7 7h-7q4-14 2-32Z" fill="#d95318"/><rect x="72" y="42" width="36" height="6" fill="#fffaed"/>
      <path d="M62 64q0-6 6-6h30q9 0 10 10l1 14H58Z" fill="#2f74e0"/><path d="M94 58q12 0 14 10l1 14H92q4-12 2-24Z" fill="#1f59b8"/><rect x="60" y="55" width="36" height="8" rx="4" fill="#14221e"/>
      <path d="M34 40q-2 26-12 42l10 4h30l4-10H46q0-20-4-36Z" fill="#4a8cf0"/><path d="M42 40q4 16 4 36h20l-4 10H44q-4-22-10-46Z" fill="#2f74e0"/>
      <path d="M30 26l10-2 6 18" fill="none" stroke="#14221e" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/><circle cx="31" cy="46" r="6" fill="#ffd768"/><path d="M25 46l-14-5v11Z" fill="#ffe9a8" opacity=".75"/></g>
      <g class="p-wheel" style="transform-origin:26px 92px"><circle cx="26" cy="92" r="13" fill="#14221e"/><circle cx="26" cy="92" r="6" fill="#dfe5ee"/><path d="M26 86v12M20 92h12" stroke="#8d97a8" stroke-width="2"/></g><g class="p-wheel" style="transform-origin:92px 92px"><circle cx="92" cy="92" r="13" fill="#14221e"/><circle cx="92" cy="92" r="6" fill="#dfe5ee"/><path d="M92 86v12M86 92h12" stroke="#8d97a8" stroke-width="2"/></g>`,
      'ob-scooter',
    ),
  door: () =>
    svg(
      `${shade(40)}<path d="M28 106V46a32 32 0 0 1 64 0v60Z" fill="#fff6e6"/><path d="M34 106V47a26 26 0 0 1 52 0v59Z" fill="#7c4a2c"/><g class="p-door"><path d="M34 106V47a26 26 0 0 1 52 0v59Z" fill="#ff8a5c"/><path d="M70 23q16 6 16 24v59H72q4-40-2-83Z" fill="#e2602c"/><path d="M46 50a14 14 0 0 1 28 0v6H46Z" fill="#cfe6ff"/><path d="M60 36v20" stroke="#ff8a5c" stroke-width="3"/><rect x="45" y="66" width="30" height="28" rx="6" fill="#f2743f"/><circle cx="42" cy="72" r="3.500" fill="#ffd768"/></g>
      <path d="M20 106h80" stroke="#14221e" stroke-opacity=".18" stroke-width="4" stroke-linecap="round"/><g class="p-sway"><path d="M98 92q-10-14-2-24 10 8 6 24Z" fill="#6fb84a"/><path d="M104 92q-2-14 8-18 4 12-4 18Z" fill="#83cb59"/></g><path d="M93 90h20l-3 16H96Z" fill="#2f74e0"/>`,
      'ob-door',
    ),
  receipt: () =>
    svg(
      `${shade(28)}<g class="p-pop"><path d="M32 14h56v88l-7-6-7 6-7-6-7 6-7-6-7 6-7-6-7 6Z" fill="#fff"/><path d="M76 14h12v88l-7-6-5 4Z" fill="#e4e8f0"/><rect x="42" y="26" width="26" height="6" rx="3" fill="#14221e"/><g fill="#cfd6e2"><rect x="42" y="42" width="34" height="5" rx="2.500"/><rect x="42" y="53" width="24" height="5" rx="2.500"/><rect x="42" y="64" width="30" height="5" rx="2.500"/></g></g><g class="p-clock"><circle cx="86" cy="80" r="19" fill="#ff6e31"/><circle cx="86" cy="80" r="14" fill="#fffaed"/><path class="p-hand" style="transform-origin:86px 80px" d="M86 80V71" stroke="#14221e" stroke-width="3.500" stroke-linecap="round"/><path d="M86 80l6 4" stroke="#14221e" stroke-width="3.500" stroke-linecap="round"/></g>`,
      'ob-receipt',
    ),
  seal: () =>
    svg(
      `<path class="seal-b" d="${Array.from({ length: 48 }, (_, i) => {
        const a = (i / 48) * Math.PI * 2;
        const r = i % 2 ? 47 : 52;
        return `${i ? 'L' : 'M'}${(60 + r * Math.cos(a)).toFixed(1)} ${(60 + r * Math.sin(a)).toFixed(1)}`;
      }).join('')}Z" fill="currentColor" stroke="currentColor" stroke-width="4" stroke-linejoin="round"/><circle cx="60" cy="60" r="40" fill="none" stroke="#fff" stroke-opacity=".5" stroke-width="1.600"/><path class="seal-t" pathLength="1" d="M41 61l13 13 26-28" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>`,
      'ob-seal',
    ),
};
const art = (k, still) => ART[k](still);

const IC = {
  home: '<path d="M4 11l8-7 8 7v8a1.500 1.500 0 0 1-1.500 1.500H15v-6H9v6H5.500A1.500 1.500 0 0 1 4 19Z"/>',
  search: '<circle cx="11" cy="11" r="6.500"/><path d="M16 16l4.500 4.500"/>',
  orders: '<path d="M6 3.500h12v17l-3-2-3 2-3-2-3 2Z"/><path d="M9.500 8.500h5M9.500 12.500h5"/>',
  user: '<circle cx="12" cy="8" r="4"/><path d="M4.500 20.500c1-4 4-6 7.500-6s6.500 2 7.500 6"/>',
  bag: '<path d="M5.500 8.500h13l1 12h-15Z"/><path d="M8.500 11V7.500a3.500 3.500 0 0 1 7 0V11"/>',
  heart: '<path d="M12 20s-7.500-4.500-7.500-10A4.300 4.300 0 0 1 12 7.300 4.300 4.300 0 0 1 19.500 10c0 5.500-7.500 10-7.500 10Z"/>',
  star: '<path d="M12 4l2.400 5.200 5.600.7-4.100 3.900 1 5.600L12 16.700 7.100 19.400l1-5.600L4 9.900l5.600-.7Z" fill="currentColor"/>',
  clock: '<circle cx="12" cy="12" r="8.500"/><path d="M12 7.500V12l3 2"/>',
  down: '<path d="M7 10l5 5 5-5"/>',
  back: '<path d="M9.500 5l7 7-7 7"/>',
  go: '<path d="M19 12H5M11 6l-6 6 6 6"/>',
  plus: '<path d="M12 6v12M6 12h12"/>',
  minus: '<path d="M6 12h12"/>',
  phone: '<path d="M6 4h3.500l1.500 4-2 1.500c1 2.500 3 4.500 5.500 5.500l1.500-2 4 1.500V18a2 2 0 0 1-2 2C11 20 4 13 4 6a2 2 0 0 1 2-2Z"/>',
  help: '<circle cx="12" cy="12" r="8.500"/><path d="M9.700 9.500a2.400 2.400 0 1 1 3.300 2.200c-.7.300-1 .8-1 1.600"/><path d="M12 16.500v.1"/>',
  pin: '<path d="M12 21s-7-6-7-11a7 7 0 0 1 14 0c0 5-7 11-7 11Z"/><circle cx="12" cy="10" r="2.500"/>',
  check: '<path d="M5 12.500l4.500 4.500L19 7.500"/>',
  close: '<path d="M6 6l12 12M18 6L6 18"/>',
  alert: '<circle cx="12" cy="12" r="8.500"/><path d="M12 7.500v5.500M12 16.400v.1"/>',
  tag: '<path d="M4 12V5.500A1.500 1.500 0 0 1 5.500 4H12l8 8-8 8Z"/><path d="M8.500 8.500v.1"/>',
  bike: '<circle cx="6" cy="17" r="3"/><circle cx="18" cy="17" r="3"/><path d="M9 17h6l2-7h-3M15 14H8l-2-3"/>',
};
const ic = (k, s = 22) =>
  `<svg class="ic ic-${k}" width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.900" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${IC[k]}</svg>`;

/* A drawn sample map: the shop on the right, the home on the left. */
const mapSvg = () => `<svg class="map" viewBox="0 0 340 180" preserveAspectRatio="xMidYMid slice" role="img" aria-label="خريطة تجريبية لموقع الكابتن">
<rect width="340" height="180" fill="var(--m-land)"/><g fill="var(--m-block)"><rect x="-10" y="-10" width="78" height="58" rx="10"/><rect x="86" y="-10" width="74" height="42" rx="10"/><rect x="178" y="-10" width="86" height="66" rx="10"/><rect x="282" y="-10" width="80" height="66" rx="10"/><rect x="-10" y="66" width="78" height="56" rx="10"/><rect x="178" y="74" width="60" height="52" rx="10"/><rect x="256" y="74" width="100" height="52" rx="10"/><rect x="-10" y="140" width="78" height="60" rx="10"/><rect x="86" y="144" width="152" height="60" rx="10"/><rect x="256" y="144" width="100" height="60" rx="10"/></g>
<rect x="86" y="50" width="74" height="76" rx="14" fill="var(--m-park)"/><g fill="var(--m-tree)"><circle cx="106" cy="72" r="8"/><circle cx="134" cy="98" r="10"/><circle cx="112" cy="106" r="6"/></g>
<path class="route-bg" d="M300 65H247Q169 65 169 82V118Q169 135 152 135H77V57" fill="none" stroke="var(--m-road)" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/><path class="route" pathLength="1" d="M300 65H247Q169 65 169 82V118Q169 135 152 135H77V57" fill="none" stroke="var(--m-route)" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
<g transform="translate(300 65)"><circle r="11" fill="#fff"/><circle r="6" fill="var(--m-route)"/></g><g class="m-pin" transform="translate(77 57)"><path d="M0 0s-14-12-14-23a14 14 0 0 1 28 0C14-12 0 0 0 0Z" fill="var(--m-pin)"/><circle cy="-23" r="5" fill="#fff"/></g>
<g class="rider"><circle class="rider-p" r="20" fill="var(--m-route)" opacity=".22"/><circle r="14" fill="#fff"/><g transform="translate(-9 -9) scale(.75)" fill="none" stroke="var(--m-ink)" stroke-width="2.200" stroke-linecap="round" stroke-linejoin="round">${IC.bike}</g></g></svg>`;

/* What the later scripts use. */
/* global window */
Object.assign(window, { art, ic, mapSvg });
