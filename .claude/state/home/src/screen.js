/* The live home screen: what it shows is `this.s`; every movement goes through one clock. */
/* global Motion, LIVE, lerp, clamp, ic, food, R, byId, CATS, SECTIONS, BANNERS, STATUS, STATUS2, AGAIN, SIFT, FOX, MARK, CITY, mapSvg, document */
const BASE = { at: null, bare: false, view: 'home', user: false, cart: null, order: null, many: 0, cat: null, q: [], again: null, miss: null, warns: [], label: 'حي المحطة', off: false, voteBad: false };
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
  cat: { user: true, label: 'البيت، حي المحطة', cat: 0 },
  catOrder: { user: true, label: 'البيت، حي المحطة', cat: 2, order: 1, cart: { n: 2, v: 145 } },
  catNone: { cat: 7, q: ['open'] },
  fresh: { user: true, bare: true, label: 'حي المحطة' },
  bellNone: { user: true, bare: true, label: 'حي المحطة', at: 'bell' },
  ordersNone: { user: true, bare: true, label: 'حي المحطة', at: 'orders' },
};
const TABS = [['home', 'الرئيسية'], ['search', 'البحث'], ['orders', 'طلباتي'], ['user', 'حسابي']];
const LATER = '<span class="later">مثال: هذه الشاشة تُرسم وحدها لاحقاً</span>';
const money = (v) => `<bdi class="mny"><span>${v}</span><span>₺</span></bdi>`;
const live = (v) => `<bdi class="mny"><span class="num" data-v="" data-to="${v}"></span><span>₺</span></bdi>`;
const btn = (kind, act, label, { icon, busy, more = '' } = {}) => `<button class="${kind} wide${busy ? ' busy' : ''}" data-a="${act}" ${busy ? 'aria-busy="true"' : ''} ${more}><span class="tx">${icon ? ic(icon, 18) : ''}<span>${label}</span></span>${LOAD}</button>`;
const tint = (t) => `background:var(--color-tint-${t})`;
const logo = (r, sh = true) => `<span class="lg" ${sh ? 'data-sh="logo"' : ''} style="${tint(r.t)}">${r.a ? `<img src="${food(r.a)}" alt="">` : `<img class="mk" src="${MARK}" alt="">`}</span>`;
const rating = (r) => `<span class="rt">${r.r ? `${ic('star', 18)}<bdi>${r.r}</bdi>` : 'جديد'}</span>`;
const heart = (r, s) => `<button class="ht" data-a="heart" data-id="${r.id}" aria-pressed="${s.loves.has(r.id)}" aria-label="${s.loves.has(r.id) ? 'إزالة من المفضلة' : 'أضف إلى المفضلة'}: ${r.n}"><span class="hh">${ic('heart')}<i style="${s.loves.has(r.id) ? '' : 'transform:scale(0);opacity:0'}">${ic('heart', 24, true)}</i></span></button>`;
const meta = (r) => `<span class="mt"><span><bdi dir="ltr">${r.e}</bdi> د</span><span class="dot"></span>${r.f ? `<span>توصيل ${money(r.f)}</span>` : '<span class="ok">توصيل مجاني</span>'}</span>`;
const stateOf = (r, s) => (s.shut ? 'مغلق — يفتح غداً 9:00 ص' : r.s);
const badge = (r, s) => (stateOf(r, s) ? `<span class="bd">${ic('clock', 18)}${stateOf(r, s)}</span>` : '');
const shutOf = (r, s) => (r.shut || s.shut ? ' shut' : '');

class Screen {
  constructor(host, { look, theme = 'day', small = false, big = false, state = 'home', still = false, hour } = {}) {
    Object.assign(this, { host, small, big, still, theme, layers: [], loves: new Set(['zawya']), saved: new Set(['zawya']), hz: {}, look: { ...LOOK }, tab: 0, pull: 0, status: 1, ok: true, found: 'home' });
    if (look) this.look = look;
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
    el.innerHTML = `<div class="scroll"><div class="sky"><div class="under"><i class="cl a"></i><i class="cl b"></i>${star(30, 80, 2)}${star(70, 176, 1.5)}${star(118, 48, 1.5)}${star(330, 136, 2)}${star(360, 200, 1.5)}${star(300, 60, 1.5)}<i class="sun"></i>${CITY}<div class="fig"></div></div><button class="loc" data-a="place"></button><div class="wait">${LOAD.replace('ld', 'ld on')}</div></div><div class="body"></div></div>
      <div class="mask"></div><div class="strip"></div><div class="tabs"></div><div class="bars"></div><nav class="nav b-${this.look.bar}" aria-label="التنقل"><i class="gd"></i><i class="gd two"></i><span class="ink"></span>${TABS.map(([i, t], n) => `<button data-a="tab" data-n="${n}"><span class="i">${ic(i)}${ic(i, 24, true)}</span><span>${t}</span></button>`).join('')}</nav><div class="stack"></div><div class="sr" role="status"></div><div class="cut"></div>`;
    this.$ = (q) => el.querySelector(q);
    if (still) el.inert = true;
    else this.listen();
    this.base = small ? 30 : 54;
    this.T = 0;
    this.P = 0;
    el.style.setProperty('--top0', `${this.base}px`);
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
    this.m.items.delete('sign');
    this.signEl?.remove();
    this.signEl = null;
    this.sent = false;
    this.m.items.delete('glide');
    this.$('.scroll').scrollTop = 0;
    this.set({ ...BASE, voted: false, busy: false, loading: false, shut: false, ...STATES[name] }, move);
    if (this.tab) this.toTab(0, move);
    const at = this.s.at;
    if (at === 'orders') this.toTab(2, move);
    if (at === 'bell') {
      this.press(this.$('.bell'));
      if (!move) for (let t = 0; t < 1500; t += 4) this.m.tick(4);
    }
  }
  set(patch, move = true) {
    this.s = { ...(this.s || {}), ...patch };
    this.s.loves = this.s.user ? this.loves : new Set();
    this.draw(move);
  }
  get top() {
    return this.base + this.T;
  }
  get ask() {
    return this.s.view !== 'home';
  }
  scene() {
    const s = this.s;
    if (s.view === 'home') {
      const w = s.warns[0];
      return { stop: 'emergency-stop', dues: 'code-attempts-spent', net: 'offline', hours: 'asleep' }[w] || (s.shut ? 'asleep' : this.hour);
    }
    return { first: 'locate', denied: 'location-off', service: 'location-off', failed: 'location-off', server: 'offline', reload: 'offline', outside: s.voted ? 'zone-voted' : 'outside-zone', norest: 'no-restaurants' }[s.view];
  }
  draw(move) {
    const s = this.s;
    this.navH = this.h - this.$('.nav').offsetTop;
    const body = this.$('.body');
    const html = this.ask ? this.askHtml() : this.homeHtml();
    let fresh = false;
    if (this.html !== html) {
      this.html = html;
      const top = this.$('.scroll');
      if (this.wasAsk !== this.ask || this.ask) top.scrollTop = 0;
      const gone = move && this.h1 ? body.cloneNode(true) : null;
      body.innerHTML = html;
      this.h1 = true;
      body.className = `body${this.ask ? ' ask' : ''}${s.cat === null ? '' : ' sift'}`;
      fresh = true;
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
      const inner = `<i class="mk0"></i><span class="g"><small>التوصيل إلى</small><b class="sw"><i class="ell">${s.label}</i></b></span>${ic('chevronDown', 18)}`;
      if (this.label && move) this.swap(loc.querySelector('.sw'), `<i class="ell">${s.label}</i>`);
      else loc.innerHTML = inner;
      loc.setAttribute('aria-label', `التوصيل إلى ${s.label}. تغيير المكان`);
      this.label = s.label;
    }
    const strip = this.strip();
    const lc = this.$('.body > .lc');
    const H = this.ask ? Math.max(this.small ? 150 : 200, this.h - this.navH - (lc?.offsetHeight || 300)) : (this.small ? 100 : 150) + (this.big ? 14 : 0) + strip;
    const first = this.H === undefined;
    const go = (key, to) => {
      if (!move || first) {
        this.m.items.delete(key);
        this[key] = to;
      } else if (this[key] !== to || this.m.running(key)) this.m.go(key, { from: this[key], to, spring: 'sheet', eps: key === 'H' ? 0.3 : 0.001, put: (x) => ((this[key] = x), this.place()) });
    };
    go('T', strip);
    go('H', H);
    go('Q', this.ask ? 0 : 1);
    this.fox(this.scene(), move && !first);
    this.place();
    this.bars(move && !first);
    this.wasAsk = this.ask;
    if (first) this.ink(false);
    body.style.paddingBottom = `${this.navH + 20 + (s.order || s.cart ? this.barH + 14 : 0)}px`;
    if (this.ask) return;
    this.el.style.setProperty('--find', `${this.$('.find').offsetHeight}px`);
    this.ring(false);
    const part = this.$('.part');
    if (part) part.style.minHeight = `${this.h - this.base - this.$('.find').offsetHeight - this.$('.cats').offsetHeight - this.navH}px`;
    if (fresh && s.cat !== null) this.$('.scroll').scrollTop = this.catsAt();
    this.mask();
  }
  /* One message at a time, the strongest of CU §6.2; the next shows when this one ends. */
  strip() {
    const box = this.$('.strip');
    const w = this.ask ? null : this.s.warns[0];
    const link = (a, t) => `<button class="b3" data-a="${a}"><span class="tx">${t}</span>${LOAD}</button>`;
    const W = {
      stop: ['warn', 'alert', 'توقفنا مؤقتاً بسبب العاصفة. تصفّح الآن، واطلب حين نعود.', ''],
      dues: ['bad', 'alert', `حسابك محظور لأن عليك ${money(120)} لـ FOX DROP`, link('office', 'التفاصيل')],
      hours: ['info', 'clock', 'نستقبل الطلبات من الساعة 9:00 ص', ''],
      terms: ['info', 'edit', 'وافق على الشروط الجديدة لتتمكن من الطلب', link('terms', 'عرض')],
      net: ['calm', 'alert', 'لا يوجد اتصال. هذا آخر ما حُفظ في هاتفك.', link('online', 'إعادة المحاولة')],
    }[w];
    if (box.dataset.w !== (w || '')) {
      box.dataset.w = w || '';
      box.className = `strip ${W ? W[0] : ''}`;
      box.innerHTML = W ? `<div role="${w === 'stop' ? 'alert' : 'status'}">${ic(W[1], 18)}<span>${W[2]}</span>${W[3]}</div>` : '';
    }
    return W ? box.firstChild.offsetHeight + 8 : 0;
  }
  place() {
    const H = this.H + this.pull;
    const q = this.Q;
    const top = this.top;
    this.el.style.setProperty('--top', `${top}px`);
    this.el.style.setProperty('--pull', `${this.pull}px`);
    const sky = this.$('.sky');
    sky.style.height = `${H}px`;
    const room = this.H - top - (this.s.label ? this.$('.loc').offsetHeight - 6 : -8);
    const alone = Math.min(this.small ? 230 : 310, room);
    const small = (this.small ? 78 : 112);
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
    const y = this.$('.scroll').scrollTop - (this.H - this.top - 20);
    this.$('.mask').style.opacity = this.ask ? 0 : clamp(y / 20);
    const f = this.$('.find');
    if (f) f.style.borderRadius = y > 10 ? '0' : '';
    this.bar(!this.still);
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
    const find = `<div class="find"><button class="wide se" data-a="search">${ic('search')}<span class="ell">ابحث عن مطعم أو صنف</span></button><button class="bell" data-a="bell" aria-label="${s.user && !s.bare ? 'الإشعارات، 2 جديدان' : 'الإشعارات'}">${ic('bell')}${s.user && !s.bare ? '<i>2</i>' : ''}</button></div>`;
    if (s.loading) {
      const b = (w, h, r = 8) => `<div class="sk" style="width:${w};height:${h}px;border-radius:${r}px"></div>`;
      return `${find}<div aria-label="جارٍ التحميل"><div class="big0" style="padding:8px 16px 0">${b('100%', this.small ? 84 : 122, 24)}${LOAD.replace('ld', 'ld on')}</div><div class="rail" style="padding-top:24px">${b('72px', 72, 24).repeat(5)}</div><div class="sec" style="padding-inline:16px">${b('130px', 26)}<div style="display:flex;gap:12px;overflow:hidden;margin-top:14px">${`<div style="flex:none;width:248px;display:grid;gap:8px">${b('100%', 124, 24)}${b('150px', 18)}${b('110px', 14)}</div>`.repeat(2)}</div></div></div>`;
    }
    const order = (ids) => [...ids].map(byId).sort((a, b) => (a.shut ? 2 : a.s ? 1 : 0) - (b.shut ? 2 : b.s ? 1 : 0));
    const card = (r) => `<div class="cd k-whole${shutOf(r, s)}" data-id="${r.id}"><button class="open wide" data-a="rest" data-id="${r.id}">${restCard({ r, badge: badge(r, s), logo: logo(r), rating: rating(r), money })}</button>${heart(r, s)}</div>`;
    const head = (t, sub, n = null) => `<div class="sx"><div><h3>${t}</h3>${sub ? `<p>${sub}</p>` : ''}</div>${n === null ? '' : `<button class="b3" data-a="all" data-n="${n}" aria-label="عرض الكل: ${t}">عرض الكل</button>`}</div>`;
    const orders = s.order ? `<div class="ocw${s.many ? ' rail' : ''}">${this.orderHtml('mashawi', this.status)}${s.many ? this.orderHtml('zawya', 3) : ''}</div>` : '';
    const again = s.user && !s.bare ? `<section class="sec ag">${head('اطلب مرة أخرى', '')}<div class="rail">${AGAIN.map((a, i) => this.againHtml(a, i)).join('')}</div><div class="miss">${s.miss ? this.missHtml(s.miss) : ''}</div></section>` : '';
    const mix = ['shawarma', 'burger', 'pizza', 'kebab'].map((k) => art(k, true)).join('');
    const ads = `<div class="bnw"><div class="rail bns" role="group" aria-label="البانرات">${[...BANNERS, ...BANNERS.slice(0, 2)].map(([id, a, b, k, t], i) => `<button class="bn wide" ${i < BANNERS.length ? '' : 'aria-hidden="true" tabindex="-1"'} data-a="rest" data-id="${id}" style="${tint(t)}" aria-label="${a}، ${b}"><b>${a}</b><span>${b}</span><img src="${food(k)}" alt=""></button>`).join('')}</div><div class="pips" aria-hidden="true">${BANNERS.map((_, i) => `<i class="${i ? '' : 'on'}"></i>`).join('')}</div></div>`;
    const secs = SECTIONS.map(([t, ids, sub], i) => `<section class="sec">${head(t, sub, ids.length > 2 ? i : null)}<div class="rail">${order(ids).map(card).join('')}</div></section>`);
    /* With an order under way the banners wait below the first restaurants. */
    if (s.order) secs.splice(1, 0, `<div style="padding-top:20px">${ads}</div>`);
    return `${find}${orders}${s.order ? '' : ads}${again}<i class="at"></i>
      <div class="cats"><div class="rail" role="group" aria-label="التصنيفات"><span class="ring"></span><button class="cat" data-a="cat" data-n="" aria-pressed="${s.cat === null}"><span class="mix">${mix}</span>الكل</button>${CATS.map(([n, k, t], i) => `<button class="cat" data-a="cat" data-n="${i}" aria-pressed="${s.cat === i}"><span style="${tint(t)}">${art(k, true)}</span>${n}</button>`).join('')}</div></div>
      <div class="part"><div>${s.cat === null ? secs.join('') : ''}${this.allHtml()}</div></div>`;
  }
  orderHtml(id, st) {
    const r = byId(id);
    const mine = id === 'mashawi';
    const bar = `<span class="stg" aria-label="المرحلة ${st + 1} من 5">${STATUS.map((_, i) => `<i><u style="transform:scaleX(${i <= st ? 1 : 0})"></u></i>`).join('')}</span>`;
    return `<button class="oc wide o-scene" data-st="${mine ? st : 3}" data-a="order" data-id="${id}">${tripCard({ r, st, sub: mine ? WHEN[st] : { k: 'يصل حوالي', v: '1:05 م' }, sum: money(mine ? 410 : 145), bar })}</button>`;
  }
  missHtml(t) {
    return `<p>${ic('alert', 18)}<span>لم نضف: ${t} لأنها غير متوفرة</span></p>`;
  }
  againHtml(a, i) {
    const r = byId(a.id);
    const inn = this.s.again === i;
    return `<div class="ac"><div class="oh">${logo(r, false)}<span class="g"><b class="ell">${r.n}</b><small class="ell">${a.t}</small></span></div><div class="of"><span><b>${money(a.v)}</b><small>${a.d}</small></span><button class="${inn ? 'b2' : 'b1'} ag1" data-a="${inn ? 'cart' : 'again'}" data-n="${i}" aria-label="${inn ? 'في السلة' : `أعد الطلب من ${r.n}`}"><span class="tx">${inn ? `${ic('check', 18)}<span>في السلة</span>` : '<span>أعد الطلب</span>'}</span>${LOAD}</button></div></div>`;
  }
  /* The restaurants of the whole home, or of the chosen category, under the three quick filters. */
  found_() {
    const s = this.s;
    const at = (r) => (r.shut ? 2 : r.s ? 1 : 0);
    return R.filter((r) => (s.cat === null || r.c.includes(CATS[s.cat][0])) && SIFT.every(([k, , f]) => !s.q.includes(k) || f(r, s))).sort((a, b) => at(a) - at(b));
  }
  count() {
    const n = this.found_().length;
    return n === 0 ? 'لا نتائج' : n === 1 ? 'مطعم واحد يوصل إليك' : n === 2 ? 'مطعمان يوصلان إليك' : `${n} ${n < 11 ? 'مطاعم توصل' : 'مطعماً يوصل'} إليك`;
  }
  allHtml() {
    const s = this.s;
    return `<section class="sec all"><div class="sx"><div><h3>${s.cat === null ? 'كل المطاعم' : CATS[s.cat][0]}</h3><p class="cnt">${this.count()}</p></div></div><div class="rail chips0" role="group" aria-label="تصفية">${SIFT.map(([k, t]) => `<button class="chip" data-a="sift" data-k="${k}" aria-pressed="${s.q.includes(k)}"><span>${ic('check', 18)}${t}</span></button>`).join('')}</div><div class="list"><div>${this.listHtml()}</div></div></section>`;
  }
  rowHtml(r) {
    const s = this.s;
    return `<div class="row${shutOf(r, s)}" data-id="${r.id}"><button class="open wide" data-a="rest" data-id="${r.id}">${logo(r)}<span class="g"><span class="tt"><b class="ell">${r.n}</b>${rating(r)}</span><span class="cs ell">${r.c}</span>${meta(r)}${badge(r, s)}</span></button>${heart(r, s)}</div>`;
  }
  listHtml() {
    const s = this.s;
    const l = this.found_();
    if (l.length) return l.map((r) => this.rowHtml(r)).join('');
    return s.q.length ? empty('no-results', 'لا يوجد مطعم بهذه التصفية الآن', 'أزل التصفية لترى كل ما يوصل إليك.', btn('b2', 'unsift', 'إزالة التصفية')) : empty('no-results', `لا يوجد مطعم «${CATS[s.cat][0]}» يوصل إليك الآن`, 'جرّب تصنيفاً آخر.', btn('b2', 'cat', 'عرض كل المطاعم', { more: 'data-n=""' }));
  }

  /* ---- choosing a category: the row holds under the search and only the restaurants change ---- */
  catsAt() {
    return Math.ceil(this.$('.at').offsetTop + this.H - this.top - this.$('.find').offsetHeight);
  }
  trade(box, html, shift = 0) {
    const key = `trade-${box.className}`;
    const old = box.lastElementChild;
    const was = this.m.running(key) ? +old.style.opacity : 1;
    this.m.items.delete(key);
    [...box.children].slice(0, -1).forEach((x) => x.remove());
    old.classList.add('old');
    old.inert = true;
    old.style.top = `${shift}px`;
    box.insertAdjacentHTML('beforeend', `<div>${html}</div>`);
    const now = box.lastElementChild;
    this.m.go(key, { from: 0, to: 1, ms: 320, put: (x) => ((old.style.opacity = was * clamp(1 - x * 2.5)), (now.style.opacity = clamp(x * 1.6 - 0.6))), done: () => (old.remove(), (now.style.opacity = '')) });
  }
  choose(n) {
    const s = this.s;
    if (n === s.cat) n = null;
    if (n === s.cat) return;
    const sc = this.$('.scroll');
    const y = sc.scrollTop;
    s.cat = n;
    if (n === null) s.q = [];
    const at = this.catsAt();
    this.$('.body').classList.toggle('sift', n !== null);
    for (const b of this.el.querySelectorAll('.cat')) b.setAttribute('aria-pressed', b.dataset.n === String(n ?? ''));
    this.ring(true);
    this.taste(n);
    const all = document.createElement('div');
    all.innerHTML = this.homeHtml();
    const beyond = y > at;
    if (beyond) sc.scrollTop = at;
    this.trade(this.$('.part'), all.querySelector('.part > div').innerHTML, beyond ? at - y : 0);
    this.pips();
    this.html = this.homeHtml();
    if (!beyond && n !== null) this.m.go('glide', { from: y, to: at, spring: 'sheet', eps: 0.4, put: (x) => ((sc.scrollTop = x), this.still && this.mask()) });
    else this.m.items.delete('glide');
    this.say(n === null ? 'كل المطاعم' : `${CATS[n][0]}، ${this.count()}`);
  }
  taste(n) {
    const svgs = this.el.querySelectorAll(`.cat[data-n="${n ?? ''}"] svg.ob`);
    const kinds = n === null ? ['shawarma', 'burger', 'pizza', 'kebab'] : [CATS[n][1]];
    svgs.forEach((e, i) => this.m.running(`food-${n}-${i}`) || this.m.go(`food-${n}-${i}`, { from: 0, to: 1, ms: 800 + i * 90, even: true, put: (t) => playFood(e, kinds[i], i ? late(t, (i * 90) / 800) : t) }));
  }
  sift(k) {
    const s = this.s;
    s.q = k ? (s.q.includes(k) ? s.q.filter((x) => x !== k) : [...s.q, k]) : [];
    for (const b of this.el.querySelectorAll('.chip')) b.setAttribute('aria-pressed', s.q.includes(b.dataset.k));
    const l = this.$('.part > div:last-child .list');
    l.parentElement.querySelector('.cnt').textContent = this.count();
    this.trade(l, this.listHtml());
    this.html = this.homeHtml();
    this.say(this.count());
  }
  ring(move) {
    const el = this.$('.ring');
    if (!el) return;
    const b = this.$('.cat[aria-pressed="true"]');
    const t = b.firstElementChild;
    const x = t.offsetLeft + (t.offsetParent === b ? b.offsetLeft : 0);
    const y = t.offsetTop + (t.offsetParent === b ? b.offsetTop : 0);
    const rail = el.parentElement;
    const all = this.s.cat === null;
    /* «الكل» is held at the start of the row, so its own place is where it rests with the row at its start. */
    const home = rail.clientWidth - 16 - (parseFloat(getComputedStyle(b).width) - 24 + t.offsetWidth) / 2;
    const at = all && move ? home : x;
    el.classList.toggle('top', all || move);
    const to = { l: at - 4, r: at + t.offsetWidth + 4 };
    const was = this.cedge || to;
    this.cedge = { ...was };
    const paint = () => (el.style.cssText = `top:${y - 4}px;height:${t.offsetHeight + 8}px;width:${Math.max(24, this.cedge.r - this.cedge.l)}px;transform:translateX(${this.cedge.l}px)`);
    const left = to.l < was.l;
    for (const side of ['l', 'r']) {
      if (move) this.m.go(`ring-${side}`, { from: was[side], to: to[side], spring: (side === 'l') === left ? 'lead' : 'trail', eps: 0.2, put: (v) => ((this.cedge[side] = v), paint()), done: () => this.m.running(side === 'l' ? 'ring-r' : 'ring-l') || el.classList.toggle('top', this.s.cat === null) });
      else (this.m.items.delete(`ring-${side}`), (this.cedge[side] = to[side]));
    }
    paint();
    const mid = all ? 0 : Math.min(0, Math.max(rail.clientWidth - rail.scrollWidth, x + t.offsetWidth / 2 - rail.clientWidth / 2));
    if (move) this.m.go('rail', { from: rail.scrollLeft, to: mid, spring: 'sheet', eps: 0.4, put: (v) => (rail.scrollLeft = v), done: () => all && !this.m.running('ring-l') && !this.m.running('ring-r') && this.ring(false) });
    else if (this.s.cat !== null) rail.scrollLeft = mid;
  }
  pips() {
    const c = this.$('.cats .rail');
    if (c && !c.held) {
      c.held = true;
      c.addEventListener('scroll', () => this.s.cat === null && !this.m.running('ring-l') && !this.m.running('ring-r') && this.ring(false));
    }
    const r = [...this.el.querySelectorAll('.bns')].at(-1);
    if (!r || r.held) return;
    r.held = true;
    r.addEventListener('scroll', () => {
      const n = Math.round(Math.abs(r.scrollLeft) / (r.firstChild.offsetWidth + 12)) % BANNERS.length;
      [...r.nextElementSibling.children].forEach((p, i) => p.classList.toggle('on', i === n));
    });
    const step = () => r.firstChild.offsetWidth + 12;
    r.addEventListener('scrollend', () => {
      const n = Math.round(Math.abs(r.scrollLeft) / step());
      if (n >= BANNERS.length && !this.m.running('ads')) r.scrollLeft = -(n - BANNERS.length) * step();
    });
    this.auto();
  }
  /* The banners turn by themselves, and wait while a finger, a page or another tab is over them. */
  auto(wait = 4500) {
    clearTimeout(this.turnT);
    if (this.still) return;
    this.turnT = setTimeout(() => {
      if (!this.el.isConnected) return;
      const r = [...this.el.querySelectorAll('.bns')].at(-1);
      const y = r && this.rect(r).y;
      if (r && !LIVE.calm && !document.hidden && !this.held && !this.layers.length && !this.signEl && !this.tab && !this.ask && y > this.top && y < this.h - this.navH - 80) this.turn(r);
      this.auto();
    }, wait / LIVE.rate);
  }
  turn(r) {
    this.auto();
    const step = r.firstChild.offsetWidth + 12;
    const n = Math.round(Math.abs(r.scrollLeft) / step) + 1;
    r.style.scrollSnapType = 'none';
    this.m.go('ads', { from: r.scrollLeft, to: -n * step, spring: 'sheet', eps: 0.4, put: (x) => (r.scrollLeft = x), done: () => {
      if (n >= BANNERS.length) r.scrollLeft = -(n - BANNERS.length) * step;
      r.style.scrollSnapType = '';
    } });
  }
  /* The hand takes the row over: it stays where he put it. */
  hold(on) {
    this.held = on;
    if (on && this.m.running('ads')) {
      this.m.items.delete('ads');
      for (const r of this.el.querySelectorAll('.bns')) r.style.scrollSnapType = '';
    }
    this.auto(8000);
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
      box.insertAdjacentHTML('afterbegin', s.many ? `<button class="od wide" data-a="orders" data-key="many"><span class="many">${s.many}</span><span class="g"><b>طلباتك الجارية</b><small class="ell">بيت المشاوي، شاورما الزاوية</small></span>${ic('chevronLeft', 18)}</button>` : `<button class="od wide" data-a="order" data-key="one"><span class="lg"><img class="hdf" src="${FOX[`head-${HEAD[this.status]}`]}" alt=""></span><span class="g"><small class="ell"><span class="pre">طلبك من </span>${r.n}<span class="tm"> · 1:25 م</span></small><b class="sw"><i class="ell">${STATUS[this.status]}</i></b></span>${ic('chevronLeft', 18)}</button>`);
      od = box.firstChild;
    }
    let ct = box.querySelector('.ct');
    if (!s.cart) (ct?.remove(), (ct = null));
    const fresh = s.cart && !ct;
    if (fresh) {
      box.insertAdjacentHTML('beforeend', `<div class="ct">${this.cartHtml(false)}</div>`);
      ct = box.lastChild;
    }
    if (ct) this.nums(move && !fresh);
    /* Measured in the narrow form; with little room the order keeps its status alone, always beside the cart. */
    box.classList.remove('l1', 'l2');
    box.classList.toggle('duo', !!(od && ct));
    const tm = od?.querySelector('.tm');
    if (tm) tm.style.display = this.status > 0 && this.status < 4 ? '' : 'none';
    const W = this.w - 32;
    this.tight = 0;
    if (od && ct) {
      ct.firstChild.classList.add('tight');
      ct.style.width = 'max-content';
      this.tight = ct.offsetWidth;
      od.style.width = `${W - this.tight - 8}px`;
      for (const c of ['l1', 'l2']) if ([...od.querySelectorAll('.ell')].some((t) => t.scrollWidth > t.clientWidth)) box.classList.add(c);
    }
    if (od) od.style.width = `${ct ? W - this.tight - 8 : W}px`;
    const h = Math.max(od?.offsetHeight || 0, ct?.offsetHeight || 0, 60);
    this.barH = h;
    box.style.height = `${this.barH}px`;
    if (fresh && move) this.m.go('ct', { from: 0, to: 1, spring: 'soft', put: (x) => (ct.style.transform = `translateY(${(1 - x) * 90}px)`) });
    this.want = null;
    this.bar(move);
  }
  /* The thin order bar takes over when the card has scrolled away, or on the search tab. */
  bar(move) {
    const c = this.$('.ocw');
    const gone = c && this.H + c.offsetTop + c.offsetHeight - this.$('.scroll').scrollTop < this.top + this.$('.find').offsetHeight + 12;
    const want = this.s.order && (gone || this.tab === 1) ? 1 : 0;
    if (want === this.want) return;
    this.want = want;
    const put = (x) => ((this.P = x), this.placeBars());
    if (move) this.m.go('bar', { from: this.P, to: want, spring: 'soft', put });
    else (this.m.items.delete('bar'), put(want));
  }
  placeBars() {
    const box = this.$('.bars');
    const od = box.querySelector('.od');
    const ct = box.querySelector('.ct');
    const p = this.P;
    const q = clamp(p);
    box.style.setProperty('--p', ct ? 1 : q);
    if (od) {
      od.style.bottom = '0';
      od.style.transform = `translateY(${(1 - p) * 110}px)`;
      od.style.opacity = clamp(q * 4);
      od.style.pointerEvents = q > 0.5 ? '' : 'none';
      od.inert = q < 0.5;
    }
    if (!ct) return;
    const share = od;
    ct.style.width = `${share ? lerp(this.w - 32, this.tight, p) : this.w - 32}px`;
    ct.firstChild.classList.toggle('tight', !!share && q > 0.5);
    ct.querySelector('.q').style.opacity = share ? Math.abs(2 * q - 1) : 1;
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
  swap(box, html, key = 'swap') {
    const old = box.lastChild;
    [...box.children].slice(0, -1).forEach((x) => x.remove());
    old.classList.add('out');
    box.insertAdjacentHTML('beforeend', html);
    const now = box.lastChild;
    this.m.go(key, { from: 0, to: 1, ms: 320, put: (x) => ((old.style.opacity = clamp(1 - x * 2)), (old.style.transform = `translateY(${-10 * x}px)`), (now.style.opacity = clamp(x * 2 - 1)), (now.style.transform = `translateY(${10 * (1 - x)}px)`)), done: () => old.remove() });
  }
  nextStatus() {
    this.status = (this.status + 1) % STATUS.length;
    const st = this.status;
    const put = (q, t, key) => {
      const b = this.$(q);
      if (b) this.swap(b, `<i class="ell">${t}</i>`, key);
    };
    put('.od .sw', STATUS[st], 'swap-bar');
    put('.oc .stt', STATUS[st], 'swap-card');
    const oc = this.$('.oc');
    if (oc) oc.dataset.st = st;
    const w = this.$('.oc .when');
    if (w && w.textContent !== WHEN[st].k + WHEN[st].v) {
      w.firstElementChild.textContent = WHEN[st].k;
      this.swap(w.querySelector('.sw'), `<i>${WHEN[st].v}</i>`, 'swap-when');
    }
    const f = this.$('.oc .fx');
    if (f) {
      [...f.children].slice(0, -1).forEach((x) => x.remove());
      const old = f.lastElementChild;
      f.insertAdjacentHTML('beforeend', tripFox(st));
      const now = f.lastElementChild;
      /* He leaves to the left, the way the order goes, and the next one comes from the right. */
      const put = (x) => {
        old.style.cssText = `opacity:${clamp(1 - x * 2)};transform:translateX(${-x * 24}%)`;
        now.style.cssText = `opacity:${clamp(x * 2 - 0.5)};transform:translateX(${(1 - x) * 34}%)`;
      };
      this.m.go('fx', { from: 0, to: 1, spring: 'soft', put, done: () => (old.remove(), now.removeAttribute('style')) });
    }
    const head = this.$('.od .hdf');
    if (head) head.src = FOX[`head-${HEAD[st]}`];
    this.el.querySelector('.oc')?.querySelectorAll('.stg u').forEach((u, i) => {
      const to = i <= st ? 1 : 0;
      u.at ??= +/scaleX\((.+)\)/.exec(u.style.transform)[1];
      if (u.at !== to || this.m.running(`stg-${i}`)) this.m.go(`stg-${i}`, { from: u.at, to, spring: 'sheet', put: (x) => ((u.at = x), (u.style.transform = `scaleX(${x})`)) });
    });
    if (!this.ask) this.html = this.homeHtml();
    if (!this.m.running('bar')) this.bars(false);
    this.say(STATUS[st]);
  }

  /* ---- the tabs: the front edge leads, the back edge follows ---- */
  ink(move) {
    const bs = [...this.el.querySelectorAll('.nav button')];
    bs.forEach((b, i) => (b.classList.toggle('on', i === this.tab), b.setAttribute('aria-current', i === this.tab ? 'page' : 'false')));
    const el = this.$('.ink');
    el.style.width = '';
    const W = el.offsetWidth;
    const mid = (b) => b.offsetLeft + b.offsetWidth / 2;
    const to = mid(bs[this.tab]);
    /* The circle: its two edges, how far it is lifted, and its size. */
    const o = (this.ball ??= { l: to - W / 2, r: to + W / 2, y: 0, s: 1 });
    const paint = () => {
      const w = Math.max(24, o.r - o.l);
      el.style.transform = `translate(${o.l}px,${o.y}px) scale(${o.s})`;
      el.style.width = `${w}px`;
      el.style.setProperty('--hot', this.look.go === 'hop' ? clamp((0.75 - o.s) / 0.4) : 0);
      for (const b of bs) {
        const c = mid(b);
        const on = clamp((Math.min(o.r, c + 14) - Math.max(o.l, c - 14)) / 28) * clamp(o.s * 1.6 - 0.6);
        b.style.setProperty('--on', on);
        b.firstElementChild.style.transform = this.look.go === 'ink' ? '' : `translateY(${-6 * Math.sin(Math.PI * on) * (b === bs[this.tab] ? 1 : 0)}px)`;
      }
    };
    for (const k of ['ink-l', 'ink-r', 'ink-p']) this.m.items.delete(k);
    const end = { l: to - W / 2, r: to + W / 2, y: 0, s: 1 };
    if (!move) Object.assign(o, end);
    else if (this.look.go === 'ink') {
      Object.assign(o, { y: 0, s: 1 });
      const left = end.l < o.l;
      for (const side of ['l', 'r']) this.m.go(`ink-${side}`, { from: o[side], to: end[side], spring: (side === 'l') === left ? 'lead' : 'trail', eps: 0.2, put: (x) => ((o[side] = x), paint()) });
    } else {
      const was = { ...o };
      const x0 = (o.l + o.r) / 2;
      const at = (x) => ((o.l = x - W / 2), (o.r = x + W / 2));
      /* It closes to an ember, the ember flies, and opens where he pressed. */
      const low = 0.2;
      const hop = (p) => {
        const go = clamp((p - 0.16) / 0.52);
        at(lerp(x0, to, go * go * (3 - 2 * go)));
        o.y = was.y * (1 - p) - 12 * Math.sin(Math.PI * go);
        const open = clamp((p - 0.62) / 0.38);
        o.s = p < 0.62 ? lerp(was.s, low, clamp(p / 0.24)) : lerp(low, 1, 1 - (1 - open) ** 3) + 0.08 * Math.sin(Math.PI * open);
      };
      /* It goes out here and lights up there. */
      const pop = (p) => (p < 0.4 ? (at(x0), (o.s = was.s * (1 - p / 0.4))) : (at(to), (o.s = 1 + 0.12 * Math.sin(Math.PI * clamp((p - 0.4) / 0.6)) - (1 - clamp((p - 0.4) / 0.35)) ** 2)), (o.y = 0));
      const f = this.look.go === 'hop' ? hop : pop;
      if (x0 !== to || o.s !== 1 || o.y) this.m.go('ink-p', { from: 0, to: 1, ms: this.look.go === 'hop' ? 460 : 380, even: true, put: (t) => (f(t), paint()), done: () => (Object.assign(o, end), paint()) });
    }
    paint();
  }
  toTab(n, move = true) {
    if (n === this.tab) {
      if (n === 0 && !this.ask && this.s.cat !== null) this.choose(null);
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
    this.bar(move);
    this.ink(move);
  }
  tabHtml(n) {
    if (n === 1) return `<div class="plain"><div class="in"><h2>البحث</h2>${this.ask ? empty('locate', 'أين نوصل طلبك؟', 'حدّد مكان التوصيل أولاً، لنبحث في المطاعم التي توصل إليك.', btn('b1', 'tab', 'تحديد المكان', { icon: 'pin', more: 'data-n="0"' })) : `<div class="box">${ic('search')}<span>ابحث عن مطعم أو صنف</span></div>${LATER}`}</div></div>`;
    if (n === 2 && this.s.bare) return `<div class="plain"><div class="in"><h2>طلباتي</h2></div>${empty('no-orders', 'لم تطلب شيئاً بعد', 'ستجد طلباتك هنا، وتعيد ما أعجبك بضغطة.', btn('b1', 'tab', 'تصفّح المطاعم', { more: 'data-n="0"' }))}</div>`;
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
    const ra = pic ? parseFloat(style.borderRadius) || 24 : from.classList.contains('open') ? 16 : Math.min(a.h / 2, parseFloat(style.borderRadius) || 16);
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
    /* What the tabs covered stays covered while it leaves its place. */
    const under = !panel && !up ? Math.min(this.navH, Math.max(0, a.y + a.h - (this.h - this.navH))) : 0;
    const put = (v) => {
      const p = clamp(v);
      layer.style.clipPath = under && p < 0.3 ? `inset(0 0 ${this.navH * (1 - p / 0.3)}px 0)` : '';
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
  heart(b) {
    if (!this.s.user) return this.sign(`سجّل الدخول لحفظ ${byId(b.dataset.id).n} في المفضلة`);
    const id = b.dataset.id;
    this.love(id, !this.loves.has(id));
    const turn = (this.hz[id] = (this.hz[id] || 0) + 1);
    this.m.after(this.wait ?? 700, () => {
      if (turn !== this.hz[id]) return;
      const on = this.loves.has(id);
      if (this.ok) return this.saved[on ? 'add' : 'delete'](id);
      if (on === this.saved.has(id)) return;
      this.love(id, !on);
      this.tip('تعذّر حفظ المفضلة. حاول مرة أخرى.');
    });
  }
  love(id, on) {
    this.loves[on ? 'add' : 'delete'](id);
    this.html = this.homeHtml();
    [...this.el.querySelectorAll(`.ht[data-id="${id}"]`)].forEach((x, i) => {
      x.setAttribute('aria-pressed', on);
      x.setAttribute('aria-label', `${on ? 'إزالة من المفضلة' : 'أضف إلى المفضلة'}: ${byId(id).n}`);
      const f = x.querySelector('i');
      this.m.go(`heart-${id}-${i}`, { from: on ? 0 : 1, to: on ? 1 : 0, spring: on ? 'settle' : 'lead', put: (v) => ((f.style.transform = `scale(${Math.max(0, v)})`), (f.style.opacity = clamp(v * 6))) });
    });
    this.say(on ? 'أُضيف إلى المفضلة' : 'أُزيل من المفضلة');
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
    was.innerHTML = LOAD;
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
    e.innerHTML = LOAD.replace('ld', 'ld on');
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
  /* The answer shows on the pressed button; a full cart is asked about first. */
  again(b, sure = false) {
    if (b.classList.contains('busy')) return;
    if (this.s.cart && !sure) {
      const to = byId(AGAIN[b.dataset.n].id).n;
      this.asked = b;
      this.open(b, { panel: true, cls: '', html: `<div class="in" style="gap:12px"><h2 style="font:var(--type-heading)">سلتك فيها ${{ 1: 'صنف واحد', 2: 'صنفان' }[this.s.cart.n] || `${this.s.cart.n} أصناف`} من ${this.s.cart.from || 'شاورما الزاوية'}</h2><p>هل تفرغها وتبدأ سلة جديدة من ${to}؟</p>${btn('b1', 'fresh', 'سلة جديدة')}${btn('b2', 'back', 'إلغاء')}</div>` });
      return;
    }
    b.classList.add('busy');
    this.m.after(this.wait ?? 800, () => {
      b.classList.remove('busy');
      if (!this.ok) return this.tip('تعذّرت إعادة الطلب. حاول مرة أخرى.');
      const i = +b.dataset.n;
      this.s.again = i;
      const box = b.closest('.rail');
      [...box.children].forEach((c, n) => {
        const t = document.createElement('div');
        t.innerHTML = this.againHtml(AGAIN[n], n);
        const [x, y] = [c.querySelector('.ag1'), t.querySelector('.ag1')];
        if (x.dataset.a !== y.dataset.a) x.replaceWith(y);
      });
      const { miss = null, now, id, n, v } = AGAIN[i];
      const note = this.$('.miss');
      this.s.miss = miss;
      note.innerHTML = miss ? this.missHtml(miss) : '';
      if (miss) this.m.go('miss', { from: 0, to: 1, ms: 320, put: (x) => (note.style.opacity = x) });
      this.html = this.homeHtml();
      this.set({ cart: { ...(now || { n, v }), from: byId(id).n } });
      this.say(miss ? note.textContent : 'أُضيفت أصناف طلبك إلى السلة');
    });
  }
  freshCart() {
    this.back();
    this.again(this.asked, true);
  }
  online(b) {
    if (b.classList.contains('busy')) return;
    b.classList.add('busy');
    this.m.after(1000, () => {
      b.classList.remove('busy');
      if (this.ok) this.set({ warns: this.s.warns.filter((w) => w !== 'net'), off: false });
    });
  }
  /* The phone's own back button. */
  hw() {
    if (this.signEl) this.rise(0);
    else if (this.layers.some((l) => !l.closing)) this.back();
    else if (this.tab) this.toTab(0);
    else if (!this.ask && this.s.cat !== null) this.choose(null);
  }
  add(p) {
    const c = this.s.cart || { n: 0, v: 0 };
    this.set({ cart: { ...c, from: c.from || this.$('.rest .who h2')?.textContent, n: c.n + 1, v: c.v + p } });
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
  /* While he pulls, the mark fills with the pull; let go, it goes on by itself. */
  fill(x) {
    const w = this.$('.wait');
    w.style.opacity = clamp((x - 34) / 22);
    w.style.transform = `scale(${lerp(0.6, 1, clamp((x - 34) / 26))})`;
    w.style.setProperty('--f', clamp((x - 26) / 34));
  }
  refresh() {
    if (this.fresh) return;
    this.fresh = true;
    const w = this.$('.wait');
    const back = (to, done) => this.m.go('pull', { from: this.pull, to, spring: 'sheet', eps: 0.3, put: (x) => ((this.pull = x), this.fill(x), this.place()), done });
    back(64);
    w.classList.add('run');
    this.m.after(1300, () => back(0, () => ((this.fresh = false), w.classList.remove('run'), this.say('حُدّثت القائمة'))));
  }

  press(b) {
    const a = b.dataset.a;
    if (a === 'bell' && !this.s.user) return this.sign('سجّل الدخول لترى إشعاراتك');
    if (a === 'again') return this.again(b);
    const page = { rest: () => this.restPage(byId(b.dataset.id)), place: () => this.placePanel(), map: () => this.mapPage(),
      search: () => ({ html: `<div class="in"><div class="ph0"><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button><div class="box">${ic('search')}<span>ابحث عن مطعم أو صنف</span></div></div>${LATER}</div>` }),
      all: () => ({ html: `<div class="in"><div class="ph0" style="justify-content:flex-start"><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button><h2>${SECTIONS[b.dataset.n][0]}</h2></div><div style="margin-inline:-16px">${SECTIONS[b.dataset.n][1].map((id) => this.rowHtml(byId(id))).join('')}</div></div>` }),
      bell: () => ({ html: `<div class="in"><div class="ph0" style="justify-content:flex-start"><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button><h2>الإشعارات</h2></div>${this.s.bare ? empty('no-notifications', 'لا إشعارات بعد', 'سنخبرك هنا عن طلباتك والعروض القريبة منك.', btn('b1', 'back', 'تصفّح المطاعم')) : LATER}</div>` }),
      cart: () => ({ html: `<div class="in" data-in><div class="ph0" style="justify-content:flex-start"><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button><h2>السلة</h2></div>${LATER}</div>` }),
      order: () => ({ html: `<div class="in" data-in><div class="ph0" style="justify-content:flex-start"><button class="rb" data-a="back" aria-label="رجوع">${ic('chevronRight')}</button><h2>${STATUS[this.status]}</h2></div>${LATER}</div>` }),
      ...Object.fromEntries([['office', 'مكتب FOX DROP', 'الموقع على الخريطة وساعات العمل.'], ['terms', 'الشروط والخصوصية', 'النص، وتحته «أوافق» حين تكون الشروط جديدة.'], ['help', 'المساعدة', 'اتصال وواتساب.']].map(([k, t, d]) => [k, () => ({ panel: true, cls: '', html: `<div class="in"><div class="ph0"><h2>${t}</h2><button class="rb" data-a="back" aria-label="إغلاق">${ic('close')}</button></div>${k === 'office' && this.s.warns[0] === 'dues' ? `<p style="font:var(--type-strong);padding-bottom:8px">عليك ${money(120)} لـ FOX DROP. ادفعه في المكتب ليُفك الحظر تلقائياً.</p>` : ''}<p style="color:var(--color-text-2);padding-bottom:12px">${d}</p>${LATER}</div>` })])),
      orders: () => ({ panel: true, cls: '', html: `<div class="in"><div class="ph0"><h2>الطلبات الجارية</h2><button class="rb" data-a="back" aria-label="إغلاق">${ic('close')}</button></div>${[['mashawi', STATUS[1]], ['zawya', STATUS[3]]].map(([id, t]) => `<button class="pl wide">${logo(byId(id), false)}<span class="g"><b>${t}</b><small>طلبك من ${byId(id).n}</small></span>${ic('chevronLeft', 18)}</button>`).join('')}</div>` }) }[a];
    if (page) {
      this.open(b, page());
      if (a === 'rest') this.foot(false);
      return;
    }
    const why = this.tab === 2 ? 'سجّل الدخول لترى طلباتك' : this.tab === 3 ? 'سجّل الدخول لتحفظ عناوينك وأكوادك ومفضلتك' : 'سجّل الدخول لتختار من عناوينك';
    ({ back: () => this.back(), cat: () => this.choose(b.dataset.n === '' ? null : +b.dataset.n), sift: () => this.sift(b.dataset.k), unsift: () => this.sift(null), online: () => this.online(b), fresh: () => this.freshCart(), tab: () => this.toTab(+b.dataset.n), heart: () => this.heart(b), vote: () => this.vote(), here: () => this.here(), reload: () => this.reload(), sign: () => this.sign(why), signoff: () => this.rise(0), code: () => this.code(b), pick: () => this.pick(b), pin: () => this.arrive('حي السوق'), add: () => this.add(+b.dataset.p) })[a]?.();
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
    el.addEventListener('keydown', (e) => e.key === 'Escape' && this.hw());
    const sc = this.$('.scroll');
    sc.addEventListener('scroll', () => this.mask());
    for (const k of ['wheel', 'touchstart', 'mousedown']) el.addEventListener(k, () => (this.m.items.delete('glide'), this.m.items.delete('rail'), this.hold(k !== 'wheel')), { passive: true });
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
          this.pull = 96 * (1 - Math.exp(-dy / 120));
          this.fill(this.pull);
          this.place();
        } else if (d.mouse) sc.scrollTop = d.top - dy;
      }
    };
    const end = () => {
      if (this.held) this.hold(false);
      if (d?.rail) d.rail.style.scrollSnapType = '';
      if (d && this.pull && !this.fresh) {
        if (this.pull > 52) this.refresh();
        else this.m.go('pull', { from: this.pull, to: 0, spring: 'sheet', eps: 0.3, put: (x) => ((this.pull = x), this.fill(x), this.place()) });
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
