import re
def L(p): return open(p,encoding='utf8').read()
def S(p,s): open(p,'w',encoding='utf8').write(s)
s=L('layers.mjs')
s=re.sub(r"\['onion', \[\[.*?\]\]\]","['onion', [[420, 135], [440, 122], [462, 118], [466, 114.5], [469, 111], [486, 111], [492, 122], [520, 135], [520, 185], [500, 198], [441, 198], [428, 186], [420, 170]]]",s)
s=s.replace("[['steam', [[440, 0]","x").replace("['steam', [[440, 0]","['steam', [[446, 0]").replace("[466, 113.5], [440, 113.5]]","[466, 113.5], [446, 113.5]]")
s=s.replace("""${n === 'carrot' ? '<circle cx="396.5" cy="196" r="40" fill="#fefbf1"/>' : ''}""","""${{ carrot: '<circle cx="396.5" cy="196" r="40" fill="#fefbf1"/>', onion: '<circle cx="463" cy="156.5" r="42" fill="#fefbf1"/>' }[n] || ''}""")
S('layers.mjs',s)
s=L('press.mjs')
s=s.replace("ink[0] === 50","ink[0] === 66")
i=s.index("    for (const v of ['scene', 'road', 'talk'])"); j=s.index("    await p.click('[data-st=\"offline\"]')",i)
s=s[:i]+"""    await p.click('[data-st="order"]'); await rest(p);
    for (let i = 0; i < 7; i++) { await run(p, () => window.__live.nextStatus()); await p.waitForTimeout(50); } await rest(p);
    ok('fast states settle on one fox', await run(p, () => { const l = window.__live, f = l.$('.oc .fx'); return f.children.length === 1 && !f.firstChild.getAttribute('style') && l.$('.oc .stt').children.length === 1; }));
    for (let i = 0; i < 5; i++) { await run(p, () => window.__live.nextStatus()); await rest(p); const [n, on] = await run(p, () => [window.__live.$('.doer').className, document.querySelector('#phone .doer').getAnimations({ subtree: true }).filter((a) => a.playState === 'running').length]); ok(`${n} goes on`, on >= 2, String(on)); }
    await p.click('[data-set="calm"][data-v="1"]'); ok('less motion: he stands still', await run(p, () => document.querySelector('#phone .doer').getAnimations({ subtree: true }).length === 0)); await p.click('[data-set="calm"][data-v=""]');
    for (const go of ['hop', 'pop', 'ink']) { await p.click(`#side [data-key="go"][data-v="${go}"]`); await rest(p); for (let i = 0; i < 11; i++) { await run(p, (i) => window.__live.toTab([1, 3, 0, 2][i % 4]), i); await p.waitForTimeout(45); } await run(p, () => window.__live.toTab(2)); await rest(p); const z = await run(p, () => { const l = window.__live, a = l.rect(l.$('.ink')), b = l.rect(l.el.querySelectorAll('.nav button')[2]); return [Math.round(a.w), Math.abs(a.x + a.w / 2 - b.x - b.w / 2) < 1, [...l.el.querySelectorAll('.nav button')].map((x) => +x.style.getPropertyValue('--on')).join('')]; }); ok(`${go}: fast tabs land`, z[0] === 66 && z[1] && z[2] === '0010', z.join()); await run(p, () => window.__live.toTab(0)); await rest(p); }
    await run(p, () => window.__live.refresh()); await p.waitForTimeout(900); const pl = await run(p, () => { const l = window.__live, w = l.rect(l.$('.wait')), c = l.rect(l.$('.loc')); return [Math.round(w.y + w.h), Math.round(c.y), Math.round(w.y)]; }); await p.locator('#phone').screenshot({ path: `${HERE}out/pull.png` }); ok('the mark stands clear above the scene', pl[0] <= pl[1] && pl[2] >= 42, pl.join()); await rest(p); ok('and the scene goes back', await run(p, () => window.__live.pull === 0 && getComputedStyle(window.__live.$('.wait')).opacity === '0'));
"""+s[j:]
S('press.mjs',s)
s=L('stages.mjs')
s=s.replace("{ card: 'ticket', trip }","{}").replace("for (const trip of ['scene', 'road', 'talk']) ","for (const theme of ['day', 'night']) ").replace("add('order', {}, st)","add('order', { theme }, st)")
s=s.replace("for (const card of ['ticket', 'whole', 'poster']) ","for (const theme of ['day', 'night']) ").replace("{ card, trip: 'scene' }","{ theme }").replace("const add = (state, look, st","const add = (state, { theme }, st").replace("{ ...set, look, state: 'home'","{ ...set, theme, state: 'home'").replace("${look.trip}/${look.card}","${theme}")
S('stages.mjs',s)
s=L('shots.mjs'); s=s.replace("['card', 'trip']","['bar', 'go']"); S('shots.mjs',s)
s=L('src/screen.css')
s+=""".sm .note[role='alert'] { padding: 8px 14px; }
.ph.sm.big .lc:has(.note[role='alert']) .say0 { display: none; }
"""
S('src/screen.css',s)
