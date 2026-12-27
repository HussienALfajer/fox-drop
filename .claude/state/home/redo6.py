import re
def load(p): return open(p,encoding='utf8').read()
def save(p,s): open(p,'w',encoding='utf8').write(s)
def r(a,b):
    global s
    assert a in s,a[:100]; s=s.replace(a,b,1)
s=load('build.mjs')
r("const PHOTO = {};","const STAGE = await layers({ root: ROOT, ready: FOX['order-ready'], sharp });\nconst PHOTO = {};")
r("const PHOTO=${JSON.stringify(PHOTO)};","const PHOTO=${JSON.stringify(PHOTO)};const STAGE=${JSON.stringify(STAGE)};")
i=s.index("import "); s=s[:i]+"import { layers } from './layers.mjs';\n"+s[i:]
save('build.mjs',s)

s=load('src/parts.js')
r("/* global art,","/* global STAGE, art,")
r("const LOOK = { card: 'ticket', trip: 'scene' };","const LOOK = { bar: 'blue', go: 'ink' };")
i=s.index("/* The order's fox: the drawing"); j=s.index("/* A cover is the restaurant's")
s=s[:i]+"""/* The order's fox: what he does in each stage goes on for as long as the stage does (the owner, 2026-12-27).
   He stays one drawing; what he holds or stands beside moves on its own. The movements are in the styles. */
const TRIP = ['waiting', 'cooking', 'ready', 'riding', 'at-door'];
const HEAD = ['smile', 'cooking', 'delivering', 'riding', 'happy'];
const tripFox = (st) => `<span class="act a-${TRIP[st]}">${STAGE[TRIP[st]].map(([n, src]) => (n.startsWith('wheel') ? `<span class="${n}"><img src="${src}" alt=""></span>` : `<img class="${n}" src="${src}" alt="">`)).join('')}</span>`;
/* The running order: the state, when, how much, and it opens its page. */
const tripCard = ({ r, st, sub, sum, bar }) => `<span class="band"><i class="disc"></i><i class="gr"></i><span class="when"><small>${sub.k}</small><b class="sw"><i>${sub.v}</i></b></span><span class="fx">${tripFox(st)}</span></span><span class="tb"><small class="ell">طلبك من ${r.n}</small><b class="sw stt"><i class="ell">${STATUS[st]}</i></b>${bar}<span class="of"><span class="due">المبلغ نقداً <b>${sum}</b></span><span class="go">تتبع الطلب${ic('chevronLeft', 18)}</span></span></span>`;

"""+s[j:]
i=s.index("/* Three directions of the restaurant's card"); j=s.index("const empty = (")
import re
blk=s[i:j]
whole=re.search(r"  whole: (.*),\n",blk).group(1)
s=s[:i]+"const restCard = "+whole+";\n"+s[j:]
save('src/parts.js',s)

s=load('src/screen.js')
r("k-${this.look.card}${shutOf","k-whole${shutOf")
r("${CARDS[this.look.card]({","${restCard({")
r("${TRIPS[this.look.trip]({","${tripCard({")
r("o-${this.look.trip}","o-scene")
r(", bar, logo: logo(r) })}</button>`",", bar })}</button>`")
i=s.index("  /* His one movement, when the card comes"); j=s.index("  missHtml(t) {"); s=s[:i]+s[j:]
r("    if (this.s.order) this.acts(this.status);\n","")
r("    if (move && !want && this.P > 0.5) this.acts(this.status);\n","")
i=s.index("    const f = this.$('.oc .fx');"); j=s.index("    const head = this.$('.od .hdf');")
s=s[:i]+"""    const f = this.$('.oc .fx');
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
"""+s[j:]
# the bar at the bottom
i=s.index("  ink(move) {"); j=s.index("  toTab(n, move = true) {")
s=s[:i]+"""  ink(move) {
    const bs = [...this.el.querySelectorAll('.nav button')];
    bs.forEach((b, i) => (b.classList.toggle('on', i === this.tab), b.setAttribute('aria-current', i === this.tab ? 'page' : 'false')));
    const el = this.$('.ink');
    const W = el.offsetWidth;
    const mid = (b) => b.offsetLeft + b.offsetWidth / 2;
    const to = mid(bs[this.tab]);
    /* The circle: its two edges, how far it is lifted, and its size. */
    const o = (this.ball ??= { l: to - W / 2, r: to + W / 2, y: 0, s: 1 });
    const paint = () => {
      const w = Math.max(24, o.r - o.l);
      el.style.transform = `translate(${o.l}px,${o.y}px) scale(${o.s})`;
      el.style.width = `${w}px`;
      for (const b of bs) {
        const c = mid(b);
        const on = clamp((Math.min(o.r, c + 14) - Math.max(o.l, c - 14)) / 28) * clamp(o.s * 1.6 - 0.6) * clamp(1 + o.y / 40);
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
      /* It hops over the gap: a ball that leaves, flies and lands. */
      const hop = (p) => (at(lerp(x0, to, p)), (o.y = was.y * (1 - p) - Math.min(30, 12 + Math.abs(to - x0) / 9) * Math.sin(Math.PI * clamp(p))), (o.s = 1));
      /* It goes out here and lights up there. */
      const pop = (p) => (p < 0.4 ? (at(x0), (o.s = was.s * (1 - p / 0.4))) : (at(to), (o.s = 1 + 0.12 * Math.sin(Math.PI * clamp((p - 0.4) / 0.6)) - (1 - clamp((p - 0.4) / 0.35)) ** 2)), (o.y = 0));
      const f = this.look.go === 'hop' ? hop : pop;
      if (x0 !== to || o.s !== 1 || o.y) this.m.go('ink-p', { from: 0, to: 1, ms: this.look.go === 'hop' ? 440 : 380, even: true, put: (t) => (f(this.look.go === 'hop' ? t * t * (3 - 2 * t) : t), paint()), done: () => (Object.assign(o, end), paint()) });
    }
    paint();
  }
"""+s[j:]
r("<nav class=\"nav\" aria-label","<nav class=\"nav b-${this.look.bar}\" aria-label")
r("<img class=\\\"mk0\\\"" if "<img class=\\\"mk0\\\"" in s else "<img class=\"mk0\" src=\"${MARK}\" alt=\"\">","<i class=\"mk0\"></i>")
# pull
r("    this.el.style.setProperty('--top', `${top}px`);","    this.el.style.setProperty('--top', `${top}px`);\n    this.el.style.setProperty('--pull', `${this.pull}px`);")
r("const room = H - top","const room = this.H - top")
r(" + this.pull * 0.3;",";")
r("this.pull = 70 * (1 - Math.exp(-dy / 110));","this.pull = 96 * (1 - Math.exp(-dy / 120));")
r("if (this.pull > 40) this.refresh();","if (this.pull > 52) this.refresh();")
r("    back(48);\n","    back(64);\n")
r("w.style.opacity = clamp(x / 30);","w.style.opacity = clamp((x - 22) / 26);\n    w.style.transform = `scale(${lerp(0.6, 1, clamp((x - 22) / 34))})`;")
r("clamp((x - 8) / 34)","clamp((x - 26) / 34)")
save('src/screen.js',s)

s=load('src/screen.css')
s=s.replace("1500ms infinite","calc(1500ms * var(--slow, 1)) infinite")
# the directions that were not chosen leave
out=[]
for l in s.split('\n'):
    sel=l.split('{')[0]
    if '{' in l and '}' in l and sel.strip() and all(re.search(r'k-ticket|k-poster|o-road|o-talk|\.stub|\.cd \.tm0x',x) for x in sel.split(',')): continue
    out.append(l)
s='\n'.join(out)
s+="""
/* ==== Fourth round (2026-12-27) ==== */
/* He goes on doing what the stage is. Each part turns about the point that holds it; at 0% all of them are the drawing. */
.act, .act > * { position: absolute; inset: 0; }
.act img { width: 100%; height: 100%; transform-origin: 50% 96%; }
.act > *, .act .wheel img { animation: 2s infinite; animation-duration: calc(var(--t, 2s) * var(--slow, 1)); }
.still .act *, .calm .act *, .gone .act *, .cp .act * { animation: none !important; }

.a-waiting { --t: 3.2s; }
.a-waiting .paper { transform-origin: 74% 29%; animation-name: paper; animation-timing-function: ease-in-out; }
.a-waiting .fox { animation-name: nod; animation-timing-function: ease-in-out; }
@keyframes paper { 0%, 100% { translate: 0 0; rotate: 0deg; } 25% { translate: 0 -3.4%; rotate: -5deg; } 50% { translate: 0 -0.6%; rotate: 0deg; } 75% { translate: 0 -3.4%; rotate: 5deg; } }
@keyframes nod { 0%, 100% { rotate: 0deg; } 30% { rotate: -1.4deg; } 70% { rotate: 1deg; } }

.a-cooking { --t: 2s; }
.a-cooking .fox { animation-name: cook; }
.a-cooking .pan { transform-origin: 68.6% 50%; animation-name: pan; }
.a-cooking .carrot { transform-origin: 71.7% 35.5%; animation-name: carrot; }
.a-cooking .onion { transform-origin: 83.7% 28.6%; animation-name: onion; }
.a-cooking .skewer { transform-origin: 70.6% 17.2%; animation-name: skewer; }
.a-cooking .steam { transform-origin: 85% 20%; animation-name: steam; }
@keyframes cook { 0%, 26% { rotate: 0deg; animation-timing-function: ease-in-out; } 36% { rotate: 0.8deg; } 47% { rotate: -1.8deg; } 66%, 100% { rotate: 0deg; } }
@keyframes pan { 0%, 24% { rotate: 0deg; animation-timing-function: ease-out; } 36% { rotate: 8deg; animation-timing-function: ease-in; } 47% { rotate: -13deg; animation-timing-function: ease-out; } 64% { rotate: 2deg; } 78%, 100% { rotate: 0deg; } }
@keyframes carrot { 0% { translate: 0 0; rotate: 0deg; animation-timing-function: cubic-bezier(0.5, 0, 0.9, 0.6); } 27% { translate: 4.8% 6%; rotate: 60deg; } 36% { translate: 4.8% 8.4%; rotate: 70deg; animation-timing-function: ease-in; } 46% { translate: 4.6% 3%; rotate: 130deg; animation-timing-function: cubic-bezier(0.15, 0.6, 0.5, 1); } 80% { translate: 0.6% -1.6%; rotate: 310deg; animation-timing-function: ease-in-out; } 100% { translate: 0 0; rotate: 360deg; } }
@keyframes onion { 0% { translate: 0 0; rotate: 0deg; animation-timing-function: cubic-bezier(0.5, 0, 0.9, 0.6); } 26% { translate: -0.6% 9.4%; rotate: 40deg; } 36% { translate: -0.6% 12%; rotate: 50deg; animation-timing-function: ease-in; } 46% { translate: -0.4% 4%; rotate: 110deg; animation-timing-function: cubic-bezier(0.15, 0.6, 0.5, 1); } 82% { translate: 0 -1.4%; rotate: 316deg; animation-timing-function: ease-in-out; } 100% { translate: 0 0; rotate: 360deg; } }
@keyframes skewer { 0% { translate: 0 0; rotate: 0deg; animation-timing-function: cubic-bezier(0.5, 0, 0.9, 0.6); } 30% { translate: 8.6% 20%; rotate: 24deg; } 37% { translate: 8.6% 21.6%; rotate: 26deg; animation-timing-function: ease-in; } 47% { translate: 7.6% 12%; rotate: 90deg; animation-timing-function: cubic-bezier(0.15, 0.6, 0.5, 1); } 84% { translate: 0 -0.8%; rotate: 322deg; animation-timing-function: ease-in-out; } 100% { translate: 0 0; rotate: 360deg; } }
@keyframes steam { 0% { translate: 0 0; scale: 1; opacity: 1; } 22% { translate: 1% -4%; scale: 1.12; opacity: 0; } 40% { translate: -1% 12%; scale: 0.5; opacity: 0; } 70% { opacity: 1; } 100% { translate: 0 0; scale: 1; opacity: 1; } }

.a-ready { --t: 2.4s; }
.a-ready .fox { animation-name: cheer; }
.a-ready .sparks { transform-origin: 64% 50%; animation-name: sparks; }
@keyframes cheer { 0%, 52%, 100% { translate: 0 0; rotate: 0deg; scale: 1; animation-timing-function: ease-in-out; } 8% { translate: 0 0; scale: 1.015 0.975; animation-timing-function: ease-out; } 22% { translate: 0 -3.6%; rotate: 1.4deg; scale: 0.995 1.01; animation-timing-function: ease-in; } 36% { translate: 0 0; rotate: 0deg; scale: 1.012 0.98; } 74% { rotate: -1.6deg; animation-timing-function: ease-in-out; } }
@keyframes sparks { 0%, 40%, 100% { translate: 0 0; scale: 1; opacity: 1; animation-timing-function: ease-in-out; } 12% { scale: 0.7; opacity: 0.2; } 24% { translate: 1.4% -3.6%; scale: 1.16; opacity: 1; } 62% { scale: 0.86; opacity: 0.55; } 78% { scale: 1.06; opacity: 1; } }

.a-riding { --t: 0.56s; animation-name: none; }
.a-riding { animation: ride calc(0.56s * var(--slow, 1)) infinite ease-in-out; transform-origin: 40% 96%; }
.a-riding .line1 { animation-name: wind; }
.a-riding .line2 { animation-name: wind; animation-delay: calc(-0.28s * var(--slow, 1)); }
.still .a-riding, .calm .a-riding, .gone .a-riding, .cp .a-riding { animation: none !important; }
.a-riding .wheel { animation: none; }
.a-riding .a { clip-path: polygon(12% 81%, 20.3% 81%, 21.5% 85%, 21.2% 87.7%, 23.4% 88.8%, 25.4% 86.6%, 27.2% 82%, 31.2% 84.4%, 31.2% 97%, 12% 97%); }
.a-riding .b { clip-path: polygon(67.6% 83.6%, 74.5% 83.6%, 74.5% 97%, 56% 97%, 58.9% 90.7%, 62.5% 90.4%, 67% 88.8%, 67.6% 87%); }
.a-riding .wheel img { animation-name: turn; animation-timing-function: linear; --t: 1.1s; }
.a-riding .a img { transform-origin: 22.1% 86.96%; }
.a-riding .b img { transform-origin: 64.67% 87.32%; }
@keyframes ride { 0%, 100% { translate: 0 0; rotate: 0deg; } 30% { translate: 0 -1.1%; rotate: 0.5deg; } 62% { translate: 0 0.2%; rotate: -0.3deg; } }
@keyframes wind { 0% { translate: 0 0; opacity: 1; scale: 1; } 55% { translate: 9% 0; opacity: 0; } 56% { translate: -5% 0; opacity: 0; } 100% { translate: 0 0; opacity: 1; } }
@keyframes turn { to { rotate: -360deg; } }
.gr { position: absolute; z-index: 1; inset: auto 0 6px; height: 4px; opacity: 0; background: repeating-linear-gradient(to right, var(--color-surface) 0 18px, transparent 18px 40px); background-size: 40px 4px; }
.oc[data-st='3'] .gr { opacity: 0.8; animation: road calc(0.42s * var(--slow, 1)) infinite linear; }
.still .gr, .calm .gr { animation: none !important; }
@keyframes road { to { background-position-x: 40px; } }

.a-at-door { --t: 2.8s; }
.a-at-door .fox { transform-origin: 42% 94%; animation-name: press; }
.a-at-door .ring { transform-origin: 58% 37%; animation-name: ring; }
@keyframes press { 0%, 100% { rotate: 0deg; animation-timing-function: ease-in-out; } 10% { rotate: -2.4deg; animation-timing-function: ease-in; } 17% { rotate: 0deg; animation-timing-function: ease-out; } 25% { rotate: -2deg; animation-timing-function: ease-in; } 32%, 62% { rotate: 0deg; animation-timing-function: ease-in-out; } 82% { rotate: -1.2deg; } }
@keyframes ring { 0% { opacity: 1; scale: 1; } 8%, 15% { opacity: 0; scale: 0.7; } 20% { opacity: 1; scale: 1.15; } 26%, 30% { opacity: 0; scale: 0.7; } 36% { opacity: 1; scale: 1.2; } 44% { scale: 0.95; } 52% { scale: 1.12; } 60%, 100% { opacity: 1; scale: 1; } }

/* The bar: the circle holds the icon and its word. Four colours, three ways to move. */
.nav { height: 74px; --bar: var(--color-surface); --ball: var(--color-pick); --off: var(--color-text-2); --onb: var(--color-on-pick); --edge: inset 0 0 0 var(--stroke-thin) var(--color-line); }
.sm .nav { height: 66px; }
.nav.b-blue { --bar: #03428e; --ball: #fffaed; --off: #dbe6f7; --onb: #03428e; --edge: 0 0 0 0 transparent; }
.nav.b-dark { --bar: #14181f; --ball: #fffaed; --off: #cfd3da; --onb: #03428e; --edge: 0 0 0 0 transparent; }
.nav.b-peach { --bar: var(--color-tint-peach); --ball: var(--color-pick); --off: var(--color-text); --onb: var(--color-on-pick); --edge: 0 0 0 0 transparent; }
[data-theme='night'] .nav.b-dark { --bar: #fffaed; --ball: #03428e; --off: #3b4354; --onb: #fffaed; }
.nav .gd { width: 74px; background: var(--bar); box-shadow: var(--edge), var(--shadow-float); }
.sm .nav .gd { width: 66px; }
.nav .gd.two, .big .nav .gd.two { inset-inline: 82px 0; width: auto; }
.sm .nav .gd.two { inset-inline: 74px 0; width: auto; }
.nav button[data-n='0'] { flex: 0 0 74px; margin-inline-end: 8px; }
.sm .nav button[data-n='0'] { flex-basis: 66px; }
.big .nav .gd, .big.sm .nav .gd { width: 88px; }
.big .nav .gd.two, .big.sm .nav .gd.two { inset-inline: 95px 0; width: auto; }
.big .nav button[data-n='0'], .big.sm .nav button[data-n='0'] { flex-basis: 88px; margin-inline-end: 7px; }
.nav .ink, .sm .nav .ink, .big .nav .ink { top: 4px; left: 0; width: 66px; height: 66px; background: var(--ball); will-change: transform; }
.sm .nav .ink { width: 58px; height: 58px; }
.big .nav .ink { width: 80px; }
.big.sm .nav .ink { width: 80px; height: 58px; }
.nav button, .nav button.on { gap: 0; color: color-mix(in srgb, var(--onb) calc(var(--on, 0) * 100%), var(--off)); }
.nav .i { height: 26px; }
.nav .i svg { opacity: calc(1 - var(--on, 0)); }
.nav .i svg + svg { opacity: var(--on, 0); color: var(--onb); }
.nav button > span + span { position: relative; line-height: 18px; }

/* A pull brings the whole scene down, and the mark stands above it, on a ground of its own. */
.loc { top: calc(var(--top) + var(--pull, 0px)) !important; }
.wait { z-index: 4; bottom: auto; top: calc(var(--top) - 2px); display: grid; place-items: center; width: 52px; height: 52px; border-radius: 50%; background: var(--color-surface); box-shadow: var(--shadow-float); }
.wait .ld { width: 25px; }

/* What went wrong stands on its own ground, as what went well does. */
.note[role='alert'] { align-items: center; padding: 12px 18px; border-radius: var(--radius-md); background: var(--color-bad-ground); }
.mk0 { display: block; aspect-ratio: 1253 / 1661; background: var(--color-action); -webkit-mask: var(--mark) center / contain no-repeat; mask: var(--mark) center / contain no-repeat; }
[data-theme='night'] .mk0 { background: #fffaed; }
"""
save('src/screen.css',s)

s=load('src/page.js')
i=s.index("/* The directions to choose from"); j=s.index("const $ = (q)")
s=s[:i]+"""/* What is still to choose: the bar's colour and how its circle moves. */
const WAYS = {
  bar: ['لون الشريط', [['blue', 'أزرق', 'فكرتك: الشريط أزرق والمختار دائرة عاجية.'], ['light', 'فاتح', 'الشريط بلون البطاقات والمختار دائرة زرقاء. الأهدأ.'], ['dark', 'داكن', 'أسود كالصورة التي أرسلتها، ويصير عاجياً في الليل.'], ['peach', 'خوخي', 'دافئ من ألوان العلامة، والمختار دائرة زرقاء.']]],
  go: ['حركة الانتقال', [['ink', 'الحبر', 'الحركة الحالية: الدائرة تتمدد نحو الوجهة ثم تلحق بها.'], ['hop', 'القفزة', 'الدائرة تقفز كالكرة من فوق الفراغ وتهبط على الوجهة.'], ['pop', 'النبضة', 'الدائرة تختفي من مكانها وتنبض في الجديد. الأسرع.']]],
};
"""+s[j:]
s=s.replace("Object.entries(WAYS).map(([key, [t, , , , l]])","Object.entries(WAYS).map(([key, [t, l]])")
r(": اختر الاتجاه</h3>",": اختر</h3>")
i=s.index("const ways = {};"); j=s.index("let move = 0;")
s=s[:i]+"""const ways = {};
const choices = () => {
  for (const [key, [, l]] of Object.entries(WAYS)) {
    $(`#w-${key}`).innerHTML = l.map(([k, t, d]) => `<figure><div class="foot"><div class="fit"></div></div><figcaption><b>${t}</b><span>${d}</span></figcaption><button class="k do" data-set="look" data-key="${key}" data-v="${k}" aria-pressed="${set.look[key] === k}">ضعه في الهاتف الكبير</button></figure>`).join('');
    ways[key] = l.map(([k], i) => {
      const x = new Screen($(`#w-${key}`).children[i].querySelector('.fit'), { ...set, state: 'user', look: { ...set.look, [key]: k } });
      x.fit(Math.min(340, document.documentElement.clientWidth - 48));
      x.$('.scroll').scrollTop = 520;
      return x;
    });
  }
};
"""+s[j:]
r("    build(b.dataset.key === 'card' ? 'user' : 'order');\n    freeze();\n    gallery();\n","    build();\n    choices();\n    freeze();\n    gallery();\n")
r("b.dataset.do === 'stage') ways.trip.forEach((x) => x.nextStatus());","b.dataset.do === 'tabs') [...ways.bar, ...ways.go].forEach((x) => [2, 3, 1, 0].forEach((n, i) => setTimeout(() => x.toTab(n), (i * 1000) / LIVE.rate)));")
r("if (k === 'rate') LIVE.rate = +v;","if (k === 'rate') ((LIVE.rate = +v), document.documentElement.style.setProperty('--slow', 1 / v));")
i=s.index('<ol class="try">'); j=s.index("</ol>",i)
s=s[:i]+'<ol class="try"><li>اختر «طلب نشط»، واضغط «غيّر حالة الطلب» خمس مرات. الثعلب يعمل طوال كل مرحلة.</li><li>اسحب الصفحة إلى أسفل من أعلاها، أو اضغط «حدّث القائمة»: المشهد كله ينزل والشعار فوقه.</li><li>انزل إلى «اختر الشريط السفلي» واضغط الأزرار داخل كل شريط.</li><li>اختر «لم يصل الصوت» لترى التنبيه على خلفيته.</li><li>اختر «ليل» وانظر إلى شعار «التوصيل إلى».</li><li>اختر «أبطأ 5 مرات» لتدقق في أي حركة.</li>'+s[j:]
save('src/page.js',s)
s=load('src/index.html')
i=s.index('<section class="w sect"><h2>اختر بطاقة المطعم'); j=s.index('<section class="w sect"><h2>فحص الحركة')
s=s[:i]+"""<section class="w sect"><h2>اختر الشريط السفلي</h2><p class="dim">كل شريط حيّ: اضغط أزراره. اختر لوناً وحركة، وأي لون يعمل مع أي حركة.</p><div class="chips" style="margin-top:12px"><button class="k do" data-do="tabs">شغّل الانتقال فيها كلها</button></div><h3>اللون</h3><div class="ways" id="w-bar"></div><h3>الحركة</h3><div class="ways" id="w-go"></div></section>
"""+s[j:]
save('src/index.html',s)
open('src/page.css','a',encoding='utf8').write("\n.ways figure { width: 340px; }\n.foot { position: relative; height: 230px; overflow: hidden; border-radius: 0 0 44px 44px; }\n.foot .fit { position: absolute; bottom: 0; inset-inline-start: 0; }\n.sect > h3 { margin-top: 28px; font: var(--type-name); }\n@media (max-width: 420px) { .ways figure { width: 100%; } }\n")
