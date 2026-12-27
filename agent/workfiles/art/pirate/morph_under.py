# morph_under.py: the pirate and the black water he brings along, three ideas of the page pirate-morph: he goes under and comes up as the
# other (change), only the hat goes on (dash), he walks the bottom of the river (gate). one water for all: Sea, line, pour, crown, bubble
from morph_kit import *
from base import Front, drawn
F = Front
BLACK = dict(deep='k', sheen='n', glint='b', lit='y', foam='y'); RIVER = dict(deep='b', sheen='b', glint='W', lit='W', foam='W')
def grid(t): r = t.split(); return ink({(x - len(r[0]) // 2, y - len(r) + 1): v for y, l in enumerate(r) for x, v in enumerate(l) if v != '.'})
HAND = [grid(t) for t in ('...o.... .o.o.o.. .o.o.o.o .ooooo.o ..oooou. ..ooou.. ..ooou.. .rrrww.. .urrww.. .uuuww.. .uuuww.. .uuuww..',
                         '........ ........ ..oo.o.. .oooooo. .ooouou. ..ooou.. ..ooou.. .rrrww.. .urrww.. .uuuww.. .uuuww.. .uuuww..')]
BUB = [dict(q) for q in ({(0, 0): 'y', (1, 0): 'b'}, {(-1, 0): 'y', (0, 0): 'b', (1, 0): 'b', (0, -1): 'W', (1, -1): 'y'},
                             {(x, -y): 'W' if (x, y) in ((-2, 2), (-1, 3), (-2, 3)) else 'n' if (x, y) in ((0, 0), (1, 0), (0, 1), (1, 1), (2, 0), (2, 1), (1, 2)) else 'b' if x + 1 > y else 'y' for x in range(-3, 4)
                             for y in range(5) if math.hypot(x, y * .9) < 3.6})]
def bubble(c, x, y, big=2, wait=0, life=9, own=None, rim='b'):    # a dome that swells out of the water, holds, tears into three drops
    t0 = c.t + wait
    def d(sc, t):
        k = t - t0
        if k < 0 or k > life + 2: return
        if k <= life: sc.put(Cell({**{(a + i, b + j): rim for a, b in BUB[min(big, k)] for i, j in ((1, 0), (-1, 0), (0, -1), (0, 1))}, **BUB[min(big, k)]}, True), x + (own() if own else 0), y, shadow=False, z=.6)
        else: r = 2 + (k - life) * 2; sc.put(Cell({(-r, -2): 'W', (-r + 1, -3): 'y', (r, -3): 'W', (r - 1, -4): 'y', (0, -3 - r): 'W', (0, -2 - r): 'y'}, True), x, y, shadow=False, z=.6)
    c.each.append(d)
def crown(c, x, y, size=1.0, tones='Wybn', lean=0, seed=1, low=.42, z=1.5, life=None, rim=True):   # water thrown up round what falls through it: a torn wall, open in the middle, spikes that bow out and let drops go
    t0 = c.t; r = random.Random(seed); m = 9; S = [(.55, 1.05, .7, .95, .45)[(_ * 2 + seed) % 5] * r.uniform(.85, 1.15) for _ in range(m)]
    J = [r.uniform(-.12, .12) for _ in range(m)]; B = [r.uniform(-.5, .5) for _ in range(m)]; life = life or round(8 + 3 * size); let = set()
    def d(sc, t):
        k = (t - t0 + 1) / life
        if k > 1: return
        up = math.sin(min(1, k * .86 + .2) * math.pi) ** .7; R = (7 + 7 * size) * (.72 + .42 * EASE['out'](k)); back, front = {}, {}; n = 150
        for i in range(n):
            w = i / n * math.tau; q = i / n * m; j = int(q); u = abs(q - j - .5 - J[j]) * 2; spike = max(0, 1 - (u / .8) ** 1.7) * .75 * S[j] * (.2 + .8 * abs(math.sin(w))) * (.62 if math.sin(w) < 0 else 1) * (1 + lean * math.cos(w) * .4)
            wall = low * (1 - k * .9) * (.6 + .4 * soft(i * .5, 3, seed))
            h = 17 * size * max(wall * up, (wall + spike) * up)
            here = back if math.sin(w) < 0 else front; cut = max(0, k - .5) * 1.9
            for v in range(round(h) + 1):
                e = v / max(1, 17 * size)
                if v / max(1, h) < cut or (h < 1.2 and k > .4): continue
                o = 1 + (e ** 1.6) * (.45 + k * .5); X = math.cos(w) * R * o + (lean * 7 + B[j] * 9 * e) * e * size; X = max(-R * 1.3, min(R * 1.3, X)); Y = math.sin(w) * R * .36 - v; top = v > h - 2
                tone = (tones[1] if top else tones[3] if v < h * .4 else tones[2]) if here is back else \
                    (tones[0] if v > h - 1.5 and spike > .3 else tones[1] if top or math.cos(w) < -.55 or u < .2 else tones[2] if v > 1 else tones[3]); here[round(X), round(Y)] = tone
            if k > .42 and u < .1 and j not in let and S[j] > .6: let.add(j); c.bit(x + math.cos(w) * R * 1.5, y + math.sin(w) * 2, h, math.cos(w) * .8 + lean, 0, .9, .34, 10, tones[:3], 3)
        if back: sc.put(Cell(back, True), x, y, shadow=False, z=-.6)
        if front: sc.put(Cell(ink(front) if rim and k < .5 else front, True), x, y + 1, shadow=False, z=z)
    c.each.append(d)
class Sea:
    """black water in the turf: a hole with a torn edge, its near bank lit, sheen that slides. rx, ry eased by whoever holds it; rip(x, y)
    sends broken ripples out, they end at the bank"""
    def __init__(s, c, x, y, seed=3): s.c, s.x, s.y, s.seed, s.rx, s.ry, s.rips, s.wet, s.x0 = c, x, y, seed, 0, 0, [], 0, 0; c.each.insert(0, s.draw)
    def rip(s, x=0, y=0, r=16, n=11): s.rips.append((s.c.t, x, y, r, n))
    def shape(s, rx, ry):
        o = set()
        if rx < 1: return o
        for x in range(-math.ceil(rx * 1.3) - 1, math.ceil(rx * 1.3) + 2):
            for y in range(-math.ceil(ry * 1.4) - 1, math.ceil(ry * 1.4) + 2):
                if math.hypot(x / rx, y / max(1, ry)) + (soft(x + s.seed * 7 + 40, y * 2 + 40, s.seed) - .5) * .42 < 1: o.add((x, y))
        full = lambda x: sum((x, y) in o for y in range(-14, 15)) > 2; a, b = 0, 0
        while full(a - 1): a -= 1
        while full(b + 1): b += 1
        return {q for q in o if a <= q[0] <= b}       # no needles at its ends
    def draw(s, sc, t):
        if s.rx >= 1:
            o = s.shape(s.rx, s.ry); px = {}
            for x, y in o:
                bank = (x, y - 1) not in o or (x - 1, y) not in o; near = (x, y + 1) not in o or (x + 1, y) not in o
                px[x, y] = 'k' if bank else 'b' if near and soft(x + 3, y + 7, 4) > .42 else 'n' if near or (y > -s.ry * .2 and soft(x * .7 + t * .22, y * 2.6, 8) > .6) else 'k'
            for i, (ox, oy, l) in enumerate(((-.5, .1, 5), (.3, .45, 6), (.12, -.35, 4))):
                for j in range(round(l * min(1, s.rx / 14))):
                    q = (round(ox * s.rx + j + math.sin(t * .22 + i * 2) * 2), round(oy * s.ry))
                    if q in px and (q[0], q[1] + 1) in o and (q[0], q[1] - 1) in o: px[q] = 'y' if 0 < j < 3 and (t // 5 + i) % 3 == 0 else 'b'
            for t0, a, b, r, n in s.rips:
                k = (t - t0) / n
                if not 0 <= k < 1: continue
                R = 3 + r * EASE['out'](k)
                for i in range(120):
                    w = i / 120 * math.tau; q = (round(a + math.cos(w) * R), round(b + math.sin(w) * R * .36))
                    if q in o and (q[0], q[1] - 1) in o and noise2(i // 9, t0, 5) > .3 + k * .4: px[q] = 'y' if k < .35 and math.sin(w) > 0 else 'b' if k < .75 else 'n'
            wet = {(x + a, y + b): 'g' for x, y in o for a, b in ((-2, 0), (2, 0), (0, 1), (1, 1), (-1, 1), (0, -1)) if (x + a, y + b) not in o and noise2(x + a, y + b, 9) < .75}
            sc.flat(Cell({**wet, **px}, True), s.x, s.y)
class Wet(Both):
    """Both, in the water: .depth px under its line (none: he stands on the ground), .front a Front pose seen from before, .tones the water he is in"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.depth, s.front, s.tones, s.streams, s.hatpx = 0, None, BLACK, [], None; s.c.each.append(s.poured)
    def whole(s):
        if s.front and not s.man: s.front.i = s.c.t // 6; return drawn('down', s.look, s.hat, s.front)
        return Both.cell(s)
    def cell(s):
        q = s.whole(); d = round(s.depth)
        if d < 1: return q
        xs = [x for x, y in q.px if y == -d] or [0]; m, r = (min(xs) + max(xs)) / 2, max(1, (max(xs) - min(xs) + 1) / 2); sag = lambda x: round(1.4 * max(0, 1 - ((x - m) / r) ** 2) ** .5)
        return Cell({(x, y): v for (x, y), v in q.px.items() if y <= -d + sag(x)}, q.glow)
    def tick(s): s.lift = -round(s.depth) if s.depth >= 1 else max(0, s.lift); super().tick()
    def draw(s, sc):
        s.shade = s.depth < 1 and s.shade; super().draw(sc); d = round(s.depth)
        if d < 1 or s.hidden: return
        q = s.whole().px; xs = [x for x, y in q if y in (-d, -d + 1)]
        if not xs: return
        a, b = min(xs), max(xs); m, r = (a + b) / 2, max(1, (b - a + 1) / 2); px = {}; t = s.c.t
        for x in range(a - 2, b + 3):               # the line: foam where it laps, a broken second line that runs off him
            y = round(1.4 * max(0, 1 - ((x - m) / r) ** 2) ** .5); n = soft(x * 1.3 + t * .35, 3, 2)
            if a - 1 <= x <= b + 1 and n > .3: px[x, y + 1] = s.tones['foam'] if n > .47 else s.tones['glint']
            if soft(x - t * .3, 9, 6) > .58: px[x + (1 if x > m else -1), y + 3] = s.tones['glint']
        sc.put(Cell(px, True), s.x, s.y, shadow=False, z=.8)
    def pour(s, at, n, size=1, wait=0): s.streams += [(x, y, s.c.t + wait + i % 3, n * (.7 + .3 * ((i * 5) % 4) / 3), size) for i, (x, y) in enumerate(at)]     # water off him: (x, y) on his body, n frames till it only drips
    def poured(s, sc, t):
        px = {}; d = round(s.depth); keep = []
        for x, y, t0, n, size in s.streams:
            k = (t - t0) / n
            if k < 1.6: keep.append((x, y, t0, n, size))
            top = y + d
            if k < 0 or k >= 1.6 or top >= -1: continue
            for v in range(top, 1):
                run = (v - t * 3 + x * 5) % 11; fall = v - top
                if fall > (t - t0 + 1) * 5 or (k < 1 and run > 11 - k * 9) or (k >= 1 and run > 1): continue
                px[x, v] = 'W' if run < 2 else 'y' if run < 6 else 'b'
                if size > 1 and k < .5: px[x + 1, v] = 'b' if run < 7 else 'n'
            if k < 1 and (t + x) % 3: px[x - 1, 0] = px[x + 1 + (size > 1), 0] = 'W' if k < .5 else 'y'
        s.streams = keep
        if px: sc.put(Cell(px, True), s.x, s.y, shadow=False, z=.9)
def film(w, h, script, n, x=None, y=None, seed=5, back=None):
    c = Stage(w, h, seed=seed); me = Wet(c, x or w // 2, y or h - 22, 'tricorn', 2)
    if back: plate(c, back)
    return c.film(script(c, me), n=n)
BRIM = ((-12, -19), (9, -18), (-5, -16), (4, -15)); COAT = ((-9, -6), (-6, -3), (7, -5), (2, -3))
def under_whole(level):
    def s(c, me):
        pool = Sea(c, me.x, me.y + 1); yield from me.as_man(9)
        def open_(n, rx, ry, how='out', wait=0):    # the pool eased to a size
            a, b = pool.rx, pool.ry
            def g():
                yield from moves.wait(wait)
                for i in range(n): k = EASE[how]((i + 1) / n); pool.rx, pool.ry = lerp(a, rx, k), lerp(b, ry, k); yield
            c.go(g())
        # in, 36: the shadow turns, he looks, too late
        open_(6, 13, 4.6, 'both'); yield from me.as_man(2); yield from me.as_man(4, 'lift', 0); me.shade = False
        me.man = ('lift', 1); me.depth = 1; open_(3, 18, 6.4); yield
        for i, d in enumerate((4, 11, 19, 27)): me.man = ('hurt', 0); me.depth = d; crown(c, me.x, me.y, .5, life=8) if i == 1 else None; pool.rip() if i in (1, 3) else None; yield
        me.hidden = True
        for i, h in ((0, 5), (0, 0), (0, 1), (0, 0), (1, 1), (1, 6)): hand(c, me, i, h); yield
        pool.rip(2, 0, 12); bubble(c, me.x - 1, me.y + 1, 2, 0, 2); yield; yield; yield; bubble(c, me.x + 7, me.y + 2, 1, 0, 2); yield; yield
        me.man = None; me.hidden = False; me.calm = False; me.p = Pose(sink=1, head=(0, 1)); pool.rip(0, 0, 18)
        for i, d in enumerate((21, 14, 17, 16, 16)): me.depth = d; me.front = F() if i < 3 else None; me.pour(BRIM, 6, 1) if i == 1 else None; yield
        me.pour(BRIM, 14, 2, 1); me.pour(COAT, 12, 2, 3); crown(c, me.x, me.y, .36, seed=4, life=8)
        for i in range(5): me.depth = 16 - 13 * EASE['both']((i + 1) / 5); me.p = Pose(sink=0, lean=-.04, plait=-1); yield
        pool.rip(4, 0, 18)
        for p, d in ((Pose(sink=1, lean=.1, feet=((5, -4), (-4, 0))), 2), (Pose(sink=1, lean=.1, feet=((5, -1), (-4, 0))), 1), (Pose(sink=1, lean=.05, feet=((4, 0), (-4, -2))), 0), (Pose(feet=((4, 0), (-4, 0))), 0)): me.p = p; me.depth = d; yield
        open_(12, 0, 0, 'both', 2); weed(c, me, 5); yield from me.as_him(20)
        # back, 26
        me.shade = False; open_(5, 17, 6); G = lambda **k: F(arms=(('to', -9, -17, -14, -9), (0, 0, '')), **k)
        me.front = G(head=(0, 0)); yield; yield; yield
        for i in range(9): me.depth = 17 * EASE['both']((i + 1) / 9); pool.rip(0, 0, 16) if i % 4 == 0 else None; yield
        me.front = None
        for d in (15, 16, 20, 27): me.depth = d; pool.rip(0, 0, 12) if d == 20 else None; yield
        me.depth = 0; me.man = ('roll', 2); crown(c, me.x, me.y, .62, seed=6, life=6); open_(4, 0, 0, 'into')
        for i, l in enumerate((9, 14, 9)): me.man = ('roll', 2 + i); me.lift = l; yield
        me.lift = 0; me.shade = True; c.jolt = 2; me.pour(((-7, -7), (-3, -5), (3, -6)), 9, 1); c.burst('Wyyb', me.x, me.y + 1, 1, 9, 1.8, lift=1.1, streak=3, life=9)
        for i in range(4): me.man = ('roll', 6 if i == 2 else 5); c.burst('Wyyb', me.x + 9, me.y + 1, 6, 4, 1.3, 10, 40, lift=.5, g=.4, streak=3, life=8) if i in (0, 2) else None; yield     # what he swallowed
        for i in (6, 7, 8): me.man = ('roll', i); yield
        yield from me.as_man(9)
    return film(128, 84, s, 100, y=62)
def weed(c, me, wait):                              # a strand off the sea's floor hangs at his brim, slides, falls; the grass takes it
    t0 = c.t
    def d(sc, t):
        k = t - t0; q = max(0, k - wait); y = min(18, round(.55 * q * q)); lies = y >= 18; g = k - wait - 6
        if g > 9: return
        px = {(-13 + round(math.sin(i * .9 + k * .5) * (.4 + i * .12)), -17 + y + i): 'g' if i % 3 else 'l' for i in range(max(2, 8 - q // 2))}
        px.update({(x + (1 if i % 4 == 1 else -1), y): 'g' for i, (x, y) in enumerate(list(px)) if i % 2})
        if lies: px = {(-17 + i, (0, 0, -1, -1, 0, 0, 1)[i] + 1): 'g' if i % 3 else 'w' for i in range(7) if abs(i - 3) < 8 - g}
        sc.put(Cell(ink(px), True), me.x, me.y, shadow=False, z=1)
    c.each.append(d)
def hand(c, me, i, h, x=2):                         # the last of him: a hand over the water, h px of it already gone
    px = {(a, b + h): v for (a, b), v in HAND[i].items() if b + h <= 0}; foam = {(a, 1): 'y' if (a + c.t) % 3 else 'W' for a in range(-3, 5)}; me.over_ = []; t0 = c.t
    def d(sc, t):
        if t == t0: sc.put(Cell({**px, **foam}, True), me.x + x, me.y + 1, shadow=False, z=1)
    c.each.append(d)
def hat_dash(level):
    def s(c, me):
        yield from me.as_him(8); yield from run(c, me, 60); yield from me.as_him(8); yield from run(c, me, -60); yield from me.as_him(8)
    def run(c, me, dx):
        f = 1 if dx > 0 else -1; x0 = me.x; a, b = Sea(c, x0, me.y + 1), Sea(c, x0 + dx, me.y + 1, 4); a.rx, a.ry = 14, 5; me.shade = False; me.calm = False; road = Streak(c, me, x0, f)
        for i, d in enumerate((9, 16)): me.depth = d; me.x = x0 + f * (1, 5)[i]; crown(c, x0, me.y, .5, seed=2) if i == 0 else None; yield
        for i in range(9):
            k = EASE['both']((i + 1.5) / 9.5); me.x = x0 + f * lerp(5, abs(dx), min(1, k)); me.depth = 16 + (i % 3 == 1); a.rx, a.ry = max(0, 14 - i * 3), max(0, 5 - i); b.rx, b.ry = (14 * min(1, (i - 5) / 3), 5 * min(1, (i - 5) / 3)) if i > 5 else (0, 0)
            me.p = Pose(sink=0, lean=.12 * f, plait=-3 * f, hat=(0, -(i % 3 == 0)))
            if i % 2 or i > 4: bubble(c, me.x - f * (12 + i), me.y - 1 + i % 4, i // 2 % 2, 1, 3 + i % 3)
            yield
        me.x = x0 + dx; road.end = c.t; crown(c, me.x + f * 3, me.y, .55, lean=f * .7, seed=5); me.pour(BRIM + COAT, 6, 2)
        for i, d in enumerate((9, 3, 0)): me.depth = d; me.p = Pose(sink=(0, 0, 2)[i]); yield
        c.go(shut(b)); me.shade = True
    def shut(b):
        for i in range(6): b.rx, b.ry = 14 * (1 - (i + 1) / 6), 5 * (1 - (i + 1) / 6); yield
    return film(176, 84, s, 56, x=56, y=62)
class Streak:                                       # the water he runs through: black, torn, it closes behind him and leaves the grass wet; the bow wave at the brim
    def __init__(s, c, me, x0, f): s.c, s.me, s.x0, s.f, s.end, s.trail = c, me, x0, f, None, {}; c.each.insert(0, s.draw)
    def draw(s, sc, t):
        me, f = s.me, s.f; run = s.end is None
        if run:
            for x in range(round(min(s.x0, me.x)), round(max(s.x0, me.x)) + 1): s.trail.setdefault(x, t)
        o, wet = set(), {}
        for x, t0 in s.trail.items():
            k = (t - t0) / 9; w = 6.2 * max(0, 1 - k ** 1.5) + (soft(x * .6, 5, 3) - .5) * 2.6 if k < 1 else 0
            for y in range(-6, 8):
                if abs(y - .5) < w: o.add((x, y))
                elif t - t0 < 15 and abs(y - .5) < 5.5 and noise2(x // 2 + y * f, y, 7) < .62 - (t - t0) * .04: wet[x, y] = 'g'
        px = {(x, y): 'k' if (x, y - 1) not in o else 'b' if (x, y + 1) not in o else 'y' if soft(x * .35 + t * f, y * 3, 5) > .82 else 'n' if soft(x * .35 + t * f, y * 3, 5) > .52 else 'k' for x, y in o}; sc.flat(Cell({**wet, **px}, True), 0, me.y + 1)
        if run and abs(me.x - s.x0) > 3:
            for side, z in ((-1, -.7), (1, .95)):   # two lips of water, low at the bow, they rise along the brim, curl outward and tear
                w = {}
                for j in range(17):
                    x = f * (12 - j); base = side * min(6, 1.2 + j * .55) + 1; h = 5.2 * math.sin(min(1, (j + 1.5) / 14) * math.pi) ** .9 * (.7 + .6 * soft(j * .9 + t * 2.3, side * 4 + 9, 4))
                    for u in range(max(1, round(h)) if j < 14 or (j + t) % 2 else 0):
                        v = u / max(1, h - 1); w[x - f * round(v * 1.6), round(base + side * v) - u] = 'W' if u >= h - 1.3 and (j + t) % 4 else 'y' if v > .45 else 'b'
                sc.put(Cell(ink(w) if side > 0 else w, True), me.x, me.y, shadow=False, z=z)
def bottom(level):
    bed = ((59, 0), (62, 3), (74, 6), (84, 10), (92, 16), (110, 17), (119, 9), (125, 4), (128, 0))         # x on the plate, how deep there
    def deep(x):
        for (a, p), (b, q) in zip(bed, bed[1:]):
            if a <= x < b: return lerp(p, q, (x - a) / (b - a))
        return 0
    def s(c, me):
        under(c, me); me.man = ('idle', 0); n = 0; yield; yield
        while me.x < 53: me.x += 1.5; n += 1; me.man = ('move', n // 3 % 6); yield
        yield from me.as_man(4); yield from me.as_man(9, 'lift', 0)
        lap(c, 61, me.y); yield from me.as_man(2, 'lift', 1)
        for i in range(3): me.x -= 1.2; me.man = ('hurt', 0); yield
        yield from me.as_man(5)
        me.x = 37; me.man = None; me.tones = RIVER; yield from me.as_him(4); wet = 0; was = 0
        for _ in me.go(94, 1.25):
            me.depth = deep(me.x); me.shade = me.depth < 1
            if was < 1 <= me.depth: crown(c, me.x + 1, me.y, .34, 'Wyyy', .3, life=9, rim=False); minnow(c, me.x + 17, me.y + 5)
            if me.x > 111 and wet == 0: wet = 1; me.pour(BRIM, 14, 2)
            if me.x > 119 and wet == 1: wet = 2; me.pour(COAT, 16, 2); me.pour(BRIM, 14, 1)
            if me.depth > 9 and me.x < 116 and c.t % 4 == 0: bubble(c, me.x - 10 - c.t % 3, me.y + (1, 4, 2)[c.t // 4 % 3], 1 + (c.t // 4 % 3 == 0), 0, 6, rim='n')
            was = me.depth; yield
        me.depth = 0; me.shade = True; me.dir = 'right'
        yield from me.go(14, 1.25)
        up = lambda x, y, **k: Pose(sink=0, lean=-.14, near=(-8, -11), far=(9, -12), feet=((x, y), (-3, 0)), **k)
        yield from me.play(Key(up(6, -4), 4))
        for i in range(4): me.p = up(8 if i % 2 else 4, -4 - i % 2, plait=(-2, 2)[i % 2]); c.burst('Wyyb', me.x + 6, me.y, 4, 6, 1.5, 0, 90, lift=1, streak=3, life=13) if i % 2 else None; yield; yield
        yield from me.play(Key(Pose(sink=1.5, feet=((5, 0), (-4, 0))), 2, how='into')); yield from me.settle(3); yield from me.as_him(30)
    return film(200, 100, s, 150, 28, 66, back='river')
def lap(c, x, y):                                   # the river reaches for his boots
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > 10: return
        r = 9.5 * math.sin((k + 1) / 12 * math.pi); px = {}
        for v in range(-7, 9):                      # torn along the bank, never one round bay
            n = max(0, r * (1 - abs((v - 1) / 9) ** 3) * (.35 + .9 * soft(v * 1.1, 3, 2))); n = round(n)
            for u in range(-1, n + 1): px[-u - (1 if v > 4 else 0) * (v - 4), v] = ('W' if (v + k) % 5 else 'y') if u == n else 'y' if u == n - 1 and k > 4 else 'b'
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def minnow(c, x, y):                                # what lived there leaves: a dark sliver, two strokes of the tail, gone
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k < 22: X = x + (0 if k < 3 else (k - 3) ** 1.45 * .75); n = 7 if k < 16 else 4; sc.flat(Cell({(-i, round(math.sin(k * 1.5 + i * .8) * i * .28) + a): 'n' for i in range(n) for a in ((0, 1) if 0 < i < 4 or i == n - 1 else (0,))}, True), X, y + k * .35)
    c.each.append(d)
def under(c, me):                                   # what of him the river still shows, and the wake he draws
    trail = []
    def d(sc, t):
        d0 = round(me.depth)
        if d0 >= 1: trail.append((me.x, me.y, t, d0))
        px = {}
        for x, y, t0, dd in trail[-26:]:
            k = t - t0
            for side in (-1, 1):
                q = (round(x - me.x) - 7, round(side * (2 + k * .36)) + 1)
                if k < 24 and soft(x * .8, side * 5 + k * .2, 6) > .22 + k * .016: px[q] = 'W' if k < 11 else 'y' if (x + k) % 2 else 'b'
        if d0 >= 1:
            for (x, y), v in Both.cell(me).px.items():
                w = y + d0
                if 0 < w < 13 and soft(x * .6 + t * .4, w * 2.2, 3) > w * .055 - .1: px[x + round(math.sin(w * .9 + t * .4) * .8), w] = 'b' if v != 'k' or w > 5 else 'n'
        px = {q: v for q, v in px.items() if 63 < me.x + q[0] < 127}
        if px: sc.flat(Cell(px, True), me.x, me.y)
    c.each.insert(1, d)
SCENES = dict(under_whole=under_whole, hat_dash=hat_dash, bottom=bottom); LEVELS = {n: (2,) for n in SCENES}
