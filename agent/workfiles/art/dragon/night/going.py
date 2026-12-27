"""going: the Red Lining's moves without a weapon, three levels, facing down, up and right (left mirrors right), on the bones he stands with. moves(name, level) -> [Frame ..]; drawn(frame list, i, level, facing) -> {(x, y): letter}, feet at y 0
a frame's numbers m, px of this level: hip chest head (x ahead, y down), kn kf the near and far knuckle and hn hf the hind feet (ahead, up), open 0 folded .. 1 the open pose he was picked with, low 0 .. 1 drawn down on his arms, stream the hem blown back, rise the hem lifted, flare the hem out to both sides (front and back), wave flutter of the hem (px, phase), tail up, swing, ears 0 laid back .. 1 up, jaw, shut the eyes, sway turn rump (to the side, front and back only), lift px over the ground, fly 0 .. 1 flat in the air, beat 1 wings raised .. -1 pressed down, bank, hang 0 .. 1 the wings slack on the ground
timing and reach are the old body's, accepted 2026-12-25: PACE px a tick, a frame is 2 ticks; near is his right"""
from night import *
from arms import sol
import arms
NAMES = ('idle', 'walk', 'run', 'skim', 'land', 'halt', 'hurt', 'sinks', 'tired', 'rises'); FACINGS = ('down', 'up', 'right', 'left')
PACE = dict(walk=.95, run=1.8); WALK = {1: 10, 2: 12, 3: 14}; RUN = {1: 8, 2: 10, 3: 11}; FAR = {1: 74, 2: 90, 3: 106}; Z = {1: .55, 2: .85, 3: 1.}
REST = dict(hip=(0, 0), chest=(0, 0), head=(0, 0), kn=(0, 0), kf=(0, 0), hn=(0, 0), hf=(0, 0), open=0., low=0., stream=0., rise=0., wave=0., phase=0., tail=0., swing=0., ears=0., jaw=0., shut=0., sway=0., turn=0., rump=0., lift=0., fly=0., beat=0., bank=0., hang=0., flare=0., sn=1., sf=1.)
DEPTH = .42                                                            # a px ahead, seen from the front or behind
class Frame:
    """m: the pose's numbers, ticks of 1/60 s, go: px he went ahead, hit: what lands on this frame, breath (trunk, head)"""
    def __init__(s, m, ticks=2, go=0., hit='', breath=(0, 0)): s.m, s.ticks, s.go, s.hit, s.breath = {**REST, **m}, ticks, go, hit, breath
def add(p, *v): return (p[0] + sum(a[0] for a in v), p[1] + sum(a[1] for a in v), *p[2:])
def part(v, k): return v[0] * k, v[1] * k
# ---- his bones with the numbers on them
AIR = {                                                                # wings in the air, from the shoulder, grown one: raised, level, pressed down; the wrist, then three finger ends
 'near': ([(-6, -21), (-22, -36), (-37, -24), (-33, -6)], [(1, 5), (-7, 18), (-26, 17), (-39, 5)], [(5, 8), (-1, 20), (-20, 21), (-37, 12)]),
 'far': ([(2, -22), (-5, -40), (-20, -38), (-28, -22)], [(4, -14), (-6, -32), (-22, -31), (-29, -17)], [(5, -9), (-3, -20), (-17, -21), (-27, -10)]),
 'half': ([(12, -17), (28, -33), (37, -17), (30, -1)], [(16, -6), (38, -9), (41, 4), (31, 13)], [(14, 1), (30, 14), (27, 23), (18, 21)])}
SPAN = {1: .56, 2: .92, 3: 1.05}
def aloft(which, root, m, lv, s=1):
    up, flat_, low = AIR[which]; b = max(-1., min(1., m['beat'] + m['bank'] * (1 if which != 'far' else -1) * (s if which == 'half' else 1))); trail = m.get('trail', 0.)
    def at(i): v = max(-1., min(1., b + (trail if i else 0))); x, y = mix(flat_[i], up[i], v) if v > 0 else mix(flat_[i], low[i], -v); return root[0] + x * SPAN[lv] * s, root[1] + y * SPAN[lv]
    grass = lambda p: (p[0], min(p[1], m['lift'] - 1)); return grass(at(0)), [grass(at(i)) for i in (1, 2, 3)], b                 # a finger brushes the grass, never goes under it
def slack(a, lv, side, s, k):
    """the wing lies on the grass: wrist out ahead, fingers spread flat behind it"""
    z = {1: .6, 2: .85, 3: 1}[lv]; w = (a.kn[0] + 2 * z, -1.5) if side else (a.kn[0] + 5 * z * s, -1.)
    return w
def moved(q, r):
    m = q.m; lv = q.lv; hip, chest, head = m['hip'], m['chest'], m['head']; mid = part(add(hip, chest), .5); r.up = m['ears']; r.jaw = int(m['jaw'] > .5); r.air = m['lift'] > 2; fly = m['fly']
    for a, n, k in ((r.near, 'kn', 'sn'), (r.far, 'kf', 'sf')): a.set = m[k]; a.go = m[n]
    if q.side:
        n = len(r.trunk) - 1; r.trunk = [add(v, mix(hip, chest, j / n)) for j, v in enumerate(r.trunk)]; k = len(r.neck) - 1; r.neck = [add(v, chest, part(head, j / k)) for j, v in enumerate(r.neck)]; r.head = tuple(round(v) for v in add(r.head, chest, head))
        for a in (r.near, r.far):
            f, u = a.go; a.sh = add(a.sh, chest); a.kn = add(a.kn, (f, -u)); a.el = add(a.el, part(chest, .8), (f * .4, -u * .3)); a.tips = [add(t, mid, (f * .5, -u * .5)) for t in a.tips]; a.at = add(a.at, hip)
        r.legs = [(add(h, hip), add(ft, (m[k][0], -m[k][1])), far) for (h, ft, far), k in zip(r.legs, ('hf', 'hn'))]
        N = len(r.tail) - 1; r.tail = [add(v, part(hip, 1 - j / N * .8), (0, -m['tail'] * j * 1.6 * Z[lv] + m['swing'] * j * j / 6 * Z[lv])) for j, v in enumerate(r.tail)]
        if fly:
            y = r.trunk[0][1]; N = len(r.tail) - 1; r.tail = [mix(v, (r.trunk[0][0] - 2 - j * 6.5 * Z[lv], y + (1 + 1.6 * math.sin(2 * math.pi * m['phase'] * .45 - j * .9) * j / N) * Z[lv], v[2]), fly) for j, v in enumerate(r.tail)]
            for a, w in ((r.near, 'near'), (r.far, 'far')): kn, tips, b = aloft(w, add(a.sh, (-1.5 * lv, -1)), m, lv); wrap(a, kn, tips, fly, -1); a.face = ('in' if b > .3 else 'out') if w == 'near' else 'out'; a.hand = fly < .5
        return r
    f = DEPTH * (-1 if getattr(q, 'back', False) else 1); dy = chest[1] + chest[0] * f; dip = hip[1] + hip[0] * f; sx = m['sway']; n = len(r.trunk) - 1
    r.trunk = [add(v, mix((sx, dy), (m['rump'], dip), j / n)) for j, v in enumerate(r.trunk)]; r.head = round(sx * .6 + m['turn']), round(r.head[1] + dy + head[1] * (1 if f > 0 else .7) + head[0] * f); r.neck = [add(r.neck[0], (sx, dy)), (sx * .5 + m['turn'] * .8, r.head[1] + (r.neck[1][1] - (r.neck[1][1] if False else r.neck[1][1])) + NECK[lv], r.neck[1][2])]
    for a in (r.near, r.far):
        g, u = a.go; a.sh = add(a.sh, (sx, dy)); a.kn = add(a.kn, (0, g * f - u)); a.el = add(a.el, (sx * .6, dy * .8 + g * f * .4 - u * .5)); a.tips = [add(t, (sx * .5, dy * .5 + g * f * .5 - u * .5)) for t in a.tips]; a.at = add(a.at, (m['rump'], dip))
    r.legs = [(add(h, (m['rump'], dip)), (x, y + m[k][0] * f - m[k][1]), far, add(kn, (m['rump'] * .6, dip * .5 + (m[k][0] * f - m[k][1]) * .5))) for (h, (x, y), far, kn), k in zip(r.legs, ('hf', 'hn'))]
    r.tail = [add(v, (m['rump'] * (1 - j / 4) + m['swing'] * j * j / 6 * Z[lv], dip * (1 - j / 4) - m['tail'] * j * Z[lv])) for j, v in enumerate(r.tail)]
    if fly:
        for a in (r.near, r.far): kn, tips, b = aloft('half', add(a.sh, (0, -1)), m, lv, a.s); wrap(a, kn, tips, fly, a.s); a.hand = fly < .5
    return r
def trailing(px, q, hip, foot, far=False):
    """a hind leg stretched out behind him in the air: thigh, hock, the claws last"""
    z = Z[q.lv]; x, y = hip; w = 2.5 * math.sin(2 * math.pi * q.m['phase'] * .5 + far * 2) * (q.lv == 1); T = 'BCDD' if far else 'ABCD'; e = (x - 13 * z, y + 4 * z + w - far)
    lay(px, sol([(x - 1, y, 4.4 * z + .4), (x - 6 * z, y + 4 * z - far, 3 * z + .3), (*e, 1.6 * z + .4)], T)); a, b = round(e[0] - 1), round(e[1]); c = 'y' if far else 'W'
    for d in ((0, 1, 2) if q.lv > 1 else (0, 1)): lay(px, {(a - 1, b - 1 + d): 'C' if far else 'B', (a - 2, b - 1 + d): c})
NECK = {1: 13, 2: 15, 3: 18}
def wrap(a, kn, tips, k, out):
    """from the arm he stands on to the wing in the air: wrist straight, fingers round it, the elbow between"""
    old = a.kn; new = mix(a.kn, kn, k); T = []
    for p, r in zip(a.tips, tips): g, l = arms.turn(old, p, kn, r, k); T.append((new[0] + math.cos(g) * l, new[1] + math.sin(g) * l))
    e = mix(a.sh, new, .5); dx, dy = new[0] - a.sh[0], new[1] - a.sh[1]; a.el = mix(a.el, (e[0] + dy * .16 * out, e[1] - abs(dx) * .1 - 1), k); a.kn, a.tips = new, T
def blown(q, A, i, m, sd, back):
    """one fold of the cloak at rest: its root goes with breast and hip, its end lags, streams and flutters"""
    n = q.m; far = i / 4; hold = far if back else 1 - far; body = mix(n['chest'], n['hip'], (1 - hold) if not back else 0); w = n['wave'] * math.sin(2 * math.pi * (n['phase'] - far * .55)) * (.4 + .6 * (1 - hold))
    if sd: root, end = body, (body[0] * .5 - n['stream'] * (.25 + .75 * far), body[1] * .35 - n['rise'] * (.2 + .8 * far) - w)
    else: f = DEPTH * (-1 if back else 1); y = body[1] + body[0] * f; s = n['sway']; root = (s, y); end = (s * .3 + m * n['stream'] * .5 * (1 - hold if not back else hold) + m * n['flare'] * (.25 + .75 * far), y * .35 - n['rise'] * (.6 + .4 * abs(math.sin(i * 2.1))) - w)
    return [add(A[0], root), add(A[1], mix(root, end, .5)), (add(A[2], end)[0], min(A[2][1] + max(0, end[1]), A[2][1] + end[1], 0) if end[1] <= 0 else min(0, A[2][1] + end[1]))]
# ---- a frame as px
def look(F, i, lv, facing):
    k = F[i % len(F)]; side = facing in ('right', 'left'); q = look_at(lv, side, 0); q.m = {**k.m, 'i': i}; q.old = F[(i - 2) % len(F) if LOOPS.get(id(F), True) else max(0, i - 2)].m; q.b, q.h = k.breath; q.c = getattr(k, 'clock', i); q.back = facing == 'up'; q.blink = k.m['shut'] > .5; q.still = True; return q
LOOPS = {}
def drawn(coat, F, i, lv, facing):
    q = look(F, i, lv, facing); px = {}; coat.body(px, q); m = q.m; low = (9 if q.back else 5 if not q.side else 1) + (m['lift'] if m['fly'] else 0)
    for p in [p for p in px if p[1] > low]: del px[p]
    px = coat.dress(px); close(px); return {(-x, y): c for (x, y), c in px.items()} if facing == 'left' else px
# ---- time
def between(a, b, k): return {n: mix(a[n], b[n], k) for n in a}
def keyed(rows):
    """rows (frame, numbers, how it gets there) -> one set of numbers a frame, up to the last row's frame"""
    rows = [(f, {**REST, **m}, how) for f, m, how in rows]; out = []
    for (f, a, _), (g, b, how) in zip(rows, rows[1:]): out += [between(a, b, how(t, f, g)) for t in range(f, g)]
    return out
def curve(P, n):
    """places (frame, value) -> a smooth value a frame, never past its neighbours"""
    out = []; S = [(b[1] - a[1]) / (b[0] - a[0]) for a, b in zip(P, P[1:])]; T = [0.] + [0. if u * v <= 0 else 2 * u * v / (u + v) for u, v in zip(S, S[1:])] + [0.]
    for i in range(n):
        j = max(0, min(len(S) - 1, sum(1 for p in P[1:] if p[0] <= i))); (a, y0), (b, y1) = P[j], P[j + 1]; h = b - a; u = clamp((i - a) / h)
        out.append((2 * u ** 3 - 3 * u * u + 1) * y0 + (u ** 3 - 2 * u * u + u) * h * T[j] + (3 * u * u - 2 * u ** 3) * y1 + (u ** 3 - u * u) * h * T[j + 1])
    return out
def tread(u, stand, reach, high):
    """a foot at u of its round: stands and is carried back under him, then swings ahead, up fast, down slow"""
    u %= 1
    if u < stand: return reach * (1 - 2 * u / stand), 0.
    v = (u - stand) / (1 - stand); return reach * (2 * ease(v, 0, 1) - 1), high * math.sin(math.pi * v ** .8)
def reach(name, n, stand): return PACE[name] * 2 * n * stand / 2
def fresh(u, n): return clamp(1 - u * n / 6)                            # how freshly a knuckle was set down: the hem jumps with it
def walk(lv):
    """1 scurries and bobs, 2 steps high on long limbs, 3 stalks: the head low and still before shoulders that roll over each planted knuckle"""
    n = WALK[lv]; out = []; stand = .62; A = reach('walk', n, stand) * (.78, .88, 1)[lv - 1]; up = (3, 5, 4.4)[lv - 1]; z = Z[lv]
    for i in range(n):
        u = i / n; s = lambda k, at=0.: math.sin(math.tau * (u * k + at)); F = {f: tread(u - at, stand, A * (1 if f[0] == 'k' else .8), up * (1 if f[0] == 'k' else .7)) for f, at in (('hn', 0), ('kn', .25), ('hf', .5), ('kf', .75))}
        roll = s(2, .5 - .25 * 2 + .08)
        m = [dict(hip=(0, .8 * s(2)), chest=(0, .4 + .9 * s(2, .3)), head=(.6 * s(2, .1), .9 * s(2, .55)), ears=.12 + .12 * s(2, .2), tail=.5 + .4 * s(2), sway=.6 * s(1, .05), turn=.7 * s(1, .12), rise=.6 + .6 * s(2, .2), wave=.8, stream=1),
             dict(hip=(0, .9 * s(2)), chest=(.6, .8 + 1 * s(2, .3)), head=(1 + .8 * s(2, .15), 1.2 + 1 * s(2, .6)), ears=.1 + .1 * s(2, .1), tail=.4 + .3 * s(2), sway=.8 * s(1, .05), turn=1.1 * s(1, .16), rise=.6 + .7 * s(2, .2), wave=1.1, stream=1.6),
             dict(hip=(0, 1 * s(2)), chest=(1, 1.8 + 1.3 * s(2, .3)), head=(2 + .6 * s(2, .1), 3.4 - .7 * s(2, .3)), ears=.05, tail=.3 + .2 * s(2), sway=1.4 * s(1, .05), turn=1 * s(1, .2), rise=.5 + .8 * s(2, .2), wave=1.3, stream=2)][lv - 1]
        m.update(F, rump=-m['sway'] * .9, swing=1.6 * s(1, .3), phase=u, sn=fresh((u - .25) % 1, n), sf=fresh((u - .75) % 1, n)); out.append(Frame(m, 2, PACE['walk'] * 2, 'step' if i in (round(n * .25), round(n * .75) % n) else ''))
    return out
def run(lv):
    """he bounds: both knuckles reach and strike nearly together, the hind legs swing through under him, the cloak streams; between two bounds nothing touches the ground"""
    n = RUN[lv]; out = []; stand = .34; A = min((7, 9.5, 10.5)[lv - 1], reach('run', n, stand)); up = (4, 6, 5.5)[lv - 1]; hop = (2.4, 3.2, 3)[lv - 1]
    for i in range(n):
        u = i / n; s = lambda k, at=0.: math.sin(math.tau * (u * k + at)); F = {f: tread(u - at, stand, A, up) for f, at in (('kf', 0), ('kn', .12), ('hn', .44), ('hf', .5))}; gather = s(1, -.1); z = Z[lv]
        m = dict(hip=(1.8 * gather * z, (.8 + 2.4 * s(1, .42)) * z), chest=((1.6 - 1.2 * gather) * z, (1.6 + 2.6 * s(1, -.02)) * z), head=((3.2 - 1.8 * gather) * z, (3.4 - 2.4 * s(1, .12)) * z), tail=.9 + .8 * s(1, .3), swing=.8 * s(1, .1), ears=.0, stream=(4, 6.5, 8.5)[lv - 1] + 1.5 * s(1, .4), rise=(2.4, 4, 5.4)[lv - 1] + 1.6 * z * s(1, .2), wave=(1.2, 1.8, 2.2)[lv - 1], phase=2 * u, lift=hop * math.sin(math.pi * (u - .7) / .3) if .7 < u else 0)
        m.update(F, sway=.5 * s(1), turn=.6 * s(1, .1), rump=-.6 * s(1), flare=(3.5, 6, 8)[lv - 1] * (1 + .55 * s(1, -.12)), sn=fresh((u - .12) % 1, n), sf=fresh(u, n)); out.append(Frame(m, 2, PACE['run'] * 2, 'step' if i in (0, round(n * .5)) else ''))
    return out
def idle(lv):
    out = []
    for i in range(48):
        s = lambda k, at=0.: math.sin(math.tau * (i / 48 * k + at)); out.append(Frame(dict(swing=.7 * s(1), shut=i in (30, 31, 32), ears=.35 * bump(i, 8, 10, 11, 15), phase=i / 48, wave=.35), 2, breath=(int(s(1) > .1), int(s(1, -.09) > .1)))); out[-1].clock = i
    return out
def halt(lv):
    """knuckles braced ahead, he sits back on his haunches and throws the cloak half open against the air; it falls shut over him late"""
    z = Z[lv]; B = dict(hip=(1 * z, 3.4 * z), chest=(-3 * z, 1 * z), head=(-2.5 * z, -2 * z), ears=1, tail=-.2, kn=(5 * z, 0), kf=(6 * z, 0), hn=(4 * z, 0), hf=(5 * z, 0), stream=-5 * z, rise=4 * z, flare=7 * z, wave=1.5 * z, open=.5); G = [3, 2.6, 2, 1.5, 1, .6, .3]; first = {**REST, **run(lv)[0].m, 'lift': 0, 'sn': 1, 'sf': 1}
    M = keyed([(0, between(first, {**REST, **B, 'open': 0}, .35), ease), (3, B, snap), (6, dict(B, open=.62, tail=1.6, ears=.8), ease), (10, dict(B, open=0, kn=(2 * z, 0), kf=(3 * z, 0), hn=(1, 0), hf=(1, 0), hip=(0, 1.5 * z), chest=(0, 1.5 * z), head=(0, 1), stream=2 * z, rise=1.5 * z, flare=2 * z, tail=.6, ears=.3), ease), (14, {}, ease)])
    for i, m in enumerate(M): m['phase'] = i / 7
    return [Frame(m, 2, G[i] if i < len(G) else 0, 'skid' if i < 6 else '') for i, m in enumerate(M)]
def hurt(lv):
    """thrown back on his haunches, one knuckle off the ground, jaws open, the cloak bursts up"""
    z = Z[lv]; B = dict(hip=(-1 * z, 2 * z), chest=(-4 * z, -.5 * z), head=(-4 * z, -3 * z), ears=.9, jaw=1, shut=1, tail=1.6, kn=(4 * z, 5 * z), kf=(1 * z, 0), stream=-3 * z, rise=6 * z, wave=2 * z, sway=1.5 * z, turn=-2 * z); G = [-2.4, -2, -1.2, -.7, -.3]
    M = keyed([(0, dict(B, chest=(-2.5 * z, .5), head=(-1 * z, -1)), ease), (2, B, snap), (4, dict(B, shut=0), ease), (8, dict(hip=(0, 1.5 * z), chest=(0, 3 * z), head=(1 * z, 3 * z), rise=0, stream=1, tail=.3, ears=.2), ease), (13, {}, ease)])
    for i, m in enumerate(M): m['phase'] = i / 6
    return [Frame(m, 2, G[i] if i < len(G) else 0) for i, m in enumerate(M)]
def tired(lv):
    """his breast hangs between the arms, the head near the grass, jaws open; every breath lifts shoulders and hem"""
    out = []; z = Z[lv]
    for i in range(14):
        k = .5 - .5 * math.cos(math.tau * i / 14); out.append(Frame(dict(hip=(0, (2.4 - .4 * k) * z), chest=(1 * z, (5.6 - 1.9 * k) * z), head=((4, 5, 5)[lv - 1] * z, ((7, 9, 8.5)[lv - 1] - 1.2 * k) * z), kn=(3 * z, 0), kf=(4 * z, 0), tail=-.35, ears=0, jaw=k > .3, shut=k < .16, rise=0, stream=(2.5 - 1.2 * k) * z, sway=0)))
    return out
def sinks(lv): return [Frame(m, 2) for m in keyed([(0, {}, ease), (9, tired(lv)[0].m, ease)])[1:]]
def rises(lv): return [Frame(m, 2) for m in keyed([(0, tired(lv)[0].m, ease), (9, {}, ease)])]
def land(lv):
    z = Z[lv]; return [Frame(m, 2, 0, 'land' if i == 0 else '') for i, m in enumerate(keyed([(0, dict(hip=(0, 3 * z), chest=(0, 5 * z), head=(1 * z, 3 * z), ears=.8, tail=1.4, rise=6 * z, stream=-3 * z, wave=1.5 * z), ease), (3, dict(hip=(0, 3 * z), chest=(0, 4.4 * z), head=(1 * z, 3.4 * z), rise=1.5 * z, tail=.4), snap), (8, {}, ease)]))]
def skim(lv):
    """the low glide: he throws himself off his knuckles, the cloak becomes wings, flat over the grass, and closes over him as he lands. 1 flutters and rocks, 2 trails his long legs, 3 lies still as a blade"""
    air = (16, 17, 19)[lv - 1]; end = 3 + air; n = end + 9; z = Z[lv]; coil = dict(hip=(-1.5 * z, 3.4 * z), chest=(-3 * z, 5.5 * z), head=(-2 * z, 2 * z), ears=.2, tail=.4)
    long = dict(hip=(-3 * z, 0), chest=(3 * z, 1.5 * z), head=(5 * z, 5 * z), tail=1.2, fly=1, open=1); feel = {**long, 'chest': (0, -1.5 * z), 'head': (2 * z, 0), 'hip': (0, 1 * z), 'ears': .8}
    K = [(0, coil, ease), (3, {**coil, 'open': .45, 'fly': .45}, ease), (6, long, ease), (end - 4, long, ease), (end - 1, feel, ease), (end + 1, dict(hip=(0, 3 * z), chest=(0, 4 * z), head=(0, 1 * z), open=.5, fly=.35, ears=.8, tail=1.2, rise=5 * z, kn=(4 * z, 0), kf=(5 * z, 0)), ease), (end + 4, dict(hip=(0, 2 * z), chest=(0, 3 * z), head=(1 * z, 2 * z), rise=2 * z, tail=.5, kn=(2 * z, 0), kf=(2 * z, 0)), ease), (n, {}, ease)]
    M = keyed(K); high = (5, 6, 6)[lv - 1]; rock = (.3, .1, .04)[lv - 1]
    beat = curve([(0, .4), (3, .9), (6, -.7), (9, .7), (12, .82), (end - 5, .72), (end - 1, .95), (end + 1, .9), (n, 0)], n) if lv > 1 else curve([(0, .4), (3, .9), (5, -.7), (7, .8), (9, .85), (11, -.6), (13, .75), (end - 1, .95), (end + 1, .9), (n, 0)], n); trail = curve([(0, 0), (4, .35), (7, -.2), (10, 0), (n, 0)], n)
    up = curve([(0, 0), (3, 0), (6, high), (10, high - 1), (14, high), (end - 3, high - 1.5), (end, 0), (n, 0)], n); G = curve([(0, 0), (3, .2), (5, 1.1), (8, 1), (end - 3, .85), (end, .6), (end + 4, .12), (n, 0)], n); k = FAR[lv] / sum(G)
    hits = {4: 'go', end: 'skid', end + 1: 'skid', end + 2: 'skid'}; hits.update({i: 'wake' for i in range(6, end - 1)})
    for i, m in enumerate(M): m.update(lift=max(0., up[i]), beat=beat[i], trail=trail[i], bank=rock * math.sin((i - 5) * .8) * m['fly'], phase=i / 6)
    return [Frame(m, 2, G[i] * k, hits.get(i, '')) for i, m in enumerate(M)]
def moves(name, lv): F = globals()[name](lv); LOOPS[id(F)] = name in ('idle', 'walk', 'run', 'tired'); return F
