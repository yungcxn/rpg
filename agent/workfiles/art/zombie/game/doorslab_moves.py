# doorslab_moves.py: the door itself, by its own level, on the frames of door_moves.py, looked up by tick (equal frames are merged in each sheet by itself), for game.py. layers: udoor is laid before
# him, door over him, air: what its edge tears off as it falls. cdash: the lurch out of carrying, dash: out of standing with it, land after both: it lies on his back. round: it goes about him as he
# turns, 16 places, clockwise from his right. num, for the pen and the turf:
#   face <front 1, back 0> <x y> <ux uy> <vx vy> <over him 1>: the side of it we see, its middle and a px along its length and across it: dent.py draws the dents by it, drips and crumbs start on it
#   shade <x y> * 4: its shadow, the corners; fire <x y> <high> <over the door 1> <over him 1>: a tongue of fire_moves.py on it (level 3)
from game import *
import door_moves as B, him_moves as H, doorrot as R
import solid
NAMES = (*B.NAMES, 'dash', 'cdash', 'land', 'round'); ONLY = {'round': ('right',)}; BY = dict(idle1=1, walk1=1, run1=1, take1=1, idle2=2, walk2=2, run2=2, take2=2, idle3=3, walk3=3, run3=3, take3=3)
def part(r, me): return None if r.who is not me.d or r.flat else 'door' if r.z > 1.7 else 'air' if r.z > 1 or r.z < -.3 else 'udoor'
def num(me, R_, off):
    d = me.d; l, W, T = d.dim; a, n, b = d.ab(); front = solid.dot(n, solid.CAM) > 0; w = T / 2 * (1 if front else -1); see = lambda p: (p[0] - me.x + off[0], p[1] - p[2] - me.y + off[1]); x, y, z = d.at(0, 0); q = d.at(0, 0, w); m = round(x) - round(me.x) + off[0] + q[0] - x, round(y) - round(z) - round(me.y) + off[1] + (q[1] - q[2]) - (y - z); u, v = (tuple(p - q for p, q in zip(see(d.at(*k, w)), see(d.at(0, 0, w)))) for k in ((1, 0), (0, 1))); over = d.over
    out = [f'face {int(front)} {m[0]:.2f} {m[1]:.2f} {u[0]:.4f} {u[1]:.4f} {v[0]:.4f} {v[1]:.4f} {over}', 'shade ' + ' '.join(f'{x - me.x + off[0]:.1f} {y - me.y + off[1]:.1f}' for x, y, _ in (d.at(i * l / 2, j * W / 2) for i, j in ((-1, -1), (-1, 1), (1, 1), (1, -1))))]
    if d.L == 3:
        flat = abs(d.fall) > 50
        for i in range(7):
            p = (l * (.1 + .12 * i) - l / 2, (i * 5 % 7 - 3) * W * .13) if flat else (l / 2 - 4 - 4 * noise2(i, 5), (i - 3) * W * .145); x, y, z = d.at(*p)
            if not flat or i % 2: out.append(f'fire {x - me.x + off[0]:.1f} {y + flat - max(0, z) - me.y + off[1]:.1f} {(12, 8, 14, 10, 15, 8, 11)[i] * (.7 if flat else 1):.0f} {int(abs((d.yaw + 180) % 360 - 180) < 91)} {over}')
    return out
class Lurcher(B.Doorman):
    """on his back: its foot at his feet, as far over as he is"""
    into = 0; t = 0; backed = True
    def tick(s):
        p = s.live(); f = s.side_; s.t += 1
        if s.into == 'land': k = 1 - S_((s.t - 34) / 12)
        else: k = S_(s.t / 5)
        lie = min(82, max(8, p.fall + 95 * max(0, p.lean))) if f == 'right' else min(82, max(8, 1.1 * p.pitch))
        back = dict(ahead=-9 if f == 'right' else -4, aside=0, h=3 + 2 * math.sin(math.radians(lie)), yaw=B.WAY[f] + lerp(B.WALL[f], 90, min(1, lie / 50)), fall=lie, roll=0, over=1 if f != 'down' or lie > B.EDGE else 0)
        s.gate = {**B.lerp3(s.begun, back, k), 'over': back['over'] if k > .5 else s.begun['over']}
        if 0 < k < 1 and f == 'right': s.gate['h'] += 12 * math.sin(k * math.pi)
        super().tick()
def S_(k): k = max(0, min(1, k)); return k * k * (3 - 2 * k)
def lurches(name, f, level):
    class Me(Lurcher): pass
    Me.slab = level; Me.into = name
    def make(c, x, y, l, f): me = Me(c, x, y, l, f); me.rest = P(); me.p = P(); me.begun = me.guard() if name != 'cdash' else B.hung(level, f); me.t0 = 0; return me
    if name != 'land': return film(make, B.lurch, 1, f, part, lambda me: {}, num=num)[:H.DROP]
    def shifted(me): yield from B.lurch(me)
    return film(make, shifted, 1, f, part, lambda me: {}, num=num, warm=H.DROP)
def about(level):                                    # sixteen places round him: where he looks, 22.5 degrees each, down after a quarter
    P_ = [(0, B.WALL['right'], 0), (90, B.WALL['down'] - 90, B.R.SIZE[level][1] / 2 + 2), (180, -B.WALL['right'], 0), (270, -90 - B.WALL['up'], 0), (360, B.WALL['right'] - 360, 0)]
    def g(me):
        for i in range(17):
            a = i * 22.5; (a0, y0, s0), (a1, y1, s1) = next((p, q) for p, q in zip(P_, P_[1:]) if p[0] <= a <= q[0]); k = (a - a0) / (a1 - a0); r = math.radians(a)
            me.turned = (math.cos(r) * me.gap + lerp(s0, s1, k), math.sin(r) * me.gap * B.V + 1, lerp(y0, y1, k)); yield
    class Me(B.Doorman):
        slab = level; turned = (0, 0, 0)
        def put(s): d = s.d; x, y, d.yaw = s.turned; d.x, d.y, d.h, d.fall, d.roll = s.x + x, s.y + y, 0, 0, 0; d.over = int(y > 0); d.level()
    fr = film(Me, g, 1, 'right', part, lambda me: {}, num=num); return fr[:16]
def moves(name, f, level):
    if BY.get(name, level) != level: return []
    if name == 'round': return about(level)
    if name in ('dash', 'cdash', 'land'): return lurches(name, f, level)
    return B.moves(name, f, 1, slab=level, part=part, num=num, marks=lambda me: {})
