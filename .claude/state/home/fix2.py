def load(p): return open(p,encoding='utf8').read()
def save(p,s): open(p,'w',encoding='utf8').write(s)
def r(a,b):
    global s
    assert a in s,a[:100]
    s=s.replace(a,b)
NB='\u00a0'
p='src/data.js'; s=load(p)
i=s.index("const AGAIN"); j=s.index("const SIFT")
s=s[:i]+"""const AGAIN = [{ id: 'saha', v: 215, n: 3, t: 'برغر لحم، بطاطا كبيرة +1', d: 'منذ يومين' }, { id: 'zawya', v: 145, n: 2, t: 'شاورما دجاج عربي، عيران', d: 'منذ 5 أيام', miss: 'عيران', now: { n: 1, v: 85 } }, { id: 'halab', v: 90, n: 1, t: 'كنافة نابلسية', d: 'منذ 6 أيام' }];
"""+s[j:]
r("(r, s) => !r.shut && !s.shut]","(r, s) => !r.shut && !s.shut && !r.s?.startsWith('متوقف')]")
i=s.index("const STATUS2"); j=s.index("\n",i)
t="'يصل حوالي 1:25"+NB+"م'"
s=s[:i]+f"const STATUS2 = ['أرسلنا طلبك إلى بيت المشاوي', {t}, {t}, {t}, 'جهّز 410{NB}₺'];"+s[j:]
save(p,s)
p='src/screen.js'; s=load(p)
r("again: null, warns","again: null, miss: null, warns")
# 1, 2
r("    s.cat = n;\n    const at","    s.cat = n;\n    if (n === null) s.q = [];\n    const at")
r("      if (n === 0) this.$('.scroll').scrollTo","      if (n === 0 && !this.ask && this.s.cat !== null) this.choose(null);\n      if (n === 0) this.$('.scroll').scrollTo")
r("    const to = { l: x - 4, r: x + t.offsetWidth + 4 };","""    const rail = el.parentElement;
    const all = this.s.cat === null;
    /* «الكل» is held at the start of the row, so its own place is where it rests with the row at its start. */
    const home = rail.clientWidth - 16 - (parseFloat(getComputedStyle(b).width) - 16 + t.offsetWidth) / 2;
    const at = all && move ? home : x;
    el.classList.toggle('top', all);
    const to = { l: at - 4, r: at + t.offsetWidth + 4 };""")
r("    const rail = el.parentElement;\n    const mid = Math.min(0, Math.max(rail.clientWidth - rail.scrollWidth, x + t.offsetWidth / 2 - rail.clientWidth / 2));","    const mid = all ? 0 : Math.min(0, Math.max(rail.clientWidth - rail.scrollWidth, x + t.offsetWidth / 2 - rail.clientWidth / 2));")
r("    if (r) return;","    if (r) return;") if "    if (r) return;" in s else None
r("    const r = this.$('.bns');\n    if (!r) return;","""    const c = this.$('.cats .rail');
    if (c && !c.held) {
      c.held = true;
      c.addEventListener('scroll', () => this.s.cat === null && !this.m.running('ring-l') && !this.m.running('ring-r') && this.ring(false));
    }
    const r = [...this.el.querySelectorAll('.bns')].at(-1);
    if (!r || r.held) return;
    r.held = true;""")
r("[...this.$('.pips').children]","[...r.nextElementSibling.children]")
r("beyond ? at - y : 0);","beyond ? at - y : 0);\n    this.pips();")
# 5
r("    return `${find}${orders}<div class=\"bnw\">","    const ads = `<div class=\"bnw\">")
r(".join('')}</div></div>${again}<i class=\"at\">",".join('')}</div></div>`;\n    const secs = SECTIONS.map(([t, ids, sub], i) => `<section class=\"sec\">${head(t, sub, ids.length > 2 ? i : null)}<div class=\"rail\">${order(ids).map(card).join('')}</div></section>`);\n    /* With an order under way the banners wait below the first restaurants. */\n    if (s.order) secs.splice(1, 0, `<div style=\"padding-top:20px\">${ads}</div>`);\n    return `${find}${orders}${s.order ? '' : ads}${again}<i class=\"at\">")
i=s.index("${s.cat === null ? SECTIONS.map("); j=s.index("${this.allHtml()}</div></div>`;")
s=s[:i]+"${s.cat === null ? secs.join('') : ''}"+s[j:]
# 6
r("</div></section>` : '';\n    const mix","</div><div class=\"miss\">${s.miss ? this.missHtml(s.miss) : ''}</div></section>` : '';\n    const mix")
r("  againHtml(a, i) {","  missHtml(t) {\n    return `<p>${ic('alert', 18)}<span>لم نضف: ${t} لأنها غير متوفرة</span></p>`;\n  }\n  againHtml(a, i) {")
r("<small class=\"ell\">${a.d} · ${a.t}</small></span></div><div class=\"of\"><b>${money(a.v)}</b>","<small class=\"ell\">${a.t}</small></span></div><div class=\"of\"><span><b>${money(a.v)}</b><small>${a.d}</small></span>")
r("<h2 style=\"font:var(--type-heading)\">سلتك فيها أصناف</h2>","<h2 style=\"font:var(--type-heading)\">سلتك فيها ${{ 1: 'صنف واحد', 2: 'صنفان' }[this.s.cart.n] || `${this.s.cart.n} أصناف`} من ${this.s.cart.from || 'شاورما الزاوية'}</h2>")
r("      this.html = this.homeHtml();\n      this.set({ cart: { n: AGAIN[i].n, v: AGAIN[i].v } });\n      this.say('أُضيفت أصناف طلبك إلى السلة');","""      const { miss = null, now, id, n, v } = AGAIN[i];
      const note = this.$('.miss');
      this.s.miss = miss;
      note.innerHTML = miss ? this.missHtml(miss) : '';
      if (miss) this.m.go('miss', { from: 0, to: 1, ms: 320, put: (x) => (note.style.opacity = x) });
      this.html = this.homeHtml();
      this.set({ cart: { ...(now || { n, v }), from: byId(id).n } });
      this.say(miss ? note.textContent : 'أُضيفت أصناف طلبك إلى السلة');""")
r("this.set({ cart: { n: c.n + 1, v: c.v + p } });","this.set({ cart: { ...c, from: c.from || this.$('.rest .who h2')?.textContent, n: c.n + 1, v: c.v + p } });")
# 4, 8
r("<span class=\"pre\">طلبك من </span>${r.n}</small>","<span class=\"pre\">طلبك من </span>${r.n}<span class=\"tm\"> · 1:25\u00a0م</span></small>")
r("""    /* Measured in the narrow form; with no room for both in one line, the order goes above the cart. */""","""    /* Measured in the narrow form; with little room the order keeps its status alone, always beside the cart. */
    box.classList.remove('l1', 'l2');
    const tm = od?.querySelector('.tm');
    if (tm) tm.style.display = this.status > 0 && this.status < 4 ? '' : 'none';""")
r("    this.pile = false;\n","")
r("      this.pile = [...od.querySelectorAll('.ell')].some((t) => t.scrollWidth > t.clientWidth);\n","      for (const c of ['l1', 'l2']) if ([...od.querySelectorAll('.ell')].some((t) => t.scrollWidth > t.clientWidth)) box.classList.add(c);\n")
r("    box.classList.toggle('pile', this.pile);\n","")
r("`${this.pile || !ct ? W : W - this.tight - 8}px`","`${ct ? W - this.tight - 8 : W}px`")
r("    this.barH = this.pile ? od.offsetHeight + ct.offsetHeight + 8 : h;","    this.barH = h;")
r("this.pile ? `${ct.offsetHeight + 8}px` : '0'","'0'")
r("const share = od && !this.pile;","const share = od;")
r("    if (!this.ask) this.html = this.homeHtml();\n    this.say(STATUS[st]);","    if (!this.ask) this.html = this.homeHtml();\n    if (!this.m.running('bar')) this.bars(false);\n    this.say(STATUS[st]);")
save(p,s)
p='src/screen.css'; s=load(p)
s+="""
.scroll { overflow-anchor: none; }
/* «الكل» holds at the start of the row: the way back is always in sight. */
.ph .cats .cat[data-n=''] { position: sticky; z-index: 2; inset-inline-start: 0; width: 96px; margin-inline: -16px -8px; padding-inline: 16px 8px; background: var(--color-canvas); transition: none; }
.ph .cats .cat[data-n='']:active { scale: none; }
.sm .cats .cat[data-n=''] { width: 84px !important; }
.big.sm .cats .cat[data-n=''] { width: 96px !important; }
.ring { z-index: 1; }
.ring.top { z-index: 3; }
.all .sx > div { display: flex; flex-wrap: wrap; align-items: baseline; gap: 0 var(--space-md); }
.l1 .tm, .l2 .od small, .l2 .od .lg, .l2 .od .many { display: none; }
.l2 .od { padding-inline-start: 20px !important; }
.of small { display: block; font: var(--type-caption); color: var(--color-text-2); }
.miss p { display: flex; gap: var(--space-sm); margin: 10px 16px 0; padding: 10px 14px; border-radius: var(--radius-md); background: var(--color-warn-ground); color: var(--color-warn); font: var(--type-label); }
"""
save(p,s)
p='src/page.js'; s=load(p)
r("(s.html = ''), s.draw(false), s.press(s.$('.ht')))","(s.html = ''), s.draw(false), (s.$('.scroll').scrollTop = 330), (s.$('.mask').style.opacity = 1), s.press(s.$('.ht')))")
r("واضغط «أعد الطلب» مرة، ثم من طلب آخر.","واضغط «أعد الطلب» مرة، ثم من الطلب الثاني: فيه صنف لم يعد متوفراً.")
r("'في الأسفل، والطلب في بطاقته.'","'في الأسفل، والطلب في بطاقته.'") if "'في الأسفل، والطلب في بطاقته.'" in s else None
save(p,s)
p='press.mjs'; s=load(p)
r("z.cart.v === 145","z.cart.v === 85 && await p.locator('#phone .miss p').isVisible()")
r("    for (let i = 0; i < 12; i++) { await run(p, (i) => window.__live.choose","""    await press(p, '.cat[data-n="7"]'); await rest(p); await press(p, '.chip[data-k="open"]'); await rest(p);
    const back = () => p.evaluate(() => { const l = window.__live, a = l.rect(l.$('.cat[data-n=""] > span')); return a.x > 0 && a.x + a.w <= l.w; });
    ok('all stays in sight with the last category chosen', await back());
    await p.click('#phone .cat[data-n=""]'); await rest(p); s = await g(); ok('leaving a category clears its filters', s.cat === null && s.q === '' && s.rows === 9 && s.ring === -4, JSON.stringify(s));
    await press(p, '.cat[data-n="5"]'); await rest(p); await press(p, '.nav button[data-n="0"]'); await p.waitForTimeout(700); await rest(p); s = await g(); ok('the home tab clears it too', s.cat === null && s.y === 0, JSON.stringify(s));
    await press(p, '.chip[data-k="open"]'); await rest(p); ok('open now has no paused restaurant', await run(p, () => !window.__live.$('.list').textContent.includes('متوقف')));
    await p.click('[data-st="catOrder"]'); await rest(p);
    const gap = () => run(p, () => Math.round(window.__live.rect(window.__live.$('.part h3')).y - window.__live.rect(window.__live.$('.cats')).y)); const g0 = await gap();
    await run(p, () => window.__live.set({ warns: ['net'] })); await rest(p); const g1 = await gap(); await run(p, () => window.__live.set({ warns: [] })); await rest(p);
    ok('a message arriving moves row and list together', g0 === g1 && g0 === await gap(), `${g0} ${g1}`);
    await p.click('[data-st="user"]'); await rest(p);
    for (let i = 0; i < 12; i++) { await run(p, (i) => window.__live.choose""")
save(p,s)
