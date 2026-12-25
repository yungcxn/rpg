# dust_mane.py: the dust that lives on him, the leading part of chapter 1. 1 a mane heavy with it, 2 two threads that smoulder back from his jaws, 3 a veil from the mane over the shoulders to the grass
# a clip is played twice (looped): the first run tells how long it is and how the dust hangs at its end, the second begins so and lets the dust's own clock run out and home: the loop closes
from types import SimpleNamespace
from dust_air import *
START = {}; ENDS = {}
def looped(fn):
    def film_(L):
        START.clear(); ENDS.clear(); fr = fn(L)
        if os.environ.get('ONCE'): return fr
        HITS.clear(); strip.LOG.clear(); START.update(ENDS, n=len(fr)); fr = fn(L); START.clear(); return fr
    return film_
def low_heap(sc, x, y, w, t):
    got = []; heap(SimpleNamespace(put=lambda c, *a, **k: got.append(c)), x, y, w, t, 5, 1); sc.put(Cell({q: v for q, v in got[0].px.items() if abs(q[0]) < w * .72 or noise2(q[0] // 2, q[1], 6) < .45}, True), x, y, shadow=False, z=-1)
class Mane:
    """full: how much is on him, 1 at rest, 0 spent; it comes back by itself"""
    def __init__(s, c, me, L):
        s.c, s.me, s.L = c, me, L; s.full = START.get('full', 1.); s.goal = 1.; s.hot = 0; s.lies = START.get('lies', .8); s.gust = 0.; s.T = {k: [list(q) for q in v] for k, v in START.get('T', {}).items()}; s.last = START.get('dir'); me.i = START.get('i', 0)
        me.part('arm', lambda px, q, p: q.side and s.body(px, q, p)); me.part('body', lambda px, q, p: q.side or s.body(px, q, p)); me.part('head', s.head); c.each.append(s.draw)
    @property
    def clock(s): n = START.get('n'); return s.c.t if n is None else min(s.c.t, max(0, n - 1 - s.c.t))
    @property
    def lives(s): return s.c.t < START.get('n', 9999) - 26
    def body(s, px, q, p):
        me, t, K, L = s.me, s.clock, red.K, s.L
        if q.back: return
        run = me.vx * me.f * 1.2; hx = me.m['head'][0] * .2
        if q.side:
            N = [(p.neck[i][0], p.neck[i][1]) for i in (-1, 2, 1)]; sh = p.trunk[-1]
            if L == 1:                          # dust lies on neck and shoulder, from above
                P = [(sh[0] - 5, sh[1] - 1), *N[:2]]
                for (x, y), v in list(px.items()):
                    if v not in 'ro': continue
                    d = min(math.hypot(x / K[0] - a, (y / K[1] - b) * 1.1) for a, b in P)
                    if d < 3.5 + 4.5 * s.full * noise2(x // 2, y // 2, 6): px[x, y] = 'u' if v == 'r' else 'o'
            A, B = (N[0][0] + 3.5, N[0][1] + 3), (sh[0] + .5, sh[1] + 4); D = {1: (9, 13, 15, 12, 9), 3: (9, 11, 12, 11, 8), 2: (0, 9, 10, 8, 0)}[L]; J = [(lerp(A[0], B[0], i / 4) - (L > 1) * (2.5 - i * .4), lerp(A[1], B[1], i / 4) - (L > 1) * 1.5, D[i], 1.5 - i * .6) for i in range(5)]
            if L == 1: J = [(sh[0] - 7, sh[1] + 1, 11, -2.5), *J]
        else: J = [((-10, -7, -3, 3, 7, 10)[i], p.sh[1] + (1 if i in (0, 5) else 5 if L > 1 else 3), (7, 10, 9, 8, 11, 7)[i] * (1.25 if L == 1 else 1), (0, 0, 0, 0, 0, 0)[i]) for i in range(6)]
        if s.full < .12: J = []
        for i, (x, y, ln, lean) in enumerate(J):
            if not ln: continue
            e = (x + 1.3 * math.sin(t * .16 + i * 1.3) - hx - run + lean, y + ln * (.4 + .6 * s.full)); red.lay(px, red.leaf((x, y), e, 6. if L == 1 and q.side else 5.4 if q.side else 4.2, .8, 'uuw' if i % 2 or L == 3 else 'uwk', (-.3, -.7))); ex, ey = math.floor(e[0] * K[0] + .5), math.floor(e[1] * K[1] + .5)
            if L == 2: px[ex, ey - 1] = 'o'; px[ex, ey] = 's' if (t // 4 + i) % 5 == 0 else 'r'; px[ex + 1, ey - 1] = 'r'
            if L == 3: lit = (t // 3 + i * 2) % 10; px.update({(ex, ey - 1): 's' if lit < 3 else 'o', (ex + 1, ey - 1): 'W' if lit == 1 else 's' if lit < 3 else 'o', (ex, ey): 'o', (ex + 1, ey): 'o' if lit < 6 else 'r', (ex, ey - 2): 'o' if lit < 5 else 'u'})
        if L == 1 and q.side and s.full > .12:           # the crest: tufts that stand off his nape and bend back
            for i, (a, n) in enumerate(((.15, 7), (.55, 9), (.95, 8))): x, y = lerp(N[2][0], sh[0] - 5, a) - 1, lerp(N[2][1], sh[1] - 3, a) - 2; red.lay(px, red.leaf((x, y), (x - n * .8 - run * .6 + .7 * math.sin(t * .13 + i), y - n * .55 * (.3 + .7 * s.full) + abs(run) * .5), 4.6, .8, 'uuw', (-.3, -.7))); px[math.floor((x - 2) * K[0]), math.floor((y - 2.5) * K[1])] = px[math.floor((x - 2) * K[0]) - 1, math.floor((y - 2.5) * K[1])] = 'o'
        if L > 1:                               # the lit seam in the throat
            beat = .5 + .5 * math.sin(t * .13); hot = max(s.hot, .35 + .4 * beat); T = 'os' if L == 2 else 'sW'
            if q.side:
                C = gait.crv([(sh[0] + 3.5, sh[1] + 5), (p.neck[1][0] + 1.8, p.neck[1][1] + 3), (p.neck[2][0] + 1.5, p.neck[2][1] + 3)])
                for i, (x, y, *_) in enumerate(C):
                    x, y = round(x * K[0]), round(y * K[1])
                    for a in (-1, 0, 1):
                        if px.get((x + a, y), 'k') != 'k': px[x + a, y] = (T[1] if hot > .3 + .6 * abs(i / len(C) - (t * .035) % 1.4) else T[0]) if a == 0 else 'o' if a else T[0]
            else:
                y0 = round((p.sh[1] - 1) * K[1])
                for j in range(3 if L == 2 else 4):
                    for a in range(-3 + j // 2, 4 - j // 2): px.get((a, y0 + j * 2)) in tuple('rwuksn') and px.__setitem__((a, y0 + j * 2), T[1] if abs(a) < 2 and hot > .4 + .12 * j else T[0])
    def head(s, px, q, p):                          # 2: the corners of the jaws smoulder; 3: the gullet is lit between the teeth
        if s.L < 2 or q.back: return
        x, y = s.me.spot('jaws') if s.me.p is not None else (0, 0); fl = s.clock // 4 % 3; P = {(-6, 0): 'o', (-5, 0): 's', (-7, -1): 'o'} if q.side else {(-5, -1): 'o', (-4, 0): 's', (5, -1): 'o', (4, 0): 's'}
        for (a, b), c in P.items(): px[round(x) + a, round(y) + b] = 'W' if s.L == 3 and c == 's' and fl == 0 else c
    def chain(s, key, root, still, run, lag=.55):       # points that hang on one another: (back, up) from the one before it, at rest and in a run
        me = s.me; f = me.f; G = [root]; n = len(still); T = s.T.get(key)
        for i in range(n): g = s.gust; a = [lerp(still[i][j], run[i][j], g) for j in (0, 1)]; G.append((G[-1][0] - f * a[0], max(1.5, G[-1][1] + a[1] + math.sin(s.clock * .12 - i * .9 + len(key)) * (.5 + 1.1 * g))))
        if T is None or len(T) != n + 1: T = s.T[key] = [list(q) for q in G]
        for i, (q, g) in enumerate(zip(T, G)): k = 1 if i == 0 else lag * .8 ** (i / 2); q[0] += (g[0] - q[0]) * k; q[1] += (g[1] - q[1]) * k
        return T
    def draw(s, sc, t):
        me, c = s.me, s.c; s.full += (s.goal - s.full) * .07; f = me.f; side = me.dir in ('left', 'right'); jx, jy, ju = me.at('jaws'); nx, ny, nu = me.at('nape'); t_ = s.clock; fast = math.hypot(me.vx, me.vy)
        s.gust += (min(1, fast / 2.2) - s.gust) * .14; still = fast < .3 and me.m['lift'] < 1; s.lies = max(0., min(1., s.lies + (.03 if still else -.12)))
        if s.last != me.dir: s.T.clear(); s.last = me.dir
        c.t > 2 and ENDS.update(full=s.full, lies=s.lies, i=me.i - 1, dir=me.dir, T=s.T)
        if me.hidden: return
        if s.L == 1:                            # it runs off the locks; where he stands a heap grows under them
            for i in range(3):
                u0 = nu - 8 - 2 * i; x = nx + f * (9 - 6 * i) if side else nx + (i - 1) * 7
                for k in range(int(u0 * s.full)):
                    if noise2(k + i * 31, (t_ * 2 + k) // 7, 2) > .45: sc.put(Cell({(0, 0): 'u', (1, 0): 'uw'[k % 3 == 0]}, True), x + .8 * math.sin(k * .5 - t_ * .3) - me.vx * k * .16, me.y + 1, lift=u0 - k, shadow=False)
            s.lies > .15 and low_heap(sc, nx + f * 6 if side else nx, me.y + (2 if side else 3), 10 * s.lies, t_); return
        if s.L == 2: s.threads(sc, t_, side, jx, ju, nx, nu); s.creep(sc, t_, 7, 3.); t % 11 == 0 and s.lives and c.rise_('ember', nx - f * random.uniform(6, 20), me.y + 1, nu + 6, 1, 3, .6, 20)
        if s.L == 3: s.veil(sc, t_, side, nx, nu); s.creep(sc, t_, 11, 3.6)
    def threads(s, sc, t, side, jx, ju, nx, nu):       # two fuses: from the corners of his jaws back along jaw and neck and off over his back; embers run along them
        me = s.me; f = me.f; px = {}
        R = (((jx - 7 * f, ju + 1), [(7, 1), (6, 2.5), (8, 3), (9, 0), (8, -2), (7, -3)], [(7, 1), (7, 2), (10, 1), (12, 0), (12, 0), (11, -1)]), ((jx - 7 * f, ju - 1), [(6, -2), (7, -1), (8, 0), (9, 0), (9, -1), (7, -4)], [(6, -2), (8, 0), (11, 1), (12, 0), (12, 0), (10, -1)])) if side else (((jx - 5, ju + 1), [(5, 1), (6, 3), (7, 3), (7, 0), (5, -3)], [(5, 1), (6, 3), (7, 3), (7, 0), (5, -3)]), ((jx + 5, ju + 1), [(-5, 1), (-6, 4), (-7, 2), (-7, 1), (-6, -3)], [(-5, 1), (-6, 4), (-7, 2), (-7, 1), (-6, -3)]))
        for j, (root, a, b) in enumerate(R):
            T = s.chain('ab'[j], root, a, b); C = gait.crv([(x, u) for x, u in T]); n = len(C)
            for i, (x, u, *_) in enumerate(C):
                q = i / n
                if q > s.full + .12 or q > .5 and noise2((i - t) // 3, j, 8) < (q - .5) * 1.3: continue
                x, y = math.floor(x + .5), -math.floor(u + math.sin(i * .35 - t * .2 + j * 2) * 1.6 * q + .5); e = (i - t // 2 + j * 9) % 17
                for b_ in range(2 if q < .8 else 1): px[x, y + b_] = 's' if e == 0 and b_ == 0 else 'o' if e < 3 else 'u' if b_ == 0 else 'w'
        sc.put(Cell(px, True), 0, me.y + .6, lift=.6, shadow=False)
    def veil(s, sc, t, side, nx, nu):               # behind him the broad sheet, before him a thin one over the shoulder
        me = s.me; f = me.f
        if side: S = [('back', (nx - 1 * f, nu + 5), [(8, 3), (9, 0), (9, -5), (8, -8), (8, -8), (8, -6), (8, -3)], [(9, 3), (10, 0), (11, -1), (11, -3), (11, -3), (11, -3), (11, -2)], (5, 6, 8, 9, 10, 10, 9, 7), (4, 5, 6.5, 7, 7, 6.4, 4.6, 2.6), 1.16, -.8), ('fore', (nx + 1 * f, nu - 3), [(6, -2), (7, -3), (7, -3), (7, -3), (6, -3)], [(7, -1), (8, -1), (9, -1), (9, -1), (9, -2)], (4, 4.6, 5, 5, 4.6, 4), (3, 3, 2.8, 2.4, 2, 1.6), .74, .5)]
        else: S = [(k, (nx + w * 5, nu + 4), [(-w * f * 8, 1), (-w * f * 8, -4), (-w * f * 6, -7), (-w * f * 4, -7), (-w * f * 3, -5)], [(-w * f * 8, 2), (-w * f * 8, -2), (-w * f * 6, -6), (-w * f * 5, -7), (-w * f * 3, -5)], (5, 6, 6, 7, 7, 7), (4, 5, 6, 6, 5, 3), 1., -.8) for k, w in (('l', -1), ('rr', 1))]
        for key, root, a, b, RX, RY, k, z in S:
            T = s.chain(key, root, a, b, .5); B = []
            for i, (x, u) in enumerate(T):
                if i / len(T) > s.full + .25: break
                g = Blob(x, me.y + (1 if u < 6 else 0), max(1.5, u), 0, kind='fix'); g.rx, g.ry, g.k, g.fix = RX[i] * (1 + .15 * s.gust), RY[i] * (1 - .25 * s.gust), k * (.7 + .3 * s.full), .3; B.append(g)
            w_, _ = mass(B, t, 3, .35 * f); sc.put(Cell(w_, True), 0, me.y + z, lift=me.y + z, shadow=False)
        q = random.choice(s.T['back' if side else 'l']); s.c.t % 4 == 0 and s.lives and s.c.rise_('ember', q[0], me.y, q[1], 1, 3, .7, 26)
    def creep(s, sc, t, n, h):                      # low over the grass round his paws, off to his lee side
        me = s.me; B = []
        if me.m['lift'] > 2: return
        for i in range(n): a = i / n * math.tau + .3 * math.sin(t * .03 + i); r = 17 + 5 * math.sin(i * 2.4 + t * .05); b = Blob(me.x + math.cos(a) * r - me.vx * 5, me.y + 1 + math.sin(a) * 4, 1.5, 0, kind='fix'); b.rx, b.ry, b.k, b.fix = 6 + 2 * math.sin(i * 1.7 + t * .04), h * .8, .62 + .2 * math.sin(t * .06 + i * 2), .5; B.append(b)
        w, _ = mass(B, t, s.L, .2); sc.put(Cell(w, True), 0, me.y - 9, lift=me.y - 9, shadow=False)
