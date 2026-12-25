# grave_moves.py: what comes out of the ground where the bone stuck, for game.py (bone.py Grave, sharp.py raised): a sprite of its own, the feet of the cell = the hole.
# layers: mound (flat on the grass), stick (the bone standing in it), back (behind whoever stands there), '' (before them); brow (level 3, behind all). the arm is a sprite alone
from game import *
import bone as B, types
NAMES = ('hole', 'hand', 'hand_shut', 'ribs', 'ribs_shut', 'brow', 'brow_shut', 'sink1', 'sink2', 'sink3', 'arm_up', 'arm_fall', 'arm_lie', 'arm_back')
class Hole(B.Grave):
    def heave(s, k): pass
class Eye:
    def __init__(s): s.L = {'': {}, 'back': {}, 'mound': {}, 'stick': {}, 'brow': {}}
    def put(s, c, x, y, z=0, **k):
        if z == -6:
            x = y = 0                        # the brow stands 14 px ahead of the hole and 33 behind it, a sprite of its own place
            c = types.SimpleNamespace(px={p: 'w' if v == 'g' and any((p[0] + a, p[1] + b) not in c.px for a, b in ((1, 0), (-1, 0), (0, -1))) else v for p, v in c.px.items()})      # the land is as green as his turf: its edge is closed
            for a, b in list(c.px):              # and its dark side bears tufts
                tuft = ((a - 1, b - 1), (a, b), (a + 1, b - 1))
                if (a // 9 * 5 + b // 6 * 3) % 4 < 2 and a % 9 == b // 6 % 2 * 4 and b % 6 == 3 and all(c.px.get((p, q + d)) == 'g' for p, q in tuft for d in (-1, 0, 1)): c.px.update({p: 'l' for p in tuft})
        s.L['back' if z == -9 else 'brow' if z == -6 else 'stick' if z == .3 else ''].update({(round(a + x), round(b + y)): v for (a, b), v in c.px.items()})
    def flat(s, c, x, y): s.L['mound'].update({(round(a + x), round(b + y)): v for (a, b), v in c.px.items()})
def shot(level, f, up, shut, arm, ext, curl, stuck, shake, t, age):
    c = Stage(176, 100); me = types.SimpleNamespace(c=c, level=level, f=1, held=not stuck, loose=None); g = Hole(me, 0, 0); g.up, g.shut, g.arm, g.ext, g.curl, g.shake, g.seed, g.age = list(up), list(shut), None, ext, curl, shake, 7, age; e = Eye(); c.t = 1; g.draw(e, t)
    if arm is not None: e.L[''].update(fallen(level, f, arm, ext, curl))
    return e.L
def fallen(level, f, a, ext, curl):                  # the giant's arm, a degrees from the ground. from the side bone.py draws it; from the front and behind the same bones laid along the other axis
    if f == 'right':
        got = {}; g = Hole.__new__(Hole); g.__dict__.update(l=level, e=1, ext=ext, curl=curl, x=0, y=0); B.Grave.giant(g, types.SimpleNamespace(put=lambda c, x, y, **k: got.update({(p, q + y): v for (p, q), v in c.px.items()})), a); return got
    l = level; R_ = B.GR[l - 1]['b']; r = math.radians(max(0, a)); k = (.72, .86, .94)[l - 1]; w = (.9, 1.1, 1.5)[l - 1]; off = (1 - ext) * 70; P_ = []; q = curl; way = 1 if f == 'down' else -1; W0 = 34 if l < 3 else 24
    def at(d, o=0, up=0): d = max(0, d - off) * k; return o * w * k, -math.sin(r) * d + way * math.cos(r) * d * .54 - 2 - up * math.cos(r) + 3, way * math.cos(r) * d * .2
    def bone_(d0, o0, d1, o1, r0, r1, g, up0=0, up1=0):
        if d1 - off > 0: P_.append((at(d0, o0, up0), at(d1, o1, up1), r0 * w ** .7, r1 * w ** .7, R_, g))
    bone_(0, 0, W0 - 8, -.6, 2.4, 1.9, 1); bone_(0, 2.6, W0 - 8, 3.6, 1.9, 1.6, 2); bone_(W0 - 9, -.8, W0 - 6, 3, 2.5, 2.3, 3)
    for j, (o, len_) in enumerate(((-8.6, .82), (-3.6, 1), (1.4, .96), (6.0, .8))):
        a0, a1, a2, a3 = W0 - 2, W0 + 12, W0 + 12 + 13 * len_, W0 + 12 + 24 * len_ - 7 * q; bone_(a0, o * .38, a1, o * .85, 1.6, 1.4, 4 + j, 0, 3); bone_(a1 - .2, o * .85, a1 + .2, o * .85, 1.95, 1.95, 4 + j, 3, 3); bone_(a1, o * .85, a2, o * 1.1, 1.35, 1.2, 4 + j, 3, 5); bone_(a2 - .2, o * 1.1, a2 + .2, o * 1.1, 1.6, 1.6, 4 + j, 5, 5); bone_(a2, o * 1.1, a3, o * 1.1, 1.2, .4, 4 + j, 5, -1)
    bone_(W0 - 3, 3, W0 + 8, 11.5, 1.6, 1.3, 9, 0, 2); bone_(W0 + 8, 11.5, W0 + 17, 12, 1.3, .4, 9, 2, -1); return {p: c for p, (c, z) in B.splat(P_).items() if f == 'down' or p[1] <= 6} if P_ else {}
def finish(px, k, f, level, at): return {a: b for n, v in shot(level, f, *k.kit[1]).items() for a, b in split(n, v).items()}
WEAR['grave'], FINISH['grave'] = (lambda *a: (None, None)), finish
OUT_, BOTH, INTO = (B.EASE[n] for n in ('out', 'both', 'into'))
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    arm = name[:3] == 'arm'; need = {'ribs': 2, 'ribs_shut': 2, 'sink2': 2, 'brow': 3, 'brow_shut': 3, 'sink3': 3}.get(name, 1)
    if level < need or not arm and f != 'right': return []      # upright it looks alike from all sides
    S_ = []; n = {'hand': 1, 'ribs': 2, 'brow': 3}.get(name.split('_')[0], 0)
    def add(up=(0, 0, 0), shut=(0, 0, 0), a=None, ext=1, curl=0, stuck=True, shake=0, age=9): S_.append((tuple(up), tuple(shut), a, ext, curl, stuck, shake, len(S_), age))
    up_ = lambda v, m=n: tuple(1. if j < m - 1 else v if j == m - 1 else 0. for j in range(3))
    if name == 'hole': [add(shake=2 if i < 4 else 0, age=i + 1) for i in range(6)]
    elif name in ('hand', 'ribs', 'brow'): m = 6 if n < 3 else 11; [add(up_(OUT_((i + 1) / m)), shake=2) for i in range(m)]
    elif name[-4:] == 'shut':
        on = lambda v: tuple(v if j < min(n, 2) else 0. for j in range(3)); [add(up_(1.)) for _ in range(3)]; [add(up_(1.), on((i + 1) / 3)) for i in range(3)]; [add(up_(1.), on(1.)) for _ in range(3)]; [add(up_(1.), on(1 - .6 * BOTH((i + 1) / 8))) for i in range(8)]
    elif name[:4] == 'sink': m = int(name[4]); [add(tuple((1 - BOTH((i + 1) / 8)) * (j < m) for j in range(3)), (.4 * (m > 0), .4 * (m > 1), 0)) for i in range(8)]
    elif name == 'arm_up': [add(a=96 - i * .8, ext=.1 + .9 * OUT_(i / 8), stuck=False, shake=2) for i in range(1, 9)]; [add(a=89.6, stuck=False) for _ in range(3 + (level == 3))]
    elif name == 'arm_fall': [add(a=90 * (1 - (i / 5) ** 2.2), stuck=False) for i in range(1, 6)]
    elif name == 'arm_lie': [add(a=0, stuck=False) for _ in range(6)]
    elif level == 1: [add(a=0, ext=1 - (i + 1) / 7, stuck=False) for i in range(7)]
    else: [add(a=0, ext=1 - INTO(max(0, i - 1) / 11) ** .8, curl=min(1, (i + 1) / 3), stuck=False, shake=2) for i in range(13)]
    fr = [Frame(P(), 2, kit=('grave', q)) for q in S_]
    if name[-4:] == 'shut': fr[5].hit = name
    if name == 'arm_fall': fr[-1].hit = name
    return fr
