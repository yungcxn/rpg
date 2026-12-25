# tellyloud.py: the old Screen, c Loud (plans/form-zombie.txt). Light: he breaks a rod off the set and throws it: it sticks in a foe or in the ground, three at most, and hums: that is the count. Held: the set hums, low
# fronts that push. Heavy: it is turned up: one torn front goes out of the glass, and every rod it passes answers with its own, to both sides; who has a rod in him is struck from within. Heavy held: a wave a stage,
# each louder, at the third the glass splits. A sound is seen as the trace on a tube: a crooked line that stands up from the ground, higher the louder
from telly import *
from tellycable import mob, noisy, glass as slivers, _smash
from tellyout import knock, push, me_off
from gallowsround import smash, Mob, after_, ended
DIST = (27, 47, 66)                                   # from the glass, rod 1, 2, 3
TAKE = {1: ((0,), (), ()), 2: ((0,), (1,), ()), 3: ((0, 5), (1,), (2,))}      # which of its own rods are gone after each
HIGH = {1: 14, 2: 20, 3: 28}; LINES = {1: 2, 2: 3, 3: 3}
def rodpx(L, ang, t=0, sway=0.0, tip=True):           # stands on its foot, up, ang degrees to the right. 1 a bent pin with a knob, 2 a torn fork, 3 a dead mast with crooked bars and a cable
    a = math.radians(ang); at = lambda u, v: (u * math.sin(a) + v * math.cos(a) + sway * (u / 20) ** 2, -u * math.cos(a) + v * math.sin(a)); g = {}
    def way(tones, *p): [line(g, at(*q), at(*r), 1, tones[min(i, len(tones) - 1)]) for i, (q, r) in enumerate(zip(p, p[1:]))]
    if L == 1: way('uuo', (-2, 0), (7, 0), (9, 1.6), (15, .6)); x, y = at(16, .6); [g.__setitem__((round(x) + e, round(y) + i), 'os'[e + i == 0]) for e in (0, 1) for i in (0, 1)]
    if L == 2:
        way('w', (-2, 0), (5, 0)); way('w', (1, 1), (5, 1)); way('u', (5, 0), (21, -8)); way('uw', (5, 1), (17, 7), (17, 11))
        for q in ((22, -8), (17, 12)): x, y = at(*q); g[round(x), round(y)] = 's'; g[round(x) + 1, round(y)] = 'o'
    if L == 3:
        way('nbnb', (-3, 0), (9, .8), (18, -.4), (27, 1.4)); way('uw', (12, .6), (13, 6), (11, 9)); way('u', (12, .6), (11, -7)); way('uu', (19, -.4), (21, -8), (24, -9)); way('w', (19, -.4), (18, 5)); way('u', (25, 1), (26, 5)); way('u', (25, 1), (24, -3))
        x, y = at(18, 5); [g.__setitem__((round(x + math.sin(t * .09 + j * .3) * j * .12), round(y + j)), 'w' if j % 4 else 'k') for j in range(1, 9)]
    return g
def zig(pts, tone, g):                                # a crooked line through places of the view
    for p, q in zip(pts, pts[1:]): line(g, p, q, 1, tone)
class Rod:
    """a rod off the set. mode: hand, fly, stuck (in the ground), foe (in one, it goes with him), out"""
    def __init__(s, me, i): s.me, s.c, s.L, s.i = me, me.c, me.level, i; s.mode = 'none'; s.x = s.y = s.up = 0.0; s.ang = 0.0; s.foe = None; s.t = 0; s.shiver = 0; s.white = 0; s.answered = False; s.k = 1.0; s.past = []; s.c.each.append(s.draw)
    def place(s):
        if s.mode == 'hand': h = s.me.world(s.me.hand(0)); s.x, s.y, s.up = h[0], s.me.y + 1, h[2]
        if s.mode == 'foe': q = s.foe; s.x, s.y, s.up = q.x + (s.i - 1) * (5 if q.big else 2), q.y + 1, q.lift + q.high * ((1.1, 1.5, .9)[s.i] if q.big else .75)
        return s.x, s.y, s.up
    def draw(s, sc, t):
        if s.mode in ('none', 'out'): return
        if s.mode == 'foe' and s.foe.hidden: s.mode = 'out'; return
        s.t += 1; L = s.L; x, y, up = s.place(); hum = math.sin(s.t * 1.9) * (1.2 + s.shiver * .8) if s.shiver or s.t < 12 and s.mode != 'hand' else math.sin(s.t * .35) * .4; s.shiver = max(0, s.shiver - 1); g = rodpx(L, s.ang, t, hum)
        if s.mode == 'hand': g = {(a, b + 9): v for (a, b), v in g.items()}
        if s.mode == 'fly': g = {(a, b): v for (a, b), v in g.items()}
        if s.k < 1: g = {q: v for q, v in g.items() if noise2(q[0], q[1], s.i) < s.k * 1.1 and -q[1] < 30 * s.k + 2}
        if s.mode == 'stuck': g = {q: v for q, v in g.items() if q[1] <= 0}; sc.flat(Cell({(a, b): 'k' if abs(a) < 2 else 'w' for a in range(-3, 4) for b in range(0, 2) if abs(a) + b < 4}), x, y)
        g = ink(g)
        if s.white: g = {q: 'W' if v != 'k' else v for q, v in g.items()}; s.white -= 1
        if s.mode == 'fly':                           # it leaves its own lines behind it
            for j, (px_, py_, u_, a_) in enumerate(s.past[-3:]): sc.put(Cell({q: ('g', 'k', 'W')[j] for q in rodpx(L, a_, t) if (q[1] + j) % 2 == 0}, True), px_, py_, lift=u_, shadow=False, z=1.8)
            s.past.append((x, y, up, s.ang)); sc.flat(Cell({(a, b): 'g' for a in range(-4, 5) for b in (0, 1)}), x, y)
        sc.put(Cell(g, True), x, y, lift=up, shadow=False, z=2.4 if s.mode in ('hand', 'fly') else 1.2 if s.mode == 'foe' else .1)
def wave(me, x0, y0, f, loud, far, hit=None, v=None, rods=(), who=None, wide=1.0, thin=False):
    """one front of sound: loud 0 a hum, 1 to 3. it goes f ahead from a place on the ground, wider as it goes; each foe it passes is struck once, each rod it passes answers"""
    c, L = me.c, me.level; seed = random.randrange(90); v = v or (3.4 if loud == 0 else 5.4 + .7 * loud); A = (8 + 2 * L if loud == 0 else HIGH[L] * (.55 + .32 * loud)) * (.6 if thin else 1); st = dict(R=5.0); done = []; n_ = 1 if loud == 0 or thin else LINES[L]
    def d(k, sc):
        st['R'] += v; R = st['R']; q = R / far
        if q > 1.18: return
        fall = min(1, .45 + R / 24) * (1 if q < .7 else max(0, 1 - (q - .7) / .48)); g = {}
        for e in reversed(range(n_)):
            r = R - e * (6 + loud)
            if r < 5: continue
            dep = (3.5 + r * .15) * wide; low, top = dep, -dep - A * fall * (1 - .22 * e); m = max(4, round((low - top) / (3.4 + .5 * loud))); J = (1.6 + 1.5 * loud + .5 * L * (loud > 0)) * (.6 if thin else 1); pts = []
            for i in range(m + 1):                    # it stands: from the ground before him up over the ground behind; it is crooked the way it goes, for depth and height are one in the view
                h = i / m; body = .35 + .75 * noise2(i // 2, seed, e + 3); pts.append((f * (r + (7 * h - 6 * (1 - h) ** 2) * wide * (loud > 0) - 3 * (2 * h - 1) ** 2 + J * body * (1 if i % 2 else -1) * (.45 + .9 * noise2(i, k // 2, seed + e))), lerp(low, top, h)))
            one = {}
            if loud and not thin:                     # what it drags behind it: torn rows, black at level 3
                for y in range(round(top) + 2, round(low)):
                    h = (y - low) / (top - low); z = (3 + 3 * loud + 5 * (L == 3)) * noise2(y // 2, k, seed + e) * (1.15 - .8 * h)
                    if (y + e) % 2 == 0 or L == 3 and noise2(y, k, seed) > .35:
                        for j in range(round(z)): one[round(f * (r + (7 * h - 6 * (1 - h) ** 2) * wide - 3 * (2 * h - 1) ** 2 - j)), y] = 'k' if L == 3 or j > z * .6 else 'g'
            zig(pts, 'Wgk'[e], one)
            if L > 1 and loud and e == 0 and not thin: zig([(x - f, y) for x, y in pts], 'g', one); zig(pts, 'W', one)
            g.update(ink(one) if e == 0 else one)
        sc.put(Cell(g, True), x0, y0, shadow=False, z=2.6)
        if k % 2 == 0 and q < 1:                      # the grass lies down where it went, in short lines
            G = {}
            for i in range(9):                        # blades pressed flat, each by itself, bent the way it went
                p_ = math.radians(34 * wide) * (2 * noise2(i, k, seed) - 1); r_ = R - 3 - 5 * noise2(i, k, seed + 1); a, b = round(f * r_ * math.cos(p_)), round(r_ * .55 * math.sin(p_) + 3 * noise2(i, k, seed + 2)); [G.__setitem__((a + f * e, b + v), 'g') for e, v in ((0, 0), (1, 1), (2, 1), (3, 1 + i % 2))[:2 + i % 3]]
            fx(c, 13 + 5 * loud, lambda j, sc_, G=G: sc_.flat(Cell({q: v for q, v in G.items() if noise2(*q, seed) > (j - 6 - 3 * loud) / 7}), x0, y0))
        for o in list(c.foes):
            dx, dy = (o.x - x0) * f, (o.y - y0) / .55
            if o.hidden or o in done or o is who or dx < -4 or abs(dy) > dx * .75 * wide + 13 or not R - v - 6 <= math.hypot(dx, dy) < R + 5: continue
            done.append(o); hit and hit(o, loud, f)
        for rod in rods:
            if rod.mode in ('stuck', 'foe') and not rod.answered and (rod.x - x0) * f <= R: rod.answered = True; answer(me, rod, loud)
    fx(c, round(far * 1.2 / v) + 1, d)
def shove(me):                                        # what a front does: 0 it leans on them, 1 pushes, 2 throws, 3 breaks
    c, L = me.c, me.level
    def hit(o, loud, f):
        if loud == 0: o.vx = (1.35 if not o.big else .4) * f; o.stunned = max(o.stunned, 10); o.lean = .16 * f * o.f * o.f; o.shake = 1; o.humming = c.t; c.go(ease_(o)); c.t % 3 == 0 and noisy(o, 5); return
        o.hits += loud - 1; o.hit((1.1 + .9 * loud) * f, (o.y - me.y) * .05, up=.7 + .8 * loud, spin=(0, 10, 20)[loud - 1] * f, stun=18 + 6 * loud, size=.6 + .3 * loud); noisy(o, 10 + 7 * loud); c.jolt = max(c.jolt, 1 + loud)
        if o.hits >= (99 if o.big else 3): c.go(after(10, _smash(o, f)))
    return hit
def ease_(o):
    yield from wait(4); o.shake = 0
    for i in range(3): o.lean *= .5; yield
    o.lean = 0
def answer(me, rod, loud):                            # the rod is louder than what woke it: it whips, and gives its own to both sides
    c, L = me.c, me.level; rod.shiver = 16; rod.white = 3; hit = shove(me); q = rod.foe if rod.mode == 'foe' else None; y = rod.y
    c.burst('spark', rod.x, rod.y + 1, rod.up + 10, 4 + L, 1.8, lift=1.2, life=12); n = max(1, min(3, loud + (L == 3)))
    if q: q.hits += 9 if not q.big else 1; q.hit(0, up=2.2, stun=30, size=1.5); noisy(q, 30); slivers(c, q.x, q.y, q.high, 3); c.stop = 1; q.big or c.go(after(8, _smash(q, me.f)))
    for f in (1, -1): wave(me, rod.x, y, f, n, (24, 32, 40)[L - 1], hit, who=q, wide=.85, thin=True)
def loudness(me):                                     # the glass: no picture any more, only the trace, as high as it is loud
    tv, L = me.tv, me.level; gu, gv, H, W = GLASS[L]
    def d(s, see):
        if not me.loud: return
        g = {}; A = H * (.12 + .13 * me.loud); w = W * (.4 if L == 1 else .43); n = 7 + 2 * L; pts = [see(s.pt(gu + (1 if i % 2 else -1) * A * (.35 + .75 * noise2(i, s.t // 2, 3)) * math.sin(math.pi * (i + .5) / (n + 1)), gv + lerp(-w, w, i / n), s.d / 2 + .3)) for i in range(n + 1)]; zig(pts, 'W', g); return g
    tv.extra.append(d)
def turn_up(me, loud, n=6):                           # his hand on its side: he turns it, it begins to shake
    tv = me.tv; L = me.level; me.loud = loud; tv.m = 'dark'; tv.shake = 1; me.calm = False; p = tv.pt(-tv.h * .2, -tv.w * .5, 0); me.c.burst('spark', p[0], p[1] * D, max(1, p[2]), 2 + round(loud), 1.1, lift=1, life=10)
    yield from me.play(Key(P(near=(9, -8 - loud), far=(5, -5), lean=.14 + .05 * loud, sink=1.4 + .4 * loud, head=(0, 1)), n, 0, 'both'))
def calm_(me, n=9, m='who'): L = me.level; me.loud = 0; me.tv.shake = 0; me.tv.m = m; yield from me.play(Key(BEHIND[L], n, 0, 'both')); me.p = BEHIND[L]; me.calm = True
def light(me, foe=None):                              # off the set, back over his shoulder, and away over the set in a high bow
    c, tv, L, f = me.c, me.tv, me.level, me.f; keys.tap('light'); i = me.count; me.count += 1; rod = Rod(me, i); me.rods.append(rod); me.calm = False
    yield from me.play(Key(P(near=(9, -15), far=(5, -6), lean=.12, sink=.4), 5, 0, 'both')); p = tv.pt(tv.h * .5, -2, 0); knock(tv, 5); [tv.stub.__setitem__(e, 0) for e in TAKE[L][i]]; c.burst('spark', p[0], p[1] * D, p[2], 4 + L, 1.5, lift=1.2, life=12); c.jolt = max(c.jolt, 1); rod.mode = 'hand'; rod.ang = 20 * f
    g = me.play(Key(P(near=(-5, -14), far=(6, -9), lean=-.3, head=(-1, 0), sink=2, feet=((-5, 0), (4, 0))), 7, 0, 'both'))
    for j in range(7): next(g, None); rod.ang = lerp(20, -35, EASE['both']((j + 1) / 7)) * f; yield
    g = me.play(Key(P(near=(10, -14), far=(-2, -6), lean=.4, head=(1, 1), sink=2.6, feet=((-6, 0), (5, 0))), 3, 0, 'into'))
    for j in range(3): next(g, None); rod.ang = lerp(-35, 60, (j + 1) / 3) * f; yield
    next(g, None); a = rod.place(); rod.mode = 'fly'; gx = tv.glass()[0]; tx = gx + DIST[i] * f; q = foe if foe and not foe.hidden else None; n = 8 + i; peak = (12, 22, 26)[L - 1]
    c.go(calm_after(me))
    for j in range(n):
        k = (j + 1) / n; X, Y, U = (q.x, q.y + 1, q.high) if q else (tx, me.y + (3, -7, 8)[i], 0); rod.x, rod.y, rod.up = lerp(a[0], X, k), lerp(a[1], Y, k), lerp(a[2], U, k) + peak * 4 * k * (1 - k); s_ = (U - a[2]) + peak * 4 * (1 - 2 * k); rod.ang = lerp(-120, -24, k) * f; yield
    rod.past.clear(); rod.t = 0; rod.shiver = 12; rod.ang = (-20, -9, -26)[i] * f if not q else (-52, 4, 46)[i] * f if q.big else (-14, 6, -26)[i] * f
    if q: rod.mode = 'foe'; rod.foe = q; q.hits += 0; q.hit(.8 * f, up=0, stun=22, size=1); noisy(q, 16); c.stop = 1; c.jolt = 3; q.speed *= .45
    else:
        rod.mode = 'stuck'; rod.up = 0; c.thud(rod.x, rod.y, .4 + .12 * L); fx(c, 60, lambda k, sc: k < 44 and sc.flat(Cell({(round(math.cos(e) * r), round(math.sin(e) * r * .55)): 'k' if r < 3 + L else 'w' for e in (.4, 1.7, 2.9, 4.1, 5.3) for r in range(2, 4 + 2 * L) if noise2(r, int(e * 9), i) > .2}), rod.x, rod.y))
        for o in c.foes:
            if not o.hidden and abs(o.x - rod.x) < o.w * .6 + 5 and abs(o.y - rod.y) < 8: o.hit(.8 * f, stun=20); break
def calm_after(me): yield from wait(3); yield from me.play(Key(BEHIND[me.level], 8, 0, 'both')); me.p = BEHIND[me.level]; me.calm = True
def talk(me):                                         # level 3: the rods speak to each other: a line runs from one to the next, who stands in it is stung
    c = me.c; hit = {}
    def d(sc, t):
        R = [r for r in me.rods if r.mode in ('stuck', 'foe')]
        if t % 26 > 8 or len(R) < 2: return
        for a, b in zip(R, R[1:]):
            n = max(3, round(math.dist((a.x, a.y), (b.x, b.y)) / 4)); g = {}; ua, ub = a.up + 14, b.up + 14; zig([(lerp(a.x, b.x, i / n) - a.x, lerp(a.y - ua, b.y - ub, i / n) - a.y + (0 if i in (0, n) else (noise2(i, t // 2, 5) - .5) * 13)) for i in range(n + 1)], 'W', g); sc.put(Cell(ink(g) if t % 26 < 4 else g, True), a.x, a.y, shadow=False, z=2)
            for o in c.foes:
                if o.hidden or o in (a.foe, b.foe) or t - hit.get(o, -99) < 20 or not min(a.x, b.x) - 3 < o.x < max(a.x, b.x) + 3 or abs(o.y - lerp(a.y, b.y, (o.x - a.x) / ((b.x - a.x) or 1))) > 9: continue
                hit[o] = t; o.hit(0, stun=14, size=.5); noisy(o, 12)
    c.each.append(d)
def spend(me):                                        # they burn out white and crumble from the top
    R = [r for r in me.rods if r.mode in ('stuck', 'foe')]; me.count = 0
    for i in range(12):
        for r in R: r.k = 1 - (i + 1) / 12; i % 3 == 0 and r.mode != 'out' and me.c.bit(r.x + random.uniform(-2, 2), r.y + 1, r.up + 24 * r.k, random.uniform(-.4, .4), 0, .3, .12, 18, 'Wyuw', shape='chip', rest=10, glow=False); r.white = 1 if i < 4 else 0
        yield
    for r in R: r.mode = 'out'
    me.rods.clear()
def regrow(me, n=22):                                 # new ones creep out of the lid
    tv = me.tv
    for i in range(n): [tv.stub.__setitem__(k, EASE['both']((i + 1) / n)) for k in list(tv.stub)]; i % 5 == 0 and tv.stub and me.c.burst('spark', *view_(tv.pt(tv.h * .5, 0, 0)), 1, 1, lift=1, life=8); yield
    tv.stub.clear()
def view_(p): return p[0], p[1] * D, p[2]
def mouth(me): g = me.tv.glass(); return g[0], me.y + 2
def held(me, n=54):                                   # it hums: low fronts one after the other, his hand on it, the rods hum along
    c, L, tv = me.c, me.level, me.tv; keys.press('light'); yield from turn_up(me, .4, 6); hit = shove(me)
    for i in range(n):
        if i % 8 == 0: wave(me, *mouth(me), me.f, 0, (70, 82, 94)[L - 1], hit); c.jolt = max(c.jolt, 1)
        if i % 16 == 6: [setattr(r, 'shiver', 8) or [wave(me, r.x, r.y, f, 0, 18 + 4 * L, None, wide=.8) for f in (1, -1)] for r in me.rods if r.mode in ('stuck', 'foe')]
        me.p.lean += .02 * math.sin(i * 1.7); yield
    keys.let('light'); yield from calm_(me, 7, 'snow')
def heavy(me):
    c, L, tv = me.c, me.level, me.tv; keys.tap('heavy'); yield from turn_up(me, 1, 5); yield from turn_up(me, 2, 6); [setattr(r, 'answered', False) for r in me.rods]; tv.flash = 2; tv.m = 'white'; knock(tv, -8); c.jolt = 5 + L; c.stop = 1; me.jolt = 3; me.jway = -me.f; wave(me, *mouth(me), me.f, 2, (92, 98, 104)[L - 1], shove(me), rods=me.rods); yield from wait(2); tv.m = 'dark'
    yield from wait(20); me.loud = .5; yield from spend(me); yield from calm_(me, 9, 'snow')
def louder(me, stages):                               # heavy held: a wave a stage; at the third the glass goes
    c, L, tv = me.c, me.level, me.tv; keys.press('heavy', stages)
    for i in range(stages):
        n = i + 1 + (L == 1); yield from turn_up(me, n, 10 if i else 8); yield from wait(3 + 2 * i); keys.stage(i + 1); [setattr(r, 'answered', False) for r in me.rods]; last = i == stages - 1; last and keys.let('heavy')
        tv.flash = 2 + (n > 2); tv.m = 'white'; knock(tv, -5 - 2 * n); c.jolt = 2 + 2 * n + L // 2; c.stop = n - 1; me.jolt = 2 * n; me.jway = -me.f; c.thud(tv.p[0], me.y + 1, .2 + .2 * n); wave(me, *mouth(me), me.f, n, 74 + 14 * n, shove(me), rods=me.rods, wide=.8 + .12 * n)
        if n == 3: split(me)
        yield from wait(2); tv.m = 'dark'; me.loud = max(.5, n - 1); yield from wait(13 if not last else 16)
    me.loud = .4; yield from spend(me); yield from calm_(me, 10, 'dark'); yield from wait(8); tv.m = 'line'; yield from wait(3); tv.m = 'snow'; yield from wait(6); tv.m = 'who'
def split(me):                                        # what glass was left in it goes out as a fan of long splinters, they stand in the ground and fall to dust
    c, f = me.c, me.f; x, y = mouth(me); up = me.tv.glass()[2]; hit = shove(me)
    for i in range(15):
        a = math.radians(-34 + 68 * i / 14 + 5 * (noise2(i, 4) - .5)); r = 34 + 46 * noise2(i, 9); n = round(r / 9) + 1; X, Y = x + f * math.cos(a) * r, y + math.sin(a) * r * .55; l = 5 + 5 * noise2(i, 2); lean = -20 * f + 26 * (noise2(i, 3) - .5)
        def d(k, sc, X=X, Y=Y, l=l, lean=lean, n=n, i=i):
            g = {}; q = min(1, (k + 1) / n); an = math.radians(lean); tip = (math.sin(an) * l, -math.cos(an) * l) if q >= 1 else (-f * l * 1.3, -2); m = l * (1 if k < 34 + i % 5 else max(0, 1 - (k - 34 - i % 5) / 8)) / l; line(g, (0, 0), (tip[0] * m * .5, tip[1] * m * .5), 2, 'Wg'); line(g, (0, 0), (tip[0] * m * 1.2, tip[1] * m * 1.2), 1, 'W'); sc.put(Cell(ink(g), True), lerp(x, X, q), lerp(y, Y, q), lift=lerp(up, 0, q ** 1.5), shadow=False, z=.2 if q >= 1 else 3)
        fx(c, 46, d)
def start(L, x=None, y=60):
    c, me, tv = begin(L, x or (46, 40, 32)[L - 1], y, stands=True); me.count = 0; me.rods = []; me.loud = 0; loudness(me); L == 3 and talk(me); return c, me, (me.x, me.y)
def home(me):
    keys.say(); [setattr(f, 'way', (216, f.y)) or setattr(f, 'speed', 2.6) for f in me.c.foes]; yield from regrow(me); me.tv.m = 'who'; me.tv.stood(); me.p = BEHIND[me.level]; me.calm = True; yield from wait(12)
def by(me, d, dy=0): return lambda: (me.tv.glass()[0] + d * me.f, me.y + 2 + dy)
def c_(L):
    c, me, X0 = start(L); A = mob(c, 192, 62, by(me, DIST[0]), 2.8); B = mob(c, 236, 54, by(me, DIST[1] + 6, -7), 2.4)
    def go():
        keys.say('light: he breaks off a rod and throws it'); yield from wait(28); yield from light(me, A); keys.say('again: up to three stand, and hum'); yield from wait(3); yield from light(me); yield from wait(3); yield from light(me, B if L > 1 else None)
        N = [mob(c, 190 + 14 * i, y, by(me, 70 + 13 * i, dy), 1.9) for i, (y, dy) in enumerate(((66, 7), (52, -9), (73, 13))[:min(3, L)])]; yield from wait(10); keys.say('light held: it hums, and pushes them off'); yield from wait(8); yield from held(me, (46, 52, 58)[L - 1])
        [setattr(q, 'speed', 2.2) for q in N]; yield from wait(8); keys.say('heavy: loud, and every rod answers'); yield from wait(6); yield from heavy(me); yield from home(me)
    return ended(c, go(), 340)
def c_loud(L):
    c, me, X0 = start(L); far = (52, 60, 64)[L - 1]; F = [mob(c, 192 + 14 * i, 60 + dy, by(me, far - 16 + 12 * i, dy), 2.6) for i, dy in enumerate((0, -10, 11, 0)[:1 + L])]
    def go():
        keys.say('first a rod, then'); yield from wait(8)
        for _ in range(min(2, L)): yield from light(me); yield from wait(3)
        keys.say(('heavy held: louder', 'heavy held: twice, each time louder', 'heavy held: louder, till the glass splits')[L - 1]); yield from wait(6)
        L > 1 and c.go(after(24, late(L))); L > 2 and c.go(after(60, late(3, 3.4))); yield from louder(me, L); yield from home(me)
    def late(n, v=2.2): [mob(c, 194 + 16 * i, 60 + dy, by(me, 40 + 15 * i, dy), v) for i, dy in enumerate((3, -9, 13)[:n])]; yield
    return ended(c, go(), 290)
def c_big(L):                                         # it is not pushed: so the rods go into it, and it is loud in there
    c, me, X0 = start(L); f = mob(c, 194, 60, by(me, 50, 1), 2.4, True)
    def go():
        keys.say('a big one: no wave moves it, so'); yield from wait(30); yield from light(me, f); keys.say('the rods go into it'); yield from wait(4); yield from light(me, f); yield from wait(4); yield from light(me, f); f.way = None; yield from wait(12); keys.say('heavy: every rod in it answers')
        yield from wait(6); keys.tap('heavy'); yield from turn_up(me, 1, 5); yield from turn_up(me, 2, 6); c.jolt = 6; me.tv.flash = 2; me.tv.m = 'white'; knock(me.tv, -8); wave(me, *mouth(me), 1, 2, 98, shove(me)); yield from wait(2); me.tv.m = 'dark'; yield from wait(7)
        for i, r in enumerate(me.rods):               # one after the other, it is thrown about on the spot
            r.answered = True; answer(me, r, 2); f.stunned = 30; f.lean = (.24, -.28, .36)[i]; f.shake = 1; c.jolt = 4 + i; yield from wait(9); f.lean *= .4
        f.shake = 0; f.lean = .3; yield from wait(3); smash(f, 1, 2.2, 10); slivers(c, f.x, f.y, 16, 5); c.jolt = 8; c.stop = 2; [wave(me, f.x, me.y + 2, d_, 3, 40, None, wide=1.1) for d_ in (1, -1)]
        yield from wait(10); me.loud = .5; yield from spend(me); yield from calm_(me, 9, 'snow'); yield from home(me)
    return ended(c, go(), 330)
SCENES = dict(c=c_, c_loud=c_loud, c_big=c_big); LEVELS = dict(c_big=(2,))
