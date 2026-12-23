# figure.py: the turtle's figure with a drawn head on it, shared by elder.py: soft shapes, stamped px, the four facings
import math, os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import saw, kit, horns, turtle as base
from saw import SPEC, ROADS, Fig, D8, BEAT, glyph, stamp, TONES, on_side, seat, behind
from PIL import Image
SKINS = {1: 'ouw', 2: 'ipn', 3: 'ipn'}; MUZ = {1: 'sou', 2: 'eip', 3: 'Wei'}
def blob(cx, cy, rx, up, down, t='XXYYZ', p=2.3, bias=0, spot=(-.34, -.42, .5, .4)):
    """an egg: its own height above and below the middle, p over 2 squarer. the light is a round spot on the brow, the shade a rim on the far side: never a split down the middle"""
    o = {}; m = -1 if kit.LX > 0 else 1; sx, sy, sw, sh = spot
    for y in range(int(cy - up) - 1, int(cy + down) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            a, b = (x - cx) / rx * m, (y - cy) / (up if y < cy else down)
            if abs(a) ** p + abs(b) ** p <= 1:
                r = math.hypot(a + .30, b + .30) + bias; o[x, y] = t[0] if math.hypot((a - sx) / sw, (b - sy) / sh) < 1 else t[2] if r < .98 else t[3] if r < 1.16 else t[4]
    return o
class Head:
    def __init__(s, f, x, y, dy, L, i): s.f, s.x, s.y, s.dy, s.L, s.i = f, x, y, dy, L, i; s.blink = i == 6
    def skin(s, cx, cy, rx, up, down, t='XXYZZ', ink=True, **k): s.f.put(blob(s.x + cx, s.y + cy, rx, up, down, t, **k), ink=ink, dy=s.dy, keep=True)
    def put(s, rows, x, y, ink=False, d=0): s.f.put(stamp(rows.strip('\n').replace('|', '\n'), s.x + x, s.y + y), ink=ink, dy=s.dy + d, keep=True)
    def eyes(s, rows, xs, y, shut=None):
        for x in xs: s.put(shut if s.blink and shut else rows, x, y)
SETS, SIDE = {}, {}
def draw(s, face, L, i):
    way = 'right' if face == 'left' else face; k = 'right' if way == 'right' else 'down'; P = dict(SPEC['d', k, L]); last = P.pop('last', lambda *a: 0); P |= dict(th=[], horn=[], body=[])
    for m in (kit, horns): m.LX = abs(m.LX) * (1 if face == 'left' else -1)
    f = Fig(); c, h, r, t = (D8(*BEAT['d'][q])[i] for q in ('chest', 'head', 'arm', 'tail')); rim = horns.SETS['e'](k, L)[0]
    base.shellthorns = base.shellthorns_s = lambda F, sh, th, dy: horns.thorns(F, P, k, rim, dy)
    if way == 'down':
        P['last'] = lambda F, C, Hh, R: (last(F, C, 99, R), SETS[s](Head(F, 31, P['head'][1] - 1, Hh, L, i))); base.front(f, P, c, h, r)
    elif way == 'up': saw.behind(f, s, L, P, c, h, r, t, last)
    else:
        dome = saw.DOME
        def domed(F, sh, seams, dy):
            dome(F, sh, seams, dy)
            for x, y in sorted(on_side(P), key=lambda q: q[1]): seat(F, x, y + 1, L, 'back', dy)
        base.dome_s = domed; P['last'] = lambda F, C, Hh, R: (last(F, C, 99, R), SIDE[s](Head(F, P['head'][1], P['head'][2] - 1, Hh, L, i))); base.side(f, P, c, h, r, t)
    road = ROADS['d'][L] | dict(zip('TUV', TONES[L])) | dict(zip('HIJ', MUZ[L])) | dict(zip('XYZ', SKINS[L])) | dict(B='b', D='p', **{q: q for q in 'wrilsoueygk'})
    if face in ('up', 'left'): road['c'] = 'w'
    g = f.rows({k: v if len(v) == 8 else v * 8 for k, v in road.items()}, i)
    if L == 2: g = [q if not 38 <= y < 45 else ''.join('k' if c == 'W' and 'W' not in (g[y - 1][x], g[y + 1][x]) else c for x, c in enumerate(q)) for y, q in enumerate(g)]
    return [q[::-1] for q in g] if face == 'left' else g
