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
# the ends that smoulder: (antler, place in the list, from where on the end to its point, the height of the tongues). never the upright point of a beam: that is a candle
ENDS = {1: ((0, 0, .5, 7),), 2: ((0, 1, .15, 9), (1, 1, .3, 7)), 3: ((0, 3, .15, 11), (1, 3, .25, 8), (0, 1, .2, 7))}
def coals(s, q, B, i):
    me, L, t = s.me, s.me.level, s.me.c.t + s.me.phase; own = i if me.dir != 'up' else 1 - i; h = heat(me); me.coal = [c for c in me.coal if c[0] != i]
    for a, j, u0, high in ENDS[L]:
        if a != own: continue
        b = B[min(j, len(B) - 1)]; A = along(middle(b))
        for p in q:
            u, x, y, r = min(A, key=lambda c: math.dist(c[1:3], p))
            if u < u0 or math.dist((x, y), p) > r + 1.2: continue
            k = (u - u0) / (1 - u0); g = noise2(p[0], p[1] + t // 7, 5); q[p] = 'w' if k < .2 + .3 * g else 's' if h > .5 and g > .6 else 'o' if g > .86 - .2 * h else 'r' if g > .6 else 'w' if g > .3 else 'k'
        me.coal.append((i, j, [spot(A, lerp(u0 + .1, 1, v))[:2] for v in (1., .68, .36, .05)], high * (1 + .7 * h)))
def flames(me):
    """low fire that lies along a burning end and licks up off it in one torn sheet: three tongues, no two alike, blue where it leaves the horn, red where it ends, bent back by the air he walks through"""
    px = {}; t = me.c.t + me.phase
    for i, j, Q, high in getattr(me, 'coal', ()):
        A = along([(x, y) for x, y in Q[::-1]]); F = {}; lean = max(-.62, min(.35, -.3 - me.f * me.vx * .2 + .12 * math.sin(t * .21 + j)))
        for m, (c, k, w0) in enumerate(((.12, .62, .8), (.58, 1., 1.35), (1., .66, .8))):
            x, y = spot(A, c); n = high * k * (.78 + .26 * math.sin(t * (.37 + .08 * m) + 2.3 * m + j)); w0 *= min(1.15, high / 7)
            for h in range(1, R(n) + 1):
                u = max(0, h) / n; mid = x + lean * h * (.4 + .8 * u) + .7 * u * math.sin(h * .8 - t * .6 + m); w = w0 * max(0, 1 - u) ** .75 
                for a in range(-2, 3):
                    if abs(a) <= w + .15: F[R(mid + a), R(y - h)] = 'y' if h == 1 and a == 0 and m == 1 else 'b' if u < .3 else 'p' if u < .42 and high > 5 else 'o' if .42 <= u < .75 and abs(a) < w - .7 else 'r'
        px.update(F); k = (t + 7 * j) % 22             # a rag tears off the highest tongue
        if k < 4: x, y = spot(A, .66); a, b = x + lean * (high + 1 + k) , y - high - 2 - k; px.update({(R(a), R(b)): 'r', (R(a) - 1, R(b) - 1): 'r', (R(a), R(b) - 1): 'r'} if k < 2 else {(R(a), R(b)): 'r', (R(a) - 1, R(b) - 1): 'p'})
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
PER, CLIMB, COOL = {1: 58, 2: 44, 3: 36}, 8, 30
TAKES = {1: ((0,),), 2: ((1, 2), (0, 2)), 3: ((3, 4, 5), (1, 2, 6), (0, 5, 6))}
def runs(s, q, B, i):
    """a thin blue flicker climbs the beam, throws a thread into the ends it takes and leaves them red; they cool from below. at rest nothing of it is seen but soot on the points"""
    me, L, t = s.me, s.me.level, s.me.c.t; own = i if me.dir != 'up' else 1 - i; h = heat(me); per = 12 if h else PER[L]; T0 = t + (0 if h else PER[L] - 10); n = T0 // per; u = T0 % per
    if not h and (own if L == 1 else n % 2 != own): 
        if L == 1 or (n - 1) % 2 != own: return
        n -= 1; u += per                            # the other one still cools
    take = [j for j in TAKES[L][(n // 2) % len(TAKES[L])] if j < len(B)] if L > 1 or not own else [0]; beam = along(middle(B[-1])); top = u / CLIMB; T = 1. if h > .3 else 0. if u < CLIMB + 1 else max(0, 1 - (u - CLIMB - 1) / COOL)
    if T > 0:
        for j in take:
            b = B[j]; A = along(middle(b)); u0 = 1 - (.7 if j < len(B) - 1 else .3) * (.4 + .6 * T)
            for p in q:
                v, x, y, r = min(A, key=lambda c: math.dist(c[1:3], p)); g = noise2(p[0], p[1], 3)
                if math.dist((x, y), p) < r + 1.1 and v > u0 + .1 * g: k = (v - u0) / (1 - u0); q[p] = 's' if T > .9 and k > .3 else 'o' if T * (.5 + k) > .8 else 'r' if T > .22 or k > .6 else 'w'
    if u < CLIMB + 3:
        Q = [spot(beam, v) for v in (max(0, top - .5), max(0, top - .3), max(0, top - .14), min(1, top))]; Q = [(x + (.8 * r + .6) * (1 if (k + u) % 2 else -1), y) for k, (x, y, r) in enumerate(Q)]
        if top < 1.4: [q.__setitem__(p, 'W' if v > .7 else 'y' if v > .36 else 'b') for p, v in taper(Q, lambda v: .5 * (v > .8)).items()]
        for j in take:
            if j == len(B) - 1: continue
            b = B[j]; at = min(beam, key=lambda a: math.dist(a[1:3], b[0][:2]))[0]; k = (top - at) / .4
            if 0 < k < 1.6:
                A = along(middle(b)); C = [spot(A, min(1, max(0, v))) for v in (k - .8, k - .4, k)]
                for p, v in taper([(x + .9 * (1 if (m + u) % 2 else -1), y) for m, (x, y, r) in enumerate(C)], lambda v: 0).items(): q[p] = 'W' if v > .7 else 'y' if v > .35 else 'b'
WAYS = dict(a=scar, b=coals, c=runs)
class Burnt(Rig):
    def simple(s, *A, over=None, front=None, **k): super().simple(*A, over=(lambda q, B, i: WAYS[s.me.burn](s, q, B, i)) if s.me.burn else over, front=front, **k)
def Him(c, x, y, L, look='a', n=None, dir='right', burn=None):
    me = look_.Him(c, x, y, L, look, n, dir); me.burn = burn; me.struck_at = 9999; me.coal = []; me.phase = PHASE[0]; me.rig = Burnt(me, look)
    if burn == 'b': me.over.append(flames); c.each.append(shedding(me))
    return me
