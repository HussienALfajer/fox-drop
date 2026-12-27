def load(p): return open(p,encoding='utf8').read()
def save(p,s): open(p,'w',encoding='utf8').write(s)
NB='\u00a0'
p='src/data.js'; s=load(p)
def r(a,b,cnt=None):
    global s
    assert a in s,a[:90]
    s=s.replace(a,b)
r("c: 'برغر، بطاطا'","c: 'برغر، دجاج'"); r("c: 'فلافل، فطور'","c: 'فلافل، شاورما'"); r("c: 'دجاج', r","c: 'دجاج، مشاوي', r")
i=s.index("const SECTIONS"); j=s.index("const BANNERS")
s=s[:i]+"""const SECTIONS = [['الأقرب إليك', ['zawya', 'saha', 'khayr', 'souq', 'rabee'], 'أقرب المطاعم إلى مكان التوصيل'], ['العروض', ['souq', 'mashawi'], 'مطاعم عليها كود خصم الآن'], ['الأكثر طلباً', ['zawya', 'halab', 'saha', 'madina'], 'ما طلبه أهل اعزاز هذا الأسبوع'], ['جديد على FOX DROP', ['souq', 'khodra'], 'انضمت إلينا هذا الشهر']];
const AGAIN = [{ id: 'saha', v: 215, n: 3, t: '3 أصناف', d: 'منذ يومين' }, { id: 'zawya', v: 145, n: 2, t: 'صنفان', d: 'منذ 5 أيام' }, { id: 'halab', v: 90, n: 1, t: 'صنف واحد', d: 'منذ 6 أيام' }];
const SIFT = [['open', 'مفتوح الآن', (r, s) => !r.shut && !s.shut], ['free', 'توصيل مجاني', (r) => !r.f], ['deal', 'عروض', (r) => SECTIONS[1][1].includes(r.id)]];
"""+s[j:]
r("const HOURS =","const STATUS2 = ['أرسلنا طلبك إلى بيت المشاوي', 'يصل حوالي 1:25"+NB+"م', 'ينتظر الكابتن', 'الكابتن أحمد استلم طلبك', 'جهّز 410"+NB+"₺'];\nconst HOURS =")
r("/* Solar Linear with the ember, as","/* Solar Linear with the ember, as")
r("  locate: {","  bell: { d: 'M18.750 9.710v-.705C18.750 5.136 15.726 2 12 2S5.250 5.136 5.250 9.005v.705a4.400 4.400 0 0 1-.692 2.375L3.450 13.810c-1.011 1.575-.239 3.716 1.520 4.214a25.800 25.800 0 0 0 14.060 0c1.759-.498 2.531-2.639 1.520-4.213l-1.108-1.725a4.400 4.400 0 0 1-.693-2.375Z', ember: 'M7.500 19c.655 1.748 2.422 3 4.500 3s3.845-1.252 4.500-3' },\n  locate: {")
save(p,s)

p='src/screen.js'; s=load(p)
r("STATUS, FOX","STATUS, STATUS2, AGAIN, SIFT, FOX")
r("many: 0, warns: []","many: 0, cat: null, q: [], again: null, warns: []")
r("  shut: { shut: true },","  shut: { shut: true },\n  cat: { user: true, label: 'البيت، حي المحطة', cat: 0 },\n  catOrder: { user: true, label: 'البيت، حي المحطة', cat: 2, order: 1, cart: { n: 2, v: 145 } },\n  catNone: { cat: 7, q: ['open'] },")
r("""<div class="mask"></div>""","""<div class="mask"></div><div class="strip"></div>""")
r("    this.fit(this.w);\n    this.jump(state);","    this.base = small ? 30 : 54;\n    this.T = 0;\n    this.P = 0;\n    el.style.setProperty('--top0', `${this.base}px`);\n    this.fit(this.w);\n    this.jump(state);")
r("  get ask() {","  get top() {\n    return this.base + this.T;\n  }\n  get ask() {")
# scene: the strongest message only
r("""      if (s.warns.includes('stop')) return 'emergency-stop';
      if (s.warns.includes('dues')) return 'code-attempts-spent';
      if (s.off) return 'offline';
      return s.shut || s.warns.includes('hours') ? 'asleep' : this.hour;""","""      const w = s.warns[0];
      return { stop: 'emergency-stop', dues: 'code-attempts-spent', net: 'offline', hours: 'asleep' }[w] || (s.shut ? 'asleep' : this.hour);""")
# draw
r("      body.className = `body${this.ask ? ' ask' : ''}`;","      body.className = `body${this.ask ? ' ask' : ''}${s.cat === null ? '' : ' sift'}`;\n      fresh = true;")
r("    const html = this.ask ? this.askHtml() : this.homeHtml();\n    if","    const html = this.ask ? this.askHtml() : this.homeHtml();\n    let fresh = false;\n    if")
r("    const lc = this.$('.body > .lc');\n    const H = this.ask ? Math.max","    const strip = this.strip();\n    const lc = this.$('.body > .lc');\n    const H = this.ask ? Math.max")
r("(this.small ? 100 : 150) + (this.big ? 14 : 0);","(this.small ? 100 : 150) + (this.big ? 14 : 0) + strip;")
r("    go('H', H);","    go('T', strip);\n    go('H', H);")
i=s.index("    body.style.paddingBottom ="); j=s.index("  place() {")
s=s[:i]+"""    body.style.paddingBottom = `${this.navH + 20 + (s.order || s.cart ? this.barH + 14 : 0)}px`;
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
    const link = (a, t) => `<button class="b3" data-a="${a}"><span class="tx">${t}</span>${DOTS}</button>`;
    const W = {
      stop: ['warn', 'alert', 'توقفنا مؤقتاً بسبب العاصفة. تصفّح الآن، واطلب حين نعود.', ''],
      dues: ['bad', 'alert', `حسابك محظور لأن عليك ${money(120)} لـ FOX DROP`, link('office', 'التفاصيل')],
      hours: ['info', 'clock', 'نستقبل الطلبات من الساعة 9:00\u00a0ص', ''],
      terms: ['info', 'edit', 'وافق على الشروط الجديدة لتتمكن من الطلب', link('terms', 'عرض')],
      net: ['calm', 'alert', 'لا يوجد اتصال. هذا آخر ما حُفظ في هاتفك.', link('online', 'إعادة المحاولة')],
    }[w];
    if (box.dataset.w !== (w || '')) {
      box.dataset.w = w || '';
      box.className = `strip ${W ? W[0] : ''}`;
      box.innerHTML = W ? `<div role="${w === 'stop' ? 'alert' : 'status'}">${ic(W[1], 18)}<span>${W[2]}</span>${W[3]}</div>` : '';
    }
    return W ? box.firstChild.offsetHeight : 0;
  }
"""+s[j:]
r("    const top = this.small ? 30 : 54;\n    const sky","    const top = this.top;\n    this.el.style.setProperty('--top', `${top}px`);\n    const sky")
r("const y = this.$('.scroll').scrollTop - (this.H - (this.small ? 30 : 54) - 20);","const y = this.$('.scroll').scrollTop - (this.H - this.top - 20);")
r("    if (f) f.style.borderRadius = y > 10 ? '0' : '';\n","    if (f) f.style.borderRadius = y > 10 ? '0' : '';\n    this.bar(!this.still);\n")
# home html
i=s.index("    const W = {\n      stop: `<div"); j=s.index("  pips() {")
s=s[:i]+"""    const order = (ids) => [...ids].map(byId).sort((a, b) => (a.shut ? 2 : a.s ? 1 : 0) - (b.shut ? 2 : b.s ? 1 : 0));
    const card = (r) => `<div class="cd${shutOf(r, s)}" data-id="${r.id}"><button class="open wide" data-a="rest" data-id="${r.id}"><span style="position:relative;display:block">${cover(r)}${badge(r, s)}</span><span class="un">${logo(r)}<span class="g"><span class="tt"><b class="ell">${r.n}</b>${rating(r)}</span><span class="cs ell">${r.c}</span></span></span>${meta(r)}</button>${heart(r, s)}</div>`;
    const head = (t, sub, n = null) => `<div class="sx"><div><h3>${t}</h3>${sub ? `<p>${sub}</p>` : ''}</div>${n === null ? '' : `<button class="b3" data-a="all" data-n="${n}" aria-label="عرض الكل: ${t}">عرض الكل</button>`}</div>`;
    const orders = s.order ? `<div class="ocw${s.many ? ' rail' : ''}">${this.orderHtml('mashawi', this.status)}${s.many ? this.orderHtml('zawya', 3) : ''}</div>` : '';
    const again = s.user && !s.bare ? `<section class="sec ag">${head('اطلب مرة أخرى', '')}<div class="rail">${AGAIN.map((a, i) => this.againHtml(a, i)).join('')}</div></section>` : '';
    const mix = ['shawarma', 'burger', 'pizza', 'kebab'].map((k) => `<img src="${food(k)}" alt="">`).join('');
    return `${find}${orders}<div class="bnw"><div class="rail bns" role="group" aria-label="البانرات">${BANNERS.map(([id, a, b, k, t]) => `<button class="bn wide" data-a="rest" data-id="${id}" style="${tint(t)}" aria-label="${a}، ${b}"><b>${a}</b><span>${b}</span><img src="${food(k)}" alt=""></button>`).join('')}</div><div class="pips" aria-hidden="true">${BANNERS.map((_, i) => `<i class="${i ? '' : 'on'}"></i>`).join('')}</div></div>${again}<i class="at"></i>
      <div class="cats"><div class="rail" role="group" aria-label="التصنيفات"><span class="ring"></span><button class="cat" data-a="cat" data-n="" aria-pressed="${s.cat === null}"><span class="mix">${mix}</span>الكل</button>${CATS.map(([n, k, t], i) => `<button class="cat" data-a="cat" data-n="${i}" aria-pressed="${s.cat === i}"><span style="${tint(t)}"><img src="${food(k)}" alt=""></span>${n}</button>`).join('')}</div></div>
      <div class="part"><div>${s.cat === null ? SECTIONS.map(([t, ids, sub], i) => `<section class="sec">${head(t, sub, ids.length > 2 ? i : null)}<div class="rail">${order(ids).map(card).join('')}</div></section>`).join('') : ''}${this.allHtml()}</div></div>`;
  }
  orderHtml(id, st) {
    const r = byId(id);
    return `<button class="oc wide" data-a="order" data-id="${id}"><span class="oh">${logo(r)}<span class="g"><small class="ell">طلبك من ${r.n}</small><b class="sw"><i class="ell">${STATUS[st]}</i></b><span class="sw sub"><i class="ell">${id === 'mashawi' ? STATUS2[st] : 'الكابتن سامر استلم طلبك'}</i></span></span></span><span class="stg" aria-label="المرحلة ${st + 1} من 5">${STATUS.map((_, i) => `<i><u style="transform:scaleX(${i <= st ? 1 : 0})"></u></i>`).join('')}</span><span class="of"><span>المبلغ نقداً <b>${money(id === 'mashawi' ? 410 : 145)}</b></span><span class="go">تتبع الطلب${ic('chevronLeft', 18)}</span></span></button>`;
  }
  againHtml(a, i) {
    const r = byId(a.id);
    const inn = this.s.again === i;
    return `<div class="ac"><div class="oh">${logo(r, false)}<span class="g"><b class="ell">${r.n}</b><small class="ell">${a.d} · ${a.t}</small></span></div><div class="of"><b>${money(a.v)}</b><button class="b2" data-a="${inn ? 'cart' : 'again'}" data-n="${i}" aria-label="${inn ? 'في السلة' : `أعد الطلب من ${r.n}`}"><span class="tx">${inn ? `${ic('check', 18)}<span>في السلة</span>` : '<span>أعد الطلب</span>'}</span>${DOTS}</button></div></div>`;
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
    return `<div class="none"><b>${s.q.length ? 'لا يوجد مطعم بهذه التصفية الآن' : `لا يوجد مطعم «${CATS[s.cat][0]}» يوصل إليك الآن`}</b>${s.q.length ? btn('b2', 'unsift', 'إزالة التصفية') : btn('b2', 'cat', 'عرض كل المطاعم', { more: 'data-n=""' })}</div>`;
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
    const at = this.catsAt();
    this.$('.body').classList.toggle('sift', n !== null);
    for (const b of this.el.querySelectorAll('.cat')) b.setAttribute('aria-pressed', b.dataset.n === String(n ?? ''));
    this.ring(true);
    const all = document.createElement('div');
    all.innerHTML = this.homeHtml();
    const beyond = y > at;
    if (beyond) sc.scrollTop = at;
    this.trade(this.$('.part'), all.querySelector('.part > div').innerHTML, beyond ? at - y : 0);
    this.html = this.homeHtml();
    if (!beyond && n !== null) this.m.go('glide', { from: y, to: at, spring: 'sheet', eps: 0.4, put: (x) => (sc.scrollTop = x) });
    else this.m.items.delete('glide');
    this.say(n === null ? 'كل المطاعم' : `${CATS[n][0]}، ${this.count()}`);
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
    const to = { l: x - 4, r: x + t.offsetWidth + 4 };
    const was = this.cedge || to;
    this.cedge = { ...was };
    const paint = () => (el.style.cssText = `top:${y - 4}px;height:${t.offsetHeight + 8}px;width:${Math.max(24, this.cedge.r - this.cedge.l)}px;transform:translateX(${this.cedge.l}px)`);
    const left = to.l < was.l;
    for (const side of ['l', 'r']) {
      if (move) this.m.go(`ring-${side}`, { from: was[side], to: to[side], spring: (side === 'l') === left ? 'lead' : 'trail', eps: 0.2, put: (v) => ((this.cedge[side] = v), paint()) });
      else (this.m.items.delete(`ring-${side}`), (this.cedge[side] = to[side]));
    }
    paint();
    const rail = el.parentElement;
    const mid = Math.min(0, Math.max(rail.clientWidth - rail.scrollWidth, x + t.offsetWidth / 2 - rail.clientWidth / 2));
    if (move) this.m.go('rail', { from: rail.scrollLeft, to: mid, spring: 'sheet', eps: 0.4, put: (v) => (rail.scrollLeft = v) });
    else if (this.s.cat !== null) rail.scrollLeft = mid;
  }
"""+s[j:]
r("""const find = `<div class="find"><button class="wide" data-a="search">${ic('search')}<span>ابحث عن مطعم أو صنف</span></button></div>`;""","""const find = `<div class="find"><button class="wide se" data-a="search">${ic('search')}<span class="ell">ابحث عن مطعم أو صنف</span></button><button class="bell" data-a="bell" aria-label="${s.user ? 'الإشعارات، 2 جديدان' : 'الإشعارات'}">${ic('bell')}${s.user ? '<i>2</i>' : ''}</button></div>`;""")
# bars
i=s.index("  bars(move) {"); j=s.index("  cartHtml(tight) {")
s=s[:i]+"""  bars(move) {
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
    }
    let ct = box.querySelector('.ct');
    if (!s.cart) (ct?.remove(), (ct = null));
    const fresh = s.cart && !ct;
    if (fresh) {
      box.insertAdjacentHTML('beforeend', `<div class="ct">${this.cartHtml(false)}</div>`);
      ct = box.lastChild;
    }
    if (ct) this.nums(move && !fresh);
    /* Measured in the narrow form; with no room for both in one line, the order goes above the cart. */
    const W = this.w - 32;
    this.tight = 0;
    this.pile = false;
    if (od && ct) {
      ct.firstChild.classList.add('tight');
      ct.style.width = 'max-content';
      this.tight = ct.offsetWidth;
      od.style.width = `${W - this.tight - 8}px`;
      this.pile = [...od.querySelectorAll('.ell')].some((t) => t.scrollWidth > t.clientWidth);
    }
    box.classList.toggle('pile', this.pile);
    if (od) od.style.width = `${this.pile || !ct ? W : W - this.tight - 8}px`;
    const h = Math.max(od?.offsetHeight || 0, ct?.offsetHeight || 0, 60);
    this.barH = this.pile ? od.offsetHeight + ct.offsetHeight + 8 : h;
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
      od.style.bottom = this.pile ? `${ct.offsetHeight + 8}px` : '0';
      od.style.transform = `translateY(${(1 - p) * 110}px)`;
      od.style.opacity = clamp(q * 4);
      od.style.pointerEvents = q > 0.5 ? '' : 'none';
      od.inert = q < 0.5;
    }
    if (!ct) return;
    const share = od && !this.pile;
    ct.style.width = `${share ? lerp(this.w - 32, this.tight, p) : this.w - 32}px`;
    ct.firstChild.classList.toggle('tight', !!share && q > 0.5);
    ct.querySelector('.q').style.opacity = share ? Math.abs(2 * q - 1) : 1;
  }
"""+s[j:]
# status
i=s.index("  nextStatus() {"); j=s.index("  /* ---- the tabs")
s=s[:i]+"""  nextStatus() {
    this.status = (this.status + 1) % STATUS.length;
    const st = this.status;
    const put = (q, t, key) => {
      const b = this.$(q);
      if (b) this.swap(b, `<i class="ell">${t}</i>`, key);
    };
    put('.od .sw', STATUS[st], 'swap-bar');
    put('.oc b.sw', STATUS[st], 'swap-card');
    put('.oc .sub', STATUS2[st], 'swap-sub');
    this.el.querySelector('.oc')?.querySelectorAll('.stg u').forEach((u, i) => {
      const to = i <= st ? 1 : 0;
      u.at ??= +/scaleX\\((.+)\\)/.exec(u.style.transform)[1];
      if (u.at !== to || this.m.running(`stg-${i}`)) this.m.go(`stg-${i}`, { from: u.at, to, spring: 'sheet', put: (x) => ((u.at = x), (u.style.transform = `scaleX(${x})`)) });
    });
    if (!this.ask) this.html = this.homeHtml();
    this.say(STATUS[st]);
  }

"""+s[j:]
r("  swap(box, html) {","  swap(box, html, key = 'swap') {")
r("    this.m.go('swap', {","    this.m.go(key, {")
r("    this.$('.bars').style.visibility = n > 1 ? 'hidden' : '';","    this.$('.bars').style.visibility = n > 1 ? 'hidden' : '';\n    this.bar(move);")
# actions
r("      cat: () => ({ html: `<div class=\"in\"><div class=\"ph0\" data-in style=\"justify-content:flex-start\"><button class=\"rb\" data-a=\"back\" aria-label=\"رجوع\">${ic('chevronRight')}</button><h2>${CATS[b.dataset.n][0]}</h2></div><span data-in style=\"display:grid\">${LATER}</span></div>` }),","      all: () => ({ html: `<div class=\"in\"><div class=\"ph0\" style=\"justify-content:flex-start\"><button class=\"rb\" data-a=\"back\" aria-label=\"رجوع\">${ic('chevronRight')}</button><h2>${SECTIONS[b.dataset.n][0]}</h2></div><div style=\"margin-inline:-16px\">${SECTIONS[b.dataset.n][1].map((id) => this.rowHtml(byId(id))).join('')}</div></div>` }),\n      bell: () => ({ html: `<div class=\"in\"><div class=\"ph0\" style=\"justify-content:flex-start\"><button class=\"rb\" data-a=\"back\" aria-label=\"رجوع\">${ic('chevronRight')}</button><h2>الإشعارات</h2></div>${LATER}</div>` }),\n      swapcart: () => null,")
r("      swapcart: () => null,\n","")
r("  press(b) {\n    const a = b.dataset.a;","  press(b) {\n    const a = b.dataset.a;\n    if (a === 'bell' && !this.s.user) return this.sign('سجّل الدخول لترى إشعاراتك');\n    if (a === 'again') return this.again(b);")
r("back: () => this.back(), tab:","back: () => this.back(), cat: () => this.choose(b.dataset.n === '' ? null : +b.dataset.n), sift: () => this.sift(b.dataset.k), unsift: () => this.sift(null), online: () => this.online(b), fresh: () => this.freshCart(), tab:")
r("  add(p) {","""  /* The answer shows on the pressed button; a full cart is asked about first. */
  again(b, sure = false) {
    if (b.classList.contains('busy')) return;
    if (this.s.cart && !sure) {
      const to = byId(AGAIN[b.dataset.n].id).n;
      this.asked = b;
      this.open(b, { panel: true, cls: '', html: `<div class="in" style="gap:12px"><h2 style="font:var(--type-heading)">سلتك فيها أصناف</h2><p>هل تفرغها وتبدأ سلة جديدة من ${to}؟</p>${btn('b1', 'fresh', 'سلة جديدة')}${btn('b2', 'back', 'إلغاء')}</div>` });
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
        const [x, y] = [c.querySelector('.b2'), t.querySelector('.b2')];
        if (x.dataset.a !== y.dataset.a) x.replaceWith(y);
      });
      this.html = this.homeHtml();
      this.set({ cart: { n: AGAIN[i].n, v: AGAIN[i].v } });
      this.say('أُضيفت أصناف طلبك إلى السلة');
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
  add(p) {""")
r("e.key === 'Escape' && (this.signEl ? this.rise(0) : this.back())","e.key === 'Escape' && this.hw()")
r("<p style=\"color:var(--color-text-2);padding-bottom:12px\">${d}</p>","${k === 'office' && this.s.warns[0] === 'dues' ? `<p style=\"font:var(--type-strong);padding-bottom:8px\">عليك ${money(120)} لـ FOX DROP. ادفعه في المكتب ليُفك الحظر تلقائياً.</p>` : ''}<p style=\"color:var(--color-text-2);padding-bottom:12px\">${d}</p>")
r("    sc.addEventListener('scroll', () => this.mask());","    sc.addEventListener('scroll', () => this.mask());\n    for (const k of ['wheel', 'touchstart', 'mousedown']) el.addEventListener(k, () => (this.m.items.delete('glide'), this.m.items.delete('rail')), { passive: true });")
save(p,s)

p='src/screen.css'; s=load(p)
s+="""
/* One message, over everything of the home, held while the page scrolls. */
.strip { position: absolute; z-index: 9; top: 0; inset-inline: 0; height: var(--top); overflow: hidden; }
.strip:empty { display: none; }
.strip > div { position: absolute; bottom: 0; inset-inline: 0; display: flex; align-items: center; gap: var(--space-sm); min-height: 48px; padding: 4px 16px; font: var(--type-label); }
.strip > div > span { flex: 1; min-width: 0; }
.strip .b3 { position: relative; display: grid; place-items: center; flex: none; min-width: 48px; padding: 0; color: inherit; font-weight: 700; }
.strip.warn { background: var(--color-warn-ground); color: var(--color-warn); }
.strip.bad { background: var(--color-bad-ground); color: var(--color-bad); }
.strip.info { background: var(--color-info-ground); color: var(--color-info); }
.strip.calm { background: var(--color-sunken); color: var(--color-text); }
.layer, .sign { --top: var(--top0); }
.find { display: flex; gap: var(--space-sm); }
.ph .find .se { flex: 1; width: auto; min-width: 0; }
.ph .find .bell { position: relative; flex: none; display: grid; place-items: center; width: 52px; padding: 0; color: var(--color-text); }
.sm .find .bell { width: 48px; }
.bell i { position: absolute; top: 4px; inset-inline-end: 2px; min-width: 20px; height: 20px; border-radius: 99px; background: var(--color-pick); color: var(--color-on-pick); font: 700 13px/20px var(--font-family); text-align: center; }

/* The order: a card while it is in sight, then the thin bar */
.ocw { padding: 4px 16px 12px; }
.ocw.rail > * { width: 300px; }
.ph .oc { display: grid; gap: var(--space-md); width: 100%; padding: 14px 16px 6px; border-radius: var(--radius-lg); background: var(--color-surface); box-shadow: inset 0 0 0 var(--stroke-thin) var(--color-line); }
.oh { display: flex; align-items: center; gap: var(--space-md); min-width: 0; }
.oh .g { flex: 1; min-width: 0; }
.oh .lg { width: 56px; height: 56px; }
.oh .lg img { width: 43px; }
.oh small, .oh .sub { display: block; font: var(--type-caption); color: var(--color-text-2); }
.oh .sub { font: var(--type-label); }
.oh b { display: block; font: var(--type-strong); }
.oc .oh b { font: var(--type-name); }
.stg { display: flex; gap: 5px; }
.stg i { flex: 1; height: 6px; border-radius: 9px; background: var(--color-divider); overflow: hidden; }
.stg u { display: block; height: 100%; border-radius: inherit; background: var(--color-action); transform-origin: right; }
.of { display: flex; align-items: center; justify-content: space-between; gap: var(--space-sm); min-height: var(--size-touch); font: var(--type-label); }
.of b { font: var(--type-strong); }
.oc .of { border-top: var(--stroke-thin) solid var(--color-divider); }
.oc .of > span:first-child { color: var(--color-text-2); }
.oc .of b { color: var(--color-text); }
.of .go { display: flex; align-items: center; gap: 2px; font-weight: 700; }
.ac { width: 252px; display: grid; gap: var(--space-sm); padding: 12px; border-radius: var(--radius-lg); background: var(--color-surface); box-shadow: inset 0 0 0 var(--stroke-thin) var(--color-line); }
.ac .oh .lg { width: 48px; height: 48px; }
.ac .oh .lg img { width: 37px; }
.ph .ac .b2 { width: auto; min-width: 124px; padding-inline: var(--space-lg); }
.bnw { padding-top: 4px; }

/* Heads, categories and the quick filters */
.sx { display: flex; align-items: flex-end; justify-content: space-between; gap: var(--space-md); padding: 0 16px var(--space-md); }
.sx > div { min-width: 0; }
.sx h3 { font: var(--type-heading); }
.sx p { font: var(--type-label); color: var(--color-text-2); }
.ph .sx .b3 { flex: none; margin-block: -12px; padding: 0; }
.sm .sx { padding-bottom: 6px; }
.sm .sx h3 { font: var(--type-name); }
.cats { position: relative; z-index: 4; padding-top: 14px; background: var(--color-canvas); }
.sm .cats { padding-top: 4px !important; }
.cats .rail { position: relative; padding-block: 6px 8px; }
.sift .cats { position: sticky; top: calc(var(--top) + var(--find) - 1px); box-shadow: 0 var(--stroke-thin) 0 var(--color-divider); padding-top: 0; }
.cat[aria-pressed='true'] { font-weight: 700 !important; }
.ph .cat { font: var(--type-label); }
.ring { position: absolute; left: 0; border: var(--stroke-thick) solid var(--color-pick); border-radius: calc(var(--radius-lg) + 3px); pointer-events: none; scroll-snap-align: none !important; }
.sm .ring { border-radius: calc(var(--radius-md) + 3px); }
.cat .mix { grid-template-columns: 1fr 1fr; gap: 0; padding: 8px; background: var(--color-surface); box-shadow: inset 0 0 0 var(--stroke-thin) var(--color-line); }
.cat .mix img { width: 27px; }
.sm .cat .mix { padding: 4px; }
.sm .cat .mix img { width: 20px; }
.part, .list { position: relative; }
.part { overflow: clip; }
.part > .old, .list > .old { position: absolute; top: 0; inset-inline: 0; pointer-events: none; }
.list { min-height: 420px; }
.sm .list { min-height: 300px; }
.chips0 { padding-block: 0; }
.ph .chip { display: grid; place-items: center; min-height: var(--size-touch); font: var(--type-label); }
.chip > span { display: flex; align-items: center; gap: 6px; min-height: 40px; padding: 0 16px; border-radius: 99px; background: var(--color-surface); box-shadow: inset 0 0 0 var(--stroke-thin) var(--color-outline); }
.chip svg { display: none; }
.chip[aria-pressed='true'] > span { background: var(--color-pick); color: var(--color-on-pick); box-shadow: none; padding-inline: 12px 16px; }
.chip[aria-pressed='true'] svg { display: block; }
.none { display: grid; justify-items: center; gap: var(--space-lg); padding: 40px 24px; text-align: center; }
.none b { font: var(--type-strong); }
.ph .none .b2 { width: auto; }

/* The two bars share one line and one movement */
.bars { display: block; }
.bars > * { position: absolute; bottom: 0; }
.bars::before { opacity: var(--p, 0); }
.ph .od { inset-inline-start: 0; }
.ph .ct { inset-inline-end: 0; }
"""
s=s.replace(".pile .ct { width: 100% !important; margin: 0 !important; }\n","").replace(".sm .bars:not(.pile):has(.tight) .od .lg { display: none; }\n","").replace(".sm .bars:has(.tight) .od { padding-inline-start: 20px !important; }\n","")
save(p,s)

p='src/page.js'; s=load(p)
r("['cart', 'سلة","['cat', 'تصنيف مختار', 'الشاشة نفسها: يثبت الصف تحت البحث وتتبدّل المطاعم.'], ['catOrder', 'تصنيف مع طلب وسلة', 'الطلب في شريطه الصغير بجانب السلة.'], ['catNone', 'تصفية بلا نتائج', 'السبب، وزر يزيل التصفية.'], ['cart', 'سلة")
r("'المطعم وحالة الطلب.'","'بطاقة بالمرحلة والمبلغ. بعد تمريرها يظهر شريط صغير.'"); r("'في سطر واحد بدل سطرين.'","'السلة في الأسفل، والطلب في بطاقته.'"); r("'العدد، والضغط يفتح القائمة.'","'بطاقتان متجاورتان، ثم شريط واحد بعددها.'")
r("'أسوأ حالة، بترتيب المواصفات.'","'تظهر الأهم وحدها، وتأتي التالية حين تنتهي.'")
r("  ['نتيجة التصويت'","  ['اختيار تصنيف', 'user', (s) => s.press(s.$('.cat[data-n=\"2\"]')), 530],\n  ['بطاقة الطلب إلى الشريط', 'both', (s) => ((s.$('.scroll').scrollTop = 330), s.bar(true)), 480],\n  ['إعادة الطلب', 'user', (s) => ((s.wait = 0), s.again(s.$('.ac .b2'))), 480],\n  ['نتيجة التصويت'")
r("((s.$('.scroll').scrollTop = 1290), s.press","((s.$('.scroll').scrollTop = s.$('.list').getBoundingClientRect().top - s.el.getBoundingClientRect().top - 300), s.press")
r("<li>في المطعم أضف","<li>اضغط تصنيفاً، ثم آخر، ثم «الكل». جرّب معها أزرار التصفية الثلاثة.</li><li>اختر «طلب نشط وسلة» ومرّر الصفحة: تتحول البطاقة إلى شريط صغير، وتعود حين ترجع.</li><li>اختر «زبون مسجّل» واضغط «أعد الطلب» مرة، ثم من طلب آخر.</li><li>في المطعم أضف")
r("""<button class="k do" data-do="status">""","""<button class="k do" data-do="back">زر الرجوع في الهاتف</button><button class="k do" data-do="status">""")
r("({ status:","({ back: () => phone.hw(), status:")
r("رد الخادم على القلب والتصويت وإعادة التحميل","رد الخادم على القلب والتصويت وإعادة الطلب والاتصال")
save(p,s)
p='look.mjs'; s=load(p)
r("'loading', 'cart'","'loading', 'cat', 'catOrder', 'catNone', 'cart'")
r("s.rect(bars).y : nav","(s.s.cart ? s.rect(s.$('.ct')).y : nav) : nav")
r("'button:not(.bn), .ell","'button:not(.bn):not(.b1 *), .strip > div, .ell")
save(p,s)
