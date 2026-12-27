"""arms: the wyvern both bases share, bones only: no forelegs, he stands and walks on the knuckles of his folded wings, breast low between the arms, draws himself down (24 to 34), throws himself off them (37), hangs (46 to 64), comes down (77) and folds up. from wyvern.py, the forearm a third shorter, the elbow low over the back, the fingers folded over the hip and not over the head
rig(q) -> r, all in px of this frame, feet at y 0:
  trunk neck tail   rows (x, y, radius), hip to breast, breast to skull, root to end
  near far          the two arms, from the front near is his right one (left on the screen, in the light): sh el kn (shoulder, elbow, knuckle = the wing's wrist), tips (three finger ends, upper one first), at (where the last sheet of skin hangs on his flank), s (1 or -1: the side it is on, from the front), hand (True: the knuckle is on the ground and wants a claw), set (0 to 1: how fresh this knuckle was set down: 1 as it touches, gone 12 frames later)
  legs              ((hip, foot, far), ..) the hind legs, far one first; from the front also a knee
  head              (x, y) as head.head() wants it; up 0 to 1: his ears and all that rises; jaw 0 1; air True while he hangs
order: from the side far wing, far arm, far leg, tail, trunk, near leg, neck, head, near wing, near arm. from the front tail, wings, legs, trunk with neck, arms, ears, head
shapes: limb(P, tones) a tube in A B C D, leg and claw plain ones that stand right; plain(px, q) draws him bare: the measure of the bones, not of the look"""
from night import *
import head as head_
SIDE = {
 1: dict(rest=dict(trunk=[(-6, -6, 4), (-2, -7, 4.2), (2, -8.5, 4.2)], neck=[(2, -9, 3.6), (4, -12, 3.2), (5, -14, 3)], sh=(2, -9), kn=(8, -1), el=(-3, -11.5), tips=[(-10, -13), (-14, -9), (-15, -3)], at=(-6, -3),
                    far=(3, -1), hind=(-3, 0), tail=[(-8, -3, 2.4), (-13, -2, 1.7), (-15, -6, 1.1)]),
         low=dict(trunk=[(-6, -6, 4), (-2, -6, 4.2), (2, -7, 4.2)], neck=[(2, -7.5, 3.6), (5, -10, 3.2), (6, -12, 3)], sh=(2, -8), tips=[(-11, -12), (-16, -7), (-15, -2)]),
         up=dict(trunk=[(-5, -7, 4), (-2, -9.5, 4.2), (1, -12.5, 4.2)], neck=[(1, -13, 3.6), (4, -17, 3.2), (5, -19, 3)], sh=(0, -14), kn=(-5, -25), U=6, F=9, tips=[(-15, -33), (-21, -23), (-18, -13)], at=(-6, -8),
                 far=(3, -3), hind=(-2, 0), tail=[(-8, -5, 2.4), (-14, -6, 1.6), (-18, -10, 1)])),
 2: dict(rest=dict(trunk=[(-9, -13, 3.6), (-3, -14.5, 3.4), (3, -16.5, 4.3)], neck=[(3, -17.5, 3.6), (7, -21, 2.9), (8, -25.5, 2.7)], sh=(3, -16.5), kn=(9, -1), el=(-4, -17.5), tips=[(-15, -20), (-20, -15), (-19, -7)], at=(-9, -11),
                    far=(3, -3), hind=(-9, 0), tail=[(-10, -12, 2.6), (-15, -7, 2), (-20, -5, 1.4), (-23, -8, .8)]),
         low=dict(trunk=[(-9, -10.5, 3.8), (-3, -10.5, 3.6), (4, -11, 4.4)], neck=[(4, -12.5, 3.7), (8, -14.5, 3), (9, -18, 2.8)], sh=(4, -12), tips=[(-18, -19), (-24, -13), (-23, -6)]),
         up=dict(trunk=[(-8, -13, 3.8), (-3, -17, 3.6), (2, -22, 4.4)], neck=[(2, -23, 3.7), (6, -28, 3), (7, -33, 2.8)], sh=(0, -23), kn=(-5, -44), U=10, F=16, tips=[(-24, -58), (-35, -44), (-31, -26)], at=(-9, -13),
                 far=(12, -6), hind=(-8, 0), tail=[(-10, -12, 2.8), (-17, -10, 2), (-24, -11, 1.4), (-29, -16, .8)])),
 3: dict(rest=dict(trunk=[(-11, -11.5, 4.8), (-3, -13, 5), (5, -14, 6)], neck=[(6, -15, 5.2), (11, -18, 4.4), (12, -23, 3.9)], sh=(4, -15), kn=(11, -1), el=(-6, -18.5), tips=[(-17, -23), (-24, -18), (-25, -9)], at=(-11, -10),
                    far=(4, -3), hind=(-11, 0), tail=[(-13, -10, 3.6), (-18, -6, 2.6), (-22, -5, 1.7), (-25, -9, 1)]),
         low=dict(trunk=[(-11, -10, 4.8), (-3, -9, 5), (4, -8.5, 6)], neck=[(5, -10, 5), (11, -12, 4.2), (13, -16, 3.8)], sh=(3, -11), tips=[(-21, -23), (-27, -16), (-27, -8)]),
         up=dict(trunk=[(-10, -13, 4.8), (-3, -17, 5), (4, -22, 6)], neck=[(5, -24, 5), (10, -29, 4.2), (12, -34, 3.8)], sh=(2, -25), kn=(-4, -48), U=13, F=17, tips=[(-28, -66), (-43, -49), (-40, -28)], at=(-11, -14),
                 far=(15, -5), hind=(-12, 0), tail=[(-13, -11, 3.6), (-20, -8, 2.6), (-27, -8, 1.7), (-33, -12, 1)]))}
FRONT = {
 1: dict(rest=dict(top=-24, trunk=[(0, -9, 5), (0, -5, 4.5)], sh=(4, -9), kn=(7.5, -1), el=(10, -11), tips=[(13, -13), (14, -8), (12, -3)], at=(4, -4), hind=(3, 0), knee=(5, -4), tail=[(4, -4, 2), (11, -2, 1.6), (14, -6, 1)]),
         low=dict(top=-20, trunk=[(0, -6, 5), (0, -4, 4.5)], sh=(4, -8)),
         up=dict(top=-27, trunk=[(0, -12, 4.6), (0, -7, 4)], sh=(4, -14), kn=(12, -24), U=6, F=8, tips=[(22, -32), (25, -21), (19, -11)], at=(4, -8), hind=(5, -2), knee=(6, -6), tail=[(4, -4, 2), (12, -5, 1.6), (16, -9, 1)])),
 2: dict(rest=dict(top=-35, trunk=[(0, -16, 5), (0, -11, 4.3)], sh=(4.5, -16), kn=(8.5, -1), el=(12.5, -17), tips=[(16.5, -20), (18, -14), (16, -6)], at=(4, -11), hind=(3.4, 0), knee=(5.4, -7), tail=[(3, -10, 2), (11, -4, 1.8), (17, -4, 1.3), (21, -9, .8)]),
         low=dict(top=-29, trunk=[(0, -11, 5.2), (0, -9, 4.4)], sh=(6, -13)),
         up=dict(top=-39, trunk=[(0, -20, 4.8), (0, -13, 3.8)], sh=(5, -23), kn=(17, -40), U=10, F=15, tips=[(35, -53), (40, -36), (31, -20)], at=(4, -14), hind=(6, -6), knee=(7, -12), tail=[(0, -11, 2.4), (2, -4, 2), (10, -1, 1.4), (17, -5, .8)])),
 3: dict(rest=dict(top=-36, trunk=[(0, -15, 6.8), (0, -9, 5.8)], sh=(6.5, -15), kn=(10.5, -1), el=(15, -18.5), tips=[(19, -23), (20, -16), (18, -6)], at=(6, -10), hind=(4, 0), knee=(6, -6), tail=[(4, -8, 3), (13, -4, 2.4), (18, -4.5, 1.7), (21, -8.5, 1)]),
         low=dict(top=-29, trunk=[(0, -10, 7), (0, -7.5, 6.6)], sh=(8, -11), tips=[(21, -20), (22, -13), (20, -5)]),
         up=dict(top=-43, trunk=[(0, -23, 6.6), (0, -16, 4.4)], sh=(7, -25), kn=(21, -44), U=12, F=18, tips=[(41, -60), (46, -40), (40, -23)], at=(5, -18), hind=(7, -9), knee=(9, -14), tail=[(0, -14, 3), (3, -5, 2.4), (12, -1, 1.7), (20, -5, 1)]))}
for T in (SIDE, FRONT):                                                # his arm's two bones, from the elbow he stands with
    for P in T.values(): e, r = P['rest'].pop('el'), P['rest']; r['U'], r['F'] = math.dist(r['sh'], e), math.dist(e, r['kn'])
def sol(P, tones='ABCD', cut=(.3, .03, -.55), n=5, raw=False):
    """a tube lit from the upper left: A only on its edge, B the lit plane, C, D"""
    C = P if raw else crv(P, n); o = {}; S = list(zip(C, C[1:])) or [(C[0], C[0])]
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            best = 9
            for (a, b, r), (d, e, s) in S:
                u, v = d - a, e - b; k = clamp(((x - a) * u + (y - b) * v) / (u * u + v * v or 1)); g, h, w = a + u * k, b + v * k, max(.6, r + (s - r) * k); z = math.hypot(x - g, y - h) / w
                if z < best: best, l = z, (-(x - g) * .6 - (y - h) * .8) / w
            if best <= 1: o[x, y] = l
    return {(x, y): tones[0] if l > cut[0] and ((x - 1, y) not in o or (x, y - 1) not in o) else tones[1] if l > cut[1] else tones[2] if l > cut[2] else tones[3] for (x, y), l in o.items()}
def knee(a, b, u, f, side):
    """two bones from a to b: the joint, on the given side of the way"""
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(.1, math.hypot(dx, dy)); k = (d * d + u * u - f * f) / (2 * d); k = max(-u, min(u, k)); h = math.sqrt(max(0, u * u - k * k)); return a[0] + dx / d * k + dy / d * h * side, a[1] + dy / d * k - dx / d * h * side
def turn(a, p, w, r, k):
    """a finger from one pose to the next by its angle and length, not straight through the body"""
    (x, y), (u, v) = [(p[0] - a[0], p[1] - a[1]), (r[0] - w[0], r[1] - w[1])]; s, e = math.atan2(y, x), math.atan2(v, u); d = (e - s + math.pi) % (2 * math.pi) - math.pi; l = mix(math.hypot(x, y), math.hypot(u, v), k); return s + d * k, l
def line(a, b):
    n = max(1, round(max(abs(b[0] - a[0]), abs(b[1] - a[1])))); return [(round(mix(a[0], b[0], i / n)), round(mix(a[1], b[1], i / n))) for i in range(n + 1)]
def pose(q):
    P = (SIDE if q.side else FRONT)[q.lv]; r, l, u = ({**P['rest'], **P[n]} for n in ('rest', 'low', 'up')); t = q.t
    a = bump(t, 24, 34, 34, 40) + .55 * bump(t, 76, 82, 83, 94); k = q.open; over = .07 * bump(t, 40, 44, 45, 52); o = {}
    late = snap(t, 37, 46) if t < 50 else k                          # the breast goes up first, over arms that still stand: he pushes off
    for n in r:
        if n != 'tips': o[n] = mix(mix(r[n], l[n], a), u[n], late if n in ('kn', 'U', 'F', 'far', 'hind', 'knee') else k)
    o['late'] = late; s = late + over; k = late; o['tips'] = []
    for i, tip in enumerate(r['tips']):
        e = clamp((s * 1.18 - .09 * i)) if k < 1 else 1 + over; g, m = turn(r['kn'], mix(tip, l['tips'][i], a), u['kn'], u['tips'][i], e); g += math.sin((t - 48) * .3 - i * .5) * .08 * k * (-1 if u['kn'][0] < u['sh'][0] or u['sh'][0] < 0 else 1); o['tips'].append((o['kn'][0] + math.cos(g) * m, o['kn'][1] + math.sin(g) * m))
    return o
def step(q, a, b, S=6, A=2, B=32): return (-S * clamp((q.t - A) / (B - A)) + S * ease(q.t, a, b), bump(q.t, a, (a + b) / 2, (a + b) / 2, b)) if A < q.t < B else (0, 0)
def vault(q): return max(0, bump(q.t, 37, 46, 64, 77)) * {1: 2, 2: 5, 3: 9}[q.lv]
def lift(q): return round(vault(q) + (math.sin((q.t - 46) * .3) * .8 * q.open if q.lv > 1 else 0))
def shadow(q): return {1: 13, 2: 15, 3: 19}[q.lv] - round(vault(q) * .5)

AT = {1: (1, 6), 2: (1, 7), 3: (1, 7)}                                  # where the neck enters the side head, from its corner
def rig(q):
    p = pose(q); lv = q.lv; b, h = q.b, q.h; o = types.SimpleNamespace(up=ease(q.t, 36, 44) - ease(q.t, 68, 82), jaw=int(42 <= q.t < 66), air=p['late'] > .5); A = {1: 2, 2: 3, 3: 3}[lv]
    na, fa, nh, fh = step(q, 10, 19), step(q, 24, 32), step(q, 3, 11), step(q, 17, 25); fresh = lambda at: clamp(1 - (q.t - at) / 12) if q.t >= at else 0
    sway = lambda amp: [(x, y - b * .5 * q.side + math.sin(2 * math.pi * q.t / 48 - j) * j * amp, r) for j, (x, y, r) in enumerate(p['tail'])]; o.tail = sway(.45)
    if q.side:
        dy = lambda v, k=1: (v[0], v[1] - b * k, *v[2:]); o.trunk = [dy(v, j / 2) for j, v in enumerate(p['trunk'])]; o.neck = [dy(v) for v in p['neck']]; x, y, r = o.neck[-1]; o.neck[-1] = (x, y - h + b, r); sh = dy(p['sh']); g = q.open
        kn = (p['kn'][0] + na[0], p['kn'][1] - na[1] * A); tips = [(x + na[0] * .8, y - na[1] * A * .8) for x, y in p['tips']]; o.near = types.SimpleNamespace(sh=sh, el=knee(sh, kn, p['U'], p['F'], -1), kn=kn, tips=tips, at=p['at'], s=1, hand=p['late'] < .5, set=fresh(19) if q.t < 60 else fresh(82))
        fx, fy = p['far']; fw = (p['kn'][0] + fx + fa[0], p['kn'][1] + (fy if g > .3 else 0) * g - fa[1] * A); fs = (sh[0] + 3, sh[1]); k = mix(3, fx, g); ftips = [(x + k + (8 - i * 1.5) * g * (lv / 3) + fa[0] * .8, y + mix(2, fy, g)) for i, (x, y) in enumerate(p['tips'])]
        o.far = types.SimpleNamespace(sh=fs, el=knee(fs, fw, p['U'], p['F'], -1), kn=fw, tips=ftips, at=p['at'], s=1, hand=p['late'] < .5, set=fresh(32) if q.t < 60 else fresh(82)); hip = o.trunk[0][:2]; hx, hy = p['hind']; tuck = g * (lv > 1)
        o.legs = [((hip[0] + 3, hip[1] + 1), (hx + 5 + fh[0] * .8, hy - fh[1] * 2 - tuck), True), (hip, (hx + nh[0] * .8, hy - nh[1] * 2), False)]; o.head = (round(o.neck[-1][0]) - AT[lv][0] - 2, round(o.neck[-1][1]) - AT[lv][1] - 1); return o
    o.trunk = [(x, y - b, r) for x, y, r in p['trunk']]; arms = []; o.head = (0, round(p['top']) - h); long = len(head_.FACE[lv][o.jaw].strip().split('\n')); x, y, r = o.trunk[0]; o.neck = [(0, y - 1, r * .8), (0, o.head[1] + long - 5, r * .7)]
    for s, st, at in ((-1, na, 19), (1, fa, 32)):
        sh = (p['sh'][0] * s, p['sh'][1] - b); kn = (p['kn'][0] * s, p['kn'][1] - st[1] * A); arms.append(types.SimpleNamespace(sh=sh, el=knee(sh, kn, p['U'], p['F'], s), kn=kn, tips=[(x * s, y - st[1] * A * .8) for x, y in p['tips']], at=(p['at'][0] * s, p['at'][1]), s=s, hand=p['late'] < .5, set=fresh(at) if q.t < 60 else fresh(82)))
    o.near, o.far = arms; o.legs = [((2 * s, o.trunk[-1][1]), (s * p['hind'][0], p['hind'][1] - st[1] * 2), s > 0, (s * p['knee'][0], p['knee'][1])) for s, st in ((1, fh), (-1, nh))]; return o
limb = sol
def claw(px, q, wr, far=False):
    """the knuckle: a pad and the claw before it"""
    x, y = round(wr[0]), round(wr[1]); a = 'C' if far else 'B'; w = 'y' if far else 'W'
    grid(px, {1: f'''
.kkk.
k{a}{a}kk
k{a}Ck{w}
.kkkk''', 2: f'''
.kkkk.
k{a}{a}{a}kk
kC{a}Ck{w}
.kkkkk''', 3: f'''
..kkkk..
.k{a}{a}{a}kk.
k{a}{a}{a}Ck{w}k
kCC{a}Ck{w}{w}
.kkkkkkk'''}[q.lv], x - (2 if q.lv < 3 else 3), y - {1: 2, 2: 2, 3: 3}[q.lv])
def leg(px, q, hip, foot, far=False):
    T = 'BCDD' if far else 'ABCD'; r = {1: (3.2, 1.6), 2: (3.6, 1.6), 3: (4.8, 2)}[q.lv]; fx, fy = foot; h = {1: 3, 2: 5, 3: 4.5}[q.lv]; heel = (fx - 2.5, fy - h); knee_ = (hip[0] + {1: 4, 2: 5, 3: 5}[q.lv], mix(hip[1], fy, .5))
    lay(px, sol([(*heel, r[1]), (fx - 1, fy - 1.5, r[1])], T)); lay(px, sol([(*hip, r[0]), (*mix(hip, knee_, .7), r[0] * .85), (*heel, r[1])], T)); a = 'C' if far else 'B'; w = 'y' if far else 'W'; x, y = round(fx), round(fy)
    grid(px, f'''
.kkkk.
k{a}{a}{a}kk
k{a}Ck{a}{w}
kkkkkk''' if q.lv > 1 else f'''
.kkk.
k{a}{a}kk
kkkk{w}''', x - 2, y - (3 if q.lv > 1 else 2))
THICK = {1: (2.4, 1.7, 1.4), 2: (2.8, 1.9, 1.5), 3: (4, 2.7, 1.9)}
def plain(px, q):
    r = rig(q); lv = q.lv
    def sheet(a, far=False): lay(px, poly([a.kn, *a.tips, a.at, a.sh, a.el], 'N' if far else 'M'))
    def arm(a, far=False): t = 'BCDD' if far else 'ABCD'; w = THICK[lv]; lay(px, sol([(*a.sh, w[0]), (*mix(a.sh, a.el, .6), w[0] * .8), (*a.el, w[1])], t)); lay(px, sol([(*a.el, w[1]), (*mix(a.el, a.kn, .3), w[1] * 1.2), (*a.kn, w[2])], t)); a.hand and claw(px, q, a.kn, far)
    if q.side:
        sheet(r.far, True); arm(r.far, True); leg(px, q, *r.legs[0]); lay(px, sol(r.tail)); lay(px, sol(r.trunk)); leg(px, q, *r.legs[1]); lay(px, sol(r.neck)); E = head_.ears(q, *r.head, True, r.up); [lay(px, {(x + 3, y - 1): c for (x, y), c in e.items()}) for e in E]; head_.head(px, q, *r.head, True, r.jaw); [lay(px, e) for e in E]; sheet(r.near); arm(r.near)
    else:
        lay(px, sol(r.tail)); sheet(r.far, True); sheet(r.near)
        for hip, (x, y), far, kn in r.legs: lay(px, sol([(x, y - 1.5, 1.7), (*kn, 2.4), (*hip, 3)], 'CCCD'))
        lay(px, sol(r.trunk[::-1] + r.neck)); arm(r.far, True); arm(r.near); [lay(px, e) for s in (1, -1) for e in head_.ears(q, *r.head, False, r.up, s)]; head_.head(px, q, *r.head, False, r.jaw)
COAT = 'black'; body = plain
if __name__ == '__main__':
    for lv in SIDE: print(lv, *('%s: upper %.1f fore %.1f' % (n, T[lv]['rest']['U'], T[lv]['rest']['F']) for n, T in (('side', SIDE), ('front', FRONT))))
