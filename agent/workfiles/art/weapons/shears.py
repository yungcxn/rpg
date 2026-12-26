# shears.py: a sheep shear split in two, a half in each hand: 1 smith's iron, 2 a tailor's long pair on a gold thread, 3 the great wool shear with its ram's horns
# and the three sets on one and the same loved chain (three snip pairs, the snap): a One Fleece, b Open Shut, c The Long Cut
# picture frame of a blow: u ahead of him, v across (the way the blades open); scr() lays it on the screen for every facing
from arms import *
import keys
R = random.Random(7)
def Mob(c, x, y, kind, dir='left', hp=9):                # the kit's mob; at level 3 it is dark with a lit edge on the hit frames (white foe, white wool, white cut: nobody found it)
    import arms; m = arms.Mob(c, x, y, kind, dir, hp); m.dark = -9; m.lit = -1; cell, hit = m.cell, m.hit
    def cell_():
        q = m.shown() if hasattr(m, 'shown') else cell()
        if c.t - m.dark > 2: return q
        return Cell({p: 'k' if v == 'k' else 'W' if q.px.get((p[0] + m.lit, p[1]), 'k') == 'k' or (p[0] + m.lit, p[1]) not in q.px else 'w' if v in 'orusei' else 'n' for p, v in q.px.items()}, q.glow)
    def hit_(vx=1.5, *a, **k): hit(vx, *a, **k); c.me and getattr(c.me, 'l', 1) == 3 and m.__dict__.update(flash=0, dark=c.t, lit=-1 if vx >= 0 else 1)
    m.cell, m.hit = cell_, hit_; return m
def fx(c, n, fn): t0 = c.t; c.busy = max(c.busy, len(c.sc.frames) + n) if n < 200 else c.busy; c.each.append(lambda sc, t: fn(sc, t - t0) if 0 <= t - t0 < n else None)
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.go(g())
def lay(sc, px, y, z=0, glow=False): px and sc.put(Cell({(x, b - round(y)): v for (x, b), v in px.items()}, glow), 0, y, shadow=False, z=z)
def inside(P, x, y):
    r = False; j = P[-1]
    for i in P:
        if (i[1] > y) != (j[1] > y) and x < (j[0] - i[0]) * (y - i[1]) / (j[1] - i[1]) + i[0]: r = not r
        j = i
    return r
# ---- the half shear: u hand to tip, v across, plus the cutting side
REACH = (19, 27, 30)
OUT = {1: [(5, -2.4), (8, -4.2), (13, -3.2), (19, .8), (18, 1.9), (6, 2)],
    2: [(5, -1.4), (9, -2.6), (15, -2.2), (27, .4), (27, 1.2), (6, 1.5)],
    3: [(5, -2.4), (7, -6.4), (13, -6.6), (24, -3), (30, 1.4), (29, 2.8), (6, 2.6)]}
@functools.lru_cache(maxsize=9000)
def half(level, ang, tall, way, bare=False):                        # ang whole degrees, tall in tenths: how much of its length the camera sees, way the side its edge looks to
    P = OUT[level]; k = tall / 10
    def f(u, v):
        u /= k; v *= way
        if inside(P, u, v):
            if level == 1: return 'W' if v > .5 else 'y' if v > -1.4 or u > 13 else 'b' if v > -2.8 else 'n'
            if level == 2: return 'W' if v > .2 else 'b' if v > -1.4 else 'n'
            return 'W' if v > .9 else 'y' if v > -.3 else 'b' if v > -1.4 and 9 < u < 22 else 'W' if v < -4.6 + max(0, u - 13) * .3 else 'y'
        if bare and u < -.6: return ('u', 'y', 'w')[level - 1] if u > -4.5 and abs(v) < 1.2 else None     # he looks at us: the ring is seen edge on, it is no eye
        if level == 1:                                  # leather on the shank, the iron bow curls back over the fist
            if 0 <= u <= 5.4 and abs(v) < 1.3: return 'u' if int(u) % 3 else 'w'
            q = math.hypot(u + 3, v - 2.2); return ('y' if u < -4 or v < 1 else 'b') if 2.2 < q < 4 and (u < -1.5 or v < 1) else None
        if level == 2:                                  # a tailor's ring, its shank thin
            if 0 <= u <= 5.4 and abs(v) < 1.1: return 'y' if v < 0 else 'n'
            q = math.hypot(u + 3.4, (v - .6) * 1.05); return ('W' if v < -.8 and u < -3 else 'y' if v < 2 else 'b') if 2.4 < q < 4.4 else None
        if -.5 <= u <= 5.4 and abs(v) < 1.5: return 'u' if v < 0 else 'w'
        for j in range(34):                             # a ram's horn: thick at the shank, it winds in on itself, ringed, its thin end free
            t = j / 33; a = -1.9 - t * 7.6; q = 4.6 - 3.3 * t; w = 1.7 - 1.2 * t
            if math.hypot(u + 3.4 - math.cos(a) * q, v + 2.4 - math.sin(a) * q * .95) < w: return 'w' if j % 5 == 0 else 'e' if math.hypot(u + 3.4, v + 2.4) > q else 'u'
    return ink(shape(f, ang, (32, 12)))
def lock(r, seed, tone=('W', 'y', 'b')):                # one lock of wool: a lump of scallops with a curl in it
    if r < 2.2: return [{(0, 0): 'W', (1, 0): 'W', (2, 1): 'W', (1, 2): 'y', (0, 2): 'y'}, {(0, 0): 'W', (1, -1): 'W', (2, -1): 'W', (3, 0): 'y', (2, 1): 'y'}, {(0, 0): 'W', (0, 1): 'W', (1, 2): 'y', (2, 1): 'W'}][int(seed) % 3]
    q = random.Random(seed); C = [(math.cos(i * 1.6 + seed) * r * .7, math.sin(i * 1.6 + seed) * r * .3, r * q.uniform(.38, .55)) for i in range(4)] + [(-r * .7, r * .2, r * .42), (r * .8, -r * .15, r * .38)]; px = {}; m = math.ceil(r) + 2
    for x in range(-m, m + 1):
        for y in range(-m, m + 1):
            if any(math.hypot(x - a, y - b) <= c for a, b, c in C): px[x, y] = tone[0] if x * .5 + y < r * .25 else tone[1]
    for i in range(round(r * 2.4)): a = i / (r * 2.4) * 5; g = r * .5 * (1 - a / 6); p = (round(math.cos(a) * g), round(math.sin(a) * g * .8)); px[p] = tone[2] if p in px and r > 2.4 else px.get(p, tone[1])
    return ink(px)
def wool(c, x, y, up, n, r=2.4, way=0, wide=120, power=1.6, lift=1.8, rest=26, tone=('W', 'y', 'b'), g=.13):
    for i in range(n): a = math.radians(way + (i / max(1, n - 1) - .5) * wide + R.uniform(-9, 9)); p = power * R.uniform(.5, 1.15); c.pieces.append(Piece(lock(r * R.uniform(.7, 1.25), R.randrange(99), tone), x, y + R.uniform(-1, 2), max(1, up), math.cos(a) * p, math.sin(a) * p * .5, lift * R.uniform(.6, 1.2), g, R.choice((-.08, .08, .1)), rest=rest, bounce=0))
def snippets(c, x, y, up, n, way=0, power=1.7, rest=24, tone='s'):   # short ends of thread, each its own little hook
    for i in range(n): a = way + R.uniform(-60, 60); p = power * R.uniform(.5, 1.2); s = R.choice((1, -1)); l = R.randrange(3, 6); px = {(j, round(s * (j / l) ** 2 * 3)): tone for j in range(l)}; px[l - 1, round(s * 3) - s] = 'o'; c.pieces.append(Piece(px, x, y + R.uniform(-1, 1), max(1, up), math.cos(math.radians(a)) * p, math.sin(math.radians(a)) * p * .5, R.uniform(1, 2.2), .15, R.choice((-.2, .15, .2)), rest=rest, bounce=0))
EARTH = dict(sand='o', beach='i', heath='n', wheat='u')   # what the kit's green shadow and the turf's rim are on a ground that is not grass
class Land(Field2):
    def __init__(s, ground='grass', **k):
        super().__init__(ground, **k); s.busy, s.dead = 0, []; s.each.append(s.watch); e = s.rim = EARTH.get(ground, 'g'); flat = s.sc.flat
        put = s.sc.put
        def lifted(cell, x, y, lift=0, flip=False, shadow=True, z=0):       # the kit's flying shadow is green everywhere: here it is the ground's own
            if shadow and cell.px: w = min(14, (max(a for a, _ in cell.px) - min(a for a, _ in cell.px)) * .4 + 1); flat(Cell({(a, b): e for a in range(-round(w), round(w) + 1) for b in (0, 1) if abs(a) <= w - b}), x, y)
            put(cell, x, y, lift, flip, False, z)
        if e != 'g': s.sc.put = lifted
        if e != 'g': s.sc.flat = lambda cell, x, y, *a, **q: flat(Cell({p: e if v == 'g' else v for p, v in cell.px.items()}, cell.glow), x, y, *a, **q)
    def watch(s, sc, t):
        if any(p.lie <= p.rest for p in s.dead): s.busy = max(s.busy, len(sc.frames))
    def film(s, *g, n=170):                             # the clip ends 15 calm frames after the last thing has gone
        fr = super().film(*g, n=n + 60 * (n > 90))
        if n > 90: fr = fr[:min(n, s.busy + 16)]; s.busy + 16 > n and print(f'over by {s.busy + 16 - n}')
        return fr
class Half:
    """one half: draw() for the hand it is in; off: the second hand's, its edge looks the other way"""
    def __init__(s, l, off=False): s.l, s.reach, s.off, s.t, s.thread, s.puff = l, REACH[l - 1], off, 0, None, 0
    def live(s, h):
        s.t += 1; c = h.c
        if not h.held: return
        x, y, up = h.tip(3)
        if s.l == 1 and s.t % 23 == 11 * s.off: x, y, up = h.tip(s.reach * .7); c.pieces.append(Piece(lock(1.5, s.t), x, y + 1, max(2, up), R.uniform(-.3, .1), 0, .5, .035, .06, rest=14, bounce=0))
        if s.l == 2 and s.t % 15 == 0: snippets(c, x - 3 * h.f, y + 1, max(3, up), 1, 180 if h.f > 0 else 0, .7, 16)
        if s.l == 3 and s.t % 19 == 9 * s.off: c.pieces.append(Piece(lock(R.uniform(1.4, 2.9), s.t), x - 4 * h.f, y + 1, max(3, up), -.4 * h.f + R.uniform(-.3, .3), 0, R.uniform(.5, 1), .03, .07, rest=18, bounce=0))
    def draw(s, h, at, ang):
        k = 1 if h.dir in ('left', 'right') else lerp(1, .74, abs(math.sin(math.radians(ang)))); w = (1 if not s.off else -1) * (h.f if h.dir != 'down' else 1); q = {(x + at[0], y + at[1]): v for (x, y), v in half(s.l, round(ang) % 360, round(k * 10), w, h.dir == 'down').items()}
        if s.l == 3:                                    # the fleece round his fist, it trails after him
            for i in range(3): b = lock((3.4, 2.8, 2)[i], i + 3 * s.off + 1); dx, dy = -h.f * (1 + i * 2.6) - max(-3, min(3, h.vx)) * i * .6, 1 + i * .6 + math.sin(s.t * .22 + i) * (.4 + i * .5) - (i * 1.2 if abs(h.vx) > 1 else -i); q.update({(x + round(at[0] + dx), y + round(at[1] + dy)): v for (x, y), v in b.items()})
        q.update({(round(at[0]) + i, round(at[1]) + j): 'e' if i + j < 1 else 'o' for i in (0, 1) for j in (0, 1)})
        return {p: v for p, v in q.items() if h.dir == 'up' or not (-7 < p[0] < 6 and -23 < p[1] < -12)}
    def under(s, h, at, ang):                           # level 2: the gold thread that ties ring to ring, and its loose end
        if s.l != 2 or s.off or not h.held or h.weapon.thread == 'cut': return {}
        a, b = h.butt(), h.butt(True); out = {}; d = math.hypot(b[0] - a[0], b[1] - a[1]); sag = max(2, 12 - d * .5)
        for i in range(25): k = i / 24; out[round(lerp(a[0], b[0], k)), round(lerp(a[1], b[1], k) + sag * 4 * k * (1 - k))] = 's' if i % 5 else 'o'
        for i in range(14): k = i / 13; out[round(a[0] - h.f * (i * .9 + max(0, h.vx * h.f) * i * .12)), round(a[1] + 1 + k * k * 7 - abs(h.vx) * k * 2 + math.sin(s.t * .3 - i * .55) * k * 2.4)] = 's'
        return out
def B(*a, h2=None, back=None, **k): b = Beat(*a, **k); b.h2, b.back = h2, back; return b
class Shearer(Hero):
    """him; ang, ang2 the two halves, 0 straight ahead, minus up (looking up or down: to his left). own2: a place for the second hand; carried always"""
    CARRY = dict(idle=((7, -7), (3, -6), 28, 58), move=((7, -7), (2, -6), 24, 60), run=((3, -5), (-2, -4), 170, 190))
    def __init__(s, c, x, y, level, dir='right'): super().__init__(c, x, y, level, dir); s.l = level; s.weapon, s.off = Half(level), Half(level, True); s.own2 = None; s.held = True; s.calm = True; s.ang, s.ang2 = 28, 58; s.snip_ = -99; s.between = False
    def turned(s, ang):
        if s.dir in ('left', 'right'): return super().turned(ang)
        a = math.radians(ang); return math.degrees(math.atan2(-math.cos(a) * .74, math.sin(a)) if s.dir == 'up' else math.atan2(math.cos(a) * .74, -math.sin(a)))
    def hand(s, off=False):
        if off and s.own2: return (s.own2[0] * s.f, s.own2[1])
        if s.calm and s.dir in ('up', 'down'): return (10 * (-1 if off else 1) * (-1 if s.dir == 'down' else 1), -7)
        return super().hand(off)
    def scr(s, u, v): return (s.f * u, v) if s.dir in ('left', 'right') else (v, -u * .74) if s.dir == 'up' else (-v, u * .74)
    def pt(s, u, v, up=8): x, y = s.scr(u, v); return s.x + x, s.y - up + y - s.lift        # the picture frame of a blow on the screen, up: how high its middle lies
    def butt(s, off=False): h = s.hand(off); a = math.radians(s.turned(s.ang2 if off else s.ang)); return h[0] - math.cos(a) * 5, h[1] - math.sin(a) * 5
    def ground(s, u, v=0): return (s.x + s.f * u, s.y + v) if s.dir in ('left', 'right') else (s.x + v, s.y + (-.74 if s.dir == 'up' else .74) * u)
    def carry(s, act):
        a, b, p, q = s.CARRY['move' if act == 'walk' else act]; s.calm = True; s.held = True; bob = math.sin(s.t * (.9 if act == 'run' else .5)) * (0 if act == 'idle' else 1); s.own, s.own2 = ((a[0], a[1] + round(bob)), (b[0], b[1] - round(bob))) if s.dir in ('left', 'right') else (None, None); s.reel = None if act != 'run' else True
        k = s.c.t - s.snip_; o = (8, 20, 34, 46, 52, 54, 54, 14, -8, -8, 0)[k] if act == 'idle' and 0 <= k < 11 else 0       # at rest: open, wait, snip
        if k == 8 and act == 'idle': x, y, up = s.tip(s.weapon.reach * .6); s.c.burst('W' + 'ys'[s.l == 2], x, y + 1, max(2, up), 3, 1, 0, 100, g=.12, life=7, streak=2)
        if act == 'run' and s.dir in ('up', 'down'): p, q = -20, 20
        elif s.dir in ('up', 'down'): p, q = -14 + o, 14 - o; o = 0
        s.ang = lerp(s.ang, p - o * .7 + bob * 3, .34 if not o else 1); s.ang2 = lerp(s.ang2, q + o * .3 + bob * 3, .34 if not o else 1)
    def draw(s, sc):                                    # between: the far half stands behind the foe, the near one before it
        if s.between:
            class Deep:
                flat = staticmethod(sc.flat)
                def put(_, cell, x, y, lift=0, flip=False, shadow=True, z=0): sc.put(cell, x, y, lift=lift, flip=flip, shadow=shadow, z=-.4 if abs(z - s.z - .59) < .004 else z)
            return super().draw(Deep())
        super().draw(sc)
    def tick(s):
        super().tick()
        if s.calm and s.act in ('idle', 'walk', 'run', 'move'): s.carry(s.act)
        elif s.act == 'roll': s.held = False
    def stand(s, n, dir=None):
        s.dir = dir or s.dir; s.act, s.calm, s.shift, s.lift, s.tremble = 'idle', True, (0, 0), 0, 0
        for _ in range(n): yield
    def go(s, dx=0, dy=0, run=False): s.calm = True; s.shift = (0, 0); yield from Man.go(s, dx, dy, run)
    def roll(s, dx=44, n=12): s.calm = False; yield from super().roll(dx, n); s.calm = True
    def play(s, *beats):
        s.calm = False
        for b in beats:
            s.own2 = getattr(b, 'h2', None); s.reel = getattr(b, 'back', None)
            if s.dir in ('up', 'down') and b.at: g = -1 if s.dir == 'up' else 1; b.at, s.own2 = ((6 if s.dir == 'up' else 10) * g * s.f, -10 if s.dir == 'up' else -5), ((-6 if s.dir == 'up' else -10) * g * s.f, -10 if s.dir == 'up' else -5)
            if s.dir in ('up', 'down') and b.go: b.go, b.side = 0, b.go * (-.74 if s.dir == 'up' else .74)
            yield from super().play(b)
    def hurt(s, dx=-9):
        s.flash = 2; s.calm = False; s.act, s.i = 'hurt', 0; s.own, s.own2 = (6, -4), (-5, -5); s.ang, s.ang2 = 55, 130; s.c.stop = 2; s.c.jolt = 3
        for k in range(8): s.x += dx * (.3, .22, .16, .12, .08, .06, .04, .02)[k] * s.f; yield
        s.calm = True
# ---- what a blow draws
TIP = (1.1, 1.2, 1.32)                                  # the smear's reach over the blade's own
def arc(h, a0, a1, step=0, big=1.0, up=None, m=22):      # the way of a tip: from where it stood open to where the edges meet, hardly bent: two of them make a > that points at the foe, never a moon
    hx, hy = h.hand(); r = h.weapon.reach * TIP[h.l - 1]; o = []; a = math.radians(a0); mid = (a0 + a1) / 2; s = 1 if a1 > a0 else -1; p = math.cos(a) * r * big - step * .6, math.sin(a) * r * big; e = math.radians(a1 - s * 10); q = math.cos(e) * r + 2, math.sin(e) * r; c = lerp(p[0], q[0], .62), lerp(p[1], q[1], .34)
    for i in range(m + 1): t = i / m; x, y = h.scr(*[(1 - t) ** 2 * p[n] + 2 * t * (1 - t) * c[n] + t * t * q[n] for n in (0, 1)]); o.append((h.x + hx + x, h.y + hy + y - h.lift))
    return o
def sliver(P, wide, tone, k0=0., k1=1., side=0):                # a cut of light along P: thin where it began, broad past the middle, a point where the blades meet. tone(across -1..1, along, x, y)
    out = {}; n = len(P) - 1; way = 1
    for i in range(n):
        (x0, y0), (x1, y1) = P[i], P[i + 1]; l = math.hypot(x1 - x0, y1 - y0) or 1e-6; nx, ny = -(y1 - y0) / l, (x1 - x0) / l; m = max(1, math.ceil(l * 1.6))
        for q in range(m):
            t = (i + q / m) / n
            if not k0 <= t <= k1: continue
            u = (t - k0) / max(.01, k1 - k0); w = wide * (min(1, u / .62) ** 1.2 if u < .62 else max(0, (1 - u) / .38) ** .7); x, y = lerp(x0, x1, q / m), lerp(y0, y1, q / m)
            for j in range(-round(w * 2), round(w * 2) + 1):
                if side and j * side < 0 and abs(j) > w * 1.1 * (.4 + abs(math.sin(t * 15))): continue
                v = j / 2; c = tone(v / max(.5, w), t, round(x), round(y)); p = round(x + nx * v), round(y + ny * v)
                if c and (p not in out or c == 'W'): out[p] = c
    return out
def smear(h, off, a0, a1, step=0, big=1.0, n=5, up=None):    # the way of one half shear. 1 a plain bright sliver. 2 a hairline, its gold thread dragged after it. 3 a broad band, wool torn along its outer side
    l = h.l; P = arc(h, a0, a1, step, big, up); f = (1 if not off else -1) * (h.f if h.dir != 'down' else 1); y0 = h.y; seed = R.randrange(99); W = (2.3, 1.7, 4.4)[l - 1] * big ** .5; o = []
    if l == 3: o = [(*P[i], lock(R.uniform(2.6, 4.2) * big ** .4, seed + i), 0, i / 22) for i in ((4,) if big < 1.2 else (2, 6))]
    def d(sc, k):
        k0 = (0, 0, .3, .55, .74, .86, .93)[min(6, k)]; S = {}
        if l == 2:                                      # the thread: three loops of it hang from the way the tip took and draw after it
            for z in range(3):
                a, b = P[round(22 * (.12 + .26 * z))], P[min(22, round(22 * (.40 + .26 * z)))]
                if k > 2 + z: continue
                for i in range(19): t = i / 18; g = (5 + 3 * k) * 4 * t * (1 - t); S[round(lerp(a[0], b[0], t) - h_f * g * .8), round(lerp(a[1], b[1], t) + (g * .35 if not off else g * .2) + k)] = 's' if k < 3 or i % 3 else 'o'
        tone = (lambda a, t, x, y: 'W' if a * f > -.35 and k < 4 else 'y') if l == 1 else (lambda a, t, x, y: 'W' if k < 4 else 'y') if l == 2 else (lambda a, t, x, y: None if k > 1 and soft(x, y, seed) < (k - 1) * .13 else 'W' if a * f > -.5 else 'y' if a * f > -.8 or k > 3 else 'b')
        px = sliver(P, W * (1, 1, .85, .65, .5, .35, .3)[min(6, k)], tone, k0, 1., (f if l == 3 else 0)); lay(sc, S, y0, 1.1, True); lay(sc, ink(px) if k < 4 else px, y0, 1.2 if h.dir != 'up' and l < 3 else -.2, True)
        for x, y, q, g, t in o:                         # wool stands off the band's outer side
            if t >= k0 - .2 and k < 5: e = k * .8; cx, cy = P[11]; vx, vy = x - h_x, y - h_y; r = math.hypot(vx, vy) or 1; sc.put(Cell(q), x + vx / r * (4 + e), y0, lift=y0 - y - vy / r * (4 + e) + k * .4, shadow=False, z=1.1)
    h_f, h_x, h_y = h.f, h.x, h.y - 8; fx(h.c, n + (l == 3) + (big > 1.2), d)
    if l == 3: later(h.c, 4, lambda: [c_piece(h.c, x, y, y0, q) for x, y, q, g, t in o[:2]])
def c_piece(c, x, y, y0, q): c.pieces.append(Piece(q, x, y0 + R.uniform(-2, 4), max(2, y0 - y), R.uniform(-.4, .4), 0, R.uniform(.2, .8), .07, R.choice((-.05, .05)), rest=16, bounce=0))
def meet(h, x, y, up, size=1.0):                        # where the two edges pass each other: a slanted cross of light, torn, two frames, then the steel's own chips
    l = h.l; L = round((5, 7, 9)[l - 1] * size)
    def d(sc, k):
        q = L * (1, 1.25, .7, .35)[k]; px = {}
        for s, a in ((1, 34), (1, 146), (.55, 90)):
            for i in range(-round(q * s * 2), round(q * s * 2) + 1): e = i / 2; w = 1.3 * (1 - abs(e) / (q * s + .1)); [px.__setitem__((round(math.cos(math.radians(a)) * e), round(math.sin(math.radians(a)) * e + j)), 'W' if k < 2 else 's' if l != 1 else 'y') for j in range(-round(w), round(w) + 1)]
        sc.put(Cell(ink(px) if k < 2 else px, True), x, y + 3, lift=up + 3, shadow=False, z=7 if l < 3 else -5)
    fx(h.c, 4, d); h.c.burst('spark', x, y + 1, up, 3 + l, 2.2, 0 if h.f > 0 else 180, 120, life=10, lift=1)
def nick(c, x, y, l, long, ang=0, life=40):             # the ground's answer: a short lens cut in the turf, dark in it, a lit far lip, ragged ends
    seed = R.randrange(99); a = math.radians(ang); W = (1.4, 1.2, 2.6)[l - 1]
    def d(sc, k):
        g = min(1, (k + 1) / 3); old = max(0, (k - life + 16) / 16); px = {}
        for i in range(-round(long / 2 * g * 2), round(long / 2 * g * 2) + 1):
            e = i / 2; t = e / (long / 2); w = W * (1 - t * t) * (1 - old) * (.7 + .6 * soft(int(e), 2, seed)); X, Y = math.cos(a) * e, math.sin(a) * e * .6
            for j in range(-3, 4):
                if abs(j) <= w: px[round(X), round(Y + j)] = 'k' if j < w - 1 and w > 1.2 else 'w'
            if w > .7 and old < .4: px.setdefault((round(X), round(Y - w - 1)), 's' if soft(int(e), 7, seed) > .55 else 'g'); 
        sc.flat(Cell(px), x, y)
    fx(c, life, d)
# ---- the loved chain: near half, far half 4 frames later, three times, then both at once. on(k, foe): the set's own at contact k (0..5 the snips, 6 the snap)
AXIS = (0, -16, 14); CLIP = ('shears_cross', 'shears_back', 'shears_cross')
def foes_at(h, reach, wide=11):
    q = []
    for i, g in enumerate(h.c.foes):
        if g.hidden: continue
        a, s = ((g.x - h.x) * h.f, g.y - h.y) if h.dir in ('left', 'right') else ((g.y - h.y) * (-1 if h.dir == 'up' else 1) / .74, g.x - h.x)
        if -4 <= a <= reach + g.w * .6 and abs(s) <= wide: q.append((a, i, g))
    return [g for _, _, g in sorted(q, key=lambda e: e[:2])]
def push(h, g, v, up=0, stun=16, **k): dx, dy = h.scr(1, 0); k.setdefault('scrap', False); g.hit(v * dx, v * dy, up, stun, **k)
def gap(h, foe, want): return max(-6, min(15, want((foe.w)) if callable(want) else ((abs(foe.x - h.x) if h.dir in ('left', 'right') else abs(foe.y - h.y) / .74) - want)))
def stand_off(h, foe): return h.weapon.reach * .62 + 8 + (5 if foe and foe.big else 0)
def pair(h, i, foe=None, on=None, wind=3, tail=0, big=1.0, last=False, hit=True):
    ax = AXIS[i % 3]; clip = CLIP[i % 3]; o = 58 + 6 * h.l; go = gap(h, foe, stand_off(h, foe)) if foe else 5; ho = (0, 0)
    yield from h.play(B(clip, 0 if i % 3 != 1 else 3, wind, ang=ax - o, ang2=ax + o * .72, how='both', go=-1, at=(8, -9), h2=(7, -5)))
    def cut(off, k):
        a0, a1 = (ax - o, ax + 10) if not off else (ax + o * .72, ax - 10); smear(h, off, a0, a1, go * .7, big); T = foes_at(h, h.weapon.reach + 12)
        if hit and T:
            g = foe if foe in T else T[0]; push(h, g, .25 if not off else .5, 0, 16); u = h.pt(g_ahead(h, g) - g.w * .35, 0, 9); meet(h, u[0], h.y if h.dir in ('left', 'right') else g.y, 9 if h.dir in ('left', 'right') else g.high, .7 if not off else 1); on and on(i * 2 + off, g)
        x, y = h.ground(h.weapon.reach * .8 + 6, (-5, 5)[off] if h.dir in ('left', 'right') else (-6, 6)[off]); nick(h.c, x, y + 2, h.l, (9, 15, 17)[h.l - 1], (24, -24)[off] if h.dir in ('left', 'right') else (60, 120)[off]); off and setattr(h.c, 'jolt', max(h.c.jolt, 1))
    yield from h.play(B(clip, 1, 1, ang=ax - o * .3, ang2=ax + o * .78, how='line', go=go * .6, at=(8, -10), h2=(6, -5))); cut(False, 0)
    yield from h.play(B(clip, 1, 1, ang=ax + 10, how='out', go=go * .4, at=(8, -10), h2=(6, -5))); yield from h.play(B(clip, 1, 2, ang=ax + 13, ang2=ax + o * .8, at=(8, -10), h2=(6, -4)))
    yield from h.play(B(clip, 2, 1, ang2=ax + o * .2, how='line', go=2, at=(8, -10), h2=(8, -4))); cut(True, 1)
    yield from h.play(B(clip, 2, 1, ang=ax + 14, ang2=ax - 11, at=(8, -10), h2=(8, -4))); yield from h.play(B(clip, 2, 1 + tail, ang=ax + 12, ang2=ax - 13, at=(8, -10), h2=(8, -4)))
def g_ahead(h, g): return (g.x - h.x) * h.f if h.dir in ('left', 'right') else abs(g.y - h.y) / .74
def snap(h, foe=None, on=None, wind=6, big=1.35, hold=4, power=1.3, up=1.2, clip='shears_snap', tail=6):     # both at once: flung wide open where all see it, then through each other: the X stands in him
    go = gap(h, foe, stand_off(h, foe) - 1) if foe else 8; S = h.dir in ('left', 'right')
    yield from h.play(B(clip, 0, wind, ang=-100, ang2=66, how='both', go=-3, at=(3, -13), h2=(5, -5))); h.tremble = 1; yield from h.play(B(clip, 0, 2, ang=-108, ang2=72, at=(3, -13), h2=(5, -5))); h.tremble = 0
    yield from h.play(B(clip, 1, 1, ang=-40, ang2=30, how='line', go=go * .65, lift=2, at=(7, -11), h2=(8, -4)))
    smear(h, False, -104, 20, go * .8, big, 6); smear(h, True, 70, -20, go * .8, big, 6); T = foes_at(h, h.weapon.reach + 12, 13)
    for g in T: push(h, g, power, up, 24)
    x, y = h.pt(g_ahead(h, foe) - 3 if foe else h.weapon.reach + 4, 0, 9); meet(h, x, h.y if S else y + 9, 9, 1.7); h.c.jolt = max(h.c.jolt, 2 + h.l // 2)
    if T: h.c.stop = max(h.c.stop, 2)
    gx, gy = h.ground(h.weapon.reach + 5); [nick(h.c, gx, gy + 3, h.l, (16, 26, 34)[h.l - 1], a) for a in ((28, -28) if S else (62, 118))]
    on and on(6, foe if foe in T else T[0] if T else None)
    yield from h.play(B(clip, 1, 1, ang=30, ang2=-30, how='out', go=go * .35, lift=0, at=(7, -12), h2=(8, -2))); yield from h.play(B(clip, 2, hold, ang=36, ang2=-35, at=(7, -12), h2=(8, -2))); yield from h.play(B(clip, 3, tail, ang=28, ang2=50, how='both', go=-3, at=(7, -7), h2=(4, -6)))
# ---- a: One Fleece. the coat is cut from the foe's own px, what is under it from the same px in other tones
MATTER = dict(crab='plate', banger='plate', tripod='plate', suit='rag', skeleton='rag', imp='rag', mecha='plate')
BARE = dict(plate=dict(o='y', r='b', u='b', s='W', e='W', w='n', i='y', l='y', g='b', p='n'), hide=dict(W='e', y='e', b='u', n='w', u='u', o='e', s='W', r='u', g='u', l='e', p='u', i='e'), rag=dict(o='e', r='u', u='W', s='W', w='y', n='b', b='y', y='W', p='b', g='y', l='W', i='e'))
def tones(foe):                                         # its two broadest colours, the lighter first, and the pale inner side of the coat
    q = {}; [q.__setitem__(v, q.get(v, 0) + 1) for v in foe.cell().px.values() if v not in 'k.']; n = sum(q.values()); w = lambda c: q[c] * (1 if c not in 'nw' else .12) * (1.8 if c in 'orlgip' else 1); t = sorted(q, key=w)[-2:]; t = t if len(t) > 1 else t * 2; t.sort(key=lambda c: -sum(RGB[c])); return (*t, 'W' if t[0] not in 'Wy' else 's')
HIDE = dict(wolf=('u', 'w', 'W'), tripod=('u', 'w', 's'), crab=('o', 'u', 'W'), grazer=('b', 'n', 'W'), banger=('o', 'u', 's'), imp=('r', 'w', 's'), ogre=('g', 'n', 'l'))
def hue(h, foe): return tones(foe) if h.l == 1 else HIDE.get(foe.kind) or tones(foe)
def coat(h, foe):                                       # from now on it can be peeled: foe.peel p 0..1 how far round, long the px that hang off it
    if getattr(foe, 'peel', None): return foe.peel
    m = BARE[MATTER.get(foe.kind, 'hide')]; T = hue(h, foe); old = foe.cell; S = foe.peel = dict(p=0, long=0, want=0, wantp=0, tone=T, bare=0, axis=0 if h.dir in ('left', 'right') else 1, side=(-1 if h.x < foe.x else 1) if h.dir in ('left', 'right') else (1 if h.y > foe.y else -1), l=h.l, edge=0, free=False)
    def cell():
        q = old(); p = S['p']; a = S['axis']
        if p <= .02 or foe.flash > 0: return q
        c = [k[a] for k in q.px]; lo, hi = min(c), max(c); b = lo + (hi - lo) * p if S['side'] < 0 else hi - (hi - lo) * p; S['edge'] = b; px = {}
        for k, v in q.px.items(): d = (k[a] - b - math.sin(k[1 - a] * .8) * 1.1) * -S['side']; px[k] = v if v == 'k' or d > .6 else 'W' if d > -.7 and p < .97 else m.get(v, v)
        return Cell(px, q.glow)
    foe.cell = cell
    def d(sc, k):
        S['long'] += (S['want'] - S['long']) * .4; S['p'] += (S['wantp'] - S['p']) * .4; S['bare'] = max(0, S['bare'] - 1)
        if S['bare'] == 1: S['wantp'] = 0
        if foe.hidden or S['long'] < 2: return
        x = foe.x + (S['edge'] if a_ == 0 else -foe.w * .5); lay(sc, curl(S['long'], S['l'], T, k, -1 if a_ or S['side'] < 0 else 1, foe.vx), foe.y, 0) if 0 else sc.put(Cell(curl(S['long'], S['l'], T, k, -1 if a_ or S['side'] < 0 else 1, foe.vx)), x, foe.y + 1, lift=foe.high + 4 + foe.lift, shadow=False, z=.6)
    a_ = S['axis']; fx(h.c, 9999, d); return S
def band(P, wid, T, face):                              # a strip along P: outside in the coat's two tones, inside pale; face(t) > 0: the outside looks at us
    lo, hi = {}, {}; n = len(P) - 1
    for i in range(n):
        (x0, y0), (x1, y1) = P[i], P[i + 1]; l = math.hypot(x1 - x0, y1 - y0) or 1e-6; nx, ny = -(y1 - y0) / l, (x1 - x0) / l; t = i / n; w = wid(t); o = face(t) > 0
        for q in (0, .5):
            for j in range(-round(w * 2), round(w * 2) + 1): v = j / 2; (hi if o else lo)[round(lerp(x0, x1, q) + nx * v), round(lerp(y0, y1, q) + ny * v)] = (T[0] if v * (1 if ny > 0 else -1) < w * .25 else T[1]) if o else T[2]
    return {**ink(lo), **ink(hi)}
def curl(long, l, T, t, way, vx=0):                     # what hangs off the foe. 1 a strip with a rolled end. 2 one long peel that winds as it hangs. 3 half the hide, broad, folded over
    P = []; x = y = 0
    if l == 2:                                          # over the edge, down to the grass, and there it piles up in uneven folds
        for i in range(round(long * 1.7)):
            u = max(0, i - 15); P.append((way * (5 * math.sin(min(i, 15) / 15 * 2.2) + 11 * math.sin(u * .15) * (1 - u / 130)), min(i, 15) - 3 + min(5, u * .1) + 1.4 * math.sin(u * .15 + 1.2)))
        return peel_(P, T, 5, .9) if len(P) > 6 else {}
    b = 1.4 if l == 1 else 3; N = round(long)             # it folds over at the cut and hangs flat, only its frayed end turns up; never a tube
    for i in range(N): q = i / max(1, N); a = 3.6 - 1.9 * min(1, i / 7) if i < 7 else 1.75 + math.sin(t * .16 + i * .22) * .35 - max(0, q - .66) * 7.5; P.append((way * -x if way > 0 else x, y)); x += math.cos(a) * .9; y = min(13, y + math.sin(a))
    px = band(P, lambda u: b * (.75 + .35 * abs(math.sin(u * 8 + 1))) * min(1, (1 - u) * 5 + .5), T, lambda u: 1 if u < .7 else -1); return px
def gone_(px, k): return px if k <= 0 else {p: v for p, v in px.items() if soft(p[0], p[1], 4) > k}
def off_1(c, foe, T, x, y, up, f, big=1.0):             # level 1: the strip flies off, floats, lies in the grass
    n = 32 * big; vx = f * 1.5
    def d(sc, k):
        h_ = max(0, up + 2.6 * k - .13 * k * k); g = min(k, 26); flat = h_ <= 0; X = x + vx * 10 * (1 - .9 ** g); A = 3.6 if not flat else 1.6; o = min(1, .4 + k * .2)
        P = [((i / 30 - .5) * n * o, math.sin(i * .36 + (g * .45)) * A) for i in range(31)]; px = band(P, lambda u: 2 * min(1, (1 - u) * 5 + .3, u * 5 + .3), T, lambda u: math.sin(u * 7 + g * .3) + .35); px = gone_(px, (k - 42) / 12); (sc.flat(Cell(px), X, y) if flat else sc.put(Cell(px), X, y, lift=h_, z=2))
        if k == 44: wool(c, X, y, 2, 3, 1.8, -90, 100, .4, .7, 8, g=.04)
    fx(c, 54, d)
def peel_(P, T, seed, wide=1.0, k0=0.):                 # one long piece of peel along P, its broad front end first: uneven, torn, spotted as its owner, here and there turned over; painted from front to tail, so it crosses itself rightly
    out = {}; last = set(); n = len(P); C = {}; turn = lambda t: .24 < t < .37 or .56 < t < .66 or .84 < t < .9
    for i in range(n - 1):
        (x0, y0), (x1, y1) = P[i], P[i + 1]; l = math.hypot(x1 - x0, y1 - y0)
        if l < .05: continue
        nx, ny = -(y1 - y0) / l, (x1 - x0) / l; t = k0 + (1 - k0) * i / n; w = wide * lerp(3.6, 1.3, t ** .9) * (.5 + .95 * soft(i / 2.6, 2, seed)) * min(1, t * 9 + .1, (1 - t) * 7 + .1); inner = turn(t); w *= .7 if inner else 1; d = 1 if ny > 0 else -1
        for q in range(math.ceil(l * 1.5)):
            tear_ = (i * 7 + seed) % 23 < 3, (i * 5 + seed) % 19 < 2
            for j in range(-math.ceil(w * 2), math.ceil(w * 2) + 1):
                v = j / 2
                if w > 1.3 and tear_[v > 0] and abs(v) > w * .45: continue
                if abs(v) > w + (soft(i * .9, 9 + (j > 0), seed) - .55) * 1.7: continue
                m = q / math.ceil(l * 1.5); C[round(lerp(x0, x1, m) + nx * v), round(lerp(y0, y1, m) * 1. + ny * v * .8)] = (T[2] if v * d < w * .3 else 'y' if T[2] == 'W' else T[0]) if inner else T[1] if abs(v) < w - 1.2 and soft(i * .3, v * .4, seed + 3) > .34 else T[2] if v * d < 1 - w and (i // 4) % 3 == 0 and w > 1.6 else T[0]
        if i % 5 == 4 or i == n - 2:
            for a, b in C:
                for p in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                    if p not in C and p not in last: out[p] = 'k'
            out.update(C); last = set(C) | (set() if i % 10 == 4 else last); C = {}
    return out
def laid(far, y, long, f, seed, N=96):                  # how it lies: from the far end back to the foe in loops of unequal size
    r = random.Random(seed); a, b, z = r.uniform(9.5, 11), r.uniform(4, 5.5), r.uniform(0, 1); o = []
    for i in range(N): t = i / (N - 1); R_ = a * (1 - t) ** .5 + b * abs(math.sin(t * 5.2 + z)) * .8; g = 2 * math.pi * (2.3 * t ** 1.15 + .15); o.append((far - f * long * t + f * R_ * math.sin(g), y + R_ * .62 * math.cos(g)))
    return o
def off_2(c, foe, T, x, y, up, f, big=1.0, start=None, lie=None):    # level 2: the peel in one piece: its front end flies out first and lies while the tail still leaves the foe
    seed = R.randrange(9); L = 50 * big; A = laid(*(lie or (x + f * (17 + L), y + 2)), L, f, seed); n = len(A); s = start or (lambda t: (x + f * 9, y, up))
    S = [s(i / (n - 1)) for i in range(n)]
    def d(sc, k):
        P, G = [], []; flat = True
        for i, (X, Y) in enumerate(A):
            t = i / (n - 1); u = (k + 1.5 - t * 6) / (7 + 5 * t)
            if u <= 0 and not start: break
            u = max(0, min(1, u)); e = 1 - (1 - u) ** 1.7; h_ = lerp(S[i][2], 0, u * u) + (0 if start else 15 * big) * 4 * u * (1 - u); w = (1 - u) * 2.4 * math.sin(i * .21 + k * .7); flat = flat and h_ < 1; x_, y_ = lerp(S[i][0], X, e), lerp(S[i][1], Y, e); P.append((x_, y_ - h_ + w))
            if h_ > 4 and i % 17 < 9: G.append((round(x_), round(y_)))
        if len(P) < 6: return
        G and sc.flat(Cell({(a + q, b): c.rim for a, b in G for q in (0, 1)}), 0, 0); px = gone_(peel_(P, T, seed, big ** .5), (k - 40 + getattr(c, 'soon', 0)) / 12); sc.flat(Cell(px), 0, 0) if flat and k > 6 and lie is None else lay(sc, px, y + (0 if not flat else -8), 1 if not flat else 0)
        if k in (41, 45): X, Y = A[(20, 60)[k > 42]]; snippets(c, X, Y, 2, 3, -90, .6, 8, T[0])
    fx(c, 52 - getattr(c, 'soon', 0), d)
def pelt(foe, T, long):                                 # the whole hide laid open: his own outline twice, back to back along the spine, the legs out to both sides; (a, b) -> letter
    q = {p for p, v in foe.old_px.items()}; x0, x1, y0 = min(x for x, _ in q), max(x for x, _ in q), min(y for _, y in q); s = long / (x1 - x0 + 1); H = max(y for _, y in q) - y0; out = {}
    m = (x0 + x1) / 2; S = set()
    for a in range(-round(long / 2) - 1, round(long / 2) + 2):
        for b in range(-round((H + 2) * s * .62), round((H + 2) * s * .62) + 1):
            if (round(a / s + m + math.sin(b * .5) * .3), round(max(abs(b) / s / .62, min(6, H * .4))) + y0) in q: S.add((a, b))
    top = {}; [top.__setitem__(a, max(top.get(a, 0), abs(b))) for a, b in S]; M = min(27, max(top.values())); hf = long / 2; o = set(); r = random.Random(len(S))
    def side(q):                                        # a skinned hide's half breadth at q -1 tail .. 1 neck: a narrow tail, four legs thrown out, a neck
        leg = max(max(0, 1 - abs(q - w) / .17) ** .55 for w in (-.6, .52)); body = .56 * (1 - max(0, abs(q) - .72) / .3) if abs(q) < .98 else 0; return max(leg * 1.0, body, .16 if q < -.8 or q > .8 and q < .97 else 0)
    for a in top:
        for sd in (-1, 1): m_ = M * side(a / hf + sd * .03) * (.72 + .28 * top[a] / max(top.values())) + r.uniform(-.7, .7); o |= {(a, sd * b) for b in range(max(1, round(m_)))}
    return o, M
def off_3(c, foe, T, x, y, up, f, big=1.0, onto=None, long=70, start=None, lie=None):  # level 3: the hide leaves the blades at once, opens on its way past the foe and lies flat beyond it with its legs out; who stands there has his feet in it
    L = long * big; S, H = pelt(foe, T, L); seed = R.randrange(99)
    if not lie and not L + 4 < x + f * (15 + L) < 174 and (f > 0) == (x > 88): lie = (min(172 - L / 2, max(4 + L / 2, x + f * 24)), y + 18)     # no room beyond it: it lies below them
    X1, Y1 = lie or (x + f * (15 + L / 2), y); xs, ys, us = start or (x + f * 13, y, up + 3); air = 8
    rim = {(a, b) for a, b in S if any((a + i, b + j) not in S for i, j in ((1, 0), (-1, 0), (0, 2), (0, -2)))}
    def paint(t, wave, roll, sp):
        U = {}
        for a, b in S: U[round(a * sp), round(b * t + math.sin(a * .13 + roll) * wave)] = T[2] if (a, b) in rim else ('w' if T[1] != 'w' else 'k') if abs(b) < 1 and a % 9 < 6 or (a * 3 + b * 5) % 23 < 1 else T[1] if abs(b) < 5 + 5 * soft(a * .5, 3, seed) or soft(a * .5, b * .5, seed) > .74 else T[0]
        return ink(U)
    def d(sc, k):
        u = min(1, (k + 1) / air); e = 1 - (1 - u) ** 1.8; sp = lerp(.3 if not start else .8, 1, min(1, u * 1.6)); down = u >= 1; h_ = 0 if down else lerp(us, 0, u ** 2) + (15 if not start else 3) * 4 * u * (1 - u); X, Y = lerp(xs, X1, e), lerp(ys, Y1, e)
        if not lie: X = f * max(f * X, f * x + 12 + L / 2 * sp)       # its near end never over the foe
        px = gone_(paint(lerp(.62, .4, u), 0 if down else 3 * (1 - u) + .6, k * .7, sp), (k - 42 + getattr(c, 'soon', 0)) / 11); sc.flat(Cell(px), X, Y) if down else sc.put(Cell(px), X, Y, lift=h_, shadow=False, z=1); down or sc.flat(Cell({(a, b): c.rim for a in range(-round(L * .4 * sp), round(L * .4 * sp)) for b in (0, 1, 2) if soft(a * .3, b, seed) > .42}), X, Y)
        if k == air: c.jolt = max(c.jolt, 2); c.dust(X1 - L * .4, Y1 + 2, 5, -1); c.dust(X1 + L * .4, Y1 + 2, 5, 1); onto and not onto.hidden and onto.hit(.3 * f, 0, 0, 26, scrap=False)
        if onto and not onto.hidden and down and k < 40 and abs(onto.x - X1) < L / 2 - 6:      # the hide has gone up over his feet like a sack and he pulls at it
            onto.shake = k % 6 < 3; onto.vx *= .5; q = {}; m = 8 if not onto.big else 13; hop = (k % 6 < 3)
            for a in range(-m, m + 1):
                t_ = 4.5 * soft(a * .45, 4, seed) * (1 - (a / m) ** 4) + hop * (a > 0)
                for b in range(-round(t_), 3): q[a, b] = T[0] if b < -t_ + 1.4 else T[1]
            sc.put(Cell(ink(q)), onto.x, onto.y + 1, shadow=False, z=1)
        if k == 40 and onto: onto.shake = 0
        if k in (43, 47): wool(c, X, Y, 3, 4, 2.2, -90, 160, 1, .9, 6, (T[0], T[1], T[1]), g=.03)
    fx(c, 53 - getattr(c, 'soon', 0), d)
STEP = {0: .2, 1: .34, 2: .46, 3: .6, 4: .7, 5: .8}; LONG = (24, 46, 42)
def peel(h):                                            # what the blades do in set a: each half cut takes the coat a piece on
    def on(k, g):
        if not g or g.hidden: return
        g.old_px = getattr(g, 'old_px', None) or dict(type(g).cell(g).px); S = coat(h, g)
        if S['bare']: again(h, g); return
        if k < 6: S['side'] = (-1 if h.x < g.x else 1) if not S['axis'] else S['side']; S['wantp'] = max(S['wantp'], STEP.get(k, .85)); S['want'] = max(S['want'], LONG[h.l - 1] * min(1, (k + 1) / 5.5)); wool(h.c, *h.pt(g_ahead(h, g) - (4 if h.l < 3 else 14), 0, 0)[:2], 10 if h.l < 3 else 18, 1 + (h.l == 2), 1.8 + h.l * .3, 0 if h.f < 0 else 180, 80, .8, 1.3, 12, (S['tone'][0], S['tone'][1], S['tone'][1]))
        else: strip_off(h, g)
    return on
def strip_off(h, g, onto=None, x=None, f=None):
    S = coat(h, g); f = f or h.f; S.update(want=0, long=0, wantp=1, p=1, bare=74); nxt = onto or next((q for q in h.c.foes if q is not g and not q.hidden and 20 < (q.x - g.x) * f < 78 and abs(q.y - g.y) < 14), None)
    (off_1, off_2, off_3)[h.l - 1](h.c, g, S['tone'], g.x if x is None else x, g.y + 2, g.high + 6, f, 1.2 if g.big else 1, **(dict(onto=nxt) if h.l == 3 else {}))
def again(h, g, k=0):                                   # bare: cut as from behind, every cut goes in twice
    slashmark(h.c, g, 40, 9); later(h.c, 3, lambda: g.hidden or (slashmark(h.c, g, -40, 9), push(h, g, .8, 0, 16)))
def comes(f, h, r=24, speed=.8): f.way = lambda: (h.x + (r if f.x > h.x else -r), h.y) if abs(f.x - h.x) > r + 1 or abs(f.y - h.y) > 3 else None; f.speed = speed
def until(h, g, d, n=40):                               # he stands till it has come within d
    for _ in range(n):
        if abs(g.x - h.x) <= d: return
        yield from h.stand(1)
def dies(foe, way=0, power=1.5):
    if not foe.hidden: foe.way = None; foe.peel = None; foe.stunned = 0; n = len(foe.c.pieces); shatter(foe.c, foe, 9, power, None, 1.9, 12 if len([g for g in foe.c.foes if not g.hidden]) > 1 else 6, 3, way); foe.c.dead += foe.c.pieces[n:]; foe.c.puff(foe.x, foe.y, foe.high, 7, 'yybn', 18)
def charge(h, stages=3, per=8):                         # they open, a stage wider each, the spring trembles
    keys.press('heavy', stages); h.calm = False; W = (40, 62, 84, 100)
    for i in range(stages):
        yield from h.play(B('shears_run', 0, per - 3, ang=-W[i + 1] * .8, ang2=W[i + 1] * .62, how='out', go=-1, at=(5, -9), h2=(3, -5))); keys.stage(i + 1); h.tremble = 1; h.c.burst('W' + 'yss'[h.l - 1], *h.pt(12, -10 - 3 * i, 8), 0, 0) if 0 else None; x, y, up = h.tip(); h.c.burst('spark', x, y, max(2, up), 3 + i * 2, 1.4, 180, 120, life=9); yield from h.play(B('shears_run', 0, 3, at=(5, -9), h2=(3, -5))); h.tremble = 0
    yield from h.play(B('shears_run', 0, 8 if stages > 1 else 2, ang=-W[stages] * .86, ang2=W[stages] * .66, at=(5, -9), h2=(3, -5)))
def through(h, foe, on=None, past=20, back=None):       # the loved run: always past the whole foe, then the look back that cuts once more. behind him two cuts in the air and one torn line in the grass
    c, l = h.c, h.l; keys.let('heavy'); x0, y0 = h.x, h.y; dist = min(118, abs(foe.x - h.x) + foe.w + past); W = (3, 4, 6.5)[l - 1]; seed = R.randrange(99); f = h.f; h.solid = False; done = [0]
    def d(sc, k):
        a = 0 if k < 6 else (k - 5) / 7; X = (h.x - x0) * f if k < 7 else dist
        if a >= 1: return
        for s in (-1, 1):
            P = [(x0 + f * lerp(X * a, X, i / 20), y0 - 9 + s * (W * 1.9 * math.sin(math.pi * (.12 + .88 * i / 20)) + .5)) for i in range(21)]; px = sliver(P, W * .62 * (1 - a * .6), (lambda v, t, x, y: 'W' if v * s < .3 else 'y') if l < 3 else (lambda v, t, x, y: 'W' if v * s < .5 else 'b'), 0, 1, (-s if l == 3 else 0)); lay(sc, ink(px), y0, 1.3, True)
            if l == 2: lay(sc, {(round(lerp(P[0][0], P[-1][0], i / 60)), round(y0 - 9 + math.sin(i * .5 + k) * W * 1.7)): 's' for i in range(61)}, y0, 1.25, True)
    fx(c, 13, d)
    yield from h.play(B('shears_run', 1, 5, ang=-24, ang2=24, how='both', go=dist, at=(8, -9), h2=(8, -5)))
    foe.hit(1.4 * f, 0, 0, 30, scrap=False); on and on(foe); c.jolt = 3; meet(h, foe.x, foe.y, foe.high, 1.5); nick(c, (x0 + h.x) / 2, y0 + 3, l, dist * .8, 0, 46); [nick(c, lerp(x0, h.x, q), y0 + 3, l, 10 + 4 * l, a, 40) for q, a in ((.3, 40), (.55, -40), (.8, 40))[:l]]; c.thud(h.x, h.y, .3 + .15 * l)
    yield from h.play(B('shears_run', 2, 3, ang=12, ang2=-12, go=3, at=(8, -9), h2=(8, -5))); h.solid = True; h.dir = 'left' if f > 0 else 'right'
    yield from h.play(B('turn', 1, 4, ang=-60, ang2=44, how='out', at=(6, -9), h2=(4, -5)))
    if back: yield from back()
SCENES = {}; LEVELS = {}
def arms(level):
    c = Land(); h = Shearer(c, 34, 62, level)
    def go(): keys.say(('SMITH-S IRON, TIED WITH LEATHER', 'A TAILOR-S PAIR ON A GOLD THREAD', 'THE GREAT WOOL SHEAR, HORN AND FLEECE')[level - 1].replace('-S', "'S")); yield from h.stand(14); keys.stick(1); yield from h.go(34); yield from h.go(50, run=True); keys.stick(); setattr(h, 'snip_', c.t + 15); yield from h.stand(45)
    return c.film(go(), n=90)
SCENES['arms'] = arms
def heavy_(h, foe, on, **k): keys.tap('heavy'); yield from snap(h, foe, on, wind=8, big=1.42, hold=6, power=2.2, up=2.2, clip='shears_shear', **k)
def lookback(h, foe, on=None):                          # turned round already: both halves once more into its back
    def g():
        smear(h, False, -70, 20, 6, 1.2, 5); smear(h, True, 60, -20, 6, 1.2, 5); push(h, foe, 1.6, 1, 26); slashmark(h.c, foe, 40, 9); meet(h, foe.x, foe.y, foe.high, 1.3); h.c.stop = 2; h.c.jolt = 3; on and on(foe)
        yield from h.play(B('shears_cross', 2, 5, ang=16, ang2=-16, at=(8, -10), h2=(8, -4), go=3), B('shears_cross', 3, 6, ang=28, ang2=50, how='both', at=(7, -7), h2=(4, -6)))
    return g
def dragged(h, foe, big=1.0):                           # held, the run tears the coat off: it hangs by its neck from his fist and streams BEHIND him, low, off the foe's back; as he turns it falls into the grass below them
    c = h.c; T = hue(h, foe); x0 = foe.x; f = h.f; s0 = h.x; seed = R.randrange(9)
    if h.l == 1:
        def d(sc, k):
            hx, hy = h.hand(); L = min(26, abs(h.x - s0) + 4); P = [(h.x + hx - f * (4 + L * i / 24), h.y + hy - 1 + math.sin(i * .4 - k * .9) * (2 + i * .14)) for i in range(25)]; lay(sc, band(P, lambda u: 2 * min(1, (1 - u) * 4 + .3), T, lambda u: math.sin(u * 9 + k) + .4), h.y, -.2)
        fx(c, 13, d); return
    long = (0, 60, 70)[h.l - 1] * big; S = pelt(foe, T, long)[0] if h.l == 3 else None; st = {}
    def way(): N = f * (h.x - x0); return h.x - f * 7, max(4, min(long, N + foe.w + 6)), h.y - 1
    def d(sc, k):
        if f * (h.x - x0) < 6: return
        X, L, Y = way(); st['p'] = (X, L, Y)
        if h.l == 2: P = [(X - f * L * i / 60, Y - lerp(8, 2, i / 60) + math.sin(i * .2 - k * 1.1) * 3 * min(1, i / 12)) for i in range(61)]; lay(sc, peel_(P, T, seed), Y, -3); return
        U = {}
        for a, b in S:
            t = (long / 2 - a) / long; q = round(-f * t * L), round(b * .36 - lerp(9, 3, t) + math.sin(t * 7 - k * 1.1) * 2.4 * min(1, t * 3)); U[q] = T[2] if (a, b + 2) not in S or (a, b - 2) not in S or (a + 1, b) not in S or (a - 1, b) not in S else 'w' if abs(b) < 1 and T[1] != 'w' else 'k' if abs(b) < 1 else T[1] if abs(b) < 6 + 4 * soft(a * .5, 3, seed) else T[0]
        lay(sc, {(round(X + a), round(Y + b)): v for (a, b), v in ink(U).items()}, Y, -3)
    fx(c, 8, d)
    def fall():
        X, L, Y = st.get('p') or (h.x, long, h.y); m = X - f * L / 2
        if h.l == 2: off_2(c, foe, T, x0, Y, 4, f, big, start=lambda t: (X - f * L * t, Y, lerp(8, 2, t)), lie=(X - f * 2, h.y + 19))
        else: off_3(c, foe, T, x0, h.y, 6, f, big, start=(m, Y, 6), lie=(m, h.y + 20))
    later(c, 8, fall)
def a_light(level):
    c = Land(); x0 = (34, 28, 22)[level - 1]; h = Shearer(c, x0, 62, level); a = Mob(c, x0 + 40, 62, 'crab'); b = Mob(c, 140, 62, 'grazer', hp=9); comes(b, h, (60, 88, 74)[level - 1], .5)
    def go():
        keys.say('EACH SNIP PEELS ITS COAT ON'); yield from h.stand(9); on = peel(h)
        for i in range(3): keys.tap('light'); yield from pair(h, i, a, on)
        keys.tap('light'); keys.say(('THE SNAP: THE STRIP COMES OFF', 'THE SNAP: ONE LONG PEEL', 'THE SNAP: THE WHOLE HIDE COMES OFF')[level - 1]); yield from snap(h, a, on); yield from h.stand(4)
        keys.say('BARE, EVERY CUT GOES IN TWICE'); comes(b, h, 44, .5) if level < 3 else setattr(b, 'way', None); keys.tap('light'); yield from pair(h, 0, a, on); keys.tap('light'); yield from pair(h, 1, a, on, tail=2); dies(a, 1.2, 1.1); comes(b, h, 27, 2); yield from until(h, b, 34); yield from h.stand(2)
        keys.press('light'); keys.say('HELD: SNIP BY SNIP, ALL ROUND IT'); b.way = None; yield from round_(h, b, on); keys.let('light'); yield from snap(h, b, on); yield from h.stand(5); dies(b, 1.2 * h.f, 1.1); yield from h.stand(99)
    return c.film(go(), n=210)
def round_(h, foe, on, n=3):                            # held: he goes round it while they snip: before it, below it, behind it
    x0, y0 = foe.x, foe.y; s = -1 if h.x < x0 else 1; r = abs(h.x - x0); foe.held_ = True
    for i in range(n):
        g = pair(h, (0, 2, 0)[i], foe, on, wind=2, tail=1); k0, k1 = i / n, (i + 1) / n; m = 0
        for _ in g:
            m += 1; a = math.pi * lerp(k0, k1, min(1, m / 9)); x, y = x0 + s * r * math.cos(a), y0 + 15 * math.sin(a); h.x, h.y = x, y; h.dir = 'right' if x < x0 - 1 else 'left' if x > x0 + 1 else h.dir; foe.x, foe.y = x0, y0; foe.vx = foe.vy = 0; yield
    h.y = y0; foe.held_ = False
SCENES['a_light'] = a_light
def a_heavy(level):
    c = Land(); x0 = (30, 26, 20)[level - 1]; h = Shearer(c, x0, 62, level); a = Mob(c, x0 + 42, 62, 'wolf'); b = Mob(c, x0 + 102, 62, 'crab')
    def go():
        on = peel(h); keys.say('TAPPED: FLUNG WIDE, THEN SHUT'); yield from h.stand(12); keys.tap('light'); yield from pair(h, 0, a, on); yield from heavy_(h, a, on); yield from h.stand(3); keys.say('ITS COAT IS OFF: THE NEXT CUTS TWICE'); keys.tap('light'); yield from pair(h, 0, a, on, tail=3); dies(a, 1.2, 1.1); yield from h.stand(5)
        comes(b, h, 40, 1.3); yield from h.stand(9); b.way = None; keys.say('HELD: WIDER A STAGE, THEN THROUGH IT'); yield from charge(h, level if level > 1 else 1); T = coat(h, b)['tone']; b.old_px = dict(type(b).cell(b).px); dragged(h, b)
        def off(q): S = coat(h, q); S.update(wantp=1, p=1, bare=70, want=0, long=0)
        def back(q): keys.say('THE RUN HAS TORN ITS COAT OFF'); level == 1 and off_1(c, q, T, q.x + 6 * h.f, h.y + 3, 12, h.f, 1.15); q.hidden or later(c, 3, lambda: q.hidden or slashmark(c, q, -40, 10))
        yield from through(h, b, off, back=lookback(h, b, back)); yield from h.stand(10); dies(b, 1.2 * h.f, 1.1); yield from h.stand(99)
    return c.film(go(), n=210)
def a_big(level):
    c = Land(ground='heath'); h = Shearer(c, 24, 64, level); a = Mob(c, 80, 64, 'banger')
    def go():
        on = peel(h); keys.say('A BIG ONE HAS A LONGER COAT'); yield from h.stand(10); keys.stick(1); yield from h.go(16); keys.stick()
        for i in range(3): keys.tap('light'); yield from pair(h, i, a, on)
        keys.tap('light'); yield from snap(h, a, on); a.vx = 0; yield from h.stand(4); keys.say('IT TURNS: OUT OF THE WAY, IN AGAIN'); a.lean = -.12; yield from h.stand(5); a.lean = .16; a.vx = -5; keys.tap('light'); keys.stick(-1); yield from h.roll(-26, 10); a.lean = 0; keys.stick(); h.dir = 'right'; yield from h.stand(3)
        keys.say('BARE: EVERY CUT TWICE'); keys.stick(1); yield from h.go(max(2, a.x - h.x - 34), run=True); keys.stick(); keys.tap('light'); yield from pair(h, 0, a, on); keys.tap('light'); yield from pair(h, 1, a, on); yield from heavy_(h, a, lambda k, g: again(h, g)); dies(a, .8, 1.8); yield from h.stand(99)
    return c.film(go(), n=210)
# ---- b: Open, Shut
def cradle(h, n, T=()):                                 # level 2: gold threads hang from half to half; who stands between them hangs in them, and the next one with him
    def d(sc, k):
        if h.weapon.thread != 'cradle': return
        a, b = h.hand(), h.hand(True); lo, hi = {}, {}; S = h.dir in ('left', 'right')
        for j, q in enumerate((.55, .8, .98)):
            r = h.weapon.reach * q; u, v = math.radians(h.turned(h.ang)), math.radians(h.turned(h.ang2)); A = h.x + a[0] + math.cos(u) * r, h.y + a[1] + math.sin(u) * r; E = h.x + b[0] + math.cos(v) * r, h.y + b[1] + math.sin(v) * r
            B_ = 5 + 2 * j + math.sin(k * .9 + j * 2) * 1.5; G = [g for g in T if not g.hidden and g.held_]
            if G and S: B_ = max(B_, abs(max((g.x * h.f for g in G)) - (A[0] + E[0]) / 2 * h.f) + 6 + 2 * j)
            dx, dy = h.scr(1, 0) if S else (0, h.scr(1, 0)[1] * 1.2)
            for i in range(61): t = i / 60; m = math.sin(t * math.pi) ** .7 * B_; (lo if t < .5 and S else hi)[round(lerp(A[0], E[0], t) + m * dx), round(lerp(A[1], E[1], t) + m * dy + (j - 1) * 2 * math.sin(t * math.pi))] = 'W' if (i + k * 2) % 17 < 2 else 's' if (i + j * 5) % 13 else 'o'
        lay(sc, lo, h.y, -.45); lay(sc, hi, h.y, 1.2 if h.dir != 'up' else -.3)
    h.weapon.thread = 'cradle'; fx(h.c, n, d)
def open_(h, foe, n, walk=0, more=None):                # pressed: he steps in, a half goes past it on either side and its tips stand behind it; he walks, it has to come along. more: level 2, the next one it is pushed into hangs in the threads too
    keys.press('light'); near_ = (15, 17, 19)[h.l - 1] + (7 if foe and foe.big else 0); go = max(-6, min(26, abs(foe.x - h.x) - near_)) if foe else 0; h.l == 2 and cradle(h, n + 14, [g for g in (foe, more) if g]); W = (44, 48, 52)[h.l - 1]
    yield from h.play(B('shears_shear', 0, 3, ang=-W * 1.35, ang2=W, how='out', go=go * .4, at=(4, -12), h2=(4, -3))); x, y, up = h.tip(); h.c.burst('spark', x, y, max(2, up), 3 + h.l, 1.5, 0, 160, life=8); h.between = bool(foe)
    if foe: foe.held_ = True; foe.way = None
    yield from h.play(B('shears_shear', 1, 4, ang=-W, ang2=W * .7, how='both', go=go * .6, at=(7, -13), h2=(7, -2))); d = foe.x - h.x if foe else 0; h.calm = False; d2 = None
    for k in range(max(0, n - 7)):
        h.act, h.i = 'move', k * 4 // 12 % 6; h.held = True; h.own, h.own2 = (7, -13), (7, -2); h.x += walk * h.f; h.ang, h.ang2 = -W + 4 * math.sin(k * .7), W * .7 - 4 * math.sin(k * .7)
        if foe: foe.x = h.x + d + (k % 4 < 2); foe.vx = 0; foe.lean = .14 * math.sin(k * .9) + .1 * h.f * (walk > 0); foe.stunned = max(foe.stunned, 6); walk and k % 7 == 3 and h.c.dust(foe.x + 6 * h.f, foe.y + 2, 2, h.f)
        if more and d2 is None and abs(more.x - foe.x) <= 15: d2 = 15 * h.f; more.held_ = True; more.way = None; h.c.jolt = 1
        if d2: more.x = foe.x + d2 - (k % 4 < 2); more.vx = 0; more.lean = -.14 * math.sin(k * .8); more.stunned = max(more.stunned, 6)
        yield
    for g in (foe, more):
        if g: g.held_ = False; g.lean = 0
def shut(h, foe, on=None, big=1.35, power=1.6, up=1.2, hold=4, key=True, tail=6, go=4, lift=0):       # let go: both at once; what stood between them is cut
    key and keys.let('light'); S = h.dir in ('left', 'right'); h.weapon.thread = None; h.between = False; a0, b0 = h.ang, h.ang2
    yield from h.play(B('shears_snap', 1, 1 if not lift else 3, ang=-14 if not lift else a0, ang2=10 if not lift else b0, how='line', lift=lift, go=go, at=(8, -11), h2=(8, -4))); smear(h, False, min(-62, a0 - 12), 16, 8, big, 6); smear(h, True, max(50, b0 + 14), -16, 8, big, 6); T = foes_at(h, h.weapon.reach + 14, 13); [push(h, g, power, up, 24) for g in T]
    g = foe if foe in T else T[0] if T else None; x, y = h.pt(g_ahead(h, g) if g else h.weapon.reach, 0, 9); meet(h, x, h.y if S else y + 9, 9 + lift * 2.6, 1.4); h.c.jolt = max(h.c.jolt, 2); h.c.stop = 2 if T and big > 1.2 else h.c.stop; gx, gy = h.ground(h.weapon.reach + 5); [nick(h.c, gx, gy + 3, h.l, (14, 22, 30)[h.l - 1], q) for q in ((24, -24) if S else (66, 114))]; h.l == 2 and snippets(h.c, x, h.y + 1, 10, 7, 0, 2); on and g and on(g)
    yield from h.play(B('shears_snap', 1, 1, ang=26, ang2=-26, at=(8, -12), h2=(8, -3)), B('shears_snap', 2, hold, lift=0, ang=32, ang2=-32, at=(8, -12), h2=(8, -3)), B('shears_snap', 3, tail, ang=28, ang2=50, how='both', at=(7, -7), h2=(4, -6)))
def tuft(h, n=1.0):                                     # what the shut blades clip off: tufts (1), threads (2), thick tufts and chips of horn (3)
    def on(g):
        if g.hidden: return
        T = hue(h, g); f = h.f; wool(h.c, g.x + 8 * f, g.y, g.high + 3, round((5, 4, 7)[h.l - 1] * n), (2.8, 2.8, 3.1)[h.l - 1], 0 if f > 0 else 180, 90, (1.4, 1.4, 2.2)[h.l - 1], 2, 15, (T[0], T[1], T[1] if h.l < 3 else T[2]))
        if h.l == 3:
            for i in range(5): h.c.pieces.append(Piece(ink({(0, 0): 'e', (1, 0): 'e', (2, 0): 'u', (2, 1): 'u', (0, 1): 'u', (3, 1): 'w'} if i % 2 else {(0, 0): 'e', (1, 1): 'u', (1, 0): 'e', (2, 1): 'w'}), h.x + 12 * f, h.y + 2, 10, f * R.uniform(-1.4, 1.2), R.uniform(-.5, .8), R.uniform(1.6, 2.8), .17, R.choice((-.2, .2)), rest=22, bounce=.3))
    return on
def again3(h, foe, on=None):                            # level 3: the horn's spring throws them open by itself and they bite a second time
    x, y = h.hand(); h.c.burst('steel', h.x + x, h.y, 8, 5, 1.6, 180 if h.f > 0 else 0, 90, life=10, streak=3); yield from h.play(B('shears_shear', 0, 4, ang=-78, ang2=62, how='out', go=-2, at=(6, -11), h2=(6, -4))); yield from shut(h, foe, on, 1.6, key=False, go=gap(h, foe, stand_off(h, foe)) if foe else 4)
def b_light(level):
    c = Land(); x0 = (34, 24, 24)[level - 1]; h = Shearer(c, x0, 62, level); a = Mob(c, x0 + 40, 62, 'crab'); b = Mob(c, 148, 62, 'grazer'); e = Mob(c, 186, 63, 'imp') if level == 2 else None; comes(b, h, 62, .9); e and comes(e, h, 92, 1.2)
    def go():
        on = tuft(h); keys.say('A TAP IS A QUICK SNIP'); yield from h.stand(9)
        for i in (0, 1): keys.tap('light'); yield from pair(h, i, a, tail=1)
        keys.say('FINGER DOWN: OPEN ROUND IT'); yield from open_(h, a, 18, .5); keys.say('FINGER UP: SHUT'); yield from shut(h, a, on)
        if level == 3: keys.say('THE HORN SPRINGS: ONCE MORE, FREE'); yield from again3(h, a, on)
        if level == 2: a.hidden or halves(c, a, .5, 1.1, 14, 'W', 14, -8)
        dies(a, 1.2, 1.1); yield from h.stand(4); comes(b, h, 32, 3); level == 2 and comes(e, h, 60, 3.2); keys.stick(-1); yield from h.go(-(h.x - (44, 32, 38)[level - 1]), run=True); keys.stick(); h.dir = 'right'
        yield from until(h, b, 34); yield from h.stand(2)
        if level == 2: yield from until(h, e, 64, 10); keys.say('TWO OF THEM: THE THREADS TAKE BOTH'); yield from open_(h, b, 33, .9, e); keys.say('ONE SHUT, BOTH FALL IN TWO'); yield from shut(h, b, on, 1.55); b.hidden or halves(c, b, .5, 1.0, 12, 'W', 18, -6); e.hidden or halves(c, e, -.4, .8, 14, 'W', 18, -12)
        else:
            keys.say('HELD: IT HAS TO COME ALONG'); yield from open_(h, b, (31, 0, 24)[level - 1], (.9, 0, .9)[level - 1]); keys.say('LET GO: SHUT'); yield from shut(h, b, on)
            if level == 3: yield from again3(h, b, on)
            dies(b, 1.2, 1.1)
        yield from h.stand(99)
    return c.film(go(), n=210)
def b_heavy(level):
    c = Land(); x0 = (30, 26, 20)[level - 1]; h = Shearer(c, x0, 62, level); a = Mob(c, x0 + 42, 62, 'imp'); b = Mob(c, x0 + 98, 62, 'crab')
    def go():
        on = tuft(h, 1.3); keys.say('TAPPED: OPEN AND SHUT IN ONE'); yield from h.stand(12); keys.tap('light'); yield from pair(h, 0, a); yield from heavy_(h, a, lambda k, g: on(g))
        if level == 3: yield from again3(h, a, on)
        if level == 2 and not a.hidden: halves(c, a, .5, 1.1, 14, 'W', 14, -12)
        dies(a, 1.2, 1.1); yield from h.stand(5); comes(b, h, 40, 1.3); yield from h.stand(9); b.way = None; keys.say('HELD: A HALF PAST IT ON EITHER SIDE'); yield from charge(h, level if level > 1 else 1); level == 2 and cradle(h, 8)
        def back(q): on(q); level == 2 and halves(c, q, .5, 1.1, 14, 'W', 18, -8)
        yield from through(h, b, None, back=lookback(h, b, back))
        if level == 3 and not b.hidden: yield from again3(h, b, on)
        dies(b, .8 * h.f); yield from h.stand(99)
    return c.film(go(), n=210)
def ogre(c, x, y):                                      # the ogre whose club can be cut from its hand: .arm holds the arm up, .club False: the club is gone from every frame
    m = Mob(c, x, y, 'ogre'); m.arm = 0; m.club = True
    def shown():
        up = m.arm > 0; n = m.stunned; w = m.show
        if up: m.stunned, m.show = 0, 'wind'
        q = type(m).cell(m); m.stunned, m.show = n, w
        if m.club: return q
        f = -m.f; P = {(x * f - (f < 0), y): v for (x, y), v in q.px.items()}
        if up: P = {p: v for p, v in P.items() if not (p[1] < -46 or p[1] < -44 and p[0] > 5)}
        else:
            O = [(9, -34)]; D = set()
            while O:
                p = O.pop()
                if p in D or P.get(p) not in ('u', 'w', 's', 'g', 'l') or p[1] > -26 or p[0] < -1: continue
                D.add(p); O += [(p[0] + i, p[1] + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]
            P = {p: v for p, v in P.items() if p not in D and not (p[1] < -32 and p[0] > 0)}; P = {p: v for p, v in P.items() if v != 'k' or p[1] > -26 or p[0] < 0 or any(P.get((p[0] + i, p[1] + j), 'k') != 'k' for i in (-1, 0, 1) for j in (-1, 0, 1))}
        return Cell({(x * f - (f < 0), y): v for (x, y), v in P.items()}, q.glow)
    m.shown = shown; tick = m.tick
    def tick_(): m.arm -= 1; tick()
    m.tick = tick_; return m
def club_off(c, m):                                     # the club leaves the hand, turns over once and falls behind the ogre
    m.arm = 99; q = type(m).cell; s_, w_ = m.stunned, m.show; m.stunned, m.show = 0, 'wind'; P = {p: v for p, v in q(m).px.items() if p[1] < -46}; m.stunned, m.show = s_, w_; m.club = False; m.arm = 12; X = sum(x for x, _ in P) / len(P)
    c.pieces.append(Piece({(round(x - X), y + 57): v for (x, y), v in P.items()}, m.x + X, m.y - 3, 57, 1.5, .1, 1.5, .2, .16, rest=44, bounce=.25)); c.dead.append(c.pieces[-1])
def b_big(level):
    c = Land(ground='lawn'); h = Shearer(c, 26, 80, level); a = ogre(c, 86, 80)
    def go():
        cut = tuft(h, 1.6); keys.say('A BIG ONE LIFTS ITS CLUB'); yield from h.stand(10); a.arm = 34; yield from h.stand(3); keys.stick(1); yield from h.go(a.x - h.x - 38, run=True); keys.stick(); keys.say('OPEN ROUND THE ARM'); keys.press('light'); cradle(h, 9); yield from h.play(B('shears_shear', 0, 6, ang=-80, ang2=8, how='both', at=(4, -14), h2=(5, -8), go=-2)); keys.say('SHUT: THE CLUB IS OFF')
        def arm(g): club_off(c, g); slashmark(c, type('at', (), dict(x=g.x + 1, y=g.y, high=42, lift=0))(), 30, 11); snippets(c, g.x, g.y, 42, 7)
        yield from shut(h, a, arm, 1.5, lift=13, go=6); a.lean = .06; yield from h.stand(9); a.lean = 0; a.way = lambda: (h.x + 30, h.y); a.speed = .7; yield from h.stand(8); a.way = None; keys.say('IT COMES ON: ONCE MORE, WIDE'); keys.tap('light'); yield from pair(h, 1, a); yield from open_(h, a, 15, 0); yield from shut(h, a, cut); a.stunned = 60; keys.say('THEN ALL THE WAY THROUGH'); yield from charge(h, 2); yield from through(h, a, None, back=lookback(h, a, cut)); yield from h.stand(3); dies(a, 1.2 * h.f, 1.6); yield from h.stand(99)
    return c.film(go(), n=210)
_halves = halves
def halves(c, g, slope, slide, n, hot, rest, off): c.busy = max(c.busy, len(c.sc.frames) + n + rest + 7); _halves(c, g, slope, slide, n, hot, rest, off)
# ---- c: The Long Cut
class Slit:
    """one cut in the ground, from x, y along the way he looks: want px long, wide 0..1 how far it stands open; l 1 a mouth, 2 its sod rears up and runs, 3 its edges rolled back"""
    def __init__(s, h, x, y, ang=None, life=400): s.l, s.x, s.y, s.long, s.want, s.wide, s.open, s.seed, s.vert, s.f, s.end, s.t, s.c, s.ang, s.done = h.l, x, y, 0, 0, 0, 0, R.randrange(99), h.dir in ('up', 'down'), (h.f if h.dir in ('left', 'right') else -1 if h.dir == 'up' else 1), 999, 0, h.c, ang, False; fx(h.c, life, s.draw)
    def head(s, q=1): L = s.long * q; return (s.x + s.f * L, s.y + (math.sin(s.ang) * L * .7 if s.ang else 0)) if not s.vert else (s.x, s.y + s.f * L * .74)
    def draw(s, sc, k):
        if s.done: return
        s.t += 1; s.long += (s.want - s.long) * .5; s.wide += (s.open - s.wide) * .34; s.end -= 1; old = max(0, (14 - s.end) / 14)
        if s.end <= 0: s.done = True; return
        l, L = s.l, s.long; W = (7, 9, 9)[l - 1] * s.wide; px = {}; roll = {}; X, Y = lambda e, v: s.head(e / max(1, L))[0] + (v if s.vert else 0), lambda e, v: s.head(e / max(1, L))[1] + (0 if s.vert else v)
        for i in range(round(L * 1.3) + 1):
            e = i / 1.3; t = min(1, e / max(1, L)); j_ = (soft(int(e), 2, s.seed) - .5) * (2 + 2 * s.wide); w = W * (math.sin(math.pi * min(1, .06 + t * .94)) ** .6 if l == 1 else min(1, t * 14, (1 - t) * 9) if l == 3 else (1 - t) ** .8) * (1 - old)
            a, b = -w * .55 + j_ * .5, w * .45 + j_ * .5 + .6
            for v in range(math.floor(a), math.ceil(b) + 1): px[round(X(e, v)), round(Y(e, v))] = ('u' if v < a + 1.3 else 'w' if v < a + 1.5 + W * (.3 if not s.vert else 0) else 'k' if noise2(int(e / 2), v, 3) > .2 else 'n') if w > 2 else 'k'
            if w <= 2 and i % 7 < 5 and old < .5: px[round(X(e, b + 1)), round(Y(e, b + 1))] = 'w'
        if l == 2 and s.open: s.age = getattr(s, 'age', 0) + 1; s.rear(sc, L, W, X, Y, old, s.age)
        if l == 3 and s.wide > .12:                     # the turf torn up along both sides into pages, each folded back over its own root line: earth and pale roots above, a ragged tip outward
            r = random.Random(s.seed); e = 3; run = getattr(s, 'run', False)       # run: the long tear behind him, dense; else no two pages alike, with gaps
            while e < L - 6:
                n = r.randrange(7, 21) if run else r.choice((5, 8, 13, 19, 27))
                for sd in (-1, 1):
                    g = (r.uniform(3, 10.5) if run else r.choice((1.5, 4, 6, 9, 11)) * (.75 + n / 60)) * min(1, s.wide * 1.25) * (1 - old); lean = r.uniform(-.5, .5) * 5; base = W * (.55 if sd < 0 else .5) + .5; q0 = e + (3 if sd > 0 else 0)
                    for a in range(n):
                        top = g * (1 - abs(a / n * 2 - 1 + lean / 9) ** 1.6) + 1.5 * soft(a + e, 5, s.seed)
                        for v in range(math.ceil(top)): roll[round(X(q0 + a + lean * v / 8, sd * (base + v))), round(Y(q0 + a + lean * v / 8, sd * (base + v)))] = 'w' if v < 1 else 's' if run and v > 1 and (a * 3 + v) % 11 == 0 else s.c.rim if v >= top - 1.6 else 'w' if not run and soft(a * .6 + e, v * .35, s.seed) > .56 else 'u'
                e += n + (r.randrange(0, 3) if run else r.choice((0, 1, 4, 9)))
        sc.flat(Cell(px), 0, 0); roll and lay(sc, ink(roll), s.y - 6 if not s.vert else s.y - 40, 0)
    def rear(s, sc, L, W, X, Y, old, k):                # level 2: the sod over the cut rears up along its far edge and the crest runs away from him to the cut's end, stands there, falls back crooked
        if s.ang: return
        G = dict(grass='g', wheat='s', sand='o', beach='i', heath='n').get(s.c.place, 'g'); TOP = dict(grass='l', wheat='s', sand='s', beach='s', heath='p').get(s.c.place, 'l'); F = L * min(1, k / 8); fall = 1 if k < 14 else max(0, 1 - ((k - 14) / 6) ** 2); px, lie, hair = {}, {}, {}; top = 128 if not s.vert else 160; big = min(1.7, L / 50) ** .5
        if k == 20: [s.c.dust(X(L * q, 0), Y(L * q, 0) + 3, 2, 1) for q in (.55, .8)]; tear(s.c, X(L * .75, 0), Y(L * .75, 0), 2)
        for n in range((round(L * 1.5) + 1) * (1 + s.vert)):
            sd = 1 if n <= round(L * 1.5) else -1; a = (n % (round(L * 1.5) + 1)) / 1.5; g = F - a; amp = math.exp(-(g / (L * .42)) ** 2) if g >= 0 and not s.vert else max(0, min(1, 1 + g / 5)); amp = max(amp * fall, .16 + .12 * soft(a * .3, 6, s.seed) if g > 0 and k > 3 else 0) * min(1, (a + 1) / 5, (L - a + 1) / 4) * (1 - old)
            if amp < .05: continue
            an = math.radians(top * amp + 5 * math.sin(k * 1.8 + a * .2) * (amp > .4)); d_ = big * 15 * (.55 + .75 * soft(a * .33, 3, s.seed)) * min(1, .35 + amp); d_ *= .55 if (round(a) + s.seed) % 17 < 2 else 1; m = math.ceil(d_ * 1.6); below = math.degrees(an) > 40; sl = 9 * amp ** 2 * math.sin(an) * (not s.vert)
            for q in range(m + 1):
                t = q / m; v = sd * (-W * .5 + d_ * t * math.cos(an) * .7); p = (round(X(a + sl * t * t, v)), round(Y(a + sl * t * t, v) - d_ * t * math.sin(an) * .95))
                (px if below else lie)[p] = (G if t > .86 else 'u' if t > .62 or soft(a * .4, q * .5, s.seed + 2) > .63 else 'w') if below else (G if t > .8 else TOP)
            if below and round(a) % 3: hair[p[0] + round(a) % 2, p[1] - 1] = G; round(a) % 7 < 3 and hair.update({(p[0] + 1, p[1] - 2): G, (p[0] + 1, p[1] - 3): G})
        lie and sc.flat(Cell({**{(x, y + 1): 'w' for x, y in lie if (x * 5) % 7 < 5}, **lie}), 0, 0); z = s.y - 7 if not s.vert else s.y - 40
        if px: q = ink(px); lay(sc, {**{p: v for p, v in hair.items() if p not in px}, **{p: v for p, v in q.items() if p not in hair}}, z, 0)
LEN = ((16, 32, 48), (22, 44, 66), (28, 56, 84))
def sinks(c, g, S, by=6):                               # too heavy to be thrown: its feet go down into the cut, the edge hides them
    old = g.cell; g.sunk = 0
    def cell(): q = old(); d = round(g.sunk); return Cell({(x, y + d): v for (x, y), v in q.px.items() if y + d <= 1 + (x % 3 == 0)}, q.glow) if d else q
    g.cell = cell
    def go():
        for i in range(90):
            g.sunk = min(by, g.sunk + 1.5) if not S.done and S.end > 8 and not g.hidden and i < 80 else max(0, g.sunk - 1); g.lean = .1 * math.sin(i * .5) * (i < 30) + .09 * (g.sunk > 3); yield
        g.sunk = g.lean = 0
    c.go(go())
def tear(c, x, y, l, f=1): c.burst('dirt', x, y, 2, 3 + 2 * l, 1.6, -90, 180, lift=2, shape='chip', rest=20, glow=False)
def longcut(h):                                         # each half cut runs the slit on ahead of the blades; what stands on it is cut from below
    st = dict(s=None)
    def ext(k, pw=.8):
        if not st['s'] or st['s'].done: gx, gy = h.ground(12); st['s'] = Slit(h, gx, gy + 3)
        S = st['s']; S.want = LEN[h.l - 1][min(2, k // 2)] - (6 if k % 2 == 0 else 0)
        def go():
            for _ in range(4):
                x, y = S.head(); h.c.burst('spark', x, y, 2, 2, 1.6, 0 if h.f > 0 else 180, 60, life=7); tear(h.c, x, y, 0); yield
            for g in list(h.c.foes):
                if not g.hidden and (min(S.x, S.head()[0]) - 6 < g.x < max(S.x, S.head()[0]) + 8 and abs(g.y - S.y) < 10 if not S.vert else abs(g.x - S.x) < 12 and min(S.y, S.head()[1]) - 8 < g.y < max(S.y, S.head()[1]) + 8): g.hit(0, 0, 1.2, 16, scrap=False); slashmark(h.c, g, -80, 6 + h.l)
        h.c.go(go()); return S
    st['ext'] = ext; return st
def rip(h, S, stay=34):                                 # the snap: it tears open from him outwards
    c, l = h.c, h.l; S.open = 1; S.end = stay; c.busy = max(c.busy, len(c.sc.frames) + stay); S.want = (56, 78, 104)[l - 1] if S.want > 20 else S.want + 22; c.jolt = max(c.jolt, 2 + l)
    def go():
        for i in range(7):
            q = (i + .5) / 7; x, y = S.head(q); tear(c, x, y, l)
            for g in list(c.foes):
                if not g.hidden and abs(g.x - x) < 10 and abs(g.y - y) < 11 and not getattr(g, 'ripped', 0) == S.seed: g.ripped = S.seed; g.hit(.9 * S.f if not S.vert else 0, 2 * S.f if S.vert else (-1.1, 1.1)[i % 2] * (l == 3) + 1.5 * (l == 2), 3 + l * .4 if not S.vert else 2.2, 34, spin=(0, 9, 14)[l - 1], scrap=False); slashmark(c, g, -70, 11)
            yield
    c.go(go())
def csnap(h, foe, S, **k): keys.tap('light'); yield from snap(h, foe, lambda *_: None, **k)
def c_light(level):
    c = Land(); h = Shearer(c, 24, 62, level); a = Mob(c, 64, 62, 'crab'); b = Mob(c, 92, 63, 'grazer'); d = Mob(c, 166 + 4 * level, 62, 'crab')
    def go():
        keys.say('EACH SNIP RUNS THE CUT ON AHEAD'); yield from h.stand(12); q = longcut(h)
        for i in range(3): keys.tap('light'); yield from pair(h, i, a if i == 0 else None, lambda k, g: None); q['ext'](i * 2 + 1)
        yield from h.play(B('shears_cross', 3, 3, ang=24, ang2=40, at=(7, -7), h2=(4, -6))); keys.say(('THE SNAP TEARS IT OPEN', 'THE SNAP: THE SOD REARS UP AND RUNS', 'THE SNAP: ITS EDGES FOLD BACK')[level - 1]); keys.tap('light'); later(c, 10, lambda: rip(h, q['s'])); yield from snap(h, None); yield from h.stand(11); comes(d, h, 36, 4); yield from h.stand(5); dies(a); dies(b); yield from h.stand(5); yield from until(h, d, 40, 12)
        keys.press('light'); keys.say('HELD IT GLIDES, LIKE A TAILOR IN CLOTH'); yield from glide(h, d, (22, 24, 26)[level - 1]); keys.let('light'); yield from h.stand(13); dies(d, .8); yield from h.stand(26)
    return c.film(go(), n=210)
def glide(h, foe, n):                                   # held: half shut, he leans in and pushes, no snipping; the cut runs on through whatever stands there
    S = Slit(h, *(lambda p: (p[0], p[1] + 3))(h.ground(16))); h.calm = False; c = h.c; x0 = h.x; foe.way = None
    for k in range(n):
        h.act, h.i = 'run', k // 2 % 6; h.own, h.own2 = (8, -8), (8, -5); h.ang, h.ang2 = 2 + (k % 2) * 2, 26 - (k % 2) * 2; h.x += min(1.9, .4 + k * .2) * h.f; S.want = abs(h.x - S.x) + h.weapon.reach + 4
        x, y = S.head(); c.burst('spark', x, y, 1, 1 + h.l // 2, 1.5, 0 if h.f > 0 else 180, 50, life=7); k % 3 == 0 and tear(c, x, y, 0)
        if abs(x - foe.x) < 5 and not foe.stunned > 0: foe.hit(.4 * h.f, 0, 1, 40, scrap=False); slashmark(c, foe, -80, 8 + h.l)
        yield
    later(c, 7, lambda: rip(h, S)); yield from snap(h, foe if abs(foe.x - h.x) < 60 else None, lambda *_: None, wind=5)
def both(h, foe):                                       # the heavy: two cuts, one from either side, run together under it, and the piece between them jumps
    c = h.c; x, y = h.ground(10); X, Y = foe.x, foe.y + 2; P = []; L = abs(X - x) + 6
    for s in (-1, 1): q = Slit(h, x, y + 3 + s * (10 + h.l), -s * math.atan2(10 + h.l, L * .7)); q.want = L; P.append(q)
    def go():
        for _ in range(5): [tear(c, *q.head(), 0) for q in P]; yield
        c.jolt = 3 + h.l; foe.hidden or foe.hit(.6 * h.f, 0, 3 + h.l * .5, 34, spin=10, scrap=False); slashmark(c, foe, -70, 12); c.thud(X, Y, .5 + .2 * h.l); W_ = (18, 34, 58)[h.l - 1]; M = Slit(h, X - h.f * W_ * .5, Y + 1); M.long = M.want = W_; M.open = 1; M.end = 40; [tear(c, X + i * 7, Y, h.l) for i in (-1, 0, 1)]
        for q in P: q.open = .55 if h.l != 3 else .5; q.end = 36
    c.go(go())
def runcut(h, foe, back=True):                          # the charge: the run is the cut; it opens behind him
    x0, y0 = h.x, h.y; S = Slit(h, x0 + 6 * h.f, y0 + 3); S.run = True; f = h.f
    def lead():
        for _ in range(6): S.want = max(S.want, (h.x - x0) * f); yield
    h.c.go(lead()); yield from through(h, foe, back=lookback(h, foe, lambda q: rip_(h, S)) if back else None)
def rip_(h, S): S.f and rip(h, S, 34)
def c_heavy(level):
    c = Land(); h = Shearer(c, 30, 62, level); a = Mob(c, 80, 62, 'wolf'); b = Mob(c, 128, 62, 'crab')
    def go():
        keys.say('TAPPED: TWO CUTS MEET UNDER IT'); yield from h.stand(12); keys.tap('light'); q = longcut(h); yield from pair(h, 0); q['ext'](1); keys.tap('heavy'); later(c, 11, lambda: both(h, a)); q['s'].end = 14; yield from snap(h, None, wind=8, big=1.42, hold=6, clip='shears_shear'); yield from h.stand(12); dies(a, .8); yield from h.stand(12)
        comes(b, h, 44, 1); yield from h.stand(10); b.way = None; keys.say('HELD: THE RUN IS THE CUT'); yield from charge(h, level if level > 1 else 1); keys.say('IT OPENS BEHIND HIM'); yield from runcut(h, b); yield from h.stand(12); dies(b, .8 * h.f); yield from h.stand(99)
    return c.film(go(), n=210)
def c_big(level):
    c = Land(ground='wheat'); h = Shearer(c, 30, 64, level); a = Mob(c, 96, 64, 'banger')
    def go():
        keys.say('A BIG ONE: CUT ALONG UNDER ITS FEET'); yield from h.stand(12); q = longcut(h); keys.stick(1); yield from h.go(20); keys.stick()
        for i in range(3): keys.tap('light'); yield from pair(h, i, a if i == 0 else None, lambda k, g: None); q['ext'](i * 2 + 1)
        keys.tap('light'); keys.say('IT SINKS INTO THE CUT'); later(c, 10, lambda: rip(h, q['s'], 70)); yield from snap(h, a, lambda *_: None); sinks(c, a, q['s']); a.stunned = 90; yield from h.stand(10); keys.say('AND THE RUN, RIGHT THROUGH'); yield from charge(h, 2); yield from runcut(h, a); yield from h.stand(6); dies(a, -.6, 1.8); yield from h.stand(99)
    return c.film(go(), n=210)
# ---- the fights, and up and down
def a_fight(level):
    c = Land(ground='heath'); h = Shearer(c, 18, 64, level); a = Mob(c, 74, 64, 'wolf'); b = Mob(c, 140, 62, 'grazer'); g = Mob(c, 200, 64, 'ogre'); comes(b, h, 72, .5); comes(g, h, 118, .6)
    def go():
        on = peel(h); keys.say('ONE FLEECE'); keys.stick(1); yield from h.go(18, run=True); keys.stick()
        for i in range(3): keys.tap('light'); yield from pair(h, i, a, on)
        keys.tap('light'); yield from snap(h, a, on); b.way = None; keys.say('THE NEXT ONE HAS ITS FEET IN THE HIDE'); yield from h.stand(3); keys.tap('light'); yield from pair(h, 0, a, on); dies(a, 1.4, 1.1); keys.stick(1); yield from h.go(max(2, b.x - h.x - 32), run=True); keys.stick(); comes(g, h, 70, 2.4); keys.tap('heavy'); yield from snap(h, b, on, wind=6, big=1.42, hold=5); dies(b, 1.4, 1.1); comes(g, h, 40, 4.4); keys.say('A ROLL FROM THE BIG ONE'); keys.stick(-1); yield from h.roll(-max(16, h.x - 44), 11); keys.stick(); h.dir = 'right'; yield from until(h, g, 46)
        g.way = None; keys.say('AND THE WHOLE COAT OF THE BIG ONE'); c.soon = 14; yield from charge(h, 3, 5); coat(h, g); g.old_px = dict(type(g).cell(g).px); dragged(h, g, 1.15)
        def off(q): coat(h, q).update(wantp=1, p=1, bare=70, want=0, long=0)
        def back(q): c.flash = 2; later(c, 6, lambda: dies(q, .8 * h.f, 1.3))
        yield from through(h, g, off, past=14, back=lookback(h, g, back)); yield from h.stand(99)
    return c.film(go(), n=230)
def b_fight(level):
    c = Land(ground='beach'); h = Shearer(c, 24, 66, level); a = Mob(c, 82, 66, 'crab'); b = Mob(c, 160, 66, 'wolf'); g = Mob(c, 196, 66, 'tripod'); comes(g, h, 120, 1)
    def go():
        on = tuft(h, 1.2); keys.say('OPEN, SHUT'); keys.stick(1); yield from h.go(20, run=True); keys.stick(); keys.tap('light'); yield from pair(h, 0, a); keys.say('OPEN, IT IS BETWEEN THEM'); yield from open_(h, a, 14, .6); yield from shut(h, a, on); dies(a, 1)
        comes(b, h, 24, 2.8); yield from h.stand(8); keys.say('A MISS, AND A BITE TAKEN'); h.dir = 'left'; keys.tap('light'); yield from pair(h, 0, None, hit=False); h.dir = 'right'; b.show = 'hit'; yield from h.hurt(); b.show = None; b.way = None; keys.say('SHUT ON IT, TWICE'); yield from open_(h, b, 12, .4); yield from shut(h, b, on, 1.45); yield from again3(h, b, on); dies(b, 1); comes(g, h, 44, 4); keys.stick(-1); yield from h.go(-max(2, h.x - 46), run=True); keys.stick(); h.dir = 'right'; yield from until(h, g, 48); g.way = None
        keys.say('AND THROUGH THE BIG ONE'); yield from charge(h, 3, 4)
        def back(q): on(q); dies(q, .5 * h.f, 1.9)
        yield from through(h, g, None, past=14, back=lookback(h, g, back)); yield from h.stand(99)
    return c.film(go(), n=230)
def c_fight(level):
    c = Land(ground='sand'); h = Shearer(c, 24, 64, level); a = Mob(c, 86, 64, 'crab'); b = Mob(c, 112, 66, 'grazer'); d = Mob(c, 184, 64, 'imp'); g = Mob(c, 194, 64, 'banger')
    def go():
        keys.say('THE LONG CUT'); keys.stick(1); yield from h.go(17, run=True); keys.stick(); q = longcut(h)
        for i in (0, 1): keys.tap('light'); yield from pair(h, i, a if i == 0 else None, lambda k, g: None); q['ext'](i * 4 + 1)
        keys.tap('light'); keys.say('THE SNAP TEARS THE GROUND OPEN'); later(c, 10, lambda: rip(h, q['s'], 40)); yield from snap(h, None, tail=3); dies(a); dies(b); comes(d, h, 46, 2.6); keys.stick(-1); yield from h.roll(-22, 10); keys.stick(); h.dir = 'right'; yield from until(h, d, 48); d.way = None; keys.tap('heavy'); keys.say('TWO CUTS MEET UNDER IT'); later(c, 7, lambda: both(h, d)); yield from snap(h, None, wind=4, big=1.42, hold=6, clip='shears_shear'); dies(d, .8); comes(g, h, 44, 2.6); yield from until(h, g, 48); g.way = None
        keys.say('THE RUN OPENS THE GROUND'); yield from charge(h, 3, 4); S0 = [None]
        def back(q): rip(h, S0[0], 26); dies(q, .5 * h.f, 1.9)
        S0[0] = S = Slit(h, h.x + 6, h.y + 3); S.run = True; x0 = h.x
        def lead():
            for _ in range(6): S.want = max(S.want, h.x - x0); yield
        c.go(lead()); yield from through(h, g, past=14, back=lookback(h, g, back)); yield from h.stand(99)
    return c.film(go(), n=230)
def updown(s):
    def film(level):
        c = Land(); h = Shearer(c, 88, 76, level, dir='up'); a = Mob(c, 88, 47, 'crab'); b = Mob(c, 88, 84, 'crab'); b.hidden = True
        def chain(foe, m=3):
            on = peel(h) if s == 'a' else None; q = longcut(h) if s == 'c' else None
            if s == 'b':
                for i in range(m): keys.tap('light'); yield from pair(h, i, foe)
                keys.press('light'); h.l == 2 and cradle(h, 20); yield from h.play(B('shears_shear', 0, 4, ang=-54, ang2=54, how='out', at=(-7, -9), h2=(7, -9)), B('shears_shear', 0, 7, ang=-46, ang2=46, at=(-7, -9), h2=(7, -9))); yield from shut(h, foe, tuft(h)); return
            for i in range(m): keys.tap('light'); yield from pair(h, i, foe, on or (lambda k, g: None)); q and q['ext'](i * 2 + 1)
            keys.tap('light'); q and later(c, 10, lambda: rip(h, q['s'], 40 - getattr(c, 'soon', 0))); yield from snap(h, foe, on or (lambda *_: None))
        def go():
            keys.say('LOOKING UP'); yield from h.stand(5, 'up'); yield from chain(a, 2); yield from h.stand(3); dies(a); keys.stick(0, -1); yield from h.go(0, 44 - h.y, run=True); keys.stick(); b.hidden = False; b.y = 77; keys.say('LOOKING DOWN'); yield from h.stand(4, 'down'); c.soon = 22; yield from chain(b, 1); yield from h.stand(2); dies(b); yield from h.stand(60)
        return c.film(go(), n=150)
    film.__name__ = f'{s}_updown'; return film
for f in (a_heavy, a_big, a_fight, updown('a'), b_light, b_heavy, b_big, b_fight, updown('b'), c_light, c_heavy, c_big, c_fight, updown('c')): SCENES[f.__name__] = f
LEVELS.update(a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,), a_updown=(2,), b_updown=(2,), c_updown=(2,))
