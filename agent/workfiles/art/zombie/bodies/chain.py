# chain.py: a chain as an entity: points on the ground plane (x right, y down the screen) with a height z, verlet, 60 fixed ticks a second.
# seen at (x, y - z). only the first links rise, to the ring they hang from. no random number in it: the same steps give the same chain
import math
LINK, SLACK = 3.0, 2.0      # px between two joints: pulled straight, pushed together (rings slide into each other, they never stretch)
LINKS = {'wrist': 8, 'ankle': 9}  # links of a chain; two of one length drag as one
GRAVITY = 0.22              # px a tick a tick
SLIDE = 0.055               # what the ground takes from a lying joint's speed each tick, px; below it the joint stands still
SKIDS = 1.0                 # px a tick: faster than this the ground takes more, by the square (the game runs him faster than the films: his iron slid 40 px past him as he stopped)
AIR = 0.985                 # speed kept a tick
END_MASS, END_SLIDE = 3.0, 1.4  # the iron at the end: heavier than a joint, held harder by the ground
ROUNDS = 24                 # passes over the links a tick
APART, APART_END = 4.5, 6.5  # two chains lie side by side, never in one another: joint to joint, and round the iron at an end
STILL = 0.02                # a joint that would move less than this stays
class Chain:
    def __init__(s, pts, end=END_MASS):
        s.p = [list(q) for q in pts]; s.o = [list(q) for q in pts]; n = len(s.p)
        s.w = [0.0] + [1.0] * (n - 2) + [1.0 / end]
    def tick(s, anchor):
        p, o, w, n = s.p, s.o, s.w, len(s.p)
        old = [q[:] for q in p]
        for i in range(1, n):
            vx, vy, vz = ((p[i][k] - o[i][k]) * AIR for k in range(3))
            if p[i][2] <= 0.3:
                v = math.hypot(vx, vy); f = SLIDE * (END_SLIDE if i == n - 1 else 1) * max(1.0, v / SKIDS) ** 2; m = max(0.0, v - f) / v if v else 0.0; vx *= m; vy *= m
            p[i] = [p[i][0] + vx, p[i][1] + vy, max(0.0, p[i][2] + vz - GRAVITY)]
        p[0] = list(anchor)
        for _ in range(ROUNDS):
            for i in range(n - 1):
                a, b = p[i], p[i + 1]; d = [b[k] - a[k] for k in range(3)]; l = math.sqrt(sum(q * q for q in d)) or 1e-6
                t = LINK if l > LINK else SLACK if l < SLACK else None
                if t is None or w[i] + w[i + 1] == 0: continue
                e = (l - t) / l / (w[i] + w[i + 1])
                for k in range(3): a[k] += d[k] * e * w[i]; b[k] -= d[k] * e * w[i + 1]
            for i in range(1, n):
                if p[i][2] < 0: p[i][2] = 0.0
        s.taut(old)
        for i in range(1, n):
            if max(abs(p[i][k] - old[i][k]) for k in range(3)) < STILL and math.dist(old[i], p[i - 1]) <= LINK + 0.01: p[i] = old[i][:]
        s.o = old
    def taut(s, o):
        """from the ring outward, once: no link is ever longer than LINK. it gives no speed: where a joint was goes along"""
        for a, b, was in zip(s.p, s.p[1:], o[1:]):
            l = math.dist(a, b)
            if l > LINK:
                for k in range(3): m = a[k] + (b[k] - a[k]) * LINK / l - b[k]; b[k] += m; was[k] += m
def apart(a, b):
    """after both have ticked: lying joints that are too near are pushed off each other along the ground; it gives them no speed"""
    for i in range(2, len(a.p)):
        for j in range(2, len(b.p)):
            p, q = a.p[i], b.p[j]
            if p[2] > 1 or q[2] > 1: continue
            near = APART_END if i == len(a.p) - 1 or j == len(b.p) - 1 else APART; dx, dy = q[0] - p[0], q[1] - p[1]; d = math.hypot(dx, dy)
            if d >= near - 0.1: continue
            if d < 1e-6: dx, dy, d = 0.0, 1.0, 1.0
            w = a.w[i] + b.w[j]; m = min(0.5, (near - d) * 0.5)
            for c, n, k, s in ((a, i, dx, -1), (a, i, dy, -1), (b, j, dx, 1), (b, j, dy, 1)):
                t = 0 if k is dx else 1; v = s * k / d * m * c.w[n] / w; c.p[n][t] += v; c.o[n][t] += v
    a.taut(a.o); b.taut(b.o)
RING = ('yWy', 'Wkb', 'ybb')   # a link lying flat: a ring with its hole
END = {'ring': ('.oW..', 'o..u.', 'o....', 'u..u.', '.uu..'), 'bolt': ('.ooo.ou', 'ouuwuuu', 'wwwwwww', 'ouwouuw', 'uuwuuu.', '.wwwww.')}
def draw(ch, end='ring', front=None):
    """-> [(ground y, {(x, y): letter})], a piece a link, from the ring to the end"""
    out = []; p = ch.p; n = len(p)
    def stamp(rows, x, y):
        w, h = len(rows[0]), len(rows); X, Y = round(x - (w - 1) / 2), round(y - (h - 1) / 2)
        return {(X + i, Y + j): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'}
    for i in range(n - 1):
        (ax, ay, az), (bx, by, bz) = p[i], p[i + 1]; g = {}
        if i % 2 == 0:                                                    # a link on its edge: a short bar from joint to joint
            for k in range(6): g[round(ax + (bx - ax) * k / 5), round(ay - az + (by - bz - ay + az) * k / 5)] = 'y' if k < 4 else 'b'
        else: g = stamp(RING, (ax + bx) / 2, (ay - az + by - bz) / 2)
        out.append(((ay + by) / 2, g))
    out.append((p[-1][1], stamp(END[end], p[-1][0], p[-1][1] - p[-1][2])))
    return out
