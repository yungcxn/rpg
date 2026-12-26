# boulderhead.py: the Boulderhead, three sets: a The Field Gives Stones, b Do Not Stop the Stone, c The Rut (agent/plans/weapons.txt)
# the stone has a place of its own round him: u ahead of him, v to his side (the viewer's, looking right), z up. the mast runs from his hand to it
from arms import *
import keys
from show import Piece
EASE['drop'] = lambda t: t ** 2.6
rnd = random.Random(11); pick = lambda l, *q: q[l - 1]
RAD = (6, 7.5, 10)                                      # the stone, by level
CUES = []                                               # what is heard: (frame, word)
def cue(c, word): CUES.append((len(c.sc.frames), word))
DARKER = dict(l='g', g='n', s='o', o='u', u='w', e='o', W='y', y='b', b='n', w='k', n='k', p='n', r='w', i='r', k='k')
def turf(c, x, y):                                      # the ground's own tone there, one step darker: rims on grass, sand, heath alike
    p = c.sc.ground; x, y = round(x), round(y); return DARKER.get(BACK.get(p.getpixel((x, y))[:3], 'l'), 'g') if 0 <= x < p.width and 0 <= y < p.height else 'g'
class Him(Hero):                                        # he can lean: his feet stay, his head goes
    lean = 0
    def px(s): q = super().px(); l = s.lean; return q if abs(l) < .5 else {(x + round(l * min(1, max(0, -y - 2) / 18)), y): v for (x, y), v in q.items()}
    def hand(s, off=False): a, b = super().hand(off); return a + round(s.lean * .4), b
    def face(s):                                        # the box of his face: nothing of the weapon is drawn over it
        q = s.px(); t = min(y for _, y in q); xs = sorted(x for x, y in q if t + 3 <= y <= t + 10); m = xs[len(xs) // 2]; return m - 6, t + 2, m + 6, t + 13
# ---- the three heads and the mast
def lump(a, r, seed, k=.2): return r * (1 - k + 2 * k * soft(20 + math.cos(a) * 5, 20 + math.sin(a) * 5, seed))      # an uneven rim
def stone(r, roll, skin='field', seed=3):               # a round stone that turns: its skin goes round, the light stays up left
    px = {}; R = math.ceil(r * 1.2) + 1; tones = dict(field='Wybn', tan='sEuw', pale='Wyyb', clean='Wyyb')[skin]
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            d = math.hypot(x, y); a = math.atan2(y, x) - roll; rim = lump(a, r, seed)
            if d > rim: continue
            q = d / rim; p, t = math.cos(a) * d + 40, math.sin(a) * d + 40; l = (x * .55 + y * .85) / r + (soft(p * 1.1, t * 1.1, seed + 5) - .5) * .9
            c = tones[0 if l < -.62 else 1 if l < .12 else 2 if l < .72 else 3]
            if skin == 'field' and math.cos(a - .9) * d > r * .5 + soft(p, t, seed + 9): c = 'g' if l < .5 else 'n'
            elif skin == 'pale' and soft(p * .8, t * .8, seed + 9) > .62: c = 'u' if l < .4 else 'w'
            elif abs(soft(p * .9, t * .9, seed + 2) - .5) < .035 and q < .85: c = tones[3]
            px[x, y] = 'o' if c == 'E' else c
    return px
def head(l, roll):
    if l == 1:                                          # a field stone, moss on it, bound with two turns of hemp
        px = stone(RAD[0] + .8, roll, 'field')
        for (x, y) in list(px):
            u, v = x * math.cos(roll) + y * math.sin(roll), -x * math.sin(roll) + y * math.cos(roll)
            if abs(v - u * .35) < 1.05: px[x, y] = 'u' if (int(u) + (v > u * .35)) % 2 else 'w'
        return ink(px)
    if l == 2:                                          # a hewn block set crosswise like a mallet, dark, two rusted hoops with rivets, a corner gone
        def f(u, v):
            if abs(u) > 6.2 or abs(v) > 8.4 or u - v < -12.6: return
            lit = (u * math.cos(roll) - v * math.sin(roll)) * .55 + (u * math.sin(roll) + v * math.cos(roll)) * .85
            if 3.4 < abs(v) < 6.4: return 'W' if abs(abs(u) - 3) < .7 and abs(abs(v) - 4.9) < .7 else 's' if lit < -5 else 'o' if lit < 2 else 'u'
            return 'y' if lit < -3.6 else 'b' if lit < 2.6 and soft(u + 30, v + 30, 4) < .7 else 'n'
        return ink(shape(f, math.degrees(roll), (9, 9)))
    px = {}                                             # a millstone: a pale wheel, a gold tyre and eye, its furrows turn
    for x in range(-11, 12):
        for y in range(-11, 12):
            d = math.hypot(x, y)
            if d > 10.3: continue
            a = math.atan2(y, x) - roll; lit = x * .55 + y * .85
            if d > 8.6: c = 'W' if lit < -7 else 's' if lit < 3 else 'o' if lit < 7.5 else 'u'
            elif d < 1.6: c = 'k'
            elif d < 3.4: c = 's' if lit < 1 else 'o'
            else:
                g = (a * 4 / math.pi + d * .13) % 1; c = 'b' if g < .2 else 'W' if g < .62 and lit < 3.5 else 'y'
                if (a % math.tau) < .5 and d > 5: c = 'b'                 # the chip by which one sees it turn
            px[x, y] = c
    return ink(px)
def mast(l, hx, hy, sx, sy, butt=4):                    # hand to stone, on screen; behind the hand its foot sticks out a little
    L = math.hypot(sx - hx, sy - hy); ang = math.degrees(math.atan2(sy - hy, sx - hx)) if L > 1 else 0; flip = 1 if math.cos(math.radians(ang)) >= 0 else -1
    def f(u, v):
        if u < -butt or u > L: return
        v *= flip; e = L - RAD[l - 1] - u; w = pick(l, 1.1, 1.6, 2.1)
        if abs(v) > w + (.9 if 0 <= e < 3.4 or -butt <= u < -butt + 2 else 0): return
        if 0 <= e < 3.4 or -4 < u < -1: return pick(l, 'so', 'yb', 'so')[int(u) % 2]
        if l == 1 and -1 <= u < 2.5: return 'so'[int(u) % 2]
        if u < -butt + 2: return pick(l, 'w', 'y', 's')
        if l > 1 and abs(u - L * .42) < 1: return pick(l, '', 'y', 's')
        return ('u' if v < 0 else 'w') if l == 1 else 'o' if v < -.4 else 'u' if v < 1 or l == 3 else 'w'
    return blob(f, ang, (L + 3, 4), (0, 0))
BITS = (('ouuw', 'chip', 'ggnn', 'leaf'), ('Wsoou', 'shard', 'ybbn', 'chip'), ('WWWy', 'dot', 'ssou', 'splinter'))
def sheds(c, l, x, y, up, n=6, power=1.6, lift=1.4, way=None, wide=360, life=24, z=3):      # clods and moss; sparks and splinters; flour and straw
    a, b, d, e = BITS[l - 1]; e = 'quill' if e == 'splinter' else e; d = d if d != 'ggnn' or c.place in ('grass', 'lawn') else 'uwwk'
    c.burst(a, x, y, up, max(1, round(n * .6)), power, way, wide, lift=lift, shape=b, streak=5 if l == 2 else 0, rest=12, life=life if l != 2 else life * .7); n > 1 and c.burst(d, x, y, up, max(1, round(n * .45)), power * 1.1, way, wide, lift=lift * 1.2, shape=e, streak=0, rest=20, life=life)
    if l == 3: [c.puff(x + rnd.uniform(-4, 4), y, up + rnd.uniform(0, 3), rnd.uniform(2.5, 4), 'WWyy', 14, vx=rnd.uniform(-.5, .5) * power, vu=.2, z=z) for _ in range(max(1, n // 4))]
# ---- him and the stone in one timeline
class Rig:
    def __init__(s, c, x, y, level, dir='right'):
        s.c, s.l, s.r = c, level, RAD[level - 1]; s.h = Him(c, x, y, level, dir=dir); s.life = pick(level, 5, 5, 6); s.last = -99; s.ran = 0; s.vt = 0; c.place in ('sand', 'beach', 'heath') and setattr(c, 'thud', functools.partial(c.thud, turf=False)); s.h.solid = False; s.face = dir; s.u, s.v, s.z = -18, -1, 21; s.pose = None; s.roll = .4; s.spin = 0; s.on = True; s.front = False; s.way = []; s.smear = False; s.met = set(); s.cut = None; s.seen = None; s.wide = 1; s.dust = 1; s.low = None; s.sub = []; s.drag = False
        s.tail = Chain(pick(level, 5, 4, 3), 2, .4); c.acts.append(s); s.solid = False; s.hang = 0; lay(c, {}, 0, 0, 1)
    def flat(s, u, v): return {'right': (u, v * .6), 'left': (-u, v * .6), 'down': (-v, u * .82), 'up': (v, -u * .82)}[s.face]      # his way -> the ground on the screen
    @property
    def f(s): return -1 if s.face == 'left' else 1
    def at(s, u=None, v=None): a, b = s.flat(s.u if u is None else u, s.v if v is None else v); return s.h.x + a, s.h.y + b
    def tick(s):
        if not s.on: s.seen = None; return
        x, y = s.at(); z = s.z + s.h.lift; up = s.h.lift; wy = y - s.h.y; s.front = wy > 1.2 or (wy >= -1.3 and s.z < 17 and s.u > 2); a = s.seen or (x, y, z); d = math.hypot(x - a[0], y - a[1]); s.roll += s.spin + ((x - a[0]) / s.r * (1 if z < s.r + 2 else .25))
        if s.l == 3: s.roll += .035 + .02 * d
        s.ran = s.ran if s.smear else 0
        if s.smear:
            P = [(s.h.x + p, s.h.y + g, w + up) for p, g, w in s.sub] + [(x, y, z)]; o = a
            for i, e in enumerate(P):
                m = max(1, round(math.hypot(e[0] - o[0], (e[1] - e[2]) - (o[1] - o[2])) / .8)); an = math.atan2((e[1] - e[2]) - (o[1] - o[2]), e[0] - o[0])
                for j in range(1, m + 1):
                    q = [lerp(o[g], e[g], j / m) for g in range(3)]; s.ran += .8; wy_ = q[1] - s.h.y; s.way.append((q[0], q[1], q[2] - s.r * .7 * s.drag, s.c.t + (i + j / m) / len(P) - 1.8 * s.drag, wy_ > 1.2 or (wy_ >= -1.3 and q[2] - up < 17 and abs(q[0] - s.h.x) > 2), an, min(1, .12 + s.ran / 26)))
                    if s.cut and j % 2 == 0:
                        for f in list(s.c.foes):
                            if f not in s.met and not f.hidden and abs(f.x - q[0]) < s.r + f.w * .75 and abs(f.y - q[1]) < 11 and q[2] < 26 + f.lift: s.met.add(f); s.cut(f)
                o = e
            if s.dust and s.c.t % 2 == 0 and z < 14: sheds(s.c, s.l, x, y, z, 2, 1, 1)
        life = s.life; s.way = [w for w in s.way if s.c.t - w[3] < life]; s.seen = (x, y, z)
        H = s.hand(); m = .3; s.tail.tick(lerp(s.h.x + H[0], x, m), lerp(s.h.y + H[1], y - s.z, m), s.c.t, floor=s.h.y + 3)
        if s.c.t % pick(s.l, 13, 17, 8) == 0: sheds(s.c, s.l, x + rnd.uniform(-4, 4), y, max(0, z - s.r), 1, .3, 0, life=18, z=-3)
    def hand(s): h = s.h.hand(); return h
    def freeze(s, n):                                   # one short stop a blow, never a row of them
        if s.c.t - s.last > 12: s.c.stop = max(s.c.stop, n); s.last = s.c.t
    def draw(s, sc):
        if not s.on: return
        l = s.l; x, y = s.at(); up = s.h.lift; j = (s.c.t % 2) * s.h.tremble; r = s.r + 1
        sc.flat(Cell({(a, b): 'g' for a in range(-12, 13) for b in range(-3, 4) if (a / r) ** 2 + (b / 2.8) ** 2 <= 1}), x, y + 1)
        F = s.h.face(); over = lambda X, Y, w: F[0] - w < X < F[2] + w and F[1] - w < Y < F[3] + w; look = s.face in ('up', 'down')
        for front in (False, True):                       # the way of the stone: a thick block of its own stuff, whole at the stone, torn to its old end
            px = {}; life = s.life
            for a, b, z, t, fr, an, tip in s.way:
                k = 1 - (s.c.t - t) / life; w = s.r * (.1 + .86 * k ** .8) * s.wide * tip * (.55 if s.drag else 1); X, Y = a - s.h.x, b - z - s.h.y; w *= .45 + .9 * min(1, max(0, (Y + 40) / 58)) if look else 1; fr = fr and not over(X, Y, w * .8)
                if fr != front: continue
                W = math.ceil(w); up = 1 if math.cos(an) >= 0 else -1
                for q in range(-W * 2, W * 2 + 1):
                    v = q / 2; e = v / w * up
                    if abs(e) > 1: continue
                    p, g = round(X - math.sin(an) * v), round(Y + math.cos(an) * v); lane = int((e + 1) * pick(l, 3, 4, 5))
                    if k < .04 + .3 * noise2(lane, 3) + .55 * abs(e) ** 1.3 or k < .92 and soft(t * pick(l, 7, 7, 8), lane * 4 + 9, 5) > pick(l, .1, .2, .28) + .45 * k: continue      # torn into tongues, each as long as it likes
                    if l == 1 or s.drag: c = 'o' if e < -.6 or noise2(int(t * 7), lane, 4) > .9 else 'u' if e < .2 + .3 * noise2(int(t * 4), 5) else 'w'
                    elif l == 2: c = 's' if k > .5 and noise2(int(t * 9), lane, 4) > .93 else 'b' if e < -.62 else 'u' if noise2(int(t * 5), lane, 6) > .8 else 'n'
                    else: c = 's' if (t * 5 + lane) % 5 < 1.1 and k > .25 else 'b' if noise2(int(t * 9), lane, 8) > .8 else 'W' if e < -.3 else 'y' if e < .45 else 'b'
                    px[p, g] = c
            if px: sc.put(Cell(ink({q: v for q, v in px.items() if q[1] < 40})), s.h.x, s.h.y, shadow=False, z=.6 if front else -14)
        H = s.hand(); X, Y = round(x - s.h.x), round(y - s.h.y - s.z); z = (.62 if s.front else .3)
        q = self_px = {(a + H[0], b + H[1]): c for (a, b), c in mast(l, H[0], H[1], X, Y).items()}; T = {}
        if s.tail.p:
            tx, ty = round(s.h.x), round(s.h.y)
            T = s.tail.px(tx, ty, pick(l, lambda k: 1.2, lambda k: 1, lambda k: 1), pick(l, lambda k, c: 'so'[int(k * 9) % 2], lambda k, c: 'yb'[int(k * 8) % 2], lambda k, c: 's'))
        hd = {(a + X, b + Y): c for (a, b), c in head(l, s.roll if l != 2 or s.drag else math.atan2(Y - H[1], X - H[0])).items()}
        zh = .3 if over(X, Y, s.r * .75) else z; z = .3 if sum(F[0] <= a <= F[2] and F[1] <= b <= F[3] for a, b in q) > 2 else z
        sc.put(Cell({**ink(T), **q}), s.h.x + j, s.h.y, lift=up, shadow=False, z=z); getattr(s, 'bare', False) or sc.put(Cell(hd), s.h.x + j, s.h.y, lift=up, shadow=False, z=zh + .01)
    def move(s, clip, i, n, flat=None, tall=None, to=None, how='both', go=0, side=0, smear=False, lift=None, hand=(0, 0), own=None, wide=None, new=False, turn=None, each=None, trem=0, z=None):
        """n frames of body clip/i; the stone goes to flat (angle round him, reach, height), tall (angle over him, reach, base) or to (u, v, z)"""
        h = s.h; h.act, h.i, h.own, h.shift, h.held = clip, i, own, hand, False; h.tremble = trem; s.wide = wide or s.wide
        if new: s.met = set(); s.seen = s.seen
        kind = 'flat' if flat else 'tall' if tall else 'to'; b = flat or tall or to
        if b:
            if s.pose and s.pose[0] == kind: a = s.pose[1]
            elif flat:
                a = [math.degrees(math.atan2(s.v, s.u)), math.hypot(s.u, s.v), s.z]
                while a[0] - b[0] > 270: a[0] -= 360
                while b[0] - a[0] > 270: a[0] += 360
            elif tall: a = [math.degrees(math.atan2(s.z - b[2], s.u)), math.hypot(s.u, s.z - b[2]), b[2]]; a[0] += 360 if a[0] < -100 else 0
            else: a = [s.u, s.v, s.z]
            v0 = s.v; first = not (s.pose and s.pose[0] == kind); S = {'up': 15, 'down': -15}.get(s.face, 0)
        x, y, l0 = h.x, h.y, h.lift; gx, gy = {'right': (go, side), 'left': (-go, side), 'down': (-side, go * .8), 'up': (side, -go * .8)}[s.face]
        for k in range(n):
            t = EASE[how]((k + 1) / n); m = 1 - (1 - (k + 1) / n) ** 2; h.x, h.y = x + gx * m, y + gy * m
            if lift is not None: h.lift = lerp(l0, lift, t)
            if b:
                def spot(t):
                    q = [lerp(p, r, t) for p, r in zip(a, b)]; w = math.radians(q[0])
                    return q, ((math.cos(w) * q[1], math.sin(w) * q[1], q[2]) if flat else (math.cos(w) * q[1], lerp(v0 if first else S * max(0, math.sin(w)), S * max(0, math.sin(w)) if S else s.vt, t), q[2] + math.sin(w) * q[1]) if tall else q)
                q, (s.u, s.v, s.z) = spot(t); s.pose = (kind, q); e = EASE[how](k / n); s.sub = []
                if smear:
                    for j in range(1, 10): u_, v_, z_ = spot(lerp(e, t, j / 10))[1]; s.sub.append((*s.flat(u_, v_), z_))
            if turn: h.dir = turn(t)
            s.smear = smear
            if each: each(k)
            yield
        s.smear = False; h.tremble = 0; h.lean = h.lean if s.pose and s.pose[0] == 'flat' else 0
    # carried: over the shoulder, the stone behind his head; it rocks with his steps
    def shoulder(s): return {'right': (-18, -1.6, 21), 'left': (-18, -1.6, 21), 'down': (-3, -15, 22), 'up': (-3, 15, 22)}[s.face]
    def carry(s, clip, i, bob=0): h = s.h; h.lean = 0; s.life = pick(s.l, 5, 5, 6); h.act, h.i, h.own, h.shift = clip, i, None if s.face in ('up', 'down') else (4, -9), (0, 0); u, v, z = s.shoulder(); s.pose = None; s.hang += (bob - s.hang) * .5; s.u, s.v, s.z = u, v, z - s.hang; s.on = True
    def home(s, n=9):                                     # heaved back to the shoulder
        u, v, z = s.shoulder(); s.h.dir = s.face; s.h.lean = 0
        if math.hypot(s.u - u, s.v - v) + abs(s.z - z) < 14: return
        a = (s.u, s.v, s.z)
        for k in range(n): t = EASE['both']((k + 1) / n); s.h.act, s.h.i, s.h.own = 'boulderhead_slam', 3 if t < .5 else 0, None if t < .6 else (4, -9) if s.face in ('left', 'right') else None; s.u, s.v, s.z = lerp(a[0], u, t), lerp(a[1], v, min(1, t * 3)), lerp(a[2], z, t) + math.sin(t * math.pi) * (16 if a[0] > 0 else 5); s.pose = None; yield
    def stand(s, n):
        for k in range(n): s.carry('idle', s.c.t // 16 % 2, 1.2 * (s.c.t // 16 % 2)); yield
    def go(s, dx=0, dy=0, run=False, v=None):
        h = s.h; s.face = h.dir = 'right' if dx > 0 else 'left' if dx < 0 else 'down' if dy > 0 else 'up'; d = math.hypot(dx, dy); n = max(1, round(d / (v or (3.2 if run else 1.7)))); keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0))
        for k in range(n):
            i = k // (2 if run else 3) % 6; h.x += dx / n; h.y += dy / n; s.carry('run' if run else 'move', i, (0, 1.6, 2.6, 0, 1.6, 2.6)[i] * (1.3 if run else 1))
            if run and k % 6 == 0: s.c.dust(h.x - 5 * s.f, h.y, 4, -s.f)
            yield
        keys.stick()
    def roll_(s, dx=44, n=12):
        h = s.h; keys.tap('dodge'); s.face = h.dir = 'right' if dx > 0 else 'left'; h.own = None; s.on = False; h.act = 'roll'; s.c.dust(h.x, h.y, 6, s.f)
        for k in range(n): h.i = min(8, k * 9 // n); h.x += dx / n; yield
        s.pose = None; s.carry('idle', 0); s.c.dust(h.x, h.y, 4, -s.f)
def reel(c, g, most=210, *more):
    end = [most]
    def w(): yield from g; end[0] = len(c.sc.frames)
    fr = c.film(w(), *more, n=most); end[0] == most and print('CUT OFF', c.place, most); return fr[:end[0]]
def later(c, n, fn): t0 = c.t; c.each.append(lambda sc, t: fn() if t == t0 + n else None)
def lay(c, px, x, y, life=46, seed=3):                    # a mark in the ground: it closes from its rim, grain by grain
    t0 = c.t; x, y = round(x), round(y)
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell(px if k < .5 else {q: v for q, v in px.items() if noise2(*q, seed) > (k - .5) / .5}), x, y)
    if not hasattr(c, 'low'): c.low = []; c.each.insert(0, lambda sc, t: [q(sc, t) for q in list(c.low)])
    c.low.append(d)
def arms(level):
    c = Field2(); r = Rig(c, 28, 64, level)
    def go():
        keys.say(pick(level, 'A FIELD STONE, MOSS AND HEMP', 'A HEWN BLOCK, ITS HOOPS RUSTED', 'A MILLSTONE, IT TURNS ON THE MAST')); yield from r.stand(14); yield from r.go(36); yield from r.go(42, run=True); yield from r.stand(6)
        yield from r.move('boulderhead_slam', 0, 6, to=(4, 6, 20)); yield from r.move('boulderhead_slam', 3, 3, to=(23, 6, r.r), how='drop'); sheds(c, level, *r.at(), 1, 6, 1.2, 1.2); c.dust(*r.at(), 4, 1); yield from r.move('boulderhead_slam', 3, 8); yield from r.home(9); yield from r.stand(10)
    return reel(c, go(), 110)
# ---- what it does to foes and to the ground
def seek(r, *foes, gap=17, speed=.5):
    for f in foes: f.speed = speed; f.way = lambda f=f: (r.h.x + (gap if f.x > r.h.x else -gap) * (r.face in ('left', 'right')), r.h.y + {'up': -gap, 'down': gap}.get(r.face, 0))
def gone(c, f, way=0, power=1.7):                         # broken for good: few big lumps thrown clear
    if f.hidden: return
    f.stunned = 0; shatter(c, f, 11 if f.big else 7, power, None, 2.1, 12, 3, way); c.burst('steel', f.x, f.y, f.high, 4, 2.2, lift=2.2, shape='shard', rest=10, streak=0, life=22); c.burst('spark', f.x, f.y, f.high, 6, 2.6, lift=1.2, life=12)
def knock(r, f, v=2, up=0, stun=18, spin=0, size=1, kill=False, side=0, stop=None):       # driven his way; one that flies takes the next along
    c = r.c; a, b = r.flat(v, side); f.hit(a, b * 1.2, up, stun, spin=spin, size=size, scrap=False); f.flash = 2; X = f.x - a * 2
    sheds(c, r.l, X, f.y + 1, f.high * .7 + f.lift, round(pick(r.l, 6, 8, 9) * size), 2.4, math.degrees(math.atan2(b, a)), 150, 1.4, life=18); crack_(c, r.l, X, f.y + 2, f.high + f.lift, size * pick(r.l, .85, .8, .7), 4); stop == 0 or r.freeze(pick(r.l, 1, 1, 2)); kill = kill and not f.big
    if abs(v) > 2.4 or kill:
        met = {f}; t0 = c.t
        def w(sc, t):
            if f.hidden: return
            if t - t0 < 16 and abs(f.vx) + abs(f.vy) > 1:
                for g in list(c.foes):
                    if g not in met and not g.hidden and abs(g.x - f.x) < 13 and abs(g.y - f.y) < 9 and abs(g.lift - f.lift) < 16: met.add(g); g.hit(f.vx * .7, f.vy * .7, 1.6, 20, scrap=False); f.vx *= .3; cue(c, 'slam'); sheds(c, r.l, (f.x + g.x) / 2, f.y, 9, 6, 2); g.big or later(c, 12, lambda g=g: gone(c, g, f.vx * .3))
            if kill and t - t0 > 5 and (f.lift <= 0 or t - t0 > 26): gone(c, f, a * .25)
        c.each.append(w)
def crack_(c, l, x, y, up, size=1, n=5):                   # where stone meets a body: a broken splash of its own grit, three thick uneven teeth
    t0 = c.t; sd = rnd.randrange(90)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}; R = (7, 10, 9, 7, 5)[k] * (.7 + .3 * size) * pick(l, .8, .9, .95)
        for a in range(-14, 15):
            for b in range(-14, 15):
                g = math.atan2(b, a); q = math.hypot(a, b) / (R * (.45 + .85 * soft(20 + math.cos(g) * 7, 20 + math.sin(g) * 7, sd)))
                if q < 1 and soft(a + 30, b + 30, sd) > (k - 2) * .27 - (.1 if k < 3 else 0): px[a, b] = 'Wso'[0 if q < .5 else 1 if q < .72 else 2]
        sc.put(Cell(ink(px), True), x, y, lift=up, shadow=False, z=6)
    c.each.append(d)
def bowl(c, l, x, y, k=1, life=60):                       # 1 a round dent with clods on its rim, 2 the hoops' square stamp, a split off each corner, 3 a wide bowl with the furrows of the millstone in it
    px = {}; R = pick(l, 11, 12, 16) * k; sd = rnd.randrange(50)
    if l > 1:
        for i in range(pick(l, 0, 4, 6)):
            g = pick(l, 0, math.pi / 4 + i * math.pi / 2, i * math.pi / 3 + .3) + rnd.uniform(-.25, .25); a, b = math.cos(g) * R * .8, math.sin(g) * R * .42; n = rnd.randint(6, 11) + 4 * l
            for q in range(round(n * k)): a += math.cos(g); b += math.sin(g) * .5; g += rnd.uniform(-.5, .5); X, Y = round(a), round(b); px[X, Y] = 'k'; q < n * .5 and px.setdefault((X, Y + 1), 'w')
    for a in range(-round(R * 1.4), round(R * 1.4) + 1):
        for b in range(-round(R * .8), round(R * .8) + 1):
            g = math.atan2(b * 2, a); rim = soft(20 + math.cos(g) * 5, 20 + math.sin(g) * 5, sd) * .5 + .75; d = (math.hypot(a, b * 1.9) if l != 2 else max(abs(a) * .95, abs(b) * 1.8)) / (R * rim)
            if d > 1.25: continue
            if d > 1: v = turf(c, x + a, y + b) if l < 3 or soft(a, b, 3) <= .45 else 'u'
            elif d > .8: v = 'u' if b > 0 else 'k'
            elif l == 3 and d > .25: v = 'n' if (g * 4 / math.pi + d) % 1 < .35 else 'w'
            elif l == 2: v = 'k' if abs(abs(a) - R * .42) < 1.6 else 'w'
            else: v = 'w' if soft(a, b * 2, sd) > .4 else 'n'
            px[a, b] = v
    lay(c, px, x, y, life)
@functools.lru_cache(maxsize=None)
def needle(l, size, frame, flip=False):                 # the game's own rock spike, cut from its sheet as it is: 12, 18, 26 px tall
    q = cut_(Image.open(f'{ROOT}/assets/sheet.png').convert('RGBA'), (199 + size * 3 + frame) * 16, (l - 1) * 32, 16, 32, (8, 30)); return q.flip() if flip else q
def cut_(im, x, y, w, h, feet): q = im.load(); return Cell({(i - feet[0], j - feet[1]): BACK[q[x + i, y + j][:3]] for j in range(h) for i in range(w) if q[x + i, y + j][3]})
def needles(c, l, spots, x, y, hit=None, life=None, rent=1.0):      # spots (dx, dy, size, delay): two frames up and a px too far, stand, sink, rubble; the ground under them is torn dark
    t0 = c.t; done = set(); met = set(); life = life or pick(l, 17, 21, 26); x, y = round(x), round(y); G = {}
    for i, (dx, dy, size, w) in enumerate(spots):
        A, B = (6 + 2 * size) * rent * pick(l, 1, 1.1, 1.35), (3 + size * .8) * rent * pick(l, 1, 1.1, 1.3)
        for a in range(-math.ceil(A * 1.2), math.ceil(A * 1.2) + 1):
            for b in range(-math.ceil(B * 1.2), math.ceil(B * 1.2) + 1):
                d = math.hypot(a / A, b / B) + (soft(dx + a + 60, (dy + b) * 1.6 + 60, 8) - .5) * .7
                if d < 1.05: X, Y = round(dx + a), round(dy + b); v = 0 if d < .5 else 1 if d < .88 else 2; g = G.get((X, Y)); G[X, Y] = (min(v, g[0]), min(w, g[1])) if g else (v, w)
    G = {(a, b): ('k' if v == 0 else 'w' if v == 1 else turf(c, x + a, y + b), w) for (a, b), (v, w) in G.items()}
    def low(sc, t):
        k = t - t0; e = (k - life - 4) / 18
        if e < 1: sc.flat(Cell({q: v for q, (v, w) in G.items() if w <= k and (e <= 0 or noise2(*q, 4) > e)}), x, y)
    if not hasattr(c, 'low'): lay(c, {}, 0, 0, 1)
    c.low.append(low)
    def d(sc, t):
        for i, (dx, dy, size, w) in enumerate(spots):
            q = t - t0 - round(w)
            if q < 0 or q >= life: continue
            fr = 1 if q == 0 or q == life - 2 else 0 if q == life - 1 else 2; sc.put(needle(l, size, fr, i % 2 == 1), x + dx, y + dy, lift=1 if q == 1 else 0, shadow=False, z=0)
            if i not in done:
                done.add(i); c.burst(pick(l, 'ouuw', 'ybbn', 'Wyyb'), x + dx, y + dy, 2, 3, 1.3, lift=1.9, shape='chip', rest=14, streak=0, life=20); l == 2 and c.burst('spark', x + dx, y + dy, 3, 2, 1.6, lift=1.7, life=10); c.jolt = max(c.jolt, 2); i % 3 == 0 and cue(c, 'spike')
            if hit and q < 11: [met.add(f) or hit(f) for f in list(c.foes) if f not in met and not f.hidden and f.lift < 14 and abs(f.x - x - dx) < 8 + f.w * .7 and abs(f.y - y - dy) < 11]
            if q == 1 and size: sc.put(Cell({(0, 0): 'W', (1, 0): 's', (-1, 0): 's', (0, 1): 's', (0, -1): 's'}, True), x + dx + (1 if i % 2 == 0 else -1), y + dy, lift=(12, 18, 27)[size], shadow=False, z=3)
            if q == life - 2: c.burst(pick(l, 'ouuw', 'ybbn', 'Wyyb'), x + dx, y + dy, (12, 18, 26)[size] / 2, 4, .9, lift=.8, shape='chip', rest=16, streak=0, life=22)
    c.each.append(d)
def ahead_(l, f, L, start=0, every=None):                # where the game sets them: one on the line, a smaller pair to its sides every third; small, mid, tall along the way
    T = []; k = 0; every = every or 5
    while 4 + k * every <= L:
        a = 4 + k * every; z = 0 if a < L / 3 else 1 if a < L * 2 / 3 else 2; w = start + a / pick(l, 8, 8, 8)
        if k % 3 == 2: T += [(a * f, e * pick(l, 4, 5, 6), max(0, z - 1), w) for e in (-1, 1)]
        else: T.append((a * f, 1 if k % 2 else -1, z, w))
        if l == 3 and k % 3 == 0 and k: T += [(a * f + 2, e * 11, max(0, z - 1), w + 1) for e in (-1, 1)]
        k += 1
    return sorted(T, key=lambda t: t[1])
def hurl(r, f, dist=60, high=4.4, spin=17, kill=True, side=0):       # the charge's throw: far, high, over everything, seen until it lands and breaks
    c = r.c
    if f.hidden or getattr(f, 'flung', False): return
    f.flung = True; f.flash = 2; f.stunned = 200; f.z = 12; f.way = None; a, b = r.flat(1, 0); a = -a if dist and r.face in ('left', 'right') and (f.x - r.h.x) * a < -8 else a; dist = min(dist, max(30, f.x - 12)) if a < 0 else dist
    if f.big: dist, high, spin = dist * .78, high * .9, 0
    m = sum(g is not f and not g.hidden and not getattr(g, 'flung', False) and (g.x - f.x) * a > 0 and g.x < 172 for g in c.foes)      # the farthest one lands farthest: their ways never cross
    if dist and not f.big: dist *= (1.15, .95, .8, .7)[min(3, m)]; high += (-.3, .5, -.8, 0)[min(3, m)]
    if r.face == 'right' and f.x > r.h.x: dist = max(34, min(dist, 164 - 16 * m - f.x))
    n = 2 * high / .42 + 1; v = dist * .03 / (1 - .97 ** n); f.vx, f.vy, f.vu, f.lift, f.spin = v * a, v * b + side / n, high, max(1, f.lift), spin; f.hits += 1; cue(c, 'thrown'); t0 = c.t; st = [None]
    c.burst('Wsoo', f.x, f.y, f.high, 7, 2.6, lift=1.5, shape='chip', rest=8, streak=4, life=14)
    def w(sc, t):
        if f.hidden: return
        if st[0] is None and t - t0 < 14 and t % 2 == 0: c.puff(f.x - f.vx, f.y, f.lift + f.high, 2.6, 'uuww', 8, z=2)
        if st[0] is None and t - t0 > 5 and (f.lift <= 0 or t - t0 > 2 * n): st[0] = t; cue(c, 'lands'); bowl(c, 1, f.x, f.y, 1.1 if f.big else .75, 40); c.dust(f.x, f.y, 6, 1); c.dust(f.x, f.y, 6, -1); f.big and setattr(c, 'jolt', 5)
        if st[0] and kill and t - st[0] == (9 if f.big else 4): gone(c, f, a * 1.2)
    c.each.append(w)
def come(r, f, dx, dy, n, late=False):                   # a foe walks up so that it is there in n frames; late: it keeps its own line until the last steps
    c = r.c; t1 = c.t + n; f.hidden = False; f.way = lambda: (r.h.x + dx, f.y if late and c.t < t1 - 9 else r.h.y + dy)
    def w(sc, t):
        if not f.hidden and f.stunned <= 0 and f.way: f.speed = min(2.6, max(.45, math.hypot(r.h.x + dx - f.x, r.h.y + dy - f.y) / max(1, t1 - t)))
    c.each.append(w)
def bow(r, f, n=16):                                     # the big one's knees give under the tap
    t0 = r.c.t
    def w(sc, t): k = (t - t0) / n; f.sq = 1 if k >= 1 else .7 + .3 * k ** 2
    r.c.each.append(w)
def heave(r, f): knock(r, f, 3, 0, 24, size=1.2, stop=0); f.big and (setattr(f, 'vx', 2.4 * r.f), bow(r, f))
def slam(r, k=1, hit=None, ring=True, stop=1):                     # the stone comes down: bowl, teeth of the ground round it, dust to both sides
    c, l = r.c, r.l; x, y = r.at(); cue(c, 'slam'); bowl(c, l, x, y, k); sheds(c, l, x, y, 2, round(pick(l, 9, 11, 14) * k), 2.2, 2.4); c.jolt = max(c.jolt, round(pick(l, 3, 4, 5) * k)); [c.dust(x + s * 9, y + 2, 7, s) for s in (-1, 1)]
    if ring:
        n = pick(l, 4, 6, 8); T = []
        for i in range(n):
            g = math.tau * (i + .5) / n; q = pick(l, 15, 18, 22) * k; a, b = math.cos(g) * q, math.sin(g) * q * .5
            if abs(a) > 9 and math.hypot(x + a - r.h.x, (y + b - r.h.y) * 1.5) > 15: T.append((round(a), round(b), 0 if l == 1 or i % 2 else 1, abs(a) / 16))
        needles(c, l, sorted(T, key=lambda t: t[1]), x, y, life=pick(l, 11, 13, 15), rent=.8)
    stop and r.freeze(stop)
def charge(r, stages, each=10, pose='boulderhead_slam', at=(4, 0, 38)):    # held up over his head: he shakes, the ground's own pebbles begin to hop round him
    c, l = r.c, r.l; keys.press('heavy', stages); cue(c, 'lift')
    yield from r.move(pose, 0, 7, to=at, go=-2)
    for q in range(stages):
        for k in range(each):
            if k == each - 1: keys.stage(q + 1); cue(c, 'stage'); [c.dust(r.h.x + s * 7, r.h.y + 1, 3 + q, s) for s in (-1, 1)]; sheds(c, l, r.h.x, r.h.y, 1, 3 + 2 * q, 1.6, 1.8)
            if k % 3 == 0:
                for _ in range(1 + q): a = rnd.uniform(0, math.tau); c.bit(r.h.x + math.cos(a) * (13 + 7 * q), r.h.y + math.sin(a) * (6 + 3 * q), 0, 0, 0, 1.1 + .4 * q, .25, 12, pick(l, 'sou', 'ybn', 'WWy'), shape='chip', rest=6)
            r.u = at[0] - 1.5 * EASE['both'](k / each) + math.sin(r.c.t * 2.1) * .4 * (q + 1); r.z = at[2] - 1.5 * math.sin(k / each * math.pi) - q; r.h.tremble = q > 0; yield
    for _ in range(8): r.u = at[0] - 2 + (c.t % 2); yield
    r.h.tremble = 0; r.pose = None; keys.let('heavy')
def fall(r, u=27, go=5, on=None, cut=None, wind=0, clip='boulderhead_slam', strike=2, hold=4, wide=1.15, v=0):      # it hangs over him, then it is down
    base = 11; a = -math.degrees(math.asin(min(.9, (base - r.r) / u)))
    if wind: yield from r.move(clip, 0, wind, tall=(125, u - 4, base), go=-3); yield from r.move(clip, 0, 2, tall=(116, u - 2, base), how='out', trem=1)
    cue(r.c, 'heavy-swing'); r.cut = cut; yield from r.move(clip, 1, strike, tall=(a, u, base), how='drop' if strike > 2 else 'line', go=go, smear=True, wide=wide, new=True, lift=0); on and on(); yield from r.move(clip, 2, hold)
# ---- set a: The Field Gives Stones
class Rock:
    """a stone out of the field: it pops up and hangs, or is sent. 1 a fist stone, bursts in the first; 2 a flagstone, skips on; 3 a boulder, rolls, takes them along, stands"""
    def __init__(s, r, u, v=0, big=1, hang=44, high=13, wait=0): s.r, s.c, s.l = r, r.c, r.l; s.x, s.y = r.at(u, v); s.face = r.face; s.big = big; s.R = pick(s.l, 4.6, 6, 8.5) * big; s.up = -s.R; s.k = -wait; s.hang = hang; s.high = high; s.mode = 'pop'; s.ang = rnd.uniform(0, 6); s.vx = s.vy = s.vu = 0; s.met = set(); s.skips = 0; s.c.acts.append(s); s.solid = False; s.on = True; s.sd = rnd.randrange(30)
    def tick(s):
        if not s.on: return
        s.k += 1; c = s.c
        if s.k < 0: return
        if s.mode == 'pop':
            if s.k == 0: sheds(c, 1, s.x, s.y, 1, 7, 1.4, 2.4); cue(c, 'pop'); lay(c, {(a, b): 'k' if b < 0 else 'w' for a in range(-round(s.R), round(s.R) + 1) for b in range(-2, 3) if (a / s.R) ** 2 + (b / 2.4) ** 2 < 1}, s.x, s.y, 50)
            t = min(1, s.k / 6); s.up = lerp(-s.R, s.high, 1 - (1 - t) ** 3) + math.sin(s.k * .35) * .8; s.ang += .16
            if s.k > s.hang: s.mode = 'drop'; s.vu = 0
        elif s.mode == 'drop':
            s.vu -= .4; s.up += s.vu
            if s.up < 0: s.up = 0; s.mode = 'lie'; s.k = 0; s.c.dust(s.x, s.y, 5, 1); cue(c, 'thud')
        elif s.mode == 'lie' and s.k > 26: s.burst()
        elif s.mode == 'sent':
            for q in range(4):
                s.x += s.vx / 4; s.y += s.vy / 4
                for f in list(c.foes):
                    if s.on and f not in s.met and not f.hidden and f.x < 172 and abs(f.x - s.x) < s.R + f.w * .7 and abs(f.y - s.y) < 11 and s.up < f.high * 2 + f.lift + 4: s.touch(f)
                if not s.on: return
            s.ang += (abs(s.vx) + abs(s.vy)) / s.R * (1 if s.vx >= 0 else -1) * (.55 if s.l == 2 else 1)
            if s.l == 1: s.vu -= .1
            elif s.l == 2: s.vu -= .34
            else: s.vu -= .5; s.vx *= .966; s.vy *= .966
            s.up += s.vu
            if s.up <= 0:
                s.up = 0
                if s.l == 1: s.burst()
                elif s.l == 2:
                    s.skips += 1; s.vu = 2.5; c.dust(s.x, s.y, 6, -1); sheds(c, 2, s.x, s.y, 1, 6, 1.6, 1.4); cue(c, 'skip'); bowl(c, 1, s.x, s.y, .6, 50); s.skips > 2 and s.burst()
                else:
                    s.vu = 1.4 if s.vu < -2 else 0
                    if s.k % 2 == 0: bowl(c, 1, s.x, s.y + 1, .7, 60); sheds(c, 1, s.x, s.y, 1, 3, 1.4, 1.6); c.dust(s.x - 5, s.y, 4, -1)
                    if abs(s.vx) + abs(s.vy) < 1.1: s.mode = 'stand'; s.k = 0; cue(c, 'thud'); c.jolt = 3; bowl(c, 3, s.x, s.y, .7, 70); sheds(c, 1, s.x, s.y, 2, 7, 1.6, 1.6)
        elif s.mode == 'stand' and s.k > 45: s.burst()
    def touch(s, f):
        s.met.add(f); d = 1 if s.vx > 0 else -1 if s.vx < 0 else 0; e = 1 if s.vy > 0 else -1 if s.vy < 0 else 0; r = s.r; cue(s.c, 'stone-hit'); fx, fy = s.vx, s.vy; keep = r.face; r.face = s.face
        knock(r, f, pick(s.l, 3, 3, max(2.6, abs(fx) * .95 + abs(fy) * .5)) * s.big ** .5, pick(s.l, 1.6, 2.2, 1.4), 22, spin=0 if s.l == 3 else 14, kill=s.big > 1 or s.l == 3 or f.hits > 1); r.face = keep
        if s.l == 1 or f.big: s.burst(); s.l == 3 and knock(r, f, 5, 0, 26, size=1.5)
    def send(s, v=None, side=0):
        if s.mode == 'sent' or not s.on: return
        v = v or pick(s.l, 6.4, 5.4, 5.8); s.mode = 'sent'; s.k = 1; s.vx, s.vy = s.r.flat(v, side); s.vy *= 1.1; s.up = max(s.up, 4); s.vu = pick(s.l, .3, .5, 0); cue(s.c, 'tock'); crack_(s.c, s.l, s.x, s.y + 2, s.up + s.R, 1.1); s.r.freeze(1); t0 = s.c.t; W = []
        def d(sc, t):                                     # the lane it pulls: dust behind it, wide at the stone, each tongue its own length
            if s.on and s.mode == 'sent' and (s.l < 3 or abs(s.vx) + abs(s.vy) > 2): W.append((s.x, s.y, s.up + s.R, t))
            px = {}; N = pick(s.l, 4, 5, 6)
            for (x0, y0, z0, a), (x1, y1, z1, b) in zip(W, W[1:]):
                n = max(1, round(math.hypot(x1 - x0, y1 - y0)))
                for i in range(n):
                    k = 1 - (t - lerp(a, b, i / n)) / N
                    if k <= 0: continue
                    X, Y = lerp(x0, x1, i / n), lerp(y0 - z0, y1 - z1, i / n); w = s.R * (.1 + .6 * k)
                    for q in range(-math.ceil(w), math.ceil(w) + 1):
                        if abs(q) <= w and k > .1 + .85 * noise2(q, s.sd): g = (round(X), round(Y + q)) if abs(s.vx) >= abs(s.vy) else (round(X + q), round(Y)); px[g] = pick(s.l, 'uww', 'yuw', 'Wyb')[0 if q < -w * .3 else 1 if q < w * .45 else 2]
            if px: x, y = round(s.x), round(s.y); sc.put(Cell(ink({(a - x, b - y): v for (a, b), v in px.items()})), x, y, shadow=False, z=-.5)
        s.c.each.append(d)
    def burst(s):
        if not s.on: return
        s.on = False; c = s.c; cue(c, 'break'); px = s.cell(); [c.pieces.append(Piece(q, s.x + mx, s.y + rnd.uniform(-2, 3), max(0, s.up + s.R - my), mx * .16 + s.vx * .22, rnd.uniform(-.6, .6) + s.vy * .15, rnd.uniform(1, 2.6), spin=.15, rest=14)) for q, mx, my in parts(Cell(px), pick(s.l, 4, 6, 9), s.sd)]
        c.burst(pick(s.l, 'ouuw', 'Wybn', 'Wyuw'), s.x, s.y, s.up + s.R, pick(s.l, 7, 9, 14), 1.9, lift=1.6, shape='chip', rest=12, life=22); c.dust(s.x, s.y, 6, 1)
    def cell(s):
        if s.l == 2:                                      # a slab with two broken edges, seen as it turns over
            a = math.sin(s.ang); H = (3.4 + 1.6 * abs(a)) * s.big; W = 6.4 * s.big
            def f(u, v):
                if abs(v) > H or u > W - .5 * v - 2 * noise2(int(v), s.sd) or u < -W + .35 * v + 1.4 * noise2(int(v), s.sd + 3): return
                return 'W' if v < -H + 1.3 and u < W * .5 else 'y' if v < H * .15 else 'b' if v < H - 1.2 else 'n'
            return ink(shape(f, math.degrees(a * .8), (10 * s.big, 8 * s.big)))
        px = stone(s.R, s.ang, pick(s.l, 'tan', 'tan', 'pale' if s.big > .75 else 'clean'), s.sd)
        if s.l == 3 and s.big > .75:
            for q in range(3):                            # roots and soil still on it
                g = s.ang + 1 + q * .5
                for d in range(5): a = g + math.sin(d * .9 + q) * .2; px[round(math.cos(a) * (s.R + d)), round(math.sin(a) * (s.R + d))] = 'u' if d < 3 else 'w'
        return ink(px)
    def draw(s, sc):
        if not s.on or s.k < 0: return
        px = {(a, b): v for (a, b), v in s.cell().items()}; cut = s.up + s.R
        if s.up < 0: px = {(a, b): v for (a, b), v in px.items() if b <= cut}
        w = s.R * .9; sc.flat(Cell({(a, b): 'g' for a in range(-12, 13) for b in range(-3, 4) if (a / w) ** 2 + (b / 2.4) ** 2 <= 1}), s.x, s.y)
        if s.mode == 'pop' and s.k < 5: sc.flat(Cell({(a, b): 'w' if noise2(a, b, s.k) > .3 else 'k' for a in range(-9, 10) for b in range(-3, 4) if (a / (s.R + 2)) ** 2 + (b / 3) ** 2 <= 1}), s.x, s.y)
        sc.put(Cell(px), s.x, s.y, lift=s.up + s.R, shadow=False, z=.7)
def golf(r, on, z=5, hold=4, wind=5, strike=2, go=4, u=26, cut=None):      # from behind him, low round before his boots, up into what hangs there
    c = r.c; r.cut = cut; yield from r.move('boulderhead_back', 0, wind, flat=(152, 25, r.r + 3), go=-2); yield from r.move('boulderhead_back', 0, 2, flat=(162, 27, r.r + 5), how='out', trem=1); cue(c, 'swing')
    yield from r.move('boulderhead_back', 1, 1, flat=(82, 25, r.r - 1), how='line', smear=True, new=True, go=1, wide=1); yield from r.move('boulderhead_back', 2, strike - 1, flat=(5, u, r.r + z), how='line', smear=True, go=go); on and on(); yield from r.move('boulderhead_back', 2, hold, flat=(-6, u + 1, r.r + z + 4), how='out')
def whirl(r, turns, n, a0=190, R=26, z=9, how='line', R1=None, z1=None, on=None, cut=None, wide=1, go=0, trem=0, clip='boulderhead_spin'):       # the stone goes round him and he turns with it
    face = r.face; w = 1 if turns > 0 else -1; r.cut = cut; names = {'right': ('right', 'down', 'left', 'up'), 'left': ('left', 'down', 'right', 'up'), 'down': ('down', 'left', 'up', 'right'), 'up': ('up', 'right', 'down', 'left')}[face]
    def look(t): a = r.pose[1][0] if r.pose else a0; return names[round(a / 90) % 4]
    r.pose = ('flat', [a0, math.hypot(r.u, r.v), r.z]); a1 = a0 + 360 * turns; steps = max(1, round(abs(turns) * 2)); m = 0
    for q in range(n):
        t = EASE[how]((q + 1) / n); yield from r.move(clip, 1 + (q % 4 > 1), 1, flat=(lerp(a0, a1, t), lerp(R, R1 or R, t) if q or 1 else R, lerp(z, z1 if z1 is not None else z, t)), smear=True, new=int(t * abs(turns) * 2) != m, wide=wide, turn=look, go=go / n); m = int(t * abs(turns) * 2)
    r.h.dir = face; on and on()
def a1(r, foe=None):                                      # 1 quick, 2 hauled up, 3 hangs long before it drops
    l = r.l; S = r.S = []
    def on(): slam(r, .62, ring=False, stop=pick(l, 0, 1, 1)); S.append(Rock(r, 30))
    yield from fall(r, 25, 4, on, cut=lambda f: (cue(r.c, 'contact'), knock(r, f, 1.6, 2.2 if not f.big else 0, 20)), wind=pick(l, 3, 6, 9), hold=pick(l, 3, 5, 5)); yield from r.move('boulderhead_slam', 3, pick(l, 2, 3, 3))
def a2(r):
    def on(): cue(r.c, 'contact'); [q.send() for q in r.S]
    yield from golf(r, on, z=7, wind=pick(r.l, 3, 4, 5)); yield from r.move('boulderhead_back', 3, 5, to=(24, 5, r.r), how='both')
def a3(r):
    S = r.S = []; l = r.l; c = r.c; yield from r.move('boulderhead_spin', 0, 5, flat=(200, 22, r.r + 3), go=-2); yield from r.move('boulderhead_spin', 0, 2, flat=(208, 24, r.r + 3), trem=1, how='out')
    def dig(): S.append(Rock(r, 31, big=1.35, high=5)); cue(c, 'scrape'); [bowl(c, 1, *r.at(20 + i * 5, 0), .5, 60) for i in range(2)]
    k0 = c.t; later(c, 3, dig); cue(c, 'swing'); cut = lambda f: (cue(c, 'contact'), knock(r, f, 2 if along(r, f) > 0 else -2, 1.6, 16))
    yield from whirl(r, -1.56, pick(l, 8, 10, 12), a0=208, R=27, z=r.r + 1, cut=cut, wide=1, go=6)
    c.jolt = 3; [q.send(pick(l, 6.6, 6, 6.6)) for q in S]; l == 2 and [Rock(r, 26 - 2 * i, i * 9 - 4.5, wait=0).send(5, (i * 2 - 1) * .6) for i in range(2)]
    yield from r.move('boulderhead_spin', 2, 3, flat=(-370, 28, r.r + 5), how='out'); yield from r.move('boulderhead_spin', 3, 6, flat=(-385, 26, r.r), how='both')
def along(r, f): dx, dy = f.x - r.h.x, f.y - r.h.y; return {'right': dx, 'left': -dx, 'down': dy, 'up': -dy}[r.face]
def drum(r):                                              # held: he beats the ground, a stone a beat; let go, one blow sends them all
    l = r.l; n = l; S = r.S = []; keys.press('light', n)
    for i in range(n):
        def on(i=i): slam(r, .5, ring=False); S.append(Rock(r, 31 - 2 * (i > 0), (0, -13, 13)[i], big=.9, hang=90)); keys.stage(i + 1); cue(r.c, 'stage')
        yield from fall(r, 24, 0, on, wind=4, hold=3, cut=lambda f: knock(r, f, 2, 0, 20))
    for _ in range(8): r.h.tremble = 1; yield
    keys.let('light'); yield from golf(r, lambda: (cue(r.c, 'contact'), [q.send() for q in S]), z=8, wind=3, hold=5); yield from r.move('boulderhead_back', 3, 5, to=(24, 5, r.r))
def rain(r, x, y, n, foes=True):                         # all round it pops up, hangs, falls back on them
    c, l = r.c, r.l; cue(c, 'pop')
    for i in range(n):
        g = math.tau * i / n + .4; q = pick(l, 20, 25, 31) * (.75 + .4 * noise2(i, 3)); q = q if abs(x + math.cos(g) * q - r.h.x) > 15 else -q * .8; k = Rock(r, 0, big=pick(l, .8, .8, .7), hang=9 + i % 3 * 3, high=24 + 9 * noise2(i, 8), wait=i % 3); k.x, k.y = x + math.cos(g) * q, y + math.sin(g) * q * .6
        def fell(sc, t, k=k):
            if k.on and k.mode == 'drop' and k.up < 10 and foes: [knock(r, f, 1.4 if f.x > k.x else -1.4, 1, 20, kill=f.hits > 1, stop=0) or (f.big and bow(r, f, 9)) or k.met.add(f) for f in list(c.foes) if f not in k.met and not f.hidden and abs(f.x - k.x) < k.R + f.w and abs(f.y - k.y) < 11]
            if k.on and k.mode == 'lie' and k.k > 4: k.burst()
        c.each.append(fell)
def a_tap(r):
    def on(): slam(r, 1); rain(r, *r.at(), pick(r.l, 3, 5, 6))
    yield from fall(r, 26, 6, on, cut=lambda f: (cue(r.c, 'contact'), heave(r, f)), wind=pick(r.l, 5, 7, 9), strike=3, hold=6); yield from r.move('boulderhead_slam', 3, 8)
FAR = (58, 74, 96)
def stab(r, k=1): return lambda f: (cue(r.c, 'spike-hit'), hurl(r, f, FAR[r.l - 1] * k * (.82 + .36 * noise2(round(f.x), 5)), pick(r.l, 3.9, 4.5, 5.1), side=(6 if f.y > r.h.y else -6)))
def charge_blow(r, spots, x, y, stop=None):               # what every charge does: the bowl, the needles, the foes thrown over them
    c, l = r.c, r.l; slam(r, 1.1, ring=False, stop=pick(l, 1, 2, 3) if stop is None else stop); X, Y = r.at(); needles(c, l, [q for q in spots if abs(x + q[0] - X) > 9 or y + q[1] < Y - 3], x, y, stab(r)); cue(c, 'spikes')
def a_held(r, each=9, ink=False):
    l = r.l; yield from charge(r, l, each); c = r.c; L = pick(l, 48, 66, 88)
    def on():
        x, y = r.at(); charge_blow(r, ahead_(l, r.f, L), x - 6 * r.f, y); c.flash = 2 * ink
        for i in range(l - 1): k = Rock(r, 40 + 24 * i, (15, -12)[i], big=.7, high=30, wait=20 + 4 * i, hang=5); later(c, 29 + 4 * i, lambda k=k: k.burst())
    yield from fall(r, 26, 6, on, cut=stab(r), strike=3, hold=9); yield from r.move('boulderhead_slam', 3, 12)
# ---- set scenes, the same three questions for every set
def light_scene(chain, held, words, ground='grass'):
    def film(level):
        c = Field2(ground=ground); r = Rig(c, 42, 60, level); a = Mob(c, 82, 60, 'crab'); b = Mob(c, 4, 62, 'imp', dir='right'); b.hidden = True; a2_ = Mob(c, 124, 60, 'skeleton'); seek(r, a, speed=.35); a2_.way = lambda: (r.h.x + 70, 60); a2_.speed = .3
        def go():
            keys.say(words[0]); yield from r.stand(8); b.hidden = False; seek(r, b, gap=20, speed=.5)
            for i, f in enumerate(chain): keys.tap('light'); keys.say(words[min(i, len(words) - 1)]); yield from f(r)
            yield from r.home(8); [gone(c, f) for f in (a, b, a2_) if f.stunned > 0 and f.hits > 1]; keys.say(words[-1]); g = [Mob(c, 158, y, k) for y, k in ((60, 'wolf'), (74, 'crab'), (47, 'imp'))[:min(3, 1 + level)]]; [setattr(f, 'way', lambda f=f, y=f.y: (r.h.x + 32, y)) or setattr(f, 'speed', 1.2) for f in g]; yield from r.stand(16)
            yield from held(r); yield from r.home(9); yield from r.stand(17)
        return reel(c, go(), 210)
    return film
def heavy_scene(build, tap, held, words, ground='grass', x=34, dy=0, lead=14, each=9, more=0):
    def film(level):
        c = Field2(ground=ground); r = Rig(c, x, 60, level); T = 60 + dy; a = Mob(c, x + 38, T, 'crab'); b = Mob(c, x + 60, T + 6, 'imp'); seek(r, a, speed=.2); b.way = lambda: (r.h.x + 42, T + 6); b.speed = .3; C = Mob(c, x + 78, 80, 'wolf'); D = Mob(c, x + 92, 42, 'crab')
        def go():
            keys.say(words[0]); yield from r.stand(8)
            for i, f in enumerate(build):
                if i == len(build) - 1: come(r, C, 27, dy + 2, 30 + 2 * level, True); come(r, D, 41, dy - 5, 30 + 2 * level, True)
                keys.tap('light'); yield from f(r)
            keys.tap('heavy'); keys.say(words[1]); g = [Mob(c, 172 + 12 * i, T + (0, 7, -7)[i], k) for i, k in enumerate(('skeleton', 'crab', 'wolf'))][:1 + level]; n = 34 + level * each + more
            for f in g: f.x += 20
            yield from tap(r); [come(r, f, 34 + 18 * i, dy + (0, 7, -7)[i], n) for i, f in enumerate(g)]; yield from r.home(9); keys.say(words[2]); [gone(c, f) for f in (a, b, C, D) if not f.hidden and f.hits > 0 and not getattr(f, 'flung', 0)]; [setattr(f, 'way', lambda f=f: (230, f.y)) or setattr(f, 'speed', 2.8) for f in (a, b, C, D) if not f.hidden and f.stunned <= 0]; yield from r.stand(2)
            yield from held(r, each); yield from r.home(9); yield from r.stand(18)
        return reel(c, go(), 210)
    return film
def big_scene(chain, tap, held, words, kind='banger', ground='heath', dy=0, x=30, gap=27):
    def film(level):
        c = Field2(ground=ground); r = Rig(c, x, 60, level); a = Mob(c, x + 46, 60 + dy, kind); a.speed = .5; a.way = lambda: (r.h.x + gap, 60 + dy)
        def go():
            keys.say(words[0]); yield from r.stand(8)
            for f in chain: keys.tap('light'); yield from f(r)
            keys.say(words[1]); keys.tap('heavy'); yield from tap(r); yield from r.home(8); keys.say(words[2]); come(r, a, 32, dy, 26); yield from held(r, 7); yield from r.home(9); yield from r.stand(18)
        return reel(c, go(), 210)
    return film
def updown(chain, words, down=None, gap=25, y0=60):
    def film(level):
        c = Field2(); r = Rig(c, 88, y0, level, dir='up'); a = Mob(c, 88, y0 - gap - 6, 'crab'); a.way = lambda: (88, r.h.y - gap); a.speed = 1; d = Mob(c, 88, 108, 'crab', dir='left'); d.hidden = True
        def go():
            keys.say(words[0]); keys.stick(0, -1); yield from r.stand(3); keys.stick()
            for f in chain: keys.tap('light'); yield from f(r)
            a.hidden or a.hits < 2 or gone(c, a); yield from r.home(6); d.hidden = False; d.way = lambda: (88, r.h.y + gap + 1); d.speed = 1.6; r.rut = None
            if y0 > 56: yield from r.go(dy=52 - y0, v=2)
            yield from r.go(dy=2); keys.say(words[1]); yield from r.stand(3)
            for f in down or chain: keys.tap('light'); yield from f(r)
            d.hidden or gone(c, d); yield from r.home(6); yield from r.stand(12)
        return reel(c, go(), 175)
    return film
def a_fight(level):
    c = Field2(ground='heath'); r = Rig(c, 36, 58, level); W = [Mob(c, 92, 58, 'crab'), Mob(c, 124, 60, 'wolf'), Mob(c, 150, 50, 'imp')]; big = Mob(c, 190, 60, 'banger'); big.hidden = True; seek(r, W[0], speed=.4); W[1].way = lambda: (r.h.x + 62, 60); W[2].way = lambda: (r.h.x + 80, 54); N = [Mob(c, 186 + 14 * i, y, k) for i, (y, k) in enumerate(((52, 'wolf'), (67, 'crab')))]; [setattr(f, 'hidden', True) for f in N]
    def go():
        keys.say('HE BEATS THE GROUND, IT GIVES A STONE'); yield from r.stand(3); yield from r.go(8)
        for f in (a1, a2, a3): keys.tap('light'); yield from f(r)
        yield from r.home(7); keys.say('THE BOULDER STANDS'); come(r, big, 30, 1, 34); yield from r.stand(2); yield from r.roll_(-18, 9); r.face = r.h.dir = 'right'; yield from r.stand(2); keys.say('THE BIG ONE TAKES A STEP BACK')
        keys.tap('light'); yield from a1(r); come(r, N[0], 54, -7, 44); come(r, N[1], 68, 7, 44); keys.tap('light'); yield from a2(r)
        keys.say('THE WHOLE FIELD STANDS UP'); come(r, big, 32, 1, 24); yield from a_held(r, 4, True); yield from r.home(8); yield from r.stand(17)
    return reel(c, go(), 230)
# ---- set b: Do Not Stop the Stone
def orbit(r, turns, w0, w1, R=None, z=None, cut=None, go=0, wide=.72, clip='boulderhead_spin', each=None, tail=135):
    """round him without a rest, w0 to w1 degrees a frame; he turns with the stone and leans out against it. the stone's way is one curve through all calls"""
    face = r.face; h = r.h; r.cut = cut; names = {'right': ('right', 'down', 'left', 'up'), 'left': ('left', 'down', 'right', 'up'), 'down': ('down', 'left', 'up', 'right'), 'up': ('up', 'right', 'down', 'left')}[face]
    if not (r.pose and r.pose[0] == 'flat'): a = math.degrees(math.atan2(r.v, r.u)); r.pose = ('flat', [a + 360 if a < 0 else a, math.hypot(r.u, r.v), r.z])
    a0, R0, z0 = r.pose[1]; R = R or R0; z = z0 if z is None else z; n = max(1, round(360 * turns / ((w0 + w1) / 2))); half = None
    for q in range(n):
        t = (q + 1) / n; p = (w0 * t + (w1 - w0) * t * t / 2) / ((w0 + w1) / 2); a = a0 - 360 * turns * p; w = lerp(w0, w1, t); r.life = max(1.6, min(7, tail / w)); k = a // 180; new = k != half; half = k
        yield from r.move(clip, 1 + (q % 4 > 1), 1, flat=(a, lerp(R0, R, t), lerp(z0, z, t)), how='line', smear=True, new=new, wide=wide, turn=lambda _: names[round(a / 90) % 4], go=go / n)
        X, Y = r.flat(r.u, r.v); h.lean = -4 * X / max(1, math.hypot(r.u, r.v)); each and each(q)
    h.dir = face
PACE = ((28, 36, 44, 54), (15, 34, 46, 54), (18, 36, 50, 60))       # degrees a frame as each round begins: 1 quick from the start, 2 drags and then tears loose, 3 late, twice round at the shoulder
def lead(r):                                             # off his shoulder, down to his ankles, before his boots: there is the press
    w = PACE[r.l - 1][0]; cue(r.c, 'swing'); yield from orbit(r, .26, pick(r.l, 10, 6, 7), w, 24, r.r - 1, wide=.6, cut=fling(r, .9, 1.2) if r.face == 'up' else None)
def pass_(r, size=1):                                    # what a press does: at his boots the stone gets a kick, clods fly the way it goes
    c = r.c; x, y = r.at(); cue(c, 'pass'); c.burst('Wsou', x, y, 3, 6, 2.4 * size, 0, 80, lift=1.2, shape='chip', rest=10, streak=4, life=14); c.dust(x - 5, y + 2, 5, -1); c.jolt = max(c.jolt, 1)
def fling(r, v, up, size=1, kill=False):                 # a foe goes the way the stone goes there: ahead of him away from him, behind him the other way
    def f_(f):
        cue(r.c, 'contact'); knock(r, f, v if along(r, f) > -3 else -v, up, 20, spin=8 if up > 1.5 else 0, size=size, kill=kill)
        if f.big: f.vx = 1.9 * r.f
    return f_
def drags(r):                                            # level 2: the hoops catch whom they meet and take him half a round along, then he is let go of behind
    c = r.c; got = {}
    def f_(f):
        cue(c, 'contact')
        if f.big or f in got: knock(r, f, 3, 1, size=1.2); f.vx = 1.9 * r.f if f.big else f.vx; return
        got[f] = c.t; f.flash = 2; f.stunned = 60; crack_(c, 2, f.x, f.y + 2, f.high, 1); r.freeze(1)
        def w(sc, t):
            if f.hidden or f not in got: return
            if t - got[f] < 5 and r.smear: x, y = r.at(); f.vx = f.vy = f.vu = 0; f.lift = max(0, r.z - 6); f.x, f.y = x, y + (2 if y > r.h.y else -2); f.turn += 24
            else: del got[f]; f.lift = max(1, f.lift); hurl(r, f, 0, 3.4, 18); f.vx = (-1 if f.x < r.h.x else 1) * 3; f.vy = .3
        c.each.append(w)
    return f_
def b1(r):                                               # ankle high, once round
    p = PACE[r.l - 1]; r.pose = None if r.z > 18 else r.pose
    if r.pose is None: yield from lead(r)
    pass_(r, .8); groove(r); yield from orbit(r, 1, p[0], p[1], 27, r.r + 1, cut=fling(r, pick(r.l, .9, .9, .9), 1.2), go=3, wide=.66)
def b2(r):                                               # the same way on, at his hip
    p = PACE[r.l - 1]; pass_(r); r.l == 2 and groove(r); yield from orbit(r, 1, p[1], p[2], 30, r.r + 7, cut=fling(r, 1.4, 1.6, 1.1), go=3, wide=.72)
def climb(r, w, on=None):                                # behind his back it rises, then goes round over his head
    yield from orbit(r, .5, w, w, 25, 36, wide=.8, tail=120)
def b3(r, home=True):                                    # shoulder high, then over the head, and it comes to rest where it began
    c, l = r.c, r.l; p = PACE[l - 1]; pass_(r, 1.3); cue(c, 'swing'); hit = drags(r) if l == 2 else fling(r, 4.4, 2.6, 1.4, True)
    if l == 3: yield from orbit(r, 1, p[2], p[3], 33, r.r + 7, cut=fling(r, 1.4, 1.4, 1.2), go=3, wide=.8); pass_(r, 1.4)
    yield from orbit(r, 1, p[2] if l < 3 else p[3], p[3], pick(l, 31, 33, 35), r.r + pick(l, 11, 11, 9), cut=hit, go=3, wide=pick(l, .75, .8, .86)); l == 3 and flour(r)
    r.cut = None; yield from orbit(r, .25, p[3], p[3], 28, r.r + 14, wide=.8); yield from climb(r, p[3])
    if home: yield from orbit(r, .75, p[3], 40, 13, 42, wide=.7, tail=110); yield from orbit(r, .5, 34, 16, 18, 24, wide=.45, tail=60); r.h.lean = 0
def groove(r):                                           # where it passes low: 1 a scrape, 2 the hoops strike sparks and cut two lines, 3 a pale ring of flour in the grass
    c, l = r.c, r.l; px = {}; x, y = r.at(0, 0)
    for i in range(70, 171 if l < 3 else 191, 2 if l > 1 else 3):
        g = math.radians(i - 45); R = 25 + noise2(i // 7, 3) * 2
        for w in range(pick(l, 3, 5, 5)):
            a, b = r.flat(math.cos(g) * (R + w), math.sin(g) * (R + w)); q = round(a), round(b) + 1
            if noise2(i // 5, w, 4) > .42 and abs(i - 120) < 50 - 9 * abs(w - 2): px[q] = pick(l, 'w' if w else 'k', 'k' if w in (0, 4) else 'u', 'W' if w == 2 else 'u' if w in (1, 3) else 'w')
    lay(c, px, x, y, 60); X, Y = r.at(); cue(c, 'scrape')
    if l == 2: c.burst('spark', X, Y + 1, 2, 12, 3.4, 0 if r.face == 'right' else 180, 120, lift=1.6, life=16)
    else: sheds(c, l, X, Y, 2, 7, 2.2, 1.5)
def flour(r):                                            # level 3: what the turning stone flung off still hangs in a torn spiral, sinks
    c = r.c; x, y = r.at(0, 0)
    for i in range(30):
        if noise2(i, 77) < .35: continue
        g = i * .37 + rnd.uniform(-.15, .15); R = 12 + i * .95; c.puff(x + math.cos(g) * R, y + math.sin(g) * R * .6, 9 + 3 * noise2(i, 3), 2 + 4.5 * rnd.random() ** 2, rnd.choice(('WWyy', 'Wyyb', 'WWys')), rnd.randint(16, 28), vx=-math.sin(g) * .5, vy=math.cos(g) * .25, vu=-.1, z=1 if math.sin(g) > 0 else -9)
def b_early(r):                                          # too soon: it is behind him yet, he checks it and it bites the ground
    c = r.c; p = PACE[r.l - 1]; pass_(r, .8); yield from orbit(r, .42, p[0], p[1], 27, r.r + 1, go=2, wide=.66); r.cut = None; r.pose = None; keys.tap('light'); yield from r.move('boulderhead_drop', 1, 2, to=(-22, -8, r.r - 3), how='into'); cue(c, 'brake'); sheds(c, 1, *r.at(), 1, 9, 1.8, 2.2); c.dust(*r.at(), 7, -r.f); c.jolt = 4; bowl(c, 1, *r.at(), .8); yield from r.move('hurt', 0, 8, to=(-22, -8, r.r - 3), go=-3)
def b_held(r):                                           # held: round after round as long as he holds it, each one faster, and he walks with it
    c, l = r.c, r.l; p = PACE[l - 1]; keys.press('light', l); yield from lead(r)
    for i in range(l): pass_(r, .8 + .2 * i); groove(r) if i == 0 else None; yield from orbit(r, 1, p[1] - 6 + 7 * i, p[1] + 1 + 7 * i, 27 + 2 * i, r.r + 2 + 3 * i, cut=fling(r, 1.2, 1.4), go=7, wide=.66 + .06 * i); keys.stage(i + 1); cue(c, 'stage')
    keys.let('light'); yield from b3(r)
def over(r, k=1.0):                                      # all the way there is goes over the top and comes down before him
    p = PACE[r.l - 1]; yield from orbit(r, .25, p[2], p[3], 28, r.r + 14, wide=.8); yield from orbit(r, .25, p[3], p[3], 25, 32, wide=.8, tail=110); r.h.lean = 0; r.pose = None; r.life = pick(r.l, 5, 5, 6)
def b_tap(r):
    c = r.c; r.pose = None if r.z > 18 and r.u < -10 else r.pose
    if r.pose is None: yield from lead(r)
    yield from over(r); yield from fall(r, 28, 9, lambda: slam(r, pick(r.l, 1.1, 1.15, 1.2)), cut=lambda f: (cue(c, 'contact'), heave(r, f) if f.big else hurl(r, f, FAR[r.l - 1] * .6, 3.4)), strike=3, hold=6, clip='boulderhead_drop'); yield from r.move('boulderhead_drop', 3, 8)
def round_(l, f):                                        # out of the stone's own way: they run round him, 1 half a round, 2 a whole one, 3 on into a second, wider and taller as they go
    T = []; a = 20; R = pick(l, 33, 32, 32); w = 0; end = -pick(l, 190, 335, 560); step = 11
    while a > end:
        k = (20 - a) / (20 - end); g = math.radians(a); x, y = math.cos(g) * R * f, math.sin(g) * R * .56; z = 0 if k < .2 else 1 if k < .5 else 2; z = min(z, 1) if y > 5 and abs(x) < 26 else z
        T.append((round(x), round(y), z, w)); d = math.hypot(math.sin(g) * R, math.cos(g) * R * .56); a -= math.degrees(step / max(12, d)) * (1 if abs(math.cos(g)) < .6 else .8); w += pick(l, .8, .6, .45); R = lerp(pick(l, 33, 32, 32), pick(l, 40, 44, 58), k)
    return sorted(T, key=lambda t: t[1])
def b_long(r, each=9, ink=False):                        # held: round and round, wider and faster each time, then over the head and down
    c, l = r.c, r.l; p = PACE[l - 1]; keys.press('heavy', l); yield from lead(r)
    for i in range(l): pass_(r, .9 + .2 * i); yield from orbit(r, 1, p[1] + 5 * i, p[1] + 6 + 5 * i, 26 + 3 * i, r.r + 2 + 5 * i, cut=fling(r, .5, 1.2), wide=.66 + .08 * i); keys.stage(i + 1); cue(c, 'stage'); c.dust(r.h.x, r.h.y + 2, 6, 1)
    pass_(r, 1.4); yield from orbit(r, 1, p[2], p[3], 31, r.r + 11, cut=fling(r, .5, 1.2), wide=.85); keys.let('heavy'); l == 3 and flour(r); yield from over(r)
    def on(): c.flash = 2 * ink; charge_blow(r, round_(l, r.f), *r.at(0, 0))
    yield from fall(r, 28, 6, on, cut=stab(r), strike=3, hold=9); yield from r.move('boulderhead_slam', 3, 12)
def b_light(level):
    c = Field2(ground='lawn'); r = Rig(c, 58, 62, level); a = Mob(c, 96, 62, 'crab'); seek(r, a, gap=25, speed=.45); b = Mob(c, 10, 62, 'imp', dir='right'); seek(r, b, gap=24, speed=.6); s = Mob(c, 134, 66, 'skeleton'); s.way = lambda: (r.h.x + 35, 66); s.speed = .5
    def go():
        keys.say('PRESS AS IT PASSES HIS BOOTS'); yield from r.stand(8); yield from lead(r)
        for f, w in ((b1, 'ANKLE'), (b2, 'HIP, NO REST'), (b3, 'SHOULDER, OVER THE HEAD')): keys.tap('light'); keys.say(w); yield from f(r)
        yield from r.stand(4); [gone(c, f) for f in (a, b, s) if f.hits > 1 and not f.hidden]
        if level < 3: keys.say('TOO SOON: IT BITES THE GROUND'); yield from lead(r); keys.tap('light'); yield from b_early(r); yield from r.home(7)
        g = [Mob(c, 150 if level == 1 else 172, 62, 'wolf'), Mob(c, 2, 65, 'crab', dir='right'), Mob(c, 188, 68, 'imp')][:1 + level]; [come(r, f, d, e, 28) for f, d, e in zip(g, (27, -27, 44), (0, 3, 6))]; yield from r.stand(pick(level, 14, 6, 10))
        keys.say('HELD: ROUND AND ROUND, HE WALKS'); yield from b_held(r); yield from r.stand(17)
    return reel(c, go(), 210)
def b_heavy(level):
    c = Field2(ground='lawn'); x = 54; r = Rig(c, x, 62, level); a = Mob(c, x + 36, 62, 'crab'); seek(r, a, gap=25, speed=.4); b = Mob(c, x + 66, 68, 'imp'); b.way = lambda: (r.h.x + 45, 68); b.speed = .4
    def go():
        keys.say('LIGHT: THE WAY BUILDS'); yield from r.stand(8); yield from lead(r)
        for f in (b1, b2): keys.tap('light'); yield from f(r)
        keys.tap('heavy'); keys.say('HEAVY: OVER THE TOP'); yield from b_tap(r); g = [Mob(c, (184, 0, 200, 214)[i], 62 + (3, 2, -8, 10)[i], k, dir=('left', 'right')[i == 1]) for i, k in enumerate(('skeleton', 'crab', 'wolf', 'imp'))][:1 + level]
        for i, f in enumerate(g): come(r, f, (42, -42, 58, 62)[i], (3, 2, -8, 10)[i], pick(level, 32, 40, 47)); later(c, pick(level, 34, 42, 48), lambda f=f, i=i: come(r, f, (33, -28, pick(level, 0, 37, 45), 41)[i], (3, 2, -8, 10)[i], 8))
        yield from r.home(9); [gone(c, f) for f in (a, b) if not f.hidden and f.hits > 1 and not getattr(f, 'flung', 0)]; yield from r.stand(2); keys.say('HELD: ROUND, WIDER, THEN DOWN'); yield from b_long(r); yield from r.home(9); yield from r.stand(18)
    return reel(c, go(), 210)
def b_fight(level):
    c = Field2(ground='wheat'); r = Rig(c, 46, 62, level); A = Mob(c, 94, 62, 'crab'); B = Mob(c, 116, 68, 'wolf'); I = Mob(c, 2, 62, 'imp', dir='right'); seek(r, A, gap=25, speed=.4); B.way = lambda: (r.h.x + 42, 68); B.speed = .4; seek(r, I, gap=24, speed=.6); big = Mob(c, 190, 63, 'banger'); big.hidden = True; N = [Mob(c, 190 + 12 * i, 62 + (-9, 9)[i], k) for i, k in enumerate(('wolf', 'crab'))]; [setattr(f, 'hidden', True) for f in N]
    def go():
        keys.say('ONCE IT MOVES, NEVER LET IT STOP'); yield from r.stand(3); yield from r.go(6); yield from lead(r)
        for f in (b1, b2, b3): keys.tap('light'); yield from f(r)
        come(r, big, 30, 1, 36); yield from r.stand(2); yield from r.roll_(-20, 9); r.face = r.h.dir = 'right'; yield from r.stand(2); keys.say('OVER THE TOP: ITS KNEES GIVE'); keys.tap('heavy'); yield from b_tap(r); yield from r.home(6)
        keys.say('ROUND AND ROUND, THEN DOWN'); come(r, big, 38, 1, 40); [come(r, f, 50 - 6 * i, (-9, 9)[i], 48) for i, f in enumerate(N)]; yield from b_long(r); yield from r.home(8); yield from r.stand(17)
    return reel(c, go(), 230)
# ---- set c: The Rut
RUTV = (9, 10, 13)                                       # how far before his boots it runs, looking right; the foes stand on that line
def ruty(l): return round(RUTV[l - 1] * .6)
class Rut:                                               # where it rolled, each time deeper: 1 a row of pits where the stone hopped, 2 a clean track with the hoops' print, 3 a trench with torn walls
    def __init__(s, r): s.r, s.c, s.on = r, r.c, {}; s.life = 90 if r.face in ('left', 'right') else 56; s.c.low.append(s.d)
    def add(s, x, y, hop=0):
        q = s.on.setdefault((round(x / 3), round(y / 3)), [x, y, 0, 0, 0]); q[3] = max(q[3], max(.25, 1 - (hop / 3.4) ** 2))
        if s.c.t - q[4] > 3: q[2] += 1
        q[4] = s.c.t
    def deep(s, x, y): return max([q[2] for q in s.on.values() if abs(q[0] - x) < 6 and abs(q[1] - y) < 11 and 3 < s.c.t - q[4] < s.life] or [0])
    def d(s, sc, t):
        l = s.r.l; best = {}; side = True; live = [(q[0] if side else q[1]) for q in s.on.values() if t - q[4] < s.life * .8]
        if not live: return
        lo, hi = min(live), max(live)
        for (i, j), (x, y, n, wide, t0) in s.on.items():
            k = (t - t0) / s.life
            if k >= 1: continue
            w = pick(l, 2.6, 4, 4.6) + min(3, n) * pick(l, .5, .5, .9); m = x if side else y; ends = min(1, max(.1, .2 + .13 * min(m - lo, hi - m))); w *= wide * min(1, (1 - k) * 4) * ends * (.72 + .6 * soft(m * .8 + 40, 30, 6)); mid = 2.6 * (soft(m * .5 + 40, 9, 3) - .5)
            for a in (-3, -2, -1, 0, 1, 2, 3):
                for b in range(-10, 11):
                    X, Y = (round(x) + a, round(y + mid) + b) if side else (round(x + mid) + b, round(y) + a); e = (b - .3) / (w * (1.1 - .16 * abs(a)) * (.8 + .4 * soft((X if side else Y) * .9 + 50, 20 + 20 * (b > 0), 7))); q = abs(e)
                    if q > 1.5 or k > .5 and noise2(X, Y, 5) < (k - .5) * 2: continue
                    if (X, Y) not in best or q < best[X, Y][0]: best[X, Y] = (q, e, b, n)
        out = {}
        for (X, Y), (q, e, b, n) in best.items():
            if q > 1:                                    # what it threw out lies along its rim in lumps
                if noise2(X // 3, Y // 2, 9) > (.62 if l < 3 else .4): out[X, Y] = 'u' if l > 1 and noise2(X // 2, Y, 2) > .5 else turf(s.c, X, Y)
            else: out[X, Y] = 'k' if e < (-.55 if n < 2 else -.3) + .25 * noise2(X // 4, Y // 4, 6) else ('u' if e > .45 else 'w') if l == 1 else ('k' if abs(e - .35) < .16 and (X if side else Y) % 5 else 'w' if e < .7 else 'u') if l == 2 else 'k' if n > 1 and abs(e - .4) < .13 else 'u' if soft(X * .7, Y * 1.4, 12) > .56 else 'w'
        sc.flat(Cell(out), 0, 0)
def grind(r, clip, i, n, u0, u1, how='hang', go=0, v=None, wide=.8, cut=None, on=True):      # the stone rolls along the ground from u0 to u1, its rut under it, earth thrown from it
    c, l = r.c, r.l; r.rut = getattr(r, 'rut', None) or Rut(r); look = r.face in ('up', 'down'); v = (0 if look else RUTV[l - 1]) if v is None else v; r.drag = True; r.cut = cut; r.met = set(); cue(c, 'rumble'); f = r.f if u1 > u0 else -r.f; h0 = None
    for q in range(n):
        a = lerp(u0, u1, EASE[how](q / n)); b = lerp(u0, u1, EASE[how]((q + 1) / n)); hop = lambda u: abs(math.sin(u * math.pi / 17)) * 6 if l == 1 else 0; pt = lambda q: (29 * math.cos(math.radians(q)), 29 * math.sin(math.radians(q))) if look else (q, v); r.pose = ('to', [r.u, r.v, r.z])
        yield from r.move(clip, i if q < n - 1 else i + 1, 1, to=(*pt(b), r.r + hop(b)), how='line', smear=True, wide=wide, go=go / n); m = max(1, round(abs(b - a) / (5 if look else 2.5)))
        for e in range(m):
            u = lerp(a, b, (e + .5) / m); x, y = r.at(*pt(u)); hop(u) < 3 and r.rut.add(x, y + 1, hop(u))
        x, y = r.at(); w = r.flat(1 if u1 > u0 else -1, 0) if not look else r.flat(0, 1 if u1 > u0 else -1)
        if l > 1 or hop(b) < 3: c.burst('ouuw', x, y, 2, 4, 1.8, math.degrees(math.atan2(w[1], w[0])), 90, lift=2, shape='chip', rest=12, streak=0, life=20); c.dust(x, y + 1, 4, -f)
        if l == 1 and hop(b) < 2.5: cue(c, 'hop')
        if l == 2: c.burst('spark', x, y + 1, 1, 4, 2.6, math.degrees(math.atan2(-w[1], -w[0])), 70, lift=1, life=11)
        if l == 3: walls(r, x, y, f)
    r.drag = False
@functools.lru_cache(maxsize=None)
def clod(k, sd, size=1.0):                                         # torn earth thrown up beside the wheel: a sharp lump of it, bending over as it falls
    px = {}; H = max(3, round((7, 11, 9, 5)[k] * size))
    for y in range(H):
        t = y / H; W = (3.6 * (1 - t) ** .7 + .4) * (.6 + .5 * size)
        for a in range(-4, 5):
            if abs(a) <= W * (.8 + .4 * noise2(y, sd)): px[round(a - 4 * t * t * (1 + k * .5)), -y] = 'o' if a < -W * .4 else 'u' if a < W * .4 else 'w'
    return ink(px)
def walls(r, x, y, f):                                   # level 3: earth stands up on both sides of the wheel and falls out; none before his legs
    c = r.c; t0 = c.t; look = r.face in ('up', 'down'); S = [(rnd.uniform(-2, 2), -7, 1), (rnd.uniform(-2, 2), 7, 0)] if not look else [(-9, rnd.uniform(-2, 2), 1), (9, rnd.uniform(-2, 2), 1)]
    S = [(a + rnd.uniform(-3, 3) * (not look), b, q, rnd.choice((.45, .7, 1, 1.35))) for a, b, q in S if rnd.random() < .72]
    def d(sc, t):
        k = t - t0
        if k > 7: return
        for i, (a, b, back, size) in enumerate(S):
            if not back and abs(x + a - r.h.x) < 17: continue
            px = clod(min(3, k // 2), round(x) % 7 + i, size); g = -f if not look else (1 if a < 0 else -1); sc.put(Cell(px if g < 0 else {(-p, q): v for (p, q), v in px.items()}), x + a - f * k * .8 * (not look) + (a / 9 * k if look else 0), y + b + (b / 7 * k * .5 if not look else 0), lift=max(0, 3 - k), shadow=False, z=-1)
    c.each.append(d)
def runs_on(r, L, cut):                                  # level 3: the furrow does not stop with the stone, it tears on through the ground ahead by itself
    c = r.c; x, y = r.at(); f = r.f; met = set(); cue(c, 'runs-on'); w = r.flat(1, 0)
    def d(sc, t, t0=c.t):
        k = t - t0
        if 0 < k <= L // 6:
            for e in (0, 2, 4): r.rut.add(x + w[0] * (k * 6 - e), y + w[1] * (k * 6 - e) + 1)
            X, Y = x + w[0] * k * 6, y + w[1] * k * 6; walls(r, X, Y, f); c.burst('ouuw', X, Y, 2, 4, 1.4, lift=2.4, shape='chip', rest=12, streak=0, life=20)
            for g in list(c.foes):
                if g not in met and not g.hidden and math.hypot(g.x - X, (g.y - Y) * 1.3) < 11: met.add(g); cut(g)
    c.each.append(d)
def cutc(r, v, up, size=1, kill=False):                  # on fresh ground it nudges, in the rut it flings: one burst twice the other
    def f_(f):
        d = min(2, r.rut.deep(f.x, f.y)); s_ = 1 if v > 0 else -1; v_ = v * (.8 + .75 * d) if r.face in ('left', 'right') or kill else .2; cue(r.c, 'hard-hit' if d else 'contact'); knock(r, f, v_, (1 if not d else up + .7 * d), 18 + 6 * d, spin=0 if not d else 12 * s_, size=size * (.7 + .5 * d), kill=kill, stop=None if d else 0)
        if f.big: f.vx = 1.7 * r.f * (1 + .3 * d)
    return f_
def c1(r):                                               # down behind him and across: 1 hops over in a wink, 2 is dragged off, 3 is long in coming
    c, l = r.c, r.l; look = r.face in ('up', 'down'); w = 0 if look else RUTV[l - 1]
    if look: yield from r.move('boulderhead_swing', 0, 5, to=(12, -24, r.r), how='drop'); u0, u1 = -64, 60; at = lambda q: (29 * math.cos(math.radians(q)), 29 * math.sin(math.radians(q)), r.r)
    else: yield from r.move('boulderhead_swing', 0, 5, to=(-22, w, r.r), how='drop', go=-2); u0, u1 = -26, 30; at = lambda q: (q, w, r.r)
    cue(c, 'thud'); c.dust(*r.at(), 5, -1); sheds(c, 1, *r.at(), 1, 5, 1.2, 1.4); yield from r.move('boulderhead_swing', 0, pick(l, 2, 5, 9), to=at(u0), how='out', trem=1)
    yield from grind(r, 'boulderhead_swing', 1, pick(l, 4, 6, 6), u0, u1, how=pick(l, 'line', 'into', 'hang'), go=6 * (not look), cut=cutc(r, 1.6, 1.4), wide=.7); yield from r.move('boulderhead_swing', 3, pick(l, 2, 4, 4), to=at(u1 + 2), how='out')
def c2(r):                                               # back in its own rut
    l = r.l; look = r.face in ('up', 'down'); w = 0 if look else RUTV[l - 1]; u0, u1 = 35, -28
    if look: yield from grind(r, 'boulderhead_back', 1, 5, 62, -62, cut=cutc(r, 1.8, 1.8, 1.1), wide=.9); yield from r.move('boulderhead_back', 3, 3); return
    yield from r.move('boulderhead_back', 0, pick(l, 2, 4, 5), to=(u0, w, r.r), how='out', trem=1); yield from grind(r, 'boulderhead_back', 1, pick(l, 3, 4, 4), u0, u1, cut=cutc(r, -1.7 if not look else 1.4, 1.6, 1.1), wide=.9); yield from r.move('boulderhead_back', 3, pick(l, 2, 3, 3), to=(u1 - 2, w, r.r), how='out')
def c3(r):                                               # again, faster, off the end, up and over; at 3 the furrow tears on without it
    c, l = r.c, r.l; look = r.face in ('up', 'down'); w = 0 if look else RUTV[l - 1]; u0, u1 = (-62, 44) if look else (-32, 26)
    yield from r.move('boulderhead_swing', 0, pick(l, 2, 3, 4), to=(u0, w, r.r) if not look else None, how='out', trem=1); yield from grind(r, 'boulderhead_swing', 1, pick(l, 2, 3, 3), u0, u1, go=6 * (not look), how='line', cut=cutc(r, 2, 2.2, 1.3), wide=1.05); r.cut = None
    if l == 3: runs_on(r, 48 if not look else 24, cutc(r, 2.4, 2.4, 1.2, True))
    yield from r.move('boulderhead_swing', 2, 2, to=(29, w * .6, 25) if not look else (18, 22, 25), how='line', smear=not look, wide=1.05); yield from r.move('boulderhead_slam', 0, pick(l, 2, 3, 4), to=(17, w * .3, 38), how='out', lift=pick(l, 4, 3, 5)); r.vt = w
    yield from fall(r, 27, 5, lambda: slam(r, pick(l, .8, .9, .7), ring=l < 3), cut=lambda f: (cue(c, 'contact'), knock(r, f, 3.6, 2, 26, size=1.4, kill=True)), hold=5); r.vt = 0; yield from r.move('boulderhead_slam', 3, 4)
def c_held(r):                                           # held: he runs behind it, it rolls before him through all of them
    c, l = r.c, r.l; keys.press('light', l); r.rut = getattr(r, 'rut', None) or Rut(r); V = RUTV[l - 1]; yield from r.move('boulderhead_swing', 0, 5, to=(21, V, r.r), how='drop'); cue(c, 'thud'); L = getattr(r, 'run', 0) or pick(l, 34, 44, 52); r.met = set(); r.drag = True; r.cut = cutc(r, 2.6, 1.8, 1.1, kill=l > 1); cue(c, 'rumble'); n = round(L / 2.6); st = [n * (i + 1) // l - 1 for i in range(l)]
    for k in range(n):
        q = L / n * (.6 + .8 * k / n); r.h.x += q * r.f; r.h.act, r.h.i, r.h.own = 'run', k // 2 % 6, (6, -7); r.pose = None; hop = abs(math.sin(k * .8)) * 5 if l == 1 else 0; r.u, r.v, r.z = 23 + math.sin(k) * .6, V, r.r + hop; r.smear = True; r.sub = []; r.wide = .8; x, y = r.at(); hop < 3 and (r.rut.add(x, y + 1, hop), r.rut.add(x - 3 * r.f, y + 1, hop)); c.t % 2 or c.dust(x - 6 * r.f, y + 2, 4, -r.f); l == 2 and c.burst('spark', x, y, 1, 2, 2.4, 180, 80, lift=1, life=10); l == 3 and k % 2 == 0 and walls(r, x, y, r.f)
        if k in st: keys.stage(st.index(k) + 1); cue(c, 'stage')
        yield
    r.smear = False; r.drag = False; keys.let('light'); r.cut = None; l == 3 and runs_on(r, 42, cutc(r, 2.4, 2.4, 1.2, True)); yield from r.move('boulderhead_swing', 2, 2, to=(29, V * .6, 25), how='line', smear=True); yield from r.move('boulderhead_slam', 0, 3, to=(17, 2, 38), how='out'); r.vt = V; yield from fall(r, 27, 4, lambda: slam(r, .9), cut=cutc(r, 3, 2, 1.3, kill=True), hold=5); r.vt = 0
def both_ways(l, f, L):                                  # along the rut, away from the blow on both sides: tall ahead, low behind him
    return sorted(ahead_(l, f, L) + [(-(16 + 6 * i) * f, (1 if i % 2 else -1) - 1, (1, 0, 1, 1, 0, 0, 0)[i] if i < pick(l, 2, 4, 6) - 1 else 0, 2 + i * .8) for i in range(pick(l, 2, 4, 6)) if i * 6 + 16 > 40 or i * 6 + 16 < 14 or l > 1 and i * 6 + 16 > 38], key=lambda t: t[1])
def c_tap(r):                                            # lifted out and brought down at the rut's end: the rut's own stones jump
    c, l = r.c, r.l; w = RUTV[l - 1]; yield from r.move('boulderhead_slam', 0, pick(l, 3, 4, 5), to=(-22, w, r.r), how='both'); yield from r.move('boulderhead_slam', 0, pick(l, 4, 5, 7), to=(-8, 2, 34), how='both'); r.vt = w
    def on(): slam(r, 1.05, ring=False); x, y = r.at(); needles(c, l, [((13 + 8 * i) * r.f, (2, -3)[i % 2], (0, 1, 1, 0)[i], 1 + i) for i in range(pick(l, 2, 3, 4))], x, y, lambda f: heave(r, f), life=pick(l, 11, 13, 15), rent=.8)
    yield from fall(r, 27, 7, on, cut=lambda f: (cue(c, 'contact'), heave(r, f)), strike=3, hold=6); r.vt = 0; yield from r.move('boulderhead_slam', 3, 8)
def c_long(r, each=9, ink=False):
    l, c = r.l, r.c; r.rut = getattr(r, 'rut', None) or Rut(r); yield from c1(r); yield from charge(r, l, each); L = pick(l, 48, 66, 82)
    def on():
        x, y = r.at(); [r.rut.add(x + q * r.f, y) for q in range(-60, 16, 3) if abs(q + 30) > 12 or l > 1]; charge_blow(r, both_ways(l, r.f, L), x - 6 * r.f, y); c.flash = 2 * ink
        if l == 3: Wheel(r)
    r.vt = RUTV[l - 1]; yield from fall(r, 26, 5, on, cut=stab(r), strike=3, hold=9); r.vt = 0; yield from r.move('boulderhead_slam', 3, 14)
class Wheel:                                             # level 3, loved: the millstone comes off the mast, rolls out on its rope through all, and is reeled home
    def __init__(s, r): s.r, s.c = r, r.c; s.k = 0; s.x, s.y = r.at(); s.x0 = s.x; s.roll = 0; s.met = set(); s.solid = False; r.c.acts.append(s); r.bare = True; cue(r.c, 'wheel')
    def tick(s):
        r = s.r; s.k += 1; k = s.k
        if k > 24: r.bare = False; return
        hx = r.at()[0]; o = s.x; s.x = lerp(s.x0, s.x0 + 74 * r.f, 1 - (1 - k / 12) ** 2) if k <= 12 else lerp(s.x0 + 74 * r.f, hx, ((k - 12) / 12) ** 2); s.roll += (s.x - o) / 10; r.rut.add(s.x, s.y + 5); r.rut.add((s.x + o) / 2, s.y + 5); k % 2 or (s.c.dust(s.x, s.y + 6, 5, -1), sheds(s.c, 3, s.x, s.y + 5, 2, 3, 1.8, 2))
        for f in list(s.c.foes):
            if f not in s.met and not f.hidden and abs(f.x - s.x) < 18 and abs(f.y - s.y) < 14: s.met.add(f); stab(r)(f)
    def draw(s, sc):
        if s.k > 24: return
        r = s.r; X, Y = r.at(); n = max(1, round(abs(s.x - X))); px = {(round((s.x - X) * i / n), round(5 * i / n - 9 + 3 * math.sin(i / n * math.pi) - (i % 4 == 0))): 's' if i % 4 < 2 else 'o' for i in range(n)}
        sc.put(Cell(ink(px)), X, Y, shadow=False, z=7); sc.put(Cell(head(3, s.roll)), s.x, s.y + 6, lift=10, shadow=False, z=5)
def c_light(level):
    c = Field2(ground='grass'); r = Rig(c, 54, 56, level); V = ruty(level); a = Mob(c, 92, 56 + V, 'crab'); a.way = lambda: (r.h.x + 27, 56 + V); a.speed = .4; s = Mob(c, 132, 57 + V, 'skeleton'); s.way = lambda: (r.h.x + pick(level, 52, 54, 68), 57 + V); s.speed = .35; b = Mob(c, 4, 56 + V, 'imp', dir='right'); b.way = lambda: (r.h.x - 25, 56 + V); b.speed = .6
    def go():
        keys.say(pick(level, 'IT HOPS, HE STEERS', 'IT IS DRAGGED, IT CUTS A TRACK', 'IT ROLLS, THE EARTH STANDS UP')); yield from r.stand(8)
        for f, w in ((c1, 'ACROSS: IT LEAVES A RUT'), (c2, 'BACK IN ITS RUT: HARDER'), (c3, 'AGAIN, OFF THE END, UP AND OVER')): keys.tap('light'); keys.say(w); yield from f(r)
        [gone(c, f) for f in list(c.foes) if f.hits > 1 and not f.hidden]; g = [Mob(c, 172, 56 + V, 'wolf'), Mob(c, 184, 56 + V + 2, 'crab'), Mob(c, 196, 55 + V, 'imp')][:level]; [come(r, f, 44 + 18 * i, V + (0, 2, -1)[i], 40) for i, f in enumerate(g)]; yield from r.home(8); yield from r.stand(8)
        keys.say('HELD: HE RUNS BEHIND IT'); yield from c_held(r); yield from r.move('boulderhead_slam', 3, 4); yield from r.home(9); yield from r.stand(17)
    return reel(c, go(), 210)
def c_fight(level):
    V = ruty(3); c = Field2(ground='beach'); r = Rig(c, 48, 56, level); A = Mob(c, 98, 56 + V, 'crab'); B = Mob(c, 138, 57 + V, 'wolf'); I = Mob(c, 4, 56 + V, 'imp', dir='right'); A.way = lambda: (r.h.x + 27, 56 + V); A.speed = .4; B.way = lambda: (r.h.x + 48, 57 + V); B.speed = .4; I.way = lambda: (r.h.x - 25, 56 + V); I.speed = .6; big = Mob(c, 190, 58 + V, 'banger'); big.hidden = True; N = [Mob(c, 190 + 12 * i, 56 + V + (-8, 8)[i], k) for i, k in enumerate(('wolf', 'crab'))]; [setattr(f, 'hidden', True) for f in N]
    def go():
        r.run = 24; keys.say('THE RUT IS HIS ROAD'); yield from r.stand(3); yield from r.go(7)
        for f in (c1, c2, c3): keys.tap('light'); yield from f(r)
        I.way = lambda: (-40, 60); I.speed = 2; yield from r.home(6); come(r, big, 48, V + 1, 26); yield from r.roll_(-40, 11); r.face = r.h.dir = 'right'; yield from r.stand(3); keys.say('HE RUNS IT INTO THE BIG ONE'); yield from c_held(r); yield from r.home(5)
        keys.say('THE RUT BREAKS OPEN'); come(r, big, 34, V + 1, 34); [come(r, f, 52 + 10 * i, V + (-8, 8)[i], 48) for i, f in enumerate(N)]; yield from c_long(r, 2); yield from r.home(8); yield from r.stand(17)
    return reel(c, go(), 230)
T3 = ('LOOKING UP', 'LOOKING DOWN')
SCENES = dict(arms=arms, a_light=light_scene((a1, a2, a3), drum, ('ONE BLOW DOWN: A STONE JUMPS UP', 'THE NEXT SENDS IT', 'BOTH IN ONE TURN', 'HELD: A STONE A BEAT, ONE BLOW FOR ALL')),
    a_heavy=heavy_scene((a1, a2), a_tap, a_held, ('LIGHT: UP, AND ACROSS', 'HEAVY: THE FIELD HOPS AND FALLS BACK', 'HELD: ITS ROCKS STAND UP')), a_big=big_scene((a1, a2, a1, a2), a_tap, a_held, ('EACH STONE COSTS IT A STEP', 'THE FIELD COMES DOWN ON IT', 'HELD: ITS ROCKS THROW EVEN THIS ONE')), a_fight=a_fight, a_updown=updown((a1, a2, a3), T3, (a1, a2)),
    b_light=b_light, b_heavy=b_heavy, b_big=big_scene((b1, b2, b3), b_tap, b_long, ('EVERY ROUND COSTS IT A STEP', 'OVER THE TOP: ITS KNEES GIVE', 'HELD: ROUND, WIDER, THEN DOWN'), x=44, gap=28), b_fight=b_fight, b_updown=updown((b1, b2, b3), T3, y0=56),
    c_light=c_light, c_heavy=lambda l: heavy_scene((c1, c2), c_tap, c_long, ('LIGHT: OUT AND BACK, THE RUT IS THERE', 'HEAVY: DOWN AT ITS END', 'HELD: THE RUT BREAKS OPEN'), ground='sand', x=44, dy=ruty(l), lead=16, each=8, more=(17, 24, 28)[l - 1])(l), c_big=lambda l: big_scene((c1, c2, c3), c_tap, c_long, ('ON THE SHIN, THERE AND BACK', 'DOWN AT THE END OF THE RUT', 'HELD: THE RUT BREAKS UNDER IT'), dy=ruty(l), x=32)(l), c_fight=c_fight, c_updown=updown((c1, c2, c3), T3, gap=28, y0=62))
LEVELS = {k + n: q for k in 'abc' for n, q in (('_big', (2,)), ('_fight', (3,)), ('_updown', (2,)))}
