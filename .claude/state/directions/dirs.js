/* The five directions. Each returns the markup of its three screens and its own hooks. */
/* global $, $$, D, NAV, PLACE, RS, actions, anim, art, backBtn, burst, calm, captain, cartbar, cats, count, eta, fee, fox, heart, ic, mapSvg */
/* global STEP_OF, mark, money, numHtml, orderR, phone, pill, plain, qty, rate, rv, scene, steps, sum, summary, swapText */
const pic = (k, s) => `<span class="pic" data-pic ${s ? 'data-s="art" data-k="img"' : ''}>${art(k)}</span>`;
const nm = (r, tag = 'b') => `<${tag} class="nm"><span data-s="name" data-k="txt">${r.name}</span></${tag}>`;
const badge = (r) => (r.closed ? `<span class="closed">${r.closed}</span>` : '');
const near = [RS[0], RS[3], RS[1], RS[2], RS[4]];
const cardAttr = (r) => `data-r="${r.id}" data-press tabindex="0" role="button" aria-label="${r.name}"`;
const nav = (cls = '', mid = '') =>
  `<nav class="nav ${cls}"><span class="npill"></span>${NAV.map(([k, t], i) => `${i === 2 ? mid : ''}<button class="${i ? '' : 'on'}" ${i ? 'data-act="soon"' : ''}>${ic(k)}<span>${t}</span></button>`).join('')}</nav>`;
const searchBox = (t = 'ابحث عن مطعم أو وجبة') => `<button class="search" data-act="soon" data-in>${ic('search', 20)}<span>${t}</span></button>`;
const menuRows = (r, row) =>
  r.menu.map((m) => `<section data-sec data-in><h3>${m[0]}</h3><div class="its">${m[1].map(row).join('')}</div></section>`).join('');
const info = (r) => [
  ['التقييم', r.rate ? `${rate(r)} <small>(${r.n})</small>` : rate(r)],
  ['التوصيل', r.fee ? plain(r.fee) : 'مجاني'],
  ['الحد الأدنى', plain(r.min)],
];
const perks = (r, parity = true) =>
  `<div class="perks" data-in>${parity ? `<span>${ic('tag', 17)}نفس أسعار المحل</span>` : ''}${r.fee ? `<span>${ic('bike', 17)}توصيل مجاني للطلبات من ${plain(r.free)} فأكثر</span>` : ''}<button data-act="soon">${ic('clock', 17)}أوقات العمل${ic('go', 15)}</button></div>`;

/* 1 · Design Sea's own language, in full. */
D[0] = {
  name: 'نسخة Design Sea',
  home: () => {
    const h = RS[0];
    const half = (r, t, cls) =>
      `<div class="a-half t-${cls}" ${cardAttr(r)} data-s="box"><span class="a-hh"><b>${t}</b>${ic('go', 18)}</span>${nm(r)}<small>${r.deal || `${r.short} · ${eta(r.eta)}`}</small>${pic(r.art, 1)}</div>`;
    return `<div class="scroll"><header class="a-top"><span class="a-logo">${mark('ivory')}</span><button class="a-word" data-act="soon"><small>التوصيل إلى</small><b>${PLACE}${ic('down', 16)}</b></button><button class="rb" data-act="soon" aria-label="البحث">${ic('search')}</button><span class="a-av">${fox('heads/fox-head-smile')}</span></header>
    <div class="a-hero t-a" ${cardAttr(h)} data-s="box"><small>${h.name}</small><strong>توصيل مجاني</strong><span class="a-chip">${rate(h)}${h.cats}</span>${pic(h.art, 1)}<div class="a-duo"><span><i>${ic('clock', 18)}</i><small>يصلك خلال</small><b>${eta(h.eta)}</b></span><span><i>${ic('bag', 18)}</i><small>الحد الأدنى</small><b>${plain(h.min)}</b></span></div></div>
    <div class="a-halves">${half(RS[3], 'الأكثر طلباً', 'd')}${half(RS[1], 'العروض', 'b')}</div>
    <div class="sh"><h2>الأقرب إليك</h2><button data-act="soon">الكل</button></div>
    <div class="a-list">${near
      .map(
        (r) =>
          `<div class="a-row ${r.closed ? 'shut' : ''}" ${cardAttr(r)}><span class="a-tile t-${r.tone}" data-s="box"></span>${pic(r.art, 1)}<span class="a-rt">${nm(r)}<small>${r.closed || `${r.short} · ${r.fee ? `توصيل ${plain(r.fee)}` : 'توصيل مجاني'}`}</small></span><span class="a-re">${rate(r)}<small>${r.closed ? '' : eta(r.eta)}</small></span></div>`,
      )
      .join('')}</div></div>
    ${nav('a-nav', `<button class="a-mid" data-act="cart" data-s="cart" aria-label="السلة">${ic('bag')}<em data-badge hidden></em></button>`)}`;
  },
  rest: (r) => `<div class="bar" data-in>${backBtn()}<b class="tb">${r.name}</b>${heart()}</div><div class="scroll" >
    <div class="a-tick"><span class="a-tb t-${r.tone}" data-s="box" data-k="box"></span>${pic(r.art, 1)}${nm(r, 'h1')}<strong data-in data-late="150">${eta(r.eta)}</strong><span class="a-pill" data-in data-late="130">${r.cats}</span><i class="a-scal t-${r.tone}" data-in></i></div>
    <dl class="a-dl" data-in>${info(r).map(([k, v]) => `<div><dt>${k}</dt><dd>${v}</dd></div>`).join('')}</dl>${perks(r)}
    ${searchBox('ابحث في القائمة')}${cats(r)}
    ${menuRows(r, (it) => `<div class="it ${it.off ? 'na' : ''}" data-it><span class="a-ip t-${r.tone}">${pic(it.art)}</span><span class="it-t"><b>${it.name}</b><small>${it.desc}</small><span class="pr">${plain(it.price)}</span></span>${qty(it, r.closed)}</div>`)}
  </div>${cartbar()}`,
  order: () => `<div class="bar" data-in>${backBtn()}<b>طلبك <bdi dir="ltr">#10423</bdi></b><button class="rb" data-act="help" aria-label="مساعدة">${ic('help')}</button></div><div class="scroll">
    <div class="a-goal"><span class="a-gb" data-s="cart" data-k="box"></span><small data-in data-o="tl"></small><strong data-in data-o="time"></strong><h1 data-in data-o="title"></h1><p data-in data-o="sub"></p><div class="sc" data-in></div></div>
    ${steps()}${rv(2, 5, captain())}${rv(4, 5, `<div class="mapb">${mapSvg()}</div>`)}${summary()}${actions()}${rv(6, 6, `<button class="b1" data-act="back">${ic('check', 20)}<span>العودة إلى الرئيسية</span></button>`)}</div>`,
  stage: (root, n, prev, inst) => {
    const k = ['receipt', 'pot', 'pot', 'bag', 'scooter', 'door', 'seal'][n];
    scene($('.sc', root), art(k), k, inst);
    root.style.setProperty('--tone', ['#ffe0a8', '#ffcab1', '#ffcab1', '#ffe0a8', '#c6e2ff', '#c6e2ff', '#bfee92'][n]);
    if (n === 6 && !inst) setTimeout(() => burst(phone, $('.sc', root), ['#bfee92', '#5fa93a', '#ffc83d', '#ff8a5c']), 380);
  },
};

/* 2 · The fox is the companion; the order is a ticket. */
const FOXS = ['waiting', 'cooking', 'cooking', 'waiting', 'riding', 'at-door', 'delivered'];
D[1] = {
  name: 'الثعلب رفيقك',
  home: () => `<div class="scroll"><div class="b-sky"><div class="b-top">${mark('ivory')}<button class="b-adr" data-act="soon"><small>التوصيل إلى</small><b>${PLACE}${ic('down', 16)}</b></button></div><h1>جائع؟<br>اختر وأنا<br>أوصّل</h1><div class="b-fox">${fox('scenes/fox-scene-noon')}</div></div>
    <div class="b-sheet">${searchBox()}<div class="b-cats">${RS.map((r) => `<button data-act="soon"><span class="t-${r.tone}">${art(r.art)}</span>${r.short}</button>`).join('')}</div>
    <div class="sh"><h2>الأقرب إليك</h2></div>${near
      .map(
        (r) =>
          `<div class="b-card ${r.closed ? 'shut' : ''}" ${cardAttr(r)}><span class="b-cov t-${r.tone}" data-s="box"></span><i class="b-disc" data-s="disc"></i>${pic(r.art, 1)}${heart()}${badge(r)}<div class="b-ct"><span>${nm(r)}${rate(r)}</span><small>${r.cats}</small><span class="b-meta">${r.closed ? '' : `${ic('clock', 17)}${eta(r.eta)}<i></i>`}${fee(r)}</span></div></div>`,
      )
      .join('')}</div></div><div class="dock">${cartbar()}${nav()}</div>`,
  homeReady: (el) => {
    const sc = $('.scroll', el);
    const f = $('.b-fox', el);
    sc.addEventListener('scroll', () => (f.style.transform = `translateY(${Math.min(120, sc.scrollTop * 0.42)}px)`), { passive: true });
  },
  rest: (r) => `<div class="bar over" data-in>${backBtn()}<b>${r.name}</b>${heart()}</div><div class="scroll"><div class="b-hero"><span class="b-hb t-${r.tone}" data-s="box" data-k="box"></span><i class="b-disc" data-s="disc" data-k="box"></i>${pic(r.art, 1)}</div>
    <div class="b-body">${nm(r, 'h1')}<small data-in>${r.cats}</small><div class="b-peek" data-in>${fox('heads/fox-head-wink')}<p>نفس أسعار المحل. إن وجدت فرقاً فأخبرنا.</p></div><dl class="b-dl" data-in><div><dt>الوصول</dt><dd>${eta(r.eta)}</dd></div>${info(r)
      .map(([k, v]) => `<div><dt>${k}</dt><dd>${v}</dd></div>`)
      .join('')}</dl>${perks(r, false)}${searchBox('ابحث في القائمة')}${cats(r)}${menuRows(r, (it) => `<div class="it ${it.off ? 'na' : ''}" data-it><span class="it-t"><b>${it.name}</b><small>${it.desc}</small><span class="pr">${plain(it.price)}</span></span><span class="b-ip t-${r.tone}">${pic(it.art)}</span>${qty(it, r.closed)}</div>`)}</div></div>
    <div class="dock">${cartbar('', `<span class="b-cf">${fox('heads/fox-head-happy')}</span><span class="cb-n">${numHtml(count(), 'count')}</span><span class="cb-t">السلة</span><span class="cb-s">${money(sum(), 'sum')}</span>`)}</div>`,
  added: (root) => {
    const f = $('.b-cf .fox', root);
    anim(f, [{ transform: 'none' }, { transform: 'translateY(4px) scale(1.120,.84)', offset: 0.2 }, { transform: 'translateY(-16px) scale(.96,1.060) rotate(-8deg)', offset: 0.5 }, { transform: 'none' }], { duration: 560 });
  },
  order: () => `<div class="b-ground"></div><div class="scroll"><div class="bar" data-in>${backBtn()}<b><bdi dir="ltr">#10423</bdi></b><button class="rb" data-act="help" aria-label="مساعدة">${ic('help')}</button></div>
    <div class="b-ticket"><span class="b-tb" data-s="cart" data-k="box"></span><div class="sc" data-in></div><h1 data-in data-o="title"></h1><p data-in data-o="sub"></p><div class="b-perf" data-in></div><div class="b-time" data-in><small data-o="tl"></small><strong data-o="time"></strong></div>${steps()}<div class="b-seal" data-from="6" data-to="6">${art('seal')}<b>تم التسليم</b></div></div>
    ${rv(2, 5, captain())}${rv(4, 5, `<div class="mapb">${mapSvg()}</div>`)}${summary()}${actions()}${rv(6, 6, `<button class="b1" data-act="back"><span>العودة إلى الرئيسية</span></button>`)}</div>`,
  stage: (root, n, prev, inst) => {
    const k = FOXS[n];
    scene($('.sc', root), fox(`order-stages/fox-order-${k}`), k, inst, [
      { opacity: 0, transform: 'translateY(40px) scale(.8,.7)' },
      { opacity: 1, transform: 'translateY(-14px) scale(.98,1.050)', offset: 0.45 },
      { opacity: 1, transform: 'none' },
    ]);
    if (n === 6 && !inst) {
      setTimeout(() => {
        anim($('.b-seal', root), [{ opacity: 0, transform: 'scale(2.200) rotate(-32deg)' }, { opacity: 1, transform: 'scale(.94) rotate(-12deg)', offset: 0.55 }, { opacity: 1, transform: 'scale(1) rotate(-12deg)' }], { duration: 420, easing: 'cubic-bezier(.5,0,.3,1)' });
        anim($('.b-ticket', root), [{ transform: 'none' }, { transform: 'scale(.97) rotate(.6deg)', offset: 0.4 }, { transform: 'none' }], { duration: 420, delay: 180 });
        burst(phone, $('.sc', root), ['#ff6e31', '#03428e', '#ffc83d', '#fffaed']);
      }, 420);
    }
  },
};

/* 3 · One dish fills the screen and colours it. */
const TONE3 = { sh: '#ffd48a', ms: '#ffb59c', pz: '#b9dcff', br: '#c4ec9a', kn: '#ffc9dc' };
D[2] = {
  name: 'عالم الطبق',
  home: () => `<div class="scroll c-home"><div class="c-stage"><div class="c-top"><button class="c-adr" data-act="soon">${ic('pin', 18)}<b>${PLACE}</b>${ic('down', 16)}</button><button class="rb" data-act="soon" aria-label="البحث">${ic('search')}</button></div>
    <div class="c-car">${near
      .map(
        (r) =>
          `<div class="c-sl" ${cardAttr(r)} data-s="box" style="--t:${TONE3[r.id]}">${nm(r, 'h2')}<small>${r.closed || r.cats}</small>${pic(r.art, 1)}<span class="c-meta">${rate(r)}${r.closed ? '' : `<span>${ic('clock', 17)}${eta(r.eta)}</span>`}${fee(r)}</span>${heart()}</div>`,
      )
      .join('')}</div><div class="c-th">${near.map((r, i) => `<button data-go="${i}" class="${i ? '' : 'on'}" aria-label="${r.name}">${art(r.art)}</button>`).join('')}</div></div>
    <div class="c-sheet"><div class="sh"><h2>العروض</h2></div><div class="c-off">${[RS[1], RS[2]].map((r) => `<div class="c-of" ${cardAttr(r)} data-s="box" style="background:${TONE3[r.id]}">${pic(r.art, 1)}${nm(r)}<small>${r.deal}</small></div>`).join('')}</div></div></div>
    <div class="dock">${cartbar()}${nav()}</div>`,
  homeReady: (el) => {
    const car = $('.c-car', el);
    const st = $('.c-stage', el);
    const sl = $$('.c-sl', car);
    const th = $$('[data-go]', el);
    const paint = () => {
      const W = car.clientWidth;
      const p = Math.max(0, Math.min(sl.length - 1, Math.abs(car.scrollLeft) / W));
      const i = Math.floor(p);
      const f = p - i;
      const a = TONE3[near[i].id];
      const b = TONE3[near[Math.min(i + 1, sl.length - 1)].id];
      st.style.backgroundColor = `color-mix(in srgb, ${a} ${100 - f * 100}%, ${b})`;
      sl.forEach((s, k) => {
        const d = k - p;
        if (Math.abs(d) > 1.200) return;
        const pc = $('.pic', s);
        pc.style.transform = `translateX(${d * 90}px) rotate(${-d * 70}deg) scale(${1 - Math.min(0.5, Math.abs(d) * 0.5)})`;
        $('.nm', s).style.transform = `translateX(${-d * 60}px)`;
        if (d) s.style.background = '';
      });
      const n = Math.round(p);
      th.forEach((t, k) => t.classList.toggle('on', k === n));
    };
    car.addEventListener('scroll', paint, { passive: true });
    th.forEach((t) => t.addEventListener('click', () => car.scrollTo({ left: -t.dataset.go * car.clientWidth, behavior: calm() ? 'auto' : 'smooth' })));
    paint();
  },
  leave: (home, card) => card.classList.contains('c-sl') && (card.style.background = 'var(--t)'),
  rest: (r) => `<div class="c-rh"><span class="c-rb" style="background:${TONE3[r.id]}" data-s="box" data-k="box"></span><div class="bar" data-in>${backBtn()}<b class="tb">${r.name}</b>${heart()}</div>${nm(r, 'h1')}<small data-in>${r.cats}</small><span class="c-meta" data-in>${rate(r)}<span>${ic('clock', 17)}${eta(r.eta)}</span>${fee(r)}</span>${pic(r.art, 1)}</div>
    <div class="scroll c-rs"><div class="c-gap"></div><div class="c-body" data-in>${perks(r)}<p class="c-min">الحد الأدنى ${plain(r.min)}</p>${searchBox('ابحث في القائمة')}${cats(r)}${menuRows(
      r,
      (it) => `<div class="it ${it.off ? 'na' : ''}" data-it style="--t:${TONE3[r.id]}">${pic(it.art)}<b>${it.name}</b><small>${it.desc}</small><span class="pr">${plain(it.price)}</span>${qty(it, r.closed)}</div>`,
    )}</div></div><div class="dock">${cartbar()}</div>`,
  order: () => `<div class="c-bg" data-s="cart" data-k="box"></div><div class="scroll"><div class="bar" data-in>${backBtn()}<b><bdi dir="ltr">#10423</bdi></b><button class="rb" data-act="help" aria-label="مساعدة">${ic('help')}</button></div>
    <div class="c-ring" data-in><svg viewBox="0 0 300 300" aria-hidden="true">${[0, 1, 2, 3, 4].map((i) => `<circle class="c-seg" cx="150" cy="150" r="136" pathLength="5" stroke-dashoffset="${-i - 0.11}"/>`).join('')}</svg><div class="c-plate"></div><div class="sc"></div></div>
    <h1 data-in data-o="title"></h1><p class="c-sub" data-in data-o="sub"></p><div class="c-time" data-in><small data-o="tl"></small><strong data-o="time"></strong></div>${steps()}
    ${rv(2, 5, captain())}${rv(4, 5, `<div class="mapb">${mapSvg()}</div>`)}${summary()}${actions()}${rv(6, 6, `<button class="b1" data-act="back"><span>العودة إلى الرئيسية</span></button>`)}</div>`,
  stage: (root, n, prev, inst) => {
    $$('.c-seg', root).forEach((s, i) => {
      s.classList.toggle('on', i <= STEP_OF[n]);
      s.classList.toggle('cur', i === STEP_OF[n] && n < 6);
    });
    const k = ['receipt', orderR().art, orderR().art, 'bag', 'scooter', 'door', 'seal'][n];
    scene($('.sc', root), art(k), k, inst, [{ opacity: 0, transform: 'scale(.4) rotate(-120deg)' }, { opacity: 1, transform: 'none' }]);
    root.style.setProperty('--tone', ['#ffe3a6', '#ffd48a', '#ffd48a', '#ffb59c', '#b9dcff', '#d9c9ff', '#c4ec9a'][n]);
    if (n === 6 && !inst) setTimeout(() => burst(phone, $('.sc', root), ['#ff6e31', '#fff', '#ffc83d', '#5fa93a']), 380);
  },
};

/* 4 · The neighbourhood: shops on a street, and a ride to the door. */
const AWN = { sh: ['#ff6e31', '#fff3e4'], ms: ['#d9402b', '#fff'], pz: ['#2f9e6b', '#f3fff8'], br: ['#ffb52e', '#fffaf0'], kn: ['#e46a9a', '#fff5f9'] };
const awnBg = (id, w = 26) => `background-image:repeating-linear-gradient(90deg,${AWN[id][0]} 0 ${w}px,${AWN[id][1]} ${w}px ${w * 2}px)`;
const WALL = { sh: '#ffe2c4', ms: '#f7d3c9', pz: '#d6ecdd', br: '#fdeabf', kn: '#fbdde8' };
const tree = (s = 1) =>
  `<svg class="tree" width="${52 * s}" height="${92 * s}" viewBox="0 0 52 92" aria-hidden="true"><rect x="22" y="52" width="8" height="40" rx="3" fill="#9b6a43"/><circle cx="26" cy="30" r="25" fill="#63b37a"/><path d="M34 7a25 25 0 0 1 0 47q12-22 0-47Z" fill="#4c9b66"/><circle cx="18" cy="24" r="8" fill="#86cb98"/></svg>`;
const cloud = (cls) => `<svg class="cloud ${cls}" width="92" height="36" viewBox="0 0 92 36" aria-hidden="true"><path d="M16 34a14 14 0 0 1 2-27 20 20 0 0 1 36-2 16 16 0 0 1 24 10 10 10 0 0 1-2 19Z" fill="#fff"/></svg>`;
const shop = (r, open) =>
  `<div class="sp-w" ${open ? 'data-s="wall"' : ''} style="background:${WALL[r.id]}"><span class="sp-sign" ${open ? 'data-s="sign"' : ''}>${open ? nm(r) : `<b>${r.name}</b>`}</span><span class="sp-win">${open ? pic(r.art, 1) : art(r.art)}</span><span class="sp-door"></span></div><span class="sp-aw" ${open ? 'data-s="box"' : ''} style="${awnBg(r.id)}"></span>`;
const house = () =>
  `<div class="hs"><svg viewBox="0 0 170 190" aria-hidden="true"><path d="M14 78L85 18l71 60v112H14Z" fill="#fff1dc"/><path d="M110 40l46 38v112h-46Z" fill="#f0dcbd"/><path d="M4 84L85 12l81 72-9 10L85 30 13 94Z" fill="#e2603a"/><path class="hs-win" d="M30 96h34v34H30Z" fill="#9cc9f2"/><path d="M47 96v34M30 113h34" stroke="#fff" stroke-width="4"/><path d="M84 190v-62a19 19 0 0 1 38 0v62Z" fill="#7c4a2c"/><path class="hs-door" d="M84 190v-62a19 19 0 0 1 38 0v62Z" fill="#2f74e0"/><circle cx="92" cy="154" r="3.500" fill="#ffd768"/><rect x="26" y="134" width="42" height="9" rx="4" fill="#e2603a"/><path d="M30 134q-3-14 6-16 2 6 0 16ZM44 134q-5-16 5-20 6 8 1 20ZM58 134q-2-12 7-14 2 8-2 14Z" fill="#63b37a"/></svg></div>`;
D[3] = {
  name: 'شارع الحي',
  home: () => `<div class="scroll"><div class="e-sky"><div class="e-top"><button class="e-adr" data-act="soon"><small>التوصيل إلى</small><b>${PLACE}${ic('down', 16)}</b></button><button class="rb" data-act="soon" aria-label="البحث">${ic('search')}</button></div><i class="sun"></i>${cloud('c1')}${cloud('c2')}<i class="hill h1"></i><i class="hill h2"></i>
    <div class="e-pop"><h2>الأكثر طلباً</h2><small>اسحب الشارع لترى البقية</small></div><div class="e-street"><div class="e-shops">${[RS[0], RS[2], RS[3], RS[1]].map((r, i) => `${i % 2 ? tree(0.9) : ''}<div class="e-shop ${r.closed ? 'shutd' : ''}" ${cardAttr(r)}>${shop(r, 1)}</div>`).join('')}</div></div><i class="walk"></i><div class="road"><span class="e-ride">${art('scooter')}</span></div></div>
    <div class="e-body"><div class="sh"><h2>الأقرب إليك</h2></div>${near
      .map(
        (r) =>
          `<div class="e-row ${r.closed ? 'shut' : ''}" ${cardAttr(r)}><span class="e-mini" data-s="wall"><span class="e-ma" data-s="box" style="${awnBg(r.id, 9)}"></span>${pic(r.art, 1)}</span><span class="e-rt"><span><span class="e-nb"><i data-s="sign"></i>${nm(r)}</span>${rate(r)}</span><small>${r.closed || r.cats}</small><span class="e-rm">${r.closed ? '' : `${eta(r.eta)}<i></i>`}${fee(r)}</span></span>${heart()}</div>`,
      )
      .join('')}</div></div><div class="dock">${cartbar()}${nav()}</div>`,
  rest: (r) => `<div class="bar over" data-in>${backBtn()}<b>${r.name}</b>${heart()}</div><div class="scroll"><div class="e-front"><span class="e-wall" data-s="wall" data-k="box" style="background:${WALL[r.id]}"></span><span class="e-aw" data-s="box" data-k="box" style="${awnBg(r.id, 30)}"></span><i class="e-sc" style="--c1:${AWN[r.id][0]};--c2:${AWN[r.id][1]}" data-in></i><span class="e-sign" data-s="sign" data-k="box"></span>${nm(r, 'h1')}${pic(r.art, 1)}<i class="e-sill" data-in></i></div>
    <div class="e-body"><dl class="e-dl" data-in><div><dt>الوصول</dt><dd>${eta(r.eta)}</dd></div>${info(r)
      .map(([k, v]) => `<div><dt>${k}</dt><dd>${v}</dd></div>`)
      .join('')}</dl>${perks(r)}${searchBox('ابحث في القائمة')}${cats(r)}${menuRows(
      r,
      (it) => `<div class="it ${it.off ? 'na' : ''}" data-it>${pic(it.art)}<i class="plank"></i><b>${it.name}</b><small>${it.desc}</small><span class="it-b"><span class="pr">${plain(it.price)}</span>${qty(it, r.closed)}</span></div>`,
    )}</div></div><div class="dock">${cartbar()}</div>`,
  order: (r) => `<div class="e-scene" data-in><div class="e-cam"><i class="sun"></i>${cloud('c1')}${cloud('c2')}<i class="hill h1"></i><i class="hill h2"></i><i class="walk"></i><div class="road"></div><div class="e-shop at">${shop(r)}<span class="chim"><i></i><i></i><i></i></span></div><span class="tr1">${tree(1)}</span><span class="tr2">${tree(0.8)}</span><span class="tr3">${tree(1.100)}</span>${house()}<div class="e-moto">${art('scooter')}</div><div class="e-say"><span data-o="say"></span></div></div></div>
    <div class="bar" data-in>${backBtn()}<button class="rb" data-act="help" aria-label="مساعدة">${ic('help')}</button></div>
    <div class="scroll e-os"><div class="e-gap"></div><div class="e-sheet"><span class="e-shb" data-s="cart" data-k="box"></span><div class="e-hd"><div><h1 data-in data-o="title"></h1><p data-in data-o="sub"></p></div><div class="e-time" data-in><small data-o="tl"></small><strong data-o="time"></strong></div></div>${steps()}
    ${rv(2, 5, captain())}${rv(4, 5, `<div class="mapb">${mapSvg()}</div>`)}${summary()}${actions()}${rv(6, 6, `<button class="b1" data-act="back"><span>العودة إلى الرئيسية</span></button>`)}</div></div>`,
  stage: (root, n, prev, inst) => {
    swapText($('[data-o=say]', root), ['بانتظار الرد', 'على النار', 'على النار', 'جاهز للانطلاق', 'في الطريق', 'أنا عند الباب', 'بالعافية!'][n]);
    if (n === 6 && !inst) setTimeout(() => burst(phone, $('.hs', root), ['#ff6e31', '#ffc83d', '#63b37a', '#fff']), 300);
  },
};

/* 5 · Calm and quick: one living bar, big numbers, little else. */
D[4] = {
  name: 'السريع الهادئ',
  home: () => `<div class="scroll"><header class="f-top"><button class="f-adr" data-act="soon"><small>التوصيل إلى</small><b>${PLACE}${ic('down', 18)}</b></button><button class="rb" data-act="soon" aria-label="البحث">${ic('search')}</button></header>
    <h1>ماذا تأكل اليوم؟</h1><div class="cats f-fil">${['الكل', 'شاورما', 'مشاوي', 'بيتزا', 'برغر', 'حلويات'].map((c, i) => `<button data-f="${c}" class="${i ? '' : 'on'}">${c}</button>`).join('')}<span class="cpill"></span></div>
    <div class="f-list">${near
      .map(
        (r) =>
          `<div class="f-row ${r.closed ? 'shut' : ''}" data-c="${r.short}" ${cardAttr(r)}><span class="f-tile" data-s="box"></span>${pic(r.art, 1)}<span class="f-rt">${nm(r)}<small>${r.closed || r.cats}</small><span class="f-rm">${rate(r)}${fee(r)}</span></span>${r.closed ? '' : `<span class="f-eta"><b><bdi dir="ltr">${r.eta}</bdi></b><small>دقيقة</small></span>`}</div>`,
      )
      .join('')}</div></div><div class="isl">${nav()}${cartbar()}</div>`,
  homeReady: (el) => {
    const box = $('.f-fil', el);
    const list = $('.f-list', el);
    box.addEventListener('click', async (e) => {
      const b = e.target.closest('[data-f]');
      if (!b || b.classList.contains('on')) return;
      $('.on', box).classList.remove('on');
      b.classList.add('on');
      pill(box);
      const rows = $$('.f-row', list);
      const y0 = new Map(rows.filter((r) => !r.hidden).map((r) => [r, r.offsetTop]));
      const want = (r) => b.dataset.f === 'الكل' || r.dataset.c === b.dataset.f;
      const out = rows.filter((r) => !r.hidden && !want(r));
      await Promise.all(out.map((r) => anim(r, [{ opacity: 1, transform: 'none' }, { opacity: 0, transform: 'scale(.96)' }], { duration: 155, fill: 'both' })));
      rows.forEach((r) => {
        r.hidden = !want(r);
        r.getAnimations().forEach((a) => a.cancel());
      });
      rows
        .filter((r) => !r.hidden)
        .forEach((r, i) => {
          const y = y0.get(r);
          if (y === undefined) anim(r, [{ opacity: 0, transform: 'translateY(16px)' }, { opacity: 1, transform: 'none' }], { duration: 420, delay: i * 45 });
          else if (y !== r.offsetTop) anim(r, [{ transform: `translateY(${y - r.offsetTop}px)` }, { transform: 'none' }], { duration: 540 });
        });
    });
  },
  rest: (r) => `<div class="bar over" data-in>${backBtn()}<b>${r.name}</b>${heart()}</div><div class="scroll"><div class="f-hero"><span class="f-hb" data-s="box" data-k="box"></span>${pic(r.art, 1)}</div>${nm(r, 'h1')}<small class="f-c" data-in>${r.cats}</small>
    <dl class="f-dl" data-in><div><dd><bdi dir="ltr">${r.eta}</bdi></dd><dt>دقيقة</dt></div><div><dd>${r.rate || 'جديد'}</dd><dt>${r.rate ? `${r.n} تقييم` : 'بلا تقييم'}</dt></div><div><dd>${r.fee ? plain(r.fee) : 'مجاني'}</dd><dt>التوصيل</dt></div><div><dd>${plain(r.min)}</dd><dt>الحد الأدنى</dt></div></dl>${perks(r)}
    ${searchBox('ابحث في القائمة')}${cats(r)}${menuRows(r, (it) => `<div class="it ${it.off ? 'na' : ''}" data-it><span class="f-ip">${pic(it.art)}</span><span class="it-t"><b>${it.name}</b><small>${it.desc}</small><span class="pr">${plain(it.price)}</span></span>${qty(it, r.closed)}</div>`)}</div><div class="isl">${cartbar()}</div>`,
  order: () => `<div class="scroll"><div class="f-live"><span class="f-lb" data-s="cart" data-k="box"></span><div class="bar" data-in>${backBtn()}<b><bdi dir="ltr">#10423</bdi></b><button class="rb" data-act="help" aria-label="مساعدة">${ic('help')}</button></div><small data-in data-o="tl"></small><strong data-in data-o="time"></strong><h1 data-in data-o="title"></h1><p data-in data-o="sub"></p><div class="f-line" data-in><i></i><b>${ic('bike', 18)}</b></div>${steps()}</div>
    ${rv(2, 5, captain())}${rv(4, 5, `<div class="mapb">${mapSvg()}</div>`)}${summary()}${actions()}${rv(6, 6, `<button class="b1" data-act="back"><span>العودة إلى الرئيسية</span></button>`)}</div>`,
};
