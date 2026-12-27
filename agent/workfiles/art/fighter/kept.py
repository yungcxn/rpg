# kept.py: The Kept Stone. he stamps a stone out of the ground and never lets it down: foot, knee, heel; each touch in time heats it, grey, red, white.
# light passes it into a foe and it comes back to his foot; heavy is the volley: a falling star straight across
from blaze import *
HEAT = (('n', 'b', 'y', 'W'), ('n', 'w', 'r', 'o'), ('w', 'r', 'o', 's'), ('r', 'o', 's', 'W'))
class Stone:
    def __init__(s, c, me): s.c, s.me, s.x, s.up, s.r, s.heat, s.rot, s.on, s.gy = c, me, me.x, 0, 6.5, 0, 0, False, 0; s.fire = c.mass(Mass(tear=.5, grain=4, seed=13, drag=.9), 'fire', cuts=(.12, .32, .55, .85, 1.3)); c.front.append(s.draw); c.lamp['stone'] = lambda: (s.x, me.y + s.gy - s.up, 22 + 22 * s.heat) if s.on and s.heat else (0, 0, 1)
    def draw(s, a, t):
        if not s.on: return
        x, y = s.x, s.me.y + s.gy - s.up; h = min(3, int(s.heat)); L = HEAT[h]; ca, sa = math.cos(s.rot), math.sin(s.rot); u, v = (XX - x) * ca + (YY - y) * sa, -(XX - x) * sa + (YY - y) * ca; th = np.arctan2(v, u); d = np.hypot(u, v); R = s.r * (.86 + .26 * noise(th * 1.6 + 10, np.full_like(th, 2.0), 21)); m = d < R
        l = -((XX - x) * .55 + (YY - y) * .9) / s.r + .7 * (noise(u / 2.6 + 30, v / 2.6 + 30, 22) - .5); q = np.clip(((l + 1.0) / 2 * 4).astype(int), 0, 3); a[m] = np.array([NUM[k] for k in L])[q[m]]; vein = m & (np.abs(noise(u / 3.4 + 60, v / 3.4 + 60, 23) - .5) < .055)
        if h: a[vein] = NUM['s' if h == 1 else 'W']
        a[(d >= R) & (d < R + 1.05)] = NUM['k' if h == 0 else 'w']; s.c.lit[d < R + 1.05] = True
    def tick(s):
        if s.on and s.heat >= 1:
            for _ in range(int(s.heat)): s.fire.add(s.x + random.uniform(-.7, .7) * s.r, s.me.y + s.gy - s.up + random.uniform(-.6, .4) * s.r, random.uniform(2.5, 3.2 + s.heat), 0, -.5, 9 + int(2 * s.heat), 0, .06)
        s.rot += .22
    def hop(s, x1, up1, n, top):                     # an arc to a point, top over the higher end
        x0, u0 = s.x, s.up
        for i in range(n): t = (i + 1) / n; s.x = lerp(x0, x1, t); s.up = lerp(u0, up1, t) + 4 * top * t * (1 - t); yield
    def warm(s, k): s.heat = k; x, y = s.x, s.me.y - s.up; s.c.shake(1 + int(k)); [s.fire.add(x + math.cos(j) * 4, y + math.sin(j) * 4, 3 + k, math.cos(j) * (1 + k * .7), math.sin(j) * (1 + k * .7), 9, 0) for j in range(7)] if k else None; star(s.c, x, s.me.y, s.up - 3, .7 + .15 * k, -90, tones='Wso' if k else 'Wyb')
TOE = Pose(sink=0, lean=-.2, near=(-8, -10), far=(6, -11), feet=((11, -6), (-2, 0))); KNEE = P['knee'].but(lean=-.15, near=(-7, -11), far=(6, -12)); HEEL = Pose(view='left', sink=0, lean=.35, near=(-6, -12), far=(6, -11), feet=((8, -8), (-2, 0)), knee=(1, 1)); READY = Pose(sink=1, lean=-.05, near=(-7, -9), far=(7, -10), feet=((-4, 0), (4, 0)))
def fight():
    c = Air(seed=57); me = Lad(c, 58, GY, 3); S = Stone(c, me); a = crab(c, 124, GY, lambda: (me.x + 46, GY), .35)
    def ticks():
        while True: S.tick(); yield
    def stampup():
        yield from me.play(Key(P['stamp'].but(feet=((4, -9), (-2, 0))), 6)); yield from me.play(Key(P['guard'].but(sink=2), 2)); c.shake(6); c.turf(me.x + 9, me.y, 14, 3.2, -60); c.ringout(me.x, me.y, 46); c.mark(me.x + 10, me.y + 1, 9, 'nng'); S.on = True; S.heat = 0; S.x, S.up = me.x + 14, 2; c.stop = 2; g = S.hop(me.x + 14, 11, 17, 24)
        for i, _ in enumerate(g): me.p = P['guard'].but(sink=2 - min(1, i * .2)); me.calm = False; yield
    def touch(pose, at, key='light', heat=None, n=15, top=22, to=None):       # a touch: the limb goes up under it as it comes down, then it rises again
        keys.tap(key) if key else None; me.p = pose; me.calm = False; S.warm(S.heat if heat is None else heat); g = S.hop(*(to or (me.x + 14 * me.f, 11)), n, top)
        for i, _ in enumerate(g):
            if i == 5: me.p = READY
            if i > 5: me.p = READY.mix(pose, max(0, (i - n + 4) / 4) * .6)
            yield
    def pass_(q, heat, back=True):                   # into the foe and back to his foot
        keys.tap('light'); yield from me.play(Key(P['wind'].but(feet=((-8, -4), (1, 0)), lean=-.1), 3)); me.p = P['front']; c.stop = 2; x0 = S.x; star(c, S.x, me.y, S.up, 1); c.shake(3); n = 5
        yield from S.hop(q.x - 8, 9, n, 2); S.warm(heat); q.hit(4 + heat, up=1.6 + heat * .5, spin=12, stun=40, size=1.4); c.stop = 3; q.dent = getattr(q, 'dent', 0) + 1
        if heat >= 2 or q.dent > 1: c.go(later(c, 5, lambda: q.wreck(2.6, 13, 1)))
        me.p = P['front']; g = S.hop(me.x + 14, 11, 17, 20)
        for i, _ in enumerate(g): me.p = P['front'] if i < 4 else READY; yield
    def go():
        c.go(ticks()); keys.say('light: he stamps a stone up'); yield from me.stand(10); keys.tap('light'); yield from stampup(); yield from touch(KNEE, 0, heat=0, top=16, n=14); keys.say('in time: into it, and back'); yield from pass_(a, 1); keys.say('each touch in time heats it')
        yield from touch(TOE, 0, heat=1, top=20); b = crab(c, W + 8, GY, lambda: (me.x + 44, GY), 1.7); yield from touch(KNEE, 0, heat=2, top=24); yield from touch(TOE, 0, heat=2, top=20, n=13); yield from pass_(b, 2) if not b.hidden else None
        keys.say('light held: high up, he waits'); [crab(c, x0, GY + dy, lambda x=x, dy=dy: (x, GY + dy), 1.3) for x0, x, dy in ((-8, 30, 2), (W + 8, 96, -2))]; keys.press('light', 3); g = S.hop(me.x + 8, 9, 40, 58); me.p = P['high']; S.warm(2); i = 0
        for _ in g:
            i += 1; me.p = P['high'] if i < 6 else READY.but(head=(-1, 0)) if i < 32 else P['stamp']
            if i in (10, 20, 30): keys.stage(i // 10); S.heat = min(3, S.heat + .34)
            yield
        keys.let('light'); S.heat = 3; me.p = P['guard'].but(sink=3); S.on = False; c.white(2, 4); boom(c, me.x + 3, me.y - 4, me.y, 1.25, 'fire', 'smoke', 'nng', up=1); me.z = 1500; [q.wreck(3, 15, 1 if q.x > me.x else -1) for q in alive(c)]; c.want = 0; yield from me.keep(20); me.z = 0; yield from me.settle(); yield from me.stand(8)
        keys.say('heavy held: once more, from the ground'); [crab(c, W + 8 + i * 16, GY + dy, lambda x=x, dy=dy: (x, GY + dy), 1.7) for i, (x, dy) in enumerate(((112, 20), (138, -26), (184, -14)))]; big(c, W + 34, GY + 10, lambda: (168, GY + 14), 1.7); keys.press('heavy', 3); yield from stampup()
        for i, p_ in enumerate((KNEE, TOE, HEEL)): keys.stage(i + 1); c.want = .3 + .4 * i; S.r = 6.5 + 1.2 * i; c.ringout(me.x, me.y, 30 + i * 14, 8, 'sso'[i]); yield from touch(p_, 0, None, heat=i + 1, n=16 + i * 2, top=22 + i * 7)
        keys.let('heavy'); keys.say('the volley: from one to the next'); me.p = Pose(sink=0, lean=.35, view='up', near=(-8, -10), far=(6, -12), feet=((-9, -7), (0, 0))); S.up = 11; S.x = me.x + 14; c.white(3, 8); yield; me.p = P['front'].but(lean=-.45, feet=((13, -10), (-2, 0))); c.go(star_(c, me, S)); c.ringout(me.x, me.y, 70); c.want = 1.0; yield from me.keep(9); yield from me.play(Key(P['guard'], 5)); i = 0
        while S.on and S.heat > 2.5 and i < 90: i += 1; me.p = P['guard']; me.calm = False; yield
        me.p = P['front'].but(lean=-.3); c.stop = 4; c.shake(6); c.ringout(me.x, me.y, 60); keys.say('and home, under his foot'); yield from me.keep(8); S.heat = 1; yield from S.hop(me.x + 7, 6, 6, 3); me.p = P['stamp'].but(feet=((7, -11), (-2, 0)), near=(-5, -8), far=(5, -9), lean=0); c.want = 0; c.shake(3); S.up = 5; yield from me.keep(22); S.heat = 0; yield from me.keep(30); keys.say()
    return c.film(go(), n=430)
def star_(c, me, S):                                 # the volley: white hot from one foe to the next, over the whole field, each turn a burst, then home to his foot
    S.r = 8.5; tail = c.mass(Mass(tear=.7, grain=5, seed=61, drag=.9), 'fire', cuts=(.12, .34, .7, 1.3, 2.2)); way = []; c.lamp['star'] = lambda: (S.x, me.y + S.gy - S.up, 110) if S.heat > 2 else (0, 0, 1); todo = sorted(alive(c), key=lambda q: q.x + (60 if q.big else 0))
    def lines(a, k):                                 # the way it ran stays in the air, red, then torn
        for x0, y0, x1, y1, t0 in way:
            j = c.t - t0; L = math.dist((x0, y0), (x1, y1)) or 1; u = ((XX - x0) * (x1 - x0) + (YY - y0) * (y1 - y0)) / L; v = np.abs(-(XX - x0) * (y1 - y0) + (YY - y0) * (x1 - x0)) / L; w = 8 * np.clip(u / L, .1, 1) * max(0, 1 - j / 20)
            if j < 20: paint(a, np.where((u > 0) & (u < L), 1.25 - v / np.maximum(w, .3) + .8 * (noise((u - j * 4) / 8, v / 3, 63) - .5) - .035 * j, 0), 'fire', c.lit)
    c.lay(lines, 150)
    def to(x1, y1, v):
        x0, y0 = S.x, S.gy; n = max(3, round(math.dist((x0, y0), (x1, y1)) / v)); way.append([x0, me.y + y0 - S.up, x0, me.y + y0 - S.up, c.t])
        for i in range(n):
            S.x, S.gy = lerp(x0, x1, (i + 1) / n), lerp(y0, y1, (i + 1) / n); way[-1][2:] = [S.x, me.y + S.gy - S.up, c.t]; S.rot += .6; [tail.add(S.x + random.uniform(-5, 5), me.y + S.gy - S.up + random.uniform(-5, 5), random.uniform(4, 7), 0, -.3, random.randint(10, 18), 0, .05) for _ in range(5)]; c.mark(S.x, me.y + S.gy + 1, 5, 'nng') if i % 2 else None; yield
    S.up = 11
    for q in todo:
        yield from to(q.x, q.y - me.y, 11); black(c, q); c.shake(6); c.white(1 if not q.big else 3, 4 if not q.big else 7); f = 1 if q.x > me.x else -1; boom(c, q.x, q.y - 9, q.y, .75 if not q.big else 1.15, 'fire', 'smoke', 'nng', white=False); c.go(later(c, 3, lambda q=q: q.wreck(3.2, 14, f))); yield
    yield from to(me.x + 15, 0, 10); S.heat = 2; S.gy = 0
def later(c, n, g):
    for _ in range(n): yield
    g()
SCENES = dict(fight=fight)
