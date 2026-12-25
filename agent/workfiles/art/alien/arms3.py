# arms3.py: Red Arms, The Coal, on long legs (the user 2026-12-25: "lets grow his legs and put im only a bit up", never over a foe): the legs stand, step and are drawn here,
# the rest is arms.py's set b. three ideas for light held, all beside him: rake, stamp, hedge. <kind>_light, <kind>_fight; arms, heavy, dodge, big are shared
import moves, arms as base, keys
from arms import *
RISE = {1: 5, 2: 7, 3: 9}                            # px his trunk stands higher than on page 2
RING = {1: ((-26, -1), (26, -1), (-14, 7), (14, 7)), 2: ((-28, -1), (28, -1), (2, 12), (-16, 8), (17, 8)), 3: ((-28, -7), (28, -7), (0, -13), (27, 7), (-27, 7), (0, 13))}     # the hedge: where each leg stands as a post, so that no two cross on their way out or home
LEGS = {1: ((-10, -2), (9, -3), (-5, 2), (5, 3)), 2: ((-11, -2), (10, -3), (0, -3), (-6, 2), (6, 3)), 3: ((-13, -1), (12, -2), (-5, -4), (5, -4), (-7, 3), (7, 3))}
TONE = {1: ('rrw', 'rww', 3.3), 2: ('rrw', 'rww', 3.5), 3: ('rww', 'wwk', 3.9)}      # near legs, far legs, how thick at the hip
class Leg: pass
class Legs(Act):
    """long legs: each foot stands where it was set down till he has gone too far for it, then it goes over in a bow, no two neighbours at once. a leg with .put is led: (x, y, height) in the world"""
    def __init__(s, me):
        super().__init__(me.c, {}, me.x, me.y, 'right'); s.me, s.l = me, me.level; s.solid = False; s.A = []; s.ring = None; s.fire = 0
        for j, (ox, oy) in enumerate(LEGS[s.l]): a = Leg(); a.j, a.ox, a.oy, a.x, a.y, a.up, a.step, a.put, a.hot, a.lash, a.T = j, ox, oy, me.x + ox, me.y + oy, 0, 0, None, 0, -9, []; s.A.append(a)
        me.c.acts.append(s)
    def home(s, a):
        me = s.me
        if s.ring: x, y = RING[s.l][a.j]; return me.x + me.f * lerp(a.ox, x, s.ring), me.y + lerp(a.oy, y, s.ring)
        k = 1 if me.side_ == 'right' else .8; return me.x + me.f * a.ox * k, me.y + a.oy
    def tick(s):
        me = s.me; s.x, s.y = me.x, me.y; tall = me.tall > .5
        for a in s.A:
            a.T.append((a.x, a.y - a.up)); del a.T[:-4]; hx, hy = s.home(a)
            if a.put: x, y, u = a.put() if callable(a.put) else a.put; a.x, a.y, a.up, a.step = lerp(a.x, x, .7), lerp(a.y, y, .7), lerp(a.up, u, .8), 0; continue
            a.up = max(0, a.up - 4) if not a.step else a.up
            if not tall or math.dist((a.x, a.y), (hx, hy)) > 44: a.x, a.y, a.step, a.up = hx, hy, 0, 0; continue
            v = abs(me.vx) + abs(me.vy); lead = min(9, 5.5 * v); wx, wy = hx + (lead * me.vx / v if v > .1 else 0), hy + (lead * .6 * me.vy / v if v > .1 else 0); N = 6 if v < 2 else 4
            if a.step:
                a.step -= 1; q = 1 - a.step / N; q = min(1, max(0, q)); a.x, a.y, a.up = lerp(a.b[0], wx, EASE['both'](q)), lerp(a.b[1], wy, EASE['both'](q)), 6 * math.sin(q * math.pi)
                if not a.step: a.up = 0; v > .4 and s.c.burst('turf', a.x, a.y, 0, 1, .8, 180 if me.f > 0 else 0, 60, lift=.9, shape='leaf', rest=8, glow=False); v > .4 and scar(s.c, a.x, a.y + 1, s.l, 3, 26)
            elif math.dist((a.x, a.y * 1.6), (hx, hy * 1.6)) > (6 if v > .1 else 3) and not any(o.step > 2 for o in s.A if abs(o.j - a.j) in (1, len(s.A) - 1)) and (v > .1 or not any(o.step for o in s.A)): a.step = N; a.b = a.x, a.y
    def px(s, a):
        me = s.me; up = me.lift + me.hover; w = me.p; side = me.side_ == 'right'; t = s.c.t; tones = TONE[s.l]; near = a.y >= me.y; hipx = (a.ox * .36) * me.f if not s.ring else (a.x - me.x) * .12; r = hipx + me.f * 2 * w.lean, -8.5 + w.sink - up
        e = a.x - me.x, a.y - me.y - a.up; d = math.dist(r, e); out = 1 if e[0] >= r[0] else -1; slack = max(0, 24 + 2 * s.l - d) * .3; k = r[0] + (e[0] - r[0]) * .52 + out * (1.5 + slack), r[1] + (e[1] - r[1]) * .42 - (a.up * .5 + slack * .25 + (d > 30) * 5); f2 = e[0] - out * .6, e[1] - 4.5
        if s.ring and s.l < 3 and abs(e[0]) > 20 and a.up < 3: k, f2 = (lerp(k[0], r[0] + (e[0] - r[0]) * .7, s.ring), lerp(k[1], r[1] - 5, s.ring)), (e[0] - out * .3, e[1] - 5.5)      # the outer posts bow up and come down steep: they stand
        px = tentacle([r, k, f2, (e[0] + out * 1.8, e[1])], tones[2] * (.8 if s.ring and not near else 1), 2 if s.l < 3 else 2.2, tones[0 if near else 1], None, None, edge=False)
        if s.l == 2: way = curve([r, k, f2, e]); i = int(len(way) * .42); x, y = round(way[i][0]), round(way[i][1]); [px.__setitem__((x + out * q, y - q // 2), 'W') for q in range(2, 5)]      # a thorn of bone at the knee, as his arms have
        if s.l == 3 or a.hot: way = curve([r, k, f2, e]); n = len(way); m = .55 if a.hot else .8; [px.__setitem__((round(x), round(y)), 'r' if i < n * (m + .12) else 'o' if i < n * .93 else 's') for i, (x, y) in enumerate(way) if i > n * m]
        return ink({q: v for q, v in px.items() if q[1] <= (max(a.y, me.y) if a.put else a.y) - me.y + 1})
    def draw(s, sc):
        me, t = s.me, s.c.t
        if me.hidden or not me.legs_on: return
        for a in sorted(s.A, key=lambda a: a.y):
            z = (.62 if a.y >= me.y else .3) if me.side_ != 'up' else .3; dy = a.y - me.y if s.ring or a.put else 0; far = a.put and a.y < me.y - 4
            if abs(a.x - me.x) > 6: sc.flat(Cell({(p, q): 'g' for p in range(-4, 5) for q in range(-1, 2) if (p / 4.2) ** 2 + (q / 1.6) ** 2 <= 1}), a.x, a.y)
            sc.put(Cell(s.px(a), True), me.x, me.y, shadow=False, z=z)
            if a.lash > t - 3 and len(a.T) > 2: sc.put(Cell(streak([(x - a.x, y - a.y) for x, y in a.T] + [(0, -a.up)], 5 + s.l), True), a.x, a.y, shadow=False, z=.04)
            if a.hot: h = a.hot * (.85 if s.ring and a.y < me.y else 1) * (1 + .1 * math.sin(t * .8 + a.j)); sc.put(Cell(tongue(h, None, t, a.j * 2, 0), True), a.x, a.y, lift=a.up, shadow=False, z=.05 if not s.ring or a.y > me.y or abs(a.x - me.x) < 12 else me.y - a.y + .5)
def streak(T, w):                                    # a coal end on a hard way: white ahead, torn and dark at its tail
    way = curve(T); N = len(way); px = {}
    if math.dist(T[0], T[-1]) < 6: return px
    for i, (x, y) in enumerate(way):
        k = i / N; a, b = way[max(0, i - 2)], way[min(N - 1, i + 2)]; d = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; h = w / 2 * k ** .7; q = -h
        while q <= h:
            X, Y = round(x + ux * q), round(y + uy * q); m = 1 - k + abs(q) / w * .7; q += .5
            if soft(X, Y, 3) < k * 2.2: px[X, Y] = 'W' if m < .3 else 's' if m < .5 else 'o' if m < .78 else 'r'
    return edged(px)
class Tall(base.Him):
    tall = 1.0; legs = None; low = False
    def __init__(s, c, *a, **k): super().__init__(c, *a, **k); s.legs = Legs(s)
    legs_on = property(lambda s: 'skirt' not in s.p.hide)
    hover = property(lambda s: RISE[s.level] * s.tall if s.legs else 0, lambda s, v: None)
    def tick(s): s.tall += ((.35 if s.low else 1 if s.legs_on else 0) - s.tall) * (.5 if not s.legs_on else .3); super().tick()
    def live(s):
        p = super().live()
        if s.legs_on: p.hide = (*p.hide, 'skirt')
        return p
    def go_done(s): pass
STEP = P(sink=1, lean=.18, head=(1, 0), tilt=3, near=(-3, -9), far=(7, -12), hang=dict(collar=dict(turn=10)))
BACK = P(sink=0, lean=-.1, head=(-1, 0), tilt=-5, near=(2, -13), far=(6, -14), hang=dict(collar=dict(turn=-10)))
CALM = P(sink=1.5, lean=.02, near=(-6, -11), far=(9, -12), hang=dict(collar=dict(turn=12)))
def knock(c, o, w, side=0, v=2.8, up=2.7, size=.6):  # who is touched by a leg or its fire: struck on that frame, alight, thrown off him along the blow, comes down burning and comes on again
    o.light(1); v, up, side = (4.2, 3.1, 1.9 if side > 0 else -1.9) if o.doom else (v, up, side); splash(c, o.x - 5 * w, o.y, o.high + o.lift, 3, 0 if w > 0 else 180, size); v = min(v, max(.1, ((160 - o.x) if w > 0 else (o.x - 17)) / 12)); o.hit(v * w, side, up=0 if o.big else up, stun=26 if not o.big else 12); c.stop = max(c.stop, 1); o.struck = c.t
    o.way = None
HALF = dict(crab=13, collie=11, grazer=8, kite=6, ogre=15, cobra=13)      # half a foe's drawn width: what touches is what is seen
def half(o): return HALF[getattr(o, 'kind', 'crab')]
class Ember(Blaze):                                  # fire of an old line: up for a moment, then only the line glows
    def tick(s): s.t += 1; s.h = lerp(s.h, 0, .22) if s.t > 6 else s.h
def seam(c, a, b, life=34):                          # what a coal end leaves in the turf from a to b: a black scorch, now wide, now gone, with glow in its middle. never a ruled line
    px = {}; n = max(1, round(math.dist(a, b) * 1.5))
    for i in range(n + 1):
        x, y = lerp(a[0], b[0], i / n), lerp(a[1], b[1], i / n); w = 3.4 * soft(round(x), round(y), 11) - .3
        for p in range(-2, 3):
            for q in range(-2, 3):
                r = math.hypot(p, q * 1.5); g = noise2(round(x) + p, round(y) + q, 4)
                if r <= w: px.setdefault((round(x) + p - round(b[0]), round(y) + q - round(b[1])), 's' if r < .6 and g > .55 else 'o' if r < 1.1 and g > .4 else 'r' if g > .72 else 'w')
    mark(c, px, b[0], b[1], life, {'s': 'r', 'o': 'w', 'r': 'w', 'w': 'g'})
def gout(c, x, y, f, h, wide):                       # the turf goes up ahead of the foot, thrown forward, low: it lies behind who it throws
    t0 = c.t; S_ = [(i / 3 * wide, U(-2, 2), (1, .85, .66, .42)[i], U(0, 9)) for i in range(4)]; scar(c, x + f * wide * .5, y + 1, 3, 6, 34); c.lit(x + f * wide * .5, y, 17, 3, 's')
    def d(sc, t):
        k = t - t0
        if k < 9: H = h * (.6, 1, 1, .9, .74, .58, .42, .3, .2)[k]; [sc.put(Cell(tongue(max(2, H * m), None, t, s, f * H * m * .7), True), x + f * (2 + u + k * .8), y + v, shadow=False, z=-9) for u, v, m, s in S_ if k > u / 9]
    c.each.append(d); c.burst('turf', x + f * 4, y, 0, 3, 2, 0 if f > 0 else 180, 60, lift=2, shape='leaf', rest=14, glow=False)
class Held3:
    """light held on long legs. down(): the arm sets the fire down at his feet, it runs into them; up(): an arm takes it again. he is never over a foe: go_() stops him short of who stands ahead"""
    def __init__(s, coal): s.k, s.me, s.c, s.l, s.L, s.R = coal, coal.me, coal.c, coal.l, coal.me.legs, coal.R
    def down(s):
        me, R = s.me, s.R; keys.press('light'); j = s.k.j; R.aim(j, lambda: (me.x + 9 * me.f, 3), .3, .7); R.T[j % R.n].front = True; yield from me.play(Key(CALM, 6, how='both')); [setattr(a, 'hot', 0) for a in R.T]; s.c.lit(me.x, me.y, 20, 3, 's'); Blaze(s.c, me.x + 6 * me.f, me.y + 1, 9, 10, r=3); R.free(j)
        for i, a in enumerate(R.T): q = i / (R.n - 1); R.coil(i, h=lerp(98, 168, q), bend=26 - 40 * q, curl=(150, -170)[i % 2], L=(.95, .72, .6)[s.l - 1]); a.front = False      # his arms are out of the way, up behind him: what hits now are the legs
    def up(s):
        for a in s.L.A:
            if s.L.ring or abs(a.x - s.me.x) > 18: a.step = 6 + (3 * (a.j % 3) if s.L.ring else 0); a.b = a.x, a.y      # the one that struck last comes home at once
            a.put = None; a.hot = 0
        s.L.ring = None
        for o in s.foes(): o.way = None
        keys.let('light'); keys.stick(); s.R.free(); s.k.show(); yield from s.me.settle(5)
    def foes(s): return [o for o in s.c.foes if not (o.hidden or o.grip or o.gone)]
    def siege(s, f, keep):                           # they walk at him, one behind the other, to where his feet come down
        for i, o in enumerate(sorted((o for o in s.foes() if (o.x - s.me.x) * f > 0 and not o.big and not o.doom and o.stunned <= 0 and o.lift <= 0), key=lambda o: abs(o.x - s.me.x))): o.way = s.me.x + f * (keep + half(o) - 7 + 23 * i), s.me.y + (11 if any(b.big and not b.hidden for b in s.c.foes) else (3, -4)[s.c.foes.index(o) % 2]); o.speed = 2.2
    def go_(s, x, f, keep, most=3.2):
        me = s.me; lim = min([(o.x - me.x) * f - keep - half(o) + 8 for o in s.foes() if (o.x - me.x) * f > -6 and abs(o.y - me.y) < 14] + [99]); me.x += f * max(0, min((x - me.x) * f, lim, most)); me.calm = False
    def rake(s, dx):                                 # a leg goes out behind, sweeps past his side to the front, low through the grass: fire stands in its way
        me, c, L, l = s.me, s.c, s.L, s.l; f = 1 if dx > 0 else -1; me.dir = 'right' if f > 0 else 'left'; yield from s.down(); keys.stick(f); R = (25, 29, 33)[l - 1]; keep = R + 3; n = max(2, round(abs(dx) / 19)); near_, far_ = [a for a in L.A if a.oy > 0], [a for a in L.A if a.oy < 0]
        for i in range(n):
            pair = [(near_[i % len(near_)], 1), (far_[i % len(far_)], -1)]; pair = pair if l > 2 else pair[i % 2:i % 2 + 1]; x0 = me.x; met = set()
            for a, _ in pair: a.hot = 5 + l
            for q in range(15):
                k = (q + 1) / 15; g = 205 - 215 * EASE['both'](min(1, k * 1.12)); s.siege(f, keep); s.go_(x0 + dx / n * EASE['both'](k), f, keep); me.p = me.p.mix(STEP, .3); me.p.sink = 1.5 - 1.5 * math.sin(k * math.pi)
                for a, side in pair:
                    x, y = me.x + f * R * cosd(g), me.y + 1 + side * (3 + R * .40 * max(0, sind(g))); was = a.x, a.y + 1; a.put = (x, y, 0); l > 2 and 1 < q < 14 and seam(c, was, (lerp(a.x, x, .7), lerp(a.y, y, .7) + 1), 30 + 8 * l)
                    if q > 1 and k < .93 and (l < 3 or q % 2): (Blaze if l < 3 else Ember)(c, a.x, a.y, (6, 7.5, 9)[l - 1] * (.8 + .35 * (q % 2)), (13, 24, 34)[l - 1], r=2)
                    q > 1 and k < .93 and q % 3 == 0 and c.burst('turf', a.x, a.y, 1, 1, 1.2, 0 if f > 0 else 180, 70, lift=1.2, shape='leaf', rest=12, glow=False)
                    for o in s.foes():
                        if id(o) not in met and abs(o.x - a.x) < 2 + half(o) and abs(o.y - a.y) < 9 and 1 < q < 14 and o.lift < 5: met.add(id(o)); knock(c, o, f if (o.x - me.x) * f > -4 else -f, side * 1.3)
                yield
            for a, _ in pair: a.put = None; a.hot = 0
        yield from s.up()
    def stamp(s, dx):                                # a leg is lifted high, the coal at its end, hangs, and is set down hard ahead: the turf goes up before it and throws who stands there. then he draws himself up to it
        me, c, L, l = s.me, s.c, s.L, s.l; f = 1 if dx > 0 else -1; me.dir = 'right' if f > 0 else 'left'; yield from s.down(); keys.stick(f); R = (19, 21, 23)[l - 1]; keep = R + 9; n = max(2, round(abs(dx) / 19)); A = [a for a in L.A if a.ox > 0][::-1]
        for i in range(n):
            a = A[i % len(A)]; side = 1 if a.oy > 0 else -1; a.hot = 6 + 2 * l; x0 = me.x; X, Y = x0 + f * R, me.y + 2 + 2 * side; a.step = 0
            for q in range(8): k = EASE['out'](min(1, (q + 1) / 6)); s.siege(f, keep); a.put = (lerp(x0 + 9 * f, X + 1 * f, k), Y, 23 * k + (q > 5)); me.calm = False; me.p = me.p.mix(BACK, .3); yield
            a.put = (X, Y, 9); a.lash = c.t; me.p = me.p.mix(STEP, .6); yield
            a.put = (X, Y, 0); a.x, a.y, a.up = X, Y, 0; a.lash = c.t; me.p = me.p.mix(STEP, .8); c.stop = max(c.stop, 1); c.jolt = max(c.jolt, 2 + l // 2); c.thud(X, Y, .6); met = set()
            for m in range(l):                       # 2 and 3: the turf goes up on ahead, once, twice, each when the last has sunk
                def go(m=m):                         # it strikes as long as it stands, who walks into it too
                    x = X + f * (3 + 17 * m); wide = (13, 12, 11)[l - 1]; gout(c, x, Y, f, (13, 13, 14)[l - 1] * (1, 1, 1.15)[m], wide)
                    for _ in range(7): [(met.add(id(o)), knock(c, o, f, (-1.3, 1.3)[c.foes.index(o) % 2])) for o in s.foes() if id(o) not in met and -half(o) < (o.x - x) * f < wide + 5 + half(o) and abs(o.y - Y) < 12 and o.lift < 5]; yield
                g = after(4 * m, go()); next(g); c.go(g)
            yield; yield
            a.hot = 0
            for q in range(6): a.put = (X, Y, 0); s.go_(lerp(x0, x0 + dx / n, EASE['both']((q + 1) / 6)), f, keep - 4, 4.8); me.p = me.p.mix(STEP, .35); me.p.sink = 3 * (1 - q / 5); yield
            a.put = None
        yield from s.up()
    def hedge(s, dx, n=66):                          # he stands, the legs planted round him, each end a post of fire: who comes within reach is lashed off by the nearest, before he touches it. the stick walks the ring
        me, c, L, l = s.me, s.c, s.L, s.l; f = 1 if dx > 0 else -1; me.dir = 'right' if f > 0 else 'left'; yield from s.down(); L.ring = .2; edge = RING[l][1][0]
        for a in L.A: a.hot = 3
        x0 = me.x; busy = {}; was = {}
        for q in range(n):
            L.ring = lerp(L.ring, 1, .3); go = max(0, min(1, (q - n * .45) / (n * .5))); q == round(n * .45) and keys.stick(f); s.go_(x0 + dx * go, f, edge + 6, 1.6); me.p = me.p.mix(CALM, .2); me.p.sink = 1.5 + .8 * math.sin(q * .2)
            for o in s.foes():
                w = 1 if o.x > me.x else -1; v = abs(o.x - was.get(id(o), o.x)); was[id(o)] = o.x
                if o.stunned <= 0 and o.lift <= 0 and not o.big and not o.doom: o.way = me.x + w * edge, me.y + max(-8, min(12, o.y - me.y)); o.speed = 1.9
                if q < 3 or o.lift > 4 or c.t - getattr(o, 'struck', -99) < 14 or o in [b[0] for b in busy.values()] or abs(o.x - me.x) > edge + half(o) + 7 + 4 * v or abs(o.y - me.y) > 17: continue
                idle = sorted((a for a in L.A if a.j not in busy), key=lambda a: math.dist((me.x + me.f * RING[l][a.j][0], me.y + RING[l][a.j][1] * 2), (o.x, o.y)))
                if idle: busy[idle[0].j] = (o, 0)
            for a in L.A:
                a.hot = lerp(a.hot, 8 + 2 * l, .15); b = busy.get(a.j); hx, hy = L.home(a)
                if b:
                    o, k = b; busy[a.j] = o, k + 1; w = 1 if o.x > me.x else -1
                    if k < 2: a.put = (hx - 4 * w, hy, 8 + 4 * k)
                    elif k == 2: a.at = o.x - (half(o) - 3) * w, o.y + 1; a.put = (*a.at, o.high * .7); a.x, a.y, a.up = a.put; a.lash = c.t; knock(c, o, w, (-1.2, 1.2)[c.foes.index(o) % 2], 2.6)
                    elif k < 5: a.put = (a.at[0] + 5 * w, a.at[1], 7); a.lash = c.t if k < 4 else a.lash
                    else: a.put = (hx, hy, max(0, 9 - 3 * (k - 5)))
                    if k > 8: a.put = None; a.up = 0; del busy[a.j]; scar(c, a.x, a.y, 3, 4, 40)
                elif q % 9 == a.j: Blaze(c, a.x, a.y + 1, 5, 12, r=2)
            yield
        yield from s.up()
class Coal3(Coal):
    def feed(s, F_):                                 # his hands are up before the fire stands over him
        g = super().feed(F_); next(g); [setattr(a, 'rate', .8) for a in s.R.T]; yield; yield from g
    def vault(s, dx=0, dy=0, spot=None):             # the dodge: he folds, shoots off low past the fire he set down, the legs stay behind on the turf, are drawn long after him, and reach ahead to land. a foe on his way: round its front, never over it
        me, R, c, L = s.me, s.R, s.c, s.me.legs; keys.tap('dodge'); keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); me.solid = False; me.calm = False
        if dx: me.dir = 'right' if dx > 0 else 'left'
        was = me.dir; me.dir = me.dir if dx else 'up' if dy < 0 else 'down'; x0, y0 = me.x, me.y; sd = 1 if dx > 0 else -1; side = bool(dx); mx, my = (x0 + spot, y0 + 1) if spot else (x0 + dx * .5, y0 + dy * .5 + 3 * side); G = lambda x, y: (lambda: (x, me.y - y))
        block = [o for o in c.foes if not o.hidden and side and -6 < (o.x - x0) * sd < abs(dx) + 20 and abs(o.y - y0) < 13]; bow = 25 if block else -6; me.low = True; R.aim(s.j, G(mx, my), .3, .8); yield from me.play(Key(P(sink=3, lean=.2 * side, head=(1, 1)), 2, how='both'), Key(P(sink=6, lean=.34 * side, head=(2, 2)), 1, how='both')); [setattr(a, 'hot', 0) for a in R.T]; Blaze(c, mx, my, 11 + 3 * s.size, 24, r=5)
        n = 14; met = set(); me.tame = R.clean = s.l > 2; F0 = {a.j: (a.x, a.y) for a in L.A}; rest = [j for j in range(R.n) if j != s.j % R.n]
        for i, j in enumerate(rest): R.coil(j, h=176 - 8 * i, bend=-14 + 9 * i, curl=(34, -34)[i % 2], L=.8); R.T[j].front = False; R.T[j].visto = 1 if i < 2 else .5
        for i in range(n):
            t = (i + 1) / n; e = EASE['both'](t) if block else EASE['both'](t) * .4 + EASE['out'](t) * .6; b = math.sin(math.pi * t); me.x, me.y = x0 + dx * e + (0 if side else 10 * b), y0 + dy * e + (bow * b ** .55 if side else 0); me.lift = 2.5 * b; me.p = P(sink=5 - 3 * t ** 3, lean=(.62 * (1 - t ** 3) + .05) * side, head=(2 * side, 2 - 2 * t ** 3), hang=dict(collar=dict(turn=5)))
            for m, a in enumerate(L.A):
                hold, (fx, fy) = 2 + 2 * (m % 3), F0[a.j]; land = i >= n - 5 + m % 2
                if i <= hold: a.put = (fx, fy, 0)
                elif land: a.put = (x0 + dx + me.f * a.ox * (1 if side else .8) + 3 * sd * side, y0 + dy + a.oy, max(0, 3 * (n - 2 - i)))
                else: q = 13 + 6 * (m % 3); a.put = (me.x - sd * q, me.y + a.oy * 1.5, 3 + 2 * math.sin(i * .8 + m)) if side else (me.x + a.ox * .9, me.y - (1 if dy > 0 else -1) * q * .6, 2)
                if i == hold + 1: c.burst('turf', fx, fy, 0, 2, 1.4, 180 if sd > 0 else 0, 70, lift=1.6, shape='leaf', rest=12, glow=False)
            if i == n - 4: me.low = False; R.aim(s.j, G(mx, my - 4), .25, .8)
            for o in c.foes:
                if id(o) not in met and not (o.hidden or o.grip) and abs(o.x - mx) < 9 + o.w * .5 and abs(o.y - my) < 10 and i > 1: met.add(id(o)); o.light(); o.hit(0, stun=20 if not o.big else 6); splash(c, o.x, o.y + 1, 7, 3, -90, .8)
            yield
        if met and s.l > 1: s.size = min(3, s.size + 1)
        if s.l > 2:
            blast(c, mx, my, .75)
            for o in near(c, mx, my, 26, 13): touched(c, o, 3, 3.2 * (1 if o.x > me.x else -1), 2.6)
        me.low = me.tame = R.clean = False; me.lift = 0; me.x, me.y = x0 + dx, y0 + dy; me.solid = True; [setattr(a, 'put', None) for a in L.A]; s.show(); keys.stick(); me.dir = was; [setattr(a, 'visto', 1) for a in R.T]; R.free(rate=.22); yield from me.play(Key(P(sink=4, lean=-.08 * side), 2), Key(me.rest, 5, how='both'))
cosd, sind = (lambda a: math.cos(math.radians(a))), (lambda a: math.sin(math.radians(a)))
SAY = dict(rake=('held: his legs draw the fire past his side', 'held: the lines he draws burn on', 'held: a line on both sides at once'), stamp=('held: each step a burst ahead', 'held: the burst runs on, once', 'held: the burst runs on, twice'), hedge=('held: four burning posts round him', 'held: five posts. the stick walks them', 'held: six posts. the stick walks them'))
# who comes, when (frames after the legs are lit), from where: x, y, kind
COME = dict(rake=((0, 178, 72, 'grazer'), (16, 184, 64, 'kite')), stamp=((4, 178, 70, 'grazer'), (24, 184, 69, 'kite')), hedge=((0, 172, 69, 'grazer'), (8, -10, 71, 'crab'), (16, 186, 68, 'kite'), (22, -14, 69, 'grazer')))
def light(kind, level):
    X0 = 84 if kind == 'hedge' else 54; c, me = stage_(level, X0, 68); s = Coal3(me); f1 = new(c, 176, 68, 'crab', (X0 + 32 + 3 * level, 68), 3.6)
    def go():
        yield from me.stand(12); keys.say('light: it lights the foe, comes back bigger'); yield from s.light(f1); yield from me.stand(2); f2 = None
        if level == 3: f2 = new(c, -14, 71, 'collie', (me.x - 38, 69), 3.2)
        yield from s.light(f1, 1); keys.say('coal, flame, blaze: arm to arm')
        if level == 2: f2 = new(c, -14, 71, 'collie', (me.x - 36, 70), 3.4); yield from s.light(f2, 1); me.dir = 'right'
        if level == 3: me.dir = 'right'; f1.x = min(f1.x, me.x + 48); keys.say('the blaze: to both sides at once'); yield from s.twin(f1, f2)
        f1.doom = True; f1.to(me.x + 34, 69, 1.6); keys.say(SAY[kind][level - 1])
        if f2 and kind != 'hedge': f2.way = None; f2.quake = 10; c.go(after(5, once(lambda: f2.wreck(1.3, way=-.6))))
        elif f2: f2.doom = True
        for wait_, x, y, k in COME[kind][:2 if kind != 'hedge' else 1 + level]: c.go(after(wait_, once(lambda x=x, y=y, k=k: new(c, x, y, k, (X0 + (60 if x > 80 else -40), y), 2.6))))
        yield from getattr(Held3(s), kind)(20 if kind == 'hedge' else 58); keys.say(); burn_out(c); yield from me.stand(4); yield from back_to(me, X0, 5); yield from me.stand(6)
    return film(c, go())
def fight(kind, level):
    c, me = stage_(level, 70, 70); s = Coal3(me); f1 = new(c, 170, 70, 'crab', (108, 70), 3.4); B = new(c, 240, 68, 'ogre', (144, 69), 2)
    def go():
        yield from me.stand(2); keys.say('light: a flame on it, a bigger one back'); yield from s.light(f1); keys.say('heavy: it skips on into the big one'); yield from s.throw(); f2 = new(c, -14, 73, 'collie', (me.x - 34, 72), 2.4); f1.hit(1.2, up=1.6); f1.doom = True; me.dir = 'left'; keys.say('light on the hound'); B.to(me.x + 40, 69, 2.2); yield from s.light(f2, 1); me.dir = 'right'
        keys.say('the club: over his own fire'); c.go(strikes(B, me, 46, 8)); yield from me.stand(2); f2.to(10, v=1.4); yield from s.vault(-30); B.light(); me.dir = 'right'; keys.say(SAY[kind][level - 1]); g = new(c, 186, 84, 'grazer', (100, 82), 4.5); yield from getattr(Held3(s), kind)(28, *((36,) if kind == 'hedge' else ())); g.hidden or g.wreck(1.8, way=.9)
        B.last = 1; B.way = None; B.held_ = True; keys.say('held heavy: all fires come, one burst'); yield from s.feed([f for f in (f2, B) if f.burn and not f.hidden]); burn_out(c); yield from back_to(me, 70, 2)
    return film(c, go())
def tall(fn):
    def f(level):
        was = base.Him, base.Coal, base.SETS['b']; base.Him, base.Coal, base.SETS['b'] = Tall, Coal3, Coal3
        try: return fn(level)
        finally: base.Him, base.Coal, base.SETS['b'] = was
    return f
KINDS = ('rake', 'stamp', 'hedge')
SCENES = {**{n: tall(base.SCENES[o]) for n, o in dict(arms='arms', heavy='b_heavy', dodge='b_dodge', big='b_big').items()}, **{f'{k}_light': tall(lambda l, k=k: light(k, l)) for k in KINDS}, **{f'{k}_fight': tall(lambda l, k=k: fight(k, l)) for k in KINDS}}
LEVELS = dict(big=(2,), **{f'{k}_fight': (3,) for k in KINDS})
