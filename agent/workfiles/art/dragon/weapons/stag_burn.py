"""stag_burn: small burns of the lightning on the stag's antlers (antlers_look.py), three ways: a Struck Once, b Still Burning, c It Runs. nothing here draws from random: the films under it stay the base's frame for frame"""
from antlers_look import *
import antlers_look as look_
PHASE = [0]                                         # where in their flicker the flames begin: set by a clip so that its end meets its start
WARM = 32                                           # frames all of it is brighter after the great bolt
def heat(me): k = me.c.t - me.struck_at; return 0 if k < 0 or k > WARM else 1. if k < 12 else 1 - (k - 12) / (WARM - 12)
def middle(b, n=26): return [*gait.crv(b, n), b[-1]]
def along(P):                                       # place 0 to 1 and x y radius along a branch
    D = [0.]
    for p, q in zip(P, P[1:]): D.append(D[-1] + math.dist(p[:2], q[:2]))
    return [(d / (D[-1] or 1), *p) for d, p in zip(D, P)]
def spot(A, u): return min(A, key=lambda p: abs(p[0] - u))[1:]
def kinked(b, U, amp, seed):                        # corners on the branch, thrown to one rim, then the other
    A = along(middle(b)); o = []
    for i, u in enumerate(U): x, y, r = spot(A, u); p, q = spot(A, max(0, u - .08)), spot(A, min(1, u + .08)); d = math.dist(p[:2], q[:2]) or 1; k = amp * r * (1 if (i + seed) % 2 else -1) * (.6 + .4 * noise2(i, 3, seed)); o.append((x - (q[1] - p[1]) / d * k, y + (q[0] - p[0]) / d * k))
    return o
# the scar: on the beam from u to u, then into which ends (place in the list of STAG) and how far; the far beam of the side view is the front's other one
SCAR = {1: dict(beam=(.2, .34, .48, .6), arms=()), 2: dict(beam=(.26, .38, .48, .6, .7), arms=((1, .5),)), 3: dict(beam=(.3, .39, .48, .57, .66, .75), arms=((3, .55), (1, .42)))}
def scar(s, q, B, i):
    """red deep in it, a broken blue rim on its shadow side, soot on the other; a brighter place goes up it, slowly"""
    me, L, t = s.me, s.me.level, s.me.c.t
    if i != (me.dir == 'up'): return
    h = heat(me); D = SCAR[L]; ways = [(kinked(B[-1], D['beam'], .62, 3), 0., 1.)] + [(kinked(B[j], (.0, .2, .42, .7), .45, j), .5, min(1, f * 1.3 + .4 * h)) for j, f in D['arms']]; core, old = {}, dict(q)
    for P, at, far in ways: core.update({p: at + u for p, u in taper(P, lambda u: 0).items() if p in q and u <= far})
    go = (t / 58) % 1 * 2.2 - .3                    # its breath: the bright place on its way up
    for (x, y), u in core.items():
        lit_ = abs(u - go) < .2 or h > .3
        for p, side in (((x + 1, y), 1), ((x, y + 1), 1), ((x - 1, y), 0)):
            if p in q and p not in core and noise2(p[0] // 2, p[1], 4) < (.62 if side else .34): q[p] = ('y' if lit_ else 'b') if side else 'w'
        d = abs(u - go); q[x, y] = 'W' if h > .75 else 's' if h > .35 or d < .09 else 'o' if d < .24 or h > 0 else 'r'
# the ends that smoulder: (antler, place in the list, from where on the end to its point, the length of the fire). unlike in size: one leads, the others are small
ENDS = {1: ((0, 0, .3, 9),), 2: ((0, 1, .15, 12), (1, 1, .3, 7)), 3: ((0, 3, .15, 14), (1, 3, .25, 9), (0, 1, .2, 6))}
def coals(s, q, B, i):
    me, L, t = s.me, s.me.level, s.me.c.t + s.me.phase; own = i if me.dir != 'up' else 1 - i; h = heat(me); me.coal = [c for c in me.coal if c[0] != i]
    for a, j, u0, high in ENDS[L]:
        if a != own: continue
        b = B[min(j, len(B) - 1)]; A = along(middle(b))
        for p in q:
            u, x, y, r = min(A, key=lambda c: math.dist(c[1:3], p))
            if u < u0 or math.dist((x, y), p) > r + 1.2: continue
            k = (u - u0) / (1 - u0); g = noise2(p[0], p[1] + t // 7, 5); q[p] = 'w' if k < .2 + .3 * g else 'y' if h > .5 and g > .6 else 'b' if g > .86 - .2 * h else 'r' if g > .6 else 'w' if g > .3 else 'k'
        me.coal.append((i, j, [spot(A, lerp(u0 + .1, 1, v))[:2] for v in (1., .68, .36, .05)], high * (1 + .7 * h)))
FIRE = (((.08, .5, 1.), (.42, 1., 1.7), (.8, .62, 1.1)), ((.05, .62, 1.2), (.5, 1., 1.4), (.86, .4, .8)), ((.1, .9, 1.4), (.6, .7, 1.1), (.88, .45, .7)))       # its tongues: from where on the end, how long, how thick at the foot
def flames(me):
    """fire that sits along a burning end and is blown back from it: blue where it leaves the horn, violet where the air bends it over, torn red tips behind (his word: a blueish red mix). never on the point: the point is bare and eaten away"""
    px = {}; t = me.c.t + me.phase; wind = min(1.35, .9 + .18 * abs(me.vx))
    for m_, (i, j, Q, high) in enumerate(getattr(me, 'coal', ())):
        A = along([(x, y) for x, y in Q[::-1]]); F = {}
        for m, (c, k, w0) in enumerate(FIRE[(m_ + i) % 3]):
            x, y = spot(A, c); beat = math.sin(t * (.29 + .07 * m) + 2.3 * m + 1.7 * j); n = high * k * (.86 + .22 * beat); w0 *= min(1.15, high / 11); x -= 1.2; y -= .8; P = []
            for h in range(R(n) + 1): u = h / n; P.append((x - wind * h * (.25 + .75 * min(1, u * 1.6)), y - h * (.8 - .52 * u) + 1.1 * u * math.sin(h * .75 - t * .55 + m)))
            for (a, b), u in taper(P, lambda u: (0 if u * n < 1.6 else .55 if u < .55 else .1) + (.45 if u * n < 1.6 else .75) * w0 * math.sin(min(1, .35 + 1.3 * u) * math.pi * .5) * max(0, 1 - u) ** .8).items() if len(P) > 1 else ():
                v = 'b' if u < .3 + .2 * noise2(a // 2, b + t // 3, 3) else 'p' if u < .62 and noise2(a // 2, b + t // 3, 3) > .3 else 'r'
                if F.get((a, b)) != 'b' or v == 'b': F[a, b] = v
        for (a, b), v in F.items():
            if v == 'b' and F.get((a, b - 1)) in ('b', 'p') and F.get((a - 1, b)) in ('b', 'p'): v = 'y' if (a + t // 4) % 3 else 'b'
            px[a, b] = v
        k = (t + 9 * j) % 26                        # a rag tears off the longest tongue and is carried off behind him
        if k < 6 and high > 8: x, y = spot(A, .5); a, b = x - wind * (high * .95 + 1.6 * k), y - high * .5 - .7 * k; px.update({(R(a) - u, R(b) - (u > 1)): 'pr'[k > 1] if k < 4 else 'p' for u in range(3 - k // 2)})
    return px
def shedding(me):
    """a spark falls off a burning end, a fall of its own, two px long, and lies a moment"""
    P = []
    def d(sc, t):
        if me.hidden or me.burn != 'b': return
        me.cell(); C = me.coal; per = (30, 21, 13)[me.level - 1]; per = per // 2 if heat(me) > .3 else per
        if C and t % per == 3 and (me.c.closing is None or heat(me) > 0): n = t // per; i, j, Q, high = C[n % len(C)]; x, y = Q[0]; P.append([me.x + me.f * x, me.y, -y + 1, (noise2(n, 1, 8) - .5) * 1.5 - .3 * me.vx, .9 + .6 * noise2(n, 2, 8), t])
        for p in list(P):
            p[0] += p[3]; p[2] += p[4]; p[4] -= .16; k = t - p[5]
            if p[2] <= 0: p[2] = p[4] = p[3] = 0
            if k > 26: P.remove(p); continue
            v = 'o' if k < 7 else 'r' if k < 17 else 'p'; s = 1 if p[3] > 0 else -1; sc.put(Cell({(0, 0): v, (-s, 0 if p[4] == 0 else -1 if p[4] < 0 else 1): 'r' if k < 12 else 'p'}, True), p[0], p[1] + 1, lift=p[2], shadow=False, z=1)
    return d
# it runs: (frames between two runs, the ways it can take: into which ends of the list; another one each time)
PER, CLIMB, COOL = {1: 42, 2: 32, 3: 25}, 6, 30
TAKES = {1: ((0,),), 2: ((1, 2), (0, 2)), 3: ((3, 4, 5), (1, 2, 6), (0, 5, 6))}
def runs(s, q, B, i):
    """a blue thread with a white head climbs the beam in six frames and is thrown out into the ends it takes; the way it took is red hot after it and goes out from the skull up, the points last"""
    me, L, t = s.me, s.me.level, s.me.c.t; own = i if me.dir != 'up' else 1 - i; h = heat(me); per = 12 if h else PER[L]; T0 = t + (0 if h else PER[L] - 10); n = T0 // per; u = T0 % per
    if L == 1:
        if own: return
    elif n % 2 != own: n -= 1; u += per             # the other one still cools
    take = [j for j in TAKES[L][(n // 2) % len(TAKES[L])] if j < len(B)] if L > 1 else [0]; main = len(B) - 1; beam = along(middle(B[-1])); out = (u - CLIMB) / COOL
    if out > 1: return
    head = 1.45 * min(1, (u + 1) / CLIMB) ** 1.3; gone = 1.5 * max(0, out) ** .8 - .02 if u >= CLIMB else -1; last = max([min(beam, key=lambda a: math.dist(a[1:3], B[j][0][:2]))[0] for j in take if j != main], default=1) if main not in take else 1.
    core = {p: v for p, v in taper(kinked(B[-1], (0, .16, .3, .46, .6, .74, .88, 1), .5, n), lambda v: .8 if L < 3 else .5).items() if v <= last + .03}
    for j in take:
        if j == main: continue
        at = min(beam, key=lambda a: math.dist(a[1:3], B[j][0][:2]))[0]; core.update({p: at + .45 * v for p, v in taper(middle(B[j]), lambda v: .8).items() if p not in core})
    far = max(core.values())
    for p, v in core.items():
        if p not in q or v > head: continue
        k = v * 1.45 / far if far > 1 else v
        if u < CLIMB: q[p] = 'W' if v > head - .16 else 'y' if v > head - .5 else 'b'
        elif k > gone: age = u - CLIMB; q[p] = 'y' if age < 2 and v < .5 else 'W' if age < 2 else 'o' if age < 7 or k < gone + .08 else 'r'
        elif k > gone - .16: q[p] = 'w'
    if u in (CLIMB - 1, CLIMB):                     # it leaves by the points
        for j in take:
            x, y, r = B[j][-1]; dx, dy = (1 if x > 0 else -1), -1
            for m in (1, 2): q[R(x + dx * m * .6), R(y + dy * m)] = 'W' if u < CLIMB else 'y'
WAYS = dict(a=scar, b=coals, c=runs)
class Burnt(Rig):
    def simple(s, *A, over=None, front=None, **k): super().simple(*A, over=(lambda q, B, i: WAYS[s.me.burn](s, q, B, i)) if s.me.burn else over, front=front, **k)
def Him(c, x, y, L, look='a', n=None, dir='right', burn=None):
    me = look_.Him(c, x, y, L, look, n, dir); me.burn = burn; me.struck_at = 9999; me.coal = []; me.phase = PHASE[0]; me.rig = Burnt(me, look)
    if burn == 'b': me.over.append(flames); c.each.append(shedding(me))
    return me
