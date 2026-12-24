# arms.py: weapon 3, the Red Arms on the skirt body: a rig of living limbs added to his picked skirt; sets a Shed, b Handed Round, c The Larder
import keys
from scene import *
U = random.uniform
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]
# what a level is: how many arms, their length, thickness, tones, underside, end; where they stand at rest: (root x, y, heading 0 ahead 90 up, bend, curl)
LOOK = {1: dict(n=3, L=19, w=(3, 1.3), tones='rrw', tip='e', hooks='e', far=30, stump='e'), 2: dict(n=4, L=29, w=(3.7, 1.3), tones='rrw', tip='W', hooks='W', far=39, stump='W'), 3: dict(n=6, L=36, w=(4.8, 1.6), tones='wwk', tip='o', hooks=None, far=50, stump='s')}
STAND = {1: ((-4, -9, 118, 6, 150), (3, -8, 40, 16, -150), (-5, -6, 166, -34, -90)), 2: ((-4, -10, 102, 20, 130), (3, -8, 42, 18, -165), (-5, -7, 150, 6, -150), (4, -6, 6, 24, 120)),
    3: ((-4, -11, 104, 22, 200), (4, -8, 10, 46, 200), (-5, -10, 128, -6, 230), (-5, -9, 152, -30, 210), (-5, -7, 178, -46, 170), (4, -10, 40, 26, -210))}
def integ(x, y, h, bend, curl, L, wave=0, ph=0, n=9):       # a limb as a heading that turns along it: (x, height) points
    out = [(x, y)]
    for i in range(1, n + 1): s = i / n; a = math.radians(h + bend * s + curl * s ** 3 + wave * math.sin(ph - s * 5) * s); x += math.cos(a) * L / n; y += math.sin(a) * L / n; out.append((x, y))
    return out
def limbpx(pts, l, t=0, j=0, cut=1, thick=1, fork=True, w=None):    # pts in cell px, y down: one arm by level, outlined
    K = LOOK[l]; w0, w1 = w or K['w']
    if cut < .98: m = max(1.6, (len(pts) - 1) * cut); i = int(m); u = m - i; pts = pts[:i + 1] + ([(lerp(pts[i][0], pts[i + 1][0], u), lerp(pts[i][1], pts[i + 1][1], u))] if u > .05 and i + 1 < len(pts) else [])
    if sum(math.dist(a, b) for a, b in zip(pts, pts[1:])) < 4: return {}
    whole = cut >= .98; px = tentacle(pts, w0 * thick, (w1 if whole else lerp(w0, w1, cut) * .9) * thick, K['tones'], K['tip'] if whole and l == 1 else None, None, edge=False)
    way = curve(pts); N = len(way)
    if l < 3:
        for i in range(round(N * .3), N - 3, 7 if l == 1 else 11):
            a, b = way[i - 2], way[min(N - 1, i + 2)]; d = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; ux, uy = (ux, uy) if uy + ux * .6 >= 0 else (-ux, -uy); w = lerp(w0, w1, (i / N) ** .8) * thick / 2
            for r in ((-.3, .5) if l == 1 else (.4, 1.3)): px[round(way[i][0] + ux * (w + r - .4)), round(way[i][1] + uy * (w + r - .4))] = K['hooks']
    if l == 2 and whole and fork:                     # the end is split, two claws of bone
        a = math.atan2(way[-1][1] - way[-6][1], way[-1][0] - way[-6][0]) if N > 6 else 0
        for s in (-.75, .75):
            for r in range(4): q = a + s * (1 - r * .15); px[round(way[-1][0] + math.cos(q) * r), round(way[-1][1] + math.sin(q) * r)] = 'r' if r < 1 else 'W'
    if l == 3:                                        # it glows from inside: beads run out to the end, the end is a coal
        for q in range(2):
            i = int(((t / 38 + q / 2 + j * .29) % 1) * N * .8); [px.__setitem__((round(way[v][0]), round(way[v][1])), 'o' if v - i < 3 else 'r') for v in range(i, min(N, i + 5))]
        for v in range(int(N * .8), N): k = (v - N * .8) / (N * .2); x, y = way[v]; c = 'r' if k < .3 else 'o' if k < .62 else 's'; px[round(x), round(y)] = c; px[round(x), round(y) + 1] = 'o' if k > .3 else 'w'; px[round(x) + 1, round(y)] = c
        if whole and (t // 5 + j) % 4: px[round(way[-1][0]), round(way[-1][1])] = 'W'
    if not whole and N > 3: x, y = way[-1]; px[round(x), round(y)] = K['stump']; px[round(x) + 1, round(y)] = K['stump']
    return ink(px)
class Limb: pass
class Rig(Act):
    """the arms: free ones stand by STAND and sway, aimed ones reach for a place (x, height over his ground); aim, free, coil, whirl. each smears itself"""
    def __init__(s, me):
        super().__init__(me.c, {}, me.x, me.y, 'right'); s.me, s.l = me, me.level; s.K = LOOK[s.l]; s.T = []; s.spin_ = None; s.still = False; s.solid = False; s.marks = []; s.flecks = []; s.calm = 1; me.rig = s
        for j in range(s.K['n']):
            a = Limb(); a.j, a.k, a.to, a.e, a.at, a.bow, a.cut, a.cutto, a.vis, a.visto, a.front, a.ov, a.H, a.own = j, 0, 0, None, None, .2, 1, 1, 1, 1, STAND[s.l][j][0] > 0, None, [], None; a.q = None; s.T.append(a)
        me.c.acts.append(s)
    n = property(lambda s: s.K['n'])
    def aim(s, j, at, bow=.2, rate=.62): a = s.T[j % s.n]; a.at, a.bow, a.to, a.rate = at, bow, 1, rate; a.ov = None
    def free(s, *js, rate=.2):
        for a in [s.T[j % s.n] for j in js] or s.T: a.to = 0; a.rate = rate; a.ov = None; a.front = STAND[s.l][a.j][0] > 0
    def coil(s, j, **k): a = s.T[j % s.n]; a.ov = k; a.to = 0; a.rate = .3
    def all(s, **k): [s.coil(j, **k) for j in range(s.n)]
    def whirl(s, phi=None, R=30, h=9, flat=.36, spread=None, js=None): s.spin_ = None if phi is None else (phi, R, h, flat, spread or 360 / s.n, js or range(s.n))
    def pts(s, a):
        me = s.me; t = s.c.t; side = me.side_ == 'right'; x, y, h, b, u = STAND[s.l][a.j]; o = a.ov or {}; f = me.f if side else (-1 if a.j % 2 else 1); w = me.p; low = round(w.sink)
        want = [o.get('h', h), o.get('bend', b + 9 * math.sin(t * .045 + a.j * 2)), o.get('curl', u + (46 if u > 0 else -46) * math.sin(t * .07 + a.j * 1.7)), o.get('L', 1) * s.K['L'] * a.vis, f]
        a.q = want if a.q is None else [p + (q - p) * (.3 if a.ov else .2) for p, q in zip(a.q, want)]; h, b, u, L, f = a.q[:4] + [want[4]]
        up = me.lift + me.hover; F_ = integ(0, 0, h, b, u, max(.1, L), 24, t * .16 + a.j * 1.3); rx, ry = me.x + f * (x + (y + 7) * -w.lean), -y - low + up; dr = max(-14, min(14, -me.vx * 2.6)); a.dr = getattr(a, 'dr', 0) * .7 + dr * .3
        P_ = [(rx + f * p + a.dr * (i / 9) ** 1.4, ry + q) for i, (p, q) in enumerate(F_)]
        if a.k > .01 and a.at:
            e = a.at() if callable(a.at) else a.at; a.e = e if a.e is None else (lerp(a.e[0], e[0], .75), lerp(a.e[1], e[1], .75)); d = math.dist(a.e, (rx, ry)) or 1; far = s.K['far'] * 1.15; ex, ey = a.e if d < far else (rx + (a.e[0] - rx) * far / d, ry + (a.e[1] - ry) * far / d); ux, uy = -(ey - ry) / d, (ex - rx) / d
            if uy < 0: ux, uy = -ux, -uy
            sl = max(a.bow * d, math.sqrt(max(0, (s.K['L'] * .8) ** 2 - d * d)) * .55 * (1 if a.bow >= 0 else -1)) if a.bow >= 0 else a.bow * d
            for i in range(10): g = i / 9; v = math.sin(g * math.pi) * sl + math.sin(g * 6.3 + t * .3 + a.j) * 1.2 * math.sin(g * math.pi); q = (rx + (ex - rx) * g + ux * v, ry + (ey - ry) * g + uy * v); P_[i] = (lerp(P_[i][0], q[0], a.k), lerp(P_[i][1], q[1], a.k))
        else: a.e = None
        return [(p, max(-3 if a.front else 0, q)) for p, q in P_]
    def tick(s):
        me = s.me; s.x, s.y = me.x, me.y
        if s.spin_:
            phi, R, h, fl, sp, js = s.spin_
            for i, j in enumerate(js): g = math.radians(phi + i * sp); a = s.T[j % s.n]; a.at, a.to, a.rate, a.bow, a.ov = (me.x + math.cos(g) * R, h - math.sin(g) * R * fl), 1, .6, .12, None; a.front = math.sin(g) > -.1
        for a in s.T:
            r = getattr(a, 'rate', .2); a.k += (a.to - a.k) * r; a.cut += max(-.2, min(.05, a.cutto - a.cut)); a.vis += (a.visto - a.vis) * .25; P_ = s.pts(a); fast = bool(a.H) and math.dist(a.H[-1][0][9], P_[9]) > 5.5 and a.to == 1; a.H.append((P_, fast, s.c.t)); del a.H[:-6]
            if a.vis > .5 and not s.still: s.shed(a, P_[9], fast)
        for p in s.c.pieces:                          # scrap flies clear of him and passes behind
            d = p.x - me.x; w = 1 if d >= 0 else -1
            if p.t == 0 and abs(d) < 60: p.vx = w * max(abs(p.vx) * (1 if p.vx * w > 0 else .4), (46 - abs(d)) / 14, .4) + .4 * w * (p.up % 3)
            if abs(d) < 24: p.z = min(p.z, me.y - p.y - 2); p.lie = max(p.lie, p.rest - 6) if p.down else p.lie
        for q in s.flecks: q.step()
        s.flecks = [q for q in s.flecks if q.t < q.life]
    def shed(s, a, e, fast):                          # what comes off an arm by itself, a kind a level
        c = s.c; every = (26, 19, 9)[s.l - 1]
        if (c.t + a.j * 7) % every == 0 or fast and c.t % 2: Fleck(c, ('skin', 'hook', 'coal')[s.l - 1], e[0], s.y, e[1], U(-.4, .4) - s.me.vx * .3, U(.1, .5), (34, 36, 26)[s.l - 1])
        if not fast and e[1] < 3 and abs(s.me.vx) > .5 and c.t % 3 == 0: scar(c, e[0], s.y + 1, s.l, 3, 26)
    def draw(s, sc):
        me = s.me; t = s.c.t
        for m in list(s.marks):
            k = (t - m[3]) / m[4]
            if k >= 1: s.marks.remove(m); continue
            px = {q: (m[5].get(v, v) if k > .3 + .3 * noise2(q[0], q[1], 4) else v) for q, v in m[0].items() if noise2(q[0], q[1], m[6]) > (k - .45) * 1.85}; sc.flat(Cell(px, True), m[1], m[2])
        if s.l == 3 and not me.lift and s.calm: s.bowed(sc, t)
        for q in s.flecks: q.draw(sc)
        if me.hidden: return
        for a in s.T:
            if a.vis < .15: continue
            z = .7 if a.front else -.4; sw = swath(a, s.l, t, .8 if s.spin_ else (.7, .7, .78)[s.l - 1])
            hx, hy = me.f * (1 + 13 * me.p.lean + me.p.head[0]), -20 + me.p.sink + me.p.head[1] - me.lift; free_ = lambda px: px if not a.front else {q: v for q, v in px.items() if ((q[0] - hx) / 7.6) ** 2 + ((q[1] - hy) / 8.4) ** 2 > 1}      # his face is never covered
            if sw: sc.put(Cell(free_({(x - round(me.x), y): v for (x, y), v in sw.items() if y <= 7 and (s.spin_ or (x - me.x) * me.f > 1)}), True), me.x, me.y, shadow=False, z=z - .05)
            px = limbpx([(x - me.x, -y) for x, y in a.H[-1][0]], s.l, t, a.j, a.cut); sc.put(Cell(free_(px), s.l == 3), me.x, me.y, shadow=False, z=z)
            if a.own: a.own(sc, a.H[-1][0], z)
    def bowed(s, sc, t):                              # level 3: the grass lies down away from him
        px = {}
        for i in range(17):
            g = i / 17 * math.tau + .13 * math.sin(i * 7); r = 20 + 3 * math.sin(i * 5.1) + 1.5 * math.sin(t * .09 + i)
            for q in range(6 + i % 3): x, y = round(math.cos(g + q * .03) * (r + q)), round(math.sin(g + q * .03) * (r + q) * .42 + q * .2); px[x, y] = 'g'; px.setdefault((x, y + 1), 'n' if 0 < q < 4 else 'g')
        sc.flat(Cell(px), s.me.x, s.me.y)
def swath(a, l, t, g0=.42):                                   # the arm smears itself: what its outer half went over in the last frames, by level. world x, y from his ground
    H = [h for h in a.H if t - h[2] <= 4]; px = {}; M = [(p, q) for p, q in zip(H, H[1:]) if q[1]]
    if not M: return px
    for n, (p, q) in enumerate(M):
        d = math.dist(p[0][9], q[0][9]); m = max(2, int(d / .8)); age = t - q[2]
        for i in range(m):
            u = i / m; k = 1 - (age + 1 - u) / 5
            if k < .05: continue
            for v in range(56):
                g = lerp(g0, 1, v / 55); w = g * 9; b = min(8, int(w)); e = w - b; x = lerp(lerp(p[0][b][0], p[0][b + 1][0], e), lerp(q[0][b][0], q[0][b + 1][0], e), u); y = -lerp(lerp(p[0][b][1], p[0][b + 1][1], e), lerp(q[0][b][1], q[0][b + 1][1], e), u); X, Y = round(x), round(y); z = soft(X, Y, 3 + a.j)
                if l == 2 and min(abs(g - o) for o in (.62, .8, .98)) > .022 + .02 * k: continue      # the hooks rake: three torn lines
                if g < 1 - k * 1.2 or z > k * 1.6: continue
                px[X, Y] = (('e' if g > .9 and k > .5 else 'r' if k > .4 else 'w') if l == 1 else (('W' if k > .3 else 'y') if g > .9 else 'e' if k > .7 else 'r' if k > .35 else 'w') if l == 2 else ('W' if g > .93 and k > .6 else 's' if g > .84 and k > .35 else 'o' if g > .72 else 'r' if g > .56 and k > .4 else 'w' if k > .3 else 'n'))
    return ink(px)
class Fleck:                                          # one drawn thing with a birth, a way, an end: skin (1), hook of bone (2), coal (3), blade of grass, shell
    def __init__(s, c, kind, x, y, up, vx=0, vu=0, life=30, vy=0, z=3): s.c, s.kind, s.x, s.y, s.up, s.vx, s.vu, s.life, s.vy, s.z = c, kind, x, y, max(0, up), vx, vu, round(life * U(.8, 1.2)), vy, z; s.t = 0; s.s = U(0, 6.28); s.lie = 0; c.me.rig.flecks.append(s) if len(c.me.rig.flecks) < 90 else 0
    def step(s):
        s.t += 1
        if s.lie: s.lie += 1; return
        s.x += s.vx + (math.sin(s.t * .22 + s.s) * .45 if s.kind in ('skin', 'coal') else 0); s.y += s.vy; s.up += s.vu; s.vx *= .94; s.vy *= .94
        s.vu = dict(skin=max(-.4, s.vu - .04), hook=s.vu - .17, coal=s.vu * .95 + .035, blade=max(-.8, s.vu - .1))[s.kind]
        if s.up <= 0: s.up = 0; s.lie = 1; s.life = min(s.life, s.t + 14)
    def draw(s, sc):
        k = s.t / s.life; a = s.s + s.t * dict(skin=.12, hook=.4, coal=.05, blade=.3)[s.kind] * (0 if s.lie else 1); px = {}; x = y = 0
        if s.kind == 'coal':                          # a bit of glow with a bent tail, dies to ash
            v = math.atan2(s.vu, -s.vx); n = round(6 * (1 - k * .6))
            for i in range(n): px[round(x), round(y)] = ('n' if k > .8 else 'w') if k > .62 else ('W' if i == 0 and k < .3 else 's' if i < 2 else 'o' if i < 4 else 'r'); v += .22 * math.sin(s.s + s.t * .3); x += math.cos(v); y += math.sin(v)
            px.update({(p + 1, q): v for (p, q), v in list(px.items())[:2]}); px = ink(px) if k < .5 else px
        else:
            n, cu, tone = dict(skin=(6, .5, 'eerrw'), hook=(6, .34, 'WWWyb'), blade=(6, .16, 'ggggn'))[s.kind]; n = round(n * min(1, (1 - k) * 4 + .3))
            for i in range(n): px[round(x), round(y * (.4 if s.lie else 1))] = tone[min(4, i * 5 // 6)]; px.setdefault((round(x), round(y * (.4 if s.lie else 1)) + 1), tone[min(4, i * 5 // 6 + 1)]) if i < 4 else 0; a += cu; x += math.cos(a); y += math.sin(a)
            px = {**{q: v for q, v in ink(px).items()}} if s.kind == 'hook' else px
        sc.flat(Cell(px, True), s.x, s.y) if s.lie else sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
def mark(c, px, x, y, life=40, then=None, seed=None): c.me.rig.marks.append((px, round(x), round(y), c.t, life, then or {}, random.randrange(99) if seed is None else seed))
def scar(c, x, y, l, r=7, life=40, way=0):            # what an arm leaves in the turf: 1 a wet dent, 2 three torn furrows, 3 a burn that cools
    px = {}; s = random.randrange(99); a = math.radians(way or U(-38, 38))
    for p in range(-r - 4, r + 5):
        for q in range(-r, r + 1):
            u, v = p * math.cos(a) + q * 2 * math.sin(a), -p * math.sin(a) + q * 2 * math.cos(a); z = soft(p + s, q, s)
            if l == 2:
                if abs(u) < r + 3 and any(abs(v - o * 4 - u * u * .05) < 1.3 * (1 - abs(u) / (r + 4)) + .3 for o in ((-1, 0, 1) if r > 4 else (0,))): px[p, q] = 'w' if z < .62 else 'u'
            elif math.hypot(u, v) / r + z * .7 < 1.15: px[p, q] = ('w' if math.hypot(u, v) / r + z * .5 < .6 else 'g') if l == 1 else ('s' if z < .3 else 'o' if z < .45 and r > 3 else 'k' if z < .7 else 'w')
    mark(c, px, x, y, life, {'s': 'r', 'o': 'w', 'u': 'g', 'w': 'g'} if l > 1 else {'w': 'g'}, s)
def splash(c, x, y, up, l, way=0, size=1.0, z=5):     # what a blow throws up where it lands: 1 a slap of torn red petals, 2 three claws through the air, 3 a blossom of coals
    t0 = c.t; s = random.randrange(99); life = (7, 7, 9)[l - 1]; big = size >= 1.2; n_ = 5 if big else 3; tongues = [((i - (n_ - 1) / 2) * (.44 if big else .3) + U(-.14, .14), (1.35 if i == n_ // 2 else U(.4, .95)) * U(.9, 1.1), U(1.5, 2.2) + .4 * big, U(-.35, .35)) for i in range(n_)]; a = math.radians(way); ca, sa = math.cos(a), math.sin(a); ca2, sa2 = math.cos(a + (.8 if ca >= 0 else -.8)), math.sin(a + (.8 if ca >= 0 else -.8))
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        px = {}; R = (11, 13, 15)[l - 1] * size * (.6 + .4 * min(1, k * 3)); M = math.ceil(R * 1.3)
        for X in range(-M, M + 1):
            for Y in range(-M, M + 1):
                u, v = (X * ca + Y * sa, -X * sa + Y * ca) if l != 2 else (X * ca2 + Y * sa2, -X * sa2 + Y * ca2); r = math.hypot(u, v); g = math.atan2(v, u); zz = soft(X + s, Y + s, s)
                if l == 2:
                    for o in (-1, 0, 1):
                        w = (u / R + .15 * abs(o)); h = (2.3 if o == 0 else 1.5) * size ** .5 * max(0, 1 - w * w) * (.4 + .6 * (w + 1) / 2) * (1 - k * .7)
                        if abs(v - o * 5 * size ** .5 + (u / R) ** 2 * 5) <= h and w < -1 + k * 7 and zz > (k - .45) * 1.7: px[X, Y] = ('W' if w > -.35 else 'e' if w > -.65 else 'r') if k < .6 else 'r' if k < .85 else 'w'
                    continue
                for b, far, wd, cv in tongues:        # licks thrown along the blow, each its own length and bend, torn off from the root
                    e = g - b - cv * r / R; q = r * math.sin(e) if abs(e) < 1.2 else 99; f_ = R * far; m = r / f_
                    if m < 1 and abs(q) < wd * size ** .5 * math.sin(min(1, m * .8 + .25) * math.pi) ** .7 * (1 - k * .35) and m > (k - .25) * 1.2 and zz > (k - .5) * 1.4:
                        h = m * .75 + abs(q) / wd * .35 + k * .6; px[X, Y] = ('W' if h < .4 else 'e' if h < .72 else 'r' if h < 1.15 else 'w') if l == 1 else ('W' if h < .36 else 's' if h < .62 else 'o' if h < .92 else 'r' if h < 1.2 else 'w'); break
        sc.put(Cell(ink(px) if k < .75 else px, True), x, y + 3, lift=up, shadow=False, z=z)
    c.each.append(d); kind = ('skin', 'hook', 'coal')[l - 1]
    for i in range(round((3, 4, 7)[l - 1] * size)): g = a + U(-1, 1); Fleck(c, kind, x + math.cos(g) * 6, y + U(-2, 3), up, math.cos(g) * U(1.2, 2.6), U(.4, 1.8), 26, U(-.4, .4))
class Wake(Act):                                      # the way of a thrown or handed body: a torn tail in the level's tones
    def __init__(s, c, foe, l, w=5.5, n=6): super().__init__(c, {}, 0, 0, 'right'); s.foe, s.l, s.wd, s.nn = foe, l, w, n; s.H = []; s.on = True; s.solid = False; c.acts.append(s)
    def tick(s): f = s.foe; s.H.append((f.x, f.y - f.high - f.lift, f.y)); del s.H[:-s.nn]
    def draw(s, sc):
        H = s.H; f = s.foe
        if not s.on or f.hidden or len(H) < 3 or math.dist(H[0][:2], H[-1][:2]) < 4.2 * len(H): return
        way = curve([h[:2] for h in H]); N = len(way); px = {}; T = ('erw', 'Wrw', 'Wsorw')[s.l - 1]
        for i, (x, y) in enumerate(way):
            k = i / N; a, b = way[max(0, i - 1)], way[min(N - 1, i + 1)]; m = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; h = s.wd * k ** .7; q = -h
            while q <= h:
                X, Y = round(x + ux * q), round(y + uy * q); z = soft(X, Y, 7)
                if z < k * 1.5 and not (s.l == 2 and abs(q) % 3.4 < .9): px[X - round(f.x), Y - round(f.y)] = T[min(len(T) - 1, int((1 - k + abs(q) / s.wd * .35) * len(T)))]
                q += .6
        sc.put(Cell(ink({q: v for q, v in px.items() if q[1] < 4}), True), f.x, f.y, shadow=False, z=-.3)
class Mob(Foe):
    """the shared foe, a little more alive: rocks when struck, keeps 17 px of its own, jabs with the frames the game has"""
    lv = 0; jab = -1; inside = False
    def hit(s, vx=1.5, *a, **k):
        super().hit(vx, *a, **k); s.lv += max(-.2, min(.2, vx * .06)) * (1 if s.big or not s.vu else 0); s.jab = -1
    def tick(s):
        super().tick(); s.lean += s.lv; s.lv = (s.lv - s.lean * .22) * .74; s.jab -= 1
        if s.grip or s.hidden or s.lift > 0: return
        for o in s.c.foes:
            d = s.x - o.x; m = 17 + 5 * (s.big or o.big)
            if o is not s and not o.hidden and not o.grip and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 7: s.x += (1 if d > 0 or d == 0 and id(s) > id(o) else -1) * min(1, (m - abs(d)) * .3) * (.3 if s.big else 1)
    def cell(s):
        if abs(s.lean) < .02: s.lean = 0
        if s.jab > 0 and not s.big and s.stunned <= 0:
            J = kitcells('crab_jab', 33, 27); q = J[min(len(J) - 1, int((1 - s.jab / 16) * len(J)))]; q = q.flip() if s.f < 0 else q; px = dict(q.px); [px.update(g(s)) for g in s.over]; return Cell(px, q.glow)
        return super().cell()
    def to(s, x, y=None, v=.9): s.way = (x, s.y if y is None else y); s.speed = v; return s
    def wreck(s, power=1.8, n=10, way=0):             # few lumps that are soon gone
        if s.hidden: return
        s.grip = None; s.stunned = 0; s.sq = 1; s.lean = 0; s.over.clear(); s.gone = True; shatter(s.c, s, n, power, None, 1.9, 20, 3, way); s.c.burst('ember', s.x, s.y, s.high, 7, 2.2, lift=1.5, life=14); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 13, vu=.5)
    gone = False
def heart(me, f): return lambda: (f.x, me.y - f.y + f.high * .8 + f.lift)       # a foe's middle as a place for an arm
def stage_(level, x=64, y=70, **k): c = Stage(**k); me = Alien(c, x, y, 'skirt', level); Rig(me); return c, me
COIL = P(sink=2.5, lean=-.12, head=(-1, 0), tilt=-5, near=(1, -12), far=(4, -13), hang=dict(skirt=dict(drag=-2, wave=1.5), collar=dict(turn=-8)))
REACH = P(sink=1.5, lean=.24, head=(1, 0), tilt=3, near=(-3, -9), far=(8, -13), hang=dict(skirt=dict(drag=-5, wave=1.5), collar=dict(turn=14)))
TALL = P(sink=-1, lean=-.05, head=(0, -1), tilt=-7, near=(6, -18), far=(9, -17), hang=dict(skirt=dict(far=1.08), collar=dict(turn=-16)))
FIST = P(sink=3, lean=.08, head=(1, 1), tilt=8, near=(4, -13), far=(7, -12), hang=dict(skirt=dict(far=1.1), collar=dict(turn=12)))
WIDE = P(sink=3, lean=.05, head=(0, 0), near=(-9, -12), far=(12, -12), hang=dict(skirt=dict(far=1.15, wave=2), collar=dict(turn=20)))
def lash(me, js, at, land=None, wind=5, hold=3, go=4, back=None, bow=.25, pose=REACH, windp=COIL, key='light'):    # coil, out, hold: the one strike all sets share
    R = me.rig; js = [js] if isinstance(js, int) else js; ats = at if isinstance(at, list) else [at] * len(js)
    if key: keys.tap(key)
    for i, j in enumerate(js): R.coil(j, **(back[i % len(back)] if isinstance(back, list) else back or dict(h=150, bend=-70, curl=-190, L=.95))); R.T[j % R.n].front = False
    yield from me.play(Key(windp, wind, -2, 'both'))
    for i, (j, a) in enumerate(zip(js, ats)): R.aim(j, a, bow[i % len(bow)] if isinstance(bow, (list, tuple)) else bow, .7); R.T[j % R.n].front = True
    yield from me.play(Key(pose, 2, go, 'snap')); land() if land else None; yield from me.play(Key(pose, hold)); R.free(*js)
def back_to(me, x, n=8):                              # he pours home, turns to the right and stands
    if abs(x - me.x) > 4: yield from me.go(x - me.x, run=abs(x - me.x) > 34)
    me.x = x; me.dir = 'right'; yield from me.settle(n)
def arms(level):
    c, me = stage_(level, 70, 72); R = me.rig; hold = Held(R) if level == 2 else None
    def go():
        yield from me.stand(30); yield from me.go(34); yield from me.stand(3); yield from me.go(-52, run=True); me.dir = 'left'; yield from me.stand(8); me.dir = 'down'; yield from me.stand(10); me.dir = 'right'; yield from me.go(18); yield from me.stand(11)
    return film(c, go())
class Held(Act):                                      # level 2: one arm always holds a thing, turns it before its claws, drops it, picks up the next
    def __init__(s, R): super().__init__(R.c, {}, 0, 0, 'right'); s.R = R; s.k = 6; s.n = 0; s.solid = False; R.T[0].own = s.show; R.c.acts.append(s)
    def draw(s, sc): pass
    THING = (('.WW...', 'WyyWWW', '.Wy.yW', '......'), ('.yyy.', 'yWyyb', 'yyybb', '.bbn.'), ('...ss', '.soo.', 'soou.', 'ou...'))
    def tick(s):
        s.k += 1; R = s.R
        if s.k == 38: a = R.T[0].H[-1][0][9]; s.R.c.pieces.append(Piece(s.px(0), a[0], R.me.y + 2, a[1], -.3 * R.me.f, 0, .6, rest=18)); s.n += 1
        if s.k == 42: R.aim(0, lambda: (R.me.x - 15 * R.me.f, 0), .5, .3)
        if s.k == 52: R.free(0, rate=.16); s.k = 0; Fleck(R.c, 'blade', R.me.x - 15 * R.me.f, R.me.y, 2, .3, 1.2)
    def px(s, turn): m = s.THING[s.n % 3]; return rot(Cell(ink({(x - 2, y - 2): v for y, r in enumerate(m) for x, v in enumerate(r) if v != '.'})), turn * 45).px
    def show(s, sc, pts, z): x, y = pts[9]; sc.put(Cell(s.px(s.k // 5)), x, s.R.me.y, lift=y, shadow=False, z=z + .02) if s.k < 38 else None
# a: Shed
class Tip(Act):
    """an arm's end left in a foe: holds on, thrashes, now and then lashes who stands beside; taut when he clenches"""
    def __init__(s, me, foe, j, slot):
        super().__init__(me.c, {}, foe.x, foe.y, 'right'); s.me, s.foe, s.j, s.l = me, foe, j, me.level; s.h0 = (70, 128, 30, 158, 96)[slot % 5]; s.at = ((1, 3), (-5, 1), (6, 0), (-7, -2), (3, 5))[slot % 5]; s.L = (13, 16, 21)[s.l - 1]; s.wait = 13 + slot * 6; s.reach = 0; s.aim = None; s.taut = 0; s.solid = False; s.dead = False; s.gone = 0; s.hs = []; me.c.acts.append(s); s.age = 0
    def tick(s):
        f = s.foe; s.age += 1; s.x, s.y = f.x, f.y; s.wait -= 1
        if f.gone or s.dead: s.gone = 1; return
        if s.wait <= 0 and not s.taut and not f.hidden:
            near_ = [o for o in s.c.foes if o is not f and not o.hidden and abs(o.x - f.x) < 20 + s.L * .8 and abs(o.y - f.y) < 14]
            if near_: s.aim = min(near_, key=lambda o: abs(o.x - f.x)); s.reach = 9
            s.wait = 24 if near_ else 6
        if s.reach > 0:
            s.reach -= 1
            if s.reach == 5: o = s.aim; w = 1 if o.x > f.x else -1; o.hit(1.6 * w, up=1.2, stun=12, scrap=False); splash(s.c, o.x - 4 * w, o.y, o.high + o.lift, s.l, 0 if w > 0 else 180, .6)
        elif not s.taut and s.age % 13 == 0: f.lv += .07 * (1 if s.age % 26 else -1)       # it tugs its host about
    def pts(s):
        f = s.foe; t = s.c.t; x, y = f.x + s.at[0], f.high + f.lift + s.at[1]
        if s.reach > 0:
            o = s.aim; k = (0, .3, .75, 1, 1, .9, .3, -.25, -.4)[9 - s.reach - 1 if s.reach < 9 else 0]; ex, ey = o.x, o.high + o.lift + (f.y - o.y); back = (x - 9 * (1 if o.x > x else -1), y + 15); e = (lerp(x, ex, k), lerp(y, ey, k)) if k > 0 else (lerp(x, back[0], -k * 2), lerp(y, back[1], -k * 2)); return [(lerp(x, e[0], i / 9), lerp(y, e[1], i / 9) + math.sin(i / 9 * math.pi) * 7) for i in range(10)]
        g = min(1, s.age / 6); w = 1 - s.taut; return integ(x, y, s.h0 + 26 * w * math.sin(t * .31 + s.j * 2), 60 * w * math.sin(t * .23 + s.j) + 300 * s.taut, 150 * w * math.sin(t * .17 + s.j * 1.4), s.L * g * (1 - .25 * s.taut), 40 * w, t * .5 + s.j)
    def draw(s, sc):
        if s.gone or s.foe.hidden: return
        P_ = s.pts(); s.hs.append((P_, bool(s.hs) and s.reach > 0 and math.dist(P_[9], s.hs[-1][0][9]) > 5, s.c.t)); del s.hs[:-6]; a = Limb(); a.H, a.j = s.hs, s.j; sw = swath(a, s.l, s.c.t)
        if sw: sc.put(Cell({(x - round(s.x), y): v for (x, y), v in sw.items() if y < 5}, True), s.x, s.y, shadow=False, z=.75)
        sc.put(Cell(limbpx([(x - s.x, -y) for x, y in P_], s.l, s.c.t, s.j, thick=.8), s.l == 3), s.x, s.y, shadow=False, z=.8)
class Snake(Act):                                     # an arm's end on its way home through the grass
    def __init__(s, me, x, y, j, hits=(), v=3.0): super().__init__(me.c, {}, x, y, 'right'); s.me, s.j, s.v, s.l = me, j, v, me.level; s.H = [(x, y)]; s.t = 0; s.hits = set(hits); s.done = False; s.solid = False; me.c.acts.append(s)
    def tick(s):
        if s.done: return
        s.t += 1; me = s.me; dx, dy = me.x - 3 * me.f - s.x, me.y + 2 - s.y; d = math.hypot(dx, dy) or 1; v = s.v * min(1, .3 + s.t / 8); w = math.cos(s.t * .75) * 1.5 * min(1, d / 24); s.x += dx / d * min(v, d) - dy / d * w; s.y += dy / d * min(v, d) + dx / d * w * .7; s.H.append((s.x, s.y)); del s.H[:-9]
        if s.t % 2 == 0: scar(s.c, s.x, s.y, s.l, 3, 34)
        if s.t % 3 == 0: Fleck(s.c, 'blade', s.x, s.y, 1, U(-.8, .8), 1.1, 18)
        for f in near(s.c, s.x, s.y, 9, 7):
            if id(f) not in s.hits: s.hits.add(id(f)); w = 1 if dx > 0 else -1; f.hit(1.4 * w, up=2.4, spin=9 * w, scrap=False); splash(s.c, f.x, f.y, 6, s.l, -90, .7)
        if d < 15: s.me.rig.aim(s.j, lambda: (s.x, s.me.y - s.y + 1), .3, .5)
        if d < 5: s.done = True; a = s.me.rig.T[s.j % s.me.rig.n]; a.cutto = a.cut = 1; s.me.rig.free(s.j); splash(s.c, s.me.x - 8 * me.f, s.me.y, 4, s.l, 90, .5, z=-1)
    def draw(s, sc):
        if s.done or len(s.H) < 3: return
        n = len(s.H); sc.put(Cell(limbpx([(x - s.x, y - s.y - 1 - 1.5 * abs(math.sin(i * .9 + s.t * .5))) for i, (x, y) in enumerate(s.H)], s.l, s.c.t, s.j, thick=.8), s.l == 3), s.x, s.y, shadow=False, z=.2)
class Shed:
    def __init__(s, me): s.me, s.c, s.R, s.l = me, me.c, me.rig, me.level; s.tips = []; s.max = min(5, s.R.n - (s.l == 3)); s.n = 0
    live = property(lambda s: [q for q in s.tips if not q.gone and not q.dead])
    def plant(s, foe, j, vx=1.2, up=1.0):
        if foe is None or foe.hidden: return
        w = 1 if foe.x > s.me.x else -1; foe.hit(vx * w, up=up, stun=12, scrap=False); splash(s.c, foe.x - 5 * w, foe.y, foe.high + foe.lift, s.l, 0 if w > 0 else 180, .9); a = s.R.T[j % s.R.n]
        if a.cut > .9: a.cutto = .56; a.cut = .6; s.tips.append(Tip(s.me, foe, j, len(foe.over) + s.n)); s.n += 1
    def close(s, f):                                  # till it is within his reach: waits for who comes, goes to who does not
        far = s.R.K['far'] * 1.15 + 7
        for _ in range(12 if s.l == 1 else 30):
            if abs(f.x - s.me.x) <= far or f.way is None: break
            yield
        d = f.x - s.me.x
        if abs(d) > far: yield from s.me.go(d - (far - 6) * (1 if d > 0 else -1), run=True)
    def low(s, f, j=1, go=4): yield from s.close(f); yield from lash(s.me, j, heart(s.me, f), lambda: s.plant(f, j), go=go, bow=-.18, back=dict(h=196, bend=-40, curl=-220, L=.9))
    def over(s, f, j=0, go=3): yield from s.close(f); yield from lash(s.me, j, heart(s.me, f), lambda: (s.plant(f, j, .5, 0), scar(s.c, f.x, f.y + 1, s.l, 7), s.c.thud(f.x, f.y, .4)), go=go, bow=.75, windp=TALL, back=dict(h=100, bend=20, curl=60, L=1.25), pose=FIST)
    def cross(s, f, g, js=(1, 2)):                    # two at once, one from above and one from under
        yield from s.close(g); yield from lash(s.me, list(js), [heart(s.me, f), heart(s.me, g)], lambda: (s.plant(f, js[0], 1.6), s.plant(g, js[1], 1.6)), wind=8, go=5, bow=(-.5, .6), windp=WIDE, back=[dict(h=205, bend=-20, curl=-160, L=1), dict(h=120, bend=30, curl=120, L=1.2)])
    def grow(s): [setattr(a, 'cutto', 1) for a in s.R.T]; [setattr(q, 'dead', True) for q in s.tips]
    def storm(s, n, step=.5, last=True):                         # held: what is left of them beats short and quick ahead
        me, R = s.me, s.R; reach_ = (24, 29, 35)[s.l - 1]
        for i in range(n):
            if i % 3 == 0 and not (last and i >= n - 6): j = i // 3 % R.n; k = i // 3; h = (4, 15, 9, 19, 1, 12)[k % 6]; r = reach_ - (0, 5, 2, 7, 3, 1)[k % 6]; R.free(j + R.n - 2, rate=.45); R.aim(j, (me.x + r * me.f, h), (.45, -.3, .6)[k % 3], .75); R.T[j].front = True
            if last and i == n - 16: [(q.to(me.x + (reach_ - 8 + 14 * m) * me.f, q.y, 2.8), setattr(q, 'stunned', 0)) for m, q in enumerate(sorted((q for q in s.c.foes if not q.hidden and not q.big), key=lambda q: abs(q.x - me.x)))]
            if i % 6 == 3 and not (last and n - 16 <= i < n - 9):
                for f in ahead(s.c, reach_, 12): (f.wreck(1.8, way=.7 * me.f) if last and i >= n - 9 and not f.big else f.hit(1.1 * me.f * (i < n - 12), up=1.1, stun=9, scrap=i % 12 == 3)); splash(s.c, f.x - 5 * me.f, f.y, f.high + f.lift + U(-3, 3), s.l, U(-50, 50) + (0 if me.f > 0 else 180), .7)
            if last and i == n - 6:                   # the last beat goes to whoever is left
                for m, q in enumerate(q for q in s.c.foes if not q.hidden and not q.big and abs(q.x - me.x) < R.K['far'] + 12): R.aim(m, heart(me, q), .4, .75); R.T[m].front = True; q.way = None; s.c.go(after(4, once(lambda q=q: q.hidden or (splash(s.c, q.x - 4 * me.f, q.y, q.high + q.lift, s.l, 0 if me.f > 0 else 180, .8), q.wreck(1.8, way=.7 * me.f)))))
            if i % 8 == 2: scar(s.c, me.x + reach_ * me.f * .8, me.y + 2, s.l, 5, 36); s.c.burst('turf', me.x + reach_ * me.f * .8, me.y, 0, 4, 1.6, 0 if me.f > 0 else 180, 100, lift=1.5, shape='leaf', rest=14, glow=False)
            m = math.sin(i * .9); me.calm = False; me.p = P(sink=3 + m * .8, lean=.2 + .04 * m, head=(1, 0), tilt=4, near=(-4, -9), far=(6, -14), hang=dict(skirt=dict(drag=-4, wave=2.5, far=1.08), collar=dict(turn=12 + 6 * m)), phase=i * .8); me.x += step * me.f if i < n - 4 else 0; yield
        R.free()
    def clap(s, key=True):                            # heavy: all ends clench, whom they sit in is torn off its feet and into the next
        me, c, R = s.me, s.c, s.R; T = s.live; F_ = list(dict.fromkeys(q.foe for q in T)); small = [f for f in F_ if not f.big]; keys.tap('heavy') if key else None
        R.all(h=130, bend=60, curl=330, L=.8); me.calm = False
        for i, _ in enumerate(me.play(Key(TALL, 4, how='both'), Key(FIST, 3, how='into'))):
            for q in T: q.taut = min(1, i / 5); q.foe.lv += .05 * (-1) ** i
            yield
        if small:
            mx = me.x + me.f * max(38, sum((f.x - me.x) * me.f for f in small) / len(small));  my = max(f.y for f in small); o = [(f.x, f.y, f.lift, (i - (len(small) - 1) / 2) * 13) for i, f in enumerate(small)]; W = [Wake(c, f, s.l) for f in small]; top = (13, 17, 24)[s.l - 1]; n = (8, 8, 10)[s.l - 1]
            for f in small: f.grip = True; f.stunned = 40; c.dust(f.x, f.y, 6, 1)
            for i in range(n):
                k = EASE['into']((i + 1) / n)
                for f, (x, y, u, d) in zip(small, o): f.x, f.y = lerp(x, mx + d * .55, k), lerp(y, my, k); f.lift = u + top * math.sin(min(1, (i + 1) / n * 1.1) * math.pi * .56) + (26 * math.sin(k * math.pi) if (f.x - me.x) * me.f < 30 and s.l > 2 else 0); f.turn = (30 if d > 0 else -30) * (i + 1) / n * (1 + (s.l == 3))
                yield
            c.stop = max(c.stop, 2); splash(c, mx, my, 14 + top, s.l, -90, (1.1, 1.35, 1.7)[s.l - 1]); c.jolt = 3
            if s.l == 3:                              # the knot hangs and turns once before it comes down
                for i in range(6):
                    for m, f in enumerate(small): a = i * .5 + m * math.tau / len(small); f.x = mx + math.cos(a) * 9; f.lift = top + 3 + math.sin(a) * 5; f.turn += 24
                    yield
            for i in range(3):
                for f in small: f.lift = max(0, f.lift - (9 if s.l == 3 else 7)); f.sq = .85
                yield
            [setattr(w, 'on', False) for w in W]; c.thud(mx, my, 1 + .25 * s.l); scar(c, mx, my + 1, s.l, 9 + 3 * s.l, 44); splash(c, mx, my, 6, s.l, -90, .8 + .2 * s.l)
            for f in small: f.lift = 0; f.wreck(1.5 + .3 * s.l)
        for q in T: q.dead = True
        yield from me.play(Key(FIST, 5)); [setattr(a, 'cutto', 1) for a in R.T]; R.free(rate=.14); yield from me.settle(7)
    def home(s, R_=None, extra=0, kill=()):                    # heavy held: he calls, they tear free and crawl to him; let go: one whip round with all of them
        me, c, R = s.me, s.c, s.R; T = s.live; keys.press('heavy', len(T)); R.all(h=200, bend=-30, curl=-60, L=.9); W = P(sink=4, lean=.1, head=(1, 1), tilt=10, near=(7, -3), far=(10, -4), hang=dict(skirt=dict(far=1.2, wave=1.5), collar=dict(turn=14))); yield from me.play(Key(W, 7, how='both')); S = []
        for i, q in enumerate(T):
            f = q.foe; q.dead = True; w = 1 if me.x > f.x else -1; f.hit(1.8 * w, up=2.2, spin=6 * w, stun=22, scrap=False); splash(c, f.x, f.y, f.high + f.lift, s.l, 180 if w < 0 else 0, .8); S.append(Snake(me, f.x + 7 * w, f.y + 3, q.j, [id(f)]))
            yield from me.play(Key(W, 5))
        for _ in range(40 + extra):
            keys.stage(sum(q.done for q in S))
            if all(q.done for q in S): break
            yield
        keys.stage(len(T)); keys.let('heavy'); yield from s.whip(kill=kill)
    def whip(s, turns=1.0, R_=None, kill=()):
        me, c, R = s.me, s.c, s.R; r = R_ or (30, 38, 48)[s.l - 1]; R.free(rate=.3); [setattr(a, 'cutto', 1) for a in R.T]; js = range(R.n); R.whirl(0 if me.f > 0 else 180, 15, 5, .4, 14); yield from me.play(Key(FIST, 6, how='both')); seen = set(); n = round((13, 14, 16)[s.l - 1] * turns); f0 = me.f
        for i in range(n):
            k = EASE['both']((i + 1) / n); phi = (0 if f0 > 0 else 180) - 30 + 420 * turns * k * f0; R.whirl(phi, lerp(18, r, min(1, i / 4)), 7 + 3 * math.sin(i * .4), .36, -17 * f0); me.p = WIDE; me.p = WIDE.mix(TALL, .3 * math.sin(i * .5) ** 2); me.dir = 'right' if math.cos(math.radians(phi)) * 1 > 0 else 'left'
            g = math.radians(phi); c.burst('turf', me.x + math.cos(g) * r * .8, me.y + math.sin(g) * r * .3, 0, 2, 1.4, math.degrees(g), 60, lift=1.6, shape='leaf', rest=14, glow=False)
            if i % 3 == 0: scar(c, me.x + math.cos(g) * r * .85, me.y + math.sin(g) * r * .33, s.l, 5, 40, 90 + phi)
            for f in s.c.foes:
                if id(f) not in seen and not f.hidden and math.hypot(f.x - me.x, (f.y - me.y) * 2.2) < r + 7 and i > 2 and min(abs(((math.degrees(math.atan2((f.y - me.y) * 2.2, f.x - me.x)) - phi + 17 * f0 * q + 180) % 360) - 180) for q in js) < 17:
                    seen.add(id(f)); w = 1 if f.x > me.x else -1; splash(c, f.x - 3 * w, f.y, f.high, s.l, 0 if w > 0 else 180, 1.3 if f.big else .9); f.wreck(2.2 if f.big else 1.8, 16 if f.big else 10, .7 * w) if not f.big or f in kill else f.hit(3.2 * w, stun=30)
            yield
        me.dir = 'right' if f0 > 0 else 'left'; R.whirl(); R.free(rate=.16); yield from me.play(Key(WIDE, 3), Key(me.rest, 7, how='both')); yield from me.settle(3)
def once(fn): fn(); yield
def a_light(level):
    c, me = stage_(level, 52, 70); s = Shed(me); f1 = Mob(c, 186, 70).to(84, v=2.46); f2 = Mob(c, 214, 74).to(110, v=2.46)
    def go():
        yield from me.stand(30); keys.say('light: an arm end breaks off in the foe'); yield from me.go(4); yield from s.low(f1, 1); yield from me.settle(6)
        f1.way = None; f2.to(f1.x + 21, 73, 1.4); yield from me.stand(10); keys.say('it lives on and lashes who stands beside'); yield from s.over(f1, 0); yield from me.settle(5); yield from me.stand(10)
        if level > 1: f2.way = None; yield from s.cross(f1, f2, (1, 2)); yield from me.settle(5)
        yield from me.stand(6 if level < 3 else 2)
        if level > 2: yield from s.over(f2 if abs(f2.x - me.x) < 52 else f1, 3, go=6); yield from me.settle(5)
        keys.say('held: the stumps beat on as he pours on'); keys.press('light'); f1.to(me.x + 26, 70, 1.2); f2.to(me.x + 44, 72, 1.2); yield from s.storm((33, 36, 34)[level - 1], .7); keys.let('light')
        yield from me.settle(8); s.grow(); keys.say('his arms grow back'); yield from back_to(me, 52); yield from me.stand(14)
    return film(c, go())
def a_heavy(level):
    c, me = stage_(level, 74, 70); s = Shed(me); f1 = Mob(c, 188, 70).to(104 - 8 * (level < 2), v=(2.8, 2.8, 3.6)[level - 1]); f2 = Mob(c, 212, 75).to(124, v=(2.61, 2.61, 3.6)[level - 1]); f3 = Mob(c, -14, 73, dir='right').to(44, v=1.89) if level > 1 else None
    def go():
        yield from me.stand((17, 18, 8)[level - 1]); keys.say('his ends stay in ' + ('two of them', 'two of them', 'three of them')[level - 1]); yield from s.low(f1, 1); f1.way = None; f2.to(f1.x + (22 if level > 1 else 17), 75, 2)
        yield from (s.cross(f1, f2, (0, 2)) if level > 1 else s.low(f2, 0, 8)); yield from me.settle(2)
        if level > 2: me.dir = 'left'; yield from s.low(f3, 3, 2); me.dir = 'right'; yield from me.settle(2)
        keys.say('heavy: the ends clench, foes are clapped'); yield from s.clap()
        g1 = Mob(c, 180, 68).to(me.x + 30, v=4); g2 = Mob(c, 200, 74).to(me.x + 47, v=3.6) if level > 1 else g1; g3 = Mob(c, -14, 74, dir='right').to(me.x - (27, 32, 32)[level - 1], 73, (1.5, 1, .75)[level - 1])
        keys.say('lights: new ends in the next two' if level > 1 else 'light: a new end in the next'); yield from me.stand((6, 4, 0)[level - 1]); yield from (s.cross(g1, g2, (1, 2)) if level > 1 else s.low(g1, 1)); g1.way = g2.way = None
        keys.say('held: they crawl home. let go: one whip'); yield from s.home(); yield from back_to(me, 74); yield from me.stand((8, 8, 5)[level - 1])
    return film(c, go())
def hammer(f, me, reach_=30):                         # the big one's blow, with the frames it has: leans back, comes down
    f.held_ = True
    for i in range(14): f.lean = lerp(f.lean, .3 * f.f * -1, .22); f.sq = 1.05; f.shake = i > 9; yield
    f.shake = 0
    for i in range(3): f.lean = lerp(f.lean, .45 * f.f, .7); f.sq = .88; f.x += 2 * f.f; yield
    x = f.x + 15 * f.f; f.c.thud(x, f.y, 1.2)
    if (me.x - f.x) * f.f > 0 and abs(me.x - f.x) < reach_ and abs(me.y - f.y) < 11 and me.solid: f.c.go(me.struck())
    for i in range(12): f.sq = lerp(f.sq, 1, .2); yield
    f.held_ = False
def kneel(c, f, l, way=1, n=16):                      # its leg gives: it goes down on it, and forward
    f.held_ = True; f.stunned = n + 20
    for i in range(n): f.lean = lerp(f.lean, .5 * way, .25); f.sq = lerp(f.sq, .78, .3); yield
    c.thud(f.x + 6 * way, f.y, 1.1); scar(c, f.x + 5 * way, f.y + 1, l, 9, 40)
def a_big(level):
    c, me = stage_(level, 50, 72); s = Shed(me); B = Mob(c, 160, 70, True).to(98, v=1.6); f = Mob(c, 206, 74).to(120, 73, 1.5)
    def leg(m, q=0): return lambda: (B.x - 3 + q, 6)
    def bite(j): s.plant(B, j, 1, 0); s.tips[-1].at = ((-5, -8), (3, -8))[len(s.tips) % 2]; s.tips[-1].h0 = (200, -20)[len(s.tips) % 2]
    def go():
        yield from me.stand(16); keys.say('too big to lift: two ends into its leg'); yield from me.go(12); yield from wait(12); B.way = None; yield from lash(me, 1, leg(me), lambda: bite(1), bow=-.15, go=4); yield from lash(me, 3, leg(me, 3), lambda: bite(3), bow=.1, go=2)
        keys.say('heavy: the leg does what he wants'); keys.tap('heavy'); me.rig.all(h=130, bend=60, curl=330, L=.8); f.way = None
        for q in s.live: q.taut = .8
        yield from me.play(Key(TALL, 5, how='both'), Key(FIST, 3, how='into')); B.held_ = True; hopped = 0
        for hop in range(3):                          # three stumbling steps into the small one behind it, one of its own legs dragging
            B.dir = 'right'; x0 = B.x
            for i in range(7): k = EASE['both']((i + 1) / 7); B.x = x0 + 9 * k; B.lean = .24 * math.sin(k * math.pi) * (1 if hop % 2 else -.6) + .1; B.sq = 1 - .1 * math.sin(k * math.pi); B.stunned = 9; yield
            c.thud(B.x, B.y, .7); scar(c, B.x - 6, B.y + 1, 2, 6, 40)
            if abs(f.x - B.x) < 24 and not f.hidden: splash(c, f.x - 4, f.y, 8, 2, 0, 1.2); f.wreck(1.8, way=1.2)
        c.go(kneel(c, B, 2, -1)); yield from me.play(Key(FIST, 4)); yield from me.settle(4); keys.say('held: called home, then the whip'); yield from me.go(B.x - 32 - me.x, run=True)
        yield from s.home(kill=(B,)); yield from back_to(me, 50); yield from me.stand(12)
    return film(c, go())
def a_fight(level):
    c, me = stage_(level, 66, 70); s = Shed(me); f1 = Mob(c, 170, 70).to(102, v=2.6); f2 = Mob(c, 196, 76).to(122, 74, 2.6); f3 = Mob(c, -16, 72, dir='right').to(28, v=.9); B = Mob(c, 226, 64, True).to(158, 65, 1)
    def go():
        yield from me.stand(2); yield from me.go(7); keys.say('lights: each leaves an end in a foe'); yield from s.low(f1, 1); f1.way = None; yield from s.low(f2, 4, 4); f2.way = None
        me.dir = 'left'; yield from s.low(f3, 2, 1); me.dir = 'right'; keys.say('heavy: all of them into one knot'); c.go(after(30, once(lambda: B.to(me.x + 30, 66, 3)))); yield from s.clap()
        keys.say('its blow goes past him: he leaps away'); c.go(hammer(B, me)); yield from wait(9); yield from me.dash(-30); me.dir = 'right'; B.to(me.x + 40, 68, 2.2); g2 = Mob(c, 186, 74).to(me.x + 62, 74, 3.2)
        keys.say('light, then held: the stumps beat'); yield from s.low(B, 4, 2); keys.press('light'); B.way = None; yield from s.storm(12, .1, False); keys.let('light'); g1 = Mob(c, -14, 73, dir='right').to(me.x - 30, 73, 1.5); g2.to(me.x + 44, 76, 1); keys.say('held heavy: it crawls home, one whip')
        yield from s.home(extra=-8, kill=(B,)); yield from back_to(me, 66); yield from me.stand(5)
    return film(c, go())
# b: Handed Round
class Ring(Act):
    """small foes going round him from arm to arm: phi their place, w degrees a frame; each light is a push that dies down to a slow walk"""
    def __init__(s, me): super().__init__(me.c, {}, 0, 0, 'right'); s.me, s.l, s.R = me, me.level, me.rig; s.F, s.phi, s.w, s.idle, s.n, s.up, s.seen, s.stay = [], 0, 0, 0, 0, 0, {}, None; s.solid = False; me.c.acts.append(s); s.r = s.r0 = (25, 28, 31)[s.l - 1]
    def draw(s, sc): pass
    def spot(s, i, phi=None): g = math.radians((s.phi if phi is None else phi) + i * 360 / max(1, len(s.F))); return s.me.x + math.cos(g) * s.r, s.me.y + math.sin(g) * s.r * .46, math.sin(g)
    def take(s, f): f.grip = True; f.stunned = 0; f.held_ = True; s.F.append(f); f.wake = Wake(s.c, f, s.l, 6); f.k = 0; s.arm()
    def arm(s):                                       # who holds: the arm next in turn; the one after it is already reaching
        s.R.free(rate=.3)
        for i, f in enumerate(s.F):
            for m in range(2 if len(s.F) == 1 and s.R.n > 3 else 1): j = (s.n + i * 2 + m) % s.R.n; s.R.aim(j, lambda f=f, m=m: (f.x - 3 * m, s.me.y - f.y + f.lift + f.high * (.5 + .4 * m)), .15 if m == 0 else .5, .55); f.arms = getattr(f, 'arms', []); f.arms = (f.arms + [j])[-2:]
    def tick(s):
        if not s.F: return
        if s.stay is not None: d = (s.stay - s.phi + 180) % 360 - 180; s.phi += max(-14, min(14, d * .3))
        else: s.w += (s.idle - s.w) * .12; s.phi += s.w * s.me.f
        for i, f in enumerate(s.F):
            x, y, z = s.spot(i); f.k = min(1, f.k + .14); f.x, f.y = lerp(f.x, x, f.k), lerp(f.y, y, f.k); f.lift = lerp(f.lift, 7 + s.up * (.5 - .7 * z) + 2 * math.sin(s.c.t * .2 + i), .45); f.turn = 14 * math.sin(s.c.t * .35 + i) + min(60, s.w * 4) * s.me.f; f.dir = 'left' if s.c.t // 9 % 2 else 'right'
            for j in getattr(f, 'arms', []): s.R.T[j].front = z > -.2
            f.z = -.2 if z > 0 else .1
            if s.w > 5 and s.stay is None:
                if s.c.t % 2 == 0: s.c.burst('turf', f.x, f.y, 0, 1, 1.2, U(0, 360), 90, lift=1.2, shape='leaf', rest=10, glow=False)
                for o in s.c.foes:
                    if o not in s.F and not o.hidden and not o.grip and abs(o.x - f.x) < 17 and abs(o.y - f.y) < 11 and s.c.t - s.seen.get(id(o), -99) > 16:
                        s.seen[id(o)] = s.c.t; w = 1 if o.x > s.me.x else -1; o.hit(min(4, .3 * s.w) * w, up=2 + .1 * s.w, spin=8 * w, stun=20); splash(s.c, o.x - 5 * w, o.y, o.high, s.l, 0 if w > 0 else 180, .8 + s.w * .02); f.flash = 1; o.grazed = getattr(o, 'grazed', 0) + 1; o.big or o.grazed < (2, 2, 1)[s.l - 1] or o.wreck(1.8, way=.7 * w)
    def grab(s, f, j=1, key='light'):
        s.n = j; s.phi = 0 if s.me.f > 0 else 180
        def got(): s.take(f); f.flash = 2; splash(s.c, f.x, f.y, f.high, s.l, 0 if s.me.f > 0 else 180, .7)
        yield from lash(s.me, j, heart(s.me, f), got, wind=5, hold=1, go=3, bow=-.2, key=key); s.idle = 2.2; s.arm()
    def hand(s, k):                                   # a light: one arm further, faster by each
        me = s.me; keys.tap('light'); s.n += 1; s.idle = 2 + k * 1.2; yield from me.play(Key(COIL.mix(WIDE, .5), 4, how='both')); s.arm(); s.w = (13, 17, 21, 24)[min(3, k)]; b = -.16 if k % 2 else .16; yield from me.play(Key(P(sink=2, lean=b, head=(0, 0), tilt=b * 40, near=(-8, -13) if k % 2 else (5, -16), far=(12, -13), hang=dict(skirt=dict(wave=2, turn=-b * 60, far=1.1), collar=dict(turn=b * 90))), 5, 0, 'out')); yield from me.play(Key(WIDE.mix(me.rest, .4), 7, how='both'))
    def loose(s, w=6.0, n=1, spread=0, pierce=False, key=True):         # heavy: let go along the stick, as fast as it went
        me, c = s.me, s.c; f0 = me.f; keys.tap('heavy') if key else None; s.w = max(s.w, 16); a = 0 if f0 > 0 else 180; me.calm = False; me.p = COIL.mix(WIDE, .4)
        for _ in range(26):                           # it comes round to the front, and there the arm opens
            if abs(((s.phi - a + 180) % 360) - 180) < 24: break
            s.w = max(s.w, 18); yield
        F_, s.F = s.F, []; s.R.free(rate=.3); arms_ = [1, 0, 2][:n + 1]
        for i, f in enumerate(F_): f.x = me.x + (22 + 0 * i) * f0; f.y = me.y + (i - (len(F_) - 1) / 2) * 7; c.go(s.fly(f, w * (1 - .1 * i), f0, spread * (i - (len(F_) - 1) / 2), pierce))
        for j in arms_: s.R.aim(j, (me.x + s.R.K['far'] * f0, 12 + 4 * j), .1, .8); s.R.T[j].front = True
        splash(c, me.x + 24 * f0, me.y, 11, s.l, a, 1 + .15 * s.l); scar(c, me.x + 24 * f0, me.y + 2, s.l, 8, 40); yield from me.play(Key(REACH, 2, 3, 'snap'), Key(REACH, 6)); s.R.free(); yield from me.settle(7)
    def fly(s, f, w, f0, vy, pierce):
        f.stunned = 60; seen = set(); f.turn = 0
        for i in range(34):
            f.x += w * f0; f.y += vy * .5; f.lift = max(2, 7 + 3 * math.sin(i * .25)); f.turn += 23 * f0
            if s.l == 3: Fleck(s.c, 'coal', f.x - 6 * f0, f.y, f.lift + 6, -f0 * .6, U(.1, .8), 22)
            elif i % 2: Fleck(s.c, 'skin' if s.l == 1 else 'hook', f.x - 6 * f0, f.y, f.lift + 6, -f0 * .5, U(.3, .9), 22)
            hitby = [o for o in s.c.foes if o is not f and not o.hidden and not o.grip and abs(o.x - f.x) < 12 + o.w * .4 and abs(o.y - f.y) < 11 and id(o) not in seen]
            for o in hitby:
                seen.add(id(o)); s.c.stop = max(s.c.stop, 2 if len(seen) == 1 else 0); splash(s.c, o.x - 4 * f0, o.y, o.high, s.l, 0 if f0 > 0 else 180, 1.2 + .15 * s.l); o.wreck(2.4, 16, .7 * f0) if o.big and getattr(o, 'last', 0) else o.hit(3.4 * f0, up=2.8, spin=15 * f0, stun=30)
                if not o.big: s.c.go(after(5, once(lambda o=o: o.wreck(1.8, way=.8 * f0))))
            if hitby and not pierce or f.x < 6 or f.x > 170: break
            yield
        f.wreck(2, way=.5 * f0); s.c.thud(f.x, f.y, .8)
    def carousel(s, F_, n=34):                        # heavy held: all he can hold go round at once, higher and faster; let go: they fly
        me, c = s.me, s.c; f0 = me.f; keys.press('heavy', len(F_) + len(s.F)); s.phi = 0 if f0 > 0 else 180; got = len(s.F); keys.stage(got)
        yield from me.play(Key(COIL, 6, how='both')); top = {1: 0, 2: 4, 3: 9}[s.l]
        for f in F_: s.n += 1; s.R.aim(s.n, heart(me, f), -.2, .7); yield from me.play(Key(WIDE, 4, how='out')); s.take(f); got += 1; keys.stage(got); s.idle = 6; s.w = 9; yield from me.play(Key(WIDE.mix(COIL, .4), 4, how='both'))
        me.calm = False; up = me.lift
        for i in range(n):
            k = i / n; s.idle = 9 + (11 + 2 * s.l) * k; s.w = max(s.w, s.idle * .9); s.up = (6 + 3 * s.l) * k; s.r = s.r0 + 6 * min(1, k * 2); me.lift = top * EASE['both'](min(1, k * 1.6)); b = .1 * math.sin(i * .6); me.p = P(sink=1, lean=b, tilt=b * 50, near=(-9, -14 - 3 * k), far=(12, -14 - 3 * k), hang=dict(skirt=dict(far=1.12 + top * .035, wave=3), collar=dict(turn=20 * k)), phase=i * .9)
            if i % 9 == 4: s.n += 1; s.arm()
            if i % 5 == 0: scar(c, *[(x, y) for x, y, _ in [s.spot(0)]][0], s.l, 6, 40, s.phi + 90); Fleck(c, ('blade', 'blade', 'coal')[s.l - 1], me.x + U(-26, 26), me.y + U(-8, 8), 2, U(-1, 1), U(1, 2.2), 26)
            yield
        keys.let('heavy'); me.lift = 0; c.thud(me.x, me.y, .7) if top else None; yield from s.loose(5.2 + .5 * s.l, 2, 1.7, s.l == 3, key=False); s.up = 0; s.r = s.r0
def b_light(level):
    c, me = stage_(level, 82, 68); r = Ring(me); f1 = Mob(c, 190, 68).to(108, v=2.46); f2 = Mob(c, -14, 74, dir='right').to(48, 74, 1.3); f3 = Mob(c, 236, 74).to(124, 74, 2.17)
    def go():
        yield from me.stand((28, 24, 20)[level - 1]); keys.say('light: an arm takes a small one'); yield from r.grab(f1, 1); yield from me.play(Key(WIDE.mix(me.rest, .4), 6, how='both')); f1.wake.on = True; yield from wait(6)
        keys.say('each light hands it on, faster')
        for k in range((2, 3, 4)[level - 1]): yield from r.hand(k); yield from wait(5 if k == 0 else 1)
        keys.say('held: it is his shield to that side'); f2.hits and f2.to(-30, 74, 1.8); g = f3 if not f3.gone and f3.x < 142 else Mob(c, 184, 70); f3 is g or f3.to(230, 74, 2.5); g.to(me.x + 46, 69, 3); keys.press('light'); r.stay = 0; r.idle = 0; H = P(sink=3, lean=.16, near=(-4, -10), far=(8, -13), hang=dict(skirt=dict(drag=-3, wave=1.5, far=1.08), collar=dict(turn=10))); yield from me.play(Key(H, 6, how='both')); g.jab = 16
        for i in range(40):
            me.p = H; me.x += .7 if i < 30 else 0
            if i == 15: g.to(me.x + 48, 69, 2.4)
            if i == 34 and not g.hidden: g.to(200, 69, 2)
            if i in (14, 28) and not g.hidden and abs(g.x - f1.x) < 30: f1.flash = 2; f1.lv += .15; splash(c, f1.x + 8, f1.y, 12, level, 0, .8); (g.hit(2.4, up=1.6), setattr(g, 'jab', 14)) if i == 14 else g.wreck(1.8, way=.7)
            yield
        keys.let('light'); keys.say(); r.F.clear(); r.stay = None; f1.grip = None; f1.wake.on = False; f1.hit(3, up=2.5, spin=12); c.go(after(7, once(lambda: f1.wreck(1.8, way=.6))))
        f2.to(-30, 74, 1.8)
        me.rig.free(); yield from me.settle(8); yield from back_to(me, 82); yield from me.stand(12)
    return film(c, go())
def b_heavy(level):
    c, me = stage_(level, 62, 68); r = Ring(me); f1 = Mob(c, 180, 68).to(88, v=2.75); f2 = Mob(c, 236, 70).to(128, 69, 2.46); f3 = Mob(c, 260, 70).to(149, 70, 2.46) if level > 1 else None
    def go():
        yield from me.stand(18); keys.say('two lights give it speed'); yield from r.grab(f1, 1); yield from r.hand(0); yield from r.hand(level - 1); keys.say('heavy: let go, as fast as it went'); yield from r.loose(5 + level * .6, pierce=level > 1)
        G = [Mob(c, 184, 66).to(90, 66, 3.77), Mob(c, -12, 72, dir='right').to(36, 72, 2.46)] + ([Mob(c, 206, 74).to(94, 75, 3.77)] if level > 1 else []); T = [Mob(c, 206 + 0 * i, 70).to(136 + 18 * i, 70, .9) for i in range(1 if level < 3 else 2)]
        yield from me.stand(14); keys.say('held: all go round. let go: all fly'); yield from r.carousel(G, (28, 30, 31)[level - 1])
        [q.to(210, 70, 2.2) for q in T]; yield from back_to(me, 62); yield from me.stand(9)
    return film(c, go())
def round_big(me, B, l, key=True):                    # against a big one: he hands himself round it, arm by arm, low before its feet, to its back
    R = me.rig; keys.tap('light') if key else None; x0, y0 = me.x, me.y; side = 1 if B.x > me.x else -1; R.coil(0, h=150, L=1); yield from me.play(Key(COIL, 5, how='both')); end = max(30, min(138, B.x + 27 * side)); n = 15; me.solid = False
    for i in range(n):
        k = EASE['both']((i + 1) / n); me.x = lerp(x0, end, k); me.y = lerp(y0, B.y + 1, k) + 13 * math.sin(k * math.pi); me.calm = False; me.p = P(sink=2, lean=.3 * (1 - k), head=(1, 0), near=(-5, -10), far=(9, -13), hang=dict(skirt=dict(wave=3.5, drag=-4, far=1.1), collar=dict(turn=16)), phase=i * .9); q = i // 4
        R.aim(q, (B.x + side * (-8 + 8 * q), 8 + 4 * (q % 2) + me.y - B.y), .2, .6); R.aim(q + 1, (B.x + side * (2 + 8 * q), 13 + me.y - B.y), .3, .5); scar(me.c, me.x, me.y + 1, l, 5, 36) if i % 3 == 0 else None; yield
    me.solid = True; me.dir = 'left' if side > 0 else 'right'; R.free(rate=.3); me.y = round(me.y); yield from me.settle(4)
def b_big(level):
    c, me = stage_(level, 50, 68); r = Ring(me); s = Shed(me); B = Mob(c, 146, 66, True).to(82, 67, 1.0)
    def beat(j): return lash(me, [j, j + 1], [lambda: (B.x + 2, 9), lambda: (B.x, 17)], lambda: (B.hit(2 * me.f), splash(c, B.x + 6 * -me.f, B.y, 13, 2, 0 if me.f > 0 else 180, 1.2)), go=3, bow=(-.3, .5))
    def go():
        yield from me.stand(28); keys.say('too big: he hands himself round it'); c.go(hammer(B, me)); yield from me.stand(5); yield from round_big(me, B, 2); B.way = None; yield from beat(0); yield from me.settle(3); yield from beat(2); yield from me.settle(2)
        keys.say('it turns, he is round it again'); B.dir = 'right'; c.go(hammer(B, me)); yield from me.stand(4); yield from round_big(me, B, 2); B.held_ = True; keys.say('heavy: from behind, off its legs'); keys.tap('heavy'); R = me.rig; [R.coil(j, h=160, bend=-60, curl=-150, L=1.1) for j in range(4)]; yield from me.play(Key(COIL, 7, -3, 'both'))
        for j in range(4): R.aim(j, lambda j=j: (B.x + (-4, 4)[j % 2], 3 + 2 * j), (.1, -.1, .2, .3)[j], .7); R.T[j].front = True
        yield from me.play(Key(REACH, 3, 4, 'snap')); splash(c, B.x, B.y, 6, 2, 0, 1.3); x0 = B.x; c.go(kneel(c, B, 2, 1, 9)); yield from me.play(Key(P(sink=4, lean=-.34, near=(1, -12), far=(5, -12), hang=dict(skirt=dict(drag=5, far=1.2))), 9, -9, 'both'))
        R.free(); yield from s.whip(1, 36, (B,)); yield from back_to(me, 50); yield from me.stand(14)
    return film(c, go())
def b_fight(level):
    c, me = stage_(level, 74, 68); r = Ring(me); f1 = Mob(c, 170, 68).to(100, v=2.46); f2 = Mob(c, -14, 73, dir='right').to(36, 73, 1.3); f3 = Mob(c, 200, 73).to(122, 72, 2.32); B = Mob(c, 210, 64, True).to(110, 66, 1.3)
    def go():
        yield from me.stand(9); keys.say('lights: taken, handed on, faster'); yield from r.grab(f1, 1); yield from r.hand(2); yield from r.hand(3); keys.say('heavy: let go into the big one'); yield from r.loose(6.6)
        keys.say('its blow: round it, to its back'); yield from me.go(max(4, B.x - 36 - me.x), run=True); c.go(hammer(B, me)); yield from me.stand(3); yield from round_big(me, B, 3); B.way = None; yield from lash(me, [0, 1], [lambda: (B.x + 2, 9), lambda: (B.x, 18)], lambda: (B.hit(-3), splash(c, B.x - 2, B.y, 13, 3, 180, 1.1)), go=3, bow=(-.3, .5))
        G = [Mob(c, -14, 73, dir='right').to(48, 73, 2.2), Mob(c, 190, 76).to(100, 76, 3.6), Mob(c, -34, 66, dir='right').to(36, 65, 2.2)]; yield from me.dash(74 - me.x); me.dir = 'right'; B.last = 1; B.to(134, 67, .8)
        yield from me.stand(2); keys.say('held heavy: three at once, all fly'); yield from r.carousel(G, 22)
        yield from back_to(me, 74); yield from me.stand(8)
    return film(c, go())
# c: The Larder
PROF = dict(                                          # an arm of the cage as ten places, (out, up) in parts of its width and height: how it stands, waits, gapes, grips, lies flung out
    low=((.12, .26), (.22, .3), (.32, .27), (.42, .2), (.52, .11), (.61, .05), (.7, .01), (.77, 0), (.85, .05), (.86, .15)),
    arch=((.1, .3), (.19, .64), (.32, .92), (.5, 1), (.67, .87), (.81, .6), (.95, .28), (1.12, .03), (1.27, .1), (1.17, .24)),
    feel=((.1, .3), (.2, .6), (.36, .84), (.58, .98), (.82, 1.02), (1.02, .92), (1.14, .74), (1.1, .56), (.97, .52), (.92, .64)),
    open=((.12, .34), (.34, .5), (.6, .66), (.86, .86), (1.05, 1.08), (1.14, 1.3), (1.1, 1.5), (.96, 1.6), (.8, 1.58), (.7, 1.48)),
    fist=((.12, .4), (.36, .74), (.6, .9), (.76, .8), (.8, .58), (.74, .34), (.62, .12), (.46, .02), (.3, 0), (.2, .06)),
    splay=((.12, .3), (.36, .42), (.62, .4), (.88, .3), (1.1, .18), (1.3, .08), (1.48, .01), (1.62, 0), (1.76, .03), (1.8, .14)))
CAGE = {1: dict(R=26, H=31, w=(5.2, 1.3), az=((24, 1, .9), (-24, .92, 1.12), (152, 1.05, 1.02), (204, .8, .84), (-70, .9, 1)), up=1),
    2: dict(R=30, H=35, w=(6, 1.4), az=((28, 1, .86), (-6, 1.1, 1.06), (-46, .8, 1.16), (150, 1.02, 1.0), (194, .94, .86)), up=2),
    3: dict(R=36, H=40, w=(7.4, 1.8), az=((30, .96, .84), (2, 1.12, 1.0), (-44, .8, 1.2), (150, 1.02, .92), (184, .96, 1.12), (226, .8, .86)), up=2)}
GLOW = {1: 'eerw', 2: 'seerw', 3: 'ssoorw'}
class Cage(Act):
    """his arms go up, arch over his head and stand far out; w: how much of each PROF they are, want: where that goes; F: who is in it, each hung in a pocket of its own height, dark before a glow"""
    def __init__(s, me):
        super().__init__(me.c, {}, me.x, me.y, 'right'); s.me, s.l, s.rig = me, me.level, me.rig; K = CAGE[s.l]; s.R, s.H, s.w_, s.up = K['R'], K['H'], K['w'], K['up']; s.left = next(j for j, z in enumerate(K['az']) if z[0] > 90); s.A = []; s.w = dict(low=1.0); s.want = 'low'; s.rate = .3; s.on = 0; s.tw = 0; s.F = []; s.lean = 0; s.big = 1; s.stride = False; s.solid = False; me.c.acts.append(s)
        for j, (z, r, h) in enumerate(K['az']): a = Limb(); a.j, a.z, a.r, a.h, a.H, a.foot, a.step, a.at, a.k = j, z, r, h, [], None, 0, None, 0; s.A.append(a)
    def spot(s, i): e = s.F[i]; i = e['i']; t = s.c.t; k = EASE['out'](min(1, (t - e['t']) / 7)); q = ((.62, .1), (-.62, .28), (.2, .8))[i]; kick = max(0, math.sin(t * .19 + i * 2.1)) ** 6; w = s.R * s.big * (1 - .4 * s.tw); e['kick'] = kick; to = (s.me.x + q[0] * w + kick * 3 * (1 if q[0] > 0 else -1), q[1] * s.H + 1 + 1.5 * math.sin(t * .13 + i)); return lerp(e['x'], to[0], k), lerp(e['up'], to[1], k), k
    def catch(s, f): s.F.append(dict(f=f, x=f.x, up=f.lift, t=s.c.t, kick=0, d=f.dir, i=next(i for i in range(3) if all(e['i'] != i for e in s.F)))); f.hidden = f.grip = True
    def points(s, a):
        me = s.me; t = s.c.t; up = me.lift; out = []; W = s.w; R, H = s.R * a.r * s.big, s.H * a.h * (.5 + .5 * s.big); tw = s.tw
        for i in range(10):
            k = i / 9; held = any(a.j == (0, s.left, s.up)[e['i']] for e in s.F); N = lambda n: 'fist' if held and n in ('open', 'splay') else 'feel' if n == 'arch' and a.j == s.up and not s.stride and not s.tw else n; r = sum(v * PROF[N(n)][i][0] * (.84 if n == 'splay' and s.l == 3 else 1) for n, v in W.items()) * R; h = sum(v * PROF[N(n)][i][1] * ((1, .84, .66)[s.l - 1] if n == 'open' else 1) for n, v in W.items()) * H; r *= 1 - .5 * tw * math.sin(k * math.pi) ** .7; g = math.radians(a.z + tw * 190 * k); live = math.sin(k * math.pi) * 1.3
            out.append([me.x + r * math.cos(g) + s.lean * h + live * math.sin(t * .11 + a.j * 1.9 + k * 3), h + up * (1 - k * W.get('arch', 0)) ** 2 - math.sin(g) * r * .3 + live * .6 * math.cos(t * .09 + a.j), math.sin(g)])
        if s.stride:                                  # each end stays where it stands till he has gone past it, then goes over in a bow: no two at once beside each other
            hx = me.x + s.R * a.r * math.cos(math.radians(a.z)); v = 9 * (1 if me.vx > 0 else -1) * (abs(me.vx) > .2)
            if a.foot is None: a.foot = hx
            if a.step: a.step -= 1; q = 1 - a.step / 6; x = lerp(a.b0, hx + v, EASE['both'](q)); lift = 11 * math.sin(q * math.pi); a.foot = x
            else:
                lift = 0; x = a.foot
                if abs(hx + v * .3 - a.foot) > 10 and not any(o.step > 2 for o in s.A if abs(o.j - a.j) == 1): a.step = 6; a.b0 = a.foot
                if a.step == 0 and getattr(a, 'was', 0): s.set_down(a, x)
            a.was = a.step; dx = max(-20, min(20, x - hx)); [(p.__setitem__(0, p[0] + dx * (i / 7 if i < 7 else 1) ** 1.6), p.__setitem__(1, p[1] + lift * (i / 9) ** 2)) for i, p in enumerate(out)]
        else: a.foot = None; a.step = 0
        a.k += ((a.at is not None) - a.k) * (.6 if a.at else .25)
        if a.at: a.e = a.at() if callable(a.at) else a.at
        if a.k > .02:                                 # this one reaches for a place: bowed from above
            r0 = out[0]; ex, ey = a.e; d = math.dist(r0[:2], a.e)
            for i, p in enumerate(out): g = i / 9; p[0] = lerp(p[0], lerp(r0[0], ex, g), a.k); p[1] = lerp(p[1], lerp(r0[1], ey, g) + math.sin(g * math.pi) ** .8 * d * a.bow, a.k)
        for i in range(len(s.F)):                     # the arms bend out where it pushes
            x, h, k = s.spot(i); h += 6
            for p in out[2:8]:
                d = math.hypot(p[0] - x, (p[1] - h) * 1.1); m = (15 + 4 * s.F[i]['kick']) * k * (1 - tw); w = 1 if p[0] - me.x > (x - me.x) * .72 or x < me.x else -1; w = w if x > me.x else (-1 if p[0] - me.x < (x - me.x) * .72 else 1)
                if d < m: p[0] += w * (m - d) * .85
        return out
    def set_down(s, a, x): scar(s.c, x, s.me.y + 2 + a.z % 3, s.l, 4, 36); s.c.dust(x, s.me.y + 1, 3, s.me.f)
    def tick(s):
        s.x, s.y = s.me.x, s.me.y; s.on += ((s.want != 'low') - s.on) * .34
        for n in {*s.w, s.want}: s.w[n] = s.w.get(n, 0) + ((n == s.want) - s.w.get(n, 0)) * s.rate
        for a in s.A: P_ = s.points(a); a.H.append((P_, bool(a.H) and math.dist(a.H[-1][0][9][:2], P_[9][:2]) > 6 and P_[9][1] < a.H[-1][0][9][1] + 1.5 and s.tw < .05, s.c.t)); del a.H[:-6]
    def show(s): return s.on > .25
    def pocket(s, i, px):                             # the one he keeps: a crab in the dark, kicking, before the glow of his own web
        x, h, k = s.spot(i); e = s.F[i]; i = e['i']; t = s.c.t; cx, cy = round(x - s.me.x), round(-h - 6); T = GLOW[s.l]; S_ = 1 - .25 * s.tw; a, b = (12 + 2 * e['kick']) * S_, (11 + e['kick']) * S_; g_ = {}
        for X in range(-16, 17):
            for Y in range(-14, 14):
                m = math.hypot(X / a, Y / b) + (soft(X + i * 31, Y + t // 5, 9) - .5) * .5
                if m < 1.12 * k: g_[cx + X, cy + Y] = T[min(len(T) - 1, int(m * k * (.82 + .1 * math.sin(t * .2 + i)) * len(T)))]
        px.update(ink(g_)); F_ = CRAB('jab' if e['kick'] > .15 else 'walk'); q = F_[min(len(F_) - 1, int(e['kick'] * 3.9)) if e['kick'] > .15 else t // 3 % len(F_)]; q = squash(rot(q, (6, -8, -14)[i] + 9 * math.sin(t * .23 + i * 2)), .86 * S_, .88 * S_); q = q.flip() if i % 2 == 0 else q; M = dict(o='n', u='n', w='k', s='y', y='b', W='y', b='b', n='n', r='n', e='n')
        px.update({(cx + X, cy + Y + 7): M.get(v, 'k') for (X, Y), v in q.px.items()})
    def draw(s, sc):
        me, l, t = s.me, s.l, s.c.t
        if me.hidden or not s.show(): return
        back, front = {}, {}; hx, hy = me.f * (1 + 13 * me.p.lean + me.p.head[0]), -20 + me.p.sink + me.p.head[1] - me.lift; rel = lambda P_: [(p[0] - me.x, -p[1]) for p in P_]; web = {}; A = sorted(s.A, key=lambda a: sum(p[2] for p in a.H[-1][0]))
        O = sorted(s.A, key=lambda a: (a.z + 90) % 360)      # the web between the roots, its edge hung from arm to arm
        for p, q in zip(O, O[1:] + O[:1]):
            U_, V_ = curve(rel(p.H[-1][0])[:7], 14), curve(rel(q.H[-1][0])[:7], 14); n = min(len(U_), len(V_))
            if abs(p.H[-1][0][3][2] + q.H[-1][0][3][2]) > 1.5 and p.H[-1][0][3][2] > 0: continue
            for i in range(n):
                for v in range(57):
                    g = v / 56
                    if i / n < .95 - .6 * math.sin(g * math.pi) ** .6: x, y = lerp(U_[i][0], V_[i][0], g), lerp(U_[i][1], V_[i][1], g); web[round(x), round(y)] = 'n' if l == 3 and .3 < g < .7 else 'w' if l < 3 and .2 < g < .8 and i / n > .1 else 'k' if l == 3 or g > .5 else 'w'
        back.update(ink(web)); glow = {}
        for i in range(len(s.F)): s.pocket(i, glow)
        for a in A:
            P_ = a.H[-1][0]; mid = sum(p[2] for p in P_[3:]) / 7; to = front if mid > .1 else back; sw = swath(a, l, t, .84)
            if to is front and glow: back.update(glow); glow = {}
            if sw: M = ({'e': 'r', 'r': 'w'}, {'W': 'e', 'y': 'r', 'e': 'r', 'r': 'w'}, {'W': 's', 's': 'o', 'o': 'r', 'r': 'w'})[l - 1]; to.update({(x - round(me.x), y): M.get(v, v) for (x, y), v in sw.items() if y < 10 and noise2(x // 2, y // 3, t // 2) > .3})
            to.update(limbpx(rel(P_), l, t, a.j, w=s.w_, fork=False))
        back.update(glow); front = {q: v for q, v in front.items() if ((q[0] - hx) / 7.6) ** 2 + ((q[1] - hy) / 8.4) ** 2 > 1}
        sc.put(Cell(back, l == 3 or bool(s.F)), me.x, me.y, shadow=False, z=-.4); sc.put(Cell(front, l == 3), me.x, me.y, shadow=False, z=.75)
        for a in s.A: x, y = a.H[-1][0][7][:2]; y < 5 and sc.flat(Cell({(p, q): 'g' for p in range(-5, 6) for q in range(-1, 3) if (p / 5) ** 2 + ((q - .5) / 1.7) ** 2 <= 1}), x, me.y - max(-12, min(y, 0)))
    def arms(s, on): [setattr(a, 'visto', 0 if on else 1) for a in s.rig.T]
    def tips(s, size=1.0, far=1.0):                   # where the ends came down
        for a in s.A: x, y = a.H[-1][0][8][:2]; g = math.radians(a.z); scar(s.c, s.me.x + (x - s.me.x) * far, s.me.y + max(-9, min(12, -y)), s.l, round(5 * size), 42, math.degrees(math.atan2(math.sin(g) * .5, math.cos(g))))
        for w in (-1, 1): s.c.burst('turf', s.me.x + w * s.R, s.me.y + 2, 0, 4, 1.7, 0 if w > 0 else 180, 90, lift=1.6, shape='leaf', rest=14, glow=False)
    def rise(s, n=8): s.arms(True); s.want = 'arch'; s.rate = .3; yield from s.me.play(Key(P(**HANG), n, how='both', lift=4))
    def stand(s, n):
        for i in range(n): s.me.calm = False; b = math.sin(s.c.t * .16); s.me.p = P(**{**HANG, 'sink': 1 + .8 * b, 'tilt': 4 * b}); s.me.lift = 4; yield
    def fall(s, n=8):
        s.want = 'low'; s.rate = .3; s.stride = False; s.arms(False); yield from s.me.play(Key(P(sink=2, hang=dict(skirt=dict(far=1.05))), n, how='both', lift=0)); yield from s.me.settle(4)
    def over(s, *foes, key=True):                     # a light: arms up like an open hand, over them, and shut from above
        me, c = s.me, s.c; f = foes[0]
        for _ in range(40):
            if abs(f.x - me.x) < 62: break
            s.me.calm = s.want == 'low'; yield
        keys.tap('light') if key else None; f0 = 1 if f.x > me.x else -1; me.dir = 'right' if f0 > 0 else 'left'; s.arms(True); s.want = 'open'; s.rate = .3; me.solid = False
        for i in range(7): k = EASE['both']((i + 1) / 7); me.p = me.p.mix(P(**{**HANG, 'sink': 5, 'lean': -.14, 'tilt': -6}), .4); me.lift = lerp(me.lift, 0, .4); s.lean = -.1 * f0 * k; me.calm = False; yield
        x0 = me.x; mid = sum(q.x for q in foes) / len(foes); to = mid - (15 * f0 if len(foes) == 1 else 0); to = max(x0 - 48, min(x0 + 48, to)); s.c.dust(x0, me.y, 7, f0); [setattr(q, 'way', None) for q in foes]
        for i in range(8):
            k = (i + 1) / 8; me.x = lerp(x0, to, EASE['both'](k)); me.lift = 9 * math.sin(k * math.pi * .8); s.lean = f0 * .34 * math.sin(k * math.pi * .62); me.p = P(**{**HANG, 'lean': .22 * math.sin(k * math.pi), 'sink': 1}); yield
        s.want = 'arch'; s.rate = .72; s.lean = 0; yield from me.play(Key(P(**{**HANG, 'sink': 5, 'tilt': 5}), 3, how='into', lift=1)); c.thud(me.x, me.y, .6 + .12 * s.l); s.tips(); got = 0
        for q in foes:
            if not q.hidden and len(s.F) < s.l and abs(q.x - me.x) < s.R + 4: s.catch(q); got += 1; splash(c, q.x, q.y + 2, 4, s.l, -90, .6, z=-.3)
        c.stop = max(c.stop, 2) if got else c.stop; s.want = 'fist'; s.rate = .5; yield from me.play(Key(P(**{**HANG, 'sink': 5, 'tilt': 8}), 6, how='out', lift=1)); s.want = 'arch'; s.rate = .3; me.solid = True; yield from me.play(Key(P(**HANG), 5, how='both', lift=4))
    def lash(s, f, j=1, key=True, vx=3.0, kill=True): # full: a free arm goes out over his head and comes down on it
        me, c = s.me, s.c; keys.tap('light') if key else None; f0 = 1 if f.x > me.x else -1; me.dir = 'right' if f0 > 0 else 'left'; a = s.A[j]; a.bow = .1; a.at = lambda: (me.x - 12 * f0, s.H + 12); yield from me.play(Key(P(**{**HANG, 'sink': 3, 'lean': -.12, 'tilt': -6}), 6, how='both'))
        a.bow = .55; a.at = lambda: (f.x, f.high * .7 + f.lift); yield from me.play(Key(P(**{**HANG, 'lean': .16, 'tilt': 5}), 3, how='snap')); s.struck(f, f0, vx, kill); a.at = (f.x, 3); yield from me.play(Key(P(**{**HANG, 'lean': .16, 'tilt': 5}), 3)); a.at = None; yield from me.play(Key(P(**HANG), 6, how='both'))
    def struck(s, f, f0, vx=3.0, kill=True):          # what an arm's end does to whom it lands on
        c = s.c; splash(c, f.x - 3 * f0, f.y, f.high + f.lift, s.l, 0 if f0 > 0 else 180, .75); scar(c, f.x, f.y + 1, s.l, 6)
        if kill and not f.big: f.wreck(1.7, way=.7 * f0)
        else: f.hit(vx * f0, up=2.2, spin=8 * f0, stun=18)
    def walk(s, dx, run=1.5):                         # held light: high on the ends of his arms, one after another set down; who stands in the way is stepped on: taken in, or, when he is full, broken
        me, c = s.me, s.c; f0 = 1 if dx > 0 else -1; me.dir = 'right' if f0 > 0 else 'left'; n = round(abs(dx) / run); hit = set(); s.want = 'arch'; s.stride = True
        def tread(f):
            a = min(s.A, key=lambda a: abs(a.H[-1][0][9][0] - f.x) + 20 * (a.at is not None)); a.bow = .35; a.at = lambda: (f.x, 5); f.way = None; yield from wait(4)
            if len(s.F) < s.l: splash(c, f.x, f.y + 1, 5, s.l, -90, .6); s.catch(f)
            else: s.struck(f, f0)
            yield from wait(3); a.at = None
        for i in range(n):
            v = run * min(1, (i + 1) / 6, (n - i) / 6 + .2); me.x += v * f0; me.calm = False; b = math.sin(i * .3); me.lift = lerp(me.lift, 9 + 2 * b, .25); me.p = P(**{**HANG, 'lean': .1 + .04 * b, 'tilt': 5 * b, 'sink': 1 - b})
            for f in c.foes:
                if not f.hidden and not f.big and id(f) not in hit and 0 < (f.x - me.x) * f0 < s.R + 13 and abs(f.y - me.y) < 12: hit.add(id(f)); c.go(tread(f))
            yield
        s.stride = False; yield from me.play(Key(P(**HANG), 5, how='both', lift=4))
    def freed(s, w):                                  # the next one out of its pocket, there where it was seen
        x, h, _ = s.spot(0); e = s.F.pop(0); f = e['f']; f.hidden = False; f.grip = True; f.held_ = True; f.x, f.y, f.lift, f.vx, f.vu = x, s.me.y + 1, max(1, h), 0, 0; f.dir = e['d']; f.stunned = 40; return f
    def spit(s, f, w, v=6.0, fall=.35, size=1.0, to=None):         # thrown: breaks on the first it meets, or where it comes down
        c = s.c; me = s.me; W = Wake(c, f, s.l); vu = 1.6; n = 0; over = (f.x - me.x) * w < -4                 # from his far side it is swung over his head, behind it
        while n < 24:
            n += 1; f.z = -1.2 if over and abs(f.x - me.x) < 17 else 0
            if over and (f.x - me.x) * w < 2: vu = 2.2 + .3 * fall; f.lift = max(f.lift, 25 + me.lift)
            elif over: vu -= .9
            f.x += v * w; f.lift += vu; vu -= fall; f.turn += 24 * w
            o = next((o for o in c.foes if o is not f and not o.hidden and not o.grip and abs(o.x - f.x) < 10 + o.w * .5 and abs(o.y - f.y) < 13 and abs(o.lift + o.high - f.lift - f.high) < 16), None)
            if o or f.lift <= 0 or f.x < 9 or f.x > 167: break
            yield
        W.on = False; f.lift = max(0, f.lift); splash(c, f.x, f.y, f.high + f.lift, s.l, 0 if w > 0 else 180, size); f.wreck(1.7, way=.6 * w); c.thud(f.x, f.y, .7)
        if o: o.hit(4 * w) if o.big else o.wreck(1.8, way=.7 * w)
    def out(s, key=True, rest=9):                             # heavy: he shuts tight and opens: 1 one thrown ahead; 2 the second after it, on the same spot; 3 the third is brought down over his head on top of it all
        me, c = s.me, s.c; f0 = me.f; keys.tap('heavy') if key else None; s.want = 'fist'; s.rate = .4; yield from me.play(Key(P(**{**HANG, 'sink': 5, 'lean': -.16, 'tilt': -6}), 7, -3, how='both', lift=1)); n = min(2, len(s.F)); last = len(s.F) > 2
        for i in range(n):
            s.want = 'splay'; s.rate = .6; c.go(s.spit(s.freed(f0), f0, 5.6 + .5 * s.l, size=.8 + .1 * s.l)); splash(c, me.x + 17 * f0, me.y + 1, 9, s.l, 0 if f0 > 0 else 180, .6); yield from me.play(Key(P(**{**HANG, 'lean': .24, 'tilt': 5}), 3, 3, how='snap', lift=3)); s.tips(.8) if i == 0 else None; yield from me.play(Key(P(**{**HANG, 'lean': .2}), 4))
        if last:                                      # level 3: all arms go up with the last one and come down as one
            f = s.freed(f0); s.want = 'open'; s.rate = .4; x0, h0 = f.x, f.lift
            for i in range(8): k = EASE['both']((i + 1) / 8); s.lean = -.1 * f0 * k; me.p = P(**{**HANG, 'sink': 2, 'lean': -.2 * k, 'tilt': -8 * k}); f.x = lerp(x0, me.x - 6 * f0, k); f.lift = lerp(h0, 44, k); f.turn += 8; yield
            W = Wake(c, f, s.l, 7); tox = me.x + 43 * f0; x1 = f.x; [setattr(a, 'bow', .5) for a in s.A]; G = s.A[:3] if f0 > 0 else s.A[3:]; [setattr(a, 'at', (lambda f=f, q=q: (f.x + q, f.lift + 7))) for a, q in zip(G, (0, -6, 6))]; s.want = 'splay'; s.lean = 0
            for i in range(4): k = ((i + 1) / 4) ** 1.6; f.x = lerp(x1, tox, k); f.lift = 44 * (1 - k ** 1.5) + 10 * math.sin(k * math.pi); f.turn += 40; me.p = P(**{**HANG, 'sink': 1 + 3 * k, 'lean': lerp(-.2, .3, k), 'tilt': 8 * k}); yield
            W.on = False; f.lift = 0; c.stop = max(c.stop, 3); c.jolt = 3; c.thud(tox, me.y, 1.5); splash(c, tox, me.y, 7, 3, -90, 1.5); scar(c, tox, me.y + 1, 3, 13, 46); f.wreck(2.2)
            for o in near(c, tox, me.y, 19, 13): o.hit(3 * f0) if o.big else o.wreck(1.8, way=.6 * f0)
            yield from me.play(Key(P(**{**HANG, 'sink': 4, 'lean': .28, 'tilt': 8}), 5)); [setattr(a, 'at', None) for a in G]
        s.want = 'arch'; s.rate = .22; yield from me.play(Key(P(**HANG), rest, how='both', lift=4))
    def wring(s, stages, creep=0):                             # held heavy: a turn tighter with each stage; let go: the arms fly round and flat out, who is in them goes with them
        me, c = s.me, s.c; keys.press('heavy', stages); me.calm = False; s.want = 'fist'; s.rate = .3
        for q in range(stages):
            for i in range(8):
                me.x += creep; k = (q + EASE['both']((i + 1) / 8)) / stages; s.tw = k * (.62 + .11 * s.l); j = math.sin(i * 1.9) * k; me.lift = 3 + (2, 4, 12)[s.l - 1] * k; me.p = P(**{**HANG, 'tilt': 10 * k + 3 * j, 'lean': .05 * j, 'sink': 2, 'hang': dict(collar=dict(turn=40 * k))})
                if i % 4 == 0: w = (-1, 1)[i // 4 % 2]; Fleck(c, ('skin', 'hook', 'coal')[s.l - 1], me.x + w * s.R * .6, me.y + 2, 9 + 6 * U(0, 1), w * U(.8, 2), U(.6, 1.8), 26)
                yield
            keys.stage(q + 1); c.jolt = max(c.jolt, 2)
        keys.let('heavy'); f0 = me.f; tw = s.tw; s.want = 'splay'; s.rate = .62; seen = set()
        for i in range(3): s.tw = tw * (1 - (i + 1) / 3); me.lift = lerp(me.lift, 1, .6); me.p = P(**{**HANG, 'sink': 5}); yield
        c.stop = max(c.stop, 3); c.thud(me.x, me.y, 1 + .2 * s.l); s.tips(1.3, 1.1); reach_ = s.R * (1.7 if s.l < 3 else 1.5); c.jolt = max(c.jolt, s.l)
        for i in range(len(s.F)): c.go(s.spit(s.freed(0), (f0, -f0, f0)[i], 6.2 if i < 2 else 4, .3 if i < 2 else .1, .9 + .1 * s.l))
        for w in (-1, 1): splash(c, me.x + w * reach_ * .8, me.y + 2, 5, s.l, 0 if w > 0 else 180, (.9, 1.05, 1.25)[s.l - 1])
        for f in near(c, me.x, me.y, reach_ + 9, 14): w = 1 if f.x > me.x else -1; (f.hit(5 * w), splash(c, f.x - 8 * w, f.y, 11, s.l, 0 if w > 0 else 180, 1)) if f.big else f.wreck(1.8, way=.7 * w)
        yield from me.play(Key(P(**{**HANG, 'sink': 5}), 6, how='out', lift=1)); s.rate = .25
    def crush(s):                                     # he lets go of who is left: it drops out of its pocket, broken
        s.want = 'fist'; s.rate = .4; yield from s.me.play(Key(P(**{**HANG, 'sink': 4, 'tilt': 7}), 6, how='both', lift=2))
        while s.F: s.freed(0).wreck(1.1)
        s.c.thud(s.me.x, s.me.y, .5)
HANG = dict(sink=1, lean=0, head=(0, 0), near=None, far=None, hang=dict(collar=dict(turn=6)))
def c_light(level):
    c, me = stage_(level, 66, 68); b = Cage(me); f1 = Mob(c, 186, 68).to(110, v=2.46); f2 = Mob(c, -14, 69, dir='right'); f2.to((30, 40, 59)[level - 1], 69, (.33, .7, 1)[level - 1]); f3 = Mob(c, 206, 70).to(127, 69, 2.46) if level == 3 else None
    def go():
        yield from me.stand(24); keys.say('light: the arms shut over one from above' if level < 3 else 'light: one grip shuts over two at once'); yield from b.over(*((f1,) if level < 3 else (f1, f3))); keys.say(('he keeps it alive, in a glow in his arms', 'he keeps it alive. the next hangs higher', 'kept alive. the third hangs over his head')[level - 1]); yield from b.stand((14, 8, 6)[level - 1])
        g = Mob(c, 188, 68)
        if level == 1:
            g.to(me.x + 40, 68, 2.7); yield from b.stand(14); keys.say('his arms are full: now they only strike'); g.way = None; yield from b.lash(g, 1); f2.to(me.x - 40, 69, 1.4); yield from b.stand(8)
        else: yield from b.over(f2); g.to(me.x + 48, 69, 2.6); yield from b.stand(5)
        keys.say(('held: he stalks on his ends, over the next', 'held: he stalks on his ends, over the next', 'held: he stalks on, and breaks who is under')[level - 1]); keys.press('light'); d = (66 - me.x) if level == 1 else 40; yield from b.walk(d if abs(d) > 30 else -34, 1.5); keys.let('light')
        yield from b.stand(2); keys.say('let go, what he kept drops out broken'); yield from b.crush(); yield from b.fall(); yield from back_to(me, 66); yield from me.stand(8)
    return film(c, go())
def c_heavy(level):
    c, me = stage_(level, 58, 68); b = Cage(me); F_ = [Mob(c, 172 + 18 * i, 68 + i % 2).to((92, 84, 76)[level - 1] + 18 * i, v=(2.75, 2.75, 3.6)[level - 1]) for i in range(level)]; T = Mob(c, 236, 68).to(146, 68, 1.7)
    def go():
        yield from me.stand((18, 17, 8)[level - 1]); keys.say(('light: into his arms', 'light: one grip shuts over two', 'light: one grip shuts over all three')[level - 1]); yield from b.over(*F_); yield from b.stand(3 if level < 3 else 0)
        T.way = None; keys.say(('heavy: thrown out into the next', 'heavy: both, one after the other', 'heavy: two thrown, the third brought down')[level - 1]); g = Mob(c, -14, 69, dir='right').to(me.x - 38, 69, (1.7, 1.7, 1.3)[level - 1]); yield from b.out(rest=(9, 8, 5)[level - 1]); keys.say('light: the next one'); q = (43, 48, 50)[level - 1]; n = (36, 42, 46)[level - 1]; X = max(g.x, 34) + 15; L_, R_ = Mob(c, -14, 70, dir='right').to(X - q, 70, max(.6, (X - q + 14) / n)), Mob(c, 186, 69).to(X + q, 69, (186 - X - q) / n); yield from b.over(g); m = n - 26; L_.to(me.x - q, 70, max(.4, abs(me.x - q - L_.x) / m)); R_.to(me.x + q, 69, max(.4, abs(me.x + q - R_.x) / m)); yield from b.stand((5, 2, 0)[level - 1])
        keys.say('held: wrung tighter. let go: flung flat out'); yield from b.wring(level); yield from b.fall(7); yield from back_to(me, 58); yield from me.stand(7)
    return film(c, go())
def c_big(level):
    c, me = stage_(level, 52, 68); b = Cage(me); B = Mob(c, 164, 66, True).to(98, 67, 1.3); f = Mob(c, -40, 70, dir='right')
    def go():
        yield from me.stand(18); keys.say('too big to keep. its blow goes past him'); yield from b.rise(6); yield from b.stand(5); c.go(hammer(B, me, 0)); yield from b.stand(12); me.solid = False; b.lean = -.12; yield from me.play(Key(P(**{**HANG, 'lean': -.22, 'sink': 3}), 6, -14, 'out')); b.lean = 0; yield from b.stand(6); B.way = None; me.solid = True
        keys.say('light: the arms shut on its leg'); keys.tap('light'); b.want = 'open'; yield from me.play(Key(P(**{**HANG, 'sink': 4, 'lean': -.1}), 6, how='both')); b.lean = .3; yield from me.play(Key(P(**{**HANG, 'lean': .25}), 6, B.x - 31 - me.x, 'both', lift=8)); b.want = 'arch'; b.rate = .6; b.lean = 0; G = b.A[:3]
        for i, a in enumerate(G): a.bow = (.35, .5, .2)[i]; a.at = lambda i=i: (B.x - 5 + 3 * math.sin(c.t * .5 + i), 4 + 5 * i)
        yield from me.play(Key(P(**{**HANG, 'sink': 3, 'lean': .15}), 3, how='into', lift=2)); splash(c, B.x - 7, B.y, 9, 2, 0, 1); B.hit(1); B.held_ = True; B.stunned = 90; c.thud(me.x, me.y, .8); yield from me.play(Key(P(**{**HANG, 'sink': 3, 'lean': .15}), 8))
        keys.say('held heavy: its leg is wrung, it goes down'); keys.press('heavy', 2); B.shake = True; f.to(30, 70, 1.5)
        for q in range(2):
            for i in range(13): k = (q * 13 + i) / 26; me.x -= .25; me.p = P(**{**HANG, 'lean': .15 - .4 * k, 'tilt': -10 * k, 'sink': 3 + 1.5 * math.sin(i * .9)}); B.lean = -.25 * k * (1 + .3 * math.sin(i * 1.3)); i % 6 == 3 and splash(c, B.x - 7, B.y, 7, 2, (-150, -30)[q], .55); yield
            keys.stage(q + 1); c.thud(B.x, B.y, .6)
        B.shake = False; [setattr(a, 'at', None) for a in G]; c.go(kneel(c, B, 2, -1, 10)); keys.let('heavy'); keys.say('let go: all arms come down on it'); b.want = 'open'; b.rate = .35; yield from me.play(Key(P(**{**HANG, 'sink': 0, 'lean': -.2, 'tilt': -8}), 11, -4, 'both', lift=8))
        for i, a in enumerate(b.A): a.bow = .4 + .08 * i; a.at = lambda i=i: (B.x + (-9, 0, 8, -4, 5)[i], 12 + (3, 0, 4, 7, 6)[i])
        b.rate = .6; yield from me.play(Key(P(**{**HANG, 'sink': 4, 'lean': .3, 'tilt': 8}), 3, 6, 'snap', lift=0)); c.stop = 3; c.jolt = 3; splash(c, B.x, B.y, 12, 2, 0, 1.6); c.thud(B.x, B.y, 1.5); scar(c, B.x, B.y + 1, 2, 13, 44); B.wreck(2.3, 16, .7); yield from me.play(Key(P(**{**HANG, 'sink': 4, 'lean': .28, 'tilt': 8}), 6)); [setattr(a, 'at', None) for a in b.A]
        b.want = 'arch'; yield from b.over(f); keys.say('the small one he keeps, and breaks'); yield from b.stand(3); yield from b.crush(); yield from b.fall(); yield from back_to(me, 52); yield from me.stand(8)
    return film(c, go())
def c_fight(level):
    c, me = stage_(level, 82, 68); b = Cage(me); f1 = Mob(c, 172, 68).to(122, v=2); f2 = Mob(c, 200, 69).to(143, 69, 2); B = Mob(c, 236, 66, True).to(158, 66, 1.3)
    def go():
        yield from me.stand(6); keys.say('held light: he stalks, takes whom he steps on'); keys.press('light'); yield from b.rise(5); yield from b.walk(32, 1.5); keys.let('light'); yield from b.stand(2); keys.say('heavy: both thrown at the big one'); yield from b.out(rest=4); keys.say('its blow throws him back, he leaps clear'); B.to(me.x + 29, 67, 3); b.arms(False); b.want = 'low'
        c.go(hammer(B, me, 48)); G = [Mob(c, -14, 69, dir='right').to(48, 69, 1.7), Mob(c, -32, 70, dir='right').to(31, 70, 1.7)]; yield from me.play(Key(me.rest, 4, how='both', lift=0)); yield from wait(23); yield from me.dash(-max(24, me.x - 86)); me.dir = 'left'
        keys.say('light: one grip shuts over two'); [q.to(q.x + 40, q.y, 1) for q in G]; B.to(134, 67, .8); yield from b.over(*G); B.to(me.x + 57, 67, 1.9); 
        keys.say('held heavy: three turns, then flung flat out'); yield from b.wring(3, .45); B.hidden or (splash(c, B.x, B.y, 12, 3, 0, 1.5), B.wreck(2.4, 16, .7)); yield from b.fall(7); yield from back_to(me, 82); yield from me.stand(6)
    return film(c, go())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight)
LEVELS = dict(a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,))
