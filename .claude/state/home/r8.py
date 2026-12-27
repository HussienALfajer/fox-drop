import re
def L(p): return open(p,encoding='utf8').read()
def S(p,s): open(p,'w',encoding='utf8').write(s)
s=L('src/parts.js'); s=s.replace('class="act a-${','class="doer a-${'); S('src/parts.js',s)
s=L('src/screen.css'); i=s.index('/* ==== Fourth round'); h,t=s[:i],s[i:]
t=t.replace('.act','.doer').replace('.sm .nav .ink { width: 58px','.sm .nav .ink { width: 58px').replace('.big .nav .ink { width: 80px; }','.big .nav .ink { width: 76px; }').replace('.big.sm .nav .ink { width: 80px;','.big.sm .nav .ink { width: 74px;').replace('background: var(--ball); will-change','background: color-mix(in srgb, var(--color-action) calc(var(--hot, 0) * 100%), var(--ball)); will-change')
S('src/screen.css',h+t)
s=L('src/screen.js')
a=s.index("      /* It hops over the gap"); b=s.index("      /* It goes out here and lights up there. */")
s=s[:a]+"""      /* It closes to an ember, the ember flies, and opens where he pressed. */
      const low = 0.2;
      const hop = (p) => {
        const go = clamp((p - 0.16) / 0.52);
        at(lerp(x0, to, go * go * (3 - 2 * go)));
        o.y = was.y * (1 - p) - 12 * Math.sin(Math.PI * go);
        const open = clamp((p - 0.62) / 0.38);
        o.s = p < 0.62 ? lerp(was.s, low, clamp(p / 0.24)) : lerp(low, 1, 1 - (1 - open) ** 3) + 0.08 * Math.sin(Math.PI * open);
      };
"""+s[b:]
s=s.replace("      el.style.width = `${w}px`;","      el.style.width = `${w}px`;\n      el.style.setProperty('--hot', this.look.go === 'hop' ? clamp((0.75 - o.s) / 0.4) : 0);",1)
s=s.replace("this.look.go === 'hop' ? 440 : 380","this.look.go === 'hop' ? 460 : 380").replace("f(this.look.go === 'hop' ? t * t * (3 - 2 * t) : t)","f(t)").replace(" * clamp(1 + o.y / 40)","")
s=s.replace("clamp((x - 22) / 26)","clamp((x - 34) / 22)").replace("clamp((x - 22) / 34)","clamp((x - 34) / 26)")
S('src/screen.js',s)
s=L('src/page.js'); s=s.replace("['hop', 'القفزة', 'الدائرة تقفز كالكرة من فوق الفراغ وتهبط على الوجهة.']","['hop', 'الجمرة', 'الدائرة تنكمش إلى جمرة برتقالية، تطير، ثم تتفتح في الوجهة. الأكثر تميزاً.']"); S('src/page.js',s)
import math
s=L('layers.mjs')
c='['+', '.join('[%.1f, %.1f]'%(396.5+38.5*math.cos(a*math.pi/12),196+38.5*math.sin(a*math.pi/12)) for a in range(24))+']'
assert c in s
s=s.replace(c,c.replace('x','x') and '['+', '.join('[%.1f, %.1f]'%(396.5+33.5*math.cos(a*math.pi/12),196+33.5*math.sin(a*math.pi/12)) for a in range(24))+']')
s=s.replace("await draw(`<clipPath","await draw(`${n === 'carrot' ? '<circle cx=\"396.5\" cy=\"196\" r=\"40\" fill=\"#fefbf1\"/>' : ''}<clipPath")
S('layers.mjs',s)
