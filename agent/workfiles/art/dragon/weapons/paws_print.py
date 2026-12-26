"""paws_print: what a paw leaves and what lies under it. Print: pressed into the turf, burning, on the grass or on a foe. fall: the paw of dust and fire that comes down on a print. pinned: a small foe under
his paw, deeper by the stage"""
from paws_feet import *
def turf(c, x, y, r, n, seed, power=1.6, up=2): c.burst('dirt', x, y, 1, n, power, lift=up, shape='chip', rest=26, glow=False)
PRINTS = {0: """
.....t...c.
....tt..c..
...tt..tt.c
..tt..tt.c.
.....tt.tt.
.pp....tt..
pppp..tt...
.ppp.......""", 1: """
.....tt..ccc..
...ttttcc.....
.p...t........
ppp....tttt.ccc
pppp.tttttcc..
.pp....tt.....
p.p...........
ppp..ttttt.cc.
ppp...ttttcc..
.p..t.........
...tttt.......
....tttccc....""", 2: """
......ttt....cccc.
....tttttt.ccc....
.pp...ttttc.......
pppp....t.........
ppppp.....ttttt..cccc
.pppp..tttttttcccc...
...pp...ttttt........
pp...................
pppp...ttttttt.ccc...
ppppp...tttttttcccc..
.pppp.....ttt........
..pp..t..............
....ttttt............
.....tttttcc.........
.......ttt.ccc.......""", 3: """
........ttt......cccc..
......tttttt..cccc.....
.....ttttttttccc.......
..pp...tttttc..........
ppppp.....t............
pppppp......ttttt...ccccc
ppppppp..ttttttttcccccc..
.pppppp.ttttttttttccc....
....ppp...tttttt.........
pp.......................
pppp.....tttttttt..cccc..
pppppp..tttttttttcccccc..
pppppp....tttttttttcc....
.pppp........ttt.........
..ppp.tt.................
.....tttttt..............
......ttttttccc..........
........tttt.cccc........"""}
class Print:
    """a print in the grass, or on a foe it burns on; deep 1 2 3: its size and fire; way 1 or -1, life frames"""
    def __init__(s, c, x, y, deep=1, way=1, on=None, life=100):
        s.c, s.x, s.y, s.deep, s.way, s.on, s.t0, s.life, s.seed, s.hot, s.dx, s.dz = c, x, y, deep, way, on, c.t, life, random.randrange(999), 0, 0, 0; c.each.append(s.draw); rows = PRINTS[0 if on else deep].split(); s.h, s.w = len(rows), max(map(len, rows))
        s.px = {(a - s.w // 2 + 1, b - s.h // 2): v for b, r in enumerate(rows) for a, v in enumerate(r) if v != '.'}; s.rim = {}
        for (a, b), q in s.px.items():
            for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                e = a + d[0], b + d[1]
                if e not in s.px and (on or q != 'c' or d[1] == 1): s.rim[e] = 'k' if on else 'u' if d[1] == 1 else 'g'
        s.shut, seen = {}, set()                      # each mark closes for itself, from its thin end, one after the other
        for q0 in sorted(s.px):
            if q0 in seen: continue
            part, todo = [], [q0]; seen.add(q0)
            while todo:
                a, b = todo.pop(); part.append((a, b))
                for e in ((a + i, b + j) for i in (-1, 0, 1) for j in (-1, 0, 1)): e in s.px and e not in seen and (seen.add(e), todo.append(e))
            x0, x1 = min(p[0] for p in part), max(p[0] for p in part); w0 = random.random() * .5
            for a, b in part: s.shut[a, b] = w0 + .5 * (x1 - a + 1) / (x1 - x0 + 2)
        for a, b in s.rim: s.shut[a, b] = min(s.shut.get((a + i, b + j), 9) for i in (-1, 0, 1) for j in (-1, 0, 1))
        s.waste = {} if on else {(a, b): 'g' for a in range(-s.w, s.w) for b in range(-s.h, s.h) if (a / s.w * 1.7) ** 2 + (b / s.h * 1.75) ** 2 + (soft(a, b, s.seed) - .5) * 1.1 < 1.02}
    def draw(s, sc, t):
        age = t - s.t0
        if age > s.life or s.on and s.on.hidden: return
        gone = (age - s.life + 24) / 24; h = (1.5 - age * .1 if age < 6 else .8 - (.95 if not s.on else .45) * age / s.life + .1 * math.sin(age * .2 + s.seed)) + s.hot; g = {q: v for q, v in {**s.waste, **s.rim}.items() if s.shut.get(q, 1 - .8 * math.hypot(q[0] / s.w, q[1] / s.h)) > gone}
        for (a, b), q in s.px.items():
            if s.shut[a, b] < gone: continue
            wall = (a, b - 1) not in s.px and q != 'c' and not s.on; core = all(e in s.px for e in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1))); f = h + .22 * core + .16 * (soft(a, b - age * .05, s.seed) - .5) + .4 * bool(s.on)
            if s.on: g[a, b] = 'W' if h > 1.3 else 's' if h > .75 or q == 'c' else 'r'; continue
            g[a, b] = 'k' if wall and h < 1.2 else 'W' if f > 1.4 else 's' if f > .82 else 'o' if f > .36 else 'u' if f > .16 else 'w'
        g = Cell({(a * s.way, b): v for (a, b), v in g.items()}, True)
        if s.on: sc.put(g, s.on.x + (1 if s.on.f > 0 else -1) + s.dx, s.on.y, lift=s.on.high + s.on.lift + s.dz, shadow=False, z=.4)
        else: sc.flat(g, s.x, s.y)
        if t % (13 - 3 * s.deep) == 0 and h > .2: x, y, u = (s.on.x, s.on.y + 1, s.on.high) if s.on else (s.x, s.y, 1); s.c.bit(x + random.uniform(-s.w, s.w) * .35, y, u, random.uniform(-.1, .1), 0, .6, -.004, 20, 'ember', sway=.3)
# ---- the paw of dust and fire: a beast's forepaw as it comes at one from ahead, broad, four unlike toes, claws of fire; right above the knuckles it is only torn dust
def dustpaw(R, age, down, tear, seed, L, turn=0.):
    """R: half its breadth. down 0 .. 1: it spreads and flattens on the ground; tear 0 .. 1 gone from its top"""
    k, o = R / 9., {}; S, F = 1 + .22 * down, 1 - .2 * down; dust = lambda P, at: flesh(P, 'uwk', at)
    red.lay(o, dust([(-5.2 * k * S, -8.2 * k * F, 4.2 * k), (0, -9.6 * k * F, 5. * k), (5.4 * k * S, -8 * k * F, 4.4 * k)], (.05, -.8)))
    for x, y, r, lean in ((-9., -4.6, 2.6, -.5), (8.8, -4., 2.9, .55), (-3.2, -2.6, 3.2, -.12), (3.4, -2., 3.3, .2)):
        X, Y = x * k * S, y * k * F; tip = X + lean * 6 * k, Y + (7.4 - 3 * down) * k; g = {}
        for a, b, t in bow((X, Y + r * k * .5), tip, .16 * (1 if lean > 0 else -1)):
            w = 1.25 * k * (1 - t) ** .7
            for i in range(-px_(w), px_(w) + 1): g[px_(a + i), px_(b)] = 'k' if t < .12 else 'o' if t < .45 or i == px_(w) and w > .8 else 's' if L < 3 or t < .7 else 'W'
        red.lay(o, g); red.lay(o, dust([(X * .72, Y - 4.4 * k * F, r * k * .9), (X, Y - 1.4 * k, r * k * 1.1), (X, Y, r * k)], (-.05, -.95)))
        if L > 1: o[px_(X * .86 - 1), px_(Y - 3 * k)] = 'o'; o[px_(X * .86), px_(Y - 3 * k)] = 's' if L > 2 else 'o'
    out = {}; top = -10.5 * k * F; high = 25 * k * (1 - .3 * down)
    for (x, y), v in o.items():
        if soft(x * .7 + 9, y * .7 - age * .5, seed + 5) + .25 * noise2(x, y, seed) < tear * 1.5 - .25 - (y - top) * .012: continue
        out[x, y] = v
    for y in range(px_(top - high), px_(top + 5 * k)):   # the plume it drags: three strands of unlike length, open sky between them, no ink
        f = max(0., min(1., (top + 3 * k - y) / high))
        for x in range(px_(-9 * k), px_(9 * k) + 1):
            if (x, y) in out: continue
            for a, w, l, b in ((.2, 6.6, .55, -.6), (-3.8, 2.8, .8, -3.4), (2, 3.6, 1., 2.6)):
                u = (x - (a + b * f * 1.6 + .7 * math.sin(f * 7 + age * .4 + a)) * k) / (w * k * (1 - f / l) ** .6) if f < l else 9
                if abs(u) < 1 and soft(x * .8, y * .28 + age * .9, seed + 7) > .24 + tear * .9 + .6 * f: out[x, y] = 'o' if L > 1 and f < .16 and abs(u) < .5 else 'u' if u < .1 else 'w'; break
    return {(px_(x + turn * y), y): v for (x, y), v in out.items()}
def fall(c, x, y, R, L, seed, high=52, stay=5, on=None, fast=False, turn=0.):
    """comes down in 5 frames, stands stay, tears from its top; earth and sheets of dust to both sides"""
    st = dict(up=high, down=0., tear=0., age=0, on=True)
    def d(sc, t):
        if not st['on']: return
        q = dustpaw(R, st['age'], st['down'], st['tear'], seed, L, turn); sc.put(Cell(q, True), x, y + R * .15, lift=round(st['up']), shadow=False, z=3)
        r = R * (1.1 - .5 * st['up'] / high); sc.flat(Cell({(a, b): 'g' for a in range(-round(r), round(r) + 1) for b in range(-round(r * .4), round(r * .4) + 1) if math.hypot(a / r, b / r / .4) + (noise2(a, b, 2) - .5) * .5 < 1}), x, y)
    c.each.append(d)
    for i in range(5 * fast, 9): st['age'] += 1; st['up'] = high * (1 - (.0, .02, .05, .1, .18, .34, .58, .82, 1.)[i]); st['tear'] = max(0, .5 - i * .12); yield
    on and on(); c.jolt = 1 + L; c.scorch(x, y, R * 1.1, 32); turf(c, x, y, R, 7 + 4 * L, seed, 1.8 + .3 * L); c.lit(x, y, R * 2, 4, 's')
    for s in (-1, 1): c.each.append(lambda sc, t, s=s, t0=c.t: t - t0 < 16 and sc.put(Cell({q: dict(r='u', m='w').get(v, v) for q, v in cloud(t - t0, min(3, L), R * .5, s * 1.1, seed + s, 16, 1.5).items()}, True), x + s * R * 1.1, y + 2, shadow=False, z=2))
    for i in range(stay): st['age'] += 1; st['down'] = min(1, .5 + i * .3); yield
    for i in range(9): st['age'] += 1; st['tear'] = .15 + i * .075; yield
    st['on'] = False
# ---- under his paw
def pit(r, deep, seed):
    """what the turf does round a thing pressed in: behind it a dark cut, before it sods of unlike width and height stand up and lean outward, grass on top, a little earth under each"""
    far, nearer = {}, {}
    for a in range(-round(r), round(r) + 1): h = math.sqrt(max(0, 1 - (a / r) ** 2)); f = -round(h * r * .3); far.update({(a, b): 'k' if b < f + 2 else 'w' for b in range(f, round(h * r * .26))})
    rnd = random.Random(seed); a = -r - 1.
    while a < r:
        w = rnd.uniform(3, 7.5); m = a + w / 2; k = max(-1, min(1, m / (r + 1))); y = round(math.sqrt(1 - k * k) * r * .3) + 1; up = max(1., (1.2 + deep * 1.25) * rnd.uniform(.55, 1.25)); lean = k * 1.6 + rnd.uniform(-.5, .5)
        for i in range(math.ceil(w)):
            t = i / max(1, w - 1); hi = round(up * (1 - abs(t - .5 - k * .3) * .9))
            for j in range(-1, hi + 1): q = px_(a + i + lean * j / 3), y - j; nearer[q] = 'k' if j < 0 or i == 0 and deep > 1 else ('u' if noise2(i, j, seed) > .6 else 'w') if j < hi - 1 - (hi > 3) else 'l' if j == hi and k < .4 else 'g'
        a += w + (1.5 if rnd.random() < .35 else 0)
    return far, nearer
class Pinned:
    """foe under the paw at x y: sink px of it are in the ground: hidden there, no more; it kicks with its own frames"""
    def __init__(s, c, f, L): s.c, s.f, s.L, s.sink, s.alive, s.seed = c, f, L, 0, True, 4; f.hidden = True; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.alive: return
        f = s.f; K = CRAB('hurt') if t % 9 < 5 else CRAB('walk'); q = K[t // 3 % len(K)]; q = q.flip() if f.f < 0 else q; k = round(s.sink); wob = (0, 1, 0, -1)[t // 2 % 4] if t % 24 < 15 else 0
        far, nearer = pit(12 + s.sink * .5, s.sink / 3, s.seed) if k else ({}, {}); sc.flat(Cell(far), f.x, f.y - 1)
        sc.put(Cell({(a, b + k): v for (a, b), v in q.px.items() if b + k <= 2}), f.x + wob, f.y, shadow=False, z=0); k and sc.put(Cell(nearer, True), f.x, f.y, shadow=False, z=1)
