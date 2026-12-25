# nervefx_moves.py: the Nerve's effects (cord.py flare, scorch, lash, Fleck, the charge on a foe) as fixed phases, a picture a phase, round the px where they happen. facing right only, left mirrors.
# <name>_<k>: k 0 up, 1 up ahead, 2 ahead, 3 down ahead, 4 down. scorch, comb, drag lie flat on the turf; the rest over him and foes
from game import *
import cord, random
from cord import noise2, ink
class _N: pass
def stub(): c = _N(); c.t = 0; c.jolt = 0; c.each = []; c.me = _N(); c.me.cord = _N(); c.me.cord.flecks = [0] * 99; c.me.cord.marks = []; return c
class Take:
    def __init__(s): s.px = {}
    def put(s, c, x, y, lift=0, **k): s.px.update({(a + round(x), b + round(y) - round(lift)): v for (a, b), v in c.px.items()})
def shot(make, seed, ticks=2):                       # what one of cord.py's own effects draws, frame by frame, till nothing is left
    random.seed(seed); c = stub(); make(c); out = []
    for t in range(40):
        s = Take(); [d(s, t) for d in c.each]
        if len(s.px) < 5 and out: break      # the last loose px are nothing
        if s.px: out.append(Frame({'fx': s.px}, ticks))
    return out
ANG = (-90, -45, 0, 45, 90); F = {}
for j, a in enumerate('abc'): F['jerk_' + a] = lambda l, j=j: shot(lambda c: cord.flare(c, 0, 0, 0, l, None, .42), 11 + j)
for k, a in enumerate(ANG):
    F[f'join_{k}'] = lambda l, k=k, a=a: shot(lambda c: cord.flare(c, 0, 0, 0, l, a, .6), 21 + k)
    F[f'tear_{k}'] = lambda l, k=k, a=a: shot(lambda c: cord.flare(c, 0, 0, 0, l, a, .75), 31 + k)
    if k % 2 == 0: F[f'crack_{k}'] = lambda l, k=k, a=a: shot(lambda c: cord.flare(c, 0, 0, 0, l, a, .5), 41 + k)
for n, w, z, m, s_ in (('knit', None, .85, 5, 51), ('clash', None, .7, 4, 52), ('burst', None, .9, 5, 53), ('cross', 0, 1.1, 5, 54)): F[n] = lambda l, w=w, z=z, m=m, s_=s_: shot(lambda c: cord.flare(c, 0, 0, 0, l, w, z, n=m), s_)
F['flick'] = lambda l: shot(lambda c: cord.lash(c, 0, 0, -3, l, -80, 13, 3.6, 8), 61)
def scorch(size, seed):                              # whole, then dull, then eaten px by px; ticks for a life of 88 (44 frames): shorter lives play it faster
    def fn(l):
        random.seed(seed); c = stub(); cord.scorch(c, 0, 0, l, size); px = c.me.cord.marks[0][0]; out = [Frame({'fx': px}, 35)]
        for i in range(12): k = .4 + .6 * (i + .5) / 12; q = {p: v if k < .5 else 'g' for p, v in px.items() if noise2(p[0], p[1], 7) > (k - .4) * 1.8}; q and out.append(Frame({'fx': q}, 4))
        return out
    return fn
for a, z in zip('abc', (.55, .8, .95)): F['scorch_' + a] = scorch(z, 71 + ord(a))
def fade(px, life, seed): return lambda l: [Frame({'fx': {p: 'g' for p in px}}, round(life * 1.1))] + [Frame({'fx': q}, round(life * .3)) for k in (.62, .77, .9) for q in [{p: 'g' for p in px if noise2(p[0], p[1], seed) > (k - .4) * 1.8}] if q]
F['comb'] = fade(((0, 0), (1, 0), (0, 1)), 26, 1); F['drag'] = fade([(p, q) for p in range(-3, 4) for q in (0, 1)], 34, 3)
def charge(n, big):                                  # forks of lightning over a foe that holds n of it, round the middle of its top; each third picture is none: here it stands as a pause of the one before
    def fn(l):
        out = []
        for e in range(8):
            px = {}
            for j in range(n):
                f = e + j * 5; a = -math.pi * (.12 + .76 * ((j + .25 + .5 * noise2(f, j, 1)) / n)); r = 8 + 5 * big; x, y = math.cos(a) * r, math.sin(a) * r * .8
                for k in range(9): b = a + (.95 if (k // 3 + f) % 2 else -.95); x += math.cos(b); y += math.sin(b); px[round(x), round(y)] = 'W' if k < 6 else 'y'; k < 5 and px.__setitem__((round(x) + 1, round(y)), 'y')
            out += [Frame({'fx': ink(px)}, 4), Frame({}, 2)]
        return out
    return fn
for n in (1, 2, 3): F[f'charge{n}'] = charge(n, 0); F[f'chargeb{n}'] = charge(n, 1)
def fleck(j):                                        # the light that falls off it, without its way: 1 a drop, then its splat; 2 a spark, a new shape each 4 frames; 3 a hair that grows and goes out
    def fn(l):
        random.seed(81 + j); f = cord.Fleck(stub(), l, 0, 0, 5, 0, 0); f.life = (24, 11, 26)[l - 1]; out = []
        for t in ((1, 20) if l == 1 else range(0, 12, 1) if l == 2 else range(1, 26, 2)):
            f.t = t; f.up = 0 if l == 1 and t > 9 else 5; l == 2 and t % 4 == 0 and setattr(f, 's', random.uniform(0, 6.28)); s = Take(); f.draw(s); out.append(Frame({'fx': {(x, y + round(f.up)): v for (x, y), v in s.px.items()}}, 18 if l == 1 else 2 if l == 2 else 4))
        return out
    return fn
for j, a in enumerate('abc'): F['fleck_' + a] = fleck(j)
F['plug'] = lambda l: [Frame({'fx': ink({(a, b): 'W' if abs(a) + abs(b) == 0 or hot else 'i' if a + b < 1 else 'p' for a in range(-2, 3) for b in range(-2, 2) if abs(a) + abs(b) < 3})}, 2) for hot in (0, 1)]      # the knot where the nerve goes into a foe's back: at rest, with the pulse in it
NAMES = tuple(F); ONLY = {n: ('right',) for n in NAMES}
def moves(name, f, level): return F[name](level)
