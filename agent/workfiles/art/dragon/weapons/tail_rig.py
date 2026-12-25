# tail_rig.py: the dragon's tail as a chain of links on a glowing cord, led in the round (azimuth, height), its links late one after another; its smear, its marks in the turf, the crack
# az: degrees seen from above, 0 to the right, 90 toward us; el: degrees up. a pose: rel (180 behind him, 90 our side, 0 ahead) el, kaz kel: what is added to the last link, st: how far the links are pulled apart
from arena import *
import back
DEEP = .6
SPEC = {1: dict(n=5, l=4.1, r=(3.0, 3.1, 1.8, 2.7, 1.5)), 2: dict(n=6, l=4.4, r=(3.3, 3.1, 2.8, 2.5, 2.2, 1.8)), 3: dict(n=7, l=4.4, r=(3.6, 3.3, 3.0, 2.7, 2.4, 2.1, 1.8))}
HOT = {1: 'suw', 2: 'sor', 3: 'Wso'}; CORD = {1: 'u', 2: 'o', 3: 's'}
REST = {1: (180, -42, 0, 78, 1), 2: (180, -50, 0, 96, 1.04), 3: (180, -46, 0, 118, 1)}
class Tail:
    """me: whose it is (None: it lies free at root). to(pose, n, how, lag): every link sets out lag frames after the one before. rest(): follows him softly. pin: (x, y, h, weight) where the end has to be. lit: links that glow from the end. n_: links it has now"""
    def __init__(s, c, me=None, lv=None, root=None, n=None):
        s.c, s.me, s.lv = c, me, lv or me.level; P = SPEC[s.lv]; s.N = P['n']; s.n_ = n or s.N; s.l = P['l']; s.root_ = root; s.P = [[*s.goal(i)] for i in range(s.N)]; s.tw = None; s.pin = None; s.lit = 0; s.high = 0; s.fork = 0.; s.rat = 0.; s.slow = 0; s.trace = []; s.smearing = False; s.old = None; s.x = s.y = 0; s.hidden = False; s.flash = 0; s.jaw = False; s.burn = 0; s.drag = False; s.wave = 0; s.arch = 0.; s.arch_to = 0.; s.over = True; s.bow = 0.; s.coil = 0.; s.tight = 0.; s.R = None
        c.acts.append(s)
        if me: me.tail = s; me.shapes.append(s._hide); me.under.append(lambda m: s.paint(0)); me.over.append(lambda m: s.paint(1))
    def _hide(s, o, m, me):
        if me.dir == 'up': back.TAIL[me.level][:] = [(0, -9 + i * .2, .4) for i in range(5)]; return
        x, y, _ = o['tail'][0]; o['tail'] = [(x + i * .2, y, 1.) for i in range(5)] if me.dir != 'down' else [(0, y, .6)] * 5
    def world(s, rel): f = s.me.dir if s.me else 'right'; return rel if f == 'right' else 180 - rel if f == 'left' else rel + (90 if f == 'down' else -90)
    def goal(s, i):
        u = i / max(1, s.N - 1); d = s.me.dir if s.me else 'right'; t = s.me.i if s.me else s.c.t; w = math.sin(t * math.tau / 48 - u * 2.2) * 9 * u; a, e, ka, ke, st = REST[s.lv]
        if d == 'down': return 8 + 4 * u, -30 + 75 * u + w, 1.
        if d == 'up': return 100 - 85 * u + w, -46 + 60 * u, 1.
        h = getattr(s, 'high', 0)
        if h: e, ke = (0, -4, 14, 34)[h], (0, 92, 96, 88)[h]; w *= .6
        return s.world(a), e + ke * u + w, (1, 1.05, 1.12, 1.2)[h]
    def to(s, pose, n, how='both', lag=.6, world=False):
        rel, el, kaz, kel, st = pose; o = []; m = -1 if s.me and s.me.dir == 'left' and not world else 1
        for i in range(s.N): u = i / (s.N - 1); o.append(((rel if world else s.world(rel)) + m * kaz * u, el + kel * u, st))
        for i in range(s.N if not world else 0):        # the nearer way round, unless it is told in the world
            while o[i][0] - s.P[i][0] > 181: o[i] = (o[i][0] - 360, *o[i][1:])
            while o[i][0] - s.P[i][0] < -181: o[i] = (o[i][0] + 360, *o[i][1:])
        s.tw = ([list(p) for p in s.P], o, s.c.t, n, how, lag)
    def rest(s): s.tw = None; s.pin = None; s.arch_to = 0.; s.bow = 0.
    def tick(s):
        s.old = s.now if hasattr(s, 'now') else (s.nodes(), [list(p) for p in s.P], s.base()); s.flash -= 1; s.arch = lerp(s.arch, s.arch_to, .45)
        if s.tw:
            a, b, t0, n, how, lag = s.tw
            for i in range(s.N): q = EASE[how](max(0, min(1, (s.c.t - t0 + 1 - lag * i) / n))); s.P[i] = [lerp(v, w, q) for v, w in zip(a[i], b[i])]
        elif not (s.pin and len(s.pin) <= 4):     # held to a place it stays as it was thrown
            for i in range(s.N):
                g = s.goal(i); k = .34 - .16 * i / s.N; d = (g[0] - s.P[i][0] + 180) % 360 - 180; d = d - math.copysign(360, d) if abs(d) > 60 and math.sin(math.radians(s.P[i][0] + d / 2)) > .3 else d; s.P[i] = [s.P[i][0] + d * k, lerp(s.P[i][1], g[1], k), lerp(s.P[i][2], g[2], k)]
        if s.pin and len(s.pin) > 4: s.pin = (*s.pin[:3], s.pin[3] * s.pin[4], s.pin[4])
        s.now = (s.nodes(), [list(p) for p in s.P], s.base())
        if s.smearing: s._trace()
        if s.drag or s.burn:
            x, y, h = s.nodes()[-1]
            if s.drag and h < 5 and abs(x - s.old[0][-1][0]) > .4: mark(s.c, [(x + a, y + b) for a in (0, 1) for b in (0, 1)], 'glow' if s.lv == 3 else 'cut', 40); s.lv == 3 and s.c.t % 2 == 0 and s.c.burst('ember', x, y, 1, 2, 1.1, lift=1, life=11, streak=2)
    def base(s):
        if not s.me: x, y, h = s.root_() if callable(s.root_) else s.root_; return x, y, h
        me = s.me; K = red.AGE[me.level]; hip = me.m['hip']; up = me.m['lift']
        if s.jaw: x, y, h = me.at('jaws'); return x, y + 1, h
        if me.dir == 'down': return me.x + 4 * K[0], me.y - 6, 7 * K[1] + up
        if me.dir == 'up': return me.x + me.m['rump'], me.y + 2, 9 * K[1] + up
        return me.x + me.f * (-10 + hip[0]) * K[0], me.y, (11 - hip[1]) * K[1] + up
    def nodes(s, P=None, base=None, n=None):
        x, y, h = base or s.base(); o = [(x, y, h)]; n = n or s.n_; front = s.me and s.me.dir == 'down' and not s.jaw      # seen from the front it is behind him, never between his legs
        for a, e, st in (P or s.P)[:n]:
            a, e = math.radians(a), math.radians(e); l = s.l * st; v = math.sin(a); v = -abs(v) if front else v; h = max(1.4, h + math.sin(e) * l); x += math.cos(e) * math.cos(a) * l; y += math.cos(e) * v * l * DEEP; o.append((x, y, h))
        if s.pin and len(o) > 1:
            q = s.pin; d = [q[j] - o[-1][j] for j in range(3)]; o = [tuple(v + d[j] * q[3] * (i / (len(o) - 1)) ** 1.25 for j, v in enumerate(p)) for i, p in enumerate(o)]
        if abs(s.arch) > .3 and len(o) > 1: o = [(x, y, h + s.arch * math.sin(math.pi * (i / (len(o) - 1)) ** .8)) for i, (x, y, h) in enumerate(o)]
        if s.bow and len(o) > 1: o = [(x, y + s.bow * math.sin(math.pi * (i / (len(o) - 1)) ** .8), h) for i, (x, y, h) in enumerate(o)]      # low, out to our side and round his feet
        return o
    @property
    def tip(s): return s.nodes()[-1]
    # smear: what the outer half went over between the frames
    def smear_on(s): s.smearing = True
    def smear_off(s): s.smearing = False
    def _trace(s):
        a, P0, b0 = s.old; b = s.nodes(); b1 = s.base(); far = math.dist(a[-1], b[-1]); k = max(1, min(90, math.ceil(far / .8))) if len(a) == len(b) and far < 130 else 0; X, Y = b1[0], b1[1]
        for j in range(k):
            u = (j + 1) / k
            if s.pin:                                   # thrown to a place: round the root, not straight through him
                q = []
                for (x0, y0, h0), (x1, y1, h1) in zip(a, b):
                    lo = lambda x, y, h: (math.atan2((y - Y) / DEEP, x - X), math.hypot(x - X, (y - Y) / DEEP), h); A, B = lo(x0, y0, h0), lo(x1, y1, h1); d = (B[0] - A[0] + math.pi) % math.tau - math.pi
                    if s.over: q.append((lerp(x0, x1, u), lerp(y0, y1, u), lerp(h0, h1, u) + 4 * u * (1 - u) * .3 * abs(x1 - x0)))
                    else: an, r = A[0] + d * u, lerp(A[1], B[1], u); q.append((X + math.cos(an) * r, Y + math.sin(an) * r * DEEP, lerp(h0, h1, u)))
            else: q = s.nodes([[lerp(v, w, u) for v, w in zip(p, r)] for p, r in zip(P0, s.P)], tuple(lerp(v, w, u) for v, w in zip(b0, b1)))
            s.trace.append((s.c.t - 1 + u, q))
    def smear_(s, sc, t):
        """each link of the outer half drags strands of its own, 5 to 8 px thick at the link, torn at their old end; between link and link the grass is seen"""
        n = (2.4, 2.8, 3.2)[s.lv - 1] if s.smearing else 1.1; s.trace = [q for q in s.trace if t - q[0] <= n]
        if not s.trace: return
        px = {}; me = s.me or s; X0, Y0 = round(me.x), round(me.y); m = len(s.trace[-1][1]); g0 = max(1, m // 3); seed = s.lv * 7
        for i in range(g0, m):
            out = (i - g0 + 1) / (m - g0); way = [Q[i] for _, Q in s.trace if len(Q) == m][::-1]; way = [(x, y - h) for x, y, h in way]; L = (8 + 20 * out ** 1.6) * (.8, 1, 1.1)[s.lv - 1]; r0 = (1.2 + 1.9 * out) * (.85, 1, 1.1)[s.lv - 1]; far = 0
            for (x0, y0), (x1, y1) in zip(way, way[1:]):
                d = math.dist((x0, y0), (x1, y1)); far += d
                if far > L: break
                if d < .05: continue
                e = far / L; ux, uy = -(y1 - y0) / d, (x1 - x0) / d; r = r0 * (1 - e) ** .55; v = -r0
                while v <= r0:
                    if abs(v) <= r and noise2(math.floor(v * 1.1 + 9), i, seed) > (e - .3) * 1.25 and soft(v * 4 + i * 11, far * .7, seed) > (e - .45) * 1.1:
                        X, Y = math.floor(x0 + ux * v + .5) - X0, math.floor(y0 + uy * v + .5) - Y0; k = 0 if e < .34 and out > .7 and abs(v) < r * .6 else 1 if e < .5 + .2 * (v < 0) else 2
                        if (X, Y) not in px or px[X, Y] > k: px[X, Y] = k
                    v += .5
        me_ = s.me and getattr(s.me, 'seen', None); up = round(s.me.m['lift']) if s.me else 0
        if me_: px = {q: k for q, k in px.items() if (q[0], q[1] + up) not in me_}
        for piece in list(red.islands(px)):
            if len(piece) < 4: [px.pop(q) for q in piece]
        if not px: return
        o = {q: HOT[s.lv][k] for q, k in px.items()}; [o.__setitem__((x, y + 1), 'k') for (x, y), k in px.items() if k < 2 and (x, y + 1) not in px]; sc.put(Cell(o, True), X0, Y0, shadow=False, z=-1)
    # looks
    def layer(s, i, N):                             # 1: before him
        if not s.me: return 1
        d = s.me.dir; m = (N[i][1] + N[i + 1][1]) / 2 - s.me.y
        if s.jaw: return m > -1
        if d == 'up': return 1
        if d == 'down': return 0
        x = (N[i + 1][0] - s.me.x) * s.me.f; return m > 1.8 or (i > 0 and x > -9 and m > -3)
    def paint(s, which):
        if s.hidden: return {}
        if s.coil: return s.coiled(which)
        N = s.nodes(); f, X0, Y0 = (s.me.f, s.me.x, s.me.y) if s.me else (1, s.x, s.y); up0 = s.me.m['lift'] if s.me else 0
        V = [((x - X0) * f, y - Y0 - h + round(up0)) for x, y, h in N]; keep = red.K[:]; red.K[:] = [1, 1, 1]; px = {}; R = s.R or SPEC[s.lv]['r']; n = len(V) - 1; lay = red.lay
        for i in range(n):
            if s.layer(i, N) != which: continue
            a, b = V[i], V[i + 1]
            if math.dist(a, b) > s.l * .5: lit = i >= n - s.lit; lay(px, red.mass([(*a, .9), (*b, .9)], ('Ws' if lit else {1: 'uw', 2: 'or', 3: 'so'}[s.lv]) + 'w', (.2, -2), 6))
        order = [i for i in range(n) if s.layer(i, N) == which]; order.sort(key=lambda i: N[i][1])
        for i in order[::-1] if which == 0 or (s.me and s.me.dir == 'up') else order: s.link(px, i, V, R, n)
        s.seams(px, V, R, n, order)
        if not s.me:                                # where it was torn off it glows, ragged
            a, b = V[0], V[1]; d = math.dist(a, b) or .1; ux, uy = (a[0] - b[0]) / d, (a[1] - b[1]) / d; hot = s.c.t // 2
            for j in range(-3, 4):
                m = 1 + 2.4 * noise2(j, hot, s.lv)
                for i in range(round(m) + 1): q = math.floor(a[0] + ux * (i + .5) - uy * j * .8 + .5), math.floor(a[1] + uy * (i + .5) + ux * j * .8 + .5); abs(j) * .8 <= R[0] and px.__setitem__(q, 'W' if i == 0 and abs(j) < 2 else 's' if i < 2 and abs(j) < 3 else 'o')
        red.K[:] = keep
        if s.flash > 0: px = {q: {'r': 'o', 'w': 'r', 'u': 's', 'o': 's'}.get(v, v) for q, v in px.items()}      # it is hot through, never a white tail
        return px
    def seams(s, px, V, R, n, order):               # the light between the links, over all of them: it runs down the tail
        if s.lv == 1: return
        for i in order:
            if i == 0: continue
            a, b = V[i], V[i + 1]; d = math.dist(a, b) or .1; ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; z = (s.c.t // 3 - i) % 9; g = 'W' if z < 2 or i >= n - s.lit else 's' if z < 5 else 'o'; g = g if s.me else 'o' if z < 3 else 'w'; r = R[i] * (.75 if s.lv == 3 else .4)
            for j in range(-6, 7):
                v = j / 6 * r; X, Y = math.floor(a[0] - uy * v + .5), math.floor(a[1] + ux * v + .5)
                if (X, Y) in px: px[X, Y] = g if s.lv == 3 else 'o' if g != 'W' else 's'
    def coiled(s, which):                           # held: once round his legs, low before his feet, the end free and up behind him; coil 0 to 1 draws it on, tight 0 to 1 draws it close; lit joints from the tip inward
        K = red.AGE[s.lv]; me = s.me; bx, by, bh = s.base(); on = min(1, s.coil); z = s.tight; rx, ry = lerp(25, 18.5, z) * K[0], lerp(8.5, 6.5, z); t = s.c.t; up0 = round(me.m['lift']); n = s.N + 2; shiver = math.sin(t * 2.3) * (.4 + 1.3 * z)
        def at(u):                                  # u: 0 his root, .25 behind him, .5 before his forepaws, .75 our side, 1 behind him again
            a = u * math.tau; c_ = -math.cos(a); h = lerp(bh, 1.4, min(1, max(0, u) / .3)) if u < .3 else 1.4; return -2 + c_ * rx, math.sin(a) * -ry + 1.6 * c_ - h
        U = [lerp(.02 + .3 * j / n, .02 + .1 * j if j < 3 else lerp(.47, .99, (j - 3) / (n - 3)), on) for j in range(n + 1)]; V = [at(u) for u in U]; Y = [1 if u > .49 else -1 for u in U]
        for j, (a, b) in ((n - 1, (2, 5)), (n, (4 + shiver, 14))): V[j] = V[j][0] - a * on, V[j][1] - b * on
        T_ = SPEC[s.lv]['r']; R = [T_[min(len(T_) - 1, max(0, i - 2))] * .95 for i in range(n)]; keep = red.K[:]; red.K[:] = [1, 1, 1]; px = {}
        V = [(x, y + up0) for x, y in V]; mine = [i for i in range(n) if (Y[i + 1] > 0) == bool(which)]
        for i in mine: red.lay(px, red.mass([(*V[i], .9), (*V[i + 1], .9)], {1: 'uw', 2: 'or', 3: 'so'}[s.lv] + 'w', (.2, -2), 6)) if math.dist(V[i], V[i + 1]) > s.l * .5 and i != 2 else None
        lit, s.lit = s.lit, 0; [s.link(px, i, V, R, n, max(0, i - 2)) for i in mine if i != 2]; s.lit = lit      # the links stay as they are, only the joints glow
        for i in mine:                              # the joints, one after another
            if i < n - s.lit: continue
            x, y = [math.floor(q + .5) for q in V[i]]
            for a, b, c in ((0, 0, 'W'), (0, -1, 'W'), (-1, 0, 's'), (1, 0, 's'), (0, 1, 'o'), (0, -2, 's'), (-1, -1, 'o'), (1, -1, 'o')): px[x + a, y + b] = c if s.lv > 1 else {'W': 's', 's': 'u', 'o': 'u'}[c]
        red.K[:] = keep; return px
    def link(s, px, i, V, R, n, look=None):
        lay, mass, lv, t = red.lay, red.mass, s.lv, s.c.t; a, b = V[i], V[i + 1]; d = math.dist(a, b) or .1; ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; real = min(d * .8, s.l * 1.9) if d > s.l * 1.1 else min(d, s.l); m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); r = R[i] * (1 - .16 * min(1, max(0, d / s.l - 1))); lit = i >= n - s.lit; last = i == n - 1; whole = n == s.N or getattr(s, 'ended', False) or look is not None; i = i if look is None else look
        p = lambda u, v=0.: (m[0] + ux * u * real - uy * v, m[1] + uy * u * real + ux * v); nx, ny = -uy, ux
        if ny > .02 or (abs(ny) <= .02 and nx > 0): nx, ny = -nx, -ny
        q = lambda u, v: (m[0] + ux * u * real + nx * v, m[1] + uy * u * real + ny * v); rat = math.sin(t * 1.9 + i * 2.4) * s.rat; e_ = lambda u, v: (b[0] + ux * u + nx * v, b[1] + uy * u + ny * v)
        if lv == 1:
            knot = i in (1, 3); tone = 'usw' if False else 'urw' if knot else 'rwk'
            lay(px, mass([(*p(-.5), r * .8), (*p(0), r * (1.12 if knot else 1)), (*p(.5), r * .8)], ('Wso' if lit else tone), (-.1, -.85), 5))
            if last and whole: lay(px, mass([(*p(.2), 1.7), (*q(1.0, .5), 1.4), (*q(1.7, 1.8), .8), (*q(2.1, 3.4), .3)], 'sou', (-.3, -1.2), 6)); x, y = q(2.0, 3.0); px[math.floor(x + .5), math.floor(y + .5)] = 'W'
            elif knot: lay(px, mass([(*q(.1, r), 1.1), (*q(.55, r + 2.6), .3)], 'sou', (-.6, -1.2), 4))
        elif lv == 2:
            lay(px, mass([(*p(-.5), r * .85), (*p(0), r), (*p(.5), r * .8)], 'Wso' if lit else 'rwk', (-.05, -.85), 5)); h = r + (5, 7, 7.2, 6, 4.6, 2.4)[min(i, 5)] + rat * 1.2
            if i < 5: A, B, T_ = q(-.62, r * .4), q(.55, r * .4), q(.5 + rat * .16, h); lay(px, red.poly([A, B, T_], 'W' if lit else 'u')); [px.__setitem__((math.floor(lerp(A[0], T_[0], j / 8) + .5), math.floor(lerp(A[1], T_[1], j / 8) + .5)), 's') for j in range(2, 9)]
            if last and whole:                      # one flat uneven plate, a torn axe head: broad to its upper side, two notches in its edge, dark, only the cutting edge is worn bright
                lay(px, red.poly([e_(-3.5, -1.4), e_(3, -2.3), e_(9.5, -1.6), e_(8, 1.4), e_(5.9, 1.6), e_(7.6, 6.4), e_(4.2, 4.6), e_(3.6, 8.6), e_(-.6, 5.2), e_(-2.6, 1.6)], 'w' if not lit else 'o'))
                for (u0, v0), (u1, v1), c in (((-2, 0), (6, -.6), 'u'), ((-1, 2), (4.6, 2.2), 'u'), ((9, -1.2), (7.6, 1.2), 's'), ((7, 5.6), (5.6, 1.8), 's'), ((3.4, 7.6), (3.9, 4.4), 's')): [px.__setitem__((math.floor(x + .5), math.floor(y + .5)), c) for x, y in (e_(lerp(u0, u1, j / 9), lerp(v0, v1, j / 9)) for j in range(10))]
        else:
            lay(px, mass([(*p(-.5), r * .9), (*p(0), r), (*p(.5), r * .85)], 'Wso' if lit else 'rwk', (.3, -.75), 5)); h = r + 3.4 - i * .25
            if i % 2 == 0 and i < 6: lay(px, red.poly([q(-.4, r * .5), q(.4, r * .5), q(1.15, h + .8)], 'o' if lit else 'r'))
            if last and whole:                      # two uneven blades of dark bone, close together, only the edge is lit
                for l, w, c0, k in ((4.6, 1.5, -1.0, -.16 - .22 * s.fork), (8.4, 1.8, .7, .12 + .1 * s.fork)):
                    B = [(j / 8, c0 + k * l * j / 8 + (1.6 if k > 0 else -.6) * (j / 8) ** 2) for j in range(9)]; lay(px, mass([(*e_(u * l, v), max(.35, w * (1 - u ** 1.6))) for u, v in B], 'uwk' if not lit else 'sou', (.1, -.8), 5))
                    for u, v in B[2:]: x, y = e_(u * l, v + (w * (1 - u ** 1.6) + .1) * (1 if k > 0 else -1) * .9); px[math.floor(x + .5), math.floor(y + .5)] = 'W' if u > .8 or lit else 's' if u > .4 else 'o'
        if last and not whole: x, y = p(.5); lay(px, {(math.floor(x + .5) + a, math.floor(y + .5) + b): c for a, b, c in ((0, 0, 'W'), (-1, 0, 's'), (0, -1, 's'), (1, 0, 'o'), (0, 1, 'o'))})
    def draw(s, sc):
        s.smear_(sc, s.c.t)
        if not s.me and not s.hidden: N = s.nodes(); s.x, s.y = round(N[0][0]), round(sum(p[1] for p in N) / len(N)); sc.flat(Cell({(round(x) - s.x + a, round(y) - s.y + b): 'g' for x, y, h in N for a in range(-2, 3) for b in range(0, 2)}), s.x, s.y); sc.put(Cell(s.paint(1), True), s.x, s.y, shadow=False, z=1)
def mark(c, pts, kind='cut', life=50):               # what the tail leaves in the turf: cut, lay (grass pressed flat), glow (it burns out to soot)
    if not hasattr(c, 'marks'):
        c.marks = {}
        def d(sc, t):
            o = {}
            for q, (t0, k, n) in list(c.marks.items()):
                a = t - t0
                if a > n or (a > n - 16 and noise2(*q, 4) < (a - n + 16) / 16): a > n and c.marks.pop(q); continue
                o[q] = {'cut': 'w' if a < n * .6 else 'g', 'lay': 'g', 'glow': 'W' if a < 2 else 's' if a < 5 else 'o' if a < 12 else 'r' if a < 18 else 'w'}[k]
            o and sc.flat(Cell({(x, y): v for (x, y), v in o.items()}, True), 0, 0)
        c.each.append(d)
    c.until = max(getattr(c, 'until', 0), c.t + life)
    for x, y in pts: c.marks[math.floor(x + .5), math.floor(y + .5)] = (c.t, kind, life)
def laid(c, x, y, rx, a0, a1, life=26, ry=None, kind='lay'):         # grass that lies down along the ring the end goes over: short bent strokes, never a line
    ry = ry or rx * DEEP; n = max(1, round(abs(a1 - a0) / 5))
    for j in range(n):
        a = math.radians(lerp(a0, a1, (j + noise2(j, c.t)) / n)); r = 1 + .13 * (noise2(j, c.t, 2) - .5); X, Y = x + math.cos(a) * rx * r, y + math.sin(a) * ry * r; m = 4 + round(4 * noise2(j, c.t, 5)); w = 1 if a1 > a0 else -1; mark(c, [(X - math.sin(a) * i * w, Y + math.cos(a) * i * .6 * w - (i == m - 1)) for i in range(m)] + [(X - math.sin(a) * i * w, Y + 1 + math.cos(a) * i * .6 * w) for i in range(1, m - 1)], kind, life)
def furrow(c, x, y, ang, l, lv, life=70):            # the cut the crack leaves: a torn wedge, at 3 it glows
    a = math.radians(ang); P = []
    for i in range(round(l)): w = 1.7 * math.sin(math.pi * (i + .5) / l) ** .7; j = -w; o = 1.3 * (soft(i, 3, round(x)) - .5); P += [(x + math.cos(a) * (i - l / 2) - math.sin(a) * v, y + (math.sin(a) * (i - l / 2) + math.cos(a) * v) * DEEP) for v in (o - w, o, o + w)]
    mark(c, P, 'glow' if lv == 3 else 'cut', life)
def crack(c, x, y, h, ang, lv, size=1.0, dust=True):
    """the end goes faster than the air: a lance, a star with torn arms, a bow of air that runs on and tears; ang: where it goes"""
    t0 = c.t; seed = random.randrange(99); size *= (.85, 1, 1.15)[lv - 1]; hot = {1: 'Wsu', 2: 'Wso', 3: 'Wso'}[lv]; al = math.radians(ang); u, v = math.cos(al), math.sin(al)
    arms = [(a + 14 * (noise2(j, 1, seed) - .5), (17, 8, 12, 7, 9, 7, 12, 8)[j] * (.8 + .4 * noise2(j, 2, seed))) for j, a in enumerate(range(0, 360, 45))]
    def d(sc, t):
        k = t - t0
        if k > 7: return
        px = {}
        if k < 3:
            for a, l in arms:
                b = al + math.radians(a); l *= size * (.55, 1, .8)[k]
                for i in range(round(l * 2)):
                    r = i / 2; w = (2.7, 3.2, 1.7)[k] * size * (1 - r / l) ** 1.2
                    if k == 2 and r < l * .45: continue
                    for q in range(-3, 4):
                        if abs(q) <= w: X, Y = math.floor(math.cos(b) * r - math.sin(b) * q + .5), math.floor((math.sin(b) * r + math.cos(b) * q) * .85 + .5); e = r / l + abs(q) / 7; z = 'W' if e < (.75, .6, .3)[k] else hot[1] if e < .9 else hot[2]; px[X, Y] = z if px.get((X, Y)) != 'W' else 'W'
        if 1 <= k:
            R = (0, 11, 15, 18, 21, 23, 25, 26)[k] * size; wide = (0, 62, 58, 52, 47, 42, 36, 30)[k]; th = (0, 3.2, 3.2, 2.6, 2.1, 1.7, 1.3, 1)[k] * size ** .5
            for b in range(-wide * 2, wide * 2 + 1):
                e = b / 2 / wide; a = al + math.radians(b / 2)
                if k > 2 and noise2(math.floor(b / 2 / 9), seed, 7) < (k - 2) * .15: continue
                for i in range(6):
                    r = R - i * .6
                    if i * .6 <= th * (1 - e * e) + .2: px[math.floor(math.cos(a) * r - u * 4 * size + .5), math.floor(math.sin(a) * r * .8 - v * 4 * size + .5)] = hot[0] if i < 3 and k < 4 else hot[1] if k < 5 else hot[2]
        px and sc.put(Cell(ink(px) if k < 6 else px, True), x, y, lift=h, shadow=False, z=5)
    c.each.append(d); c.jolt = max(c.jolt, (2, 3, 4)[lv - 1])
    furrow(c, x, y + 1, ang, (9, 13, 17)[lv - 1] * size, lv); dust and c.puff_dust(x + u * 3, y + 1, (7, 8, 10)[lv - 1] * size, 1 if u > 0 else -1, lv, life=20); c.burst('turf', x, y, 1, 5, 1.8, lift=1.8, shape='leaf', rest=12, glow=False)
    if lv > 1: c.burst('ember', x, y, h, (0, 0, 6, 12)[lv], 3, ang, 80, lift=.8, life=12)
    if lv == 3: c.lit(x, y, 26 * size, 4)
def umber(k, size, way, seed, life, long, lv):       # his dust: torn sheets of umber with holes in them, low, it blows to one side; at 3 a few embers in it while it is fresh
    a = k / life; r = size * (.55 + .6 * (1 - (1 - a) ** 3)); px = {}; R = math.ceil(r * long * 1.3) + 2
    for x in range(-R, R + 1):
        for y in range(-math.ceil(r * 1.5) - 2, 3):
            h = -y; X = x - way * k * .5 - h * way * .35; d = math.hypot(X / long, (h - r * .3) * 1.25) / r + (soft(x * .8 + seed, y * 1.2 + k * .5, seed) - .5) * .95
            if d > .95 or soft(x * 1.1 + seed * 3, y * 1.7 - k * .4, seed + 1) < .2 + a * .95: continue
            g = noise2(x, y, seed); px[x, y] = 'o' if lv > 1 and k < 6 and g > .95 - .01 * lv else 's' if lv > 1 and g > .97 and k < 9 else 'u' if X * way * .3 - y * .9 + g * 3 > r * .45 else 'w'
    for piece in list(red.islands(px)):
        if len(piece) < 3: [px.pop(q) for q in piece]
    return px
def puffs(c, x, y, size, way=1, lv=1, life=20, long=1.3, z=2, up=0):
    t0 = c.t; seed = random.randrange(99); c.each.append(lambda sc, t: t - t0 < life and sc.put(Cell(umber(t - t0, size, way, seed, life, long, lv), True), x, y, lift=up, shadow=False, z=z if z != 2 else .4))
def lit_(c, x, y, r, n=3, tone='s'):                 # the light on the tufts, narrow and broken
    t0 = c.t; r *= .55; seed = random.randrange(99); c.each.append(lambda sc, t: t - t0 < n and sc.flat(Cell({(a, b): tone for a in range(-round(r), round(r) + 1) for b in range(-round(r * .4), round(r * .4) + 1) if math.hypot(a, b * 2.5) < r * (1 - (t - t0) / n * .5) and soft((a + round(x)) * .6, (b + round(y)) * 1.5, seed) > .62 and (a + b) % 2}), x, y))
def lick(t, seed, *T):                               # flames: each (x, y, high, wide) of its own, bowed, its tip torn off, its foot ragged; no line under them
    px = {}
    for n, (x0, y0, h, w) in enumerate(T):
        q = h * (.72 + .28 * math.sin(t * .7 + n * 2.1 + seed)); w = max(1., w)
        for y in range(0, max(1, round(q))):
            k = y / q; r = w * (.55 + .45 * min(1, k * 4)) * (1 - k) ** .75; m = x0 + k * k * h * .28 * math.sin(t * .42 + n * 1.7 + seed)
            for x in range(math.floor(m - r + .5), math.floor(m + r + .5) + 1):
                g = noise2(x, y - t, int(seed) + n)
                if (y < 2 and g > .45) or (k > .62 and g > 1.5 - k): continue
                e = k * .8 + abs(x - m) / (r + .5) * .4 + g * .15; z = 'W' if e < .3 and h > 7 else 's' if e < .58 else 'o' if e < .92 else 'r'; px[x, math.floor(y0 - y + .5)] = z
    return px
def split(c, x0, x1, y, lv, step=14):               # what tells how hard it was: the turf bursts open along the line and throws up earth, more toward the end
    way = 1 if x1 > x0 else -1; l = abs(x1 - x0); n = max(2, round(l / 11))
    for i in range(n):
        u = (i + .5) / n; x = lerp(x0, x1, u) + 3 * noise2(i, c.t); h = (5 + 9 * u) * (.8, 1, 1.15)[lv - 1]; furrow(c, x, y + 2 * noise2(i, 3, c.t) - 1, 8 * (noise2(i, 5) - .5) * 4, 7 + 6 * u, lv, 60)
        for w in (-1, 1): puffs(c, x + w * 2, y + w, h * (.7 + .5 * noise2(i, w + 2, c.t)), w * .8, lv, 15 + round(9 * u), .75, z=w * 2.5)
        c.burst('turf', x, y, 1, 2 + round(3 * u), 1.8, lift=2.2 + u, shape='leaf', rest=14, glow=False)
class Beast(Dragon):                                 # the kit's him: his pose is built anew the moment he faces another way (arena.py spot() else reads the old view)
    def cell(s): q = super().cell(); s.seen = q.px; return q
    @property
    def dir(s): return s.dir_
    @dir.setter
    def dir(s, v): old = getattr(s, 'dir_', None); s.dir_ = v; old not in (None, v) and getattr(s, 'p', None) and s.cell()
def enter(c, *foes, n=34):                           # the kit's, but from so far out that nothing of them is in the first frame
    K = [(f, f.x, f.y, f.way, f.speed) for f in foes]
    for f, x, y, _, _ in K: w = -1 if x < c.me.x else 1; f.x = x + w * max(abs((W + 24 if w > 0 else -24) - q[1]) for q in K if (q[1] < c.me.x) == (w < 0)); f.speed = abs(f.x - x) / n; f.way = lambda x=x, y=y: (x, y)
    for _ in range(n + 2):
        if all(abs(f.x - x) < 3 for f, x, *_ in K): break
        yield
    for f, x, y, way, v in K: f.way, f.speed = way, v; f.x = x; f.dir = 'left' if x > c.me.x else 'right'
def scene(L, x=100, y=80, dir='right', **k): c = Stage(**k); c.puff_dust = lambda *a, **q: puffs(c, *a, **q); c.lit = lambda *a, **q: lit_(c, *a, **q); me = Beast(c, x, y, L, dir); c.home = (x, y, dir); T = Tail(c, me); return c, me, T
def play_(c, g, n=360, last=9):                      # the kit's film(), but he ends on the breath he began with: the clip closes
    end = []; me = c.me
    def whole():
        yield from g; leave(c, 4); [setattr(p, 'rest', min(p.rest, p.lie + 4 + i % 9)) for i, p in enumerate(c.pieces)]; [c.marks.__setitem__(q, (t0, k, min(n, c.t - t0 + 11))) for q, (t0, k, n) in getattr(c, 'marks', {}).items()]; yield from emptied(c, getattr(c, 'bye', 11)); yield from (None for _ in range(max(0, min(5, getattr(c, 'until', 0) - c.t)))); x, y, d = c.home
        if 1.5 < math.dist((x, y), (me.x, me.y)) <= 7: a, b = me.x, me.y; yield from (setattr(me, 'x', lerp(a, x, i / 6)) or setattr(me, 'y', lerp(b, y, i / 6)) for i in range(1, 7))
        if math.dist((x, y), (me.x, me.y)) > 1.5: strip.stick((x > me.x + 2) - (x < me.x - 2), (y > me.y + 2) - (y < me.y - 2)); yield from me.go(x - me.x, y - me.y, run=math.dist((x, y), (me.x, me.y)) > 26); strip.stick()
        if me.dir != d: yield from me.turn(d)
        me.x, me.y = x, y; me.calm or (yield from me.settle(6)); me.i = -last; yield from wait(last); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
