# w_shout.py: The Shout. air is never drawn: the field is. a one long surf of torn turf, he walks it over the field step by step, b every blow comes a
# second time a stride on: he himself, a hole in the flying straw (w_shout_echo.py); at last from the far edge, and the grass between stands up and parts, c the
# field comes to him and hangs before his chest as a turning knot, then all of it goes one way. SCENES: the clips (w_shout_look, _a, _b, _c.py); SHAPES: frames of them.
from w_shout_turf import *
Pose = mane.Pose
class Straw(mane.Gear):                              # what he wears: grass plaited round his arms, it streams with the air | 1 one forearm | 2 both forearms | 3 shins too, long loose ends
    def __init__(s, level, c=None): super().__init__(); s.l, s.c = level, c; s.fore = (('lg', 'uw'), ('lg', 'gn'), ('sl', 'lg'))[level - 1]; s.shin = ('lg', 'gn') if level == 3 else None; s.blow = (-1, -.3)
    def on(s, man):
        q = {}; t = (s.c.t if s.c else 0) * .6
        for n in range(2 if s.l > 1 else 0):
            x, y = man.elbow[n]
            for j in range(3 + 2 * (s.l == 3)): q[round(x + s.blow[0] * j), round(y + s.blow[1] * j + math.sin(t + j) * .6)] = 'l' if j < 3 else 's' if s.l == 3 else 'g'
        return q
def rows(f): return np.array([f(y) for y in range(H)])[:, None]
def hump(y0, n, lo, k): return lambda gy: lo + k * math.sin(max(0, min(1, (gy - y0) / n)) * math.pi)
def lane(a, x0, y, h, front, sh=.3, bend=.2, seed=3, run=None, open_=0.0, k=1.0):      # the field from x0 to its front laid one way; open_: how much wider a px on
    th = bend * np.sin(XX / 25 + YY / 19); hh = h + np.maximum(0, XX - x0) * open_; M = np.clip((XX - x0) / 26, 0, 1) * np.clip((front - XX) / 6, 0, 1) * np.clip((hh - np.abs(YY - y) + 10 * noise(XX / 14, np.full_like(XX, 2.0), seed)) / 12, 0, 1) * k
    return comb(a, M, np.cos(th), np.sin(th), shine=sh * 1.6 * (noise(XX / 30 + YY / 40, YY / 13, seed + 4) - .5) - .05, run=run, seed=seed)
def slabs(a, lit, q, way=0): [sod(a, lit, x, y, w, seed=abs(s), ang=g, way=way, under=s < 0) for x, y, w, g, s in q]      # (x, y, w, turn, seed: below 0 it lies on its back)
def shade_(a, q): [put(a, (((XX - x) / (w * .5)) ** 2 + ((YY - y) / (w * .13)) ** 2 < 1) & (a == Z['l']), 'g') for x, y, w in q]
def groove(a, x0, x1, y, seed=1, to=None):                    # two heels were dragged here from x0 to x1: one behind the other, deep where they stand, thin and broken where they began
    n = round(abs(x1 - x0)); f = 1 if x1 > x0 else -1
    for dy, late in ((4, .3), (-1, 0)):
        for i in range(round(n * late), n):
            x = round(x0 + f * i); q = i / n; Y = round(y + dy + 3 * (noise(x / 11, 2.0 + dy, seed) - .5) - 1.5 * q); w = q * 1.3 * (.5 + noise(x / 3, 5.0 + dy, seed))
            if to is not None and (x - to) * f > 0: break
            if noise(x / 4, 9.0 + dy, seed) > .25 + .5 * q or not (0 <= x < W and 2 <= Y < H - 4): continue
            a[Y, x] = Z['n']; a[Y + 1:Y + 1 + round(w), x] = Z['w' if noise(x / 3, 1.0, seed) > .5 else 'n']; a[Y + 1 + round(w), x] = Z['g']
            if q > .7 and i % 3 == 0: a[Y - 1 - i % 2, x] = Z['u']
def drawn(x, y, wide=1.0):                           # the flow to one place: from far off side by side, near him all into it
    dx, dy = XX - x, (YY - y) / .6; d = np.hypot(dx, dy); far = np.clip(dx / 120, 0, 1); u, v = unit(-dx - 30 * far * wide, -dy * (1 - .55 * far)); return u, v * .6, d
def inward(a, x, y, r0, r1, k=1.0, run=None, half=.5):          # the field ahead of him drawn to one place, narrow at him, wide far off
    u, v, d = drawn(x, y); th = np.arctan2((YY - y) / .6, XX - x); wob = .7 + .6 * noise(np.cos(th) * 3 + 20, np.sin(th) * 3 + 20, 3); side = np.clip((XX - x + 14 - np.abs(YY - y) / half * .55 + 22 * (noise(YY / 7, XX * 0 + 4, 8) - .5)) / 24, 0, 1); M = np.clip((d - r0) / 14, 0, 1) * np.clip((r1 * wob - d) / 40, 0, 1) * k * side
    comb(a, M, u, v, shine=.5 * (noise(XX / 22, (YY - y) / (4 + np.maximum(0, XX - x) / 9) + 30, 5) - .5), run=run)
def field_gone(x0): return np.clip((XX - x0 - 30 * (noise(YY / 13, XX * 0 + 2, 7) - .5) - 9 * (noise(YY / 4, XX / 6, 8) - .5)) / 10, -1, 1) - .5 * (noise(XX / 9, YY / 5, 21) > .8)
def clip(name):
    import importlib; mod, fn = ('look', 'look_all') if name == 'look' else name.split('_'); return lambda: getattr(importlib.import_module(f'w_shout_{mod}'), fn)()
SCENES = {n: clip(n) for n in ('look', 'a_rule', 'a_fight', 'b_rule', 'b_fight', 'c_rule', 'c_fight')}
SHAPES = {n: (clip(w), f) for n, w, f in (('look_1', 'look', 18), ('look_2', 'look', 53), ('look_3', 'look', 122), ('a_birth', 'a_fight', 250), ('a_peak', 'a_fight', 288), ('a_end', 'a_fight', 344), ('b_birth', 'b_rule', 26), ('b_peak', 'b_fight', 290), ('b_end', 'b_fight', 333), ('c_birth', 'c_fight', 244), ('c_peak', 'c_fight', 268), ('c_end', 'c_fight', 314))}
