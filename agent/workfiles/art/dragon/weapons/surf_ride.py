# surf_ride.py: chapter 7, surf.py: the furrow his claws tear, low fires a wave can eat, the wave he is on (On) and the wave he is in (On.inside). the free waves are fronts_fire.Wave as they were
from fronts_play import *
from surf_wave import wave as tide, back as stands
class Low:
    """a low fire on the ground (fronts_fire.lick), that a wave can eat: it bends to it, is drawn out thin and goes up its foot"""
    def __init__(s, c, x, y, seed=0, size=1., life=90, vx=0., wait=0): s.c, s.x, s.y, s.seed, s.size, s.life, s.vx, s.t0 = c, x, y, seed, size, life, vx, c.t + wait; s.by = None; s.k = 0; c.each.append(s.draw); getattr(c, 'lows', None) is None and setattr(c, 'lows', []); c.lows.append(s)
    def draw(s, sc, t):
        c, m = s.c, lambda i: noise2(s.seed, i, 8); k = (t - s.t0) / s.life + max(0, t - getattr(c, 'heal', 9999)) / 26
        if t < s.t0 or k >= 1: return
        s.x += s.vx; s.vx *= .86; z = s.size * min(1, (t - s.t0 + 2) / 5) * (1 - .3 * k); w = 1 if s.vx >= 0 else -1; n = noise2(s.seed, t // 4, 3); e = 0
        if s.by:
            s.k += 1; e = s.k / 7
            if e >= 1: s.t0 = -999; s.life = 1; return
            z *= 1 - .5 * e; w = 1 if s.by.x > s.x else -1
        (t - s.t0) % 3 == 0 and c.shine.ash(s.x, s.y, 8 * s.size, 3.4 * s.size, 0, 60); q = 26 * e; h = 1 + .6 * e
        S = [((0, 0, 3.6 * z), (3 * w * z + q * w * .4, -5 * z, 3.4 * z), ((-3 * w * z + q * w), (-12 - 7 * m(1) - 3 * n) * z * h, .5), 1.3), ((-5 * w * z, 0, 2.8 * z), (-8 * w * z, -2 * z, 2.2 * z), (-12 * w * z + q * w * 1.6, (-5 - 4 * m(3)) * z * h, .4), 1.05)] + (m(2) > .45) * [((5 * w * z, 1, 2.6 * z), (9 * w * z, -2 * z, 2 * z), ((9 + 3 * m(5)) * w * z + q * w, (-7 - 3 * m(4)) * z * h, .4), 1.1)]
        px = fire(S, t, s.seed, HOT[c.lv - 1], max(0, k * 2.4 - 1.4)); px and sc.put(Cell(px, True), s.x, s.y, shadow=False, z=1); k < .8 and c.shine.lamp(s.x, s.y, 13 * s.size * (1 - k * .5))
class Tear(Wave):
    """the wave as it was; the fires it leaves are Low, so the next can eat them"""
    def breaks(s, down=5, left=90, ahead=0, sides=False):
        c, w = s.c, s.way
        for i in range(down): s.bend = 1; s.fall = ((i + 1) / down) ** 1.5; s.v = 1.2 + 1.6 * s.fall; yield
        c.jolt = max(c.jolt, 2 + 2 * s.hard); s.gone = True; n = 2 + s.hard + (s.L > 9)
        for i in range(n): b = lerp(-s.L, s.L, (i + .5) / n) + 2 * noise2(i, 1, s.seed); j = noise2(i, 2, s.seed); Low(c, s.x + w * (4 + 16 * j - .9 * b), s.y + b, s.seed * 7 + i, (.75, 1.25, .9, 1.45, .7, 1.1)[(i + s.seed) % 6] * (.8 + .012 * s.high), fl(left * (.75 + .5 * noise2(i, 3, s.seed))), w * (1.2 + 2.2 * noise2(i, 7, s.seed)), i % 3)
        for i, d in enumerate(ahead if ahead else ()): c.go(throws(c, s.x + 14 * w, s.y - 1, s.x + d[0] * w, s.y + d[1], s.high * .8, 11 + 3 * i, s.seed + i, left + 8))
        if sides:
            for e in (-1, 1): q = Tear(c, s.x + 4 * w, s.y + 9 * e, max(6, int(s.L * .6)), s.high * .72, s.seed + 5 + e, w, 1.7, s.hard); q.vy = .95 * e; q.met = set(s.met); c.go(q.life(5, 7, 5, max(16, left - 14)))
        [c.burst('ember', s.x + 24 * w, s.y + b, 2, 6, 2.4, 0 if w > 0 else 180, 80, lift=1.6, life=18) for b in (-6, 5)]; yield
def throws(c, x, y, x2, y2, up, n, seed, left):
    t0 = c.t; at = lambda u: (lerp(x, x2, u), up * (1 - u) + 13 * math.sin(math.pi * u))
    def d(sc, t):
        u = (t - t0 + 1) / n
        if u >= 1: return
        X, h = at(u); S = [tuple((a - X, h - b, r) for (a, b), r in zip([at(max(0, u - q)) for q in (0, .14, .34)], (2.8, 2.4, .4))) + (1.3,)]; px = fire(S, t, seed, HOT[c.lv - 1], 0, .5); sc.flat(Cell({(a, 0): 'g' for a in range(-3, 4)}), X, lerp(y, y2, u)); px and sc.put(Cell(px, True), X, lerp(y, y2, u), lift=h, shadow=False, z=3)
    c.each.append(d); yield from wait(n); Low(c, x2, y2, seed + 30, .85 + .25 * noise2(seed, 1, 2), left, 1.2 if x2 > x else -1.2); c.burst('ember', x2, y2 + 1, 2, 4, 1.5, 270, 150, lift=1.2, life=12)
class Furrow:
    """claw lines in the turf, open from (x, y) to where the paw is: black earth, a lip of red, fire in the deep of it; it burns from its young end and closes from the old one"""
    def __init__(s, c, x, y, n=3, dy=0., seed=0): s.c, s.x, s.y, s.n, s.dy, s.seed, s.t0 = c, x, y, n, dy, seed, c.t; s.x2, s.y2 = x, y; s.on = True; c.each.append(s.draw)
    def to(s, x, y): s.x2, s.y2 = x, y; s.t1 = s.c.t
    def draw(s, sc, t):
        k = (t - s.t0) / 58 + max(0, t - getattr(s.c, 'heal', 9999)) / 20; far = math.hypot(s.x2 - s.x, s.y2 - s.y)
        if k >= 1 or far < 1.5: return
        G = {}; ux, uy = (s.x2 - s.x) / far, (s.y2 - s.y) / far
        for i in range(s.n):
            off = (i - (s.n - 1) / 2) * 3.6; a, b = far * .12 * noise2(i, 1, s.seed) + far * max(0, k - .45) * 1.7, far * (1 - .22 * noise2(i, 2, s.seed))
            for j in range(int(max(0, b - a) * 2)):
                d = a + j / 2; z = d / far; bow = .7 * math.sin(math.pi * z) * (i - 1); x, y = s.x + ux * d + off * uy * .8 + .5 * off * (1 - abs(uy)), s.y + uy * d + off * (.35 + .65 * abs(ux)) + bow; X, Y = fl(x), fl(y); hot = 1.15 * (1 - k * 2.2) - .45 * (1 - z) + .25 * noise2(X // 2, i, s.seed + t // 4)
                if noise2(X // 3, i, s.seed + 1) < 1.7 * k - .45: continue
                G[X, Y] = 'W' if hot > 1.2 else 's' if hot > .85 else 'o' if hot > .5 else 'r' if hot > .28 else 'k'
                G.setdefault((X, Y + 1), 'k' if k < .7 else 'w')
                if noise2(X // 2, i, s.seed) > .55 and k < .55: G.setdefault((X, Y - 1), 'w')
        sc.flat(Cell(G, True), 0, 0); k < .4 and s.c.shine.lamp(s.x2 - 6 * ux, s.y2, 13 * (1 - k))
def clods(c, x, y, way, n=8, hard=1.):              # what the claws throw up: earth, blades, a few sparks
    a = 0 if way > 0 else 180; c.burst('dirt', x, y, 2, n, 2.1 * hard, a, 90, lift=2.1 * hard, shape='chip', rest=20, glow=False); c.burst('turf', x, y, 2, fl(n * .8), 2.3 * hard, a, 110, lift=1.7 * hard, shape='leaf', rest=16, glow=False); c.burst('ember', x, y, 3, fl(n * .7), 2.6 * hard, a, 70, lift=1.6, life=16)
class On(Wave):
    """the wave he tore up and stays with. on: he lies on its back, claws in its crest. inside: it is long and low, closes round his flanks and streams off behind. he is drawn between its far and its near half"""
    def __init__(s, c, me, x, L, high, seed, inside=False):
        super().__init__(c, x, me.y, L, high, seed, me.f, 0); s.me, s.inside, s.dip, s.vd, s.slope, s.long, s.ate, s.gulp, s.held, s.want = me, inside, 0., 0., 0., 2.3 if inside else 1.45, 0, 0., [], high; s.push = True; s.ride = False
    def press(s, v): s.vd += v
    def draw(s, sc, t):
        if s.gone or s.rise <= .02: return
        c, w = s.c, s.way; s.vd += -.22 * (s.dip - (.12 if s.ride and not s.inside else 0)) - .3 * s.vd; s.dip = max(-.12, min(.45, s.dip + s.vd)); s.high += (s.want - s.high) * .18; s.gulp *= .84; H, L = s.high * (1 + .1 * s.gulp), s.L
        px, dep = tide(H, L, t, s.seed, s.rise, s.bend, s.fall, c.lv, s.slope, .5, s.long, s.dip, -.35); far, near = {}, {}
        m = lambda i, k=3: noise2(i, t // k, s.seed); g = lambda a: stands(H, min(.6, s.bend), a * H, s.long, s.dip, -.35) * (1 - .45 * s.fall); up = max(0., min(1, s.rise) * (1 - 1.4 * s.fall)); K = 1 if s.inside else 1.
        for q, v in px.items():
            u = dep.get(q, 0.); Z = (q[0] * w, q[1])
            if s.gulp > .25 and v in 'ro' and noise2(q[0] // 3, (q[1] - t * 2) // 4, 9) < s.gulp * .8: v = 's' if v == 'o' else 'o'
            
            h = -q[1] - L * .5 * u; x = q[0] - s.slope * L * u
            if x > (.26 + .16 * noise2(int(h) // 2, t // 4, s.seed)) * H and h > .36 * H * (1 - .6 * s.fall) and s.rise > .3: continue
            if x > (.28 + .5 * noise2(int((u + 1) * 5), t // 3, s.seed)) * H and h < .4 * H: continue
            if v == 'w' and h > .04 * H and x > -.2 * H: a = noise2(q[0] // 2, (q[1] + 2 * t) // 7, s.seed); v = 's' if a > .93 else 'o' if a > .66 else 'r' if a > .24 else 'w'      # its face: fire runs up it
            if s.inside and u < .1 and (h > (.74 + .2 * noise2(q[0] // 5, t // 4, 3)) * H or h > .3 * H and noise2((q[0] + 2 * t) // 7, (q[1] - q[0] // 5) // 2, s.seed) > .7): continue
            if v == 'r' and q[1] < -.22 * H and noise2(q[0] // 4, q[1] // 2, s.seed) > .3: v = 'o'
            (near if u < (.1 if s.inside else -.45) else far)[Z] = v
        e = L * .5
        def tongues_(T, e): return {(fl(x) * w, fl(y)): v for (x, y), v in fire([((a * H, -g(a) + 3 + e, r * H), ((a - .16) * H, -g(a) - .22 * h * H + e, r * .9 * H), ((a - .42 - .25 * m(i)) * H, -g(a) - (.5 + .5 * m(i + 9)) * h * H + e, .4), z) for i, (a, h, r, z) in enumerate(T)], t, s.seed, HOT[c.lv - 1], 0, 1.15, False).items()} if up > .3 else {}
        A = ((-3.2, .5, .1, 1.05), (-2.3, .85, .13, 1.15), (-1.5, .6, .1, 1.1), (-.5, .7, .12, 1.2), (.2, .55, .1, 1.3)); B = ((-2.9, .7, .12, 1.1), (-2.1, .5, .09, 1.05), (-1.45, .8, .11, 1.2), (-.75, .45, .09, 1.1), (-.1, .6, .1, 1.3), (.35, .35, .08, 1.3))
        if not s.inside: A = ((-1.75, .4, .09, 1.05), (-1.25, .75, .12, 1.15), (-.75, .95, .12, 1.2), (.12, .6, .1, 1.35), (.42, .35, .08, 1.3)); B = ((-1.5, .42, .08, 1.1), (-1.0, .3, .07, 1.05))
        e = L * .5; far = {**{q: v for q, v in tongues_(A, -e * .7).items()}, **far}; near = {**tongues_(B, e * .8), **near}
        def claws_(T): return {(fl(x) * w, fl(y)): v for (x, y), v in fire([((-.12 * H, -g(-.1) * .93 - u * e + 2, .17 * k * H), ((.42 + .1 * m(i)) * k * H, -(1.12 + .1 * m(i + 3, 5)) * g(0) * k - u * e, .12 * k * H), ((.8 + .3 * m(i + 6, 4)) * k * H * (.7 + .5 * s.bend + .5 * s.fall), -(.62 - .3 * m(i + 6, 4)) * (1 - s.fall) * g(0) * k - u * e, .4), 1.42) for i, (u, k) in enumerate(T)], t, s.seed, HOT[c.lv - 1], 0, .8, False).items()} if s.rise > .5 else {}      # the lip: hooked claws of fire, none like the next
        far = {**claws_(((.9, .8), (.35, 1.05)) if not s.inside else ((.95, 1.05), (.5, .8))), **far}; near = {**near, **claws_(((-.25, .9), (-.85, .68)) if not s.inside else ((-.4, .55), (-1., .68)))}
        for f in c.foes: f.big and not f.hidden and abs(f.x - s.x) < 60 and [parts(p, f, s, t) for p in (far, near)]
        o = {(a, b + 1): 'w' for a, b in near if (a, b + 1) not in near and b > -H * .3 and noise2(a, b, s.seed) > .3}; sc.put(Cell(far, True), s.x, s.y, shadow=False, z=-1.5); sc.put(Cell({**o, **near}, True), s.x, s.y, shadow=False, z=L - 1)
        if abs(s.x - s.mark) > 3: s.mark = s.x; [c.shine.ash(s.x + w * (-14 - 1.8 * b - 9 * noise2(b, int(s.x), 3)), s.y + b, 9, 3.2, 1) for b in range(-L + 2, L, 5)]
        [c.shine.lamp(s.x + w * 10, s.y + b, 16 + .6 * H) for b in (-L * .6, L * .6)]; s.inside and c.shine.lamp(s.x - 34 * w, s.y, 24)
        if t % 2 == 0: c.burst('ember', s.x - 8 * w, s.y + random.choice((-L, L)), 6 + H * .4 * random.random(), 2, 2.4, 180 if w > 0 else 0, 50, lift=1.4, life=16); c.burst('turf', s.x + 6 * w, s.y + random.choice((-L, L)), 2, 2, 1.9, 180 if w > 0 else 0, 120, lift=1.7, shape='leaf', rest=10, glow=False)
        for q in getattr(c, 'lows', ()):
            if q.by is None and t - q.t0 > 6 and q.t0 > 0 and s.ride and not s.inside and -14 < (q.x - s.x) * w < 24 and abs(q.y - s.y) < L + 7: q.by = s; s.ate += 1; s.gulp = 1.; s.want = min(s.top, s.want + 3.2); s.press(-.05)
        for f in c.foes:
            d = (f.x - s.x) * w
            if f.hidden or abs(f.y - s.y) > L + 6 or s.rise < .6: continue
            if s.inside and not f.big:
                if -30 < d < H * .8 and f not in s.met: s.met.add(f); e = 1 if f.y >= s.y else -1; f.vy = 1.6 * e; scald(c, f, w, s.me.level > 2, 3.4); f.vx, f.vy = .9 * w, 1.9 * e
            elif s.push and 0 < d < .62 * H + 6: f.x += w * (.62 * H + 6 - d) * .55; f.dir = 'left' if w > 0 else 'right'; f.steps += 1; f.stunned = 0; f.y += 0 if f.big else (s.y + 7 * ((s.held.index(f) if f in s.held else 0) % 3 - 1) - f.y) * .1; f in s.held or (s.held.append(f), spikes(c, f.x - 4 * w, f.y + 1, 7, .9, HOT[c.lv - 1], life=6), aflame(c, f, 50))
    top = 40.
    def seat(s):                                    # him on it: hind paws on its back, forepaws in its crest; the numbers of his pose follow its height
        me, H = s.me, s.high; b = min(.6, s.bend); g = lambda x: stands(H, b, x, s.long, s.dip, -.35); a = (me.x - s.x) * s.way; h, f = g(a - 11), g(a + 15); return h - 3, max(0, f - h)
    def lets(s, v0=.8, v1=2.4, down=6, left=26, sides=False):
        """nobody holds it any more: it falls forward on all it bore along, what is left are low fires"""
        c, w = s.c, s.way; s.ride = s.push = False; b0 = s.bend
        for i in range(down):
            k = (i + 1) / down; s.fall = k ** 1.6; s.bend = b0 + (.8 - b0) * k; s.v = lerp(v0, v1, k)
            if s.fall > .72: [(s.met.add(f), scald(c, f, w, True, 2.6)) for f in c.foes if not f.hidden and f not in s.met and (f in s.held or -14 < (f.x - s.x) * w < .95 * s.high) and abs(f.x - s.x) < 52 and abs(f.y - s.y) < s.L + 9]
            yield
        s.gone = True; g = Tear(c, s.x, s.y, s.L, s.high, s.seed, w, v1, True); g.rise = g.bend = 1.; g.met = set(s.met); yield from g.breaks(0, left, sides=sides)
