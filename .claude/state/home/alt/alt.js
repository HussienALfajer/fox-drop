/* Three other ideas for the home, over the approved phone: its pages, its bar, its cart and its motion are the same. */
/* global Screen, LOOK, LOAD, FOX, MARK, R, byId, CATS, SECTIONS, BANNERS, AGAIN, STATUS, WHEN, CITY, ic, food, cover, logo, rating, heart, meta, badge, stateOf, shutOf, money, btn, tint, empty, tripFox, clamp, lerp, LIVE */
const rank = (r) => (r.shut ? 2 : r.s ? 1 : 0);
const sorted = (l) => [...l].sort((a, b) => rank(a) - rank(b));
const facts = (r) => `<span class="fc"><span>${ic('clock', 18)}<bdi dir="ltr">${r.e}</bdi> د</span>${r.f ? `<span>${ic('scooter', 18)}${money(r.f)}</span>` : `<span class="ok">${ic('scooter', 18)}مجاني</span>`}</span>`;
const place = (s) => `<button class="lo" data-a="place" aria-label="التوصيل إلى ${s.label}. تغيير المكان"><i class="mk0"></i><span class="g"><small>التوصيل إلى</small><b class="ell">${s.label}</b></span>${ic('chevronDown', 18)}</button>`;
const bell = (s) => `<button class="bell" data-a="bell" aria-label="${s.user ? 'الإشعارات، 2 جديدان' : 'الإشعارات'}">${ic('bell')}${s.user ? '<i>2</i>' : ''}</button>`;
const topBar = (s, find = true) => `<div class="tp">${place(s)}<span class="sp"></span>${find ? `<button class="rb" data-a="search" aria-label="ابحث عن مطعم أو صنف">${ic('search')}</button>` : ''}${bell(s)}</div>`;
/* The running order in one line: the same fox, smaller, with the state and the time. */
const orderLine = (x) => (x.s.order ? `<div class="ocw"><button class="oc ol wide" data-st="${x.status}" data-a="order" data-id="mashawi"><span class="fx">${tripFox(x.status)}</span><span class="g"><small class="ell">طلبك من بيت المشاوي</small><b class="sw stt"><i class="ell">${STATUS[x.status]}</i></b></span><span class="when"><small>${WHEN[x.status].k}</small><b class="sw"><i>${WHEN[x.status].v}</i></b></span></button></div>` : '');
const usual = (x) => {
  if (!x.s.user) return '';
  const a = AGAIN[0];
  const r = byId(a.id);
  return `<div class="us">${logo(r, false)}<span class="g"><small>كآخر مرة من ${r.n}</small><b class="ell">${a.t}</b></span>${x.s.again === 0 ? btn('b2', 'cart', 'في السلة', { icon: 'check' }) : btn('b1', 'again', `أعد الطلب ${money(a.v)}`, { more: 'data-n="0"' })}</div>`;
};

/* ---- 1. The street: every restaurant is a shop ---- */
/* A sign's ground and ink, and the two colours of its awning: the brand's own, never a state's. */
const PAINT = { peach: ['#ff6e31', '#fffaed', '#ffddbf', '#03428e'], sky: ['#03428e', '#c9d9f6', '#03428e', '#fffaed'], ember: ['#03428e', '#ffc09c', '#ffc09c', '#03428e'], butter: ['#ff6e31', '#ffedb0', '#ffedb0', '#03428e'] };
const awning = (r, n = 8) => {
  const [a, b] = PAINT[r.t];
  const w = 240 / n;
  return `<svg class="aw" viewBox="0 0 240 46" preserveAspectRatio="none" aria-hidden="true">${Array.from({ length: n }, (_, i) => `<path d="M${i * w} 0H${(i + 1) * w}V32a${w / 2} 13 0 0 1-${w} 0Z" fill="${i % 2 ? b : a}"/>`).join('')}<path d="M0 0H240V6H0Z" fill="#0e0e0e" opacity=".12"/></svg>`;
};
const shop = (r, s, small) => {
  const st = stateOf(r, s);
  const shut = r.shut || s.shut;
  return `<div class="shp${small ? ' mini' : ''}${shut ? ' closed' : ''}" data-id="${r.id}"><button class="open shop wide" data-a="rest" data-id="${r.id}"><span class="sg" style="background:${PAINT[r.t][2]};color:${PAINT[r.t][3]}"><b class="ell">${r.n}</b></span>${awning(r, small ? 6 : 8)}<span class="win">${shut ? `<span class="cv shutter"><span class="tag2">${st.replace(' — ', '<br>')}</span></span>` : `${cover(r)}${st ? `<span class="tag2 hang">${st}</span>` : ''}`}</span><span class="base">${small ? '' : `<span class="cs ell">${r.c}</span>`}<span class="ln">${facts(r)}${rating(r)}</span></span></button>${small ? '' : heart(r, s)}</div>`;
};
const street = (name, list, s, { small = false, ride = false, n = null } = {}) => `<section class="street${small ? ' mini' : ''}${ride ? ' ride' : ''}"><div class="plate"><b>${name}</b>${n === null ? '' : `<button class="b3" data-a="all" data-n="${n}" aria-label="عرض الكل: ${name}">عرض الكل</button>`}</div><div class="block"><div class="back">${CITY}</div><div class="rail shops">${list.map((r) => shop(r, s, small)).join('')}</div><div class="curb"></div><div class="road"><i></i></div>${ride ? `<span class="rider">${tripFox(3)}</span>` : ''}</div></section>`;
const STREET = {
  html(x) {
    const s = x.s;
    const cat = s.cat === null ? null : CATS[s.cat];
    const main = cat ? sorted(R.filter((r) => r.c.includes(cat[0]))) : sorted(SECTIONS[0][1].map(byId));
    const signs = `<div class="rail signs" role="group" aria-label="التصنيفات"><button class="sn" data-a="cat" data-n="" aria-pressed="${!cat}"><span>${ic('home')}</span>الكل</button>${CATS.map(([n, k], i) => `<button class="sn" data-a="cat" data-n="${i}" aria-pressed="${s.cat === i}"><span><img src="${food(k)}" alt=""></span>${n}</button>`).join('')}</div>`;
    const ad = ([id, a, b, k, t]) => `<div class="post"><button class="open bill wide" data-a="rest" data-id="${id}" style="${tint(t)}"><span class="g"><b>${a}</b><span>${b}</span></span><img src="${food(k)}" alt=""></button><i></i><i></i></div>`;
    const rest = cat ? '' : `${usual(x)}${street(SECTIONS[1][0], sorted(SECTIONS[1][1].map(byId)), s, { small: true })}${ad(BANNERS[0])}${street(SECTIONS[2][0], sorted(SECTIONS[2][1].map(byId)), s, { small: true, n: 2 })}${street(SECTIONS[3][0], sorted(SECTIONS[3][1].map(byId)), s, { small: true })}${ad(BANNERS[2])}`;
    return `${topBar(s)}${orderLine(x)}${signs}${street(cat ? cat[0] : SECTIONS[0][0], main, s, { ride: true, n: cat ? null : 0 })}<div class="after">${rest}</div>`;
  },
  ready(x) {
    const rail = x.$('.street.ride .shops');
    const rider = x.$('.rider');
    const road = x.$('.street.ride .road i');
    const back = x.$('.street.ride .back');
    let stop;
    /* He rides while the street passes, and stands when it stops. */
    rail.addEventListener('scroll', () => {
      const at = Math.abs(rail.scrollLeft);
      road.style.transform = `translateX(${at % 48}px)`;
      back.style.transform = `translateX(${Math.min(60, at * 0.12)}px)`;
      rider.classList.add('go');
      clearTimeout(stop);
      stop = setTimeout(() => rider.classList.remove('go'), 180);
    });
  },
  /* The street changes while he rides along it. */
  choose(x, n) {
    const block = x.$('.street.ride');
    const old = block.cloneNode(true);
    const signs = Math.abs(x.$('.signs').scrollLeft);
    x.s.cat = n;
    x.fresh0();
    x.$('.signs').scrollLeft = -signs;
    const now = x.$('.street.ride');
    old.inert = true;
    old.classList.add('was');
    old.querySelector('.rider').remove();
    now.append(old);
    const rider = now.querySelector('.rider');
    const [a, b, l] = [now.querySelector('.shops'), old.querySelector('.shops'), now.querySelector('.plate')];
    const after = x.$('.after');
    rider.classList.add('go');
    x.m.go('street', { from: 0, to: 1, spring: 'soft', put: (p) => {
      a.style.transform = `translateX(${-(1 - p) * x.w}px)`;
      b.style.transform = `translateX(${p * x.w}px)`;
      old.querySelector('.plate').style.opacity = clamp(1 - p * 2.5);
      l.style.opacity = clamp(p * 2 - 1);
      after.style.opacity = clamp(p * 2 - 1);
      now.querySelector('.road i').style.transform = `translateX(${(p * 480) % 48}px)`;
    }, done: () => (old.remove(), rider.classList.remove('go'), (a.style.transform = '')) });
  },
};

/* ---- 2. One picture fills the screen ---- */
const FEED = {
  list(x) {
    const s = x.s;
    const cat = s.cat === null ? null : CATS[s.cat][0];
    const l = sorted(R.filter((r) => !cat || r.c.includes(cat))).map((r) => ({ r, tag: SECTIONS.find(([, ids]) => ids.includes(r.id))?.[0] || 'يوصل إليك' }));
    if (!cat && s.user) l.unshift({ again: AGAIN[0], r: byId(AGAIN[0].id), tag: 'اطلب مرة أخرى' });
    if (!cat) l.splice(3, 0, { ad: BANNERS[1], r: byId(BANNERS[1][0]), tag: 'عرض اليوم' });
    return l;
  },
  html(x) {
    const s = x.s;
    const l = FEED.list(x);
    const chips = `<div class="rail pl0" role="group" aria-label="التصنيفات"><button class="cp0" data-a="cat" data-n="" aria-pressed="${s.cat === null}">الكل</button>${CATS.map(([n, k], i) => `<button class="cp0" data-a="cat" data-n="${i}" aria-pressed="${s.cat === i}"><img src="${food(k)}" alt="">${n}</button>`).join('')}</div>`;
    const page = ({ r, tag, again, ad }, i) => {
      const st = stateOf(r, s);
      const next = l[i + 1];
      const title = ad ? ad[1] : r.n;
      const act = again ? (s.again === 0 ? btn('b2', 'cart', 'في السلة', { icon: 'check' }) : btn('b1', 'again', `أعد الطلب ${money(again.v)}`, { more: 'data-n="0"' })) : `<button class="b1 wide" data-a="see" data-i="${i}"><span class="tx"><span>${st?.startsWith('مغلق') ? 'تصفّح القائمة' : 'افتح القائمة'}</span></span></button>`;
      return `<section class="fp${shutOf(r, s)}" data-i="${i}" style="${tint(r.t)}" aria-label="${title}"><button class="open pict wide" data-a="rest" data-id="${r.id}" aria-label="${r.n}">${cover(r)}</button><div class="pn"><div class="t1"><span class="tg">${tag}</span><span class="of1">${i + 1} من ${l.length}</span></div><div class="t2"><h2>${title}</h2>${ad ? '' : rating(r)}</div><p class="ell">${ad ? ad[2] : again ? again.t : r.c}</p>${badge(r, s) || facts(r)}<div class="t3">${act}${again || ad ? '' : heart(r, s)}</div><button class="nx" data-a="next" data-i="${next ? i + 1 : 0}">${ic(next ? 'chevronDown' : 'refresh', 18)}<span class="ell">${next ? `التالي: ${next.ad ? next.ad[1] : next.r.n}` : 'عد إلى الأول'}</span></button></div></section>`;
    };
    return `<div class="over">${topBar(s)}${chips}${orderLine(x)}</div>${l.map(page).join('')}`;
  },
  ready(x) {
    const top = x.$('.over').offsetHeight;
    x.el.style.setProperty('--over', `${top}px`);
  },
  scroll(x) {
    const y = x.$('.scroll').scrollTop;
    for (const p of x.el.querySelectorAll('.fp')) {
      const d = (y - p.offsetTop) / x.h;
      if (Math.abs(d) > 1.2) continue;
      /* The picture lags behind its page: depth, from the finger alone. */
      p.querySelector('.cv').style.transform = LIVE.calm ? '' : `translateY(${d * x.h * 0.28}px)`;
    }
  },
  choose(x, n) {
    const left = x.$('.pl0').scrollLeft;
    const old = x.$('.body').cloneNode(true);
    const y = x.$('.scroll').scrollTop;
    x.s.cat = n;
    x.$('.scroll').scrollTop = 0;
    x.fresh0();
    x.$('.pl0').scrollLeft = left;
    old.className = 'was2';
    old.inert = true;
    old.style.top = `${-y}px`;
    old.querySelector('.over').remove();
    x.$('.body').append(old);
    x.m.go('feed', { from: 0, to: 1, ms: 320, put: (p) => (old.style.opacity = 1 - p), done: () => old.remove() });
  },
};

/* ---- 3. Finish the sentence ---- */
const min = (r) => +r.e.split('–')[0];
const BY = [['أقرب مطعم', () => 0], ['أسرع مطعم', (a, b) => min(a) - min(b)], ['أعلى مطعم تقييماً', (a, b) => (b.r || 0) - (a.r || 0)], ['مطعم جديد', () => 0, (r) => !r.r]];
const FEE = [['بأي سعر', () => true], ['مجاني', (r) => !r.f]];
const SAY = {
  found(x) {
    const q = x.q3;
    const [, by, only] = BY[q.by];
    return R.filter((r) => (q.c === null || r.c.includes(CATS[q.c][0])) && FEE[q.f][1](r) && (!only || only(r))).sort((a, b) => rank(a) - rank(b) || by(a, b));
  },
  words: (q) => ({ c: q.c === null ? 'أي شيء' : CATS[q.c][0], by: BY[q.by][0], f: FEE[q.f][0] }),
  options(q) {
    const o = (v, t, on, k) => `<button class="op" data-a="put" data-v="${v}" aria-pressed="${on}">${k ? `<img src="${food(k)}" alt="">` : ''}${t}</button>`;
    return { c: o('', 'أي شيء', q.c === null) + CATS.map(([n, k], i) => o(i, n, q.c === i, k)).join(''), by: BY.map(([n], i) => o(i, n, q.by === i)).join(''), f: FEE.map(([n], i) => o(i, n, q.f === i)).join('') }[q.open] || '';
  },
  answer(x) {
    const s = x.s;
    const l = SAY.found(x);
    if (!l.length) return `<div class="ans no"><img src="${FOX['no-results']}" alt=""><div><b>لم أجد مطعماً هكذا الآن</b><p>خفّف شرطاً واحداً وسأبحث من جديد.</p></div>${btn('b2', 'loose', 'أي سعر، وأقرب مطعم')}</div>`;
    const i = x.q3.i % l.length;
    const r = l[i];
    const why = `${['الأقرب إليك', 'الأسرع وصولاً', 'الأعلى تقييماً', 'انضم حديثاً'][x.q3.by]}${r.f ? '' : ' وتوصيله مجاني'}`;
    return `<div class="ans${shutOf(r, s)}"><button class="open wide" data-a="rest" data-id="${r.id}">${cover(r)}<span class="tx3"><span class="why">${i ? 'اقتراح آخر' : why}</span><span class="t2"><b class="ell">${r.n}</b>${rating(r)}</span><span class="cs ell">${r.c}</span>${badge(r, s) || facts(r)}</span></button>${heart(r, s)}<div class="t3"><button class="b1 wide" data-a="seeAns"><span class="tx"><span>${rank(r) === 2 || s.shut ? 'تصفّح القائمة' : 'افتح القائمة'}</span></span></button>${l.length > 1 ? btn('b2', 'other', 'غيره', { icon: 'refresh' }) : ''}</div></div>`;
  },
  more(x) {
    const l = SAY.found(x);
    if (l.length < 2) return '';
    const i = x.q3.i % l.length;
    const n = l.length - 1;
    return `<div class="sx"><div><h3>${n === 1 ? 'وأيضاً هذا المطعم' : n === 2 ? 'وأيضاً هذان المطعمان' : `وأيضاً ${n} مطاعم`}</h3></div></div>${l.filter((_, k) => k !== i).map((r) => x.rowHtml(r)).join('')}`;
  },
  html(x) {
    const s = x.s;
    const q = (x.q3 ??= { c: 0, by: 0, f: 0, open: null, i: 0 });
    const w = SAY.words(q);
    const blank = (k, before) => `<span class="ph3">${before} <button class="bk" data-a="blank" data-k="${k}" aria-expanded="${q.open === k}"><span class="sw"><i>${w[k]}</i></span>${ic('chevronDown', 18)}</button></span>`;
    const ads = `<div class="rail ad3">${BANNERS.map(([id, a, b, k, t]) => `<button class="open bill wide" data-a="rest" data-id="${id}" style="${tint(t)}"><span class="g"><b>${a}</b><span>${b}</span></span><img src="${food(k)}" alt=""></button>`).join('')}</div>`;
    return `${topBar(s)}${orderLine(x)}<div class="say">${blank('c', 'أشتهي')}${blank('by', 'من')}${blank('f', 'والتوصيل')}<img class="who3" src="${FOX[s.shut ? 'asleep' : x.hour]}" alt=""></div><div class="tray${q.open ? ' on' : ''}"><div><div class="rail ops">${SAY.options(q)}</div></div></div><div class="abox">${SAY.answer(x)}</div>${usual(x)}<div class="more">${SAY.more(x)}</div>${ads}`;
  },
  ready() {},
  change(x, key, before) {
    const q = x.q3;
    const w = SAY.words(q)[key];
    if (key && before !== w) {
      const box = x.$(`.bk[data-k="${key}"] .sw`);
      const from = box.offsetWidth;
      x.swap(box, `<i>${w}</i>`, 'word');
      const to = box.lastChild.offsetWidth;
      x.m.go('wide', { from, to, spring: 'soft', eps: 0.3, put: (v) => (box.style.width = `${v}px`), done: () => (box.style.width = '') });
    }
    const a = x.$('.abox');
    [...a.children].slice(0, -1).forEach((c) => c.remove());
    const old = a.lastElementChild;
    a.insertAdjacentHTML('beforeend', SAY.answer(x));
    const now = a.lastElementChild;
    old.classList.add('was3');
    old.inert = true;
    const h0 = old.offsetHeight;
    const h1 = now.offsetHeight;
    x.m.go('ans', { from: 0, to: 1, spring: 'soft', put: (p) => {
      a.style.height = `${lerp(h0, h1, p)}px`;
      old.style.cssText = `opacity:${clamp(1 - p * 2)};transform:translateX(${p * 60}px)`;
      now.style.cssText = `opacity:${clamp(p * 2 - 0.4)};transform:translateX(${-(1 - p) * 90}px)`;
    }, done: () => (old.remove(), now.removeAttribute('style'), a.removeAttribute('style')) });
    x.$('.more').innerHTML = SAY.more(x);
    x.html = x.homeHtml();
    x.say(now.textContent.trim().slice(0, 80));
  },
  open(x, k) {
    const q = x.q3;
    const same = q.open === k;
    q.open = same ? null : k;
    if (!same) {
      x.$('.ops').innerHTML = SAY.options(q);
      x.$('.ops').scrollLeft = 0;
      const on = x.$('.op[aria-pressed="true"]');
      if (on) x.$('.ops').scrollLeft = Math.min(0, on.offsetLeft + on.offsetWidth - x.w + 60);
    }
    x.$('.tray').classList.toggle('on', !!q.open);
    x.el.querySelectorAll('.bk').forEach((b) => b.setAttribute('aria-expanded', b.dataset.k === q.open));
    x.html = x.homeHtml();
  },
};
const DIR = { street: STREET, feed: FEED, say: SAY };

class Alt extends Screen {
  get dir() {
    return DIR[this.look.dir];
  }
  homeHtml() {
    return this.dir.html(this);
  }
  draw(move) {
    this.navH = this.h - this.$('.nav').offsetTop;
    const first = !this.once;
    if (first) {
      this.once = true;
      this.H = 0;
      this.el.classList.add('alt', `d-${this.look.dir}`);
      this.el.style.setProperty('--top', `${this.base}px`);
      this.el.style.setProperty('--navh', `${this.navH}px`);
      this.$('.scroll').before(this.$('.wait'));
    }
    if (this.html !== this.homeHtml()) this.fresh0();
    this.bars(move && !first);
    if (first) this.ink(false);
    this.$('.body').style.paddingBottom = this.look.dir === 'feed' ? '0' : `${this.navH + 20 + (this.s.order || this.s.cart ? this.barH + 14 : 0)}px`;
    this.el.classList.toggle('low', !!this.s.cart);
    this.mask();
  }
  fresh0() {
    const b = this.$('.body');
    const keep = ['.signs', '.pl0', '.street.ride .shops'].map((q) => [q, this.$(q)?.scrollLeft]);
    b.innerHTML = this.homeHtml();
    b.className = 'body';
    this.html = this.homeHtml();
    for (const [q, x] of keep) if (x && this.$(q)) this.$(q).scrollLeft = x;
    this.dir.ready(this);
  }
  place() {
    this.el.style.setProperty('--pull', `${this.pull}px`);
    this.$('.scroll').style.transform = this.pull ? `translateY(${this.pull}px)` : '';
  }
  mask() {
    this.dir.scroll?.(this);
    if (this.look.dir !== 'feed') this.$('.mask').style.opacity = clamp((this.$('.scroll').scrollTop - 20) / 30);
    this.bar(!this.still);
  }
  bar(move) {
    const c = this.$('.ocw');
    const gone = c && !c.closest('.over') && c.offsetTop + c.offsetHeight < this.$('.scroll').scrollTop + this.top;
    const want = this.s.order && (gone || this.tab === 1) ? 1 : 0;
    if (want === this.want) return;
    this.want = want;
    const put = (x) => ((this.P = x), this.placeBars());
    if (move) this.m.go('bar', { from: this.P, to: want, spring: 'soft', put });
    else (this.m.items.delete('bar'), put(want));
  }
  pips() {}
  hold() {}
  auto() {}
  choose(n) {
    if (n === this.s.cat || this.look.dir === 'say') return;
    this.dir.choose(this, n);
  }
  again(b) {
    if (b.classList.contains('busy')) return;
    b.classList.add('busy');
    this.m.after(this.wait ?? 800, () => {
      this.s.again = 0;
      b.outerHTML = btn('b2', 'cart', 'في السلة', { icon: 'check' });
      this.html = this.homeHtml();
      this.set({ cart: { n: AGAIN[0].n, v: AGAIN[0].v, from: byId(AGAIN[0].id).n } });
      this.say('أُضيفت أصناف طلبك إلى السلة');
    });
  }
  glide(y) {
    const sc = this.$('.scroll');
    sc.style.scrollSnapType = 'none';
    this.m.go('glide', { from: sc.scrollTop, to: y, spring: 'sheet', eps: 0.4, put: (v) => (sc.scrollTop = v), done: () => (sc.style.scrollSnapType = '') });
  }
  press(b) {
    const a = b.dataset.a;
    const q = this.q3;
    const act = {
      next: () => this.glide(+b.dataset.i * this.h),
      see: () => super.press(b.closest('.fp').querySelector('.pict')),
      seeAns: () => super.press(b.closest('.ans').querySelector('.open')),
      blank: () => SAY.open(this, b.dataset.k),
      other: () => (q.i++, SAY.change(this, 'c', SAY.words(q).c)),
      loose: () => {
        Object.assign(q, { by: 0, f: 0, i: 0, open: null });
        this.fresh0();
      },
      put: () => {
        const k = q.open;
        const was = SAY.words(q)[k];
        q[k] = b.dataset.v === '' ? null : +b.dataset.v;
        q.i = 0;
        q.open = null;
        this.$('.tray').classList.remove('on');
        this.el.querySelectorAll('.bk').forEach((e) => e.setAttribute('aria-expanded', 'false'));
        SAY.change(this, k, was);
      },
    }[a];
    if (act) act();
    else super.press(b);
  }
  listen() {
    super.listen();
    const sc = this.$('.scroll');
    let at = null;
    /* A mouse pulls the picture; let go, the nearest one takes the screen. */
    this.el.addEventListener('mousedown', (e) => this.look.dir === 'feed' && e.target.closest('.scroll') && ((at = sc.scrollTop), (sc.style.scrollSnapType = 'none')));
    addEventListener('mouseup', () => {
      if (at === null) return;
      const d = sc.scrollTop - at;
      const page = Math.round(at / this.h) + (Math.abs(d) > 50 ? Math.sign(d) : 0);
      at = null;
      if (Math.abs(d) > 2) this.glide(clamp(page, 0, this.el.querySelectorAll('.fp').length - 1) * this.h);
      else sc.style.scrollSnapType = '';
    });
  }
}
