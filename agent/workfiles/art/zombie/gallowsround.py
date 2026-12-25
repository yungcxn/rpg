# gallowsround.py: the Gallows, a Round and Round (plans/form-zombie.txt). Light: half a turn of the whole gallows, the next goes on from it, faster, and the hanged one flies out flatter: that is the count and the
# reach. Held: it keeps turning and he walks. Heavy: the rope runs out, the hanged one goes far ahead and is yanked back with whom it met. Heavy held: turns, then the whole gallows comes down on them
from gallows import *
from ploughwheat import ended, crab, after_
from plough import Mob, earth
RATE = (0, 9, 14, 21)                                 # degrees a frame at count 1, 2, 3
LOW = {1: 37, 2: 38, 3: 37}; REEL = {1: 1.0, 2: .72, 3: .4}      # how low the post lies in a turn, how much rope then
TONES = {1: 'suw', 2: 'suw', 3: 'uwk'}
def spun(yaw): a = yaw % 360; return 'right' if a < 50 or a > 310 else 'down' if a < 130 else 'left' if a < 230 else 'up'
def hands(me, sink=1.6, lean=-.2): return P(near=(6, -10), far=(4, -7), sink=sink, lean=lean, feet=((-4, 0), (3, 0))) if me.side_ == 'right' else P(near=(-2, -6), far=(3, -6), sink=sink)
def to(me, pose, n, ang=None, how='out', go=0, reel=None, yaw=None, side=0):       # him, post and rope together, one key
    ga = me.ga; a0, r0, y0 = ga.ang, ga.who.reel, ga.yaw; g = me.play(Key(pose, n, go, how, side=side))
    for i in range(n):
        next(g, None); k = EASE[how]((i + 1) / n)
        if ang is not None: ga.ang = lerp(a0, ang, k)
        if reel is not None: ga.who.reel = lerp(r0, reel, k)
        if yaw is not None: ga.yaw = lerp(y0, yaw, k)
        yield
    next(g, None)
def rest(me, n=9):
    ga = me.ga; y1 = 0 if me.f > 0 else 180; ga.yaw = y1 + (ga.yaw - y1 + 180) % 360 - 180; yield from to(me, me.rest, n, LV[me.level]['ang'], 'both', reel=1, yaw=y1); me.p = me.rest; me.calm = True; ga.count = 0
def polar(me, p): dx, dy = p[0] - me.x, p[1] - me.y / D; return math.atan2(dy, dx), math.hypot(dx, dy), p[2]
def body(W): return W.N[W.neck], W.N['t1' if W.L == 2 else 'fr' if W.L == 1 else 'c4']
class Wake:
    """what the hanged one leaves in the air: a torn band as wide as it is long, on the way it really went round him; and all it goes through it strikes: hit(foe, speed px a frame, way it goes)"""
    def __init__(s, me, hit=None, keep=5): s.me, s.c, s.ga, s.hit, s.keep = me, me.c, me.ga, hit, keep; s.T = []; s.on = True; s.done = {}; s.seed = random.randrange(50); s.c.each.append(s.step); s.gap = 12
    def step(s, sc, t):
        me, c, W = s.me, s.c, s.ga.who
        if s.on: a, b = body(W); s.T.append((polar(me, a), polar(me, b), t, polar(me, W.N['r0']), polar(me, s.ga.at(LV[me.level]['post'] - 3, LV[me.level]['arm']))))
        s.T = [q for q in s.T if t - q[2] <= s.keep]
        if not s.T: return
        L = me.level; tones = TONES[L]; back, front = {}, {}
        for p, q in zip(s.T, s.T[1:]):
            turn = [(q[e][0] - p[e][0] + math.pi) % math.tau - math.pi for e in (0, 1)]; go = max(abs(turn[e]) * q[e][1] + abs(q[e][1] - p[e][1]) + abs(q[e][2] - p[e][2]) for e in (0, 1))
            if go < 3.4: continue
            m = max(2, round(go * 1.4))
            for i in range(m):
                j = i / m; old = (t - lerp(p[2], q[2], j)) / s.keep; A, B = ((lambda an, r_, z: (me.x + math.cos(an) * r_, me.y / D + math.sin(an) * r_, z))(p[e][0] + turn[e] * j, lerp(p[e][1], q[e][1], j), lerp(p[e][2], q[e][2], j)) for e in (0, 1)); l = math.dist((A[0], A[1] * D - A[2]), (B[0], B[1] * D - B[2])); n = max(2, round(l * 1.5))
                for e in range(n + 1):
                    z = e / n; edge = abs(z - .55) * 2
                    strand = noise2(int(z * l / 1.7), s.seed) * .75 + (1 - edge) * .3        # strands, each of its own length: hair, hems, a rope's end
                    if old > .12 + strand or old > .16 and soft(z * l * 1.1, (p[1][0] + turn[1] * j) * q[1][1] * .22, s.seed) < .2 + old * .5: continue
                    x, y, h = (lerp(A[o], B[o], z) for o in range(3)); (front if y * D > me.y else back)[round(x - me.x), round(y * D - h - me.y)] = tones[0] if old < .22 and strand > .6 else tones[1] if old < .5 else tones[2]
        whole = {**back, **front}; whole = ink(whole) if L < 3 else whole; hind = {k: v for k, v in whole.items() if k in back and k not in front or v == 'k' and k not in front and not any((k[0] + a, k[1] + b) in front for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}      # inked as one, so no seam where it comes round
        hind and sc.put(Cell(hind, True), me.x, me.y, shadow=False, z=-3); fore = {k: v for k, v in whole.items() if k not in hind}; fore and sc.put(Cell(fore, True), me.x, me.y, shadow=False, z=3)
        if s.hit and s.on and len(s.T) > 1: s.strike(t)
    def strike(s, t):
        me, c, (p, q) = s.me, s.c, s.T[-2:]; W = s.ga.who
        for f in list(c.foes):
            if f.hidden or f is s.ga.who or t - s.done.get(f, -99) < s.gap: continue
            for i in range(6):
                j = (i + 1) / 6; best = 99
                for e, two in ((0, (0, 1)), (.35, (0, 1)), (.7, (0, 1)), (1, (0, 1)), (.4, (3, 0)), (.75, (3, 0)), (0, (3, 0)), (.5, (3, 4)), (1, (3, 4))):       # head to feet, the rope, the beam's end
                    pt = []
                    for k in two: turn = (q[k][0] - p[k][0] + math.pi) % math.tau - math.pi; an = p[k][0] + turn * j; r_ = lerp(p[k][1], q[k][1], j); pt.append((me.x + math.cos(an) * r_, me.y / D + math.sin(an) * r_, lerp(p[k][2], q[k][2], j)))
                    x, y, z = (lerp(pt[0][o], pt[1][o], e) for o in range(3))
                    if z < f.high * 2 + f.lift + 5 and z > f.lift - 7: best = min(best, math.hypot(f.x - x, f.y / D - y))
                if best < f.w * .6 + 4.5:
                    v = 2 * math.dist(W.N['hip'], W.O['hip']); wx, wy = (W.N['hip'][0] - W.O['hip'][0]), (W.N['hip'][1] - W.O['hip'][1]) * D; m = math.hypot(wx, wy) or 1; s.done[f] = t; s.hit(f, v, (wx / m, wy / m)); break
def blow(me, small=2, big=99):                                # the faster it goes the further they fly
    c, ga, L = me.c, me.ga, me.level
    def hit(f, v, way):
        n = max(1, ga.count); f.hits += n - 1; f.hit(way[0] * (1 + n * 1.05), way[1] * (.6 + n * .5), up=.8 + .8 * n, stun=16 + 8 * n, spin=(0, 12, 22)[n - 1] * (1 if way[0] > 0 else -1), size=.9 + .3 * n); c.stop = 1 + (n > 2); c.jolt = max(c.jolt, n); ga.who.push(-way[0] * .8, -way[1], .2); splat(c, f, way, n, L)
        f.big and bounce(me, f)
        if f.hits >= (big if f.big else small + 1): c.go(after(9 if not f.big else 2, gone(f, 1 if way[0] > 0 else -1)))
    return hit
def smash(f, way, power=1.6, n=8):                    # its scrap is small and soon gone: the swing goes on over it
    c = f.c
    if f.hidden: return
    k = len(c.pieces); f.stunned = 0; shatter(c, f, n * (2 if f.big else 1), power, None, 1.7, 16, 3, way); c.burst('ember', f.x, f.y, f.high + f.lift, 8, 2.2, lift=1.5, life=16); c.burst('steel', f.x, f.y, f.high + f.lift, 4, 2, lift=2.2, shape='shard', rest=24, streak=0, life=24); c.puff(f.x, f.y, f.high, 5, 'uwn', 14)
def gone(f, way): smash(f, way); yield
def splat(c, f, way, n, L): c.burst(('uuw', 'suw', 'uwk')[L - 1], f.x, f.y + 1, f.high, 3 + 2 * n, 1.6 + .4 * n, math.degrees(math.atan2(way[1], way[0])), 60, lift=1.2, shape='shard' if L == 2 else 'flake', rest=20, life=20, glow=False)
def ring(me, rate):                                   # what the turn does to the ground under him: his heels and the post's foot grind it, dust goes round with it
    c, L = me.c, me.level; a = math.radians(me.ga.yaw)
    if c.t % 2 == 0: c.burst('uwk', me.x + math.cos(a) * -7, me.y + 1 + math.sin(a) * -3, 0, 1 + (rate > 12), 1, math.degrees(a) + 90, 60, lift=.9, shape='chip', rest=22, glow=False)
    if rate > 12 and c.t % (4 - L) == 0: x, y, z = me.ga.who.mid(); c.burst(('uw', 'su', 'wk')[L - 1], x, y * D, max(1, z - 4), 1, .7, math.degrees(math.atan2(y * D - me.y, x - me.x)), 40, lift=.2, shape='flake', life=20, rest=8, glow=False)
def bounce(me, f):                                    # a big one stops it: it springs back, and goes round the other way
    ga = me.ga; ga.sense *= -1; ga.rate *= .55; [ga.who.O.__setitem__(k, [2 * p[i] - ga.who.O[k][i] for i in range(3)]) for k, p in ga.who.N.items() if k != 'r0']; me.c.burst('steel', f.x, f.y + 1, 16, 6, 2.2, lift=1.6, shape='shard', rest=20, life=20); me.c.jolt = 4
def turn(me, deg, rate, each=None, walk=None):        # so far round, at that rate, it takes its speed over from what it had
    ga = me.ga; W = ga.who; L = me.level; me.calm = False; done = 0; x0 = me.x
    while done < deg:
        ga.rate += (rate - ga.rate) * .22; w = min(ga.rate, max(3, deg - done)); done += w; ga.yaw += w * ga.sense; me.dir = spun(ga.yaw); a = math.radians(ga.yaw); ga.ang += (LOW[L] + (3 - ga.count) * 5 - ga.ang) * .2; W.reel += (REEL[L] - W.reel) * .15; me.p = hands(me, 1.6 + .5 * math.sin(done * .05), -.18)
        if walk: me.x += walk[0]; me.y += walk[1]
        ring(me, ga.rate); each and each(done / deg); yield
def light(me, d0='right'):                            # half a turn before him; once more and it goes all the way round
    ga = me.ga; L = me.level; keys.tap('light')
    if not ga.count: ga.rate = 0; ga.count = 1; yield from to(me, P(near=(5, -11), far=(3, -8), sink=2, lean=-.14, feet=((-4, 0), (3, 0))), 7, LV[L]['ang'] - 6, 'out', yaw=ga.yaw - 62); yield from turn(me, 170, RATE[1] + 3)
    else: ga.count = min(3, ga.count + 1); yield from turn(me, 360, RATE[ga.count])
def calm(me, d0, n=12):                               # it runs out: up comes the post, the hanged one swings on
    ga = me.ga; y1 = 0 if d0 == 'right' else 180; left = (y1 - ga.yaw) * ga.sense % 360; left += 360 * (left < 40); r0 = ga.rate or 8; y0 = ga.yaw; a0 = ga.ang; l0 = ga.who.reel; n = max(n, round(left / r0 * 1.7))
    for i in range(n):
        q = (i + 1) / n; k = 1 - (1 - q) ** 2; ga.yaw = y0 + left * k * ga.sense; me.dir = spun(ga.yaw); ga.ang = lerp(a0, LV[me.level]['ang'], EASE['both'](q)); ga.who.reel = lerp(l0, 1, q); me.p = hands(me, 1.4 * (1 - q) + .6, -.1 * (1 - q)); yield
    ga.yaw = y1; ga.sense = 1; me.dir = d0; me.p = me.rest; me.calm = True; ga.count = 0; ga.rate = 0
def held(me, dx, dy=0, turns=2, d0='right'):          # light held: it keeps turning, and he walks into them with it
    ga = me.ga; keys.press('light'); keys.stick(1 if dx > 0 else -1); n = 360 * turns / RATE[3]; ga.count = 3; yield from turn(me, 360 * turns, RATE[3], walk=(dx / n, dy / n)); keys.let('light'); keys.stick()
def cast(me, far, hit):                               # heavy: he whips the post ahead, the rope runs out, then the yank
    ga, c, L = me.ga, me.c, me.level; W = ga.who; keys.tap('heavy'); f = me.f; q = LV[L]; full = far / q['rope']; me.calm = False; ga.rate = 0; y1 = 0 if f > 0 else 180; ga.yaw = y1 + (ga.yaw - y1 + 180) % 360 - 180; ga.count = max(1, ga.count)
    yield from to(me, P(sink=2.4, lean=-.26, head=(-1, 0), near=(2, -13), far=(-1, -10), feet=((-5, 0), (4, 0))), 9, 100, 'both', -3, reel=1, yaw=y1); W.wild = 1
    k = Wake(me, hit, 6); k.gap = 9; W.push(3.2 * f, 0, .8); g = me.play(Key(P(sink=3, lean=.42, head=(1, 1), tilt=10, near=(9, -10), far=(6, -8), feet=((-6, 0), (6, 0))), 5, 8, 'into'))
    for i in range(5): next(g, None); ga.ang = lerp(100, 40, EASE['into']((i + 1) / 5)); W.reel = lerp(1, full, (i / 4) ** 2 * .5); yield
    next(g, None); c.jolt = 3; c.dust(me.x + 6 * f, me.y, 8, f); v = far * .085; W.push(v * f, 0, .55 if L < 3 else .2)
    for i in range(9): W.reel = lerp(1 + (full - 1) * .5, full, min(1, i / 3)); W.push(.12 * v * f if i < 4 else 0, 0, .1 if i < 5 else 0); i % 2 == 0 and c.burst('su', *ga_view(ga.hook()), 1, .8, lift=.3, life=10, shape='flake'); yield
    c.jolt = 4; yield from wait(1); met = [q_ for q_ in k.done if not q_.hidden]; g = me.play(Key(P(sink=3, lean=-.3, head=(-1, 0), near=(1, -12), far=(-2, -9), feet=((-6, 0), (5, 0))), 5, -5, 'out')); k.done.clear()
    for i in range(10):                               # whoever it struck is held by its cold hands and comes along
        next(g, None); W.reel = lerp(full, 1, EASE['both']((i + 1) / 10)); ga.ang = lerp(40, 84, EASE['out']((i + 1) / 10)); W.push(-.5 * f, 0, .1)
        for q_ in met:
            if not q_.big and not q_.hidden: x, y, z = W.mid(); q_.held_ = True; q_.vx = (x + 5 * f - q_.x) * .5; q_.vy = 0; q_.vu = max(q_.vu, .3); q_.stunned = 20
        yield
    k.on = False; W.wild = 0
    for q_ in met:
        q_.held_ = False
        if not q_.hidden and not q_.big: q_.hit(.2 * f, up=2.4, spin=-18 * f, stun=30); c.go(after(9, gone(q_, f)))
    yield from rest(me, 10)
def ga_view(p): return p[0], p[1] * D, p[2]
def down_ang(L): q = LV[L]; return next(a for a in range(0, 60) if 11 + (q['post'] - 3 - q['hold']) * math.sin(math.radians(a)) - q['arm'] * math.cos(math.radians(a)) > 1)
def print_(c, me, L, life=70):                       # its own shape stays pressed in the ground: post, arm, strut, torn at the rim
    ga = me.ga; f = me.f; q = LV[L]; X = round(me.x); Y = round(me.y) + 1; g = {}; far = abs(ga.at(q['post'] - 3, 0)[0] - me.x); near_ = 10; tip = far + (2, 3, 4)[L - 1]; seed = random.randrange(40); w = q['w']
    for a in range(near_, round(tip) + 14):
        for b in range(-6, 24):
            on = abs(b) <= w * .4 + (noise2(a, 1, seed) - .5) * 1.4 and a <= tip or abs(a - tip) <= w * .55 + (noise2(b, 2, seed) - .5) * 1.6 and 0 <= b <= q['arm'] * D or abs((tip - a) - (8 + 2 * L - b * 1.6)) < 1.6 and 0 <= b <= (8 + 2 * L) / 1.6
            if on: g[a * f, b] = 'k'
    out = {}
    for (a, b) in g:
        out[a, b] = 'w' if (a, b + 1) not in g or noise2(a, b, seed) > .7 else 'k'
        for da, db in ((-1, 0), (1, 0), (0, -1), (0, 1), (1, 1), (-1, 1)):
            if (a + da, b + db) not in g and noise2(a + da, b + db, seed) > .35: out[a + da, b + db] = 'u' if db > 0 else 'w'
    fx(c, life, lambda k, sc: sc.flat(Cell({k_: v for k_, v in out.items() if soft(*k_, seed) > (k / life - .6) * 2.6}), X, Y))
def slam(me, stages, hit):                            # heavy held: turn on turn, up it goes, and down with all of it
    ga, c, L = me.ga, me.c, me.level; W = ga.who; d0 = me.dir; f = me.f; keys.press('heavy', stages); ga.count = 1; ga.rate = 0; k = Wake(me, hit, 5); me.calm = False
    yield from to(me, P(near=(5, -11), far=(3, -8), sink=2, lean=-.14), 5, 60, 'out', yaw=ga.yaw - 40)
    for i in range(stages): ga.count = min(3, i + 1 + (stages < 3)); yield from turn(me, 360 + (40 if i == stages - 1 else 0), (17, 23, 28)[min(2, i + 3 - stages)]); keys.stage(i + 1)
    keys.let('heavy'); me.dir = d0; ga.yaw = 0 if f > 0 else 180; k.on = False; W.wild = 1; yield from to(me, P(sink=0, lean=-.24, head=(0, -1), near=(1, -15), far=(-1, -13), feet=((-5, 0), (4, 0))), 8, 104, 'out', reel=.8)
    yield from wait(2); a1 = down_ang(L); g = me.play(Key(P(sink=4, lean=.5, head=(1, 2), tilt=16, near=(9, -7), far=(7, -6), feet=((-6, 0), (6, 0))), 5, 9, 'into'))
    for i in range(5): next(g, None); ga.ang = lerp(104, a1, ((i + 1) / 5) ** 2.2); W.push(1.2 * f, 0, -.5); yield
    x = ga.at(LV[L]['post'] - 3)[0]; c.stop = 3; c.jolt = 6 + L; print_(c, me, L); W.push(1.5 * f, 1, 1.2)
    for i in range(3 + L): X = me.x + f * (12 + (abs(x - me.x) - 8) * (i + 1) / (3 + L)); c.thud(X, me.y + 1, .7 + .15 * L); c.burst('uuwk', X, me.y, 2, 3, 2, lift=2 + .3 * L, shape='chip', rest=30, life=30, glow=False); i % 2 == 0 and c.puff(X, me.y + (7 if i % 4 else -7), 2, 3 + L * .7, ('uuwn', 'uwwn', 'uwnk')[L - 1], 18, vx=.4 * f, vu=.2, vy=.4 if i % 4 else -.4, wait=i // 2)
    if L > 1: splinters(c, me, x, L)
    for q_ in list(c.foes):
        if q_.hidden: continue
        a, b = (q_.x - me.x) * f, q_.y - me.y
        if 4 < a < abs(x - me.x) + 16 + 5 * L and -9 - L < b < LV[L]['arm'] * D + 9:
            if q_.big: q_.hit(2 * f, stun=40, size=2); q_.hits += 4; q_.hits >= 9 and c.go(after(4, gone(q_, f)))
            else: smash(q_, f, 2, 9)
    yield from wait(9); W.wild = 0; yield from to(me, P(sink=2, lean=.1, near=(7, -9), far=(4, -7), feet=((-5, 0), (4, 0))), 8, 40, 'into', reel=1); yield from rest(me, 10)
def splinters(c, me, x, L):                           # the wood gives: long black splinters stand in the ground a while, all leaning away
    f = me.f; S = [(me.x + f * lerp(16, abs(x - me.x) + 8, i / (2 * L + 2)), me.y + (-1) ** i * (3 + 4 * noise2(i, 5)) + 3 * (i % 3 == 0), 4 + 7 * noise2(i, 6) * (L - 1) * (i % 2 + .4), (noise2(i, 7) - .1) * 11 * f, i) for i in range(2 * L + 3)]
    for X, Y, h, tilt, i in S:
        def d(k, sc, X=X, Y=Y, h=h, tilt=tilt, i=i):
            up = min(1, (k + 1) / 3) * (1 if k < 36 else max(0, 1 - (k - 36) / 10)); g = {}; line(g, (0, 0), (tilt * up, -h * up), 2.4, 'uw' if L == 2 else 'wk'); line(g, (tilt * up * .6, -h * up * .6), (tilt * up * 1.2, -h * up * 1.25), 1, 'e' if L == 2 else 'u'); sc.put(Cell(ink(g), True), X, Y, shadow=False, z=.1)
        fx(c, 46, d, i // 3)
def home(me, x, y, speed=2.2):
    keys.say(); [setattr(f, 'way', (-40 if f.x < 88 else 216, f.y)) or setattr(f, 'speed', 2.6) for f in me.c.foes]
    if abs(x - me.x) + abs(y - me.y) > 3: yield from carry(me, x - me.x, y - me.y, speed=speed)
    me.x, me.y = x, y; yield from about(me, 'right', 10); yield from me.stand(6)
def ready(L, x, y): c, me, ga = begin(L, x, y); ga.count = 0; ga.rate = 0; ga.sense = 1; return c, me, ga
def a(L):
    X0 = ((70, 58), (72, 58), (68, 58))[L - 1]; c, me, ga = ready(L, *X0); hit = blow(me); R = (50, 56, 60)[L - 1]; A = crab(c, 194, 62, lambda: (me.x + R - 4, me.y + 2), 2.8); B = crab(c, -16, 52, lambda: (me.x - R + 6, me.y - 4), 1.6)
    def go():
        keys.say('light: half a turn, all of it'); yield from me.stand(12); k = Wake(me, hit); yield from light(me); keys.say('again: faster, and it flies out flatter'); yield from light(me); yield from light(me)
        [crab(c, x, y, after_(me, dx, dy), 1.7) for x, y, dx, dy in ((186, 50, R - 5, -5), (190, 78, R - 16, 15), (-14, 70, 7 - R, 6))[:min(3, 1 + L)]]; keys.say('light held: it goes on, and he walks'); yield from held(me, (14, 8, 4)[L - 1], 0, 2); k.on = False; yield from calm(me, 'right')
        D_ = crab(c, 196, 60, lambda: (me.x + R + 14, me.y + 1), 3); keys.say('heavy: the rope runs out, then the yank'); yield from me.stand(8); ga.count = 2; yield from cast(me, (30, 36, 42)[L - 1], hit)
        [crab(c, x, y, after_(me, dx, dy), 3) for x, y, dx, dy in ((190, 50, R - 5, -3), (-14, 64, 6 - R, 3), (190, 84, R - 14, 9))[:min(3, 1 + L)]]; keys.say('heavy held: turns, then all of it comes down'); yield from slam(me, L, hit); yield from home(me, *X0)
    return ended(c, go(), 360)
def a_big(L):                                         # it does not fly: it stops the swing, so the swing comes from its other side, and harder
    X0 = (70, 58); c, me, ga = ready(L, *X0); hit = blow(me); f = Mob(c, 194, 60, True, dir='left'); f.way = lambda: (me.x + 58, 60); f.speed = 2.6
    def go():
        keys.say('a big one: it does not fly'); yield from me.stand(14); k = Wake(me, hit); yield from light(me); keys.say('it stops the swing: so it goes back round'); yield from light(me); keys.say('each time from the other side, and harder'); yield from light(me); k.on = False; yield from calm(me, 'right')
        f.way = lambda: (me.x + 44, 60); keys.say('heavy: her hands take hold, it is dragged'); yield from me.stand(8); ga.count = 2; yield from cast(me, 26, hit); f.held_ = False
        for i in range(8): f.x += (me.x + 40 - f.x) * .3; f.lean = -.25 * f.f * (1 - i / 8); yield
        f.lean = 0; f.hits = 99; keys.say('heavy held: down on its head'); yield from slam(me, 2, lambda q, v, way: q.hit(.4 * way[0], stun=12, size=1.3)); yield from home(me, *X0)
    return ended(c, go(), 330)
SCENES = dict(a=a, a_big=a_big); LEVELS = dict(a_big=(2,))
