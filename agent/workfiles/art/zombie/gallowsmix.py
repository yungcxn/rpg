# gallowsmix.py: the Gallows as picked (plans/form-zombie.txt, page 3): Room on the Rope with What Hangs There. Light: a noose, room for 1, 2, 3; held: he swings them all (both gallowsroom.py's).
# Heavy, a tap: one round, the ropes let go, all who hang fly. Heavy held: the same throw first, then he plants the post and the dead one runs out on its rope at who never hung, a run a stage
import gallowsroom as room_, gallowshungry as hungry_
from gallowsround import *
from gallowsroom import Line, PLACE, ROW, full, mob, queue_, me_print
SPEED = (4, 4.4, 5.6); FOOT = 2; SUNK = 2              # px a frame on its hands by level; where the planted post stands before him, how deep
def start(L, x=46): c, me, ga, X0 = room_.start(L, x); hungry_.Maw(me); ga.paid = 0; return c, me, ga, X0
def quick(me, f):                                     # light, thrown fast, one after the other: gallowsroom.py's noose without its rests
    ga, c, L = me.ga, me.c, me.level; w = me.f; keys.tap('light'); n = len(full(me)); v, long = PLACE[L][n % L]; l = Line(me, v, long, .5); me.lines.append(l); A = LV[L]['ang'] - 3 * n
    yield from to(me, P(sink=2, lean=-.22, head=(-1, 0), near=(3, -12), far=(0, -9), feet=((-4, 0), (4, 0))), 6, A + 18, 'both', -1); ga.who.push(1.2 * w, 0, 0)
    yield from to(me, P(sink=2.6, lean=.36, head=(1, 1), near=(9, -10), far=(6, -8), feet=((-6, 0), (5, 0))), 3, A - 14, 'into', 3)
    h = ga.hook(v); l.long = max(long, abs(f.x - h[0]) + 14); l.reel = 1; h = l.end()[:]
    for i in range(5): q = (i + 1) / 5; l.aim = [lerp(h[0], f.x, q), lerp(h[1], f.y / D, q), lerp(h[2], f.high * 1.4, q) + 8 * math.sin(q * math.pi)]; l.open = min(1, .4 + q); yield
    l.take(f); f.flash = 2; c.stop = 1; c.jolt = 2; c.burst('su', f.x, f.y + 1, f.high * 1.4, 6, 1.6, lift=1, life=12, shape='flake'); far = l.long
    g = me.play(Key(P(sink=3, lean=-.3, head=(-1, 0), near=(1, -12), far=(-2, -9), feet=((-6, 0), (5, 0))), 5, -2, 'out'))
    for i in range(8): next(g, None); q = EASE['both']((i + 1) / 8); l.long = lerp(far, long, q); ga.ang = lerp(A - 14, A + 4, EASE['out'](min(1, (i + 1) / 6))); yield
def reeled(me, lines, after_=6, n=12):                # an empty noose runs back up to the beam, it is never just gone
    yield from wait(after_); at = [(l, l.reel) for l in lines]
    for i in range(n):
        for l, r in at: q = (i + 1) / n; l.reel = lerp(r, .12, EASE['both'](q)); l.open = .5 * min(1, 2.2 * (1 - q))
        yield
    for l in lines: l.gone = True
    me.lines = [l for l in me.lines if not l.gone]
def throw(me):                                        # one round of all of it, and the ropes let go; the same for a tap and for the first beat of the hold
    ga, c, L = me.ga, me.c, me.level; d0 = me.dir; w = me.f; k = Wake(me, None, 5); me.calm = False; me.swinging = True; ga.count = 2; ga.rate = 0; G_ = full(me)
    big = [l for l in G_ if l.f.big]; tug = lambda q: [slip(me, l) for l in big if l.f]
    g = to(me, P(near=(5, -11), far=(3, -8), sink=2, lean=-.14), 6, 60, 'out', yaw=ga.yaw - 40)
    for _ in g: tug(0); yield
    yield from turn(me, 418, 26, tug); me.dir = d0; out = []; c.stop = 2; c.jolt = 5
    G_ = [l for l in G_ if l.f]
    for i, l in enumerate(G_):                        # ahead of him in a fan, whirling
        q = l.f; vx = 6.2 - .5 * i; f = l.drop(w * vx, (me.y + ROW[len(G_)][i] - q.y) / max(24, (me.x + 100 * w - q.x) * w) * vx, 2.2); f.spin = 26 * w; f.lift = min(f.lift, 14); out.append(f); c.burst('su', f.x, f.y, f.lift + 8, 5, 1.8, lift=1, life=12, shape='flake')
    def fly():                                        # whom they meet goes with them
        for i in range(24):
            for f in list(out):
                if f.hidden: out.remove(f); continue
                c.t % 3 == 0 and c.puff(f.x - f.vx, f.y, f.lift + 6, 3.4, ('uwn', 'suw', 'uwk')[L - 1], 9); met = [q for q in c.foes if q is not f and not q.hidden and not q.grip and q not in out and abs(q.x - f.x) < 13 and abs(q.y - f.y) < 9 and f.lift < 18]
                if met or i > 5 and f.lift <= .5 or abs(f.x - 88) > 78:
                    c.thud(f.x, f.y, 1.2); c.stop = max(c.stop, 1 + L // 2); c.jolt = 5; me_print(c, f.x, f.y + 1, 8 + L); [away(q, w) for q in met]; away(f, w); out.remove(f)
            yield
    c.go(fly()); me.lines and c.go(reeled(me, list(me.lines))); k.on = False; me.swinging = False; ga.who.wild = .6; yield from calm(me, d0, 16); ga.who.wild = 0
def away(f, w):                                       # what breaks goes on the way it was thrown, out of his: there others will come
    n = len(f.c.pieces); smash(f, w, 2, 7)
    for p in f.c.pieces[n:]: p.vx = abs(p.vx) * w * .8 + 2.6 * w
def slip(me, l):                                      # a big one's arm: the rope is pulled tight, it is pulled a step along, and out of the noose comes the arm
    f, c = l.f, me.c; h = me.ga.hook(l.v); over = math.dist(h, l.end()) - l.long
    if over <= 0: return
    f.pulled = getattr(f, 'pulled', 0) + 1; f.x -= 1.3 * me.f; l.long += over; f.lean = -.05 * min(6, f.pulled) * me.f
    if f.pulled < 7: return
    l.drop(); f.lift = 0; f.vu = 0; f.stunned = 34; c.jolt = 3; c.burst('su', f.x + 9 * f.f, f.y + 1, f.high * 1.5, 7, 1.8, lift=1, life=14, shape='flake'); c.go(stumble(me, f))
def stumble(me, f, px=8):
    x0, a = f.x, f.lean
    for i in range(12): q = EASE['out']((i + 1) / 12); f.x = x0 - px * q * me.f; f.lean = a * (1 - q) * math.cos(i * .5); i % 3 == 0 and me.c.dust(f.x, f.y, 4, -me.f); yield
    f.lean = 0
def grip(me, ang, up=0, **k):                         # his hands on the post that stands in the ground: the foot stays where it is, whatever he does with it
    a = math.radians(ang); h = me.ga.hold; me.ga.ang = ang; me.p = P(near=(FOOT + math.cos(a) * h, SUNK - up - math.sin(a) * h), far=(FOOT + math.cos(a) * (h - 4), SUNK - up - math.sin(a) * (h - 4)), **k)
def lever(me, n, ang, how='both', sink=2.4, lean=.1): # he leans on it, or hangs on it
    a0, s0, l0 = me.ga.ang, me.p.sink, me.p.lean; me.calm = False
    for i in range(n): q = EASE[how]((i + 1) / n); grip(me, lerp(a0, ang, q), sink=lerp(s0, sink, q), lean=lerp(l0, lean, q), head=(1 if lean > .1 else -1 if lean < -.1 else 0, 1), feet=((-6, 0), (5, 0))); yield
def clods(me, n): me.c.burst('uwk', me.x + FOOT * me.f, me.y + 1, 0, n, 1.5, lift=1.6, shape='chip', rest=26, glow=False)
def stilled(me, n=40, late=8, k=.12):                 # it swings out, and hangs as it hung
    W = me.ga.who; yield from wait(late)
    for i in range(n): [W.O[q].__setitem__(e, lerp(W.O[q][e], p[e], k)) for q, p in W.N.items() if q != 'r0' for e in (0, 1, 2)]; yield
def plant(me):                                        # up with it, down with all his weight: it stands. a breath. what hangs there lifts its head
    ga, c, L = me.ga, me.c, me.level; W = ga.who; A = LV[L]['ang']; me.calm = False; c.go(stilled(me, 18, 0, .16))
    p1 = math.radians(86); h = ga.hold; yield from to(me, P(near=(FOOT + math.cos(p1) * h, SUNK - 6 - math.sin(p1) * h), far=(FOOT, SUNK - 6 - math.sin(p1) * (h - 4)), sink=0, lean=-.06, head=(0, -1), feet=((-4, 0), (4, 0))), 7, 86, 'both', reel=1)
    for i in range(3): grip(me, 86, 6 * (1 - ((i + 1) / 3) ** 2), sink=1.3 * (i + 1), lean=.03 * i, head=(0, 1), feet=((-5, 0), (5, 0))); yield
    c.stop = 2; c.jolt = 4 + L; c.thud(me.x + FOOT * me.f, me.y + 1, .7 + .15 * L); clods(me, 7 + 2 * L); W.push(0, 0, -.8)
    for i in range(9): grip(me, 86, sink=3.9 - .06 * i, lean=.06, head=(1, 2), feet=((-5, 0), (5, 0))); W.wild = .5 * (i > 3); yield
def paid(me, i=0): W = me.ga.who; me.ga.paid = W.reel = max(W.reel, me.ga.paid)      # rope runs out and lies in the grass, it does not grow and shrink with every step
def down(me):                                         # the post tips, the rope runs out, it falls on its hands
    ga, c, L = me.ga, me.c, me.level; W = ga.who; W.wild = 1; r0 = W.reel; g = lever(me, 6, LV[L]['ang'] - 14, 'into', 3.2, .3)
    for i in range(6): next(g, None); W.reel = lerp(r0, (2.5, 2.5, 2.1)[L - 1], (i + 1) / 6); W.push(.45 * me.f, 0, 0); yield
    ga.paid = W.reel; yield from wait(2); W.wild = 0; c.thud(W.mid()[0], me.y, .7)
def butt(me, f, deep=1):                              # its head goes down and into it
    W, c, L = me.ga.who, me.c, me.level; w = me.f; p = W.pin
    for i in range(2): W.pin = [p[0] + 2.5 * w * (i + 1) / 2, p[1], p[2] - 2 * (i + 1)]; yield
    f.flash = 2; f.hits += deep; c.stop = 2; c.jolt = max(c.jolt, 3); c.burst('spark', f.x, f.y + 2, f.high + f.lift, 7, 2.2, 180 if w > 0 else 0, 90, lift=1.8, life=13); c.burst('steel', f.x, f.y + 2, f.high + f.lift + 3, 3, 1.8, 180 if w > 0 else 0, 80, lift=2.6, shape='shard', rest=20, streak=0, life=24)
    for i in range(3): W.pin = [p[0] - (3, 4, 1)[i] * w, p[1], p[2] + (2, 3, 1)[i]]; f.lean = (.2, .12, 0)[i] * -w * (.5 if f.big else 1); yield
    W.pin = p
def onto(me, f, n=4, high=9):                         # the last bit it leaps, hands first
    ga, c, m = me.ga, me.c, me.maw; W = ga.who; w = me.f; m.rake = True; W.hands = None; W.lead = 0; W.grab = (f.x, f.y / D, f.high); yield from hungry_.leap(me, lambda: hungry_.on(me, f), n, high, 'into', lambda i: paid(me)); m.rake = False; m.take(f); f.hit(1.5 * w, stun=30); f.vx = 0; c.stop = 2; c.jolt = 4
def healed(T):                                        # the torn grass closes behind it, before the next comes over it
    for _ in range(40): T.px = {q: (v, t - 1) for q, (v, t) in T.px.items()}; yield
def haul(me, H, pulls):                               # hand over hand home with all it holds; the post bends to every pull
    ga, c, L, m = me.ga, me.c, me.level, me.maw; W = ga.who; w = me.f; B = LV[L]['ang'] - 14; T = hungry_.Trail(c, H); W.hands = None; W.lead = 0; W.N[W.neck][2] = max(4, W.N[W.neck][2])
    x0, y0, z0 = W.N[W.neck]; x1 = me.x + 36 * w; off = {q: (q.x - x0, q.y - y0 * D) for q in H}; r0 = W.reel
    for e in range(pulls):
        a, b = lerp(x0, x1, e / pulls), lerp(x0, x1, (e + 1) / pulls); a0, l0, s0 = ga.ang, me.p.lean, me.p.sink
        for i in range(9):
            q = EASE['out'](max(0, i - 2) / 6); u = (e + q) / pulls; X = lerp(a, b, q); k = min(1, (i + 1) / 3)
            grip(me, lerp(a0, B, EASE['both'](k)) + (12 + 4 * e) * q, sink=lerp(s0, 3.4, k) - .4 * q, lean=lerp(l0, .28, EASE['both'](k)) - .56 * q, head=(1 if i < 3 else -1, 1), feet=((-7, 0), (5, 0)))
            W.pin = [X, lerp(y0, me.y / D + 2, EASE['both'](u)), lerp(z0, 9, min(1, i / 4 + e)) - 3 * math.sin(q * math.pi)]; r1 = max(.3, math.dist(ga.hook(), W.pin) / (W.seg * W.n) * 1.02); W.reel = lerp(r0, r1, k) if not e else r1; ga.paid = 0
            for o in H: g = 1 - u * .55; o.x += (X + (abs(off[o][0]) * g + 7) * w - o.x) * .7; o.y += (W.pin[1] * D + off[o][1] * g - o.y) * .5; o.lean = -.22 * w * (3 <= i < 7)
            if i in (3, 5, 7) and H: o = H[i % len(H)]; c.burst('turf', o.x + 6 * w, o.y + 1, 0, 4, 1.5, 0 if w > 0 else 180, 60, lift=1.2, shape='leaf', rest=16, glow=False)
            yield
        c.jolt = 2
    T.on = False; c.go(healed(T))
    for o in H: o.lean = 0
def broken(f, w, n_=6):                                      # small scrap, soon out of the way of the next run
    n = len(f.c.pieces); smash(f, w, 1.7, n_)
    for p in f.c.pieces[n:]: p.rest = 14; p.g = .42
    yield
def out(me, G, pulls=2):                              # one run: at the first of them, what it can hold more by its level, home, and there it is done with them
    ga, c, L, m = me.ga, me.c, me.level, me.maw; W = ga.who; w = me.f; f = G[0]; ga.ang < LV[L]['ang'] - 10 or c.go(lever(me, 6, LV[L]['ang'] - 14, 'both', 3.2, .3))
    yield from hungry_.scuttle(me, lambda: (f.x, f.y / D + 1), SPEED[L - 1], 20, 30, lambda n: paid(me)); yield from onto(me, f)
    if L < 3: yield from butt(me, f)
    if L == 2 and G[1:]: [m.lock(o) for o in G[1:]]; yield from wait(7); [o.hit(0, stun=20, size=.8) for o in G[1:]]
    if L == 3:
        for o in G[1:]: m.tied.append(f); m.arms = None; yield from onto(me, o, 6, 14); yield from butt(me, o); f = o
    H = m.all(); yield from haul(me, H, pulls)
    if pulls > 1: yield from butt(me, H[0], 2)
    c.stop = 2; c.jolt = 6
    for i, o in enumerate(m.free()): o.hit(1.6 * w, (o.y - me.y) * .05, up=1.2, stun=30, scrap=False); o.hits += 2; c.go(after(1 + 2 * i, broken(o, w)))
def back(me):                                         # it is taken home under the beam, and he pulls the post out of the ground
    ga, c = me.ga, me.c; W = ga.who; W.grab = None; c.go(hungry_.let(me, 9)); yield from lever(me, 5, LV[me.level]['ang'] + 4, 'both', 3, -.2); clods(me, 5); c.go(stilled(me)); yield from rest(me, 12); W.reel = 1; W.wild = 0; ga.paid = 0
def heavy(me): keys.tap('heavy'); yield from throw(me); me.p = me.rest; me.calm = True; me.c.go(stilled(me, 40, 4))
def held(me, runs, say=None):                         # runs: a list of foes a stage
    keys.press('heavy', len(runs)); full(me) and (yield from throw(me)); say and say(0); yield from plant(me); yield from down(me)
    for i, G in enumerate(runs): i and say and say(i); keys.stage(i + 1); yield from out(me, G, (1 if me.level == 3 else 2) if i < len(runs) - 1 else (3, 3, 2)[me.level - 1])
    keys.let('heavy'); say and say(-1); yield from back(me)
def spent(me, swings):                                # who hangs takes every blow he deals: at the last one they break, and the nooses come home empty
    c = me.c; yield from wait(6 + 13 * (swings - 1)); t0 = c.t
    while me.swinging and max(getattr(c, 'kn', {}).values(), default=0) < t0: yield
    c.stop = 2; c.jolt = 6; L_ = list(me.lines)
    for l in full(me): v = [2 * (l.p[-1][e] - l.o[-1][e]) for e in (0, 1)]; f = l.drop(); smash(f, 1 if v[0] > 0 else -1, 1.6)
    def met():                                        # and whom they strike with it
        for _ in range(16): [smash(f, 1 if f.x > me.x else -1, 1.6) for f in list(c.foes) if c.t - getattr(c, 'kn', {}).get(f, -99) < 9 and not f.grip and not f.hidden]; yield
    c.go(met()); c.go(stilled(me, 60, 14)); yield from reeled(me, L_, 8, 12)
def late(c, me, swings): yield from wait(13 * swings - 26); mob(c, 194, me.y + 3, lambda: (me.x + 52, me.y + 3), 3.6)      # the last one to come is there for the last swing
WHO = ('he', 'she', 'it'); HIS = ('his', 'her', 'its'); MANY = ('one', 'two', 'three')
def light(L):
    c, me, ga, X0 = start(L, 56); N = queue_(c, me, L)
    def go():
        keys.say('light: a noose, and it closes'); yield from me.stand(12 if L == 1 else 5)
        for i in range(L): i == 1 and keys.say(f'there is room for {MANY[L - 1]} on this rope'); yield from room_.noose(me, N[i])
        n = 3 if L < 3 else 2; [mob(c, x, y, after_(me, dx, dy), 3) for x, y, dx, dy in ((184, 52, 46, -4), (200, 70, 50, 9))[:1 + (L > 1)]]; keys.say('light held: he swings them all'); yield from me.stand(4); c.go(late(c, me, n)); c.go(spent(me, n)); yield from room_.sway(me, n, 10); [setattr(f, 'way', (200, f.y)) for f in c.foes]; yield from me.stand(16); yield from home(me, *X0)
    return ended(c, go())
def crowd(c, me, L): return [mob(c, 190 + 14 * i, 58 + y, after_(me, 98 + (0, 14, 6)[i], y), 1.3) for i, y in enumerate(ROW[L])]      # whom the thrown ones will meet
def fill(me, N):
    keys.say(f'light: {MANY[me.level - 1]} on the rope'); yield from me.stand(6)
    for f in N: yield from quick(me, f)
    crowd(me.c, me, me.level); yield from to(me, me.rest, 6, LV[me.level]['ang'], 'both'); me.p = me.rest; me.calm = True
def heavy_(L):
    c, me, ga, X0 = start(L); N = queue_(c, me, L)
    def go(): yield from fill(me, N); keys.say(f'heavy, a tap: one round, and {"it flies" if L == 1 else "they fly"}'); yield from me.stand(16); yield from heavy(me); keys.say('a tap ends here: the rope is empty'); yield from me.stand(36); yield from home(me, *X0)
    return ended(c, go())
RUNS = {1: (((92, 12),),), 2: (((86, -22),), ((78, 20), (97, 13))), 3: (((86, -24),), ((84, 24),), ((84, -5), (102, 5)))}      # who is there for each run, from him
SAY = {1: ('held on: he runs out on his rope',), 2: ('held on: she runs out on her rope', 'stage 2: her hair takes two'), 3: ('held on: it runs out on its rope', 'stage 2: and out again', 'stage 3: its rope goes round two')}
def held_(L):
    c, me, ga, X0 = start(L); N = queue_(c, me, L)
    def go():
        yield from fill(me, N); runs = [[] for _ in RUNS[L]]
        def come(i, G): yield from wait(44 + 32 * i); [runs[i].append(mob(c, me.x + dx + (12 if abs(dy) > 9 else 58), me.y + dy if abs(dy) < 10 else -14 - 12 * i if dy < 0 else 114 + 12 * i, after_(me, dx, dy), 2.8)) for dx, dy in G]
        keys.say('heavy held: first the same throw'); yield from me.stand(3); [c.go(come(i, G)) for i, G in enumerate(RUNS[L])]; yield from held(me, runs, lambda i: keys.say(SAY[L][i] if i >= 0 else f'let go: {WHO[L - 1]} hangs there again')); yield from me.stand(4); yield from home(me, *X0)
    return ended(c, go())
def dragged(me, l, dx):                               # light on one that is too big: he lets himself fall back, it comes a step
    ga, c, f = me.ga, me.c, l.f; keys.tap('light'); x0, a0 = f.x, ga.ang; g = me.play(Key(P(sink=3.4, lean=-.4, head=(-1, 0), near=(0, -11), far=(-3, -8), feet=((-7, 0), (5, 0))), 9, -3, 'out')); c.dust(me.x + 5, me.y, 6, 1)
    for i in range(9): next(g, None); q = EASE['both']((i + 1) / 9); f.x = x0 - dx * q; f.lean = .3 * math.sin(q * math.pi) * f.f; ga.ang = lerp(a0, a0 + 9, q); l.long = math.dist(ga.hook(l.v), l.end()) * 1.01; i % 2 == 0 and c.burst('uwk', f.x + 8, f.y + 1, 0, 3, 1.3, 0, 60, lift=1, shape='chip', rest=20, glow=False); yield
    f.lean = 0; f.hit(-1, stun=18, size=1.5); f.vx = 0; c.stop = 2; c.jolt = 3; yield from to(me, me.rest, 8, LV[me.level]['ang'], 'both', 3); l.long = math.dist(ga.hook(l.v), l.end()) * 1.04; me.p = me.rest; me.calm = True
def tug(me, f, n, dx):                                # he hauls, she does not let go: it is pulled along, step by step
    ga, c, W = me.ga, me.c, me.ga.who; w = me.f; B = LV[me.level]['ang'] - 14
    for e in range(n):
        a0, l0, s0, x0, p0 = ga.ang, me.p.lean, me.p.sink, f.x, W.pin[:]
        for i in range(9): q = EASE['out'](max(0, i - 2) / 6); k = min(1, (i + 1) / 3); grip(me, lerp(a0, B, EASE['both'](k)) + 13 * q, sink=lerp(s0, 3.4, k) - .4 * q, lean=lerp(l0, .28, k) - .58 * q, head=(1 if i < 3 else -1, 1), feet=((-7, 0), (5, 0))); f.x = x0 - dx * q * w; f.lean = -.28 * w * math.sin(q * math.pi); W.pin = [p0[0] - dx * q * w, p0[1], p0[2]]; hungry_.pay(me, W.pin, 1.02 + .3 * max(0, 1 - (e * 9 + i) / 6)); i in (4, 6) and c.burst('turf', f.x + 6 * w, f.y + 1, 0, 4, 1.5, 0, 60, lift=1.2, shape='leaf', rest=16, glow=False); yield
        f.lean = 0; c.jolt = 3
def big(L):                                           # too heavy to hang and to throw. the rope holds an arm; the dead one goes for its legs, then for its back
    c, me, ga, X0 = start(L); f = mob(c, 200, 59, (me.x + 104, 59), 3, True); W = ga.who; m = me.maw
    def go():
        keys.say('light: a big one, by its arm only'); yield from me.stand(17); f.way = None; f.x = me.x + 104; f.dir = 'left'; l = yield from room_.noose(me, f); l.long = math.dist(ga.hook(l.v), l.end()) * 1.06; yield from wait(5); keys.say('light again: he drags it a step'); yield from dragged(me, l, 12); yield from me.stand(6)
        keys.say('heavy, a tap: it slips off, it stumbles'); yield from me.stand(4); yield from heavy(me); yield from me.stand(6)
        keys.say('heavy held, rope empty: she runs at once'); f.held_ = True; keys.press('heavy', 2); yield from plant(me); yield from down(me); keys.stage(1); f.stunned = 0
        yield from hungry_.scuttle(me, lambda: (f.x, f.y / D + 1), SPEED[L - 1], 17, 40, lambda n: paid(me)); m.rake = True; W.hands = None; W.lead = 0; W.grab = (f.x, f.y / D + 1, 3); yield from hungry_.leap(me, lambda: (f.x - 9, f.y / D + 2.5, 11), 4, 3, 'into', lambda i: paid(me)); m.rake = False; f.hit(0, stun=26, size=1.6); c.stop = 2; c.jolt = 4; m.lock(f); yield from wait(5); yield from tug(me, f, 2, 7)
        keys.say('stage 2: on its back, its blow hits itself'); keys.stage(2); m.free(); f.held_ = True; f.stunned = 6; m.rake = True; c.go(lever(me, 6, LV[L]['ang'] - 14, 'both', 3.2, .3)); yield from hungry_.leap(me, lambda: (f.x + 7, f.y / D + 2.5, 30), 9, 12, 'both'); m.rake = False; m.lock(f); m.take(f); f.flash = 2; c.jolt = 3; yield from butt(me, f)
        for e in range(7): f.lean = .3 * EASE['out']((e + 1) / 7); W.pin = [f.x + 7 + 3 * (e + 1) / 7, f.y / D + 2.5, 30]; hungry_.pay(me, W.pin); yield
        for e in range(3): f.lean = lerp(.3, -.34, (e + 1) / 3); yield
        c.stop = 3; c.jolt = 6; f.flash = 2; f.hits += 2; c.burst('spark', f.x - 6, f.y + 2, 14, 12, 2.8, lift=1.6, life=16); c.burst('steel', f.x - 6, f.y + 2, 14, 6, 2, lift=2.4, shape='shard', rest=24, streak=0, life=26); yield from wait(5); f.lean = 0; W.pin = [f.x + 7, f.y / D + 2.5, 30]
        yield from tug(me, f, 1, 9); m.free(); c.stop = 3; c.jolt = 8; c.thud(f.x, f.y, 1.4); broken(f, 1, 9).send(None); keys.let('heavy'); keys.say('let go: she hangs there again'); yield from back(me); yield from home(me, *X0)
    return ended(c, go())
SCENES = dict(light=light, heavy=heavy_, held=held_, big=big); LEVELS = dict(big=(2,))
