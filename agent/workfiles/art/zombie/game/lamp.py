# lamp.py: the rule for the standing candelabra: where it is and leans, by the numbers of candle_moves.py, and what each blow does beside his frames. the whole stand is the pen's, 1500 px at most: iron, wax by its length
# (left 0..1), curtains, chains and wheel, and the bands of fire behind its wicks (streak); its flames are the tongues of fire_moves.py. to be ported as they stand:
#   candlelights.py Lamp (p3: a place of it on the screen, tick: the spring, draw, streak, rim: the wheel off its trunk), stander.py clump (a lump of burning wax, its pictures: candlefx_moves.py; it lives 46 + 14 a level frames from the heavy, 40 + 8 from the light), drawup
# new here: any way he looks: ahead(me) on the ground, a px down the screen is two of it. a part is a generator that goes on with his frames, one step each: fell, sweep, tear, grind, push, ram, drawup
# python3 lamp.py: scratch/zombie/tight/lamps.txt, 2 ticks a line, to port against: level, facing, move, frame : foot, tilt, az, yaw, left : its wicks; its px every 12th line
import functools, math, os, random, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import candlelights as CL, stander as S, scene
from candlelights import strike, bed, drop, pillar, clump, fireground, burn, gone, COST, FLAT, HOT, H, FOOT, STACK, LEN, WICK, LUMP
from scene import Cell, EASE, ink, lerp, wait, after, rut
AHEAD = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1)); FIRE = (5, 7, 9, 11, 13, 15, 18, 21, 24)
def ahead(me): return AHEAD[me.dir]
@functools.lru_cache(maxsize=None)
def _tongue(k, i): import fire_moves as F; return F.tongue(k, i, F.wide(k), -.12)
def tongue(h, t, tones, lean=0.0):                   # the nearest tongue, its rows laid aside as it leans
    k = min(FIRE, key=lambda q: abs(q - h)); ramp = dict(zip('sor', tones)); return {(x + round((lean + .12) * max(0, -y / k) ** 1.5 * k), y): ramp.get(c, c) for (x, y), c in _tongue(k, t % 18).items()}
class Stand(CL.Lamp):
    """me: x, y, dir, level (the candelabra's), f. num: his frame's line for this level. exact: its flames as filmed, not the tongues"""
    exact = False
    def __init__(s, c, me, num): super().__init__(c, me); s.goal = None; s.pull = lambda: s.goal; s.read(num); s.vt = 0; s.x, s.y = s.goal; s.lastx, s.lasty = s.x, s.y
    def read(s, num):                                # left is mirrored, its arms are not
        x, y, grab, tilt, az, yaw, free = map(float, num.split()[2:]); m = s.me; left = m.dir == 'left' if not getattr(m, 'from_', None) else m.from_ == 'left'; s.goal = m.x + (-x if left else x), m.y + y; s.grab = bool(grab); s.free = bool(free); s.az = (180 - az) % 360 if left else az; s.yaw = yaw
        if s.free: s.vt += tilt
        else: s.tilt = tilt; s.vt = 0
        if not s.grab: s.x, s.y = s.goal
        if m.dir in ('left', 'right') and not yaw and abs(s.tilt) < 50: s.face = 1 if math.cos(math.radians(s.az)) >= 0 else -1
    def tick(s):
        dy = s.y - s.lasty; s.lasty = s.y; u, v = ahead(s.me)
        if v and abs(dy) > .15:                      # pushed up or down the screen it sways and tears the turf as well
            s.moved += abs(dy) * 2
            if s.free: s.vt -= dy * v * .8
            if s.up < 1 and s.moved - getattr(s, 'cut', -9) > 1.8: s.cut = s.moved; rut(s.c, s.x + FOOT[s.L] * (1 if int(s.moved) % 2 else -1), s.y + 1, s.L)
        super().tick()
    def draw(s, sc):
        if s.exact: super().draw(sc); return
        away, s.away = s.away, dict.fromkeys(range(8)); super().draw(sc); s.away = away; [sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=z) for px, x, y, up, z in s.flames()]
    def flames(s):                                   # as the end of Lamp.draw
        if s.out: return
        L, t = s.L, s.c.t; e = s.p3(0, 0, H[L]); gy = e[2] * .5; fw = max(0, gy) if abs(s.tilt) > 30 else 0; z = 0 if s.tilt < 40 else .5
        for i, (x, y, d) in enumerate(s.spots()):
            if i in s.away: continue
            h = min(s.hot + s.flare, 9 if abs(s.tilt) < 40 else .45); w = max(-.6, min(.6, -s.v * .16 - s.vt * .03 * s.face)); yield tongue((7 if L < 3 else 6.5) * (1 + 1.1 * h), t + i * 4, (CL.HOT if h > .5 else S.COOL)[L], w), round(s.x) + round(x), s.y + fw, fw + s.up - y + 1, z + (.1 if L < 3 or not d - e[2] < 0 else -.15)
def along(me, s, x, y): u, v = ahead(me); return (x - s.x) * u + (y - s.y) * 2 * v, (x - s.x) * v + (y - s.y) * 2 * u      # how far ahead of its foot, how far aside, px of the ground
def under(me, s, far, wide, back=-4, off=0): return [f for f in me.c.foes if not f.hidden and back < along(me, s, f.x, f.y)[0] < far and abs(along(me, s, f.x, f.y)[1] - off) < wide]
def way(me, a, b=0): u, v = ahead(me); return u * a + v * b, v * a + u * b
def shorter(s, by=COST): s.left = max(.12, s.left - by)
def smear(s, n=4): s.smear = n
def fell(me, s, big=None):                           # big: on whom it falls. on 'falls' (its 18th step, 16th on a big one) it strikes
    c, L = me.c, me.level; s.fires.clear(); s.grab = False; u, v = ahead(me); yield from wait(10)
    for i in range(6 if big else 8): s.smear = 4; yield
    was, s.tilt = s.tilt, s.tilt if big else FLAT[L]; W = s.spots(); e = s.p3(0, 0, H[L]); s.tilt = was; x1, y1 = s.x + e[0], s.y + e[2] * .5 * abs(v); long = s.left; shorter(s); s.flare = 1; c.stop = 3; c.jolt = 5 + L
    if big: strike(me, s, big, *way(me, 1.2), stun=26); [clump(c, L, s.x + x, s.y, -y, big) for x, y, _ in W[1:4]]; c.lit(x1, y1, 30); yield from wait(4); return
    c.thud(x1, y1 + 2, .9 + .1 * L); c.thud(s.x + e[0] * .5, lerp(s.y, y1, .5) + 1, .5); c.lit(x1, y1, 34 + 4 * L, 4); far = math.hypot(e[0], e[2])
    for f in under(me, s, far + 14, 22): strike(me, s, f, *(way(me, .7, .5 * (1 if along(me, s, f.x, f.y)[1] > 0 else -1))), up=2)
    for x, y, d in W[::(1, 2, 3)[L - 1]]: bed(me, s, s.x + x, s.y + (d * .5 if L < 3 or v else 2), 4.5, 1)
    if L == 3: yield from roll(me, s, x1, y1, 12 + 24 * long); yield from wait(4); return
    for i in range(round(1 + 2 * long)): a, b = way(me, 13 + 11 * i, (0 if L == 1 else (-1, 1, 0)[i % 3] * 3) * (1 if u else 2)); drop(me, s, x1, y1 if v else s.y, 7, x1 + a, (y1 if v else s.y) + b * (.55 if v else 1) + (2 if u else 0), 5, 5 + 2 * i, None)
    yield from wait(8)
def roll(me, s, x1, y1, far):                        # level 3: the wheel off its trunk, as far as its chain goes, and back; toward and away from the view it stays half open and draws no bands: on its edge it was a column of fire
    c = me.c; u, v = ahead(me); f_ = u or 1; y = y1 + 2; s.loose = W = dict(x=x1, y=y, a=0, wide=.3 if u else 1); met = []; n = 13; r = 15; was = 0
    for i in range(2 * n):
        t = (i + 1) / n; k = EASE['out'](t) if t <= 1 else 1 - EASE['into'](t - 1); W['a'] += (far * k - was) / r * f_; was = far * k; W['x'] = nx = x1 + u * was; W['y'] = ny = y + v * was * .5; o = min(1, i * .25, (2 * n - 1 - i) * .25); W['wide'] = min(1, .3 + o) if u else max(.6, 1 - o); s.smear = 3 * bool(u)
        if i % 2 == 0 and t < 1.05: bed(me, s, nx, ny + 1, 5, 2, 62)
        for f in c.foes:
            if not f.hidden and (f, t > 1) not in met and abs(f.x - nx) < (15 if u else 11) and abs(f.y - ny) < 10 and (f.got == 0 or t > 1 or len(met) == 0 or all(m[0] is not f for m in met)): met.append((f, t > 1)); p = 1.6 if t <= 1 else -1.2; q = 1.1 * (1 if (f.y > y if u else f.x > nx) else -1); strike(me, s, f, *((p * u, q) if u else (q, p * v)), up=2.2)
        if i == n: c.jolt = 4; me.struck(1)
        yield
    s.loose = None; s.T.clear(); c.thud(x1, y, .5)
def sweep(me, s):
    c, L = me.c, me.level; yield from wait(9); shorter(s); met = []; caught = []; R = s.gap + FOOT[L] + H[L] + 6
    for i in range(15):
        az = s.az; z = math.radians(az); s.smear = 4; s.flare = .5
        if i % 2: e = s.p3(0, 0, H[L] - 6); bed(me, s, s.x + e[0], s.y + e[2] * .5, 4.5, 1 + (L > 1), 62 - i); c.burst('turf', s.x + e[0], s.y + e[2] * .5, 1, 4, 1.8, lift=1.4, shape='leaf', rest=14, glow=False)
        for f in c.foes:
            if f.hidden or f in met: continue
            b = math.degrees(math.atan2((f.y - me.y) * 2, f.x - me.x)) % 360; r = math.hypot(f.x - me.x, (f.y - me.y) * 2)
            if r < R + 10 and abs((b - az + 180) % 360 - 180) < 13:
                met.append(f)
                if L == 2 and r > 28 and not f.big: strike(me, s, f, .1, up=0, stun=40); caught.append((f, r))
                else: strike(me, s, f, -1.2 * math.sin(z) + .4 * math.cos(z), .4 * math.cos(z), up=2, dead=7); bed(me, s, f.x + 2 * math.cos(z), f.y + 1, 5, 2, 64)
        for f, r in caught: w = math.radians(az + 9); f.x = me.x + math.cos(w) * r; f.y = me.y + math.sin(w) * r * .5; f.vx = f.vy = 0; f.lift = 2; f.stunned = 40; f.turn = 0
        yield
    s.face = -s.face; e = s.p3(0, 0, H[L]); c.thud(s.x + e[0], s.y + 2 + (0 if ahead(me)[0] else e[2] * .5), .5); s.hooked = [f for f, _ in caught]; yield from wait(4)
def tear(me, s, big=None):
    c, L = me.c, me.level; u, v = ahead(me); yield from wait(9); shorter(s); met = []; live = [q for q in s.fires if q[2] > c.t] if not big else []; hook = list(getattr(s, 'hooked', []))
    for i in range(7):
        s.smear = 5; s.flare = 1.4
        for f in hook: e = s.p3(0, 0, H[L] - 4); f.x = s.x + e[0]; f.lift = max(1, -e[1]); f.stunned = 30
        if i == 3:
            c.jolt = 5 + L; c.lit(s.x, s.y, 44, 6); [pillar(c, L, x, y, j % 4, 1 + .12 * L) for j, (x, y, _) in enumerate(live)]; mine = under(me, s, H[L] + 14, 18, 0)
            for f in c.foes:
                if not f.hidden and f not in met and f not in hook and (any(abs(f.x - x) < 11 and abs(f.y - y) < 10 for x, y, _ in live) or f in mine): met.append(f); strike(me, s, f, .8 * (1 if f.x > me.x else -1), up=3.4, dead=8)
        yield
    for f in hook: f.y += 1; strike(me, s, f, -3.2 * u, -3.2 * v * .5, up=2.6, dead=11, stun=40); f.spin = 20 * (u or 1)
    s.hooked = []; s.fires.clear(); c.stop = 2; yield from wait(6); c.thud(s.x, s.y + 1, .6); yield from wait(9)
def up(me, s): yield from wait(13); me.c.thud(s.x, s.y + 1, .3); yield from wait(6)
def grind(me, s, b):
    c, L = me.c, me.level; shorter(s); yield from wait(10); strike(me, s, b, *way(me, .6), stun=30); c.stop = 2; b.shake = True
    for i in range(22):
        s.flare = .9; b.sq = 1 - .1 * EASE['both'](min(1, i / 8))
        if i % 6 == 1: x, y = s.wicks()[i // 6 % len(WICK[L])]; clump(c, L, s.x + x, s.y, max(4, -y), b); b.flash = 1; c.burst('ember', s.x + x, s.y + 2, -y, 5, 1.8, lift=1.5, life=14)
        yield
    b.shake = False; b.sq = 1
def fires(me, s):                                    # push, every second round (18 px): one, two, three fires run ahead of it, six times 13 px
    c, L = me.c, me.level; seen = {}; u, v = ahead(me)
    def run(o):
        x, y = s.x + u * (FOOT[L] + 8) + v * o * 1.2, (me.y + 2 + o if u else s.y + v * 7)
        for i in range(6): a, b = random.uniform(-3, 3), random.uniform(-3.4, 3.4); fireground(c, x + u * 13 * i + a, y + v * 8 * i + b * (1 if u else .5), random.uniform(3.5, 6.5), 1 + (i % 3 == 1), 30 + 2 * L + 3 * (i % 3), HOT[L], hit=lambda f: seen.get(f) or (seen.update({f: 1}), f.hit(1.2 * u, 1.2 * v * .5, stun=16), burn(c, f, STACK[L], HOT[L]))); yield from wait(3)
    [c.go(run(o)) for o in ((0,), (-6, 6), (-10, 0, 10))[L - 1]]; s.left = max(.12, s.left - .18); s.flare = .5
def ram(me, s):
    c, L = me.c, me.level; u, v = ahead(me); h = max(.25, s.hot); yield from wait(10); s.flare = 1; yield from wait(7); far = FOOT[L] + (H[L] + 8) * math.sin(math.radians(84)); hit = under(me, s, far + 8, 26, off=4 * abs(u)); a, b = way(me, FOOT[L] + H[L] * .72); x, y = s.x + a, (me.y if u else s.y + b * .5); c.stop = 3; c.thud(x, y, .8 + .5 * h); c.lit(x, y, 40 + 24 * h, 5)
    c.bang(x, y + 1, .45 + .5 * h, 4) if h > .5 else c.burst('ember', x, y, 4, 14, 2.6, lift=2, life=20); W = s.wicks(); near = [f for f in c.foes if not f.hidden and math.hypot(f.x - x, 0 if u else (f.y - y) * 2) < 50]
    for i in range(3 + L): p, q = W[(i * 2 + 1) % len(W)]; e, g = random.uniform(.8, 2.4), random.uniform(-.6, .7); S.clump(c, L, s.x + p, s.y, max(2, -q), near[i % len(near)] if near else None, *((u * e, g) if u else (g, v * e * .5)))
    fireground(c, x, y + 2, 12 + 12 * h + 2 * L, round(6 + 9 * h) + L, 54, HOT[L], hit=lambda f: burn(c, f, 1, HOT[L])); s.out = True
    for f in hit: burn(c, f, 3, HOT[L]); f.hit(*way(me, 2.2), up=2.4, stun=30, size=1.5); h > .5 and not f.big and c.go(after(6, gone(f, u or 1)))
    s.left = .1; yield from wait(24)
    for i in range(3): e = s.wicks()[i % len(WICK[L])]; c.puff(s.x + e[0], s.y, -e[1] + 3, 3.5, 'ybnk', 26, vu=.6, wait=i * 4)
def drawup(me, s, stages):                            # heavy held: with draw1 and draw, 26 frames and 4 a stage; its last frame is the first of draw2. what ran off comes back over the grass, up its legs
    c, L = me.c, me.level; src = [(f.x, f.y + 1, f) for f in c.foes if not f.hidden][:4]; seed = random.randrange(30); src += [(s.x + math.cos(i * 2.4 + seed) * (30 + 6 * i), me.y + math.sin(i * 2.4 + seed) * (11 + 2 * i), None) for i in range(6)]; n = 26 + 4 * stages; A, B = LUMP[L]; a0 = s.left
    def run(k, sc):
        g = {}
        for m, (x, y, _) in enumerate(src):
            e = EASE['both'](max(0, min(1, (k - m % 4 * 2) / (n - 9)))); q0 = max(0, e * 1.7 - .8)
            if e >= 1: continue
            for i in range(50):
                q = lerp(q0, e, i / 49); X, Y = lerp(x, s.x, q), lerp(y, s.y + 3, q) + math.sin(q * 5 + m * 2) * 3 * (1 - q); w = 1.4 + 1.9 * i / 49; b = -w
                while b <= w: g[round(X), round(Y + b * .7)] = A if b < 0 else B; b += .5
        if 9 < k < n - 2:
            for i in range(4): u = (k * 1.7 + i * 11) % (H[L] - 4); p, q = s.pt(3 * math.sin(u * .3 + i), u); sc.put(Cell(ink({(a, b): A if a + b < 0 else B for a in range(-2, 3) for b in range(-2, 4) if math.hypot(a, b * .8) < 2.1}), True), s.x + p, s.y, lift=-q, shadow=False, z=.3)
        if g: sc.flat(Cell({**{(a, b + 1): 'k' for a, b in g if (a, b + 1) not in g}, **g}, True), 0, 0)
    S.fx(c, n, run)
    for i in range(n):
        s.left = lerp(a0, 1, EASE['both'](max(0, (i - 6) / (n - 7))))
        for x, y, f in src:
            if f and not f.hidden: f.stunned = max(f.stunned, 4); f.x += (.8 if not f.big else .2) * (1 if s.x > f.x else -1) * (abs(f.x - s.x) > 24)
        yield
    s.out = False; s.flare = 1.4; c.lit(s.x, s.y + 2, 34 + 6 * L, 5); [f.hit(1.6 * (1 if f.x > s.x else -1), up=1.4, stun=18) for _, _, f in src if f and not f.hidden]
if __name__ == '__main__':
    import pickle
    from game import GAME
    out = []; F = {(n, f): [k[6][1:] for k in fr] for n, f, fr in pickle.load(open(f'{GAME}/candle_1.pkl', 'rb'))}; px_ = 0
    class Rec:
        def __init__(s): s.px = {}; s.g = {}
        def put(s, c, x, y, lift=0, flip=False, shadow=True, z=0): s.px.update({(a + round(x), b + round(y) - round(lift)): v for (a, b), v in c.px.items()})
        def flat(s, c, x, y): s.g.update({(a + round(x), b + round(y)): v for (a, b), v in c.px.items()})
    class He: lift = 0; f = 1; gap = 0
    for L in (1, 2, 3):
        for d in ('right', 'down', 'up'):
            c = scene.Stage(); c.burst = c.rise_ = c.dust = lambda *a, **k: None; me = He(); me.c, me.level, me.dir, me.x, me.y, me.side_ = c, L, d, 88., 60., d; s = Stand(c, me, F['idle', d][0][L - 1]); s.lasty = s.y; c.each.clear()
            for name in ('walk', 'halt', 'fell', 'sweep', 'tear', 'fellb', 'grind', 'tearb', 'ram', 'draw1', 'draw2', 'dash', 'land', 'hurt'):
                me.dir = d
                if name == 'ram': s.left = .34
                if name == 'draw2': s.left = 1
                for i, num in enumerate(F[name, d]):
                    s.read(num[L - 1]); s.smear = 4 * (name in ('fell', 'sweep', 'tear') and i > 9); s.tick(); c.t += 1; W = s.spots(); out.append(f'{L} {d} {name} {i} : {s.x:.3f},{s.y:.3f} {s.tilt:.3f} {s.az % 360:.2f} {s.yaw:.2f} {s.left:.3f} : ' + ' '.join(f'{x:.3f},{y:.3f},{z:.3f}' for x, y, z in W)); r = Rec(); away = s.away; s.away = dict.fromkeys(range(8)); CL.Lamp.draw(s, r); s.away = away; px_ = max(px_, len(r.px))
                    if len(out) % 12 == 0: out.append('px : ' + ' '.join(f'{a},{b},{v}' for (a, b), v in sorted(r.px.items())))
                if name == 'fell': s.left = max(.12, s.left - COST)
                if name in ('sweep', 'tear', 'tearb'): s.face = 1; s.left = max(.12, s.left - COST)
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'scratch/zombie/tight/lamps.txt'), 'w').write('\n'.join(out) + '\n'); print(len(out), 'lines, px a frame at most', px_)
