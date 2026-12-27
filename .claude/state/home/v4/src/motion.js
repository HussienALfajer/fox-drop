/* One clock for every movement of a phone: springs and fades step together, start again from what is visible, and can be stopped at any moment. */
/* global TOKENS, matchMedia, requestAnimationFrame */
const lerp = (a, b, p) => a + (b - a) * p;
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const OUT = (() => {
  const [x1, y1, x2, y2] = TOKENS.curve.out;
  const at = (a, b, t) => 3 * a * t * (1 - t) ** 2 + 3 * b * t * t * (1 - t) + t ** 3;
  return (x) => {
    let lo = 0;
    let hi = 1;
    for (let i = 0; i < 18; i++) {
      const m = (lo + hi) / 2;
      if (at(x1, x2, m) < x) lo = m;
      else hi = m;
    }
    return at(y1, y2, (lo + hi) / 2);
  };
})();
const LIVE = { rate: 1, calm: matchMedia('(prefers-reduced-motion: reduce)').matches };

class Motion {
  constructor(live) {
    this.items = new Map();
    this.timers = [];
    this.live = live;
    this.on = false;
  }
  wake() {
    if (!this.live || this.on) return;
    this.on = true;
    let last = null;
    const step = (now) => {
      const dt = last === null ? 16 : Math.min(48, now - last);
      last = now;
      this.tick(dt * LIVE.rate);
      if (this.items.size || this.timers.length) requestAnimationFrame(step);
      else this.on = false;
    };
    requestAnimationFrame(step);
  }
  tick(ms) {
    for (const t of [...this.timers]) {
      t.ms -= ms;
      if (t.ms <= 0) {
        this.timers.splice(this.timers.indexOf(t), 1);
        t.fn();
      }
    }
    for (const [key, m] of [...this.items]) {
      if (this.items.get(key) !== m) continue;
      let end = false;
      if (m.ms) {
        m.t = Math.min(m.ms, m.t + ms);
        m.x = lerp(m.from, m.to, m.even ? m.t / m.ms : OUT(m.t / m.ms));
        end = m.t >= m.ms;
      } else {
        for (let left = ms / 1000; left > 0; left -= 0.002) {
          const d = Math.min(left, 0.002);
          m.v += (m.k * (m.to - m.x) - m.c * m.v) * d;
          m.x += m.v * d;
        }
        end = Math.abs(m.to - m.x) < m.eps && Math.abs(m.v) < m.eps * 20;
      }
      if (end) {
        m.x = m.to;
        this.items.delete(key);
      }
      m.put(m.x);
      if (end) m.done?.();
    }
  }
  after(ms, fn) {
    const t = { ms, fn };
    this.timers.push(t);
    this.wake();
    return () => {
      const i = this.timers.indexOf(t);
      if (i >= 0) this.timers.splice(i, 1);
    };
  }
  /* A movement that is asked again keeps its place and its speed. */
  go(key, { from, to, spring, ms, even, put, done, eps = 0.001 }) {
    const old = this.items.get(key);
    const x = old ? old.x : from;
    if (LIVE.calm && this.live) {
      this.items.delete(key);
      put(to);
      done?.();
      return;
    }
    const s = spring && TOKENS.spring[spring];
    this.items.set(key, { x, from: x, to, v: old?.v || 0, t: 0, ms, even, k: s?.stiffness, c: s?.damping, put, done, eps });
    put(x);
    this.wake();
  }
  running(key) {
    return this.items.has(key);
  }
  drop(prefix) {
    for (const k of [...this.items.keys()]) if (k.startsWith(prefix)) this.items.delete(k);
  }
}
