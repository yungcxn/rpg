# mantisfx_moves.py: what the Mantis leaves in the world, for game.py. a move is one thing in one size, its frames are its phases; origin: the ground under it (mark hole or cut of mantis_moves).
# a hole: <kind>_in, <kind> (its round while it waits), <kind>_warn (the last 8 frames before it shuts), <kind>_g1.. (held heavy: swollen by stage; the last one also when a foe searches in it), <kind>_shut
# (it slams on the first frame of its white seam). kinds: a, b, c by the blow that cut them (light1, light2, light3; the held ones a, b, a), big the heavy's, slit and rift the leap's own (level 2),
# x.. the second one that tears crosswise (level 3). facings share them, left mirrors. the noise inside runs in a ring, so that every round closes; else the px are mantis.py's Hole, Long, Round, Double, mark, bite, chip
from game import *
import mantis as M, mantis_moves as MM
from mantis import noise2, ink, alien, ACC, SMEAR, CHIP
TAU = math.tau; ROUND = 16
KIND = {1: dict(a=(66, 1, 9), b=(-72, 1, 26), big=(82, 2, 14.4)), 2: dict(a=(66, 1, 7), b=(-72, 1, 26), c=(88, 1.15, 7), big=(82, 2.1, 18), slit=(90, 1.3, 15), rift=(90, 2, 17)),      # degrees, size, height of its middle
    3: dict(a=(66, 1, 7), b=(-72, 1, 26), c=(88, 1.15, 7), big=(82, 2, 23), xa=(156, .8, 7), xb=(18, .8, 26), xc=(178, .92, 7), xbig=(172, 1.6, 23), ring=(66, .95, 15))}
SWELL = {1: (.9,), 2: (.46, .92), 3: (.34, .68, 1.02)}; SEED = 41
def ringed(a, b, n, seed):                           # soft noise that repeats after n cells along a
    a, b = a / 3, b / 3; i, j = math.floor(a), math.floor(b); u, v = a - i, b - j; q = lambda i, j: noise2(i % n, j, seed); return lerp(lerp(q(i, j), q(i + 1, j), u), lerp(q(i, j + 1), q(i + 1, j + 1), u), v)
def hole(l, kind, t=0, g=1, k=None, swell=0, warn=False):
    """t frame of its round, g how far it is open, k None or the frame since it began to shut (3.. the seam and the blow out of it)"""
    ang, size, up = KIND[l][kind]; big = kind in ('big', 'rift'); L, W = (10, 12, 16)[l - 1] * size, (3.2, 4, 5)[l - 1] * size * (1.5 if kind == 'big' else 1)
    if kind == 'rift': L, W = 24, 13
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); px = {}; flat = {}
    if k is None or k < 3:
        w = W * g * (1 + .12 * math.sin(t * TAU / 8)) * (1 + swell) * ((1.3, .9, .4)[k] if k is not None else 1); H = L * (.7 + .3 * g) * (1 + swell * .5); R = math.ceil(H) + 3
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                p, q = x * u + y * v, -x * v + y * u; e = 1 - (abs(p) / H) ** 1.7 if abs(p) < H else 0
                if e <= 0: continue
                h = abs(q) / max(.3, w * e ** .8 * (.72 + .6 * soft(round(p) + 40, SEED + (q > 0) * 9 + t // 4 % 4 * 3, SEED)))
                if h > 1: continue
                deep = ringed(p * .9 + 30 - t * 12 / ROUND * (1 if p > 0 else -1), q * 1.4 + 20, 4, SEED)
                px[x, y] = (('W' if warn or k is not None or l > 1 and p * (t % 8 - 3.5) > 0 else ACC[l - 1]) if q < 0 else (ACC[l - 1] if l < 3 else 'e')) if h > .74 or w * e < 1.4 else ('n' if l == 1 else 'b' if l == 2 else 'p') if deep > .66 else 'n' if deep > .52 and l > 1 else 'k'
        px = {**{(x + a, y + b): ('u', 'n', 'p')[l - 1] for x, y in px for a, b in alien.N4}, **px}
        if k is None: flat = {(x, y + 1): 'g' for x in range(-round(L), round(L) + 1) for y in range(-2, 3) if (x / L) ** 2 + (y / 2.4) ** 2 < 1 and soft(x + SEED, y, 3) > .35}
    else:
        j = min(6, k - 3); H = L * (1.35, 1.5, 1.3, 1, .8, .6, .4)[j]
        for i in range(-round(H * 2), round(H * 2) + 1):
            p = i / 2; m = 1 - abs(p) / H; w = m * (2.4, 1.6, 1, .6, .3, 0, 0)[j] * size; q = -w
            while q <= w: px[round(p * u - q * v), round(p * v + q * u)] = 'W' if j < 3 else ACC[l - 1]; q += .5
            far = (4, 9, 13, 16, 18, 19, 20)[j] * (.6 + .18 * l) * size; Z = H * .75
            if abs(p) < Z:
                z = 1 - (p / Z) ** 2; th = (2.6, 3, 2.4, 1.6, 1, .5, .2)[j] * z
                for sd in (-1, 1):
                    jag = {1: 0, 2: 2.4 * abs(round(p) % 6 - 3) / 3, 3: 4 * (soft(round(p) + 20, sd + 5, SEED) - .5)}[l]; o = far * (.45 + .55 * z) + jag; q = 0
                    while q <= th:
                        if j < 2 or soft(round(p) + sd * 7, j + round(q), SEED) > j * .15: px[round(p * u - sd * (o - q) * v), round(p * v + sd * (o - q) * u)] = SMEAR[l - 1][0 if q < th * .45 and j < 3 else 1]
                        q += .5
        px = ink(px) if j < 5 and l < 3 else {**{(x + a, y + b): 'p' for x, y in px for a, b in alien.N4}, **px} if l == 3 and j < 5 else px
    out = {(x, round(y - up)): e for (x, y), e in px.items() if M.low(x, y - up, SEED)}; return Frame({n: q for n, q in (('ushade', flat), ('', out)) if q})
def shut(l, kind, swell=0): R = [hole(l, kind, 0, 1, k, swell) for k in range(1, 10)]; R[2].hit = 'slam'; return R
def cut_at(f, me_y):                                 # px of the lying cut in his way: ahead is right, down or up
    return (lambda x, y: (x, y)) if f == 'right' else (lambda x, y: (y - me_y, x)) if f == 'down' else (lambda x, y: (y - me_y, -x))
class Doll:                                          # as much of him as Long and Round ask for
    f = 1; seam = None; done = None
    def __init__(s, c, l): s.c, s.level, s.x, s.y = c, l, 0, 0
def recorded(l, what, n, each):                      # Long or Round by itself, a frame a step
    random.seed(7); c = Tape(); d = Doll(c, l); d.solid = True; c.me = d; o = what(d); o.seed = SEED; out = []
    for i in range(n):
        each(o, i); c.recs = []; c.who = o; c.t += 1; o.draw(c, c.t); out.append([r for r in c.recs if not isinstance(r.who, str)])
    return out
def long_(l, f):                                     # his way through them: grows 5 frames, sings 9, opens 9, claps
    far = MM.LONG_[l - 1]
    def each(o, i):
        if i < 5: o.x1 = far * ((i + 1) / 5) ** .85 - (8, 17)[l - 1]
        if i == 14: o.open = 0
        if i == 23: o.k = 0
    D = Doll; R = recorded(l, lambda d: M.Long(d, 10, l), 32, each); turn = cut_at(f, -12); F = []
    for i, r in enumerate(R):
        L = {}
        for q in r:
            if q.flat: continue
            px = q.px if f == 'right' else {turn(x, y): c for (x, y), c in q.px.items()}
            if f != 'right': px = {(x, y - 12): c for (x, y), c in px.items()}      # it hangs as high as at the side
            L.setdefault('uback' if q.z < 0 else '', {}).update(px)
        F.append(Frame({n: q for n, q in L.items() if q})); F[-1].hit = 'clap' if i == 25 else ''
    return F
def round_(f):                                       # level 3: the ring; it starts where his blades start
    def go(o, i): o.k = min(1, (i + 1) / 4); o.s_ = 0
    turn = dict(right=0, down=90, up=-90)[f]; R = recorded(3, lambda d: M.Round(d, [], 0), 23, go); F = []
    for i, r in enumerate(R):
        L = {}
        for q in r:
            if q.flat: continue
            px = q.px
            L.setdefault('uback' if q.z < 0 else '', {}).update(px)
        if i < 4 and turn:                           # its first way round, from behind his other shoulder
            k = (i + 1) / 4; ring = {}
            for j in range(round(720 * k)): a = math.radians(200 + turn - j / 2); ring[round(math.cos(a) * 44 + 4), round(math.sin(a) * 14)] = 'W' if i % 3 else 'e'
            L = {'uback': {q: c for q, c in ring.items() if q[1] <= 0}, '': {q: c for q, c in ring.items() if q[1] > 0}}; L = {n: {**{(x + a, y + b): 'p' for x, y in px for a, b in alien.N4}, **px} for n, px in L.items()}
        F.append(Frame({n: q for n, q in L.items() if q})); F[-1].hit = 'clap' if i == 15 else ''
    return F
def shape(f):                                        # level 3: his own shape in the hole, black as the hole: 6 frames in, a round of 16, 3 out
    q = MM.moves('idle', f, 3)[0].L['']; lo = max(y for _, y in q); S = {(x, y - lo) for x, y in q}; edge = {(x, y) for x, y in S if any((x + a, y + b) not in S for a, b in alien.N4)}; F = []
    for t in range(6 + ROUND + 3):
        k = M.ease(min(1, (t + 1) / 6)) * (1, .7, .35, .12)[max(0, t - 5 - ROUND)]; out = {}
        for x in range(-60, 61):
            for y in range(min(y for _, y in S), 1):
                p = (round(x / k + math.sin(y * .5 + t * TAU * 2 / ROUND) * .5), y)
                if p in S: d = ringed(y + 72 - t * 9 / ROUND, x + 60, 3 * 9, 5); out[x, y] = ('W' if (x * 2 + y + t * 46 / ROUND) % 23 < 8 else 'e') if p in edge else 'p' if d > .68 else 'n' if d > .56 else 'k'
        F.append(Frame({'': {**{(x + a, y + b): 'p' for x, y in out for a, b in alien.N4}, **out}}))
    return F
def mark(l, n, deg):                                 # torn turf under a slam or a cut: 40 frames, a picture for each that differs
    c = Tape(); random.seed(5); c.me = Doll(c, l); M.mark(c, 0, 0, l, deg, n); out = []
    for i in range(0, 40, 2): c.recs = []; c.who = 0; c.each[-1](c, c.t + i); out.append(Frame({'': dict(c.recs[-1].px)} if c.recs and c.recs[-1].px else {}, 4))
    while out and not out[-1].L: out.pop()
    return out
def bite(l, ang, size):                              # a blow that lands, round the foe's middle, 11 px over its feet
    random.seed(4); c = Tape(); c.me = Doll(c, l); c.f = 1; f = Doll(c, l); f.high, f.lift = 10, 0; M.bite(c, f, ang, l, size); fn = c.each[1]; out = []
    for i in range((5, 6, 7)[l - 1]): c.recs = []; c.who = 0; fn(c, c.t + i); out.append(Frame({'': dict(c.recs[-1].px)} if c.recs else {}))
    return out
TURNS = 8
def chip(kind):                                      # what flies: 8 ways it can lie (husk, glass, blade), or its life (ripple, mote), or the few it has
    b = dict(k=kind, s=0, t=0, vx=1, vu=0, life=24); C = CHIP[kind]; T = 1e-4
    if kind == 'husk': P_ = [C({**b, 's': i * TAU / TURNS}, q, 1) for q in (.2, .7) for i in range(TURNS)]
    elif kind == 'glass': P_ = [C({**b, 's': i * math.pi / TURNS, 't': 0}, q, 1) for q in (.2, .8) for i in range(TURNS)]
    elif kind == 'blade': P_ = [C({**b, 'vx': math.cos(i * TAU / TURNS), 'vu': -math.sin(i * TAU / TURNS), 's': 0}, .2, 0) for i in range(TURNS)]
    elif kind in ('ripple', 'mote'): P_ = [C({**b, 't': i * 2}, i / 13, 0) for i in range(13)]
    elif kind == 'tooth': P_ = [C({**b, 't': i * 3}, .2, 0) for i in range(4)] + [C(b, .9, 0)]
    else: P_ = [C({**b, 't': i * 3}, .2, 0) for i in range(2 if kind == 'bit' else 1)]
    return [Frame({'': p}, 2) for p in P_ if p]
KINDS = ('a', 'b', 'c', 'big', 'slit', 'rift', 'xa', 'xb', 'xc', 'xbig', 'ring'); PARTS = ('_in', '', '_warn', '_g1', '_g2', '_g3', '_shut', '_g1shut', '_g2shut', '_g3shut')
HOLES = tuple(k + p for k in KINDS for p in PARTS); CHIPS = tuple('c_' + k for k in CHIP); MARKS = dict(m_a=(None, 0), m_big=(None, 0), m_cut=(12, 24)); BITES = dict(bite_down=(40, 1), bite_up=(-70, 1), bite_flat=(0, 1), bite_stand=(90, 1), bite_hard=(90, 1.25))
NAMES = (*HOLES, 'cut', 'shape', *MARKS, *BITES, *CHIPS); ONLY = {n: ('right',) for n in NAMES if n not in ('cut', 'shape')}
def moves(name, f, l): return MM.quartered(made(name, f, l))
def made(name, f, l):
    if name in HOLES:
        kind, _, p = name.partition('_'); p = p and '_' + p
        if kind not in KIND[l]: return []
        sw = SWELL[l]; own = kind in ('a', 'b', 'c'); st = -.62 if kind == 'slit' else 0
        if kind == 'ring': return shut(l, kind)[2:] if p == '_shut' else []
        if kind[0] == 'x': return [hole(l, kind, i, min(1, .35 + .3 * (i + 1))) for i in range(6)] if p == '_in' else shut(l, kind) if p == '_shut' else []
        if p == '_in': return [hole(l, kind, i, min(1, .35 + .3 * (i + 1)), swell=st * (i + 1) / 2) for i in range(2)] if kind != 'rift' else [hole(l, kind, i, 1, swell=-.62 + .32 * (i + 1) / 2) for i in range(2)]
        if p == '': return [hole(l, kind, i, swell=st or -.3 * (kind == 'rift')) for i in range(ROUND)] if kind != 'big' else [hole(l, kind, i, swell=0) for i in range(ROUND)]
        if p == '_warn': return [hole(l, kind, i, warn=True) for i in range(8)] if own or kind == 'big' and l == 1 else []
        if p == '_shut': return shut(l, kind)
        i = int(p[2]) - 1
        if not own or i >= len(sw): return []
        return shut(l, kind, sw[i])[:2] if p.endswith('shut') else [hole(l, kind, 2 * q, swell=sw[i], warn=True) for q in range(8)]
    if name == 'cut': return round_(f) if l == 3 else long_(l, f)
    if name == 'shape': return shape(f) if l == 3 else []
    if name in MARKS: n, d = MARKS[name]; L = (10, 12, 16)[l - 1]; return mark(l, n or round(L * (.9 if name == 'm_a' else 1.8)), d)
    if name in BITES: return bite(l, *BITES[name])
    own = {1: ('husk',), 2: ('tooth', 'ripple'), 3: ('glass', 'mote')}[l]; k = name[2:]; return chip(k) if k in own or k in ('blade', 'clod', 'bit') else []
