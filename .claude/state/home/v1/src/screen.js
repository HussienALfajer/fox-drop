/* The live home screen: what it shows is `this.s`; every movement goes through one clock. */
/* global Motion, LIVE, lerp, clamp, ic, food, R, byId, CATS, SECTIONS, BANNERS, STATUS, FOX, MARK, CITY, mapSvg, document */
const BASE = { bare: false, view: 'home', user: false, cart: null, order: null, many: 0, warns: [], label: 'حي المحطة', off: false, voteBad: false };
const STATES = {
  first: { view: 'first', label: null },
  locating: { view: 'first', label: null, busy: true },
  denied: { view: 'denied', label: null },
  service: { view: 'service', label: null },
  failed: { view: 'failed', label: null },
  server: { view: 'server', label: null },
  outside: { view: 'outside', label: 'موقعك الحالي' },
  voteBad: { view: 'outside', label: 'موقعك الحالي', voteBad: true },
  voted: { view: 'outside', label: 'موقعك الحالي', voted: true },
  outsideUser: { view: 'outside', label: 'موقعك الحالي', user: true },
  outsideNew: { view: 'outside', label: 'موقعك الحالي', user: true, bare: true },
  reload: { view: 'reload', label: 'البيت، حي المحطة', user: true },
  norest: { view: 'norest', label: 'حي الصناعة' },
  home: {},
  user: { user: true, label: 'البيت، حي المحطة' },
  loading: { loading: true },
  cart: { cart: { n: 2, v: 145 } },
  order: { user: true, label: 'البيت، حي المحطة', order: 1 },
  both: { user: true, label: 'البيت، حي المحطة', order: 1, cart: { n: 2, v: 145 } },
  many: { user: true, label: 'البيت، حي المحطة', order: 1, many: 2 },
  stop: { warns: ['stop'] },
  dues: { user: true, label: 'البيت، حي المحطة', warns: ['dues'] },
  hours: { warns: ['hours'] },
  terms: { user: true, label: 'البيت، حي المحطة', warns: ['terms'] },
  offline: { warns: ['net'], off: true },
  warns: { user: true, label: 'البيت، حي المحطة', warns: ['stop', 'dues', 'hours', 'terms', 'net'] },
  shut: { shut: true },
};
const TABS = [['home', 'الرئيسية'], ['search', 'البحث'], ['orders', 'طلباتي'], ['user', 'حسابي']];
const DOTS = '<span class="dots" aria-hidden="true"><i></i><i></i><i></i></span>';
const LATER = '<span class="later">مثال: هذه الشاشة تُرسم وحدها لاحقاً</span>';
const money = (v) => `<bdi class="mny"><span>${v}</span><span>₺</span></bdi>`;
const live = (v) => `<bdi class="mny"><span class="num" data-v="" data-to="${v}"></span><span>₺</span></bdi>`;
const btn = (kind, act, label, { icon, busy, more = '' } = {}) => `<button class="${kind} wide${busy ? ' busy' : ''}" data-a="${act}" ${busy ? 'aria-busy="true"' : ''} ${more}><span class="tx">${icon ? ic(icon, 18) : ''}<span>${label}</span></span>${DOTS}</button>`;
const tint = (t) => `background:var(--color-tint-${t})`;
const cover = (r) => `<span class="cv" style="${tint(r.t)}">${r.a ? `<img src="${food(r.a)}" alt=""><img src="${food(r.a)}" alt=""><img src="${food(r.a)}" alt="">` : `<span class="no"><img src="${MARK}" alt=""></span>`}</span>`;
const logo = (r, sh = true) => `<span class="lg" ${sh ? 'data-sh="logo"' : ''} style="${tint(r.t)}">${r.a ? `<img src="${food(r.a)}" alt="">` : `<img class="mk" src="${MARK}" alt="">`}</span>`;
const rating = (r) => `<span class="rt">${r.r ? `${ic('star', 18)}<bdi>${r.r}</bdi>` : 'جديد'}</span>`;
const heart = (r, s) => `<button class="ht" data-a="heart" data-id="${r.id}" aria-pressed="${s.loves.has(r.id)}" aria-label="${s.loves.has(r.id) ? 'إزالة من المفضلة' : 'أضف إلى المفضلة'}: ${r.n}"><span class="hh">${ic('heart')}<i style="${s.loves.has(r.id) ? '' : 'transform:scale(0);opacity:0'}">${ic('heart', 24, true)}</i></span></button>`;
const meta = (r) => `<span class="mt"><span><bdi dir="ltr">${r.e}</bdi> د</span><span class="dot"></span>${r.f ? `<span>توصيل ${money(r.f)}</span>` : '<span class="ok">توصيل مجاني</span>'}</span>`;
const stateOf = (r, s) => (s.shut ? 'مغلق — يفتح غداً 9:00 ص' : r.s);
const badge = (r, s) => (stateOf(r, s) ? `<span class="bd">${ic('clock', 18)}${stateOf(r, s)}</span>` : '');
const shutOf = (r, s) => (r.shut || s.shut ? ' shut' : '');

class Screen {
  constructor(host, { theme = 'day', small = false, big = false, state = 'home', still = false, hour } = {}) {
    Object.assign(this, { host, small, big, still, theme, layers: [], loves: new Set(['zawya']), tab: 0, pull: 0, status: 1, ok: true, found: 'home' });
    this.hour = hour || (theme === 'night' ? 'night' : 'noon');
    this.m = new Motion(!still);
    const el = document.createElement('div');
    el.className = `ph${small ? ' sm' : ''}${big ? ' big' : ''}${still ? ' still' : ''}`;
    el.dataset.theme = theme;
    el.dir = 'rtl';
    el.lang = 'ar';
    this.el = el;
    this.w = small ? 360 : 390;
    this.h = small ? 640 : 844;
    host.append(el);
    const star = (x, y, r) => `<i class="st" style="left:${x}px;top:${y}px;width:${r * 2}px;height:${r * 2}px"></i>`;
    el.innerHTML = `<div class="scroll"><div class="sky"><div class="under"><i class="cl a"></i><i class="cl b"></i>${star(30, 80, 2)}${star(70, 176, 1.5)}${star(118, 48, 1.5)}${star(330, 136, 2)}${star(360, 200, 1.5)}${star(300, 60, 1.5)}<i class="sun"></i>${CITY}<div class="fig"></div></div><button class="loc" data-a="place"></button><div class="wait"><span class="dots on"><i></i><i></i><i></i></span></div></div><div class="body"></div></div>
      <div class="mask"></div><div class="tabs"></div><div class="bars"></div><nav class="nav" aria-label="التنقل"><span class="ink"></span>${TABS.map(([i, t], n) => `<button data-a="tab" data-n="${n}"><span class="i">${ic(i)}${ic(i, 24, true)}</span><span>${t}</span></button>`).join('')}</nav><div class="stack"></div><div class="sr" role="status"></div><div class="cut"></div>`;
    this.$ = (q) => el.querySelector(q);
    if (still) el.inert = true;
    else this.listen();
    this.fit(this.w);
    this.jump(state);
  }
  fit(w) {
    this.k = w / this.w;
    this.host.style.cssText = `width:${w}px;height:${this.h * this.k}px`;
    this.el.style.transform = `scale(${this.k})`;
  }
  say(t) {
    this.$('.sr').textContent = t;
  }
  rect(e) {
    const p = this.el.getBoundingClientRect();
    const b = e.getBoundingClientRect();
    return { x: (b.left - p.left) / this.k, y: (b.top - p.top) / this.k, w: b.width / this.k, h: b.height / this.k };
  }

  /* ---- what is shown ---- */
  jump(name) {
    this.go(name, false);
  }
  go(name, move = true) {
    this.name = name;
    for (const l of [...this.layers]) l.end();
    this.set({ ...BASE, voted: false, busy: false, loading: false, shut: false, ...STATES[name] }, move);
    if (this.tab) this.toTab(0, move);
  }
  set(patch, move = true) {
    this.s = { ...(this.s || {}), ...patch };
    this.s.loves = this.s.user ? this.loves : new Set();
    this.draw(move);
  }
  get ask() {
    return this.s.view !== 'home';
  }
  scene() {
    const s = this.s;
    if (s.view === 'home') {
      if (s.warns.includes('stop')) return 'emergency-stop';
      if (s.warns.includes('dues')) return 'code-attempts-spent';
      if (s.off) return 'offline';
      return s.shut || s.warns.includes('hours') ? 'asleep' : this.hour;
    }
    return { first: 'locate', denied: 'location-off', service: 'location-off', failed: 'location-off', server: 'offline', reload: 'offline', outside: s.voted ? 'zone-voted' : 'outside-zone', norest: 'no-restaurants' }[s.view];
  }
  draw(move) {
    const s = this.s;
    this.navH = this.$('.nav').offsetHeight;
    const body = this.$('.body');
    const html = this.ask ? this.askHtml() : this.homeHtml();
    if (this.html !== html) {
      this.html = html;
      const top = this.$('.scroll');
      if (this.wasAsk !== this.ask || this.ask) top.scrollTop = 0;
      const gone = move && this.h1 ? body.cloneNode(true) : null;
      body.innerHTML = html;
      this.h1 = true;
      body.className = `body${this.ask ? ' ask' : ''}`;
      this.pips();
      if (gone) {
        gone.classList.add('gone');
        gone.inert = true;
        body.append(gone);
      }
      if (move) this.m.go('body', { from: 0, to: 1, ms: 320, put: (x) => (body.style.setProperty('--in', x), [...body.children].forEach((c) => (c.style.opacity = c.classList.contains('gone') ? clamp(1 - x * 2.500) : clamp(x * 1.600 - 0.600)))), done: () => body.querySelector('.gone')?.remove() });
      else for (const c of body.children) c.style.opacity = '';
    }
    this.$('.scroll').style.overflowY = this.ask ? 'hidden' : 'auto';
    const loc = this.$('.loc');
    loc.style.display = '';
    loc.style.visibility = s.label ? '' : 'hidden';
    if (s.label && this.label !== s.label) {
      const inner = `${ic('pin')}<span class="g"><small>التوصيل إلى</small><b class="sw"><i class="ell">${s.label}</i></b></span>${ic('chevronDown', 18)}`;
      if (this.label && move) this.swap(loc.querySelector('.sw'), `<i class="ell">${s.label}</i>`);
      else loc.innerHTML = inner;
      loc.setAttribute('aria-label', `التوصيل إلى ${s.label}. تغيير المكان`);
      this.label = s.label;
    }
    const lc = this.$('.body > .lc');
    const H = this.ask ? Math.max(this.small ? 150 : 200, this.h - this.navH - (lc?.offsetHeight || 300)) : (this.small ? 100 : 150) + (this.big ? 14 : 0);
    const first = this.H === undefined;
    const go = (key, to) => {
      if (!move || first) {
        this.m.items.delete(key);
        this[key] = to;
      } else if (this[key] !== to || this.m.running(key)) this.m.go(key, { from: this[key], to, spring: 'sheet', eps: key === 'H' ? 0.3 : 0.001, put: (x) => ((this[key] = x), this.place()) });
    };
    go('H', H);
    go('Q', this.ask ? 0 : 1);
    this.fox(this.scene(), move && !first);
    this.place();
    this.bars(move && !first);
    this.wasAsk = this.ask;
    if (first) this.ink(false);
    body.style.paddingBottom = `${this.navH + 20 + (s.order || s.cart ? this.$('.bars').offsetHeight + 4 : 0)}px`;
  }
  place() {
    const H = this.H + this.pull;
    const q = this.Q;
    const top = this.small ? 30 : 54;
    const sky = this.$('.sky');
    sky.style.height = `${H}px`;
    const room = H - top - (this.s.label ? this.$('.loc').offsetHeight - 6 : -8);
    const alone = Math.min(this.small ? 230 : 310, room);
    const small = (this.small ? 78 : 112) + this.pull * 0.3;
    const size = Math.max(0, lerp(alone, small, q));
    const x = lerp((this.w - size) / 2, 14, q);
    const fig = this.$('.fig');
    fig.style.cssText = `width:${size}px;height:${size}px;transform:translate(${x}px,0)`;
    const sun = size * 0.94;
    this.$('.sun').style.cssText = `width:${sun}px;height:${sun}px;transform:translateX(${x + (size - sun) / 2}px);bottom:${26 + size * 0.1}px`;
    for (const c of this.el.querySelectorAll('.under > .cl, .under > .st')) c.style.visibility = q > 0.5 && parseFloat(getComputedStyle(c).top) > top + 40 ? 'hidden' : '';
    this.mask();
  }
  mask() {
    const y = this.$('.scroll').scrollTop - (this.H - (this.small ? 30 : 54) - 20);
    this.$('.mask').style.opacity = this.ask ? 0 : clamp(y / 20);
    const f = this.$('.find');
    if (f) f.style.borderRadius = y > 10 ? '0' : '';
  }
  /* He is one whole drawing: the old one sinks under the card, the new one rises. */
  fox(name, move) {
    if (this.foxName === name) return;
    this.foxName = name;
    const fig = this.$('.fig');
    this.m.drop('fox');
    while (fig.children.length > 1) fig.firstChild.remove();
    const old = fig.firstChild;
    const img = document.createElement('img');
    img.alt = '';
    img.src = FOX[name];
    img.dataset.fox = name;
    fig.append(img);
    if (!move) return old?.remove();
    if (old) this.m.go('fox-out', { from: 0, to: 1, ms: 180, put: (x) => (old.style.transform = `translateY(${x * 104}%)`), done: () => old.remove() });
    img.style.transform = 'translateY(104%)';
    this.m.go('fox-in', { from: 0, to: 1, spring: 'soft', put: (x) => (img.style.transform = `translateY(${(1 - x) * 104}%)`) });
  }
  askHtml() {
    const s = this.s;
    const own = s.user && !s.bare;
    const map = own ? btn('b2', 'place', 'اختر من عناوينك', { icon: 'pin' }) : btn('b2', 'map', 'اختر على الخريطة', { icon: 'pin' });
    const or = s.user || s.view === 'server' ? '' : `<div class="or"><span>${s.view === 'first' ? 'لديك حساب؟' : 'لديك عنوان محفوظ في حسابك؟'}</span><button class="b3" data-a="sign">تسجيل الدخول</button></div>`;
    const c = (title, sub, act, rest = map) => `<div class="lc"><h2>${title}</h2>${sub ? `<p class="sub">${sub}</p>` : ''}${act}${rest}${or}</div>`;
    const here = (label = 'استخدم موقعي الحالي', icon = 'locate') => btn('b1', 'here', label, { icon, busy: s.busy });
    switch (s.view) {
      case 'first': return c('أين نوصل طلبك؟', 'لنعرض لك المطاعم التي توصل إليك.', here());
      case 'denied': return c('لم تسمح للتطبيق بمعرفة موقعك', 'لا مشكلة، اختر مكان التوصيل على الخريطة.', btn('b1', 'map', 'اختر على الخريطة', { icon: 'pin' }), btn('b2', 'here', 'إعادة المحاولة', { icon: 'refresh', busy: s.busy }));
      case 'service': return c('خدمة الموقع متوقفة', 'شغّلها بالزر أدناه، أو اختر مكان التوصيل على الخريطة.', here('تشغيل خدمة الموقع'));
      case 'failed': return c('تعذّر تحديد موقعك الآن', 'قد تكون الإشارة ضعيفة داخل المبنى. اقترب من نافذة وحاول مرة أخرى، أو اختر على الخريطة.', here('إعادة المحاولة', 'refresh'));
      case 'server': return c('تعذّر الاتصال بالخادم', 'تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.', here('إعادة المحاولة', 'refresh'), '');
      case 'reload': return c('تعذّر تحميل المطاعم', 'عنوانك محفوظ. تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.', btn('b1', 'reload', 'إعادة المحاولة', { icon: 'refresh', busy: s.busy }), '');
      case 'norest': return c('لا توجد مطاعم توصل إلى موقعك حالياً', s.user ? 'جرّب عنواناً آخر من عناوينك.' : 'جرّب مكاناً آخر قريباً منك.', btn('b1', own ? 'place' : 'map', own ? 'اختر من عناوينك' : 'اختر على الخريطة', { icon: 'pin' }), '');
      default: {
        const vote = s.voted ? `<div class="thx" role="status">${ic('check')}<span>شكراً، سنخبرك عندما نصل إلى منطقتك</span></div>` : btn(own ? 'b2' : 'b1', 'vote', 'صوّت لمنطقتك', { busy: s.voting });
        const bad = s.voteBad ? `<p class="note" role="alert">${ic('alert', 18)}<span>لم يصل صوتك. تأكد من اتصالك وحاول مرة أخرى.</span></p>` : '';
        const act = `<div class="act">${vote}</div>${bad}`;
        const why = 'لا نوصل إلى هذا المكان بعد. صوتك يساعدنا أن نعرف أين نصل أولاً.';
        return own ? c('قريباً في منطقتك', why, btn('b1', 'place', 'اختر من عناوينك', { icon: 'pin' }), act) : c('قريباً في منطقتك', why, act);
      }
    }
  }
  homeHtml() {
    const s = this.s;
    const find = `<div class="find"><button class="wide" data-a="search">${ic('search')}<span>ابحث عن مطعم أو صنف</span></button></div>`;
    if (s.loading) {
      const b = (w, h, r = 8) => `<div class="sk" style="width:${w};height:${h}px;border-radius:${r}px"></div>`;
      return `${find}<div aria-label="جارٍ التحميل"><div style="padding:8px 16px 0">${b('100%', this.small ? 84 : 122, 24)}</div><div class="rail" style="padding-top:24px">${b('72px', 72, 24).repeat(5)}</div><div class="sec" style="padding-inline:16px">${b('130px', 26)}<div style="display:flex;gap:12px;overflow:hidden;margin-top:14px">${`<div style="flex:none;width:248px;display:grid;gap:8px">${b('100%', 124, 24)}${b('150px', 18)}${b('110px', 14)}</div>`.repeat(2)}</div></div></div>`;
    }
    const W = {
      stop: `<div class="wn warn" role="alert">${ic('alert', 18)}<span>توقفنا مؤقتاً بسبب العاصفة. تصفّح الآن، واطلب حين نعود.</span></div>`,
      dues: `<div class="wn bad">${ic('alert', 18)}<span>عليك ${money(120)} لـ FOX DROP. ادفعه في المكتب ليُفك الحظر تلقائياً.<button class="b3" data-a="office">موقع المكتب وساعاته</button></span></div>`,
      hours: `<div class="wn info">${ic('clock', 18)}<span>FOX DROP يستقبل الطلبات من الساعة 9:00 ص</span></div>`,
      terms: `<div class="wn info">${ic('edit', 18)}<span>وافق على الشروط الجديدة لتتمكن من الطلب<button class="b3" data-a="terms">عرض الشروط</button></span></div>`,
      net: `<div class="wn calm">${ic('alert', 18)}<span>لا يوجد اتصال بالإنترنت</span></div>`,
    };
    const warns = s.warns.length ? `<div class="warns">${s.warns.map((w) => W[w]).join('')}</div>` : '';
    const order = (ids) => [...ids].map(byId).sort((a, b) => (a.shut ? 2 : a.s ? 1 : 0) - (b.shut ? 2 : b.s ? 1 : 0));
    const card = (r) => `<div class="cd${shutOf(r, s)}" data-id="${r.id}"><button class="open wide" data-a="rest" data-id="${r.id}"><span style="position:relative;display:block">${cover(r)}${badge(r, s)}</span><span class="un">${logo(r)}<span class="g"><span class="tt"><b class="ell">${r.n}</b>${rating(r)}</span><span class="cs ell">${r.c}</span></span></span>${meta(r)}</button>${heart(r, s)}</div>`;
    const row = (r) => `<div class="row${shutOf(r, s)}" data-id="${r.id}"><button class="open wide" data-a="rest" data-id="${r.id}">${logo(r)}<span class="g"><span class="tt"><b class="ell">${r.n}</b>${rating(r)}</span><span class="cs ell">${r.c}</span>${meta(r)}${badge(r, s)}</span></button>${heart(r, s)}</div>`;
    return `${find}${warns}<div style="padding-top:${warns ? 8 : 4}px"><div class="rail bns" role="group" aria-label="البانرات">${BANNERS.map(([id, a, b, k, t]) => `<button class="bn wide" data-a="rest" data-id="${id}" style="${tint(t)}" aria-label="${a}، ${b}"><b>${a}</b><span>${b}</span><img src="${food(k)}" alt=""></button>`).join('')}</div><div class="pips" aria-hidden="true">${BANNERS.map((_, i) => `<i class="${i ? '' : 'on'}"></i>`).join('')}</div></div>
      <div class="rail cats" style="padding-top:18px" role="group" aria-label="التصنيفات">${CATS.map(([n, k, t], i) => `<button class="cat" data-a="cat" data-n="${i}"><span style="${tint(t)}"><img src="${food(k)}" alt=""></span>${n}</button>`).join('')}</div>
      ${SECTIONS.map(([t, ids]) => `<section class="sec"><h3>${t}</h3><div class="rail">${order(ids).map(card).join('')}</div></section>`).join('')}
      <section class="sec"><h3 style="padding-bottom:4px">كل المطاعم</h3>${R.map(row).join('')}</section>`;
  }
  pips() {
    const r = this.$('.bns');
    if (!r) return;
    r.addEventListener('scroll', () => {
      const n = Math.round(Math.abs(r.scrollLeft) / (r.firstChild.offsetWidth + 12));
      [...this.$('.pips').children].forEach((p, i) => p.classList.toggle('on', i === n));
    });
  }

  /* ---- the bars ---- */
  bars(move) {
    const s = this.s;
    const box = this.$('.bars');
    box.style.bottom = `${this.navH + 10}px`;
    let od = box.querySelector('.od');
    const key = s.order ? (s.many ? 'many' : 'one') : '';
    if (od && od.dataset.key !== key) (od.remove(), (od = null));
    if (s.order && !od) {
      const r = byId('mashawi');
      box.insertAdjacentHTML('afterbegin', s.many ? `<button class="od wide" data-a="orders" data-key="many"><span class="many">${s.many}</span><span class="g"><b>طلباتك الجارية</b><small class="ell">بيت المشاوي، شاورما الزاوية</small></span>${ic('chevronLeft', 18)}</button>` : `<button class="od wide" data-a="order" data-key="one">${logo(r)}<span class="g"><small class="ell"><span class="pre">طلبك من </span>${r.n}</small><b class="sw"><i class="ell">${STATUS[this.status]}</i></b></span>${ic('chevronLeft', 18)}</button>`);
      od = box.firstChild;
      if (move) this.m.go('od', { from: 0, to: 1, spring: 'soft', put: (x) => (od.style.transform = `translateY(${(1 - x) * 90}px)`) });
    }
    let ct = box.querySelector('.ct');
    if (!s.cart) {
      ct?.remove();
      return;
    }
    const fresh = !ct;
    if (fresh) {
      box.insertAdjacentHTML('beforeend', `<div class="ct">${this.cartHtml(false)}</div>`);
      ct = box.lastChild;
    }
    const cart = ct.firstChild;
    cart.classList.toggle('tight', !!s.order);
    ct.style.width = s.order ? 'max-content' : '100%';
    ct.style.marginInlineStart = s.order ? '8px' : '';
    const full = ct.offsetWidth;
    if (fresh && move) this.m.go('ct', { from: 0, to: 1, spring: 'soft', put: (x) => ((ct.style.transform = `translateY(${(1 - x) * 90}px)`), s.order && (od.style.marginInlineEnd = `${-(full + 8) * (1 - clamp(x))}px`)) });
    this.nums(move && !fresh);
    /* No room for both in one line: the order goes above the cart. */
    box.classList.remove('pile');
    if (od && [...od.querySelectorAll('.ell')].some((t) => t.scrollWidth > t.clientWidth)) (box.classList.add('pile'), cart.classList.remove('tight'));
  }
  cartHtml(tight) {
    return `<button class="cart wide${tight ? ' tight' : ''}" data-a="cart" aria-label="السلة"><span class="q"><span class="n">${live(0).replace(/<bdi class="mny">|<span>₺<\/span><\/bdi>/g, '').replace('data-to="0"', 'data-c="n"')}</span><span class="w">السلة</span><span class="bag">${ic('bag', 24, true)}</span></span>${live(0).replace('data-to="0"', 'data-c="v"')}</button>`;
  }
  nums(move) {
    for (const e of this.el.querySelectorAll('.num[data-c]')) this.num(e, this.s.cart[e.dataset.c], move);
  }
  /* Each figure rolls in a place of fixed width: what stands beside it never moves. */
  num(el, v, move) {
    if (el.dataset.v === String(v)) return;
    el.dataset.v = v;
    const id = (el.numId ??= `num${(Screen.ids = (Screen.ids || 0) + 1)}`);
    const want = String(v);
    while (el.children.length < want.length) el.insertAdjacentHTML('afterbegin', `<span class="d"><span>${[...'0123456789'].map((d) => `<u>${d}</u>`).join('')}</span></span>`);
    while (el.children.length > want.length) el.firstChild.remove();
    [...el.children].forEach((d, i) => {
      const strip = d.firstChild;
      const to = +want[i];
      const from = strip.at ?? to;
      const put = (x) => ((strip.at = x), (strip.style.transform = `translateY(${-x * 10}%)`));
      if (move) this.m.go(`${id}-${want.length - i}`, { from, to, spring: 'sheet', put });
      else put(to);
    });
  }
  swap(box, html) {
    const old = box.lastChild;
    [...box.children].slice(0, -1).forEach((x) => x.remove());
    old.classList.add('out');
    box.insertAdjacentHTML('beforeend', html);
    const now = box.lastChild;
    this.m.go('swap', { from: 0, to: 1, ms: 320, put: (x) => ((old.style.opacity = clamp(1 - x * 2)), (old.style.transform = `translateY(${-10 * x}px)`), (now.style.opacity = clamp(x * 2 - 1)), (now.style.transform = `translateY(${10 * (1 - x)}px)`)), done: () => old.remove() });
  }
  nextStatus() {
    this.status = (this.status + 1) % STATUS.length;
    const b = this.$('.od .sw');
    if (b) this.swap(b, `<i class="ell">${STATUS[this.status]}</i>`);
    this.say(STATUS[this.status]);
  }

  /* ---- the tabs: the front edge leads, the back edge follows ---- */
  ink(move) {
    const bs = [...this.el.querySelectorAll('.nav button')];
    bs.forEach((b, i) => (b.classList.toggle('on', i === this.tab), b.setAttribute('aria-current', i === this.tab ? 'page' : 'false')));
    const b = bs[this.tab];
    const mid = b.offsetLeft + b.offsetWidth / 2;
    const to = { l: mid - 28, r: mid + 28 };
    const was = this.edge || to;
    this.edge ??= { ...to };
    const paint = () => {
      const { l, r } = this.edge;
      this.$('.ink').style.cssText = `width:${Math.max(20, r - l)}px;transform:translateX(${l}px)`;
      bs.forEach((x) => {
        const c = x.offsetLeft + x.offsetWidth / 2;
        const on = clamp((Math.min(r, c + 12) - Math.max(l, c - 12)) / 24);
        const [a, z] = x.querySelectorAll('svg');
        a.style.opacity = 1 - on;
        z.style.opacity = on;
      });
    };
    const left = to.l < was.l;
    for (const side of ['l', 'r']) {
      if (move) this.m.go(`ink-${side}`, { from: this.edge[side], to: to[side], spring: (side === 'l') === left ? 'lead' : 'trail', eps: 0.2, put: (x) => ((this.edge[side] = x), paint()) });
      else this.edge[side] = to[side];
    }
    paint();
  }
  toTab(n, move = true) {
    if (n === this.tab) {
      if (n === 0) this.$('.scroll').scrollTo({ top: 0, behavior: LIVE.calm ? 'auto' : 'smooth' });
      return;
    }
    this.tab = n;
    const box = this.$('.tabs');
    this.m.drop('tab');
    const old = box.lastChild;
    if (n) {
      box.insertAdjacentHTML('beforeend', `<div class="tab">${this.tabHtml(n)}</div>`);
      const now = box.lastChild;
      const put = (x) => (now.style.opacity = x);
      if (move) this.m.go('tab-in', { from: 0, to: 1, ms: 180, put, done: () => [...box.children].slice(0, -1).forEach((x) => x.remove()) });
      else (put(1), old?.remove());
    } else if (old) {
      const at = +getComputedStyle(old).opacity;
      if (move) this.m.go('tab-out', { from: at, to: 0, ms: 180, put: (x) => (old.style.opacity = x), done: () => (box.innerHTML = '') });
      else box.innerHTML = '';
    }
    this.$('.bars').style.visibility = n > 1 ? 'hidden' : '';
    this.ink(move);
  }
  tabHtml(n) {
    if (n === 1) return `<div class="plain"><div class="in"><h2>البحث</h2>${this.ask ? `<p style="color:var(--color-text-2)">حدّد مكان التوصيل أولاً، لنبحث في المطاعم التي توصل إليك.</p>${btn('b2', 'tab', 'تحديد المكان', { icon: 'pin', more: 'data-n="0"' })}` : `<div class="box">${ic('search')}<span>ابحث عن مطعم أو صنف</span></div>${LATER}`}</div></div>`;
    if (this.s.user) return `<div class="plain"><div class="in"><h2>${TABS[n][1]}</h2>${LATER}</div></div>`;
    const lines = n === 3 ? `<div class="lines"><button data-a="help"><span>المساعدة</span>${ic('chevronLeft', 18)}</button><button data-a="terms"><span>الشروط والخصوصية</span>${ic('chevronLeft', 18)}</button></div>` : '';
    return `<div class="guest"><img src="${FOX['sign-in']}" alt=""><h2>${n === 2 ? 'سجّل الدخول لترى طلباتك' : 'سجّل الدخول لتحفظ عناوينك وأكوادك ومفضلتك'}</h2>${btn('b1', 'sign', 'تسجيل الدخول')}${lines}</div>`;
  }

  /* ---- a page grows out of what was pressed, and goes back into it ---- */
  open(from, { cls = 'plain', html, panel = false }) {
    const again = this.layers.find((l) => l.from === from);
    if (again) return again.show();
    for (const l of [...this.layers]) if (l.closing) l.end();
    const layer = document.createElement('div');
    layer.className = 'layer';
    layer.innerHTML = `${panel ? '<div class="scrim" data-a="back"></div><div class="shadow"></div>' : ''}<div class="pg ${cls}${panel ? ' pan' : ''}" role="dialog">${html}</div>`;
    this.$('.stack').append(layer);
    const pg = layer.querySelector('.pg');
    const w = panel ? this.w - 24 : this.w;
    pg.style.width = `${w}px`;
    const h = panel ? pg.offsetHeight : this.h;
    pg.style.height = `${h}px`;
    const a = this.rect(from);
    const up = from.closest('.bars, .tabs');
    const b = { x: panel ? 12 : 0, y: panel ? (up ? this.h - h - 16 : this.small ? 24 : 50) : 0, w, h };
    const style = getComputedStyle(from);
    const pic = from.querySelector('.cv') && pg.querySelector('.cv');
    const ra = pic ? 24 : from.classList.contains('open') ? 16 : Math.min(a.h / 2, parseFloat(style.borderRadius) || 16);
    const rb = panel ? 32 : this.small ? 32 : 48;
    const s0 = Math.max(a.w / w, pic ? 0 : 0.88);
    /* The pressed part travels as it was, with the look its place gave it. */
    const gh = document.createElement('div');
    gh.className = 'gh';
    gh.style.cssText = `width:${a.w}px;height:${a.h}px`;
    gh.innerHTML = `<div class="${from.parentElement.className}" style="display:contents"></div>`;
    const copy = from.cloneNode(true);
    copy.removeAttribute('data-a');
    copy.inert = true;
    copy.classList.add('copy');
    copy.style.cssText += `;width:${a.w}px;height:${a.h}px`;
    gh.firstChild.append(copy);
    const pairs = [...pg.querySelectorAll('[data-sh]')].flatMap((to) => {
      const mate = from.querySelector(`[data-sh="${to.dataset.sh}"]`);
      if (!mate) return [];
      const g = to.cloneNode(true);
      g.classList.add('sh');
      return [{ to, g, mate: gh.querySelector(`[data-sh="${to.dataset.sh}"]`), ra: this.rect(mate), rb: { x: b.x + to.offsetLeft, y: b.y + to.offsetTop, w: to.offsetWidth, h: to.offsetHeight } }];
    });
    layer.append(gh, ...pairs.map((p) => p.g));
    pairs.forEach((p) => ((p.to.style.visibility = 'hidden'), (p.mate.style.visibility = 'hidden')));
    const ins = pic ? [...pg.querySelectorAll('[data-in], .who')] : [...pg.children];
    const ground = getComputedStyle(pg).backgroundColor;
    const was = style.backgroundColor === 'rgba(0, 0, 0, 0)' ? getComputedStyle(this.el).backgroundColor : style.backgroundColor;
    const scrim = layer.querySelector('.scrim');
    const shadow = layer.querySelector('.shadow');
    from.style.visibility = 'hidden';
    const put = (v) => {
      const p = clamp(v);
      const r = { x: lerp(a.x, b.x, p), y: lerp(a.y, b.y, p), w: lerp(a.w, b.w, p), h: lerp(a.h, b.h, p) };
      const s = pic ? Math.max(lerp(s0, 1, p), r.w / w) : Math.max(0.6, r.w / w);
      const tx = r.x + r.w / 2 - (w * s) / 2;
      const side = (r.x - tx) / s;
      const rad = lerp(ra, rb, p);
      pg.style.transform = `translate(${tx}px,${r.y}px) scale(${s})`;
      pg.style.clipPath = `inset(0 ${side}px ${Math.max(0, h - r.h / s)}px ${side}px round ${rad / s}px)`;
      gh.style.transform = `translate(${r.x}px,${r.y}px) scale(${r.w / a.w})`;
      gh.style.opacity = clamp(1 - p / 0.25);
      for (const e of ins) e.style.opacity = clamp((p - 0.08) / 0.42);
      pg.style.backgroundColor = `color-mix(in srgb, ${ground} ${clamp(p / 0.4) * 100}%, ${was})`;
      for (const e of pairs) e.g.style.transform = `translate(${lerp(e.ra.x, e.rb.x, p)}px,${lerp(e.ra.y, e.rb.y, p)}px) scale(${lerp(e.ra.w / e.rb.w, 1, p)})`;
      if (scrim) scrim.style.opacity = p;
      if (shadow) shadow.style.cssText = `transform:translate(${r.x}px,${r.y}px);width:${r.w}px;height:${r.h}px;border-radius:${rad}px`;
      pg.style.pointerEvents = p > 0.75 ? '' : 'none';
    };
    const key = `open${(Screen.ids = (Screen.ids || 0) + 1)}`;
    const L = {
      from, el: layer, pg, closing: false,
      show: () => {
        L.closing = false;
        this.m.go(key, { from: 0, to: 1, spring: 'sheet', put, done: () => (gh.style.visibility = 'hidden') });
      },
      hide: () => {
        L.closing = true;
        gh.style.visibility = '';
        this.m.go(key, { from: 1, to: 0, spring: 'sheet', put, done: L.end });
      },
      end: () => {
        this.m.items.delete(key);
        layer.remove();
        from.style.visibility = '';
        this.layers = this.layers.filter((x) => x !== L);
        if (!this.still) from.isConnected && from.focus?.({ preventScroll: true });
      },
    };
    this.layers.push(L);
    L.show();
    return L;
  }
  back() {
    const l = [...this.layers].reverse().find((x) => !x.closing);
    l?.hide();
  }
  restPage(r) {
    return { cls: 'rest', html: `<div class="hd">${cover(r)}<div class="top" data-in><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button></div></div><div class="who">${logo(r)}<div data-in><h2>${r.n}</h2>${meta(r)}</div></div><div data-in style="display:grid;padding-bottom:10px">${LATER}</div>${r.items.map(([n, p], i) => `<div class="it" data-in><div><b>${n}</b><small>${money(p)}</small></div>${r.s ? '' : `<button class="add" data-a="add" data-p="${p}" data-i="${i}" aria-label="أضف ${n}">${ic('plus', 18)}</button>`}</div>`).join('')}<div class="foot" data-in></div>` };
  }
  placePanel() {
    const u = this.s.user;
    const line = (a, icon, t, sub, e = '', more = '') => `<button class="pl wide" data-a="${a}" ${more}>${icon}<span class="g"><b>${t}</b>${sub ? `<small>${sub}</small>` : ''}</span><span class="e">${e}</span></button>`;
    const on = (t) => (this.s.label?.startsWith(t) ? ic('check') : '');
    const saved = u ? `<p class="cap">عناويني</p>${line('pick', ic('pin'), 'البيت', 'حي المحطة، قرب جامع النور', on('البيت'), 'data-l="البيت، حي المحطة"')}${line('pick', ic('pin'), 'العمل', 'حي السوق، مقابل البريد', on('العمل'), 'data-l="العمل، حي السوق"')}${line('', ic('pin', 24, true), 'بيت أهلي', 'خارج منطقة التوصيل حالياً', '', 'disabled')}` : `<div class="or" style="margin-top:8px;padding-top:8px"><span>سجّل الدخول لتختار من عناوينك</span><button class="b3" data-a="sign">تسجيل الدخول</button></div>`;
    return { panel: true, cls: '', html: `<div class="in"><div class="ph0"><h2>أين نوصل طلبك؟</h2><button class="rb" data-a="back" aria-label="إغلاق">${ic('close')}</button></div>${line('pick', ic('locate'), 'استخدم موقعي الحالي', '', '', 'data-l="حي المحطة"')}${line('map', ic('pin'), 'اختر على الخريطة', '', ic('chevronLeft', 18))}${saved}</div>` };
  }
  mapPage() {
    return { cls: 'plain', html: `<div style="position:absolute;inset:0;direction:ltr">${mapSvg()}</div><div class="mapin">${ic('pin', 48)}</div><div style="position:absolute;top:var(--top);inset-inline-start:16px" data-in><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button></div><div class="foot" data-in style="display:grid;gap:12px">${LATER.replace('class="later"', 'class="later" style="background:var(--color-canvas)"')}${btn('b1', 'pin', 'تأكيد الموقع')}</div>` };
  }

  /* ---- the sign-in, as approved: it rises over the place ---- */
  sign(why) {
    if (this.signEl) return;
    const el = document.createElement('div');
    el.className = 'sign';
    el.setAttribute('role', 'dialog');
    const card = (fox, body) => `<div class="card"><div class="up"><img src="${FOX[fox]}" alt=""></div>${body}</div>`;
    el.innerHTML = `<button class="rb cls" data-a="signoff" aria-label="إغلاق">${ic('close')}</button>${card('number-ask', `<h2>${why}</h2><div class="fld"><bdi>+963</bdi><bdi>944 000 000</bdi></div><p class="note" style="color:var(--color-text-2)">سنرسل لك رمزاً على واتساب</p>${btn('b1', 'code', 'إرسال الرمز')}`)}`;
    this.signEl = el;
    this.card = card;
    this.$('.stack').after(el);
    this.rise(1);
  }
  rise(to, done) {
    const el = this.signEl;
    this.m.go('sign', { from: 0, to, spring: 'sheet', put: (x) => (el.style.transform = `translateY(${(1 - clamp(x)) * 100}%)`), done: () => {
      if (!to) {
        el.remove();
        this.signEl = null;
      }
      done?.();
    } });
  }
  code(b) {
    if (this.sent) return;
    this.sent = true;
    b.classList.add('busy');
    this.m.after(1000, () => {
      if (!this.signEl) return (this.sent = false);
      this.signEl.innerHTML = this.card('number-verified', '<div style="display:grid;justify-items:center;gap:6px;text-align:center;padding-bottom:40px"><h2>تم التحقق من رقمك</h2><p style="color:var(--color-text-2)">سنعيدك إلى حيث كنت</p></div>');
      this.say('تم التحقق من رقمك');
      const view = this.s.view;
      for (const l of [...this.layers]) l.end();
      this.set({ user: true, label: view === 'home' ? 'البيت، حي المحطة' : this.s.label }, false);
      if (this.tab) {
        const t = this.tab;
        this.toTab(0, false);
        this.toTab(t, false);
      }
      this.m.after(1500, () => {
        this.sent = false;
        /* He signed in to choose an address: that is what he meets. */
        const own = !this.tab && this.ask && this.$('.body > .lc [data-a="place"]');
        if (this.signEl) this.rise(0, () => own?.isConnected && this.press(own));
      });
    });
  }

  /* ---- answers ---- */
  async heart(b) {
    if (!this.s.user) return this.sign(`سجّل الدخول لحفظ ${byId(b.dataset.id).n} في المفضلة`);
    if (b.classList.contains('ask')) return;
    const id = b.dataset.id;
    const all = [...this.el.querySelectorAll(`.ht[data-id="${id}"]`)];
    all.forEach((x) => x.classList.add('ask'));
    this.m.after(this.wait ?? 700, () => {
      all.forEach((x) => x.classList.remove('ask'));
      if (!this.ok) return this.tip('تعذّر حفظ المفضلة. حاول مرة أخرى.');
      const on = !this.loves.has(id);
      this.loves[on ? 'add' : 'delete'](id);
      this.html = null;
      this.html = this.homeHtml();
      all.forEach((x, i) => {
        x.setAttribute('aria-pressed', on);
        const f = x.querySelector('i');
        this.m.go(`heart-${id}-${i}`, { from: on ? 0 : 1, to: on ? 1 : 0, spring: on ? 'settle' : 'lead', put: (v) => ((f.style.transform = `scale(${Math.max(0, v)})`), (f.style.opacity = clamp(v * 3))) });
      });
      this.say(on ? 'أُضيف إلى المفضلة' : 'أُزيل من المفضلة');
    });
  }
  tip(t) {
    this.$('.tip')?.remove();
    this.$('.bars').insertAdjacentHTML('beforebegin', `<div class="tip" role="alert">${ic('alert', 18)}<span>${t}</span></div>`);
    const e = this.$('.tip');
    e.style.bottom = `${this.navH + (this.s.cart || this.s.order ? 80 : 12)}px`;
    this.m.go('tip', { from: 0, to: 1, ms: 320, put: (x) => ((e.style.opacity = x), (e.style.transform = `translateY(${(1 - x) * 16}px)`)) });
    this.untip?.();
    this.untip = this.m.after(4000, () => e.remove());
  }
  vote() {
    if (this.s.voting) return;
    this.set({ voting: true, voteBad: false }, false);
    this.m.after(this.wait ?? 900, () => {
      if (this.s.view !== 'outside') return;
      if (this.ok) this.voted();
      else this.set({ voting: false, voteBad: true });
    });
  }
  voted() {
    this.html = null;
    this.set({ voting: false, voted: true }, false);
    this.foxName = null;
    this.fox('outside-zone', false);
    this.fox('zone-voted', true);
    const t = this.$('.thx');
    const was = document.createElement('div');
    was.className = `${this.s.user && !this.s.bare ? 'b2' : 'b1'} busy`;
    was.innerHTML = DOTS;
    t.after(was);
    was.style.pointerEvents = 'none';
    this.m.go('thx', { from: 0, to: 1, ms: 320, put: (x) => ((was.style.opacity = 1 - x), (t.style.opacity = clamp(x * 2 - 0.6))), done: () => was.remove() });
    this.say('شكراً، سنخبرك عندما نصل إلى منطقتك');
  }
  here() {
    if (this.s.busy) return;
    this.set({ busy: true }, false);
    this.m.after(1100, () => this.s.busy && (this.s.view !== 'home') && this.go(this.found));
  }
  reload() {
    if (this.s.busy) return;
    this.set({ busy: true }, false);
    this.m.after(1100, () => this.s.view === 'reload' && (this.ok ? this.go('user') : this.set({ busy: false }, false)));
  }
  pick(b) {
    if (this.picking) return;
    this.picking = true;
    const e = b.querySelector('.e');
    b.closest('.pan').querySelectorAll('.pl:not([data-a="map"]) .e').forEach((x) => (x.innerHTML = ''));
    e.innerHTML = DOTS.replace('dots', 'dots on');
    this.m.after(700, () => {
      this.picking = false;
      if (!e.isConnected) return;
      e.innerHTML = ic('check');
      this.m.after(180, () => this.arrive(b.dataset.l));
    });
  }
  arrive(label) {
    for (const l of [...this.layers].slice(1)) l.end();
    const l = this.layers[0];
    this.set({ view: 'home', voted: false, label });
    if (l) l.hide();
  }
  add(p) {
    const c = this.s.cart || { n: 0, v: 0 };
    this.set({ cart: { n: c.n + 1, v: c.v + p } });
    this.foot(true);
  }
  foot(move) {
    const f = this.$('.rest .foot');
    if (!f || !this.s.cart) return;
    if (!f.firstChild) {
      f.innerHTML = this.cartHtml(false);
      this.nums(false);
      if (move) this.m.go('foot', { from: 0, to: 1, spring: 'soft', put: (x) => (f.style.transform = `translateY(${(1 - x) * 90}px)`) });
    } else this.nums(move);
  }
  refresh() {
    if (this.fresh) return;
    this.fresh = true;
    const w = this.$('.wait');
    const back = (to, done) => this.m.go('pull', { from: this.pull, to, spring: 'sheet', eps: 0.3, put: (x) => ((this.pull = x), (w.style.opacity = clamp(x / 44)), this.place()), done });
    back(48);
    this.m.after(1300, () => back(0, () => ((this.fresh = false), this.say('حُدّثت القائمة'))));
  }

  press(b) {
    const a = b.dataset.a;
    const page = { rest: () => this.restPage(byId(b.dataset.id)), place: () => this.placePanel(), map: () => this.mapPage(),
      search: () => ({ html: `<div class="in"><div class="ph0"><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button><div class="box">${ic('search')}<span>ابحث عن مطعم أو صنف</span></div></div>${LATER}</div>` }),
      cat: () => ({ html: `<div class="in"><div class="ph0" data-in style="justify-content:flex-start"><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button><h2>${CATS[b.dataset.n][0]}</h2></div><span data-in style="display:grid">${LATER}</span></div>` }),
      cart: () => ({ html: `<div class="in" data-in><div class="ph0" style="justify-content:flex-start"><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button><h2>السلة</h2></div>${LATER}</div>` }),
      order: () => ({ html: `<div class="in" data-in><div class="ph0" style="justify-content:flex-start"><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button><h2>${STATUS[this.status]}</h2></div>${LATER}</div>` }),
      ...Object.fromEntries([['office', 'مكتب FOX DROP', 'الموقع على الخريطة وساعات العمل.'], ['terms', 'الشروط والخصوصية', 'النص، وتحته «أوافق» حين تكون الشروط جديدة.'], ['help', 'المساعدة', 'اتصال وواتساب.']].map(([k, t, d]) => [k, () => ({ panel: true, cls: '', html: `<div class="in"><div class="ph0"><h2>${t}</h2><button class="rb" data-a="back" aria-label="إغلاق">${ic('close')}</button></div><p style="color:var(--color-text-2);padding-bottom:12px">${d}</p>${LATER}</div>` })])),
      orders: () => ({ panel: true, cls: '', html: `<div class="in"><div class="ph0"><h2>الطلبات الجارية</h2><button class="rb" data-a="back" aria-label="إغلاق">${ic('close')}</button></div>${[['mashawi', STATUS[1]], ['zawya', STATUS[3]]].map(([id, t]) => `<button class="pl wide">${logo(byId(id), false)}<span class="g"><b>${t}</b><small>طلبك من ${byId(id).n}</small></span>${ic('chevronLeft', 18)}</button>`).join('')}</div>` }) }[a];
    if (page) {
      this.open(b, page());
      if (a === 'rest') this.foot(false);
      return;
    }
    const why = this.tab === 2 ? 'سجّل الدخول لترى طلباتك' : this.tab === 3 ? 'سجّل الدخول لتحفظ عناوينك وأكوادك ومفضلتك' : 'سجّل الدخول لتختار من عناوينك';
    ({ back: () => this.back(), tab: () => this.toTab(+b.dataset.n), heart: () => this.heart(b), vote: () => this.vote(), here: () => this.here(), reload: () => this.reload(), sign: () => this.sign(why), signoff: () => this.rise(0), code: () => this.code(b), pick: () => this.pick(b), pin: () => this.arrive('حي السوق'), add: () => this.add(+b.dataset.p) })[a]?.();
  }
  listen() {
    const el = this.el;
    el.addEventListener('click', (e) => {
      if (this.dragged) return;
      const lay = e.target.closest('.layer');
      const l = lay && this.layers.find((x) => x.el === lay);
      if (l?.closing) return l.show();
      const b = e.target.closest('[data-a]');
      if (b && el.contains(b) && !b.disabled) this.press(b);
    });
    el.addEventListener('keydown', (e) => e.key === 'Escape' && (this.signEl ? this.rise(0) : this.back()));
    const sc = this.$('.scroll');
    sc.addEventListener('scroll', () => this.mask());
    /* A mouse drags as a finger does: the rails sideways, the page down, and a pull at the top asks again. */
    let d = null;
    const start = (x, y, t, mouse) => (d = { x, y, mouse, rail: t.closest('.rail'), left: t.closest('.rail')?.scrollLeft, top: sc.scrollTop, axis: null, body: t.closest('.scroll') });
    const move = (x, y, e) => {
      if (!d?.body) return;
      const dx = (x - d.x) / this.k;
      const dy = (y - d.y) / this.k;
      if (!d.axis && Math.hypot(dx, dy) > 6) (d.axis = Math.abs(dx) > Math.abs(dy) ? 'x' : 'y');
      if (!d.axis) return;
      if (d.mouse) this.dragged = true;
      if (d.axis === 'x' && d.rail && d.mouse) ((d.rail.style.scrollSnapType = 'none'), (d.rail.scrollLeft = d.left - dx));
      if (d.axis === 'y' && !this.ask) {
        if (d.top <= 0 && dy > 0 && !this.fresh) {
          if (e.cancelable) e.preventDefault();
          this.m.items.delete('pull');
          this.pull = 70 * (1 - Math.exp(-dy / 110));
          this.$('.wait').style.opacity = clamp(this.pull / 44);
          this.place();
        } else if (d.mouse) sc.scrollTop = d.top - dy;
      }
    };
    const end = () => {
      if (d?.rail) d.rail.style.scrollSnapType = '';
      if (d && this.pull && !this.fresh) {
        if (this.pull > 40) this.refresh();
        else this.m.go('pull', { from: this.pull, to: 0, spring: 'sheet', eps: 0.3, put: (x) => ((this.pull = x), (this.$('.wait').style.opacity = clamp(x / 44)), this.place()) });
      }
      d = null;
      setTimeout(() => (this.dragged = false));
    };
    el.addEventListener('mousedown', (e) => start(e.clientX, e.clientY, e.target, true));
    addEventListener('mousemove', (e) => move(e.clientX, e.clientY, e));
    addEventListener('mouseup', end);
    el.addEventListener('dragstart', (e) => e.preventDefault());
    el.addEventListener('touchstart', (e) => start(e.touches[0].clientX, e.touches[0].clientY, e.target, false), { passive: true });
    el.addEventListener('touchmove', (e) => move(e.touches[0].clientX, e.touches[0].clientY, e), { passive: false });
    el.addEventListener('touchend', end);
  }
}
