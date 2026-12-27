def load(p): return open(p,encoding='utf8').read()
def save(p,s): open(p,'w',encoding='utf8').write(s)
def r(a,b,n=1):
    global s
    assert s.count(a)>=1,a[:120]
    s=s.replace(a,b) if n==0 else s.replace(a,b,n)
# build
p='build.mjs'; s=load(p)
r("const ICONS = {};","""for (const n of ['waiting', 'cooking', 'riding', 'at-door']) FOX[`order-${n}`] = svg(read(`${ROOT}docs/brand/character/order-stages/fox-order-${n}.svg`));
for (const n of ['smile', 'cooking', 'delivering', 'riding', 'happy']) FOX[`head-${n}`] = svg(read(`${ROOT}docs/brand/character/heads/fox-head-${n}.svg`));
for (const n of ['order-ready', 'no-results', 'no-notifications', 'no-orders']) FOX[n] = existsSync(`${HERE}fox/${n}.png`) ? await cut(`${HERE}fox/${n}.png`) : FOX['outside-zone'];
const PHOTO = {};
for (const n of ['shawarma', 'burger', 'kebab', 'pizza']) if (existsSync(`${HERE}photo/${n}.png`)) PHOTO[n] = `data:image/webp;base64,${(await sharp(`${HERE}photo/${n}.png`).resize(780).webp({ quality: 78 }).toBuffer()).toString('base64')}`;
const ICONS = {};""")
r("const FOX=${JSON.stringify(FOX)};","const FOX=${JSON.stringify(FOX)};const PHOTO=${JSON.stringify(PHOTO)};")
r("['motion', 'data', 'screen', 'page']","['motion', 'data', 'parts', 'screen', 'page']")
save(p,s)
# motion: a straight clock for drawn lines
p='src/motion.js'; s=load(p)
r("m.x = lerp(m.from, m.to, OUT(m.t / m.ms));","m.x = lerp(m.from, m.to, m.even ? m.t / m.ms : OUT(m.t / m.ms));")
r("go(key, { from, to, spring, ms, put, done, eps = 0.001 })","go(key, { from, to, spring, ms, even, put, done, eps = 0.001 })")
r("t: 0, ms, k:","t: 0, ms, even, k:")
save(p,s)
p='src/data.js'; s=load(p)
r("const STATUS2 =","const WHEN = [{ k: 'ننتظر رد', v: 'المطعم' }, { k: 'يصل حوالي', v: '1:25\u00a0م' }, { k: 'يصل حوالي', v: '1:25\u00a0م' }, { k: 'يصل حوالي', v: '1:25\u00a0م' }, { k: 'جهّز نقداً', v: '410\u00a0₺' }];\nconst STATUS2 =")
save(p,s)
p='src/screen.js'; s=load(p)
r("const BASE = { bare: false,","const BASE = { at: null, bare: false,")
r("  catNone: { cat: 7, q: ['open'] },","""  catNone: { cat: 7, q: ['open'] },
  fresh: { user: true, bare: true, label: 'حي المحطة' },
  bellNone: { user: true, bare: true, label: 'حي المحطة', at: 'bell' },
  ordersNone: { user: true, bare: true, label: 'حي المحطة', at: 'orders' },""")
r("const DOTS = '<span class=\"dots\" aria-hidden=\"true\"><i></i><i></i><i></i></span>';\n","")
r("${DOTS}","${LOAD}",0)
r("DOTS.replace('dots', 'dots on')","LOAD.replace('ld', 'ld on')")
r("was.innerHTML = DOTS","was.innerHTML = LOAD")
r('<span class="dots on"><i></i><i></i><i></i></span>',"${LOAD.replace('ld', 'ld on')}")
i=s.index("const cover = (r)"); j=s.index("\n",i); s=s[:i]+s[j+1:]
r("loves: new Set(['zawya']), tab","loves: new Set(['zawya']), saved: new Set(['zawya']), hz: {}, look: { ...LOOK }, tab")
r("{ theme = 'day', small","{ look, theme = 'day', small")
r("    this.hour = hour","    if (look) this.look = look;\n    this.hour = hour")
r('<nav class="nav" aria-label="التنقل"><span class="ink"></span>','<nav class="nav" aria-label="التنقل"><i class="gd"></i><i class="gd two"></i><span class="ink"></span>')
r("this.navH = this.$('.nav').offsetHeight;","this.navH = this.h - this.$('.nav').offsetTop;")
r("    if (this.tab) this.toTab(0, move);\n","""    if (this.tab) this.toTab(0, move);
    const at = this.s.at;
    if (at === 'orders') this.toTab(2, move);
    if (at === 'bell') {
      this.press(this.$('.bell'));
      if (!move) for (let t = 0; t < 1500; t += 4) this.m.tick(4);
    }
    if (this.s.order) this.acts(this.status);
""")
r("const inner = `${ic('pin')}<span","const inner = `<img class=\"mk0\" src=\"${MARK}\" alt=\"\"><span")
# bell
r("${s.user ? '<i>2</i>' : ''}</button></div>`;","${s.user && !s.bare ? '<i>2</i>' : ''}</button></div>`;")
r("${s.user ? 'الإشعارات، 2 جديدان' : 'الإشعارات'}","${s.user && !s.bare ? 'الإشعارات، 2 جديدان' : 'الإشعارات'}")
r("<div style=\"padding:8px 16px 0\">${b('100%', this.small ? 84 : 122, 24)}</div>","<div class=\"big0\" style=\"padding:8px 16px 0\">${b('100%', this.small ? 84 : 122, 24)}${LOAD.replace('ld', 'ld on')}</div>")
# cards
i=s.index("    const card = (r) =>"); j=s.index("\n",i)
s=s[:i]+"""    const card = (r) => `<div class="cd k-${this.look.card}${shutOf(r, s)}" data-id="${r.id}"><button class="open wide" data-a="rest" data-id="${r.id}">${CARDS[this.look.card]({ r, badge: badge(r, s), logo: logo(r), rating: rating(r), money })}</button>${heart(r, s)}</div>`;"""+s[j:]
# banners: two more at the end, so the row turns without going back
r("${BANNERS.map(([id, a, b, k, t]) => `<button class=\"bn wide\" data-a","${[...BANNERS, ...BANNERS.slice(0, 2)].map(([id, a, b, k, t], i) => `<button class=\"bn wide\" ${i < BANNERS.length ? '' : 'aria-hidden=\"true\" tabindex=\"-1\"'} data-a")
r("const n = Math.round(Math.abs(r.scrollLeft) / (r.firstChild.offsetWidth + 12));","const n = Math.round(Math.abs(r.scrollLeft) / (r.firstChild.offsetWidth + 12)) % BANNERS.length;")
r("      [...r.nextElementSibling.children].forEach((p, i) => p.classList.toggle('on', i === n));\n    });\n  }","""      [...r.nextElementSibling.children].forEach((p, i) => p.classList.toggle('on', i === n));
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
  }""")
r("(this.m.items.delete('glide'), this.m.items.delete('rail')), { passive: true });","(this.m.items.delete('glide'), this.m.items.delete('rail'), this.hold(k !== 'wheel')), { passive: true });")
r("    const end = () => {\n","    const end = () => {\n      if (this.held) this.hold(false);\n")
# categories: the food itself, in parts
r("const mix = ['shawarma', 'burger', 'pizza', 'kebab'].map((k) => `<img src=\"${food(k)}\" alt=\"\">`).join('');","const mix = ['shawarma', 'burger', 'pizza', 'kebab'].map((k) => art(k, true)).join('');")
r("<span style=\"${tint(t)}\"><img src=\"${food(k)}\" alt=\"\"></span>${n}</button>","<span style=\"${tint(t)}\">${art(k, true)}</span>${n}</button>")
r("    this.ring(true);\n    const all","    this.ring(true);\n    this.taste(n);\n    const all")
r("  sift(k) {","""  taste(n) {
    const svgs = this.el.querySelectorAll(`.cat[data-n="${n ?? ''}"] svg.ob`);
    const kinds = n === null ? ['shawarma', 'burger', 'pizza', 'kebab'] : [CATS[n][1]];
    svgs.forEach((e, i) => this.m.running(`food-${n}-${i}`) || this.m.go(`food-${n}-${i}`, { from: 0, to: 1, ms: 800 + i * 90, even: true, put: (t) => playFood(e, kinds[i], i ? late(t, (i * 90) / 800) : t) }));
  }
  sift(k) {""")
# order card
i=s.index("  orderHtml(id, st) {"); j=s.index("  missHtml(t) {")
s=s[:i]+"""  orderHtml(id, st) {
    const r = byId(id);
    const mine = id === 'mashawi';
    const bar = `<span class="stg" aria-label="المرحلة ${st + 1} من 5">${STATUS.map((_, i) => `<i><u style="transform:scaleX(${i <= st ? 1 : 0})"></u></i>`).join('')}</span>`;
    return `<button class="oc wide o-${this.look.trip}" data-a="order" data-id="${id}">${TRIPS[this.look.trip]({ r, st, sub: mine ? WHEN[st] : { k: 'يصل حوالي', v: '1:05\u00a0م' }, sum: money(mine ? 410 : 145), bar, logo: logo(r) })}</button>`;
  }
  /* His one movement, when the card comes and when the state changes. */
  acts(st) {
    this.el.querySelectorAll('.body > .ocw .fx').forEach((f, i) => {
      const img = f.lastElementChild;
      this.m.items.delete(`act-${i}`);
      this.m.go(`act-${i}`, { from: 0, to: 1, ms: 1100, even: true, put: (t) => act(img, i ? 3 : st, t) });
    });
  }
"""+s[j:]
i=s.index("    put('.oc b.sw', STATUS[st]"); j=s.index("    this.el.querySelector('.oc')?.querySelectorAll('.stg u')")
s=s[:i]+"""    put('.oc .st', STATUS[st], 'swap-card');
    const w = this.$('.oc .when');
    if (w && w.textContent !== WHEN[st].k + WHEN[st].v) {
      w.firstElementChild.textContent = WHEN[st].k;
      this.swap(w.querySelector('.sw'), `<i>${WHEN[st].v}</i>`, 'swap-when');
    }
    const f = this.$('.oc .fx');
    if (f) {
      [...f.children].slice(0, -1).forEach((x) => x.remove());
      const old = f.lastElementChild;
      f.insertAdjacentHTML('beforeend', `<img src="${FOX[`order-${TRIP[st]}`]}" alt="">`);
      const now = f.lastElementChild;
      this.m.items.delete('fx');
      this.m.go('fx', { from: 0, to: 1, ms: 320, put: (x) => ((old.style.opacity = clamp(1 - x * 2)), (now.style.opacity = clamp(x * 2 - 0.4))), done: () => old.remove() });
      this.acts(st);
    }
    const way = this.$('.oc .way');
    if (way) this.m.go('way', { from: +way.style.getPropertyValue('--at'), to: ROAD[st], spring: 'sheet', put: (x) => way.style.setProperty('--at', x) });
    const head = this.$('.od .hdf');
    if (head) head.src = FOX[`head-${HEAD[st]}`];
"""+s[j:]
r('data-key="one">${logo(r)}<span','data-key="one"><span class="lg"><img class="hdf" src="${FOX[`head-${HEAD[this.status]}`]}" alt=""></span><span')
r("    if (move) this.m.go('bar',","    if (move && !want && this.P > 0.5) this.acts(this.status);\n    if (move) this.m.go('bar',")
# reorder button
r("<button class=\"b2\" data-a=\"${inn ? 'cart' : 'again'}\"","<button class=\"${inn ? 'b2' : 'b1'} ag1\" data-a=\"${inn ? 'cart' : 'again'}\"")
r("[c.querySelector('.b2'), t.querySelector('.b2')]","[c.querySelector('.ag1'), t.querySelector('.ag1')]")
# empty
i=s.index("    return `<div class=\"none\"><b>${s.q.length"); j=s.index("\n",i)
s=s[:i]+"""    return s.q.length ? empty('no-results', 'لا يوجد مطعم بهذه التصفية الآن', 'أزل التصفية لترى كل ما يوصل إليك.', btn('b2', 'unsift', 'إزالة التصفية')) : empty('no-results', `لا يوجد مطعم «${CATS[s.cat][0]}» يوصل إليك الآن`, 'جرّب تصنيفاً آخر.', btn('b2', 'cat', 'عرض كل المطاعم', { more: 'data-n=""' }));"""+s[j:]
r("    if (this.s.user) return `<div class=\"plain\"><div class=\"in\"><h2>${TABS[n][1]}</h2>${LATER}","    if (n === 2 && this.s.bare) return `<div class=\"plain\"><div class=\"in\"><h2>طلباتي</h2></div>${empty('no-orders', 'لم تطلب شيئاً بعد', 'ستجد طلباتك هنا، وتعيد ما أعجبك بضغطة.', btn('b1', 'tab', 'تصفّح المطاعم', { more: 'data-n=\"0\"' }))}</div>`;\n    if (this.s.user) return `<div class=\"plain\"><div class=\"in\"><h2>${TABS[n][1]}</h2>${LATER}")
r("""${this.ask ? `<p style="color:var(--color-text-2)">حدّد مكان التوصيل أولاً، لنبحث في المطاعم التي توصل إليك.</p>${btn('b2', 'tab', 'تحديد المكان', { icon: 'pin', more: 'data-n="0"' })}` : ""","""${this.ask ? empty('locate', 'أين نوصل طلبك؟', 'حدّد مكان التوصيل أولاً، لنبحث في المطاعم التي توصل إليك.', btn('b1', 'tab', 'تحديد المكان', { icon: 'pin', more: 'data-n="0"' })) : """)
r("<h2>الإشعارات</h2></div>${LATER}</div>`","<h2>الإشعارات</h2></div>${this.s.bare ? empty('no-notifications', 'لا إشعارات بعد', 'سنخبرك هنا عن طلباتك والعروض القريبة منك.', btn('b1', 'back', 'تصفّح المطاعم')) : LATER}</div>`")
# tabs' ink
r("{ l: mid - 28, r: mid + 28 }","{ l: mid - 25, r: mid + 25 }")
# pull fills the mark
r("(w.style.opacity = clamp(x / 44))","this.fill(x)",0) 
r("(this.$('.wait').style.opacity = clamp(x / 44))","this.fill(x)")
r("this.$('.wait').style.opacity = clamp(this.pull / 44);","this.fill(this.pull);")
r("    back(48);\n","    back(48);\n    w.classList.add('run');\n")
r("() => ((this.fresh = false), this.say('حُدّثت القائمة'))","() => ((this.fresh = false), w.classList.remove('run'), this.say('حُدّثت القائمة'))")
r("  refresh() {","  /* While he pulls, the mark fills with the pull; let go, it goes on by itself. */\n  fill(x) {\n    const w = this.$('.wait');\n    w.style.opacity = clamp(x / 30);\n    w.style.setProperty('--f', clamp((x - 8) / 34));\n  }\n  refresh() {")
# heart: at once, and back if the server says no
i=s.index("  async heart(b) {"); j=s.index("  tip(t) {")
s=s[:i]+"""  heart(b) {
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
"""+s[j:]
save(p,s)
p='src/page.js'; s=load(p)
r("['cart', 'سلة فيها أصناف'","['fresh', 'زبون جديد', 'لا طلبات سابقة ولا إشعارات. افتح الجرس و«طلباتي» لترى الشاشتين الفارغتين.'], ['bellNone', 'لا إشعارات', 'شاشة فارغة بشخصيتها وزرها.'], ['ordersNone', 'لا طلبات', 'شاشة فارغة تدعو إلى أول طلب.'], ['cart', 'سلة فيها أصناف'")
r("  ['بطاقة الطلب إلى الشريط'","  ['تغيّر حالة الطلب', 'order', (s) => ((s.status = 2), s.jump('order'), s.m.items.clear(), s.nextStatus()), 1100],\n  ['بطاقة الطلب إلى الشريط'")
r("s.again(s.$('.ac .b2'))","s.again(s.$('.ac .ag1'))")
r("['اختيار تصنيف', 'user', (s) => s.press(s.$('.cat[data-n=\"2\"]')), 530]","['اختيار تصنيف', 'user', (s) => s.press(s.$('.cat[data-n=\"1\"]')), 800]")
r("s.loves.clear(), s.jump","s.loves.clear(), s.saved.clear(), s.jump")
r("const set = { theme: 'day', small: false, big: false };","const set = { theme: 'day', small: false, big: false, look: LOOK };")
save(p,s)
