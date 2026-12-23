# draw.py: the mecha's whole frames from three sides, out of one rig; the stand facing right is the pick px for px
# blades: a upper front, c upper back, b lower front, d lower back. up1..up4: so many blades raised, so many cuts come;
# cut4..cut1: the raised one strikes, the rest stay up, so the fan counts down
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open4
from open4 import STEEL, IRON, RED, GOLD, plate, mleg
HOT = ('o', 's', 'W')
def blade(p, x, y, t, l=22): return open4.katana(p, x, y, t, l)
def tail(p, *pts): return p.limb(('k', 'w', 'r'), *pts)
FACE = '''
..nbbby..
.nbbyyyW.
nbbkkyWWW
nbkrskWkk
nbbkkyWsk
.nbyyyyyW
.kkkkkkkk
.nyWyWyWk
..kkkkkk.
...nbyy..'''
FRONT = '''
...nbbyb...
..nbbyyyb..
.nbbyyyyWb.
.nbbbyyyyb.
.kkkbyybkkk
.kkrkbbkrkk
.nbkskkskbb
..nbbyyyb..
..kkkkkkk..
..WyWyWyW..
...kkkkk...
...nbybn...'''
BACK = '''
...nbbbn...
..nbbbbbn..
.nbbkwkbbn.
nbbkwrwkbbn
nbbkwrwkbbn
nnbkwrwkbnn
.nbbkwkbbn.
.nnbbbbbnn.
..nnkkknn..
...nnnnn...'''
LENS = {'r': 'W', 's': 'W'}
# --- facing right: arms as (elbow x y, hand x y, turn)
STAND = dict(a=(9, -29, 14, -27, -50), b=(11, -16, 17, -12, 8), c=(-11, -29, -14, -34, -118), d=(-9, -13, 0, -10, 18))
LOW = dict(a=(9, -19, 14, -15, 34), b=(11, -15, 16, -10, 12), c=(-11, -23, -15, -17, 152), d=(-9, -13, -5, -8, 160))
HIGH = dict(a=(9, -31, 11, -37, -76), b=(12, -24, 17, -29, -38), c=(-9, -31, -9, -38, -108), d=(-13, -23, -18, -27, -146))
HIT = dict(a=(13, -23, 21, -21, 6), b=(12, -19, 19, -16, 30), c=(5, -29, 15, -25, 26), d=(3, -12, 14, -9, -14))
def side(arms, legs=((3, 12, 11), (-3, -12, -13)), dx=0, dy=0, hair=((0, -33, 2), (-8, -36, 2.2), (-15, -29, 1.8), (-18, -20, .8)), face=(0, 0), lens=False, open_=0, order='abLcd'):
    p = P(); m = lambda x, y: (x + dx, y + dy)
    def arm(k):
        ex, ey, hx, hy, t = arms[k]; e, h = m(ex, ey), m(hx, hy)
        if k == 'a': blade(p, *h, t); p.limb(IRON, (*m(3, -24), 2), (*e, 1.8), (*h, 1.6))
        elif k == 'b': blade(p, *h, t); p.limb(IRON, (*m(4, -19), 2), (*e, 1.8), (*h, 1.6))
        elif k == 'c': p.limb(IRON, (*m(-3, -24), 2.4), (*e, 2), (*h, 1.8)); blade(p, h[0], h[1] - 1, t)
        else: p.limb(IRON, (*m(-4, -18), 2.4), (*e, 2), (*h, 1.8)); blade(p, h[0] + 1, h[1], t, 24)
    for k in order:
        if k != 'L': arm(k); continue
        for hip, knee, foot in legs: leg(p, hip + dx, knee, foot, dy)
        if open_: glow(p, *m(-7, -22), open_)
        p.solid(ell(*m(0, -19), 8, 7), *STEEL, d=2); plate(p, *m(0, -14), 15, 3, 2, IRON); x, y = m(2, -19)
        p.solid(ell(x, y, 2.6, 2.6), *(HOT if open_ else RED)); p.dots('s', (x - 1, y - 1), (x, y - 1), (x - 1, y))
        if open_: fins(p, *m(-6, -22), open_)
        tail(p, *[(x + dx + face[0], y + dy + face[1], r) for x, y, r in hair]); p.art(FACE, face[0] + dx, -35 + face[1] + dy, table=LENS if lens else {})
    return p
def leg(p, hip, knee, foot, dy=0):              # mleg with a hip that sinks
    if not dy: return mleg(p, hip, knee, foot)
    p.limb(IRON, (hip, -14 + dy, 3), (knee, -9 + dy * .5, 2.4), (foot, -3, 2)); p.solid(ell(knee, -9 + dy * .5, 3, 3), *RED)
    p.shape(STEEL, (foot - 3, -7), (foot + 2, -7), (foot + 3, -2), (foot - 3, -2)); return p.shape(IRON, (foot - 4, -3), (foot + 3, -3), (foot + 6, 1), (foot - 4, 1))
def glow(p, x, y, n): p.solid(ell(x - 2, y + 1, 6, 7), 'r', 'o', 's', d=2); return p.mark(ell(x - 3, y, 2.4, 3.4), 'W')
def fins(p, x, y, n):                           # the back stands open: three plates up, the fire between them
    for i, (a, l) in enumerate(((166, 11), (-162, 13), (-128, 13))): p.shape(STEEL, (1, -1.8), (l, -2.6), (l + 2, 0), (l, 1.6), (1, 1.6), at=((x - 5, x - 3, x + 1)[i], (y + 8, y - 2, y - 6)[i]), turn=a)
    return p
def fan(n, hit=None, src=None):                 # the first n blades up, the rest low; hit: that one strikes
    hi, lo, st = src or (HIGH, LOW, HIT); a = {k: hi[k] if i < n else lo[k] for i, k in enumerate('acbd')}
    if hit is not None: a['acbd'[hit]] = st['acbd'[hit]]
    return a
# --- facing down and up: the body is even, blades a b on the right, c d on the left
D_STAND = dict(a=(13, -28, 16, -32, -58), c=(-13, -28, -16, -32, -122), b=(13, -15, 17, -11, 38), d=(-13, -15, -17, -11, 142))
D_LOW = dict(a=(14, -21, 19, -17, 20), c=(-14, -21, -19, -17, 160), b=(11, -13, 14, -8, 48), d=(-11, -13, -14, -8, 132))
D_HIGH = dict(a=(11, -30, 11, -37, -72), c=(-11, -30, -11, -37, -108), b=(15, -22, 19, -27, -34), d=(-15, -22, -19, -27, -146))
D_HIT = dict(a=(10, -19, 5, -12, 98), c=(-10, -19, -5, -12, 80), b=(11, -15, 7, -8, 128), d=(-11, -15, -7, -8, 52))
U_HIT = dict(a=(9, -30, 5, -36, -98), c=(-9, -30, -5, -36, -82), b=(12, -25, 9, -32, -128), d=(-12, -25, -9, -32, -52))
CHEST = ((-9, -27), (9, -27), (10, -22), (6, -14), (-6, -14), (-10, -22))
def front(arms, up=False, legs=(11, 11), dy=0, lens=False, open_=0, head=0, sway=0, hit=None):
    p = P(); g = lambda q: (q[0], q[1] + dy)
    def arm(k):
        ex, ey, hx, hy, t = arms[k]; w = 1 if k in 'ab' else -1; hi = k in 'ac'
        if not hi or not up: p.limb(IRON, (w * 6, (-24 if hi else -18) + dy, 2.4), (ex, ey + dy, 2), (hx, hy + dy, 1.8)); blade(p, hx, hy + dy, t)
        else: blade(p, hx, hy + dy, t); p.limb(IRON, (w * 6, -24 + dy, 2.4), (ex, ey + dy, 2), (hx, hy + dy, 1.8))
    if not up: tail(p, (0, -35 + dy, 2), (-4, -42 + dy, 2.2), (sway - 3, -47 + dy, 2), (sway + 4, -51 + dy, .8))
    late = [k for k in 'acbd' if not up and k in (hit or '')]
    for k in 'acbd':
        if k not in late: arm(k)
    for w, f in zip((-1, 1), legs):
        k = w * (f + 3); p.limb(IRON, (w * 3, -14 + dy, 3), (k, -11 + dy * .5, 2.6), (w * f, -3, 2.2)); p.solid(ell(k, -10 + dy * .5, 3, 3), *RED)
        p.shape(STEEL, (w * f - 3, -7), (w * f + 3, -7), (w * f + 3, -2), (w * f - 3, -2)); p.shape(IRON, (w * f - 4, -3), (w * f + 4, -3), (w * f + 4, 1), (w * f - 4, 1))
    p.shape(STEEL, *CHEST, at=(0, dy), d=2); plate(p, 0, -14 + dy, 13, 3, 2, IRON); [p.solid(ell(w * 9, -25 + dy, 3.6, 3), *STEEL) for w in (-1, 1)]
    if not up: p.solid(ell(0, -19 + dy, 2.8, 2.8), *(HOT if open_ else RED)); p.dots('s', (-1, -20 + dy), (0, -20 + dy), (-1, -19 + dy)); p.art(FRONT, -5, -37 + dy + head, table=LENS if lens else {})
    else:
        if open_:
            p.solid(ell(0, -19 + dy, 5, 6), 'r', 'o', 's', d=2); p.mark(ell(0, -19 + dy, 2, 3), 'W')
            for w in (-1, 1): [p.shape(STEEL, (1, -1.8), (l, -2.6), (l + 2, 0), (l, 1.6), (1, 1.6), at=(w * 5, y + dy), turn=a if w > 0 else 180 - a) for a, l, y in ((-58, 9, -22), (-22, 10, -18), (14, 8, -14))]
        else: p.mark(tube((0, -25 + dy, .6), (0, -13 + dy, .6)), 'k'); [p.mark(tube((-6, y + dy, .5), (6, y + dy, .5)), 'n') for y in (-22, -18)]
        p.art(BACK, -6, -35 + dy + head)
        if open_: tail(p, (0, -32 + dy, 2), (8, -31 + dy, 2), (13, -24 + dy, 1.6), (14, -16 + dy, .8))
        else: tail(p, (0, -32 + dy, 2), (sway, -25 + dy, 2.2), (sway - 2, -17 + dy, 1.8), (sway + 1, -10 + dy, .8))
    for k in late: arm(k)
    return p
def dead(n=4):                                     # a heap, his four blades standing round it
    p = P(); [blade(p, x, y, t, 18) for x, y, t in ((-15, -24, 100), (13, -25, 78))[:n]]
    p.limb(IRON, (-4, -5, 3), (-12, -4, 2.4), (-19, -2, 2)); p.solid(ell(-12, -4, 3, 3), *RED); p.solid(ell(1, -6, 9, 6), 'n', 'n', 'b', d=2); plate(p, 6, -5, 9, 2, 2, IRON); p.solid(ell(2, -7, 2.4, 2.4), 'k', 'w', 'w')
    tail(p, (-8, -8, 2), (-14, -9, 1.8), (-19, -5, 1), (-24, -3, .8)); p.art(FACE, -11, -12, table={'r': 'k', 's': 'k'}); p.limb(IRON, (7, -5, 2), (13, -4, 1.8), (18, -2, 1.6)); [blade(p, x, y, t, 16) for x, y, t in ((-24, -20, 82), (23, -21, 98))[:max(0, n - 2)]]; return p
def smear(r, a0, a1, wide, flat=.8, cy=-16, cx=0, thin=False, tones='Wyb'):   # a cut's crescent: broad at its head, gone at its tail
    out = {}
    for i in range(241):
        t = i / 240; a = math.radians(a0 + (a1 - a0) * t); w = wide * (t ** 1.4) * (min(1, (1 - t) * 9) ** .5)
        if thin: w *= .45
        if w < .7: continue
        for j in range(int(w * 2) + 1):
            q = r - j / 2; e = j / 2 / max(w, .1); out[round(cx + math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = tones[0] if e < .4 else tones[1] if e < .75 else tones[2]
    return {k: v for k, v in out.items() if sum((k[0] + x, k[1] + y) in out for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}
CUTS = {'r': {4: (30, 150, -20, 6, .5, -10), 3: (34, -70, 40, 7, .75, -18), 2: (38, -130, 38, 9, .85, -18)},
        'd': {4: (32, 200, 40, 7, .7, -12), 3: (32, -20, 140, 7, .7, -12), 2: (36, -160, 100, 9, .75, -12)},
        'u': {4: (32, 160, 310, 7, .75, -22), 3: (32, 20, -130, 7, .75, -22), 2: (36, 180, 325, 9, .85, -22)}}
def lance(way):                                 # the last raised blade is the long thrust: a spike of light
    pts = {'r': (18, -21, 1, 0), 'd': (4, -8, 0, 1), 'u': (5, -40, 0, -1)}[way]; x, y, a, b = pts; out = {}
    for i in range(38):
        w = 3.2 * (1 - i / 38) ** .6 * min(1, i / 5)
        for j in range(-4, 5):
            if abs(j) <= w: out[(round(x + a * i - b * j), round(y + b * i + a * j))] = 'W' if abs(j) < w * .5 else 'y'
    return out
def figures():
    F = {}; src = {'r': (HIGH, LOW, HIT), 'd': (D_HIGH, D_LOW, D_HIT), 'u': (D_HIGH, D_LOW, U_HIT)}
    legs = lambda a, b: ((3, *a), (-3, *b))
    F['walk1_r'] = side(STAND); F['walk2_r'] = side(STAND, legs((7, 4), (-6, -5)), dy=-1, hair=((0, -33, 2), (-8, -37, 2.2), (-16, -32, 1.8), (-20, -24, .8)))
    step = {1: (2, 1), 2: (0, 1), 3: (-1, 2), 4: (-2, 3)}
    for n in (1, 2, 3, 4):
        F[f'up{n}_r'] = side(fan(n), legs((12, 11), (-12, -13)), dx=step[n][0] - 3, dy=step[n][1], order='abLdc')
        q = {4: (3, 2), 3: (4, 1), 2: (6, 2), 1: (9, 4)}[n]; F[f'cut{n}_r'] = side(fan(n - 1, n - 1), legs((14 + n % 2 * 3, 14 + n % 2 * 4), (-9, -14)), dx=q[0], dy=q[1], order='bLdca' if n == 1 else 'aLdcb' if n == 3 else 'abLdc', hair=((0, -33, 2), (-9, -34, 2.2), (-18, -31, 1.8), (-24, -26, .8)))
        for w, up in (('d', False), ('u', True)):
            F[f'up{n}_{w}'] = front(fan(n, src=src[w]), up, (11, 11), dy=n // 2, sway=-1); F[f'cut{n}_{w}'] = front(fan(n - 1, n - 1, src[w]), up, (14, 9) if n % 2 else (9, 14), dy=2, hit='acbd'[n - 1], sway=(3, -4, 3, -4)[n - 1])
    F['dash_r'] = side(dict(a=(8, -24, 16, -21, 4), b=(10, -14, 6, -9, 172), c=(-10, -26, -15, -22, 176), d=(-9, -15, -14, -11, 168)), legs((15, 20), (-13, -21)), dx=5, dy=5, hair=((0, -33, 2), (-10, -33, 2.2), (-20, -32, 1.8), (-29, -31, .8)), order='abLdc')
    F['white_r'] = side(dict(a=(13, -24, 19, -19, -112), b=(11, -15, 16, -10, 30), c=(3, -22, 12, -17, -62), d=(-9, -13, -5, -8, 160)), legs((9, 8), (-10, -11)), dy=1, lens=True, order='abLdc')
    F['vent_r'] = side(dict(a=(13, -23, 19, -22, 82), b=(10, -18, 13, -18, 95), c=(1, -28, 9, -24, 88), d=(-2, -13, 4, -16, 92)), legs((10, 8), (-9, -17)), dx=1, dy=5, face=(3, 5), hair=((0, -33, 2), (6, -38, 2), (12, -35, 1.6), (15, -27, .8)), open_=1, order='abLdc')
    for w, up in (('d', False), ('u', True)):
        F[f'walk1_{w}'] = front(D_STAND, up); F[f'walk2_{w}'] = front(D_STAND, up, (8, 8), dy=-1, sway=2)
        F[f'dash_{w}'] = front(dict(a=(13, -22, 17, -27, -62), c=(-13, -22, -17, -27, -118), b=(13, -14, 18, -17, -42), d=(-13, -14, -18, -17, -138)) if not up else dict(a=(13, -20, 16, -14, 70), c=(-13, -20, -16, -14, 110), b=(12, -14, 14, -8, 58), d=(-12, -14, -14, -8, 122)), up, (5, 13), dy=5, sway=-3, head=2 if not up else -2)
        F[f'white_{w}'] = front(dict(a=(14, -24, 9, -24 if not up else -34, -126), c=(-14, -24, -9, -24 if not up else -34, -54), b=(11, -13, 14, -8, 48), d=(-11, -13, -14, -8, 132)), up, (10, 10), dy=1, lens=True, hit='ac')
        F[f'vent_{w}'] = front(dict(a=(15, -25, 20, -25, 84), c=(-15, -25, -20, -25, 96), b=(11, -19, 14, -21, 88), d=(-11, -19, -14, -21, 92)), up, (9, 9), dy=5, open_=1, head=2)
    F['dead'] = dead()
    F['fx_wreck'] = dead(0); F['fx_wreck'].px = {q: c for q, c in F['fx_wreck'].px.items() if q[1] < 1}; F['fx_sword'] = blade(P(), 0, -22, 88, 18)
    for k in ('vent_r', 'vent_d', 'vent_u', 'dead'): F[k].px = {q: c for q, c in F[k].px.items() if q[1] < 1}
    return F
def effects():
    E = {}
    for w in 'rdu':
        for n, (r, a0, a1, wd, flat, cy) in CUTS[w].items():
            for k in (0, 1): E[f'fx_cut{n}{"ab"[k]}_{w}'] = smear(r, a0 + (a1 - a0) * .45 * k, a1, wd, flat, cy, 4 if w == 'r' else 0, k)
        l = lance(w); E[f'fx_cut1a_{w}'] = l; E[f'fx_cut1b_{w}'] = {q: c for q, c in l.items() if c == 'W'}
    E['fx_glint'] = {**{(i, 0): 'W' for i in range(-5, 6)}, **{(0, i): 'W' for i in range(-5, 6)}, **{(a, b): 'y' for a in (-1, 1) for b in (-1, 1)}}
    return E
def load():
    F = {k: Cell(ink(f.px)) for k, f in figures().items()}; E = {k: F.pop(k) for k in ('fx_wreck', 'fx_sword')}; E = {**E, **{k: Cell(v if k == 'fx_glint' else ink(v), True) for k, v in effects().items()}}
    assert F['walk1_r'].px == cell(open4.mec_c()).px, 'the stand is not the picked one'
    F.update(E); body = [k for k in F if not k.startswith('fx_')]; F['_count'] = (len(body), len(E)); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); out = '/home/can/Documents/rpg/agent/scratch/mobs/check/mecha'
    for w in 'rdu': contact([(k, c) for k, c in F.items() if k.endswith('_' + w) and not k.startswith('fx')] + ([('dead', F['dead'])] if w == 'u' else []), f'{out}_{w}.png', 5, 330)
    contact([(k, F[k]) for k in F if k.startswith('fx')], f'{out}_fx.png', 3, 500)
