# tube_moves.py: the old screen itself, by its own level, on the frames of telly_moves.py, looked up by tick, for game.py. layers: utube is laid before him, tube over him. its glass is a hole: the pen
# (glass.py) draws what is in it, before this. there1 2 3, back1 2 3 and their _end: by the cable let out. home1 home2: after there_end; b: after back_end, t: after take. take, takeh: after heavy.
# turn: it stands, 36 ways of 10 degrees (0 at us, 9 to the right), for what the game moves by itself; round: 36 places about him at the full cable. num, px from his feet, for the pen and the rope:
#   over <1: before him>; glass <ox oy> <ux uy> <vx vy> (glass.py; no line: it looks away); mid <x> <y> <low>: the middle of its glass, seen or not, and how far under it the ground is (guest.py);
#   plug <x y> <high>: where the cable goes in; shade <x y> <rx ry>; looks <x y>: the way on the ground its light falls
from game import *
import solid, telly as T, telly_moves as M
D = M.D; STEP = dict(yaw=10, tip=6, roll=20); COUNTS = ('there', 'back', 'there_end', 'back_end')
NAMES = (*(n for n in M.NAMES if n not in COUNTS), *(f'{n}{i}' for n in COUNTS for i in (1, 2, 3)), 'home1b', 'home2b', 'home1t', 'home2t', 'takeh', 'turn'); ONLY = dict(round=('right',), turn=('right',))
def facing(yaw, tip, roll, base):
    q = {k: round(v / STEP[k]) * STEP[k] for k, v in dict(yaw=yaw, tip=tip, roll=roll).items()}; a, n = solid.stand(q['yaw']); b = math.radians(base); ax = (-math.sin(b), math.cos(b), 0)
    if q['tip']: a, n = (solid.spin(e, ax, q['tip']) for e in (a, n))
    return solid.spin(a, n, q['roll']) if q['roll'] else a, n
@functools.lru_cache(maxsize=None)
def pictured(L, a, n):
    """the set round its middle, ink and all, with holes for its glass"""
    size = T.LV[L]['box']; b = solid.cross(n, a); pt = lambda u, v, w: tuple(a[i] * u + b[i] * v + n[i] * w for i in range(3))
    class s(T.Telly):
        def __init__(s): s.L, s.m, s.t = L, 'white', 0
        def inside(s, X, Y): return '*'
    keep = T.pic; T.pic = lambda *q: '*'
    try: me = s(); g = ink(solid.box(size, a, n, lambda *q: me.tex(*q)))
    finally: T.pic = keep
    under = {}
    for way, tones in T.LIMBS[L]:
        pts = [solid.see(*pt(*q)) for q in way[1:]]; one = {}
        for i, (p, q) in enumerate(zip(pts, pts[1:])): line(one, p, q, 1, tones[min(i, len(tones) - 1)])
        under.update(one if way[0] == 'rod' else ink(one))
    return {q: c for q, c in {**under, **g}.items() if c != '*'}, pt
class Tube(M.Cabler):
    def set_(s, sc):
        S = s.S; L = s.tube; a, n = facing(S['yaw'], S['tip'], S['roll'], s.base); g, pt = pictured(L, tuple(a), tuple(n)); gx, gy = s.ground(); h, w, _ = T.LV[L]['box']; x, y = round(gx), round(gy * D); up = round(S['z'] + h / 2); over = y >= -1
        g = {(p, q - up): c for (p, q), c in g.items()}; g = {k: c for k, c in g.items() if k[1] <= 5} if S['z'] < 1 else g
        s.N = dict(x=x, y=y, up=up, over=over, pt=pt, n=n, z=S['z']); sc.who = 'tube' if over else 'utube'; sc.put(Cell(g, True), s.x + x, s.y + y, lift=s.lift, shadow=False, z=1.4 if over else -1); sc.who = s
def part(r, me): return r.who if r.who in ('tube', 'utube') else None
def num(me, R, off):
    q = me.N; L = me.tube; h, w, d = T.LV[L]['box']; pt = q['pt']; see = lambda p: (p[0] + q['x'] + off[0], p[1] * D - p[2] + q['y'] - q['up'] + off[1]); axis = lambda v: (v[0], v[1] * D - v[2]); out = [f"over {int(q['over'])}"]; gu, gv = T.GLASS[L][:2]
    if solid.dot(q['n'], solid.CAM) > .02: o = see(pt(gu, gv, d / 2)); u, v = axis(pt(1, 0, 0)), axis(pt(0, 1, 0)); out.append('glass ' + ' '.join(f'{e:.2f}' for e in (*o, *u, *v)))
    x, y = see(pt(gu, gv, d / 2)); high = pt(gu, gv, d / 2)[2] + q['up']; out.append(f"mid {x:.2f} {y:.2f} {3 - y if me.side_ == 'right' else high:.2f}")
    p = pt(-h * .2, 0, -d / 2); x, y = see(p); r = w * .6 + 2 - min(4, q['z'] * .1); out.append(f"plug {x:.1f} {y:.1f} {max(0, p[2] + q['up']):.1f}"); out.append(f"shade {q['x'] + off[0]} {q['y'] + off[1]} {r:.1f} {2.6 + L * .5:.1f}"); out.append(f"looks {q['n'][0]:.2f} {q['n'][1]:.2f}"); return out
def moves(name, f, level, count=1):
    if name == 'turn': return [Frame({'': pictured(level, *map(tuple, facing(i * 10, 0, 0, 0)))[0]}) for i in range(36)]
    base = name
    if name[:-1] in COUNTS: base, count = name[:-1], int(name[-1])
    came = base[-1] if base[-1] in 'bth' and base != 'home' and (base[:4] == 'home' or base == 'takeh') else ''; base = base[:-1] if came else base; Tube.came = came
    return M.moves(base, f, 1, tube=level, part=part, num=num, marks=lambda me: {}, count=count, cls=Tube)
