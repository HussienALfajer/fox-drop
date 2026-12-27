def load(p): return open(p,encoding='utf8').read()
def save(p,s): open(p,'w',encoding='utf8').write(s)
s=load('src/screen.js')
def r(a,b):
    global s
    assert a in s,a[:90]; s=s.replace(a,b,1)
r("    for (const l of [...this.layers]) l.end();\n    this.m.items.delete('glide');","    for (const l of [...this.layers]) l.end();\n    this.m.items.delete('sign');\n    this.signEl?.remove();\n    this.signEl = null;\n    this.sent = false;\n    this.m.items.delete('glide');")
r("  turn(r) {\n","  turn(r) {\n    this.auto();\n")
r("const ra = pic ? 24 :","const ra = pic ? parseFloat(style.borderRadius) || 24 :")
r("    const put = (v) => {\n      const p = clamp(v);\n      const r = {","    /* What the tabs covered stays covered while it leaves its place. */\n    const under = !panel && !up ? Math.min(this.navH, Math.max(0, a.y + a.h - (this.h - this.navH))) : 0;\n    const put = (v) => {\n      const p = clamp(v);\n      layer.style.clipPath = under && p < 0.3 ? `inset(0 0 ${this.navH * (1 - p / 0.3)}px 0)` : '';\n      const r = {")
save('src/screen.js',s)
s=load('src/screen.css')
r(".nav::before { inset: -26px -16px -16px;",".nav::before { inset: -16px -16px -16px;")
i=s.index(".stub { position: relative;"); j=s.index(".stub b {",i)
s=s[:i]+""".stub { position: relative; display: grid; grid-template-columns: repeat(3, 1fr); padding: 11px 14px; text-align: center; }
.stub::before { content: ''; position: absolute; top: 0; inset-inline: 14px; border-top: 2px dashed var(--color-line); }
.stub > i { position: absolute; top: -8px; width: 9px; height: 18px; background: var(--color-canvas); border: var(--stroke-thin) solid var(--color-line); }
.stub > i:nth-child(1) { right: 0; border-right: 0; border-radius: 9px 0 0 9px; }
.stub > i:nth-child(2) { left: 0; border-left: 0; border-radius: 0 9px 9px 0; }
"""+s[j:]
s+=""".ph:not(.sm) .k-ticket .cv { aspect-ratio: 2.2; }
[data-theme='night'] .o-scene .disc, [data-theme='night'] .sc0 i { background: var(--color-text-2); opacity: 0.28; }
"""
save('src/screen.css',s)
s=load('look.mjs'); r("s.$('.cd .tx0')","s.$('.cd .tx0 b')"); save('look.mjs',s)
s=load('press.mjs'); r("scrollTop = 330","scrollTop = 460"); save('press.mjs',s)
s=load('build.mjs')
i=s.index("for (const n of ['order-ready'"); 
s=s[:i]+"FOX['order-ready'] = await cut(`${HERE}fox/order-ready.png`, true);\n"+s[i:].replace("'order-ready', ","",1)
save('build.mjs',s)
