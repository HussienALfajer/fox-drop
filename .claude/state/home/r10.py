import re
def E(p,*rs):
    s=open(p,encoding='utf8').read()
    for a,b in rs:
        assert a in s,(p,a); s=s.replace(a,b)
    open(p,'w',encoding='utf8').write(s)
E('layers.mjs',
("[552, 330], [390, 330], [386, 285], [374, 280]]","[552, 330], [400, 330], [396, 291], [386, 284], [374, 282]]"),
("[384, 283], [386, 296], [380, 308], [387, 330]","[386, 284], [396, 291], [400, 330]"),
("['line1', [[421, 427], [552, 427], [552, 459.5], [421, 459.5]]], ['line2', [[421, 459.5], [552, 459.5], [552, 510], [421, 510]]], ",""),
("onion: '<circle","pan: '<path d=\"M350 292L382 272\" stroke=\"#fefbf1\" stroke-width=\"34\"/><path d=\"M350 292L382 272\" stroke=\"#072654\" stroke-width=\"17\"/><path d=\"M350 292L382 272\" stroke=\"#174aa0\" stroke-width=\"11.5\"/>', onion: '<circle"),
("    if (stage === 'at-door')","    if (stage === 'riding') for (const [n, d] of [['line1', 'M434 443H474'], ['line2', 'M450 476H502']]) out[stage].push([n, await draw(`<path d=\"${d}\" stroke=\"#174aa0\" stroke-width=\"9\" stroke-linecap=\"round\"/>`)]);\n    if (stage === 'at-door')"),
("const draw = async (s) => `data:image/webp;base64,${(await sharp(Buffer.from(wrap(s)))","/* The ready drawing is trimmed to its edges: smaller, so its shoes stand where the others' do. */\n    const seat = (s) => (stage === 'ready' ? `<g transform=\"translate(14 4) scale(0.95)\">${s}</g>` : s);\n    const draw = async (s) => `data:image/webp;base64,${(await sharp(Buffer.from(wrap(seat(s))))"))
s=open('layers.mjs',encoding='utf8').read()
m=re.search(r"\n    \['skewer'.*?\],\n",s,re.S); sk=m.group(0); s=s.replace(sk,"\n",1)
k=s.index("\n    /* The pan's front wall"); s=s[:k]+sk.rstrip("\n")+s[k:]
open('layers.mjs','w',encoding='utf8').write(s)
E('src/screen.css',
("transform-origin: 68.2% 49.6%","transform-origin: 65% 51.6%"),
("36% { rotate: 8deg; animation-timing-function: ease-in; } 47% { rotate: -13deg;","36% { rotate: 6deg; animation-timing-function: ease-in; } 47% { rotate: -10deg;"),
("translate: 1.4% 12%;","translate: -0.6% 12%;"),("translate: 1.4% 14.6%;","translate: -0.6% 14.4%;"),("translate: 1% 5.6%;","translate: -0.4% 5.6%;"),
("translate: 8.6% 23%;","translate: 7.6% 19%;"),("translate: 8.6% 25%;","translate: 7.6% 21.4%;"),
("rotate: 0deg; scale: 1; animation-timing-function: ease-in-out; } 8% { translate: 0 0; scale: 1.015 0.975; animation","rotate: 0deg; animation-timing-function: ease-in-out; } 8% { translate: 0 0; animation"),
(" scale: 0.995 1.01;",""),(" scale: 1.012 0.98;",""))
open('src/screen.css','a',encoding='utf8').write("""[data-theme='night'] .gr { background-image: repeating-linear-gradient(to right, #fffaed 0 18px, transparent 18px 40px); }
[data-theme='night'] .oc[data-st='3'] .gr { opacity: 0.45; }
[data-theme='night'] .a-riding .line1, [data-theme='night'] .a-riding .line2 { filter: brightness(0) invert(0.96) sepia(0.1); }
/* The word sits towards the circle's middle, where the circle is wide enough for it. */
.sm .nav button { padding-bottom: 7px; }
.sm .nav .i { height: 23px; }
.nav .ink { border-radius: 999px; }
""")
