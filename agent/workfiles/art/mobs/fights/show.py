# show.py: what makes a fight rich, over roster/kit.py: particles that fly, streak, bounce and settle; hit stop, impact frame,
# shake, afterimages, marks in the turf; whole sprites bent, squashed, cut, crumbled, burnt (the engine's work, no frames)
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True
sys.path[:0] = [os.path.join(HERE, '..', 'roster')]
from kit import *
import kit, random
def bend(c, k):                                 # leans from the feet up, k px a px of height
    return Cell({(x + round(-y * k), y): v for (x, y), v in c.px.items()}, c.glow)
def squash(c, sx, sy):                          # whole px, nearest; feet stay
    xs = [x for x, _ in c.px]; ys = [y for _, y in c.px]; out = {}
    for x in range(math.floor(min(xs) * sx), math.ceil(max(xs) * sx) + 1):
        for y in range(math.floor(min(ys) * sy), math.ceil(max(ys) * sy) + 1):
            v = c.px.get((round(x / sx), round(y / sy)))
            if v: out[x, y] = v
    return Cell(out, c.glow)
def breathe(c, t, slow=9):                      # the upper half sinks a px
    if t // slow % 2 == 0: return c
    top = min(y for _, y in c.px); mid = top // 2; return Cell({**{(x, y): v for (x, y), v in c.px.items() if y >= mid}, **{(x, y + 1): v for (x, y), v in c.px.items() if y < mid}}, c.glow)
def ease(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
def heavy(t): return max(0, min(1, t)) ** 3
RAMP = dict(spark='WWsso', ember='Wssooor', ash='yybbn', dirt='uuuw', turf='lggg', stone='Wyybb', blood='rrrrw', goo='ssoo', poison='iipp', smoke='WWyyb', steel='WWyb', feather='nnnk', bone='WWWy', leaf='lggg', bee='s', soul='Wyyb', splinter='ssou', meat='iirr')
SHAPE = dict(flake=((0, 0), (1, 0), (0, 1)), chip=((0, 0), (1, 0), (0, 1), (1, 1)), shard=((0, 0), (1, 0), (2, 0), (1, 1)), quill=((0, 0), (1, 0), (2, -1), (3, -1), (1, 1)), leaf=((0, 0), (1, 0), (1, 1), (2, 1)), dot=((0, 0), (1, 0)))
class Bit:
    def __init__(s, x, y, up, vx, vy, vu, g, life, ramp, streak=0, shape='flake', drag=1, sway=0, rest=0, bounce=.35, glow=True, at=None):
        s.x, s.y, s.up, s.vx, s.vy, s.vu, s.g, s.life, s.ramp, s.streak, s.shape, s.drag, s.sway, s.rest, s.bounce, s.glow = x, y, up, vx, vy, vu, g, life, RAMP.get(ramp, ramp), streak, shape, drag, sway, rest, bounce, glow
        s.t = 0; s.down = False; s.at = at; s.seed = random.random() * 6
    def step(s):
        s.t += 1
        if s.down: return
        if s.at: a, b = s.at() if callable(s.at) else s.at; s.vx += (a - s.x) * .05; s.vy += (b - s.y) * .05
        s.x += s.vx + math.sin(s.t * .35 + s.seed) * s.sway; s.y += s.vy; s.up += s.vu; s.vu -= s.g; s.vx *= s.drag; s.vy *= s.drag
        if s.g < 0 or s.g == 0: s.vu *= s.drag
        if s.up <= 0 and s.g > 0:
            s.up = 0
            if s.vu < -1.2 and s.bounce: s.vu *= -s.bounce; s.vx *= .6; s.vy *= .6
            else: s.down = True; s.life = s.t + s.rest
    def cell(s):
        c = s.ramp[min(len(s.ramp) - 1, int(s.t / max(1, s.life) * len(s.ramp)))] if not s.down else s.ramp[-1]; px = {}
        if s.streak and not s.down:
            v = math.hypot(s.vx, s.vy - s.vu) or 1; n = min(s.streak, max(2, round(v * 1.6)))
            for i in range(n): px[round(-s.vx / v * i), round(-(s.vy - s.vu) / v * i)] = c if i < n * .6 else s.ramp[-1]
        else:
            turn = (s.t // 3 + int(s.seed * 2)) % 4 if not s.down else int(s.seed) % 2
            for x, y in SHAPE[s.shape]: a, b = ((x, y), (-y, x), (-x, -y), (y, -x))[turn]; px[a, b] = c
        return Cell(px, s.glow)
class Show(Clip):
    def __init__(s, *a, seed=5, **k): super().__init__(*a, **k); s.bits, s.stop, s.jolt, s.flash, s.signs, s.pieces = [], 0, 0, 0, [], []; random.seed(seed); s.wind = -.12; s.late = []
    def bit(s, *a, **k): s.bits.append(Bit(*a, **k))
    def burst(s, kind, x, y, up=12, n=12, power=2.4, way=None, wide=360, g=.22, life=22, lift=1.2, **k):     # a spray: way in degrees (0 right, 90 toward the view)
        k.setdefault('streak', 5 if kind in ('spark', 'blood', 'ember', 'goo', 'poison') else 0)
        for i in range(n):
            a = math.radians((way or 0) + (i / n - .5) * wide + random.uniform(-9, 9)); p = power * random.uniform(.45, 1.15)
            s.bit(x, y, max(0, up + random.uniform(-2, 2)), math.cos(a) * p, math.sin(a) * p * .55, lift * random.uniform(.5, 1.6), g, round(life * random.uniform(.6, 1.2)), kind, **k)
    def rise_(s, kind, x, y, up, n=1, spread=6, vu=.7, life=26, **k):                               # what goes up: embers, ash, smoke flakes
        for _ in range(n): s.bit(x + random.uniform(-spread, spread), y + random.uniform(-1, 1), up + random.uniform(-3, 3), random.uniform(-.2, .2) + s.wind, 0, vu * random.uniform(.6, 1.3), 0, round(life * random.uniform(.6, 1.2)), kind, sway=k.pop('sway', .35), drag=.985, **k)
    def thud(s, x, y, size=1, turf=True):                                                            # weight on the ground: clods, grass, dust to both sides
        s.burst('dirt', x, y, 1, round(7 * size), 1.7 * size, lift=1.9 * size, shape='chip', rest=30, glow=False); s.burst('turf', x, y, 1, round(6 * size), 1.9 * size, lift=1.5 * size, shape='leaf', rest=24, glow=False) if turf else 0
        s.dust(x - 5, y, round(5 + 2 * size), -1); s.dust(x + 5, y, round(5 + 2 * size), 1); s.jolt = max(s.jolt, round(2 + 2 * size))
    def hit(s, x, y, up, way=0, metal=False, n=12, stop=2):                                             # a blow that lands: star, streaks along the blow
        star = {}
        for a, l in ((0, 9), (90, 7), (180, 5), (270, 7), (45, 4), (135, 4), (225, 4), (315, 4)):
            for r in range(l): star[round(math.cos(math.radians(a + way)) * r), round(math.sin(math.radians(a + way)) * r)] = 'W'
        t0 = s.t; big = Cell(ink(star), True); small = Cell({q: 's' for q in star if abs(q[0]) + abs(q[1]) < 6}, True)
        def d(sc, t):
            if t - t0 < 4: sc.over(big if t - t0 < 2 else small, x, y - up)
        s.each.append(d); s.burst('spark' if metal else 'blood', x, y, up, n, 3.2, way, 110, lift=1.4); s.stop = max(s.stop, stop)
    def gouge(s, x, y, way=0, l=14):                                                                    # a cut in the turf that stays
        a, b = math.cos(math.radians(way)), math.sin(math.radians(way)) * .6; px = {}
        for i in range(l):
            w = 1 + (3 < i < l - 4); u, v = round(a * (i - l / 2)), round(b * (i - l / 2)); [px.__setitem__((u, v + j), 'w') for j in range(w)]; px.setdefault((u, v + w), 'g')
        s.floor(Cell(px), x, y)
    def ghost(s, act, tone='b', n=7):                                                               # an afterimage, a flat checker that thins
        c, x, y, l, t0 = act.cell(), act.x, act.y, act.lift, s.t
        def d(sc, t):
            k = t - t0
            if 0 < k < n: sc.put(Cell({q: tone for q in c.px if (q[0] + q[1]) % 2 == 0 and (k < n * .6 or q[1] % 2)}), x, y, lift=l, shadow=False, z=-2)
        s.each.append(d)
    def run(s, *scripts, n=130):
        s.scripts = scripts = list(scripts)
        for _ in range(n):
            if s.stop > 0:
                s.stop -= 1; s.sc.frame(); s.sc._close(); s.sc.frames[-1] = impact(s.plain) if s.flash > 0 else s.plain.copy(); s.flash -= 1; continue
            for g in list(scripts):
                try: next(g)
                except StopIteration: scripts.remove(g)
            for a in s.acts: a.tick()
            for q in s.shots: q.tick()
            for b in s.bits: b.step()
            for p in s.pieces: p.step()
            s.bits = [b for b in s.bits if b.t < b.life]; sc = s.sc; sc.frame()
            for a in s.lies: sc.flat(*a)
            for a in s.still: sc.put(*a)
            for t0, k, d in s.live:
                if 0 <= s.t - t0 < k: d(s.t - t0)
            for a in s.acts: a.draw(sc)
            for q in s.shots: q.draw(sc)
            for p in s.pieces: p.draw(sc)
            for e in s.each: e(sc, s.t)
            for b in s.bits: sc.flat(b.cell(), b.x, b.y) if b.down else sc.put(b.cell(), b.x, b.y, lift=b.up, shadow=False, z=5)
            for g in s.signs: g.draw(sc, s.t)
            if s.hearts < s.full:
                for i in range(s.full): sc.over(heart('full' if i < s.hearts else 'cracked' if s.t - s.lost < 8 and i == s.hearts else 'empty'), 12 + 15 * i, 18)
            sc._close(); im = sc.frames[-1]
            if s.jolt > 0:
                k = (1, -1, 1, 0)[s.jolt % 4] * (2 if s.jolt > 4 else 1); o = sc.ground.copy(); o.paste(im, (0, k)); sc.frames[-1] = o; s.jolt -= 1
            s.plain = sc.frames[-1]
            if s.flash > 0: sc.frames[-1] = impact(s.plain); s.flash -= 1
            s.t += 1
        if scripts: print(f'warning: {len(scripts)} script(s) still running at the last frame')
    def go(s, g): s.scripts.append(g)
def rot(c, deg):                                # turned round its feet, nearest px; clockwise
    a = math.radians(deg); u, v = math.cos(a), math.sin(a); pts = [(x * u - y * v, x * v + y * u) for x, y in c.px]; xs = [p[0] for p in pts]; ys = [p[1] for p in pts]; out = {}
    for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
        for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
            q = c.px.get((round(x * u + y * v), round(-x * v + y * u)))
            if q: out[x, y] = q
    return Cell(out, c.glow)
def ground_(c): low = max(y for _, y in c.px); return Cell({(x, y - low): v for (x, y), v in c.px.items()}, c.glow)
def impact(im):                                 # ink and snow: the ground snow, all that stands on it ink
    p = im.load(); out = Image.new('RGB', im.size); q = out.load(); land = {RGB['l'], RGB['g'], RGB[NIGHT['l']], RGB[NIGHT['g']]}; pale = {RGB[c] for c in 'WsyoiE' if c in RGB}
    for x in range(im.width):
        for y in range(im.height): q[x, y] = RGB['W'] if p[x, y] in land or p[x, y] in pale else RGB['k']
    return out
class Piece:                                    # a part of a body on its own way: flies, turns by quarters, falls, lies, fades
    def __init__(s, px, x, y, up=0, vx=0, vy=0, vu=0, g=.3, spin=0, rest=60, bounce=.3, glow=False, wait=0, z=0):
        s.px, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.g, s.spin, s.rest, s.bounce, s.glow, s.wait, s.z = px, x, y, up, vx, vy, vu, g, spin, rest, bounce, glow, wait, z
        s.t = s.lie = 0; s.down = False
    def step(s):
        s.t += 1
        if s.t <= s.wait: return
        if s.down: s.lie += 1; return
        s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g
        if s.up <= 0 and s.vu < 0:
            s.up = 0
            if s.vu < -1.4 and s.bounce: s.vu *= -s.bounce; s.vx *= .5; s.vy *= .5; s.spin *= .5
            else: s.down = True
    def draw(s, sc):
        if s.lie > s.rest or (s.lie > s.rest - 14 and s.lie % 4 < 2): return
        k = int(max(0, s.t - s.lie - s.wait) * s.spin) % 4; px = {((x, y), (-y, x), (-x, -y), (y, -x))[k]: c for (x, y), c in s.px.items()}
        if s.down: low = max(y for _, y in px); px = {(x, y - low): c for (x, y), c in px.items()}
        sc.put(Cell(px, s.glow), s.x, s.y, lift=s.up, shadow=not s.down and s.up < 40, z=s.z)
def parts(cell, n, seed=3):                     # a body broken along random lines into n lumps: [(px round its middle, mx, my)]
    r = random.Random(seed); pts = list(cell.px); mids = r.sample(pts, n); lumps = [[] for _ in mids]
    for q in pts: lumps[min(range(n), key=lambda i: (q[0] - mids[i][0]) ** 2 + (q[1] - mids[i][1]) ** 2)].append(q)
    out = []
    for l in lumps:
        if len(l) < 3: continue
        mx, my = round(sum(x for x, _ in l) / len(l)), round(sum(y for _, y in l) / len(l)); out.append((ink({(x - mx, y - my): cell.px[x, y] for x, y in l}), mx, my))
    return out
def shatter(c, act, n=14, power=1.6, table=None, up=1.6, rest=70, seed=3, way=0):
    q = act.cell(); q = q.recolour(table) if table else q; act.hidden = True
    for px, mx, my in parts(q, n, seed): d = math.hypot(mx, my + 14) or 1; c.pieces.append(Piece(px, act.x + mx, act.y + random.uniform(-3, 4), -my, mx / d * power + way + random.uniform(-.3, .3), random.uniform(-.3, .4), up * random.uniform(.5, 1.5), spin=random.choice((-.15, .1, .15, .2)), rest=rest))
def halves(c, act, slope=.6, slide=1.2, n=26, hot='W', rest=70, off=-14):   # cut through along a line: the upper part slides off the lower
    q = act.cell(); act.hidden = True; x0, y0, t0, l0 = act.x, act.y, c.t, act.lift; side = lambda p: p[1] - off < slope * p[0]
    up = {p: v for p, v in q.px.items() if side(p)}; low = {p: v for p, v in q.px.items() if not side(p)}
    rim = lambda px, other: {p: (hot if any((p[0] + a, p[1] + b) in other for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0))) else v) for p, v in px.items()}
    a, b = Cell(rim(up, low)), Cell(rim(low, up)); end = {'t': None}
    def d(sc, t):
        k = t - t0; go = max(0, k - 7); m = slide * heavy(go / n) * 26
        if k >= rest + n + 7: return
        if k > rest + n - 7 and k % 4 < 2: return
        sc.put(b, x0, y0, lift=l0); lim = min(m, 26); sc.put(a, x0 + lim, y0 + min(lim * slope, -min(0, max(y for _, y in a.px)) + 0), lift=l0, shadow=False, z=1)
    c.each.append(d)
def burn(c, act, n=40, way=-1, base='ember'):   # eaten by fire from one side; the rim glows, ash goes up
    q = act.cell(); act.hidden = True; x0, y0, t0 = act.x, act.y, c.t; xs = [x for x, _ in q.px]; a, b = min(xs), max(xs); r = random.Random(4); noise = {p: r.uniform(-3, 3) for p in q.px}
    def d(sc, t):
        k = (t - t0) / n; line = (a - 5) + (b - a + 12) * k; px = {}
        if k > 1.15: return
        for (x, y), v in q.px.items():
            u = (x if way > 0 else a + b - x) + noise[x, y] + math.sin(y * .7) * 1.5 - line
            if u > 4: px[x, y] = v
            elif u > 2: px[x, y] = 'w' if v != 'k' else 'k'
            elif u > 1: px[x, y] = 'r'
            elif u > 0: px[x, y] = 'o'
            elif u > -1: px[x, y] = 's'
        if px: sc.put(Cell(px, True), x0, y0)
    c.each.append(d)
    def g():
        for i in range(n):
            f = i / n; x = (a + (b - a) * f) if way > 0 else (b - (b - a) * f); h = [y for (u, y) in q.px if abs(u - x) < 2] or [0]
            for _ in range(2): c.rise_(base, x0 + x, y0 + 1, -random.choice(h), 1, 2, .9, 26, shape='flake')
            c.rise_('ash', x0 + x, y0 + 1, -min(h), 1, 3, .6, 40, shape='flake', glow=False); yield
    return g()
def heap(c, act, n=16, rest=80, table=None):    # falls in on itself, from the feet up
    q = act.cell(); q = q.recolour(table) if table else q; act.hidden = True
    for px, mx, my in parts(q, n, 8): c.pieces.append(Piece(px, act.x + mx * .8, act.y + random.uniform(-3, 3), -my, mx * .02, 0, 0, .34, 0, rest, .25, wait=round(-my * .22)))
class Fig(Act):                                 # one picked sprite, moved by bending and squashing it
    def __init__(s, c, cell, x, y, dir='left', name=None, tall=None):
        super().__init__(c, {'walk1': cell, 'walk2': cell}, x, y, dir); s.base = cell; s.lean = 0; s.sx = s.sy = 1; s.calm = True; s.turn = 0; c.acts.append(s); s.w = 14; s.high = 14; s.sign = None
    def cell(s):
        q = s.base
        if s.calm: q = breathe(q, s.c.t)
        if s.sx != 1 or s.sy != 1: q = squash(q, s.sx, s.sy)
        if s.lean: q = bend(q, s.lean)
        q = q.flip() if s.dir == 'left' else q
        return ground_(rot(q, s.turn)) if s.turn else q
    def tick(s): super().tick(); s.lean *= .82 if s.calm else 1; s.lean = 0 if abs(s.lean) < .015 else s.lean
    def wind(s, n, k=-.22, sink=.94):           # draws back slowly, holds
        s.calm = False
        for i in range(n): u = ease((i + 1) / (n * .7)); s.lean = k * u; s.sy = 1 - (1 - sink) * u; s.sx = 1 + (1 - sink) * u; s.shake = i > n - 4; yield
        s.shake = 0
    def blow(s, n, dx=0, dy=0, k=.3):           # fast out, stretched, then settles
        x, y = s.x, s.y; s.calm = False
        for i in range(n): u = out((i + 1) / n); s.x, s.y = x + dx * u, y + dy * u; s.lean = k * (1 - ease(i / n) * .8); s.sy = 1 + .06 * (1 - u); s.sx = 1; yield
        s.sy = 1; s.calm = True
    def topple(s, way=1, n=13, hop=0):          # falls over, slow then fast, one small bounce
        s.calm = False; s.lean = 0; s.shadow = True
        for i in range(n): s.turn = way * 90 * heavy((i + 1) / n); yield
        s.c.thud(s.x + way * 14, s.y, .9)
        for i in range(5): s.lift = (2, 3, 2, 1, 0)[i]; yield
    def walk(s, x, y, speed=1.0, turn=True):
        if turn: s.toward(x, y)
        while math.hypot(x - s.x, y - s.y) > speed: d = math.hypot(x - s.x, y - s.y); s.x += (x - s.x) / d * speed; s.y += (y - s.y) / d * speed; s.steps += 1; s.lift = (0, 1, 1, 0)[s.steps // 4 % 4]; yield
        s.x, s.y, s.lift = x, y, 0
_hud = None
def hud(tx):                                    # a tile of the game's own shield (src/game/view/fight/fatigue.zig), round its middle
    global _hud
    if _hud is None: _hud = Image.open(os.path.join(HERE, *['..'] * 5, 'assets', 'sheet.png')).convert('RGBA')
    back = {v: c for c, v in RGB.items() if c in 'kwnruglosipbyeW'}; p = _hud.load()
    return {(x - 4, y - 4): back[p[tx * 16 + x, 48 * 16 + y][:3]] for x in range(16) for y in range(16) if p[tx * 16 + x, 48 * 16 + y][3]}
class Sign:                                     # the game's shield over a mob: a right move cracks it, three and it blinks hot, the kill splits it
    HOT, GLINT, SPLIT = 16, 17, (18, 19)
    def __init__(s, c, act, k=0, last=3, over=0):       # last: right moves till it is crazed; over: px more room, for fire above him
        s.c, s.act, s.k, s.last, s.over = c, act, k, last, over; s.at = s.struck = -99; s.gone = s.due = s.split = None; s.hits = 0; s.hard = False; s.shown = k > 0; s.tops = {}; c.signs.append(s); act.sign = s
    def cracks(s): return s.k * 3 // s.last
    def step(s, k=None):
        was = s.cracks(); s.k = min(s.last, s.k + 1 if k is None else k); s.shown = True; s.hard = False
        if s.cracks() > was: s.at = s.c.t; x, y = s.spot(); s.c.burst('spark', x, s.act.y + 1, s.act.y - y + 8, 6, 1.5, lift=.6, life=11)
    def drop(s, k=0): s.k = min(s.k, k); s.shown = s.hard = True                # the wrong move: the glint of the hardened plate
    def hit(s, wrong=False): s.hits += 1; s.struck = s.c.t; s.shown = True; s.hard = s.hard or wrong
    def smash(s): s.due = s.c.t                                                  # the last blow is on its way: it splits when it lands
    def spot(s):                                                                 # the row of his walking body's highest px
        a = s.act
        if id(a) not in s.tops: q = getattr(a, 'base', None) or a.F.get('walk1_r') or a.cell(); s.tops[id(a)] = -min(y for x, y in q.px if abs(x) <= 16)
        return a.x, a.y - a.lift - s.tops[id(a)] + getattr(a, 'deep', 0) - s.over
    def draw(s, sc, t):
        if s.split:
            x, y, t0 = s.split; k = t - t0
            if k < 30 and (k < 24 or k % 3): far = 1 + min(3, k // 3) * .5; [sc.over(Cell(hud(h), True), x + d * far, y) for h, d in zip(s.SPLIT, (-1, 1))]
            return
        if s.gone: return
        x, y = map(round, s.spot())
        if s.due is not None and (s.c.stop > 0 or s.c.flash > 0 or t - s.due > 45):
            s.split = (x, y - 8, t)
            for i in range(6): s.c.bit(x, s.act.y + 1, s.act.y + 9 - y, (i - 2.5) * .3, 0, 1 + i % 3 * .2, .16, 12, 'W', shape='dot')
            return s.draw(sc, t)
        if s.act.hidden and not s.act.dead: return
        if t - s.struck < 45:
            left = max(2, 10 - 2 * s.hits); tone = 's' if t - s.struck < 37 else 'o' if t - s.struck < 41 else 'u'
            sc.over(Cell({(i - 5, 0): tone if i < left else 'k' for i in range(10)}, True), x, y - 2)
        if not s.shown: return
        n = s.cracks(); px = hud(s.HOT if n == 3 and t // 6 % 2 else 12 + n)
        if t - s.at < 3: px = {q: 'W' if v != 'k' else v for q, v in px.items()}
        sc.over(Cell(px, True), x, y - 8)
        if s.hard: sc.over(Cell(hud(s.GLINT), True), x, y - 8)
