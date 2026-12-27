# mane_glass.py: set c of chapter mane. the mane set: long points of black glass out of neck and shoulder, all to the front; and the mane thrown, one thick hanging weight
from magma_look import *
class Points:
    """black glass, thin, long, unlike, all ahead; light at their roots. grow 0..1 out of the melt; cold 0 red hot .. 1 black; broken: the numbers of those that are off"""
    #      along the neck 0 shoulder .. 1 nape, off its middle (px, up is minus), angle (0 ahead, up is plus), length, width, behind his head. over his brow and under his jaw, the face is free between them
    SET = {1: ((.3, -4, 11, 37, 2.6, 0), (.3, 7, -3, 38, 2.8, 0), (.05, 9, -14, 24, 2.3, 0)),
           2: ((.3, -4, 10, 47, 3., 0), (.3, 7, -2, 47, 3.2, 0), (.0, -5, 21, 34, 2.7, 1), (.05, 9, -11, 35, 2.9, 0), (-.1, 11, -24, 21, 2.4, 0)),
           3: ((.3, -5, 9, 56, 3.3, 0), (.3, 7, -1, 56, 3.4, 0), (.05, -6, 18, 45, 3., 1), (.05, 9, -8, 45, 3.1, 0), (-.1, 11, -19, 31, 2.6, 0), (-.15, -6, 29, 30, 2.6, 1), (-.4, -6, 42, 19, 2.4, 1))}
    def __init__(s, me): s.me, s.grow, s.cold, s.broken, s.bend, s.back = me, 0., 0., set(), 0., 0.; s.was = []; me.under.append(lambda m: s.px(1)); me.over.append(lambda m: s.px(0))
    def lines(s):                                   # i, root, end, width
        p = s.me.p; T = p.trunk[-1]; H = p.neck[-1]; N = p.neck[1]
        S = s.SET[s.me.level]; z = s.back
        for i, (u, off, ang, long, w, back) in enumerate(S):
            if z: u, off, ang, long = lerp(u, .35 + .5 * i / len(S), z), lerp(off, -5, z), lerp(ang, 108 + 14 * ((i * 2) % len(S)) * 5 / len(S), z), lerp(long, 17 + 9 * (i * 2 % 3), min(1, z * 1.3))     # back along neck and shoulders, tips up and behind
            x, y = (lerp(T[0], N[0], u * 2), lerp(T[1], N[1], u * 2)) if u < .5 else (lerp(N[0], H[0], u * 2 - 1), lerp(N[1], H[1], u * 2 - 1)); y += off; a = math.radians(ang + s.bend); l = long * min(1, s.grow * (1.25 - .05 * (i % 4))); yield i, (x, y), (x + math.cos(a) * l, min(-1, y - math.sin(a) * l)), w * (.5 + .5 * min(1, s.grow)), back
    def px(s, back):
        g = {}
        if s.grow <= .02 or s.me.dir not in ('right', 'left') or s.me.p is None or not hasattr(s.me.p, 'trunk'): return g
        for i, (x0, y0), (x1, y1), w, b in s.lines():
            if b != back: continue
            l = math.dist((x0, y0), (x1, y1)); stub = i in s.broken; l_ = min(l, 4 + i % 3 + (14 + 3 * i % 7) * s.back) if stub else l; ux, uy = (x1 - x0) / max(.1, l), (y1 - y0) / max(.1, l); q = {}; kink = .5 * (noise2(i, 3) - .5)
            for a in range(fl(min(x0, x1)) - 5, fl(max(x0, x1)) + 6):
                for e in range(fl(min(y0, y1)) - 5, fl(max(y0, y1)) + 6):
                    u, v = (a - x0) * ux + (e - y0) * uy, -(a - x0) * uy + (e - y0) * ux; k = u / max(1, l)
                    if u < -2 or u > l_: continue
                    h = w * (1 - k) ** .75 * min(1, .55 + u * .09) * (1.1 - .35 * (abs(k - .42) < .1)) + (.15 if k < .93 else 0); v += kink * u * .08
                    if not -h * .8 <= v <= h * .8 and not (abs(v) < .55): continue
                    hot = max(1 - s.cold, 0) * 1.05 + max(0, 1 - u / (4 + .6 * s.me.level)) * .72 - k * .35 + .25 * noise2(a // 2, e // 2, i); q[a, e] = 's' if hot > .95 else 'o' if hot > .7 else 'r' if hot > .45 else 'w' if hot > .32 else ('W' if .42 < k < .56 and i % 3 != 2 and l > 14 else 'b' if k > .2 else 'n') if v < -h * .15 and h > .8 or (v < 0 and h > 1.1) else 'k'
            for c in list(q):                       # its edge
                for d in ((0, 1), (0, -1)):
                    if (c[0] + d[0], c[1] + d[1]) not in q and s.cold < .5 and q[c] in 'so': q[c] = 'o' if q[c] == 's' else 'r'
            for (a, e) in list(q):
                for d in ((0, 1), (0, -1), (1, 0)): c = (a + d[0], e + d[1]); c not in q and c not in g and g.__setitem__(c, 'k')
            g.update(q)
        if not back: face = s.me.hair.face() if s.me.hair and hasattr(s.me.hair, 'face') else set(); g = {c: v for c, v in g.items() if c not in face}
        return g
    def snap(s, c, i, way=1.6, up=1.6):             # one is off: it flies on, turning, sticks in the grass
        L = {q[0]: q for q in s.lines()}
        if i in s.broken or i not in L: return
        _, a, b, w, _ = L[i]; s.broken.add(i); Shard(c, s.me, a, b, w, way, up)
class Swept:                                        # the way the ends of the points came over his head: thin bowed streaks, thick at the front, torn behind, gone in the hit stop too (it counts pictures, not ticks)
    def __init__(s, c, me, P): s.c, s.me, s.P, s.W, s.on, s.n = c, me, P, [], True, 0; c.each.append(s.draw)
    def draw(s, sc, t):
        me = s.me; s.n += 1
        if s.on: s.W.append((s.n, [((me.x + me.f * a[0], me.y + a[1] - me.m['lift']), (me.x + me.f * b[0], me.y + b[1] - me.m['lift'])) for i, a, b, w, _ in s.P.lines() if i not in s.P.broken or i % 3 == 0]))
        s.W = [w for w in s.W if s.n - w[0] < 4]; g = {}
        for (na, A), (nb, B_) in zip(s.W, s.W[1:]):
            age = s.n - nb
            for i, ((a, b), (d, e)) in enumerate(zip(A, B_)):
                if i % 2: continue
                r0, r1 = math.dist(a, b), math.dist(d, e); q0, q1 = math.atan2(b[1] - a[1], b[0] - a[0]), math.atan2(e[1] - d[1], e[0] - d[0]); turn = (q1 - q0 + math.pi) % math.tau - math.pi; n = max(1, fl(abs(turn) * max(r0, r1) * 1.5))
                for j in range(n):
                    k = j / n
                    if k < .3 + .25 * age + .12 * (i % 3): continue
                    q = q0 + turn * k; r = lerp(r0, r1, k); x0, y0 = lerp(a[0], d[0], k), lerp(a[1], d[1], k)
                    for m in range(1 + fl(3.4 * k * (1 - .3 * age))): x, y = fl(x0 + math.cos(q) * (r - m)), fl(y0 + math.sin(q) * (r - m)); g[x, y - fl(me.y)] = 'b' if m == 0 and k > .75 else 'n' if m < 2 else 'k'
        g = {p: v for p, v in g.items() if p[1] < 0}; g and sc.put(Cell(g, True), 0, fl(me.y), shadow=False, z=.1)
class Crack:                                        # where the neck came down: the ground splits ahead of him, glows, goes black, closes
    def __init__(s, c, x, y, f, long, L, life=44):
        r = random.Random(L + 3); s.c, s.t0, s.life = c, c.t, life; s.K = []
        def run(x, y, a, l, w, u0, deep):
            n = fl(l / 5); u = u0
            for i in range(n):
                q = a + r.uniform(-.75, .75); X, Y = x + f * math.cos(q) * 5, y + math.sin(q) * 3; s.K.append((x, y, X, Y, w * (1 - i / n) + 1., u)); x, y = X, Y; u += 1
                if deep and i in (1, 3, 5, 7): run(x, y, a + (1 if i % 4 == 1 else -1) * r.uniform(.6, 1.), l * r.uniform(.2, .38), w * .6, u, False)
        run(x, y, 0, long, 2., 0, True); c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0; g = {}
        if a > s.life: return
        for x, y, X, Y, w, u in s.K:
            k = a * 3 - u
            if k < 0: continue
            w *= min(1, .4 + k * .3) * min(1, (s.life - a) / 16)
            for i in range(9):
                px, py = lerp(x, X, i / 8), lerp(y, Y, i / 8)
                for d in range(-3, 4):
                    if abs(d) <= w + .8: q = (fl(px), fl(py + d)); v = ('s' if a < 3 and k < 9 else 'o' if a < 8 else 'r' if a < 18 else 'w') if abs(d) <= w - 1.3 else 'k' if abs(d) <= w else 'g'; g[q] = min(g.get(q, 'g'), v, key='sorwkg'.index)
        sc.flat(Cell(g), 0, 0); a < 16 and s.K and glow(sc, s.K[0][0], s.K[0][1], 12, 1 - a / 18, 2, s.c)
class Shard:
    def __init__(s, c, me, a, b, w, way, up, seed=1): f = me.f; s.c, s.f, s.l, s.w = c, f, math.dist(a, b) * .72, w; s.x, s.y, s.up = me.x + f * lerp(a[0], b[0], .6), me.y, max(2, me.m['lift'] - lerp(a[1], b[1], .6)); s.ang = math.degrees(math.atan2(a[1] - b[1], b[0] - a[0])); s.vx, s.vu = f * way * 2.4, up; s.t = 0; s.va = (noise2(fl(a[0] * 7), fl(w * 10)) - .7) * 9; s.down = None; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.down is not None and t - s.down > 40: return
        if s.down is None:
            s.x += s.vx; s.up += s.vu; s.vu -= .3; s.ang += s.va
            if s.up <= 1: s.down = t; s.c.until = max(getattr(s.c, 'until', 0), t + 42); s.up = 0; s.ang = max(-70, min(-28, -45 + s.va * 3)); s.c.burst('steel', s.x, s.y, 1, 3, 1.4, lift=1.2, shape='shard', rest=14, life=14)
        a = math.radians(s.ang); g = {}; age = 0 if s.down is None else t - s.down
        for i in range(fl(s.l * 2)):
            k = i / (s.l * 2); h = s.w * (1 - k) ** .8 * min(1, .4 + k * 5); r = (k - .5) * s.l
            for j in range(-3, 4):
                if abs(j) <= h * .8: x, y = math.cos(a) * r - math.sin(a) * j, -math.sin(a) * r - math.cos(a) * j; g[fl(x), fl(y)] = 'b' if j > 0 and k > .25 else 'W' if j > 0 and .4 < k < .6 else 'k'
        if age: base = fl(s.l * .35); g = {(x, y - base): v for (x, y), v in g.items() if y - base <= 0 and noise2(x, y, 3) > (age - 24) / 16}
        s.c.sc.put(Cell(ink(g) if not age else g, True), s.x if s.f > 0 else s.x, s.y, lift=s.up, shadow=False, z=2 if not age else 0)
class Splinters:
    """what fell from the hot mane and set in the grass: flat angular blades that point the way it fell, gold first, then black glass with a lit side, then they crumble"""
    def __init__(s, c, x, y, f=1, n=6, size=1., seed=1, life=46): r = random.Random(seed); s.c, s.x, s.y, s.t0, s.life, s.seed = c, x, y, c.t, life, seed; s.K = sorted(((r.uniform(-7, 3) * size * f, r.uniform(-2.5, 3), math.radians((i - (n - 1) / 2) * 62 / n + r.uniform(-6, 6)), r.uniform(8, 15) * size, r.uniform(1.6, 2.6)) for i in range(n)), key=lambda k: k[1]); s.f = f; c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0
        if a > s.life: return
        g = {}
        for i, (dx, dy, q, l, w) in enumerate(s.K):
            l *= min(1, (a + 2) / 4); hot = 1 - (a - 2 - i % 3 * 3) / 20
            for j in range(fl(l * 2)):
                k = j / (l * 2); x, y = dx + s.f * math.cos(q) * k * l, dy + math.sin(q) * k * l * .55; h = w * (1 - k) * min(1, .5 + k * 4)
                for e in range(-3, 3):
                    if abs(e + .5) > h: continue
                    z = hot - .5 * k + .3 * noise2(fl(x), e, i); g[fl(x), fl(y) + e] = 's' if z > .72 else 'o' if z > .5 else 'r' if z > .3 else 'w' if z > .2 else 'b' if e < 0 and h > 1 else 'k'
        g = {p: v for p, v in ink(g).items() if noise2(*p, 4) > (a - s.life + 16) / 16}; sc.put(Cell(g, True), fl(s.x), fl(s.y), shadow=False, z=-200); a < 14 and glow(sc, s.x, s.y, 12, 1 - a / 16, s.seed, s.c)
class Weight:
    """the hot mane thrown: one heavy wet body, straight ahead out of his neck, no bow. reach px; its front is the thickest, it hangs in runs to the ground, its back tears. out n frames, then it lies"""
    def __init__(s, c, me, reach=55, high=17, r=6., n=3, hold=4, seed=1, land=None, over=False): s.over = over; s.c, s.me, s.reach, s.high, s.r, s.n, s.hold, s.seed, s.t0, s.land, s.done = c, me, reach, high, r, n, hold, seed, c.t, land, False; s.f = me.f; s.spray = Spray(c, 2.4, seed=seed); rnd = random.Random(seed); s.runs = [(rnd.uniform(.25, 1.02), rnd.uniform(.35, 1.1), rnd.uniform(.5, 1.)) for _ in range((5, 7, 9)[me.level - 1])]; c.each.append(s.draw)
    #    crest ahead, high, tip ahead, high: it is over his head when it is first seen, its ends already hang before his brow
    WAY = ((9, 47, 27, 27), (24, 31, 46, 15), (32, 20, 53, 5), (34, 7, 58, 0))
    def curtain(s, a, tear):                        # from above: all of the mane, three wide lobes side by side, a wave that breaks: falling forward on every frame
        cx, ch, tx, th = s.WAY[max(0, min(3, a))]; me, f = s.me, s.f; N = me.p.neck[1]; q = min(1, max(0, a) / 3); Q = []; g = me.y; k = s.reach / 46
        for i, (dx, dz, up, w) in enumerate(((3, -9, 8, 4.6), (-4, -1, 0, 5.8), (-1, 7, -7, 4.6))):
            z = dz * (.35 + .65 * q); R_ = (me.x + f * (N[0] - 13 + i * 9), g + N[1] + 3 + i * 2 - me.m['lift']); E = (me.x + f * (tx + dx - 7 * (1 - q) * i) * k, g - th - up * 1.1 * (1 - q) + z * q - 1); C = (me.x + f * (cx + (i - 1) * 3 * (1 - q)) * k, g - ch - up * (1 - q) + z * q); M = (2 * C[0] - (R_[0] + E[0]) / 2, 2 * C[1] - (R_[1] + E[1]) / 2)
            P = [((1 - u) ** 2 * R_[0] + 2 * u * (1 - u) * M[0] + u * u * E[0], (1 - u) ** 2 * R_[1] + 2 * u * (1 - u) * M[1] + u * u * E[1], w * v * (1 - .5 * q * (u > .3)) * (1 - .65 * tear)) for u, v in ((0, .9), (.2, 1.), (.4, 1.05), (.6, 1.), (.8, .84), (.93, .66), (1, .36))]
            Q += [B(*b, .62 + .07 * j, *c) for j, (b, c) in enumerate(zip(P, P[1:])) if j >= fl(tear * 4.6 + .3 * i * (tear > .1))]
        return Q
    def draw(s, sc, t):
        a = t - s.t0; me, f, r = s.me, s.f, s.r * min(1, .62 + .13 * (t - s.t0))
        if a > s.n + s.hold + 7: return
        k = min(1, (a + 1.4) / s.n) ** .7; fall = max(0, min(1, (a - s.n - 1) / 4)) ** 1.6; tear = max(0, (a - s.n - s.hold) / 7); s.over and (k := min(1, .3 + .24 * a), fall := min(1, (a + .3) / 3.2) ** 1.7); N = me.p.neck[1]; x0, y0 = me.x + f * (N[0] - 3), me.y + N[1] + 5 - me.m['lift']; x1 = me.x + f * (12 + s.reach * k); y1 = me.y - s.high * (1 - fall) - 1.5; Q = []; far = abs(x1 - x0); at = lambda u: (lerp(x0, x1, u), lerp(y0, y1, u) + (3 + 3 * fall) * math.sin(u * 2.6)); swing = math.sin(a * .8) * (1 - fall); at_ = lambda q: lerp(y0, y1, .42 + .58 * q) + (3 + 3 * fall) * np.sin((.42 + .58 * q) * 2.6)
        if s.over: Q += s.curtain(a, tear)
        C = [] if s.over else [(*at(u), r * w * (1 - .75 * tear)) for u, w in ((0, 1.35), (.16, 1.3), (.32, 1.05), (.46, .8 - .5 * fall))]          # broad where it leaves the neck, then it parts
        Q += [B(*p, .66, *q) for p, q in zip(C, C[1:])]
        for e, v, w, hang in () if s.over else ((1., -.75, .62, 11), (.72, .75, .74, 9), (.86, .1, .42, 13)):       # lobes, unlike long: each goes out, its end too heavy for it, hangs over
            P = [(lerp(x0, x1, u), at(u)[1] + v * r * (.5 + 1.1 * u) * (1 + .1 * fall) + (1 - fall) * hang * max(0, (u / e - .55) / .45) ** 2 * .55, r * w * z * (1 - .55 * tear) * (1 - .3 * fall * (u > .4))) for u, z in ((.3 * e + .08, 1.1), (.62 * e, .8), (.86 * e, .72), (e, .95))]
            Q += [B(*p, .7 + .1 * j, *q) for j, (p, q) in enumerate(zip(P, P[1:])) if not (tear > .3 and j == 0) and not (tear > .6 and j == 1)]; x, y, z = P[-1]; y2 = min(me.y + 1, y + hang * (1 - fall) * min(1, a / 2)); y2 > y + 2 and Q.append(B(x, y, z * .92, 1.05, x - f * (3 + swing), y2, z * .3))
        for u, l, m in () if s.over else s.runs:                      # runs that hang from it
            u *= .7; x, y = at(u); y += r * .6; y2 = min(me.y + 1, y + (me.y - y) * l * min(1, a / 3)); y2 > y + 2 and Q.extend([B(x, y, 2.1 * m, .8, x - f * (y2 - y) * .25 * (1 - fall), y2, .55), B(x - f * (y2 - y) * .25 * (1 - fall), y2, 1.15 * m, .95)])
        X, Y = grid(Q, 5); D, H = union(Q, X, Y, .6); D = D - 2.2 * (nz(X * .24 + s.seed, Y * .3) - .45) * (D < 3); uu = np.clip(((X - x0) / (x1 - x0 or 1) - .42) / .58, 0, 1); D = D - (20 + 14 * fall) * (0 if s.over else 1) * uu * np.clip(nz(X * .045 + s.seed * 2 + a * .05, (Y - lerp(y0, y1, uu)) * .27 + s.seed) - .42, 0, 1); D = D if s.over else D - 9 * sum(np.clip(1.5 - np.abs(Y - at_(uu) - q * r * (.35 + .75 * uu) - 1.6 * np.sin(X * .16 + q * 9)), 0, 1) for q in (-.42, .5)) * (uu > .04) * (nz(X * .13 + s.seed, Y * 0 + 7) > .3); U, V = ways(Q, X, Y, 1., (f, 0)); on = D > 0; d, q = depth(on, 1, 9); L = streaks(X, Y, U, V, t, s.seed, 9, .5, (.4, .5)); z = .5 * np.minimum(q, d / 2.6) + 1.15 * (L - .5) + 1.1 * H - .7 - .3 * tear
        g = np.where(z > .72, 's', np.where(z > .36, 'o', np.where(z > .14, 'r', np.where(z > .02, 'w', 'k')))); crust = on & (nz(X * .2 + s.seed * 3, Y * .3 + 5) > .6) & (d > .8) & (d < r * .95); g = np.where(crust, np.where(L > .6, 'w', 'k'), g); rim = on & (~shift(on, 0, 1) | ~shift(on, 0, -1) | ~shift(on, 1, 0) | ~shift(on, -1, 0)); g = np.where(rim, np.where(z > .62, 'r', 'k'), g); g = np.where(on, g, ' ')
        b = fl(me.y); sc.flat(Cell({(x, dy): 'g' for x in range(fl(min(x0, x1)), fl(max(x0, x1)) + 1) for dy in range(-2, 3) if noise2(x // 4, dy, 2) > .3}), 0, b); sc.put(Cell({(x, y - b): v for (x, y), v in cells(g, X, Y).items()}, True), 0, b, shadow=False, z=.3); [glow(sc, lerp(x0, x1, u), me.y, 13, 1, s.seed, s.c) for u in (.35, .7, 1.)]
        if fall >= 1 and not s.done: s.done = True; s.spray.crown(x1, me.y, 8, 1.8, r * .34, up=1.2); s.land and s.land(x1, me.y)
