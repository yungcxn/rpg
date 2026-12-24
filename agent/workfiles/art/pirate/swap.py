# swap.py [a|b|c]..: the hat changed as he swaps weapons, three ways, each through all five hats, him from the right and from the
# front side by side. a: flipped off the brim, it turns over in the air and comes down as the next. b: fog winds up him, takes one,
# leaves one. c: he bows, the hat goes through black water in his own shadow and comes up as the next. -> scratch/pirate/base/swap_<way>.png
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
from scene import Stage, EASE, soft, kept, lerp
import random
F = Front; W2, H2, GROUND, AT = 160, 88, 70, dict(right=42, down=118); LEVEL = 2; ORDER = ('tricorn', 'bicorn', 'navy', 'feather', 'scarf')
SHED = dict(tricorn='ember', bicorn='ash', navy='water', feather='feather', scarf='blood')      # what each trade loses on the way
@functools.lru_cache(maxsize=None)
def loosehat(name, view):                           # the hat by itself, round its own middle; and that middle on his head
    top, tails, _ = hat(name, LEVEL, view); px = dict(top); [px.update({q: v for q, v in t.items() if q not in px}) for t in tails]; px = ink(px); xs = [x for x, _ in top]; ys = [y for _, y in top]; m = ((min(xs) + max(xs) + 1) // 2, (min(ys) + max(ys) + 1) // 2)
    return {(x - m[0], y - m[1]): c for (x, y), c in px.items()}, m
def tumble(px, turn, roll=0):                       # turned over its long side: 0 as worn, 180 the dark inside up; roll in the picture
    c = math.cos(math.radians(turn)); ys = [y for _, y in px]; a, b = min(ys), max(ys); out_ = {}; h = max(.18, abs(c))
    for (x, y) in {(x, round(v * h)) for x, v in px}:
        v = px.get((x, max(a, min(b, round(y / h)))))
        if not v: continue
        if c < 0: v = v if v in 'sr' else 'n' if (x, y) in {(x, round((b - 2) * h))} else 'k'
        out_[x, y if c >= 0 else -y] = v
    if roll: u, w = math.cos(math.radians(roll)), math.sin(math.radians(roll)); r = 14; src = out_; out_ = {(x, y): src[q] for x in range(-r, r + 1) for y in range(-r, r + 1) for q in [(round(x * u + y * w), round(-x * w + y * u))] if q in src}
    return whole(ink(out_))
class Man(Act):
    def __init__(s, c, view): super().__init__(c, {}, AT[view], GROUND, 'right'); s.view, s.p, s.hat, s.over, s.under, s.i = view, REST[view], ORDER[0], [], [], 0; c.acts.append(s)
    def cell(s): p = copy.copy(s.p); p.i = s.i; return drawn(s.view, LEVEL, s.hat, p)
    def head(s):                                    # how far his head is from its rest
        p = s.p; k = p.lean if s.view == 'right' else 0; return round(p.head[0] + 12 * k) + (round(p.x) if s.view == 'down' else 0), round(p.head[1]) + round(p.sink)
    def draw(s, sc):
        sc.flat(Cell({(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / 12) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        for z, g in ((-.5, s.under), (.5, None), (1, s.over)):
            if g is None: sc.put(s.cell(), s.x, s.y, shadow=False, z=.5); continue
            for px, dx, dy in g: sc.put(Cell(px, True), s.x + dx, s.y, lift=-dy, shadow=False, z=z)
        s.over, s.under = [], []
    def go(s, keys):                                # through the key poses, a frame each
        for pose, n, how in keys:
            a = s.p
            for i in range(n): k = EASE[how]((i + 1) / n); s.p = a.mix(pose, k) if isinstance(a, Pose) else between(a, pose, k); yield
import copy
REST = dict(right=Pose(feet=((4, 0), (-4, 0))), down=F(legs=((-.5, 0, ''), (.5, 0, ''))))
def shed(c, m, name, at, n=4, up=1.4):
    kind = SHED[name]; x, y = m.x + at[0], -at[1]
    c.burst(kind if kind != 'water' else 'soul', x, m.y + 2, y, n, 1.1, 0, 360, lift=up * .7, g=.09 if kind in ('ash', 'feather', 'ember') else .3, shape='quill' if kind == 'feather' else 'flake', streak=3 if kind in ('ember', 'water', 'blood') else 0, life=13, drag=.95, sway=.3 if kind in ('ash', 'feather') else 0)
def way_a(c, m, new):                               # 27 frames: the finger under the brim, up, over, down onto his head
    old = m.hat; r = m.view == 'right'; start = m.p
    if r: K = [(Pose(sink=1.4, lean=.1, head=(0, 1), near=(8, -14), feet=((4, 0), (-4, 0)), plait=-1), 5, 'both'), (Pose(sink=-.4, lean=-.14, head=(-1, -1), near=(10, -19), feet=((5, 0), (-4, 0)), plait=3, tail=2), 2, 'out'), (Pose(sink=0, lean=-.1, head=(-1, 0), near=(6, -8), feet=((5, 0), (-4, 0)), plait=1), 8, 'both'),
            (Pose(sink=.6, lean=-.02, near=(6, -9), feet=((4, 0), (-4, 0)), plait=0), 3, 'both'), (Pose(sink=2.4, lean=.05, head=(0, 0), hat=(0, 0), near=(8, -13), feet=((5, 0), (-5, 0)), plait=-2), 1, 'line'), (Pose(sink=1.6, lean=.1, head=(0, 1), near=(8, -14), feet=((5, 0), (-5, 0)), plait=1), 3, 'out'), (REST['right'], 5, 'both')]
    else: K = [(F(sink=1.4, head=(0, 1), arms=(('to', -10, -16, -14, -9), (0, 0, '')), plait=(-1, 1), legs=((-1, 0, ''), (1, 0, ''))), 5, 'both'), (F(sink=-.4, x=1, head=(0, -1), arms=(('to', -14, -22, -15, -12), (1, -1, '')), plait=(2, -2), tail=(4, 4), lift=3, open=1, legs=((-1, 0, ''), (1, 0, ''))), 2, 'out'), (F(sink=0, x=1, arms=(('to', -12, -9, -15, -9), (0, 0, '')), plait=(1, -1), legs=((-1, 0, ''), (1, 0, ''))), 8, 'both'),
            (F(sink=.6, arms=(('to', -12, -9, -14, -8), (0, 0, '')), legs=((-1, 0, ''), (1, 0, ''))), 3, 'both'), (F(sink=2.4, arms=(('to', -11, -14, -14, -8), (1, 0, '')), plait=(-2, 2), tail=(3, 3), lift=2, open=1, legs=((-1.5, 0, ''), (1.5, 0, ''))), 1, 'line'), (F(sink=1.6, head=(0, 1), arms=(('to', -10, -15, -14, -8), (0, 0, '')), plait=(1, -1), legs=((-1, 0, ''), (1, 0, ''))), 3, 'out'), (REST['down'], 5, 'both')]
    A, B = 6, 18; h0, h1 = loosehat(old, m.view), loosehat(new, m.view); back_ = -5 if r else 4
    for t, _ in enumerate(m.go(K)):
        if A <= t < B:
            u = (t - A + 1) / (B - A + 1); m.hat = None; dx, dy = m.head(); a, b = h0[1], h1[1]; px = h0[0] if u < .5 else h1[0]; high = 27 * (1 - (2 * u - 1) ** 2)
            at = (round(lerp(a[0], b[0], u) + dx * (u > .7) + back_ * math.sin(u * math.pi)), round(lerp(a[1], b[1], u) + dy * (u > .7) - high)); m.over.append((tumble(px, 360 * u, (-18 if r else 16) * math.sin(u * math.tau)), *at))
            if t in (A + 5, A + 6): shed(c, m, old if t == A + 5 else new, at, 3)
            if t == A: c.burst('spark', m.x + (9 if r else -11), m.y + 1, 19, 3, 1.2, -90, 60, lift=1, life=8)
        elif t == B: m.hat = new; [c.burst('ash', m.x + s * 8, m.y + 2, 14, 3, 1.3, 0 if s > 0 else 180, 50, lift=.7, g=.12, life=11, shape='flake', streak=0) for s in (-1, 1)]
        yield
def wisp(m, h1, long, turn, r=2.4, wide=13):         # a strand of fog on its way round him: fat ahead, torn to threads behind; before and behind him
    f, b = {}, {}; n = round(long * 3)
    for i in range(n + 1):
        q = i / n; h = h1 - long * (1 - q)
        if h < 0: continue
        ang = h * .34 + turn; w = wide * (1 - .012 * h); x, z = math.cos(ang) * w, math.sin(ang); y = -h + z * 2.2; w_ = r * q ** .8 * (1 if q < .93 else .7); lay_ = f if z > -.1 and not 8 < h < 21 else b
        for a in range(-3, 4):
            for d in range(-3, 4):
                l = math.hypot(a * .8, d * 1.25) / max(.5, w_)
                if l > 1 or q < .8 and soft((x + a) * 1.3 + 60, (y + d) * 2 + 120, 3) > .35 + q * .75: continue
                k = 'W' if z > .1 and d < 1 and l < .75 and q > .35 else 'y' if z > -.1 and (d < 2 and l < .9) else 'b'; p = round(x + a), round(y + d)
                if lay_.get(p) != 'W': lay_[p] = k
    return f, b
def bank(k, w, h, seed, t):                         # a low bank of fog, k how thick: a lens with a torn rim, open below
    return {(x, y): 'W' if y < -h * .35 + soft(x + t * .4, 3, seed) * 3 - 1 else 'y' if y < 1 else 'b' for x in range(-w - 3, w + 4) for y in range(-h, h + 1) if math.hypot(x / w, y / h) + (soft(x + seed - t * .5, y * 1.6 + 40, seed) - .5) * .9 < k}
def way_b(c, m, new):                               # 28 frames: up out of the ground, round him, over the head and off with the hat
    old = m.hat; r = m.view == 'right'
    if r: K = [(Pose(sink=1, lean=.02, head=(0, 1), feet=((4, 0), (-4, 0)), tail=1), 6, 'both'), (Pose(sink=1.4, lean=.06, head=(0, 2), near=(-6, -4), feet=((4, 0), (-4, 0)), tail=4, plait=-2), 6, 'both'), (Pose(sink=.4, lean=-.04, head=(0, 1), near=(-7, -5), feet=((4, 0), (-4, 0)), tail=5, plait=-3), 5, 'both'), (Pose(sink=-.3, lean=-.06, head=(0, -1), feet=((4, 0), (-4, 0)), tail=2, plait=-1), 4, 'out'), (REST['right'], 7, 'both')]
    else: K = [(F(sink=1, head=(0, 1), legs=((-1, 0, ''), (1, 0, '')), tail=(1, 1)), 6, 'both'), (F(sink=1.4, head=(0, 2), arms=((-2, -1, ''), (2, -1, '')), legs=((-1, 0, ''), (1, 0, '')), tail=(4, 5), lift=3, wave=2, plait=(-2, 2), open=1), 6, 'both'), (F(sink=.4, head=(0, 1), arms=((-2, -2, ''), (2, -2, '')), legs=((-1, 0, ''), (1, 0, '')), tail=(6, 5), lift=5, wave=5, plait=(-2, 2), open=2), 5, 'both'), (F(sink=-.3, head=(0, -1), arms=((-1, 0, ''), (1, 0, '')), legs=((-1, 0, ''), (1, 0, '')), tail=(3, 3), lift=2, wave=7, plait=(-1, 1), open=1), 4, 'out'), (REST['down'], 7, 'both')]
    h0, h1 = loosehat(old, m.view), loosehat(new, m.view); take, give = 11, 14
    for t, _ in enumerate(m.go(K)):
        for i in range(3):                          # three strands chase each other up
            u = (t - i * 1.6) / 13
            if 0 < u < 1.22: f, b = wisp(m, 34 * u ** 1.15, 15 + 5 * math.sin(min(1, u) * math.pi), i * 2.1 - t * .16 + (0 if r else 1), 1.9 * min(1, u * 4) * (1 if u < 1 else max(.3, 1 - (u - 1) * 2.4))); m.over.append((f, 0, 0)); m.under.append((b, 0, 0))
        low_ = math.sin(min(1, (t + 1) / 13) * math.pi) * .95
        if low_ > .1: m.over.append((bank(low_, 17, 3, 7, t), 0, 1))
        crown_ = math.sin(max(0, min(1, (t - 8) / 9)) * math.pi)
        dx, dy = m.head()
        if take <= t < take + 12:                   # the old one goes up in the fog, eaten from below, turning to fog
            k = (t - take + 1) / 12; m.hat = None if t < give else new; a = h0[1]; px = {q: ('W' if v in 'Wsyo' else 'y' if v in 'rnuib' else 'b') if k > .3 else v for q, v in h0[0].items() if soft(q[0] + 20, q[1] * 1.4 + 30, 4) + (q[1] + 6) / -22 * .5 > k * 1.05 - .25}
            if px: m.over.append((px, a[0] + dx + round(math.sin(k * 4) * 3), a[1] + dy - round(20 * k ** 1.3)))
        if take <= t < give:                        # the new one stands in it first as fog
            px = {q: 'y' if v != 'k' else 'b' for q, v in h1[0].items() if soft(q[0] + 9, q[1] + 9, 6) < (t - take + 1) / 3}; m.over.insert(0, (px, h1[1][0] + dx, h1[1][1] + dy)) if px else None
        if crown_ > .15: m.over.append(({q: v for q, v in bank(crown_ * .95, 13, 4, 11, t).items() if soft(q[0] + 5, q[1] * 2 + t, 9) < .3 + crown_ * .5}, dx, dy - 21))
        if t == give + 1: shed(c, m, new, (0, -20), 4, 1.2)
        yield
def pool(k, t, seed):                               # black water in his shadow, k open
    px = {}; rx, ry = 17 * k, 5.2 * k
    if k < .12: return px
    for x in range(-22, 23):
        for y in range(-8, 9):
            d = math.hypot(x / rx, y / ry) + (soft(x + seed, y * 2 + t * .3, 2) - .5) * .28
            if d < 1: px[x, y] = 'k' if d > .84 or y < -ry * .45 else 'n'
    for i, (ox, oy, l) in enumerate(((-8, 1, 5), (4, 2, 6), (-1, -1, 4))):
        for j in range(l): q = (round(ox * k + j + math.sin(t * .5 + i * 2)), round(oy * k)); px.update({q: 'b' if (t // 4 + i) % 3 else 'y'}) if px.get(q) == 'n' else None
    return px
def way_c(c, m, new):                               # 30 frames: the hand to the hat, off, down in a bow, through the water, up as the next
    old = m.hat; r = m.view == 'right'; f0 = ((4, 0), (-4, 0)); f1 = ((7, 0), (-7, 0))
    if r: K = [(Pose(sink=.6, head=(0, 1), near=(7, -15), feet=f0), 5, 'both'), (Pose(sink=0, lean=-.06, near=(10, -17), feet=((5, 0), (-4, 0)), plait=1), 3, 'both'), (Pose(sink=2, lean=.36, head=(0, 1), near=(12, -6), far=(-9, -8), feet=f1, tail=2, plait=-3), 4, 'into'), (Pose(sink=3, lean=.46, head=(0, 2), near=(12, -2), far=(-9, -10), feet=f1, tail=4, plait=-2), 2, 'out'), (Pose(sink=3, lean=.46, head=(0, 2), near=(10, -1), far=(-9, -10), feet=f1, tail=3, plait=0), 3, 'both'),
            (Pose(sink=2, lean=.28, head=(0, 1), near=(12, -8), far=(-8, -7), feet=f1, tail=1, plait=2), 3, 'both'), (Pose(sink=0, lean=-.05, near=(9, -16), feet=((5, 0), (-5, 0)), plait=2), 3, 'out'), (Pose(sink=1.2, lean=.05, head=(0, 1), near=(7, -15), feet=f0, plait=-1), 2, 'line'), (Pose(sink=.8, lean=.04, head=(0, 1), near=(7, -14), feet=f0), 1, 'both'), (REST['right'], 4, 'both')]
    else:
        lg = ((-1, 0, ''), (1, 0, '')); wide = ((-2, 0, ''), (2, 0, '')); rt = ('to', 13, -10, 14, -8)
        K = [(F(sink=.6, head=(0, 1), arms=(('to', -9, -17, -14, -9), (0, 0, '')), legs=lg), 5, 'both'), (F(sink=0, x=1, arms=(('to', -15, -18, -14, -10), (0, 0, '')), legs=lg, plait=(1, 0)), 3, 'both'), (F(sink=2, x=-1, head=(-1, 3), arms=(('to', -17, -8, -14, -9), rt), legs=wide, tail=(3, 4), lift=2, plait=(-2, -1), open=1), 4, 'into'), (F(sink=3, x=-1, head=(-1, 4), arms=(('to', -14, -5, -13, -8), ('to', 14, -13, 14, -10)), legs=wide, tail=(4, 6), lift=4, wave=2, plait=(-1, 0), open=1), 2, 'out'), (F(sink=3, x=-1, head=(-1, 4), arms=(('to', -12, -5, -13, -8), ('to', 14, -13, 14, -10)), legs=wide, tail=(3, 5), lift=2, wave=4, open=1), 3, 'both'),
            (F(sink=2, x=0, head=(0, 2), arms=(('to', -17, -9, -14, -9), rt), legs=wide, tail=(3, 3), plait=(2, 1), open=1), 3, 'both'), (F(sink=0, x=0, arms=(('to', -13, -18, -14, -10), (0, 0, '')), legs=lg, plait=(1, -1)), 3, 'out'), (F(sink=1.2, head=(0, 1), arms=(('to', -9, -17, -14, -9), (0, 0, '')), legs=lg, plait=(-1, 1)), 2, 'line'), (F(sink=.8, head=(0, 1), arms=(('to', -9, -16, -14, -9), (0, 0, '')), legs=lg), 1, 'both'), (REST['down'], 4, 'both')]
    off, dip, deep, up, on = 5, 11, 14, 17, 24; h0, h1 = loosehat(old, m.view), loosehat(new, m.view); wx, wy = (15, 3) if r else (-14, 5); seed = random.randrange(90)
    for t, _ in enumerate(m.go(K)):
        k = EASE['out'](min(1, max(0, t - 3) / 8)) * (1 - EASE['into'](min(1, max(0, t - 19) / 8))); px = pool(k, t, seed); m.under.append((px, wx - (3 if r else -4), wy)) if px else None
        if t == off: m.hat = None
        if off <= t < on:
            hx, hy = hand_(m); a = (t - off) / (deep - off) if t < deep else 1 - (t - deep) / (on - deep); a = max(0, min(1, a)); name = old if t < deep else new; px, mid = loosehat(name, m.view); s = 1 if r else -1; roll = s * 100 * EASE['both'](a)
            px = tumble(px, 0, roll); near_ = (mid[0] + m.head()[0], mid[1] + m.head()[1]); u = math.radians(roll); grip = (-7 * s, 3); gx, gy = grip[0] * math.cos(u) - grip[1] * math.sin(u), grip[0] * math.sin(u) + grip[1] * math.cos(u); at = (hx - gx, hy - gy); w = min(1, a * 5); at = round(lerp(near_[0], at[0], w)), round(lerp(near_[1], at[1], w))
            if dip <= t < up + 1:                   # what is under the water is not seen
                d = {dip: 2, dip + 1: 5, dip + 2: 9, deep: 11, deep + 1: 8, deep + 2: 4, up: 1}.get(t, 0); at = at[0], at[1] + d; px = {q: v for q, v in px.items() if q[1] + at[1] <= wy + (1 if (q[0] + t) % 3 else 0)}
            if px: m.over.append((px, *at)); fist = ink({(hx + x, hy + y): 'o' if y < 1 else 'u' for x in (-1, 0) for y in (-1, 0, 1)}); m.over.append((fist, 0, 0))
            if t in (dip + 1, up - 1): c.burst('soul', m.x + wx + (0 if r else -5), m.y + wy, 1, 8 if t > deep and r else 6, 1.5, 0, 360, lift=2 if t > deep else 1.5, g=.24, streak=4, life=16)
            if up <= t < up + 5: c.bit(m.x + at[0] + random.uniform(-5, 5), m.y + 2, max(1, -at[1] - 4), 0, 0, 0, .2, 16, 'soul', 3)
        if t == on: m.hat = new; shed(c, m, new, (0, -20), 3, 1)
        yield
def hand_(m):
    p = m.p
    if m.view == 'right': return arm('right', LEVEL, p.near, 0, p)[2]
    a = p.arms[0]; return round(a[1] + p.x), round(a[2] + p.sink)
def film(way):
    c = Stage(W2, H2, seed=4); men = [Man(c, v) for v in ('right', 'down')]; still = 7
    def script(m):
        for i in range(5):
            m.p = REST[m.view]
            for j in range(still): m.i = 0; yield
            yield from way(c, m, ORDER[(i + 1) % 5])
        m.p = REST[m.view]
        for _ in range(12): yield
    n = dict(way_a=27, way_b=28, way_c=30)[way.__name__]; fr = c.film(*[script(m) for m in men], n=5 * (n + still) + 13); return fr[:-1]
WAYS = dict(a=way_a, b=way_b, c=way_c)
if __name__ == '__main__':
    for k in sys.argv[1:] or WAYS: fr = film(WAYS[k]); save(fr, f'swap_{k}'); print(k, len(fr))
