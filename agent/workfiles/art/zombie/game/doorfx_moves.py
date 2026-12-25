# doorfx_moves.py: what the door leaves for the game to lay, by its own level, for game.py. fist: what comes out of the gap from frame 6 of light on, 9 frames (level 3: num fire, tongues on it), laid under him and under the door (from
# the front over him, under the door); crumb: what its edge tears out of the turf; pressed1 2 (level 1): the grass it lay on, 54 frames; rot0 1 2 (level 2): the ground rots, where he pushes it
# along, where it fell, where he leapt, 66 frames; burnt0 1 2 (level 3): the same burnt, 82 frames, num: fire <x y> <high> <first and last frame>, tongues of fire_moves.py
from game import *
import doorrot as R, rot
from himfx_moves import turned_
NAMES = ('fist', 'crumb1', 'crumb2', 'crumb3', 'pressed1', 'rot0', 'rot1', 'rot2', 'burnt0', 'burnt1', 'burnt2'); ONLY = {n: ('right',) for n in ('crumb1', 'crumb2', 'crumb3', 'rot0', 'burnt0')}
class At: pass
def shot(c, t): c.t = t; c.recs = []; c.who = 'fx'; c.acts.clear(); [e(c, t) for e in list(c.each)]; return {q: v for r in c.recs for q, v in r.px.items()}
def stage_(level, seed): c = Tape(); me = Zombie(c, 88., 50., level, chains=False); c.each.clear(); random.seed(seed); return c, me
def ground(f, r): return (r, r / 2.3) if f == 'right' else (r * .68, r * .56)      # as long as the door lies there
def phases(ages, draw, num=lambda i: ()): return [Frame({'': px}, 2 * (b - a), hit='flat', num=num(i)) for i, (a, b) in enumerate(zip(ages, ages[1:])) for px in (draw(a),) if px]
def fist(f, level):
    c, me = stage_(level, 7); d = At(); d.L = level; W = R.SIZE[level][1]; d.x = me.x + 10 + level; R.fist(me, d); out = []
    R.tongue = lambda *a: None                       # level 3: it burns, by num
    for t in range(9):
        px = shot(c, t); px = {(x - 6 - level, y + 10): v for (x, y), v in px.items()}
        if f != 'right': px = turned_({(x, -y if f == 'down' else y): v for (x, y), v in px.items()}, f)
        ox, oy = dict(right=(6 + level, -10), down=(-4, -5), up=(8, -13))[f]; px = {(x + ox, y + oy): v for (x, y), v in px.items()}; skin = [q for q, v in px.items() if v in 'eu']; tip = dict(right=lambda q: q[0], down=lambda q: q[1], up=lambda q: -q[1])[f]
        x, y = max(skin, key=tip) if f == 'right' else (sum(q[0] for q in skin) / len(skin), max(skin, key=tip)[1]); x, y = (x - 4, oy) if f == 'right' else (x, y - 3 if f == 'down' else y + 4)
        out.append(Frame({'': px}, num=[f'fire {x + d:.0f} {y + e:.0f} {h}' for d, e, h in ((-4, 1, 9), (0, 0, 13), (4, 1, 7))] if level == 3 else ()))
    out[2].hit = 'fist'; return out
def rotten(f, n):
    rx, ry = ground(f, (8, 18, 26)[n]); seed = 11 + n; r = random.Random(seed); caps = [(round(math.cos(a) * rx * q), round(math.sin(a) * ry * .85 * q), i, r.choice((1, 1, 2, 3))) for i in range(max(1, round(rx / 4.5))) for a, q in ((r.uniform(0, 6.3), r.uniform(.15, .8)),)]
    G = {(a, b): (m, 'w' if m < .55 and soft(a, b, 9) > .4 else 'n' if m < .8 else 'g') for a in range(-round(rx) - 3, round(rx) + 4) for b in range(-round(ry) - 2, round(ry) + 3) for m in (math.hypot(a / rx, b / ry) + (soft(a + seed, b, seed) - .5) * .7,) if m < 1}
    def draw(k):
        grow = min(1, (k + 1) / 7) * (1 if k < 50 else max(0, 1 - (k - 50) / 16)); px = {q: v for q, (m, v) in G.items() if m < grow}
        for a, b, i, tall in caps:
            s = min(tall, (k - 6 - i) // 3) if k < 46 else tall - (k - 46) // 4
            if s > 0: px.update({(x + a, y + b): v for (x, y), v in ink({**{(p, -s): 'W' if p < 0 else 's' if p < 1 else 'u' for p in range(-(s > 1) - (s > 2), 1 + (s > 1))}, **{(0, -q): 'u' for q in range(s)}}).items()})
        return px
    return phases((0, 2, 4, 7, 10, 13, 17, 46, 50, 54, 58, 62, 66), draw)
def burnt(f, n):
    rx, ry = ground(f, (6, 22, 32)[n]); c, me = stage_(3, 3 + n); c.scorch(88, 50, rx, 82); first = shot(c, 0); k = ry / (rx / 2.4); seed = 5 + n; m = (2, 11, 15)[n]
    S = [(math.cos(i * 2.4 + seed) * rx * ((i + .5) / m) ** .5, math.sin(i * 2.4 + seed) * ry * ((i + .5) / m) ** .5, 7 + 5 * noise2(i, seed), i % 4, round(70 * (1 - .45 * i / m)) + i % 4) for i in range(m)]
    full = first if abs(k - 1) < .1 else {(x, y): first[q] for x in range(-round(rx) - 4, round(rx) + 5) for y in range(-round(ry) - 4, round(ry) + 5) for q in ((x, round(y / k)),) if q in first}
    return phases((0, 56, 60, 64, 68, 72, 77, 82), lambda t: {q: v for q, v in full.items() if t < 56 or noise2(*q, seed) > (t - 52) / 30}, lambda i: [f'fire {x:.0f} {y:.0f} {h:.0f} {a} {b}' for x, y, h, a, b in S] if not i else ())
def pressed(f):
    c, me = stage_(1, 5); d = At(); d.L, d.dim = 1, R.SIZE[1]; l, W, _ = d.dim; d.at = lambda u, v: (88 + (u if f == 'right' else v), 50 + (v if f == 'right' else u) * R.D, 1); random.seed(4); R.pressed(c, d); return phases((0, 27, 32, 37, 42, 47, 54), lambda t: shot(c, t))
def crumb(level, n): c, me = stage_(level, 0); c.t = 17 * n; R.torn(c, 88, 50, level); return [Frame({'': shot(c, 17 * n)}, 60, hit='flat')]
def moves(name, f, level):
    n = int(name[-1]) if name[-1].isdigit() else 0
    if name == 'fist': return fist(f, level)
    if name[:5] == 'crumb': return crumb(level, n)
    if name == 'pressed1': return pressed(f) if level == 1 else []
    return [] if level != (2 if name[:3] == 'rot' else 3) else rotten(f, n) if level == 2 else burnt(f, n)
