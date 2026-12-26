# mane_glass.py: set c of chapter mane. the mane set: long points of black glass out of neck and shoulder, all to the front; and the mane thrown, one thick hanging weight
from magma_look import *
class Points:
    """black glass, thin, long, unlike, all ahead; light at their roots. grow 0..1 out of the melt; cold 0 red hot .. 1 black; broken: the numbers of those that are off"""
    #      along the neck 0 shoulder .. 1 nape, off its middle (px, up is minus), angle (0 ahead, up is plus), length, width, behind his head
    SET = {1: ((.95, -6, 17, 25, 2.5, 1), (.25, 9, -5, 29, 2.6, 0), (.7, -6, 33, 17, 2.1, 1), (.05, 12, -20, 18, 2.2, 0)),
           2: ((.95, -7, 15, 33, 2.9, 1), (.25, 10, -4, 38, 3.1, 0), (.7, -6, 29, 25, 2.6, 1), (.1, 12, -16, 28, 2.7, 0), (.45, -6, 44, 15, 2.2, 1), (.0, 14, -31, 15, 2.1, 0)),
           3: ((.95, -8, 13, 40, 3.1, 1), (.25, 10, -3, 46, 3.3, 0), (.75, -7, 24, 33, 2.9, 1), (.1, 13, -13, 36, 3., 0), (.5, -6, 37, 23, 2.6, 1), (.0, 15, -26, 23, 2.5, 0), (.2, -6, 51, 14, 2.2, 1), (-.1, 16, -40, 13, 2., 0))}
    def __init__(s, me): s.me, s.grow, s.cold, s.broken, s.bend, s.shown = me, 0., 0., set(), 0., 1.; me.under.append(lambda m: s.px(1)); me.over.append(lambda m: s.px(0))
    def lines(s):                                   # i, root, end, width
        p = s.me.p; T = p.trunk[-1]; H = p.neck[-1]; N = p.neck[1]
        for i, (u, off, ang, long, w, back) in enumerate(s.SET[s.me.level]):
            x, y = (lerp(T[0], N[0], u * 2), lerp(T[1], N[1], u * 2)) if u < .5 else (lerp(N[0], H[0], u * 2 - 1), lerp(N[1], H[1], u * 2 - 1)); y += off; a = math.radians(ang + s.bend); l = long * min(1, s.grow * (1.25 - .05 * (i % 4))); yield i, (x, y), (x + math.cos(a) * l, min(-1, y - math.sin(a) * l)), w * (.5 + .5 * min(1, s.grow)), back
    def px(s, back):
        g = {}
        if s.grow <= .02 or s.me.dir not in ('right', 'left') or s.me.p is None or not hasattr(s.me.p, 'trunk'): return g
        for i, (x0, y0), (x1, y1), w, b in s.lines():
            if b != back: continue
            l = math.dist((x0, y0), (x1, y1)); stub = i in s.broken; l_ = min(l, 4 + i % 3) if stub else l; ux, uy = (x1 - x0) / max(.1, l), (y1 - y0) / max(.1, l); q = {}; kink = .5 * (noise2(i, 3) - .5)
            for a in range(fl(min(x0, x1)) - 5, fl(max(x0, x1)) + 6):
                for e in range(fl(min(y0, y1)) - 5, fl(max(y0, y1)) + 6):
                    u, v = (a - x0) * ux + (e - y0) * uy, -(a - x0) * uy + (e - y0) * ux; k = u / max(1, l)
                    if u < -2 or u > l_: continue
                    h = w * (1 - k) ** .75 * (1.1 - .35 * (abs(k - .42) < .1)) + (.15 if k < .93 else 0); v += kink * u * .08
                    if not -h * .8 <= v <= h * .8 and not (abs(v) < .55): continue
                    hot = max(1 - s.cold, 0) * 1.05 + max(0, 1 - u / (3 + .7 * s.me.level)) * .85 - k * .35 + .25 * noise2(a // 2, e // 2, i); q[a, e] = 's' if hot > .95 else 'o' if hot > .7 else 'r' if hot > .45 else 'w' if hot > .32 else ('W' if .42 < k < .56 and i % 3 != 2 and l > 14 else 'b' if k > .2 else 'n') if v < -h * .15 and h > .8 or (v < 0 and h > 1.1) else 'k'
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
class Shard:
    def __init__(s, c, me, a, b, w, way, up, seed=1): f = me.f; s.c, s.f, s.l, s.w = c, f, math.dist(a, b) * .72, w; s.x, s.y, s.up = me.x + f * lerp(a[0], b[0], .6), me.y, max(2, me.m['lift'] - lerp(a[1], b[1], .6)); s.ang = math.degrees(math.atan2(a[1] - b[1], b[0] - a[0])); s.vx, s.vu = f * way * 2.4, up; s.t = 0; s.va = (noise2(fl(a[0] * 7), fl(w * 10)) - .7) * 9; s.down = None; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.down is not None and t - s.down > 40: return
        if s.down is None:
            s.x += s.vx; s.up += s.vu; s.vu -= .3; s.ang += s.va
            if s.up <= 1: s.down = t; s.up = 0; s.ang = max(-70, min(-28, -45 + s.va * 3)); s.c.burst('steel', s.x, s.y, 1, 3, 1.4, lift=1.2, shape='shard', rest=14, life=14)
        a = math.radians(s.ang); g = {}; age = 0 if s.down is None else t - s.down
        for i in range(fl(s.l * 2)):
            k = i / (s.l * 2); h = s.w * (1 - k) ** .8 * min(1, .4 + k * 5); r = (k - .5) * s.l
            for j in range(-3, 4):
                if abs(j) <= h * .8: x, y = math.cos(a) * r - math.sin(a) * j, -math.sin(a) * r - math.cos(a) * j; g[fl(x), fl(y)] = 'b' if j > 0 and k > .25 else 'W' if j > 0 and .4 < k < .6 else 'k'
        if age: base = fl(s.l * .35); g = {(x, y - base): v for (x, y), v in g.items() if y - base <= 0 and noise2(x, y, 3) > (age - 24) / 16}
        s.c.sc.put(Cell(ink(g) if not age else g, True), s.x if s.f > 0 else s.x, s.y, lift=s.up, shadow=False, z=2 if not age else 0)
class Weight:
    """the hot mane thrown: one heavy wet body, straight ahead out of his neck, no bow. reach px; its front is the thickest, it hangs in runs to the ground, its back tears. out n frames, then it lies"""
    def __init__(s, c, me, reach=55, high=17, r=6., n=3, hold=4, seed=1, land=None): s.c, s.me, s.reach, s.high, s.r, s.n, s.hold, s.seed, s.t0, s.land, s.done = c, me, reach, high, r, n, hold, seed, c.t, land, False; s.f = me.f; s.spray = Spray(c, 2.4, seed=seed); rnd = random.Random(seed); s.runs = [(rnd.uniform(.25, 1.02), rnd.uniform(.35, 1.1), rnd.uniform(.5, 1.)) for _ in range((5, 7, 9)[me.level - 1])]; c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0; me, f, r = s.me, s.f, s.r * min(1, .62 + .13 * (t - s.t0))
        if a > s.n + s.hold + 7: return
        k = min(1, (a + 1.4) / s.n) ** .7; fall = max(0, min(1, (a - s.n - 1) / 4)) ** 1.6; tear = max(0, (a - s.n - s.hold) / 7); T = me.p.trunk[-1]; N = me.p.neck[1]; x0, y0 = me.x + f * (N[0] - 1), me.y + N[1] + 9 - me.m['lift']; x1 = me.x + f * (12 + s.reach * k); y1 = me.y - s.high * (1 - fall) - 1.5; Q = []
        for v, w, e, h in ((-.5, .55, .55, .6), (.05, 1., 1., 1.), (.55, .6, .8, .85)):          # three thick strands that ran together
            C = []
            for j in range(7): u = j / 6; sag = (3.5 + 5 * fall) * math.sin(u * math.pi) * (1 - fall * .5); th = r * w * lerp(.62, 1.15, u ** 1.4) * (1 - .8 * tear * (1 - u) * 1.3); X_ = lerp(x0, lerp(x0, x1, e), u); C.append((X_, lerp(y0, y1, u ** (1.1 - .3 * fall)) + sag + v * r * (1 + .5 * u) + 1.2 * math.sin(u * 9 + v * 5 + a * .5), max(.5, th)))
            Q += [B(*p, .62 + .38 * (i / 5), *q) for i, (p, q) in enumerate(zip(C, C[1:])) if not (tear > .25 and i in (1, 3)) and not (tear > .6 and i < 4)]
        hx, hy = x1, y1; Q += [B(hx - f * r * .3, hy, r * 1.35 * (1 - .4 * tear), 1.05, hx + f * r * .5, hy + r * .3, r * .95 * (1 - .4 * tear))]
        for u, l, m in s.runs:                      # runs that hang from it
            x = lerp(x0, x1, u); y = lerp(y0, y1, u) + r * .6; y2 = min(me.y + 1, y + (me.y - y) * l * min(1, a / 3)); y2 > y + 2 and Q.extend([B(x, y, 2.1 * m, .8, x - f * (y2 - y) * .25 * (1 - fall), y2, .55), B(x - f * (y2 - y) * .25 * (1 - fall), y2, 1.15 * m, .95)])
        X, Y = grid(Q, 5); D, H = union(Q, X, Y, 1.5); D = D - 2.2 * (nz(X * .24 + s.seed, Y * .3) - .45) * (D < 3); U, V = ways(Q, X, Y, 1., (f, 0)); on = D > 0; d, q = depth(on, 1, 9); L = streaks(X, Y, U, V, t, s.seed, 9, .5, (.4, .5)); z = .5 * np.minimum(q, d / 2.6) + 1.15 * (L - .5) + 1.1 * H - .84 - .3 * tear
        g = np.where(z > .72, 's', np.where(z > .36, 'o', np.where(z > .14, 'r', np.where(z > .02, 'w', 'k')))); crust = on & (nz(X * .2 + s.seed * 3, Y * .3 + 5) > .54) & (d > .8) & (d < r * .95); g = np.where(crust, np.where(L > .6, 'w', 'k'), g); rim = on & (~shift(on, 0, 1) | ~shift(on, 0, -1) | ~shift(on, 1, 0) | ~shift(on, -1, 0)); g = np.where(rim, np.where(z > .62, 'r', 'k'), g); g = np.where(on, g, ' ')
        b = fl(me.y); sc.flat(Cell({(x, dy): 'g' for x in range(fl(min(x0, x1)), fl(max(x0, x1)) + 1) for dy in range(-2, 3) if noise2(x // 4, dy, 2) > .3}), 0, b); sc.put(Cell({(x, y - b): v for (x, y), v in cells(g, X, Y).items()}, True), 0, b, shadow=False, z=.3); [glow(sc, lerp(x0, x1, u), me.y, 13, 1, s.seed, s.c) for u in (.35, .7, 1.)]
        if fall >= 1 and not s.done: s.done = True; s.spray.crown(x1, me.y, 8, 1.8, r * .34, up=1.2); s.land and s.land(x1, me.y)
