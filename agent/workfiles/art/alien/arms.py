# arms.py: weapon 3, the Red Arms on the skirt body: a rig of living limbs whose ends are coals; sets a The Torch, b The Coal, c He Goes Round
import keys
from scene import *
import body, mob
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
    if l < 3 and whole and N > 6:                     # a coal sits in the end
        x, y = round(way[-1][0]), round(way[-1][1]); a, b = round(way[-4][0]), round(way[-4][1]); px[a, b] = 'r'; px[x, y] = 's' if (t // 6 + j) % 3 else 'W'; px[x + (l > 1), y + 1] = 'o'; px[x - 1, y] = 'o'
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
            a = Limb(); a.j, a.k, a.to, a.e, a.at, a.bow, a.cut, a.cutto, a.vis, a.visto, a.front, a.ov, a.H, a.own = j, 0, 0, None, None, .2, 1, 1, 1, 1, STAND[s.l][j][0] > 0, None, [], None; a.q = None; a.hot = 0; s.T.append(a)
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
        c = s.c; every = (26, 31, 9)[s.l - 1]
        if (c.t + a.j * 7) % every == 0 or fast and c.t % 4 == a.j % 4: Fleck(c, 'coal' if a.hot else ('skin', 'hook', 'coal')[s.l - 1], e[0], s.y, e[1], U(-.4, .4) - s.me.vx * .3, U(.1, .5), (34, 24, 26)[s.l - 1])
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
            z = .7 if a.front else -.4; sw = swath(a, 3 if a.hot else s.l, t, (.86 if a.hot else .8) if s.spin_ else .88 if a.hot or s.l == 3 else .74)
            hx, hy = me.f * (1 + 13 * me.p.lean + me.p.head[0]), -20 + me.p.sink + me.p.head[1] - me.lift; free_ = lambda px: px if not a.front else {q: v for q, v in px.items() if ((q[0] - hx) / 7.6) ** 2 + ((q[1] - hy) / 8.4) ** 2 > 1}      # his face is never covered
            if sw: sc.put(Cell(free_({(x - round(me.x), y): v for (x, y), v in sw.items() if y <= 7 and (s.spin_ or (x - me.x) * me.f > 1)}), True), me.x, me.y, shadow=False, z=z - .05)
            px = limbpx([(x - me.x, -y) for x, y in a.H[-1][0]], s.l, t, a.j, a.cut); sc.put(Cell(free_(px), s.l == 3), me.x, me.y, shadow=False, z=z)
            if a.own: a.own(sc, a.H[-1][0], z)
            if a.hot and a.vis > .5:                  # the fire at its end: stands and licks, or streams out behind when the arm is thrown
                e = a.H[-1][0][9]; o = a.H[-2][0][9] if len(a.H) > 1 else e; vx, vy = e[0] - o[0], e[1] - o[1]; v = math.hypot(vx, vy); h = (6, 10, 15)[a.hot - 1]; q = comet(min(h * 1.5, 4 + v), h * .7, math.degrees(math.atan2(-vy, vx)), t, a.j) if v > 4 else tongue(h, None, t, a.j, -vx * 1.5)
                sc.put(Cell(free_({(x + round(e[0] - me.x), y + round(-e[1]) + (v <= 4)): c for (x, y), c in q.items()}), True), me.x, me.y, shadow=False, z=z + .03)
    def bowed(s, sc, t):                              # level 3: the grass lies down away from him
        px = {}
        for i in range(17):
            g = i / 17 * math.tau + .13 * math.sin(i * 7); r = 20 + 3 * math.sin(i * 5.1) + 1.5 * math.sin(t * .09 + i)
            for q in range(6 + i % 3): x, y = round(math.cos(g + q * .03) * (r + q)), round(math.sin(g + q * .03) * (r + q) * .42 + q * .2); px[x, y] = 'g'; px.setdefault((x, y + 1), 'n' if 0 < q < 4 else 'g')
        sc.flat(Cell(px), s.me.x, s.me.y)
def swath(a, l, t, g0=.42):                                   # the arm smears itself: what its outer half went over in the last frames, by level. world x, y from his ground
    H = [h for h in a.H if t - h[2] <= (2 if a.hot else 4)] if a.k > .75 or not a.hot else []; px = {}; M = [(p, q) for p, q in zip(H, H[1:]) if q[1]]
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
class Wake(Act):                                      # the way of a burning body: a torn tail of fire, wider with each stack, cut into three by level 2's hooks
    def __init__(s, c, foe, l, n=5): super().__init__(c, {}, 0, 0, 'right'); s.foe, s.l, s.nn = foe, l, n; s.H = []; s.on = True; s.solid = False; c.acts.append(s)
    def tick(s): f = s.foe; s.H.append((f.x, f.y - f.high * .8 - f.lift, f.y)); del s.H[:-s.nn]
    def draw(s, sc):
        H = s.H; f = s.foe
        if not s.on or f.hidden or len(H) < 3 or math.dist(H[0][:2], H[-1][:2]) < 4.2 * len(H): return
        way = curve([h[:2] for h in H]); N = len(way); px = {}; b = getattr(f, 'burn', 0); T = 'Wsorw' if b > 1 else 'sorrw' if b else 'erwww'; W_ = 3 + 1.1 * b
        for i, (x, y) in enumerate(way):
            k = i / N; a, e = way[max(0, i - 1)], way[min(N - 1, i + 1)]; m = math.dist(a, e) or 1; ux, uy = -(e[1] - a[1]) / m, (e[0] - a[0]) / m; h = W_ * k ** .7; q = -h
            while q <= h:
                X, Y = round(x + ux * q), round(y + uy * q); z = soft(X, Y, 7)
                if z < k * 1.5 and not (s.l == 2 and abs(q) % 3.4 < .8): px[X - round(f.x), Y - round(f.y)] = T[min(len(T) - 1, int((1 - k + abs(q) / W_ * .35) * len(T)))]
                q += .6
        sc.put(Cell(edged({q: v for q, v in px.items() if q[1] < 4}), True), f.x, f.y, shadow=False, z=-.3)
# fire: one drawn tongue, its edge wine red, never a cloud
def edged(px, c='w'): out = dict(px); [out.setdefault((x + a, y + b), c) for x, y in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]; return out
def tongue(h, w=None, t=0, seed=0, drag=0):           # stands on 0,0: fat low down, its tip licks about and is torn off; drag: px its tip is blown aside
    w = w or 2.6 + h * .46; px = {}; H = math.ceil(h)
    for y in range(H + 1):
        u = y / h; hw = w / 2 * min(1, (u + .16) * 2.6) ** .6 * max(0, 1 - u) ** .6 * 1.2; mid = drag * u ** 1.5 + u ** 1.3 * h * .26 * math.sin(t * .55 + seed - u * 2.6)
        for x in range(math.floor(mid - hw), math.ceil(mid + hw) + 1):
            a = abs(x - mid) / max(.5, hw)
            if a <= 1: v = u * .82 + a * .42 + (.12 if x < mid else 0); px[x, -y] = 'W' if v < .3 and h > 8 else 's' if v < .52 else 'o' if v < .86 else 'r'
    p = (t * 2 + seed * 7) % 13                       # a lick breaks off its tip and goes out
    if h > 6 and p < 7: x = round(drag * 1.15 + h * .26 * math.sin(t * .55 + seed - 2.6)); y = -H - 1 - round(p * .6); px[x, y] = px[x, y - 1] = 'o' if p < 4 else 'r'
    return edged(px)
def comet(L, w, ang, t=0, seed=0):                    # fire in flight: round and white ahead, its tail licks
    def fn(u, v):
        if u > w * .5 or u < -L: return
        k = max(0, -u) / L; hw = w / 2 * (math.sqrt(max(0, 1 - (u / (w / 2)) ** 2)) if u > 0 else (1 - k) ** .62); a = abs(v - math.sin(t * .9 + seed - k * 5) * k * w * .45) / max(.4, hw)
        if a <= 1: m = k * .85 + a * .38; return 'W' if m < .3 else 's' if m < .52 else 'o' if m < .86 else 'r'
    return edged(shape(fn, ang, (L + 2, w + 2)))
class Blaze(Act):                                     # fire that stands on the turf: catches, burns, sinks into its own black print
    def __init__(s, c, x, y, h=8, life=26, wait=0, vx=0, vy=0, r=3, z=0): super().__init__(c, {}, x, y, 'right'); s.h, s.life, s.t, s.vx, s.vy, s.r, s.z, s.seed = h, life, -wait, vx, vy, r, z, U(0, 9); s.solid = False; c.acts.append(s)
    def tick(s):
        s.t += 1
        if s.t < 0: return
        s.x += s.vx; s.y += s.vy; s.vx *= .97; s.vy *= .97
        if s.t == 0: scar(s.c, s.x, s.y + 1, 3, s.r, s.life + 10)
        if s.t % 9 == 5 and s.h > 7 and s.t < s.life: Fleck(s.c, 'coal', s.x, s.y, s.h * .7, U(-.3, .3), U(.3, .7), 16)
    def draw(s, sc):
        k = s.t / s.life
        if k < 0 or k >= 1: return
        h = s.h * min(1, (s.t + 1) / 3) * (1 - max(0, (k - .5) / .5) ** 1.4) * (1 + .08 * math.sin(s.t * .8 + s.seed))
        if h > 1.6: sc.put(Cell(tongue(h, None, s.t, s.seed, -s.vx * 1.6), True), s.x, s.y, shadow=False, z=s.z)
def blast(c, x, y, size=1.0, up=0):                   # a crown of flames bursts out of the spot, tall behind, low before
    t0 = c.t; n = round(6 + 3 * size); S_ = [(i / n * math.tau + U(-.25, .25), U(.65, 1.2), U(0, 9)) for i in range(n)]; scar(c, x, y + 1, 3, round(6 + 5 * size), 44); c.jolt = max(c.jolt, round(1 + 2 * size)); c.lit(x, y, 26 * size, 4, 's')
    def d(sc, t):
        k = t - t0
        if k > 10: return
        H = (10, 18, 21, 19, 16, 13, 10, 8, 6, 4, 2)[k] * size; R = (4, 9, 13, 15, 16.5, 17.5, 18, 18.5, 19, 19, 19)[k] * size
        for g, m, s in S_: sc.put(Cell(tongue(max(2, H * m * (1 if math.sin(g) < .3 else .62)), None, t, s, math.cos(g) * H * .5), True), x + math.cos(g) * R, y + math.sin(g) * R * .4, lift=up, shadow=False, z=.3)
        if k < 6: sc.put(Cell(tongue(H * 1.35, H * .8, t, 1), True), x, y - 3, lift=up, shadow=False, z=.2)
    c.each.append(d)
    for i in range(round(5 * size)): g = U(0, math.tau); Fleck(c, 'coal', x + math.cos(g) * 8, y + math.sin(g) * 3, up + 6, math.cos(g) * U(1, 2.8), U(.6, 2), 24, math.sin(g) * .6)
class Alive:
    """what all foes here share: burn, 0 to 3 flames standing on them; carried: held in their hurt frame; doom: thrown, they break where they come down; 17 px of their own"""
    burn = 0; lit = -99; carried = False; doom = False; gone = False; jab = -1; quake = 0
    def light(s, n=1, most=3):
        if s.hidden: return
        s.burn = min(most, s.burn + n); s.lit = s.c.t; s.quake = 5
    def hurt(s): return CRAB('hurt')[1] if not isinstance(s, mob.Mob) else mob.frames(s.kind, 'hurt')[0]
    def cell(s):
        if s.carried: q = s.hurt(); return Cell(dict((q.flip() if s.f < 0 else q).px), True)
        if s.jab > 0 and s.stunned <= 0 and not s.big:
            if not isinstance(s, mob.Mob): J = CRAB('jab'); q = J[min(len(J) - 1, int((1 - s.jab / 16) * len(J)))]; return q.flip() if s.f < 0 else q
        return super().cell()
    def hit(s, vx=1.5, vy=0, up=0, stun=14, **k): super().hit(vx, vy, up, stun, 0, None, 1, False); s.jab = -1; s.quake = 4
    def tick(s):
        was = s.lift; super().tick(); s.jab -= 1; s.quake -= 1; s.shake = s.quake > 0; s.turn = s.lean = 0; s.sq = 1
        if s.burn and not s.hidden and (s.c.t + s.seed_) % (13 - 3 * s.burn) == 0: Fleck(s.c, 'coal', s.x + U(-5, 5), s.y, s.high + s.lift + 6, U(-.3, .3), .5, 14)
        if s.grip or s.hidden: return
        if s.doom and was > 0 and s.lift <= 0: s.wreck(1.7, way=.4 * (1 if s.vx > 0 else -1)); return
        if s.lift > 0: return
        for o in s.c.foes:
            d = s.x - o.x; m = 17 + 5 * (s.big or o.big)
            if o is not s and not o.hidden and not o.grip and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 7: s.x += (1 if d > 0 or d == 0 and id(s) > id(o) else -1) * min(1, (m - abs(d)) * .3) * (.3 if s.big else 1)
    seed_ = 0
    def draw(s, sc):
        if s.hidden: return
        super().draw(sc); t = s.c.t; new = max(0, 1 - (t - s.lit) / 7); vx = s.x - getattr(s, 'x_', s.x); s.x_ = s.x; w = 1.5 if s.big else 1; n = s.burn; drag = max(-7, min(7, -vx * 1.6))
        for i in range(n):                            # a flame a stack, as the game sets them on a body
            u = (i + .5) / n - .5; h = ((8, 7.5, 7.5)[n - 1] + (3 if i == n // 2 and n > 1 else 0)) * (1.15 if s.big else 1) * (1 + .6 * new * (i == n - 1)); x = u * (19 * w if n > 1 else 0) - 1; sc.put(Cell(tongue(h, None, t, i * 2.3 + s.seed_, drag), True), s.x + x * s.f, s.y, lift=s.lift + s.high * (.62 if i % 2 else .85), shadow=False, z=s.z + .12)
    def to(s, x, y=None, v=.9): s.way = (x, s.y if y is None else y); s.speed = v; return s
    def wreck(s, power=1.8, n=10, way=0):
        if s.hidden: return
        s.grip = None; s.stunned = 0; s.carried = False; s.over.clear(); s.gone = True; shatter(s.c, s, n, power, None, 1.9, 20, 3, way); s.c.burst('ember', s.x, s.y, s.high, 7, 2.2, lift=1.5, life=14)
        if s.burn: blast(s.c, s.x, s.y, .3 + .1 * s.burn)
        else: s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 13, vu=.5)
class Crab(Alive, Foe): pass
class Other(Alive, mob.Mob): pass
def new(c, x, y, kind='crab', way=None, v=1.4, **k):
    f = Crab(c, x, y, **k) if kind == 'crab' else Other(c, x, y, kind, **k); f.seed_ = len(c.foes) * 3; f.dir = 'right' if x < 80 else 'left'
    return f.to(*way, v=v) if way else f
def strikes(f, me, far=30, wind=12, vy=0):            # a blow with the frames the game has: the ogre's club, the cobra's bite, the crab's claw
    f.way = None; f.dir = 'right' if me.x > f.x else 'left'; big = f.big
    if big: f.show = 'wind'
    else: f.jab = 16
    for i in range(wind): f.quake = 2 if i > wind - 4 else 0; yield
    f.show = 'hit' if big else None; w = f.f
    if big: x = f.x + 24 * w; f.c.thud(x, f.y, .8)
    if me.solid and (me.x - f.x) * w > 0 and abs(me.x - f.x) < far and abs(me.y - f.y) < 11: f.c.go(me.struck())
    for i in range(12): yield
    f.show = None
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
def walk(me, dx, dy=0, run=False, hold=None): keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); yield from me.go(dx, dy, run=run, hold=hold); keys.stick()
def back_to(me, x, n=8, y=None):                      # he pours home, turns to the right and stands
    y = me.y if y is None else y
    if abs(x - me.x) + abs(y - me.y) > 4: yield from walk(me, x - me.x, y - me.y, abs(x - me.x) > 34)
    me.x, me.y = x, y; me.dir = 'right'; yield from me.settle(n)
def once(fn): fn(); yield
def burn_out(c, *keep):                               # who still burns is eaten up by it, who does not walks off
    left = [f for f in c.foes if not f.hidden and not f.doom and f not in keep]
    for i, f in enumerate(f for f in left if f.burn): f.way = None; f.grip = None; f.lit = c.t + 3 + 5 * i; f.quake = 12 + 5 * i; c.go(after(8 + 5 * i, once(lambda f=f: f.wreck(1.3))))
    for f in left: f.burn or f.to(200 if f.x > c.me.x else -30, v=2.4)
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
# the high walk of the old Larder: arms arch over him and stand far out, one after another is set down
PROF = dict(                                          # an arm of the cage as ten places, (out, up) in parts of its width and height: how it stands, waits, gapes, grips, lies flung out
    low=((.12, .26), (.22, .3), (.32, .27), (.42, .2), (.52, .11), (.61, .05), (.7, .01), (.77, 0), (.85, .05), (.86, .15)),
    arch=((.1, .3), (.19, .64), (.32, .92), (.5, 1), (.67, .87), (.81, .6), (.95, .28), (1.12, .03), (1.27, .1), (1.17, .24)),
    feel=((.1, .3), (.2, .6), (.36, .84), (.58, .98), (.82, 1.02), (1.02, .92), (1.14, .74), (1.1, .56), (.97, .52), (.92, .64)),
    open=((.12, .34), (.34, .5), (.6, .66), (.86, .86), (1.05, 1.08), (1.14, 1.3), (1.1, 1.5), (.96, 1.6), (.8, 1.58), (.7, 1.48)),
    fist=((.12, .4), (.36, .74), (.6, .9), (.76, .8), (.8, .58), (.74, .34), (.62, .12), (.46, .02), (.3, 0), (.2, .06)),
    splay=((.12, .3), (.36, .42), (.62, .4), (.88, .3), (1.1, .18), (1.3, .08), (1.48, .01), (1.62, 0), (1.76, .03), (1.8, .14)))
SPAN = {1: dict(R=26, H=31, w=(5.2, 1.3), az=((24, 1, .9), (-24, .92, 1.12), (152, 1.05, 1.02), (204, .8, .84), (-70, .9, 1))),
    2: dict(R=30, H=35, w=(6, 1.4), az=((28, 1, .86), (-6, 1.1, 1.06), (-46, .8, 1.16), (150, 1.02, 1.0), (194, .94, .86))),
    3: dict(R=36, H=40, w=(7.4, 1.8), az=((30, .96, .84), (2, 1.12, 1.0), (-44, .8, 1.2), (150, 1.02, .92), (184, .96, 1.12), (226, .8, .86)))}
HANG = dict(sink=1, lean=0, head=(0, 0), near=None, far=None, hang=dict(collar=dict(turn=6)))
class Stalk(Act):
    """his arms as legs: w: how much of each PROF they are, want: where that goes; an arm with .at reaches for a place instead"""
    def __init__(s, me):
        super().__init__(me.c, {}, me.x, me.y, 'right'); s.me, s.l, s.rig = me, me.level, me.rig; K = SPAN[s.l]; s.R, s.H, s.w_ = K['R'], K['H'], K['w']; s.A = []; s.w = dict(low=1.0); s.want = 'low'; s.rate = .3; s.on = 0; s.stride = False; s.solid = False; s.high = 9; s.lit = False; me.c.acts.append(s)
        for j, (z, r, h) in enumerate(K['az']): a = Limb(); a.j, a.z, a.r, a.h, a.H, a.foot, a.step, a.at, a.k, a.hot = j, z, r, h, [], None, 0, None, 0, 0; a.bow = .3; s.A.append(a)
    def points(s, a):
        me = s.me; t = s.c.t; up = me.lift; out = []; W = s.w; R, H = s.R * a.r, s.H * a.h; f = me.f
        for i in range(10):
            k = i / 9; r = sum(v * PROF[n][i][0] * (.84 if n == 'splay' and s.l == 3 else 1) for n, v in W.items()) * R; h = sum(v * PROF[n][i][1] for n, v in W.items()) * H; g = math.radians(a.z); live = math.sin(k * math.pi) * 1.3
            out.append([me.x + f * r * math.cos(g) + live * math.sin(t * .11 + a.j * 1.9 + k * 3), h + up * (1 - k * W.get('arch', 0)) ** 2 - math.sin(g) * r * .3 + live * .6 * math.cos(t * .09 + a.j), math.sin(g)])
        if s.stride:                                  # each end stays where it stands till he has gone past it, then goes over in a bow: no two at once beside each other
            hx = me.x + f * s.R * a.r * math.cos(math.radians(a.z)); v = 9 * (1 if me.vx > 0 else -1) * (abs(me.vx) > .2)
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
        return out
    def set_down(s, a, x): y = s.me.y + 2 + a.z % 3; scar(s.c, x, y, s.l, 4, 36); s.c.dust(x, s.me.y + 1, 3, s.me.f); s.lit and a.j % 2 and Blaze(s.c, x, y, 4 + s.l, 16, r=2)
    def tick(s):
        s.x, s.y = s.me.x, s.me.y; s.on += ((s.want != 'low') - s.on) * .34
        for n in {*s.w, s.want}: s.w[n] = s.w.get(n, 0) + ((n == s.want) - s.w.get(n, 0)) * s.rate
        for a in s.A: P_ = s.points(a); a.H.append((P_, bool(a.H) and math.dist(a.H[-1][0][9][:2], P_[9][:2]) > 6 and P_[9][1] < a.H[-1][0][9][1] + 1.5, s.c.t)); del a.H[:-6]
    def draw(s, sc):
        me, l, t = s.me, s.l, s.c.t
        if me.hidden or s.on <= .25: return
        back, front = {}, {}; hx, hy = me.f * (1 + 13 * me.p.lean + me.p.head[0]), -20 + me.p.sink + me.p.head[1] - me.lift; rel = lambda P_: [(p[0] - me.x, -p[1]) for p in P_]; web = {}; A = sorted(s.A, key=lambda a: sum(p[2] for p in a.H[-1][0]))
        O = sorted(s.A, key=lambda a: (a.z + 90) % 360)      # the web between the roots, its edge hung from arm to arm
        for p, q in zip(O, O[1:] + O[:1]):
            U_, V_ = curve(rel(p.H[-1][0])[:7], 14), curve(rel(q.H[-1][0])[:7], 14); n = min(len(U_), len(V_))
            if abs(p.H[-1][0][3][2] + q.H[-1][0][3][2]) > 1.5 and p.H[-1][0][3][2] > 0 or p.k > .3 or q.k > .3: continue
            for i in range(n):
                for v in range(57):
                    g = v / 56
                    if i / n < .95 - .6 * math.sin(g * math.pi) ** .6: x, y = lerp(U_[i][0], V_[i][0], g), lerp(U_[i][1], V_[i][1], g); web[round(x), round(y)] = 'n' if l == 3 and .3 < g < .7 else 'w' if l < 3 and .2 < g < .8 and i / n > .1 else 'k' if l == 3 or g > .5 else 'w'
        back.update(ink(web))
        for a in A:
            P_ = a.H[-1][0]; mid = sum(p[2] for p in P_[3:]) / 7; to = front if mid > .1 else back; to.update(limbpx(rel(P_), l, t, a.j, w=s.w_, fork=False))
        front = {q: v for q, v in front.items() if ((q[0] - hx) / 7.6) ** 2 + ((q[1] - hy) / 8.4) ** 2 > 1}
        sc.put(Cell(back, l == 3), me.x, me.y, shadow=False, z=-.4); sc.put(Cell(front, l == 3), me.x, me.y, shadow=False, z=.75)
        for a in s.A: x, y = a.H[-1][0][7][:2]; y < 5 and sc.flat(Cell({(p, q): 'g' for p in range(-5, 6) for q in range(-1, 3) if (p / 5) ** 2 + ((q - .5) / 1.7) ** 2 <= 1}), x, me.y - max(-12, min(y, 0)))
    def arms(s, on): [setattr(a, 'visto', 0 if on else 1) for a in s.rig.T]
    def rise(s, n=8, lift=4): s.high = lift + 5; s.arms(True); s.want = 'arch'; s.rate = .3; yield from s.me.play(Key(P(**HANG), n, how='both', lift=lift))
    def fall(s, n=7):
        s.want = 'low'; s.rate = .34; s.stride = False; s.arms(False); [setattr(a, 'at', None) for a in s.A]; yield from s.me.play(Key(P(sink=2, hang=dict(skirt=dict(far=1.05))), n, how='both', lift=0)); yield from s.me.settle(3)
    def walk(s, dx, run=1.5, each=None):              # high over the grass; each(i) runs every frame
        me = s.me; f0 = 1 if dx > 0 else -1; me.dir = 'right' if f0 > 0 else 'left'; n = round(abs(dx) / run); s.want = 'arch'; s.stride = True; keys.stick(f0)
        for i in range(n):
            v = run * min(1, (i + 1) / 6, (n - i) / 6 + .2); me.x += v * f0; me.calm = False; b = math.sin(i * .3); me.lift = lerp(me.lift, s.high + 2 * b, .25); me.p = P(**{**HANG, 'lean': .1 + .04 * b, 'tilt': 5 * b, 'sink': 1 - b}); each(i) if each else None; yield
        keys.stick(); s.stride = False
def touched(c, f, l, vx, up=1.6, n=1, kill=False):    # fire or a burning body meets a foe: struck, one flame more
    f.light(n); splash(c, f.x - 5 * (1 if vx > 0 else -1), f.y, f.high + f.lift, 3, 0 if vx > 0 else 180, .7); f.hit(vx, up=up, stun=22); f.doom = kill and not f.big; f.way = f.way if f.big else None
LEANS = P(sink=3, lean=.16, near=(-4, -10), far=(8, -13), hang=dict(skirt=dict(drag=-3, wave=1.5, far=1.08), collar=dict(turn=10)))
# a: The Torch
class Torch(Act):
    """small foes going round him from arm to arm; each pass a free arm's coal end is pressed into them: one flame more. phi their place in degrees, 0 to his right, 90 before him"""
    def __init__(s, me): super().__init__(me.c, {}, 0, 0, 'right'); s.me, s.c, s.l, s.R = me, me.c, me.level, me.rig; s.F, s.phi, s.n, s.up, s.k, s.fast = [], 0, 0, 0, 0, 0; s.still = False; s.met = {}; s.solid = False; s.r = s.r0 = (26, 29, 32)[s.l - 1]; me.c.acts.append(s)
    def draw(s, sc): pass
    def spot(s, i): g = math.radians(s.phi + i * 360 / max(1, len(s.F))); return s.me.x + math.cos(g) * s.r, s.me.y + math.sin(g) * s.r * .46, math.sin(g)
    def take(s, f): f.grip = True; f.stunned = 0; f.held_ = f.carried = True; f.way = None; s.F.append(f); f.wake = Wake(s.c, f, s.l); f.k = 0; s.arm()
    def arm(s):                                       # who holds: the arm next in turn; the one after it is already reaching
        s.R.free(rate=.3)
        for i, f in enumerate(s.F):
            f.arms = []
            for m in range(2 if len(s.F) == 1 and s.R.n > 3 else 1): j = (s.n + i * 2 + m) % s.R.n; s.R.aim(j, lambda f=f, m=m: (f.x - 3 * m, s.me.y - f.y + f.lift + f.high * (.5 + .4 * m)), .15 if m == 0 else .5, .55); f.arms.append(j)
    def tick(s):
        if not s.F or s.still: return
        for i, f in enumerate(s.F):
            x, y, z = s.spot(i); f.k = min(1, f.k + .16); vx = x - f.x; f.x, f.y = lerp(f.x, x, f.k), lerp(f.y, y, f.k); f.lift = lerp(f.lift, 7 + s.up * (.5 - .7 * z) + 1.5 * math.sin(s.c.t * .2 + i), .45); f.dir = 'left' if z > .05 else 'right' if z < -.05 else f.dir; f.z = -.2 if z > 0 else .1
            for j in f.arms: s.R.T[j].front = z > -.2
            if s.fast > 5:
                if s.l == 3 and f.burn > 1 and s.c.t % 2 == 0: Blaze(s.c, f.x, f.y + 1, 6, 22, r=2)      # level 3: its way burns on
                elif s.c.t % 2 == 0: s.c.burst('turf', f.x, f.y, 0, 1, 1.2, U(0, 360), 90, lift=1.2, shape='leaf', rest=10, glow=False)
                for o in s.c.foes:
                    if o not in s.F and not o.hidden and not o.grip and abs(o.x - f.x) < 17 + 5 * o.big and abs(o.y - f.y) < 11 and s.c.t - s.met.get(id(o), -99) > 11: s.met[id(o)] = s.c.t; w = 1 if o.x > s.me.x else -1; touched(s.c, o, s.l, 3.4 * w, 2.4, kill=o.burn > 0)
    def grab(s, f, j=1, key='light'):
        s.n = j; s.phi = 0 if s.me.f > 0 else 180
        def got(): s.take(f); f.quake = 5; splash(s.c, f.x, f.y, f.high, s.l, 0 if s.me.f > 0 else 180, .7)
        yield from lash(s.me, j, heart(s.me, f), got, wind=5, hold=2, go=3, bow=-.2, key=key)
    def press(s, i=0):                                # a coal end goes in: hiss, one flame more
        f = s.F[i]; j = next(j for j in range(s.n + 2, s.n + 2 + s.R.n) if j % s.R.n not in [q for g in s.F for q in g.arms]) % s.R.n if s.R.n > len(s.F) else s.n; s.R.T[j].hot = 1; s.R.aim(j, heart(s.me, f), .45, .85); yield; yield; f.light(); splash(s.c, f.x, f.y + 1, f.high + f.lift, 3, -90, .7); yield; yield; s.R.T[j].hot = 0; s.R.free(j)
    def hand(s, key=True):                            # a light: once round him, from arm to arm, the coal end waits for it in front
        me = s.me; s.k += 1; n = (18, 15, 13)[min(2, s.k - 1)]; p0 = s.phi; f0 = me.f; key and keys.tap('light'); me.calm = False; s.n += 1; s.arm()
        for i in range(n):
            t = (i + 1) / n; e = lerp(t, EASE['both'](t), .6); was = s.phi; s.phi = p0 + 360 * e * f0; s.fast = abs(s.phi - was) / 3; b = .15 * math.cos(math.radians(s.phi)); me.p = P(sink=2, lean=-b * f0, head=(0, 0), tilt=b * 30, near=(-8, -13), far=(12, -13), hang=dict(skirt=dict(wave=2.4, turn=b * 50, far=1.12), collar=dict(turn=-b * 80)), phase=i * .8)
            if i == n // 2: s.n += 1; s.arm()
            if i == n - 5: s.c.go(s.press())
            yield
        s.phi = p0; s.fast = 0; yield from me.play(Key(WIDE.mix(me.rest, .5), 3, how='both'))
    def loose(s, w=5.6, key=True):                    # heavy: let go along the stick
        me, c = s.me, s.c; f0 = me.f; keys.tap('heavy') if key else None; keys.stick(f0); a = 0 if f0 > 0 else 180; me.calm = False; d0 = (a - s.phi) % 360 * f0 % 360; n = 9; p0 = s.phi
        for i in range(n): s.phi = p0 + (360 * (1 if len(s.F) == 1 else 1)) * EASE['into']((i + 1) / n) * f0; s.fast = 6; me.p = COIL.mix(WIDE, i / n); yield
        F_, s.F = s.F, []; s.fast = 0; s.R.free(rate=.3); m_ = (len(F_) - 1) / 2
        for i, f in enumerate(F_): f.x = me.x + 24 * f0; f.y = me.y + (i - m_) * 9; c.go(s.fly(f, w * (1 - .16 * i), f0, (i - m_) * .7))
        for j in [1, 0, 2][:len(F_) + 1]: s.R.aim(j, (me.x + s.R.K['far'] * f0, 12 + 4 * j), .1, .8); s.R.T[j % s.R.n].front = True
        scar(c, me.x + 24 * f0, me.y + 2, s.l, 8, 40); yield from me.play(Key(REACH, 2, 3, 'snap'), Key(REACH, 6)); s.R.free(); s.k = 0; keys.stick(); yield from me.settle(6)
    def fly(s, f, w, f0, vy):                         # it flies burning in its hurt frame, low; level 1 bursts on the first, 2 and 3 go on through one
        f.dir = 'left' if f0 > 0 else 'right'; seen = []; f.z = 0
        for i in range(34):
            f.x += w * f0; f.y += vy; f.lift = max(0, 8 + 3 * math.sin(i * .2) - .012 * i * i); Fleck(s.c, 'coal', f.x - 6 * f0, f.y, f.lift + 8, -f0 * .6, U(.1, .8), 18) if i % 2 else 0
            if s.l == 3 and i % 3 == 1: Blaze(s.c, f.x - 6 * f0, f.y + 1, 7, 24, r=2)
            o = next((o for o in s.c.foes if o is not f and not o.hidden and not o.grip and o not in seen and abs(o.x - f.x) < 10 + o.w * .5 and abs(o.y - f.y) < 11), None)
            if o:
                seen.append(o); s.c.stop = max(s.c.stop, 2 if len(seen) == 1 else 0)
                if o.big or len(seen) >= min(2, s.l): break
                touched(s.c, o, s.l, 3.4 * f0, 2.6, f.burn, True)
            if f.x < 20 or f.x > 148: break
            yield
        b = f.burn; f.burn = 0; x, y = f.x, f.y; f.lift = 0; f.wreck(2, way=.4 * f0); blast(s.c, x, y, .55 + .17 * b)
        for o in near(s.c, x, y, 22 + 4 * b, 13):
            w_ = 1 if o.x >= x else -1; o.big and getattr(o, 'last', 0) and o.wreck(2.4, 16, .6 * w_) or not o.hidden and touched(s.c, o, s.l, 3.2 * w_, 2.6, b, True)
    def wheel(s, F_, turns=2.4):                      # heavy held: all he can hold go round, a wheel of fire; let go, all fly
        me, c = s.me, s.c; f0 = me.f; keys.press('heavy', len(F_)); s.phi = 0 if f0 > 0 else 180; yield from me.play(Key(COIL, 5, how='both')); top = (0, 4, 9)[s.l - 1]
        for i, f in enumerate(F_): s.n += 1; s.R.aim(s.n, heart(me, f), -.2, .7); yield from me.play(Key(WIDE, 4, how='out')); s.take(f); f.light(); splash(c, f.x, f.y, f.high, 3, -90, .7); keys.stage(i + 1); yield from me.play(Key(WIDE.mix(COIL, .4), 3, how='both'))
        me.calm = False; n = round(12 * turns); p0 = s.phi; lit = 0
        for i in range(n):
            k = (i + 1) / n; was = s.phi; s.phi = p0 + 360 * turns * lerp(k, k * k, .5) * f0; s.fast = 6; s.up = (6 + 3 * s.l) * k; s.r = s.r0 + 6 * min(1, k * 2); me.lift = top * EASE['both'](min(1, k * 1.6)); b = .1 * math.sin(i * .6); me.p = P(sink=1, lean=b, tilt=b * 50, near=(-9, -14 - 3 * k), far=(12, -14 - 3 * k), hang=dict(skirt=dict(far=1.12 + top * .035, wave=3), collar=dict(turn=20 * k)), phase=i * .9)
            if i % 9 == 4: s.n += 1; s.arm()
            if k > (lit + 1) * .36 and lit < 2: lit += 1; [f.light() for f in s.F]
            yield
        for i in range(8): s.phi += 16 * f0; yield
        keys.let('heavy'); me.lift = 0; c.thud(me.x, me.y, .7) if top else None; yield from s.loose(5 + .4 * s.l, key=False); s.up = 0; s.r = s.r0
    def shield(s, dx, st):                            # light held: he stalks on behind it
        me, f = s.me, s.F[0]; s.still = True; keys.press('light'); [setattr(a, 'visto', 0) for a in s.R.T]; hx = lambda: (36, 40, 45)[s.l - 1]
        for j, a in enumerate(st.A[:2]): a.at = lambda j=j: (f.x - 5 * me.f, f.lift + 5 + 7 * j); a.bow = .3
        def hold(i=0): f.x = lerp(f.x, me.x + hx() * me.f, .3); f.y = lerp(f.y, me.y + 3, .3); f.lift = lerp(f.lift, 6 + math.sin(s.c.t * .2), .3); f.dir = 'left' if me.f > 0 else 'right'; f.z = .2; [s.ward(o) for o in s.c.foes if o is not f and not o.hidden and abs(o.x - f.x) < 19 and abs(o.y - f.y) < 11 and o.stunned <= 0]
        s.c.go(st.rise(8, 4))
        for i in range(8): hold(); yield
        yield from st.walk(dx, 1.2, hold); keys.let('light')
    def ward(s, o): touched(s.c, o, s.l, 3.4 * s.me.f, 2.2, 1, o.burn > 0); s.F[0].quake = 4
def thrown(s, st):                                    # at the shield's end it is pushed off him
    f = s.F.pop(); s.still = False; s.R.free(); f.grip = None; f.carried = False; f.held_ = False; f.hit(3.6 * s.me.f, up=2.2); f.doom = True; yield from st.fall(6)
class Spokes(Act):                                    # his arms as a wheel under him: dodge of a. edge: 1 seen from the side, less from before
    def __init__(s, me): super().__init__(me.c, {}, 0, 0, 'right'); s.me, s.R, s.ang, s.edge, s.k, s.way = me, (15, 17, 19)[me.level - 1], 0, 1, 0, 1; s.solid = False; s.down = [0] * 6; s.H = []; me.c.acts.append(s)
    def pts(s, i, back=0):
        out = []; R = s.R * s.k; hub_ = 9 + s.me.lift
        for m in range(10): u = m / 9; a = math.radians(s.ang + i * 60 - back) - .9 * u * s.way; out.append((math.cos(a) * R * u * s.edge, max(-1, hub_ + math.sin(a) * R * u)))
        return out
    def draw(s, sc):
        me = s.me; l = me.level; t = s.c.t
        if s.k < .1: return
        hx, hy = me.f * (1 + 13 * me.p.lean + me.p.head[0]), -20 + me.p.sink - me.lift; free_ = lambda px: {q: v for q, v in px.items() if ((q[0] - hx) / 7.6) ** 2 + ((q[1] - hy) / 8.4) ** 2 > 1}
        for i in range(6):
            P_ = s.pts(i); z = .7 if i % 2 else -.4; e = P_[9]; w = limbpx([(x, -y) for x, y in P_], l, t, i, w=(3.6 + .4 * l, 1.4)); sc.put(Cell(free_(w), l == 3), me.x, me.y, shadow=False, z=z)
            if e[1] > 4 and s.k > .8:                 # its coal draws a bent streak behind it
                b = [s.pts(i, -q * s.way)[9] for q in range(0, 46, 6)]; px = {}
                for n, (x, y) in enumerate(curve([(p, -q) for p, q in b])): px[round(x), round(y)] = 'W' if n < 4 else 's' if n < 10 else 'o' if n < 18 else 'r'; n < 14 and px.setdefault((round(x), round(y) + 1), 'o')
                sc.put(Cell(free_(edged(px)), True), me.x, me.y, shadow=False, z=z - .05)
            on = e[1] < 2
            if on and not s.down[i] and s.k > .8: Blaze(s.c, me.x + e[0], me.y + 1, 3 + 2 * l, 14 + 6 * l, r=2); s.c.burst('turf', me.x + e[0], me.y, 0, 2, 1.2, 180 if s.way > 0 else 0, 60, lift=1.2, shape='leaf', rest=10, glow=False)
            s.down[i] = on
def hub(me): return body.hub(me)
def cartwheel(me, dx=0, dy=0):                        # dodge of a: over his own arms, low, a coal pressed into the turf at each step
    keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); W = me.wheel = getattr(me, 'wheel', None) or Spokes(me); f0 = 1 if dx > 0 or dy > 0 else -1; me.solid = False; me.calm = False
    if dx: me.dir = 'right' if dx > 0 else 'left'
    W.edge = 1 if dx else .42; W.way = f0; W.ang = 90; d = abs(dx or dy); [setattr(a, 'visto', 0) for a in me.rig.T]; x0, y0 = me.x, me.y; h = lambda m: body.hub(m); me.under.append(h); n = 15
    for i in range(3): W.k = (i + 1) / 3; me.p = P(sink=2 + i, lean=-.06, hide=('skirt',)); yield
    for i in range(n):
        t = (i + 1) / n; e = 1 - (1 - t) ** 1.6; W.ang = 90 - f0 * math.degrees(d * 1.15 * e / W.R); me.x, me.y = x0 + dx * e, y0 + dy * e; me.lift = 5 * math.sin(math.pi * min(1, t * 1.15)) if t < .87 else 0; me.p = P(sink=4 - 2 * t, lean=(.34 * (1 - t)) * (dx != 0), head=(0, 1), hide=('skirt',), hang=dict(collar=dict(turn=6)))
        if i > n - 4: W.k = (n - i) / 4
        yield
    W.k = 0; me.under.remove(h); me.lift = 0; me.solid = True; [setattr(a, 'visto', 1) for a in me.rig.T]; c = me.c; c.dust(me.x, me.y, 6, -f0); keys.stick(); yield from me.play(Key(P(sink=3, hang=dict(skirt=dict(far=1.12, wave=1))), 2), Key(me.rest, 4, how='both'))
def dodges(level, by, combo, kind='crab'):            # the dodge alone to the right and up; to the left through a blow; out of the set's own combo, back to where he began
    c, me = stage_(level, 46, 80); me.set = SETS[by](me); go_ = DODGE[by]; f = new(c, 96, -12, kind)
    def go():
        yield from me.stand(5); keys.say('dodge: ' + SAYS[by]); yield from go_(me, 56); f.to(74, 50, 3.2); yield from me.stand(2); yield from go_(me, 0, -30); me.dir = 'left'; f.dir = 'right'
        while f.x > 77: yield
        keys.say('nothing touches him while it lasts'); c.go(strikes(f, me, 34, 9)); yield from me.stand(5); yield from go_(me, 48 - me.x); me.dir = 'right'; f.x = max(f.x, 72)
        yield from combo(me, f); yield from go_(me, 46 - me.x if abs(46 - me.x) > 20 else 0, 0 if abs(46 - me.x) > 20 else 30); burn_out(c); me.dir = 'right'; yield from back_to(me, 46, 3, 80); yield from me.stand(9)
    return film(c, go())
# b: The Coal
class Coal:
    """the fire he keeps: j the arm that holds it, size 1 coal, 2 flame, 3 blaze; it goes from arm to arm, never the foe"""
    def __init__(s, me): s.me, s.c, s.l, s.R = me, me.c, me.level, me.rig; s.j, s.size = 1, 1; s.show()
    def show(s): [setattr(a, 'hot', 0) for a in s.R.T]; s.R.T[s.j % s.R.n].hot = s.size
    def close(s, f):
        far = s.R.K['far'] * 1.1 + 6
        for _ in range(26):
            if abs(f.x - s.me.x) <= far or f.way is None: break
            yield
        d = f.x - s.me.x
        if abs(d) > far: yield from walk(s.me, d - (far - 6) * (1 if d > 0 else -1), run=True)
    def light(s, f, k=0, way=None, dies=False):       # the arm that holds it lashes; it leaves a flame on the foe and comes back bigger, then the next arm takes it
        me, R = s.me, s.R; j = s.j; up = k % 2; yield from s.close(f); me.dir = 'right' if f.x > me.x else 'left'; f.x_way = None
        def land(): f.light(); splash(s.c, f.x - 4 * me.f, f.y, f.high + f.lift, 3, 0 if me.f > 0 else 180, .8 + .15 * s.size); f.hit(1.3 * me.f, up=0 if f.big else 1.2, stun=16); f.way = None if not f.big else f.way; s.size = min(3, s.size + 1); s.show(); dies and s.c.go(after(3, once(lambda: f.wreck(1.8, way=.6 * me.f))))
        yield from lash(me, j, heart(me, f), land, wind=6, hold=3, go=4, bow=.7 if up else -.2, windp=TALL if up else COIL, back=dict(h=100, bend=20, curl=60, L=1.2) if up else dict(h=196, bend=-40, curl=-200, L=.95), pose=FIST if up else REACH)
        yield from s.on()
    def on(s, n=4):                                   # two arm ends meet low before him, the fire goes over
        me, R = s.me, s.R; a, b = s.j, s.j + 1; R.aim(a, lambda: (me.x + 17 * me.f, 15), .35, .6); R.aim(b, lambda: (me.x + 20 * me.f, 13), -.4, .6); R.T[b % R.n].front = R.T[a % R.n].front = True; yield from me.play(Key(COIL.mix(me.rest, .3), n, how='both')); s.j = b; s.show(); Fleck(s.c, 'coal', me.x + 19 * me.f, me.y, 16, 0, .7, 16); yield; R.free(a, b, rate=.25); yield from me.play(Key(COIL.mix(me.rest, .7), 2, how='both'))
    def throw(s, key=True, far=74):                   # heavy: all of it in a low arc; level 2 it skips on to a second, level 3 to a third
        me, R = s.me, s.R; keys.tap('heavy') if key else None; keys.stick(me.f); j = s.j; R.coil(j, h=140, bend=40, curl=80, L=1.25); R.T[j % R.n].front = False; yield from me.play(Key(TALL, 7, -3, 'both')); R.aim(j, (me.x + 22 * me.f, 22), .3, .8); R.T[j % R.n].front = True; yield from me.play(Key(REACH, 2, 5, 'snap')); n = s.size; s.size = 1; [setattr(a, 'hot', 0) for a in R.T]; s.c.go(s.flight(me.x + 26 * me.f, me.y, 19, n, me.f, far)); yield from me.play(Key(REACH, 5)); R.free(); keys.stick(); s.show(); yield from me.settle(6)
    def flight(s, x, y, up, n, f0, far):
        c = s.c; skips = s.l; seen = []; vu = 1.2; q = dict(x=x, up=up, on=True); t0 = c.t; v = 4.6
        def d(sc, t):
            if q['on']: sc.put(Cell(comet((9, 13, 18)[n - 1], (6, 8, 10)[n - 1], math.degrees(math.atan2(-q['vu'], v * f0)), t), True), q['x'], y, lift=max(3, q['up']), shadow=False, z=1); sc.flat(Cell({(a, b): 'g' for a in range(-4, 5) for b in (0, 1)}), q['x'], y)
        q['vu'] = vu; c.each.append(d)
        for i in range(60):
            q['x'] += v * f0; q['up'] += q['vu']; q['vu'] -= .34; Fleck(c, 'coal', q['x'] - 5 * f0, y, max(2, q['up']), -f0 * .5, U(.1, .7), 18) if i % 2 else 0
            o = next((o for o in c.foes if not o.hidden and o not in seen and abs(o.x - q['x']) < 8 + o.w * .5 and abs(o.y - y) < 12 and q['up'] < o.high * 2 + 8), None)
            if o or q['up'] <= 2:
                seen += [o] if o else []; skips -= 1; blast(c, q['x'], (o.y if o else y) + 1, .3 + .15 * (n - len(seen) + 1), 0); c.stop = max(c.stop, 1 + (n > 2))
                for p in near(c, q['x'], y, 13 + 3 * n, 11): seen += [p] if p not in seen else []; touched(c, p, s.l, 1.6 * f0, 0 if p.big else 1.8, max(1, n - len(seen) + 1), False); p.big and getattr(p, 'last', 0) and p.wreck(2.4, 16, .6 * f0)
                if skips <= 0 or not 12 < q['x'] < 160: break
                q['up'] = 9; q['vu'] = 2.5; q['x'] += 5 * f0
            yield
        q['on'] = False
    def carry(s, dx, st):                             # light held: high on his ends, the fire low under him: whom he steps over burns
        me, R = s.me, s.R; keys.press('light'); [setattr(a, 'hot', 0) for a in R.T]; q = dict(on=True, h=0.0); done = {}; n = s.size
        def d(sc, t):
            if q['on']: q['h'] = lerp(q['h'], 8 + 2.5 * n, .25); [sc.put(Cell(tongue(q['h'] * m, None, t, i * 3, -me.vx * 2.2), True), me.x + ox, me.y + 2 + oy, lift=1 + 1.5 * abs(math.sin(t * .3)), shadow=False, z=.9) for i, (ox, oy, m) in enumerate(((-5, -1, .7), (5, 0, .75), (0, 1, 1))[-n:] if n < 3 else ((-6, -1, .7), (6, 0, .75), (0, 1, 1)))]
        s.c.each.append(d); a = st.A[0]; st.lit = True
        def each(i):
            if i % 5 == 2: Blaze(s.c, me.x - 4 * me.f, me.y + 2, 4 + s.l, 18, r=2)
            for o in s.c.foes:
                if not o.hidden and not o.big and abs(o.x - me.x) < 13 and abs(o.y - me.y) < 11 and s.c.t - done.get(id(o), -99) > 12: done[id(o)] = s.c.t; o.light(); o.stunned = 16; o.quake = 8; o.way = None; splash(s.c, o.x, o.y + 1, 7, 3, -90, .7)
        yield from st.rise(8, 9); yield from st.walk(dx, 1.4, each); q['on'] = False; keys.let('light'); s.show(); yield from st.fall(6)
    def feed(s, F_):                                  # heavy held: their fires run to him over the ground, he feeds his own with them; let go: one great burst
        me, c, R = s.me, s.c, s.R; keys.press('heavy', len(F_)); [setattr(a, 'hot', 0) for a in R.T]; q = dict(h=6.0, to=8 + 3 * s.size, on=True); at = lambda: (me.x + 2, 34 + me.lift + q['h'] * .1)
        def d(sc, t):
            if q['on']: q['h'] = lerp(q['h'], q['to'], .2); sc.put(Cell(tongue(q['h'], q['h'] * .62, t, 0), True), me.x + 1, me.y, lift=33 + me.lift, shadow=False, z=.3)
        c.each.append(d); js = range(R.n)
        for j in js: g = (j + .5) / R.n * 2 - 1; R.aim(j, lambda g=g: (me.x + g * 9, 32 + me.lift + 3 * abs(g)), -.55, .35); R.T[j].front = False
        yield from me.play(Key(WIDE.mix(TALL, .5), 8, how='both')); me.calm = False
        for i, f in enumerate(F_):
            b = f.burn; f.burn = 0; w = 1 if f.x > me.x else -1; f.hit((-3.6 if abs(f.x - me.x) > 40 else -.6) * w, stun=60); c.go(s.runs(f, q, b)); K_ = WIDE.mix(TALL, .5 + .2 * i)
            yield from me.play(Key(K_, 11, how='both')); keys.stage(i + 1)
        for i in range(9): me.p = WIDE.mix(TALL, 1 + .1 * math.sin(i * 2.2)); yield
        keys.let('heavy'); q['on'] = False; big = len(F_) + s.size; R.whirl(0, (30, 38, 46)[s.l - 1], 12, .4, 360 / R.n); me.dir = me.dir; c.stop = max(c.stop, 3); [a.H.clear() for a in R.T]; s.burst(big); s.size = 1; yield from me.play(Key(P(sink=4, lean=0, near=(-10, -10), far=(13, -10), hang=dict(skirt=dict(far=1.25), collar=dict(turn=26))), 2, how='snap'), Key(WIDE, 10, how='out')); R.whirl(); R.free(rate=.16); s.show(); yield from me.settle(8)
    def runs(s, f, q, b):                             # a fire on its way to him: tongues chase each other over the turf, black behind them
        c, me = s.c, s.me; x0, y0 = f.x, f.y; to = me.x + (14 if x0 > me.x else -14); n = 9
        for i in range(n):
            k = EASE['into']((i + 1) / n) * .6 + (i + 1) / n * .4; x, y = lerp(x0, to, k), lerp(y0, me.y + 1, k) + 2 * math.sin(i * 1.3); Blaze(c, x, y, 7 + 2 * b - abs(i - n // 2) * .3, 9 + s.l * 2, r=2); yield
        for i in range(4): k = (i + 1) / 4; Blaze(c, lerp(to, me.x + 3, k), me.y - 1, 6, 4, z=-1); yield
        q['to'] += 3.5 + b * .8; Fleck(c, 'coal', me.x, me.y - 1, 40, -.6, .8, 20); Fleck(c, 'coal', me.x, me.y - 1, 40, .7, .7, 20)
    def burst(s, big):                                # flames run out from him to all sides, tallest where they end
        c, me = s.c, s.me; n = 12 + 3 * s.l; far = 29 + 5 * s.l + 2 * big; c.jolt = max(c.jolt, 4); c.lit(me.x, me.y, 60, 6)
        for i in range(n):
            g = i / n * math.tau + U(-.12, .12); v = far / 11 * U(.55, 1.15); Blaze(c, me.x + math.cos(g) * 16, me.y + 1 + math.sin(g) * 9, (10 + big + s.l) * U(.65, 1.2) * (1 if math.sin(g) < .2 else .75), 16 + round(U(0, 8)), vx=math.cos(g) * v, vy=math.sin(g) * v * .42, r=3)
        for o in list(c.foes):
            d = math.hypot(o.x - me.x, (o.y - me.y) * 2)
            if not o.hidden and d < far + 17: c.go(after(round(d / 7), once(lambda o=o: s.reached(o))))
    def reached(s, o):
        if o.hidden: return
        w = 1 if o.x > s.me.x else -1; splash(s.c, o.x - 5 * w, o.y, o.high, 3, 0 if w > 0 else 180, 1.1); o.light(3)
        if o.big: o.hit(3 * w, stun=26); getattr(o, 'last', 0) and o.wreck(2.4, 16, .6 * w)
        else: o.wreck(2, way=.8 * w)
    def vault(s, dx=0, dy=0):                         # dodge of b: he sets the fire down, throws himself over it arm over arm, takes it up again on its other side
        me, R, c = s.me, s.R, s.c; keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); me.solid = False; me.calm = False
        if dx: me.dir = 'right' if dx > 0 else 'left'
        x0, y0 = me.x, me.y; mx, my = x0 + dx * .5, y0 + dy * .5; R.aim(s.j, lambda: (x0 + dx * .3, me.y - y0 - dy * .3 + 2), .3, .8); G = lambda x, y: (lambda: (x, me.y - y)); yield from me.play(Key(P(sink=4, lean=.12 * bool(dx), head=(1, 1)), 3, how='both')); [setattr(a, 'hot', 0) for a in R.T]; h = 11 + 3 * s.size; Blaze(c, mx, my + (2 if dx else 0), h, 26, r=5); sd = 1 if dx > 0 else -1
        js = [(s.j + i) % R.n for i in range(R.n)]; n = 14
        for i, j in enumerate(js): R.aim(j, G(x0 + (dx * .02 if dx else (-13, 13)[i % 2]), y0 + (0, 3)[i % 2]) if i % 2 else G(x0 + dx * (1.0 + .08 * (i % 4)) + (0 if dx else (-13, 13)[i // 2 % 2]), y0 + dy + 2 * (i % 3)), .45 if (i % 2 == 0) == (dx > 0) else -.45, .55)
        h_ = lambda m: body.hub(m); me.under.append(h_)
        for i in range(n):
            t = (i + 1) / n; e = EASE['both'](t) * .5 + t * .5; me.x, me.y = x0 + dx * e, y0 + dy * e; me.lift = 23 * math.sin(math.pi * t) ** .8; me.p = P(sink=1, lean=(.34 - .6 * t) * bool(dx), head=(1, 0), near=(-6, -7), far=(9, -10), hide=('skirt',), hang=dict(collar=dict(turn=5)))
            if i == 6: [R.free(j, rate=.3) for q, j in enumerate(js) if q % 2]
            if i == n - 4: R.aim(s.j, lambda: (mx + 4 * sd * bool(dx), me.y - my + 5), .25, .8)
            yield
        me.under.remove(h_); me.lift = 0; me.solid = True; c.dust(me.x, me.y, 6, -sd); s.show(); keys.stick(); R.free(rate=.22); yield from me.play(Key(P(sink=4, lean=-.08 * bool(dx), hang=dict(skirt=dict(far=1.15, wave=1))), 2), Key(me.rest, 5, how='both'))
# c: He Goes Round
LOW = P(sink=4, lean=.42, head=(1, 0), tilt=4, near=(-6, -8), far=(9, -10), hang=dict(skirt=dict(drag=-3, wave=2, far=1.1), collar=dict(turn=16)))
class Slings:
    """one arm holds a foe, he goes round it low, all other arms out, coals at their ends; from one to the next he never touches the ground"""
    def __init__(s, me): s.me, s.c, s.l, s.R = me, me.c, me.level, me.rig; s.post = None; s.j = 0; s.way = 1; s.seen = set()
    def out(s, g, spin=0, skip=True): js = [j for j in range(s.R.n) if not skip or j != s.j]; s.R.whirl(math.degrees(g) - 12 * s.way, (23, 29, 33)[s.l - 1], 8 + s.me.lift * .4, .42, -(52, 40, 30)[s.l - 1] * s.way, js); [setattr(s.R.T[j], 'hot', 1) for j in js]
    def cool(s): s.R.whirl(); [setattr(a, 'hot', 0) for a in s.R.T]
    def cut(s, r=30, kill=False, up=2.2):             # who a burning end goes over
        me = s.me
        for o in s.c.foes:
            if o is not s.post and not o.hidden and not o.grip and id(o) not in s.seen and math.hypot(o.x - me.x, (o.y - me.y) * 2) < r + o.w * .4: s.seen.add(id(o)); touched(s.c, o, s.l, (.5 if o.big else 2.2) * (1 if o.x > me.x else -1), up, 1, kill)
    def drop(s, fall=False):
        f = s.post; s.post = None
        if f and not f.hidden: f.grip = None; f.carried = f.held_ = False; f.stunned = 50; f.quake = 0
    def swing(s, f, key='light', deg=180, hold=2):    # a light: takes hold, and round; again on the same one: once more round
        me, c, R = s.me, s.c, s.R; r1 = 25 + 3 * f.big; new_ = f is not s.post; me.calm = False
        for _ in range(24):                           # out of his reach: he waits for it
            if abs(f.x - me.x) < R.K['far'] + 14 or f.way is None: break
            yield
        key and keys.tap(key)
        if new_:
            s.j = (s.j + 1) % R.n; R.coil(s.j, h=170, bend=-40, curl=-160, L=1); me.lift = max(me.lift, 0); yield from me.play(Key(COIL, 3, how='both')); s.drop(); R.aim(s.j, heart(me, f), .08, .8); R.T[s.j].front = True; yield from me.play(Key(REACH, 2, 2, 'snap')); s.post = f; f.way = None; f.stunned = 0; f.quake = 4; f.show = None if f.big else getattr(f, 'show', None)
            if not f.big: f.carried = f.held_ = f.grip = True
        fl = .58; g0 = math.atan2((me.y - f.y) / fl, me.x - f.x); r0 = math.hypot(me.x - f.x, (me.y - f.y) / fl); n = round(11 * deg / 180); s.seen = {id(f)}; me.solid = False; s.way = -s.way
        w = s.way if math.cos(g0) < 0 else -s.way
        for i in range(n):
            t = (i + 1) / n; e = lerp(t, EASE['both'](t), .5); g = g0 + math.radians(deg) * e * w; r = lerp(r0, r1, min(1, t * 2)); x = me.x; me.x, me.y = min(158, f.x + math.cos(g) * r), f.y + math.sin(g) * r * fl; vx = me.x - x; me.dir = ('right' if vx > 0 else 'left') if abs(vx) > 1 else me.dir; me.lift = lerp(me.lift, 5, .3); me.p = LOW; me.p.phase = i * .9; ww = s.way; s.way = w; s.out(g); s.way = ww; s.cut()
            if s.l == 3 and i % 2 == 0: Blaze(c, f.x + math.cos(g) * (r + 13), f.y + math.sin(g) * (r + 13) * fl, 6, 22, r=2)
            elif i % 2 == 0: c.burst('turf', me.x, me.y, 0, 1, 1.3, U(0, 360), 90, lift=1.2, shape='leaf', rest=10, glow=False)
            if i == n // 2: f.light(); splash(c, f.x, f.y + 1, f.high, 3, -90, .7)
            if not f.big: f.x += (me.x - f.x) * .012; f.dir = 'right' if vx > 0 else 'left'
            yield
        me.solid = True; s.cool(); [R.free(j, rate=.25) for j in range(R.n) if j != s.j]; me.dir = 'left' if me.x > f.x else 'right'; yield from s.hang(hold)
    def hang(s, n):                                   # held by the one arm, clear of the grass
        me = s.me
        for i in range(n): me.calm = False; me.lift = lerp(me.lift, 5, .3); me.p = LOW.mix(me.rest, .6); yield
    def fling(s, f0, dist, key='heavy', pierce=None, size=1.0, v=6.2):     # heavy: lets go, he is what is thrown: a flat wheel of arms and coals
        me, c, R = s.me, s.c, s.R; key and keys.tap(key); keys.stick(f0); me.dir = 'right' if f0 > 0 else 'left'; me.solid = False; p = s.post; s.drop(); s.seen = {id(p)} if p and p.big else set()
        if p and not p.big: p.hit(-2.6 * f0, up=2.4, stun=30); p.doom = True
        n = round(dist / v); pierce = s.l > 1 if pierce is None else pierce; phi = 0; m = 0
        for i in range(n):
            t = i / n; q = v * (1.12 - .5 * t * t); me.x += q * f0; phi += 38 * f0; me.lift = 6 * (1 - t ** 3); me.calm = False; me.p = LOW; R.whirl(phi, (24, 30, 35)[s.l - 1], 9 + me.lift * .4, .4); [setattr(a, 'hot', 2 if size > 1 else 1) for a in R.T]; k = len(s.seen); s.cut((25, 29, 34)[s.l - 1], True, 2.8)
            if i % 2 == 0: Blaze(c, me.x - 8 * f0, me.y + 1, 4 + s.l + 2 * (size > 1), 12 + 5 * s.l, r=2)
            if len(s.seen) > k:
                c.stop = max(c.stop, 2 if m == 0 else 0); m += 1; [o.wreck(2.4, 16, .6 * f0) for o in c.foes if o.big and id(o) in s.seen and getattr(o, 'last', 0) and not o.hidden]
                if not pierce: break
            yield
        s.cool(); R.free(rate=.2); me.solid = True; hit_ = m and not pierce; c.dust(me.x, me.y, 8, -f0); scar(c, me.x + 8 * f0, me.y + 2, s.l, 8, 40, 5); yield from me.play(Key(P(sink=4, lean=-.2, near=(6, -6), far=(10, -6), hang=dict(skirt=dict(drag=5, far=1.15))), 5, -8 if hit_ else 5, 'out', lift=0)); keys.stick(); yield from me.settle(6)
    def ride(s, f, dx, st):                           # light held: up on it, on his arm ends he stalks along, it burns under him
        me, c = s.me, s.c; keys.press('light'); s.post = f; f.carried = f.held_ = f.grip = True; x0 = me.x; y0 = me.y; st.arms(True); st.want = 'arch'; st.rate = .3; st.lit = True
        for i in range(9): t = EASE['both']((i + 1) / 9); me.calm = False; me.x = lerp(x0, f.x, t); me.y = lerp(y0, f.y + 1, t); me.lift = lerp(me.lift, 17, .3); me.p = P(**HANG); yield
        def each(i):
            f.x = me.x; f.y = me.y - 1; f.dir = 'right' if me.f > 0 else 'left'; f.quake = 3 if i % 12 < 4 else 0; f.lift = 0
            if i % 14 == 8: f.light(); splash(c, f.x + 6, f.y + 1, 6, 3, -90, .6)
            if i % 5 == 2: Blaze(c, me.x - 6 * me.f, me.y + 1, 3 + s.l, 14, r=2)
            s.cut(st.R + 2)
        st.high = 17; s.seen = {id(f)}; yield from st.walk(dx, 1.4, each); keys.let('light'); s.post = None; f.grip = None; f.carried = f.held_ = False; f.hit(-3.2 * me.f, up=1.2); f.doom = True; yield from st.fall(7)
    def sling(s, a, b, stages=None, dist=104):        # heavy held: hold of two at once, back between them, taut; let go: he is shot through
        me, c, R = s.me, s.c, s.R; n = stages or s.l
        for _ in range(24):
            if all(o.way is None or math.dist((o.x, o.y), o.way) < 6 for o in (a, b)): break
            yield
        a.way = b.way = None; keys.press('heavy', n); f0 = me.f; js = [0, 1] if R.n < 4 else [0, 1, 2, 3]; P_ = [a, b]; [R.coil(j, h=150, bend=-60, curl=-150) for j in js]; yield from me.play(Key(COIL, 5, how='both'))
        for i, j in enumerate(js): f = P_[i % 2]; R.aim(j, (lambda f=f, q=i // 2: (f.x, me.y - f.y + f.high * (.5 + .5 * q) + f.lift)), .05, .8); R.T[j].front = f.y > me.y
        yield from me.play(Key(REACH, 2, 0, 'snap'))
        for f in P_: f.way = None; f.carried = f.held_ = f.grip = True; f.dir = 'left' if f0 > 0 else 'right'; f.quake = 4; splash(c, f.x, f.y, f.high, 3, -90, .6)
        x0 = me.x; far = 10 + 6 * s.l; xs = [f.x for f in P_]; keys.stick(-f0)
        for q in range(n):
            for i in range(8): t = (q + EASE['out']((i + 1) / 8)) / n; me.x = x0 - far * t * f0; me.p = P(sink=4 + t, lean=.1 + .3 * t, head=(1, 1), tilt=6, near=(-6, -8), far=(9, -11), hang=dict(skirt=dict(drag=4, wave=1, far=1.1), collar=dict(turn=12))); [setattr(f, 'x', x - (3 * t + (i % 2) * t) * f0) for f, x in zip(P_, xs)]; me.tremble = i % 2 * (t > .7); i % 3 == 0 and c.burst('turf', me.x + 8 * f0, me.y, 0, 2, 1.4, 0 if f0 > 0 else 180, 50, lift=1.2, shape='leaf', rest=10, glow=False); yield
            keys.stage(q + 1); [f.light() for f in P_]; scar(c, me.x + 6 * f0, me.y + 2, s.l, 6, 40, 4)
        for i in range(6): me.tremble = i % 2; yield
        me.tremble = 0; keys.let('heavy'); R.free(rate=.6); c.go(s.clap(a, b)); s.post = None; yield from s.fling(f0, dist, None, True, 2, 8.2)
    def clap(s, a, b):                                # the two are torn together behind him
        mx, my = (a.x + b.x) / 2, (a.y + b.y) / 2; o = [(f.x, f.y) for f in (a, b)]
        for i in range(6): t = EASE['into']((i + 1) / 6); [(setattr(f, 'x', lerp(x, mx, t)), setattr(f, 'y', lerp(y, my, t)), setattr(f, 'lift', 6 * math.sin(t * math.pi))) for f, (x, y) in zip((a, b), o)]; yield
        for f in (a, b): f.lift = 0; f.burn = 0; f.wreck(1.8)
        blast(s.c, mx, my, .75 + .1 * s.l)
    def turn(s, dx=0, dy=0):                          # dodge of c: hooks the ground, or the nearest foe, swings half round it, comes out where the stick points
        me, R, c = s.me, s.R, s.c; keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); me.solid = False; me.calm = False; x0, y0 = me.x, me.y; ax, ay = x0 + dx / 2, y0 + dy / 2; s.j = (s.j + 1) % R.n; foe = next((f for f in near(c, ax, ay, 16, 12)), None)
        if dx: me.dir = 'right' if dx > 0 else 'left'
        R.aim(s.j, (lambda: (ax, me.y - ay + (foe.high if foe else 0))), .15, .85); R.T[s.j].front = True; yield from me.play(Key(COIL, 3, how='both')); foe or (scar(c, ax, ay + 1, s.l, 6, 40), c.burst('dirt', ax, ay, 1, 5, 1.4, lift=1.6, shape='chip', rest=20, glow=False)); foe and (foe.light(), setattr(foe, 'quake', 8))
        g0 = math.atan2(-dy, -dx); rx, ry = (abs(dx) / 2, 15) if dx else (24, abs(dy) / 2); w = (-1 if dx > 0 else 1) if dx else (1 if dy > 0 else -1) * -1; n = 14; s.seen = {id(foe)}; s.post = foe
        for i in range(n):
            t = (i + 1) / n; e = lerp(t, 1 - (1 - t) ** 2, .6); g = g0 + math.pi * e * w; x = me.x; me.x, me.y = ax + math.cos(g) * rx, ay + math.sin(g) * ry; vx = me.x - x; me.lift = 5 * math.sin(math.pi * min(1, t * 1.1)) if t < .9 else 0; me.p = LOW; me.p.phase = i; ww, s.way = s.way, w; s.out(g); s.way = ww; s.cut(24); i % 3 == 0 and Blaze(c, ax + math.cos(g) * (rx + 10), ay + math.sin(g) * (ry + 6), 4 + s.l, 14, r=2); yield
        s.post = None; me.x, me.y = x0 + dx, y0 + dy; me.lift = 0; me.solid = True; s.cool(); R.free(rate=.25); c.dust(me.x, me.y, 6, -1 if dx > 0 else 1); keys.stick(); yield from me.play(Key(P(sink=3, lean=-.06, hang=dict(skirt=dict(far=1.12))), 2), Key(me.rest, 5, how='both'))
SETS = dict(a=Torch, b=Coal, c=Slings); DODGE = dict(a=cartwheel, b=lambda me, *d: me.set.vault(*d), c=lambda me, *d: me.set.turn(*d))
SAYS = dict(a='he rolls on his own arms', b='over his own fire', c='swings round a hold in the turf')
# the scenes
def a_light(level):
    c, me = stage_(level, 62, 68); r = Torch(me); st = Stalk(me); f1 = new(c, 176, 68, 'crab', (89, 68), 3.6)
    def go():
        yield from me.stand(18); keys.say('light: an arm takes a small one'); yield from r.grab(f1, 1); yield from wait(3); keys.say('each light: once round, one flame more')
        for k in range((2, 3, 3)[level - 1]):
            if k == 0: new(c, 182, 72, 'collie', (me.x + 40, 71), 2.6); level > 1 and new(c, -10, 72, 'grazer', (me.x - 38, 73), 1.5)
            yield from r.hand(); yield from wait(4 if k == 0 else 2)
        keys.say('held: it is his shield, he stalks on'); G = [new(c, 190, 70, 'kite', (me.x + 66, 70), 2.8), new(c, 206, 74, 'grazer', (me.x + 86, 73), 2.4)][:1 + (level > 1)]; yield from r.shield(30, st); yield from thrown(r, st); keys.say(); burn_out(c)
        yield from back_to(me, 62); yield from me.stand(12)
    return film(c, go())
def a_heavy(level):
    c, me = stage_(level, 58, 68); r = Torch(me); f1 = new(c, 150, 68, 'crab', (85, 68), 3.4)
    def go():
        yield from me.stand(10); keys.say('two lights: two flames on it'); yield from r.grab(f1, 1); F_ = [new(c, 190, 68, 'collie', (134, 68), 3)] + ([new(c, 206, 70, 'kite', (156, 70), 3)] if level > 1 else [new(c, 200, 74, 'grazer', (150, 74), 3)]); yield from r.hand(); yield from r.hand(); keys.say(('heavy: thrown, it bursts on the first', 'heavy: thrown through one, into the next', 'heavy: thrown through one, into the next')[level - 1]); yield from r.loose()
        G = [new(c, 180, 66, 'crab', (88, 66), 4), new(c, -12, 74, 'grazer', (30, 72), 2.6), new(c, 200, 75, 'kite', (92, 77), 4)][:1 + min(2, level)]; keys.say('held: a wheel of fire. let go: all fly'); yield from me.stand(12); T = [new(c, 196, 70, 'collie', (142, 70), 1.4)]; yield from r.wheel(G, (1.8, 2, 2.2)[level - 1])
        yield from back_to(me, 58); yield from me.stand(10)
    return film(c, go())
def a_big(level):
    c, me = stage_(level, 56, 70); r = Torch(me); g = new(c, -12, 72, 'grazer', (28, 71), 2.2); B = new(c, 190, 68, 'ogre', (100, 69), 2)
    def go():
        yield from me.stand(8); keys.say('too big to take: he takes a small one'); me.dir = 'left'; yield from r.grab(g, 1); me.dir = 'right'; r.phi = 180; B.way = None; yield from wait(1); keys.say('each pass sets the big one alight too'); yield from walk(me, B.x - 40 - me.x); yield from r.hand(); yield from r.hand(); r.F[0].light()
        keys.say('its blow: he rolls off under it'); h = r.F.pop(); h.grip = None; h.carried = h.held_ = False; h.hit(3.4, up=2, stun=30); h.doom = True; r.k = 0; me.rig.free(); c.go(strikes(B, me, 44, 9)); yield from wait(5); yield from cartwheel(me, 24 - me.x); me.dir = 'right'; B.to(88, 69, 1.1)
        g2 = new(c, 40, 0, 'crab', (me.x + 27, 70), 5); yield from me.stand(2); keys.say('heavy: the torch into it'); B.last = 1; yield from r.grab(g2, 1); yield from r.press(); yield from r.loose(6); yield from back_to(me, 56, 5); yield from me.stand(8)
    return film(c, go())
def a_fight(level):
    c, me = stage_(level, 74, 68); r = Torch(me); st = Stalk(me); f1 = new(c, 170, 68, 'crab', (103, 68), 3.2); new(c, -14, 74, 'collie', (30, 73), 1.4); B = new(c, 222, 66, 'cobra', (150, 67), 1.3)
    def go():
        yield from me.stand(8); keys.say('lights: round him, a flame each time'); yield from r.grab(f1, 1); yield from r.hand(); yield from r.hand(); keys.say('heavy: into the big one'); yield from r.loose(6.4)
        keys.say('it bites: he rolls away under it'); yield from walk(me, B.x - 40 - me.x, run=True); c.go(strikes(B, me, 44, 9)); yield from me.stand(4); G = [new(c, 190, 76, 'crab', (100, 76), 3.6), new(c, -14, 73, 'grazer', (34, 73), 1.8), new(c, -34, 65, 'kite', (42, 64), 2.2)]; yield from cartwheel(me, 72 - me.x); me.dir = 'right'; B.last = 1; B.to(140, 68, .7); yield from me.stand(3)
        keys.say('held heavy: all go round, all fly'); yield from r.wheel(G, 1.9); yield from back_to(me, 74); yield from me.stand(10)
    return film(c, go())
def a_combo(me, f):
    c, r = me.c, me.set; keys.say('out of a combo, at any time'); yield from r.grab(f, 1); yield from r.press(); h = r.F.pop(); h.grip = None; h.carried = h.held_ = False; h.hit(3.2, up=2); h.doom = True; r.k = 0; me.rig.free()
def b_light(level):
    c, me = stage_(level, 66, 68); s = Coal(me); st = Stalk(me); f1 = new(c, 176, 68, 'crab', (98 + 4 * level, 68), 3)
    def go():
        yield from me.stand(18); keys.say('light: it lights the foe, comes back bigger'); yield from s.light(f1); yield from me.stand(3); yield from s.light(f1, 1); keys.say('coal, flame, blaze: arm to arm'); f2 = new(c, -14, 71, 'collie', (me.x - 36, 70), 2.4)
        if level > 1: yield from s.light(f2, 1)
        me.dir = 'right'
        keys.say('held: high, the fire under him'); G = [new(c, 186, 70, 'grazer', (108, 69), 3.2), new(c, 206, 70, 'kite', (127, 70), 3.2)][:1 if level < 2 else 2]; f1.hidden or f1.wreck(1.6); yield from s.carry(128 - me.x, st); keys.say(); burn_out(c); yield from back_to(me, 66); yield from me.stand(12)
    return film(c, go())
def b_heavy(level):
    c, me = stage_(level, 60, 68); s = Coal(me); f1 = new(c, 170, 68, 'crab', ((86, 98, 98)[level - 1], 68), 4); f2 = new(c, 220, 69, 'collie', (131, 69), 3) if level > 1 else None; f3 = new(c, 240, 67, 'kite', (161, 67), 3.2) if level > 2 else None
    def go():
        yield from me.stand(14); keys.say('two lights: the coal is a blaze'); yield from s.light(f1); yield from s.light(f1, 1); keys.say(('heavy: thrown, all its flames on one', 'heavy: it skips on to a second', 'heavy: it skips on, twice')[level - 1]); yield from me.stand(3); yield from s.throw(); g = new(c, -12, 72, 'grazer', ((36, 26, 20)[level - 1], 70), 4)
        yield from me.stand(6); keys.say('now light one on the other side'); me.dir = 'left'; yield from s.light(g); me.dir = 'right'; [setattr(o, 'way', None) for o in c.foes]
        keys.say('held: their fires run to him, one burst'); yield from s.feed([o for o in (g, f1, f2, f3) if o and o.burn and not o.hidden]); burn_out(c); yield from back_to(me, 60); yield from me.stand(12)
    return film(c, go())
def b_big(level):
    c, me = stage_(level, 58, 70); s = Coal(me); B = new(c, 190, 68, 'cobra', (98, 69), 3.4)
    def go():
        yield from me.stand(10); keys.say('a big one burns like a small one'); yield from s.light(B); yield from s.light(B, 1); keys.say('its bite goes into his fire'); c.go(strikes(B, me, 40, 8)); yield from wait(4); yield from s.vault(-34); B.light(); B.to(me.x + 38, 69, 2.2); g = new(c, -12, 73, 'grazer', (me.x - 32, 72), 3); me.dir = 'left'; yield from s.light(g, 1); me.dir = 'right'; keys.say('held heavy: feeds on both, then the burst'); B.last = 1; B.way = None; B.held_ = True; yield from s.feed([g, B]); yield from back_to(me, 58, 5); yield from me.stand(9)
    return film(c, go())
def b_fight(level):
    c, me = stage_(level, 70, 70); s = Coal(me); st = Stalk(me); f1 = new(c, 170, 70, 'crab', (108, 70), 3.4); B = new(c, 240, 68, 'ogre', (144, 69), 2)
    def go():
        yield from me.stand(8); keys.say('light: a flame on it, a bigger one back'); yield from s.light(f1); keys.say('heavy: it skips on into the big one'); yield from s.throw(); f2 = new(c, -14, 73, 'collie', (me.x - 34, 72), 2.4); f1.hit(1.2, up=1.6); f1.doom = True; me.dir = 'left'; keys.say('light on the hound'); B.to(me.x + 40, 69, 2.2); yield from s.light(f2, 1); me.dir = 'right'
        keys.say('the club: over his own fire'); c.go(strikes(B, me, 46, 8)); yield from me.stand(2); f2.to(10, v=1.4); yield from s.vault(-30); B.light(); me.dir = 'right'; keys.say('held light: the fire low under him'); g = new(c, 190, 74, 'grazer', (B.x - 26, 75), 4); yield from s.carry(26, st)
        B.last = 1; B.way = None; B.held_ = True; keys.say('held heavy: all fires come, one burst'); yield from s.feed([f for f in (f2, B) if f.burn and not f.hidden]); burn_out(c); yield from back_to(me, 70, 5); yield from me.stand(9)
    return film(c, go())
def b_combo(me, f): keys.say('out of a combo, the fire comes along'); yield from me.set.light(f, 0)
def c_light(level):
    c, me = stage_(level, 24, 66); s = Slings(me); st = Stalk(me); f1 = new(c, 150, 66, 'crab', (50, 66), 4.2)
    def go():
        yield from me.stand(14); f1.way = None; keys.say('light: takes hold, goes round, it burns'); yield from s.swing(f1); yield from s.hang(12); me.dir = 'right'
        keys.say('light by light, from one to the next'); f2 = new(c, 190, 64, 'collie', (88, 66), 7); f3 = new(c, 210, 70, 'kite', (122, 67), 7) if level > 1 else None; yield from s.swing(f2); yield from s.hang(2)
        if f3: yield from s.swing(f3, deg=180); yield from s.hang(2)
        keys.say('held: up on it, he stalks along'); s.R.free(rate=.3); f = f3 or f2; g = new(c, -12, 70, 'grazer', (52, 69), 1.8); yield from s.ride(f, -42 if f3 else -34, st); keys.say(); burn_out(c); yield from back_to(me, 24, 5, 66); yield from me.stand(9)
    return film(c, go())
def c_heavy(level):
    c, me = stage_(level, 28, 68); s = Slings(me); f1 = new(c, 150, 68, 'crab', (54, 68), 4.6)
    def go():
        yield from me.stand(12); f1.way = None; keys.say('light, then heavy: he lets go'); F_ = [new(c, 190, 69, 'collie', (112, 68), 3)] + ([new(c, 214, 70, 'kite', (134, 69), 3)] if level > 1 else []); yield from s.swing(f1); yield from s.hang(3); keys.say(('he is what is thrown, up to the first', 'he is what is thrown, through them all', 'he is what is thrown, through them all')[level - 1]); yield from s.fling(1, 60)
        a = new(c, 70, -10, 'crab', (98, 51), 2.8); b = new(c, 70, 112, 'collie', (98, 85), 2.6); yield from back_to(me, 82, 2); keys.say('held: hold of two, he draws himself back'); T = [new(c, 190, 68, 'grazer', (120, 68), 2.8), new(c, 208, 70, 'crab', (146, 69), 2.6)][:1 + (level > 1)]; yield from s.sling(a, b, dist=72)
        keys.say(); burn_out(c); yield from back_to(me, 28, 4); yield from me.stand(8 - 3 * (level > 2))
    return film(c, go())
def c_big(level):
    c, me = stage_(level, 40, 70); s = Slings(me); B = new(c, 170, 66, 'ogre', (82, 67), 5)
    def go():
        yield from me.stand(15); keys.say('a big one is the best thing to go round'); c.go(strikes(B, me, 44, 12)); yield from wait(5); B.way = None; yield from s.swing(B, deg=180); keys.say('it strikes where he was'); yield from s.hang(4); yield from s.swing(B, deg=360); yield from s.hang(1)
        g = new(c, -14, 68, 'grazer', (24, 68), 2.4); yield from s.swing(B, deg=180); yield from s.hang(1); keys.say('heavy: off it, into the small one'); yield from s.fling(-1, 36, pierce=False); me.dir = 'right'; B.dir = 'left'; B.last = 1; B.to(112, 68, .8)
        a, b = [new(c, 40, y0, k, (me.x + 24, y1), 3) for y0, y1, k in ((6, 53, 'kite'), (106, 85, 'crab'))]; yield from me.stand(7); keys.say('held: shot from between two, into it'); B.way = None; yield from s.sling(a, b, 2, 76); yield from back_to(me, 40, 5); yield from me.stand(8)
    return film(c, go())
def c_fight(level):
    c, me = stage_(level, 26, 68); s = Slings(me); st = Stalk(me); f1 = new(c, 150, 68, 'crab', (52, 68), 5); B = new(c, 176, 66, 'tripod', (102, 68), 5.6)
    def go():
        yield from me.stand(12); f1.way = None; keys.say('light: round the first, it burns'); yield from s.swing(f1); yield from s.hang(2); keys.say('and on, twice round the big one'); yield from s.swing(B, deg=180); yield from s.hang(2); yield from s.swing(B, deg=180); f2 = new(c, -30, 69, 'collie', (28, 68), 3); me.dir = 'left'
        keys.say('heavy: thrown back into the rest'); yield from s.fling(-1, 46); a = new(c, 190, 50, 'kite', (94, 51), 4.6); b = new(c, 190, 88, 'crab', (94, 85), 4.6); B.to(134, 68, 1.4); me.dir = 'right'; keys.say('dodge: a swing, out ahead'); yield from me.stand(8); yield from s.turn(74 - me.x)
        keys.say('held: back between two, shot through'); yield from me.stand(2); B.way = None; B.last = 1; yield from s.sling(a, b, 3, 84); burn_out(c); yield from back_to(me, 26, 5); yield from me.stand(9)
    return film(c, go())
def c_combo(me, f): s = me.set; keys.say('out of a combo, round what is near'); yield from s.swing(f, deg=360, hold=1); s.drop(); f.hit(2.4, up=2); f.doom = True
SCENES = dict(arms=arms, **{f'{q}_dodge': (lambda l, q=q, g=g: dodges(l, q, g)) for q, g in dict(a=a_combo, b=b_combo, c=c_combo).items()}, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight)
LEVELS = dict(a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,))
