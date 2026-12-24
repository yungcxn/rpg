# drake.py: the dragon as a puppet of his picked body (bodies/, set b, picks/dragon-body-*): a wyvern on the knuckles of his folded wings. at rest, facing
# down or right, he is the pick px for px; posed, turned to any side, wings open, jaws open, he is drawn by raster.c from the same skeleton.
# use: cell(facing, level, Pose(..), i) -> px {(x, y): letter} round his feet (x right, y down), Frame (at: marks as drawn, S(3d point) -> x, y, nearness).
# axes: (out to his LEFT +, forward, up) in px, feet at 0. his RIGHT wing is the near one while he faces right. python3 drake.py: px off the pick, s a frame
import collections, ctypes, functools, hashlib, math, os, shutil, subprocess, sys
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, *['..'] * 4)); sys.path[:0] = [HERE]
import numpy as np
import skulls
YAW = dict(down=0, right=90, up=180, left=270); CW, CH, FX, FY, NONE = 304, 208, 152, 144, 255
V = lambda *a: np.array(a, float); LOOK = None       # a level set, levels/<name>.py, chosen by DRAKE_LOOK: his levels 2 and 3
def _load():
    src = open(f'{HERE}/raster.c', 'rb').read(); out = f'{ROOT}/agent/scratch/dragon/kit/raster-{hashlib.sha1(src).hexdigest()[:12]}.so'
    if not os.path.exists(out):
        os.makedirs(os.path.dirname(out), exist_ok=True); tmp = f'{out}.{os.getpid()}'; cc = [shutil.which('cc')] if shutil.which('cc') else ['zig', 'cc']
        subprocess.run([*cc, '-O3', '-march=native', '-shared', '-fPIC', '-o', tmp, f'{HERE}/raster.c', '-lm'], check=True); os.replace(tmp, out)
    lib = ctypes.CDLL(out); f, i, p = ctypes.c_float, ctypes.c_int, ctypes.c_void_p
    for n, a in dict(begin=(f, f), tube=(p, p, i, i, f, i, i, i), skin=(p, p, i, f, f, f, p, i, i, i), resolve=(p,) * 5, contour=(p,) * 7, finish=(p, p)).items(): getattr(lib, n).argtypes = a; getattr(lib, n).restype = None
    return lib
C = _load(); F32 = lambda a: np.ascontiguousarray(a, np.float32)
# ---- what he is made of. a material: tones dark to light, base (higher: lighter), line (its ink shows on its own kind too)
MATS, MATI = [], {}
def mat(name, ramp, base=.42, line=False):
    if name in MATI: MATS[MATI[name]] = (name, ramp, base, line)
    else: MATI[name] = len(MATS); MATS.append((name, ramp, base, line))
    return name
for _n, *_a in (('hide', 'kwrr'), ('limb', 'kwrr', .42, True), ('dim', 'kww', 1.0, True), ('claw', 'kuss', .6), ('skin', 'kww', 1.4), ('sail', 'knwww', .72), ('farsail', 'kww', 1.0), ('bone', 'krr', 1.4), ('farbone', 'kww', 1.4), ('farrib', 'kk', 1.4), ('mane', 'kk', 1.4)): mat(_n, *_a)
for _c in 'wnrugolspbiyeWk': mat('flat_' + _c, 'k' + _c, 1.4)          # one tone whatever way it faces
ROLES = {'M': 'r', 'L': 'r', 'D': 'w', 'E': 'o', 'T': 'W', 'H': 's', 'h': 'u', 'u': 'u'}      # the letters of the drawn heads and paws
FORM_ = {                                            # bodies/../r5_dragon.py FORM and SETS a; d facing down, r facing right
    1: dict(d=((2.6, 3, 15.5, 2.3), (8.2, -2, 21.5, 1.8), (10, 3, 9, 1.4), (10.6, 5, 0, 1.4)), r=((4, 1, 15.5, 2.4), (6, -4, 21.5, 1.8), (6.6, 1.4, 9, 1.4), (6.6, 3, 0, 1.4)), trunk=((0, -9, 9, 2), (0, -5, 11.4, 2.9), (0, 0, 15.6, 3.6), (0, 4, 16, 3)),
            neck=((0, 1.4, 16.4, 3.5), (0, 5, 19.2, 2.9), (0, 8.4, 19.4, 2.4), (0, 10.6, 17, 2.2)), front=((0, 3, 17, 3.2), (0, 8, 18.4, 2.7), (0, 11, 15, 2.2)), leg=(4.6, -7, 1.7, 1.3), tail=(8, 13, 12, 18), head=(32, 32, 38.6, 28), claw=1.6, k=.66, cut=.14, c=-2, far=.7,
            td=((18.5, 8), (20, 15), (16.5, 27)), tr=((-12, 7), (-16, 14), (-12, 27)), mane=(0, 0, 0, 0, 0)),
    2: dict(d=((3, 3, 19, 2.8), (10, -2, 26, 2.2), (12.6, 4, 11, 1.7), (13.4, 6, 0, 1.7)), r=((4.6, 1, 19, 3), (7, -5, 26, 2.2), (8, 1.4, 11, 1.7), (8, 4, 0, 1.6)), trunk=((0, -11, 10.6, 2.4), (0, -6.4, 13.6, 3.4), (0, 0, 19, 4.3), (0, 4.6, 19.6, 3.6)),
            neck=((0, 1.4, 20, 4.4), (0, 6, 23.6, 3.7), (0, 10.4, 24, 3), (0, 13, 21, 2.7)), front=((0, 3, 21, 4), (0, 9, 23, 3.3), (0, 13, 19, 2.7)), leg=(6, -8, 2.1, 1.4), tail=(10, 16.6, 15, 23), head=(32, 29, 42.6, 24), claw=2.1, k=.84, cut=.2, c=-1, far=.85,
            td=((23, 9), (25, 18), (20.5, 33)), tr=((-15, 9), (-20, 18), (-15, 33.6)), mane=(5, 24, 5, 5.4, 3.4)),
    3: dict(d=((3.6, 3, 22, 3.4), (12, -2, 30.4, 2.6), (15, 4, 13, 2), (16, 7, 0, 2)), r=((5, 1, 22.6, 3.6), (8, -6, 30, 2.6), (9, 1.4, 12.6, 2), (9, 4.6, 0, 1.8)), trunk=((0, -13, 12, 2.9), (0, -8, 15.6, 4), (0, 0, 22.4, 5), (0, 5, 23, 4.2)),
            neck=((0, 1.4, 23.6, 5.4), (0, 7, 28, 4.5), (0, 12, 28.4, 3.6), (0, 15, 25, 3.2)), front=((0, 3, 24.6, 5), (0, 10, 27.4, 4), (0, 15, 23, 3.2)), leg=(7.6, -9, 2.5, 1.6), tail=(12, 20, 18, 27), head=(32, 26, 44.6, 20), claw=2.7, k=1.0, cut=.24, c=-1, far=1.0,
            td=((25, 8), (29.2, 15.6), (28.4, 27), (22.6, 39)), tr=((-17, 8), (-24, 15), (-24, 27), (-17, 39)), mane=(7, 28.6, 7.4, 7.6, 4.2))}
class Form:                                          # what a level is made of: body the picked skeleton (1 2 3, or between), size on top of it, head the drawn head's level
    def __init__(s, body, size=1, head=None): s.body, s.size, s.head = body, size, head or max(1, min(3, round(body)))
def form(lv): return LOOK.FORM[lv] if LOOK and lv > 1 else Form(lv)
def hook(name, lv): return getattr(LOOK, name, None) if LOOK and lv > 1 else None
def _lerp(a, b, t): return tuple(_lerp(p, q, t) for p, q in zip(a, b)) if isinstance(a, tuple) else {k: _lerp(a[k], b[k], t) for k in a} if isinstance(a, dict) else a + (b - a) * t
SCALED = {'d', 'r', 'trunk', 'neck', 'front', 'tail', 'td', 'tr'}
@functools.lru_cache(maxsize=None)
def dims(body, size):
    a = int(min(2, body)) if body != 3 else 3; f = FORM_[a] if body == a else _lerp({**FORM_[a], 'td': more(FORM_[a]['td']), 'tr': more(FORM_[a]['tr'])}, {**FORM_[a + 1], 'td': more(FORM_[a + 1]['td']), 'tr': more(FORM_[a + 1]['tr'])}, body - a)
    if size == 1: return f
    g = lambda v: tuple(map(g, v)) if isinstance(v, tuple) else v * size; f = {k: g(v) if k in SCALED else v for k, v in f.items()}; h = f['head']; l = f['leg']; m = f['mane']
    f.update(head=(32, 47 - (47 - h[1]) * size, 32 + (h[2] - 32) * size, 47 - (47 - h[3]) * size), leg=tuple(v * size for v in l), claw=f['claw'] * size, k=f['k'] * size, mane=(m[0], *(v * size for v in m[1:]))); return f
def more(t): return t if len(t) == 4 else (t[0], t[1], tuple((a + b) / 2 for a, b in zip(t[1], t[2])), t[2])
# ---- the pose
class Pose:
    """all zero is how he stands. px are level 3's, a smaller level takes its share. hip, chest, head (out, fwd, up): shifts, the head rides on the chest.
    squat: px the trunk sinks. tilt: degrees the trunk turns about the hip, - rears up. roll: leans to his left. twist: degrees the shoulders turn, + his right one forward.
    pitch: the head's nose, - up. look: degrees the head turns to his left. jaw 0 to 1. bow (out, fwd, up): how the middle of the neck swings out.
    mane 0 flat, 1 at rest, 2 on end. tail (swing, lift, curl) degrees: swing its whole way round to his left, lift up, curl more at the end than at the root.
    rh, lh: right and left knuckles, shift (out from the middle, fwd, up) from where they stand; 0 0 0 is planted. ro, lo: the wing -1 shut tight, 0 folded as at rest, 1 a wide sail.
    rv, lv: (out, fwd, up) where the skin hangs to from the arm, added to its own way (1 long: as strong as that).
    rf, lf: feet, shifts as the hands. spin: degrees he is turned off his facing. st: small whole numbers a level set reads"""
    F = dict(hip=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), squat=0, tilt=0, roll=0, twist=0, pitch=0, look=0, jaw=0, bow=(0, 0, 0), mane=1, tail=(0, 0, 0),
             rh=(0, 0, 0), lh=(0, 0, 0), ro=0, lo=0, rv=(0, 0, 0), lv=(0, 0, 0), rf=(0, 0, 0), lf=(0, 0, 0), spin=0, st=())
    def __init__(s, base=None, **k):
        bad = set(k) - set(Pose.F); assert not bad, f'no such part of a pose: {bad}'
        for n, v in Pose.F.items(): setattr(s, n, k.get(n, getattr(base, n) if base else v))
    def mix(s, o, k):
        out = Pose(); out.st = s.st
        for n in Pose.F:
            a, b = getattr(s, n), getattr(o, n)
            if n != 'st': setattr(out, n, swung(a, b, k, n[0]) if n in ('rh', 'lh') else tuple(x + (y - x) * k for x, y in zip(a, b)) if isinstance(a, tuple) else a + (b - a) * k)
        return out
    def flip(s):                                     # the same with left and right changed
        m = lambda v: (-v[0], *v[1:]); return Pose(s, hip=m(s.hip), chest=m(s.chest), head=m(s.head), bow=m(s.bow), roll=-s.roll, twist=-s.twist, look=-s.look, tail=(-s.tail[0], *s.tail[1:]), rh=s.lh, lh=s.rh, ro=s.lo, lo=s.ro, rv=s.lv, lv=s.rv, rf=s.lf, lf=s.rf, spin=-s.spin)
    def key(s): return tuple(v if n == 'st' else tuple(round(q * 8) / 8 for q in v) if isinstance(v, tuple) else round(v * 16) / 16 for n in Pose.F for v in (getattr(s, n),))
    def calm(s): return all(getattr(s, n) == v for n, v in Pose.F.items() if n != 'st')
def swung(a, b, k, side):                            # a hand goes round its shoulder, not through the chest
    o = V(-11, -4, 22); p, q = V(*a) - o, V(*b) - o; m, n = np.linalg.norm(p), np.linalg.norm(q); c = float(np.clip(p @ q / max(m * n, 1e-6), -1, 1)); w = math.acos(c)
    if w < .5 or w > 3.0: return tuple(x + (y - x) * k for x, y in zip(a, b))
    d = (p / m * math.sin((1 - k) * w) + q / n * math.sin(k * w)) / math.sin(w); return tuple(o + d * (m + (n - m) * k))
def unit(v): return v / (math.sqrt(v @ v) + 1e-9)
def cr(pts, n):                                      # n places on a smooth line through the points
    P = np.asarray(pts, float); u = np.linspace(0, len(P) - 1, n); k = np.minimum(u.astype(int), len(P) - 2); t = (u - k)[:, None]; a, b, c, d = P[np.maximum(k - 1, 0)], P[k], P[k + 1], P[np.minimum(k + 2, len(P) - 1)]
    return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
def ik(a, c, l1, l2, bend):                          # the joint between a and c, bones l1 and l2 long, bent toward bend; out of reach both stretch
    d = c - a; n = math.sqrt(d @ d) + 1e-9; l2 = min(l2, l1 + n * .8); l1 = min(l1, l2 + n * .8); k = max(1, n / (l1 + l2) * 1.0001); l1, l2 = l1 * k, l2 * k; u = d / n; x = (l1 * l1 - l2 * l2 + n * n) / (2 * n); h = math.sqrt(max(l1 * l1 - x * x, 0)); return a + u * x + unit(bend - (bend @ u) * u) * h
def smoothstep(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
class Prim: pass
class Body:
    """what is drawn, a list a set may read and change before it is: tube, skin, ball, thorn add; get(name), drop(start of a name), shift(start of a name, (out, fwd, up)).
    a part has a name, a material (mat), and a weld: parts of one weld grow together without a line"""
    def __init__(s): s.p = []; s.welds = {}
    def add(s, kind, name, m, weld, **k): p = Prim(); p.__dict__.update(kind=kind, name=name, mat=m, weld=weld or name, **k); s.p.append(p); return p
    def tube(s, name, pts, m, weld='body', steps=5, wide=1.0, dome=0): return s.add('tube', name, m, weld, pts=np.asarray(pts, float), steps=steps, wide=wide, dome=dome)       # pts (out, fwd, up, radius) root to tip
    def ball(s, name, c, r, m, weld='body'): c = V(*c); return s.tube(name, [(*(c - (0, 0, r * .75)), r * .6), (*(c - (0, 0, r * .4)), r * .92), (*c, r), (*(c + (0, 0, r * .4)), r * .92), (*(c + (0, 0, r * .75)), r * .6)], m, weld, 2, dome=3)
    def thorn(s, name, at, way, long, r, m, weld=None): at = V(*at[:3]); return s.tube(name, [(*at, r), (*(at + unit(V(*way)) * long), .3)], m, weld or name, 1)
    def skin(s, name, hub, hem, m, weld='body', billow=.5, toward=-.7, tag=0, holes=()): return s.add('skin', name, m, weld, hub=V(*hub), hem=np.asarray(hem, float), billow=billow, toward=toward, tag=tag, holes=holes)   # holes (along 0 1, out of the hub 0 1, half as long, half as wide)
    def get(s, name): return next((p for p in s.p if p.name == name), None)
    def drop(s, start): s.p = [p for p in s.p if not p.name.startswith(start)]
    def shift(s, start, d):
        d = V(*d)
        for p in s.p:
            if p.name.startswith(start):
                if p.kind == 'tube': p.pts = p.pts.copy(); p.pts[:, :3] += d
                else: p.hub = p.hub + d; p.hem = p.hem + d
class Head:                                          # a drawn head: c its place, yaw and pitch the way it looks, jaw. px: own drawing (view, jaw, short) -> letters, None: his
    def __init__(s, c, look=0, pitch=0, jaw=0, name='head', px=None): s.c, s.look, s.pitch, s.jaw, s.name, s.px = V(*c), look, pitch, jaw, name, px
class Wing: pass                                     # see wing(): a set's wing hook gets it before it is built
class Frame: pass
def bend(a, b, hub, cut, n=5):                       # the hem between two finger tips, pulled to the hand
    m = (a + b) * .5; pull = m + (hub - m) * min(1, cut * 2); return [(a + (pull - a) * t) * (1 - t) + (pull + (b - pull) * t) * t for t in (k / n for k in range(n + 1))]
def wing(B, w):
    """w: name; side -1 his right, 1 his left; sh el wr kn (3d joints); hub where the fingers start; tips [3d ..] outer finger first; flank, where the skin ends on the body;
    open 0 to 1 (how much of the flank's skin is there); cut how deep the hem is drawn in; skin, spar: materials, one or one a panel, None: none; arm: its material;
    holes {panel: ((along, out, half long, half wide) ..)}; hem(panel, t) -> 0 to 1, torn: how far this place of the hem is gone; r the radii of sh el wr kn; thick the fingers' radius"""
    pick = lambda m, k: m if isinstance(m, str) or m is None else m[min(k, len(m) - 1)]; n = w.name; back = -.7
    if w.arm: B.tube(f'arm{n}', [(*w.sh, w.r[0]), (*w.el, w.r[1]), (*w.wr, w.r[2]), (*w.kn, w.r[3])], w.arm, f'arm{n}')
    rim = list(w.tips) + [w.el]
    def panel(k, hub, a, b, cut):
        m = pick(w.skin, k)
        if m is None: return
        hem = bend(a, b, w.hub, cut) if not w.hem else [q + (hub - q) * w.hem(k, j / 14) for j, q in enumerate(bend(a, b, w.hub, cut, 14))]
        B.skin(f'skin{n}{k}', hub, hem, m, f'fan{n}', w.billow, back, k, w.holes.get(k, ()))
    for k, (a, b) in enumerate(zip(rim, rim[1:])): panel(k, w.hub, a, b, w.cut)
    if w.open > 0:
        f = w.el + (w.flank - w.el) * w.open; panel(len(rim), w.el, w.tips[-1], f, w.cut * .8); m = pick(w.skin, len(rim))
        if m: B.skin(f'skin{n}{len(rim) + 1}', w.el, [f, (f + w.sh) / 2, w.sh], m, f'fan{n}', w.billow, back, len(rim) + 1)
    for k, e in enumerate(w.tips):
        if (m := pick(w.spar, k)): bow = (w.hub + e) * .5 + (0, 0, .5); B.tube(f'spar{n}{k}', [(*(w.hub + (e - w.hub) * w.root), .8 * w.thick), (*bow, .9 * w.thick), (*e, .6 * w.thick)], m, f'fan{n}', 3)
def claws(B, name, at, way, r, m, long, n=3):        # n claws out of a place, along way
    way = unit(V(*way)); s = unit(np.cross(way, (0, 0, 1)) if abs(way[2]) < .9 else np.cross(way, (0, 1, 0)))
    for k in range(n): o = at + s * (k - (n - 1) / 2) * r; B.tube(f'{name}{k}', [(*(o + (0, 0, .6 * abs(way[1]))), .7), (*(o + way * long), .5)], m, 'foot', 1)
def necking(B, name, pts, m, steps=5): return B.tube(name, pts, m, 'neck' if name == 'neck' else name, steps)
def neckline(base, d0, end, d3, L, bow=(0, 0, 0), n=9):
    """a neck of a length L from base (leaving along d0) to end (coming in along d3): bends as far as it must, never a kink; -> n places"""
    u = np.linspace(0, 1, n)[:, None]; d0, d3 = unit(d0), unit(d3); lo, hi = .12 * L, .85 * L
    for _ in range(9):
        c = (lo + hi) / 2; a, b = base + d0 * c + bow, end - d3 * c * .8 + bow; q = base * (1 - u) ** 3 + a * 3 * u * (1 - u) ** 2 + b * 3 * u * u * (1 - u) + end * u ** 3; l = np.sqrt((np.diff(q, axis=0) ** 2).sum(1)).sum()
        if l < L: lo = c
        else: hi = c
    return q
def turn2(y, z, deg): a = math.radians(deg); return y * math.cos(a) + z * math.sin(a), -y * math.sin(a) + z * math.cos(a)      # + tips forward and down
def around(v, a, deg):                               # v turned round the axis a
    t = math.radians(deg); return v * math.cos(t) + np.cross(a, v) * math.sin(t) + a * (a @ v) * (1 - math.cos(t))
def skeleton(level, i, P, yaw):
    """-> Body, Frame. the picked model (blender/bodies/r5_dragon.py) with free joints: how he stands is drawn for the front and for the side, a turn goes from the one to the other"""
    fm = form(level); f = dims(fm.body, fm.size); k = f['k']; B, F = Body(), Frame(); i %= 8; br = (0, 1, 1, 1, 0, 0, 0, 0)[i], (0, 0, 0, 0, 1, 1, 1, 0)[i]; y = (0, 0, 0, 1, 1, 1, 0, 0)[i]; t = (0, 0, 1, 1, 1, 0, 0, 0)[i]; up = max(br)
    sn, cs = math.sin(math.radians(yaw)), math.cos(math.radians(yaw)); q = abs(sn); q = 0 if q < .01 else 1 if q > .99 else q; c = f['c'] * q; mix = lambda a, b: V(*a) + (V(*b) - V(*a)) * q; toward = lambda p: p[1] * cs - p[0] * sn
    H = V(*P.hip) * k - (0, 0, P.squat * k); C0 = V(*P.chest) * k - (0, 0, P.squat * k); hp = V(0, f['trunk'][0][1] + 3 + c, f['trunk'][0][2] + 1); long = f['trunk'][3][1] - f['trunk'][0][1]
    def T(p):                                        # a place of the trunk, tilted about the hip, rolled, twisted about the chest
        x, a, z = p; g = max(0, min(1, (a - hp[1] + 1) / (long * .62))); a, z = a - hp[1], z - hp[2]
        if P.twist: r = math.radians(P.twist) * g; m = long * .62; x, a = x * math.cos(r) + (a - m) * math.sin(r) * .35, a - x * math.sin(-r)
        if P.roll: r = math.radians(P.roll) * g; x, z = x * math.cos(r) + z * math.sin(r), z * math.cos(r) - x * math.sin(r)
        a, z = turn2(a, z, P.tilt); return V(x, a, z) + hp + H * (1 - g) + C0 * g
    def D(d): a, z = turn2(d[1], d[2], P.tilt); return V(d[0], a, z)
    F.T, F.D, F.k, F.q, F.hook, F.form = T, D, k, q, None, f; tr = lambda p, m=0: (*T((p[0], p[1] + c, p[2] + m)), p[3])
    B.tube('trunk', [tr(p, up if j > 1 else 0) for j, p in enumerate(f['trunk'])], 'hide')
    pf, pd = P.hip != Pose.F['hip'] or P.chest != Pose.F['chest'], None; ls, lf, lr, sr = f['leg']; F.arms = {}
    for s, own, op, vv, foot in ((1, P.lh, P.lo, P.lv, P.lf), (-1, P.rh, P.ro, P.rv, P.rf)):
        side = 'L' if s > 0 else 'R'; far = s * sn > .6; fs_ = (1 if s * sn > 0 else -1) if q else 0; m = br[0] if s < 0 else br[1]; push = 2.2 * fs_ * q * f['far'] + c; limb = 'dim' if far else 'limb'
        sh, el, wr, kn = (mix(a, b) for a, b in zip(f['d'], f['r'])); R = [sh[3], el[3], wr[3], kn[3]]; flip = V(s, 1, 1)
        sh0 = V(sh[0] * s, sh[1] + c, sh[2] + m); el0 = V(el[0] * s, el[1] + push, el[2] + m); wr0 = V(wr[0] * s, wr[1] + push, wr[2]); kp = V(kn[0] * s, kn[1] * (1 - q), 0); kn0 = V(kn[0] * s, kn[1] + push, R[3] - .2 + toward(kp) * .25)
        moved = own != Pose.F['rh'] or op != 0; d = V(*own) * k * flip; shp = T(sh0); low = 1 - smoothstep(own[2] / 8); ground = .75 * toward(d) * low; o = max(0, min(1, op))
        knp = kn0 + d - (0, 0, ground); L1, L2, L3 = (np.linalg.norm(a - b) for a, b in ((el0, sh0), (wr0, el0), (kn0, wr0))); L2 = max(L2, L1 * 1.35 * o + L2 * (1 - o)); reach = L1 + L2 + L3; v = knp - shp; n = np.linalg.norm(v)
        if n > reach * 1.12 and moved: knp = shp + v * reach * 1.12 / n
        rest3 = unit(kn0 - wr0); free = 1 - low; lift = unit(knp - shp + (0, 0, 1e-3)); d3 = unit(rest3 * (1 - free) + unit(lift + (0, 0, -.35 * (1 - o))) * free) if moved else rest3; h3 = L3 * (1 - .55 * o * free) * (1 - .45 * free * (1 - o) * (1 - smoothstep((knp[2] - shp[2] * .7) / (12 * k)))); wrp = knp - d3 * h3
        b0 = el0 - (sh0 + wr0) / 2; hi = smoothstep((wrp[2] - shp[2]) / (10 * k) + .5) * free; ben = unit(b0) * (1 - hi) + unit(V(s * .9, -.7, -.55)) * hi; elp = ik(shp, wrp, L1, L2, ben) if moved or not P.calm() else el0
        w = Wing(); w.name, w.side, w.sh, w.el, w.wr, w.kn, w.r, w.far, w.arm = side, s, shp, elp, wrp, knp, R, far, limb; w.root = 0
        hub0 = V(wr[0] * s + .4 * s * (1 - q), wr[1] - 1 + push, wr[2] * .8); w.hub = wrp + (hub0 - wr0) * (1 - o * .6 * free) if not moved else wrp + d3 * h3 * .2 * (1 - free) + (hub0 - wr0 - rest3 * L3 * .2) * (1 - free)
        td, tr_ = f['td'], f['tr']; tips0 = [V(*(V(a * s, -9 * (f['trunk'][3][1] / 5 if fm.size != 1 else 1), h - 2.2 + .8 * t) * (1 - q) + V(wr[0] * s, a2 + push, h2 - 1 + .8 * t) * q)) for (a, h), (a2, h2) in zip(td, tr_)]; tips = tips0
        if far:                                      # the far wing at rest: its two inner fingers only, behind the trunk
            a = V(0, f['c'] * 0 + (fm.body) * .7, -(fm.body) * 1.3) * fm.size; two = [p + a for p in tips0[-2:]]; hid = min(1, max(0, -cs) * 2.6); two = [V(p[0], p[1] + (sh0[1] + 3 - p[1]) * .8 * hid, p[2]) for p in two]; tips0 = [two[0]] * (len(tips0) - 1) + [two[1]]; w.hub = w.hub + (elp - w.hub) * .55 * (1 - o); w.root = .06 * (1 - o); hub0 = hub0 + (el0 - hub0) * .55; tips = tips0
        if moved or not P.calm():
            u0, u1 = unit(wr0 - el0), unit(wrp - elp); g0 = V(s * .9, -.35, 0) * (1 - q) + V(0, -1, 0) * q; g0 = unit(g0 - (g0 @ u0) * u0); sail = V(s * .12, -.45, -1) * (1 - q) + V(s * .1, -1, -.4) * q
            sail = unit(sail); sail = sail + V(s * 1.2, -.3 - q, .3) * max(0, abs(sail @ u1) - .6) * 2; g1 = g0 * (1 - o) + unit(sail) * o + V(*vv) * flip; g1 = g1 - (g1 @ u1) * u1; g1 = unit(g1) if g1 @ g1 > 1e-3 else g0; n0, n1 = np.cross(u0, g0), np.cross(u1, g1); most = max(np.linalg.norm(p - hub0) for p in tips0) * (.92 if q < .5 else .96); tips = []
            for j, p in enumerate(tips0):
                r = p - hub0; l = np.linalg.norm(r); r = u1 * (r @ u0) + g1 * (r @ g0) + n1 * (r @ n0); x = j / (len(tips0) - 1)
                if op > 0: a = math.radians(4 + 112 * x); w_ = unit(u1 * math.cos(a) + g1 * math.sin(a)); e = unit(r / l * (1 - o) + w_ * o + n1 * 1e-3) * (l + (most * (1.0 - .16 * x) - l) * o); r = e
                elif op < 0: a = math.radians(136 + 34 * x); w_ = u1 * math.cos(a) + g1 * math.sin(a); r = unit(r / l * (1 + op) - w_ * op) * (l + (most * (.62 + .22 * x) - l) * -op)
                p = w.hub + r; tips.append(V(p[0], p[1], max(p[2], .6)))
        w.tips = tips; w.open = smoothstep(o * 1.3 - .15); w.flank = T((s * f['trunk'][1][3] * .8, f['trunk'][0][1] + 2, f['trunk'][0][2] + 1)); w.cut = f['cut'] * (1 - .25 * o); w.billow = .75; w.thick = 1 + .15 * o; w.holes = {}; w.hem = None
        soft = o > .25; w.skin, w.spar = ('farsail' if far else 'sail') if soft else 'skin', 'farbone' if far and not soft else 'bone' if not far else 'farrib'; F.arms[side] = w
        if far and not soft: w.tips = w.tips[-2:] if all(np.allclose(w.tips[0], p) for p in w.tips[1:-1]) else w.tips
        at = kn0 * (1 - 0) if not moved else knp; w.way = V(0, 1, -.22) * (1 - free) + unit(d3 + (0, .15, -.25)) * free; w.planted = low > .5
        def feet(s=s, side=side, limb=limb, foot=foot, fs_=fs_, m=m):
            far_leg = 'dim' if q < .5 or far else limb; x = ls * (1 - .3 * q) * s; a = lf + (c + (1.6 * fs_ + fm.body * .6) * q); d = V(*foot) * k * flip; lw = 1 - smoothstep(foot[2] / 8); r0 = V(3 * s * min(1, k * 1.2) if fm.size != 1 else 3 * s, hp[1], hp[2]); ft0 = V(x, a, sr + toward((x, a, 0)) * .25)
            r1 = r0 + H; ft = ft0 + d - (0, 0, .75 * toward(d) * lw); kn_ = V(x + .8 * s, a + 3, f['trunk'][0][2] * .66)
            if foot != Pose.F['rf'] or P.hip != Pose.F['hip'] or P.squat: kn_ = ik(r1, ft, np.linalg.norm(kn_ - r0), np.linalg.norm(kn_ - ft0), unit(kn_ - (r0 + ft0) / 2) + V(s * .15, .5, 0))
            B.tube(f'leg{side}', [(*r1, lr), (*kn_, lr * .75), (*ft, sr)], far_leg, f'leg{side}'); setattr(F, 'lf' if s > 0 else 'rf', ft)
        feet()
        if (g := hook('wing', level)): g(w, F, level, P.st, i)
        wing(B, w); setattr(F, 'lh' if s > 0 else 'rh', w.kn); setattr(F, 'ltip' if s > 0 else 'rtip', w.tips[len(w.tips) // 2 if o < .5 else 0]); setattr(F, 'ls' if s > 0 else 'rs', w.sh)
        if w.arm and not (w.planted and (yaw <= 22 or yaw >= 338)): claws(B, f'claw{side}', w.kn + V(0, 1, 0) * (1 - free) + (0, 0, .7 - R[3] + .2 if w.planted else 0) - ((0, 0, 0) if q else (0, 0, 0)), w.way, 1, 'claw', f['claw'] * (1 if q > .5 or free > .5 else .6))
    # the tail: down it lies out to his left, from the side it trails, from behind it comes toward us
    f1, f2, b1, b2 = f['tail']; hf, hh = f['trunk'][0][1], f['trunk'][0][2]; side_t = [(0, hf + 1 + c, hh, lr), (0, -b1 + c, hh * .6, lr * .75), (0, -(b1 + b2) / 2 + c, 4, 1.2), (0, -b2 + c, 5 + y * .6, .3)]; z = fm.size
    if q == 1: tl = side_t
    else:
        front_t = [(1, hf + 2, hh, lr), (4 * z, -13 * z, 5 * z, lr * .9), (f1 * .66, -14 * z, 2, lr * .7), (f1, -9 * z, .6, 1.4), (f2, -7 * z, .7, 1.1), (f2 + 4, -7 * z, 1.4 + y * .6, .3)]
        back_t = [(0, hf + 2, hh, lr), (.3, -b1 * .92, hh * .6, lr * .9), (b1 * .08, -b1 * 1.15, hh * .24, lr * .72), (b1 * .3, -b1 * 1.32, 1.6, 1.5), (b1 * .62, -b1 * 1.36, 1.1, 1.1), (b1 * .95, -b1 * 1.2, 1.6 + y * .6, .3)]
        tl = np.array(front_t if cs > 0 else back_t); tl = tl if q == 0 else tl * (1 - q) + cr(side_t, 6) * q
    tl = np.array(tl, float); sw, li, cu = P.tail
    if sw or li or cu or P.hip != Pose.F['hip'] or P.tilt or P.squat:
        tl = cr(tl, 10); seg = np.diff(tl[:, :3], axis=0); out = [T(tl[0, :3])]; n = len(seg)
        for j, e in enumerate(seg):
            x = (j + 1) / n; a = sw * (min(1, x * 1.6) * .75 + .25 * x) + cu * x * x * 1.2; e = around(e, V(0, 0, 1), -a) if a else e; ax = unit(np.cross(e, (0, 0, 1)) + (1e-6, 0, 0)); e = around(e, ax, li * (1 - .3 * x)) if li else e; p = out[-1] + e; out.append(V(p[0], p[1], max(p[2], tl[j + 1, 3] - .3 + toward(p) * 0)))
        tl = np.column_stack([np.array(out), tl[:, 3]])
    F.tail = tl[-1, :3]; F.tailline = tl; B.tube('tail', tl, 'hide' if q > .5 else 'dim', steps=5 if len(tl) < 9 else 3)
    # the neck: how it stands, plus the difference between two bent lines, so rest stays rest and every pose grows out of it
    h = f['head']; hx = V(0, (h[2] - 32), 0) * 1.0; away = max(0, -cs) * 6.5 * k; hz = (47 - h[1] + hx[1] * .25) * (1 - q) + (47 - h[3]) * q + away; hc0 = V(0, hx[1], hz - y)
    front = f['front']; nk = np.array([(*(V(*a[:3]) + (0, c, up * [1, 1, 0, 0][j] if q else (up if j == 0 else 0))), a[3]) for j, a in enumerate(f['neck'] if q == 1 else front if q == 0 else cr(front, 4) * (1 - q) + np.array(f['neck']) * q)])
    nk[:, 2] += away * np.linspace(0, 1, len(nk)); base, end0 = nk[0, :3], nk[-1, :3]; r3 = unit(nk[-1, :3] - nk[-2, :3]); hc = T(hc0 + (0, 0, 0)) + V(*P.head) * k; pi = P.pitch; ry = lambda v, l, p: around(V(v[0], *turn2(v[1], v[2], p)), V(0, 0, 1), -l)
    F.m = f; bent = pf or P.squat or P.tilt or P.roll or P.twist or P.pitch or P.look or P.head != Pose.F['head'] or P.bow != Pose.F['bow']; line0 = cr(nk, 9)
    if bent:
        end = hc + ry(end0 - hc0, P.look * .8, pi * .8); L = np.sqrt((np.diff(line0[:, :3], axis=0) ** 2).sum(1)).sum(); d0 = unit(nk[1, :3] - base); a = neckline(base, d0, end0, r3, L); b = neckline(T(base), D(d0) + V(math.sin(math.radians(P.look)) * .35, 0, 0), end, ry(r3, P.look * .7, pi * .7), L, V(*P.bow) * k); tilt = np.array([T(p) - p for p in line0[:, :3]])
        w = np.linspace(0, 1, 9)[:, None] ** .5; line = b + (line0[:, :3] - a); B.tube('neck', np.column_stack([line, line0[:, 3]]), 'limb' if q < .5 else 'hide', 'neck', 3); F.neckline = np.column_stack([line, line0[:, 3]])
    else: B.tube('neck', nk, 'limb' if q < .5 else 'hide', 'neck' if q < .5 else 'body'); F.neckline = line0
    F.head = hc; F.neck = F.neckline[4, :3]; F.back = [T((0, a, z_ + r)) for _, a, z_, r in f['trunk'][::-1]]; F.hip = hp + H; F.heads = [Head(hc, P.look, P.pitch, P.jaw)]; F.nape = F.neckline[6, :3]
    n, mh, mz, sz, mr = f['mane']; n = round(n)      # the mane stands in the frame of the neck where it grows
    for j in range(n if P.mane > .05 else 0):
        x = (j - (n - 1) / 2) / max(1, (n - 1) / 2); X = x * (n - 1) / 2 * (3.4, 2.8)[n > 5] * fm.size * (1 - .5 * max(0, -cs)); fr = V(X, 1, mh - abs(X) * .3 + up); a = 2 + 8 * (x + 1) / 2; at = cr(line0, 13)[round(a)]; sd_ = V(0, at[1] - .4, at[2] + mr * .8)
        p = fr * (1 - q) + sd_ * q; long = ((mz - abs(X) * .3) * (1 - q) + sz * q) * (.35 + .65 * P.mane); way = V(X * .07, 0, 1) * (1 - q) + V(0, -.62, .8) * q
        if bent: u = (a / 12) if q > .5 else .3; e = u * 8; e0 = min(7, int(e)); e1 = F.neckline[e0, :3] * (1 - e + e0) + F.neckline[e0 + 1, :3] * (e - e0); e2 = line0[e0, :3] * (1 - e + e0) + line0[e0 + 1, :3] * (e - e0); t0, t1 = unit(line0[e0 + 1, :3] - line0[e0, :3]), unit(F.neckline[e0 + 1, :3] - F.neckline[e0, :3]); ang = math.degrees(math.atan2(t0[2], t0[1]) - math.atan2(t1[2], t1[1])) * (q if q > .3 else 0) + P.tilt * (1 - q); r = p - e2; r = V(r[0], *turn2(r[1], r[2], ang)); p = e1 + r; way = V(way[0], *turn2(way[1], way[2], ang))
        B.thorn(f'mane{j}', p, way, long, 1.5 * (1 - q) + (1.4 + fm.body * .15) * q, 'mane', 'mane')
    B.p.sort(key=lambda p: 0); F.f, F.P, F.level = f, P, level; reach = math.cos(math.radians(pi)), -math.sin(math.radians(pi)); ln = (9, 12, 16)[fm.head - 1]; F.mouth = hc + V(math.sin(math.radians(P.look)) * reach[0], math.cos(math.radians(P.look)) * reach[0], reach[1]) * ln * .8 - (0, 0, 2.5 * k)
    if (g := hook('mass', level)): g(B, F, level, i, P)
    return B, F
def screen(p, yaw):                                  # a point -> px round his feet, and how near to us
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); vx, vy = p[0] * c + p[1] * s, p[1] * c - p[0] * s; return vx, 1 - p[2] + vy * .25, vy + p[2] * .25
MARKS = ('rh', 'lh', 'rtip', 'ltip', 'mouth', 'neck', 'nape', 'tail', 'hip', 'head', 'rs', 'ls', 'rf', 'lf')
def yawed(facing, P): return round((YAW[facing] + P.spin) / 3) * 3 % 360
def hands(facing, level, P, i=0): yaw = yawed(facing, P); _, F = skeleton(level, i, P, yaw); return {n: screen(getattr(F, n), yaw)[:2] for n in MARKS}      # the marks alone: cheap, for paths between frames
def render(B, yaw, still=None):
    """-> arrays of the canvas: tone letters (u8, 0 empty), material, part, light, nearness, place; still: the same parts at rest, their places go with the px"""
    C.begin(math.cos(math.radians(yaw)), math.sin(math.radians(yaw))); welds = {}; weld = np.zeros(max(1, len(B.p)), np.uint16); old = {p.name: p for p in still.p} if still else {}
    for j, p in enumerate(B.p):
        weld[j] = welds.setdefault(p.weld, len(welds)); m = MATI[p.mat]
        if p.kind == 'tube':
            a = F32(p.pts); r = old.get(p.name); r = F32(r.pts if len(r.pts) == len(a) else cr(r.pts, len(a))) if r is not None else a if still else None
            C.tube(a.ctypes.data, None if r is None else r.ctypes.data, len(a), p.steps, p.wide, p.dome, m, j)
        else: a, b, h = F32(p.hub), F32(p.hem), F32(p.holes if len(p.holes) else [[0] * 4]); C.skin(a.ctypes.data, b.ctypes.data, len(b), p.billow, p.toward, p.tag, h.ctypes.data, len(p.holes), m, j)
    M, G, L, D, A = np.empty((CH, CW), np.uint8), np.zeros((CH, CW), np.uint16), np.zeros((CH, CW), np.float32), np.full((CH, CW), -1e9, np.float32), np.zeros((CH, CW, 3), np.float32); C.resolve(*(a.ctypes.data for a in (M, G, L, D, A)))
    n = max(len(r) for _, r, *_ in MATS); T = np.zeros((256, n), np.uint8); st, bs = np.zeros(256, np.float32), np.zeros(256, np.float32)
    for j, (_, r, b, _) in enumerate(MATS): T[j, :len(r)] = np.frombuffer(r.encode(), np.uint8); st[j], bs[j] = len(r) - 1, b
    col = T[M, np.floor(np.clip(bs[M] + L * .5, 0, 1) * st[M] + .5).astype(int)]; return col, M, G, L, D, A, weld
def _ink(col, M, G, D, weld):
    seam = np.zeros(256, np.uint8); ramp = np.zeros(256, np.uint8); seen = {}
    for j, (_, r, _, l) in enumerate(MATS): seam[j] = l; ramp[j] = seen.setdefault(r, len(seen))
    C.contour(*(a.ctypes.data for a in (col, M, G, D, seam, ramp, weld)))
def inked(px): 
    o = dict(px)
    for (x, y), c in px.items():
        if c != 'k':
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): o.setdefault(q, 'k')
    return o
def view_of(yaw):                                    # -> view, does it look to the left
    y = yaw % 360; left = y > 180; y = 360 - y if left else y; return 'front' if y <= 22 else 'quarter' if y < 62 else 'side' if y <= 118 else 'away' if y < 157 else 'back', left
@functools.lru_cache(maxsize=4096)
def headpx(view, jaw, deg, lv, level, st, left, own=None):
    short = 0; skulls.LIT[0] = -1 if left else 1
    if view in ('front', 'quarter') and deg < -15: short = min((2, 3, 4)[lv - 1], round(-deg / 15))
    if own: px = own(view, jaw, short)
    elif (g := hook('head', level)): px = g(skulls.bare(view, jaw, lv, short), view, jaw, level, st, lv)
    else: px = skulls.full(view, jaw, lv, short)
    skulls.LIT[0] = 1; px = skulls.rotated(px, deg * (.6 if view == 'away' else 1)) if view in ('side', 'away') else {(x, y + (round(-deg / 22) if deg < 0 else round(-deg / 30))): c for (x, y), c in px.items()} if view == 'back' else px
    return {(-x if left else x, y): c for (x, y), c in px.items()}
@functools.lru_cache(maxsize=None)
def picked(facing, level, i):                        # the pick's own px
    sys.path.append(os.path.join(HERE, '..', 'mobs')); import stage; from PIL import Image
    p = Image.open(f'{HERE}/../picks/dragon-body-{facing}-{level}.png').convert('RGBA').load(); return {(x - 32, y - 46): stage.BACK[p[i * 64 + x, y][:3]] for x in range(64) for y in range(48) if p[i * 64 + x, y][3]}
PURE = True                                          # False: never lay the pick, always the puppet (to measure him)
CACHE = collections.OrderedDict()
def cell(facing, level, P, i=0, props=None, draw=None, key=None):
    """-> px, Frame. props(B, F): adds parts in 3d before he is drawn; draw(px, F, S, dep): px laid on last, S(p) the place of a 3d point, dep[x, y] how near he lies there; key: names props and draw for the cache"""
    yaw = yawed(facing, P); k = (yaw, level, P.key(), i % 8, key, PURE) if key is not None or not (props or draw) else None
    if k is not None and k in CACHE: CACHE.move_to_end(k); return CACHE[k]
    got = cell_(facing, level, P, i, props, draw, yaw)
    if k is not None:
        CACHE[k] = got
        if len(CACHE) > 800: CACHE.popitem(last=False)
    return got
def cell_(facing, level, P, i, props, draw, yaw):
    B, F = skeleton(level, i, P, yaw); fm = form(level); S = lambda p: screen(p, yaw); dye, paint = hook('colour', level), hook('paint', level)
    if props: props(B, F)
    F.S, F.yaw, F.at = S, yaw, {n: S(getattr(F, n))[:2] for n in MARKS}; F.at['back'] = S(F.back[1])[:2]
    pick = PURE and P.calm() and yaw in (0, 90) and not props and fm.size == 1 and fm.body == int(fm.body) and not any(hook(n, level) for n in ('mass', 'wing', 'head', 'colour'))
    if pick and not draw and not paint: return dict(picked('down' if yaw == 0 else 'right', int(fm.body), i % 8)), F
    still = skeleton(level, 0, Pose(st=P.st), yaw)[0] if dye else None; col, M, G, L, D, A, weld = render(B, yaw, still)
    if dye:
        vv = np.clip(L * .5 + .5, 0, 1); ys, xs = np.nonzero(M != NONE); names = [(p.name, p.mat) for p in B.p]
        for y, x in zip(ys.tolist(), xs.tolist()):
            c = dye(chr(col[y, x]), *names[G[y, x]], float(vv[y, x]), A[y, x], level, P.st, i, x - FX, y - FY)
            if c is not None: col[y, x] = ord(c)
    _ink(col, M, G, D, weld); keep = np.zeros((CH, CW), np.uint8); hv = view_of(yaw); f = dims(fm.body, fm.size)
    def lay(px, ox, oy, near, over=2.0):
        for (x, y), c in px.items():
            X, Y = ox + x + FX, oy + y + FY
            if 0 <= X < CW and 0 <= Y < CH:
                if D[Y, X] > near + over: continue
                col[Y, X] = ord(ROLES.get(c, c)); keep[Y, X] = 1; D[Y, X] = max(D[Y, X], near)
    if abs((yaw + 180) % 360 - 180) <= 22:           # from the front the planted hands are the drawn ones
        for s, w in ((1, F.arms['L']), (-1, F.arms['R'])):
            if w.planted and w.arm: x, y, n = S(w.kn); rest = (dims(fm.body, fm.size)['d'][3][2 + 1] - .2); lay(skulls.paw(fm.head), math.floor(x + .5) if s > 0 else -math.floor(-x + .5), round(y - 1 + rest), n)
    for h in sorted(F.heads, key=lambda h: S(h.c)[2]):
        view, left = view_of(yaw + h.look); x, y, n = S(h.c); jaw = 2 if h.jaw > .55 else 1 if h.jaw > .2 else 0; deg = round(h.pitch / 10) * 10; px = headpx(view, jaw, deg, fm.head, level, P.st, left, h.px)
        lay(px, math.floor(abs(x) + .5) * (1 if x >= 0 else -1), math.floor(y + .5), n + 1 + 4.5 * F.k)
    if B.p is not None: C.finish(col.ctypes.data, keep.ctypes.data)
    ys, xs = np.nonzero(col); px = dict(zip(zip((xs - FX).tolist(), (ys - FY).tolist()), map(chr, col[ys, xs].tolist())))
    if pick: px = dict(picked('down' if yaw == 0 else 'right', int(fm.body), i % 8))
    class Near(dict):
        def __missing__(s, q): x, y = q[0] + FX, q[1] + FY; return float(D[y, x]) if 0 <= x < CW and 0 <= y < CH else -1e9
        def get(s, q, other=None): v = s[q]; return v if v > -1e8 else other
        def __contains__(s, q): return s[q] > -1e8
    dep = Near()
    if paint: paint(px, F, S, dep, level, i, P, hv[0])
    if draw: draw(px, F, S, dep)
    return px, F
if __name__ == '__main__':
    import time
    PURE = False; bad = all_ = 0; t0 = time.time(); [cell(f, l, Pose(), i) for f in YAW for l in (1, 2, 3) for i in range(8)]; dt = (time.time() - t0) / 96
    for f in ('down', 'right'):
        for l in (1, 2, 3):
            row = []
            for i in range(8): a, b = picked(f, l, i), cell(f, l, Pose(), i)[0]; row.append(sum(a.get(q) != b.get(q) for q in set(a) | set(b))); bad += row[-1]; all_ += len(a)
            print(f, l, 'px', len(a), 'off', row)
    print(f'px off the pick: {bad / all_:.1%}, ms a frame: {dt * 1000:.1f}')
