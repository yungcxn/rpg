# shovel.py: the grave digger's Shovel (the user 2026-12-25: "horror and dark and brutal and rotten"), new at three levels. 1 black handle, a leaf of rust eaten through, dirt and hair on it. 2 longer, beaten
# out to teeth, mended with rope and a bone, dried blood. 3 a scoop of riveted plates, a jaw of broken edge, the shaft a spine. The three sets: drag.py, digin.py, load.py. ang: where the blade points in
# the view (0 ahead, 90 down, 180 behind, -90 up); flat: how much of its face is seen; short: how much of its length, for swings that lie on the ground
from scene import *
from plough import earth, crescent, Foe_, Mob
from rot import fx
import show
LV = {1: dict(top=-15, blade=(9, 24), w=5.2, grip=(-4, -5)), 2: dict(top=-16, blade=(12, 34), w=6.6, grip=(-4, -5)), 3: dict(top=-15, blade=(13, 37), w=10.5, grip=(-3, -6))}
SMEAR = {1: 'suw', 2: 'orw', 3: 'son'}; DUST = {1: 'uuwn', 2: 'uwwn', 3: 'uwnn'}
def soil(x, y, seed): n = soft(x, y, seed) + (noise2(x, y, seed + 3) - .5) * .4; return 'k' if n < .3 else 'n' if n < .5 else 'w' if n < .86 else 'u'      # grave earth, black against the rust
def rust(u, v, seed, lit=0): n = soft(u, v, seed) * .75 + noise2(int(u), int(v), seed) * .25 + lit; return 'k' if n < .14 else 'w' if n < .42 else 'u' if n < .7 else 'o' if n < .9 else 's'
def shovel_px(L, ang, flat=1.0, t=0, heap=0, short=1.0, bones=True):
    q = LV[L]; b0, b1 = q['blade']; top = q['top']; W = q['w']; N = b1 - b0; out = {}; flat = max(.18, flat)
    def shaft(u, v):
        u /= short
        if L == 1:                                    # split wood, black where the hands were, a cross bar worn thin
            if top - 1 <= u < top + 1 and abs(v) <= 3: return 'u' if v < 0 else 'w'
            if top <= u < b0 + 4 and abs(v) <= 1.2: return 'k' if -8 < u < -3 or 1 < u < 5 and v > -.4 else 'w' if v > .3 or noise2(int(u / 2), 3) < .25 else 'u'
        if L == 2:                                    # broken once: a thigh bone laid along it, rope round both
            if -9 < u < 5 and -2.8 < v < -.6: return 'W' if v < -1.6 else 's'
            if (u < -6.6 and u > -10 or 2.6 < u < 6) and -3.6 < v < -.4: return 'W' if v < -2 else 's'
            if top <= u < b0 + 5 and abs(v) <= 1.5: return 'w' if v > .1 or noise2(int(u / 2), 5) < .35 else 'u'
            if top - 1 <= u < top + 1 and abs(v) <= 2.4: return 'w'
        if L == 3:                                    # a spine: a knuckle every 4 px, a rib stub out of each second one
            if top <= u < b0 + 6:
                m = (u - top) % 4; n = int((u - top) // 4); h = 2.5 if m < 2.2 else 1.3
                if abs(v) <= h: return 's' if v < -1.4 and m < 1.2 else 'u' if v < .6 else 'w'
                if n % 2 == 0 and 2.4 < abs(v) <= 4.4 and m < 1.3: return 'u' if v < 0 else 'w'
            if top - 4 <= u < top and abs(v) <= 2.6 - (top - u) * .4: return 'u' if v < 0 else 'w'
    if L == 2:
        inner = shaft
        def shaft(u, v):
            a = u / short
            for r0 in (-5.5, 0, 6.5):
                if r0 <= a < r0 + 2.6 and -3 < v < 1.9: return 's' if int(a + v * .7) % 2 else 'u'
            return inner(u, v)
    def blade(u, v):
        u /= short; v = v / flat; k = (u - b0) / N
        if not 0 <= k <= 1: return
        if L == 1:                                    # a leaf: two shoulders to tread on, a round nose, the rim eaten, two holes one sees through
            w = W * (1 if k < .52 else max(0, 1 - ((k - .52) / .5) ** 3.2)) - (.9 * noise2(int(u) // 2, 3) if v > 0 else 0) - (2.6 if v > 0 and .3 < k < .48 else 0)
            if abs(v) > w: return
            if math.hypot(u - b0 - 8.5, (v - 2.2) * 1.2) < 1.5 or math.hypot(u - b0 - 11, v + 1.8) < 1: return
            if abs(v) < 1 and k < .5: return 'u' if v < 0 else 'w'         # the socket runs on down the face
            if k < .1: return 's' if v < -1 else 'u'
            if k > .86 and v < 1: return 'o' if noise2(int(v), 1) > .35 else 'u'
            return rust(u * .8, v * .8 + 20, 4, -.06 if v > 0 else .1)
        if L == 2:                                    # beaten thin: saw teeth down both sides, one long broken point; blood dried on its half
            saw = ((u - b0) % 5) * .62; w = W * (1 if k < .5 else max(0, 1 - ((k - .5) / .52) ** 1.7)) - (saw if .12 < k < .8 else 0) + .8
            if abs(v) > w: return
            if math.hypot(u - b0 - 6, v - 3) < 1.3: return
            rim = w - abs(v)
            if rim < 1.1 and k > .12: return 's' if saw < .7 and v < 0 else 'o' if v < 0 or saw < .7 else 'w'
            if k < .1: return 'u' if v < 0 else 'w'
            if abs(v - .3) < .8 and k < .5: return 'w' if v > .3 else 'o'
            g_ = soft(u * .5 + 33, v * .8 + 30, 8) + k * .4
            if g_ > .74: return 'k' if g_ > .9 and v < 3 else 'w'
            return rust(u * .8, v * .8 + 40, 7, -.1 if v > 0 else .04)
        jag = (0, 3.6, 1.2, 4.6, .6, 3, 5.2, 1)[int((v + W) / 2.7) % 8]; w = W * (.7 + .3 * min(1, k * 3)) - .9 * noise2(int(u) // 2, 5 + (v > 0))
        if abs(v) > w or u > b1 - jag - 1.2 * abs(((v + W) % 2.7) - 1.35): return
        if u > b1 - jag - 3.4 and k > .6: return 's' if noise2(int(v), 3) > .6 else 'o' if v < 3 else 'w'           # the broken edge
        a, b = (0 if v < -3.4 else 1 if v < 4.2 else 2), (0 if k < .34 + .06 * (v > 0) else 1); s1 = min(abs(v + 3.4), abs(v - 4.2)); s2 = abs(k - .34 - .06 * (v > 0)) * N
        if s1 < .55 or s2 < .5: return 'k'
        if s1 < 1.9 and int(u) % 5 == 1 and s1 > .9 or s2 < 1.7 and int(v + 20) % 5 == 2: return 's' if v < 0 else 'o'      # rivets
        if a == 2 and b == 1 and int(u + v) % 7 == 0: return 'k'
        return rust(u * .7, v * .7 + 60, 11 + a * 3 + b, (.16, .02, -.14)[a] - .06 * b)
    for fn, box in ((shaft, (max(-top + 6, b0 + 8), 7)), (blade, (b1 + 2, W + 2))): px = shape(fn, ang, box); out.update(ink(px)); out.update(px)
    return laden(out, L, ang, flat, heap, short, bones)
def laden(out, L, ang, flat=1.0, heap=0, short=1.0, bones=True):      # what lies on the blade, laid onto its px; onto none: the heap alone
    q = LV[L]; b0, b1 = q['blade']
    n = min(3, math.ceil(heap)); lies = abs(math.sin(math.radians(ang))) < .7
    def load(u, v):                                   # what lies on it, blade upright: earth, held by nothing but its own weight
        u /= short; v = v / flat; r = (0, 3.4, 4.8, 6.2)[n] * (.8 + .16 * L); m = math.hypot((u - (b0 + b1) / 2 - 1) * .8, v) + 1.3 * noise2(int(u), int(v), 9)
        return soil(int(u), int(v), 5) if m < r else None
    if heap > 0 and not lies: px = shape(load, ang, (b1, 9)); out.update({q: 'k' for q in ink(px) if q not in out}); out.update(px)
    high = (0, 3.5, 6, 8.5)[n] * (.8 + .16 * L)
    if heap > 0 and lies:                             # blade level: a heap that stands up off it, the grass still on its top
        c, s_ = math.cos(math.radians(ang)), math.sin(math.radians(ang)); q = ((b0 + b1) / 2 + 1) * short; mx, my = c * q, s_ * q; w = (0, 4.5, 6.5, 8.5)[n] * (.8 + .16 * L); H = {}
        for a in range(-math.ceil(w), math.ceil(w) + 1):
            t = high * max(0, 1 - (a / w) ** 2) ** .6 * (.75 + .5 * soft(a * 1.3 + 9, n * 7, 4)); y = my + a * s_ / c
            if t >= 1:
                for j in range(-1, round(t) + 1): H[round(mx) + a, round(y) - j] = 'g' if j > t - 1.6 and soft(a * 1.5, 3, 6) > .3 else soil(a, j, 5)
        out.update(ink(H))
    if heap > 1.2 and bones:
        c, s_ = math.cos(math.radians(ang)), math.sin(math.radians(ang)); mx, my = c * ((b0 + b1) / 2 + 1) * short, s_ * ((b0 + b1) / 2 + 1) * short; lift = round(high) - 1 if lies else (3, 4, 5)[L - 1]
        bone = {(-4, 0): 'W', (-4, 1): 'e', (-3, 0): 'e', (-2, 0): 'W', (-1, -1): 'W', (0, -1): 'e', (1, -2): 'W', (2, -2): 'W', (2, -3): 'e', (3, -2): 'e'}; out.update({(round(mx) + x, round(my) - lift + 2 + y): v for (x, y), v in ink(bone).items()})
        if heap > 2.2: sk = {(x, y): v for y, r in enumerate(('.WWe.', 'WWWWe', 'WkWke', '.WeW.', '.e.e.')) for x, v in enumerate(r) if v != '.'}; out.update({(round(mx) + x - 2, round(my) - lift - 4 + y): v for (x, y), v in ink(sk).items()})
    return out
class Shovel:
    """in his hands: ang, flat, at (px along the shaft where he holds it), heap 0..3 on the blade, short; hang: hair and dirt off its rim"""
    def __init__(s, me): s.me, s.c, s.L = me, me.c, me.level; s.ang = REST[s.L]; s.flat, s.at, s.heap, s.short, s.back, s.shows, s.cut, s.off = FLAT[s.L], AT[s.L], 0, 1, True, True, None, (0, 0); s.bones = True; s.far = 0; s.on = s.more = None; s.deep = 0; me.sh = s; me.c.each.append(s.draw); s.old = []
    def at_(s, u, v=0): h = s.me.hand(0); a = math.radians(s.ang); d = (u - s.at) * s.short; return s.me.x + (h[0] + math.cos(a) * d - math.sin(a) * v) * s.me.f, h[1] + math.sin(a) * d + math.cos(a) * v
    def tip(s, k=1.0): b = LV[s.L]['blade']; return s.at_(lerp(*b, k))
    def draw(s, sc, t):
        if not s.shows or s.me.hidden: return
        m, L, c = s.me, s.L, s.c; b0, b1 = LV[L]['blade']; h = m.hand(0); a = math.radians(s.ang); g = shovel_px(L, s.ang, s.flat, t, s.heap, s.short, s.bones); ox, oy = h[0] - math.cos(a) * s.at * s.short + s.off[0], h[1] - math.sin(a) * s.at * s.short + s.off[1]; g = {(math.floor(x + ox + .5), math.floor(y + oy + .5)): v for (x, y), v in g.items()}
        if L == 1:                                    # hair caught in the rust: it hangs, whatever the blade does
            for i in range(4):
                x, y = s.at_(b0 + 5 + i * 1.6, LV[1]['w'] * s.flat * (.8 - .2 * i)); x = (x - m.x) * m.f
                for j in range(5 + i % 2 * 2): q = (round(x + math.sin(t * .11 + i + j * .4) * j * .2), round(y + j)); (q in g and g[q] != 'k') or g.__setitem__(q, 'n' if j % 3 else 'k')
        if s.cut is not None: g = {q: v for q, v in g.items() if q[1] <= s.cut}
        for f in (getattr(s, 'on', None), getattr(s, 'more', None)):       # what is in a foe is not seen; what comes out behind it is
            if not f or f.hidden: continue
            B = f.cell().px; ca, sa = math.cos(a), math.sin(a); g = {(x, y): v for (x, y), v in g.items() if (x - ox) * ca + (y - oy) * sa < b1 - s.deep or (round(m.x + x * m.f - f.x), round(m.y - m.lift + y - f.y + f.lift)) not in B}
        low = [x for (x, y) in g if y > -9]
        if low and s.short > .95: sc.flat(Cell({(x * m.f, y): 'g' for x in range(min(low), max(low) + 1) for y in (0, 1, 2) if noise2(x, y, 3) > .12 * y}), m.x, m.y)
        if m.f < 0: g = {(-x, y): v for (x, y), v in g.items()}
        sc.put(Cell(g, True), m.x, m.y, lift=m.lift, shadow=False, z=-1 if s.back and m.side_ != 'up' else 1.4)
        if not s.back or m.side_ == 'right': sc.put(Cell(ink({(h[0] * m.f, h[1]): 'e', ((h[0] + 1) * m.f, h[1]): 'p', (h[0] * m.f, h[1] + 1): 'p', ((h[0] + 1) * m.f, h[1] + 1): 'p'}), True), m.x, m.y, lift=m.lift, shadow=False, z=1.6)
        every = (23, 15, 6)[L - 1]
        if t % every == 3: x, y = s.at_(b0 + 4 + t * 5 % (b1 - b0 - 6), LV[L]['w'] * s.flat * .7 * (1 if t % 2 else -1)); c.bit(x, m.y + 1, max(0, -y), 0, 0, 0, .2, 22, 'uwk' if L != 2 or t % 4 else 'rww', shape='chip' if L == 3 and t % 4 == 0 else 'dot', rest=26, glow=False)
FLAT = {1: .6, 2: .6, 3: .75}; REST = {1: 158, 2: 163, 3: 166}; AT = {1: -6, 2: -5, 3: -4}
def to(me, pose, n, ang=None, how='out', go=0, flat=None, at=None, side=0, short=None, low=False):      # him and the shovel together, one key. low: it swings past below him, so it lies on the ground, seen shorter
    sh = me.sh; a0, f0, t0, s0 = sh.ang, sh.flat, sh.at, sh.short; g = me.play(Key(pose, n, go, how, side=side))
    for i in range(n):
        next(g, None); k = EASE[how]((i + 1) / n); sh.ang = lerp(a0, ang, k) if ang is not None else a0; sh.flat = lerp(f0, flat, k) if flat is not None else f0; sh.at = lerp(t0, at, k) if at is not None else t0; sh.short = (lerp(s0, short, k) if short is not None else s0) * (1 - .42 * low * math.sin(math.pi * k) * max(0, math.sin(math.radians(sh.ang)))); yield
    next(g, None)
def hang(L): return P(near=LV[L]['grip'], sink=.8, lean=.2 if L < 3 else .3, head=(1, 0))
def rest(me, n=9): a = REST[me.level]; a += 360 * round((me.sh.ang - a) / 360); yield from to(me, me.rest, n, a, 'both', flat=FLAT[me.level], at=AT[me.level], short=1, low=True); me.sh.ang = REST[me.level]; me.sh.back = True; me.p = me.rest; me.calm = True
def begin(L, x=60, y=60, dir='right'): c = Stage(); c.rows = []; me = Zombie(c, x, y, L, dir, rest=hang(L)); Shovel(me); me.ruts = []; return c, me, me.sh
class Rut:
    """what the blade cut on its way: a torn line in the ground that fades by itself; own: frames a place of it stays"""
    def __init__(s, me, stay=100, w=1.6): s.me, s.c, s.stay, s.w = me, me.c, stay, w; s.P = []; s.seed = random.randrange(50); s.on = True; s.tripped = []; me.ruts.append(s); s.c.each.insert(0, s.draw)
    def add(s, x, y):
        if not s.P or math.dist(s.P[-1][:2], (x, y)) > .8:
            if s.P and math.dist(s.P[-1][:2], (x, y)) < 26:
                a = s.P[-1]; n = math.ceil(1.5 * math.dist(a[:2], (x, y))); [s.P.append((lerp(a[0], x, i / n), lerp(a[1], y, i / n), s.c.t)) for i in range(1, n)] if n > 1 else None
            s.P.append((x, y, s.c.t)); s.c.until = max(getattr(s.c, 'until', 0), s.c.t + s.stay)
    def draw(s, sc, t):
        px = {}
        for x, y, b in s.P:
            k = (t - b) / s.stay
            if k >= 1: continue
            X = round(x); w = s.w * (1 - .7 * max(0, k - .6) / .4) * (.25 + 1.15 * soft(X * .9, y * .7, s.seed + 1)); y += 2.6 * (soft(X * .8, y * .8, s.seed + 2) - .5)      # torn, never drawn: as wide as the ground let go, a clod left standing here and there
            if soft(X * 1.4, y * 1.4, s.seed + 3) > .74: continue
            for q in range(-math.ceil(w) - 1, math.ceil(w) + 2):
                Y = round(y) + q; n = noise2(X, Y, s.seed)
                if soft(X, Y, s.seed) < (k - .62) * 2.6: continue
                if abs(q) <= w: px[X, Y] = 'k' if q <= -w + 1 else 'w' if n > .3 else 'u'
                elif n > .42 and (X, Y) not in px: px[X, Y] = 'u' if q > 0 and n > .6 else 'g'
        px and sc.flat(Cell(px), 0, 0); s.P = [p for p in s.P if t - p[2] < s.stay]
    def near(s, x, y, r=4): return any(abs(p[0] - x) < r and abs(p[1] - y) < r for p in s.P)
def walk(me, dx, dy=0, speed=1.1, rut=None, heap=True, turn=True):         # his limp with the blade scraping after him
    c, sh, L = me.c, me.sh, me.level; far = getattr(sh, 'far', 0)
    for _ in me.go(dx, dy, speed=speed, turn=turn, hold=dict(near=LV[L]['grip'], lean=.3)):
        x, _y = sh.tip(.96); far += speed; sh.far = far
        if rut: rut.add(x, me.y + 1)
        if c.t % 4 == 0: c.burst('uwk', x, me.y + 1, 1, 1 + (L > 1), .8, 180 if me.f > 0 else 0, 70, lift=.9, shape='chip', rest=20, glow=False)
        if c.t % 7 == 0 and far > 26: c.burst('spark', x, me.y + 1, 1, 2 + L, 1.4, 180 if me.f > 0 else 0, 60, lift=.9, life=10)
        yield
    me.p = me.rest; me.calm = True
def arms(L):
    c, me, sh = begin(L, 74, 62); r = Rut(me, 80)
    def go():
        yield from me.stand(6); yield from walk(me, 40, speed=1.7, rut=r); yield from me.stand(3); r2 = Rut(me, 40); me.dir = 'left'; yield from me.stand(4); yield from walk(me, -40, speed=2, rut=r2); yield from me.stand(3); me.dir = 'right'
        sh.back = False; yield from to(me, P(near=(5, -9), sink=.4, lean=.02), 10, -58, 'both', flat=1); 
        for _ in range(16): yield
        yield from rest(me, 9); yield from me.stand(4)
    return c.film(go(), n=128)
SCENES = dict(arms=arms); LEVELS = {}
if __name__ == '__main__':                          # the three side by side, face on, at rest and as black shapes
    from PIL import Image; o = Image.new('RGB', (190, 150), (138, 197, 75))
    for L in (1, 2, 3):
        for j, (a, f, h) in enumerate(((-90, 1, 0), (-60, .5, 0), (0, 1, 0), (0, 1, 3))):
            X = (14, 40, 78, 140)[j]; Y = L * 48 - 6 if j < 2 else L * 48 - 22
            for (x, y), v in shovel_px(L, a, f, 0, h).items():
                if 0 <= X + x < 190 and 0 <= Y + y - (14 if j < 2 else 0) < 150: o.putpixel((X + x, Y + y - (14 if j < 2 else 0)), show.RGB[v])
    o.resize((190 * 6, 150 * 6), 0).save(os.path.join(ROOT, 'agent/scratch/zombie/z2.png'))
