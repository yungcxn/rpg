# loadhill.py: the Shovel's set c, what heavy held ends in (plans/form-zombie.txt page 3): the load goes round him as on page 2 (shovelload.py bury), then all of it into the ground ahead: the grass swells,
# cracks, and a hill bursts up. The burst throws all who stand at it outward, a big one a step. Then the hill stands, a blocker for him, foe and shot alike, and sinks back. Nobody is held or buried
from shovelload import *
from shoveldig import rifts
import itertools
import plough as K
SIZE = {1: (16, 19), 2: (20, 24), 3: (25, 31)}         # half its width on the ground, its height
STAND = {1: 60, 2: 90, 3: 120}                         # frames it stands: 2, 3, 4 seconds
SUN = (-.62, .1, .78); DEPTH = .6
SKULLS = (('.WWWW..', 'WWWWWe.', 'WkkWke.', 'WkkWke.', 'WWkWWe.', '.eWeW..'), ('..WWWe.', '.WWWWWe', '.kkWkkW', '.kkWkke', '..WkWe.', '..WeWe.'), ('.WWWWe.', 'WWWWWWe', 'WWWkkWe', 'WWWkkke', '.eWWWe.', '..eWe..'))
def smooth(x, y, seed): return lerp(soft(x, y, seed), soft(x * .5 + 50, y * .5 + 50, seed + 1), .5)
def cells_(seed, span, R):                              # the clods it is made of: middles on a shaken grid, in px of the whole hill
    out = {}
    for i in range(-span // R - 2, span // R + 3):
        for j in range(-span // R - 3, span // R + 3): out[i, j] = (i * R + (j % 2) * R / 2 + (noise2(i, j, seed) - .5) * R * .7, j * R * .9 + (noise2(i, j, seed + 1) - .5) * R * .6, noise2(i, j, seed + 2))
    return out
def plank(l, ang):                                      # a coffin board out of it: lit along one edge, broken off at its end, a nail
    px = {}; a = math.radians(ang); ux, uy, vx, vy = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
    if vy < 0 or vy < .3 and vx > 0: vx, vy = -vx, -vy
    for i in range(round(l * 2) + 1):
        for j in range(9):
            if i / 2 > l - (0, 1, 3, 2, 4, 1.5, 0, 1, 2.5)[j] and l > 6: continue
            px[round(ux * i / 2 + vx * (j / 2 - 2)), round(uy * i / 2 + vy * (j / 2 - 2))] = 'k' if round(i / 2) == round(l * .7) and j in (4, 5) else 's' if j < 2 else 'u' if j > 6 or noise2(i // 5, j // 2, round(ang)) < .22 else 'o'
    return px
def ribbone(l, ang, bow):                               # a rib: it leaves the earth and bows in over the crown, thin at its end
    px = {}; x = y = 0.0
    for i in range(round(l * 2) + 1):
        a = math.radians(ang + bow * i / 2); x += math.cos(a) / 2; y += math.sin(a) / 2; px[round(x), round(y)] = 'W'
        if i / 2 < l * .75: px.setdefault((round(x + 1), round(y)), 'e'); 
    return px
RACK = (('board', 5, .93, -76, 15, 0), ('board', 12, .74, -38, 12, 0), ('rib', 6, .56, -112, 13, 5), ('rib', 0, .5, -116, 16, 4.6), ('rib', -6, .4, -120, 18, 4.4), ('rib', -12, .26, -122, 18, 4.4), ('board', 8, .2, 14, 10, 0))
class Hill:
    """X, Y its middle on the ground; up and wide: how much of its height and width stands now; gone 0..1: how far it has crumbled; bones: 0..1 how far they are out; boards: they still stand in it"""
    def __init__(s, L, X, Y, seed=7):
        s.L, s.X, s.Y, s.seed = L, X, Y, seed; s.w, s.h = SIZE[L]; s.up = s.wide = 0; s.gone = 0; s.bones = 1; s.boards = True; s.shiver = 0; s.loose = False; s.R = (5, 5, 6)[L - 1]; s.C = cells_(seed, s.w + 30, s.R)
        s.stuck = []
        if L == 1: s.stuck = [('shin', -9, .5), ('skull', 7, .36), ('rib', -3, .14)]
        if L == 3:                                      # skulls lie in it row over row, none on another
            n = 0
            for j in range(5):
                m = (6, 6, 5, 3, 1)[j]
                for i in range(m): n += 1; s.stuck.insert(0, (n, (i - (m - 1) / 2) * 7.4 + 2.5 * (noise2(i, j, seed) - .5), (.05, .22, .4, .62, .9)[j] + .05 * (noise2(j, i, seed) - .5)))
    def edge(s, a, b): return s.w * (1 + .13 * (smooth(round(math.degrees(math.atan2(b, a)) / 14) + 40, 5, s.seed) - .5))
    def z(s, a, b):                                     # its height over a place, whole: a round back, steep at the foot, uneven
        r = math.hypot(a, b) / s.edge(a, b)
        if r >= 1: return 0
        q = (1 - r ** 2.3) ** .72 if s.L < 3 else .3 * (1 - r ** 4) ** .5 + .7 * (1 - r ** 1.8) ** .85
        return s.h * q * (.9 + .2 * smooth(a * .55 + 30, b * .55 + 30, s.seed + 4))
    def light(s, a, b):
        e = 1.5; dx, dy = (s.z(a + e, b) - s.z(a - e, b)) / 2 / e, (s.z(a, b + e) - s.z(a, b - e)) / 2 / e; m = math.sqrt(dx * dx + dy * dy + 1); return (-dx * SUN[0] - dy * SUN[1] + SUN[2]) / m
    def tone(s, a, v, r, lit):                          # one px of its face: a clod lit from the upper left, the crack under it black
        near_ = sorted((math.hypot(a - x, (v - y) * 1.1), x, y, n) for x, y, n in (s.C[i, j] for i in range(round(a / s.R) - 2, round(a / s.R) + 3) for j in range(round(v / s.R / .9) - 2, round(v / s.R / .9) + 3) if (i, j) in s.C))[:2]
        d, x, y, n = near_[0]; q = lit * .95 - ((a - x) * .55 + (v - y) * .75) / s.R * .55 + (n - .5) * .3
        if near_[1][0] - d < .75 and (a - x) + (v - y) > -1: return 'k'
        return 'k' if q < .02 else 'n' if q < .22 else 'w' if q < .5 else 'u' if q < (1, 1, 1.06)[s.L - 1] else 'o'
    def sod(s, a, b, r): return r < {1: .5, 2: 0, 3: 0}[s.L] + .22 * (smooth(a * .8 + 20, b * .8 + 20, s.seed + 9) - .5)      # the lawn it tore up with it, on its crown
    def at(s, a, k):                                    # a thing at a px across and k of its height on the side we see: where in the view
        w = s.w * .97; b = 0 if k > .9 else math.sqrt(max(0, (w * w - a * a))) * (1 - k ** 1.7); zz = s.z(a, b); return a * s.wide, b * DEPTH * s.wide - zz * s.up, s.light(a, b)
    def body(s, t=0):
        px = {}; W = round(s.w * 1.1); wide, up = s.wide, s.up; jit = s.shiver and (t % 2 * 2 - 1)
        for A in range(-round(W * wide), round(W * wide) + 1):
            a = A / max(.1, wide); last = None
            for i in range(-W * 2, W * 2 + 1):
                b = i / 2; r = math.hypot(a, b) / s.edge(a, b)
                if r >= 1: continue
                z0 = s.z(a, b); zz = z0 * up; full = b * DEPTH - z0; v = b * DEPTH * wide - zz; Y = round(v); y0 = Y if last is None else min(last + 1, Y)
                lost = s.gone and smooth(a * .7 + 9, full * .7 + 40, s.seed + 6) < s.gone * 1.25 - .25 * (b / s.w)
                if not lost:
                    if s.sod(a, b, r): c = 'l' if s.light(a, b) > .55 + .3 * noise2(round(a), round(b), 3) else 'g'
                    elif s.sod(a, b - 2.5, r): c = 'k' if noise2(round(a), 1, s.seed) > .3 else 'w'
                    else: c = s.tone(a, full, r, s.light(a, b))
                    for y in range(y0, Y + 1): px[A + (jit if y < -4 else 0), y] = c
                last = Y
        return px
    def things(s, t, behind=False):
        out = {}; k = s.bones
        if k <= 0: return out
        if s.L == 2:
            for kind, a, h, ang, l, bow in RACK:
                if behind != (h > .8): continue
                x, y, lit = s.at(a, h); g = plank(l * k, ang) if kind == 'board' else {(X, round(Y * (.3 + .7 * min(1, s.up)))): v for (X, Y), v in ribbone(l * k, ang, bow).items()}
                if kind == 'board' and not s.boards: continue
                out.update({(round(x) + X, round(y) + Y): v for (X, Y), v in ink(g).items()})
            return out
        for kind, a, h in s.stuck:
            if h > .9 * k + .1 and k < 1: continue
            x, y, lit = s.at(a, h); g = grid(SKULLS[(kind if s.L == 3 else 0) % 3] if s.L == 3 or kind == 'skull' else BONES[kind]); shade = {} if lit > .55 else dict(W='e', e='u') if lit > .12 else dict(W='u', e='w')
            out.update({(round(x) + X, round(y) + Y): v for (X, Y), v in ink({q: shade.get(v, v) for q, v in g.items()}).items()})
        return out
    def whole(s, t): px = s.things(t, True) if s.L == 2 else {}; px.update(ink(s.body(t))); px.update(s.rubble() if s.up > .3 or s.loose else {}); px.update(s.things(t)); return px
    def rubble(s):                                     # what rolled to its foot
        out = {}
        for i in range(9 + 2 * s.L):
            a = math.radians(-14 + 208 * (i + .7 * noise2(i, 1, s.seed)) / (9 + 2 * s.L)); q = s.edge(math.cos(a), math.sin(a)) * s.wide * (.95 + .14 * noise2(i, 2, s.seed)); r = 1 + (noise2(i, 3, s.seed) > .45) + (noise2(i, 4, s.seed) > .8); x, y = round(math.cos(a) * q), round(math.sin(a) * q * DEPTH)
            out.update({(x + X, y + Y - r + 1): v for (X, Y), v in ink({(X, Y): 'o' if X + Y <= -r and math.cos(a) < .3 else 'u' if X + Y < 1 and math.cos(a) < .7 else 'w' if X < 1 else 'n' for X in range(-r, r + 1) for Y in range(-r, r + 1) if math.hypot(X, Y) <= r + .3}).items()})
        return out
    def draw(s, sc, t):
        if s.up <= 0: return
        px = s.whole(t); w = s.w * s.wide * min(1, .3 + s.up)
        s.up < .1 or sc.flat(Cell({(a, b): 'g' for a in range(-round(w) - 4, round(w) + 10) for b in range(-round(w * .6), round(w * .6) + 5) if ((a - 3) / (w + 5)) ** 2 + ((b - 1) / (w * .6 + 3)) ** 2 < 1 and (a / s.w) ** 2 + (b / s.w / .6) ** 2 > .85}), s.X, s.Y); sc.put(Cell(px, True), s.X, s.Y, shadow=False)

class Crab(K.Mob):                                     # the game's crab, with its blow: jab 0.. is the frame of it
    jab = None
    def cell(s):
        if s.jab is None or s.stunned > 0 or s.big: return super().cell()
        q = CRAB('jab')[min(len(CRAB('jab')) - 1, int(s.jab))]; return q.flip() if s.f < 0 else q
def mob(c, x, y, way=None, speed=1.2, big=False): f = Crab(c, x, y, big); f.way = way or (x, y); f.speed = speed; f.dir = 'left' if x > c.me.x else 'right'; return f
def torn(c, X, Y, w, H):                                # the ground under it: bare earth, the grass takes it back once the hill is gone
    seed = 11
    def d(sc, t):
        k = 0 if H.left is None else (t - H.left) / 44
        if H.up <= 0 and H.left is None or k >= 1: return
        px = {}
        for a in range(-w - 3, w + 4):
            for b in range(-round(w * .6) - 2, round(w * .6) + 3):
                m = math.hypot(a / w, b / w / DEPTH) + .4 * (smooth(a, b, seed) - .5)
                if m < 1.04 and smooth(a + 30, b * 1.4, seed + 2) * .8 + .5 * (1 - m) > k * 1.35 - .3: px[a, b] = 'k' if noise2(a // 2, b, seed) < .12 else 'w' if smooth(a, b * 1.3, 4) < .56 else 'u' if m < .9 else 'g'
        sc.flat(Cell(px), X, Y)
    c.each.insert(0, d)
class Swell:                                            # what goes in lifts the grass: a mouth in the ground that swallows, then a green hump that cracks from its crown
    def __init__(s, c, L, X, Y): s.c, s.L, s.X, s.Y = c, L, X, Y; s.w = SIZE[L][0] * .92; s.mouth = 0; s.h = 0; s.crack = 0; s.on = True; s.shake = False; s.ray = [i * 360 / (5 + L) + 25 * noise2(i, 6) for i in range(5 + L)]; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        if s.mouth > 0:                                 # seen from above: black, its far wall lit, a torn rim
            r = s.mouth; px = {}
            for a in range(-math.ceil(r) - 3, math.ceil(r) + 4):
                for b in range(-math.ceil(r * .6) - 2, math.ceil(r * .6) + 3):
                    m = math.hypot(a, b / DEPTH) / r + .5 * (smooth(a * 1.3 + 9, b * 1.3, 8) - .5)
                    if m < 1.25: px[a, b] = 'k' if m < .95 and b > -r * .3 else 'w' if m < .95 else 'u' if m < 1.12 else 'g'
            sc.flat(Cell(px), s.X, s.Y)
        if s.h < 1: return
        px = {}; W = round(s.w); jx = (t % 2) * 2 - 1 if s.shake else 0
        zf = lambda a, b: s.h * max(0, 1 - (math.hypot(a, b) / s.w) ** 2) ** .8 * (.8 + .4 * smooth(a * .6, b * .6, 3))
        for a in range(-W, W + 1):
            last = None
            for i in range(-W * 2, W * 2 + 1):
                b = i / 2; r = math.hypot(a, b) / s.w
                if r >= 1: continue
                Y = round(b * DEPTH - zf(a, b)); lit = -(zf(a + 1, b) - zf(a - 1, b)) * SUN[0] * .5 - (zf(a, b + 1) - zf(a, b - 1)) * .12; v = 'g' if lit < -.05 or r > .8 and noise2(a, i // 2, 5) > .45 or noise2(a // 2, i // 3, 5) > .88 else 'l'
                if r < s.crack:
                    for q, th in enumerate(s.ray):
                        off = (math.degrees(math.atan2(b, a)) - th - 22 * (soft(r * 14, q * 9, 4) - .5) * 2 + 180) % 360 - 180; m = abs(math.radians(off)) * r * s.w; wd = 2.1 * (s.crack - r) + .3
                        if m < wd: v = 'k'; break
                        if m < wd + 1: v = 'u' if off > 0 else 'w'
                for y in range(Y if last is None else min(last + 1, Y), Y + 1): px[a + (jx if y < -3 else 0), y] = v
                last = Y
        edge = {q for q in ink(px) if q not in px}; px.update({q: 'k' if s.h > 6.5 or q[0] > s.w * .5 else 'g' for q in edge if (q[1] > -1 and q[0] > -s.w * .3) or s.h > 6.5}); sc.put(Cell(px, True), s.X, s.Y, shadow=False, z=-9)
def feed(c, kind, px, x0, y0, X, Y, T, peak, S, n, seed):           # one of the load on its way into the ground: up with the blade, over, down into the mouth, and it is gone in there
    tx, ty = X + (noise2(seed, 1) - .5) * 9, Y + (noise2(seed, 2) - .5) * 4; way = 1 if X > x0 else -1
    def d(k, sc):
        q = k / T
        if k > T + 2: return
        turn = (k // 3) % 4; g = {((x, y), (-y, x), (-x, -y), (y, -x))[turn if way > 0 else -turn]: v for (x, y), v in px.items()}; q_ = min(1, q); up = 8 * (1 - q_) + 4 * peak * q_ * (1 - q_) - 4 * max(0, k - T)
        if up < 5: g = {p: v for p, v in g.items() if p[1] - up <= 1}
        g and sc.put(Cell(g, True), lerp(x0, tx, q_), lerp(y0, ty, q_), lift=up, shadow=up > 6, z=3)
        if k == round(T): S.mouth = min(5 + 1.6 * S.L, S.mouth + 11 / n); S.h = min(6, S.h + 6 / n); c.burst('uuwk', tx, ty, 1, 2, 1.1, lift=1.5, shape='chip', rest=10, life=14, glow=False); c.jolt = max(c.jolt, 1)
    fx(c, round(T) + 4, d)
def sodpx(seed, L):                                     # a piece of the lawn thrown up: grass on top, roots and earth under it
    w = 3 + seed % 3; return ink({(x, y): ('l' if y == -2 else 'g') if y < 0 else 'w' if (x + y + seed) % 3 else 'u' for x in range(-w, w + 1) for y in range(-2, 3) if abs(x) <= w - max(0, y) * 1.4 - (y == -2)})
def away(H, f): dx, dy = f.x - H.X, (f.y - H.Y) / DEPTH; m = math.hypot(dx, dy) or 1; return dx / m, dy / m, m
def push(c, H, reach, power, up, struck, size=1.2):    # the hit: whoever the breaking ground reaches goes straight away from its middle, a big one a step
    for f in list(c.foes):
        ux, uy, m = away(H, f)
        if f.hidden or f in struck or m > reach + f.w * .8 or f.lift > 14: continue
        struck.append(f); p = power * (1 if not f.big else 1.45); f.grip = None; f.hit(ux * p, uy * p * .62, up=up, spin=(15 + 4 * H.L) * (1 if ux >= 0 else -1), stun=44 if not f.big else 34, size=size); f.big and c.go(stagger(f)); f.vx, f.vy = ux * p * (.95 if f.big else 1), uy * p * (.6 if f.big else .62)
def stagger(f):                                         # a big one: off its balance, a step back, and one more
    w = f.f
    for i, k in enumerate((.1, .22, .3, .26, .16, .04, -.08, -.14, -.12, -.04, .05, .08, .04, 0)): f.lean = -k * w; f.x -= .7 * w * (i in (2, 3, 4, 9, 10)); yield
    f.lean = 0
def solid(c, H):                                        # a blocker: nobody comes nearer than its foot, he neither
    while H.on:
        for f in [*c.foes, c.me]:
            if f.hidden or f.lift > 26: continue
            A = H.w * H.wide + f.w * .75 + 1; B = H.w * H.wide * DEPTH + (15 if f.y > H.Y else 3); dx, dy = (f.x - H.X) / A, (f.y - H.Y) / B; m = math.hypot(dx, dy)
            if m < 1 and f is c.me: f.x = H.X - A * math.sqrt(1 - dy * dy) * (1 if f.x < H.X else -1); continue
            if m < 1: m = m or .01; f.x, f.y = H.X + dx / m * A, H.Y + dy / m * B
        yield
def struck_(H, x, y, up, way):                          # what lands on it ends in it
    c = H.c; c.burst('uuwk', x, y + 1, up, 9, 1.9, 0 if way > 0 else 180, 130, lift=1.7, shape='chip', rest=18, life=20, glow=False); c.puff(x + 2 * way, y + 2, up, 5, 'uuwn', 14, vx=.5 * way); H.shiver = 5; c.jolt = max(c.jolt, 2)
def jabs(f, H, times=2, gap=9):                         # it strikes at him and only finds the hill
    for i in range(times):
        for j in range(9):
            if f.stunned > 0 or f.hidden: f.jab = None; return
            f.held_ = True; f.jab = j / 9 * len(CRAB('jab'))
            if j == 5: struck_(H, f.x + 9 * f.f, f.y, 7, -f.f)
            yield
        f.jab = None
        for _ in range(gap):
            if f.stunned > 0: break
            yield
    f.held_ = False
def shot(c, f, H):                                      # a big one fires at him: the ball ends in the hill
    if f.stunned > 0 or f.hidden: return
    f.held_ = True; f.dir = 'left' if f.x > H.X else 'right'; w = f.f
    for i in range(7): f.lean = -.14 * (i + 1) / 7 * w; yield
    f.lean = .1 * w; x, y, up = f.x + 14 * w, f.y, 15; c.muzzle(x, y, up, 0, .4, w); ball = {(a, b): 'k' if a * a + b * b > 5 else 's' if a + b < -1 else 'o' for a in range(-2, 3) for b in range(-2, 3) if a * a + b * b < 8}
    b1 = (f.y - H.Y) / DEPTH; stop = H.X + -w * math.sqrt(max(4, (H.w * .86) ** 2 - b1 * b1)); go = [x]
    c.each.append(lambda sc, t: sc.put(Cell({**{(-w * (3 + i), j): 's' if i < 3 else 'o' if i < 6 else 'u' for i in range(9) for j in range(-(i < 5), 1 + (i < 3))}, **ball}, True), go[0], y, lift=up, z=1) if go[0] is not None else None); n = 0
    while (stop - go[0]) * w > 4 and H.on: go[0] += 4 * w; up -= .25; n += 1; f.lean = .1 * w * max(0, 1 - n / 5); yield
    go[0] = None; struck_(H, stop, f.y + 1, up, -w); c.burst('spark', stop, f.y + 1, up, 8, 2, 0 if -w > 0 else 180, 130, lift=1.2, life=12); f.lean = 0; yield from wait(8); f.held_ = False
def burst(me, H, S):                                    # it breaks out of the ground: five frames, higher than it stays, then it drops onto itself
    c, L, X, Y = me.c, H.L, H.X, H.Y; H.on = True; S.on = False; done = []; torn(c, X, Y, H.w, H); c.each.append(H.draw); rnd = random.Random(L * 5)
    for i, (wide, up) in enumerate(((.62, .75), (.82, 1.24), (.95, 1.34), (1.04, 1.14), (1.1, .9), (1.05, .94), (1.0, 1.04), (1, 1))):
        H.wide, H.up = wide, up; H.bones = min(1, .5 + i * .14)
        if i == 0:
            c.jolt = 6 + L; c.go(solid(c, H)); m = 12 + 3 * L
            for j in range(m): a = j / m * math.tau + .2; q = H.w + (4, 14)[j % 2]; spout(c, X + math.cos(a) * q, Y + math.sin(a) * q * DEPTH, (4 + 2.5 * L + 5 * noise2(j, 3)) * (1 - .4 * (j % 2)), L, j % 2)
            for j in range(5 + 2 * L): a = j / (5 + 2 * L) * math.tau + rnd.uniform(-.3, .3); p = rnd.uniform(1.3, 2.5) + .2 * L; c.pieces.append(Piece(sodpx(j, L) if j % 3 != 2 else ink(clod(2, j)), X + math.cos(a) * 8, Y + math.sin(a) * 5, H.h * .8, math.cos(a) * p, math.sin(a) * p * .5, rnd.uniform(2.2, 4) + .3 * L, g=.34, spin=rnd.choice((-.25, .2, .3)), rest=24 + j))
            for j in range(2 + L): a = j / (2 + L) * math.tau + 1; k = ('bone', 'rib', 'skull', 'shin', 'board')[j if L > 1 else j * 3 % 4]; c.pieces.append(Piece(ink(grid(BONES[k])), X, Y + math.sin(a) * 4, H.h, math.cos(a) * 1.9, math.sin(a), rnd.uniform(3.4, 4.6), g=.34, spin=.25, rest=26 + 3 * j))
            c.burst('uuwk', X, Y, H.h * .7, 14 + 6 * L, 2.6, lift=2.8, shape='chip', rest=24, life=30, glow=False)
        if i == 1:
            push(c, H, H.w + 21, 2.7 + .35 * L, 3 + .25 * L, done); c.stop = 2 + (L > 1); c.flash = 2 if L == 3 else 0
            for j in range(4 + L): a = j / (4 + L) * math.tau + .5; c.puff(X + math.cos(a) * (H.w + 8), Y + math.sin(a) * (H.w + 8) * DEPTH, 3, 4 + L * .7, DUST[L], 24, vx=math.cos(a) * 1.7, vy=math.sin(a) * .8, vu=.2)
        yield
    [c.go(after(12 + 2 * i, S_gone(f, 1 if f.x > X else -1))) for i, f in enumerate(done) if not f.big and f not in me.keep]
def crumbs(H):                                          # it never lies quite still: earth runs down it
    c = H.c
    while H.on:
        if H.shiver: H.shiver -= 1
        if c.t % 13 == 4: a = (noise2(c.t, 1) - .4) * H.w * 1.3; c.bit(H.X + a, H.Y + H.w * .45, H.h * .6 * (1 - abs(a) / H.w), a * .03, .25, 0, .1, 26, 'uwk', shape='chip', rest=10, glow=False)
        yield
def flap(c, H):                                         # level 2, as it settles: the coffin in it falls open, a board to every side slams down: the second push
    X, Y, n = H.X, H.Y, 7; A = [(i + .5) / n * math.tau for i in range(n)]; l = 17; H.shiver = 9
    def d(k, sc):
        if k > 58: return
        up = min(1, (k + 1) / 6); f = 0 if k < 8 else min(1, ((k - 7) / 4) ** 1.8)
        for i, a in enumerate(A):
            if k > 44 and (k + 3 * i) % 4 < 2: continue
            ux, uy = math.cos(a), math.sin(a) * DEPTH; s_, c_ = math.sin(f * math.pi / 2), math.cos(f * math.pi / 2); vx, vy = ux * s_, uy * s_ - c_; m = math.hypot(vx, vy) * (l - 5 * noise2(i, 4)) * up; o = 13 * EASE['out'](max(0, min(1, (k - 10) / 6))) * (.6 + .6 * noise2(i, 8)); x, y = X + ux * (H.w * .9 + o), Y + uy * (H.w * .9 + o) + 1; tw = min(1, o / 7) * (72 + 30 * noise2(i, 12)) * (-1 if i % 3 == 1 else 1)
            if m >= 2: g = Cell(ink(plank(m, math.degrees(math.atan2(vy, vx)) + tw)), True); sc.put(g, x, y, shadow=False, z=(1 if uy > 0 else -1) if f < 1 else 0) if f < 1 else sc.flat(g, x, y)
    fx(c, 60, d)
    for k in range(12):
        if k > 7: H.up = lerp(1, .84, (k - 7) / 4)
        if k == 11:
            H.boards = False; hit_ = []; push(c, H, H.w + 15, 2.7, 2.8, hit_, 1); [c.go(after(13, S_gone(f, 1 if f.x > X else -1))) for f in hit_ if not f.big]; c.jolt = 6; c.stop = 2
            for a in A: ux, uy = math.cos(a), math.sin(a) * DEPTH; x, y = X + ux * (H.w + 13), Y + uy * (H.w + 13); c.puff(x, y, 2, 4.5, DUST[2], 18, vx=ux * .9, vy=uy * .5, vu=.15); c.burst('uuwk', x, y, 1, 3, 1.4, math.degrees(a), 90, lift=1.5, shape='chip', rest=18, life=18, glow=False)
        yield
def skulls(c, H):                                       # level 3, as it breaks up: its skulls go out to every side and strike whom they meet
    H.shiver = 12; yield from wait(9); n = len(H.stuck); H.stuck = []; c.jolt = 6; c.stop = 2; struck = []
    for i in range(n): a = (i + .4 * noise2(i, 9)) / n * math.tau; v = 2.8 + 1.1 * noise2(i, 4); Lump(c, 'skull', ink(grid(SKULLS[i % 3])), H.X + math.cos(a) * H.w * .8, H.Y + math.sin(a) * H.w * .8 * DEPTH, 4 + 9 * noise2(i, 6), math.cos(a) * v, math.sin(a) * v * .6, 1.5 + noise2(i, 5), 1.7)
    c.burst('uuwk', H.X, H.Y, H.h * .6, 26, 2.6, lift=2, shape='chip', rest=24, life=26, glow=False); [c.puff(H.X + math.cos(a) * H.w, H.Y + math.sin(a) * H.w * DEPTH, 6, 6, DUST[3], 22, vx=math.cos(a) * 1.3, vy=math.sin(a) * .6, vu=.2) for a in (.4, 1.5, 2.6, 3.7, 4.8, 5.9)]
def sink(c, H, n=30):                                   # it goes back: runs apart from the top, what is hard in it lies there last
    u0 = H.up; H.loose = True
    for i in range(n):
        q = (i + 1) / n; H.up = max(.04, u0 * (1 - q ** 1.4)); H.gone = .8 * q ** 1.5; H.wide = 1 + .06 * q; H.shiver = 1 if i % 9 < 3 else 0
        if i % 2 == 0: a = noise2(i, 3, 2) * math.tau; c.burst('uuwk', H.X + math.cos(a) * H.w * .8, H.Y + math.sin(a) * H.w * .5, H.h * H.up * .5, 2, .9, math.degrees(a), 90, lift=.6, shape='chip', rest=16, life=18, glow=False)
        if i % 8 == 2: a = noise2(i, 5, 2) * math.pi; c.puff(H.X + math.cos(a) * H.w, H.Y + math.sin(a) * H.w * .6, 2, 4.5, DUST[H.L], 20, vx=math.cos(a) * .5, vu=.12)
        yield
    H.on = False; H.gone = 1; H.left = c.t; c.until = max(getattr(c, 'until', 0), c.t + 45)
    for i in range(22 if H.L < 3 else 6):                                 # the bones, then not even they
        H.bones = 1 if i < 12 or i % 4 < 2 else 0; H.loose = H.bones; yield
    H.up = 0
def stand_(me, H, deed=None):                           # the hill's own time, beside all else
    c, L = me.c, H.L; T = STAND[L]; c.go(crumbs(H))
    if L == 1: yield from wait(T); yield from sink(c, H, 26)
    if L == 2: yield from wait(46); yield from flap(c, H); yield from wait(T - 58); yield from sink(c, H, 30)
    if L == 3: yield from wait(T - 9); yield from skulls(c, H); yield from sink(c, H, 24)
def drive(me, stages, rush=None, say=True):             # heavy held: round and round as before (shovelload.py bury); let go: the whole load into the ground ahead of him
    c, sh, L = me.c, me.sh, me.level; x_ = me.x; keys.press('heavy', stages); yield from to(me, OVER, 6, 180 - (180 - REST[L]), 'both', at=AT[L]); n = stages + 1; seen_ = {}; st = [0]; me.ring = 0
    def ring(sc, t):
        if me.ring <= 0: return
        for i in range(round(me.ring * (4 + L))):
            kind, px, _ = what(min(3, 1 + int(me.ring)), L, i % 7 + (i % 5 == 0)); a = math.radians(me.wa) + .34 + i * .37; r = 31 + 3 * L + 3 * math.sin(i * 2.1) + 2 * (i // 9); k = (t // 3 + i) % 4; sc.put(Cell({((x, y), (-y, x), (-x, -y), (y, -x))[k]: v for (x, y), v in px.items()}, True), me.x + math.cos(a) * r, me.y + 1 + math.sin(a) * r * .55, lift=7 + 3 * math.sin(i * 1.7 + t * .2), z=1)
    c.each.append(ring)
    def each(q, W):
        x, y = sh.tip(.97); me.wa = W; me.ring = q * n; sh.heap = min(3, 1 + me.ring); W_ = int(q * n)
        if q * stages >= st[0] + .97 and st[0] < stages: st[0] += 1; keys.stage(st[0])
        def hit(f): d = 1 if f.x > me.x else -1; f.hit((.9 + .3 * W_) * d, (f.y - me.y) * .05, up=1.4 + .4 * W_, stun=26, spin=16, size=1)
        cutting(me, seen_.setdefault(W_, []), hit, 6, True)
        for f in c.foes:
            if not f.hidden and f not in seen_[W_] and me.ring > .6 and abs(math.hypot(f.x - me.x, (f.y - me.y) / .55) - 33 - 3 * L) < 9 and c.t % 5 == 0: seen_[W_].append(f); hit(f)
        if c.t % 3 == 0: c.burst('uuwk', x, me.y + y * .5 + 4, 2, 2 + W_, 1.6, lift=1.4, shape='chip', rest=16, life=18, glow=False); spout(c, x, me.y + (y + 5) * .8 + 1, 4 + 3 * L, L)
        c.jolt = max(c.jolt, 1 + (W_ > 1))
    d0 = me.dir; yield from turning(me, n, each=each); me.dir = d0; sh.ang = me.wa if me.f > 0 else 180 - me.wa; sh.short = 1; keys.let('heavy'); keys.say('let go: all of it into the ground'); rush and rush()
    X, Y = round(me.x + (40 + 4 * L) * me.f), round(me.y + 1); H = Hill(L, X, Y); H.c = c; H.on = False; H.left = None; me.hill = H; me.keep = getattr(me, 'keep', []); S = Swell(c, L, X, Y); trail(me, 9, 5); total = round(me.ring * (4 + L)); me.ring = 0
    for i in range(total): kind, px, _ = what(3, L, i); a = me.wa * math.pi / 180 + .34 + i * .37; feed(c, kind, px, me.x + math.cos(a) * 33, me.y + math.sin(a) * 16, X, Y, 11 + 12 * i / total, 34 + 8 * noise2(i, 3), S, total, i)
    g = me.play(Key(P(sink=0, lean=-.16, head=(0, -1), near=(1, -18), far=(4, -16), feet=((-4, 0), (4, 0))), 6, 0, 'out'), Key(FLUNG, 5, 6, 'into')); a0 = sh.ang % 360 - 360; sh.back = False; in_ = math.degrees(math.atan2(12, X - me.x - 14))
    for i in range(11): next(g, None); sh.ang = lerp(a0, -95, EASE['out'](min(1, (i + 1) / 6))) if i < 6 else lerp(-95, in_, EASE['into']((i - 5) / 5)); sh.short = 1; sh.heap = 0 if i > 8 else 3; sh.cut = 3 if i > 8 else None; yield
    next(g, None); c.thud(X, Y, 1); c.stop = 2; yield from wait(11); rifts(c, X, Y, SIZE[L][0] + 13, 6 + L, 40); me.rest = hang(L)     # the last of it is in: he wrenches the blade out and is off
    def heave():
        for i in range(15): S.mouth = max(0, S.mouth - 1.4); S.h = 6 + (4 + 2 * L) * EASE['both']((i + 1) / 15); S.crack = max(0, (i - 3) / 11) * 1.0; S.shake = i > 5; c.jolt = max(c.jolt, 1 if i > 5 else 0); i % 4 == 1 and c.burst('uwgk', X, Y, S.h, 3, 1.2, lift=1.6, shape='chip', rest=10, life=14, glow=False); yield
        yield from burst(me, H, S); yield from stand_(me, H)
    c.go(heave()); yield from to(me, OVER, 5, -40, 'out', -6); sh.cut = None; yield from rest(me, 9); me.x = x_
def round_(f, H, end):                                  # not over it: round it
    f.held_ = False; w = 1 if f.x > H.X else -1
    for p in ((H.X + w * (H.w * .75 + 6), H.Y + H.w * .6 + 16), (H.X - w * H.w * .7, H.Y + H.w * .6 + 17), end):
        while p is end and H.up > 0 and not f.hidden: f.held_ = True; yield
        f.held_ = False; f.way = p
        while abs(f.x - p[0]) + abs(f.y - p[1]) > 5 and not f.hidden and f.stunned <= 0: yield
def come(c, *foes, n=20):                               # scene.py enter, from further out: nothing of them on the first frame
    K_ = [(f, f.x, f.y, f.way, f.speed) for f in foes]
    for side, edge in ((-1, -22), (1, 200)):
        S = [k for k in K_ if (k[1] >= c.me.x) == (side > 0)]; m = max([abs(edge - k[1]) for k in S] or [0])
        for f, x, y, _, _ in S: f.x = x + side * m; f.speed = m / n; f.way = (x, y)
    for _ in range(n + 2):
        if all(abs(f.x - x) < 3 for f, x, *_ in K_): break
        yield
    for f, x, y, way, v in K_: f.way, f.speed, f.x = way, v, x; f.dir = 'left' if x > c.me.x else 'right'
def around(X, w, right=14): return dict(right=(X + w + right, 58), up=(X + 3, 57 - (w + 13) * .6), down=(X - 3, 57 + w * .6 + 11), left=(X - w - 5, 57 - 17), low=(X + w + 4, 71))
def c_held(L):
    c, me, sh = pick(L, 46, 56); X = 86 + 4 * L; w = SIZE[L][0]; T = around(X, w); near_f = mob(c, 84 + 3 * L, 57)
    Q = [mob(c, X + 16, 17), mob(c, X - 10, 96), mob(c, 16, 22)] + ([mob(c, 166, 86)] if L == 3 else [])
    def rush():
        for f, k in zip((near_f, *Q), ('right', 'up', 'down', 'left', 'low')): f.way = T[k]; f.speed = max(1.5, math.dist((f.x, f.y), T[k]) / 26)
    def comes(x, y, at, wait_, jab, end=None, speed=2.6, big=False):
        f = mob(c, x, y, at, speed, big); H = me.hill; f.held_ = True; yield from wait(wait_); f.held_ = False
        while abs(f.x - at[0]) + abs(f.y - at[1]) > 5: yield
        if big: yield from shot(c, f, H); yield from wait(26); yield from shot(c, f, H); return
        yield from jabs(f, H, jab)
        if end and not f.hidden: f.speed = 1.5; yield from round_(f, H, end)
    def go():
        keys.say('heavy held: the load goes round with him'); yield from come(c, near_f, *Q); yield from me.stand(2); yield from drive(me, L, rush)
        H = me.hill
        while not H.on: yield
        keys.say('a hill bursts up: all are thrown off')
        if L == 1:
            c.go(comes(196, 58, (X + w + 9, 58), 6, 1, (me.x + 36, 59))); yield from wait(36); keys.say('it blocks: who wants him has to go round')
        if L == 2:
            c.go(comes(200, 58, (X + w + 9, 58), 4, 2)); c.go(comes(X + 60, 122, (X + w + 1, 75), 8, 1)); c.go(comes(X + 20, -14, (X - 2, 57 - (w + 12) * .6), 24, 0)); yield from wait(36); keys.say('nothing comes through it')
            while H.boards: yield
            keys.say('it settles: the boards drop, a second push')
        if L == 3:
            c.go(comes(214, 58, (X + w + 38, 58), 0, 0, big=True, speed=2)); yield from wait(36); keys.say('no shot and no claw comes through')
            c.go(comes(X + 60, -20, (X + w - 4, 38), 0, 3)); c.go(comes(X + 70, 122, (X + w + 3, 75), 16, 2)); yield from wait(40); keys.say('he can not walk over it either'); keys.stick(1); x0 = me.x
            yield from itertools.islice(walk(me, 60, speed=1.4), 34); keys.stick(); yield from walk(me, x0 - me.x, speed=1.8, turn=False)
            while H.stuck: yield
            keys.say('it breaks up: its skulls strike as well')
            yield from wait(36)
        while not H.loose: yield
        L < 3 and keys.say('then it sinks back, the bones last')
        while H.on: yield
        if L == 1:
            f = [q for q in c.foes if not q.hidden]; yield from ready(me, 7); keys.say('and by then he is ready'); yield from hold(lambda: f and f[0].y < 70 and near_(me, 46), 60); yield from scoop(me); [q.wreck(1.7, 11, 1) for q in f]
            for _ in me.go(46 - me.x, 0, speed=1.6, turn=False, hold=dict(near=(4, -8), far=(8, -9), lean=-.04)): sh.heap = max(0, sh.heap - .12); yield
            sh.heap = 0; me.x = 46; yield from ready(me, 5)
        else: yield from wait(22 if L == 2 else 4); flee(c); yield from ready(me, 8)
        keys.say(); yield from me.stand(3)
    return ended(c, go())
def c_big(L):
    c, me, sh = pick(L, 46, 56); X = 46 + 40 + 4 * L; w = SIZE[L][0]; B = mob(c, 146, 57, speed=1, big=True); Q = [mob(c, X + 12, 18), mob(c, X - 8, 95)]
    def rush():
        B.way = (X + w + 4, 58); B.speed = 1.4
        for f, p in zip(Q, ((X - 8, 57 - (w + 13) * .6), (X - 3, 57 + w * .6 + 11))): f.way = p; f.speed = 1.7
    def go():
        keys.say('heavy held, against a big one'); yield from come(c, B, *Q); yield from me.stand(2); yield from drive(me, 2, rush); H = me.hill
        while not H.on: yield
        keys.say('the small ones fly, it goes back a step'); yield from wait(36); keys.say('now the hill is between them'); B.dir = 'left'; yield from shot(c, B, H)
        while H.boards: yield
        keys.say('it settles: a second push'); B.way = lambda: (me.x + 20, 58)
        while not H.loose: yield
        keys.say('for 3 seconds it came no nearer'); B.held_ = True; yield from wait(9); B.held_ = False; flee(c)
        while H.up > 0: yield
        yield from wait(2); keys.say(); yield from ready(me, 8); yield from me.stand(3)
    return ended(c, go())
SCENES = dict(c_held=c_held, c_big=c_big); LEVELS = dict(c_big=(2,))
if __name__ == '__main__':
    from PIL import Image; import show; o = Image.new('RGB', (200, 74), show.RGB['l'])
    for L in (1, 2, 3):
        H = Hill(L, 0, 0); H.up = H.wide = 1
        for y in range(74):
            for x in range(66): pass
        X, Y = (28, 92, 160)[L - 1], 54; w = H.w
        for a in range(-round(w) - 4, round(w) + 10):
            for b in range(-round(w * .6), round(w * .6) + 5):
                if ((a - 3) / (w + 5)) ** 2 + ((b - 1) / (w * .6 + 3)) ** 2 < 1: o.putpixel((X + a, Y + b), show.RGB['g'])
        for (x, y), v in H.whole(0).items(): o.putpixel((X + x, Y + y), show.RGB[v])
    b = Image.new('RGB', (1200, 444 + 74)); b.paste(o.resize((1200, 444), 0), (0, 0)); b.paste(o, (0, 444)); b.save(ROOT + '/agent/scratch/zombie/loadhill/hills.png')
