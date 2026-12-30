# parts5_DK_26b.py: what the three bloody kings share (DK_26b, DK_23b, DK_4b): blood that runs, drips, smears and pools, crowns with a hold on the brow, a head turned as a whole
from parts3_DK_26 import *
from man5 import man as man5, head as head5, CAST
import kingkit
def still(act, d, i=0): return kingkit._frame(act, d, i)
def seq(t, *keys):                                    # hard steps: (from t, value).. the value holds till the next key
    v = keys[-1][1]
    for a, q in keys:
        if t % N >= a: v = q
    return v
def ramp(t, a, b, pw=1.): return max(0., min(1., (t - a) / (b - a))) ** pw
def runs(spots, grow=0):                              # blood that has run down: (x, y, long, side): a red thread, its wet end W, a dark px beside its head
    o = {}
    for x, y, n, *s in spots:
        n += grow
        for j in range(n): o[x, y + j] = 'r'
        if n > 1: o[x, y + n - 1] = 'w' if n < 4 else 'r'
        if s and s[0]: o[x + s[0], y] = 'r'; o.setdefault((x + s[0], y + 1), 'w')
    return o
def drips(t, spots, per=N):                           # drops that let go and fall: (x, y0, y1, birth): it hangs two steps, falls faster and faster, splashes flat
    o, gr = {}, {}
    for x, y0, y1, b in spots:
        a = (t - b) % per
        if a < 3: o |= {(x, y0 + j): 'r' for j in range(1 + a // 2)}
        elif a < 9:
            y = y0 + round((y1 - y0) * ((a - 2) / 6) ** 1.8)
            o |= {(x, y - j): c for j, c in enumerate('rrw'[:2 + (a > 5)]) if y - j >= y0}
            if a in (5, 6): o[x, y] = 'W'
        elif a < 11: gr |= {(x - 1, y1): 'r', (x, y1): 'r', (x + 1, y1): 'r', (x - 2 + (a > 9) * 5, y1 - 1): 'r'}
        elif a < 17: gr |= {(x - 1, y1): 'w', (x, y1): 'r', (x + 1, y1): 'w'}
    return o, gr
def hashed(*a): return random.Random(repr(a)).random()
def smear(fr, t, lanes, per=None, life=None):         # what drags behind him on the grass: lanes (across, breadth, from, to, seed, density); it lies still in the world while he goes on
    vx, vy = SPEED[fr.dir]; v = abs(vx) + abs(vy); side_ = fr.dir in ('right', 'left'); per = per or (32 if side_ else 48)
    go = round(v * t) if fr.act == 'walk' else 0; o = {}; back = {'down': -1, 'up': 1, 'right': -1, 'left': 1}[fr.dir]
    for off, wide, a, b, seed, dens in lanes:
        for s in range(a, b):
            w = (go - s) % per; q = (s - a) / max(1, b - a); mid = off + round((1.6 * math.sin(4 * math.pi * w / per + seed) + .5 * math.sin(6 * math.pi * w / per)) if dens > 1 else 1.1 * math.sin(2 * math.pi * w / per + seed) * (.7 if wide < 3 else 1))
            n = wide if q < .55 or dens > 1 else max(1, wide - 1) if q < .8 else 1
            for j in range(n):
                h = hashed(seed, w // 3, j); 
                if h > (dens * (1.25 - q * .8) if dens <= 1 else 9 if q < .72 else .55): continue
                c = 'w' if j == n - 1 and n > 1 or q > .72 or dens <= 1 and hashed(seed, w // 4, 'd') > .82 else 'r'
                if n > 2 and j == 1 and hashed(seed, w // 5, 'W') > .8 and q < .4: c = 'W' if w % 5 == 1 else c
                p = (back * s, mid + j) if side_ else (mid + j, back * s); o[p] = c
    return o
POOL = 'krrrrrrrrrrrw'
def pool(cx, cy, rx, ry, seed=0, wet=((-.4, -.3),), lobes=3):   # a pool seen from above: an uneven edge, dark at its lower rim, one or two wet lights
    o = {}
    for x in range(int(cx - rx - 3), int(cx + rx + 4)):
        for y in range(int(cy - ry - 2), int(cy + ry + 3)):
            a = math.atan2((y - cy) / max(.1, ry), (x - cx) / max(.1, rx)); r = 1 + .16 * math.sin(lobes * a + seed) + .1 * math.sin(5 * a + seed * 2.3)
            d = math.hypot((x - cx) / max(.1, rx), (y - cy) / max(.1, ry)) / r
            if d <= 1: o[x, y] = 'w' if d > .8 and (y > cy or x > cx + rx * .6) else 'r'
    for u, v in wet:
        x, y = round(cx + u * rx), round(cy + v * ry)
        for j in range(2 + (rx > 8)):
            if (x + j, y) in o: o[x + j, y] = 'W'
    return o
def crownof(grid, fr, t, x0=-7, y=-17, wide=4, at0=2, over='y', dx=0, ink='k'):   # a crown that lags the head by nothing: it is on him for good
    n = len(grid.split()); px = bend(rows(x0, y - n, grid), 0, 1, wide); px = glint(px, t, over, at0, 24, 34, -14) if over else px
    return rim(move(px, dx, fr.bob), ink)
def bleed(cr, hd, spots):                             # thick wet blood that runs down a crown and on into the brow: (x, from, long, two wide), only where there is crown or head
    o = {}
    for x, y, n, two in spots:
        for j in range(n):
            for i, c in enumerate('rw' if two else 'r'):
                p = (x + i, y + j)
                if (cr.get(p) or hd.get(p)) and hd.get(p) != 'W' and (i == 0 or j > 1 and j < n - 1): o[p] = c
    if spots: x, y, n, _ = spots[0]; o[x, y + n // 2] = 'W'
    return o
def turnhead(px, deg, at_=(0, -12), marks=()):        # the whole head turned round a point, clockwise as seen, by whole px (quarter turns, then three shears): no px is lost; marks -> where they go
    q = round(deg / 90) % 4; r = math.radians(deg - 90 * round(deg / 90)); A, B = -math.tan(r / 2), math.sin(r); ax, ay = at_
    def go(p):
        x, y = p[0] - ax, p[1] - ay
        if abs(deg) <= 24: return x + round(-math.tan(r) * y) + ax, p[1]      # a small lean moves whole rows: the face stays whole
        for _ in range(q): x, y = -y, x
        x += round(A * y); y += round(B * x); x += round(A * y); return x + ax, y + ay
    return {go(p): c for p, c in px.items()}, [go(p) for p in marks]
def turnq(q): return Look(mirror(q.body), mirror(q.behind), mirror(q.front), mirror(q.glow), mirror(q.ground))
def finish(body, glow={}, ground={}): return Look(close(inside(body)), glow=inside(glow), ground={p: c for p, c in inside(ground).items() if c != '.'})
