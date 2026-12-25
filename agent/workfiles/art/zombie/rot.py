# rot.py: what the zombie's dark weapons share (the user 2026-12-25: rotten, burning): flames that sit on things, burn as a stack on a foe, rot on the ground. flame() is tallow.py's own
from scene import *
from tallow import flame
RED, COLD = 'sor', 'Wyb'
def fx(c, n, fn, wait=0): t0 = c.t + wait; c.until = max(getattr(c, 'until', 0), t0 + n); c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
def tongue(sc, x, y, up, h, w, t, seed=0, tones=RED, z=.6, lean=-.1): sc.put(Cell(ink(flame(h, w, lean, t + seed * 5, tones, seed)), True), x, y, lift=up, shadow=False, z=z)
def burn(c, f, n=1, tones=RED):                      # the burn stack: a flame a stack sits on the foe, bites every 14 frames, then one goes out
    new = not getattr(f, 'burning', 0); f.burning = min(3, getattr(f, 'burning', 0) + n); f.burn0 = c.t
    if not new: return
    def d(sc, t):
        if f.hidden or not f.burning: f.burning = 0; return
        k = t - f.burn0
        if k and k % 14 == 0: f.flash = 1; c.burst('ember', f.x, f.y + 1, f.high, 3, 1, lift=1.4, life=14)
        if k >= 42: f.burning -= 1; f.burn0 = t
        for i in range(f.burning): tongue(sc, f.x + ((0,), (-5, 5), (-7, 0, 7))[f.burning - 1][i], f.y + 2, f.lift + f.high * (1.5 if f.big else .9) + (i == 1) * 2, 8 + (i == 1) * 2, 2.3, t, i + 1, tones, 5)
        if t % 6 == 0: c.rise_('okkn', f.x, f.y, f.high * 2 + f.lift, 1, 5, .9, 18, shape='flake')
    c.each.append(d)
def fireground(c, x, y, r, n, life=60, tones=RED, hit=None):      # n flames stand on black grass, the outer ones go first
    seed = random.randrange(50); c.scorch(x, y, r, life + 12); S = [(math.cos(i * 2.4 + seed) * r * ((i + .5) / n) ** .5, math.sin(i * 2.4 + seed) * r * .42 * ((i + .5) / n) ** .5, i) for i in range(n)]; done = {}
    def d(k, sc):
        for a, b, i in S:
            q = (k - i % 4) / (life * (1 - .45 * i / n)); s = min(1, (k - i % 4) / 4) * (1 if q < .6 else max(0, 1 - (q - .6) / .4))
            if s > .15: tongue(sc, x + a, y + b, 0, (7 + 5 * noise2(i, seed)) * s, (2 + noise2(i, 3)) * s ** .5, k, i, tones, .5)
        for f in c.foes:
            if not f.hidden and k < life * .8 and math.hypot(f.x - x, (f.y - y) * 2.2) < r and k - done.get(f, -99) > 20: done[f] = k; hit and hit(f)
    fx(c, life, d)
def rotground(c, x, y, rx, life=96):                  # the grass under it goes black and wet, small pale caps come up; who walks in it is slow
    seed = random.randrange(50); G = {}; r = random.Random(seed); m_ = max(1, round(rx / 4.5)); caps = [(round(math.cos(a) * rx * q), round(math.sin(a) * rx * .36 * q), i, r.choice((1, 1, 2, 3))) for i in range(m_) for a, q in ((r.uniform(0, 6.3), r.uniform(.15, .8)),)]
    for a in range(-round(rx) - 3, round(rx) + 4):
        for b in range(-round(rx * .5), round(rx * .5) + 1):
            m = math.hypot(a, b * 2.3) / rx + (soft(a + seed, b, seed) - .5) * .7
            if m < 1: G[a, b] = (m, 'w' if m < .55 and soft(a, b, 9) > .4 else 'n' if m < .8 else 'g')
    def d(k, sc):
        grow = min(1, k / 7) * (1 if k < life * .75 else max(0, 1 - (k / life - .75) * 4)); sc.flat(Cell({q: v for q, (m, v) in G.items() if m < grow}), x, y)
        for a, b, i, tall in caps:
            s = min(tall, (k - 8 - i * 2) // 3) if k < life - 22 + i else tall - (k - life + 22 - i) // 3
            if s > 0: sc.put(Cell(ink({**{(p, -s): 'W' if p < 0 else 's' if p < 1 else 'u' for p in range(-(s > 1) - (s > 2), 1 + (s > 1))}, **{(0, -q): 'u' for q in range(s)}}), True), x + a, y + b, shadow=False, z=.1)
        if k % 7 == 3 and k < life * .7: c.rise_('gnnk', x, y, 2, 1, rx * .6, .5, 26, shape='flake')
        for f in c.foes:
            inside = not f.hidden and math.hypot(f.x - x, (f.y - y) * 2.2) < rx and k < life * .85
            if inside and not getattr(f, 'slow_', None): f.slow_ = f.speed; f.speed *= .35
            elif not inside and getattr(f, 'slow_', None) and getattr(f, 'slowby', None) == seed: f.speed = f.slow_; f.slow_ = None
            if inside: f.slowby = seed
    fx(c, life, d)
def spores(c, x, y, up, n=5): [c.puff(x + random.uniform(-7, 7), y, up + random.uniform(-3, 4), random.uniform(2.5, 4.5), 'ugnk', 26, vx=random.uniform(-.7, .7), vu=.25, wait=i % 3) for i in range(n)]
