# gallowsroom.py: the Gallows, b Room on the Rope (plans/form-zombie.txt). There is room for 1, 2, 3 more beside the dead one, by level: that is the count. Light: a noose is thrown and closes on a foe, up it goes.
# Held: he swings all who hang there into the rest. Heavy: the ground under them is a trap door: they drop, the rope snaps taut. Heavy held: turned faster and faster, the ropes let go and all of them fly
from gallowsround import *
class Line:
    """one more rope on the arm: from the arm at v, its end an open noose or a foe. the end is thrown (fly) or hangs; no rope ever stretches"""
    def __init__(s, me, v, long, reel=1.0):
        s.me, s.c, s.ga, s.L = me, me.c, me.ga, me.level; s.v = v; s.long = long; s.reel = reel; s.n = 7; h = s.ga.hook(v); s.p = [[h[0], h[1], h[2] - long * reel * i / s.n] for i in range(s.n + 1)]; s.o = [q[:] for q in s.p]; s.f = None; s.loose = False; s.open = 1.0; s.aim = None; s.heavy = 3.0; s.kick = 0; s.gone = False; s.hide = 0; s.t = 0
    def tick(s):
        if s.gone: return
        hook = s.ga.hook(s.v); h0 = s.p[0][:]; s.t += 1; f = s.f
        for sub in (.5, 1):
            for i, p in enumerate(s.p):
                v = [(p[e] - s.o[i][e]) * AIR for e in range(3)]; s.o[i] = p[:]; low = (.4 if not (f and i == s.n) or s.hide else f.high * 1.5)
                if p[2] <= low + .1: v[0] *= .8; v[1] *= .8
                p[0] += v[0]; p[1] += v[1]; p[2] = max(low if not s.hide else -40, p[2] + v[2] - G)
            if s.aim: e_ = s.p[-1]; [e_.__setitem__(e, lerp(e_[e], s.aim[e], .28)) for e in range(3)]
            if f and s.kick: a = s.c.t * .9 + s.v; s.p[-1][0] += math.sin(a) * .28 * s.kick; s.p[-1][1] += math.cos(a * 1.3) * .2 * s.kick
            for _ in range(12):
                s.p[0][:] = [lerp(h0[e], hook[e], sub) for e in range(3)]; l = s.long * s.reel / s.n
                for i in range(s.n):
                    p, q = s.p[i], s.p[i + 1]; d = [q[e] - p[e] for e in range(3)]; m = math.sqrt(sum(a * a for a in d)) or 1e-6
                    if m <= l: continue
                    wa, wb = (0 if not i else 1), (1 if i + 1 < s.n else 1 / s.heavy if f else .6); k = (m - l) / m / (wa + wb); [p.__setitem__(e, p[e] + d[e] * k * wa) or q.__setitem__(e, q[e] - d[e] * k * wb) for e in range(3)]
            for i in range(s.n):
                p, q = s.p[i], s.p[i + 1]; m = math.dist(p, q); l = s.long * s.reel / s.n
                if m > l * 1.02: [q.__setitem__(e, q[e] + (p[e] - q[e]) * (1 - l / m)) for e in range(3)]
        if not f and not s.aim and s.p[-1][2] > hook[2] - 5: s.p[-1][2] = s.o[-1][2] = hook[2] - 5      # an empty noose hangs, it never stands up over the beam
        if f and not s.hide:                          # heavy: it does not fly up over the beam, and soon hangs still
            e_, o_ = s.p[-1], s.o[-1]; top = hook[2] - 9
            if e_[2] > top: e_[2] = o_[2] = lerp(e_[2], top, .6)
            if not s.me.swinging: [o_.__setitem__(e, e_[e] - (e_[e] - o_[e]) * .86) for e in (0, 1)]
        if f and f.big: s.p[-1][:] = [f.x + 9 * f.f, f.y / D + 1, f.high * 1.5]; s.o[-1] = s.p[-1][:]
        if f and not f.big: s.carry(f)
    def carry(s, f): x, y, z = s.p[-1]; f.x = x; f.y = y * D; f.lift = max(0, z - f.high * 1.5) if not s.hide else 0; a, b = s.p[-1], s.p[-3]; f.turn = max(-80, min(80, math.degrees(math.atan2(b[0] - a[0], max(1, b[2] - a[2]))))); f.stunned = 8 + 6 * (s.c.t // 9 % 2) if s.t > 50 else 14
    def take(s, f): s.f = f; f.grip = s; f.held_ = True; f.vx = f.vy = f.vu = 0; s.open = 0; s.aim = None; s.kick = 1; s.t = 0; s.heavy = 3.0 if not f.big else 40
    def drop(s, vx=0, vy=0, vu=0):
        f = s.f; s.f = None; s.open = .5; s.kick = 0
        if f: f.grip = None; f.held_ = False; f.vx, f.vy, f.vu = vx, vy, vu; f.stunned = 40; f.lift = max(f.lift, .2)
        return f
    def end(s): return s.p[-1]
    def draw(s, sc):
        if s.gone: return
        m = s.me; X0, Y0 = round(m.x), round(m.y); T = ('sou', 'sou', 'uuw')[s.L - 1]; P_ = [(p[0] - X0, p[1] * D - p[2] - Y0) for p in s.p]; g = {}; cord(g, P_, T); ex, ey = P_[-1]; e = s.p[-1]
        if s.hide: g = {q: v for q, v in g.items() if q[1] <= s.hide - Y0}
        out = {}; ringed_(out, g)
        if s.open > .1 and not s.hide:                # the noose: a loop with its knot, it opens in the throw
            w, h = 1.4 + 2.8 * s.open, 3.4; a = math.atan2(P_[-1][1] - P_[-2][1], P_[-1][0] - P_[-2][0]); n = {}
            for i in range(26): t = i / 26 * math.tau; u, v = 2 + h + math.cos(t) * h, math.sin(t) * w; n[round(ex + math.cos(a) * u - math.sin(a) * v), round(ey + math.sin(a) * u + math.cos(a) * v)] = T[0] if i % 4 else T[1]
            for i in range(3): n[round(ex + math.cos(a) * i), round(ey + math.sin(a) * i)] = T[2]; n[round(ex + math.cos(a) * i) + 1, round(ey + math.sin(a) * i)] = T[0]
            ringed_(out, n)
        sc.put(Cell(out, True), X0, Y0, shadow=False, z=max(.7, e[1] * D - m.y + .4) if e[1] * D > m.y - 4 else -.6)
        if s.f and not s.f.big and not s.hide:        # pulled tight round it
            f = s.f; sc.put(Cell(ink({(i, (i * i) // 5): T[0] if i % 3 else T[1] for i in range(-2, 3)}), True), f.x, f.y + .6, lift=f.lift + f.high * 1.35, shadow=False, z=3)
PLACE = {1: ((7, 15),), 2: ((8, 16), (22, 24)), 3: ((8, 17), (29, 25), (13, 34))}          # where on the arm, how long
def room(me): me.lines = []; me.c.each.append(lambda sc, t: [(l.tick(), l.draw(sc)) for l in me.lines]); me.c.each.append(lambda sc, t: knocks(me))
def full(me): return [l for l in me.lines if l.f]
def noose(me, f, miss=False):                         # light: the post whips down, the noose flies on ahead of it, closes, and up he hauls
    ga, c, L = me.ga, me.c, me.level; w = me.f; keys.tap('light'); v, long = PLACE[L][len(full(me)) % L]; l = Line(me, v, long, .5); me.lines.append(l); W = ga.who; A = LV[L]['ang'] - 3 * len(full(me))
    yield from to(me, P(sink=2, lean=-.22, head=(-1, 0), near=(3, -12), far=(0, -9), feet=((-4, 0), (4, 0))), 8, A + 20, 'both', -2); W.push(1.2 * w, 0, 0)
    g = me.play(Key(P(sink=2.6, lean=.36, head=(1, 1), near=(9, -10), far=(6, -8), feet=((-6, 0), (5, 0))), 4, 5, 'into')); h = ga.hook(v); far = min(46 + 8 * L, abs((f.x if f else me.x + 84 * w) - h[0]) + 14)
    for i in range(4): next(g, None); ga.ang = lerp(A + 20, A - 16, EASE['into']((i + 1) / 4)); yield
    next(g, None); l.long = max(long, far + 14); l.reel = 1; h = l.end()[:]; tx, ty, tz = (f.x, f.y / D, f.high * 1.4) if f else (me.x + 84 * w, me.y / D, 5)
    for i in range(6): q = (i + 1) / 6; l.aim = [lerp(h[0], tx if not f else f.x, q), lerp(h[1], ty, q), lerp(h[2], tz, q) + 9 * math.sin(q * math.pi)]; l.open = min(1, .4 + q); yield
    if f and not f.hidden:
        l.take(f); f.flash = 2; c.stop = 2; c.jolt = 2; c.burst('su', f.x, f.y + 1, f.high * 1.4, 6, 1.6, lift=1, life=12, shape='flake')
        if f.big: return l
    else: l.aim = None; c.dust(l.end()[0], me.y, 4, w); yield from wait(4)
    g = me.play(Key(P(sink=3, lean=-.3, head=(-1, 0), near=(1, -12), far=(-2, -9), feet=((-6, 0), (5, 0))), 5, -5, 'out')); L0 = l.long
    for i in range(12): next(g, None); q = EASE['both']((i + 1) / 12); l.long = lerp(L0, long, q); ga.ang = lerp(A - 16, A + 6, EASE['out'](min(1, (i + 1) / 8))); yield
    if not l.f: me.lines.remove(l)
    yield from to(me, me.rest, 6, A - 3 * bool(l.f), 'both'); me.p = me.rest; me.calm = True; return l
def knocks(me):                                       # everyone who hangs there strikes with all of itself, by how fast it goes
    c, ga = me.c, me.ga; W = ga.who; c.kn = getattr(c, 'kn', {})
    for o, p, q in [(W, W.O['hip'], W.N['hip'])] + [(l, l.o[-1], l.p[-1]) for l in full(me)]:
        v = 2 * math.dist(p, q)
        if v < 4 or not me.swinging: continue
        for f in list(c.foes):
            if f.hidden or f.grip or c.t - c.kn.get(f, -99) < 11: continue
            if any(math.hypot(f.x - q[0] + (q[0] - p[0]) * k, f.y / D - q[1] + (q[1] - p[1]) * k) < f.w * .6 + 8 and q[2] < f.high * 2 + 14 + f.lift for k in (0, .7, 1.4, 2)):
                n = 1 + len(full(me)); d = math.hypot(q[0] - p[0], q[1] - p[1]) or 1; wx, wy = (q[0] - p[0]) / d, (q[1] - p[1]) / d; c.kn[f] = c.t; f.hits += n - 1; f.hit(wx * (1.2 + .8 * n), wy * (.5 + .4 * n), up=.8 + .7 * n, spin=(8 * n) * (1 if wx > 0 else -1), stun=18 + 6 * n, size=.9 + .3 * n); c.stop = 1 + (n > 3); c.jolt = max(c.jolt, n); splat(c, f, (wx, wy), n, me.level)
                if f.hits >= (99 if f.big else 3): c.go(after(9, gone(f, 1 if wx > 0 else -1)))
                break
def sway(me, times, dx=0):                            # light held: to and fro before him, a step with every swing
    ga, L = me.ga, me.level; W = ga.who; keys.press('light'); keys.stick(1 if dx > 0 else -1 if dx < 0 else 0); me.calm = False; me.swinging = True; y0 = 0 if me.f > 0 else 180; k = Wake(me, None, 4); n = 13; A = LV[L]['ang']; me.x0 = me.x
    yield from to(me, hands(me), 6, A - 10, 'both', yaw=y0 - 55)
    for i in range(times):
        a, b = (-55, 65) if i % 2 == 0 else (65, -55)
        for j in range(n): q = EASE['both']((j + 1) / n); ga.yaw = y0 + lerp(a, b, q); ga.ang = A - 10 - 12 * math.sin(q * math.pi); me.x += dx / times / n; s_ = math.sin(q * math.pi); me.p = P(near=(6, -10), far=(4, -7), sink=1.5 + s_, lean=.1 + .16 * s_, feet=((-3 + 3 * math.sin(j / n * math.tau), 0), (3 - 2 * math.sin(j / n * math.tau), 0))); j == n // 2 and me.c.dust(me.x, me.y, 3, 1); yield
    keys.let('light'); keys.stick(); k.on = False; me.swinging = False; yield from to(me, me.rest, 9, A, 'both', yaw=y0); me.p = me.rest; me.calm = True
class Trap:
    """a trap door in the ground: two leaves of old planks round a hole; it falls open, and claps shut"""
    def __init__(s, c, x, y, w, h, L): s.c, s.x, s.y, s.w, s.h, s.L = c, x, y, w, h, L; s.a = 0.0; s.to = 0.0; s.show = 0.0; s.on = True; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        s.a += (s.to - s.a) * (.55 if s.to > s.a else .3); w, h = s.w, s.h; g, lid = {}, {}; k = s.a; T = ('uuwn', 'uwwn', 'wwnk')[s.L - 1]
        for x in range(-w - 2, w + 3):
            for y in range(-h - 2, h + 3):
                edge = max(abs(x) - w, abs(y) - h) + noise2(x, y, 7) * 1.4
                if edge > 1.2 or noise2(x + 5, y, 3) > s.show * 1.1: continue
                if abs(x) > w or abs(y) > h: g[x, y] = 'w' if y < 0 else 'u' if noise2(x, y, 5) > .4 else 'k'; continue
                g[x, y] = 'k' if y > -h + 3 else 'w' if noise2(x // 2, y) > .4 else 'n'          # the hole, its far wall
                m = w - abs(x)                         # px in from the hinge: a leaf seen from above shortens as it falls
                if m <= w * (1 - k) + .01:             # upright boards, no two as long; a rusted strap over them from each hinge
                    b = (x + w) // 5; n = grain(y * 1.4, b * 5, b + 2, -.08 + .1 * (1 - k)); strap = abs(y) < 1 and m < w * .8
                    lid[x, y] = 'k' if (x + w) % 5 == 0 or abs(x) < .6 or h - abs(y) < 1.6 * noise2(b, y > 0, 9) else ('o' if m % 5 == 2 else 'u' if y < 1 and noise2(x, y, 4) > .25 else 'w') if strap else 'u' if n > (.6, .72, .84)[s.L - 1] else 'w' if n > .3 else 'n'
        g.update({q: ('k' if k > .2 and abs(abs(q[0]) - w * k) < 1 else v) for q, v in lid.items()}); sc.put(Cell(g), s.x, s.y, shadow=False, z=-60)          # over the shadows, under everyone
def trapdoor(me, keep=False):                                     # heavy: the ground under them is a trap. the leaves fall, they drop, the rope snaps taut
    ga, c, L = me.ga, me.c, me.level; w = me.f; G_ = full(me); keys.tap('heavy'); A = ga.ang; xs = [l.end()[0] for l in G_] or [ga.hook()[0]]; X = sum(xs) / len(xs); big = [f for f in c.foes if f.big and not f.hidden and abs(f.x - X) < 60]; X = big[0].x if big else X; hw, hh = (13, 19, 26)[L - 1], (5, 6, 8)[L - 1]; T = Trap(c, X, me.y + 1, hw, hh, L)
    g = me.play(Key(P(sink=0, lean=-.16, near=(4, -14), far=(1, -12), feet=((-4, 0), (4, 0))), 8, -2, 'both'))
    for i in range(8): next(g, None); T.show = (i + 1) / 8; ga.ang = lerp(A, A + 9, i / 7); [setattr(l, 'kick', 2) for l in G_]; i % 3 == 0 and c.burst('uwk', X + (i - 4) * 5, me.y + 1, 0, 2, .8, lift=1, shape='chip', rest=12, glow=False); yield
    yield from wait(2); T.to = 1; c.thud(X, me.y, .8); g = me.play(Key(P(sink=4, lean=.2, head=(0, 1), near=(7, -8), far=(4, -6), feet=((-5, 0), (5, 0))), 4, 0, 'into')); near_ = [f for f in c.foes if not f.hidden and not f.grip and abs(f.x - X) < hw + 5 and abs(f.y - me.y) < hh + 5]
    for f in near_: f.stuck = True; f.held_ = True; f.stunned = 30
    for l in G_: l.hide = me.y + hh; l.kick = 0
    drop0 = {l: l.f.lift for l in G_}
    for i in range(7):
        next(g, None); q = ((i + 1) / 7) ** 1.8; ga.ang = lerp(A + 9, A - 12, q)
        for l in G_: f = l.f; l.reel = 1 + 1.6 * q; f.rim = me.y + hh - f.y; f.deep = max(0, 34 * q - drop0[l]); f.lift = max(0, drop0[l] - 34 * q); e_ = l.p[-1]; e_[0] += (max(X - hw + 9, min(X + hw - 9, e_[0])) - e_[0]) * .5; e_[1] += (me.y / D + 2 - e_[1]) * .5; f.x = e_[0]; f.y = me.y + 1
        for f in near_: f.rim = me.y + hh - f.y; f.sinkto = 30 if not f.big else 13; f.x += (X - f.x) * .1
        yield
    c.stop = 4; c.jolt = 7 + L; ga.ang -= 4;            # taut
    for l in G_:
        f = l.drop(); f.hidden = True; f.deep = 0; x = f.x
        xi = round(x)
        for i in range(5 + L): c.pieces.append(Piece(PART[(i + xi) % len(PART)], x, me.y, 3, (noise2(i, xi) - .5) * 4, (noise2(i, 2) - .4) * 1.2, 3 + 2.5 * noise2(i, xi + 3), spin=.2, rest=14))
        c.burst('ember', x, me.y, 2, 9, 2, 270, 70, lift=3, life=20)
    for f in near_:
        if f.big: f.stuck = True; f.x = X; f.hit(0, stun=50, size=2); f.vx = 0; f.hits += 5
        else: smash(f, w, 1.4, 5); f.deep = 0
    spout(c, X, me.y + 2, 14 + 7 * L, L); L > 1 and [spout(c, X + e * hw * .7, me.y + 1, 9 + 5 * L, L, 2) for e in (-1, 1)]
    yield from wait(7)
    for l in G_: l.open = .6
    T.to = .42 if keep else 0; g = me.play(Key(P(sink=2, lean=-.1, near=(5, -11), far=(2, -9)), 7, 0, 'both'))
    for i in range(7): next(g, None); ga.ang = lerp(A - 16, LV[L]['ang'], EASE['both']((i + 1) / 7)); i == 2 and c.thud(X, me.y, .6); [(setattr(l, 'reel', lerp(2.6, .3, EASE['both']((i + 1) / 7))), i == 4 and setattr(l, 'hide', 0)) for l in G_]; yield
    for l in G_: l.gone = True
    me.lines = [l for l in me.lines if not l.gone]; n = [8]
    def shut(sc, t): n[0] -= 1; T.show = max(0, n[0] / 8); T.on = n[0] > 0
    def close(): T.to = 0; c.go(after(16, _each(c, shut)))
    keep or close(); yield from rest(me, 8); return close
def _each(c, fn): c.each.append(fn); yield
def spout(*a, **k): import shovelsets; shovelsets.spout(*a, **k)
def _part(rows): return ink(grid(rows, 2, 2))
PART = [_part(q) for q in (('.oo.', 'ousn', '.un.'), ('yb.', 'Wyb', '.b.'), ('ou', 'un'), ('.y', 'Wb', 'yb', 'b.'), ('oouu', '.nn.'))]
ROW = {1: (0,), 2: (-9, 9), 3: (-14, 1, 15)}          # where each of them goes, before him
def fling(me, stages):                                # heavy held: round and round with all of them, and then the ropes let go
    ga, c, L = me.ga, me.c, me.level; d0 = me.dir; w = me.f; keys.press('heavy', stages); ga.count = 1; ga.rate = 0; k = Wake(me, None, 5); me.calm = False; me.swinging = True; G_ = full(me); y0 = 0 if w > 0 else 180
    yield from to(me, P(near=(5, -11), far=(3, -8), sink=2, lean=-.14), 6, 60, 'out', yaw=ga.yaw - 40)
    for i in range(stages): ga.count = min(3, i + 1 + (stages < 3)); yield from turn(me, 360 + (58 if i == stages - 1 else 0), (16, 21, 26)[min(2, i + 3 - stages)]); keys.stage(i + 1)
    keys.let('heavy'); me.dir = d0; out = []; c.stop = 2; c.jolt = 5
    for i, l in enumerate(G_):                        # out ahead in a fan, turning, and what they meet goes with them
        q = l.f; vx = 6.2 - .5 * i; f = l.drop(w * vx, (me.y + ROW[len(G_)][i] - q.y) / max(24, (me.x + 100 * w - q.x) * w) * vx, 2.2); f.spin = 26 * w; f.lift = min(f.lift, 14); out.append(f); l.gone = True; c.burst('su', f.x, f.y, f.lift + 8, 5, 1.8, lift=1, life=12, shape='flake')
    def fly():
        for i in range(24):
            for f in list(out):
                if f.hidden: out.remove(f); continue
                c.t % 3 == 0 and c.puff(f.x - f.vx, f.y, f.lift + 6, 3.4, ('uwn', 'suw', 'uwk')[L - 1], 9); hit = [q for q in c.foes if q is not f and not q.hidden and not q.grip and q not in out and abs(q.x - f.x) < 13 and abs(q.y - f.y) < 9 and f.lift < 18]
                if hit or i > 5 and f.lift <= .5 or abs(f.x - 88) > 78:
                    c.thud(f.x, f.y, 1.2); c.stop = max(c.stop, 1 + L // 2); c.jolt = 5; me_print(c, f.x, f.y + 1, 8 + L); [(setattr(q, 'hits', q.hits + 5), q.hit(4 * w, up=2, stun=30, size=1.8)) if q.big else smash(q, w, 2) for q in hit]; smash(f, w, 2, 9); out.remove(f)
            yield
    c.go(fly()); me.lines = [l for l in me.lines if not l.gone]; k.on = False; me.swinging = False; ga.count = 2; W = ga.who; W.wild = .6; yield from calm(me, d0, 16); W.wild = 0
def me_print(c, x, y, r): import gibbet; gibbet.mark(c, x, y, r, 46)
def mob(c, x, y, way=None, speed=1.2, big=False, dir='left'): f = Mob(c, x, y, big, dir=dir); f.way = way; f.speed = speed; return f
def start(L, x=56): X0 = (x, 58); c, me, ga = ready(L, *X0); me.swinging = False; room(me); return c, me, ga, X0
def queue_(c, me, n, x=192): return [mob(c, x + 26 * i, 60, lambda i=i: (me.x + (62, 66, 70)[me.level - 1] + 25 * max(0, i - len(full(me))), me.y + 1), 2.4) for i in range(n)]
def b(L):
    c, me, ga, X0 = start(L); N = queue_(c, me, L)
    def go():
        keys.say('light: a noose, and it closes'); yield from me.stand(12 if L == 1 else 5)
        for i in range(L): i == 1 and keys.say(f'there is room for {("one", "two", "three")[L - 1]} on this rope'); yield from noose(me, N[i])
        [mob(c, x, y, after_(me, dx, dy), 3) for x, y, dx, dy in ((184, 52, 46, -4), (200, 70, 50, 9))[:1 + (L > 1)]]; keys.say('light held: he swings them all'); yield from me.stand(4); yield from sway(me, 3 if L < 3 else 2, 10); [setattr(f, 'way', (200, f.y)) for f in c.foes if not f.grip]
        keys.say('heavy: under them is a trap door'); L > 1 and mob(c, 194, 62, lambda: (me.x + 54, me.y + 3), 3.4); yield from me.stand(12); yield from trapdoor(me); yield from home(me, *X0)
    return ended(c, go(), 300)
def b_round(L):
    c, me, ga, X0 = start(L, 46); N = queue_(c, me, L)
    def go():
        yield from me.stand(3); keys.say('all that hang there')
        for i in range(L): yield from noose(me, N[i])
        [mob(c, 190 + 14 * i, 58 + y, after_(me, 104 + 6 * (i % 2), y), 3.4) for i, y in enumerate(ROW[L])]; keys.say('heavy held: round, and the ropes let go'); yield from me.stand(3); yield from fling(me, L); yield from home(me, *X0)
    return ended(c, go(), 300)
def b_big(L):                                         # too heavy to hang: the noose holds its arm, he drags it about, and the trap door holds it by the hips
    c, me, ga, X0 = start(L); f = mob(c, 194, 60, lambda: (me.x + 74, 60), 2.6, True)
    def haul(l, dx, say):
        keys.tap('light'); keys.say(say); x0 = f.x; g = me.play(Key(P(sink=3.4, lean=-.4, head=(-1, 0), near=(0, -11), far=(-3, -8), feet=((-7, 0), (5, 0))), 9, -5, 'out')); a0 = ga.ang; l0 = l.long; c.dust(me.x + 5, me.y, 6, 1)
        for i in range(9): next(g, None); q = EASE['both']((i + 1) / 9); f.x = lerp(x0, x0 - dx, q); f.lean = .3 * math.sin(q * math.pi) * f.f; ga.ang = lerp(a0, a0 + 9, q); l.long = l0 - dx * .8 * q; i % 2 == 0 and c.burst('uwk', f.x + 8, f.y + 1, 0, 3, 1.3, 0, 60, lift=1, shape='chip', rest=20, glow=False); yield
        f.lean = 0; f.hit(-1, stun=18, size=1.5); c.stop = 2; c.jolt = 3; yield from to(me, P(sink=2, lean=.1, near=(7, -11), far=(4, -8), feet=((-5, 0), (4, 0))), 7, a0, 'both', 3)
    def go():
        keys.say('light: a big one, by its arm only'); yield from me.stand(10); l = yield from noose(me, f); f.way = None; l.long = 60; yield from wait(5); yield from haul(l, 14, 'light again: he drags it, it stumbles'); yield from haul(l, 14, 'and again: it cannot stand its ground'); keys.say('heavy: the trap door takes it to the hips')
        l.drop(); f.held_ = True; f.grip = None; f.lift = 0; close = yield from trapdoor(me, True); f.stuck = True; f.held_ = True; hole = f.x; c.each.append(lambda sc, t: setattr(f, 'x', hole)); me.lines.clear(); keys.say('it is stuck there: now the rest'); yield from wait(6); me.swinging = True; ga.count = 0; k = Wake(me, blow(me)); yield from light(me); yield from light(me); k.on = False; me.swinging = False; yield from calm(me, 'right'); smash(f, 1, 2, 10); close(); yield from home(me, *X0)
    return ended(c, go(), 330)
SCENES = dict(b=b, b_round=b_round, b_big=b_big); LEVELS = dict(b_big=(2,))
