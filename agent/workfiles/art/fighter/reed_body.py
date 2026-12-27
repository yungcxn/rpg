# reed_body.py: the drawn bow's body. Bow: a pose given in the world (x ahead, y down, 0 the ground) whose trunk is a real curve from the belt to the nape; the
# belt, both feet and both hands stand where they are told. Body draws it (trunk px bent along the curve), Reed plays it. gear: reed_gear.py, poses: reed_moves.py
import scene
from reed_art import *
UP = lambda deg: (math.sin(math.radians(deg)), -math.cos(math.radians(deg)))       # 0 up, + ahead, - behind
def rot2(p, deg): a = math.radians(deg); return p[0] * math.cos(a) - p[1] * math.sin(a), p[0] * math.sin(a) + p[1] * math.cos(a)
def twice(px):                                          # every px as four, corners cut where the drawing turns (epx): turned px stay clean
    out = {}; g = px.get
    for (x, y), c in px.items():
        a, b, l, r = g((x, y - 1)), g((x, y + 1)), g((x - 1, y)), g((x + 1, y))
        out[2 * x, 2 * y] = a if l == a and l != b and a != r and a else c; out[2 * x + 1, 2 * y] = r if a == r and a != l and r != b and r else c
        out[2 * x, 2 * y + 1] = l if b == l and b != r and l != a and l else c; out[2 * x + 1, 2 * y + 1] = b if r == b and r != a and b != l and b else c
    return out
@functools.lru_cache(maxsize=None)
def fine(level, view): return tuple(twice(twice(q)) for q in torso(level, view, 0, True))
def pick4(F, x, y): return F.get((math.floor(x * 4 + 2), math.floor(y * 4 + 2)))
class Bow(Pose):
    """hip: the belt. a: the trunk's degrees at the belt and at the nape (0 up, + ahead), the curve runs between. long: belt to nape in px (7 as picked).
    look: the head's degrees. trunk: its own view (an archer's chest is open to us while his head looks ahead). bent 0 to 1: how far the horn on his back is drawn, tilt its axis, grip where it sits (0 belt, 1 nape), size below 1: seen from its end. elbow, knee: 1 or -1, or a place (x, y). near, far, feet: fists and feet in the world. air: the feet turn with him while he goes over. tail: where his cloth streams"""
    def __init__(s, hip=(0, -8), a=(0, 0), near=(-10, -8), far=(10, -9), feet=((-7, 0), (6, 0)), look=0, long=9, air=False, tail=-66, view='right', hands=('fist', 'fist'), elbow=(1, 1), knee=(-1, -1), front=None, head=(0, 0), trunk=None, bent=.2, tilt=-4, grip=.5, size=1, i=0, **k):
        super().__init__(view=view, near=near, far=far, feet=feet, hands=hands, elbow=elbow, knee=knee, front=front, head=head, i=i); s.trunk, s.bent, s.tilt, s.grip, s.size = trunk, bent, tilt, grip, size; s.hip, s.a, s.look, s.long, s.air, s.tail = hip, a, look, long, air, tail; s.roll = a[0]
    def bend(s, o, k, j): return tuple((lerp(a[0], b[0], k), lerp(a[1], b[1], k)) if isinstance(a, tuple) and isinstance(b, tuple) else b if k >= .5 else a for a, b in zip(getattr(s, j), getattr(o, j)))
    def but(s, **k): return Bow(**{**s.__dict__, **k})
    def mix(s, o, k):
        if k >= 1: return o
        m = lambda p, q: p + (q - p) * k; two = lambda p, q: (m(p[0], q[0]), m(p[1], q[1])); w = o if k >= .5 else s; hip, a = two(s.hip, o.hip), two(s.a, o.a)
        def limb(p, q):                                  # in the air, or over: round the belt, else straight
            if not (s.air or o.air): return two(p, q)
            u, v = (rot2((z[0] - n.hip[0], z[1] - n.hip[1]), -n.a[0]) for z, n in ((p, s), (q, o))); e = rot2(two(u, v), a[0]); return hip[0] + e[0], hip[1] + e[1]
        return Bow(hip, a, limb(s.near, o.near), limb(s.far, o.far), (limb(s.feet[0], o.feet[0]), limb(s.feet[1], o.feet[1])), m(s.look, o.look), m(s.long, o.long), s.air or o.air, m(s.tail, o.tail), w.view, w.hands, s.bend(o, k, 'elbow'), s.bend(o, k, 'knee'), w.front, two(s.head, o.head), w.trunk, m(s.bent, o.bent), m(s.tilt, o.tilt), m(s.grip, o.grip), m(s.size, o.size))
def as_bow(p): return p if isinstance(p, Bow) else Bow((-1 + p.lean * 2, -6 + p.sink), (math.degrees(math.atan(p.lean)),) * 2, p.near or REST_HAND[0], p.far or REST_HAND[1], p.feet or REST_FEET, 0, 7, view=p.view, hands=p.hands, elbow=p.elbow, knee=p.knee, front=p.front)
class Body(Man):
    def __init__(s, level, p, gear=None, chains=None):
        p = as_bow(p); s.level, s.p, s.gear = level, p, gear or Gear(); g = s.gear; n = 24; S = [(p.hip[0], p.hip[1])]; A = [p.a[0]]
        for i in range(n): d = p.a[0] + (p.a[1] - p.a[0]) * (i + .5) / n; u = UP(d); S.append((S[-1][0] + u[0] * p.long / n, S[-1][1] + u[1] * p.long / n)); A.append(d)
        s.spine, s.ang = S, A; side = -1 if p.view == 'left' else 1
        def on(t, o):                                    # t 0 the belt, 1 the nape, past both ends straight on; o px ahead of the curve
            j = max(0, min(n, round(t * n))); u = UP(A[j]); e = (t - j / n) * p.long; return S[j][0] + u[0] * e - u[1] * o, S[j][1] + u[1] * e + u[0] * o
        s.on_spine = on; s.shoulder = [on(.62, -3 * side), on(.62, 3 * side)]; s.hip = [on(0, -2.5 * side), on(0, 2.5 * side)]
        s.handat = [reach(s.shoulder[i], q, ARM) for i, q in enumerate((p.near, p.far))]; s.footat = [reach(s.hip[i], p.feet[i], LEG) for i in (0, 1)]
        s.elbow = [p.elbow[i] if isinstance(p.elbow[i], tuple) and math.dist(p.elbow[i], s.shoulder[i]) < 13 and math.dist(p.elbow[i], s.handat[i]) < 13.5 else joint(s.shoulder[i], s.handat[i], *((6.6, 7.6) if math.dist(s.shoulder[i], s.handat[i]) < 13.5 else (7.6, 8.8)), 1 if isinstance(p.elbow[i], tuple) else p.elbow[i]) for i in (0, 1)]
        s.kneeat = [p.knee[i] if isinstance(p.knee[i], tuple) else joint(s.hip[i], (s.footat[i][0], s.footat[i][1] - (1.5 if s.footat[i][1] > -2.5 else 0)), *(lambda d: (3.6, 3.9) if d <= 7.4 else (d * .52, d * .55) if d > 11 else (5.5, 6))(math.dist(s.hip[i], s.footat[i])), p.knee[i]) for i in (0, 1)]
        N = s.neck = on(1, 0); N = (N[0] + p.head[0], N[1] + p.head[1]); hd = lambda q: (lambda a: (a[0] + N[0], a[1] + N[1]))(rot2((q[0], q[1] + 12), p.look))
        s.head, s.crown, s.knot = hd((1, -16)), hd((0, -25)), hd((KNOT[0] * side, KNOT[1])); s.chest, s.belt = on(.6, 0), on(0, 0); s.tf = hd
        s.arm_ang = [math.degrees(math.atan2(s.handat[i][1] - s.elbow[i][1], s.handat[i][0] - s.elbow[i][0])) for i in (0, 1)]; s.leg_ang = [math.degrees(math.atan2(s.footat[i][1] - s.kneeat[i][1], s.footat[i][0] - s.kneeat[i][0])) for i in (0, 1)]
        out = {}; q = g.under(s); out.update(ink(q)) if q else None; thin = 1 + max(0, min(.35, (p.long - 8) * .06)); FT, FH = fine(level, p.trunk or p.view)[0], fine(level, p.view)[1]; T, H = {}, {}
        for x in range(round(min(q[0] for q in S)) - 9, round(max(q[0] for q in S)) + 10):
            for y in range(round(min(q[1] for q in S)) - 9, round(max(q[1] for q in S)) + 10):
                j = min(range(n + 1), key=lambda i: (S[i][0] - x) ** 2 + (S[i][1] - y) ** 2); u = UP(A[j]); dx, dy = x - S[j][0], y - S[j][1]; e = dx * u[0] + dy * u[1]
                if (0 < j < n and abs(e) > .8) or e > .6 or e < -2.4: continue
                c = pick4(FT, -.5 + (-dx * u[1] + dy * u[0]) * thin, -5 - j / n * 7 - min(0, e))
                if c: T[x, y] = c
        for x in range(round(N[0]) - 24, round(N[0]) + 25):
            for y in range(round(N[1]) - 24, round(N[1]) + 25):
                q = rot2((x - N[0], y - N[1]), -p.look); c = pick4(FH, q[0], q[1] - 12)
                if c: H[x, y] = c
        fr = p.front or FRONT[p.view]; arms = [s.limb(i) for i in (0, 1)]; legs = [s.leg(i) for i in (0, 1)]; tail = {}
        for c in s.streams() if level > 1 else (): tail.update(cloth(c, 3 if level < 3 else 2.4, 1.6))
        lay = lambda q: out.update(q) if q else None
        if p.view != 'up' and tail: lay(ink(tail))
        lay(ink(g.behind(s))) if hasattr(g, 'behind') and p.view != 'up' else None
        [lay(legs[i]) for i in (1, 0) if not fr[2 + i]]; [lay(arms[i]) for i in (1, 0) if not fr[i]]; lay(ink(T)); [lay(legs[i]) for i in (1, 0) if fr[2 + i]]; lay(ink(H)); lay(ink(tail)) if tail and p.view == 'up' else None; [lay(arms[i]) for i in (1, 0) if fr[i]]
        q = g.on(s); out.update(ink(q)) if q else None; s.px = tidy(out)
    def streams(s):                                      # his head cloth: short, it streams to p.tail
        out = []
        for l, da in ((2, -12),) if s.level == 2 else ((3, 12), (2, -20)):
            q = [s.knot]
            for i in range(l): u = UP(s.p.tail + da + (10, -12, 14)[(i + s.p.i // 3) % 3]); q.append((q[-1][0] + u[0] * 3.2, min(-1, q[-1][1] + u[1] * 3.2)))
            out.append(q)
        return out
    def limb(s, n):                                      # both fists lit: the one ahead is no dark club
        g = s.gear; q = {}; bone(q, s.shoulder[n], s.elbow[n], 4, 4, ('ybbn', 'bbn')[n]); bone(q, s.elbow[n], s.handat[n], 3, 3, 'oou'); out = ink(q)
        out.update(ink(stamp(HANDS[s.p.hands[n]][0], s.handat[n], s.arm_ang[n]))); out.update(ink(g.hand(s.handat[n], s.arm_ang[n], n, s))); return out
    def leg(s, n):
        g = s.gear; q = {}; th = (g.thigh or ('rrrw', 'rww'))[n]; sh = (g.shin or ('ybbn', 'bnn'))[n]; f = s.footat[n]; up = f[1] < -2.5 or s.p.air; bone(q, s.hip[n], s.kneeat[n], 4.4, 4, th); bone(q, s.kneeat[n], f if up else (f[0], f[1] - 2), 3.6, 3.6, sh); b = {}
        if up: stamp('.bn\nybn\nybn\nybn\nbnn' if not n else '.nn\nbnn\nbnn\nbnn\nnnn', f, s.leg_ang[n], b)
        else: x, y = round(f[0]), round(f[1]); b.update({(x + i, y - 2 + j): c for j, r in enumerate(('.bbn.', 'ybbbn', 'bbnnn') if not n else ('.bbn.', 'bbnnn', 'bnnnn')) for i, c in enumerate(r, -2) if c != '.'})
        q.update(b); out = ink(q); w = g.knee(s.kneeat[n], s.leg_ang[n], n, s); out.update(ink(w)) if w else None; return out
scene.Man = Body
class Reed(Him):
    """him with this style's gear; every pose he plays is a Bow, so his feet stay where they stand; he rests tall (rest: a Bow), his cloth lags behind him"""
    def __init__(s, c, x, y, level, gear=None, rest=None): super().__init__(c, x, y, level, gear); s.z = 1; s.rest = s.p = rest or Bow(); s.flow = -66
    def live(s): p = as_bow(super().live()); s.flow += (p.tail - s.flow) * .25; return p.but(tail=s.flow, long=p.long + (.8 if s.calm and p.i % 8 > 3 else 0))
    def go(s, dx, speed=1.3, run=False, pose=None, turn=True): yield from super().go(dx, speed, run, pose or s.rest.but(a=(12, 14) if run else s.rest.a), turn)
    def play(s, *ks):
        s.calm = False
        for k in ks:
            a, b, x, l0 = as_bow(s.p), as_bow(k.pose), s.x, s.lift; s.smear, s.wide = k.smear, k.wide
            for i in range(k.n):
                t = EASE[k.how]((i + 1) / k.n); s.p = a.mix(b, t); s.x = x + k.go * t * s.f
                if k.lift is not None: s.lift = lerp(l0, k.lift, t)
                yield
            s.smear = ''
    def settle(s, n=8):
        p = as_bow(s.p); w = lambda d: (d + 180) % 360 - 180; d = w(p.a[0]) - p.a[0]; s.p = p.but(a=(p.a[0] + d, p.a[1] + d), look=w(p.look), air=False)
        yield from s.play(Key(s.rest, n, how='both', lift=0)); s.p = s.rest; s.calm = True
