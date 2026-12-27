/* Sample content: the names, prices and pictures are examples; the shape of each line is what the server sends. */
/* global art, ICONS */
const uri = (svg) => `data:image/svg+xml,${encodeURIComponent(svg.replace('<svg ', '<svg xmlns="http://www.w3.org/2000/svg" '))}`;
const pics = {};
const food = (k) => (pics[k] ??= uri(art(k, true)));
const R = [
  { id: 'zawya', n: 'شاورما الزاوية', a: 'shawarma', t: 'peach', c: 'شاورما، سندويش', r: '4.8', e: '25–35', f: 0, items: [['شاورما دجاج عربي', 85], ['سندويش شاورما', 60], ['بطاطا مقلية', 45], ['عيران', 20]] },
  { id: 'saha', n: 'برغر الساحة', a: 'burger', t: 'sky', c: 'برغر، بطاطا', r: '4.7', e: '20–30', f: 15, items: [['برغر لحم', 120], ['برغر دجاج', 95], ['بطاطا كبيرة', 50]] },
  { id: 'mashawi', n: 'بيت المشاوي', a: 'kebab', t: 'ember', c: 'مشاوي', r: '4.6', e: '35–45', f: 20, items: [['كباب حلبي', 180], ['شيش طاووق', 150], ['متبّل', 45]] },
  { id: 'souq', n: 'فرن السوق', a: 'pizza', t: 'butter', c: 'بيتزا، معجنات', r: null, e: '30–40', f: 15, items: [['بيتزا خضار', 110], ['بيتزا سجق', 130], ['فطيرة جبنة', 35]] },
  { id: 'khayr', n: 'فلافل الخير', a: 'falafel', t: 'butter', c: 'فلافل، فطور', r: '4.5', e: '20–30', f: 0, items: [['سندويش فلافل', 30], ['صحن حمص', 40], ['فول بالزيت', 45]] },
  { id: 'halab', n: 'حلويات القلعة', a: 'knafeh', t: 'ember', c: 'حلويات', r: '4.9', e: '30–40', f: 15, items: [['كنافة نابلسية', 90], ['بقلاوة مشكّلة', 140]] },
  { id: 'madina', n: 'دجاج المدينة', a: 'chicken', t: 'peach', c: 'دجاج', r: '4.3', e: '40–50', f: 20, s: 'مشغول', items: [['فروج مشوي', 220]] },
  { id: 'khodra', n: 'مطبخ الخضرة', a: null, t: 'sky', c: 'سلطات، وجبات منزلية', r: null, e: '35–45', f: 15, s: 'متوقف مؤقتاً', items: [['تبولة', 55]] },
  { id: 'rabee', n: 'عصائر الربيع', a: 'juice', t: 'butter', c: 'عصائر', r: '4.4', e: '20–30', f: 15, s: 'مغلق — يفتح الأحد 10:00 ص', shut: true, items: [['كوكتيل', 50]] },
];
const byId = (id) => R.find((r) => r.id === id);
const CATS = [['شاورما', 'shawarma', 'peach'], ['برغر', 'burger', 'sky'], ['مشاوي', 'kebab', 'ember'], ['بيتزا', 'pizza', 'butter'], ['فلافل', 'falafel', 'peach'], ['حلويات', 'knafeh', 'sky'], ['دجاج', 'chicken', 'butter'], ['عصائر', 'juice', 'ember']];
const SECTIONS = [['الأقرب إليك', ['zawya', 'saha', 'khayr', 'souq', 'rabee']], ['العروض', ['souq', 'mashawi']], ['الأكثر طلباً', ['zawya', 'halab', 'saha', 'madina']], ['جديد على FOX DROP', ['souq', 'khodra']]];
const BANNERS = [['zawya', 'الجمعة عندنا', 'توصيل مجاني من شاورما الزاوية', 'shawarma', 'peach'], ['mashawi', 'سهرة مشاوي', 'صحن العائلة من بيت المشاوي', 'kebab', 'sky'], ['halab', 'حلّ بعد الغداء', 'كنافة ساخنة من حلويات القلعة', 'knafeh', 'butter']];
const STATUS = ['بانتظار تأكيد المطعم', 'المطعم يحضّر طلبك', 'طلبك جاهز', 'في الطريق إليك', 'الكابتن عند الباب'];
const HOURS = { morning: 'صباح', noon: 'ظهر', evening: 'مساء', night: 'ليل' };

/* Solar Linear with the ember, as in core_ui; `dash` is for the four new ones, cut from their outline. */
const EXTRA = {
  home: { d: 'M2 12.204c0-2.289 0-3.433.52-4.381c.518-.949 1.467-1.537 3.364-2.715l2-1.241C9.889 2.622 10.892 2 12 2s2.11.622 4.116 1.867l2 1.241c1.897 1.178 2.846 1.766 3.365 2.715S22 9.915 22 12.203v1.522c0 3.9 0 5.851-1.172 7.063S17.771 22 14 22h-4c-3.771 0-5.657 0-6.828-1.212S2 17.626 2 13.725z', in: 'M12 15v3', cut: [26, 30, 16] },
  orders: { d: 'M7.245 2h9.51c1.159 0 1.738 0 2.206.163a3.05 3.05 0 0 1 1.881 1.936C21 4.581 21 5.177 21 6.37v14.004c0 .858-.985 1.314-1.608.744a.946.946 0 0 0-1.284 0l-.483.442a1.657 1.657 0 0 1-2.25 0a1.657 1.657 0 0 0-2.25 0a1.657 1.657 0 0 1-2.25 0a1.657 1.657 0 0 0-2.25 0a1.657 1.657 0 0 1-2.25 0l-.483-.442a.946.946 0 0 0-1.284 0c-.623.57-1.608.114-1.608-.744V6.37c0-1.193 0-1.79.158-2.27c.3-.913.995-1.629 1.881-1.937C5.507 2 6.086 2 7.245 2Z', in: 'M10.5 11H17M7 11h.5M7 7.5h.5M7 14.5h.5M10.5 7.5H17M10.5 14.5H17', cut: [5, 9, 15] },
  user: { d: 'M20 17.5c0 2.485 0 4.5-8 4.5s-8-2.015-8-4.5S7.582 13 12 13s8 2.015 8 4.5Z', ember: 'M12 2a4 4 0 1 1 0 8a4 4 0 0 1 0-8Z' },
  locate: { d: 'M12 4a8 8 0 1 1 0 16a8 8 0 0 1 0-16Z', in: 'M12 2v4M12 18v4M2 12h4M18 12h4M12 10.500a1.500 1.500 0 1 1 0 3a1.500 1.500 0 0 1 0-3Z', cut: [2, 6, 13] },
};
const STAR = 'M9.153 5.408C10.42 3.136 11.053 2 12 2s1.58 1.136 2.847 3.408l.328.588c.36.646.54.969.82 1.182s.63.292 1.33.45l.636.144c2.46.557 3.689.835 3.982 1.776c.292.94-.546 1.921-2.223 3.882l-.434.507c-.476.557-.715.836-.822 1.18c-.107.345-.071.717.001 1.46l.066.677c.253 2.617.38 3.925-.386 4.506s-1.918.051-4.22-1.009l-.597-.274c-.654-.302-.981-.452-1.328-.452s-.674.15-1.328.452l-.596.274c-2.303 1.060-3.455 1.590-4.220 1.010c-.767-.582-.640-1.890-.387-4.507l.066-.676c.072-.744.108-1.116 0-1.460c-.106-.345-.345-.624-.821-1.180l-.434-.508c-1.677-1.960-2.515-2.941-2.223-3.882S3.580 8.328 6.040 7.772l.636-.144c.699-.158 1.048-.237 1.329-.450s.460-.536.820-1.182z';
function ic(name, size = 24, one = size < 24) {
  const w = (1.5 * 24) / size;
  const x = EXTRA[name];
  const p = (d, more = '') => `<path d="${d}" ${more}/>`;
  const E = 'class="em"';
  let body;
  if (name === 'star') body = `<path d="${STAR}" fill="var(--color-action)" stroke="none"/>`;
  else if (x?.cut && !one) {
    const [gap, at, len] = x.cut;
    const next = at + len + (at - gap);
    body = p(x.d, `pathLength="100" stroke-dasharray="${gap} ${next - gap} ${100 - next} 0"`) + p(x.d, `${E} pathLength="100" stroke-dasharray="${len} 100" stroke-dashoffset="-${at}"`) + p(x.in);
  } else if (x) body = p(x.d) + (x.in ? p(x.in) : '') + (x.ember ? p(x.ember, one ? '' : E) : '');
  else {
    const g = ICONS[name];
    body = one || !g.ember ? p(`${g.line} ${g.ember || ''} ${g.gap || ''}`) : p(g.line) + p(g.ember, E);
  }
  return `<svg class="ic" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${body}</svg>`;
}
