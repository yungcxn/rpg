# cord.py: the Nerve on the wire body: One Nerve. he lets a nerve of his own out of the end of his head; it goes from foe to foe, each light press runs
# through all who hang on it and takes the next. links are ropes with weight: they hang, drag in the grass, sing when too long, tear
import moves, keys, mob
import body_wire
from scene import *
from scene import _all
U = random.uniform
FIRST, LINK, LEAP_ = 72, 48, 40                       # him to the first, foe to foe, how far the end leaps
MOST = (2, 4, 6); SING = 15; JOIN = 20                # frames two ends need to find each other
SPEED = 6.5; DARK = dict(y='b', W='i', i='p', b='n', p='w')      # how fast a lump runs; the nerve while it is fed through
# a body fed with light goes a step paler a lump, by its own colours; its outline never
STEP = dict(n='byyy', b='yyWW', y='WWWW', w='piie', p='iieW', r='ieeW', u='ieWW', i='eeWW', o='eeWW', s='eWWW', e='WWWW', g='yyWW', l='eWWW'); BURNT = dict(W='u', y='n', b='n', e='u', s='u', o='w', r='w', i='w', u='w', p='w')
def pale(n): return {c: q[n - 1] for c, q in STEP.items()}
# a level: thickness, tail at rest and on a foe, pulse and burst tones white to dead
WIDE_ = (1.9, 2.9, 4.0); REST_L = (27, 38, 50); TAIL_L = (17, 20, 24); HOT = ('Wipw', 'Wipn', 'WWyp')
N8 = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
def film(c, g, most=330):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=most); c.sc._close(); return c.sc.frames[:end[0] if end else most]
class Rope:
    """a rope with weight in x, y, height between two held ends (or one): L its length, tight 0..1 how it sings"""
    def __init__(s, pts, L): s.p = [list(q) for q in pts]; s.o = [list(q) for q in pts]; s.L = L; s.tight = 0; s.sing = 0; s.age = 0; s.glow = 0; s.gap = 0
    def step(s, a, b=None, aim=None, t=0, wind=.05):
        n = len(s.p); s.age += 1
        for i, (p, o) in enumerate(zip(s.p, s.o)):
            low = p[2] <= .7; d = .55 if low else .88; v = [(p[j] - o[j]) * d for j in (0, 1, 2)]; o[:] = p
            p[0] += v[0] + wind * math.sin(t * .09 + i * .7) * (not low); p[1] += v[1] + wind * .6 * math.sin(t * .07 + i * .5 + 1) * (not low); p[2] = max(.6, p[2] + v[2] - .5)
        if aim:                                      # the free end feels toward a place
            for j, w in ((n - 1, .30), (n - 2, .2), (n - 3, .12), (n - 4, .06)):
                for k in (0, 1, 2): s.p[j][k] += (aim[k] - s.p[j][k]) * w
        g = s.L / (n - 1)
        for _ in range(9):
            s.p[0][:] = a
            if b: s.p[-1][:] = b
            for i in range(n - 1):
                p, q = s.p[i], s.p[i + 1]; d = math.dist(p, q) or .01
                if d <= g: continue
                k = (d - g) / d * .5
                for j in (0, 1, 2): m = (q[j] - p[j]) * k; p[j] += m; q[j] -= m
        s.p[0][:] = a
        if b: s.p[-1][:] = b
def resample(P_, n):
    L = [0]
    for a, b in zip(P_, P_[1:]): L.append(L[-1] + math.dist(a, b))
    out = []; j = 0
    for i in range(n):
        w = L[-1] * i / (n - 1)
        while j < len(L) - 2 and L[j + 1] < w: j += 1
        k = min(1, (w - L[j]) / max(.001, L[j + 1] - L[j])); out.append([lerp(p, q, k) for p, q in zip(P_[j], P_[j + 1])])
    return out
class Nerve(Act):
    def __init__(s, me):
        super().__init__(me.c, {}, me.x, me.y, 'right'); s.me, s.l, s.solid = me, me.level, False; me.cord = s; me.c.acts.append(s); s.on, s.links, s.dead, s.pulses, s.marks, s.flecks, s.ghosts = [], [], [], [], [], [], []
        s.side = 0; s.want = 0; s.reel = 0; s.lumps = []; s.fray = 0; s.dim = 0; s.feeding = False; s.strike = None; s.grow = 1; s.quick = False; s.root = s.leave(); s.crack = None; s.tail = Rope(resample([s.root, (me.x - 13 * me.f, me.y + 2, .6), (me.x - 30 * me.f, me.y + 4, .6)], 16), REST_L[s.l - 1]); s.blind = False
        for i in range(60): s.free_end(i - 60)
    def leave(s):                                    # where it comes out of him: it slides round the back of his head to the end that faces the first foe
        me = s.me; a, b = [me.world(body_wire.cord(me, e)) for e in (('behind', 'ahead') if me.side_ == 'right' else ('left', 'right'))]; k = s.side; return tuple(lerp(u, v, k) for u, v in zip(a, b))
    def stops(s): return [s.leave()] + [f.neck() for f in s.on]
    def free(s): return [f for f in s.me.c.foes if not f.hidden and f not in s.on and not f.sly]
    def next(s):
        if len(s.on) >= MOST[s.l - 1]: return None
        a = s.on[-1] if s.on else s.me; R = LEAP_ if s.on else 60; q = [(math.hypot(f.x - a.x, f.y - a.y), i, f) for i, f in enumerate(s.free())]; q = [v for v in q if v[0] <= R]; return min(q)[2] if q else None
    def tick(s):
        me = s.me; s.x, s.y = me.x, me.y; t = s.c.t; nx = s.on[0] if s.on else s.next()
        if me.side_ == 'right': s.want = 0 if nx is None else float((nx.x - me.x) * me.f > 0)
        else: s.want = 0 if nx is None or nx.x < me.x else 1
        s.side += max(-.2, min(.2, s.want - s.side)); s.dim = min(1, s.dim + .25) if s.feeding else max(0, s.dim - .04); s.fray = s.fray if s.feeding else max(0, s.fray - .014)
        for f in [f for f in s.on if f.hidden]: s.heal(f)
        s.knit(); P_ = s.stops(); prev = me
        for i, (r, f) in enumerate(zip(list(s.links), list(s.on))):
            a, b = P_[i], P_[i + 1]; d = math.dist(a, b); flat = math.hypot(f.x - prev.x, f.y - prev.y); lim = FIRST if i == 0 else LINK; prev = f
            slack = max(0, 1 - d / lim) * (24 if i == 0 else 19) * (1 - .9 * s.reel) + 1; r.L += (d + slack - r.L) * (.35 if r.L < d + slack else .2); r.tight += (max(0, min(1, (flat - lim + 7) / 7)) - r.tight) * .4; r.step(a, b, t=t)
            if flat > lim: r.sing += 1
            else: r.sing = max(0, r.sing - 2)
            if r.sing >= SING: s.tear(i); break
        s.free_end(t)
        for r in s.dead: r.step(r.hold.neck() if r.hold and not r.hold.hidden else r.p[0], t=t); r.L *= .97
        s.dead = [r for r in s.dead if r.age < 30]
        for p in s.pulses: p[0] += p[1]
        s.pulses = [p for p in s.pulses if -20 < p[0] < 420 and p[3] > s.c.t]
        if s.reel or any(r.tight > .5 for r in s.links): [Fleck(s.c, s.l, *random.choice(r.p[2:-2]), U(-.3, .3), .4) for r in s.links if t % 4 == 0 and (r.tight > .5 or s.reel)]
        elif t % (26, 17, 11)[s.l - 1] == 0 and not me.hidden: Fleck(s.c, s.l, *s.tail.p[-1], U(-.2, .2), .2)
        W_ = s.ways()
        for q in s.lumps:                            # a lump stops at each foe it reaches: that one keeps the biggest part, a smaller one goes on
            q[0] += SPEED
            if q[1] < len(W_) and q[0] >= W_[q[1]]: s.on[q[1]].feed(q[1]); q[1] += 1
        s.lumps = [q for q in s.lumps if q[1] < min(q[2], len(W_))]
        for r in s.links + [s.tail]:                 # what drags in the grass combs it
            for i in range(2, len(r.p) - 1, 2):
                p, o = r.p[i], r.o[i]
                if p[2] < 1.2 and math.hypot(p[0] - o[0], p[1] - o[1]) > .7: s.marks.append(({(0, 0): 'g', (1, 0): 'g', (0, 1): 'g'}, round(p[0]), round(p[1]), t, 26, 5)); U(0, 1) < .06 and s.c.burst('turf', p[0], p[1], 1, 1, .6, 0, 360, lift=.7, shape='leaf', rest=10, glow=False)
        for p in s.c.pieces:                          # scrap flies clear of him
            d = p.x - me.x; w = 1 if d >= 0 else -1
            if p.t == 0 and abs(d) < 40: p.vx = w * max(abs(p.vx), (40 - abs(d)) / 14, .4)
        for q in s.flecks: q.step()
        s.flecks = [q for q in s.flecks if q.t < q.life]
    def free_end(s, t):
        me = s.me; a = s.stops()[-1]; home_ = not s.on; T = s.tail; full = REST_L[s.l - 1] if home_ else TAIL_L[s.l - 1]; f = s.next() if not s.blind else None; s.grow = min(1, s.grow + .09)
        if s.strike:                                 # two frames through the air, then it is in
            g, i, x = s.strike; i += 1; s.strike = (g, i, x); b = g.neck() if hasattr(g, 'neck') else g; q = tuple(lerp(u, v, (.62, 1)[min(1, i - 1)]) for u, v in zip(x, b)); s.ghosts.append(([tuple(p) for p in T.p], s.c.t)); T.L = math.dist(a, q) + 3; T.p = resample([a, (lerp(a[0], q[0], .5), lerp(a[1], q[1], .5), lerp(a[2], q[2], .5) + 7 * (i < 2)), q], 16); T.o = [list(p) for p in T.p]; return
        aim = None
        if f: b = f.neck(); d = math.dist(a, b) or 1; w = min(d - 7, full * .92) * (.8 + .2 * math.sin(t * .28)); aim = [a[0] + (b[0] - a[0]) / d * w, a[1] + (b[1] - a[1]) / d * w + 1.6 * math.sin(t * .19), a[2] + (b[2] - a[2]) / d * w + 5 + 2.2 * math.sin(t * .23)]
        elif home_: tip = T.p[-1]; aim = [me.x - me.f * (full * .66 + 4) * (1 if me.side_ == 'right' else .9), me.y + 5 + 2 * math.sin(t * .05), 7 + s.l * 1.5 + 2.5 * math.sin(t * .11)] if abs(me.vx) + abs(me.vy) < .4 else None
        T.L += ((full * s.grow) - T.L) * .25; T.step(a, None, aim, t)
    def pulse(s, size=1, speed=14, back=False, at=0): p = [at, -speed if back else speed, size, s.c.t + 60]; s.pulses.append(p); return p
    def ways(s):                                     # how far along the nerve each foe sits, from him
        out = []; d = 0
        for r in s.links: d += sum(math.dist(a, b) for a, b in zip(r.p, r.p[1:])); out.append(d)
        return out
    def join(s, f): s.links.append(s.tail); s.tail.sing = 0; s.on.append(f); f.cord = s; f.sewn = s.c.t; q = f.neck(); s.grow = .1; s.tail = Rope([(q[0], q[1], q[2]) for _ in range(16)], 2); s.strike = None
    def loose(s, i, q=None):                         # all from the i-th on are free; the rope behind them falls dead
        for r, f in list(zip(s.links, s.on))[i + 1:]: r.hold = f; r.age = 0; s.dead.append(r)
        for f in s.on[i:]: f.cord = None; f.freed = s.c.t; f.hit(1.2 * (1 if f.x > s.me.x else -1), up=1.2, stun=9, scrap=False)
        s.tail.hold = s.on[-1]; s.tail.age = 0; s.dead.append(s.tail); s.on = s.on[:i]
    def tear(s, i):
        r = s.links[i]; m = len(r.p) // 2; q = r.p[m]; flare(s.c, q[0], q[1], q[2], s.l, math.degrees(math.atan2(r.p[-1][1] - r.p[0][1], r.p[-1][0] - r.p[0][0])), .75); f = s.on[i]; s.loose(i); s.links = s.links[:i]
        b = Rope(resample(r.p[:m:-1], 12), 20); b.hold = f; s.dead.append(b); s.tail = Rope(resample(r.p[:m + 1], 16), math.dist(r.p[0], r.p[m]) + 2); s.grow = .8
        for rope, w in ((b, 1), (s.tail, -1)):       # both ends fly home, curling
            dx, dy = r.p[-1][0] - r.p[0][0], r.p[-1][1] - r.p[0][1]; d = math.hypot(dx, dy) or 1
            for j in range(6, len(rope.p)): k = j / len(rope.p); rope.o[j] = [rope.p[j][0] - w * dx / d * 5 * k, rope.p[j][1] - w * dy / d * 5 * k, rope.p[j][2] - 2.5 * k]
    def heal(s, f):                                  # who hangs between two is dead: the two ends find each other, else it tears
        i = s.on.index(f); f.cord = None; a = s.on[i - 1] if i else s.me
        if i == len(s.on) - 1: s.tail = Rope(resample(s.links[i].p, 16), TAIL_L[s.l - 1]); s.links.pop(); s.on.pop(); s.grow = .8; return
        g = s.on[i + 1]
        if math.hypot(g.x - a.x, g.y - a.y) > (FIRST if i == 0 else LINK): r = s.links[i]; s.loose(i); s.links = s.links[:i]; s.tail = Rope(resample(r.p, 16), 20); return
        p = resample(s.links[i].p + s.links[i + 1].p[1:], 16); r = Rope(p, sum(math.dist(u, v) for u, v in zip(p, p[1:]))); s.links[i:i + 2] = [r]; s.on.pop(i); r.gap = 0 if s.feeding or s.quick else JOIN
    def knit(s):                                     # the two ends: they feel for each other, meet, a spark, one nerve again
        for r in s.links:
            if r.gap:
                r.gap -= 1
                if r.gap == 0: a, b = r.p[7], r.p[8]; q = [(u + v) / 2 for u, v in zip(a, b)]; r.glow = s.c.t + 12; flare(s.c, q[0], q[1], q[2] + 9, s.l, None, .85, z=3, n=5); s.c.jolt = max(s.c.jolt, 2); [Fleck(s.c, s.l, q[0], q[1], q[2] + 9, U(-1.5, 1.5), U(.3, 1.3)) for _ in range(5)]
    def drop(s):                                     # he lets all go
        if s.on: r = s.links[0]; s.loose(0); s.links = []; s.tail = Rope(resample(r.p, 16), 30); s.grow = .6
    def heat(s, d, t):                               # 0 cold .. 1.3 white, and how it swells there
        h = 0; w = 0
        for x, v, size, _ in s.pulses:
            k = (x - d) * (1 if v > 0 else -1)
            if -4 < k < 20: q = 1.3 if k < 5 else 1.3 * (1 - (k - 5) / 15); h = max(h, q * min(1, size)); w = max(w, size * (1.8 if k < 6 else .8 * (1 - k / 20)))
        return h, w
    def lump(s, d, order, W):                        # 0..1 how deep in a lump this place lies, and how much wider the nerve is there
        k = max([1 - abs(d - x) / (12.5 - 2 * j) for x, j, _ in s.lumps if abs(d - x) < 12.5 - 2 * j], default=0); return k, max(0, (6.6, 4.4, 3.4, 2.4)[min(3, order)] + .35 * s.l - W) * min(1, k * 1.9) ** .75 * min(1, d / 7)
    def paint(s, r, d0, order, t, tail=False, dead=0):      # one rope to px by the ground they hang over
        l = s.l; G = {}; sh = {}; pts = curve3(r.p); D = d0; W = max(1.2, WIDE_[l - 1] * (1 - .12 * min(4, order))) ; N = len(pts); last = pts[0]; sing = r.tight > .55 and not tail; J = math.sin(t * 2.6) * 1.7 * r.tight; torn = []; gap = r.gap; open_ = 0 if not gap or tail or dead else (.44 + .05 * math.sin(t * .5)) * min(1, (JOIN - gap + 1) / 3) * min(1, gap / 9) ** .6
        for i, (x, y, h) in enumerate(pts):
            D += math.dist((x, y, h), last); last = (x, y, h); a, b = pts[max(0, i - 3)], pts[min(N - 1, i + 3)]; dx, dy = b[0] - a[0], (b[1] - b[2]) - (a[1] - a[2]); m = math.hypot(dx, dy) or 1; ux, uy = -dy / m, dx / m
            if uy + ux * .6 < 0: ux, uy = -ux, -uy
            u = i / max(1, N - 1); H, S = s.heat(D, t) if not dead else (0, 0); Q, S2 = s.lump(D, order, W) if s.lumps and not tail and not dead else (0, 0); S = max(S, S2)
            if open_:                                # one fell between them: two ends that rear up and feel for each other
                e = abs(u - .5) - open_ / 2; h += 15 * max(0, 1 - max(0, e) / .3) ** 1.6 * min(1, open_ / .2)
                if e < 0: sh[round(x), round(y) + 1] = 'g'; continue
                H = max(H, .95 * (e < .07))
            sh[round(x), round(y) + 1] = 'g'; w = W * (1 - .45 * u if tail else 1) + S; g = round(y + .3); X, Y = x, y - h; L_ = G.setdefault(g, {}); beat = (D * .06 - t * .11) % 3
            if sing: X += ux * J * math.sin(u * math.pi); Y += uy * J * math.sin(u * math.pi); L_[round(X), round(Y)] = 'W' if (i + t * 3) % 11 < 8 else 'i'; continue
            if r.glow > t: H = max(H, 1)
            knot = l == 2 and 0 < D % 13 < 5; w += 2.6 * knot; q = -w / 2
            while q <= w / 2:
                v = (q + w / 2) / max(.6, w)
                if dead: c = 'bnw'[min(2, int(v * 3))] if dead < .5 else 'nnk'[min(2, int(v * 3))]
                elif Q > .06: m = Q * 1.5 + .42 - abs(v - .38) * 1.1; c = 'W' if m > .6 else 'e' if m > .38 else 'i' if m > .16 else 'p'
                elif H > .85: c = 'W' if .12 < v < .85 else 'i'
                elif H > .45: c = 'W' if .3 < v < .6 else 'i' if v < .75 else 'p'
                elif H > .2: c = 'i' if .2 < v < .7 else 'p'
                elif l == 1: c = 'b' if v < .4 else 'i' if beat < .5 and v < .8 else 'n'
                elif l == 2: c = ('b' if v < .28 else 'i' if .35 < v < .66 else 'p' if v < .75 else 'n') if knot else ('b' if v < .36 else 'p' if v < .6 and beat < 1.4 else 'n')
                else: c = 'y' if v < .16 else 'b' if v < .32 else ('W' if beat < .5 else 'i' if beat < 1.9 else 'p') if v < .62 else 'p' if v < .74 and beat < 1 else 'n'
                L_[round(X + ux * q), round(Y + uy * q)] = DARK.get(c, c) if s.dim > .5 and not dead and Q <= .06 and H <= .2 and not knot else c; q += .5
            if l == 3 and not dead and i % 17 == 9 and w < 9:       # hairs of the nerve stand off it and feel
                sd = 1 if i // 17 % 2 else -1; a = math.atan2(uy * sd, ux * sd) + .5 * math.sin(t * .16 + i); XX, YY = X + math.cos(a) * W / 2, Y + math.sin(a) * W / 2
                for k in range(4): XX += math.cos(a); YY += math.sin(a); a += .25 * sd; L_[round(XX), round(YY)] = 'nbiW'[k] if H < .5 else 'iWWW'[k]
            if s.fray > .02 and not dead and not tail and i % 8 == 3 and noise2(int(D) // 4, order, 71) < s.fray * (1, .5, .28, .14)[min(3, order)] and 6 < D:       # torn strands: what the feeding cost the nerve
                sd = 1 if noise2(int(D) // 4, order, 5) > .4 else -1; a = math.atan2(uy * sd, ux * sd) + .5 * (noise2(int(D) // 4, 3) - .5) + .25 * math.sin(t * .2 + i); XX, YY = X + math.cos(a) * w / 2, Y + math.sin(a) * w / 2; cv = .35 + .3 * noise2(int(D) // 4, 9)
                for k in range(5 + l): XX += math.cos(a); YY += math.sin(a); a += cv * (k > 1) * (1 if i % 16 < 8 else -1); torn.append((L_, round(XX), round(YY), 'ieWWeeip'[k]))
        for L_, a, b, q in torn: L_[a, b] = q
        if tail or dead:                             # its end: three soft fingers that open toward who is next
            a, b = pts[-5 if N > 5 else 0], pts[-1]; g = math.atan2((b[1] - b[2]) - (a[1] - a[2]), b[0] - a[0]); op = .35 + (.55 + .2 * math.sin(t * .3) if s.next() and not dead else 0) if not s.strike else .15; L_ = G.setdefault(round(b[1] + .3), {})
            for e in (-1, 0, 1):
                v = g + e * op * 1.2; x, y = b[0], b[1] - b[2]
                for k in range(3 + l - (e == 0)): x += math.cos(v); y += math.sin(v); v -= e * .3; L_[round(x), round(y)] = ('npiWWW' if not dead else 'nnnnnn')[min(5, k + (3 - l) * (k > 0))]
        return G, sh, D
    def draw(s, sc):
        me = s.me; t = s.c.t; keep = []
        for m in s.marks:
            k = (t - m[3]) / m[4]
            if k < 1: keep.append(m); sc.flat(Cell({q: v if k < .5 or v == 'g' else 'g' for q, v in m[0].items() if noise2(q[0] + m[1], q[1] + m[2], m[5]) > (k - .4) * 1.8}, True), m[1], m[2])
        s.marks = keep[-160:]
        for q in s.flecks: q.draw(sc)
        if me.hidden: return
        D = 0; px, own, shade = {}, {}, {}; jobs = [(r, j, False, 0) for j, r in enumerate(s.links)] + [(s.tail, len(s.links), True, 0)] + [(r, 2, True, max(.01, r.age / 30)) for r in s.dead]
        for r, j, tail, dead in jobs:
            G, sh, e = s.paint(r, 0 if dead else D, j, t, tail, dead); D = D if dead else e; shade.update(sh)
            if dead: G = {g: {p: v for p, v in q.items() if noise2(p[0], p[1], 2) > (dead - .55) * 2.2} for g, q in G.items()}
            for g, q in G.items(): px.update(q); own.update({p: g for p in q})
        sc.flat(Cell(shade), 0, 0); full = ink(px); G = {}
        for q, c in full.items():
            g = own.get(q)
            if g is None: g = next((own[q[0] + a, q[1] + b] for a, b in N8 if (q[0] + a, q[1] + b) in own), None)
            if g is None: continue
            z = 0
            if abs(q[0] - me.x) < 15 and g < me.y + 9: g, z = round(me.y), -.6 if me.side_ != 'up' else .6       # behind him, never over his face
            for f in s.me.c.foes:                    # nor over a foe's: it goes in at the back
                if not f.hidden and abs(q[0] - f.x) < 12 and abs(g - f.y) < 7 and g >= f.y - 1: g = round(f.y) - 1
            G.setdefault((g, z), {})[q[0], q[1] - g] = c
        for (g, z), q in G.items(): sc.put(Cell(q, True), 0, g, shadow=False, z=z)
        s.ghosts = [v for v in s.ghosts if t - v[1] < 4]
        for P_, t0 in s.ghosts:                      # the limb itself, once more, thinner, darker, torn
            k = t - t0; way = curve3(P_); M = len(way); q = {(round(x), round(y - h)): 'ipn'[min(2, k - 1)] if k else 'i' for i, (x, y, h) in enumerate(way) if soft(x, y - h, k) < .25 + .9 * i / M - .16 * k and i > M * .3}; sc.put(Cell({(x, y - round(me.y)): v for (x, y), v in q.items() if abs(x - me.x) > 9 or y > me.y - 14 or y < me.y - 28}, True), 0, me.y, shadow=False, z=-.7)
def curve3(P_):                                      # smooth, a place every half px
    P_ = [P_[0], *P_, P_[-1]]; out = []
    for a, b, c, d in zip(P_, P_[1:], P_[2:], P_[3:]):
        m = max(1, round(math.dist(b, c) * 1.9))
        for i in range(m): t = i / m; out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1, 2)))
    return out + [tuple(P_[-2])]
class Fleck:                                         # light that falls off it: 1 a drop that splats, 2 a spark that jumps, 3 a hair that grows up and goes out
    def __init__(s, c, l, x, y, up, vx=0, vu=0): s.l, s.x, s.y, s.up, s.vx, s.vu, s.t, s.s = l, x, y, up, vx, vu, 0, U(0, 6.28); s.life = round((24, 11, 26)[l - 1] * U(.8, 1.2)); F = c.me.cord.flecks; F.append(s) if len(F) < 46 else 0
    def step(s):
        s.t += 1; s.x += s.vx; s.up += s.vu; s.vx *= .93; s.vu = (s.vu - .13, s.vu * .9, min(.4, s.vu * .9 + .03))[s.l - 1]
        if s.l == 2 and s.t % 4 == 0: s.x += U(-4, 4); s.up += U(-3, 3); s.s = U(0, 6.28)
        if s.up < 0: s.up = 0; s.vu = s.vx = 0; s.life = min(s.life, s.t + 9)
    def draw(s, sc):
        k = s.t / s.life; x = y = 0; px = {}
        if s.l == 1: px = ink({(0, 0): 'W', (0, 1): 'i', (1, 1): 'p', (1, 0): 'i'}) if s.up > 0 else {(-1, 0): 'p', (0, 0): 'i', (1, 0): 'i', (2, 0): 'p', (0, 1): 'w'}
        else:
            a = s.s if s.l == 2 else -1.57 + .5 * math.sin(s.s)
            for i in range(7 if s.l == 2 else round(2 + 6 * math.sin(min(1, k * 1.3) * math.pi))): a += (.9 if i % 4 < 2 else -.9) if s.l == 2 else .25 * math.sin(s.s + i * .6 + s.t * .1); x += math.cos(a); y += math.sin(a); px[round(x), round(y)] = ('W' if i < 3 else 'i') if s.l == 2 else 'pbiWWWWW'[i]
            px = ink(px) if s.l == 2 and s.t % 4 < 3 or s.l == 3 and k < .6 else px
        sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=1)
def boughs(l, way, size, n, spread):                 # the forks of a nerve: 1 short smooth lashes, 2 jagged, 3 long, bowed and forked
    out = []; R = (13, 17, 22)[l - 1] * size
    def grow(x, y, a, L, w, m0, deep):
        pts = [(x, y)]; cv = U(-.12, .12); b = a
        for q in range(max(2, round(L))):
            b = a + U(.4, .95) * (1 if q // 4 % 2 else -1) if l == 2 and q % 4 == 0 else b + cv * (l != 2); x += math.cos(b); y += math.sin(b); pts.append((x, y))
            if deep and l > 1 and q in (round(L * .4), round(L * .7)): grow(x, y, b + random.choice((-1, 1)) * U(.5, .9), L * .45, w * .7, m0 + q / L * .5, 0)
        out.append((pts, w, m0))
    for i in range(n): grow(0, 0, way + (i / max(1, n - 1) - .5) * spread + U(-.15, .15), R * U(.6, 1.15), (2.4, 1.8, 1.5)[l - 1] * size ** .4, 0, size > .6)
    return out
def flare(c, x, y, up, l, way=0, size=1.0, z=-.6, n=3):       # a blow of the nerve: it flares out along way, its root the other way, torn from the root on
    g = U(0, 6.28) if way is None else math.radians(way); t0 = c.t; B = boughs(l, g, size, n, 1.4 if way is not None else 5) + (boughs(l, g + math.pi, size * .7, 2, .8) if way is not None else []); life = (7, 8, 10)[l - 1]; hot = HOT[l - 1]
    def d(sc, t):
        k = (t - t0 + 1) / life; px = {}
        if k > 1: return
        for pts, w, m0 in B:
            for i, (a, b) in enumerate(pts):
                m = m0 + i / len(pts) * (1 if m0 == 0 else .5)
                if not (k - .35) * 1.7 < m < k * 3.6: continue
                h = m * .6 + k * .7
                for q in ((0, 0), (1, 0), (0, 1), (1, 1), (-1, 0))[:max(1, round(w * (1 - .6 * m) * (1 - k * .5) * 2))]: px[round(a) + q[0], round(b) + q[1]] = hot[0] if h < .42 else hot[1] if h < .8 else hot[2] if h < 1.1 else hot[3]
        sc.put(Cell(ink(px) if k < .8 else px, True), x, y, lift=up, shadow=False, z=z)
    c.each.append(d); [Fleck(c, l, x + U(-4, 4), y + U(-1, 2), up, math.cos(g + U(-1, 1)) * U(.8, 2), U(.4, 1.4)) for _ in range(round(3 * size))]
def scorch(c, x, y, l, size=1.0, life=44):           # what the current leaves in the turf under a foe
    px = {}
    for pts, w, m0 in boughs(l, 0, size * .9, 6, 5.4):
        for i, (a, b) in enumerate(pts): q = (round(a), round(b * .45)); px[q] = 'w' if i < len(pts) * .6 else 'n'; px.setdefault((q[0], q[1] + 1), 'g')
    c.me.cord.marks.append((px, round(x), round(y), c.t, life, 7))
@functools.lru_cache(maxsize=None)
def back(kind):                                      # where the nerve goes in: the highest px a little behind the middle, facing right
    q = (mob.frames(kind, 'walk')[0] if kind not in ('crab', 'banger') else (CRAB('walk') if kind == 'crab' else BANG('walk'))[0]).px; x = -5 if kind == 'banger' else -3; ys = [b for a, b in q if abs(a - x) <= 1]; return x, min(ys) + 2
class Hung:
    """a foe the nerve can hold: keeps 17 px of its own, shakes by px, shows its charge as forks of lightning"""
    cord = None; sewn = freed = -99; amp = 0; charge = 0; sly = False; blow = -1; goal = None; fill = 0; glim = ('W', -9); burnt = False; up_ = 0
    def neck(s): x, y = back(getattr(s, 'kind', None) or ('banger' if s.big else 'crab')); return (s.x + x * s.f, s.y + .4, -y + s.lift)
    def to(s, x, y=None, v=.9): s.way = (x, s.y if y is None else y); s.speed = v; return s
    def by(s, x, y, n): s.way = (x, y); s.speed = max(.3, math.hypot(x - s.x, y - s.y) / n); return s      # there in n frames
    def tick(s):
        super().tick()
        if s.grip == 'fed': s.lift += (s.up_ - s.lift) * .3; s.vu = 0; s.stunned = max(s.stunned, 6)
        s.amp = max(0, s.amp - .12) if not s.held_ else s.amp
        if s.grip or s.hidden: return
        if s.way and not callable(s.way) and math.hypot(s.way[0] - s.x, s.way[1] - s.y) < 3.2: s.way = None; s.sly = s.sly == 1 and s.sly is True
        if s.cord and s.stunned <= 0 and s.way is None: s.dir = 'left' if s.c.me.x < s.x else 'right'
        for o in s.c.foes + [s.c.me]:
            d = s.x - o.x; m = 18 + 5 * (s.big or getattr(o, 'big', 0)) if o is not s.c.me else 22
            if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < (9 if o is not s.c.me else 12): s.x += (1 if d > 0 or d == 0 and id(s) > id(o) else -1) * min(1.2, (m - abs(d)) * .3) * (.3 if s.big else 1)
    def feed(s, place):                              # a lump arrives: the first in the row keeps most of it, each further one a step less
        c = s.c; w = 1 if s.x > c.me.x else -1; q = s.neck()
        if place < 2: s.grip = 'fed'; s.fill += 1 if place == 0 else .5; s.charge = min(3 - place, s.charge + 1); s.up_ = 0 if s.big else min((5, 2)[place], s.up_ + (1.7, 1)[place]); s.amp = (2.6, 1.3)[place]; s.glim = ('We'[place], c.t + 2 - place); c.dust(s.x, s.y, 4 - 2 * place, w); [Fleck(c, s.cord.l, q[0], q[1], q[2], U(-1.4, 1.4), U(.3, 1.4)) for _ in range(1 + (place == 0 and s.fill % 2 == 0))]
        elif place == 2: s.charge = 1; s.amp = 1; s.glim = ('i', c.t + 2)
        else: s.amp = .9; Fleck(c, s.cord.l, q[0], q[1], q[2] + 2, 0, 1)
    def cell(s):
        q = super().cell(); t = s.c.t; n = int(s.fill)
        if n: q = q.recolour(pale(min(4, n)))
        if s.burnt: q = q.recolour(BURNT)
        if t <= s.glim[1]: q = Cell({p: s.glim[0] if v != 'k' else 'k' for p, v in q.px.items()}, True)
        if not s.cord: return q
        px = dict(q.px); nx, ny = back(getattr(s, 'kind', None) or ('banger' if s.big else 'crab')); l = s.cord.l; i = s.cord.on.index(s) if s in s.cord.on else 0; D = s.cord.ways()[i] if s.cord.links and i < len(s.cord.links) else 0; H = s.cord.heat(D, t)[0]; age = t - s.sewn; R = min(9 + 2 * l + 6 * s.big + 4 * n, age * 1.2 + 2)
        for j, a0 in enumerate((2.5, 1.75, .9, 3.2, 2.1, .4, 1.3)[:2 + (l > 1) + (l > 2 or s.big) + n]):          # his nerve grows over its back: who has it hangs on the chain
            x, y, a = nx * s.f, ny, a0 if s.f > 0 else math.pi - a0
            for k in range(round(R)):
                x += math.cos(a); y += math.sin(a); a += .32 * math.sin(k * .7 + j * 2); p = (round(x), round(y))
                if px.get(p, 'k') != 'k': px[p] = ('p' if n > 2 or k > R * .7 else 'i') if n > 1 else 'W' if H > .5 or (k - t // 3) % 9 == 0 else 'i' if k < R * .65 else 'p'
        K = {(nx * s.f + a, ny + b): 'W' if abs(a) + abs(b) == 0 or H > .5 else 'i' if a + b < 1 else 'p' for a in range(-2, 3) for b in range(-2, 2) if abs(a) + abs(b) < 3}; px.update(ink(K)); return Cell(px, q.glow)
    def wreck(s, power=1.8, n=10, way=0):
        if s.hidden: return
        s.stunned = 0; q = s.cell(); s.hidden = True; mid = s.cord is not None and s in s.cord.on[:-1]; w = 1 if s.x >= s.c.me.x else -1; L = sorted(parts(q, 9 if s.big else 7, 3), key=lambda p: len(p[0]))
        for i, (px, mx, my) in enumerate(L[-4:-1]): s.c.pieces.append(Piece(px, s.x + mx * .6, s.y + 2 * i - 2, -my + s.lift, w * (.9 + .6 * i) * (.4 if mid else 1), (i - 1) * .35 + .5 * mid, 1.2 + .3 * (i % 3), spin=.18 * w, rest=4, bounce=0))
        s.c.burst('ember', s.x, s.y, s.high + s.lift, 5, 2.2, 0 if w > 0 else 180, 90, lift=1.3, life=12); s.c.puff(s.x + 2 * w, s.y, s.high + s.lift, 6, 'Wipn', 12, vu=.4, vx=.5 * w)
    def draw(s, sc):
        x = s.x; t = s.c.t; s.x += s.amp * (1 if t % 2 else -1) if s.amp > .4 else 0; super().draw(sc); s.x = x
        if s.charge and not s.hidden:                # charge: a short fork of lightning a stack, each jumps on every third frame
            px = {}
            for j in range(s.charge):
                e = t // 3 + j * 5; a = -math.pi * (.12 + .76 * ((j + .25 + .5 * noise2(e, j, 1)) / s.charge)); r = 8 + 5 * s.big; x, y = math.cos(a) * r, -s.high + math.sin(a) * r * .8
                for k in range(9): b = a + (.95 if (k // 3 + e) % 2 else -.95); x += math.cos(b); y += math.sin(b); px[round(x), round(y)] = 'W' if k < 6 else 'y'; k < 5 and px.__setitem__((round(x) + 1, round(y)), 'y')
            t % 3 and sc.put(Cell(ink(px), True), s.x, s.y, lift=s.lift, shadow=False, z=.4)
class Crab(Hung, Foe): pass
class Beast(Hung, mob.Mob): pass
def foes_(c, *at): return [(Crab(c, x, y, k == 'banger', 'left' if x > c.me.x else 'right') if k in ('crab', 'banger') else Beast(c, x, y, k, 'left' if x > c.me.x else 'right')) for k, x, y in at]
def world_(level, x=40, y=66, dir='right'): c = Stage(); me = Alien(c, x, y, 'wirea', level, dir); Nerve(me); return c, me, me.cord
# his body hangs from his own head: the head does the work, the hands only open
GATHER = P(sink=2, lean=-.12, head=(-2, 1), near=(3, -12), far=(6, -11)); SEND = P(lean=.2, head=(4, -1), near=(-6, -9), far=(-3, -8)); SOFT = P(head=(1, 0), near=(5, -8))
PULL = P(sink=2, lean=-.28, head=(-6, 1), near=(10, -15), far=(12, -13)); HANG = P(sink=-1, head=(0, -7), near=(-7, -7), far=(8, -6), feet=((-3, -1), (2, -2))); PUMP = P(sink=3, head=(1, 2), near=(-9, -13), far=(11, -12), feet=((-6, 0), (6, 0)))
def light(me, kill=False, wind=4, back_=None, hurt=1, rest=5):       # the pulse: out of him, through each on the chain in order, from the last it leaps to the next
    N = me.cord; c = me.c; keys.tap('light'); yield from me.play(Key(GATHER, wind, how='both')); p = N.pulse(1, 15); c.go(me.play(Key(SEND, 2, how='snap'), Key(SEND, 4), Key(SOFT, 5, how='both'))); done = set(); ends = N.ways()
    for i, f in enumerate(list(N.on)):
        while p[0] < ends[i]: yield
        jerk(me, f, kill, hurt)
    nx = N.next(); tip = tuple(N.tail.p[-1])
    if back_ is None: back_ = me.level == 3 and nx is None and len(N.on) > 2
    if nx: N.strike = (nx, 0, tip); yield; yield; w = 1 if nx.x > (N.on[-1].x if N.on else me.x) else -1; q = nx.neck(); flare(c, q[0], q[1], q[2], me.level, 0 if w > 0 else 180, .6); nx.way = None; nx.hit(.25 * w, up=1.7, stun=9, scrap=False); N.join(nx)
    elif not N.on:                                   # nobody near: it cracks in the air
        a = N.leave(); q = (a[0] + 34 * me.f, a[1] + 2, 12); N.strike = (q, 0, tip); yield; yield; flare(c, *q, me.level, 0 if me.f > 0 else 180, .5); yield; N.strike = None
    if back_:                                        # level 3: it runs home again, all of them a second time
        p = N.pulse(1.3, 15, True, ends[-1])
        for i, f in reversed(list(enumerate(list(N.on)))):
            while p[0] > ends[i] + 1: yield
            jerk(me, f, kill == 'back', hurt)
    yield from wait(rest)
def jerk(me, f, kill=False, hurt=1): w = 1 if f.x > me.x else -1; q = f.neck(); flare(me.c, q[0], q[1], q[2], me.level, None, .42 * hurt); f.wreck(way=.5 * w) if kill is True or kill == 'back' or f is kill else f.hit(-.25 * w, up=1.5, stun=8, scrap=False)
def taut(me, n=30, walk=0, gap=27, down=0):          # light held: no slack: who hangs far out is drawn in, he walks and they come along
    N = me.cord; c = me.c; keys.press('light'); N.reel = 1; N.blind = True; yield from me.play(Key(PULL, 4, how='both')); X, Y = me.x, me.y; walk and keys.stick((walk > 2) - (walk < -2), (down > 2) - (down < -2)); w = -1 if N.on and N.on[0].x < me.x else 1
    for i in range(n):
        if walk: t = EASE['both']((i + 1) / n); me.x = X + walk * t; me.y = Y + down * t
        me.p = PULL.mix(P(sink=3, lean=-.2, head=(-9, 2), near=(11, -12), far=(13, -14), feet=((-4 + 4 * math.sin(i * .6), 0), (3 - 4 * math.sin(i * .6), 0)) if walk else ((-6, 0), (4, 0))), .5 + .5 * math.sin(i * .42)); a = me
        for j, f in enumerate(N.on):
            d = math.hypot(f.x - a.x, f.y - a.y) or 1; g = gap + (3 if a is me else 0)
            if d > g and not f.big: v = min(1.7, (d - g) * .16); f.x += (a.x - f.x) / d * v; f.y += (a.y - f.y) / d * v; f.stunned = 6 if v > .3 else 0; (i + j * 3) % 6 == 0 and v > .3 and (c.dust(f.x + 6 * (1 if f.x > a.x else -1), f.y, 3, 1 if f.x > a.x else -1), N.marks.append(({(p, q): 'g' for p in range(-3, 4) for q in (0, 1)}, round(f.x), round(f.y), c.t, 34, 3)))
            a = f
        yield
    keys.stick(); keys.let('light'); N.reel = 0; N.blind = False; yield from me.play(Key(SOFT, 4, how='both'))
def tug(me, dx, dy=0, power=4.6, last=False):        # heavy: a tug along the stick runs down the nerve: all are pulled one step that way, into each other
    N = me.cord; c = me.c; keys.tap('heavy'); keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); s_ = dx * me.f; yield from me.play(Key(P(sink=3, lean=.12 * (-1 if s_ > 0 else 1), head=(-7 if s_ > 0 else 6, 1 - 4 * (dy > 0)), near=(6, -14), far=(8, -12)), 6, how='both'))
    N.pulse(1.6, 17); c.go(me.play(Key(P(sink=1, lean=.22 * (1 if s_ > 0 else -1 if s_ < 0 else 0), head=(9 * (s_ > 0) - 9 * (s_ < 0), 5 * (dy > 0) - 6 * (dy < 0)), near=(-6, -10), far=(8, -9)), 2, how='snap'), Key(SOFT, 12, how='both'))); hit = set(); sides = [1 if f.x >= me.x else -1 for f in N.on]
    for i in range(18):
        for j, f in enumerate(N.on):
            if i == 1 + j * 2 and not f.hidden and not f.big: f.way = None; q = power + (1.6 if last and j == len(N.on) - 1 else 0); f.hit(dx * q, dy * q, up=1.9, stun=16, scrap=False); c.dust(f.x, f.y, 4, -1 if dx > 0 else 1)
        for j, f in enumerate(N.on):                 # nobody flies through him: he stops them, the next runs into it
            w = sides[j]
            if (f.x - me.x) * w < 23 and abs(f.y - me.y) < 14 and not f.big: f.x = me.x + 23 * w; f.vx = 0
        for f in c.foes:
            for o in c.foes:
                k = (min(id(f), id(o)), max(id(f), id(o)))
                if o is f or o.hidden or f.hidden or k in hit or i < 2 or not (math.hypot(f.vx, f.vy) > .9) or abs(f.x - o.x) > 20 or abs(f.y - o.y) > 11 or f not in N.on: continue
                hit.add(k); x, y = (f.x + o.x) / 2, max(f.y, o.y); c.burst('spark', x, y, 9, 7, 2.4, None, 360, lift=1.3, life=12); flare(c, x, y, 9, me.level, None, .7, z=.5, n=4); o.hit(dx * 1.6, dy * 1.6, up=1.6, stun=16, scrap=False); f.vx *= .1; f.vy *= .1; f.flash = 2; c.jolt = max(c.jolt, 3)
        i == 7 and keys.stick(); yield
def lash(c, x, y, up, l, way, L=40, H=8, life=11, z=3):          # what burns out: one long torn tongue along the nerve, eaten from its tail. 1 a wet lash bowed twice, 2 a jagged flame, 3 three strands of light
    t0 = c.t; sd = random.randrange(99); hot = ('Weip', 'Weip', 'WWei')[l - 1]
    def d(sc, t):
        k = t - t0
        if not 0 <= k <= life: return
        a = k / life; far = L * (.55, .85, 1, 1.06)[min(3, k)] ; h0 = H * (.7, 1, 1, .95)[min(3, k)] * (1 - .62 * a)
        def fl(u, v):
            q = (u + far * .12) / (far * 1.12)
            if not 0 <= q <= 1: return
            if l == 1: v += 3.8 * math.sin(u * .2 + sd + k * .2) * (.35 + q)
            elif l == 2: v += 3 * (abs((u * .11 + sd * .1 + k * .06) % 2 - 1) * 2 - 1) * (.2 + q)
            else: v = min((v + h0 * .55 * math.sin(u * .13 + sd - k * .3 + i * 2.1) * min(1, q * 2.5) for i in range(3)), key=abs) * 2.1       # three strands that part and meet
            h = h0 * min(1, q * (4 if l < 3 else 1.8) + .1) ** .7 * (1.03 - q) ** .6; tear = soft(u * .4 - k * 1.5 + sd, v * 1.3, sd); j = abs(v) / max(.1, h) + (tear - .5) * (.3 + .9 * q)
            if j > 1 or q < (a - .3) * 1.25 + (tear - .5) * .35 * (a > .3): return
            m = j * .7 + a * .75 + q * .15; return hot[0 if m < .52 else 1 if m < .74 else 2 if m < 1.05 else 3]
        sc.put(Cell(ink(shape(fl, way, (L * 1.2, H + 6))), True), x, y + 3, lift=up + 3, shadow=False, z=z)
    c.each.append(d)
def tongue(me, a, b, size=1.0, over=16):              # from a along the nerve over b: the fire, the light on the grass, the burnt track under it
    c = me.c; l = me.level; dx, dy = b[0] - a[0], b[1] - a[1]; L = math.hypot(dx, dy); way = math.degrees(math.atan2(dy, dx)); lash(c, a[0], a[1], 6, l, way, (L + over) * (1 if size > .6 else .85), (5, 6.5, 8)[l - 1] * size, 9 + round(4 * size)); c.lit((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 30 * size, 4, 'e' if l < 3 else 'y')
    for i in range(3): k = (i + .4) / 3; scorch(c, lerp(a[0], b[0], k) + U(-2, 2), lerp(a[1], b[1], k) + 1, l, (.75, .95, .6)[i] * size, 36)
    for i in range(round(4 * size)): k = U(0, 1.1); Fleck(c, l, a[0] + dx * k, a[1] + dy * k, U(4, 12), math.cos(math.radians(way)) * U(.3, 1.6), U(.3, 1.2))
FEED = P(sink=1, head=(0, -3), near=(4, -7), far=(7, -7), feet=((-3, -1), (3, 0))); PUSH = P(sink=-2, head=(1, -9), near=(12, -17), far=(10, -13), feet=((-3, -2), (2, -1))); LETGO = P(sink=1, lean=.1, head=(2, -3), near=(12, -13), far=(13, -9), feet=((-5, 0), (4, 0)))
def current(me, gap=0):                    # heavy held: he feeds it. lump by lump out of his chest over his head into the dark nerve; each body on the way keeps the biggest part
    N = me.cord; c = me.c; l = me.level; keys.press('heavy', l); on = [f for f in N.on if not f.hidden]; N.feeding = N.blind = True; N.quick = True; yield from me.play(Key(FEED, 5, how='both')); n = (3, 4, 5)[l - 1]; gap = gap or (9, 8, 7)[l - 1]; reach = (4, 2, 3, 2, 1); got = 0
    for f in on: f.way = None
    for i in range(n * gap):
        u = i % gap / gap; j = i // gap; me.p = FEED.mix(PUSH, EASE['both'](min(1, u * 2.2)) if u < .45 else 1 - EASE['both']((u - .45) / .55)); me.tremble = 1 if j == n - 1 else 0
        if i % gap == 2: N.lumps.append([0, 0, reach[j]]); N.fray = min(.9, N.fray + .55 / n)
        if (j + 1) * l // n > got and i % gap == gap - 2: got += 1; keys.stage(got)
        yield
    while any(q[1] == 0 for q in N.lumps): me.p = FEED.mix(PUSH, .5 + .3 * math.sin(c.t * .9)); yield
    keys.let('heavy'); me.tremble = 0; A = on[0]; A.glim = ('W', c.t + 1); c.go(me.play(Key(LETGO, 4, how='both'), Key(PUMP, 5, how='both'))); yield; yield
    B = on[1] if len(on) > 1 else None; x0, y0 = A.x, A.y; w = (1 if B.x > A.x else -1) if B else 1 if A.x > me.x else -1; N.fray = 1; B and setattr(B, 'way', None)
    if B and l > 1:                                  # fed full it runs on the nerve into the next
        d = math.hypot(B.x - x0, B.y - y0) or 1; ex, ey = B.x - (B.x - x0) / d * 13, B.y - (B.y - y0) / d * 11
        for i in range(6): t = ((i + 1) / 6) ** 1.7; A.x, A.y = lerp(x0, ex, t), lerp(y0, ey, t); A.dir = 'right' if w > 0 else 'left'; A.amp = 0; c.ghost(A, 'i' if l < 3 else 'y', 7); c.dust(A.x - 5 * w, A.y, 4, w); i % 2 and scorch(c, A.x, A.y, l, .5, 30); yield
        c.jolt = 4 + l
    at = (A.x, A.y); A.grip = None; c.jolt = 4 + l; q = A.neck(); flare(c, q[0], q[1], q[2], l, None, .9, z=2.5, n=5)
    if A.big: A.hit(0, stun=70, scrap=True); A.held_ = True; A.flash = 0; A.glim = ('W', c.t + 3); A.fill = 0; A.burnt = True; A.amp = 3.4; A.charge = 3; tongue(me, (A.x - 22 * w, A.y), (A.x + 14 * w, A.y - 2), 1.25, 14)
    else: A.wreck(2.4, way=.5 * w)
    if not A.big: tongue(me, (x0 - 6 * w, y0), (B.x, B.y) if B else (x0 + 26 * w, y0), 1.1, 20 if B else 8)
    for j, f in enumerate(on[1:], 1):                # one step less, one after the other: thrown and half dead, hurt, a twitch
        f.grip = None; f.up_ = 0; f.fill = 0; s_ = 1 if f.x > at[0] else -1
        if j == 1: f.hit(.6 * s_, .2, up=2.1, stun=52, scrap=False); f.flash = 0; f.glim = ('e', c.t + 2); f.burnt = True; f.amp = 2; scorch(c, f.x, f.y, l, .8)
        elif j == 2: f.hit(0, up=.9, stun=22, scrap=False); f.flash = 0; f.glim = ('i', c.t + 1); f.amp = 1; lash(c, f.x - 4 * s_, f.y + 2, 0, l, -80, 13, 3.6, 8)
        else: f.amp = .9; f.charge = 0; q = f.neck(); Fleck(c, l, q[0], q[1], q[2] + 2, 0, 1)
        yield from wait(3)
        if l == 3 and j < min(3, len(on) - 1): g = on[j + 1]; tongue(me, (f.x, f.y), (g.x, g.y), (.72, .45)[j - 1], 4); yield
    yield from wait(4); N.feeding = N.blind = False
    for f in on: f.charge = max(0, f.charge - 1)
    yield from me.play(Key(SOFT, 8, how='both')); N.quick = False
    for f in on: f.charge = 0
def rest(me, n=14): yield from me.settle(8); yield from me.stand(n)
def arms(level):
    c, me, N = world_(level, 74, 70)
    def go():
        yield from me.stand(28); yield from me.go(30); yield from me.stand(2); yield from me.go(-48, run=True); me.dir = 'left'; yield from me.stand(10); me.dir = 'down'; yield from me.stand(13); me.dir = 'right'; yield from me.go(18); me.x = 74; yield from me.stand(14)
    return film(c, go())
def a_light(level):
    if level == 1:                                   # the rule alone: one, then two
        c, me, N = world_(1, 40, 66); A, B = foes_(c, ('crab', 136, 62), ('crab', 186, 70))
        def go():
            A.to(80, 63, 1.5); keys.say('its end feels for the nearest: that is next'); yield from me.stand(38); keys.say('light: the nerve leaps into it'); yield from light(me); B.to(114, 72, 1.8); yield from me.stand(26); keys.say('again: through the first, on into the next'); yield from light(me); yield from wait(8); keys.say('now a press hurts both, one after the other'); yield from light(me); yield from wait(10)
            A.to(88, 63, 1.4); B.to(134, 76, 1.8); yield from wait(12); keys.say('light held: no slack, he draws them in'); yield from taut(me, 26); keys.say('and through both once more'); yield from light(me, True); yield from rest(me)
    elif level == 2:                                 # four, one falls in the middle, the two ends join, he walks and three come along
        c, me, N = world_(2, 38, 60); A, B, C, D = foes_(c, ('grazer', 92, -14), ('imp', 124, 128), ('grazer', 192, 50), ('crab', 194, 88))
        def go():
            A.by(76, 54, 12); B.by(98, 78, 24); yield from me.stand(12); keys.say('each press takes one more: the nearest'); yield from light(me, wind=3); yield from wait(2); yield from light(me, rest=3, wind=3); C.by(108, 52, 16); D.by(136, 74, 26); yield from wait(4); yield from light(me, rest=3, wind=3); yield from wait(1); yield from light(me, rest=3, wind=3); keys.say('four on one nerve, hurt one after the other'); yield from wait(3)
            yield from light(me, kill=B, rest=0); keys.say('one falls: the two ends find each other'); yield from wait(27); keys.say('light held: he walks, all three come along'); yield from taut(me, 26, -3, 25, 14); yield from light(me, True); yield from me.go(38 - me.x, 60 - me.y, run=True, turn=False); yield from rest(me, 13)
    else:                                            # round him: out and home again
        c, me, N = world_(3, 88, 60); A, B, C, D = foes_(c, ('collie', 196, 52), ('grazer', 176, 118), ('collie', 70, 126), ('grazer', -20, 60))
        def go():
            yield from me.stand(4); keys.say('light: nobody near, it cracks in the air'); A.by(122, 55, 32); B.by(118, 89, 42); C.by(84, 93, 46); D.by(48, 80, 56); B.sly = C.sly = D.sly = 'comes'; yield from light(me, rest=12); keys.say('they come from all sides: nearest first')
            for _ in range(4):
                while not N.next(): yield
                yield from light(me, rest=2)
            keys.say('it lies round him now, he has not moved'); yield from wait(1); keys.say('light: out, and home again: all hurt twice'); yield from light(me); yield from wait(3); [f.by(x, y, 9) for f, x, y in ((A, 136, 52), (B, 132, 91), (C, 88, 95), (D, 42, 86))]; yield from wait(6); keys.say('they strain away. held: he draws the ring in'); yield from taut(me, 24, 0, 22); keys.say('out and home, and none is left'); yield from light(me, 'back', back_=True); yield from rest(me, 6)
    return film(c, go())
def a_heavy(level):
    X, Y = ((36, 66), (36, 60), (88, 62))[level - 1]; c, me, N = world_(level, X, Y)
    if level == 1:
        A, B = foes_(c, ('crab', 130, 62), ('grazer', 184, 72))
        def go():
            A.to(74, 64, 2.4); B.to(108, 70, 3); yield from me.stand(24); keys.say('light, light: two hang on it'); yield from light(me); yield from wait(3); yield from light(me); yield from wait(4); keys.say('heavy: a tug, all go where the stick points'); yield from tug(me, -1, 0); yield from wait(12); A.by(76, 62, 14); B.by(98, 74, 14); yield from wait(18)
            keys.say('heavy held: he feeds it, lump by lump'); yield from current(me); keys.say('the near one burnt out, the next half dead'); yield from wait(10); yield from light(me, True); yield from rest(me)
    elif level == 2:
        A, B, C = foes_(c, ('grazer', 84, -14), ('imp', 128, 126), ('collie', 194, 62))
        def go():
            A.by(74, 50, 16); B.by(100, 70, 26); C.by(130, 52, 38); yield from me.stand(14); keys.say('three hang on it'); yield from light(me, rest=2); yield from light(me, rest=2); yield from light(me); D, = foes_(c, ('crab', 110, 128)); D.sly = True; D.by(103, 85, 12); keys.say('heavy, stick down: all are thrown that way'); yield from wait(9); yield from tug(me, 0, 1, 2.6); D.hidden or D.wreck(); keys.say('who stood in the way is struck by them'); A.by(70, 57, 14); B.by(88, 79, 14); C.by(122, 62, 14); yield from wait(12)
            keys.say('held: the nearest keeps most of each lump'); yield from current(me); keys.say('it ran into the next: gone, half dead, hurt'); yield from wait(4); yield from light(me, True); yield from rest(me)
    else:
        A, B, C, D = foes_(c, ('grazer', 186, 40), ('imp', 190, 92), ('collie', 100, 128), ('crab', -14, 84))
        def go():
            A.by(94, 52, 16); B.by(103, 80, 24); C.by(76, 90, 28); D.by(44, 84, 34); yield from me.stand(12); keys.say('four hang on it, round him')
            for _ in range(4):
                while not N.next(): yield
                yield from light(me, rest=0, wind=3)
            W_, = foes_(c, ('wolf', 206, 58)); W_.sly = True; W_.by(142, 56, 20); keys.say('heavy, stick right: all fly into the wolf'); yield from wait(7); c.go(bowled(me, W_)); yield from tug(me, 1, 0, 4.4); [f.by(x, y, 8) for f, x, y in ((A, 120, 46), (B, 128, 78), (C, 98, 92), (D, 66, 88))]; W_.by(156, 64, 10); yield from wait(8)
            keys.say('heavy held: he feeds it, the nearest most'); c.go(crossing(me, W_)); yield from current(me); keys.say('the fire ran on from one to the next'); yield from wait(4); yield from light(me, True, back_=False); yield from rest(me, 11)
    return film(c, go())
def bowled(me, w):                                   # the first of the thrown strikes it: it rolls back in its hurt frame
    while w.hits == 0: yield
    w.way = None; w.flash = 0; w.glim = ('e', me.c.t + 2); w.hit(1.3, .3, up=2.4, stun=24, scrap=False)
def crossing(me, w):                                 # level 3: the nerve is live while he feeds it: who runs into it is burnt and flung back on that frame
    N = me.cord; c = me.c; yield from wait(16); w.stunned = 0; q = lambda: N.links[1].p[7] if len(N.links) > 1 else (118, 66, 6)
    while w.x - q()[0] > 12: w.way = None; w.dir = 'left'; w.steps += 2; w.x -= 3.4; w.y += max(-1.2, min(1.2, q()[1] + 1 - w.y)); yield
    x, y, up = q(); w.hit(1.9, .2, up=2.8, stun=60, scrap=True); w.flash = 0; w.glim = ('W', c.t + 3); w.burnt = True; w.charge = 2; w.amp = 2; c.jolt = 5; flare(c, x + 3, y + 1, up + 2, 3, 0, 1.1, z=3, n=5); scorch(c, x + 4, y + 2, 3, .8); yield from wait(4)
    while w.lift > .5: yield
    w.vx = 0; w.wreck(1.4, way=.1)
def tears(which):
    def fn(level):
        c, me, N = world_(3, 40 if which != 'first' else 78, 64); s = me.x; A, B, C = foes_(c, ('grazer', s + 34, 60), ('crab', s + (62 if which != 'first' else 56), 78), ('imp', s + (90 if which != 'first' else 74), 56)); H = [(f.x, f.y) for f in (A, B, C)]
        for f in (A, B, C): N.strike = (f, 1, tuple(N.tail.p[-1])); N.free_end(0); N.join(f); f.sewn = -40; N.grow = 1
        N.side = 1
        for i in range(50): N.c.t = i - 50; N.tick()
        N.c.t = 0; N.flecks.clear(); N.marks.clear(); N.ghosts.clear(); N.dead.clear(); c.pieces.clear()
        def again(k):
            for i in range(k): yield from light(me, wind=3, rest=0)
        def go():
            yield from me.stand(8)
            if which == 'last': keys.say('c walks off: the link goes thin and sings'); C.to(s + 104, 34, 1.3); yield from wait(37); keys.say('it tears there: only the last is free'); yield from wait(12); C.to(*H[2], 2); yield from wait(17); keys.say('light: near again, on it again'); yield from again(1)
            elif which == 'mid': keys.say('the middle one walks off, the last with it'); B.to(s + 88, 90, 1.7); C.to(s + 112, 66, 1.4); yield from wait(35); keys.say('it tears before the middle: both are free'); yield from wait(9); B.to(*H[1], 2.2); C.to(*H[2], 2.2); yield from wait(14); keys.say('light, light: taken again'); yield from again(2)
            else: keys.say('now he walks off from the first'); yield from me.go(-42, run=True); me.dir = 'left'; yield from wait(9); keys.say('it tears at him: all are free'); yield from wait(6); yield from me.go(42, run=True); me.dir = 'right'; keys.say('light, light, light: taken again'); yield from again(3)
            yield from me.settle(5); yield from me.stand(4)
        return film(c, go())
    return fn
def a_big(level):
    c, me, N = world_(2, 36, 62); A, G = foes_(c, ('grazer', 128, 62), ('banger', 210, 70))
    def go():
        A.by(62, 63, 16); G.by(88, 69, 40); yield from me.stand(18); keys.say('a small one first, the big one behind it'); yield from light(me); yield from wait(6); yield from light(me); yield from wait(2); keys.say('heavy: a tug: the big one does not move'); yield from tug(me, 1, 0, 4); keys.say('the small one falls: now the big one is first'); yield from light(me, kill=A); yield from wait(12)
        keys.say('heavy held: it takes the whole current'); yield from current(me); keys.say('all of it in one: burnt black, it shakes'); yield from smoke(G, 14); yield from light(me, True); yield from rest(me)
    return film(c, go())
def smoke(f, n):
    for i in range(n): f.amp = 1.2; i % 3 == 0 and f.c.puff(f.x + U(-5, 5), f.y - 1, f.high + 4, 3.5, 'ubn', 16, vu=.7); yield
def blast(c, g):                                     # the big one's own blow: its horn glows, then the cone of fire out of its mouth
    g.held_ = True; g.dir = 'left'
    for i in range(9): g.amp = .8; c.puff(g.x - 15, g.y + 1, 18, 1.5 + i * .3, 'Wso', 4); yield
    g.amp = 3; c.jolt = 5; c.muzzle(g.x - 15, g.y + 1, 17, 10, 2.5, -1); yield from wait(10); g.held_ = False
def a_fight(level):
    c, me, N = world_(3, 44, 64); A, C, G = foes_(c, ('grazer', 170, 40), ('imp', 100, 126), ('banger', 200, 68))
    def go():
        A.by(88, 49, 12); C.by(82, 81, 20); C.sly = G.sly = True; keys.say('he runs in: the nearest is his'); yield from me.stand(1); keys.stick(1); yield from me.go(16, run=True); keys.stick(); G.by(107, 68, 28); yield from light(me, rest=0, wind=3)
        while C.way: yield
        keys.say('he takes a blow, the big one takes aim'); C.dir = 'left'; C.held_ = True; C.show = 'wind'; yield from wait(4); C.show = 'hit'; C.x -= 5; flare(c, me.x + 8, me.y + 1, 9, 3, 180, .4, z=2); c.jolt = 3; c.go(after(2, blast(c, G))); yield from me.struck(-1, 9); C.show = None; C.held_ = False; C.x += 5
        keys.say('dodge: he leaps out of its fire'); keys.stick(-1); yield from me.dash(27 - me.x); keys.stick(); me.dir = 'right'
        C.sly = G.sly = False; yield from light(me, rest=0, wind=3); yield from light(me, rest=0, wind=3); keys.say('light held: he hauls them in as he walks'); yield from taut(me, 16, 20, 26, 0)
        keys.say('heavy: the small ones fly into the big one'); yield from tug(me, 1, 0, 3.6); A.by(78, 46, 7); C.by(88, 90, 7); yield from wait(3)
        keys.say('heavy held: fed full, one runs into the next'); yield from current(me, 6); keys.say('light: what still stands falls'); yield from light(me, True, back_=False, wind=3); yield from me.go(44 - me.x, 64 - me.y, run=True, turn=False); yield from rest(me, 6)
    return film(c, go())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_tearlast=tears('last'), a_tearmid=tears('mid'), a_tearfirst=tears('first'), a_big=a_big, a_fight=a_fight)
LEVELS = {k: (3,) for k in ('a_tearlast', 'a_tearmid', 'a_tearfirst', 'a_fight')} | {'a_big': (2,)}
