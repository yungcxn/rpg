# passives.py [scene..]: six passives for his body at level 2 and 3 as short scenes, his finished strips and the picked foes;
# frames to scratch/vampire-passives/cap/<scene>_000.png (native, 33 ms), a look sheet beside. the scene kit is the mobs
# job's (fights/show.py, kills.py). turned down 2026-12-23; kept for Vamp, the actor
import functools, math, os, random, sys
sys.dont_write_bytecode = True
S = 'agent/scratch/vampire-passives'; M = f'{S}/mobs' if os.path.isdir(f'{S}/mobs') else 'agent/workfiles/art/mobs'
sys.path[:0] = [f'{M}/fights', f'{M}/picked']

from kills import *
STRIPS = 'agent/scratch/vampire-levels/strips'
BAYER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
kept = lambda x, y, k: BAYER[round(y) % 4][round(x) % 4] < k * 16
@functools.lru_cache(maxsize=None)
def strip(act, dir, level, night):
    side = {'left': 'right'}.get(dir, dir); im = Image.open(f'{STRIPS}/{act}_{side}_{level}{"_night" if night else ""}.png').convert('RGBA'); p = im.load(); out_ = []
    for i in range(im.width // 48):
        c = Cell({(x - 24, y - 46): BACK[p[i * 48 + x, y][:3]] for x in range(48) for y in range(48) if p[i * 48 + x, y][3]}, True)
        out_.append(c.flip() if dir == 'left' else c)
    return out_
BACK = stage.BACK
class Vamp(Act):
    def __init__(s, c, x, y, dir, level, stacks=0, night=False):
        super().__init__(c, {}, x, y, dir); s.level, s.stacks, s.night = level, stacks, night; s.act, s.i = 'idle', 0; s.dent = 0; s.dent_at = -14; s.studs = []; s.eyes = 0; s.gained = 99; s.r = 9 + 1.5 * stacks; s.solid = True; s.clip_ = None
        c.acts.append(s); c.each.append(s.shield)
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def cell(s):
        q = strip('hurt' if s.flash > 0 else s.act, s.dir, s.level, s.night); q = q[0 if s.flash > 0 else s.i % len(q)]
        if s.dent: q = s.dented(q)
        px = dict(q.px)
        for k, (x, y) in enumerate(s.studs):            # what the cloth holds glows through it, on a beat
            b = (s.c.t + k * 5) % 12 < 6; x, y = round(x), round(y); px[s.f * x, y] = 's' if b else 'o'
            for a, d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (s.f * x + a, y + d) in px: px[s.f * x + a, y + d] = 'o' if b and (a, d) != (0, 1) else 'r'
        return Cell(px, True)
    def dented(s, q):                                   # the coat's back edge pushed in or blown out round a height
        rows = {}
        for (x, y), v in q.px.items(): rows.setdefault(y, {})[x * s.f] = v
        out_ = {}
        for y, r in rows.items():
            k = round(s.dent * max(0, 1 - abs(y - s.dent_at) / 6)) if y > -20 else 0; e = min(r)
            if k > 0: r = {x + min(k, max(0, -x - 2)) if x < 0 else x: v for x, v in sorted(r.items())}; r[min(r)] = 'k'
            if k < 0:
                for j in range(1, -k + 1): r[e - j] = 'k' if j == -k else 'w' if j == -k - 1 else 'r' if j % 2 else 'w'
                if r.get(e) == 'k': r[e] = 'w'
            for x, v in r.items(): out_[x * s.f, y] = v
        return Cell(out_, True)
    def shield(s, sc, t):                               # view/form/blood_shield.zig, the airy sphere by stacks
        want = 9 + 1.5 * s.stacks; s.r += (want - s.r) * .3; s.gained += 1
        if s.stacks == 0 or s.hidden: return
        r = s.r; vr = r * 1.08; mid = -11 - .3 * s.stacks; near, far, ball = {}, {}, {}
        for i in range(119):
            a = i / 119 * math.tau; x, y = math.cos(a) * r, math.sin(a) * r * .34
            if kept(s.x + x + t // 2 % 4, s.y + y, .75 if y > 0 else .45): (near if y > 0 else far)[round(x), round(y)] = 'i' if y > 0 and x < -.4 * r else 'r'
        for y in range(round(mid - vr), round(mid + vr) + 1):
            for x in range(round(-r), round(r) + 1):
                d = math.hypot(x / r, (y - mid) / vr)
                if d > 1: continue
                v, k = (('i' if x < -.2 * r and y - mid < -.2 * vr else 'r'), .3) if d > .88 else ('r', .1) if d > .7 else ('i', .05) if d > .42 else ('l', .07)
                if kept(s.x + x + t // 2 % 4, s.y + y + t // 3 % 4, k): ball[x, y] = v
        ball[round(-.64 * r), round(mid - .45 * vr)] = 'W'
        sc.put(Cell(far, True), s.x, s.y, shadow=False, z=-1); sc.put(Cell({**ball, **near}, True), s.x, s.y, lift=s.lift, shadow=False, z=1)
        if s.gained < 6: sc.put(Cell({(round(math.cos(a / 8 * math.tau) * (4 + s.gained * 2.4)), round(math.sin(a / 8 * math.tau) * (4 + s.gained * 2.4) * .7) - 13): 'W' if s.gained < 3 else 'i' for a in range(8)}, True), s.x, s.y, shadow=False, z=4)
    def gain(s, n=1): s.stacks = min(5, s.stacks + n); s.gained = 0
    def stand(s, n):
        s.act = 'idle'
        for _ in range(n): s.i = s.c.t // 14; yield
    def walk(s, x, y, speed=1.3, turn=True):
        if turn: s.toward(x, y)
        while math.hypot(x - s.x, y - s.y) > speed:
            d = math.hypot(x - s.x, y - s.y); s.x += (x - s.x) / d * speed; s.y += (y - s.y) / d * speed; s.act = 'walk'; s.steps += 1; s.i = s.steps // (3 if speed > 1.8 else 4); yield
        s.x, s.y, s.act, s.i = x, y, 'idle', 0
    def play_(s, act, keys, dx=0):                      # keys: a strip frame a clip frame
        x = s.x; s.act = act
        for n, i in enumerate(keys): s.i = i; s.x = x + dx * s.f * out((n + 1) / len(keys)); yield
        s.act, s.i = 'idle', 0
    def rake(s, k, foe=None, on=None, reach=40):         # k 1 2 3: wind, the cut on the fourth frame, follow
        s.act = f'rake{k}'
        for n, i in enumerate((0, 0, 1, 1, 2, 2, 3, 3, 3)):
            s.i = i
            if n == 2: s.x += 3 * s.f; s.c.each.append(sweep(s.c, s.x + s.f * 9, s.y, s.f, k))
            if n == 3 and foe and abs(foe.x - s.x) < reach: claws(s.c, foe, s.f, k); foe.flash = 2; foe.push = (1.2 * s.f, 0, 5); foe.lean = -.18 if foe.dir != s.dir else .18; s.c.stop = 2; on and on(foe)
            yield
        s.act, s.i = 'idle', 0
def sweep(c, x, y, f, k):                                # the hand's smear, purple at its newest end
    t0 = c.t; a, b = ((-7, -19), (5, -5)) if k != 2 else ((-6, -6), (6, -18))
    def d(sc, t):
        q = t - t0
        if 0 <= q < 4: sc.put(Cell({(round(f * (a[0] + (b[0] - a[0]) * u / 24 + 5 * math.sin(u / 24 * math.pi))), round(a[1] + (b[1] - a[1]) * u / 24) + j): ('i', 'p', 'n')[j + 1] if u > 14 and q < 2 else 'n' for u in range(25) for j in (-1, 0, 1) if kept(u, j + q, 1 - q * .3)}, True), x, y, shadow=False, z=2)
    return d
def claws(c, foe, f, k):                                 # ink.zig talon_cuts: four bowed cuts, snow, red, broken wine
    t0 = c.t; h = foe.high; ax, ay, bx, by, bow = (-8, -11, 8, 8, -3) if k != 2 else (9, -11, -8, 8, 3); L = math.hypot(bx - ax, by - ay); nx, ny = -(by - ay) / L, (bx - ax) / L
    def d(sc, t):
        q = t - t0
        if not 0 <= q < 7: return
        px = {}
        for n in range(4):
            off = (n - 1.5) * 3
            for u in range(41):
                v = u / 40; sw = math.sin(v * math.pi)
                if v < .1 * (n % 2): continue
                p = round(ax + (bx - ax) * v + nx * (off + bow * sw)), round(ay + (by - ay) * v + ny * (off + bow * sw))
                if q < 2: px[p] = 'W' if sw > .45 else 'e'
                elif q == 2: px[p] = 'i' if sw > .8 else 'r'
                elif q == 3: px[p] = 'r' if sw > .3 else 'w'
                elif kept(*p, .9 - (q - 4) * .3): px[p] = 'w'
        sc.put(Cell({(x * f, y): v for (x, y), v in px.items()}, True), foe.x, foe.y + 3, lift=h + 3, shadow=False, z=6)
    c.each.append(d); c.burst('blood', foe.x - 5 * f, foe.y + 1, h, 8, 2.2, 180 if f > 0 else 0, 100, lift=1.5, rest=60)
class Wounds:                                            # the marks on a foe, ink.zig wound: a slash lit at its top, a drop running off it
    AT = ((-3, -20), (4, -15), (-1, -10))
    def __init__(s, c, foe, n=0, up=0): s.c, s.foe, s.n, s.up, s.new = c, foe, n, up, [0, 0, 0]; c.each.append(s.draw)
    def add(s, n=1):
        for _ in range(n):
            if s.n < 3: s.new[s.n] = s.c.t; s.n += 1
    def draw(s, sc, t):
        if s.foe.hidden or s.foe.dead: return
        for i in range(s.n):
            x, y = s.AT[i]; y -= s.up; f = 1 if s.foe.dir == 'right' else -1; big = t - s.new[i] < 6 and s.new[i]
            px = {(x - 2, y + 2): 'k', (x - 1, y + 2): 'w', (x - 1, y + 1): 'r', (x, y): 'r', (x + 1, y - 1): 'i', (x + 2, y - 2): 'k', (x, y + 1): 'k'}
            if big: px.update({(x + a, y + b): 'W' for a, b in ((0, 0), (3, -3), (-3, 3), (-1, 1), (1, -1), (2, -2), (-2, 2))})
            at = (t + i * 5) % (10 + i); dy = at * at * .3
            if y + 2 + dy < 0: px[x - 1, round(y + 2 + dy)] = 'r'
            sc.put(Cell(px, True), s.foe.x, s.foe.y + 1, lift=s.foe.lift + 1, shadow=False, z=5)
def foe(c, cell, x, y, dir, high=20): f = Fig(c, K_(cell), x, y, dir); f.high = high; return f
K_ = K
SHOT = Cell(ink({(-2, 0): 'o', (-1, 0): 'o', (0, 0): 's', (1, 0): 's', (2, 0): 'W'}), True)
def fire_(c, g, tx, hit, up=19):                         # a gun's shot along the row, seen all the way
    f = 1 if g.dir == 'right' else -1; g.lean = -.14; x = g.x + f * 30; c.burst('spark', x, g.y, 26, 9, 2.4, 0 if f > 0 else 180, 60, lift=.5, life=9); c.rise_('smoke', x, g.y, 26, 3, 2, .6, 18, shape='chip'); c.jolt = 1
    q = c.shot(SHOT if f > 0 else SHOT.flip(), x, g.y, 4.6 * f, 0, lift=up, n=80); n = abs(tx - x) / 4.6
    def g_():
        for i in range(round(n)): q.lift = 24 + (up - 24) * i / n; yield
        q.gone = True; hit()
    c.go(g_()); return q
def drops(c, src, dst, n, every=2, fly=15, ramp='rrrr', on=None, hook=12):   # blood that flies home in an arc, a drawn drop with a tail
    def one(i):
        a = src(); a = (a[0] + random.uniform(-3, 3), a[1], a[2] + random.uniform(-4, 4)); w = random.uniform(-1, 1) * hook; old = []
        for k in range(fly):
            u = ease((k + 1) / fly); b = dst(); x = a[0] + (b[0] - a[0]) * u; y = a[1] + (b[1] - a[1]) * u; h = a[2] + (b[2] - a[2]) * u + math.sin(u * math.pi) * w
            old = ([(round(x), round(y), round(h))] + old)[:4]; c.now_drops += [(p, ('W' if j == 0 and k % 5 == 0 else 'i' if j == 0 else 'r' if j < 3 else 'w'), j) for j, p in enumerate(old)]; yield
        on and on(i)
    def all_():
        for i in range(n): c.go(one(i)); yield from wait(every)
    if not hasattr(c, 'now_drops'):
        c.now_drops = []
        def d(sc, t):
            for (x, y, h), v, j in c.now_drops: sc.put(Cell({(0, 0): v, **({(1, 0): 'r', (0, 1): 'r', (1, 1): 'w'} if j == 0 else {})}, True), x, y, lift=h, shadow=False, z=20)
            c.now_drops.clear()
        c.each.append(d)
    c.go(all_())
def set2(w=208, h=104, night=False, seed=7): return Show(w, h, night, seed)
def clubber(c, x, y, dir):                               # the ogre and his club arm (kills.py ogre)
    f = foe(c, Z.ogre2(), x, y, dir, 26); whole = f.base; CX, CY = 24, -24; club = Cell({(a - CX, b - CY): v for (a, b), v in whole.px.items() if a > 19 and b < CY - 4}); rest = Cell({p: v for p, v in whole.px.items() if not (p[0] > 19 and p[1] < CY - 4)}); f.table = None
    def arm(a): q = Cell({**rest.px, **{(u + CX, v + CY): w for (u, v), w in rot(club, a).px.items()}}) if a else whole; f.base = q.recolour(f.table) if f.table else q; f.arm_a = a
    f.arm = arm; f.arm_a = 0
    def lift(n):
        for i in range(n): arm(-38 * ease((i + 1) / (n * .7))); f.shake = i > n - 5; yield
        f.shake = 0
    def smash(n, on=None, at=2):
        for i in range(n):
            arm(-38 + 158 * out((i + 1) / 4))
            if i == at: c.thud(f.x + (42 if f.dir == 'right' else -42), f.y + 2, 1.3); on and on()
            yield
    def back(n, to=0):
        for i in range(n): arm(120 + (to - 120) * ease((i + 1) / n)); yield
    f.lift_, f.smash, f.back = lift, smash, back; return f
# --- level 2
def coat():                                             # a shot at his back sinks into the coat; the next blow hands it back
    c = set2(); g = foe(c, D.gun_c(), 22, 88, 'right'); b = foe(c, E.but_b(), 164, 88, 'left', 22); me = Vamp(c, 112, 88, 'right', 2); w = Wounds(c, b, 0, 2)
    def caught():
        k = len(me.studs); me.dent_at = -15 + 5 * k; me.studs.append((-5 + k, me.dent_at)); c.stop = 1; c.go(swallow()); c.rise_('smoke', me.x - 11, me.y, 15 - 4 * k, 4, 2, .5, 18, shape='flake')
        c.burst('spark', me.x - 11, me.y + 1, 15 - 4 * k, 5, 1.3, 180, 70, lift=.8, life=9)
    def swallow():
        for k in (-3, -3, -2, 0, 3, 4, 3, 1, -2, -3, -2, 0, 1, 0): me.dent = k; yield
    def reach(up):                                      # the coat's back flies out to meet it, closes round it, draws it in
        yield from wait(2); t0 = c.t; L = (5, 11, 15, 15, 14, 11, 8, 5, 3)
        def d(sc, t):
            i = t - t0
            if not 0 <= i < len(L): return
            px = {}; n = L[i]; shut = i > 2
            for a in range(n + 1):
                u = a / n; round_ = math.sqrt(max(0, 1 - max(0, (u - .72) / .3) ** 2)); w_ = (6 * (1 - u) ** 1.4 + (4.6 if shut else 5.4) * math.sin(u * 2.2) ** 2 * (round_ if shut else 1) + 1); mid = -up + 3 * (1 - u) + (0 if shut else -1.5 * u) + math.sin(u * 4 + t * .8) * .7
                for y in range(round(mid - w_), round(mid + w_) + 1):
                    v = (y - mid) / w_
                    if not shut and u > .5 and abs(v) < .5: continue                                          # open like a mouth, the lining red inside
                    if shut: px[-6 - a, y] = 'r' if abs(v - .1) < .2 and u > .15 else 'w' if v < -.2 and (a + y) % 5 else 'k'      # shut: the cloth's dark side, a red seam
                    else: px[-6 - a, y] = 'r' if abs(v) < .8 and u > .2 else 'w'
            q = {**px}
            for (x, y) in px:
                for z in ((x - 1, y), (x, y - 1), (x, y + 1)):
                    if z not in px: q[z] = 'k'
            if shut: q.update({(-6 - n + 4, -up): 'W', (-6 - n + 5, -up): 's', (-6 - n + 3, -up): 'o', (-6 - n + 4, -up - 1): 's', (-6 - n + 4, -up + 1): 'o'})
            sc.put(Cell(q, True), me.x, me.y, shadow=False, z=1)
        c.each.append(d); yield
    def shoot_(): up = 15 - 4 * len(me.studs); fire_(c, g, me.x - 19, caught, up); c.go(delay(9, reach(up)))
    def play():
        yield from par(g.wind(12, -.08), me.stand(12)); g.calm = True; shoot_(); c.go(b.walk(150, 88, .7)); yield from me.stand(18)
        c.go(b.wind(10)); yield from me.stand(6); shoot_(); yield from me.stand(4); b.calm = True; yield from me.stand(12)
        yield from me.rake(1, b, lambda q: w.add()); yield from me.stand(3)
        # the third claw carries both shots: they run down the sleeve and leave by the hand
        me.act = 'rake3'; me.i = 0; a = list(me.studs)
        for i in range(8): u = ease((i + 1) / 8); me.studs = [(p[0] + (9 - p[0]) * u, p[1] + (-11 - p[1]) * u) for p in a]; yield
        me.studs = []; yield from me.rake(3, b, burst_); b.sy = 1; yield from me.stand(16)
        me.dir = 'left'; yield from par(g.wind(12, -.08), me.stand(12)); g.calm = True
        def front(): me.flash = 4; me.push = (2.4, 0, 7); c.stop = 3; c.jolt = 3; c.hit(me.x - 6, me.y + 1, 14, 0, False, 12, 3)
        fire_(c, g, me.x - 6, front, 14); yield from me.stand(60)                                             # from the front the coat is no help
    def burst_(q):
        w.add(2); c.stop = 5; c.flash = 1; c.jolt = 6; clang(c, q.x - 8, q.y + 1, 20, 0, 5); c.burst('ember', q.x, q.y, 20, 22, 3.6, 0, 80, lift=1.4, life=26, streak=6); [c.shot(SHOT, q.x + 6, q.y, 6, d, lift=22, n=14) for d in (-.5, .5)]
        c.burst('blood', q.x + 8, q.y, 20, 16, 3, 0, 60, lift=1.6, rest=60); q.push = (3.4, 0, 9); q.lean = -.4; c.go(fall())
    def fall(): yield from wait(9); yield from b.topple(1)
    c.run(play(), n=190); return c
def spilled():                                          # a blow knocks a stack out of him; it lies there four seconds
    c = set2(); o = clubber(c, 146, 86, 'left'); me = Vamp(c, 98, 88, 'right', 2, 4); pud = []
    def splash(x, y, k0=0): pud.append([x, y, c.t, k0, None])
    def pools(sc, t):
        for p in pud:
            age = t - p[2]
            if age < 0 or p[4] is not None and t - p[4] > 10: continue
            left = 1 - age / 118; dry = left < .12; k = min(1, age / 5) * (1 if p[4] is None else 1 - (t - p[4]) / 10); beat = 1 + .1 * (math.sin(age * (.35 + .5 * (1 - left))) > .5); r = (6 + 5 * max(0, left)) * k * beat
            px = {}
            for x in range(-16, 17):
                for y in range(-7, 8):
                    a = math.atan2(y * 2.3, x); q = math.hypot(x, y * 2.3) / max(.1, r * (1 + .16 * math.sin(3 * a + 1) + .1 * math.sin(5 * a)))
                    if q < 1: px[x, y] = ('w' if (x + y) % 2 else 'k') if dry else 'w' if q > .78 and y > 0 else 'r'
            if not dry and r > 4: px.update({(-3, -1): 'i', (-2, -1): 'i', (-4, 0): 'i', (-3, -2 if t // 4 % 2 else -1): 'W'})
            sc.flat(Cell(px, True), p[0], p[1])
    c.each.append(pools)
    def struck(tx, ty):
        me.flash = 3; me.push = (-3.6, 0, 9); me.stacks -= 1; c.stop = 4; c.jolt = 5; x, y = me.x, me.y; c.burst('blood', x, y, 14, 16, 2.6, 180, 200, lift=1.7, rest=40)
        def fly():                                      # the lost stack: a heavy gout thrown the other way, it lands and lies
            for i in range(9):
                u = (i + 1) / 9; c.gout = (x + (tx - x) * u, y + (ty - y) * u, 16 + 4 * 14 * u * (1 - u) - 16 * u); yield
            c.gout = None; splash(tx, ty); c.burst('blood', tx, ty, 1, 10, 1.6, lift=1.1, rest=30)
        c.go(fly())
    c.gout = None; BLOB = Cell({**{(i, j): 'r' for i in range(-3, 4) for j in range(-2, 3) if abs(i) + abs(j) < 5}, (-1, -1): 'i', (-2, 0): 'i', (0, -1): 'W', (2, 1): 'w', (1, 2): 'w', (0, 2): 'w'}, True)
    c.each.append(lambda sc, t: sc.put(BLOB, c.gout[0], c.gout[1], lift=c.gout[2], shadow=c.gout[2] < 12, z=6) if c.gout else None)
    def soak(p):                                        # his hem drinks it: threads climb the coat
        p[4] = c.t
        drops(c, lambda: (p[0] + random.uniform(-7, 7), p[1] + 1, 1), lambda: (me.x, me.y + 1, 15), 16, 1, 11, hook=5, on=lambda i: me.gain() if i == 13 else None)
    def play():
        yield from par(o.lift_(18), me.stand(18)); yield from par(o.smash(6, lambda: struck(122, 98)), delay(3, me.stand(3))); yield from me.stand(12)
        c.go(o.back(14)); yield from me.stand(8); me.dir = 'right'
        c.go(delay(12, o.lift_(16))); yield from me.walk(118, 98, 2.3); soak(pud[0]); yield from me.stand(8)
        yield from me.walk(74, 97, 2.6); me.dir = 'right'; yield from par(o.smash(8), me.stand(8)); yield from o.back(10); yield from me.stand(4)
        yield from me.walk(112, 92, 2.4); w = Wounds(c, o, 0, 8)                                             # whole again he goes back in
        for k in (1, 2, 3): yield from me.rake(k, o, lambda q: w.add(), 60)
        yield from me.walk(84, 94, 1.6, turn=False); yield from me.stand(40)
    c.run(play(), n=190); return c
def shadow_of(cell, long, wide=.62):                    # a body laid on the ground, away from the sun: its height runs right
    xs = [x for x, _ in cell.px]; top = -min(y for _, y in cell.px); rows = {}
    for x, y in cell.px: a, b = rows.get(-y, (99, -99)); rows[-y] = (min(a, x), max(b, x))
    out_ = set()
    for gx in range(round(top * long) + 1):
        q = rows.get(round(gx / long))
        if q: out_ |= {(gx, gy) for gy in range(round(q[0] * wide), round(q[1] * wide) + 1)}
    return out_
def shade():                                            # his shadow by the sun: who stands in it does not see him
    c = set2(); me = Vamp(c, 44, 80, 'right', 2); b = foe(c, E.but_b(), 188, 82, 'left', 22); w = Wounds(c, b, 0, 2); st = dict(long=3.4, ghost=None, dark=0, shut=0); own = b.base
    DARK = {'W': 'y', 'y': 'b', 's': 'u', 'o': 'w', 'e': 'u', 'i': 'p', 'r': 'w', 'u': 'w', 'b': 'n', 'p': 'n', 'w': 'k', 'n': 'k'}
    def lay_(sc, t):
        for a, tone in ((b, 'g'),):
            if not a.turn: sc.flat(Cell({p: tone for p in shadow_of(a.cell(), 1.4, .3)}), a.x, a.y)
        full = shadow_of(strip('idle', 'down', 2, False)[0], st['long']); L = st['long']
        for sd in (-1, 1):                              # its own long hands, moving when his do not
            sway = 1.6 * math.sin(t * .13 + sd); N = round(11 * L)
            for k in range(N):                          # out from the shoulder, ahead of the head, thinner to the wrist
                u = k / N; hx = 11 * L + k; hy = sd * (4 + (8 + sway) * math.sin(u * 1.75)); full |= {(round(hx), round(hy + b)) for b in ((-1, 0, 1) if u < .55 else (0, 1))}
            wx, wy = 22 * L, sd * (4 + (8 + sway) * math.sin(1.75))
            for fg in (-1, 0, 1): full |= {(round(wx + a), round(wy + fg * (1 + a * .42))) for a in range(9 if fg == 0 else 7)}
        wave = {(x, y + round(math.sin(x * .1 + t * .16) * min(1.4, x / 40))): 'n' for x, y in full}; hem = {}
        for x, y in wave:
            if any((x + i, y + j) not in wave for i, j in ((0, 1), (0, -1), (1, 0))): hem[x, y] = 'k' if (x + y + t // 3) % 3 else 'n'
            else: hem[x, y] = 'n'
        sc.flat(Cell(hem, True), me.x, me.y)
        ex = round(16 * st['long']); ey = round(math.sin(ex * .1 + t * .16) * 1.4) + 1
        if t % 70 > 4: sc.flat(Cell({(ex, ey - 2): 'r', (ex + 1, ey - 2): 'i', (ex, ey + 1): 'r', (ex + 1, ey + 1): 'i'}, True), me.x, me.y)
        if st['ghost']: x, y, q = st['ghost']; sc.put(Cell({p: 'n' if v in 'kwnr' else 'b' for p, v in q.px.items() if (p[0] + p[1] + t // 4) % 2 == 0}, True), x, y, shadow=False)
    c.each.append(lay_)
    def dim(n):
        for i in range(n):                              # the dark climbs him from the feet; his eye goes out
            top = -48 * (i + 1) / n; b.base = Cell({p: DARK.get(v, v) if p[1] > top else v for p, v in own.px.items()}); c.rise_('ash', b.x, b.y + 1, 3 - top * .8, 1, 10, .5, 18, shape='flake'); yield
    def lit(n):
        for i in range(n): top = -48 * (i + 1) / n; b.base = Cell({p: v if p[1] > top else DARK.get(v, v) for p, v in own.px.items()}); yield
    def play():
        yield from par(b.walk(116, 82, 1.3), me.stand(60)); c.go(dim(12)); st['ghost'] = (me.x, me.y, me.cell()); yield from par(b.walk(98, 82, .8), me.stand(20))
        # he steps out of the way; what the butcher sees stays
        yield from par(b.walk(74, 82, .8), me.walk(66, 98, 1.5)); yield from par(b.wind(14), me.walk(100, 95, 1.7)); 
        def miss(): c.go(b.blow(7, -10)); c.each.append((lambda t0: lambda sc, t: sc.put(Cell({(x, y): {'W': 'y', 'y': 'b'}.get(v, v) for (x, y), v in slash('left', 1 + (t - t0) // 2).px.items()}, True), b.x - 12, b.y + 2, lift=4, shadow=False, z=4) if 0 <= t - t0 < 6 else None)(c.t)); c.burst('ash', 46, 82, 12, 14, 1.6, 180, 200, lift=.8, glow=False); st['ghost'] = None
        me.dir = 'left'; miss(); yield from me.stand(8); yield from me.walk(98, 85, 1.6); me.dir = 'left'
        yield from me.rake(1, b, lambda q: w.add(), 60); yield from me.rake(2, b, lambda q: w.add(), 60); yield from me.rake(3, b, lambda q: (w.add(), setattr(c, 'flash', 1)), 60); yield from lit(8); yield from me.stand(10)
    c.run(play(), n=190); return c
# --- level 3
PALE = {'g': 'y', 'l': 'W', 's': 'W', 'o': 'y', 'u': 'n', 'e': 'W', 'i': 'y', 'r': 'n', 'b': 'n'}
def drain_threads(c, me, src, n): drops(c, src, lambda: (me.x + 11 * me.f, me.y + 1, 13), n, 1, 15, hook=11)
def last_blow():                                        # drunk dry it stands up once more, for him
    c = set2(); o = clubber(c, 92, 88, 'left'); me = Vamp(c, 34, 88, 'right', 3, 2); w = Wounds(c, o, 3, 8); IMP = cells(f'{M}/roster/imp/x.py')
    imps = [foe(c, IMP['walk1_r'], x, y, 'left', 10) for x, y in ((168, 80), (188, 96))]; st = dict(eyes=0, pale=0)
    def eyes(sc, t):
        if st['eyes']: f = 1 if o.dir == 'right' else -1; sc.put(Cell({(-3 * f, 0): 'r', (-2 * f, 0): 'i', (2 * f, 0): 'r', (3 * f, 0): 'i', **({(-4 * f, -1): 'r', (4 * f, -1): 'r'} if t % 6 < 3 else {})}, True), o.x + st['ex'] * f, o.y + 1, lift=st['ey'] + o.lift, shadow=False, z=9)
    c.each.append(eyes); c.each.append(lambda sc, t: sc.flat(Cell({(x, y): 'g' for x in range(-24, 25) for y in range(-1, 3) if abs(x) < 25 - 2 * abs(y)}), o.x, o.y) if o.deep else None)
    def fade(n):
        whole = Z.ogre2()
        for i in range(n):
            top = -52 * (1 - (i + 1) / n); o.table = None; o.arm(0); o.base = Cell({p: PALE.get(v, v) if p[1] < top else v for p, v in o.base.px.items()}); yield
        o.table = PALE; o.arm(0)
    def hop(i):
        while not imps[i].dead:
            for l in (0, 2, 3, 2, 0): imps[i].lift = l; yield
            yield from wait(7 + 3 * i)
    def ashes():
        yield from wait(16); c.burst('smoke', o.x, o.y, 6, 60, 1.5, lift=1.7, g=.03, life=60, shape='flake', sway=.6, glow=False); c.floor(Cell({(x, y): 'y' if (x + y) % 3 else 'b' for x in range(-20, 21) for y in range(-4, 5) if (x / 20) ** 2 + (y / 4) ** 2 < .8 + .2 * math.sin(x)}), o.x, o.y)
    def play():
        c.go(hop(0)); c.go(hop(1)); me.act = 'drain2'; drain_threads(c, me, lambda: (o.x - 8, o.y + 2, 26), 40); c.go(fade(48))
        for i in range(52): me.i = (0, 1, 1, 2)[i // 4 % 4] if i < 46 else 3; o.shake = i % 9 < 2; w.n = 3 - i // 17 if i < 51 else 0; i in (16, 32, 48) and me.gain(); yield
        o.shake = 0; me.act, me.i = 'idle', 0; w.n = 0; o.calm = False; c.stop = 2
        for i in range(16): u = ease((i + 1) / 16); o.deep = round(13 * heavy((i + 1) / 16)); o.lean = .16 * u; o.arm(118 * u); yield from me_(me)
        c.thud(o.x, o.y, .9); yield from me.stand(16)
        # his hand lifts it by nothing: it stands, turned round
        me.act, me.i = 'drain', 0; st['eyes'] = 1; st['ex'], st['ey'] = 1, 27; o.dir = 'right'; o.shake = 1
        for i in range(18): u = ease((i + 1) / 18); o.deep = round(13 * (1 - u)); o.lean = .16 * (1 - u); o.arm(118 * (1 - u) - 38 * u); st['ey'] = 40 - o.deep; me.i = 0 if i < 9 else 1; c.rise_('blood', o.x, o.y + 1, 4, 1, 16, .9, 20, shape='dot', streak=0); yield
        for i in range(8): o.arm(-38); yield
        o.shake = 0; me.act, me.i = 'grip', 2
        def crush():
            c.flash = 2; c.stop = 7; c.jolt = 8; c.thud(o.x + 40, o.y, 1.8)
            for q in imps: q.dead = True; q.hidden = True; q.F = {}; shatter(c, q, 7, 2, None, 1.9, 60); c.burst('blood', q.x, q.y, 8, 16, 3, 0, 220, lift=1.8, rest=70)
        x = o.x
        for i in range(5): o.x = x + 46 * out((i + 1) / 5); o.lift = (6, 10, 9, 5, 0)[i]; o.arm(-38); yield
        yield from o.smash(8, crush); me.act, me.i = 'idle', 0; yield from me.stand(12); st['eyes'] = 0; o.calm = False
        c.burst('ash', o.x, o.y, 24, 46, 1.6, lift=1.9, g=.04, life=56, shape='flake', sway=.5, glow=False); heap(c, o, 18, 12); c.go(ashes()); [c.smoke(o.x + d, o.y + 1, 11) for d in (-12, 2, 14)]; yield from me.stand(60)
    c.run(play(), n=216); return c
def me_(me): me.act = 'idle'; me.i = me.c.t // 14; yield
def not_dead():                                         # felled while a foe bleeds: he runs into its wounds and climbs out
    c = set2(); o = clubber(c, 60, 86, 'right'); b = foe(c, E.but_b(), 172, 90, 'left', 22); w = Wounds(c, b, 2, 2); me = Vamp(c, 104, 88, 'left', 3); c.hearts = 1; st = dict(run=None, full=0); own = b.base; path = []
    def river(sc, t):
        if not path: return
        n = len(path)
        for i, (x, y, born) in enumerate(path):
            old = t - born; r = 5.2 - old * .13 + 1.1 * math.sin(i * .7 + t * .5)
            if r <= .4: continue
            sc.flat(Cell({(a, d): 'w' if d > r * .3 else 'i' if i == n - 1 and a in (0, 1) and d == -1 else 'r' for a in range(-7, 8) for d in range(-4, 5) if math.hypot(a, d * 1.9) <= r}, True), x, y)
        if st['run']: x, y = path[-1][:2]; sc.flat(Cell({(1, -1): 'W', (-2, -1): 'W', (1, 0): 'r', (-2, 0): 'r'}, True), x, y)
    c.each.append(river)
    def play():
        yield from par(o.lift_(18), me.stand(18), b.walk(156, 90, .8))
        def fell(): me.flash = 9; c.hearts = 0; c.lost = c.t; c.flash = 2; c.stop = 9; c.jolt = 7; me.push = (2.6, 0, 7)
        c.go(o.smash(8, fell)); yield from me.stand(11)
        q = me.cell(); top = min(y for _, y in q.px); x0, y0 = me.x, me.y                                      # the body lets go: it runs down into itself
        c.melt = 0
        def melting(sc, t):
            if c.melt is None: return
            u = c.melt; px = {}
            for (x, y), v in q.px.items():
                y2 = y * (1 - u) ** 1.3; k = v if u < .25 else ('r' if (x * 3 + y) % 3 else 'w') if v != 'k' or u > .6 else 'k'; px.update({(a, round(y2)): k for a in range(math.floor(x * (1 + u * .5)), math.ceil((x + 1) * (1 + u * .5)))})
            sc.put(Cell(px, True), x0, y0, shadow=False)
        c.each.append(melting); me.hidden = True
        for i in range(14): c.melt = heavy((i + 1) / 14) * .5 + (i + 1) / 28; c.burst('blood', x0, y0, 16 * (1 - c.melt), 2, 1.3, lift=1, rest=20); yield
        c.melt = None; c.go(o.back(16)); st['run'] = True; path.append((x0, y0, c.t))
        for i in range(8): path.append((x0 + math.sin(i * 1.3) * 3, y0 + 1, c.t)); yield
        n = 26
        for i in range(n): u = ease((i + 1) / n); path.append((x0 + (b.x - x0) * u, y0 + 1 + (b.y - y0) * u + math.sin(u * 13) * 5 * (1 - u), c.t)); c.hearts = 0; yield
        st['run'] = None; b.shake = 1; b.calm = False                                                          # it fills him from the feet
        for i in range(26):
            line = -48 * ease((i + 1) / 24); b.base = Cell({p: ({'W': 'i', 's': 'r', 'o': 'r', 'e': 'i', 'i': 'r', 'b': 'r', 'y': 'i', 'u': 'r', 'n': 'w', 'r': 'r'}.get(v, v)) if p[1] > line else v for p, v in own.px.items()}); b.sx = 1 + .16 * ease(i / 24) + (.05 if i % 4 < 2 else 0); w.n = 2
            if i % 3 == 0: c.burst('blood', b.x, b.y, 20, 2, 1.4, lift=1.4, rest=30)
            yield
        w.n = 0; c.flash = 2; c.stop = 6; c.jolt = 8; yield
        x, y = b.x, b.y; b.sx = 1; b.hidden = True; shatter(c, b, 9, 2.1, None, 2, 26); c.burst('blood', x, y, 18, 40, 3.4, lift=2.4, life=34, rest=70); c.pool(x, y, 14); c.thud(x, y, 1.2)
        me.x, me.y, me.dir, me.hidden, me.level = x, y, 'down', False, 3; me.act = 'change'                    # he stands up in it, the coat thrown open
        for i in range(16): me.i = (1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 6, 6)[i]; i == 4 and (setattr(c, 'hearts', 1), me.gain(1)); me.lift = (0, 0, 1, 2, 3, 3, 3, 3, 2, 2, 1, 1, 0, 0, 0, 0)[i]; c.rise_('blood', x, y + 1, 4, 1, 10, 1, 18, shape='dot', streak=0); yield
        me.dir = 'left'; yield from me.stand(46)
    c.run(play(), n=216); return c
def stare():                                            # he stands still and looks; the foe before him comes, empty handed
    c = set2(); me = Vamp(c, 50, 88, 'right', 3, 1); c.focus = {}; b = foe(c, E.ber_b(), 176, 90, 'left', 26); st = dict(k=0, f=0); own = b.base; w = Wounds(c, b, 0, 6)
    left = {p for p in own.px if p[0] < -18 and p[1] < -30}; right = {p for p in own.px if p[0] > 13 and p[1] < -29 and not (p[0] < 20 and p[1] > -31)}
    def whole(part):                                    # the axe alone, no crumbs of the arm
        best = set(); left_ = set(part)
        while left_:
            todo = [left_.pop()]; got = set(todo)
            while todo:
                x, y = todo.pop()
                for q in ((x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                    if q in left_: left_.remove(q); got.add(q); todo.append(q)
            best = max(best, got, key=len)
        return best
    def look(sc, t):
        k = st['k']; st['f'] += ((k > 0) - st['f']) * .12; c.focus[len(sc.frames)] = (st['f'], ((me.x, me.y - 12, 30), (b.x, b.y - 18, 34)))
        if k <= 0: return
        ex, ey = me.x + 5 * me.f, 17
        for i in range(2): sc.over(Cell({(i * 3 - 1, 0): 'W' if t % 8 < 5 else 'i', (i * 3 - 2, 0): 'r', (i * 3, 0): 'r', **({(i * 3 - 1, -1): 'r', (i * 3 - 1, 1): 'r'} if k > .5 else {})}, True), ex, me.y - ey)
        far = abs(b.x - ex) - 10; px = {}                # the look itself: a thin red dusk between their eyes, dots that drift home
        for x in range(4, round(far * k)):
            h = 1 + x * .09
            for y in range(round(-h), round(h) + 1):
                if kept(x + t // 2, y + 1, .3 if abs(y) < h * .6 else .12): px[x * me.f, y - round(x * .09)] = 'r' if (x + t) % 9 else 'i'
        sc.over(Cell(px, True), ex, me.y - ey)
        if k > .6: f = 1 if b.dir == 'right' else -1; sc.over(Cell({(0, 0): 'W', (-1, 0): 'r', (3 * f, 0): 'W', (4 * f, 0): 'r', (0, -1): 'i', (3 * f, -1): 'i'}, True), b.x + 5 * f, b.y - st.get('ey', 37) - b.lift)
    c.each.append(look)
    def drop_():                                        # its hands open: both axes fall
        for part, vx in ((whole(left), -.5), (whole(right), .4)):
            mx = round(sum(x for x, _ in part) / len(part)); my = round(sum(y for _, y in part) / len(part)); f = -1
            c.pieces.append(Piece({((x - mx) * f, y - my): own.px[x, y] for x, y in part}, b.x + mx * f, b.y + 3, -my, vx * f, .1, .6, .3, .12, 150, .3))
        b.base = Cell(ink({p: v for p, v in own.px.items() if p not in left | right}))
    def play():
        c.go(b.walk(128, 90, 1.7)); yield from me.stand(14)
        for i in range(16): st['k'] = ease((i + 1) / 16); me.i = 0; c.rise_('blood', me.x + 5, me.y + 1, 17, 1 if i % 3 == 0 else 0, 3, .4, 14, shape='dot', streak=0); yield from me_(me)
        yield from until(lambda: b.x <= 129); drop_(); b.calm = False; c.jolt = 2; b.lean = 0
        for i in range(12): b.lean = .16 * ease((i + 1) / 12); b.sy = 1 - .05 * ease((i + 1) / 12); st['ey'] = 36; yield from me_(me)
        def trance():
            n = 0
            while b.x > me.x + 27: b.x -= (0, .5, 1.3, 1.9, 1.3, .5, 0, 0)[n // 2 % 8]; b.lean = .16 + .05 * math.sin(n * .2); b.lift = (0, 0, 1, 1, 0, 0, 0, 0)[n // 2 % 8]; n += 1; yield
        yield from par(trance(), me.stand(10))
        while b.x > me.x + 27: yield from me_(me)
        yield from me.stand(6); st['k'] = 0; me.z = 6; me.act = 'tear'; b.lift = 0                                        # he takes his time, then the neck
        for i in (0, 0, 0, 1, 1): me.i = i; yield
        x = me.x; me.act = 'bite'
        for i in range(5): me.i = 1 + min(2, i // 2); me.x = x + 15 * out((i + 1) / 5); me.lift = (3, 7, 10, 12, 12)[i]; yield
        c.stop = 6; c.flash = 2; c.jolt = 5; w.add(2); c.hit(b.x - 6, b.y + 1, 26, 0, False, 10, 6); c.burst('blood', b.x - 4, b.y, 30, 20, 2.6, 180, 120, lift=1.8, rest=60); b.lean = 0
        for n in range(3):
            drops(c, lambda: (b.x - 3, b.y + 1, 30), lambda: (me.x + 3, me.y + 1, 14), 5, 1, 8, hook=8); b.shake = 1
            for i in range(9): me.i = 3 if i < 6 else 2; yield
            me.gain(); b.shake = 0
        me.act, me.i = 'bite', 4; x = me.x; b.push = (2, 0, 7)
        for i in range(7): me.x = x - 16 * out((i + 1) / 7); me.lift = (12, 11, 8, 5, 2, 0, 0)[i]; me.i = 4 if i < 5 else 5; yield
        c.go(b.topple(1)); yield from me.stand(34)
    c.run(play(), n=216); return c
SCENES = dict(coat=coat, spilled=spilled, shade=shade, last_blow=last_blow, not_dead=not_dead, stare=stare)
def save(n):
    c = SCENES[n](); fs = c.sc.frames; d = f'{S}/cap'; os.makedirs(d, exist_ok=True)
    [os.remove(f'{d}/{f}') for f in os.listdir(d) if f.startswith(n + '_') and f[len(n) + 1:-4].isdigit()]
    ok = set(RGB.values()); last = None
    for i, f in enumerate(fs):                          # the dark focus (view: the light pass): all but them a step darker, dithered
        if not hasattr(c, 'focus'): break
        last = c.focus.get(i, last)
        if not last or last[0] < .03: continue
        p = f.load(); k, spots = last
        for x in range(f.width):
            for y in range(f.height):
                off = min(math.hypot(x - a, (y - b) * 1.15) - r for a, b, r in spots)
                if off > 0 and kept(x, y, k * min(1, .25 + off / 34)): p[x, y] = RGB[stage.NIGHT[BACK[p[x, y]]]]
    for i, f in enumerate(fs): f.save(f'{d}/{n}_{i:03}.png'); assert {q for _, q in f.getcolors(99)} <= ok, f'{n} {i}: a color off the 16'
    pick = range(0, len(fs), max(1, len(fs) // 24)); cols = 4; w, h = fs[0].size; o = Image.new('RGB', (cols * (w + 2), -(-len(pick) // cols) * (h + 2)), (255, 0, 255))
    for j, i in enumerate(pick): o.paste(fs[i], (j % cols * (w + 2), j // cols * (h + 2)))
    o.resize((o.width * 2, o.height * 2), 0).save(f'{S}/look_{n}.png'); print(n, len(fs), 'frames, look every', max(1, len(fs) // 24))
if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(6) as p: jobs = [p.submit(save, n) for n in sys.argv[1:] or SCENES]
    for n, j in zip(sys.argv[1:] or SCENES, jobs):
        if j.exception(): import traceback; print(n, 'FAILED'); traceback.print_exception(j.exception(), limit=-3)
