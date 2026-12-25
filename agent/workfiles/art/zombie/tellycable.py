# tellycable.py: the old Screen, a On its Cable (plans/form-zombie.txt). He slings it round him by the cable; how much of it is let out is the count, 1 to 3: further, faster, harder.
# Light: a swing, the next one comes back the other way with more cable. Held: round and round, and he walks. Heavy: overhead into the ground, and the picture jumps out where it lands.
# Heavy held: round over his head, let go, it flies as far as the cable goes and is hauled back through them
from telly import *
from gallowsround import smash, Mob, after_, ended, spun
OUT = {1: (24, 34, 44), 2: (32, 42, 52), 3: (36, 47, 58)}
def mob(c, x, y, way=None, speed=1.2, big=False, dir='left'): f = Mob(c, x, y, big, dir=dir); f.way = way; f.speed = speed; return f
def noisy(f, n=14):                                   # what the glass touched is snow for a moment: its px turn over, line by line
    c = f.c; f.snow = c.t + n
    if getattr(f, 'snows', 0): return
    f.snows = 1; old = f.cell
    def cell():
        q = old()
        if c.t >= f.snow: return q
        k = (f.snow - c.t) / n; return Cell({(x + (round(2.4 * (noise2(y, c.t, 4) - .5) * k * 2) if noise2(y, c.t // 2, 7) > .5 else 0), y): (v if v == 'k' or noise2(x, y, c.t // 2) > .25 + .7 * k else random.choice('Wglk')) for (x, y), v in q.px.items()}, q.glow)
    f.cell = cell
class Orbit:
    """where it is on its cable: th degrees round him (0 right, 90 toward us), r out of his fist, z its foot over the ground, roll how it tumbles. its glass looks away from him"""
    def __init__(s, me): s.me, s.c, s.tv = me, me.c, me.tv; s.th = 180.0 if me.f > 0 else 0.0; s.r = 20.0; s.z = 0.0; s.roll = 0.0; s.on = False; s.T = []; s.hit = None; s.done = {}; s.gap = 14; me.o = s; s.c.each.append(s.step); s.seed = 3; s.from_()
    def from_(s):                                     # taken up from where it lies
        t, h = s.tv, s.tv.fist(); dx, dy = t.p[0] - h[0], t.p[1] - h[1]; s.th = math.degrees(math.atan2(dy, dx)); s.r = math.hypot(dx, dy); s.z = max(0, t.p[2] - t.h / 2); s.roll = 0
    def place(s):
        t = s.tv; h = t.fist(); a = math.radians(s.th); t.mode = 'free'; o = t.p[:]; t.p = [h[0] + math.cos(a) * s.r, h[1] + math.sin(a) * s.r, s.z + t.h / 2]; t.v = [p - q for p, q in zip(t.p, o)]; t.a, t.n = solid.stand(90 - s.th); t.a = solid.spin(t.a, t.n, s.roll); t.cable = s.r + 1
    def step(s, sc, t):
        if s.on: s.T.append((s.tv.pt(s.tv.h * .5, 0, 0), s.tv.pt(-s.tv.h * .5, 0, 0), t, s.th, s.r)); s.on and len(s.T) > 1 and s.strike(t)
        s.T = [q for q in s.T if t - q[2] <= 6]; s.band(sc, t)
    def band(s, sc, t):                               # its picture stays behind in the air, in lines, and comes apart
        me, L = s.me, s.tv.L; X0, Y0 = round(me.x), round(me.y); back, front = {}, {}; H = round(s.tv.h * .8)
        for p, q in zip(s.T, s.T[1:]):
            turn = (q[3] - p[3] + 180) % 360 - 180; polar = s.T[0][4] < 900; go = math.dist((p[1][0], p[1][1] * D - p[1][2]), (q[1][0], q[1][1] * D - q[1][2])); m = max(1, round(go))
            if go < 3: continue
            for i in range(m):
                j = i / m; old = (t - lerp(p[2], q[2], j)) / 6
                x, y, z0, z1 = lerp(p[1][0], q[1][0], j), lerp(p[1][1], q[1][1], j), lerp(p[1][2], q[1][2], j), lerp(p[0][2], q[0][2], j)
                for e in range(H):
                    k = e / H; wide = e in (0, H - 1)
                    if old > .3 + .75 * noise2(e // 3, s.seed, 3) or old < .1 or e % 3 == 2 and old > .42: continue
                    z = lerp(z0, z1, k * .9 + .05); u = round(x - X0); v = round(y * D - z - Y0); n = noise2(u // 3, e // 3, t // 2); (front if y * D > me.y else back)[u, v] = 'k' if e % 3 == 2 else 'W' if n > .74 and old < .6 else 'g' if n > .42 else 'k' if old < .75 or n < .2 else 'n'
        back and sc.put(Cell(back, True), X0, Y0, shadow=False, z=-3); front and sc.put(Cell(front, True), X0, Y0, shadow=False, z=2)
    def strike(s, t):
        p, q = s.T[-2:]
        for f in list(s.c.foes):
            if f.hidden or t - s.done.get(f, -99) < s.gap: continue
            for i in range(6):
                j = (i + 1) / 6; x, y, z = (lerp(p[1][e], q[1][e], j) for e in range(3))
                if math.hypot(f.x - x, f.y / D - y) < f.w * .6 + s.tv.w * .5 and z < f.high * 1.6 + f.lift + 3: wx, wy = q[1][0] - p[1][0], (q[1][1] - p[1][1]) * D; m = math.hypot(wx, wy) or 1; s.done[f] = t; s.hit and s.hit(f, m, (wx / m, wy / m)); break
def reachy(me, sink=1.8): th = math.radians(me.o.th); x = math.cos(th) * me.f; return P(near=(5 + 5 * x, -10 + 3 * math.sin(th)), far=(3 + 4 * x, -8 + 2 * math.sin(th)), sink=sink, lean=-.26 * x, head=(round(-x), 0), feet=((-4, 0), (4, 0)))
def swing(me, n, th=None, r=None, z=None, roll=None, how='both', walk=None, turn=False, each=None):
    o = me.o; a = o.th, o.r, o.z, o.roll; me.calm = False
    for i in range(n):
        q = (EASE[how] if how in EASE else how)((i + 1) / n); o.th, o.r, o.z, o.roll = (lerp(p, b, q) if b is not None else p for p, b in zip(a, (th, r, z, roll))); 
        if turn: me.dir = spun(o.th)
        me.p = reachy(me) if me.side_ == 'right' else P(near=(-2, -7), far=(3, -7), sink=1.6)
        if walk: me.x += walk[0] / n; me.y += walk[1] / n
        o.place(); th_ = math.radians(o.th); i % 2 == 0 and o.on and me.c.burst('uwk', me.x - 5 * math.cos(th_), me.y + 1, 0, 1, .9, lift=.9, shape='chip', rest=14, glow=False); each and each(i); yield
def blow(me):
    c, L = me.c, me.level
    def hit(f, v, way):
        n = me.count; f.hits += n - 1; f.hit(way[0] * (1.4 + .9 * n), way[1] * (.8 + .4 * n), up=1 + .7 * n, spin=(0, 12, 20)[n - 1] * (1 if way[0] > 0 else -1), stun=18 + 6 * n, size=.9 + .25 * n); noisy(f, 12 + 4 * n); c.stop = 1 + (n > 1); c.jolt = max(c.jolt, 1 + n + L // 2); me.tv.flash = 1; glass(c, f.x, f.y, f.high, n)
        if f.hits >= (99 if f.big else 3): c.go(after(9, _smash(f, 1 if way[0] > 0 else -1)))
    return hit
def _smash(f, way): smash(f, way, 1.8, 8); yield
def glass(c, x, y, up, n=1): c.burst('Wlg', x, y + 1, up, 3 + 2 * n, 2, lift=1.6, life=20, shape='shard', rest=16, streak=0)
def light(me):                                        # a swing before him; the next one back, with more cable
    o = me.o; L = me.level; f = me.f; keys.tap('light'); me.count = min(3, me.count + 1); R = OUT[L][me.count - 1]
    if me.count == 1: o.from_(); me.way = -1; o.tv.lit = 0; yield from swing(me, 8, (150 if f > 0 else 30), 18 + 3 * L, 3 + L, how='both'); me.c.jolt = 1
    a, b = ((150, -78) if me.way < 0 else (-78, 170)) if f > 0 else ((30, 258) if me.way < 0 else (258, 10)); o.on = True; o.done.clear(); n = (13, 14, 15)[L - 1]
    yield from swing(me, n, b, R, 5 + 2 * me.count, o.roll + 360 * me.way * (L == 1), how=lambda t: t * t * (2.2 - 1.2 * t)); me.way *= -1; o.on = me.count > 1 and o.on; yield from swing(me, 4, b + (-14 if me.way > 0 else 14), None, 9 + 2 * me.count, how='out'); o.on = False
def calm(me):                                         # it comes down behind him (level 1: back to his fist) and he stands
    o, tv, L = me.o, me.tv, me.level; f = me.f; o.on = False; back = 180 if f > 0 else 0; q = o.th % 360; goal = o.th + ((back - q + 180) % 360 - 180)
    if L == 1: yield from swing(me, 12, o.th + ((0 if f > 0 else 180) - q + 180) % 360 - 180, 11, 1, round(o.roll / 360) * 360, 'both'); tv.mode = 'hang'
    else: yield from swing(me, 13, goal, LV[L]['drag'] + 1, 0, 0, 'both'); tv.mode = 'drag'; tv.tilt = 0; me.c.thud(tv.p[0], me.y, .4 + .2 * L)
    tv.cable = LV[L]['cable']; tv.lit = 1; me.count = 0; yield from me.play(Key(CARRY[L], 6, 0, 'both')); me.p = me.rest; me.calm = True
def held(me, turns, dx):
    o, L = me.o, me.level; keys.press('light'); keys.stick(1 if dx > 0 else -1); d0 = me.dir; me.count = 3; o.on = True; o.done.clear(); s_ = me.way; per = (17, 19, 21)[L - 1]
    for i in range(turns): yield from swing(me, per, o.th + 360 * s_, OUT[L][2], 9 + L, how='line', walk=(dx / turns, 0), turn=True)
    keys.let('light'); keys.stick(); me.dir = d0; o.on = False
def picture(c, x, y, f, L, side=0.0, size=1.0, hit=None, late=0):      # it jumps out of the glass: the face, flat, in lines, further and wider and torn, till it is only lines
    done = []; n = 22; seed = random.randrange(40)
    def d(k, sc):
        q = k / n; X = x + f * (4 + (32 + 5 * L) * EASE['out'](q)); Y = y + side * 26 * EASE['out'](q); z = (1.0 + .2 * L) * size * (.6 + .75 * EASE['out'](q)); h, w = 12.5 * z, 14.5 * z; px = {}
        for v in range(round(h)):
            tear = noise2(v // 2, k // 2, seed); off = round((tear - .5) * (2 + 22 * max(0, q - .5)) * (1 if tear > .3 else .2))
            if noise2(v // 2, seed, 5) < (q - .55) * 2.2 or v % 3 == 2 and q > .55: continue
            for u in range(-round(w / 2), round(w / 2) + 1):
                a = u / z; b = v / z; m = pic(a, b, c.t + v, 'near')
                if abs(a) > 6 and (b < 1.4 or b > 11): continue
                px[u + off, -v] = m
        sc.put(Cell(ink(px) if q < .6 else px, True), X, Y, lift=2, shadow=False, z=2); k % 2 == 0 and c.bit(X, Y, 9, f * .5, 0, .4, .06, 16, 'Wgk', shape='dot', glow=False)
        for g in c.foes:
            if not g.hidden and g not in done and k < 16 and abs(g.x - X) < g.w * .6 + w * .5 and abs(g.y - Y) < 9: done.append(g); hit and hit(g)
    fx(c, n, d, late)
def crater(c, x, y, L):                               # where a corner of it went in: a square dent, cracks from its corners, glass in the grass
    g = {}; w, h = 7 + 3 * L, 3 + L
    for a in range(-w - 3, w + 4):                    # deep where the corner struck, shallow where it slid in: a wedge, its rim thrown up in lumps
        q = (a + w) / (2 * w); deep = h * (.35 + .75 * max(0, q) ** .8) * (1 - max(0, q - .82) * 3.4); wob = (soft(a * .7, 3, 5) - .5) * 3.2
        for b in range(-h - 3, h + 4):
            k = abs(b - wob * .5) / max(.4, deep) + (soft(a * .9, b * 1.3, 6) - .5) * .7
            if -.04 < q < 1.12 and k < 1.25: g[a, b] = 'k' if k < .62 and b < h * .45 else 'w' if k < .9 else ('u' if noise2(a, b, 2) > .45 else 'g')
    for i, an in enumerate((25, 155, 205, 335, 70, 285)):
        X, Y, an = math.cos(math.radians(an)) * w, math.sin(math.radians(an)) * h, math.radians(an)
        for j in range(5 + 3 * L): an += (noise2(i, j, 5) - .5) * 1.1; X += math.cos(an); Y += math.sin(an) * .6; g.setdefault((round(X), round(Y)), 'k' if j < 6 else 'w')
    for i in range(3 + 2 * L): a = i * 2.4; g[round(math.cos(a) * (w + 4 + i)), round(math.sin(a) * (h + 2 + i * .4))] = 'Wlg'[i % 3]
    fx(c, 60, lambda k, sc: sc.flat(Cell({q: v for q, v in g.items() if noise2(*q, 4) > (k - 38) / 20}), x, y))
def slam(me, R=None):                                 # heavy: up behind him, over, and down before him with one corner first
    o, c, L, tv = me.o, me.c, me.level, me.tv; f = me.f; keys.tap('heavy'); R = R or (30, 35, 38)[L - 1]; me.count = max(1, me.count); o.from_(); tv.lit = 0; me.calm = False; tv.cord = None
    r0, z0 = o.r * (math.cos(math.radians(o.th)) * f), o.z; h = 9
    def arc(ang, r, tip):                             # a circle standing on the ground: ang 180 behind him, 90 over him, 0 before him
        a = math.radians(ang); s_ = math.cos(a) * r; fist = tv.fist(); tv.mode = 'free'; old = tv.p[:]; tv.p = [fist[0] + s_ * f, me.y / D + 1.5, max(tv.h * .45, h + math.sin(a) * r * .72 + tv.h * .3)]; tv.v = [p - q for p, q in zip(tv.p, old)]; tv.a, tv.n = solid.stand(20 * f); tv.a, tv.n = (solid.spin(e, (0, 1, 0), tip * f) for e in (tv.a, tv.n)); tv.cable = abs(r)
    g = me.play(Key(P(near=(-4, -14), far=(-2, -13), lean=-.3, head=(-1, 0), sink=2.6, feet=((-5, 0), (4, 0))), 9, -3, 'both')); a0 = 180 if r0 < 0 else 0
    if a0 == 0: yield from swing(me, 7, o.th + (175 if f > 0 else -175), o.r + 6, 8, how='both'); r0 = -o.r
    for i in range(9): next(g, None); q = EASE['both']((i + 1) / 9); arc(lerp(182, 116, q), lerp(abs(r0), R * .62, q), lerp(0, -50, q)); yield
    next(g, None); o.on = True; g = me.play(Key(P(near=(10, -7), far=(8, -5), lean=.46, head=(1, 2), tilt=12, sink=3.6, feet=((-6, 0), (6, 0))), 6, 6, 'into'))
    for i in range(6): next(g, None); q = ((i + 1) / 6) ** 1.8; arc(lerp(116, -8, q), lerp(R * .62, R, q), lerp(-50, 34, q)); yield
    o.on = False; next(g, None); x, y = tv.p[0], me.y; c.stop = 3; c.jolt = 6 + L; tv.flash = 2; tv.m = 'white'; crater(c, x, y + 1, L); c.thud(x, y + 1, 1 + .25 * L); glass(c, x, y, 8, 2 + L); [c.puff(x + e * 9, y + 1, 3, 4 + L * .6, 'uuwn', 18, vx=.7 * e, vu=.2) for e in (-1, 1)]
    for q in list(c.foes):
        if not q.hidden and math.hypot(q.x - x, (q.y - y) * 1.5) < tv.w * .5 + 9: q.big and (q.hit(1, stun=40, size=2) or noisy(q, 30)) or smash(q, f, 1.8, 8)
    def pop(q): q.hits += 1; q.hit(2.4 * f, (q.y - y) * .05, up=1.8, spin=12 * f, stun=26, size=1.1); noisy(q, 22); c.stop = 1; q.hits >= (99 if q.big else 2) and c.go(after(10, _smash(q, f)))
    for i in range(L): picture(c, x, y, f, L, (0, -.22, .22)[i], 1 + .12 * i, pop, 8 * i)      # once, twice, three times, one behind the other
    yield from wait(5); tv.m = 'line'; yield from wait(5); tv.m = 'dark'; yield from me.play(Key(P(near=(9, -9), far=(6, -7), lean=.1, sink=2), 7, 0, 'both')); tv.p[2] = tv.h / 2; tv.a, tv.n = solid.stand(20 * f); yield from wait(3); o.from_(); tv.m = 'snow'; me.count = max(1, me.count)
def fling(me, stages):                                # heavy held: round over his head, a stage a turn, then it is gone, and he hauls it home through them
    o, c, L, tv = me.o, me.c, me.level, me.tv; f = me.f; keys.press('heavy', stages); me.count = 1; o.from_(); tv.lit = 0; d0 = me.dir; me.calm = False
    yield from swing(me, 7, o.th - 60, OUT[L][0], 12, how='both')
    for i in range(stages): me.count = min(3, i + 1 + (stages < 3)); o.on = True; yield from swing(me, (15, 13, 11)[min(2, i + 3 - stages)], o.th - 360, OUT[L][min(2, i)] * .8, 14 + 3 * i, how='line', turn=True); keys.stage(i + 1)
    ahead_ = 0 if f > 0 else 180; k = (o.th - ahead_) % 360; me.dir = d0; yield from swing(me, max(3, round(k / 26)), o.th - k, None, 12, how='line'); keys.let('heavy'); c.stop = 2; far = (74, 84, 94)[L - 1]
    g = me.play(Key(P(near=(11, -11), far=(9, -9), lean=.42, head=(1, 1), sink=3, feet=((-6, 0), (6, 0))), 5, 4, 'out')); r0 = o.r
    for i in range(9): next(g, None); q = EASE['out']((i + 1) / 9); o.r = lerp(r0, far, q); o.z = 12 + 6 * math.sin(q * math.pi) - 12 * q; o.roll = 0; o.place(); tv.cable = o.r * 1.04; yield
    c.thud(tv.p[0], me.y, .8 + .2 * L); c.jolt = 4 + L; tv.flash = 1; tv.m = 'near' if L < 3 else 'who'; yield from wait(4); o.done.clear(); o.gap = 99; met = []; base = o.hit
    def drag_(q, v, way): q.hits += 1; q.hit(-.5 * f, stun=30, size=1.2); noisy(q, 30); c.stop = 1; c.jolt = 3; q.big or met.append(q)
    o.hit = drag_
    for e in range(stages):                           # one long pull a stage, in lurches; whom it meets it takes along
        g = me.play(Key(P(near=(11, -9), far=(8, -7), lean=.3, sink=3.2, feet=((-6, 0), (5, 0))), 3, 0, 'both'), Key(P(near=(-1, -12), far=(-4, -9), lean=-.4, head=(-1, 0), sink=3.4, feet=((-8, 0), (5, 0))), 7, -1, 'out')); a, b = (lerp(far, LV[L]['at'] + 4, u / stages) for u in (e, e + 1))
        for i in range(10):
            next(g, None); q = EASE['out'](max(0, i - 2) / 7); r1 = o.r; o.r = lerp(a, b, q); o.z = 1.5 * math.sin(q * math.pi); o.place(); tv.a, tv.n = (solid.spin(v, (0, 1, 0), -14 * f * math.sin(q * math.pi)) for v in (tv.a, tv.n)); d = r1 - o.r; tv.p[1] = me.y / D + 1.5
            if d > .3: rut(c, tv.p[0] + f * tv.w * .3, me.y, d, L); i % 2 and c.burst('uwk', tv.p[0], me.y + 1, 0, 3, 1.3, 180 if f > 0 else 0, 60, lift=1.2, shape='chip', rest=16, glow=False)
            for j, m in enumerate(met):
                if not m.hidden: m.held_ = True; m.stunned = 14; m.x += (tv.p[0] - f * (tv.w * .4 + 5 + 3 * j) - m.x) * .7; m.y += (me.y + (-3, 4, 0)[j % 3] - m.y) * .3; m.lift = 0; m.vx = m.vy = 0
            yield
    o.on = False; o.gap = 14; o.hit = base; c.stop = 3; c.jolt = 6 + L; tv.m = 'white'; tv.flash = 2; [smash(m, -f, 1.8, 8) for m in met]; met and glass(c, tv.p[0] - f * 8, me.y, 9, 4); yield from wait(3); tv.m = 'who'; o.from_(); me.p = P(near=(6, -9), sink=2)
def start(L, x=None, y=60): c, me, tv = begin(L, x or (58, 56, 54)[L - 1], y); me.count = 0; me.way = -1; Orbit(me).hit = blow(me); return c, me, (me.x, me.y)
def home(me, x, y):
    keys.say(); [setattr(f, 'way', (-40 if f.x < 88 else 216, f.y)) or setattr(f, 'speed', 2.6) for f in me.c.foes]; me.tv.m = 'who'
    if abs(x - me.x) + abs(y - me.y) > 3:
        if (x - me.x) * me.f < 0: yield from turnto(me, 'left' if x < me.x else 'right')
        yield from carry(me, x - me.x, y - me.y, speed=2)
    me.x, me.y = x, y; yield from turnto(me, 'right', 10); yield from me.stand(12)
def a(L):
    c, me, X0 = start(L); R = OUT[L]; F = [mob(c, 194, 62, lambda: (me.x + R[0] + 9, me.y + 1), 2.6), mob(c, 218, 54, lambda: (me.x + R[1] + 14, me.y - 5), 2.6)]
    def go():
        keys.say('light: a swing by its cable'); yield from me.stand(20); yield from light(me); keys.say('again: back, with more cable'); yield from light(me); yield from light(me)
        [mob(c, x, y, after_(me, dx, dy), 2.6) for x, y, dx, dy in ((192, 56, R[2] - 2, -3), (-14, 66, -R[2], 5), (200, 84, R[1], 18))[:min(3, L + 1)]]; keys.say('light held: round and round'); yield from held(me, 3, (8, 5, 2)[L - 1]); yield from calm(me); K = mob(c, 196, 60, after_(me, R[0] + 12, 1), 3.4); mob(c, 212, 56, after_(me, R[0] + 46, -2), 3.4); L > 1 and mob(c, 224, 74, after_(me, R[0] + 42, 12), 3.4)
        keys.say('heavy: down, and the picture jumps out'); yield from me.stand(16); me.count = 2; yield from slam(me); yield from calm(me); yield from home(me, *X0)
    return ended(c, go(), 330)
def a_far(L):
    c, me, X0 = start(L, 48); [mob(c, 192 + 14 * i, 60 + (0, -5, 6)[i], after_(me, 66 + 10 * i, (0, -5, 6)[i]), 2.8) for i in range(L)]
    def go(): keys.say('heavy held: let go, and hauled home'); yield from me.stand(22); yield from fling(me, L); yield from calm(me); yield from home(me, *X0)
    return ended(c, go(), 240)
def a_big(L):                                         # it does not fly: the cable goes round it, shorter each turn, and the set ends on it; he pulls, it goes down on a knee
    c, me, X0 = start(L); f = mob(c, 194, 60, after_(me, 50, 1), 2, True); o, tv = me.o, me.tv
    def go():
        keys.say('a big one: the cable goes round it'); yield from me.stand(24); f.way = None; f.held_ = True; keys.tap('light'); me.count = 2; o.from_(); tv.lit = 0; yield from swing(me, 8, 150, 24, 6); o.hit = None; o.on = True; yield from swing(me, 9, 14, 56, 9, how='into'); tv.cord = None
        cx, cy = f.x, f.y / D; a0 = math.atan2(tv.p[1] - cy, tv.p[0] - cx); r0 = math.dist(tv.p[:2], (cx, cy)); wound = []; tv.hold = True; n = 26
        def rope(fo): return {(x, y + e): 'k' if e else 'wu'[(x + 9) % 4 == 0] for j in range(len(wound)) for x in range(-9, 10) for e in (0, 1) for y in [round(-5 - 5 * j + (1 - (x / 9) ** 2) * 2)] if (x, y + e) in base}
        base = f.cell().px; f.over.append(rope)
        for i in range(n):
            q = (i + 1) / n; a = a0 - math.tau * 2.1 * q ** .8; r = lerp(r0, 15, q); old = tv.p[:]; tv.p = [cx + math.cos(a) * r, cy + math.sin(a) * r, tv.h / 2 + 9 - 4 * q]; tv.v = [p - e for p, e in zip(tv.p, old)]; yaw = 90 - math.degrees(a); tv.a, tv.n = solid.stand(yaw); base = f.cell().px; tv.z = 1 if math.sin(a) > 0 else -2
            if i in (9, 18, 25): wound.append(1); f.flash = 1; c.jolt = 2
            me.p = P(near=(10, -10), far=(7, -8), lean=-.2, sink=2.4); tv.cable = 60; yield
        o.on = False; tv.z = None; c.stop = 3; c.jolt = 6; f.hit(-1, stun=30, size=2); noisy(f, 40); tv.flash = 2; glass(c, f.x, f.y, 14, 3); keys.say('light: he pulls, it goes down'); yield from wait(7); keys.tap('light'); g = me.play(Key(P(sink=3.4, lean=-.42, head=(-1, 0), near=(-1, -11), far=(-4, -8), feet=((-8, 0), (5, 0))), 9, -4, 'out')); x0 = f.x
        for i in range(9): next(g, None); q = EASE['both']((i + 1) / 9); f.x = lerp(x0, x0 - 12, q); f.lean = .5 * q * f.f; tv.p[0] -= 12 / 9; f.stunned = 20; i % 2 == 0 and c.burst('uwk', f.x + 6, f.y + 1, 0, 3, 1.4, 0, 60, lift=1, shape='chip', rest=16, glow=False); yield
        c.thud(f.x, f.y, 1.2); f.hits += 2; yield from wait(5); f.over.clear(); c.burst('uw', f.x, f.y + 1, 12, 8, 1.6, lift=1, shape='flake', life=14, glow=False); f.lean = 0; f.stuck = True; f.stunned = 60; o.from_(); o.hit = None; keys.say('heavy: down on its head'); f.lean = .3 * f.f; yield from slam(me, 54); f.hidden or smash(f, 1, 2.2, 10); yield from calm(me); yield from home(me, *X0)
    return ended(c, go(), 300)
SCENES = dict(a=a, a_far=a_far, a_big=a_big); LEVELS = dict(a_big=(2,))
