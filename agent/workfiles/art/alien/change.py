# change.py: the change of body, a bud, through all seven picks. What hangs on him swings up and shuts over him, the bundle turns once, the next one opens out of it.
# python3 build.py change; the four old bodies' folds are body.py's, here the four new ones
import math
import scene, alien, body, body_levels, body_cast, body_wire, body_lamp, body_pale
from scene import P, EASE, Cell, ink, lerp
stage = scene.stage
CHAIN = ('greyc', 'casta', 'skirtb', 'wirea', 'shella', 'lampb', 'palec')
OLD = dict(greyc='grey', skirtb='skirt', shella='shell'); STOUT = ('shell', 'lampb', 'palec', 'casta')
_folds = body.folds
NEW = dict(
    greyc=lambda l: _folds('grey', l)[:2],            # his horns are splinters: none of them shuts
    casta=lambda l: [(((2, -4), (6, -3), (9, -2), (11, -1)), 5, ((9, 1), (13, -9), (2, -17), (-8, -25)), 8, 'sou', 's', 'w', True), (((1, -3), (4, -2), (7, -1), (9, 0)), 4, ((3, 1), (-9, -6), (-3, -14), (10, -21)), 8, 'ouw', None, 'w', True)] + ([(((3, -17), (6, -20), (10, -22), (13, -22)), 4, ((5, -2), (13, -9), (11, -21), (3, -31)), 7, 'uww', None, None, False)] if l > 1 else []),
    wirea=lambda l: [(((x0, -20), (x0 + 5, -18), (x0 + 8, -10), (x0 + 7, -3)), 2.6, u, 4.4, 'bnn', 'W', 'i', front) for x0, u, front in ((2, ((2, 1), (7, -8), (4, -19), (-2, -29)), True), (3, ((6, 1), (12, -9), (8, -21), (0, -31)), True), (4, ((9, 0), (16, -10), (12, -23), (3, -33)), False))[:1 + l]] + [(((0, -12), (4, -9), (5, -6), (5, -3)), 5, ((0, 1), (6, -8), (5, -18), (0, -27)), 10, 'nkk', None, None, False)],
    lampb=lambda l: [(((3, -24), (7, -25), (10, -23), (12, -20)), 6, ((3, 1), (9, -8), (8, -21), (1, -33)), 11, 'bbn', 's', 's', True), (((3, -20), (8, -19), (12, -16), (14, -12)), 5, ((5, 1), (14, -8), (14, -19), (9, -29)), 7, 'sou', 's', 'n', False)] + ([(((2, -12), (6, -9), (8, -6), (8, -3)), 4, ((8, 0), (17, -7), (18, -16), (15, -23)), 6, 'bbn', 's', 's', False)] if l > 1 else []),
    palec=lambda l: [(((1, -20), (6, -17), (8, -11), (6, -4)), 6, ((1, 1), (8, -7), (8, -19), (1, -31)), 13, 'WWy', None, None, True)] + [(((3, -12), (8, -11), (11, -7), (12, -3)), 3, ((7, 0), (15, -8), (14, -19), (7, -27)), 4, 'ybn' if l < 3 else 'Wyb', 'k' if l > 2 else 'n', None, l > 2)] * (l > 1))
LEAF = dict(casta='sou', wirea='bin', lampb='sbn', palec='WWy'); GLOW = dict(casta='oo', wirea='iW', lampb='sW', palec='Wy')
body.folds = lambda kind, l: NEW[kind](l) if kind in NEW else _folds(OLD.get(kind, kind), l)
body.LEAF.update(LEAF, **{k: body.LEAF[q] for k, q in OLD.items()}); body.GLOW.update(GLOW, **{k: body.GLOW[q] for k, q in OLD.items()})
class Changer(scene.Alien):
    bundle = None; nu = None
    def cell(s): return Cell(dict(s.bundle), True) if s.bundle else super().cell()
    def draw(s, sc):
        nu = s.nu; s.nu = None if s.p.hide else nu
        try: super().draw(sc)
        finally: s.nu = nu
    def change(s, B):
        A, l = s.kind, s.level; tall = (.86, 1, 1.12)[l - 1]; hung = {}; s.calm = False
        s.under.append(lambda _: hung.get('back')); s.over.append(lambda _: hung.get('front'))
        def low(e): s.p = P(sink=6 * e, head=(0, 5 * e), hide=body.HANGS if e > .2 else ())
        for i in range(9): o = 1 - EASE['both']((i + 1) / 9.5); hung['back'], hung['front'] = body.shut(A, l, o, tall, .12); low(1 - o); yield
        hung.clear()
        for cut in (9, 1, -7, -20): s.bundle = half(A, B, l, tall, cut); yield
        s.bundle = None; s.kind = B; s.nu = None
        for i in range(11):
            if i == 1: body.aside(s, body.LEAF[A], (4, 8, 12)[l - 1], 1.6, 18, lift=2.2); body.aside(s, 'turf', 6, 1.4, 18)
            o = EASE['both'](min(1, (i + 1) / 9.5)); hung['back'], hung['front'] = body.shut(B, l, o, tall, .1) if i < 9 else ({}, {}); low(1 - EASE['out'](min(1, (i + 1) / 9))); yield
        s.under.pop(); s.over.pop(); s.p = s.rest = scene.REST.get(B, P()); s.calm = True
def half(A, B, l, tall, cut):                       # the bundle as it turns: left of the seam the old one, right of it the next
    out = {}; seam = lambda y: cut + round(1.4 * math.sin(y * .3))
    for kind, here in ((A, lambda x, y: x < seam(y)), (B, lambda x, y: x >= seam(y))):
        q = OLD.get(kind, kind); core = {(x, y): 'n' for x in range(-8, 9) for y in range(-34, 1) if (x / 8) ** 2 + ((y + 8) / 10) ** 2 < 1 or q in STOUT and (x / 4) ** 2 + ((y / tall + 14) / 11.5) ** 2 < 1}
        b, f = body.shut(kind, l, 0, tall); out.update({p: c for p, c in {**b, **core, **f}.items() if here(*p)})
    out = body.lumps(out)[0]
    for (x, y) in list(out):
        if x == seam(y): out[x, y] = 'k'
        elif l > 1 and x == seam(y) + 1 and out[x, y] != 'k': out[x, y] = body.GLOW[B][0] if l == 3 or y % 5 < 2 else out[x, y]
    return ink(out)
def swap(level):
    c = stage.Stage() if hasattr(stage, 'Stage') else scene.Stage(); me = Changer(c, 88, 72, CHAIN[0], level)
    def go():
        for B in CHAIN[1:] + CHAIN[:1]: yield from me.stand(6); yield from me.change(B)
    return c.film(go(), n=7 * 30)
SCENES = dict(swap=swap); LEVELS = {}
