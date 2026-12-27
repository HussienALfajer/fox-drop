/* The calm direction in the logo's three colours and nothing else: orange #ff6e31, blue #03428e, ivory #fffaed.
   Two strengths: calm, and a little bolder. Loaded after mix.js; its two entries replace those. */
/* global window, D, BLUE, ORANGE, art, first, mixHome, mixStage, shared */
const IVORY = '#fffaed';

/* The scooter and the door in the logo's colours; on an orange plate their orange parts turn ivory or blue. */
const swap = (html, map) => Object.entries(map).reduce((h, [a, b]) => h.replaceAll(a, b), html);
const BIKE = { '#2f74e0': BLUE, '#1f59b8': '#02316b', '#4a8cf0': '#1d5cb0', '#14221e': '#0a1f3d' };
const onOrange = (k) =>
  k === 'door'
    ? swap(art(k), { '#2f74e0': IVORY, '#fff6e6': IVORY, '#7c4a2c': '#0a1f3d', '#ff8a5c': BLUE, '#e2602c': '#02316b', '#f2743f': '#1d5cb0', '#cfe6ff': IVORY })
    : swap(art(k), { ...BIKE, '#fffaed': '#STRIPE', '#ff6e31': IVORY, '#d95318': '#f0dcc0', '#STRIPE': ORANGE });
const onIvory = (k) => (k === 'door' ? swap(art(k), { '#2f74e0': BLUE, '#fff6e6': BLUE, '#ff8a5c': ORANGE, '#cfe6ff': IVORY }) : swap(art(k), BIKE));

/* The sample order comes from the first offer, so the row of screens tells one trip. */
const logoShared = { ...shared, sample: ['sh', { s1: 1, s2: 1 }] };
const BITS = [BLUE, ORANGE, IVORY];
D.splice(
  0,
  D.length,
  {
    ...logoShared,
    name: 'الهادئ بألوان الشعار',
    key: 'logo-calm',
    cls: 'd1 mx lg lg-a',
    home: mixHome(false),
    /* The calm one stays ivory to the end: the full ring and the fox say it, not a flood of colour. */
    stage: mixStage(() => IVORY, IVORY, [BLUE, ORANGE], onOrange),
  },
  {
    ...logoShared,
    name: 'أجرأ قليلاً',
    key: 'logo-bold',
    cls: 'd1 mx lg lg-b',
    home: mixHome(true),
    rest: (r) => first.rest(r).replace('class="bar" data-in', 'class="bar over" data-in data-late="170"'),
    stage: mixStage(() => BLUE, ORANGE, BITS, onIvory),
  },
);
window.MIX_NOTES = D.map(() => ({ pg: IVORY, ink: BLUE, sw: [], idea: '', move: '', weak: '' }));
