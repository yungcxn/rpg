# arm.py: the Loose Arm: his own far arm, carried in the other hand; the far sleeve hangs empty. The arm bends by angles while he holds it, falls by itself where he
# lets go, stands on its fingers where he sets it down. a It Holds On, b Arm's Length, c The Other One (scratch/zombie/arm/page.txt)
from scene import *
SEGS = {1: (7.5, 7), 2: (8.5, 8, 7.5), 3: (10, 9.5, 9, 8)}      # shoulder end to wrist
HAND = {1: 8, 2: 11, 3: 15.5}
KINK = {1: 17, 2: 13, 3: 9}                          # an elbow too many: it never lies in one bow
REST = {1: (14, -20, -56, -14, .8), 2: (58, 2, -80, 10, .9), 3: (50, 42, -94, 4, .95)}     # angles at the shoulder end, the middle, the wrist (0 ahead, 90 up), the hand's own bend, how open
HOLD = {1: (6, -11), 2: (4, -5), 3: (5, -5)}          # his hand on it
def sgn(v): return 1 if v >= 0 else -1
def wrap(d): return (d + 180) % 360 - 180
def l3(q, f): return lerp(q[0], q[1], f * 2) if f < .5 else lerp(q[1], q[2], f * 2 - 1)
def film(c, g, *more):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), *more, n=320); c.sc._close(); return c.sc.frames[:end[0] if end else 320]
def fx(c, n, fn, wait=0):                            # fn(k, sc) for n frames
    t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
def rung(g, own):                                    # own laid on g in its own ink: parts stay apart
    for x, y in own:
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + a, y + b) not in own: g[x + a, y + b] = 'k'
    g.update(own)
def disc(px, at, r, tones):
    R = math.ceil(r)
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            if x * x + y * y <= r * r + .3: px[round(at[0]) + x, round(at[1]) + y] = tones[0] if x + y < -r * .5 else tones[-1] if x + y > r * .6 else tones[len(tones) // 2]
# the hand from the back, at any angle, its fingers shut over what is before it. at: the wrist, deg on the screen (y down), lit side up
def hand(g, level, at, deg, open_, t=0, side=1, alive=0.0, reach_=None):
    a = math.radians(deg); u, v = math.cos(a), math.sin(a); L = HAND[level]; W = {1: 2.2, 2: 2.6, 3: 3}[level]; P = {1: 3, 2: 3.4, 3: 4}[level]; at_ = lambda p, q: (at[0] + u * p - v * q, at[1] + v * p + u * q); tips = []
    F = {1: (-1.8, 0, 1.8), 2: (-2.4, -.8, .8, 2.4), 3: (-2.7, -.9, .9, 2.7)}[level]; n = {1: 2, 2: 3, 3: 4}[level]; whole = L - P + .6
    def finger(base, ang, l, curl, thumb=False):
        px = {}; p = at_(*base); b = ang; pts = [p]
        for i in range(n if not thumb else max(2, n - 1)):
            c = math.radians(deg + b); q = l / n; pts.append((pts[-1][0] + math.cos(c) * q, pts[-1][1] + math.sin(c) * q)); b += curl
        for i, (p, q) in enumerate(zip(pts, pts[1:])):
            m = max(1, round(math.dist(p, q) * 2))
            for k in range(m + 1):
                X, Y = lerp(p[0], q[0], k / m), lerp(p[1], q[1], k / m); z = (round(X), round(Y)); last = i == len(pts) - 2
                if level == 1: px[z] = 'p' if last and k == m and not thumb else 'e'
                elif level == 2: px[z] = 'k' if last and k > m - 2 else 's' if not last else 'o'
                else: px[z] = 'b' if k == m and not last else 'y' if last and k > m - 3 else 'W'
                
        rung(g, px); tips.append(pts[-1])
    shut = 1 - open_
    finger((P * .35, W * side * .9), side * (62 - 20 * shut), whole * (.95 if level < 3 else .85), -side * (18 + 44 * shut), True)
    for j, q in enumerate(F):
        w = q / F[-1]; live = alive * math.sin(t * .11 + j * 1.3); o = max(0, min(1.1, open_ + live)); s_ = 1 - o; finger((P - .4, q * .9), w * {1: 24, 2: 30, 3: 34}[level] * o, whole * (1 - .13 * abs(w - .2)) * (1 - .22 * s_), side * (s_ * (62 if level == 1 else 46 if level == 2 else 38) + 3 * w))
    palm = {}; T = {1: 'eep', 2: 'sso', 3: 'nnk'}[level]
    for x in range(-9, 10):
        for y in range(-9, 10):
            p, q = x * u + y * v, -x * v + y * u
            if -1.4 <= p <= P and abs(q) <= W * (.72 + .28 * min(1, max(0, p) / P * 1.4)) + .2: l = (-y * .8 - x * .5) / W; palm[round(at[0]) + x, round(at[1]) + y] = T[0] if l > .15 else T[1] if l > -.7 else T[2]
    if level == 3:                                   # four bones on a dark back, ice between
        for x, y in list(palm): p, q = (x - at[0]) * u + (y - at[1]) * v, -(x - at[0]) * v + (y - at[1]) * u; palm[x, y] = 'W' if abs((q + 3.6) % 1.8 - .9) < .45 and p > .4 else 'n' if p > -.6 else 'k'
    if level == 2: palm.update({q: 'u' for q in palm if abs(((q[0] - at[0]) * u + (q[1] - at[1]) * v) - .2) < .5})
    rung(g, palm); return tips
def legs_(g, level, at, base, n, t, step, way):      # the hand on its fingers, seen from the side: the back of it up, the knuckles high, the tips on the grass
    L = HAND[level]; base = min(base, at[1] + L * .8); tips = []; spread = L * (.62 if level < 3 else .74); order = (4, 0, 3, 1, 2)
    for j in order:
        w = (j - 2) / 2; ph = t * .32 * step + j * 2.4; lift = max(0, math.sin(ph)) * 2.6 * min(1, step); go = math.cos(ph) * 2.2 * min(1, step) * way
        tip = (at[0] + w * spread * 1.15 + go, base + (j in (1, 3)) * 1 - lift); kn = (at[0] + w * spread * .8 + go * .4, at[1] - L * .16 - (1 - abs(w)) * L * .1 - lift * .4 + abs(w) * .8); px = {}
        for p, q, last in ((at, kn, 0), (kn, tip, 1)):
            m = max(1, round(math.dist(p, q) * 2))
            for k in range(m + 1): z = (round(lerp(p[0], q[0], k / m)), round(lerp(p[1], q[1], k / m))); px[z] = ('p' if last and k > m - 2 else 'e') if level == 1 else ('k' if last and k > m * .7 else 'o' if last else 's') if level == 2 else ('b' if last and k < 1 else 'y' if last and k > m - 3 else 'W')
        rung(g, px); tips.append(tip)
    palm = {}; disc(palm, (at[0], at[1] - .5), {1: 2, 2: 2.6, 3: 3.2}[level], {1: 'eep', 2: 'sso', 3: 'Wnk'}[level]); rung(g, palm); return tips
def bone(g, level, kind, a, b, t=0, last=False):     # one length of it: cloth and skin; yellow hide, wired; bone in black sinew; and what comes out between when it is pulled
    px = {}; d = math.dist(a, b) or 1; ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; at = lambda k, q=0: (round(a[0] + ux * d * k - uy * q), round(a[1] + uy * d * k + ux * q))
    if kind == 'ex':                                 # drawn out: a thin pale bone, two cords along it
        line(px, a, b, 1.2 if level < 3 else 1.6, 'W' if level < 3 else 'Wy')
        for i in range(round(d * 2) + 1): k = i / d / 2; q = 1.7 * math.sin(k * math.pi) * (1 if level < 3 else 1.3); px.setdefault(at(k, q), 'w' if level < 3 else 'b'); px.setdefault(at(k, -q), 'u' if level < 3 else 'n')
    elif level == 1:
        if kind == 0:
            line(px, a, b, 3.2, 'eep'); line(px, a, at(.4), 4.4, 'uww'); px[at(.52, 1.6)] = px[at(.56, 1.8)] = px[at(.4, -1.2)] = 'w'
        else: line(px, a, b, 3, 'eep')
    elif level == 2:
        line(px, a, b, 3.6 if kind == 0 else 3, 'sou'); m = .5; px[at(m, -1.6)] = px[at(m, 1.6)] = 'W'; px[at(m)] = 'k'; px[at(m + 1.2 / d, -1.2)] = 'W'
        if kind == 0: line(px, a, at(.36), 4.4, 'uww'); px[at(.4, 1.2)] = px[at(.42, -1)] = 'w'
    else:
        line(px, a, b, 3.6 if kind < 3 else 3, 'nnk'); [px.__setitem__(at(i / d / 2, -.5), 'W' if i / d / 2 < .8 else 'y') for i in range(round(d * 2) + 1) if not .42 < i / d / 2 < .52]; [px.__setitem__(at(i / d / 2, 1.1), 'w') for i in range(round(d * 2) + 1) if .2 < i / d / 2 < .9]
        if kind == 0: line(px, a, at(.3), 4.8, 'wwn'); px[at(.36, 1.5)] = px[at(.34, -1.4)] = 'w'
    rung(g, px)
def knob(g, level, p, ex=False):
    px = {}
    if ex: disc(px, p, 1.2 if level < 3 else 1.6, 'WWy'); rung(g, px)
    elif level == 1: disc(px, p, 1, 'eep'); g.update(px)
    elif level == 2: disc(px, p, 1.9, 'sou'); rung(g, px); g[round(p[0]) - 1, round(p[1])] = 'W'; g[round(p[0]) + 1, round(p[1])] = 'W'
    else: disc(px, p, 1.5, 'WWn'); rung(g, px)
class Arm(Act):
    """mode held: root in his hand, bent by pose (a0, am, a1, wrist, open); loose: falls, pinned where pin says (root, hand: fn -> x, y, up); stand: on its fingers at x, y, pose from the wrist back.
    pts are (x, y, up) in the world, shoulder end first, wrist last"""
    def __init__(s, c, me):
        super().__init__(c, {}, me.x, me.y, 'right'); s.me, s.level = me, me.level; s.kinds = list(range(len(SEGS[s.level]))); s.len = list(SEGS[s.level]); s.mode = 'held'; s.pose = REST[s.level]; s.tw = None; s.az = s.azto(); s.ang = [l3(s.pose, f) for f in s.f_()]; s.wr, s.open = s.pose[3:]
        s.pts = []; s.old = None; s.blend = 0; s.hist = []; s.smearing = 0; s.on = None; s.hitset = set(); s.fast = False; s.spin = None; s.pin = {}; s.hdeg = 0; s.hopen = None; s.step = 0; s.way = 1; s.calm = True; s.side = 1; s.spark = -99; s.zz = None; s.tense = 0; s.tall = 0; s.pops = []; s.row = None; s.flat = None; s.g = None; s.only = False; s.claw = None; s.grip_ = 0; s.fallen = False; s.ride = (); s.x, s.y = me.x, me.y
        c.acts.append(s); me.arm = c.arm = s; s.lay()
    @property
    def n(s): return len(s.len)
    def f_(s): return [i / (s.n - 1) for i in range(s.n)]
    def azto(s): m = s.me; return {'right': 0, 'left': 180, 'down': 128, 'up': -42}[m.dir]
    def root(s): m = s.me; x, y, u = m.world(m.hand(0)); return x, y + .5, u
    def to(s, pose, n=6, how='both', smear=False, on=None, fast=None):
        s.tw = (s.pose, pose, n, how, 0); s.smearing = n + 1 if smear else 0; s.on = on; s.hitset = set() if on else s.hitset; s.fast = smear if fast is None else fast; s.calm = False
    def rest(s, n=9): s.to(REST[s.level], n); s.calm = True; s.on = None; s.fast = False
    def hold(s): s.fallen = False; s.old = s.pts[:]; s.blend = 7; s.mode = 'held'; s.pin = {}; s.hopen = None; s.zz = None; s.row = None; s.flat = None; s.g = None; s.tall = 0; s.step = 0
    def let(s, **pin): s.vel = [(0, 0, 0)] * len(s.pts); s.was = s.pts[:]; s.mode = 'loose'; s.pin = pin; s.smearing = 0; s.on = None
    def lay(s):                                      # joints from the angles
        az = math.radians(s.az); ca, sa = math.cos(az), math.sin(az) * .55; P = [s.root() if s.mode == 'held' else (s.x, s.y, s.high_())]
        k = {i: KINK[s.level] * (-1) ** i for i in range(s.n)}
        if s.mode == 'held':
            for i, l in enumerate(s.len): a = math.radians(s.ang[i] + k[i]); h = math.cos(a) * l; x, y, u = P[-1]; P.append((x + h * ca, y + h * sa, max(1, u + math.sin(a) * l)))
        else:                                        # from the wrist back
            for i in range(s.n - 1, -1, -1): l = s.len[i]; a = math.radians(s.ang[i] + k[i] * .7); h = math.cos(a) * l; x, y, u = P[-1]; P.append((x - h * ca, y - h * sa, max(1, u - math.sin(a) * l)))
            P.reverse()
        s.pts = P
    def high_(s): return {1: 3.4, 2: 4.6, 3: 6.6}[s.level] + s.tall * {1: .5, 2: .8, 3: 1.1}[s.level] + (math.sin(s.c.t * .5) * .6 * s.step)
    def wrist(s): return s.pts[-1]
    def screen(s, p): return p[0], p[1] - p[2]
    def tip(s): x, y = s.screen(s.pts[-1]); a = math.radians(s.hdeg); return x + math.cos(a) * HAND[s.level] * .8, y + math.sin(a) * HAND[s.level] * .8
    def grow(s, at=1): s.kinds.insert(at, 'ex'); s.len.insert(at, {1: 7, 2: 7, 3: 7.5}[s.level]); s.ang.insert(at, s.ang[min(at, len(s.ang) - 1)]); p, q = s.pts[at], s.pts[min(at + 1, len(s.pts) - 1)]; s.pts.insert(at + 1, tuple(lerp(a, b, .3) for a, b in zip(p, q))); s.was = s.pts[:]; s.vel = [(0, 0, 0)] * len(s.pts); s.old = None; s.pops.append((at + 1, s.c.t))
    def shrink(s): i = s.kinds.index('ex'); [q.pop(i) for q in (s.kinds, s.len, s.ang)]; s.pts.pop(i + 1); s.old = None; s.was = s.pts[:]; s.vel = [(0, 0, 0)] * len(s.pts)
    @property
    def notch(s): return s.kinds.count('ex')
    def tick(s):
        s.flash -= 1; m = s.me; s.tense *= .85
        for sub in range(3):
            if s.tw:
                a, b, n, how, i = s.tw; i += 1 / 3; t = EASE[how](min(1, i / n)); s.pose = tuple(lerp(p, q, t) for p, q in zip(a, b)); s.tw = (a, b, n, how, i) if i < n - .01 else None
            f = s.f_(); live = 2.2 * math.sin(s.c.t * .07) if s.calm else 0; drag_ = -m.vx * m.f * 4 if s.calm and s.mode == 'held' else 0
            for i in range(s.n):
                w = s.pose_at(f[i]) + live * f[i] + drag_ * f[i]; d = w - s.ang[i]; k = (.62 - .26 * f[i]) if s.fast else .2; lim = 40 if s.fast else 9; s.ang[i] += max(-lim, min(lim, d * k))
            s.wr += (s.pose[3] - s.wr) * .3; s.open += ((s.hopen if s.hopen is not None else s.pose[4]) - s.open) * .32
            if s.spin is not None: s.az = s.spin
            elif s.mode == 'held': d = wrap(s.azto() - s.az); d = 180 if d < -178 and math.cos(math.radians(s.az)) < 0 else d; m_ = 7 if s.level > 1 else 14; s.az += max(-m_, min(m_, d * .3))      # it goes round behind him
            if s.mode == 'loose': s.fall()
            else:
                s.lay()
                if s.blend > 0 and s.old and len(s.old) == len(s.pts): q = min(1, s.blend / 7); q = q * q * (3 - 2 * q); s.pts = [tuple(lerp(b, a, q) for a, b in zip(o, p)) for o, p in zip(s.old, s.pts)]; s.blend -= 1 / 3
            s.face()
            if s.smearing > 0: s.smearing -= 1 / 3; s.hist.append((s.screen(s.pts[-1]), s.tip(), s.screen(s.pts[len(s.pts) // 2]), s.c.t + sub / 3))
            if s.on: s.touch()
        s.hist = [h for h in s.hist if s.c.t - h[3] < 4.6]
        if s.level == 3 and s.c.t % 34 == 5 or s.level == 3 and s.tense > .5 and s.c.t % 6 == 0: s.spark = s.c.t
        s.shed()
    def pose_at(s, f): return l3(s.pose, f)
    def face(s):                                     # where the hand points on the screen
        if s.flat is not None: want = s.flat
        elif s.mode == 'loose' and 'hand' in s.pin and s.pin.get('deg') is not None: want = s.pin['deg']() if callable(s.pin['deg']) else s.pin['deg']
        else:
            a, b = s.screen(s.pts[-2]), s.screen(s.pts[-1]); want = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) - s.wr * (1 if math.cos(math.radians(s.az)) >= 0 else -1)
        d = wrap(want - s.hdeg); s.hdeg += d if s.fast else max(-14, min(14, d * .4)); s.side = 1 if math.cos(math.radians(s.hdeg)) * 1 >= -.05 else -1
    def fall(s):                                     # each joint by its own weight, the ground takes it; a thirtieth of a frame is no more than a small step
        p = s.pts; q = []; g = .16
        for i, a in enumerate(p):
            o = s.was[i]; v = [(a[k] - o[k]) * .97 for k in range(3)]
            if a[2] <= 1.2: v[0] *= .72; v[1] *= .72
            q.append([a[0] + v[0], a[1] + v[1], max(1, a[2] + v[2] - g)])
        s.was = p; R, H = s.pin.get('root'), s.pin.get('hand')
        for _ in range(10):
            if R: q[0] = list(R())
            if H: q[-1] = list(H())
            for i in range(s.n):
                a, b = q[i], q[i + 1]; d = math.dist(a, b) or .01; wa = 0 if (i == 0 and R) else 1; wb = 0 if (i == s.n - 1 and H) else 1
                if wa + wb and d > s.len[i] * 1.0 or d < s.len[i] * .7 and wa + wb:
                    e = (d - s.len[i] * (1 if d > s.len[i] else .7)) / d / (wa + wb)
                    for k in range(3): z = (b[k] - a[k]) * e; a[k] += z * wa; b[k] -= z * wb
            if s.level == 1 and H and not s.pin.get('his', True): q[1][2] = max(q[1][2], q[-1][2] + 6)      # his own arm keeps its elbow up, it never lies there like a pole
            for a in q[1:-1] if H else q[1:]:
                a[2] = max(1, a[2])
                for f in s.ride: a[2] = max(a[2], 15 * f.sq - max(0, abs(a[0] - f.x) - 6) * 1.6)      # it lies over the back of one
        s.pts = [tuple(a) for a in q]
    def taut(s): return math.dist(s.pts[0], s.pts[-1]) / sum(s.len)
    def touch(s, pad=0):
        x, y = s.tip(); wx, wy, wu = s.wrist(); mid = s.pts[len(s.pts) // 2]
        for f in s.c.foes:
            if s.on is None: return
            if f.hidden or f in s.hitset: continue
            for (X, Y, row) in ((x, y, wy), ((x + wx) / 2, (y + wy - wu) / 2, wy), (wx, wy - wu, wy)):
                if abs(X - f.x) <= (9 if f.big else 11) + pad and f.y - f.lift - (27 if f.big else 17) - pad <= Y <= f.y + 3 + pad and abs(row - f.y) < 10 + pad: s.hitset.add(f); s.on(f); break
    def shed(s):                                     # what comes off it by itself, by level
        c, t = s.c, s.c.t
        if s.level == 1 and t % 17 == 0: p = s.pts[1]; c.bit(p[0], p[1], p[2], c.wind * 2, 0, .1, .012, 26, 'uuw', shape='leaf', sway=.3)
        if s.level == 2 and t % 11 == 0: p = random.choice(s.pts[1:]); c.bit(p[0], p[1], p[2], random.uniform(-.3, .3), 0, .5, .09, 20, 'Wso' if t % 2 else 'osu', shape='flake', rest=14)
    def climbs(s, sc):                               # clawed into the turf before the pit, then the wrist is pulled over the rim after it
        x, y, d, k = s.claw; L = s.level; H = HAND[L]; g = {}; a = math.radians(90 + 38 * d); u, v = math.cos(a), math.sin(a); w = lerp(-H * .95, 3.5, k); at = (u * w, v * w); far = (u * (w - 9), v * (w - 9))
        line(g, far, at, 3 if L < 3 else 3.4, {1: 'eep', 2: 'sou', 3: 'nWk'}[L]); rung(g, dict(g)); hand(g, L, at, 90 + 38 * d, .95 - .3 * s.grip_, s.c.t, -d); sc.put(Cell({q: c for q, c in g.items() if q[1] >= -1}, True), x, y, shadow=False, z=2)
    def draw(s, sc):
        if s.hidden: return
        if s.claw: s.climbs(sc); return
        c, t, L = s.c, s.c.t, s.level; X, Yr = round(s.me.x), round(s.me.y if s.mode == 'held' else s.row if s.row is not None else s.pts[-1][1] + 1); z = s.zz if s.zz is not None else (-1.2 if math.sin(math.radians(s.az)) < -.2 and s.mode == 'held' else 1.4)
        P = [(x - X, y - Yr - u) for x, y, u in s.pts]; sh = {}
        for (x, y, u), w in zip(s.pts, [*s.pts[1:], None]):
            if w:
                for i in range(12): a, b, h = (lerp(p, q, i / 11) for p, q in zip((x, y, u), w)); [sh.__setitem__((round(a) - X + q, round(b) - Yr), 'g') for q in (-1, 0, 1) if h < 13]
        sc.flat(Cell(sh), X, Yr)
        if s.hist: s.streak(sc, X, Yr, z)
        g = {}; pop = {i for i, t0 in s.pops if t - t0 < 4}
        for i in range(s.n) if not s.only else (): bone(g, L, s.kinds[i] if s.kinds[i] == 'ex' else s.kinds[i], P[i], P[i + 1], t)
        if s.only: line(g, P[-1], (P[-1][0], 2), 3.4, {1: 'eep', 2: 'sou', 3: 'Wnk'}[L]); g.update(ink(g))
        a, b = P[0], P[1]; d = math.dist(a, b) or 1; ux, uy = (a[0] - b[0]) / d, (a[1] - b[1]) / d; stub = {}; line(stub, a, (a[0] + ux * (2.4 + .5 * L), a[1] + uy * (2.4 + .5 * L)), 3.4 if L < 3 else 3.8, 'uuw' if L < 3 else 'wwn'); e = (a[0] + ux * (3 + .5 * L), a[1] + uy * (3 + .5 * L)); [stub.__setitem__((round(e[0] - uy * q), round(e[1] + ux * q)), v) for q, v in ((-1.2, 'u'), (0, 'W'), (1, 'y' if L > 1 else 'e'))]; rung(g, stub) if not s.only else None       # its torn end: cloth and a bit of bone
        for i in range(1, s.n) if not s.only else (): knob(g, L, P[i], s.kinds[i] == 'ex' or s.kinds[i - 1] == 'ex')
        if L == 3 and not s.only: s.run_(g, P, t)
        for i in pop:
            if i < len(P): disc(g, P[i], 3, 'WWW')
        s.tips = legs_(g, L, P[-1], s.y - Yr + 1, s.n, t, s.step, s.way) if s.mode == 'stand' and s.flat is None else hand(g, L, P[-1], s.hdeg, s.open, t, s.side, .16 if s.calm or s.mode == 'loose' and not s.pin.get('hand') else 0)
        if L == 3 and t - s.spark < 14 and t - s.spark >= 7: self_ = [(round(a), round(b)) for a, b in s.tips]; arc(g, self_, t)
        if s.mode == 'held' or 'root' in s.pin and s.pin.get('his', True): fist = {(round(P[0][0]) + a, round(P[0][1]) + b): v for (a, b), v in {(-1, 0): 'e', (0, 0): 'e', (-1, 1): 'p', (0, 1): 'e'}.items()}; rung(g, fist)
        if s.only: g = {q: v for q, v in g.items() if q[1] <= 1}
        if s.flash > 0: g = {q: 'W' if v != 'k' else v for q, v in g.items()}
        sc.put(Cell(g, True), X, Yr, shadow=False, z=z)
    def run_(s, g, P, t):                            # the cold spark goes down it, joint to joint
        k = (t - s.spark) / 7
        if not 0 <= k < 1: return
        i = min(s.n - 1, int(k * s.n)); u = k * s.n - i; x, y = lerp(P[i][0], P[i + 1][0], u), lerp(P[i][1], P[i + 1][1], u); disc(g, (x, y), 2.2, 'WWy'); g.update({(round(x) + a, round(y) + b): 'W' for a, b in ((-3, -1), (3, 1), (1, -3), (-1, 3), (2, -2), (-2, 2))})
    def streak(s, sc, X, Y, z):                      # five fingers, five streaks: thin pale ones, black nails through ochre, a black sheet with an edge of ice
        H = s.hist[:1]; L = s.level; now = s.c.t; px = {}; edge = {}
        for h in s.hist[1:]:                         # a spin moves once a frame: what stood still is no corner of the curve
            if math.dist(h[1], H[-1][1]) + math.dist(h[0], H[-1][0]) > 1.5: H.append(h)
            else: H[-1] = (*H[-1][:3], h[3])
        curve = lambda o, a, b, c_, k: tuple(.5 * (2 * q + (r_ - p_) * k + (2 * p_ - 5 * q + 4 * r_ - e) * k * k + (3 * q - p_ - 3 * r_ + e) * k ** 3) for p_, q, r_, e in zip(o, a, b, c_))
        for h, (a, b) in enumerate(zip(H, H[1:])):
            pre = H[h - 1] if h and a[3] - H[h - 1][3] <= 1.1 else a; post = H[h + 2] if h + 2 < len(H) and H[h + 2][3] - b[3] <= 1.1 else b
            if b[3] - a[3] > 1.1: continue
            m = max(1, round(max(math.dist(a[1], b[1]), math.dist(a[0], b[0])) * 1.7)); age = (now + 1 - b[3]) / 4.8
            for i in range(m):
                k = i / m; w, tp, md = (curve(*v, k) for v in zip(pre[:3], a[:3], b[:3], post[:3])); n = {1: 14, 2: 24, 3: 78}[L]
                for j in range(n + 1):
                    q = j / n; o = (q if L < 3 else q * 1.5 - .5); base = w if o >= 0 else md; x, y = (lerp(w[0], tp[0], q * 1.25), lerp(w[1], tp[1], q * 1.25)) if L < 3 else (lerp(w[0], tp[0], o * 1.3), lerp(w[1], tp[1], o * 1.3)) if o >= 0 else (lerp(w[0], md[0], -o * 1.2), lerp(w[1], md[1], -o * 1.2)); Q = (round(x) - X, round(y) - Y)
                    if Q[1] > 4: continue
                    if L == 1:
                        if j not in (1, 7, 13) or age > {1: .55, 7: .78, 13: .95}[j]: continue
                        edge[Q] = 'W' if age < .35 else 'y' if age < .65 else 'u'
                    elif L == 2:
                        lane = (q * 5) % 1
                        if soft(Q[0], Q[1], 5) < (age - .42) * 1.7: continue
                        edge[Q] = 'k' if lane < .34 and age < .8 else 's' if age < .4 else 'o' if age < .66 else 'u'
                    else:
                        if soft(Q[0], Q[1], 7) < (age - .5) * 1.9 or q < .12 + age * .3: continue
                        edge[Q] = 'W' if q > .93 and age < .5 else 'y' if q > .84 else 'b' if q > .77 or abs(q - .5) < .025 and age < .6 else 'k' if q > .3 or age < .3 else 'n'
        if edge: sc.put(Cell(ink(edge) if L < 3 else edge, True), X, Y, shadow=False, z=z - .1)
def arc(g, tips, t):                                 # a cold thread jumps from finger to finger
    tips = sorted(tips)
    for (a, b), (x, y) in zip(tips, tips[1:]):
        m = max(abs(x - a), abs(y - b), 1)
        for i in range(m + 1): k = i / m; g[round(lerp(a, x, k)), round(lerp(b, y, k) + math.sin(k * math.pi) * -3 + ((i * 7 + t) % 3 - 1) * (0 < i < m))] = 'W' if (i + t) % 3 else 'y'
# the empty sleeve: flat cloth from the far shoulder, three lengths, it swings after him; pull: where it is drawn to
class Sleeve:
    def __init__(s, me): s.me = me; s.p = None; s.pull = None; s.v = [[0, 0] for _ in range(4)]; me.under.append(lambda m: s.px(m) if m.side_ == 'right' else {}); me.over.append(lambda m: s.px(m) if m.side_ != 'right' else {}); me.c.each.append(s.tick)
    def root(s):
        m = s.me; p = m.live()
        if m.side_ == 'right': return -2.6 + 5 * p.lean, -8 + round(p.sink)
        return (4.4 if m.side_ == 'down' else -5.4), -9 + round(p.sink)
    def tick(s, sc, t):
        m = s.me; r = s.root(); l = 2.9 if m.level < 3 else 3.5; q = [[m.x + m.f * r[0], m.y + r[1] - m.lift]]
        if s.p is None or math.dist(s.p[0], q[0]) > 20: s.p = [[q[0][0] + m.f * .6 * i, q[0][1] + l * i] for i in range(4)]
        for i in range(1, 4):
            v = s.v[i]; v[0] = v[0] * .82 + math.sin(t * .06 + i) * .03; v[1] = v[1] * .82 + (.55 if s.pull is None else .05); x, y = s.p[i][0] + v[0] + (-.34 * m.f if m.side_ == 'right' else .1), s.p[i][1] + v[1]
            if s.pull: a, b = s.pull(); d = math.hypot(a - q[0][0], b - q[0][1]) or 1; x += (a - q[0][0]) / d * 1.7; y += (b - q[0][1]) / d * 1.7
            d = math.hypot(x - q[-1][0], y - q[-1][1]) or 1; x, y = q[-1][0] + (x - q[-1][0]) / d * l, q[-1][1] + (y - q[-1][1]) / d * l; y = min(y, m.y - 1); v[0], v[1] = x - s.p[i][0], y - s.p[i][1]; q.append([x, y])
        s.p = q
    def px(s, m):
        if s.p is None: s.tick(None, 0)
        r = s.root(); o = (s.p[0][0], s.p[0][1]); P = [((x - o[0]) * m.f + r[0], y - o[1] + r[1]) for x, y in s.p]; px = {}; L = m.level
        for i, (a, b) in enumerate(zip(P, P[1:])): line(px, a, b, (2.6, 2.8, 3.2)[i] if s.pull is None else 3.2, 'uww' if L < 3 else 'uwk')
        a, b = P[-2], P[-1]; d = math.dist(a, b) or 1; ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; e = lambda k, q: (round(b[0] + ux * k - uy * q), round(b[1] + uy * k + ux * q))
        if L == 1: px[e(1, -1)] = 'u'; px[e(1, 1)] = 'w'; px[e(1.9, 1)] = 'w'
        elif L == 2: px.update({e(-.6, q): 'W' if q % 2 else 'k' for q in (-1, 0, 1)}); px[e(.5, -1)] = 'W'
        else: px[e(1, -1)] = 'w'; px[e(2, -1)] = 'w'; px[e(1, 1)] = 'n'; px[e(0, 0)] = 'y'; px[e(1, 0)] = 'b'
        out = {}; rung(out, px); return out
class Him(Zombie):                                   # one arm in hand, one gone: true in every pose of the kit
    def go(s, dx, dy=0, speed=1.0, run=False, hold=None, turn=True):
        if s.level == 1 and s.arm.mode == 'held' and not hold and abs(dx) >= abs(dy): hold = dict(near=(5, -10))      # his own arm never drags at his hip
        return super().go(dx, dy, speed, run, hold, turn)
    def settle(s, n=7): yield from super().settle(max(4, round(n * .72)))
    def live(s):
        p = super().live(); p.far = None; p.hide = (*p.hide, 'far') if 'far' not in p.hide else p.hide
        a = getattr(s, 'arm', None)
        if p.near is None and (a is None or a.mode == 'held' or 'root' in a.pin): p.near = HOLD[s.level] if s.side_ == 'right' else ((-7, -3 - 5 * (s.level == 1)) if s.side_ == 'down' else (7, -3 - 5 * (s.level == 1)))
        return p
def begin(level, x, y, **k):
    c = Stage(**k); me = Him(c, x, y, level); me.sleeve = Sleeve(me); return c, me, Arm(c, me)
# what a blow of it looks like: the five fingers of a hand, thrown open along the blow: pale; black nails raked through sand; ice that forks out of a black palm
def clap(c, x, y, up, level, deg=0, size=1.0, z=3.2):
    seed = random.randrange(99); S = {1: 11, 2: 15, 3: 21}[level] * size; N = {1: 5, 2: 6, 3: 8}[level]
    def d(k, sc):
        px = {}; q = k / N; R = S * (.75, 1.05, 1.15, 1.15, 1.1, 1.05, 1, 1)[k]; r0 = S * (0, .05, .22, .42, .6, .74, .85, .93)[k if level > 1 else min(7, round(k * 1.4))]
        tone = lambda n, h: ('W' if k < 2 else 'e' if k < 4 else 'p') if level == 1 else ('k' if abs(n) < h * .5 and k > 0 else 'W' if k < 2 else 's' if k < 4 else 'o') if level == 2 else ('W' if abs(n) < h * .5 or k < 2 else 'y' if k < 5 else 'b')
        for j, (a, l, w) in enumerate(((-31, .84, 1), (-10, 1.08, 1.15), (11, 1, 1.1), (33, .78, 1), (74, .5, 1.1))):
            a0 = math.radians(deg + a); i = r0
            while i < R * l:
                f = (i - r0) / max(1, R * l - r0); h = w * {1: 1.5, 2: 1.9, 3: 1.5}[level] * math.sin(min(1, f * 1.4 + .25) * math.pi * .5) * (1 - f) ** .6 * (1 - q * .5); b = a0 + ({1: 0, 2: .035 * i, 3: .3 * (noise2(int(i / 4), j, seed) - .5)}[level]); n = -h
                while n <= h: px[round(math.cos(b) * i - math.sin(b) * n), round((math.sin(b) * i + math.cos(b) * n) * .9)] = tone(n, h); n += .5
                i += .5
        if k < 5:                                    # the palm: three slivers, dragged along the blow, torn from behind
            b = math.radians(deg); u, v = math.cos(b), math.sin(b)
            for o, l in ((-.2, .75), (.02, 1), (.22, .6)):
                i = i0 = -S * .62 * l + S * .16 * k; i1 = S * (.16 + .05 * k)
                while i < i1:
                    f = (i - i0) / (i1 - i0); h = S * .085 * (1 - k * .14) * math.sin(f * math.pi) ** .7; n = -h; c_ = S * o * (1 + .22 * k)
                    while n <= h: px[round(u * i - v * (n + c_)), round((v * i + u * (n + c_)) * .9)] = tone(n, h); n += .5
                    i += .5
        sc.put(Cell(ink(px) if k < N - 2 else px, True), x, y + 2, lift=up + 2, shadow=False, z=z)
    fx(c, N, d); way = deg
    if level == 1: c.burst('Wepp', x, y + 1, up, round(5 * size), 2, way, 120, lift=1.2, life=14, shape='shard', streak=0); c.burst('uuw', x, y + 1, up, round(4 * size), 1.6, way, 150, lift=1.5, life=22, shape='leaf', rest=16)
    elif level == 2: c.burst('Wso', x, y + 1, up, round(8 * size), 2.8, way, 110, lift=1.3, life=13, streak=5); c.burst('kku', x, y + 1, up, round(4 * size), 2, way, 140, lift=1.9, life=24, shape='quill', streak=0, rest=20)
    else: c.burst('Wyyb', x, y + 1, up, round(9 * size), 3.4, way, 160, lift=1.5, life=17, streak=6); c.burst('Wyb', x, y + 1, up, round(5 * size), 2, way, 200, lift=2.2, life=28, shape='shard', streak=0, rest=24)
def palm_(c, x, y, level, deg=0, size=1.0, life=42):    # the hand it leaves in the turf
    seed = random.randrange(99); L = HAND[level] * 1.15 * size; a0 = math.radians(deg)
    def d(k, sc):
        q = k / life; px = {}
        def lay(X, Y, tone):
            Q = (round(X), round(Y * .6))
            if soft(Q[0] + seed, Q[1], 6) > (q - .4) * 1.7: px[Q] = tone
        for i in range(-12, 13):
            for j in range(-12, 13):
                if math.hypot(i / 1.05, j) < L * .36: lay(i * .5 * 1.4, j * .5 * 1.4, 'g' if level == 1 else 'u' if j < 0 and level == 2 else 'w' if level == 2 else 'k')
        for j, (a, l) in enumerate(((-42, .9), (-15, 1.1), (13, 1.08), (40, .85), (105, .72))):
            for i in range(round(L * .3), round(L * l * (1 + (.9 if level == 3 else .25 if level == 2 else 0) * min(1, k / 5)))):
                b = a0 + math.radians(a) + (.35 * (noise2(i // 4, j, seed) - .5) if level == 3 and i > L else 0); [lay(math.cos(b) * i, math.sin(b) * i + v, 'g' if level == 1 else ('w' if v == 0 else 'u') if level == 2 else ('W' if k < 9 else 'y' if k < 16 else 'n') if i > L * .9 else 'k' if v == 0 else 'n') for v in ((0,) if level == 3 and i > L else (0, 1.4))]
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d)
def rut(c, x, y, level, way=1, l=6, life=34):        # what the fingers draw behind them
    seed = random.randrange(99); lanes = {1: (-1, 2), 2: (-3, 0, 3), 3: (-5, 0, 5)}[level]
    def d(k, sc):
        q = k / life; px = {}
        for v in lanes:
            for i in range(round(l * (.5 + noise2(v, seed)))):
                if soft(i * 3 + seed, v * 2, 6) > (q - .4) * 1.7: px[-way * (i + round(5 * noise2(v, 3, seed))), round(v * .7 + (noise2(i // 2, v, seed) - .5) * 1.4)] = 'g' if level == 1 else 'w' if level == 2 else 'k'; level > 1 and px.setdefault((-way * (i + round(5 * noise2(v, 3, seed))), round(v * .7) + 1), 'u' if level == 2 else 'n')
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d)
def torn(a, seed, n=9): q = (a / math.tau % 1) * n; i = math.floor(q); u = q - i; u = u * u * (3 - 2 * u); return 1 + .22 * (lerp(noise2(i % n, seed, 5), noise2((i + 1) % n, seed, 5), u) - .5) * 2
def hole(c, x, y, r, level, life=60, born=10):       # it takes one down: dark floor, the wall on its north side, a flat torn rim; it shuts again
    seed = random.randrange(99); FL = .46
    def d(k, sc):
        q = max(0, (k - life * .62) / (life * .38)); R = r * min(1, (k + 2) / born) * (1 - .9 * q ** 2); px = {}; W = round(R * 1.3) + 1; ins = lambda X, Y: math.hypot(X, Y / FL) < R * torn(math.atan2(Y / FL, X), seed); D = 2 + r * .15
        for X in range(-W, W + 1):
            for Y in range(-round(W * FL) - 1, round(W * FL) + 2):
                if not ins(X, Y):
                    if any(ins(X + a, Y + b) for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0))): px[X, Y] = 'g' if soft(X, Y, seed) > .35 else 'u'
                    continue
                e = next((i for i in range(1, round(D) + 2) if not ins(X, Y - i)), 99); px[X, Y] = ('u' if e <= D * .5 else 'w') if e <= D else 'k' if soft(X, Y, seed) < .72 else 'n' if level > 1 else 'w'
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d)
class Dim:                                           # a piece over a pit throws no shadow on grass
    def put(s, *a, shadow=False, **k): s.sc.put(*a, shadow=False, **k)
def dim(p):
    d = p.draw; q = Dim()
    def draw(sc): q.sc = sc; d(q)
    p.draw = draw
class F(Foe):                                        # the game's foe, able to go down into the grass
    deep = 0; looks = True
    def tick(s):
        super().tick(); m = s.c.me
        if s.looks and s.stunned <= 0 and not s.held_ and not s.hidden and abs(m.x - s.x) > 3: s.dir = 'right' if m.x > s.x else 'left'
    def wreck(s, power=1.8, n=11, way=None):
        way = way if way is not None else .9 * sgn(s.x - s.c.me.x); old = len(s.c.pieces); super().wreck(power, n, way); m = s.c.me
        for p in s.c.pieces[old:]:
            if s.deep > 1: dim(p)
            p.rest = 15; q = s.c.puffs[-1]; q.r, q.life, q.z = 5.5, 15, -3; land = p.x + p.vx * 16
            if abs(land - m.x) < 15: p.vx += (sgn(s.x - m.x) * 17 + m.x - land) / 16
    def hit(s, *a, scrap=True, **k):
        super().hit(*a, scrap=False, **k); w = 0 if s.vx >= 0 else 180
        if scrap: s.c.burst('spark', s.x, s.y + 1, s.high + s.lift, 5, 2.4, w, 100, lift=1.4, life=12); s.c.burst('steel', s.x, s.y + 1, s.high + s.lift, 2, 1.6, w, 140, lift=2, shape='shard', rest=12, streak=0, life=20)
    def draw(s, sc):
        if s.deep > 1 and not s.hidden: sc.put(s.cell(), s.x, s.y, lift=s.lift, shadow=False, z=s.z)
        else: super().draw(sc)
    def cell(s):
        q = super().cell(); d = round(s.deep); return Cell({(x, y + d): v for (x, y), v in q.px.items() if y + d <= 1}, q.glow) if d else q
def come(me, f, side=1, r=22, dy=0): f.way = lambda: (me.x + side * r, me.y + dy)
def bite(c, f, me, n=8, land=True):                  # it strikes at him, he does not care
    d = 1 if me.x > f.x else -1; f.dir = 'right' if d > 0 else 'left'
    for i in range(n): f.lean = -.14 * d * (i + 1) / n; yield
    f.lean = .32 * d; f.vx = 1.6 * d * (.4 if f.big else 1); yield
    if land and not f.hidden: me.struck(d, 1.4 if f.big else 1)
    for i in range(6): f.lean *= .7; yield
    f.lean = 0
def strike(me, f, level, size=1.0, vx=1.6, up=1.2, at=None, deg=None, **k):
    way = 1 if vx >= 0 else -1; x, y = at or (f.x - way * 4, f.y - f.lift - (11 if f.big else 8)); clap(me.c, x, f.y, f.y - y, level, deg if deg is not None else (0 if way > 0 else 180), size); f.hit(vx, up=up, scrap=size > .7, **k)
# his body, a heavy thing every time: the weight goes back, he falls into it, he is slow to get up
WIND = P(sink=2, lean=-.24, head=(-1, 0), tilt=-12, near=(-8, -9), feet=((-4, 0), (3, 0)))
LOW = P(sink=3, lean=-.12, head=(-1, 1), tilt=8, near=(-9, -3), feet=((-5, 0), (3, 0)))
FELL = P(sink=3, lean=.5, head=(2, 2), tilt=20, near=(9, -5), feet=((-7, 0), (5, 0)))
OUT = P(sink=2, lean=.34, head=(1, 1), tilt=12, near=(10, -8), feet=((-6, 0), (5, 0)))
OVER = (46, 12, -44, 0, .95); HOOK = (128, 140, 10, 0, .2); BACK = (104, 168, 226, 0, .12); SLAM = (12, 2, -12, 6, .95); RAKE = (-150, -160, -170, 0, 1); FLAT = (6, 0, -4, 0, .95)
def swing(me, a, kind='over', on=None, go=5, wind=7, pad=0, end=SLAM):
    d = me.f; L = me.level
    if kind == 'over': a.to(HOOK, wind - 3, 'both', fast=True); yield from me.play(Key(WIND, wind - 3, -2, 'both')); a.to(BACK, 3, 'both', fast=True); yield from me.play(Key(WIND, 3)); a.to(end, 3, 'into', True, on); yield from me.play(Key(FELL, 3, go, 'into')); yield from me.play(Key(FELL, 3)); pad and a.on and a.touch(pad)
    else: a.to(RAKE, wind, 'both', fast=True); yield from me.play(Key(LOW, wind, -2, 'both')); a.to((30, 20, 34, 0, .9), 4, 'line', True, on); yield from me.play(Key(OUT, 4, go, 'into')); yield from me.play(Key(OUT, 3))
def body(me, how, on, go=7):                         # the arm hangs elsewhere: shoulder, forehead, both with all his weight
    k = {'shoulder': (P(sink=2, lean=-.2, head=(-1, 0), tilt=-8, near=(-6, -4), feet=((-4, 0), (2, 0))), P(sink=2, lean=.62, head=(0, 2), tilt=18, near=(-5, -6), feet=((-8, 0), (4, 0)))),
         'head': (P(sink=0, lean=-.34, head=(-3, -1), tilt=-26, near=(-4, -2), feet=((-3, 0), (4, 0))), P(sink=4, lean=.6, head=(4, 4), tilt=40, near=(-3, -5), feet=((-6, 0), (5, 0)))),
         'fist': (P(sink=2, lean=-.2, head=(-1, 0), tilt=-8, near=(-9, -8), feet=((-4, 0), (3, 0))), P(sink=2, lean=.42, head=(1, 1), tilt=14, near=(10, -7), feet=((-6, 0), (5, 0))))}[how]
    yield from me.play(Key(k[0], 6, -2, 'both')); yield from me.play(Key(k[1], 3, go, 'into', smear=how == 'fist')); on(); me.c.dust(me.x - 5 * me.f, me.y, 5, -me.f); yield from me.play(Key(k[1], 3)); yield from me.settle(7)
def crawl(a, x, y, speed=2.2, pose=None):            # on its fingers, the rest of it dragged after
    a.way = 1 if x > a.x else -1; a.step = 1; n = 0
    while math.hypot(x - a.x, y - a.y) > speed:
        d = math.hypot(x - a.x, y - a.y); a.x += (x - a.x) / d * speed; a.y += (y - a.y) / d * speed; n += 1
        if n % 5 == 0: rut(a.c, a.x, a.y + 1, a.level, a.way, 4, 26)
        yield
    a.step = 0
def ground(a, x=None, y=None, way=1, k=0): a.old = a.pts[:]; a.blend = 7; a.x, a.y = (a.pts[-1][0] if x is None else x), (a.pts[-1][1] if y is None else y); a.mode = 'stand'; a.pin = {}; a.g = None; a.hopen = None; a.row = None; a.zz = None; a.az = 0 if way > 0 else 180; a.fast = False; a.tw = None; a.tall = k; a.pose = TALL[k]; a.calm = True; a.on = None; a.smearing = 0
TALL = ((38, 0, -44, 0, 1), (62, 0, -72, 0, 1), (74, -40, -84, 0, 1), (-84, -90, -90, 0, 1))      # crouched, on its fingers, the elbow high, upright
def rear(a, k): a.tall = k; a.to(TALL[k], 9, 'both'); a.calm = True; a.fast = False
def home(me, a, speed=3.2):
    speed = 5.2                          # it comes back to him by itself
    if a.mode != 'stand': ground(a, way=1 if me.x > a.pts[-1][0] else -1)
    a.az = 0 if me.x > a.x else 180
    while math.hypot(me.x - a.x, me.y + 1 - a.y) > 17: yield from _one(crawl(a, me.x + (10 if a.x > me.x else -10), me.y + 1, speed))
    a.hold(); a.rest(8)
def _one(g):
    try: next(g)
    except StopIteration: pass
    yield
# a It Holds On: where it hangs is the count: foot, belt, throat
SPOT = {False: ((12, 4, -4), (11, 11, 8), (5, 23, 62)), True: ((11, 4, -4), (11, 14, 4), (10, 27, 28))}
def spot(a):
    g = a.g; f = g['f']; S = SPOT[f.big]; k = g['k']; i = min(1, int(k)); u, v, w = (lerp(p, q, k - i) for p, q in zip(S[i], S[i + 1])); e = (HAND[a.level] - 8) * (.45 if k < 1.6 else .7); hop = math.sin((k % 1) * math.pi) * 1.5
    return u + e + hop, v + (e * .6 if k > 1.3 else 0), w
def latch(me, a, f, k=0):
    sd = 1 if me.x > f.x else -1; a.let(); a.g = dict(f=f, sd=sd, k=float(k)); a.row = None; f.arm = a; slow(f, k)
    a.pin = dict(hand=lambda: (f.x + sd * spot(a)[0], f.y + 1, max(2, spot(a)[1] + f.lift - f.deep)), deg=lambda: 180 - spot(a)[2] if sd > 0 else spot(a)[2], his=False); a.hopen = .34; a.open = 1; a.tense = 1
def slow(f, k): f.speed = (.3, .16, 0)[k] * (.8 if f.big else 1); f.held_ = k == 2 and not f.big
def climb(a, k, n=9):
    if a.g is None: print('nothing held', a.c.t, [(round(o.x - a.me.x), round(o.y - a.me.y), o.hidden) for o in a.c.foes]); return
    k0 = a.g['k']; a.hopen = 1; f = a.g['f']
    for i in range(n):
        if a.g is None: return
        a.g['k'] = lerp(k0, k, EASE['both']((i + 1) / n)); a.hopen = 1 if i < n - 3 else .3; yield
    if a.g is None: return
    a.g['k'] = float(k); a.tense = 1; slow(f, k); a.spark = a.c.t
def shut(me, a):                                      # heavy: his empty fist closes, and so does the other
    f = a.g['f']; k = round(a.g['k']); sd = a.g['sd']; L = a.level; c = me.c
    yield from me.play(Key(P(sink=0, lean=.04, head=(0, 0), tilt=0, near=(6, -13), feet=((-3, 0), (3, 0))), 8, how='both'), Key(P(sink=3, lean=.2, head=(1, 1), tilt=18, near=(7, -5), feet=((-4, 0), (3, 0))), 3, how='into')); a.hopen = 0; a.open = .1; a.spark = c.t - 7; a.tense = 1.5; me.c.jolt = 3; w = a.wrist(); at = (lerp(w[0], f.x, .5), f.y - w[2])
    if k == 0 or f.big and k == 1: f.sq = .86; strike(me, f, L, .8, -sd * .9, 2.4, at=at, spin=-sd * 16, stun=44); f.sq = 1
    elif k == 1: f.sq = .7; strike(me, f, L, 1, -sd * .6, 1.2, at=at, stun=50); yield; yield; f.sq = .82; yield; f.sq = 1
    else: strike(me, f, L, 1.35, -sd * .5, 0, at=at, deg=90 if not f.big else 0)
    return k
def off(a, f): slow(f, 0); f.speed = .5; f.held_ = False; ground(a, a.pts[-1][0], f.y + 1, way=1 if a.me.x > a.pts[-1][0] else -1)
def spread(c, f, foes, level, r=44):                 # level 3: what it shuts on runs over to who stands beside it, finger by finger
    for o in foes:
        if o is f or o.hidden or math.hypot(o.x - f.x, (o.y - f.y) * 1.6) > r: continue
        x0, y0, x1, y1 = f.x, f.y, o.x, o.y; seed = random.randrange(99)
        def d(k, sc, x0=x0, y0=y0, x1=x1, y1=y1, seed=seed):
            px = {}; n = round(math.hypot(x1 - x0, y1 - y0))
            for j in range(3 if k < 4 else 1):
                for i in range(n + 1):
                    q = i / n
                    if q > (k + 1) / 3 or q < (k - 3) / 5: continue
                    h = (6 + j * 7) * math.sin(q * math.pi) + 7 * (noise2(i // 4, j, seed + k // 2) - .5); px[round(lerp(0, x1 - x0, q)), round(lerp(0, y1 - y0, q) - 8 - h)] = 'W' if j < 2 else 'y'
            sc.put(Cell(ink(px), True), x0, max(y0, y1) + 2, shadow=False, z=3)
        fx(c, 8, d); w = 1 if o.x > f.x else -1; c.go(after(3, _do(lambda o=o, w=w: strike(c.me, o, level, .8, 2 * w, 2, stun=30))))
def _do(fn): fn(); yield
def under(me, a, more=()):                          # heavy held: it goes down into the grass and takes along what it holds, as deep as it hangs high
    if a.g['f'].big and abs(a.g['f'].x - me.x) < 40: yield from me.go(-15 * me.f, speed=1.6, turn=False)
    f = a.g['f']; k = round(a.g['k']); deep = ((8, 15, 26) if not f.big else (8, 10, 12))[k]; c = me.c; L = a.level; hole(c, f.x + (7 if more else 0), f.y + 1, (17 if L < 3 else 21) + 3 * f.big + 11 * bool(more), L, 66 if k == 2 else 50); [(setattr(o, 'way', None), setattr(o, 'held_', True), setattr(o, 'vx', 0)) for o in more]; f.held_ = True; f.way = None; f.vx = 0; a.hopen = .2; far = a.pts[0]
    keys.press('heavy', k + 1); yield from me.play(Key(P(sink=1, lean=.1, head=(0, 0), tilt=4, near=(8, -9), feet=((-3, 0), (3, 0))), 6, how='both')); press = P(sink=4, lean=.5, head=(2, 2), tilt=22, near=(7, -1), feet=((-6, 0), (4, 0))); n = 22 if k == 2 else 14; x0, z0 = f.x, a.pts[-1]
    me.calm = False; p0 = me.p; a.pin['root'] = lambda: far
    for i in range(n):
        q = (i + 1) / n; me.p = p0.mix(press, min(1, q * 1.6)); f.deep = deep * EASE['both'](q); f.x = x0 + (i % 4 < 2); [(setattr(o, 'deep', deep * EASE['both'](max(0, q * 1.2 - .2))), setattr(o, 'stunned', 20), setattr(o, 'x', lerp(o.x, f.x + 12, .06)), setattr(o, 'y', lerp(o.y, f.y, .06))) for o in more]; far = (lerp(far[0], f.x, .12), lerp(far[1], f.y + 1, .12), max(1, far[2] * .9)); a.spark = c.t if i % 9 == 0 else a.spark
        if i % 4 == 0: c.burst('dirt', f.x + random.uniform(-9, 9), f.y + 1, 1, 3, 1.4, None, 360, lift=1.6, shape='chip', rest=18, glow=False)
        if (i + 1) % max(1, n // (k + 1)) == 0: keys.stage(min(k + 1, (i + 1) // (n // (k + 1))))
        yield
    f.x = x0
    if k == 2 and not f.big:
        f.hidden = True; [setattr(o, 'hidden', True) for o in more]; rim = f.y + 1 + (17 if L < 3 else 21 + 11 * bool(more)) * .46; w = 1 if f.x > me.x else -1; rx = f.x - 2 * w; c.thud(f.x, f.y + 1, .9); c.burst('steel', f.x, f.y + 1, 2, 7, 1.4, None, 360, lift=2.6, shape='shard', rest=14, streak=0, life=24); keys.let('heavy')
        a.mode = 'stand'; a.g = None; a.pin = {}; a.row = None; a.old = None; a.spark = -99; a.x, a.y = rx - 5 * w, rim + 8; a.claw = [rx, rim, w, 0]; a.grip_ = 0
        for i in range(7): yield                     # nothing, then the fingers
        for i in range(4): a.claw[3] = .62 * EASE['out']((i + 1) / 4); yield
        c.burst('dirt', rx - 7 * w, rim + 8, 1, 6, 1.3, None, 360, lift=1.4, shape='chip', rest=16, glow=False); me.c.go(me.play(Key(P(sink=3, lean=.2, head=(1, 1), tilt=12, near=(6, -4), feet=((-5, 0), (4, 0))), 10, how='both')))
        for i in range(6): a.grip_ = (i + 1) / 6; yield
        palm_(c, rx - 5 * w, rim + 5, L, 90 + 38 * w, .8)
        for i in range(8): a.claw[3] = lerp(.62, 1, EASE['both']((i + 1) / 8)); i % 3 == 0 and rut(c, rx - 8 * w, rim + 9, L, -w, 5, 30); yield
        a.claw = None; a.x, a.y = rx - 4 * w, rim + 5; a.flat = None; a.tall = 0; a.pose = TALL[0]; a.az = 180 if w > 0 else 0; a.old = [(rx, rim, 1)] * len(a.pts); a.blend = 7; a.way = -w
    else: strike(me, f, L, .9, 0, 0, stun=40); f.stuck = True; f.stunned = 60; keys.let('heavy'); yield from me.play(Key(press, 4)); ground(a, a.pts[-1][0], f.y + 1, way=1 if me.x > a.pts[-1][0] else -1)
def a_light(level):
    L = level; c, me, a = begin(level, 84, 62); D = {1: 30, 2: 38, 3: 48}[L]; f = F(c, 84 + D + 12, 62, dir='left'); g = F(c, 6 if L > 1 else -30, 63, dir='right'); come(me, f, 1, D); g.hidden = L == 1
    def go():
        keys.say('light: the hand takes its foot, and it is slow'); yield from me.stand(9); keys.tap('light'); yield from swing(me, a, 'over', lambda q: (strike(me, q, L, .8, .7, .6, stun=8), latch(me, a, q, 0))); yield from me.settle(6); come(me, f, 1, 20); f.speed = .3
        yield from me.go(f.x - me.x - 24, hold=dict(near=(1, -3))); me.p = me.rest; yield from me.stand(3); keys.say('light again: his shoulder, and the hand climbs'); keys.tap('light'); yield from body(me, 'shoulder', lambda: (strike(me, f, L, .7, 1.6, 0, stun=10), c.go(climb(a, 1))), 6)
        come(me, g, -1, 34); g.speed = .7
        if L > 1: yield from me.stand(3); keys.say('a third: his forehead, and it has the throat'); keys.tap('light'); yield from body(me, 'head', lambda: (strike(me, f, L, .8, .9, 0, stun=12), c.go(climb(a, 2))), f.x - me.x - 15); yield from me.stand(4)
        else: yield from me.stand(8)
        keys.say(('light held: he drags away what it holds', 'light held: he drags it, and slings it round', 'light held: he drags it, and brings it down')[L - 1]); keys.press('light'); keys.stick(-1)
        if L == 3: yield from drag(me, a, f, -16); keys.let('light'); keys.stick(); yield from hurl(me, a, f, g)
        elif L == 2: yield from drag(me, a, f, -26); keys.let('light'); keys.stick(); yield from sling(me, a, f)
        else: yield from drag(me, a, f, -34); keys.let('light'); keys.stick(); off(a, f); f.wreck(1.5); c.thud(f.x, f.y, .7); me.p = me.rest; yield from me.stand(5); yield from home(me, a)
        yield from me.stand(6); yield from me.go(84 - me.x, speed=1.8); me.dir = 'right'; yield from me.stand(16)
    return film(c, go())
TURN = {0: ('right', (9, -4)), 1: ('down', (-8, -2)), 2: ('left', (9, -4)), 3: ('up', (8, -4))}
def round_(me, a, a0, a1, n, how='into', each=None):  # he hauls it round himself, feet under him, the arm low over the grass
    a.fast = True
    for i in range(n):
        az = lerp(a0, a1, EASE[how]((i + 1) / n)); a.spin = az; q = round((az % 360) / 90) % 4; me.dir, h = TURN[q]; me.p = P(sink=3, lean=.3 if q % 2 == 0 else 0, head=(1, 1) if q % 2 == 0 else (0, 1), tilt=14, near=h, feet=((-4, 0), (4, 0)) if i % 6 < 3 else ((-2, 0), (5, 0))); a.smearing = 2
        if each: each(az)
        if i % 3 == 0: x, y, _ = a.wrist(); rut(me.c, x, y, a.level, 1 if math.sin(math.radians(az)) * (a1 - a0) < 0 else -1, 6, 30); me.c.burst('turf', x, y, 1, 2, 1.6, None, 360, lift=1.2, shape='leaf', rest=12, glow=False)
        yield
    a.spin = None; a.az = a1 % 360; a.fast = False
def swept(a, az, done, pad=9, was=None):             # whom the arm went over since the last frame
    r0 = a.root(); out = []; R = sum(a.len) + HAND[a.level] + pad; was = az if was is None else was
    for o in a.c.foes:
        dx, dy = o.x - r0[0], (o.y - r0[1]) / .55; d = math.hypot(dx, dy); q = wrap(math.degrees(math.atan2(dy, dx)) - (az + was) / 2)
        if not o.hidden and o not in done and 8 < d < R and abs(q) < 9 + abs(az - was) / 2: done.add(o); out.append(o)
    return out
def sling(me, a, f):
    c = me.c; L = a.level; f.grip = True; a.g = None; way = 1 if f.x > me.x else -1; a.hold(); a.pose = (8, 0, -6, 0, .2); a.hopen = .2; a.ang = [0] * a.n; a0 = 0 if way > 0 else 180; a.spin = a0; done = {f}
    def each(az):
        x, y, u = a.wrist(); f.x, f.y = x + 7 * math.cos(math.radians(az)), y + 3 * math.sin(math.radians(az)); f.lift = 2; f.turn = az + 150; f.stunned = 6
        for o in swept(a, az, done, 12): strike(me, o, L, 1.2, -2.4 * way, 2.4, stun=40); c.go(after(9, _do(lambda o=o: o.wreck(1.6))))
    yield from me.play(Key(P(sink=4, lean=-.2, head=(0, 1), tilt=8, near=(9, -4), feet=((-3, 0), (5, 0))), 5, how='both')); yield from round_(me, a, a0, a0 + 180 * way, 13, 'both', each); f.grip = None; f.turn = 0; f.lift = 0; c.thud(f.x, f.y, .9); f.wreck(1.7, way=-way); a.hopen = None; yield from me.play(Key(me.p, 5)); a.rest(10); yield from me.settle(9)
def hurl(me, a, f, g):                               # by the throat, over himself, on to the next
    c = me.c; L = a.level; w = -a.g['sd'] * me.f; me.dir = 'left' if me.x < g.x and 0 else me.dir; back = -me.f if (f.x - me.x) * me.f > 0 else me.f; me.dir = 'right' if f.x > me.x else 'left'; a.g = None; a.hold(); a.az = a.azto(); a.pose = (30, 10, -10, 0, .2); a.hopen = .2; a.ang = [l3(a.pose, q) for q in a.f_()]; f.grip = True; f.spin = 0
    def carry():
        while f.grip: x, y, u = a.wrist(); f.x, f.lift = x + 6 * math.cos(math.radians(a.hdeg)), max(0, u - 9); f.turn = (wrap(a.hdeg if me.f > 0 else 180 - a.hdeg) + 40) * me.f; f.stunned = 5; yield
    c.go(carry()); yield from me.play(Key(P(sink=4, lean=.3, head=(1, 2), tilt=16, near=(7, -3), feet=((-5, 0), (5, 0))), 7, how='both')); a.to((130, 156, 186, 0, .2), 8, 'into', True)
    yield from me.play(Key(P(sink=0, lean=-.1, head=(-1, 0), tilt=-10, near=(0, -18), feet=((-4, 0), (4, 0))), 5, how='line'), Key(P(sink=4, lean=-.42, head=(-3, 1), tilt=-20, near=(-9, -8), feet=((-5, 0), (5, 0))), 6, how='into')); c.stop = 3
    f.grip = None; f.lift = 0; f.turn = 0; x = f.x; w = -me.f; palm_(c, x, f.y + 3, L, 180, 1.4); clap(c, x, f.y, 6, L, 0 if w > 0 else 180, 1.35, z=-2); c.thud(x, f.y + 1, 1.4); f.wreck(1.8, way=w * 1.7)
    if abs(g.x - x) < 34: c.go(after(2, _do(lambda: g.wreck(1.8, way=w * 1.8)))); g.hit(2 * w)
    a.hopen = None; yield from me.play(Key(P(sink=4, lean=-.42, head=(-3, 1), tilt=-20, near=(-9, -8), feet=((-5, 0), (5, 0))), 6)); me.dir = 'right' if w > 0 else 'left'; me.p = P(sink=4, lean=.42, head=(3, 1), tilt=20, near=(9, -8), feet=((-5, 0), (5, 0))); a.az = a.azto(); a.pose = (20, 0, -20, 0, 1); a.ang = [180 - q for q in a.ang]; a.rest(12); yield from me.settle(12)
def drag(me, a, f, dx, other=None):                  # he has the loose end, the foe comes along on its back
    c = me.c; L = a.level; way = sgn(dx); f.way = None; f.held_ = True; p0 = a.pts[0]; k = [0.0]; a.row = None
    a.pin['root'] = lambda: tuple(lerp(u, v, min(1, k[0])) for u, v in zip(p0, a.root())); a.pin['his'] = True; turn0 = f.turn; f.spin = 0; hitset = set(); x1 = me.x + dx; me.calm = False
    if me.f != way: me.dir = 'right' if way > 0 else 'left'
    reach_ = sum(a.len) * .86; g = me.go(dx, speed=1.25, hold=dict(near=(-6, -5), lean=.34, tilt=16)); n = 0
    a.g['sd'] = -a.g['sd'] if (me.x > f.x) != (a.g['sd'] > 0) and 0 else a.g['sd']
    for _ in g:
        n += 1; k[0] += .14; s_ = f.x - me.x; d = abs(s_); want = reach_ + (15 if L == 1 else 6)
        if d > want: f.x = me.x + sgn(s_) * lerp(d, want, .5)
        if way * s_ > 6: f.x += way * 0
        f.turn += (sgn(s_) * 150 - f.turn) * .16; f.lift = max(0, 3 * math.sin(min(1, n / 9) * math.pi)); f.stunned = 9; f.vx = f.vu = 0
        if n % 4 == 0 and n > 6: rut(c, f.x, f.y + 1, L, way, 6, 30); c.burst('dirt', f.x, f.y, 1, 2, 1, 0 if way < 0 else 180, 90, lift=1, shape='chip', rest=10, glow=False)
        for o in c.foes:
            if o is not f and not o.hidden and o not in hitset and n > 8 and abs(o.x - f.x) < 17 and abs(o.y - f.y) < 9: hitset.add(o); strike(me, o, L, 1.1, way * 2.4, 2.4, spin=way * 20, stun=30); f.hit(way * .2, scrap=False)
        yield
def close_(me, q, D):                                # till it stands before him at the length of the arm
    for _ in range(40 if q.way else 0):
        d = abs(q.x - me.x)
        if d <= D + 4: break
        yield
    d = abs(q.x - me.x)
    if d > D + 4: yield from me.go((d - D) * sgn(q.x - me.x), speed=1.6)
    if (q.x > me.x) != (me.f > 0): me.dir = 'right' if q.x > me.x else 'left'
    yield from me.stand(2)
def a_heavy(level):
    L = level; c, me, a = begin(level, 38, 62); D = {1: 30, 2: 38, 3: 48}[L]; f = F(c, 40 + D, 62, dir='left'); g = F(c, 144, 74, dir='left'); h = F(c, 160, 50, dir='left'); g.speed = h.speed = .6; h.hidden = L < 3; g.hidden = L == 2; g.way = lambda: (me.x + 62, 68)
    def take(q): return lambda o: (strike(me, o, L, .7, .5, .4, stun=8), latch(me, a, o, 0)) if o is q and a.g is None else None
    def step(q, n): yield from (me.go(q.x - me.x - 21, speed=1.9) if q.x - me.x > 23 else me.stand(2)); q.stunned = 0; keys.tap('light'); yield from body(me, ('shoulder', 'head')[n - 1], lambda: (strike(me, q, L, .6, 1.4, 0, stun=30), c.go(climb(a, n, 7))), 6 if n < 2 else 8)
    def go():
        keys.say('light: the hand has its foot'); yield from me.stand(4); keys.tap('light'); yield from swing(me, a, 'over', take(f)); yield from me.settle(5); f.way = None; g.way = lambda: (f.x + 24, 74); h.way = lambda: (f.x + 27, 50)
        keys.say('heavy: it closes. at the foot it only trips' if L < 3 else 'heavy: it closes, and runs on to the next'); yield from me.stand(5 if L < 3 else 2); keys.tap('heavy')
        if L == 3: c.go(after(11, _do(lambda: spread(c, f, [g, h], L))))
        yield from shut(me, a); a.hopen = .3; yield from me.play(Key(me.p, 4)); yield from me.settle(5); keys.say('light, light: it climbs' if L > 1 else 'light: it climbs to the belt')
        yield from step(f, 1)
        if L > 1: yield from step(f, 2)
        if L < 3: yield from me.stand(3)
        if L == 1:
            keys.say('heavy: at the belt it crushes'); keys.tap('heavy'); yield from shut(me, a); yield from me.play(Key(me.p, 5)); heap(c, f, 12, 24); ground(a, way=-1); g.way = lambda: (me.x + D, 62); g.speed = 1.2; yield from me.settle(6); yield from home(me, a, 3.6); yield from close_(me, g, D); keys.say('light: the next one, by the foot'); keys.tap('light'); yield from swing(me, a, 'over', take(g)); g.way = None; yield from me.settle(5)
        keys.say(('heavy held: it pulls it into the grass, stuck', 'heavy held: it takes it down into the grass', 'heavy held: down with it, and who stands by')[L - 1]); more = [o for o in (g, h) if L == 3 and not o.hidden and abs(o.x - f.x) < 36]
        yield from under(me, a, more=more); yield from me.play(Key(me.p, 4)); yield from me.settle(7); g.wreck(1.4) if L == 1 else None; yield from home(me, a, 3.4); yield from me.go(38 - me.x, speed=2.3 if L < 3 else 3); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
def _melt(c, g, L): yield from wait(4); heap(c, g, 10, 20)
# b Arm's Length: each pull puts one more pale joint into it, that is the count; the snap or the sweep spends them all
MAX = {1: 3, 2: 4, 3: 5}
HAUL = P(sink=3, lean=-.36, head=(-2, 1), tilt=-10, near=(8, -7), feet=((-1, 0), (7, 0)))
def long_(a): n = a.notch; q = REST[a.level]; return (q[0] + 14 * n, q[1] + 5 * n, q[2] - 4 * n, *q[3:]) if a.level == 1 else (q[0] - 5 * n, q[1] - 9 * n, q[2] + 4 * n, *q[3:])
def carry(a, n=9): a.to(long_(a), n); a.calm = True; a.on = None; a.fast = False
def seize(me, a, f): latch(me, a, f, 0); f.held_ = True; a.pin['root'] = a.root; a.pin['his'] = True; a.old = None
def crack(c, p, level):                              # a joint comes out: four white splinters off it, no ball
    def d(k, sc):
        px = {}; r0, r1 = ((1, 5), (2, 7), (4, 8), (6, 8))[k]
        for j, a in enumerate((-62, -118, 58, 122)):
            for i in range(r0, r1 + (level > 1) + (j == 0)):
                X, Y = math.cos(math.radians(a)) * i, math.sin(math.radians(a)) * i; px[round(X), round(Y)] = 'W' if k < 2 else 'y'
                if i < r1 - 2: px[round(X) + 1, round(Y)] = 'W' if k < 2 else 'y'
        sc.put(Cell(ink(px), True), p[0], p[1] + 3, lift=p[2] + 3, shadow=False, z=3)
    fx(c, 4, d); c.burst('Wye', p[0], p[1] + 1, p[2], 3, 1.5, -90, 160, lift=1.6, life=14, shape='shard', streak=0)
def give(me, a):                                     # it gives: a length of bone slides out between
    if a.notch < MAX[a.level]: a.grow(1); crack(me.c, a.pts[2], a.level); a.spark = me.c.t; me.jolt = 2; me.jway = me.f
def pulled(me, a, f, most=9, slide=0.0, speed=1.6, beat=8, end=5, with_=()):      # what it has hold of wants away: at every end of the arm one more joint comes out, most of them; then he hangs on
    d = 1 if f.x > me.x else -1; p0 = me.p; me.calm = False; got = n = 0; still = 0; wait_ = 2; haul_ = HAUL if a.level > 1 else P(sink=2, lean=-.36, head=(-2, 1), tilt=-10, near=(8, -11), feet=((-1, 0), (7, 0))); off_ = [(o, o.x - f.x) for o in with_]
    for o in (f, *with_): o.way = None; o.dir = 'right' if d > 0 else 'left'; o.looks = False; o.stunned = 0; o.held_ = True
    while still < end and n < 90:
        n += 1; me.p = p0.mix(haul_, min(1, n / 6)); room = sum(a.len) * .98 - abs(f.x - me.x) + 20; full = got >= most or a.notch >= MAX[a.level]; wait_ -= 1; f.steps += 2; f.lean = .16 * d
        if room > 0: f.x += min(speed, room) * d
        elif not full and wait_ <= 0: give(me, a); got += 1; wait_ = beat
        elif slide:
            me.x += slide * d; f.x += slide * d
            if n % 4 == 0: rut(me.c, me.x + 6 * me.f, me.y + 1, 1 if a.level == 1 else 2, d, 5, 30); me.c.dust(me.x + 7 * me.f, me.y, 4, d)
        for o, w in off_: o.x = f.x + w; o.steps += 2; o.lean = .16 * d
        still += full and room <= 0; me.tremble = 1 if room <= 1 else 0; yield
    me.tremble = 0
    for o in (f, *with_): o.lean = 0; o.looks = True
def loose(me, a, f): a.ride = (); a.hold(); carry(a, 9); f.held_ = False; f.speed = .5; f.way = None
def snap(me, a, foes=None, dead=False):              # heavy: out to its whole length, and back to the old one, through all that stands there
    c = me.c; L = a.level; n = a.notch; hit_ = set(); fr = []
    a.to((60, 90, 130, 0, 1), 8, 'both', fast=True); yield from me.play(Key(WIND, 8, -2, 'both')); a.to(FLAT, 4, 'into', True); yield from me.play(Key(FELL, 4, 4, 'into')); yield from me.play(Key(FELL, 3)); a.hopen = .15; a.tense = 1.5; a.spark = c.t
    def back(o): hit_.add(o); near_ = abs(o.x - me.x) < 36 and not o.big; strike(me, o, L, (.6 if near_ else .75) + .08 * n, (.5 if near_ else -1.1) * me.f, 2.2 + .25 * n, vy=-1.5 if near_ else .5, spin=-me.f * 18, stun=46); fr.append(o)
    a.on = back; a.hitset = set(); a.smearing = 99; k = 0; me.p = FELL
    pull_ = P(sink=3, lean=-.4, head=(-3, 0), tilt=-18, near=(-6, -8), feet=((-3, 0), (6, 0)))
    while a.notch: a.shrink(); k += 1; me.p = FELL.mix(pull_, min(1, k / max(1, n) * 1.2)); a.touch(3); yield
    a.on = None; a.smearing = 2; c.thud(me.x + me.f * 22, me.y, .8); clap(c, me.x + me.f * (sum(a.len) + 8), me.y, 7, L, 180 if me.f > 0 else 0, .8 + .1 * n, z=-2)
    if dead or n > 2: c.go(after(8, _do(lambda: [o.wreck(1.5) for o in fr if not o.big])))
    a.hopen = None; yield from me.play(Key(pull_, 5)); a.rest(10); yield from me.settle(9)
def sweep(me, a, turn=360):                          # heavy held: it lies out at full length, then round once, low, through the legs
    c = me.c; L = a.level; n = a.notch; w = me.f; a0 = 0 if w > 0 else 180; done = set(); a.to((10, -6, -4, 0, 1), 9, 'both'); a.fast = False; low = P(sink=4, lean=-.1, head=(0, 2), tilt=16, near=(9, -4), feet=((-4, 0), (6, 0))); last = [a0]; keys.press('heavy', max(1, n)); yield from me.play(Key(low, 9, how='both'))
    for i in range(1, max(1, n) + 1): keys.stage(i); a.spark = c.t; a.tense = 1; x, y, _ = a.wrist(); c.burst('turf', x, y, 1, 3, 1.4, None, 360, lift=1.2, shape='leaf', rest=10, glow=False); me.tremble = 1; yield from me.play(Key(low, 3))
    me.tremble = 0; keys.let('heavy')
    def each(az):
        was, last[0] = last[0], az
        for o in swept(a, az, done, was=was): d = 1 if o.x > me.x else -1; strike(me, o, L, .55 + .08 * n, 1.8 * d, 2.8, spin=d * 22, stun=50); (c.go(after(13, _do(lambda o=o: o.wreck(1.5)))) if n > 2 and not o.big else None)
    yield from round_(me, a, a0, a0 + turn, 13 if turn < 300 else 19 if turn < 500 else 27, 'both', each); me.dir = 'right' if (a.az % 360 < 90 or a.az % 360 > 270) else 'left'
    while a.notch: a.shrink(); yield
    a.rest(10); yield from me.settle(9)
def throw(me, a, f, tap=True, past=None, through=None, more=()):      # he throws it out: over the back of one (past), or right through him (through), on to f; more: who is taken with f
    tap and keys.tap('light'); a.ride = ()
    def on(o):
        if o is through: strike(me, o, a.level, .8, .5, 2.6, vy=-1.5, stun=60, spin=14); me.c.go(after(18, _do(lambda: o.wreck(1.5)))); return
        if a.g is None and a.mode == 'held' and o is f:
            strike(me, o, a.level, .6, .3, 0, stun=4); seize(me, a, o); more and (a.pin.update(hand=lambda: (o.x - me.f * 15, o.y + 6, 7)), setattr(a, 'hopen', .8)); [strike(me, q, a.level, .5, .3, 0, stun=4) for q in more]
            if past: a.ride = (past,); past.sq = .8; past.held_ = True; past.way = None; past.flash = 1
    yield from swing(me, a, 'over', on, wind=7, pad=9, end=OVER if past else SLAM)
    if a.g is None: print('missed', me.c.t, round(f.x - me.x), round(a.tip()[0] - me.x))
def b_light(level):
    L = level; c, me, a = begin(level, 40, 62); D = sum(SEGS[L]) + HAND[L] + 14; f = F(c, 40 + D, 62, dir='left'); g = F(c, 138 + 6 * L, 62, dir='left'); g.speed = 1; g.way = lambda: (40 + D + 26, 62); h = F(c, 186, 74, dir='left'); h.hidden = L < 3; h.speed = 1.7; h.way = lambda: (g.x - 1, g.y + 12)
    def go():
        keys.say('light: it grips, and gives one joint'); yield from me.stand(6); yield from throw(me, a, f); yield from pulled(me, a, f, 1); loose(me, a, f); yield from me.settle(8); f.speed = 1.2; g.speed = 1.2; f.stunned = 0; A, B = {1: (25, 43), 2: (34, 55), 3: (48, 69)}[L]; f.way = lambda: (40 + A, 57); g.way = lambda: (40 + B, 63 - 4 * (L == 3))
        keys.say(('one longer: over the first, to the far one', 'one longer: through the first, to the next', 'one longer: over the first, and it has two')[L - 1]); yield from me.stand(18)
        if L == 2:
            yield from throw(me, a, g, through=f); yield from pulled(me, a, g, 1); loose(me, a, g); yield from me.settle(7); f.way = None; g.way = lambda: (me.x + sum(a.len) + 22, 62); g.speed = .6; yield from me.stand(6); keys.say('light held: he hangs on, joint after joint'); keys.press('light'); yield from throw(me, a, g, False); more = ()
        else: keys.press('light'); more = (h,) if L == 3 else (); yield from throw(me, a, g, False, past=f, more=more)
        L != 2 and keys.say('light held: he hangs on, joint after joint'); yield from pulled(me, a, g, 9, .6 if L > 1 else .35, 1.6, 9, 12, more); keys.let('light'); loose(me, a, g); f.sq = 1; f.held_ = False; [setattr(o, 'held_', False) for o in more]; f.way = None; yield from me.settle(9)
        L == 1 and (setattr(g, 'way', lambda: (me.x + 42, 62)), setattr(g, 'speed', 1.2)); yield from (me.go(-10, speed=1.8, turn=False) if L != 2 else me.stand(4)); keys.say('it stays long. a heavy spends it' if L < 3 else 'it stays long. a heavy spends all of it'); yield from me.stand(10); keys.tap('heavy'); yield from snap(me, a, dead=True); [heap(c, o, 12, 14) for o in (f, g, h) if not o.hidden and o.hits > 1 and o.stunned > 0]; yield from me.go(40 - me.x, speed=1.8) if abs(me.x - 40) > 3 else me.stand(1); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
def b_heavy(level):
    L = level; c, me, a = begin(level, 62, 62); D = sum(SEGS[L]) + HAND[L] + 14; f = F(c, 62 + D, 62, dir='left'); g = F(c, 160 + 6 * L, 46, dir='left'); h = F(c, -8, 66, dir='right'); g.speed = h.speed = .7; g.way = lambda: (62 + D + 20, 46); h.way = lambda: (30, 67)
    def go():
        keys.say('light held: joint after joint comes out'); yield from me.stand(4 if L < 3 else 2); keys.press('light'); yield from throw(me, a, f, False); yield from pulled(me, a, f, 9, 0, 2.1, 5 if L < 3 else 4, 3); keys.let('light'); g.speed = 1.6; g.way = lambda: (f.x - 16, 59); loose(me, a, f); yield from me.settle(8 if L < 3 else 5)
        keys.say('heavy: it snaps back, through both of them'); keys.tap('heavy'); q = F(c, 200, 62, dir='left'); q.way = lambda: (62 + D + 38, 62); q.speed = 1.6; e = F(c, 214, 76, dir='left'); e.speed = 1.2; e.way = lambda: (62 + D + 10, 77); yield from snap(me, a, dead=True); f.way = None; i = 0; q.way = lambda: (me.x + D, 62); q.speed = 2
        while abs(q.x - me.x) > D + 4 and i < 30: i += 1; yield
        keys.say('light held: as long as it goes, once more'); keys.press('light'); yield from throw(me, a, q, False)
        if a.g: yield from pulled(me, a, q, 9, 0, 2.4, 5 if L < 3 else 4, 3 if L < 3 else 1); loose(me, a, q); q.way = lambda: (me.x + 40, 60)
        keys.let('light'); keys.say(('heavy held: half a round, through the legs', 'heavy held: once round, through the legs', 'heavy held: twice round, and nobody stands')[L - 1]); yield from sweep(me, a, (180, 360, 720)[L - 1]); yield from me.go(62 - me.x, speed=1.8 if L < 3 else 3) if abs(me.x - 62) > 3 else me.stand(1); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
# c The Other One: it stands in the grass on its own fingers. How high it has got up is the count; his empty sleeve points to where it is
def down(me, a, dist):                               # heavy, the arm in his hand: he bends and sets it down
    a.to((20, -10, -60, 0, 1), 8, 'both'); yield from me.play(Key(P(sink=4, lean=.42, head=(1, 2), tilt=20, near=(9, -3), feet=((-5, 0), (4, 0))), 9, how='both')); palm_(me.c, a.wrist()[0] + 4 * me.f, me.y + 2, a.level, 0 if me.f > 0 else 180, .8)
    ground(a, way=me.f); me.sleeve.pull = lambda: (a.x, a.y - 8); c = me.c; go_ = crawl(a, me.x + dist * me.f, me.y + 1, 3 if dist < 64 else 4.4); c.go(go_); yield from me.settle(8); a.speed_ = None
def nip(a, f, k=None, n=5, size=.8):                 # it lets the ground go and closes on what is before it
    d = 1 if f.x > a.x else -1; x0 = a.x; a.az = 0 if d > 0 else 180
    for i in range(5): a.x = x0 - 3 * d * (i + 1) / 5; a.flat = (-60 if d > 0 else 240) if i > 1 else None; a.hopen = 1; a.tall = max(a.tall, .5) + .4; yield
    a.smearing = 6; w = a.high_()
    for i in range(3): a.x = lerp(x0 - 3 * d, f.x - d * (12 + (HAND[a.level] - 8) * .5), (i + 1) / 3); a.flat = -8 if d > 0 else 188; a.fast = True; yield
    a.fast = False; a.hopen = .1; a.tense = 1.2; strike(a.me, f, a.level, size, .5 * d, .4, at=(a.x + d * 9, f.y - 9), stun=22)
    for _ in range(3): yield
    a.flat = None; a.hopen = 1; a.smearing = 0
    if k is not None: rear(a, k)
    for i in range(5): a.x += (x0 - a.x) * .36; yield
def both(me, a, f, how, k):                          # light: both strike where they stand; it has its back to one of them
    keys.tap('light'); c = me.c; f.looks = False; f.way = None; f.dir = 'right' if me.x > f.x else 'left'; c.go(after(5, nip(a, f, k)))
    yield from body(me, how, lambda: (strike(me, f, 1, .55, 1.2 * me.f, 0, stun=6), setattr(f, 'dir', 'left' if me.x > f.x else 'right')), 7)
def timber(me, a, foes, d=None, kill=False):         # level 3, upright: it comes down like a tree on what stands under it, and lies there
    c = me.c; d = d or (1 if me.x > a.x else -1); a.az = 0 if d > 0 else 180; a.to((-176, -178, -178, 0, 1), 8, 'into'); a.fast = True; yield from wait(9); a.fast = False; x = a.pts[0][0]; c.thud(x, a.y, 1.2); c.stop = 2; a.fallen = True
    for f in foes:
        if not f.hidden and min(x, a.x) - 12 < f.x < max(x, a.x) + 12 and abs(f.y - a.y) < 14: strike(me, f, a.level, .7, .4 * d, 0, stun=40, deg=90); f.sq = .6; kill and c.go(after(9, _do(lambda f=f: f.wreck(1.4, way=.5 * d))))
    for i in range(3): rut(c, a.x + d * (10 + i * 12), a.y + 2, a.level, d, 9, 36)
def shutin(me, a, k):                                # heavy, the arm in the grass: they come together, all between is crushed
    c = me.c; L = a.level; d = 1 if a.x > me.x else -1; keys.tap('heavy'); me.dir = 'right' if d > 0 else 'left'; yield from me.play(Key(P(sink=2, lean=-.22, head=(-1, 0), tilt=-10, near=(-6, -7), feet=((-4, 0), (3, 0))), 8, -2, 'both'))
    if L == 3 and k >= 3: yield from timber(me, a, c.foes)
    lie = [f for f in c.foes if not f.hidden and min(me.x, a.x) - 4 < f.x < max(me.x, a.x) + 4 and abs(f.y - me.y) < 13]; m = sum(f.x for f in lie) / len(lie) if lie else (me.x + a.x) / 2; x0, x1 = a.x, m + d * 13; a.az = 180 if d > 0 else 0; a.tall = 0; a.hopen = 1; a.smearing = 0 if a.fallen else 9; a.flat = None if a.fallen else 180 if d > 0 else 0
    if a.fallen: a.az = 180 if d > 0 else 0; a.zz = -6; a.step = 1      # felled it stays down and is shoved in under them
    else: a.pose = TALL[0]
    [(setattr(f, 'way', None), setattr(f, 'held_', True)) for f in lie]; n = 6; fall_ = P(sink=3, lean=.62, head=(1, 2), tilt=20, near=(6, -8), feet=((-8, 0), (5, 0))); y0 = me.x; to = m - 15 * d; me.calm = False; p0 = me.p
    for i in range(n):
        q = EASE['into']((i + 1) / n); me.p = p0.mix(fall_, q); me.x = lerp(y0, to, q); a.x = lerp(x0, x1, q)
        for f in lie: f.x += (m - f.x) * .22; f.sq = 1 - .3 * q
        yield
    me.z = 14; a.hopen = 0; a.spark = c.t; a.tense = 2; c.stop = max(c.stop, 2); clap(c, m, me.y, 9, L, 180 if d > 0 else 0, (.8, 1.05, 1.25)[L - 1] + .1 * k, z=-2 if k > 1 else 3); c.thud(m, me.y + 1, .7 + .2 * k); palm_(c, m, me.y + 3, L, 180 if d > 0 else 0, 1 + .15 * k)
    for f in lie: f.sq = 1; f.held_ = False; f.looks = True; (f.wreck(1.4 + .2 * k, way=1.3 * (1 if f.x >= m else -1)) if k > 0 and not f.big else f.hit(d * .5, up=1.5, stun=50)); f.hits += 0
    yield from me.play(Key(fall_, 6)); me.sleeve.pull = None; a.hold(); a.rest(10); yield from me.settle(10); me.z = 0
def haul(me, a, stages=1):                           # heavy held: the hand digs in, and his empty sleeve drags him to it, on his face, through everybody. He lies over all of it
    c = me.c; L = a.level; d = 1 if a.x > me.x else -1; me.dir = 'right' if d > 0 else 'left'; keys.press('heavy', L); hole(c, a.x + 2 * d, a.y + 1, 7 + 2 * L, L, 66); a.az = 0 if d > 0 else 180; rear(a, 1); a.fast = False; taut = P(sink=2, lean=.5, head=(2, 1), tilt=10, near=(-5, -5), feet=((-7, 0), (2, 0)))
    for i in range(L): c.burst('dirt', a.x, a.y + 1, 2, 5, 1.6, None, 360, lift=2, shape='chip', rest=16, glow=False); a.tall = -1.5 * (i + 1); keys.stage(i + 1); me.tremble = i % 2; yield from me.play(Key(taut, 6, 1, 'both'))
    me.tremble = 0; keys.let('heavy'); x0, x1 = me.x, a.x - 15 * d; n = max(6, round(abs(x1 - x0) / 5)); me.calm = False; done = set(); flat_ = P(sink=3, lean=.34, head=(3, -1), tilt=0, near=(-7, -4), feet=((-8, 0), (-3, 0)), fall=44); p0 = me.p; me.z = 24; side = 1
    for i in range(n):
        q = (i + 1) / n; me.p = p0.mix(flat_, min(1, q * 3)); me.x = lerp(x0, x1, q); rut(c, me.x - 6 * d, me.y + 1, 2 if L < 3 else 3, d, 9, 36); c.dust(me.x - 8 * d, me.y, 5, -d)
        for f in c.foes:
            if not f.hidden and f not in done and abs(f.x - me.x - 6 * d) < 14 and abs(f.y - me.y) < 14:
                done.add(f); w = sgn(f.y - me.y + .1); clap(c, f.x, f.y - 6, 12, L, -90 if w < 0 else -60 if d > 0 else -120, .75, z=-6); f.hit(-.4 * d if w < 0 else -2.7 * d, up=3.4 + .4 * L if w < 0 else 2, vy=-1.5 if w < 0 else 1.1, spin=20 * d, stun=50); f.z = -8 if w < 0 else 0; (c.go(after(15, _do(lambda f=f: f.wreck(1.4, way=.6 * d)))) if L > 1 and not f.big else None)
        yield
    c.thud(me.x + 6 * d, me.y + 1, .8); yield from me.play(Key(flat_, 5), Key(P(sink=4, lean=.3, head=(2, 1), tilt=10, near=(8, -5), feet=((-5, 0), (4, 0))), 10, how='both')); me.sleeve.pull = None; a.tall = 0; a.hold(); a.rest(10); yield from me.settle(9); me.z = 0
def fetch(me, a, f, x):                              # it has it by the foot and brings it along on its back
    c = me.c; f.way = None; f.held_ = True; f.looks = False; a.way = -1 if x < a.x else 1; w = a.way; a.az = 180 if w < 0 else 0; a.tall = 0; a.pose = TALL[0]; a.fast = False; n = 0; g = crawl(a, x, me.y + 1, 2.6); off_ = f.x - a.x
    for _ in g:
        n += 1; f.x = a.x + lerp(off_, -13 * w, min(1, n / 5)); f.y += (a.y - 2 - f.y) * .3; f.turn += (-150 * w - f.turn) * .2; f.lift = 3 * math.sin(min(1, n / 8) * math.pi); f.stunned = 9
        if n % 4 == 0: rut(c, f.x, f.y + 2, a.level, w, 6, 30); c.burst('dirt', f.x, f.y, 1, 2, 1, 0 if w < 0 else 180, 90, lift=1, shape='chip', rest=10, glow=False)
        yield
    f.lift = 0
WAYS = ('shoulder', 'head', 'fist')
def c_light(level):
    L = level; c, me, a = begin(level, 54, 62); f = F(c, 128, 62, dir='left'); g = F(c, 190, 60 if L < 3 else 70, dir='left'); h = F(c, 208, 73, dir='left'); h.hidden = L < 3; f.speed = .5; g.speed = h.speed = .7 if L < 3 else 1.3; f.way = lambda: (me.x + 26, 62); E = {1: 54, 2: 60, 3: 70}[L]
    def go():
        keys.say('heavy: he sets it down. now they are two'); yield from me.stand(6); keys.tap('heavy'); f.y = 63; yield from down(me, a, E); f.dir = 'left'; f.speed = 1.8; yield from close_(me, f, 26)
        keys.say('light: both strike. it turns to one of them'); yield from both(me, a, f, 'shoulder', (1, 1, 2)[L - 1]); yield from me.stand(3); yield from close_(me, f, 25); g.way = lambda: (138, g.y); h.way = lambda: (156, 73)
        L == 3 and keys.say('and the hand gets up, to its full height'); yield from both(me, a, f, 'head', (1, 2, 3)[L - 1]); L < 3 and keys.say('the other one has its back')
        yield from me.stand(1); f.wreck(1.5); yield from me.stand(8)
        if L == 1:
            yield from me.stand(8); keys.say('light held: the stick leads the hand'); keys.press('light'); keys.stick(1, 1); yield from crawl(a, a.x + 6, 78, 3); keys.stick(1, 0); yield from crawl(a, g.x + 23, 78, 3.4); keys.stick(0, -1); yield from crawl(a, a.x, 62, 3); keys.stick(); keys.let('light'); g.looks = False; g.dir = 'left'; c.go(nip(a, g, None, size=1)); yield from me.stand(18); g.wreck(1.4, way=1); yield from me.stand(8); me.sleeve.pull = None; yield from home(me, a, 4)
        elif L == 2:
            keys.say('light held: led out, it hooks one by the foot'); keys.press('light'); keys.stick(1, 0); yield from crawl(a, g.x - 15, 64, 3); a.az = 0; a.flat = 8; a.hopen = 1; yield from wait(3); a.hopen = .15; a.tense = 1.2; strike(me, g, L, .7, .2, 0, stun=30); yield from wait(4); a.flat = None; a.hopen = None; keys.stick(-1, 0); keys.say('and brings it back to him'); yield from fetch(me, a, g, me.x + 14); keys.stick(); keys.let('light')
            g.turn = 180; g.stunned = 40; me.sleeve.pull = None; a.hold(); a.rest(9); yield from me.settle(8); yield from me.stand(2); keys.tap('light'); yield from swing(me, a, 'over', lambda o: o is g and (strike(me, g, L, 1, 1.6, 2, stun=40), c.go(after(9, _do(lambda: g.wreck(1.5)))))); a.rest(8); yield from me.settle(8)
        else:
            keys.say('light held: led out, it falls on both'); keys.press('light'); keys.stick(0, 1); yield from crawl(a, g.x - 17, 72, 1.4); keys.stick(); keys.let('light'); yield from timber(me, a, (g, h), 1, True); yield from wait(12); a.fallen = False; a.tall = 0; a.to(TALL[0], 9, 'both'); yield from me.stand(8); me.sleeve.pull = None; yield from home(me, a, 4)
        yield from me.settle(5); yield from me.go(54 - me.x, speed=1.8) if abs(me.x - 54) > 2 else me.stand(1); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
def c_heavy(level):
    L = level; c, me, a = begin(level, 58, 62); f = F(c, 130, 62, dir='left'); g = F(c, -16, 57, dir='right'); h = F(c, -40, 68, dir='right'); f.speed = .5; f.way = lambda: (112, 62); E = {1: 76, 2: 80, 3: 84}[L]
    def go():
        keys.say('heavy: the hand is set down behind them'); yield from me.stand(4); keys.tap('heavy'); yield from down(me, a, E); L == 3 and rear(a, 1); yield from me.go(112 - 26 - me.x, speed=2.2); f.way = None; keys.say('light: they strike, it gets up' if L < 3 else 'light: they strike, up to its full height')
        for i in range(min(2, L)): yield from close_(me, f, 26); yield from both(me, a, f, WAYS[i], min(3, i + 1 + (L == 3)))
        g.way = lambda: (78, 57); h.way = lambda: (58, 68); g.speed = h.speed = 1.1; yield from me.stand(4); keys.say(('heavy: they close, all between is crushed', 'heavy: they close. higher up means harder', 'heavy: it falls on them, then they close')[L - 1]); yield from shutin(me, a, L)
        f.hidden or heap(c, f, 12, 20); me.dir = 'left'; yield from me.stand(4); keys.say('heavy: now it goes behind the next ones'); keys.tap('heavy'); yield from down(me, a, me.x - 38); yield from me.stand(6); keys.say('heavy held: it digs in, and drags him to it'); yield from haul(me, a); L == 1 and [heap(c, o, 10, 14) for o in (g, h) if not o.hidden]; yield from me.stand(2); me.dir = 'right'; yield from me.go(58 - me.x, speed=2.1) if abs(me.x - 58) > 2 else me.stand(1); me.x = 58; me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
# the big one: its own answer in each
def a_big(level):
    c, me, a = begin(level, 50, 64); L = level; b = F(c, 104, 64, True, dir='left'); b.way = None
    def go():
        keys.say('light: by the foot. it can not come after him'); yield from me.stand(6); keys.tap('light'); yield from swing(me, a, 'over', lambda o: (strike(me, o, L, .8, .2, 0, stun=6), latch(me, a, o, 0)) if a.g is None else None, go=b.x - me.x - 42); yield from me.settle(6); keys.say('it strikes. he does not care, and climbs'); yield from me.go(b.x - me.x - 24, speed=1.5)
        for k, how in ((1, 'shoulder'), (2, 'head')): c.go(bite(c, b, me)); yield from wait(6); keys.tap('light'); yield from body(me, how, lambda k=k: (strike(me, b, L, .7, .5, 0, stun=8), c.go(climb(a, k))), 7); yield from me.go(-4, turn=False); yield from me.stand(2)
        c.go(bite(c, b, me)); yield from me.stand(12); keys.say('heavy at the lamp: it is blind, and sinks'); keys.tap('heavy'); yield from shut(me, a); b.stunned = 90; b.sq = .84; yield from me.play(Key(me.p, 6)); yield from me.settle(5); yield from me.stand(6)
        keys.say('heavy held: down, as far as it goes'); yield from under(me, a); yield from me.settle(8); b.wreck(1.8); yield from home(me, a, 3.6); yield from me.go(50 - me.x, speed=1.8); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
def b_big(level):
    c, me, a = begin(level, 36, 64); L = level; b = F(c, 92, 64, True, dir='left')
    def go():
        keys.say('light held: the big one pulls the hardest'); yield from me.stand(6); keys.press('light'); yield from swing(me, a, 'over', lambda o: (strike(me, o, L, .8, .2, 0, stun=6), seize(me, a, o)) if a.g is None and a.mode == 'held' else None, go=b.x - me.x - 42); yield from pulled(me, a, b, 9, .5, 1.2, 9, 12); keys.let('light'); loose(me, a, b); b.x = min(b.x, 150); yield from me.settle(8); b.way = lambda: (me.x + 40, 64); b.speed = .6; yield from me.stand(12)
        keys.say('heavy: four joints, back through its legs'); keys.tap('heavy'); yield from snap(me, a); b.stunned = 60; b.sq = .84; yield from me.stand(8); b.wreck(1.8); yield from me.stand(20); yield from me.go(36 - me.x, speed=1.8); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
def c_big(level):
    c, me, a = begin(level, 44, 64); L = level; b = F(c, 92, 64, True, dir='left')
    def go():
        keys.say('heavy: the hand goes behind it'); yield from me.stand(5); keys.tap('heavy'); b.way = None; yield from down(me, a, 76); keys.say('light: from the front and by the heel'); yield from close_(me, b, 24); yield from both(me, a, b, 'shoulder', 1); c.go(bite(c, b, me)); yield from me.stand(9)
        yield from both(me, a, b, 'head', 2); b.looks = False; b.stunned = 0; b.dir = 'right'; keys.say('it turns to the hand: its back is his'); yield from me.stand(8); b.lean = -.1; yield from me.stand(4); b.lean = .26; a.flash = 2; rear(a, 1); yield from me.stand(6); b.lean = 0; keys.tap('light'); yield from body(me, 'fist', lambda: strike(me, b, L, 1, .5, 0, stun=20, at=(b.x - 8, b.y - 12)), max(4, b.x - me.x - 17)); yield from me.stand(4)
        keys.say('heavy: they close on it from both sides'); yield from shutin(me, a, 2); b.sq = .85; b.stunned = 60; yield from me.stand(5); b.wreck(1.8); yield from me.stand(12); yield from me.go(44 - me.x, speed=1.8); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
def a_fight(level):
    c, me, a = begin(level, 46, 62); L = level; f = F(c, 112, 62, dir='left'); g = F(c, -24, 62, dir='right'); b = F(c, 214, 64, True, dir='left'); f.way = lambda: (me.x + 27, 60); f.speed = 1; g.speed = .5; g.way = lambda: (me.x - 43, 62); b.speed = .55; b.way = lambda: (me.x + 57, 64); grab = lambda q: lambda o: (strike(me, o, L, .7, .5, .4, stun=8), latch(me, a, o, 0)) if o is q and a.g is None else None
    def go():
        keys.say('a miss. so he lurches, blows or not'); yield from me.stand(3); keys.tap('light'); yield from swing(me, a, 'low', go=2); a.rest(5); yield from me.settle(5); c.go(bite(c, f, me, 4)); keys.stick(1); yield from me.dash(14); keys.stick(); keys.say('the foot, the belt, the throat'); f.way = lambda: (me.x + 50, 62); f.speed = 1.4; yield from close_(me, f, 50); keys.tap('light'); yield from swing(me, a, 'over', grab(f), wind=7); yield from me.settle(4); f.way = None
        yield from me.go(f.x - me.x - 27, speed=2.2); c.go(bite(c, f, me, 5)); keys.tap('light'); yield from body(me, 'shoulder', lambda: (strike(me, f, L, .6, 1, 0, stun=24), c.go(climb(a, 1, 7))), 8); keys.tap('light'); yield from body(me, 'head', lambda: (strike(me, f, L, .7, .8, 0, stun=30), c.go(climb(a, 2, 7))), 8)
        keys.say('held, then let go: one is thrown on the other'); keys.press('light'); keys.stick(-1); g.speed = .9; yield from drag(me, a, f, -8); keys.let('light'); keys.stick(); c.go(after(15, _do(lambda: setattr(c, 'flash', 2)))); yield from hurl(me, a, f, g)
        me.dir = 'right'; b.speed = 1; keys.say('light: the big one, by the foot'); yield from close_(me, b, 57); c.go(after(16, bite(c, b, me, 5, False))); keys.tap('light'); yield from swing(me, a, 'over', grab(b), wind=7); me.struck(-1); b.way = None; yield from me.settle(4); keys.say('heavy held: it is pulled into the ground'); yield from under(me, a); b.wreck(2); yield from me.settle(4); yield from home(me, a); yield from me.go(46 - me.x, speed=3.4); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
def b_fight(level):
    c, me, a = begin(level, 44, 62); L = level; f = F(c, 112, 62, dir='left'); g = F(c, -10, 68, dir='right'); h = F(c, 116, 88, dir='left'); b = F(c, 184, 62, True, dir='left'); b.speed = .7; f.way = lambda: (me.x + 58, 62); f.speed = 1.2; g.speed = .5; g.way = lambda: (me.x - 26, 68); h.speed = .4; h.way = lambda: (me.x + 34, 80); b.way = lambda: (me.x + 64, 62)
    def go():
        keys.say('a miss, then it grips, and is pulled longer'); yield from me.stand(5); keys.tap('light'); yield from swing(me, a, 'low', go=2); a.rest(5); yield from me.settle(5); yield from close_(me, f, 58); yield from throw(me, a, f); a.g and (yield from pulled(me, a, f, 1, 0, 2.4)); loose(me, a, f); yield from me.settle(7); keys.say('the lurch: blows do not stop him'); g.speed = 1; c.go(bite(c, g, me)); keys.stick(1); yield from me.dash(16); keys.stick(); a.rest(6); carry(a, 6); b.speed = 1.4
        keys.say('light held: the big one pulls the hardest'); q = b if not b.hidden else f; yield from close_(me, q, sum(a.len) + HAND[L] + 8); keys.press('light'); yield from throw(me, a, q, False); f.way = lambda: (me.x + 34, 50); f.speed = .3; f.stunned = 0
        if a.g: q = a.g['f']; c.go(after(12, bite(c, g, me))); yield from pulled(me, a, q, 9, .3, 2.6, 5, 2); loose(me, a, q); q.way = lambda: (me.x + 58, 62)
        keys.let('light'); yield from me.settle(5); keys.say('heavy held: twice round, through their legs'); c.go(after(44, _do(lambda: setattr(c, 'flash', 2)))); yield from sweep(me, a, 720); b.sq = .85; b.stunned = 40; yield from me.stand(4); b.wreck(2) if not b.hidden else None; yield from me.go(44 - me.x, speed=2.4) if abs(me.x - 44) > 2 else me.stand(1); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
def c_fight(level):
    c, me, a = begin(level, 54, 62); L = level; f = F(c, 132, 62, dir='left'); g = F(c, 156, 60, dir='left'); h = F(c, -30, 62, dir='right'); b = F(c, -60, 66, True, dir='right'); f.way = lambda: (me.x + 26, 62); f.speed = .8; g.way = lambda: (me.x + 47, 60); g.speed = 1.1; h.speed = .6; h.way = lambda: (me.x - 27, 58); b.speed = .5; b.way = lambda: (60, 51)
    def go():
        keys.say('a miss. heavy: the hand goes behind them'); yield from me.stand(3); keys.tap('light'); yield from swing(me, a, 'low', go=2); a.rest(4); yield from me.settle(5); keys.tap('heavy'); f.speed = 1.6; yield from down(me, a, 72); rear(a, 1); yield from close_(me, f, 26); keys.say('light: both strike, and it gets up'); yield from both(me, a, f, 'shoulder', 2); c.go(bite(c, f, me, 4)); yield from wait(2); yield from both(me, a, f, 'head', 3); g.way = lambda: (me.x + 40, 61); c.go(bite(c, h, me) if abs(h.x - me.x) < 34 else wait(1)); yield from me.stand(2)
        keys.say('heavy: it falls on them, then they close'); c.go(after(27, _do(lambda: setattr(c, 'flash', 2)))); yield from shutin(me, a, 3); keys.say('the lurch: blows do not stop him'); c.go(bite(c, h, me, 3)); keys.stick(1); yield from me.dash(14); h.speed = 1.6; h.way = lambda: (68, 70); keys.stick(); keys.say('heavy held: it drags him through all of them'); me.dir = 'left'; keys.tap('heavy'); yield from down(me, a, me.x - 32); yield from haul(me, a); b.stunned = 40; b.hidden or b.wreck(2); yield from me.go(54 - me.x, speed=2.6); me.dir = 'right'; yield from me.stand(15)
    return film(c, go())
def arms(level):
    c, me, a = begin(level, 44, 64)
    def go():
        yield from me.stand(12); yield from me.go(20, speed=1.2); yield from me.go(24, run=True); yield from me.stand(8); yield from me.go(-44, speed=1.7); yield from me.stand(4); me.dir = 'down'; yield from me.stand(16); me.dir = 'right'; yield from me.stand(16)
    return film(c, go())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, b_light=b_light, b_heavy=b_heavy, c_light=c_light, c_heavy=c_heavy, a_big=a_big, b_big=b_big, c_big=c_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight); LEVELS = {'a_big': (2,), 'b_big': (2,), 'c_big': (2,), 'a_fight': (3,), 'b_fight': (3,), 'c_fight': (3,)}
