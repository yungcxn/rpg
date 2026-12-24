# mantis.py: weapon 5, the Mantis Arms, on body shell: two folded blades from his shoulders. sets: a Twice, b Grass Coloured, c Borrowed Plates (scratch/alien/mantis/page.txt)
import keys
from scene import *
RND = random.uniform
# ---- the arms: an upper arm (at level 3 of two joints) and a blade each, degrees on the picture: 0 ahead, 90 down, -90 up
UP, MID, LONG = (8, 11, 11), (0, 0, 11), (15, 23, 30)
FOLD = (((-138, 122, 1), (-112, 142, 1)), ((-116, 134, 1), (-98, -172, 1)), ((-132, 12, 1), (-104, -16, 1)))       # near, far at rest: upper arm, blade, which side its teeth are on
FRONT = ((-32, 84, -1), (-52, 66, -1), (-74, -14, 1))     # and seen from the front
SMEAR = ('Wso', 'Wyn', 'Weip'); ACC = 'syi'; LIFE = 45      # frames a hole stays open before it shuts by itself
def low(x, y, seed=4): return y <= -2 + 9 * soft(x + 60, 3, seed)      # an effect that meets the ground ends in the grass, torn, never on a ruler
def turnto(a, b, way=0):                             # the way from a to b: shortest, or forced clockwise 1, against it -1
    d = (b - a) % 360; return d if way > 0 else d - 360 if way < 0 else d - 360 if d > 180 else d
def blade(l, u, v, t, B):                            # one px of the blade: u along it, v across, teeth on the side of +v
    if u < -1 or u > B: return
    k = max(0, u) / B
    if l == 1:
        c = -2.8 * math.sin(math.pi * k); w = lerp(3, 5, min(1, k * 3)) * (1 - k ** 2.6) + .7; q = (v - c) / w + .5
        return None if not 0 <= q <= 1 else 'u' if q < .24 else ('W' if .5 < k < .78 or t % 47 < 12 and abs(u - (t % 47) * 1.4) < 1.5 else 's') if q > .7 else 'o' if q < .5 or k < .12 else 's'
    if l == 2:
        c = -4.4 * math.sin(math.pi * min(1, k * 1.02)) + max(0, u - B + 6) ** 2 * .07; tooth = max(0, 2.6 - (u % 4) * .8) if 4 < u < B - 6 else 0; w = 5.2 * (1 - k ** 3) + .8; q = (v - c) / w + .5
        if q > 1 and (v - c) - w / 2 <= tooth: return 'W'
        return None if not 0 <= q <= 1 else 'n' if k > .76 and q > .3 else 'b' if k > .76 else 'W' if q > .9 else 'n' if int(u - q * 3) % 7 < 2 or q < .2 else 'o' if q < .42 else 's'
    c = -7 * math.sin(math.pi * k ** .9) + max(0, u - B + 7) ** 2 * .05; w = 6.4 * (1 - k ** 3.2) * min(1, .55 + k * 2) + .8; q = (v - c) / w + .5; run = (t * 1.3) % (B + 22)
    if q < 0 and (c - w / 2) - v <= max(0, 3.4 - abs((u % 8) - 4) * 1.6) * (3 < u < B - 8): return 'e'
    if not 0 <= q <= 1: return
    if abs(u - run) < 1.6 and q > .2: return 'W'
    if abs(u - run) < 4 and q > .3: return 'e'
    return 'W' if q > .84 and k > .25 else 'e' if q > .72 else 'p' if q < .18 or (abs(q - .45) < .1 and k < .8) or int(u) % 6 == 0 and q < .45 else 'i'
class Mantis(Alien):
    def __init__(s, c, x, y, level, dir='right'):
        super().__init__(c, x, y, 'shell', level, dir); s.arm = [list(q) for q in FOLD[level - 1]]; s.flat = [0, 0]; s.trail = []; s.under = [lambda m: m.limb(1), lambda m: m.limb(0) if m.dir == 'down' else {}]; s.over = [lambda m: m.limb(0) if m.dir != 'down' else {}]
        s.worn = [[], []]; s.green = 0; s.quiet = False; c.each.append(s.smears); s.shut = 0; s.nudge = [0, 0]
    def live(s): p = super().live(); p.hide = (*p.hide, 'spur', 'blade', 'blades'); return p
    def geo(s, i, arm=None, flat=None):              # root, joints, where the blade begins, its degrees, teeth side, how flat it lies, its length
        a1, a2, fl = arm or s.arm[i]; flat = s.flat[i] if flat is None else flat; l = s.level - 1; p = s.p; front = s.dir in ('down', 'up')
        if front and s.calm and arm is None and FRONT[l]: a1, a2, fl = FRONT[l]
        if arm is None and s.calm: w = math.sin(s.c.t * .13 + i * 2) * 2.5 + s.nudge[i]; a1, a2 = a1 + w * .5, a2 + w
        if arm is None: a2 += max(-14, min(14, s.soft * 2.2)); a1 += max(-8, min(8, s.soft))
        m = -1 if front and i == 0 else 1; r = (6 * m, -14 + p.sink) if front else ((-3, 3)[i] + 8 * p.lean, -15 + p.sink); ky = 1 - .68 * flat; J = [r]
        for k, L in ((0, UP[l]), (.42, MID[l])):
            if L: a = math.radians(a1 + turnto(a1, a2) * k); J.append((J[-1][0] + math.cos(a) * L * m, J[-1][1] + math.sin(a) * L * (ky if k else 1)))
        return J, a2 if m > 0 else 180 - a2, fl * m, ky, LONG[l] + 2 * len(s.worn[i])
    def tip(s, i=0, r=1.0): J, a, f, ky, B = s.geo(i); a = math.radians(a); return J[-1][0] + math.cos(a) * B * r, J[-1][1] + math.sin(a) * B * r * ky
    def limb(s, i, plain=False):
        J, a, f, ky, B = s.geo(i); l = s.level; t = s.c.t + i * 19; e = J[-1]; g = math.radians(a); u, v = math.cos(g), math.sin(g); px = {}; R = B + 9
        ex, ey = math.floor(e[0] + .5), math.floor(e[1] + .5)
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                Y = y / ky; c = blade(l, x * u + Y * v, (-x * v + Y * u) * f, t, B)
                if c: px[x + ex, y + ey] = c
        for n, q in enumerate(s.worn[i]):            # plates he took: riveted along it, from the tip back, over its back edge
            claw = q == 'claw'; U = B - (3, 7, 8)[l - 1] - 9 * n + 2 * claw; o = 1.5 + (0, 1.5, 3)[l - 1] * math.sin(math.pi * U / B) + 2 * claw; at = (e[0] + u * U + v * o * f, e[1] + (v * U - u * o * f) * ky); px.update(plate(q, a + 28 * claw * f, at, f))
        px = {q: c for q, c in ink(px).items()} if l < 3 else {**{(x + a, y + b): 'w' for x, y in px for a, b in alien.N4}, **px}
        w = (3.4, 4.2, 3.6)[l - 1]; T = ('yppn', 'bpnn', 'ippn')[l - 1]; T = T[1:] + T[-1] if i and s.dir not in ('down', 'up') else T; arm = {}
        for n, (p, q) in enumerate(zip(J, J[1:])): line(arm, p, q, w - .5 * n, T)
        for n, (x, y) in enumerate(J[1:]):           # the joints: a knuckle
            for a_, b_ in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)): arm[math.floor(x + a_ + .5), math.floor(y + b_ + .5)] = ('s', 's', 'e')[l - 1] if a_ + b_ < 0 else ('o', 'n', 'i')[l - 1]
        px.update(ink(arm)); return {q: c for q, c in px.items() if q[1] <= 3 + s.lift + 30 * s.flat[i]}      # a flat sweep passes before him, over the ground
    def cell(s):
        q = super().cell()
        return Cell(hidden_(q.px, s.green, s.c.t, s.arm_px() if s.green else (), (round((2.5 + 17 * s.p.lean + s.p.head[0]) * s.f), round(-18 + s.p.sink + s.p.head[1]), s.f)), True) if s.green else q
    def arm_px(s): f = s.f; return {(x * f, y) for i in (0, 1) for x, y in s.limb(i)}
    def tick(s):
        super().tick(); t = s.c.t
        if s.calm and not s.quiet:                   # they live: a twitch, at level 3 a clack that lifts dust
            k = t % (41, 53, 60)[s.level - 1]; j = t // 41 % 2
            s.nudge = [0, 0]
            if k in (30, 31, 32, 33): s.nudge[j if s.level < 3 else 0] = (16, -7, 5, -2)[k - 30]; s.nudge[1] = -s.nudge[0] if s.level == 3 else s.nudge[1]
            if k == 31: s.flake(j)
            if s.level == 3 and k == 31: grass(s.c, s.x, s.y, 5, 1.5); s.c.dust(s.x - 6, s.y, 5, -1); s.c.dust(s.x + 6, s.y, 5, 1)
            if s.level == 2 and t % 9 == 0: J = s.geo(t // 9 % 2)[0][-1]; X, Y, h = s.world(J); chip(s.c, 'ripple', X + RND(-3, 3), Y, h + 1, RND(-.2, .2), .28, 20, g=0)
            if s.level == 3 and t % 8 == 0: q = s.tip(t // 8 % 2, RND(.5, 1)); X, Y, h = s.world(q); chip(s.c, 'mote', X, Y, h, RND(-.3, .3) , -.1, 26, g=-.012)
        elif s.calm: s.nudge = [0, 0]
        s.trail.append((s.x, s.lift, s.f, [(s.geo(i)[0], s.geo(i)[1:]) for i in (0, 1)], s.smearing and s.hot, t)); del s.trail[:-9]
    wild = wall = False; hot = (0, 1)                                     # which arms draw a smear in this key
    def flake(s, i):                                 # what falls off them at a twitch
        for r in (.4, .7) if s.level > 1 else (.6,): X, Y, h = s.world(s.tip(i, r)); chip(s.c, ('husk', 'tooth', 'glass')[s.level - 1], X, Y, h, -.3 * s.f + RND(-.2, .2), .5, 40)
    def smears(s, sc, t):                            # a crescent along the way the blade itself went: thin at both ends, a light rim, two tones; the blade is its head, its tail is eaten
        T = s.trail; l = s.level; tones = 'Wlg' if s.wild else ('Wso', 'Wyn', 'Wip')[l - 1]; N = (3, 4, 5)[l - 1]
        for i in (0, 1):
            W = []; last = 0
            for a, b in zip(T, T[1:]):
                if not b[4] or i not in b[4] or a[2] != b[2] or t - b[5] > N + 2: continue
                (J0, (a0, _, k0, B)), (J1, (a1, f1, k1, B)) = a[3][i], b[3][i]; d = a1 - a0; m = max(3, int(abs(d) * B / 40 + math.dist(J0[-1], J1[-1]))); last = b[5]
                for j in range(m): k = (j + 1) / m; W.append((lerp(J0[-1][0], J1[-1][0], k) + (lerp(a[0], b[0], k) - s.x) * s.f, lerp(J0[-1][1], J1[-1][1], k) - lerp(a[1], b[1], k) + s.lift, a0 + d * k, lerp(k0, k1, k), B))
            if len(W) < 5: continue
            old = (t - last) / (N + 1); head = W[-1][2]; W = [w for w in W[int(len(W) * old):] if abs(w[2] - head) < 150]; n = len(W); px = {}
            for j, (ex, ey, A, ky, B) in enumerate(W):
                k = j / max(1, n - 1); th = (5, 7, 9)[l - 1] * math.sin(math.pi * k ** .8) ** .8 * (1 - old * .6) - (2 if l == 2 and j // 4 % 2 else 0); A = math.radians(A); r = 0
                while r <= th:
                    x, y = round(ex + math.cos(A) * (B + .5 - r)), round(ey + math.sin(A) * (B + .5 - r) * ky)
                    if (ky < .8 or low(x, y)) and (k > .35 or soft(x + 9, y, 4) < .25 + k * 2.2): px.setdefault((x, y), tones[0] if r < max(1, th * .28) else tones[1] if r < th * .68 else tones[2])
                    r += .5
            if px: sc.put(Cell({(x * s.f, y): c for (x, y), c in (ink(px) if l < 3 or s.wild else {**{(x + a, y + b): 'p' for x, y in px for a, b in alien.N4}, **px}).items()}, True), s.x, s.y, lift=s.lift, shadow=False, z=.7 if i == 0 else .3)
def mv(me, pose, n, near=None, far=None, how='out', go=0, side=0, lift=None, smear=None, flat=None):      # to a pose; near, far: (upper arm, blade, teeth side, way round)
    A = [list(q) for q in me.arm]; F = list(me.flat); W = [near, far]; D = [None if w is None else (turnto(A[i][0], w[0]), turnto(A[i][1], w[1], w[3] if len(w) > 3 else 0)) for i, w in enumerate(W)]; me.hot = smear if smear is not None else ()
    for j, _ in enumerate(me.play(Key(pose, n, go, how, lift, side, smear=smear is not None))):
        t = EASE[how]((j + 1) / n)
        for i in (0, 1):
            if W[i]: me.arm[i][0] = A[i][0] + D[i][0] * t; me.arm[i][1] = A[i][1] + D[i][1] * t; me.arm[i][2] = W[i][2] if len(W[i]) > 2 and (t > .5 or smear is not None) else me.arm[i][2]
            if flat is not None: me.flat[i] = lerp(F[i], flat, t)
        yield
def back(me, n=9, way=0): r = FOLD[me.level - 1]; yield from mv(me, me.rest, n, (*r[0], way), (*r[1], way), 'both', lift=0, flat=0); me.arm = [list(q) for q in r]; me.p = me.rest; me.calm = True
# ---- what flies: every kind drawn, with a birth and an end
def chip(c, kind, x, y, up, vx=0, vu=0, life=24, g=.16, vy=0, z=2, wait=0, to=None):
    if not hasattr(c, 'chips'): c.chips = []; c.each.append(lambda sc, t: chips_(c, sc))
    c.chips.append(dict(k=kind, x=x, y=y, up=up, vx=vx, vu=vu, vy=vy, life=life, g=g, t=-wait, z=z, s=random.randrange(97), lie=0, to=to))
def chips_(c, sc):
    left = []
    for b in c.chips:
        b['t'] += 1; q = b['t'] / b['life']
        if b['t'] < 0: left.append(b); continue
        if q >= 1: continue
        left.append(b)
        if b['to']: X, Y, H = b['to']; b['vx'] += (X - b['x']) * .05; b['vy'] += (Y - b['y']) * .05; b['vu'] += (H - b['up']) * .05; b['vx'] *= .86; b['vy'] *= .86; b['vu'] *= .86
        if not b['lie']:
            b['x'] += b['vx']; b['y'] += b['vy']; b['up'] += b['vu']; b['vu'] -= b['g']; b['vx'] *= .95
            if b['up'] <= 0 and b['g'] > 0: b['up'] = 0; b['lie'] = 1; b['life'] = min(b['life'], b['t'] + 14)
        px = CHIP[b['k']](b, q, b['lie'])
        if px: (sc.flat(Cell(px, True), b['x'], b['y']) if b['lie'] else sc.put(Cell(px, True), b['x'], b['y'], lift=b['up'], shadow=False, z=b['z']))
    c.chips = left
def stick_(n, a, tones, under=None, bow=0):          # a bent sliver, thick in its middle
    px = {}; x = y = 0
    for i in range(max(2, round(n))): px[round(x), round(y)] = tones[min(len(tones) - 1, int(i / n * len(tones)))]; x += math.cos(a + bow * i); y += math.sin(a + bow * i)
    if under: [px.setdefault((x, y + 1), under) for x, y in list(px)]
    return px
def husk_(b, q, lie): return stick_(5 * (1 - q * .4), (0 if lie else b['t'] * .3) + b['s'], 'sso', 'u', .22)
def tooth_(b, q, lie):
    k = (b['t'] // 3 + b['s']) % 4 if not lie else 0; px = {(0, 0): 'W', (1, 0): 'W', (2, 0): 'y', (0, 1): 'W', (1, 1): 'y', (0, 2): 'n', (-1, 0): 'n'}; return {((x, y), (-y, x), (-x, -y), (y, -x))[k]: c for (x, y), c in px.items()} if q < .8 else {(0, 0): 'y', (1, 0): 'n'}
def glass_(b, q, lie):
    a = b['s'] + b['t'] * (0 if lie else .22); n = 4.5 * (1 - q * .5); px = {}
    for i in range(-5, 6):
        for j in range(-2, 3):
            if abs(i) / n + abs(j) / 1.7 <= 1: px[round(math.cos(a) * i - math.sin(a) * j), round(math.sin(a) * i + math.cos(a) * j)] = 'W' if j < 0 and i > 0 and q < .6 else 'e' if j <= 0 else 'i'
    return {**{(x, y + 1): 'p' for x, y in px}, **px}
def ripple_(b, q, lie):                              # heat over the joint: a bent stroke that widens and breaks in two
    n = 2 + q * 5; return {(round(i), round(math.sin(i * .9 + b['s'] + b['t'] * .4) * 1.2)): 'W' if q < .4 else 'y' for i in range(-round(n), round(n) + 1) if q < .5 or abs(i) > (q - .5) * n * 1.8}
def mote_(b, q, lie):
    n = 4 * math.sin(min(1, .25 + q) * math.pi) + 1; px = {(0, -i): 'W' if i < 1 else 'e' if i < n * .6 else 'i' for i in range(round(n))}; return {**{(x + 1, y): 'p' for x, y in px}, **px}
def blade_(b, q, lie): a = math.atan2(-b['vu'], b['vx'] or .1) + math.sin(b['t'] * .6 + b['s']) * .4 if not lie else .2; return stick_(5 + b['s'] % 3, a, 'g', 'n', .12)
def clod_(b, q, lie): return {(0, 0): 'u', (1, 0): 'u', (2, 0): 'w', (0, 1): 'w', (1, 1): 'w', (1, -1): 'u'}
def bit_(b, q, lie): px = {(0, 0): 'o', (1, 0): 'o', (2, 0): 'u', (0, 1): 'u', (1, 1): 'n', (1, -1): 's'}; k = (b['t'] // 3) % 2; return ink({(y, x) if k else (x, y): c for (x, y), c in px.items()})
def head_(b, q, lie):                                # the end of the big one's hammer, broken off
    R = _tile('''
..kkkkkk.
.ksssskk.
wsssssskk
wussssskk
.kussukk.
..kkkkk..''', 4, 3); k = b['t'] // 4 % 4 if not lie else 0; return {((x, y), (-y, x), (-x, -y), (y, -x))[k]: c for (x, y), c in R.items() if not lie or q < .7 or soft(x + 9, y + 9, 3) > (q - .7) * 3}
CHIP = dict(head=head_, husk=husk_, tooth=tooth_, glass=glass_, ripple=ripple_, mote=mote_, blade=blade_, clod=clod_, bit=bit_)
SHED = ('husk', 'tooth', 'glass')
def spray(c, kind, x, y, up, n, power, way=0, wide=120, lift=1.6, life=26):
    for i in range(n): a = math.radians(way + (i / max(1, n - 1) - .5) * wide + RND(-8, 8)); p = power * RND(.6, 1.2); chip(c, kind, x + math.cos(a) * 3, y + RND(-1, 1), max(1, up - math.sin(a) * 3), math.cos(a) * p, lift * RND(.4, 1.2) - math.sin(a) * p * .5, round(life * RND(.8, 1.2)), vy=RND(-.3, .3))
def grass(c, x, y, n=7, power=2.0, way=None): 
    for i in range(n): a = (way if way is not None else (0 if i % 2 else 180)) + RND(-45, 45); p = power * RND(.5, 1.2); chip(c, 'blade' if i % 3 else 'clod', x, y, 1, math.cos(math.radians(a)) * p, RND(.8, 1.9), 30, g=.17, vy=RND(-.5, .5))
def mark(c, x, y, l, ang=0, n=14, life=40):          # what a blade leaves in the turf: 1 one torn cut, 2 a row of saw bites, 3 a crack that still glows and goes dark
    t0 = c.t; seed = random.randrange(99); a = math.radians(ang); px = {}
    for i in range(-n, n + 1):
        k = 1 - abs(i) / n; o = (soft(i + seed, 3, seed) - .5) * 5; w = (1.6, 1.4, 1.8)[l - 1] * k + .3; w += 1.9 * (l == 2 and i % 5 < 2) * k; o += (4 * (i // 5 % 2) - 2) * k * (l == 3)
        for j in range(-4, 5):
            if abs(j) <= w: px[round(i * math.cos(a) - (o + j) * math.sin(a) * .4), round((i * math.sin(a)) * .5 + (o + j) * .6)] = 'w' if j < w - 1 else 'g' if l < 3 else 'p'
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell({q: ('W' if k < .1 else 'e' if k < .22 else 'i' if k < .45 else 'p') if l == 3 and v == 'w' else ('n' if k < .3 and l == 2 and v == 'w' else v) for q, v in px.items() if soft(q[0] + seed, q[1], 7) > (k - .45) * 1.9}, True), x, y)
    c.each.append(d)
def bite(c, f, ang, l, size=1.0, up=None):           # a blow that lands, on the foe: 1 honey splinters, 2 two rows of teeth that shut, 3 a pane that breaks
    t0 = c.t; x, y, h = f.x, f.y, (f.high + f.lift + 1 if up is None else up); a = math.radians(ang); u, v = math.cos(a), math.sin(a); seed = random.randrange(99); way = 1 if u >= 0 else -1
    def d(sc, t):
        k = t - t0
        if k > (4, 5, 6)[l - 1]: return
        px = {}
        def put(p, q, e): px[round(p * u - q * v), round(p * v + q * u)] = e
        if l == 1:
            for g, L in ((0, 13), (28, 9), (-30, 9), (170, 6), (75, 5)):
                L *= size * (.6, 1, 1, .8, .5)[k]; g = math.radians(g)
                for i in range(round(L * 2)): r = i / 2; w = 1.8 * (1 - r / L) if r > k * 2.4 else -1; [put(math.cos(g) * r - math.sin(g) * j, math.sin(g) * r + math.cos(g) * j, 'W' if k < 2 and abs(j) < w * .6 else 's' if k < 3 else 'o') for j in (-1, 0, 1) if abs(j) <= w]
        elif l == 2:
            gap = (8, 5, 4, 4, 5, 7)[k] * size; L = 9.5 * size
            for i in range(-round(L), round(L) + 1):
                m = 1 - (i / L) ** 2; tooth = (3 - abs(i % 6 - 3)) * 1.5 * m
                for s in (-1, 1):
                    for j in range(round(1.6 * m + tooth) + 1):
                        if soft(i + seed, j * s, seed) > (.18 if k < 4 else .3 + (k - 4) * .25): put(i, s * (gap + 3 * m + 3 - j) * 1.0, 'W' if j > 1 and k < 4 else 'y' if j > 0 else 'n')
        else:
            for n in range(9):
                g = n * .7 + (seed % 7) * .1; L = (15 if n % 3 == 0 else 9) * size * (.55, 1, 1.1, 1.1, 1, .9, .8)[k]; b = math.radians((noise2(n, 1, seed) - .5) * 40)
                for i in range(round(L * 2)):
                    r = i / 2; e = g + b * (r > L * .45)
                    if r < k * 2.2 or k > 3 and soft(i, n, seed) < (k - 3) * .3: continue
                    for j in (0, 1) if r < L * .6 else (0,): put(math.cos(e) * r + j, math.sin(e) * r, 'W' if k < 2 or r < L * .3 else 'e' if k < 4 else 'i')
                if n % 2 == 0 and k < 4: r = L * .55; [put(math.cos(g + q * .07) * r, math.sin(g + q * .07) * r, 'e') for q in range(10)]
        px = {(x_, y_): e for (x_, y_), e in px.items() if low(x_, y_ - h)}
        if px: sc.put(Cell(ink(px) if l < 3 else {**{(p + i, q + j): 'p' for p, q in px for i, j in alien.N4}, **px}, True), x, y + 2, lift=h, shadow=False, z=3 if l == 1 else -9)
    c.each.append(d); spray(c, SHED[l - 1], x, y, h, (3, 4, 5)[l - 1], 2.2 * size, 0 if way > 0 else 180, 110); spray(c, 'bit', x, y, h, round(2 * size), 1.8, 0 if way > 0 else 180, 90, 2, 24)
def hidden_(px, k, t, arms, eyes):                   # plate by plate the land's own colours: legs, trunk, then head and blades; only the eyes stay and a shiver runs over his outline
    out = {}
    for (x, y), c in px.items():
        n = 2 if (x, y) in arms or y < -18 else 0 if y > -10 else 1; g = (k - n) * 1.35; m = soft(x + 30, y + 60, 8)
        if m > g: out[x, y] = c
        elif m > g - .16 and g < 1.3: out[x, y] = 'W' if (x + y) % 2 else 's'
        elif c in 'kw': 
            if soft(x + 9, y + t // 3, 2) < .74: out[x, y] = 'n' if (x * 3 + y * 5) % 7 == 0 else 'g'
        elif (x * 5 + y * 3 + 90) % 11 < 2: out[x, y] = 'g'
        elif (y + t) % 46 < 3 and c in 'sWyeip': out[x, y] = 'g'
        else: out[x, y] = 'l'
    if eyes and k > 2.2 and t % 50 > 3:              # what is left of him: two slits of eyes under a dark brow
        x, y, w = eyes
        for a, tip in ((-3, 0), (2, 1)): out.update({(x + (a + i) * w, y + j): v for (i, j), v in {(-1, -1 + tip): 'k', (0, -1): 'k', (1, -1): 'k', (2, -tip): 'k', (0, 0): 's', (1, 0): 'W', (0, 1): 'n', (1, 1): 'n'}.items()})
    return out
def _tile(rows, u0, v0): R = [r.strip() for r in rows.strip().split('\n')]; return {(x - u0, y - v0): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
TILE = dict(crab=_tile('''
......nn......
.b...knnk...b.
.bb.ouuukuu.bb
..booouuuuwub.
.ooowwouuwwwoo
oooooowwooooow
.ooooooooooow.
..wwoooooowwo.
.n..owwoow..n.''', 7, 5), claw=_tile('''
...WW......
..WWy....WW
.WWy......Wy
.Wyy.....yWy
.Wyyb...yWyb
.byyyb.yyyb.
..byyyyyyb..
...bnybbn...
....bbbn....
....nbn.....''', 5, 7), big=_tile('''
...ss..sss..s...
..soooosoooosok.
.soouuooooouuoos
soounnuooounnuoo
oouuuuuoouuuuuou
wwwwwwwwwwwwwwww
ouunouuuuounouuw
uuuuuwkuuuuuuw..
.uuw...uuwkuuw..
.uw.....w...w...''', 8, 5))                             # out of the crab's own sprite: its back with the knob and the stumps of its legs, its claw; the big one's breast
def plate(q, a, at, f):                              # a plate that was a foe's, laid along a (degrees), its outer rim away from the teeth
    T = TILE[q]; return ink(shape(lambda u, v: T.get((round(u), round(v * f))), a, (9, 9), (round(at[0]), round(at[1]))))
# ---- the foes: rocked by a blow, 17 px of their own each, they walk at him from where they stand
class Mob(Foe):
    lv = 0; bare = False; near_ = 21; lost = 0; keep = 17
    def __init__(s, c, x, y, big=False, dir='left', hp=3, speed=.5): super().__init__(c, x, y, big, dir, hp); s.speed = speed; s.stay = None
    def come(s, me, gap=None, dy=0, speed=None): s.speed = speed or s.speed; s.way = lambda: (me.x + (gap or s.near_ + 6 * s.big) * (1 if s.x > me.x else -1), me.y + dy); return s
    def hit(s, vx=1.5, *a, **k):
        super().hit(vx, *a, **{'scrap': False, **k})
        if s.big: s.vx = vx * .5; s.lv += max(-.15, min(.15, vx * .05)); s.sq = .9
        elif not s.vu: s.lv += max(-.2, min(.2, vx * .07))
    def tick(s):
        super().tick(); s.lean += s.lv; s.lv = (s.lv - s.lean * .22) * .74; s.sq += (1 - s.sq) * .3
        if s.lift <= 0 and not s.grip and not s.hidden:
            for o in [*s.c.foes, s.c.me]:
                d = s.x - o.x; m = s.keep + 6 * (s.big or getattr(o, 'big', False)) if o is not s.c.me else 14
                if s.keep == 0 and o is s.c.me: continue      # it walks by before him
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 13: s.x += (1 if d > 0 or d == 0 and id(s) > id(o) else -1) * min(1.2, (m - abs(d)) * .3)
        if s.stunned <= 0 and s.way is None and not s.held_: s.dir = 'left' if s.x > s.c.me.x else 'right'
    broken = False; kneel = 0
    def cell(s):
        k = s.lean; s.lean = k if abs(k) > .02 else 0; q = super().cell(); s.lean = k
        if s.broken: q = Cell({(x, y): 'k' if 5 + y % 3 <= x * s.f else c for (x, y), c in q.px.items() if not (y <= -17 and x * s.f > 5 + y % 3 + (y % 2))}, True)      # the hammer is a stump
        if s.kneel:                                  # its legs fold under it, the trunk comes down and forward
            d = 6 * s.kneel; q = Cell({(round(x + (3 * s.kneel * s.f if y < -7 else 0) + (-y - 7) * .16 * s.kneel * s.f * (y < -7)), round(y + d if y < -7 else y * (1 - d / 8))): c for (x, y), c in sorted(q.px.items(), key=lambda e: -e[0][1])}, True)
        return q
    def wreck(s, power=1.7, n=9, way=0):
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; q = s.cell(); s.hidden = True; s.grip = None; me = s.c.me
        for px, mx, my in parts(q, n, 3):
            vx = mx * .12 * power + way + RND(-.4, .4); land = s.x + mx + vx * 14
            if abs(land - me.x) < 20: vx += math.copysign(1.6, s.x - me.x)
            s.c.pieces.append(Piece(px, s.x + mx, s.y + RND(-3, 4), s.lift - my, vx, RND(-.3, .4), RND(1, 2.8), spin=random.choice((-.15, .1, .2)), rest=14))
        s.c.puff(s.x, s.y, s.high + s.lift, 5, 'Wyyb', 13, vu=.5)
def pair(c, *q): return [Mob(c, *v) for v in q]
# ---- the weapon itself
def arms(level):
    c = Stage(); me = Mantis(c, (40, 46, 58)[level - 1], 72, level)
    def go():
        yield from me.stand(34); yield from me.go(44); yield from me.stand(5); yield from me.go(-44, run=True); yield from me.stand(8); me.dir = 'down'; yield from me.stand(16); me.dir = 'right'; yield from me.stand(12)
    return film(c, go())
# ---- his blows: what each arm does; fn runs on the frame it lands
WIND, REACH = P(sink=2, lean=-.12, head=(-1, 0), feet=((-5, 0), (3, 0))), P(sink=3, lean=.3, head=(1, 0), feet=((8, 0), (-6, 0)))
LOW, HIGH = P(sink=5, lean=.24, head=(1, 0), feet=((-5, 0), (6, 0))), P(sink=0, lean=-.14, head=(0, 0), tilt=-8, feet=((-3, 0), (5, 0)))
OPEN, SHUT = P(sink=3, lean=-.16, feet=((-7, 0), (5, 0))), P(sink=4, lean=.34, head=(1, 1), feet=((9, 0), (-8, 0)))
def blow(me, wind, hit, fn, n=(6, 2, 3), arms_=(0,), go=(-2, 7), how='line', flat=0):      # a long step back is eased at both ends
    """wind, hit: (pose, near, far); fn on the frame it lands; the blade stands a moment where it struck"""
    yield from mv(me, wind[0], n[0], wind[1], wind[2], 'both' if abs(go[0]) > 8 else 'out', go[0], flat=flat)
    for j, _ in enumerate(mv(me, hit[0], n[1], hit[1], hit[2], how, go[1], smear=arms_, flat=flat)):
        if j == n[1] - 1: fn()
        yield
    yield from mv(me, hit[0], n[2])
def over(me, fn, **k): return blow(me, (WIND, (-128, -152, 1), None), (REACH, (-24, 34, 1, 1), None), fn, **k)                        # the near one, down from behind his head
def rip(me, fn, **k): return blow(me, (LOW, None, (24, 86, -1)), (HIGH, None, (-34, -46, -1, -1)), fn, **{'arms_': (1,), 'go': (1, 2), **k})      # the far one, up from the grass
def cross(me, fn, **k): return blow(me, (OPEN, (-140, -165, 1), (60, 120, -1)), (SHUT, (-20, 30, 1, 1), (0, -24, -1, -1)), fn, **{'arms_': (0, 1), 'go': (-3, 9), **k})      # both, shut like shears
def gate(me, fn, n=(9, 2, 5), **k): return blow(me, (P(sink=0, lean=-.2, head=(-1, -1), feet=((-6, 0), (4, 0))), (-104, -128, 1), (-84, -100, 1)), (SHUT, (-14, 44, 1, 1), (-30, 24, 1, 1)), fn, n=n, arms_=(0, 1), go=(-3, 10), **k)    # both from over his head
def struck(me, reach, ang, push=1.5, up=0, size=1.0, hp=1, dy=10, stun=22, back_=0, shove=0):      # what is drawn hits: all before him as far as the blade goes
    c = me.c; got = ahead(c, reach, dy, back_)
    for f in got: f.hp -= hp; f.hit(push * me.f, shove, up=up, stun=stun); bite(c, f, ang if me.f > 0 else 180 - ang, me.level, size)
    if got: c.stop = max(c.stop, 1); c.jolt = max(c.jolt, 2)
    for f in got:
        if f.hp <= 0: f.wreck(way=1.2 * me.f)
    return got
# ---- a: the hole a blow leaves in the air
class Hole:
    """stands open where the blade stopped, trembles, slams shut after wait frames (None: till told), pulls in who is near and strikes once more. big: drags from far. twin: at level 3 a second one tears crosswise out of its seam"""
    def __init__(s, c, x, y, up, ang, l, size=1.0, wait=LIFE, big=False, twin=None, hp=1, throw=None, front=False):
        s.c, s.x, s.y, s.up, s.a, s.l, s.size, s.wait, s.big, s.hp, s.throw = c, x, y, up, math.radians(ang), l, size, wait, big, hp, throw; s.twin = l == 3 if twin is None else twin; s.t = 0; s.k = None; s.seed = random.randrange(99); s.L, s.W = (10, 12, 16)[l - 1] * size, (3.2, 4, 5)[l - 1] * size; s.swell = 0; s.dead = False; s.drag = big; s.front = front
        if big: s.W *= 1.5; s.up = max(s.up, s.L * .72); s.got = []
        c.holes = [h for h in getattr(c, 'holes', []) if not h.dead] + [s]; c.each.append(s.draw)
    def near(s, r=0): return [f for f in s.c.foes if not f.hidden and abs(f.x - s.x) <= s.L * (abs(math.cos(s.a)) * .8 + .3) + f.w * .6 + r and abs(f.y - s.y) <= 9]
    def shut(s, wait=0): s.wait = s.t + wait
    def step(s):
        s.t += 1; c = s.c
        if s.k is None and s.wait is not None and s.t >= s.wait: s.k = 0; s.got = s.near(6)
        if s.k is None:
            if s.t % (3 if s.big else 7) == 2:      # the grass is drawn to it
                g = RND(0, math.tau); r = s.L * (2.2 if s.big else 1.5); chip(c, 'blade' if s.t % 2 else 'clod', s.x + math.cos(g) * r, s.y + math.sin(g) * 5, 1, 0, .4, 14, 0, to=(s.x, s.y, s.up))
            if s.drag:
                for f in c.foes:
                    d = s.x - f.x; O = [h for h in c.holes if h.drag and h.k is None and not h.dead]
                    if not f.hidden and f.lift <= 0 and s is min(O, key=lambda h: abs(h.x - f.x)) and 5 < abs(d) < 52 and abs(f.y - s.y) < 22: v = 2.5 * (1 - abs(d) / 80) * (.3 if f.big else 1); f.x += math.copysign(v, d); f.y += (s.y - f.y) * .09; f.stunned = max(f.stunned, 9); f.lean = math.copysign(.3, d); f.dir = 'left' if d > 0 else 'right'; chip(c, 'clod', f.x, f.y, 1, -math.copysign(1, d), .8, 14) if s.t % 4 == 0 else 0
            return
        s.k += 1
        if s.k <= 2:
            for f in s.got: f.x += (s.x - f.x) * .4; f.stunned = max(f.stunned, 8)
        if s.k == 3: s.got += [f for f in s.near(5) if f not in s.got]; s.slam()
        if s.k > 9: s.dead = True
    def slam(s):
        c = s.c; me = c.me; c.jolt = max(c.jolt, 2 + s.l // 2 + 2 * s.big); g = math.degrees(s.a); mark(c, s.x, s.y + 1, s.l, 0, round(s.L * .9)); grass(c, s.x, s.y, (4, 6, 8)[s.l - 1] + 5 * s.big, 2.1); spray(c, SHED[s.l - 1], s.x, s.y, s.up, 3 + s.l + 3 * s.big, 2.6, 0, 360, 1.4)
        for f in s.got:
            if f.hidden: continue
            f.hp -= s.hp; w = s.throw(f) if s.throw else (1 if f.x >= me.x else -1) * 2.2; last = f.hp <= 0 and not s.twin
            f.hit(w, up=1.7 if s.throw else 2.8, stun=26, spin=0 if last else w * 4)
            if last: f.wreck(2.1, 9, w * .5)
        if s.big and s.got: c.stop = max(c.stop, 2)
        if s.twin and not s.dead: h = Hole(c, s.x, s.y, s.up, g + 90, s.l, s.size * .8, 7, False, False, s.hp, s.throw); h.got = s.got
    def draw(s, sc, t):
        if s.dead: return
        s.step(); k = s.k; l = s.l; u, v = math.cos(s.a), math.sin(s.a); px = {}; tr = s.t * 5 // 2
        if k is None or k < 3:
            g = min(1, (.35 + s.t * .3)); w = s.W * g * (1 + .12 * math.sin(s.t * .9)) * (1 + s.swell) * (1.3, .9, .4)[k] if k is not None else s.W * g * (1 + .12 * math.sin(s.t * .9)) * (1 + s.swell); L = s.L * (.7 + .3 * g) * (1 + s.swell * .5); R = math.ceil(L) + 3
            near_ = s.wait is not None and s.wait - s.t < 8
            for x in range(-R, R + 1):
                for y in range(-R, R + 1):
                    p, q = x * u + y * v, -x * v + y * u; e = 1 - (abs(p) / L) ** 1.7 if abs(p) < L else 0
                    if e <= 0: continue
                    h = abs(q) / max(.3, w * e ** .8 * (.72 + .6 * soft(round(p) + 40, s.seed + (q > 0) * 9 + s.t // 5, s.seed)))
                    if h > 1: continue
                    deep_ = soft(p * .9 + 30 - tr * .3 * (1 if p > 0 else -1), q * 1.4 + 20, s.seed)
                    px[x, y] = (('W' if near_ or l > 1 and p * (s.t % 9 - 4) > 0 else ACC[l - 1]) if q < 0 else (ACC[l - 1] if l < 3 else 'e')) if h > .74 or w * e < 1.4 else ('n' if l == 1 else 'b' if l == 2 else 'p') if deep_ > .66 else 'n' if deep_ > .52 and l > 1 else 'k'
            px = {**{(x + a, y + b): ('u', 'n', 'p')[l - 1] for x, y in px for a, b in alien.N4}, **px}
        else:                                        # shut: a white seam, and out of it to both sides the blow
            j = k - 3; L = s.L * (1.35, 1.5, 1.3, 1, .8, .6, .4)[min(6, j)]
            for i in range(-round(L * 2), round(L * 2) + 1):
                p = i / 2; m = 1 - abs(p) / L; w = m * (2.4, 1.6, 1, .6, .3, 0, 0)[min(6, j)] * s.size; q = -w
                while q <= w: px[round(p * u - q * v), round(p * v + q * u)] = 'W' if j < 3 else ACC[l - 1]; q += .5
                far = (4, 9, 13, 16, 18, 19, 20)[min(6, j)] * (.6 + .18 * l) * s.size; H = L * .75
                if abs(p) < H:
                    z = 1 - (p / H) ** 2; th = (2.6, 3, 2.4, 1.6, 1, .5, .2)[min(6, j)] * z
                    for sd in (-1, 1):
                        jag = {1: 0, 2: 2.4 * abs(round(p) % 6 - 3) / 3, 3: 4 * (soft(round(p) + 20, sd + 5, s.seed) - .5)}[l]; o = far * (.45 + .55 * z) + jag; q = 0
                        while q <= th:
                            if j < 2 or soft(round(p) + sd * 7, j + round(q), s.seed) > j * .15: px[round(p * u - sd * (o - q) * v), round(p * v + sd * (o - q) * u)] = SMEAR[l - 1][0 if q < th * .45 and j < 3 else 1]
                            q += .5
            px = ink(px) if j < 5 and l < 3 else {**{(x + a, y + b): 'p' for x, y in px for a, b in alien.N4}, **px} if l == 3 and j < 5 else px
        px = {(x, y): e for (x, y), e in px.items() if low(x, y - s.up, s.seed)}
        sc.flat(Cell({(x, y): 'g' for x in range(-round(s.L), round(s.L) + 1) for y in range(-2, 3) if (x / s.L) ** 2 + (y / 2.4) ** 2 < 1 and soft(x + s.seed, y, 3) > .35}), s.x, s.y + 1) if k is None else None
        if px: sc.put(Cell(px, True), s.x, s.y + 1, lift=s.up, shadow=False, z=2 if s.front or k is not None and k >= 3 and s.big else -1.5)
def hole(me, i=0, ang=0, r=.9, **k):                 # where the tip of a blade stands now
    x, y, h = me.world(me.tip(i, r)); return Hole(me.c, x, me.y, max(7, min(26, h)), ang if me.f > 0 else 180 - ang, me.level, **k)
def one(fn): fn(); yield
def later(c, n, fn): c.go(after(n, one((lambda: keys.say(fn)) if isinstance(fn, str) else fn)))
def until_(test, most=60):
    for _ in range(most):
        if test(): return
        yield
FAR = (27, 33, 42)                                   # how far a blow reaches
STEP = 24                                            # he gives ground between his blows: the holes lie in a row before him, whoever follows walks through them
def lights(me, **h):
    c = me.c; l = me.level; R = FAR[l - 1]; H = []
    keys.tap('light'); yield from over(me, lambda: (struck(me, R, 40, 1.6), H.append(hole(me, 0, 66, **h))))
    keys.stick(-1); keys.tap('light'); yield from rip(me, lambda: (struck(me, R + 12, -70, .4, 2.2), H.append(hole(me, 1, -72, **h))), n=(7, 2, 3), go=(-STEP, 3))
    if l > 1: keys.tap('light'); yield from cross(me, lambda: (struck(me, R + 10, 0, 1.6, 0, 1.1), H.append(hole(me, 0, 88, size=1.15, **h))), n=(8, 2, 4), go=(-STEP - 3, 4))
    keys.stick(); return H
def home(me, x=40, n=16):
    if abs(me.x - x) > 3: keys.stick(-1 if me.x > x else 1); yield from me.go(x - me.x, 72 - me.y, run=True); keys.stick()
    me.x = x; me.y = 72; me.dir = 'right'; yield from me.stand(n)
def a_light(level):
    x0 = (84, 88, 88)[level - 1]; c = Stage(); me = Mantis(c, x0, 72, level); R = FAR[level - 1]; A = Mob(c, x0 + R + 14, 71, hp=(4, 6, 9)[level - 1], speed=.9); A.come(me, R - 5)
    def go():
        keys.say('each blow leaves a hole in the air'); yield from me.stand(4); yield from until_(lambda: A.x - me.x < R - 1, 30); yield from lights(me); yield from back(me); keys.say('it waits, then shuts by itself and strikes'); A.speed = .7; A.hp = (1, 1, 2)[level - 1]; B = Mob(c, 184, 67, hp=(1, 1, 2)[level - 1], speed=3.2).come(me, R - 7, -2) if level > 1 else None
        yield from until_(lambda: all(h.dead for h in c.holes), 70); yield from me.stand(1); keys.stick(1); yield from me.go(x0 - 6 * (level > 1) - me.x, run=True); keys.stick()
        B = Mob(c, 184, 67, hp=2, speed=2.2).come(me, R - 2, -3); D = Mob(c, 206, 77, hp=2, speed=2.2).come(me, R + 21, 3); keys.press('light'); keys.say('held: he backs off and leaves them open'); H = []
        for j in range(3):
            i = j % 2; w = (-128, -152, 1); keys.stick(-1 if j else 0); yield from mv(me, WIND, 6, *((None, w) if i else (w, None)), how='both', go=-STEP if j else -2)
            for q, _ in enumerate(mv(me, REACH, 2, *((None, (-20, 14, 1, 1)) if i else ((-24, 20, 1, 1), None)), how='line', go=3, smear=(i,))):
                if q == 1: struck(me, R - 4, 20, 1, stun=8, hp=0); H.append(hole(me, i, (70, 110, 80)[j], wait=None))
                yield
            yield from mv(me, REACH, 3)
        keys.stick(); yield from mv(me, P(sink=2, lean=.1), 6, (-110, -60, 1), (-100, -50, 1)); keys.let('light'); keys.say('let go: they shut one after another'); [h.shut(2 + 7 * n) for n, h in enumerate(H[::-1])]; yield from back(me, 8); yield from until_(lambda: all(h.dead for h in H), 40); yield from home(me, x0, 10)
    return film(c, go())
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=300); c.sc._close(); return c.sc.frames[:end[0] if end else 300]
def shutall(H, gap=9, first=2):                      # H from far to near, as he laid them: the near one shuts first and throws what it holds into the next; the last is the great one
    H = H[::-1]
    for n, h in enumerate(H):
        h.shut(first + gap * n); q = H[n + 1] if n + 1 < len(H) else None; h.big = q is None; h.twin = q is None and h.l == 3; h.hp = 9 if q is None else 0
        if q: h.throw = lambda f, q=q: max(-5.5, min(5.5, (q.x - f.x) / (gap - 2.2)))
def heave(me, n, H=(), each=12):                     # the heavy held: both drawn far back, every open hole swells and drags; let go, they clap
    keys.press('heavy', me.level); [setattr(h, 'wait', None) for h in H]; W = (P(sink=4, lean=-.22, head=(-1, 0), feet=((-8, 0), (5, 0))), (-112, -132, 1) if me.level == 3 else (-150, -172, 1), (70, 150, -1) if me.level < 3 else (-84, -112, 1)); yield from mv(me, W[0], 8, W[1], W[2])
    for k in range(1, n + 1):
        keys.stage(k); me.c.jolt = max(me.c.jolt, k); me.c.dust(me.x - 7, me.y, 4 + k, -1); grass(me.c, me.x, me.y, 3 + k, 1.4)
        for q in range(each):
            for h in H: h.swell += (((.9, .46, .34)[me.level - 1] if h is H[0] else .08) * k - h.swell) * .3; h.drag = True
            me.tremble = int(q % 3 == 0); me.nudge = [math.sin(q) * k, -math.sin(q) * k]; yield
    me.tremble = 0; keys.let('heavy')
def row(me, n, stun=22):                             # n blows giving ground, a hole each, 22 px apart
    H = []; R = FAR[me.level - 1]
    for (fn, i, a, g), push in list(zip(((over, 0, 78, (-2, 6)), (rip, 1, -80, (-STEP, 2)), (cross, 0, 90, (-STEP - 2, 3))), (1, .6, .8)))[:n]: keys.stick(-1 if H else 0); keys.tap('light'); yield from fn(me, lambda: (struck(me, R + 8, (40, -70, 0)[len(H)], push, stun=stun, hp=0), H.append(hole(me, i, a))), n=(7 if H else 5, 2, 3), go=g)
    keys.stick(); return H
def clap(me, H): return blow(me, (OPEN, (-112, -136, 1), (-84, -116, 1)) if me.level == 3 else (OPEN, (-150, -172, 1), (70, 150, -1)), (SHUT, (-20, 30, 1, 1), (-34, 4, 1, 1) if me.level == 3 else (0, -24, -1, -1)), lambda: shutall(H), n=(1, 2, 9), arms_=(0, 1), go=(0, 3))
def a_heavy(level):
    x0 = (72, 84, 84)[level - 1]; c = Stage(); me = Mantis(c, x0, 72, level); R = FAR[level - 1]; F = [Mob(c, x0 + R + 26, 69, hp=2, speed=.5).come(me, R + 16, -3), Mob(c, min(170, x0 + R + 46), 78, hp=2, speed=.5).come(me, R + 36, 6)]
    def go():
        keys.say('one great hole: it drags them in first'); yield from me.stand(6); keys.tap('heavy')
        yield from gate(me, lambda: (struck(me, R - 6, 60, .4, 0, 1.2, 0), hole(me, 0, 82, .85, size=(2, 2.1, 2)[level - 1], big=True, wait=20, hp=3), mark(c, me.x + R - 4, 74, level, 0, 12), grass(c, me.x + R - 4, 73, 8)), n=(9, 2, 12)); later(c, 6, 'and then it shuts on all of them'); yield from back(me, 9); yield from me.stand(4)
        G = [Mob(c, 176 + 19 * i, 70 + 5 * (i % 2), hp=9, speed=2.4).come(me, R - 6 + 21 * i, -2 + 5 * (i % 2)) for i in range((1, 2, 3)[level - 1])]; keys.say('light: a row of holes, they follow him in'); yield from until_(lambda: G[0].x - me.x < R + 12, 40); H = yield from row(me, 2 if level == 1 else 3); [setattr(g, 'way', (h.x, h.y - 1)) for g, h in zip(G, H[::-1])]
        keys.say('held: the holes grow and pull'); yield from heave(me, level, H, (16, 11, 8)[level - 1]); keys.say('let go: each throws them into the next'); yield from clap(me, H); yield from back(me); yield from until_(lambda: all(h.dead for h in H), 30); yield from home(me, x0, 12)
    return film(c, go())
def hurt(me, w):                                     # a blow he takes: it lands on him, he is thrown back
    c = me.c; me.flash = 4; me.quiet = False; me.green = 0; c.stop = max(c.stop, 2); c.jolt = 4; slashmark(c, me, 24 * w, 13); spray(c, SHED[me.level - 1], me.x, me.y, 14, 6, 2.6, 0 if w > 0 else 180, 100); c.go(me.struck(way=w * me.f))
def charge(f, me, n=11, most=22):                    # a foe's own blow: draws back, rushes till it touches; on crossed blades it breaks
    w = 1 if me.x > f.x else -1; f.held_ = True
    for i in range(n):
        if f.stunned > 0: f.held_ = False; return
        f.lean = -.024 * i * w; f.lv = 0; yield
    far = max(0, min(most, abs(f.x - me.x) - ((24, 30, 35)[me.level - 1] if me.wall else 14) - 5 * f.big))
    for i in range(4): f.x += far / 4 * w; f.lean = .3 * w; f.lv = 0; yield
    f.c.jolt = 3; f.c.dust(f.x + 6 * w, f.y, 6, -w); f.held_ = False
    if me.wall and w == -me.f:
        bite(f.c, f, 0 if w < 0 else 180, me.level, 1.0); X = me.x + 20 * me.f; spray(f.c, 'bit', X, me.y, 16, 5, 2, -90, 170); f.hit(-w * 3.6, stun=40, up=2.4, spin=-6 * w); f.c.stop = 2; me.x += w * 3
        if f.big: f.broken = True; chip(f.c, 'head', f.x + 12 * w, f.y, 22, -w * 1.2, 2.8, 46); spray(f.c, 'bit', f.x + 10 * w, f.y, 22, 6, 2.4, -90, 200, 2)
        return
    if abs(f.x - me.x) < 24: hurt(me, w)
def bared(f):                                        # its plate is gone: dark and soft under it; in the big one a torn hole, its ribs in it
    f.bare = True; f.tint = {'o': 'w', 's': 'u', 'u': 'n'}; spray(f.c, 'bit', f.x, f.y, f.high + 4, 5, 2.4, -90, 150, 2.2, 30)
    if f.big and not f.over: f.over.append(lambda g: {(x - 2 * g.f, y - 13): v for (x, y), v in WOUND.items()})
WOUND = _tile('''
...kk.k..
.kkwwkwk.
kwyywwyyk
kkkwyykwk
kwyywwyyk
.kkwyykk.
kwyywwyk.
.kwkkwwk.
..k..kk..''', 4, 4)
def a_big(level):
    c = Stage(); me = Mantis(c, 40, 72, level); G = Mob(c, 98, 72, True, hp=20, speed=.8).come(me, 34); R = FAR[level - 1]
    def go():
        keys.say('it does not fall, and it strikes back'); yield from until_(lambda: G.x - me.x < 46, 24); yield from charge(G, me, 12); yield from wait(11); yield from back(me, 4); yield from me.stand(4); keys.say('the blow cracks it, the hole opens inside')
        q = []; keys.tap('light'); yield from over(me, lambda: (struck(me, R + 6, 40, .6, stun=30), q.append(Hole(c, G.x, G.y, 14, 62, level, throw=lambda f: bared(f) or 2, front=True)))); keys.tap('light'); yield from rip(me, lambda: (struck(me, R + 10, -60, .6, stun=50),)); keys.tap('light'); yield from cross(me, lambda: (struck(me, R + 10, 0, .6, stun=50),), n=(7, 2, 4), go=(-4, 5)); yield from back(me); yield from until_(lambda: G.bare, 40); yield from me.stand(12)
        keys.say('bare: now the great one'); G.stunned = 40; keys.tap('heavy'); yield from me.go(max(1, G.x - me.x - R + 4), run=True) if G.x - me.x > R else wait(1); G.hp = 3
        yield from gate(me, lambda: (struck(me, R + 8, 60, .5, 0, 1.4, 0, stun=50), Hole(c, G.x, G.y, 15, 84, level, 2.2, 18, True, hp=9)), n=(9, 2, 16)); yield from back(me, 10); yield from me.stand(12); yield from home(me)
    return film(c, go())
def a_fight(level):
    x0 = 80; c = Stage(); me = Mantis(c, x0, 72, level); R = FAR[2]; A = Mob(c, 142, 70, hp=9, speed=.7).come(me, R - 4, -2)
    def go():
        keys.say('he strikes and gives ground'); keys.stick(1); yield from me.go(16, run=True); keys.stick(); yield from until_(lambda: A.x - me.x < R, 12); D = Mob(c, -10, 74, hp=3, speed=1.6).come(me, 26, 1); yield from lights(me); yield from back(me, 6)
        keys.say('one from behind: a blow taken'); D.x = max(D.x, me.x - 36); yield from charge(D, me, 4); yield from wait(8); G = Mob(c, 188, 72, True, hp=3, speed=1.1).come(me, R - 2); B = Mob(c, 200, 64, hp=3, speed=1.4).come(me, R + 26, -6); keys.say('the leap, turned about: the great hole'); keys.stick(1); yield from me.dash(26); me.dir = 'left'; keys.stick(-1); keys.tap('heavy')
        yield from gate(me, lambda: (struck(me, R + 2, 60, .3, 0, 1.2, 0), hole(me, 0, 82, .85, size=1.9, big=True, wait=14, hp=4)), n=(6, 2, 7)); keys.stick(); yield from back(me, 7); me.dir = 'right'; keys.say('three holes, and they come after him'); H = yield from row(me, 3)
        keys.say('held to 3: they pull at everything'); yield from heave(me, 3, H, 6); bared(G); c.flash = 2; yield from clap(me, H); yield from back(me, 8); yield from home(me, x0, 25)
    return film(c, go())
# ---- b: he stands still and the land closes over him
def still(me, n, each=11, step=None):                # n plates more; step(k) as each is done
    me.quiet = me.calm = True; me.p = me.rest; g = me.green
    for k in range(1, n + 1):
        for i in range(each): me.green = g + k - 1 + ease((i + 1) / each); yield
        grass(me.c, me.x, me.y, 3, .8); step(k) if step else None
def seen(me, power=1.6):                             # the grass falls off him in one shake
    if me.green: spray(me.c, 'blade', me.x, me.y, 14, 5 + round(4 * me.green), power + .4, -90, 240, 1.6, 30); grass(me.c, me.x, me.y, 6, 2)
    me.green = 0; me.quiet = False
def lose(f, x, dy, speed=.8): f.speed = speed; f.way = lambda: (x, f.c.me.y + dy) if abs(f.x - x) > 4 else None      # it has lost him, walks on past, stands with its back to him
def out_of(me, fn, far=8):                      # the blow out of the grass: as terrible as the plates were many; the first half of its way is still land
    k = round(me.green); l = me.level; two = k > 2 and l > 1
    if k > 2 and l == 3:                             # all three plates at level 3: from behind him round to the front, half the circle
        yield from mv(me, P(sink=6, lean=-.16, head=(-1, 0), feet=((-8, 0), (6, 0))), 6, (172, 184, -1), (160, 206, -1), flat=.6); me.wild = True; seen(me, 2.2); grass(me.c, me.x, me.y, 16, 3)
        for j, _ in enumerate(mv(me, P(sink=6, lean=.3, head=(1, 0), feet=((9, 0), (-8, 0))), 4, (8, -24, -1, -1), (14, -4, -1, -1), 'line', go=far, smear=(0, 1), flat=.6)):
            if j == 2: fn(k); [mark(me.c, me.x + a, me.y + b, l, g, 11) for a, b, g in ((-26, 6, 24), (4, 13, 0), (32, 5, -24))]
            yield
        yield from mv(me, SHUT, 7, flat=.3); me.wild = False; return
    W = (P(sink=3 + k, lean=-.1, feet=((-6, 0), (4, 0))), (-128, -158, 1), (-108, -130, 1) if two else None)
    yield from mv(me, W[0], 5, W[1], W[2]); me.wild = True; seen(me); grass(me.c, me.x + 14 * me.f, me.y, 6 * k, 1.6 + .5 * k)
    for j, _ in enumerate(mv(me, SHUT, 2, (-20, 40, 1, 1), (-34, 20, 1, 1) if two else None, 'line', go=far, smear=(0, 1) if two else (0,))):
        if j == 1: fn(k); mark(me.c, me.x + (FAR[l - 1] - 4) * me.f, me.y + 2, l, 0, 8 + 4 * k)
        yield
    yield from mv(me, SHUT, 3 + k); me.wild = False
def ambush(me, k, hp=None):
    R = FAR[me.level - 1]; hp = hp or (1, 2, 5)[k - 1]
    if k < 3 or me.level < 3: got = struck(me, R + 4 + 4 * k, 35, 1 + 1.1 * k, 1.2 * k, .8 + .2 * k, hp, 12, 26)
    else:                                            # the half circle: whoever stands round him
        got = near(me.c, me.x, me.y, R + 14, 14)
        for f in got: w = 1 if f.x > me.x else -1; f.hp -= hp; f.hit(3.8 * w, up=3, stun=26); bite(me.c, f, 0 if w > 0 else 180, 3, 1.1); f.wreck(1.7, 6, way=1.4 * w) if f.hp <= 0 else None
        me.c.jolt = 5 if got else 2
    me.c.stop = min(4, 1 + k) if got else 0; return got
def creep(me, dx, n):                                # a step, dead still, a step: the plates flicker only while he moves
    w = 1 if dx > 0 else -1; me.calm = False
    for i in range(n):
        m = i % 9; me.x += dx / n * 9 / 4 * (m < 4); st = lerp(-4, 4, min(1, m / 3)) * w * me.f; me.p = P(sink=3, lean=.12, feet=((st, -(m in (1, 2))), (-st, 0))); me.green += ((2.55 if m < 4 else 3) - me.green) * .5; yield
def b_light(level):
    x0 = (56, 60, 74)[level - 1]; c = Stage(); me = Mantis(c, x0, 72, level); R = FAR[level - 1]; A = Mob(c, x0 + R + 12, 74, hp=6, speed=.6).come(me, R, 2)
    def go():
        keys.say('still: one plate turns to grass'); yield from me.stand(3); yield from still(me, 1, 12); A.held_ = True; yield from wait(3); keys.tap('light'); keys.say('one plate: a blow that only shoves it'); yield from out_of(me, lambda k: ambush(me, k)); yield from back(me, 7); A.held_ = False; x = me.x
        keys.say('three plates: it loses him, turns away'); lose(A, x + R - 2, 4, .8); E = [Mob(c, 184, 65, hp=5, speed=2.2)] if level > 1 else []; E += [Mob(c, -10, 78, hp=5, speed=1.6)] if level == 3 else []; [lose(e, X, dy, e.speed) for e, X, dy in zip(E, (x + R + 15, x - 30), (-6, 5))]; yield from still(me, 3, 9)
        yield from until_(lambda: all(f.way() is None for f in (A, *E)), 30); [setattr(f, 'held_', True) or setattr(f, 'dir', 'right' if f.x > x else 'left') for f in (A, *E)]; yield from wait(5); keys.tap('light'); keys.say(('three plates: the same blow, thrice as hard', 'both blades: two at one blow', 'half the circle round him: all three')[level - 1]); yield from out_of(me, lambda k: ambush(me, k)); yield from back(me, 8)
        B = Mob(c, 190, 66, hp=5, speed=2.6); lose(B, min(158, me.x + R + 32), -4, 2.6); yield from still(me, 3, 5); keys.say('held: he creeps, step by step'); keys.press('light'); keys.stick(1); yield from until_(lambda: B.way() is None, 12); B.held_ = True; B.dir = 'right'; yield from creep(me, max(8, B.x - me.x - R - 4), 27); keys.stick(); keys.let('light'); yield from wait(3)
        yield from out_of(me, lambda k: ambush(me, k)); yield from back(me); yield from home(me, x0, 10)
    return film(c, go())
def through(me, dx, fn):                             # heavy: from grass to grass, both blades out to the sides, through whoever stands between, and still again
    w = me.f; c = me.c; yield from mv(me, P(sink=5, lean=.2, feet=((-7, 0), (6, 0))), 6, (-150, 160, 1), (-140, 175, 1)); seen(me, 1); me.wild = True; x0 = me.x; me.solid = False; done = set()
    for j, _ in enumerate(mv(me, P(sink=4, lean=.5, head=(2, 1), feet=((10, 0), (-11, 0))), 5, (-20, -8, -1, -1), (-160, 172, 1), 'line', go=dx, smear=(0, 1), flat=.7)):
        c.ghost(me, 'g', 7); grass(c, me.x, me.y, 4, 1.5, 180 if w > 0 else 0)
        for f in c.foes:
            if f not in done and not f.hidden and (f.x - x0) * w > 0 and (me.x + 12 * w - f.x) * w > 0 and abs(f.y - me.y) < 12: done.add(f); fn(f)
        yield
    mark(c, x0 + dx * w / 2, me.y + 2, me.level, 0, round(dx / 3)); me.solid = True; me.wild = False
    for i, _ in enumerate(mv(me, P(sink=5, lean=.1, feet=((7, 0), (-6, 0))), 6, how='both')): me.green = (i + 1) / 6; yield
    yield from back(me, 6); me.quiet = True
def cut_down(me, f, hp): f.hp -= hp; bite(me.c, f, 0, me.level, 1.2); f.hit(.6 * me.f, up=2, stun=24); me.c.stop = 2; f.wreck(1.8) if f.hp <= 0 else None
def under_grass(me, f, big=False):                   # heavy held: arms close round it from behind, both go down, the grass closes; no sound, no scrap
    c = me.c; w = me.f; f.grip = True; yield from mv(me, P(sink=3, lean=.3, feet=((6, 0), (-5, 0))), 4, (-24, 28, 1, 1), (4, -20, -1, -1), 'snap', smear=(0, 1), go=5); y0 = f.y
    GREEN = ({'o': 'u', 's': 'o'}, {'o': 'g', 's': 'l', 'u': 'n', 'W': 'l', 'y': 'l', 'b': 'g'}, {q: 'l' if q in 'osWyb' else 'g' for q in 'osWybunkw'})
    for i in range(12):
        k = (i + 1) / 12; f.x += (me.x + 15 * w - f.x) * .2; f.y += (me.y + 1 - f.y) * .2; f.sq = 1 - .82 * k ** 1.6; f.lean = .3 * math.sin(i * 1.4) * (1 - k); f.tint = GREEN[min(2, i // 4)]; me.p = P(sink=3 + 5 * k, lean=.3 + .1 * k, feet=((7, 0), (-6, 0))); me.green = 2 + k
        me.arm[0][1] += 1.6; me.arm[1][1] -= 1.2; chip(c, 'blade', f.x + RND(-9, 9), f.y + 2, 1, RND(-.3, .3), RND(.8, 1.6), 22); yield
    f.hidden = True; f.grip = None; mark(c, f.x, f.y, me.level, 0, 12); grass(c, f.x, f.y, 6, 1.2); yield from wait(2); yield from back(me, 6); me.quiet = True
def b_heavy(level):
    x0 = (52, 56, 58)[level - 1]; c = Stage(); me = Mantis(c, x0, 72, level); far = (46, 54, 62)[level - 1]; F = [Mob(c, x0 + 54, 69, hp=2, speed=.3)] + ([Mob(c, x0 + 34, 79, hp=2, speed=.3)] if level > 1 else []); [setattr(f, 'way', lambda f=f: (f.x - 9, f.y)) for f in F]; n = min(3, level + 1)
    def go():
        keys.say('hidden: a tap cuts through them'); yield from still(me, 2, 9); [setattr(f, 'way', None) or setattr(f, 'held_', True) for f in F]; yield from wait(3); G = [Mob(c, -10 - 14 * i, 66 + 11 * (i % 2), hp=2, speed=2.5, dir='right') for i in range(n)]; [lose(g, x0 + far - 28 - 21 * i, -5 + 10 * (i % 2), 2.5) for i, g in enumerate(G)]
        keys.tap('heavy'); keys.stick(1); yield from through(me, far, lambda f: cut_down(me, f, 3)); keys.stick(); keys.say('and he is grass again behind them'); me.green = max(me.green, 1); me.dir = 'left'; yield from still(me, 2, 5); yield from until_(lambda: all(g.way() is None for g in G), 24); [setattr(g, 'held_', True) or setattr(g, 'dir', 'left') for g in G]; yield from wait(3)
        for i, g in enumerate(G[:level]):
            if i == 0: keys.say('held: he takes one down into the grass'); keys.press('heavy', level)
            keys.stage(i + 1); keys.stick(-1); d = g.x - me.x + 21; yield from creep(me, d, max(5, round(abs(d) / 3.2))); keys.stick(); yield from under_grass(me, g)
        keys.let('heavy'); keys.say(('without a sound: the next one heard nothing', 'two gone, and the third heard nothing', 'one by one, and none of them turned')[level - 1]); yield from wait(12 if level < 3 else 3); seen(me); me.dir = 'right'; [setattr(g, 'held_', False) or lose(g, -30, 0, 2.6) for g in G[level:]]; yield from home(me, x0, 12)
    return film(c, go())
def b_big(level):
    x0 = 62; c = Stage(); me = Mantis(c, x0, 72, level); G = Mob(c, 14, 82, True, hp=9, speed=1.5, dir='right'); lose(G, x0 + 40, 7, 1.5); G.keep = 0
    def go():
        keys.say('it walks past what it can not see'); yield from me.stand(2); yield from still(me, 3, 11); yield from until_(lambda: G.way() is None, 50); G.held_ = True; G.dir = 'right'; yield from wait(8)
        keys.tap('light'); keys.say('from behind, into the joint of its leg'); yield from out_of(me, lambda k: (ambush(me, k, 1), setattr(G, 'stunned', 30)))
        for i in range(7): G.kneel = ease((i + 1) / 7); G.lv = 0; yield
        c.thud(G.x, G.y, .8); keys.say('it kneels: he goes through it'); keys.tap('heavy'); me.green = 1; keys.stick(1); yield from through(me, 60, lambda f: (cut_down(me, f, 1), bared(f))); keys.stick(); me.dir = 'left'; me.green = max(me.green, 1); G.stunned = 0
        for i in range(12): G.kneel = 1 - ease((i + 1) / 12); me.green = min(3, 1 + i / 5); yield
        G.kneel = 0; G.dir = 'left'; keys.say('it turns, and turns the wrong way'); G.held_ = False; lose(G, G.x - 8, 7, .6); yield from still(me, 1, 12) if me.green < 2.5 else wait(14); G.held_ = True; G.hp = 1; me.green = 3
        keys.stick(-1); yield from creep(me, min(-2, G.x - me.x + FAR[level - 1] + 8), 8); keys.tap('light'); yield from out_of(me, lambda k: ambush(me, k)); keys.stick(); yield from back(me); yield from home(me, x0, 12)
    return film(c, go())
def b_fight(level):
    x0 = 80; c = Stage(); me = Mantis(c, x0, 72, level); A = Mob(c, 126, 72, hp=5, speed=1.0).come(me, 20, 0); B = Mob(c, 152, 80, hp=5, speed=.9).come(me, 44, 6)
    def go():
        keys.say('seen: he takes a blow and leaps away'); keys.stick(1); yield from me.go(14, run=True); keys.stick(); yield from until_(lambda: A.x - me.x < 24, 14); yield from charge(A, me, 6); yield from wait(9); keys.stick(-1); yield from me.dash(-28); me.dir = 'right'; keys.stick(); A.held_ = B.held_ = True; keys.say('still. they have lost him'); yield from still(me, 1, 6); A.held_ = B.held_ = False; lose(A, me.x + 32, 5, 1.2); lose(B, me.x + 52, -5, 1.2); yield from still(me, 2, 7); yield from until_(lambda: A.way() is None and B.way() is None, 14); A.held_ = B.held_ = True; A.dir = B.dir = 'right'
        D = Mob(c, -10, 72, hp=2, speed=1.4); lose(D, 47, -1, 1.5); E = Mob(c, 214, 64, hp=2, speed=3); lose(E, 76, -5, 3); keys.tap('light'); yield from out_of(me, lambda k: ambush(me, k)); G = Mob(c, 200, 74, True, hp=4, speed=1.6); lose(G, 124, 3, 1.6); keys.say('from grass to grass, through the next'); me.dir = 'left'; me.green = 1; keys.stick(-1); keys.tap('heavy'); yield from through(me, me.x - 41, lambda f: cut_down(me, f, 5))
        me.dir = 'right'; keys.stick(); keys.say('held: one goes down into the grass'); yield from still(me, 2, 4); yield from until_(lambda: E.way() is None, 20); E.held_ = True; E.dir = 'right'; keys.press('heavy', 3); keys.stage(1); keys.stick(1); yield from creep(me, max(4, E.x - 21 - me.x), 9); keys.stage(3); yield from under_grass(me, E); keys.let('heavy')
        keys.say('the last one stands with its back to him'); G.held_ = True; G.dir = 'right'; yield from creep(me, max(6, G.x - me.x - 46), 14); keys.stick(); me.green = 3; keys.tap('light'); c.flash = 1; yield from out_of(me, lambda k: ambush(me, k)); yield from back(me, 8); me.green = 0; me.quiet = False; yield from home(me, x0, 15)
    return film(c, go())
# ---- c: what he strikes with was theirs
def fly_home(c, q, f, me, i):                        # the plate torn off goes over in a bow and clacks onto the blade
    x0, y0, h0 = f.x, f.y, f.high + 4; t0 = c.t
    def d(sc, t):
        k = (t - t0) / 9
        if k >= 1 or q in me.worn[i]: return
        X, Y, H = me.world(me.tip(i, .8)); sc.put(Cell({(x, y): v for (x, y), v in plate(q, 40 * (t - t0), (0, 0), 1).items()}, True), lerp(x0, X, k), lerp(y0, Y, k) + 1, lift=lerp(h0, H, k) + 14 * math.sin(k * math.pi), shadow=False, z=4)
    def on(): me.worn[i].append(q); c.jolt = 2; X, Y, H = me.world(me.tip(i, .8)); spray(c, 'bit', X, Y, H, 2, 1.5, -90, 160); spray(c, SHED[me.level - 1], X, Y, H, 3, 1.6, -90, 200)
    c.each.append(d); later(c, 9, on)
def pry(me, f, qs=('crab',), n=(6, 2, 7), pull=3):   # heavy: both hooks under the plate, a strain, it comes off with a crack
    c = me.c; l = me.level; yield from mv(me, OPEN, n[0], (-140, -160, 1), (50, 100, -1))
    for j, _ in enumerate(mv(me, P(sink=4, lean=.32, head=(1, 0), feet=((9, 0), (-7, 0))), n[1], (-26, 26, 1, 1), (12, -26, -1, -1), 'line', go=5, smear=(0, 1))): 
        if j == n[1] - 1: bite(c, f, 0, l, .8); f.hit(0, stun=30); f.vx = 0; c.stop = 1
        yield
    me.tremble = 1
    for i in range(n[2]): me.p = P(sink=4 + i * .2, lean=.3 - .05 * i, head=(0, 0), feet=((9, 0), (-7, 0))); me.arm[0][1] += 1.5 * (i % 2 * 2 - 1); f.lean = -.05 * i * me.f; f.lv = 0; f.vx = 0; chip(c, 'clod', f.x, f.y, 1, RND(-1, 1), 1, 14) if i % 2 else 0; yield
    me.tremble = 0; bared(f); f.hits += 1; c.stop = 2; c.jolt = 4; f.hit(pull * me.f, up=1.6, stun=30); bite(c, f, -60, l, 1.1, f.high + 6)
    for i, q in enumerate(qs): j = 0 if len(me.worn[0]) + sum(1 for z in range(i) if z % 2 == 0) <= len(me.worn[1]) + sum(1 for z in range(i) if z % 2) else 1; fly_home(c, q, f, me, j)
    yield from mv(me, P(sink=1, lean=-.2, head=(-1, 0), feet=((-4, 0), (6, 0))), 4, (-110, -70, 1), (-80, -40, 1), 'snap', smear=(0, 1), go=-4); yield from mv(me, WIND, 5)
def load(me): return len(me.worn[0]) + len(me.worn[1])
def swat(me, fn): return over(me, fn, n=(7, 2, 4)) # with plates on it the blade falls, late and hard
def heavyhit(me, r=0, **k): n = load(me); got = struck(me, FAR[me.level - 1] + 2 * n + r, 35, 1.4 + .9 * n, .9 * n, .9 + .18 * n, 1 + n, **k); grass(me.c, me.x + 26 * me.f, me.y, 3 * n, 1.5 + .3 * n); mark(me.c, me.x + 28 * me.f, me.y + 2, me.level, 0, 7 + 3 * n) if n else 0; return got
WALL = (P(sink=4, lean=.06, head=(-1, 1), feet=((6, 0), (-6, 0))), (34, -88, -1), (26, -58, -1))
def wall(me, n=6): me.wall = True; yield from mv(me, WALL[0], n, WALL[1], WALL[2], 'snap')
class Thrown:                                        # a plate on its way out: flat, turning, straight as it was let go; the first it meets has it
    def __init__(s, c, q, x, y, up, w, dy, l, hp): s.c, s.q, s.x, s.y, s.up, s.w, s.dy, s.l, s.hp, s.t, s.on = c, q, x, y, up, w, dy, l, hp, 0, True; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        s.t += 1; s.x += 6 * s.w; s.y += s.dy; s.up += (9 - s.up) * .2; big = s.q == 'big'; px = {}
        for f in s.c.foes:
            if not f.hidden and abs(f.x - s.x) < 10 + 3 * big and abs(f.y - s.y) < 11:
                s.on = False; f.hp -= s.hp; bite(s.c, f, 0 if s.w > 0 else 180, s.l, 1.3 if big else 1.0); f.hit(3 * s.w, up=2.4, stun=26, spin=9 * s.w); s.c.jolt = 3 + 2 * big; f.wreck(1.8, way=1.4 * s.w) if f.hp <= 0 else None; return
        if not -12 < s.x < 190: s.on = False
        for i in range(5, 20):
            h = 3 * (1 - i / 20) * (1.5 if big else 1)
            for j in range(-5, 6):
                if abs(j) <= h and (i < 9 or soft(i + s.t * 5, j + 9, 3) > (i - 9) / 13): px[-i * s.w, j] = SMEAR[s.l - 1][0 if abs(j) < h * .4 and i < 11 else 1 if i < 14 else -1]
        px = {**ink(px), **plate(s.q, s.t * 55, (0, 0), 1)}; sc.put(Cell(px, True), s.x, s.y + 1, lift=s.up, shadow=False, z=3); grass(s.c, s.x, s.y, 1, .8)
def whirl(me, turns, ways, hp=4, press=True):        # heavy held: round and round on the flat, faster; let go, every plate leaves on its own way
    c = me.c; l = me.level; yield from mv(me, P(sink=4, lean=0, feet=((-6, 0), (7, 0))), 6, (170, 178, -1), (0, -2, -1), flat=.85); me.calm = False; a = 180.0; n = 0; me.hot = (0, 1); out = list(ways); total = turns * 360; lag = (8, 24, 48)[l - 1]; gone = 0; v = 16.0
    while gone < total or out:
        v = min(46, v + 1.5); a -= v; gone += v; n += 1; me.smearing = True; me.arm = [[a, a + lag, -1], [a - 180, a - 180 + lag, -1]]; me.p = P(sink=4 + math.sin(n * .8), lean=.12 * math.cos(math.radians(a)), feet=((-6, 0), (7, 0))); me.flat = [.85, .85]
        if n % 4 == 0: grass(c, me.x + RND(-12, 12), me.y, 3, 2); c.dust(me.x, me.y, 5, 1 if n % 8 else -1)
        for i in (0, 1):                             # each turn hits whoever stands in it, and shoves him out of it
            X = me.tip(i)[0]
            for f in c.foes:
                if not f.hidden and abs(f.y - me.y) < 11 and 0 < (f.x - me.x) * (1 if X > 0 else -1) <= abs(X) + f.w * .6 and n - getattr(f, 'cut_', -99) > 7: f.cut_ = n; w = 1 if f.x > me.x else -1; f.hit(1.7 * w, stun=16, up=1); bite(c, f, 0 if w > 0 else 180, l, .7)
        if press and gone < total: keys.stage(min(l, 1 + int(gone / total * l)))
        if gone >= total and out and n % 3 == 0:
            if press: keys.let('heavy'); press = False
            w, dy = out.pop(0); i = 0 if me.worn[0] else 1
            if me.worn[i]: Thrown(c, me.worn[i].pop(), me.x + 16 * w, me.y, 12, w, dy, l, hp); c.jolt = 2
        yield
    me.smearing = False; a %= 360; me.arm = [[a, a + lag, -1], [a - 180, a - 180 + lag, -1]]; yield from mv(me, P(sink=5, lean=.1, feet=((8, 0), (-7, 0))), 7, (-20, 10, 1), (-40, -20, 1), flat=0); yield from back(me, 9)
def c_light(level):
    x0 = 52; c = Stage(); me = Mantis(c, x0, 72, level); R = FAR[level - 1]; me.worn = [['crab'], ['crab'] if level == 3 else []]; A = Mob(c, x0 + R + 10, 72, hp=99, speed=.8).come(me, R - 5); first = load(me); full = first + (1 if level == 1 else 2)
    def go():
        keys.say(('one plate on his blade: a plain blow', 'one plate on his blade: a plain blow', 'two plates: a blow that shoves')[level - 1]); yield from me.stand(5); yield from until_(lambda: A.x - me.x < R, 9); keys.tap('light'); yield from swat(me, lambda: heavyhit(me)); yield from back(me, 5); A.stunned = 0; A.speed = 2.2; A.come(me, 24, 0); yield from until_(lambda: A.x - me.x < 27, 24)
        keys.tap('heavy'); keys.say('a tap of heavy takes the next one'); yield from pry(me, A, ('crab',) if level == 1 else ('crab', 'claw'), (5, 2, 5)); yield from back(me, 6); A.stunned = 0; A.come(me, R + 2, 0)
        keys.say(f'{("two", "three", "four")[level - 1]} plates: longer, heavier, much farther'); B = Mob(c, 184, 77, hp=1, speed=3).come(me, R + 22, 5) if level > 1 else None; yield from me.stand(4); yield from until_(lambda: A.x - me.x < R + 6 and (not B or B.x < 160), 24); keys.tap('light'); yield from swat(me, lambda: heavyhit(me)); keys.tap('light'); yield from rip(me, lambda: heavyhit(me, 12), n=(6, 2, 3))
        if level > 1: keys.tap('light'); yield from cross(me, lambda: heavyhit(me, 14), n=(7, 2, 4))
        A.stunned = min(A.stunned, 6); keys.say('held: a wall. the blow breaks on it'); keys.press('light'); A.come(me, 38 + 4 * level, 0, 4.4 if level == 3 else 3.4); yield from wall(me, 5); yield from until_(lambda: abs(A.x - me.x) < 46 + 4 * level, 34); yield from charge(A, me, 7); yield from wait(6)
        if level > 1:                                # let go, the wall opens at once: from level 2 it strikes
            keys.stick(1)
            for i in range(7): me.x += max(0, min(4, (A.x - me.x - R - 12) / 3)); me.p = P(sink=4, lean=.14, feet=((6 - i % 5 * 3, 0), (-6 + i % 5 * 3, 0))); yield
            keys.stick(); keys.say('let go: the wall bursts open')
        keys.let('light'); me.wall = False
        if level > 1: A.hp = 1; yield from blow(me, (OPEN, (20, -60, -1), (30, -100, -1)), (SHUT, (-14, 36, 1, 1), (-40, -8, 1, 1)), lambda: heavyhit(me, 24, dy=12), n=(3, 2, 5), arms_=(0, 1), go=(-2, 9))
        else: lose(A, 210, 0, 2.4)
        yield from back(me, 8); yield from home(me, x0, 12 if level < 3 else 8)
    return film(c, go())
def c_heavy(level):
    x0 = (54, 80, 84)[level - 1]; c = Stage(); me = Mantis(c, x0, 72, level); R = FAR[level - 1]; A = Mob(c, x0 + 46, 72, hp=9, speed=.9).come(me, 24)
    def go():
        keys.say('both hooks in, and off comes its plate'); yield from me.stand(4); yield from until_(lambda: A.x - me.x < 27, 24); keys.tap('heavy'); yield from pry(me, A, ('crab',) if level == 1 else ('crab', 'claw')); keys.say('it is bare now, and the plate is his'); yield from back(me, 7)
        A.come(me, (52, 52, 58)[level - 1], -3); B = None
        if level > 1: B = Mob(c, -10, 74, hp=4, speed=2.4, dir='right').come(me, 25, 1); yield from until_(lambda: me.x - B.x < 28, 40); me.dir = 'left'; keys.stick(-1); keys.tap('heavy'); yield from pry(me, B, ('crab',) if level == 2 else ('crab', 'claw')); keys.stick(); yield from back(me, 6); me.dir = 'right'; B.come(me, 50 if level == 2 else 56, 1, 1.2); B.hp = 3
        else: yield from me.stand(8)
        D = Mob(c, 190, 80, hp=3, speed=2).come(me, 77, 7) if level == 3 else None; A.hp = 3; keys.say('held: round, and all of it flies'); keys.press('heavy', level); A.dir = 'left'
        n = load(me); yield from whirl(me, 2 + .5 * level, ((1, 0), (-1, 0), (1, .3), (-1, .1))[:n] if n > 1 else ((1, 0),)); yield from me.stand(4); yield from home(me, x0, 14)
    return film(c, go())
def c_big(level):
    x0 = 48; c = Stage(); me = Mantis(c, x0, 72, level); G = Mob(c, x0 + 50, 72, True, hp=20, speed=.9).come(me, 28)
    def go():
        keys.say('the richest of them: he goes for its breast'); yield from me.stand(6); yield from until_(lambda: G.x - me.x < 36, 26); keys.tap('heavy'); yield from pry(me, G, ('big', 'big'), (7, 2, 13), 1); keys.say('its breast plate is his shield'); yield from back(me, 6); keys.press('light'); yield from wall(me); G.stunned = 0; G.speed = 1; yield from until_(lambda: G.x - me.x < 50, 20); yield from charge(G, me, 11); keys.say('its hammer breaks on its own plate'); yield from wait(14); keys.let('light'); me.wall = False; G.stunned = 60
        keys.stick(1); yield from me.go(max(3, G.x - me.x - 36), run=True); keys.stick(); keys.tap('light'); yield from swat(me, lambda: heavyhit(me, stun=60)); yield from back(me, 6); G.hp = 6; keys.say('and back it goes, both halves'); G.stunned = 90; keys.press('heavy', 2); yield from whirl(me, 2, ((1, 0), (1, .1)), 3); yield from me.stand(4); yield from home(me, x0, 14)
    return film(c, go())
def c_fight(level):
    x0 = 42; c = Stage(); me = Mantis(c, x0, 72, level); A = Mob(c, 102, 71, hp=9, speed=.9).come(me, 24); R = FAR[2]
    def go():
        keys.say('he runs in and takes the first plate'); keys.stick(1); yield from me.go(18, run=True); keys.stick(); yield from until_(lambda: A.x - me.x < 28, 14); keys.tap('heavy'); yield from pry(me, A, ('crab', 'claw'), (4, 2, 4)); A.hp = 5; B = Mob(c, -8, 73, hp=9, speed=1.9).come(me, 24); G = Mob(c, 190, 71, True, hp=9, speed=.8).come(me, 40)
        keys.tap('light'); yield from swat(me, lambda: heavyhit(me, 8)); A.come(me, 66, 14, 1.2); keys.say('one behind: a blow taken, its plate for it'); yield from until_(lambda: me.x - B.x < 34, 20); yield from charge(B, me, 4); yield from wait(7); me.dir = 'left'; keys.stick(-1); keys.tap('heavy'); yield from pry(me, B, ('crab', 'claw'), (5, 2, 4)); B.hp = 3; keys.stick(1); keys.say('the leap, then the wall for the big one'); me.dir = 'right'; yield from me.dash(16); keys.stick(); keys.press('light'); yield from wall(me, 4); G.speed = 2; yield from until_(lambda: G.x - me.x < 50, 20); yield from charge(G, me, 6); yield from wait(5); keys.let('light'); me.wall = False
        D = Mob(c, 186, 80, hp=3, speed=2.4).come(me, 72, 6); B.come(me, 52); A.come(me, 54, 3); G.stunned = 40; keys.say('held: every plate finds one of them'); keys.press('heavy', 3); G.hp = 4; c.flash = 1; yield from whirl(me, 2, ((1, 0), (-1, 0), (1, .1), (1, .5)), 4); yield from home(me, x0, 15)
    return film(c, go())
SCENES = {n: globals()[n] for n in ('arms', *(f'{q}_{w}' for q in 'abc' for w in ('light', 'heavy', 'big', 'fight')))}; LEVELS = {f'{q}_{w}': (l,) for q in 'abc' for w, l in (('big', 2), ('fight', 3))}
