# night.py: Night on his Claws, the dark of his own fur. 1 dusk that drips, 2 night to the elbows with stars, 3 arms that are holes in the day.
# his fur is drawn by beast.py; the night is laid on it with stand-in letters ('1' to '7') that become sky by the place in the world: the
# stars stand still while the arm moves over them, as if one looked through it
from scene import *
from scene import kitcells
N4 = beast.N4
RIM = {1: 'pi', 2: 'by', 3: 'yW'}                    # torn edge of the night: dark, bright
for l_, r_ in ((1, '123'), (2, '123'), (3, '123')): mat(f'night{l_}', r_, .2, .62)
REACH = {1: 6, 2: 10, 3: 16}                          # talons at rest, px
HOLD = {1: P(), 2: P(lh=(6.4, 14, 11), ld=(0, 1, -.55), rh=(7.5, 8, 2.6), rd=(0, 1, -.1)), 3: P(lh=(7.5, 14, 13), ld=(.2, 1, -.35), rh=(9, 8, 3), rd=(-.05, 1, -.05), tilt=-4, squat=1, mane=1.3)}      # how he bears them
@functools.lru_cache(maxsize=None)
def star(x, y, l, m=6):                              # one star in a field of m px, some fields empty -> (tone, phase) or None
    i, j = x // m, y // m; h = noise2(i, j, 77)
    if h > (.3, .62, .8)[l - 1]: return None
    if (x % m, y % m) != (int(noise2(i, j, 5) * (m - .1)), int(noise2(i, j, 9) * (m - .1))): return None
    return ('ip', 'Wy', 'Wy')[l - 1][h > .3], int(h * 40)
def sky(x, y, t, l, m=6):                                 # what is seen in the night at a place of the picture
    x = round(x) + t // 14; y = round(y); s = star(x, y, l, m)
    if s and (t + s[1] * 5) % 34 > 5: return s[0]
    if l > 1 and s is None and m > 5 and star(x - 1, y, l) and star(x - 1, y, l)[1] % 5 == 0: return 'b'
    q = soft(x * .55, y * .8, 31)
    return ('p' if q > .55 else 'w') if l == 1 else ('n' if q > .36 else 'k') if l == 2 else ('n' if q > .66 else 'k')
def rimmed(ins, l, t=0, seed=0, ink_=True, tear=.22):  # a set of px that are night -> its torn rim round it, ink outside
    o = {}
    for x, y in ins:
        for a, b in N4:
            q = (x + a, y + b)
            if q not in ins and q not in o:
                h = noise2(q[0], q[1] + t // 5, seed)
                o[q] = 'k' if h < tear and ink_ else RIM[l][(b < 0 or a < 0) and h > .4]
    return o
def nightly(ins, x, y, t, l, ink_=True, seed=0):      # px round (x, y on the picture) -> letters, rim and a dark line outside
    px = {q: sky(q[0] + x, q[1] + y, t, l) for q in ins}; px.update(rimmed(ins, l, t, seed)); return ink(px) if ink_ else px
class Nox(Wolf):
    """him with the night on his arms. more: px his talons are longer now; dark 0 to 1: he stands in his own night, only eyes and claws show"""
    def __init__(s, c, x, y, level, dir='right', rest=None):
        super().__init__(c, x, y, level, dir, rest or HOLD[level]); s.more = 0; s.dark = 0; s.bare = False; s.long = REACH[level]; s.props, s.paint = arms_, talons_; s.cl = ((1, 'k', 0),) * 2; s.over = [sky_]; s.prints = 0; s.sw = 1
        s.key = lambda me: (me.level, round(me.more), me.bare); s.drip = 0; c.each.insert(0, s.shed)
    def cell(s):
        q = super().cell(); return cut_(q, s.clip, s.x) if s.clip else q
    def settle(s, n=6): yield from super().settle(min(n, 4))
    floor = 5                                        # a smear ends here, px under his feet; game/night_moves.py: lower when he strikes towards us
    clip = None                                      # (x on the picture, side): only what is on that side of a rip is still here
    def tick(s):
        old = s.trail; s.x = max(14, min(160, s.x)); super().tick(); s.trail = [q for q in old if s.c.t - q[6] < 9]
    def ribbons(s, h, n=8, claws=3):                 # the night tears along the way of the claws: a crescent, full at the hand, in rags at its old end
        T = [q for q in s.trail if h in q[5]]
        if len(T) < 3: return {}
        late = s.c.t - T[-1][6]; T = [q for q in T if T[-1][6] - q[6] < 4]
        if late > 5 or len(T) < 3: return {}
        l = s.level; k_ = 3 if h == 'r' else 4; pts = [(q[0] + q[k_][0] - s.x, q[1] - s.y + q[k_][1] - q[2] + s.lift) for q in T]; sh = s.at('rs' if h == 'r' else 'ls'); way = []
        for (a, b), (d, e) in zip(pts, pts[1:]): m = max(1, round(math.dist((a, b), (d, e)) * 1.7)); way += [(a + (d - a) * j / m, b + (e - b) * j / m) for j in range(m)]
        N = len(way); L = (s.long + s.more) * s.sw + 3; ins, hot = set(), {}; eat = late * .2
        if l == 3 and h == 'l' and T[-1][5] == 'rl' and s.dir in ('left', 'right'): return {}      # both paws at once: one set of three, not a comb of six
        if l == 3:
            for i, (a, b) in enumerate(way):
                k = (i + 1) / N; g = (k - eat) / max(.01, 1 - eat)
                if g <= .04 or eat >= 1: continue
                r = math.dist((a, b), sh) or 1; ox, oy = (a - sh[0]) / r, (b - sh[1]) / r
                for j in range(3):                   # the middle claw reaches farthest; each lane thin at its old end, torn once
                    m = L * (.5, .78, 1.04)[j]; w = (2.9 if T[-1][5] == 'rl' else 2.3) * g ** .8 * (1 - late * .22)
                    if g < (.34, .1, .2)[j] or noise2(i // 5, j, 4) * .34 > g: continue
                    e = m - w
                    while e <= m + w * .6: q = (round(a + ox * e), round(b + oy * e)); ins.add(q); hot.update({q: 'W'} if e > m + w * .1 and g > .55 and late < 2 else {}); e += .5
            x, y, t = s.x, s.y - s.lift, s.c.t; px = {q: hot.get(q, 'k') for q in ins}
            for a, b in ins:                         # one lit side, no lace
                for u, v in ((0, -1), (-1, 0)):
                    if (a + u, b + v) not in ins and noise2((a + u) // 3, (b + v) // 3, 6) > .3: px[a + u, b + v] = 'b'
            return {q: v for q, v in px.items() if q[1] <= s.floor + s.lift}
        for i, (a, b) in enumerate(way):
            k = (i + 1) / N
            if k < eat or eat >= 1: continue
            g = (k - eat) / (1 - eat); r = math.dist((a, b), sh) or 1; ox, oy = (a - sh[0]) / r, (b - sh[1]) / r; e = 0; jag = (lerp(noise2(i // 7, 3, l), noise2(i // 7 + 1, 3, l), i % 7 / 7) - .3) * (0, 2.5, 6)[l - 1] * (1 - g * .5); M = L + jag
            while e < M:
                u = e / M
                if u >= 1 - g ** .6 * (1 - late * .13):
                    lane = u * 3 % 1; q = (round(a + ox * e), round(b + oy * e))
                    if (l == 1 and .5 < lane) or (g < .3 + .4 * noise2(int(u * 5), 1, l) and lane > .45): e += .5; continue
                    ins.add(q)
                    if e > M - (2, 2.6, 3.4)[l - 1] * g and g > .35 and late < 2: hot[q] = 'W' if l > 1 else 'e'
                e += .5
        if not ins: return {}
        x, y, t = s.x, s.y - s.lift, s.c.t; px = {q: hot.get(q) or sky(q[0] + x, q[1] + y, t, l) for q in ins}; px.update(rimmed(ins, l, t)); return {q: v for q, v in px.items() if q[1] <= s.floor + s.lift}
    def tips(s, h='r'):                              # px round his feet where the middle talon of a hand ends, as drawn
        a, b = s.at(h + 'h'); e = s.F.S(getattr(s.F, h + 'e')); d = math.dist((a, b), e[:2]) or 1; L = s.long + s.more; return (a + (a - e[0]) / d * L * .8, b + (b - e[1]) / d * L * .8) if getattr(s.p, h + 'h') else (a + (L * .8 * s.f if h == 'r' and s.dir in ('left', 'right') else 0), min(0, b + (0 if h == 'r' else L * .7)))
    def shed(s, sc, t):                              # what falls off it by itself
        if s.hidden or s.F is None or (s.dark > .4 and s.level > 1): return
        c, l = s.c, s.level
        if l == 1 and t % 7 == 0: h = 'rl'[t // 7 % 2]; a, b = s.tips(h); drop(c, s.x + a, s.y + 1, max(1, -b + s.lift), 1)
        if l == 2 and t % 6 == 0: h = 'rl'[t // 6 % 2]; e = s.F.S(getattr(s.F, h + 'e')); wisp(c, s.x + e[0], s.y, -e[1] + s.lift, 2, big=t % 12 == 0); a, b = s.tips(h); spark4(c, s.x + a, s.y + 2, -b + s.lift + 1) if t % 18 == 0 else None
        if l == 3:
            if t % 3 == 0: h = 'rl'[t // 3 % 2]; e = s.F.S(getattr(s.F, h + random.choice('eshe'))); wisp(c, s.x + e[0] + random.uniform(-3, 3), s.y - 1, -e[1] + s.lift + 2, 3, big=t % 9 == 0)
            if t % 13 == 0: infall(c, s, 'rl'[t // 13 % 2])
        if abs(s.vx) > .4 and s.lift < 1 and t % 6 == 0: spill(c, s.x - 8 * s.f, s.y + random.choice((-1, 2)), 2 + l, l, 26 + 6 * l)
    def draw(s, sc):
        if s.level == 3 and not s.hidden and s.lift < 8:      # the grass below his arms goes dark
            for h in 'rl': a, b = s.at(h + 'h'); r = max(0, 9 + b * .4); sc.flat(Cell({(x, y): 'n' if kept(x + int(s.x + a), y + int(s.y), 1.05 - math.hypot(x, y * 2.3) / max(r, 1)) else 'g' for x in range(-12, 13) for y in range(-4, 5) if math.hypot(x, y * 2.3) < r}), s.x + a, s.y + 1)
        super().draw(sc)
def arms_(B, F, me):
    l = me.level; m = f'night{l}'; F.f = 0
    if me.bare: return
    for h in 'rl':
        hd, e, sh = (np_(getattr(F, h + q)) for q in 'hes'); d = hd - e; d = d / (math.hypot(*d) + 1e-6); s = -1 if h == 'r' else 1; g = f'nx{h}'
        if l == 1: B.ell(hd - d * .6, (2.1, 2.1, 1.9), m, g)
        elif l == 2:
            B.cap(e * .85 + hd * .15, hd, 2.9, 2.5, m, g)
            for a, b, n in ((.25, 1, 8), (.05, -.3, 8), (.5, .2, 6)): B.tuft(e * (1 - a) + hd * a + V(s * 1.6, 0, 1.0), tuple(-d + V(s * .5 * b, -.2, .45)), n, 1.9, m, g)
        else:
            B.cap(sh, e, 3.3, 3.3, m, g).cap(e, hd, 3.4, 3.0, m, g).ell(hd + d * .6, (3.1, 3.1, 2.7), m, g)
            for p, w, n in ((sh + V(0, -2.5, -1.5), (s * .55, -1.3, .55), 9), (sh * .5 + e * .5, (s * .9, -.8, .5), 7), (e, tuple(-d + V(s * .5, -.5, .6)), 12), (e * .5 + hd * .5, tuple(-d * .7 + V(s * .6, 0, .7)), 8)): B.tuft(p + V(s * 1.4, 0, .8), w, n, 2.4, m, g)
def np_(v): return V(*v)
def root_(F, S, me, h):                              # where a hand's talons spring from: (x, y, depth), the way they point, their hook, how much of their length is seen
    hd, e = V(*getattr(F, h + 'h')), V(*getattr(F, h + 'e')); own = getattr(me.p, h + 'h'); d = getattr(me.p, h + 'd'); s = -1 if h == 'r' else 1
    if own is None: d = V(0, 1, -.12) if h == 'r' else V(s * .1, .62, -.8)
    else: d = V(s * d[0], d[1], d[2]) if d else hd - e
    d = d / (math.hypot(*d) + 1e-6); a = S(hd); b = S(hd + d * 6); ux, uy = (b[0] - a[0]) / 6, (b[1] - a[1]) / 6; n = math.hypot(ux, uy); f = max(.5, min(1, n)); u0 = (ux / n, uy / n) if n > .15 else (0, 1); vx, vy = -u0[1], u0[0]
    if vy < 0 or (abs(vy) < .3 and vx * (1 if (beast.YAW[me.dir] + me.p.spin) % 360 < 180 else -1) > 0): vx, vy = -vx, -vy       # they hook toward the ground
    return a, u0, (vx, vy), f
def ends_(F, S, me, h):                              # the px where its three talons end, none under the ground
    a, u0, (vx, vy), f = root_(F, S, me, h); L = me.long + me.more; l = me.level; out = []
    for j in (0, 1, 2): o = (j - 1) * (2.2 + .4 * l); w0 = math.radians((j - 1) * (7, 11, 15)[l - 1] * (1 if L < 26 else .5)); ux, uy = u0[0] * math.cos(w0) - u0[1] * math.sin(w0), u0[0] * math.sin(w0) + u0[1] * math.cos(w0); m = L * f * (.8, 1, .72)[j]; k = m * .2 * (1 if L < 24 else .6); out.append((a[0] + ux * m - u0[1] * o + vx * k, min(a[1] - .5 + uy * m + u0[0] * o + vy * k, 1 + a[2] * .25)))
    return out
def talons_(px, F, S, dep, me):                      # three drawn sickles a hand, bent, thick at the root, as long as the night has run down them
    l = me.level; L = me.long + me.more; W = (1.0, 1.3, 1.9)[l - 1]; done = {}
    for h in 'lr':
        a, u0, (vx, vy), f = root_(F, S, me, h)
        low = 1 + a[2] * .25; M = L * f; fan = (7, 11, 15)[l - 1] * (1 if L < 26 else .5)
        for j in (0, 2, 1):
            o = (j - 1) * (2.2 + .4 * l); w0 = math.radians((j - 1) * fan); ux, uy = u0[0] * math.cos(w0) - u0[1] * math.sin(w0), u0[0] * math.sin(w0) + u0[1] * math.cos(w0); m = M * (.8, 1, .72)[j]; i = 0.
            while i < m:
                u = i / m; k = m * .2 * u * u * (1 if L < 24 else .6); w = W * (1 - u) ** .7; cx, cy = a[0] + ux * i + -u0[1] * o + vx * k, a[1] - .5 + uy * i + u0[0] * o + vy * k
                r = math.ceil(w)
                for x in range(math.floor(cx - r), math.floor(cx + r) + 2):
                    for y in range(math.floor(cy - r), math.floor(cy + r) + 2):
                        if math.hypot(x - cx, y - cy) <= max(.62, w) and y <= max(0, low) and dep.get((x, y), -99) < a[2] + 3.2:
                            side = (x - cx) * vx + (y - cy) * vy; done[x, y] = ('4' if u < .3 else '5' if u < .62 else '6' if u < .86 else '7') if l == 1 else '7' if u > .8 else '6' if side < -.45 * w - .1 else '5'
                i += .5
    for (x, y) in done:
        for a, b in N4:
            q = (x + a, y + b)
            if q not in done and px.get(q) != '7': px[q] = 'k'
    px.update(done)
TAL = {1: {'4': 'w', '5': 'p', '6': 'i', '7': 'e'}, 2: {'5': 'n', '6': 'b', '7': 'W'}, 3: {'5': 'k', '6': 'b', '7': 'W'}}
HID = {}
def sky_(me):                                        # the stand-in letters become night
    px, l, t = me.last or {}, me.level, me.c.t; o = {}; X, Y = me.x, me.y - me.lift; T = TAL[l]
    for (x, y), c in px.items():
        if c in '123':
            edge = any((x + a, y + b) not in px or (px[x + a, y + b] == 'k' and (x + a * 2, y + b * 2) not in px) for a, b in N4)
            if l == 1: o[x, y] = {'1': 'w', '2': 'p', '3': 'i'}[c]
            else: o[x, y] = RIM[l][c == '3' and l > 1 and noise2(x, y + t // 6, 2) > (.45 if l == 2 else .74)] if edge and (c != '1' or noise2(x, y + t // 6, 1) > .4) else sky(x + X, y + Y, t, l, 4)
        elif c in T: o[x, y] = T[c]
        elif c == 'k' and l == 3 and any(px.get((x + a, y + b), '.') in '123' for a, b in N4) and any((x + a, y + b) not in px for a, b in N4): o[x, y] = 'b' if noise2(x, y + t // 5, 3) > .55 else 'k'
        elif me.dark and getattr(me, 'coat', l) == 1: o[x, y] = c if c in 'so' or (c == 'W' and y < -8) else ('kn' if l == 3 else 'nk')[not (any((x + a, y + b) not in px for a, b in N4) or c in 'ue')] if noise2(x, y, 8) < me.dark else c
    if me.dark and getattr(me, 'coat', l) > 1:                            # one flat black beast: two eyes, three white tips a hand
        eyes = [q for q, c in px.items() if c in 'so' and q[1] < me.at('mouth')[1] + 1]
        for q, c in px.items():
            if noise2(*q, 8) < me.dark * 1.05: o[q] = 'W' if c == '7' else c if q in eyes or (c == 'W' and q[1] < -8) else 'k'
        for x, y in eyes: o[x, y] = 's'
    elif me.dark:                                    # a torn blue edge, or he is lost in it
        for (x, y) in px:
            for a, b in N4:
                if (x + a, y + b) not in px and noise2(x, y + t // 5, 4) > .35: o[x + a, y + b] = RIM[l][0]
    return o
# ---- what comes off it: each a drawn thing with a birth and an end
def act_(c, n, fn, wait_=0):                          # fn(sc, k, t) for n frames
    t0 = c.t + wait_
    def d(sc, t):
        if 0 <= t - t0 < n: fn(sc, t - t0, t)
        elif t >= t0 + n and d in c.each: c.dead_.append(d)
    c.each.append(d)
class Sky(Stage):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.dead_ = []; s.each.append(s._clean)
    def film(s, g, n=0):                             # as long as its script runs, to the frame
        end = [0]; import contextlib, io
        def whole(): yield from g; end[0] = 1
        todo = [whole()]
        with contextlib.redirect_stdout(io.StringIO()):
            while not end[0] and len(s.sc.frames) < 330: s.run(*todo, n=1); todo = s.scripts
        s.sc._close(); f = s.sc.frames[:-1]
        if len(f) > n: print(f'   {len(f)} frames, {n} wanted')
        return f
    def _clean(s, sc, t):
        if s.dead_: s.each = [d for d in s.each if d not in s.dead_]; s.dead_ = []
def spill(c, x, y, r, l, life=40, z=0, wait_=0):      # night on the grass: a torn blot that shrinks in from its rim
    se = random.randrange(99); x, y = round(x), round(y); R = round(r * 1.5) + 1; M = {(a, b): math.hypot(a, b * 2.1) / r + (soft(a, b, se) - .5) * .8 for a in range(-R, R + 1) for b in range(-R // 2, R // 2 + 1)}
    def d(sc, k, t):
        g = min(1, .45 + k / 4) * (1 if k < life * .55 else 1 - ((k / life - .55) / .45) ** 1.5); ins = {q for q, v in M.items() if v < g}
        sc.flat(Cell({q: sky(q[0] + x, q[1] + y, t, l) if v < g else RIM[l][0] if (q[0] * 7 + q[1] * 3 + se) % 5 > 1 else 'g' for q, v in M.items() if v < g + 1.1 / r}, True), x, y)
    act_(c, life, d, wait_)
def drop(c, x, y, up, l):                            # dusk swells at the tip, lets go, falls faster, bursts on the grass
    n = 4 + round(math.sqrt(max(0, up)) * 1.6)
    def d(sc, k, t):
        h = up if k < 4 else max(0, up - (k - 4) ** 2 * .4); px = {(0, 0): 'p', (0, 1): 'p'} if k < 3 else {(0, -2): 'w', (0, -1): 'p', (0, 0): 'i', (1, 0): 'p', (-1, 0): 'p', (0, 1): 'w'}; sc.put(Cell(px, True), x, y, lift=h, shadow=False, z=2)
    act_(c, n, d); spill(c, x, y, 2.6, l, 34, wait_=n)
    def sp(sc, k, t): sc.put(Cell({(-2 - k, -1 - (k == 1)): 'i', (2 + k, -1 - (k == 1)): 'p', (-3 - k, -(k == 1)): 'p'}, True), x, y, shadow=False, z=2)
    act_(c, 4, sp, n)
def spark4(c, x, y, up, vx=0, vu=.25, n=20, tone='Wyb', big=1, wait_=0, slow=.95):    # a star that let go: four points, opens, turns to a grain, is out
    st = [x, up, vx, vu]
    def d(sc, k, t):
        st[0] += st[2]; st[1] += st[3]; st[2] *= slow; st[3] *= slow; q = k / n; r = (1 if q < .12 else 2 if q < .5 and k % 6 < 4 else 1) + (big > 1 and .1 < q < .4); e = tone[min(2, int(q * 3))]; px = {(0, 0): 'W' if q < .7 else e}
        for i in range(1, r + 1):
            for a, b in N4: px[a * i, b * i] = e if i == 1 else 'b'
        if q < .8: px = {**{(x + a, y + b): 'k' for x, y in px for a, b in N4}, **px} if big > 1 else px
        sc.put(Cell(px, True), st[0], y, lift=max(0, st[1]), shadow=False, z=3)
    act_(c, n, d, wait_)
FLAKE = (((0, 0), (1, 0), (2, 0), (1, 1), (2, 1), (3, 1)), ((0, 0), (0, 1), (1, 1), (1, 2), (2, 2)), ((0, 0), (1, 0), (1, -1), (2, -1), (0, 1)), ((0, 0), (1, 0), (0, 1), (1, 1), (2, 1), (1, 2)))
def wisp(c, x, y, up, l, vx=None, vu=None, n=None, big=0, z=2):   # a rag of night: 2 floats and thins, 3 a black flake that goes up, its edge alight
    st = [x, up, random.uniform(-.25, .1) - (.1 if c.me is None else c.me.vx * .1) if vx is None else vx, (.25 if l == 2 else .55 if l == 3 else -.1) if vu is None else vu]; n = n or (16 if l == 2 else 26); se = random.randrange(97); F_ = FLAKE[se % 4]
    def d(sc, k, t):
        st[0] += st[2] + math.sin(k * .3 + se) * .3; st[1] += st[3]; st[2] *= .95; q = k / n
        if vu is not None: st[3] = st[3] * .93 + .02
        f = F_[:max(3, round(len(F_) * (1 - max(0, q - .45) * 1.3)))]
        if q > .86: return
        j = (k // 5 + se) % 4; px = {}
        for a, b in f:
            for i in range(1 + (big and q < .5)): a_, b_ = a * (1 + big) + i, b * (1 + big) + i // 2; u = ((a_, b_), (-b_, a_), (-a_, -b_), (b_, -a_))[j]; px[u] = 'n' if l == 2 else 'k' if l == 3 else 'w'
        ins = set(px)
        for a, b in list(ins):
            if (a, b - 1) not in ins and ((a + se) % 3 or l == 3): px[a, b - 1] = 'b' if l == 3 else RIM[l][0]
        sc.put(Cell(px, True), st[0], y, lift=max(0, st[1]), shadow=False, z=z)
    act_(c, n, d)
def infall(c, me, h):                                 # a star falls into the arm, as into a well
    a = random.uniform(.15, .85) * math.pi; r0 = random.uniform(20, 27); n = 10
    def d(sc, k, t):
        X, Y, u = me.world(h + 'h'); q = (k / n) ** 1.8; r = r0 * (1 - q); L = 2 + round(q * 5); px = {(round(math.cos(a) * (r + i)), -round(math.sin(a) * (r + i))): 'W' if i < 2 else 'y' if i < L * .6 else 'b' for i in range(L)}; sc.put(Cell(px, True), X, Y, lift=u, shadow=False, z=3)
    act_(c, n, d)
def burst_(c, x, y, up, l, way=1, size=1.0, ang=None):   # three slashes torn past who is struck, along the way of the claws, open grass between; he stands before them, white
    if ang is None: ang = {1: 24, -1: 156}[1 if way > 0 else -1]
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); L = (17, 21, 29)[l - 1] * size ** .5; w0 = (1.5, 2.0, 2.7)[l - 1]; se = random.randrange(99); n = (5, 5, 5)[l - 1]; gap = (5.2, 6.2, 8.4)[l - 1] * size ** .4; bow = -3.2 if way > 0 else 3.2
    def d(sc, k, t):
        lo, hi = ((-.35, .3), (-.5, .75), (-.2, .95), (.2, 1.02), (.58, 1.05))[k]; px = {}
        for j, m in ((-1, .74), (0, 1), (1, .8)):
            for i in range(round(lo * L * m * 2), round(hi * L * m * 2) + 1):
                q = i / 2; g = (q / (L * m) + .5) / 1.55; w = w0 * (math.sin(min(1, max(0, g)) ** 1.6 * math.pi) ** .7) * (1 - k * .1)
                if w < .35 or (k > 1 and noise2(int(q / 2.5) + 40, j + k, se) < .16 * k): continue
                o = j * gap + bow * (1 - (2 * g - 1) ** 2); e = -w
                while e <= w: r = (round(u * q - v * (o + e)), round(v * q + u * (o + e))); px[r] = 'W' if k < 2 and g > .72 else (('i', 'b', 'b')[l - 1] if e < -w + .8 and l > 1 or e < -w + 1.1 and l == 1 else 'pnk'[l - 1]); e += .5
        px = {q: v_ for q, v_ in px.items() if q[1] <= up + 5}; sc.put(Cell(px if l == 3 else ink(px), True), x, y - 7, lift=up - 7, shadow=False, z=-1)
    act_(c, n, d)
    for i in range(3):
        p = random.uniform(1.6, 2.8); b = a + (i - 1) * .35
        if l == 1: c.bit(x + u * 8, y + 1, up, math.cos(b) * p, random.uniform(-.3, .5), max(.3, -math.sin(b) * p), .22, 20, 'ippw', shape='shard', rest=12, glow=True)
        elif l == 2: spark4(c, x + u * 12, y + 1, up, math.cos(b) * p, -math.sin(b) * p * .6 + .4, 14 + i * 2, slow=.86)
        else: wisp(c, x + u * 14, y + 1, up, 3, math.cos(b) * p * 1.2, -math.sin(b) * p * .6 + .5, 18, big=1)
def way_(me):                                        # degrees the claws go right now, as drawn
    T = me.trail[-6:]; k = 3 if T and 'r' in T[-1][5] else 4
    if len(T) < 2: return None
    dx, dy = T[-1][0] + T[-1][k][0] - T[0][0] - T[0][k][0], T[-1][k][1] - T[-1][2] - T[0][k][1] + T[0][2]; an = math.degrees(math.atan2(dy, dx * me.f)); an = max(-64, min(64, an)); return an if me.f > 0 else 180 - an
def bigstars(c, x, y, up, n=3, r=10): [spark4(c, x + math.cos(i * 2.4) * r, y + 2, up + math.sin(i * 2.4) * r * .7, math.cos(i * 2.4) * .5, math.sin(i * 2.4) * .4, 18, big=2, wait_=i) for i in range(n)]
# ---- arms
def arms(l):
    c = Sky(176, 100); me = Nox(c, 60, 72, l)
    def s():
        yield from me.stand(26); yield from me.go(40, speed=1.5); yield from me.play(Key(me.rest, 5, how='both'))
        yield from me.stand(6); yield from me.go(-52, run=True); yield from me.play(Key(me.rest, 5, how='both'))
        for d in ('down', 'right', 'up', 'left'): me.dir = d; yield from me.stand(9)
        me.dir = 'right'; yield from me.go(10); yield from me.play(Key(me.rest, 4, how='both')); yield from me.stand(8)
    return c.film(s(), n=130)

# ---- foes, moves
def cut_(cell, clip, x): x0, side = clip; return Cell({q: v for q, v in cell.px.items() if (q[0] + x - x0) * side > 0}, cell.glow)
class Mob(Foe):                                      # the shared foe, but a blow rocks it and it keeps 17 px of its own; blind: it feels about and strikes at nothing
    sunk = 0; lv = 0; clip = None; blind = 0; still_ = 0; lunge = 0; pushed = 0
    def hit(s, vx=1.5, *a, **k):
        super().hit(vx, *a, **k)
        if s.big: s.vx = vx * .5; s.lv += max(-.15, min(.15, vx * .04)); s.sq = .9
        elif not s.vu: s.lv += max(-.2, min(.2, vx * .07))
    def tick(s):
        x0 = s.x; super().tick(); s.lean += s.lv
        if s.still_ > 0: s.still_ -= 1; s.held_ = True; s.lean += math.sin(s.c.t * .9) * .025; s.held_ = s.still_ > 0
        if s.lift <= 0 and not s.grip and not s.hidden and not s.still_:
            for o in s.c.foes:
                d = s.x - o.x; m = 17 + 6 * (s.big or o.big)
                if o is not s and not o.hidden and not o.grip and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1.1, (m - abs(d)) * .3) * (.3 if s.big else 1)
        if s.blind > 0 and s.stunned <= 0 and not s.grip:
            s.blind -= 1; s.held_ = s.blind > 0; u = (s.c.t + round(s.y * 7)) % 26; s.dir = 'left' if (s.c.t + round(s.y * 7)) // 26 % 2 else 'right'
            if u in (10, 11, 12): s.x += 1.8 * s.f; s.lv += .06
            elif u in (15, 16, 17, 18): s.x -= 1.0 * s.f
        s.sq += (1 - s.sq) * .3; s.lv = (s.lv - s.lean * .22) * .74
    def cell(s): k = s.lean; s.lean = k if abs(k) > .02 else 0; q = super().cell(); s.lean = k; q = Cell({p: v for p, v in q.px.items() if p[1] <= s.lift + 1}, q.glow) if s.sunk else q; return cut_(q, s.clip, s.x) if s.clip else q
    def lunge_(s, x):                                 # it sees him there: down, back, a leap with the claw, into the grass
        s.held_ = True; s.still_ = 0; s.way = None; s.dir = 'right' if x > s.x else 'left'; w = s.f; x0 = s.x
        for i in range(8): s.sq = 1 - .22 * (i + 1) / 8; s.x = x0 - w * 5 * (i + 1) / 8; s.lean = -.2 * w * (i + 1) / 8; s.lv = 0; yield
        for i in range(5): s.x = lerp(x0 - w * 5, x, (i + 1) / 5); s.lift = 10 * math.sin((i + 1) / 5 * math.pi); s.sq = 1.15; s.lean = .3 * w; s.lv = 0; yield
        s.lift = 0; s.sq = .7; c = s.c; c.thud(s.x + w * 8, s.y, 1.1); c.gouge(s.x + w * 10, s.y + 1, 0 if w > 0 else 180, 12); c.dust(s.x + w * 8, s.y, 9, w); s.held_ = True
    def wreck(s, power=1.8, n=8, way=0):
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; shatter(s.c, s, n, power, None, 1.9, 7, 3, way or (.9 if s.c.me is None or s.x >= s.c.me.x else -.9)); s.c.burst('ember', s.x, s.y, s.high, 8, 2.4, lift=1.5, life=16)
R1W = P(tilt=2, twist=-36, squat=2, rh=(14, -3, 15), lh=(7, 10, 3), jaw=.3, chest=(0, -3, -1), rf=(5, -9, 0), lf=(5, 0, 0), tail=(3, -2), mane=1.4)
R1S = P(tilt=10, twist=30, rh=(1, 18, 12), lh=(9, 2, 5), jaw=1, chest=(0, 3, -1), rf=(5, -10, 0), lf=(5, 3, 0), tail=(5, 2))
R1T = P(tilt=14, twist=42, squat=2, rh=(-8, 12, 6), lh=(10, -1, 6), jaw=.8, chest=(0, 3, -2), rf=(5, -10, 0), lf=(5, 3, 0), tail=(6, 4))
R2W = P(tilt=-24, twist=26, lh=(9, -2, 28), rh=(7, 6, 5), jaw=.5, chest=(0, -2, 0), rf=(5, -3, 0), lf=(5, -8, 0), pitch=-8, tail=(-1, 2), mane=1.5)
R2S = P(tilt=4, twist=-26, lh=(3, 18, 16), rh=(9, 1, 6), jaw=1, chest=(0, 2, 0), rf=(5, 2, 0), lf=(5, -9, 0), tail=(4, 0))
R2T = P(tilt=20, twist=-36, squat=4, lh=(-2, 15, 3), rh=(10, -2, 7), jaw=.9, chest=(0, 3, -4), rf=(5, 2, 0), lf=(5, -9, 0), pitch=8, tail=(7, -3))
UPW = P(tilt=22, squat=6, chest=(0, 1, -6), rh=(9, -5, 3), lh=(9, -4, 4), jaw=.2, pitch=4, rf=(5, -8, 0), lf=(5, -5, 0), tail=(6, 0), mane=1.4)
UPS = P(tilt=-10, rh=(4, 17, 17), lh=(4, 17, 15), jaw=1, chest=(0, 3, 0), rf=(5, -9, 0), lf=(5, 1, 0), tail=(2, 0))
UPT = P(tilt=-34, rh=(8, 7, 33), lh=(8, 5, 32), jaw=1, pitch=-22, rf=(5, -5, 0), lf=(5, -1, 0), tail=(-2, 0), mane=1.6)
DNS = P(tilt=6, rh=(4, 18, 14), lh=(4, 18, 13), jaw=1, chest=(0, 2, 0), rf=(5, -9, 0), lf=(5, 0, 0), tail=(4, 0))
DNT = P(tilt=22, squat=6, rh=(6, 15, 2), lh=(6, 15, 2), jaw=.9, chest=(0, 2, -5), pitch=8, rf=(5, -9, 0), lf=(5, 1, 0), tail=(8, 0))
def blow(me, W, S_, T, smear, on=None, n=(5, 2, 2), go=(-3, 11, 2), lift=None):
    yield from me.play(Key(W, n[0], go[0], 'both')); yield from me.play(Key(S_, n[1], go[1], 'line', smear))
    if on: on()
    yield from me.play(Key(T, 2, go[2], 'out', smear), *([Key(T, n[2], 1)] if n[2] else []))
def r1(me, on=None, **k): yield from blow(me, R1W, R1S, R1T, 'r', on, **k)
def r2(me, on=None, **k): yield from blow(me, R2W, R2S, R2T, 'l', on, **k)
def r3(me, on=None, **k): yield from blow(me, UPW, UPS, UPT, 'rl', on, **k)
def down_(me, on=None, n=(4, 2, 4), go=(0, 10, 2)): yield from blow(me, UPT, DNS, DNT, 'rl', on, n, go)
def hits(c, me, reach=None, push=3, up=0, dy=13, size=1.0, spin=0, back=0, stun=20, wreck=False):       # all the claws went through, on the frame they do
    r = reach or 24 + me.long + me.more; got = ahead(c, r, dy, back); l = me.level; size *= 1 if len(got) < 2 else .72
    for f in got:
        if f.grip: continue
        f.hit(push * me.f, 0, up, stun, spin * me.f, scrap=False); burst_(c, f.x, f.y + 3, f.high + f.lift, l, me.f, size, way_(me)); f.hp -= 1; c.burst('steel', f.x, f.y + 1, f.high, 2, 1.8, 0 if me.f > 0 else 180, 100, lift=2, shape='shard', rest=20, streak=0, life=20)
        if wreck and not f.big: c.go(later(f, me.f))
    return got
def later(f, way):                                   # it is seen white on the black for two frames, then it goes to pieces, away from him
    yield from wait(2); f.wreck(1.7, way=way * 1.4)
def fall_(b, l, way=1):                              # a big one's end: it stands, tips over slow then fast, bursts, its lamp rolls off and lies there
    c = b.c; b.grip = True; b.way = None; b.held_ = True; b.blind = b.still_ = 0; b.stunned = 30; b.flash = 2; b.dir = 'left' if way > 0 else 'right'; b.lift = 0; b.sunk = 0; b.lv = 0; b.over = []; b.tint = None
    burst_(c, b.x, b.y + 3, b.high + 6, l, way, 1.5)
    for i in range(12): k = ((i + 1) / 12) ** 2.4; b.turn = 84 * way * k; b.x += way * .5; b.lift = 4 * math.sin(k * math.pi); b.stunned = 30; b.sq = 1; b.lean = 0; yield
    c.thud(b.x + 8 * way, b.y, 1.7); c.jolt = 5; c.stop = 2; b.flash = 3; b.lift = 0; spill(c, b.x + 5 * way, b.y + 1, 18, l, 40); yield; yield
    px = {(x - 9, y + 21): v for (x, y), v in BANG('walk')[0].px.items() if 5 <= x <= 12 and -27 < y < -16}
    c.pieces.append(Piece(px, b.x + 12 * way, b.y + 4, 9, way * 1.5, .25, 2.6, spin=.12 * way, rest=26)); b.wreck(2.4, 12, way * .8)
    c.dust(b.x - 9, b.y, 10, -1); c.dust(b.x + 9, b.y, 10, 1)
def stalk(c, me, gap=34, most=40, speed=1.4, run=False):   # he goes on until one is before his claws
    speed = speed if speed < 1 else 1.5; gap += (0, 2, 7)[me.level - 1]
    x1 = me.x + me.f * most * speed; g = me.go(me.f * most * (3 if run else speed), 0, speed=speed, run=run, turn=False)
    for _ in g:
        if any(0 < (f.x - me.x) * me.f < gap + 6 * f.big for f in c.foes if not f.hidden and not f.grip and abs(f.y - me.y) < 12): break
        yield
    me.lift = 0
def home(c, me, x0, y0, tail=16):                     # who is left flees; he goes back to where he stood
    me.trail = []
    for f in c.foes:
        if not f.hidden: f.way = (220 if f.x > 88 else -44, f.y); f.speed = 3.4; f.held_ = False; f.still_ = f.blind = 0; f.stunned = min(f.stunned, 6)
    if math.hypot(me.x - x0, me.y - y0) > 5: yield from me.go(x0 - me.x, y0 - me.y, run=abs(x0 - me.x) > 30, speed=4.6 if abs(x0 - me.x) > 30 else 2)
    me.x, me.y = x0, y0; me.dir = 'right'; yield from me.settle(5); yield from me.stand(tail)
def foes_(c, me, *at): return [walk_in(c, me, *q) for q in at]
def walk_in(c, me, x, y, big=False, sp=.8, gap=27):
    f = Mob(c, x, y, big, 'left' if x > 60 else 'right'); f.speed = sp * (2.4 if big and sp < 1 else 1.4 if big else 1.8); s = 1 if x > me.x else -1; f.way = lambda: (me.x + (1 if f.x > me.x else -1) * (gap + 8 * big + (0, 2, 7)[me.level - 1]), lerp(f.y, me.y + (y - me.y) * .6, .5)); return f
# ---- a. rents: the day torn open
DEEP = {1: 'wpi', 2: 'nby', 3: 'kbW'}                   # what is behind the day: ground tone, glimmer, light
def inside_(q, P_): n = len(P_); x, y = q; return sum((P_[i][1] > y) != (P_[i - 1][1] > y) and x < (P_[i - 1][0] - P_[i][0]) * (y - P_[i][1]) / (P_[i - 1][1] - P_[i][1]) + P_[i][0] for i in range(n)) % 2
def torn(l, W, H, t, se, lay='up', f=1, X=0, Y=0, hot=False):
    """the day torn open like cloth: one mouth with a ragged edge, strips of green day curled back from it, night behind. u runs along the tear,
    v across. lay up: it hangs; flat: in the grass; high: under the sky, open to below"""
    at = (lambda u, v: (v - u * .24 * f + min(6, W * .5 + 2) * f * math.sin(u / H * 2.4 + .5), u)) if lay == 'up' else (lambda u, v: (u, v * (.46 if lay == 'flat' else .68) - u * .05 * f + math.sin(u / H * 2.6) * 1.2))
    def edge(u, s_):                                 # half its width at u on side s_: long steps torn out of it, never a smooth leaf
        q = min(1, abs(u) / H); T = max(4, H * .42); p = u * (1 if s_ > 0 else -1) / T + se * .37 + s_ * .8; k = p % 1; return W * (1 - q ** 1.7) ** .9 * (.62 + .5 * noise2(math.floor(p), s_ + 5, se) * .5 + .42 * (1 - k)) + .3
    n = round(H * 2); rim = [at(-H + 2 * H * i / n, edge(-H + 2 * H * i / n, 1)) for i in range(n + 1)] + [at(H - 2 * H * i / n, -edge(H - 2 * H * i / n, -1)) for i in range(n + 1)]
    holes = [rim]; m = (1, 2, 3)[l - 1]
    if l > 1 and lay == 'up':                         # the other claws' cuts run out of it above and below
        for j in (-1, 1)[:l - 1]: d = j * (W * .55 + 2.5); holes.append([at(-H * 1.2, d * 1.5), at(-H * .3, d * .4 + 1.6), at(-H * .3, d * .4 - 1.6)]); holes.append([at(H * 1.08, d * 1.3), at(H * .3, d * .4 + 1.4), at(H * .3, d * .4 - 1.4)])
    flaps = []; L = (3.4, 4.2, 4.4)[l - 1] + W * .28; k_ = 2 if W < 12 else 3
    for s_ in (-1, 1):                               # few broad strips, each bent over its own fold, the end cut off crooked
        for i in range(k_):
            c_ = H * (-.62 + 1.24 * (i + .5 + .3 * s_ * (noise2(i, 8, se) - .3)) / k_); b = H * (.3 if k_ < 3 else .22); r = .8 + .5 * noise2(i, s_ + 3, se); w = math.sin(t * .22 + i * 1.9 + s_ + se) * (.5 + .4 * l); a, e = max(-H * .92, c_ - b), min(H * .92, c_ + b); up = -1 if c_ < 0 else 1
            flaps.append(([at(a, s_ * (edge(a, s_) - 1)), at(a + (up * b * .8 + w) * .8, s_ * (edge(c_, s_) + L * r * .8)), at(c_ + up * b * .9 + w, s_ * (edge(c_, s_) + L * r)), at(e - up * b * .1, s_ * (edge(e, s_) + L * r * .3)), at(e, s_ * (edge(e, s_) - 1))], s_))
    xs = [q[0] for h in holes for q in h] + [q[0] for p_, _ in flaps for q in p_]; ys = [q[1] for h in holes for q in h] + [q[1] for p_, _ in flaps for q in p_]; o = {}; R = [(x, y) for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1) for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1)]
    ins = {q for q in R if any(inside_(q, h) for h in holes)}; g_, m_, h_ = DEEP[l]
    for x, y in ins:
        s_ = star(round(x + X) + t // 14, round(y + Y), l, 9); near_ = any((x + a, y + b) not in ins for a, b in ((-1, 0), (0, -1), (-1, -1)))
        o[x, y] = h_ if s_ and (t + s_[1] * 5) % 34 > 5 and not near_ else 'k' if near_ else m_ if l < 3 and soft(x * .5, (y - t * .12) * .45, se) > (.62 if l == 1 else .78) else g_
    for p_, s_ in flaps:
        px = {q for q in R if inside_((q[0] + .01, q[1] + .01), p_)}; a_ = s_
        for x, y in px: o[x, y] = 'g' if (x + s_, y) in ins or (x - s_, y) in ins or (x, y + 1) not in px or (x + a_, y) not in px and s_ == 1 else 's' if (x, y - 1) not in px and l == 2 else 'l'
        for x, y in px:
            for a, b in N4:
                if (x + a, y + b) not in px and (x + a, y + b) not in ins: o.setdefault((x + a, y + b), 'k')
    ed = (h_ if l < 3 else 'y')
    for x, y in ins:                                 # the raw edge, lit on one side; dark on the other
        for a, b in N4:
            if (x + a, y + b) not in o: o[x + a, y + b] = 'W' if hot else ed if a < 0 or b < 0 else 'k'
    return ink(o)
class Rip:
    """a tear in the day. op 0 to 1 how far open, W half its width, H half its height, lay up, flat or high"""
    def __init__(s, c, x, y, l, f=1, up=None, H=None, W=None, lay='up'):
        s.c, s.x, s.y, s.l, s.f, s.lay = c, x, y, l, f, lay; s.H = H or (12, 15, 19)[l - 1]; s.up = up if up is not None else s.H + 3; s.W0 = s.W = W or (3.6, 5.2, 7.4)[l - 1]; s.op = 0; s.to = 1; s.seed = random.randrange(90); s.gone = False; s.gap = 0; s.z = -.6; c.each.append(s.draw); s.hot = 3
    def close(s): s.to = 0
    def draw(s, sc, t):
        if s.gone: return
        s.op += (s.to - s.op) * (.55 if s.to else .3); s.hot -= 1
        if s.to == 0 and s.op < .12: s.gone = True; s.c.dead_.append(s.draw); return
        l, H, W = s.l, s.H * (.4 + .6 * min(1, s.op * 1.3)), max(.8, s.W * s.op * (1 + .06 * math.sin(t * .23 + s.seed))); px = torn(l, W, H, t, s.seed, s.lay, s.f, s.x, s.y - s.up, s.hot > 0)
        if s.lay == 'flat': sc.flat(Cell(px, True), s.x, s.y - s.up); return
        if s.lay == 'up': sc.flat(Cell({(a, b): 'g' if (a + b) % 3 else 'n' for a in range(-round(W) - 6, round(W) + 7) for b in range(-3, 4) if math.hypot(a, b * 2.6) / (5 + W) + soft(a, b, s.seed) * .5 < .95}, True), s.x, s.y + 1)
        sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
        if s.lay == 'high': return
        if l == 1 and (t + s.seed) % 15 == 0: drop(s.c, s.x + random.uniform(-3, 3), s.y + 1, max(2, s.up - H * .7), 1)
        if l == 2 and (t + s.seed) % 15 == 0: spark4(s.c, s.x + random.uniform(-3, 3), s.y + 1, s.up + random.uniform(-7, 7), random.choice((-.6, .6)), .1, 18)
        if l == 3 and (t + s.seed) % 4 == 0: s.suck(t)
    def suck(s, t):                                  # 3: the day runs out through it, leaves and grass first
        a = random.uniform(-.5, math.pi + .5); r = random.uniform(17, 25); x0, y0 = math.cos(a) * r, math.sin(a) * r * .8; n = 11; k3 = random.randrange(3)
        def d(sc, k, t):
            q = (k / n) ** 1.7; x, y = x0 * (1 - q), y0 * (1 - q); u, v = (1, 0) if (k // 3 + k3) % 2 else (0, 1); px = {(0, 0): 'g', (u, v): 'g', (-u, -v): 'k', (v, u): 'g'} if q < .75 else {(0, 0): 'g', (u, v): 'k'}
            sc.put(Cell(px, True), s.x + x, s.y + .5, lift=max(0, s.up - y), shadow=False, z=.5)
        act_(s.c, n, d)
class Rents:
    """keeps what hangs. a small foe that is struck or walks into one falls through and out of another, from high"""
    def __init__(s, c, me): s.c, s.me, s.R = c, me, []; s.most = me.level; c.each.insert(0, s.watch); s.free = False; s.busy = {}
    def tear(s, far=46):
        x = max(16, min(160, s.me.x + s.me.f * far)); s.R = [r for r in s.R if not r.gone and r.to]
        near_ = [r for r in s.R if abs(r.x - x) < 15 and abs(r.y - s.me.y) < 9]
        if near_: near_[0].hot = 4; return near_[0]
        while len(s.R) >= s.most: s.R.pop(0).close()
        r = Rip(s.c, x, s.me.y - 1, s.me.level, s.me.f); s.R.append(r); s.c.burst('turf', x, s.me.y, 2, 5, 1.6, lift=1.4, shape='leaf', rest=16, glow=False); return r
    def watch(s, sc, t):
        if s.free: return
        for f in s.c.foes:
            if f.hidden or f.grip or f.lift > 16 or s.busy.get(id(f), 0) > t: continue
            for r in s.R:
                if r.to and not r.gone and r.op > .6 and abs(f.vx) > .8 and f.hits and abs(f.x - r.x) < (7 if not f.big else 9) and abs(f.y - r.y) < 12: s.c.go(s.through(f, r) if not f.big else s.leg(f, r)); break
    def exit_(s, r):                                 # the way out: another rip if one hangs clear of him, else the day gives way high up, on the far side
        me = s.me; L = [o for o in s.R if o is not r and o.to and not o.gone and o.lay == 'up' and abs(o.x - me.x) > 26]
        if L:
            busy = lambda o: any(abs(g.x - o.x - 20 * (1 if o.x > me.x else -1)) < 22 and not g.hidden and not g.grip for g in s.c.foes); o = max(L, key=lambda o: (busy(o), abs(o.x - me.x))); return o, 1 if o.x > me.x else -1
        w = 1 if r.x > me.x else -1; x = r.x + 31 * w
        if not 16 < x < 162: x = r.x - 31 * w if abs(r.x - 31 * w - me.x) > 30 else me.x - w * 46
        o = Rip(s.c, max(16, min(160, x)), r.y, r.l, w, up=46, H=(12, 14, 17)[r.l - 1], W=(5, 6, 8)[r.l - 1], lay='high'); return o, w
    def through(s, f, r):                             # in at one, a breath, out of the other, high up and clear of him, down on its back
        c, l = s.c, r.l; f.grip = True; way = 1 if f.vx >= 0 else -1; f.stunned = 40; x0, y0, l0 = f.x, f.y, f.lift; r.hot = 2; r.W = r.W0 * 1.6; f.flash = 0
        for i in range(5): k = (i + 1) / 5; f.x = lerp(x0, r.x + way * 13, k); f.y = lerp(y0, r.y + 1, k); f.lift = lerp(l0, 8, k); f.turn += way * 9; f.clip = (r.x, -way); yield
        f.hidden = True; f.clip = None; r.W = r.W0; o, w = s.exit_(r); yield from wait(5); o.hot = 2; high = o.lay == 'high'; f.hidden = False; f.y = o.y + 2; f.stunned = 40; o.W = o.W0 * 1.5
        if high:
            f.x = o.x; f.turn = 150
            for i in range(4): f.lift = o.up - 2 - i * 3; f.turn += 9; yield
            f.vx = w * .4; f.vu = -1.6
        else:
            f.turn = 170
            for i in range(4): f.x = o.x - w * (6 - i * 5); f.lift = o.up + 3 + i * 1.5; f.turn += 8; f.clip = (o.x, w); yield
            f.vx = w * 1.7; f.vu = 1.2
        f.clip = None; o.W = o.W0; f.grip = None; s.busy[id(f)] = c.t + 60; f.stunned = 40; f.spin = 10 * w
        while f.lift > 0 and not f.hidden: yield
        if high: o.close()
        f.turn = 180; f.spin = 0; f.vu = 0; f.vx = 0; f.lift = 0; f.grip = True; c.thud(f.x, f.y, 1.3); c.jolt = 2; spill(c, f.x, f.y, 9 + l, l, 34); c.dust(f.x - 8, f.y, 7, -1); c.dust(f.x + 8, f.y, 7, 1); f.sq = .6; f.flash = 2
        for g in c.foes:
            if g is not f and not g.hidden and not g.grip and abs(g.x - f.x) < 19 and abs(g.y - f.y) < 12: g.hit((2.6 if g.x > f.x else -2.6) if l > 1 else 2.2 * w, 0, 1.8, 26, scrap=False); g.hp -= 3; c.go(later(g, w)) if l > 1 and not g.big else None
        for i in range(7): f.lean = .12 * math.sin(i * 2); f.sq = .8; yield                # it lies on its back and kicks
        f.lean = 0; f.grip = None; f.turn = 0; f.wreck(1.5, way=w)
    def leg(s, f, r):                                 # a big one gets one leg in to the hip and hangs over it: the rip lies flat under it
        c = s.c; s.busy[id(f)] = c.t + 400; w = 1 if f.x > s.me.x else -1; f.grip = True; f.way = None; f.dir = 'left' if w > 0 else 'right'; r.close(); x1, y1 = max(40, min(128, r.x + 6 * w)), s.me.y; g = Rip(c, x1, y1 + 1, r.l, w, up=0, H=(15, 17, 20)[r.l - 1], W=(9, 10, 12)[r.l - 1], lay='flat'); s.R.append(g); c.thud(x1, y1, 1.2); c.jolt = 3; x0, y0 = f.x, f.y
        i = 0
        while g.to and not g.gone and not f.hidden:
            k = min(1, i / 6) ** 1.6; kick = max(0, math.sin(i * .5)) * (i % 34 < 20); f.x = lerp(x0, x1 + 3 * w, k); f.y = lerp(y0, y1, k); f.lift = -10 * k + 2.4 * kick * k; f.sunk = 1 if i > 1 else 0; f.turn = -w * (17 * k + 8 * kick * k + 2 * math.sin(i * .21)); f.held_ = True; f.stunned = 12 if f.stunned > 0 else 0; f.lean = 0
            if i % 17 == 6: c.dust(f.x + 11 * w, f.y + 1, 5, w); c.burst('turf', f.x + 8 * w, f.y, 2, 3, 1.5, lift=1.2, shape='leaf', rest=12, glow=False)
            i += 1; yield
        f.lift = 0; f.turn = 0; f.sunk = 0; f.grip = None; f.held_ = True; f.way = None
    def ahead_(s): m = s.me; return min((r for r in s.R if r.to and not r.gone and (r.x - m.x) * m.f > -4), key=lambda r: abs(r.x - m.x), default=None)
GRIP = P(tilt=8, rh=(2, 17, 15), lh=(2, 17, 17), rd=(.2, 1, .1), ld=(.2, 1, .1), jaw=.6, chest=(0, 3, 0), rf=(5, -9, 0), lf=(5, 1, 0), tail=(4, 0), mane=1.4)
WIDE = P(tilt=-22, rh=(17, 9, 19), lh=(17, 9, 21), rd=(1, .3, .4), ld=(1, .3, .4), jaw=1, chest=(0, 1, 1), squat=1, rf=(7, -7, 0), lf=(7, -1, 0), tail=(0, 0), mane=2, pitch=-8)
def widen(R, r, w, catch=26):                         # he has it by the rims: hands into it, then the day gives way
    c, me = R.c, R.me; l = me.level; d = r.x - me.x - 25 * me.f
    yield from me.play(Key(GRIP, 6, d * me.f, 'both')); r.hot = 4; r.z = -.6
    for i in range(3): me.tremble = 1; r.W = r.W0 + i; yield
    me.tremble = 0; R.free = True
    for f in c.foes:
        if not f.hidden and not f.grip and abs(f.x - r.x) < catch and abs(f.y - r.y) < 16 and not f.big: R.go_ = getattr(R, 'go_', []); R.go_.append(f)
    c.thud(r.x, r.y, .8); H0, U0 = r.H, r.up
    def grow():
        for i in range(5): k = 1 - (1 - (i + 1) / 5) ** 3; r.W = lerp(r.W0 + 3, w, k); r.H = lerp(H0, H0 * 1.22, k); r.up = lerp(U0, U0 * 1.12, k); yield
    c.go(grow()); r.hot = 3
    yield from me.play(Key(WIDE, 4, -5, 'snap', 'rl'))
def swallow(R, r):                                    # the group is drawn in, all at once, each to its own place in the dark
    c = R.c; L = getattr(R, 'go_', []); R.go_ = []
    for f in L: f.grip = True; f.stunned = 60; f.at0 = (f.x, f.y)
    for i in range(9):
        k = ((i + 1) / 9) ** 1.7
        for f in L: f.x = lerp(f.at0[0], r.x, k); f.y = lerp(f.at0[1], r.y + 1, k); f.lift = r.up * .8 * k; f.turn += 16; f.sq = 1 - .55 * k
        yield
    for f in L: f.hidden = True; f.sq = 1
    return L
def rain(R, L, x, y, high=44, wreck=True, gap=18):    # and lets them drop from high, on one another
    c, l = R.c, R.me.level; hole = Rip(c, x, y - 1, l, 1, up=high + 5, H=(20, 25, 31)[l - 1], W=(6, 8, 10)[l - 1], lay='high'); yield from wait(4)
    for j, f in enumerate(L): f.x = x + (j - (len(L) - 1) / 2) * gap; f.y = y + (j % 2) * 7 - 2; f.lift = high - 2; f.turn = 150 + j * 40; f.sq = 1; f.vu = -.6; f.g_ = j * 4; f.flash = 0; f.down_ = False
    n = 0
    while any(not f.down_ for f in L):
        n += 1
        for f in L:
            if n < f.g_ + 1 or f.down_: continue
            f.hidden = False; f.lift += f.vu; f.vu -= .5; f.turn += 9
            if f.lift <= 0:
                f.lift = 0; f.turn = 180; f.down_ = True; f.vu = f.vx = 0; f.stunned = 24; f.flash = 2; c.jolt = 2; c.thud(f.x, f.y, 1.3); spill(c, f.x, f.y, 10 + 2 * l, l, 34); f.sq = .6
                for g in c.foes:
                    if g not in L and not g.hidden and not g.grip and abs(g.x - f.x) < 18 and abs(g.y - f.y) < 11: g.hit(2 if g.x > f.x else -2, 0, 1.2, 22, scrap=False)
        yield
    hole.close(); yield from wait(4)
    for f in L: f.down_ = False; f.grip = None; f.turn = 0; f.wreck(1.6, way=1 if f.x > R.me.x else -1); yield
def a_heavy_(R, r):                                   # tap: the nearest rip, torn wide
    c, me = R.c, R.me; l = me.level; yield from widen(R, r, (10, 13, 17)[l - 1], (24, 30, 38)[l - 1]); L = yield from both(me, Key(WIDE, 9), swallow(R, r)); r.close(); x, y = max(30, min(138, r.x + (32 + 3 * l) * me.f)), r.y + 1
    c.go(rain(R, L, x, y)) if L else None; yield from me.play(Key(DNT, 5, 3)); yield from me.settle(6); R.free = False
def both(me, k, g):                                   # his keys while another script goes on; gives what that one gives back
    h = me.play(k); out_ = None
    while True:
        a = b = True
        try: next(h)
        except StopIteration: a = False
        try: next(g)
        except StopIteration as e: b = False; out_ = e.value if e.value is not None else out_
        if not a and not b: return out_
        yield
def dive(R, r, o, way=None, spin=True):               # light held: into one, out of the other, claws first
    c, me = R.c, R.me; f = me.f; l = me.level; R.free = True; d = (r.x - me.x) * f
    yield from me.play(Key(UPW, 5, -3, 'both')); r.W = r.W0 * 2.2; r.hot = 4; c.dust(me.x, me.y, 8, f); me.clip = (r.x, -f)
    yield from me.play(Key(BOUND, 3, d * .55 + 3, 'line', lift=6)); yield from me.play(Key(BOUND, 4, d * .45 + 26, 'line', lift=8)); me.hidden = True; r.W = r.W0; bigstars(c, r.x, r.y, r.up, l, 7)
    r.close()
    if r is o: o = Rip(c, max(22, min(158, r.x + 50 * f)), r.y, l, -f); way = -f; yield from wait(4)
    yield from wait(4); w = way or (1 if o.x < 88 else -1); me.dir = 'right' if w > 0 else 'left'; o.W = o.W0 * 2.3; o.hot = 5; me.x = o.x - w * 24; me.y = o.y + 1; me.lift = 12; me.trail = []; me.clip = (o.x, w); me.p = P(BOUND, rh=(9, 2, 22), lh=(9, 1, 24)); yield; me.hidden = False
    yield from me.play(Key(P(BOUND, rh=(5, 14, 20), lh=(5, 14, 22), jaw=1), 4, 26, 'line', 'rl', lift=9)); me.clip = None; o.close()
    yield from me.play(Key(DNS, 3, 18, 'line', 'rl', lift=3)); c.thud(me.x + w * 12, me.y, .9); hits(c, me, push=3.6, up=2.2, size=1.1, spin=12, back=8, wreck=True)
    yield from me.play(Key(DNT, 2, 6, 'out', 'rl', lift=0), Key(DNT, 5, 2)); R.free = False; yield from me.settle(6)
def great(R, n, on=None, breath=9):                   # heavy held: the rips run together into one, let go: it bites shut
    c, me = R.c, R.me; l = me.level; L = [r for r in R.R if r.to and not r.gone][:n]; R.free = True; f = me.f; X = me.x + f * (30 + 5 * l + 9 * (l == 3)); g = None
    yield from me.play(Key(P(tilt=-26, rh=(14, 8, 24), lh=(14, 8, 26), rd=(.8, .6, .5), ld=(.8, .6, .5), jaw=.7, mane=1.8, rf=(6, -7, 0), lf=(6, -1, 0), pitch=-10), 8, -2, 'both')); me.tremble = 1
    X = max(34, min(142, next((q.x for q in c.foes if q.sunk and not q.hidden), X))); g = Rip(c, X, me.y - 1, l, f, up=20, H=14, W=3)
    for i, r in enumerate(L):
        x0, u0 = r.x, r.up; keys.stage(i + 1); W1, H1 = ((9, 19), (14, 24), (20, 30))[i]; w0, h0 = g.W, g.H
        for k_ in range(6): k = ((k_ + 1) / 6) ** 2; r.x = lerp(x0, X, k); r.y = lerp(r.y, g.y, k); r.up = lerp(u0, g.up, k); yield
        r.close(); r.op = .05; g.hot = 3; c.jolt = max(c.jolt, 2); bigstars(c, g.x, g.y, g.up, 2 + l, 10 + 4 * i)
        for k_ in range(4): k = (k_ + 1) / 4; g.W = lerp(w0, W1, k); g.H = lerp(h0, H1, k); g.up = g.H + 2; yield
        if on: on(i)
        yield from wait(breath)
    me.tremble = 0; keys.let('heavy'); got = [q for q in c.foes if not q.hidden and abs(q.x - X) < g.W * 1.6 + 8 and abs(q.y - g.y) < 15]
    W1 = g.W; g.hot = 9
    def shut():
        for q in got: q.held_ = True; q.stunned = 20; q.at0 = q.x
        for k_ in range(4):
            g.W = W1 * (1 - ((k_ + 1) / 4) ** 2 * .93)
            for q in got: q.x = lerp(q.at0, X + (q.at0 - X) * .45, (k_ + 1) / 4)
            yield
        c.jolt = 6; c.stop = 2 if l > 1 else 0
        if l == 3: c.flash = 1
        burst_(c, X, g.y + 6, 16, l, f, 1.7, 90 - 24 * f)
        for q in got:
            q.held_ = False; q.hit((2.6 if q.x > X else -2.6) + (l == 3) * f * 1.4, (l == 3) * (q.y - g.y) * .12, 1.5, 30, scrap=False)
            if q.big: c.go(fall_(q, l, f))
            else: halves(c, q, random.choice((-.5, .5)), .9, 7, 'W', 5)
        for i in range(5 + 3 * l): a = i / (5 + 3 * l) * math.tau; wisp(c, X, g.y + 2, g.up, l, math.cos(a) * 2.6, math.sin(a) * 1.8, 20, big=1) if i % 2 else None
        spill(c, X, g.y + 1, 12 + 3 * l, l, 40); g.close()
    c.go(shut()); yield from me.play(Key(P(tilt=16, rh=(-3, 16, 12), lh=(-3, 16, 14), jaw=1, squat=3, mane=2, chest=(0, 2, -2), rf=(6, -9, 0), lf=(6, 0, 0)), 4, 4, 'into', 'rl'), Key(DNT, 9, 1)); yield from me.settle(8); R.free = False
def a_stage(l, *at, x=40, y=66): c = Sky(176, 100); me = Nox(c, x, y, l); R = Rents(c, me); fs = foes_(c, me, *at); return c, me, R, fs
def lone(c, me, x, y, big=False, dir=None): f = Mob(c, x, y, big, dir or ('left' if x > me.x else 'right')); f.way = None; return f     # stands where it is and waits its turn
def come(f, x, sp=1.6): f.way = x if callable(x) else (x, f.y); f.speed = sp
def rent(R, far, i=0, push=1.3, stun=26, **k): me = R.me; yield from (r1, r2, r3)[i](me, lambda: (hits(R.c, me, push=push, stun=stun, dy=16), R.tear(far)), **k)
def knock(me, i=1, push=4.6, **k): yield from (r1, r2, r3)[i](me, lambda: hits(me.c, me, push=push, stun=30, dy=16), **k)
def a_light(l):
    c = Sky(176, 100); me = Nox(c, 40, 66, l); R = Rents(c, me); F = (44, 48, 54)[l - 1]; f, g = walk_in(c, me, 168, 66, sp=1.2, gap=30), lone(c, me, 186, 65); come(g, lambda: ((R.R[0].x if R.R else 96) + 32, 65))
    def s():
        keys.say('his claws tear the day open behind a foe'); yield from me.stand(16); yield from stalk(c, me, 34, 12); keys.tap('light')
        yield from rent(R, F, go=(-3, 6, 0)); keys.tap('light'); keys.say('struck into it, it falls on the next one'); yield from knock(me); yield from me.settle(5); yield from me.stand(17 if l == 1 else 10)
        if l > 1:                                    # one before him, one behind: in here, out there
            h, i_ = walk_in(c, me, -14, 66, sp=1.7, gap=30), lone(c, me, 178, 66); come(i_, lambda: (R.R[0].x + 20, 66), 2); me.dir = 'left'; yield from me.stand(4); yield from stalk(c, me, 34, 12); keys.tap('light'); keys.say('two rips: in at one, out of the other'); yield from rent(R, F - 8, go=(-3, 6, 0)); keys.tap('light'); yield from knock(me); j = lone(c, me, -12, 66); come(j, min(r.x for r in R.R if not r.gone) + 32, 1.9); yield from me.settle(5); yield from me.stand(14)
        for r in R.R[:-1] if l == 1 else []: r.close()
        L = [r for r in R.R if r.to and not r.gone]; far = max(L, key=lambda r: r.x); o = min(L, key=lambda r: r.x); me.dir = 'right' if far.x > me.x else 'left'; 
        if l == 1: come(walk_in(c, me, 184, 66, sp=1.6, gap=28), far.x + 20)
        yield from me.stand(8 if l == 1 else 1); keys.press('light'); keys.stick(me.f, 0); keys.say(('held: he leaps in, and out behind it', 'held: in at one himself, out at the other', 'held: in at one himself, out at the other')[l - 1]); yield from dive(R, far, o, None if l == 1 else 1); keys.let('light'); keys.stick()
        if l == 3:                                   # 3: and the rip he came out of is torn again under the last one
            m = walk_in(c, me, 184, 66, sp=2.0, gap=30); me.dir = 'right'; yield from stalk(c, me, 36, 8); keys.tap('light'); yield from r3(me, lambda: hits(c, me, push=2, up=4.5, spin=14, wreck=True), n=(4, 2, 0)); yield from down_(me, lambda: c.thud(me.x + 26 * me.f, me.y, 1.2), n=(3, 2, 3))
        [r.close() for r in R.R]; yield from me.settle(4); yield from home(c, me, 40, 66, 14)
    return c.film(s(), n=210)
def a_heavy(l):
    c = Sky(176, 100); me = Nox(c, 34, 66, l); R = Rents(c, me); fs = [walk_in(c, me, *q, sp=1.6, gap=30 + 13 * i) for i, q in enumerate(((160, 62), (178, 72), (196, 64))[:max(2, l)])]
    def s():
        keys.say('light first: a rip hangs before him'); yield from me.stand(18); yield from stalk(c, me, 34, 8); keys.tap('light'); yield from rent(R, 46, push=.8, stun=30, go=(-3, 5, 0)); yield from me.settle(4)
        yield from me.stand(3); keys.tap('heavy'); keys.say('heavy: he pulls it wide, it takes the group'); yield from a_heavy_(R, R.ahead_()); yield from me.stand(26 - 4 * l)
        gs = [walk_in(c, me, x, y, sp=2.0, gap=33 + 14 * j) for j, (x, y) in enumerate(((200, 62), (216, 72), (232, 64))[:max(2, l)])]; keys.say(('light again: one more rip', 'each light, one more rip: two hang', 'each light, one more rip: three hang')[l - 1])
        yield from me.go(30 - me.x, 0, run=True, speed=4.4); me.dir = 'right'
        for i in range(l): keys.tap('light'); yield from rent(R, ((44,), (38, 66), (34, 66, 98))[l - 1][i], (0, 1, 0)[i], .3, 18, go=(-3, 5, -2), n=(5, 2, 1) if l < 3 else (4, 2, 0))
        yield from me.settle(3); keys.press('heavy', l); keys.say('held: the rips run into one. let go: it shuts'); yield from great(R, l, breath=(10, 4, 2)[l - 1]); [r.close() for r in R.R]
        yield from home(c, me, 34, 66, 14)
    return c.film(s(), n=210)
def a_big(l):
    c = Sky(176, 100); me = Nox(c, 40, 66, l); R = Rents(c, me); b = walk_in(c, me, 176, 66, True, .9)
    def s():
        keys.say('a big one can not fall through'); yield from me.stand(18); yield from stalk(c, me, 34, 20); keys.tap('light'); yield from rent(R, 46, push=1.2, go=(-3, 5, 0)); keys.tap('light')
        yield from knock(me, push=7, go=(-3, 6, 0)); yield from me.settle(4); keys.say('but it sinks in to the hip, and hangs there'); w = walk_in(c, me, -30, 68, sp=1.7, gap=26); yield from me.stand(12)
        for i in (0, 1): keys.tap('light'); yield from knock(me, i, 1, go=(-2, 4, -2))
        yield from me.settle(3); me.dir = 'left'; keys.say('a second rip, for whoever comes from behind'); yield from stalk(c, me, 34, 8); keys.tap('light'); yield from rent(R, 40, go=(-3, 5, 0)); keys.tap('light'); yield from r3(me, lambda: hits(c, me, push=2, up=3, spin=12, wreck=True)); yield from me.settle(4); me.dir = 'right'
        keys.press('heavy', 2); keys.say('held: both rips run into one, and shut on it'); yield from great(R, 2, breath=2); yield from me.stand(8); yield from home(c, me, 40, 66, 14)
    return c.film(s(), n=210)
def a_fight(l):
    c = Sky(176, 100); me = Nox(c, 34, 64, l); R = Rents(c, me); f, g = walk_in(c, me, 146, 64, sp=1.8, gap=30), lone(c, me, 176, 62); come(g, lambda: ((R.R[0].x if R.R else 96) + 32, 62), 2)
    def s():
        keys.say('strike, and the day tears behind them'); yield from me.stand(2); yield from stalk(c, me, 34, 10); keys.tap('light'); yield from rent(R, 52, go=(-3, 6, 0)); keys.tap('light'); yield from knock(me); yield from me.settle(4)
        b = walk_in(c, me, 214, 66, True, 2.0); g1, g2 = walk_in(c, me, 206, 58, sp=2.4, gap=48), walk_in(c, me, 224, 73, sp=2.4, gap=66); h = walk_in(c, me, -12, 64, sp=2.4, gap=28); me.dir = 'left'; yield from me.stand(2); keys.tap('light'); keys.say('in at one, he comes out of the other'); yield from r3(me, lambda: (hits(c, me, push=1.5, up=3, wreck=True), R.tear(36)))
        L = [r for r in R.R if r.to and not r.gone]; far, o = max(L, key=lambda r: r.x), min(L, key=lambda r: r.x); j = lone(c, me, -8, 64); come(j, o.x + 38, 3); keys.stick(1, 0); keys.press('light'); me.dir = 'right'; yield from dive(R, far, o, 1); keys.let('light'); keys.stick()
        yield from me.go(30 - me.x, 0, run=True, speed=4.4) if me.x > 58 else me.stand(1); me.dir = 'right'
        for _ in range(8):
            if b.x < me.x + 56: break
            yield
        yield from b.lunge_(me.x + 26); keys.say('the big one lands a blow'); c.go(me.struck(-1, 8)); yield from wait(7); come(b, me.x + 50); b.held_ = False
        keys.say('three lights: three rips hang')
        for i, x_ in enumerate((34, 60, 86)): keys.tap('light'); yield from rent(R, x_, (0, 1, 0)[i], .35, 18, n=(4, 2, 0), go=(-3, 5, -2))
        yield from me.settle(3); keys.press('heavy', 3); keys.say('held: one great one. let go, and it shuts'); yield from great(R, 3, breath=1); [r.close() for r in R.R]
        yield from home(c, me, 34, 64, 14)
    return c.film(s(), n=230)
# ---- b. nightfall: the grass goes dark, in it nobody sees him
def fang(dx, dy, h, tipx, tipy, w, l, x, y, t, side=1):   # one great talon out of the ground: foot 0,0; bent over (dx up h) to its tip
    ins = {}; n = round(h * 2.2) + 6
    for i in range(n + 1):
        u = i / n; bx = 2 * u * (1 - u) * dx + u * u * tipx; by = -(2 * u * (1 - u) * h + u * u * tipy); r = w * (1 - u) ** .75 + .3; R_ = math.ceil(r)
        for a in range(-R_, R_ + 1):
            for b in range(-R_, R_ + 1):
                if math.hypot(a, b) <= max(.7, r) and by + b <= 1: ins[round(bx + a), round(by + b)] = u
    px = {q: 'W' if u > .86 else sky(q[0] + x, q[1] + y, t, l, 5) for q, u in ins.items()}
    for q in ins:
        if (q[0] - side, q[1]) not in ins and ins[q] <= .86: px[q] = RIM[l][noise2(*q, 3) > .6] if l > 1 else 'pi'[ins[q] > .5]
    return ink(px)
class Dark:
    """the night on the grass: blots that run together. who stands in it strikes at nothing; he is only eyes and claws there"""
    TINT = {'o': 'u', 'u': 'w', 's': 'u', 'e': 'u', 'y': 'b', 'W': 'y', 'r': 'w', 'b': 'n'}
    def __init__(s, c, me): s.c, s.me, s.B = c, me, []; s.seed = random.randrange(90); s.g = 1.0; c.each.insert(0, s.draw)
    def add(s, x, y, r): s.B.append([x, y, r * .3, r])
    def smear(s, far=26): m = s.me; l = m.level; [s.add(m.x + m.f * far + a, m.y + b, r_ * (.8 + .16 * l)) for a, b, r_ in ((0, 0, 17), (-13 * m.f, 3, 12), (12 * m.f, -3, 12))]; [wisp(s.c, m.x + m.f * far + random.uniform(-14, 14), m.y + random.uniform(-3, 5), 3, l, vu=.6, big=i % 2) for i in range(2 + l)]
    def at(s, x, y): return any(math.hypot(x - b[0], (y - b[1]) * 2.1) < b[2] * 1.02 for b in s.B)
    def box(s): return (min(b[0] - b[2] for b in s.B), max(b[0] + b[2] for b in s.B), min(b[1] - b[2] / 2.1 for b in s.B), max(b[1] + b[2] / 2.1 for b in s.B)) if s.B else (0, 0, 0, 0)
    def draw(s, sc, t):
        me = s.me; me.dark = max(0, min(1, me.dark + (.25 if s.B and s.at(me.x, me.y) else -.2)))
        for b in s.B: b[2] += (b[3] - b[2]) * .3
        s.B = [b for b in s.B if b[2] > 1.5]
        for f in s.c.foes:
            on = s.B and not f.hidden and f.lift < 14 and s.at(f.x, f.y); f.tint = Dark.TINT if on else None
            if on and f.stunned <= 0 and not f.held_: f.blind = max(f.blind, 6)
        if not s.B: return
        x0, x1, y0, y1 = s.box(); l = me.level; ins = set()
        for x in range(max(0, round(x0) - 4), min(176, round(x1) + 5)):
            for y in range(round(y0) - 3, round(y1) + 4):
                q = min(math.hypot(x - b[0], (y - b[1]) * 2.1) / b[2] for b in s.B) + (soft(x, y, s.seed) - .5) * .5 + (soft(x + t // 7, y, 3) - .5) * .12
                if q < 1: ins.add((x, y))
        px = {q: sky(q[0], q[1], t, l) if l < 3 else 'k' if soft(q[0] * .3, q[1] * .7 + t * .03, 8) > .74 or any((q[0] + a * 2, q[1] + b) not in ins for a, b in N4) else 'n' for q in ins}
        for (x, y), v in rimmed(ins, l, t, s.seed, tear=.3).items(): px[x, y] = 'g' if v == 'k' else v
        sc.flat(Cell({(x, y): v for (x, y), v in px.items()}, True), 0, 0)
        if t % (6, 4, 2)[l - 1] == 0 and ins: x, y = random.choice(sorted(ins)); wisp(s.c, x, y, 1, l, vu=(.25, .3, .6)[l - 1], n=20, big=l == 3 and t % 4 == 0)
    def inside(s): return [f for f in s.c.foes if not f.hidden and s.at(f.x, f.y)]
def fist(D, on=None, keep=False):                     # heavy: round the whole edge of the dark talons stand up, lean in and close like a hand
    c, me = D.c, D.me; l = me.level; x0, x1, y0, y1 = D.box(); cx, cy, rx, ry = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2; n = (5, 7, 9)[l - 1]; H = (19, 28, 40)[l - 1]; c.jolt = 3
    for i in range(n):
        a = (i + .5) / n * math.tau; bx, by = cx + math.cos(a) * rx * .92, cy + math.sin(a) * ry * .95; h = H * (.8 + .35 * noise2(i, 4, 2)) * (.72 if math.sin(a) > .3 else 1)
        if abs(bx - me.x) < 11 and by > me.y - 2: continue
        c.dust(bx, by, 5, 1 if bx > cx else -1)
        def d(sc, k, t, bx=bx, by=by, h=h, i=i):
            up = 1 - (1 - min(1, (k + 1) / 5)) ** 3; shut = max(0, min(1, (k - 8) / 3)) ** 2; end = max(0, (k - 14) / 8); g = h * up * (1 - end); w = (cx - bx); out = -.22 * w * (1 - shut); tx = lerp(out, w * .8, shut); ty = lerp(g, g * .42, shut)
            if g < 3: return
            sc.put(Cell(fang(out * 1.3 * (1 - shut) + w * .1 * shut, 0, g * (.62 + .5 * shut), tx, ty, (1.9, 2.5, 3.3)[l - 1] * (1 - end * .5), l, bx, by - 0, t, 1 if w < 0 else -1), True), bx, by, shadow=False, z=.2)
        act_(c, 22, d, i % 3)
    yield from wait(11)
    for f in D.inside():
        f.blind = 0; f.held_ = False; f.hit((cx - f.x) * .06, 0, 2.6, 28, 10, scrap=False); burst_(c, f.x, f.y + 3, f.high, l, 1 if f.x > cx else -1, .6); c.burst('steel', f.x, f.y + 1, f.high, 4, 2, lift=2.4, shape='shard', rest=16, streak=0, life=20)
        if not f.big: f.hp -= 4; f.wreck(1.5)
    c.jolt = 5; c.thud(cx, cy, 1.0)
    if on: on()
    if not keep:
        for k in range(12):
            for b in D.B: b[3] = b[2] = b[2] * .8
            yield
        D.B = []
LOWR = P(tilt=20, squat=6, chest=(0, 1, -6), rh=(9, 10, 2), lh=(9, 12, 2), jaw=.5, pitch=2, rf=(5, -10, 0), lf=(5, -3, 0), tail=(6, 0), mane=1.6)
ARMS = P(tilt=-12, squat=2, rh=(16, 10, 12), lh=(16, 10, 14), rd=(.7, .7, .2), ld=(.7, .7, .2), jaw=.7, mane=2, rf=(6, -8, 0), lf=(6, 0, 0), pitch=-4)
def b_tap(D):
    me = D.me; yield from me.play(Key(UPT, 7, -16, 'both')); D.c.go(fist(D)); yield from me.play(Key(DNS, 2, 1, 'line'), Key(DNT, 3), Key(LOWR, 9)); yield from me.settle(5)
def drag(D, dx, on=None):                             # light held: he runs, the dark runs behind him
    c, me = D.c, D.me; x0 = me.x; hit_ = set(); n = 0
    for _ in me.go(dx, 0, run=True, speed=3.2, hold=dict(jaw=.8)):
        n += 1
        if n % 4 == 0: D.add(me.x - 4 * me.f, me.y + 1, (9, 11, 14)[me.level - 1])
        for f in ahead(c, 18 + me.long * .6, 13):
            if id(f) not in hit_: hit_.add(id(f)); f.hit(1.0 * me.f, 0, 0, 12, scrap=False); burst_(c, f.x, f.y + 3, f.high, me.level, me.f, .8); f.blind = 20
        yield
    me.lift = 0
def roll_up(D, n, breath=8):                          # heavy held: it rolls up into his arms and brings along who stands in it; let go: all of it in one blow
    c, me = D.c, D.me; l = me.level; yield from me.play(Key(ARMS, 6, -2, 'both')); me.tremble = 1; X = me.x + me.f * (30 + 5 * l); B0 = [list(b) for b in D.B]; got = [f for f in D.inside()]
    for f in got: f.held_ = True; f.stunned = 60; f.at0 = (f.x, f.y)
    for i in range(n):
        keys.stage(i + 1); m0 = me.more; k0, k1 = i / n, (i + 1) / n
        for q in range(9):
            k = lerp(k0, k1, ((q + 1) / 9) ** 1.4)
            for b, o in zip(D.B, B0): b[0] = lerp(o[0], me.x + 8 * me.f, k); b[2] = b[3] = o[2] * (1 - k * .82)
            for j, f in enumerate(got):
                if not f.big: f.x = lerp(f.at0[0], X + (j - (len(got) - 1) / 2) * 17, k); f.y = lerp(f.at0[1], me.y + (j % 2) * 7 - 3, k); f.lean = .25 * math.sin(c.t * .8 + j)
                else: f.x = lerp(f.at0[0], me.x + me.f * 34, k * .5)
            me.more = m0 + (q + 1) / 9 * 5; wisp(c, me.x + me.f * random.uniform(14, 34), me.y + 2, random.uniform(2, 8), l, -me.f * 1.6, .5, 12, big=q % 3 == 0) if q % 2 else None; yield
        c.jolt = 2; yield from wait(breath)
    D.B = []; me.tremble = 0; keys.let('heavy'); me.sw = 1.15
    def on():
        for f in got: f.held_ = False
        hits(c, me, push=5, up=2.8, size=1.5, spin=14, wreck=True, dy=18, stun=30, reach=52 + 5 * l); c.thud(me.x + 24 * me.f, me.y, 1.4); c.stop = 2 if l > 1 else 0; spill(c, me.x + 34 * me.f, me.y + 1, 12 + 3 * l, l, 34)
        if l == 3: c.flash = 1
    yield from down_(me, on, n=(3, 2, 8), go=(0, 9, 2))
    for i in range(6): wisp(c, me.x + me.f * (18 + 4 * i), me.y + 2, 6, l, me.f, .8, 20, big=1)
    me.more = 0; me.sw = 1; yield from me.settle(7)
def b_stage(l, *at, x=40, y=66): c = Sky(176, 100); me = Nox(c, x, y, l); D = Dark(c, me); return c, me, D, foes_(c, me, *at)
def rake_dark(D, i, far=28, push=1.2, **k): me = D.me; yield from (r1, r2, r3)[i](me, lambda: (hits(D.c, me, push=push, stun=18), D.smear(far)), go=(-3, 9, 1), **k)
def b_light(l):
    c, me, D, fs = b_stage(l, (172, 62), (196, 72))
    def s():
        keys.say('every rake smears night over the grass'); yield from me.stand(4); yield from stalk(c, me, 34, speed=1.6); keys.tap('light'); yield from rake_dark(D, 0); keys.tap('light'); yield from rake_dark(D, 1, 30); keys.tap('light'); yield from rake_dark(D, 0, 30) if l > 1 else me.settle(3); yield from me.settle(4)
        a, o = sorted((f for f in fs if not f.hidden), key=lambda f: abs(f.x - me.x)); keys.say('in it they can not see him, and hit nothing'); x0, y0 = me.x, me.y; D.add(x0 + 4, y0, 15); D.add(x0 + 14, y0 - 11, 15); D.add(x0 + 34, y0 - 11, 14); a.blind = o.blind = 0; o.held_ = True; o.way = None; o.y = max(o.y, 70)
        keys.stick(0, -1); d = max(x0 + 46, a.x + 30) - me.x; c.go(after(5, a.lunge_(x0 + 8))); yield from me.go(d * .35, -15, speed=3.0, hold=dict(squat=3, jaw=0), turn=False); keys.stick(1, 0); D.add(x0 + d * .8, y0 - 5, 15); yield from me.go(d * .65, 5, speed=2.6, hold=dict(squat=3, jaw=0), turn=False); keys.stick(); me.dir = 'left'; yield from me.play(Key(LOWR, 4)); yield from me.play(Key(LOWR, 7 if l < 2 else 3)); keys.tap('light'); keys.say('he strikes from out of the dark')
        yield from r3(me, lambda: hits(c, me, push=2.6, up=3, spin=12, wreck=True, dy=18), go=(-2, max(4, me.x - a.x - 24 - me.long * .5), 0)); yield from me.settle(4); o.held_ = False
        keys.press('light'); far = 116 if me.x < 88 else -96; me.dir = 'right' if far > 0 else 'left'; far = (150 if far > 0 else 26) - me.x; keys.stick(me.f, 0); keys.say('held: he runs, and drags the dark behind him'); walk_in(c, me, 184 if far > 0 else -8, 64, sp=1.2); yield from drag(D, far); keys.stick(-me.f, 0); me.dir = 'left' if me.f > 0 else 'right'; yield from drag(D, 40 * me.f); keys.let('light'); keys.stick(); yield from me.settle(5)
        keys.say('the dark fades by itself after a while')
        for b in D.B: b[3] = 0
        n = sorted((f for f in c.foes if not f.hidden and 8 < f.x < 168), key=lambda f: abs(f.x - me.x))
        if n:
            me.dir = 'right' if n[0].x > me.x else 'left'; keys.tap('light'); yield from r3(me, lambda: hits(c, me, push=2.6, up=3, spin=12, wreck=True, dy=18, reach=30 + me.long), go=(-2, max(4, min(26, abs(n[0].x - me.x) - 24)), 0)); yield from me.settle(4)
        yield from home(c, me, 40, 66, 14)
    return c.film(s(), n=210)
def b_heavy(l):
    c, me, D, fs = b_stage(l, (170, 62), (190, 74), *(((208, 64),) if l > 1 else ()))
    def s():
        keys.say('light, light: the night lies under them'); yield from me.stand(3); yield from stalk(c, me, 34, speed=1.6); keys.tap('light'); yield from rake_dark(D, 0, 32); keys.tap('light'); yield from rake_dark(D, 1, 36); yield from me.settle(4)
        yield from me.stand(3); keys.tap('heavy'); keys.say('heavy: claws close in from its whole edge'); yield from b_tap(D)
        for q in ((-12, 62), (-26, 74), (-42, 64))[:max(2, l)]: walk_in(c, me, *q, sp=1.4)
        keys.say('more night, more to hold them'); yield from me.go(108 - me.x, 0, run=True, speed=4.6) if me.x < 100 else me.stand(1); me.dir = 'left'; yield from me.stand(2)
        for i in range(2): keys.tap('light'); yield from rake_dark(D, (0, 1, 0)[i], 30 + 5 * i, .8, n=(5, 2, 3))
        yield from me.settle(3); keys.press('heavy', l); keys.say('held: it rolls up into his arms, and them too'); yield from roll_up(D, l, (10, 4, 2)[l - 1]); yield from home(c, me, 40, 66, 14)
    return c.film(s(), n=(195, 208, 210)[l - 1])
def b_big(l):
    c, me, D, fs = b_stage(l, (176, 66, True)); b = fs[0]
    def s():
        keys.say('night under a big one: it goes blind'); yield from me.stand(3); yield from stalk(c, me, 36, 60, .8)
        for i in (0, 1): keys.tap('light'); yield from rake_dark(D, i, 34, 1)
        yield from me.settle(3); keys.stick(1, 0); keys.say('it strikes at nothing. he walks round it'); b.blind = 200; me.y += 0; yield from me.go(22, 16, speed=2.2); yield from me.go(min(152, b.x + 32) - me.x, -14, speed=2.2); keys.stick(); me.dir = 'left'
        for g in (r1, r2): keys.tap('light'); yield from g(me, lambda: (hits(c, me, push=1, stun=16, dy=18)), go=(-2, 5, -2))
        yield from me.settle(4); D.smear(22); keys.tap('heavy'); keys.say('heavy: the dark closes on it, from all sides'); yield from b_tap(D); b.blind = 0; c.go(fall_(b, l, me.f)); yield from me.stand(20); yield from home(c, me, 40, 66, 14)
    return c.film(s(), n=210)
def b_fight(l):
    c, me, D, fs = b_stage(l, (174, 58), (194, 70), x=34, y=64)
    def s():
        keys.say('he brings the night with him'); yield from me.stand(3); yield from stalk(c, me, 34, speed=2.2); keys.tap('light'); yield from rake_dark(D, 0, 32); keys.tap('light'); yield from rake_dark(D, 1, 34); yield from me.settle(2)
        b = walk_in(c, me, 188, 62, True, 1.4); w = walk_in(c, me, -10, 72, sp=1.5); keys.tap('heavy'); keys.say('heavy: it closes like a hand'); yield from b_tap(D)
        yield from me.struck(-1, 8); keys.stick(0, 1); yield from me.go(0, 12, speed=2); keys.press('light'); keys.stick(-1, 0); keys.say('light held: dark, wherever he runs'); me.dir = 'left'; yield from drag(D, 34 - me.x); keys.stick(1, 0); me.dir = 'right'; yield from drag(D, 34); keys.let('light'); keys.stick(); yield from me.settle(3); walk_in(c, me, 186, 74, sp=1.6)
        keys.say('blind, they are his'); keys.tap('light'); yield from rake_dark(D, 1, 32); yield from me.settle(2)
        keys.press('heavy', 3); keys.say('held: all of the night, in his two arms'); yield from roll_up(D, 3, 0); yield from home(c, me, 34, 64, 14)
    return c.film(s(), n=230)
# ---- c. longer than day: the night runs down his claws
STEP = (8, 8, 7)
FAR = P(lh=(8, 15, 17), ld=(.12, 1, .08), rh=(10, 11, 8), rd=(.1, 1, .02), tilt=-6, squat=1, mane=1.4)     # long, he bears them before him, off the grass
def longer(me, n=1):                                  # a hit: the night runs on, past the end of the claws
    c = me.c; t = min(STEP[me.level - 1] * me.level, me.more + STEP[me.level - 1] * n); m0 = me.more
    if t == m0: return
    me.rest = FAR
    def g():
        for i in range(6): me.more = lerp(m0, t, 1 - (1 - (i + 1) / 6) ** 2); yield
        for h in 'rl': a, b = me.tips(h); spark4(c, me.x + a, me.y + 2, max(1, -b + me.lift), 0, .1, 14, big=2) if me.level > 1 else drop(c, me.x + a, me.y + 1, max(1, -b + me.lift), 1)
    c.go(g())
def shorten(me):                                      # spent: the length tears off and flies on
    c, l = me.c, me.level
    for h in 'rl':
        a0, a1 = me.at(h + 'h'), me.tips(h)
        for i in range(2 + l): k = .35 + .65 * i / (2 + l); wisp(c, me.x + lerp(a0[0], a1[0], k), me.y + 1, max(1, -lerp(a0[1], a1[1], k) + me.lift), l, me.f * random.uniform(.4, 1.6), random.uniform(.2, .9), 18, big=1)
    me.more = 0; me.rest = HOLD[l]
TW = P(tilt=6, twist=-52, squat=5, chest=(0, -4, -4), rh=(13, -9, 9), lh=(8, 11, 4), jaw=.4, rf=(6, -9, 0), lf=(6, 2, 0), tail=(4, -5), mane=1.8)
TM = P(tilt=10, twist=0, squat=4, chest=(0, 0, -3), rh=(15, 9, 10), lh=(9, 2, 4), jaw=1, rf=(6, -9, 0), lf=(6, 3, 0), tail=(5, 0), mane=1.8)
TS = P(tilt=12, twist=36, squat=4, chest=(0, 3, -3), rh=(2, 18, 9), lh=(10, 0, 5), jaw=1, rf=(6, -9, 0), lf=(6, 4, 0), tail=(6, 4), mane=1.8)
TE = P(tilt=14, twist=52, squat=5, chest=(0, 3, -4), rh=(-10, 11, 7), lh=(11, -3, 6), jaw=1, rf=(6, -9, 0), lf=(6, 4, 0), tail=(6, 6), mane=1.8)
def arc_(c, me, R):                                   # the long sweep's own smear: a flat crescent round him, near side first, torn at its old end
    l, f, X, Y = me.level, me.f, me.x + 4 * me.f, me.y; se = random.randrange(90); HEAD = (62, 8, -34, -58, -66, -70, -72); TAIL = (128, 118, 92, 48, 6, -30, -56)
    def d(sc, k, t):
        ins, hot = {}, set(); h, tl = HEAD[k], TAIL[k]; n = round(R * 2.6)
        for i in range(n + 1):
            g = i / n; a = math.radians(lerp(tl, h, g)); w = R * .62 * math.sin(min(1, g * 1.05) * math.pi * .62) * (1 - k * .09); o = R * (1 + (soft(i * .5, 0, se) - .5) * .06 * l); m = o - w; e = m
            while e < o:
                u = (e - m) / max(1, w)
                if not (g < .5 and noise2(int(u * 6), 2, se) * .5 > g): q = (round(math.cos(a) * e * f), round(math.sin(a) * e * .4)); ins[q] = a > 0; hot.add(q) if o - e < 2.6 and k < 4 and g > .25 else 0
                e += .6
        X_, Y_ = round(X), round(Y); px = {q: ('W' if l > 1 else 'e') if q in hot else sky(q[0] + X_, q[1] + Y_ - 7, t, l) for q in ins}; px.update(rimmed(set(ins), l, t, se)); px = ink(px)
        sc.put(Cell({q: v for q, v in px.items() if q[1] >= 1}, True), X, Y, lift=7, shadow=False, z=9); sc.put(Cell({q: v for q, v in px.items() if q[1] < 1}, True), X, Y, lift=7, shadow=False, z=-9)
        sc.flat(Cell({(x, y): 'g' for (x, y) in ins if (x + y) % 2}), X, Y)
    act_(c, 7, d)
def scythe(me, wreck=True):                           # heavy: one sweep with all the length there is
    c, l = me.c, me.level; full = me.more; yield from me.play(Key(TW, 8, -4, 'both')); me.tremble = 1; yield from me.play(Key(TW, 2)); me.tremble = 0; me.sw = 1.05
    R = 26 + me.long + me.more; arc_(c, me, R); yield from me.play(Key(TM, 1, 4, 'line')); yield from me.play(Key(TS, 1, 4, 'line')); n = hits(c, me, push=4.5, up=2.4, size=.9, spin=14, back=6, dy=17, wreck=wreck); c.jolt = 4 if full else 0; c.stop = 2 if len(n) > 1 and l > 1 else 0
    [spill(c, me.x + me.f * (R - 10 - 11 * i), me.y + 7 - 3 * i, 5 + l, l, 34) for i in range(1 + l)]
    yield from me.play(Key(TE, 3, 2, 'out')); shorten(me) if full else None; me.sw = 1; yield from me.play(Key(TE, 6, 1)); yield from me.settle(5)
SB = P(tilt=10, twist=-30, squat=4, chest=(0, -3, -3), rh=(8, -6, 14), lh=(7, 12, 9), rd=(0, 1, .02), ld=(0, 1, -.1), jaw=.3, rf=(5, -9, 0), lf=(5, 1, 0), tail=(3, 0))
SR = P(tilt=14, twist=34, squat=3, chest=(0, 4, -3), rh=(3, 20, 11), lh=(8, 1, 8), rd=(0, 1, 0), ld=(0, 1, -.1), jaw=1, rf=(5, -11, 0), lf=(5, 4, 0), tail=(6, 0))
SL = P(tilt=14, twist=-30, squat=3, chest=(0, 4, -3), lh=(3, 20, 11), rh=(8, 0, 9), rd=(0, 1, -.1), ld=(0, 1, 0), jaw=1, rf=(5, 3, 0), lf=(5, -11, 0), tail=(6, 0))
def lance(c, me, h):                                  # a stab's own smear: long thorns of night that run past the tips and thin out from behind
    l = me.level; X, Y, u = me.world(h + 'h'); L = (me.long + me.more) * 1.25 + 4; f = me.f; se = random.randrange(90)
    def d(sc, k, t):
        ins = {}; tail = (k / 5) ** 1.2 * L
        for j, o in enumerate((-3.4, 0, 3.4)):
            M = L * (.82, 1, .74)[j]
            for i in range(round(tail), round(M)): w = (1.1 + .5 * l) * math.sin(min(1, (i - tail + 2) / 7) * 1.57) * (1 - i / M) ** .5; [ins.__setitem__((i * f, round(o + b)), i / M) for b in range(-round(w), round(w) + 1)]
        px = {q: ('W' if v > .7 and k < 2 else sky(q[0] + X, q[1] + Y - u, t, l)) for q, v in ins.items()}; px.update(rimmed(set(ins), l, t, se)); sc.put(Cell(ink(px), True), X, Y, lift=u, shadow=False, z=.7) if px else None
    act_(c, 5, d)
def stabs(me, n, step=8):                             # light held: stab on stab, straight through the whole row
    c = me.c
    for i in range(n):
        yield from me.play(Key(SB if i % 2 == 0 else P(SB, twist=26, rh=SB.lh, lh=SB.rh), 4, -1, 'both')); yield from me.play(Key(SR if i % 2 == 0 else SL, 2, step + 3, 'line')); lance(c, me, 'rl'[i % 2]); R = 26 + (me.long + me.more) * 1.25
        hits(c, me, reach=R, push=1.3, size=.9, stun=16, dy=8, wreck=False); c.dust(me.x - 9 * me.f, me.y, 5, me.f); yield from me.play(Key(SR if i % 2 == 0 else SL, 3, 1))
class Bars:                                           # what broke off: black claws that stand round them
    def __init__(s, c, x, y, r, l, k): s.c, s.x, s.y, s.r, s.l, s.t0, s.end = c, x, y, r, l, c.t, None; s.n = 5 + 2 * l; s.h = 13 + 5 * l + 3 * k; c.each.append(s.draw); c.jolt = 4
    def draw(s, sc, t):
        k = t - s.t0; e = 0 if s.end is None else (t - s.end) / 11
        if e >= 1: s.c.dead_.append(s.draw); return
        for i in range(s.n):
            a = (i + .5) / s.n * math.tau; g = s.h * (.75 + .5 * noise2(i, 7, 3)) * (1 - (1 - min(1, max(0, k - i % 3 + 1) / 4)) ** 3); bx, by = s.x + math.cos(a) * s.r, s.y + math.sin(a) * s.r * .42; w = 1 if bx < s.x else -1; g *= .78 if math.sin(a) > .4 else 1
            if g < 3: continue
            lean = w * g * .14 - w * e * e * 16; g *= 1 - e * .7
            sc.flat(Cell({(q, p): 'n' if s.l < 3 else 'k' for q in range(-4, 5) for p in range(-1, 2) if abs(q) + abs(p) * 2 < 4 + noise2(q, i) * 2}), bx, by + 1); sc.put(Cell(fang(-lean * .5, 0, g * .55, lean, g, 1.3 + .55 * s.l, s.l, bx, by, t, 1 if w > 0 else -1), True), bx, by, shadow=False, z=.1)
            if k == i % 3 + 1: s.c.burst('dirt', bx, by, 1, 4, 1.4, lift=1.8, shape='chip', rest=20, glow=False)
    def fall(s): s.end = s.c.t; [wisp(s.c, s.x + math.cos(i) * s.r, s.y + math.sin(i) * s.r * .4 + 1, 8, s.l, math.cos(i) * 1.5, .9, 20, big=1) for i in range(4 + 2 * s.l)]
def cage(me, n, breath=6):                            # heavy held: into the ground, they come up round the group and break off; let go: he goes in
    c, l = me.c, me.level; keys.press('heavy', n); yield from me.play(Key(UPT, 6, -3, 'both')); me.tremble = 1
    for i in range(n): keys.stage(i + 1); me.more = max(me.more, STEP[l - 1] * (i + 1)); [spark4(c, me.x + me.tips(h)[0], me.y + 2, -me.tips(h)[1], 0, .2, 12, big=2) for h in 'rl'] if l > 1 else None; yield from wait(breath)
    me.tremble = 0; X = me.x + me.f * (42 + 4 * l); r = 17 + 5 * n
    yield from me.play(Key(DNS, 2, 4, 'line', 'rl')); yield from me.play(Key(DNT, 2, 1, 'out', 'rl')); c.thud(me.x + 24 * me.f, me.y, 1.0); me.more = 0; me.rest = HOLD[l]; B = Bars(c, X, me.y, r, l, n); got = [f for f in c.foes if not f.hidden and math.hypot(f.x - X, (f.y - me.y) * 2.2) < r + 5]
    for f in got: f.held_ = True; f.x = max(X - r + 9, min(X + r - 9, f.x)); f.still_ = 70; f.stunned = 0; f.flash = 2
    yield from me.play(Key(DNT, 9 + breath)); keys.let('heavy'); keys.say('let go: he goes in after them'); c.dust(me.x, me.y, 8, me.f); d = (X - me.x) * me.f
    yield from me.play(Key(LOWR, 3, -2, 'both')); yield from me.play(Key(BOUND, 3, d * .4, 'line', lift=10)); yield from me.play(Key(P(BOUND, rh=(10, 6, 24), lh=(10, 6, 26), jaw=1), 2, d * .22, 'line', lift=9)); yield from me.play(Key(DNS, 2, d * .1, 'line', 'rl', lift=3))
    for f in got: f.still_ = 0; f.held_ = False
    n_ = hits(c, me, reach=r + 22, back=20, push=4, up=2.6, spin=12, size=1.3, dy=16, wreck=True); B.fall(); c.thud(me.x + 14 * me.f, me.y, 1.2); c.stop = 2 if l > 1 else 0
    if l == 3: c.flash = 1
    yield from me.play(Key(DNT, 2, 1, 'out', 'rl', lift=0), Key(DNT, 5)); yield from me.settle(5)
def nailed(c, f, l, side, n=110):                     # its own shadow, drawn out long, and one claw through it: it pulls and can not go
    t0 = c.t; L = 26; f.still_ = n; X, Y = f.x, f.y
    def d(sc, k, t):
        g = min(1, k / 5) * (1 if k < n - 10 else (n - k) / 10); px = {}
        for u in range(round(L * g) + 9):
            w = 5.5 - 2.2 * (u / L) + (1.6 if 17 < u < 25 else 0)
            for v in range(-6, 7):
                if abs(v) < w * .62 + noise2(u, v, 5) * .8: px[side * (u - 4), v + 1 + u // 5] = 'n' if noise2(u, v, 7) > .12 else 'g'
        sc.flat(Cell(px), X, Y); h = 19 * min(1, k / 3) * (1 if k < n - 10 else (n - k) / 10); by = Y + 5
        if h > 3: sc.put(Cell(fang(side * 5, 0, h * .6, side * 9, h, 2.6, l, X + side * 17, by, t, -side), True), X + side * 17, by, shadow=False, z=1)
        if k % 16 == 8: c.dust(X, Y + 1, 5, -side)
    act_(c, n, d)
def c_stage(l, *at, x=40, y=66): c = Sky(176, 100); me = Nox(c, x, y, l); return c, me, foes_(c, me, *at)
def rk(me, i, push=2, **k):
    def on():
        if hits(me.c, me, push=push, stun=20, dy=15): longer(me)
    yield from (r1, r2, r3)[i](me, on, go=(-3, 8, 0), **k)
def c_light(l):
    c = Sky(176, 100); me = Nox(c, 40, 66, l); f, g = walk_in(c, me, 150, 66, sp=1.7, gap=28 if l > 1 else 22), lone(c, me, 160 if l > 1 else 152, 68)
    def s():
        far = 24 + me.long + 5 + STEP[l - 1] * .75; come(g, lambda: (me.x + far + (2 if l > 1 else -2), 67), 2.2); keys.say('his claws reach the first, not the second'); yield from me.stand(30); g.way = None
        def one(): keys.tap('light'); yield from r1(me, lambda: hits(c, me, push=.3, stun=26, dy=15) and longer(me), go=(-3, 5, 0)); yield from me.settle(4); yield from me.stand(6)
        yield from one(); keys.say(('a hit, and they grow: now they reach both', 'each hit they grow: soon they reach both', 'each hit they grow: soon they reach both')[l - 1])
        for i in range(l - 1): keys.tap('light'); yield from r2(me, lambda: hits(c, me, push=.3, stun=26, dy=15) and longer(me), go=(-3, 2, 0)); yield from me.settle(3)
        yield from me.stand(6); keys.tap('light'); yield from r3(me, lambda: hits(c, me, push=2.4, up=3, spin=12, wreck=True), go=(-2, 3 if l > 1 else 9, 0)); yield from me.settle(4)
        me.dir = 'left'; [walk_in(c, me, *q, sp=1.9, gap=30 + 18 * i) for i, q in enumerate(((-10, 66), (-28, 68), (-46, 65))[:max(2, l)])]; me.dir = 'right'; yield from me.go(34 + 8 * l, 0, speed=2.4); me.dir = 'left'; yield from me.play(Key(me.rest, 6)); keys.press('light'); keys.say('held: he stabs through the whole row'); keys.stick(-1, 0); yield from stabs(me, 4, 5); keys.let('light'); keys.stick(); keys.tap('light'); yield from r3(me, lambda: hits(c, me, push=3.4, up=3, spin=12, wreck=True, reach=40 + me.long + me.more))
        yield from me.settle(3); keys.say('unused, the length fades again'); shorten(me); yield from home(c, me, 40, 66, 14)
    return c.film(s(), n=210)
def c_heavy(l):
    c, me, fs = c_stage(l, (170, 60), (188, 74), (206, 64))
    def s():
        keys.say('short claws first. each hit, they grow'); yield from me.stand(3); yield from stalk(c, me, 36)
        for i in range(l): keys.tap('light'); yield from rk(me, (0, 1, 0)[i], .8, n=(5, 2, 2) if l < 3 else (4, 2, 1))
        yield from me.settle(4); yield from me.stand(6); keys.tap('heavy'); keys.say('heavy: one sweep with all their length'); yield from scythe(me); keys.say('spent: they are short again')
        me.dir = 'left'; [walk_in(c, me, *q, sp=1.5, gap=32) for q in ((-10, 60), (-26, 74), (-44, 66))[:max(2, l)]]; yield from me.play(Key(me.rest, 18 if l < 3 else 12)); keys.say('two hits, and they are long again')
        for i in (0, 1)[:max(1, l - 1)]: keys.tap('light'); yield from rk(me, i, .5, n=(5, 2, 2) if l < 3 else (4, 2, 1))
        keys.say('held: driven in, they stand round the group'); yield from cage(me, l, (8, 4, 1)[l - 1]); yield from home(c, me, 40, 66, 14)
    return c.film(s(), n=210)
def c_big(l):
    c, me, fs = c_stage(l, (176, 66, True)); b = fs[0]
    def s():
        keys.say('too heavy to throw. its shadow is not'); yield from me.stand(3); yield from stalk(c, me, 36, 60, .8)
        for i in (0, 1): keys.tap('light'); yield from rk(me, i, 1)
        yield from me.settle(3); keys.tap('heavy'); keys.say('heavy: a claw through its shadow'); yield from me.play(Key(UPT, 6, -2, 'both')); yield from me.play(Key(DNS, 2, 4, 'line', 'rl')); shorten(me); b.way = None; b.dir = 'left'; nailed(c, b, l, -1, 96); c.thud(b.x - 17, b.y + 4, .8); yield from me.play(Key(DNT, 6, 0, 'out', 'rl')); yield from me.settle(3)
        keys.say('it can not turn. he takes its back'); keys.stick(1, 0); yield from me.go(20, 16, speed=2.4); yield from me.go(min(152, b.x + 34) - me.x, -12, speed=2.4); keys.stick(); me.dir = 'left'
        for i in (0, 1): keys.tap('light'); yield from rk(me, i, .6)
        yield from me.settle(3); keys.tap('heavy'); keys.say('and all the length again, from behind'); yield from scythe(me); c.go(fall_(b, l, me.f)); yield from me.stand(16); yield from home(c, me, 40, 66, 14)
    return c.film(s(), n=210)
def c_fight(l):
    c, me, fs = c_stage(l, (172, 58), (192, 70), x=34, y=64)
    def s():
        keys.say('a miss, and nothing grows'); yield from me.stand(3); keys.tap('light'); yield from rk(me, 0, 1); yield from me.settle(4); keys.say('each hit makes them longer'); yield from stalk(c, me, 36); keys.tap('light'); yield from rk(me, 0, 1); keys.tap('light'); yield from rk(me, 1, 1); b = walk_in(c, me, 190, 72, True, 1.3); w = walk_in(c, me, -12, 58, sp=1.6); walk_in(c, me, -34, 66, sp=1.6)
        keys.tap('heavy'); keys.say('heavy: the long sweep'); yield from scythe(me); yield from me.struck(-1, 8); keys.say('a blow taken. he bounds away'); keys.stick(-1, 0); yield from me.dash(-34)
        me.dir = 'left'; keys.press('light'); keys.say('light held: through the row'); yield from stabs(me, 3, 3); keys.let('light'); keys.stick(); me.dir = 'right'; [walk_in(c, me, *q, sp=1.7, gap=36) for q in ((184, 60), (204, 72))]
        yield from me.play(Key(me.rest, 8)); keys.say('held: driven in, round all of them'); yield from cage(me, 3, 2); c.go(fall_(b, l, 1)) if not b.hidden else None; yield from me.stand(8); yield from home(c, me, 34, 64, 14)
    return c.film(s(), n=230)
SCENES = {n: f for n, f in ((n, globals().get(n)) for n in ('arms', *(f'{s}_{k}' for s in 'abc' for k in ('light', 'heavy', 'big', 'fight')))) if f}
LEVELS = {f'{s}_{k}': (n,) for s in 'abc' for k, n in (('big', 2), ('fight', 3))}
