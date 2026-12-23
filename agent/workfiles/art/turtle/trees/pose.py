# pose.py: The Elder posed for scenes: his picked rig (../bodies) with teeth that can be lit or gone, a stride, a long neck, a bare back,
# and his shell alone, turned to any side. everything comes back as a Cell of ../../mobs/stage.py, its anchor at his feet
import copy, math, os, sys
if os.environ.get('PYTHONHASHSEED') != '6': os.environ['PYTHONHASHSEED'] = '6'; os.execv(sys.executable, [sys.executable, *sys.argv])  # rig's px ties fall by hash order: 6 is the picked body
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D + '/../bodies')
import elder, figure, saw, horns, kit as rk, turtle as base
from saw import SPEC, ROADS, Fig, D8, BEAT
_r = sys.modules.pop('kit'); sys.path.insert(0, D + '/../../mobs/roster')
from kit import *            # the mob kit: Clip, Act, frames, Cell
import kit as mobkit
sys.modules['rigkit'] = _r
LIT = dict(zip('@#%', 'sso'))  # a tooth that holds a blow: struck bronze
LOW_TOP_SIDE = {8: 0, 4.4: 1, .8: 2, -2.8: 3, -6.4: 4}
class Teeth:  # stands before the figure while teeth are laid: lights them, leaves them out, or lays one half only
    def __init__(s, f, k, has, lit, half=0): s.f, s.k, s.has, s.lit, s.half = f, k, has, lit, half
    def put(s, g, **o):
        if not g: return
        mid = sum(x for x, _ in g) / len(g) - 31.5
        if s.half and abs(mid) > 2 and (mid > 0) != (s.half > 0): return
        if s.k not in s.has:  # the socket it left
            x, y = max(g, key=lambda q: (q[1], -abs(q[0] - 31.5))); g = {(x, y): 'k', (x - 1, y): 'k'} if (x, y) in s.f.g else {}
        elif s.k in s.lit: g = {q: {'T': '@', 'U': '#', 'V': '%'}.get(c, c) for q, c in g.items()}
        s.f.put(g, **o)
def body(face='right', L=3, i=0, has=range(5), lit=(), mod=None, head=True, bare=False, beat=None):
    """one frame of him. mod(P) bends his rig, head=False leaves it off (long() draws one), bare: out of his shell"""
    left = face == 'left'; way = 'right' if left else face; k = 'right' if way == 'right' else 'down'
    P = copy.deepcopy({a: b for a, b in SPEC['d', k, L].items() if a != 'last'}); last = SPEC['d', k, L].get('last', lambda *a: 0); P |= dict(th=[], horn=[], body=[])
    if mod: mod(P)
    for m in (_r, horns): m.LX = abs(m.LX) * (1 if left else -1)
    f = Fig(); c, h, r, t = beat or (D8(*BEAT['d'][q])[i % 8] for q in ('chest', 'head', 'arm', 'tail')); rim = horns.SETS['e'](k, L)[0]
    def rims(F, sh, th, dy):
        if bare: return
        if k == 'right':
            for n, row in enumerate(rim): horns.thorns(Teeth(F, 4 - n, has, lit), P, k, [row], dy)
        else:
            for n, row in enumerate(rim):
                for side, idx in ((-1, (4, 3, 1, 0)[n]), (1, (4, 4, 2, 0)[n])): horns.thorns(Teeth(F, idx, has, lit, side), P, k, [row], dy)
    base.shellthorns = base.shellthorns_s = rims
    head_down = lambda F, H: (figure.SETS['a'](figure.Head(F, 31, P['head'][1] - 1, H, L, i % 8)) if head else 0)
    if way == 'down': P['last'] = lambda F, C, H, R: (last(F, C, 99, R), head_down(F, H)); base.front(f, P, c, h, r)
    elif way == 'up':
        seats = [0, 2, 2, 3, 4, 1, 2]; order = sorted(range(7), key=lambda q: saw.IN_BACK[q][1]); idx = dict(zip(order, (4, 3, 4, 2, 1, 2, 0))); real = saw.seat; at = iter(order)
        saw.seat = lambda F, x, y, l, kind, dy, flip=False: real(Teeth(F, idx[next(at)], has, lit), x, y, l, kind, dy, flip)
        keep = saw.BACK_OF_HEAD['a']
        if not head: saw.BACK_OF_HEAD['a'] = lambda *a: 0
        try: saw.behind(f, 'a', L, P, c, h, r, t, last)
        finally: saw.seat = real; saw.BACK_OF_HEAD['a'] = keep
    else:
        def domed(F, sh, seams, dy):
            if bare: return
            saw.DOME(F, sh, seams, dy); cx, cy, rx, ry, _ = P['shell']
            for x, y in sorted(saw.QUIN, key=lambda q: q[1]): saw.seat(Teeth(F, LOW_TOP_SIDE[y], has, lit), cx + x * rx / 9, cy + y * ry / 12.4 + 1, L, 'back', dy)
        base.dome_s = domed
        P['last'] = lambda F, C, H, R: (last(F, C, 99, R), figure.SIDE['a'](figure.Head(F, P['head'][1], P['head'][2] - 1, H, L, i % 8)) if head else 0); base.side(f, P, c, h, r, t)
    return Cell(paint(f, L, i, left or way == 'up', left))
def road(L, white=False):
    o = ROADS['d'][L] | dict(zip('TUV', saw.TONES[L])) | dict(zip('HIJ', figure.MUZ[L])) | dict(zip('XYZ', figure.SKINS[L])) | dict(B='b', D='p', **{q: q for q in 'wrilsoueygk'}) | LIT
    return o | {'c': 'w'} if white else o
def paint(f, L, i, white=False, flip=False, ax=32):
    g = f.rows({k: v if len(v) == 8 else v * 8 for k, v in road(L, white).items()}, i % 8); g = [q[::-1] for q in g] if flip else g
    return {(x - ax, y - 46): c for y, q in enumerate(g) for x, c in enumerate(q) if c != '.'}
def stride(a, up=0, lean=0):  # a: -1 .. 1, where the near foot is
    def go(P):
        s = 3.4 * a; l = P['leg']; P['leg'] = [(l[0][0] + s * .3, l[0][1], l[0][2]), (l[1][0] + s, l[1][1], l[1][2])]; P['far'] = P.get('far', 6) - 1.7 * s
        m = P['arm']; P['arm'] = [m[0], (m[1][0] - s * .5, m[1][1], m[1][2]), (m[2][0] - s * .9, m[2][1] - abs(s) * .2, m[2][2])]
    return go
def walk(face, n, L=3, slow=4, **o):  # n: steps taken; heavy: he hangs on each foot
    a = math.sin(n / slow * math.pi / 2); b = int(abs(a) > .75)
    return body(face, L, n // 3, mod=stride(a) if face in ('left', 'right') else None, beat=(b, b, 0, 0), **o)
SHUT = """
...XXXYYZ.....
.XXYYYYYYZZ...
XYYYYYYYYYZZ..
XYYYYYZZZYYZZ.
YYYYYZkkkkZZZ.
YYYYYYkGkZYYHI
YYYYYYZZZYYHHI
ZYYYYYYYYYYHIJ
ZYYYYZkYYYYkkJ
.ZYYYZZkkkkZZ.
...ZZZZZZZZZ..""".strip().split('\n')
OPEN = """
...XXXYYYZ.....
.XXYYYYYYYZZ...
XYYYYYYYYYYZZ..
XYYYYZZZYYYYZZ.
YYYYZkkkkZZYYHI
YYYYYkGkZYYYHHI
YYYYYZZZYYYYHIJ
ZYYYYYYYkkkkkkJ
ZYYYYYkkwwwwwk.
ZYYYYkwwrrrwk..
.ZYYYkwrrrwk...
.ZYYYkwwwwkZHI.
..ZYYYkkkkZZII.
...ZZYYYYZZZZ..
.....ZZZZZZ....""".strip().split('\n')
SKIN = {'X': 'i', 'Y': 'p', 'Z': 'n', 'H': 'e', 'I': 'i', 'J': 'p', 'G': 's'}
def skull(open_=False, glow=False):  # anchor: the back of his jaw, where the neck holds it
    rows = OPEN if open_ else SHUT; t = SKIN | ({'r': 's', 'w': 'o'} if glow else {})
    return Cell({(x - 3, y - 7): t.get(c, c) for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'})
def long(x0, y0, x1, y1, open_=False, bend=0, r=(4.2, 3.2), glow=False):
    """his head at the end of a neck that runs from his shoulders x0 y0 to x1 y1 (px from his feet), in folds"""
    n = max(2, int(math.hypot(x1 - x0, y1 - y0) / 2)); pts = []
    for j in range(n + 1):
        t = j / n; b = math.sin(math.pi * t) * bend; pts.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + b, r[0] + (r[1] - r[0]) * t))
    px = {}; ang = math.atan2(y1 - y0, x1 - x0); u, v = math.cos(ang), math.sin(ang)
    for p, q in zip(pts, pts[1:]):
        px.update(_r.cap(*p, *q, 'ippnn'))
    for (x, y) in list(px):
        if round((x - x0) * u + (y - y0) * v + abs(-(x - x0) * v + (y - y0) * u) * .3) % 5 == 0: px[x, y] = 'k'
    px = ink(px); px.update(ink({(round(x1) + a, round(y1) + b): c for (a, b), c in skull(open_, glow).px.items()})); return Cell(px)
def lay(*cells):  # the later over the earlier
    px = {}
    for c in cells: px.update(c.px)
    return Cell(px)
def moved(c, dx, dy=0): return Cell({(x + round(dx), y + round(dy)): v for (x, y), v in c.px.items()})
def tooth(x, y, tx, ty, w=2.4, t='Wei'): return ink({q: c for q, c in _r.spike(x, y, w, tx, ty, t).items()})
def shell(turn=0, has=range(5), lit=(), low=0, L=3):
    """his shell alone on the ground, turned by degrees round its middle; the anchor its front rim. low: 0 .. 1 pressed down"""
    R, H, Y = 15.5, 19 * (1 - .25 * low), 5; px = {}; back, front = [], []
    def at(th, ph): return R * math.sin(th) * math.cos(ph), -Y - H * math.cos(th) + Y * math.sin(th) * math.sin(ph)
    for ring, (th, n, ln, w, off) in enumerate(((1.36, 7, 4.6, 2.9, 0), (.78, 4, 4.8, 2.9, 25), (0, 1, 4.6, 2.8, 0))):
        for j in range(n):
            ph = math.radians(turn + off + j * 360 / n); x, y = at(th, ph); d = math.sin(ph)
            u, v = math.sin(th) * math.cos(ph), -math.cos(th) * .95 + .35 * math.sin(th) * d - (.45 if ring < 2 else 0); m = math.hypot(u, v) or 1
            l = ln * (.62 + .38 * abs(u)) if ring < 2 else ln; idx = j % 3 if ring == 0 else 3 if ring == 1 else 4
            t = 'sso' if idx in lit else 'Wei'
            if idx in has: (back if d < -.15 else front).append((y, x - u * 1.5, y - v * 1.5, x + u / m * l, y + v / m * l, w, t))
    for q in sorted(back): px.update(tooth(*q[1:]))
    dome = {}
    for y in range(-int(H + Y) - 1, 1):
        for x in range(-17, 18):
            b = (y + Y) / (H if y < -Y else Y)
            if (x / R) ** 2 + b * b <= 1: dome[x, y] = _r.tone('uwwwk', x / R * .9, max(b, -1) * .9 if y < -Y else .35 + b * .4, -.02)
    for j in range(6):
        ph = math.radians(turn + 30 + j * 60)
        if math.sin(ph) > -.25:
            for q in range(0, 25):
                x, y = at(q / 24 * 1.57, ph); p = round(x), round(y)
                if p in dome: dome[p] = 'k'
    for q in range(-10, 191, 3):
        x, y = at(1.12, math.radians(q)); p = round(x), round(y)
        if p in dome: dome[p] = 'k'
    px.update(ink(dome))
    for q in sorted(front, key=lambda a: a[0]): px.update(tooth(*q[1:]))
    return Cell(px)
def show(cells, out, k=5, w=72, h=60, cols=6):
    s = Scene(w * min(cols, len(cells)), h * -(-len(cells) // cols)); s.frame()
    for j, c in enumerate(cells): s.put(c, j % cols * w + w // 2, j // cols * h + h - 8)
    s._close(); im = s.frames[0]; im.resize((im.width * k, im.height * k), 0).save(out)
if __name__ == '__main__':
    A = [body(f, lit=range(n)) for f in ('right', 'up', 'down') for n in (0, 3)]; B = [body(f, has=range(n)) for f in ('right', 'up', 'down') for n in (0, 3)]
    C = [walk('right', n) for n in (0, 4, 8, 12)] + [body('right', bare=True), lay(body('right', head=False), long(4, -25, 24, -20, True))]
    E = [shell(a) for a in (0, 15, 30)] + [shell(0, low=1), body('left', lit=range(5)), lay(body('right', head=False), long(4, -25, 10, -31, True, glow=True))]
    show(A + B + C + E, sys.argv[1], 4)
