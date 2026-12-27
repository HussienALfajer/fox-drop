def load(p): return open(p,encoding='utf8').read()
def save(p,s): open(p,'w',encoding='utf8').write(s)
def R(s,l):
    for a,b in l:
        assert a in s,a[:90]; s=s.replace(a,b,1)
    return s
G="<span class=\"of\"><span>المبلغ نقداً <b>${sum}</b></span>"
s=load('src/parts.js')
s=s.replace(G,"<span class=\"of\"><span class=\"due\">المبلغ نقداً <b>${sum}</b></span>")
s=R(s,[
("${r.n} · ${sum} نقداً</small>","طلبك من ${r.n}</small>"),
("${tripFox(st)}${bar}`,\n};","${tripFox(st)}${bar}<span class=\"of\"><span class=\"due\">المبلغ نقداً <b>${sum}</b></span><span class=\"go\">تتبع الطلب${ic('chevronLeft', 18)}</span></span>`,\n};"),
("${cover(r)}${badge || `<span class=\"tm0\">","${cover(r)}${badge ? '' : `<span class=\"tm0\">"),
("<span class=\"ln0\">${ic('scooter', 18)}<span>توصيل ${r.f ? money(r.f) : '<b class=\"ok\">مجاني</b>'}</span></span></span>`","${badge || `<span class=\"ln0\">${ic('scooter', 18)}<span>توصيل ${r.f ? money(r.f) : '<b class=\"ok\">مجاني</b>'}</span></span>`}</span>`"),
("poster: ({ r, badge, rating, money }) => `<span class=\"pic\">${cover(r)}${badge}</span><span class=\"tx0\">","poster: ({ r, badge, rating, money }) => `<span class=\"pic\">${cover(r)}</span><span class=\"tx0\">${badge}"),
]); save('src/parts.js',s)
s=load('src/data.js'); s=R(s,[("{ k: 'ننتظر رد', v: 'المطعم' }","{ k: 'وقت الوصول', v: 'بعد التأكيد' }")]); save('src/data.js',s)
s=load('src/screen.js'); s=R(s,[
('<button class="oc wide o-${this.look.trip}"','<button class="oc wide o-${this.look.trip}" data-st="${mine ? st : 3}"'),
("    put('.oc .stt', STATUS[st], 'swap-card');","    put('.oc .stt', STATUS[st], 'swap-card');\n    const oc = this.$('.oc');\n    if (oc) oc.dataset.st = st;"),
("  acts(st) {\n","  acts(st) {\n    if (this.still) return;\n"),
]); save('src/screen.js',s)
s=load('src/screen.css')
i=s.index(".ph .o-talk {"); 
s+="""
/* After the critique */
.o-scene .fx { left: 10px; width: 136px; height: 136px; bottom: -5px; }
.sm .o-scene .fx { left: 14px; width: 100px; height: 100px; bottom: -4px; }
.oc[data-st='4'] .due { visibility: hidden; }
.oc[data-st='0'] .when b { font: var(--type-strong); }
.oc.o-scene[data-st='0'] .when b { font: var(--type-heading); }
.o-talk .of { grid-column: 1 / -1; margin-top: 10px; }
.ph .o-talk { padding-bottom: 6px; }
.sm .ph .o-talk, .ph.sm .o-talk { grid-template-columns: 1fr 92px; }
.sm .o-talk .fx { width: 112px; height: 112px; margin: -30px 0 -6px -12px; }
.ph .oc .stt .ell { white-space: normal; }
.k-whole .bd, .k-poster .bd { position: static; justify-self: start; max-width: 100%; }
.k-whole .bd { margin-top: 6px; }
.k-poster .tx0 .bd { position: absolute; bottom: calc(100% + 8px); inset-inline: 0 auto; }
.k-whole .lg { background-clip: padding-box; }
.big .k-poster .mt { display: grid; }
.big .k-poster .mt .dot { display: none; }
.big.sm .k-poster .cv { aspect-ratio: 226 / 232; }
"""
save('src/screen.css',s)
