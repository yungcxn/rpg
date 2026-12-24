# mantis.py: weapon 5, the Mantis Arms, on body shell: two folded blades from his shoulders. one set, a Twice: a blow leaves a hole in the air, it strikes once more; and the chameleon:
# his leap ends unseen, only his outline and eyes are drawn, foes run to where he left (scratch/alien/mantis/page.txt)
import keys, mob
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
        c.each.append(s.smears); s.shut = 0; s.nudge = [0, 0]; s.veil = 0; s.want = 0; s.leaping = False; s.edge = 'c'; s.quiet = 0; s.left = (x, y)
    def live(s): p = super().live(); p.hide = (*p.hide, 'spur', 'blade', 'blades'); return p
    def geo(s, i, arm=None, flat=None):              # root, joints, where the blade begins, its degrees, teeth side, how flat it lies, its length
        a1, a2, fl = arm or s.arm[i]; flat = s.flat[i] if flat is None else flat; l = s.level - 1; p = s.p; front = s.dir in ('down', 'up')
        if front and s.calm and arm is None and FRONT[l]: a1, a2, fl = FRONT[l]
        if arm is None and s.calm: w = math.sin(s.c.t * .13 + i * 2) * 2.5 + s.nudge[i]; a1, a2 = a1 + w * .5, a2 + w
        if arm is None: a2 += max(-14, min(14, s.soft * 2.2)); a1 += max(-8, min(8, s.soft))
        m = -1 if front and i == 0 else 1; r = (6 * m, -14 + p.sink) if front else ((-3, 3)[i] + 8 * p.lean, -15 + p.sink); ky = 1 - .68 * flat; J = [r]
        for k, L in ((0, UP[l]), (.42, MID[l])):
            if L: a = math.radians(a1 + turnto(a1, a2) * k); J.append((J[-1][0] + math.cos(a) * L * m, J[-1][1] + math.sin(a) * L * (ky if k else 1)))
        return J, a2 if m > 0 else 180 - a2, fl * m, ky, LONG[l]
    def tip(s, i=0, r=1.0): J, a, f, ky, B = s.geo(i); a = math.radians(a); return J[-1][0] + math.cos(a) * B * r, J[-1][1] + math.sin(a) * B * r * ky
    def limb(s, i, plain=False):
        J, a, f, ky, B = s.geo(i); l = s.level; t = s.c.t + i * 19; e = J[-1]; g = math.radians(a); u, v = math.cos(g), math.sin(g); px = {}; R = B + 9
        ex, ey = math.floor(e[0] + .5), math.floor(e[1] + .5)
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                Y = y / ky; c = blade(l, x * u + Y * v, (-x * v + Y * u) * f, t, B)
                if c: px[x + ex, y + ey] = c
        px = {q: c for q, c in ink(px).items()} if l < 3 else {**{(x + a, y + b): 'w' for x, y in px for a, b in alien.N4}, **px}
        w = (3.4, 4.2, 3.6)[l - 1]; T = ('yppn', 'bpnn', 'ippn')[l - 1]; T = T[1:] + T[-1] if i and s.dir not in ('down', 'up') else T; arm = {}
        for n, (p, q) in enumerate(zip(J, J[1:])): line(arm, p, q, w - .5 * n, T)
        for n, (x, y) in enumerate(J[1:]):           # the joints: a knuckle
            for a_, b_ in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)): arm[math.floor(x + a_ + .5), math.floor(y + b_ + .5)] = ('s', 's', 'e')[l - 1] if a_ + b_ < 0 else ('o', 'n', 'i')[l - 1]
        px.update(ink(arm)); return {q: c for q, c in px.items() if q[1] <= 3 + s.lift + 30 * s.flat[i]}      # a flat sweep passes before him, over the ground
    def trunk(s): u, o = s.under, s.over; s.under, s.over = [], []; q = set(Alien.cell(s).px); s.under, s.over = u, o; return {(x * s.f, y) for x, y in q}
    def arm_px(s): return {q for i in (0, 1) for q in s.limb(i)}
    def cell(s):
        q = super().cell(); s.line = {}
        if not s.veil: return q
        px = {(x * s.f, y): c for (x, y), c in q.px.items()}; body, s.line = unseen(s, px); fl = lambda g: {(x * s.f, y): c for (x, y), c in g.items()}; s.line = fl(s.line); return Cell(fl(body), True)
    def draw(s, sc):
        if not s.veil or s.hidden: return super().draw(sc)
        c = s.cell(); r = (s.shade - min(5, s.lift * .15)) * (1 - s.veil)
        if r > 1.5: sc.flat(Cell({(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        if c.px: sc.put(c, s.x, s.y, lift=s.lift, shadow=False, z=s.z + .5)
        if s.line: sc.put(Cell(s.line, True), s.x, s.y, lift=s.lift, shadow=False, z=60)      # his line lies over whoever stands before him: the player never loses him
    def slip(s, dx, dy=0):                           # the leap that ends unseen
        s.left = (s.x, s.y); s.leaping = True; s.c.go(after(4, one(lambda: setattr(s, 'want', 1)))); s.c.go(after(6, one(s.gone))); s.c.go(s.fold(11)); yield from s.dash(dx, dy); s.leaping = False
    def fold(s, n):                                  # the blades fold while he flies
        A = [list(q) for q in s.arm]; F = FOLD[s.level - 1]
        for j in range(n):
            t = ease((j + 1) / n)
            for i in (0, 1): s.arm[i] = [A[i][0] + turnto(A[i][0], F[i][0]) * t, A[i][1] + turnto(A[i][1], F[i][1]) * t, F[i][2] if t > .5 else A[i][2]]; s.flat[i] *= 1 - t
            yield
    def gone(s):
        O = [h for h in getattr(s.c, 'holes', []) if h.k is None and not h.dead]
        if s.level == 3 and O: Double(s, O[0]); s.left = (O[0].x, O[0].y)      # his own shape stands in the first hole
        [f.lose(*s.left, i) for i, f in enumerate(f for f in s.c.foes if not f.hidden and f.way)]
    def seen(s):                                     # running, a blow taken or his own blow
        if s.want: s.want = 0; [f.find() for f in s.c.foes if f.lost]
    def stalk(s, dx, dy=0, speed=1.15, hold=None): keys.stick((dx > 0) - (dx < 0) if abs(dx) > 3 else 0, (dy > 0) - (dy < 0) if abs(dy) > 3 else 0); yield from s.go(dx, dy, speed=speed, hold=dict(sink=2) | (hold or {})); keys.stick(); s.p = s.rest; s.calm = True
    def tick(s):
        super().tick(); t = s.c.t; way = math.hypot(s.vx, s.vy); s.quiet = 0 if way > .3 or s.lift else s.quiet + 1; s.veil = max(s.want and .01, min(s.want or s.veil, s.veil + (1 / 9 if s.want else -1 / 9)))
        if s.veil < .02 and not s.want: s.veil = 0
        if s.want and way > 2.6 and not s.leaping: s.seen()
        if s.veil: s.nudge = [0, 0]
        if s.veil and way > .3 and t % 5 == 0 and not s.lift: chip(s.c, 'blade', s.x - 3 * s.f, s.y, 1, -.4 * s.f, .7, 18)      # the grass knows
        if s.calm and not s.veil:                   # they live: a twitch, at level 3 a clack that lifts dust
            k = t % (41, 53, 60)[s.level - 1]; j = t // 41 % 2
            s.nudge = [0, 0]
            if k in (30, 31, 32, 33): s.nudge[j if s.level < 3 else 0] = (16, -7, 5, -2)[k - 30]; s.nudge[1] = -s.nudge[0] if s.level == 3 else s.nudge[1]
            if k == 31: s.flake(j)
            if s.level == 3 and k == 31: grass(s.c, s.x, s.y, 5, 1.5); s.c.dust(s.x - 6, s.y, 5, -1); s.c.dust(s.x + 6, s.y, 5, 1)
            if s.level == 2 and t % 9 == 0: J = s.geo(t // 9 % 2)[0][-1]; X, Y, h = s.world(J); chip(s.c, 'ripple', X + RND(-3, 3), Y, h + 1, RND(-.2, .2), .28, 20, g=0)
            if s.level == 3 and t % 8 == 0: q = s.tip(t // 8 % 2, RND(.5, 1)); X, Y, h = s.world(q); chip(s.c, 'mote', X, Y, h, RND(-.3, .3) , -.1, 26, g=-.012)
        s.trail.append((s.x, s.lift, s.f, [(s.geo(i)[0], s.geo(i)[1:]) for i in (0, 1)], s.smearing and s.hot, t)); del s.trail[:-9]
    hot = (0, 1)                                     # which arms draw a smear in this key
    def flake(s, i):                                 # what falls off them at a twitch
        for r in (.4, .7) if s.level > 1 else (.6,): X, Y, h = s.world(s.tip(i, r)); chip(s.c, ('husk', 'tooth', 'glass')[s.level - 1], X, Y, h, -.3 * s.f + RND(-.2, .2), .5, 40)
    def smears(s, sc, t):                            # a crescent along the way the blade itself went: thin at both ends, a light rim, two tones; the blade is its head, its tail is eaten
        T = s.trail; l = s.level; tones = ('Wso', 'Wyn', 'Wip')[l - 1]; N = (3, 4, 5)[l - 1]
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
            if px: sc.put(Cell({(x * s.f, y): c for (x, y), c in (ink(px) if l < 3 else {**{(x + a, y + b): 'p' for x, y in px for a, b in alien.N4}, **px}).items()}, True), s.x, s.y, lift=s.lift, shadow=False, z=.7 if i == 0 else .3)
def outline(F):                                      # the way round the largest of him, a px at a time, clockwise from its top (moore's walk)
    a = min(F, key=lambda q: (q[1], q[0])); R = ((1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)); way = [a]; p = a; d = 6
    for _ in range(900):
        for i in range(8):
            j = (d + 6 + i) % 8; q = (p[0] + R[j][0], p[1] + R[j][1])
            if q in F: break
        else: break
        p, d = q, j
        if p == a and len(way) > 2: break
        way.append(p)
    return way
def eyes(me):                                        # his own, wherever his head is now: the warm patches of his face, edged
    p = me.live(); f = me.side_
    if f == 'up': return {}
    P = (alien.picked(me.kind, me.level, f))[0]; hide = tuple(n for n, q in P.items() if n != 'head'); q = Pose(sink=p.sink, lean=p.lean, head=p.head, tilt=p.tilt, near=None, far=None, feet=None, hide=(*hide, 'blade', 'blades', 'spur', 'spurs'), i=p.i)
    E = {q: 'o' for q, c in alien.cell(me.kind, me.level, f, q).px.items() if c == 'o' and q[1] < -10}
    for q in E: E[q] = 'W' if (q[0], q[1] - 1) not in E and (q[0] + 1, q[1]) in E else 's' if (q[0], q[1] - 1) in E and (q[0], q[1] + 1) in E else E[q]
    return ink(E)
def unseen(me, px):
    """what of him is still his body, and the line that is left: plates turn from his feet up, his blades last (seen again: his blades first). me.edge: a ink, b broken ink, c ink with a light that runs along it"""
    A = me.arm_px(); t = me.c.t; l = me.level; T = [me.tip(i) for i in (0, 1)]; body = {}; line = {}; far = UP[l - 1] + MID[l - 1] + LONG[l - 1]
    def rank(x, y):
        r = y // 4; k = (x + 2 * (r % 2)) // 5; X, Y = k * 5 + 2, r * 4 + 2; e = (noise2(k, r, 4) - .5) * .16
        return .62 + .34 * (1 - min(1, min(math.dist((X, Y), q) for q in T) / far)) + e if (x, y) in A else .56 * min(1, max(0, -Y / 26)) + .05 + e
    if me.veil < .995:
        for q, c in px.items():
            d = rank(*q) - me.veil
            if d > 0: body[q] = c if d > .09 or c == 'k' else 'sWe'[l - 1]      # a plate about to turn catches the light
    far_, near_ = set(me.limb(1)), set(me.limb(0)); trunk = me.trunk(); still = min(1, max(0, me.quiet - 4) / 14); walk = me.quiet < 3; run = t * 1.7
    for F, hid, seed in ((far_, trunk | near_, 40), (trunk, near_, 0), (near_, set(), 80)):      # three shapes, each hides what lies behind it
        if len(F) < 6: continue
        W = outline(F); N = len(W); lit = max(1, round(N / 40))
        for i, (x, y) in enumerate(W):
            if (x, y) in hid: continue
            n = 1 if walk and not me.lift and math.sin((i + seed) * .23 - t * 1.1) > .86 else 0; X = x + n * (1 if x > 0 else -1)      # it shivers as he goes
            if me.edge != 'b' or (i + t // 2) % 11 < 8 - 2 * still: line[X, y] = 'k'
            if still < .5 and me.edge != 'b': [line.setdefault((x + a, y + b), 'k') for a, b in ((1, 0), (0, 1)) if (x + a, y + b) in F and any((x + a + u, y + b + v) not in F for u, v in alien.N4)]      # moving: the full line, corners and all; still: it thins
            if me.edge == 'c' and (g := (i + seed - run) % (N / lit)) < 19:
                q = min(((X + a, y + b) for a, b in alien.N4 if (X + a, y + b) in F and any((X + a + u, y + b + v) in F for u, v in alien.N4)), key=lambda q: math.dist(q, (0, -12)), default=(X, y)); line[q] = 'sWW'[l - 1] if 3 < g < 16 else 'oye'[l - 1]
    line = {q: c for q, c in line.items() if q not in body}
    if me.veil > .5: line.update(eyes(me))
    return body, line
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
CHIP = dict(husk=husk_, tooth=tooth_, glass=glass_, ripple=ripple_, mote=mote_, blade=blade_, clod=clod_, bit=bit_)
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
# ---- the foes: rocked by a blow, 17 px of their own each, they walk at him from where they stand
class Crowd:
    lv = 0; near_ = 21; lost = None; keep = 17; jab = 0; past = None
    def lose(s, x, y, i=0):                          # he is gone: it stops, runs to where he was, looks about there, left and right
        o = (0, 18, -18, 30)[i % 4]; s.past = s.past or (s.way, s.speed); s.lost = dict(t=0, x=x + o * (1 if s.x > x else -1), y=y - 1 + (0, -5, 4, 0)[i % 4], at=None, n=i * 3); s.held_ = True
    def strike(s, to=None):                          # a blow at whatever stands there: its own frames, a lunge
        w = s.f; frames_ = hasattr(s, 'kind') and s.kind in mob.PACKED; s.blowing = True
        if frames_: s.show = 'wind'
        for i in range(6): s.x -= .5 * w; yield
        if frames_: s.show = 'hit'
        s.jab = 8
        for i in range(3): s.x += 3 * w if s.stunned <= 0 else 0; yield
        for i in range(5): s.x -= 1 * w if s.stunned <= 0 else 0; yield
        s.blowing = False; s.show = None
    blowing = False; fast = 1
    def find(s): s.way, s.speed = s.past; s.past = s.lost = None; s.held_ = False; s.vu = 1.5 if not s.big else 0; s.lift += .1 if s.vu else 0; s.dir = 'left' if s.x > s.c.me.x else 'right'; s.stunned = min(s.stunned, 0)
    def seek(s):
        L = s.lost; L['t'] += 1; t = L['t'] - 4 - L['n']
        if s.stunned > 0 or t < 0 or s.blowing: return
        if L['at'] is None:
            if t < 8: s.held_ = True; return
            s.held_ = False; s.speed = (2.2 if not s.big else 1.5) * s.fast; s.way = lambda: (L['x'], L['y'])
            if abs(L['x'] - s.x) + abs(L['y'] - s.y) <= 4: L['at'] = t; s.held_ = True
        elif (t - L['at']) % 11 == 6: s.dir = 'left' if s.dir == 'right' else 'right'
        elif (t - L['at']) % 44 == 30 and s.lift <= 0 and not s.big: s.vu = 1.1; s.lift = .1
    def come(s, me, gap=None, dy=0, speed=None): s.speed = speed or s.speed; s.way = lambda: (me.x + (gap or s.near_ + 6 * s.big) * (1 if s.x > me.x else -1), me.y + dy); return s
    def hit(s, vx=1.5, *a, **k):
        super().hit(vx, *a, **{'scrap': False, **k})
        if s.big: s.vx = vx * .5; s.lv += max(-.15, min(.15, vx * .05)); s.sq = .9
        elif not s.vu: s.lv += max(-.2, min(.2, vx * .07))
    def tick(s):
        if s.lost: s.seek()
        s.jab -= 1; super().tick(); s.lean += s.lv; s.lv = (s.lv - s.lean * .22) * .74; s.sq += (1 - s.sq) * .3
        if s.lift <= 0 and not s.grip and not s.hidden:
            for o in [*s.c.foes, *(() if s.c.me.veil > .4 else (s.c.me,))]:
                d = s.x - o.x; m = s.keep + 6 * (s.big or getattr(o, 'big', False)) if o is not s.c.me else 14
                if s.keep == 0 and o is s.c.me: continue      # it walks by before him
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 13: s.x += (1 if d > 0 or d == 0 and id(s) > id(o) else -1) * min(1.2, (m - abs(d)) * .3)
        if getattr(s.c, 'faces', False) and not s.lost and not s.held_ and s.stunned <= 0 and abs(s.x - s.c.me.x) < 60: s.dir = 'left' if s.x > s.c.me.x else 'right'
        if s.stunned <= 0 and s.way is None and not s.held_ and not s.c.me.veil: s.dir = 'left' if s.x > s.c.me.x else 'right'
    def cell(s):                                     # only its own frames: never bent, squashed or turned
        k = s.lean, s.sq, s.turn; s.lean, s.sq, s.turn = 0, 1, 0; q = super().cell(); s.lean, s.sq, s.turn = k; return q
    def wreck(s, power=1.7, n=9, way=0):
        if s.hidden: return
        s.stunned = 0; q = s.cell(); s.hidden = True; s.grip = None; me = s.c.me
        for px, mx, my in parts(q, n, 3):
            vx = mx * .12 * power + way + RND(-.4, .4); land = s.x + mx + vx * 14
            if abs(land - me.x) < 20: vx += math.copysign(1.6, s.x - me.x)
            s.c.pieces.append(Piece(px, s.x + mx, s.y + RND(-3, 4), s.lift - my, vx, RND(-.3, .4), RND(1, 2.8), spin=random.choice((-.15, .1, .2)), rest=14))
        s.c.puff(s.x, s.y, s.high + s.lift, 5, 'Wyyb', 13, vu=.5)
class Mob(Crowd, Foe):
    def __init__(s, c, x, y, big=False, dir='left', hp=3, speed=.5): super().__init__(c, x, y, big, dir, hp); s.speed = speed; s.stay = None
class Beast(Crowd, mob.Mob):                         # the other mobs of the game, on their own frames
    def __init__(s, c, x, y, kind, hp=3, speed=.8, dir='left'): super().__init__(c, x, y, kind, dir, hp); s.speed = speed; s.stay = None; s.keep = 21 if kind in ('collie', 'wolf') else 17; s.fast = 1.5 if kind in ('collie', 'wolf') else 1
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
    yield from mv(me, wind[0], n[0], wind[1], wind[2], 'both' if abs(go[0]) > 8 else 'out', go[0], flat=flat); me.seen()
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
        s.c, s.x, s.y, s.up, s.a, s.l, s.size, s.wait, s.big, s.hp, s.throw = c, x, y, up, math.radians(ang), l, size, wait, big, hp, throw; s.twin = l == 3 if twin is None else twin; s.t = 0; s.k = None; s.seed = random.randrange(99); s.L, s.W = (10, 12, 16)[l - 1] * size, (3.2, 4, 5)[l - 1] * size; s.swell = 0; s.dead = False; s.drag = big; s.front = front; s.hard = False
        if big: s.W *= 1.5; s.up = max(s.up, s.L * .72); s.got = []
        c.holes = [h for h in getattr(c, 'holes', []) if not h.dead] + [s]; c.each.append(s.draw)
    double = None
    def near(s, r=0): r += s.c.grasp if s.double else 0; return [f for f in s.c.foes if not f.hidden and abs(f.x - s.x) <= s.L * (abs(math.cos(s.a)) * .8 + .3) + f.w * .6 + r and abs(f.y - s.y) <= 9]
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
            if s.l > 1 and not s.big and not s.double and s.t > 6 and any(f.lost and f.lift < 4 for f in s.near()):      # from level 2: who searches in it gets it harder, it opens wide and snaps
                s.hard = True; s.wait = min(s.wait if s.wait is not None else 999, s.t + 8)
            s.hard = s.hard or bool(s.double)
            if s.hard: s.swell += (.75 - s.swell) * .3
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
            if s.hard: f.hp -= 1; bite(c, f, g, s.l, 1.25); c.stop = max(c.stop, 1); c.jolt = max(c.jolt, 5)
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
        if px and not (s.double and s.double.t > 5 and k is None): sc.put(Cell(px, True), s.x, s.y + 1, lift=s.up, shadow=False, z=2 if s.front or k is not None and k >= 3 and s.big else -1.5)
class Double:                                        # level 3: the hole takes his shape a moment, black as the hole, and they fall for it
    def __init__(s, me, h):
        f = me.f; k = me.p, me.arm, me.flat, me.veil; me.p, me.arm, me.flat, me.veil = me.rest, FOLD[2], [0, 0], 0; q = set(Alien.cell(me).px); me.p, me.arm, me.flat, me.veil = k; h.double = s; h.wait = h.t + 42; h.throw = lambda f: math.copysign(.5 + .35 * (round(f.y) % 5), f.x - h.x); lo = max(y for _, y in q); s.px = {(x, y - lo): 0 for x, y in q}; s.h, s.c, s.t = h, me.c, 0; s.e = 0; h.c.each.append(s.draw)
        for (x, y) in s.px: s.px[x, y] = any((x + a, y + b) not in s.px for a, b in alien.N4)
    def draw(s, sc, t):
        s.t += 1; h = s.h
        if h.k is not None: s.e += 1
        if s.e > 3 or s.t < 3: return
        k = ease(min(1, (s.t - 2) / 6)) * (1, .7, .35, .12)[s.e]; out = {}
        for x in range(-50, 51):
            for (y) in range(-60, 1):
                q = (round(x / k + math.sin(y * .5 + t * .6) * .5), y)
                if q in s.px: rim = s.px[q]; out[x, y] = ('W' if (x * 2 + y + t * 3) % 23 < 8 else 'e') if rim else 'p' if soft(x + 60, y + 70 - t * .5, 5) > .68 else 'n' if soft(x + 60, y + 70 - t * .5, 5) > .56 else 'k'
        sc.put(Cell({**{(x + a, y + b): 'p' for x, y in out for a, b in alien.N4}, **out}, True), h.x, h.y, shadow=False, z=-1)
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
def home(me, x=40, n=16, y0=72):
    if abs(me.x - x) > 3: keys.stick(-1 if me.x > x else 1); yield from me.go(x - me.x, y0 - me.y, run=True); keys.stick()
    me.x = x; me.y = y0; me.dir = 'right'; yield from me.stand(n)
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
    c = me.c; me.flash = 4; me.seen(); c.stop = max(c.stop, 2); c.jolt = 4; slashmark(c, me, 24 * w, 13); spray(c, SHED[me.level - 1], me.x, me.y, 14, 6, 2.6, 0 if w > 0 else 180, 100); c.go(me.struck(way=w * me.f))
def charge(f, me, n=11, most=22):                    # a foe's own blow: draws back, rushes till it touches; on crossed blades it breaks
    w = 1 if me.x > f.x else -1; f.held_ = True
    for i in range(n):
        if f.stunned > 0: f.held_ = False; return
        f.lean = -.024 * i * w; f.lv = 0; yield
    far = max(0, min(most, abs(f.x - me.x) - 14 - 5 * f.big))
    for i in range(4): f.x += far / 4 * w; f.lean = .3 * w; f.lv = 0; yield
    f.c.jolt = 3; f.c.dust(f.x + 6 * w, f.y, 6, -w); f.held_ = False
    if abs(f.x - me.x) < 24: hurt(me, w)
# ---- the chameleon
def tree(c, x, y, kind='tree'): c.still.append((prop(kind), x, y))
def a_edge(level):                                   # the line he leaves, three ways, one after another on the same path
    x0 = 32; c = Stage(); me = Mantis(c, x0, 78, level); tree(c, 86, 70); A = Mob(c, 110, 69, hp=9)
    def go():
        for w, f, text in (('a', 1, 'a: a line of ink'), ('b', -1, 'b: broken ink, it crawls along him'), ('c', 1, 'c: ink, and a light that runs along it')):
            me.edge = w; me.dir = 'right' if f > 0 else 'left'; keys.say(text); yield from me.stand(2); keys.stick(f); yield from me.slip(28 * f); keys.stick(); yield from me.stand(5); yield from me.stalk(42 * f, speed=1.3); yield from me.stand(2); me.seen(); yield from me.stand(2)
        yield from home(me, x0, 4, 78)
    return film(c, go())
def fell(me, most=14, hp=9):                          # his own blow out of nothing: both blades, a hole twice as large in whom they strike; then he is seen, his blades first
    c = me.c; l = me.level; R = FAR[l - 1]
    def land():
        F = near(c, me.x, me.y, R + 10, most) if l == 3 else ahead(c, R + 12, most, 0)
        for f in F: w = 1 if f.x > me.x else -1; f.hit(.5 * w, stun=24 if f.big else 44, size=1.4); bite(c, f, 30 if w > 0 else 150, l, 1.3)
        G = [f for f in F if (f.x - me.x) * me.f > 0] or F; X = sum(f.x for f in G) / len(G) if G else me.x + (R - 4) * me.f; Y = max((f.y for f in G), default=me.y); Hole(c, X, Y, 16, 84, l, (2, 2.1, 2.1)[l - 1], 9, True, hp=hp, front=any(f.big for f in F)); c.stop = 3; c.jolt = 6
        grass(c, X, Y, 12, 2.6); mark(c, X, Y + 1, l, 0, 16)
    keys.tap('light')
    if l == 1: yield from blow(me, (WIND, (-128, -158, 1), (-108, -140, 1)), (REACH, (-20, 40, 1, 1), (-34, 22, 1, 1)), land, n=(8, 2, 8), arms_=(0, 1), go=(-3, 9))
    elif l == 2: yield from cross(me, land, n=(9, 2, 8), go=(-4, 10))
    else:                                            # both scythes out on the flat, from behind him right round
        yield from mv(me, P(sink=6, lean=-.16, head=(-1, 0), feet=((-8, 0), (6, 0))), 9, (172, 184, -1), (160, 206, -1), 'both', flat=.85); me.seen(); grass(c, me.x, me.y, 12, 3)
        for j, _ in enumerate(mv(me, P(sink=6, lean=.3, head=(1, 0), feet=((9, 0), (-8, 0))), 4, (8, -24, -1, -1), (14, -4, -1, -1), 'line', go=8, smear=(0, 1), flat=.85)):
            if j == 2: land(); [mark(c, me.x + a * me.f, me.y + b, l, g * me.f, 11) for a, b, g in ((-26, 6, 24), (4, 13, 0), (32, 5, -24))]
            yield
        yield from mv(me, SHUT, 8, flat=.4)
def there(*F): return lambda: all(f.hidden or (f.lost and f.lost['at'] is not None and f.lift <= 0) for f in F)
def stalk_to(me, f, y=72, **k):                      # slowly, till his blades reach it from behind
    w = 1 if f.x > me.x else -1; me.dir = 'right' if w > 0 else 'left'; x = f.x - w * (FAR[me.level - 1] - 3); yield from me.stalk(x - me.x if (x - me.x) * w > 0 else .5 * w, y - me.y, **k); me.dir = 'right' if w > 0 else 'left'; yield from until_(lambda: f.f == w or f.hidden, 12)      # it looks the other way
def a_hidden(level):
    c = Stage(); c.faces = True; c.grasp = 0; R = FAR[level - 1]; x0 = (44, 62, 82)[level - 1]; me = Mantis(c, x0, 72, level)
    def one_():
        A = Mob(c, 92, 70, speed=.8).come(me, 24); keys.say('his leap ends unseen'); yield from me.stand(5); yield from until_(lambda: A.x - me.x < 42, 40); keys.stick(1); yield from me.slip(56); keys.stick(); yield from me.stand(2); keys.say('it runs to where he was and looks about')
        B = Beast(c, 184, 62, 'grazer', speed=2.4); B.way = (x0, 66); B.lose(x0 - 18, 73); B.lost['t'] = 13; yield from until_(there(A), 40); yield from me.stand(2); keys.say('unseen as long as he walks slowly'); yield from stalk_to(me, A); yield from until_(there(B), 20); keys.say('one great blow, a hole twice as large'); yield from fell(me); yield from back(me, 8)
        C = Beast(c, 178, 72, 'collie', hp=1, speed=2.2).come(me, 24); me.dir = 'right'; yield from me.stand(2); keys.stick(1); keys.say('again unseen, but now he runs'); yield from me.slip(26); keys.stick(1); yield from me.go(16, run=True); keys.say('running: it sees him at once'); keys.stick(); yield from until_(lambda: C.x - me.x < R, 20); keys.tap('light'); yield from over(me, lambda: struck(me, R + 6, 40, 1.8, 1)); yield from back(me, 6); yield from home(me, x0, 9)
    def two_():
        A = Mob(c, 104, 70, speed=.8).come(me, 26); D = Beast(c, 8, 74, 'collie', dir='right', speed=1.2).come(me, 28); keys.say('two, from both sides: the leap'); yield from me.stand(5); yield from until_(lambda: A.x - me.x < 38, 40); keys.stick(1); yield from me.slip(56); keys.stick(); keys.say('they run to where he was')
        yield from me.stand(2); yield from until_(there(A, D), 40); yield from me.stand(2); keys.say('he comes slowly, from behind'); yield from stalk_to(me, A); keys.say('one great blow takes both'); yield from fell(me); yield from back(me, 8)
        W = Beast(c, 184, 73, 'wolf', hp=1, speed=2.6).come(me, 30); me.dir = 'right'; yield from until_(lambda: W.x - me.x < 52, 30); keys.stick(-1); yield from me.slip(-36); keys.stick(); me.dir = 'right'; keys.say('one runs into him: a blow taken, he is seen')
        W.held_ = True; W.lost = None; W.dir = 'left'; W.show = 'wind'; yield from me.stand(5); W.show = 'hit'
        while W.x - me.x > 17: W.x -= 5; W.lift = 4 * math.sin(min(1, (W.x - me.x - 15) / 40) * math.pi); yield
        W.lift = 0; hurt(me, -1); yield from wait(4); W.show = None; yield from wait(5); keys.tap('light'); yield from over(me, lambda: struck(me, R + 10, 40, 2, 1, hp=9), go=(-2, 9)); yield from back(me, 6); yield from home(me, x0, 9)
    def three_():
        A = Mob(c, 128, 70, hp=9, speed=.8).come(me, R + 2); D = Beast(c, -6, 76, 'collie', hp=9, dir='right', speed=1.1).come(me, 40, 3); E = Beast(c, 170, 66, 'grazer', hp=9, speed=1.3).come(me, R + 28, -5); q = []; keys.say('a blow, a hole, and he leaps away'); yield from me.stand(5); keys.tap('light')
        yield from over(me, lambda: (struck(me, R + 4, 40, 1), q.append(hole(me, 0, 80)))); keys.stick(-1); yield from me.slip(-46); keys.stick(); me.dir = 'right'; keys.say('his shape stands in the hole: they strike it')
        yield from until_(lambda: sum(there(f)() for f in (A, D, E)) > 1, 24); [c.go(after(4 * i, f.strike())) for i, f in enumerate((A, D, E))]; yield from until_(lambda: q[0].dead, 50); yield from me.stand(3); keys.say('slowly: he walks up to them, unseen'); yield from until_(lambda: all(f.lift <= 0 and f.stunned <= 0 for f in (A, D, E)), 20)
        yield from stalk_to(me, min((A, D, E), key=lambda f: f.x)); keys.say('half the circle, and the great hole'); yield from fell(me, 18); yield from back(me, 9); yield from me.stand(24); yield from home(me, x0, 12)
    return film(c, (one_, two_, three_)[level - 1]())
def a_holes(level):
    c = Stage(); c.faces = True; c.grasp = 9; R = FAR[level - 1]; x0 = (96, 100, 76)[level - 1]; me = Mantis(c, x0, 72, level); A = Mob(c, x0 + R + 16, 70, hp=9, speed=.8).come(me, R - 3); F = [A]
    def go():
        keys.say(('light: his holes stand open', 'light: three holes stand open', 'light: two holes stand open')[level - 1]); yield from me.stand(4); yield from until_(lambda: A.x - me.x < R + 1, 20)
        F.append(Beast(c, (198, 190, 190)[level - 1], 67, 'grazer', hp=(1, 1, 3)[level - 1], speed=1.7).come(me, R + 40, -4))
        if level > 1: F.append(Beast(c, (208, -8)[level - 2], 76, 'collie', hp=(1, 3)[level - 2], speed=(2.4, 1.4)[level - 2], dir=('left', 'right')[level - 2]).come(me, (R + 44, 40)[level - 2], 4))
        H = yield from (row(me, 2) if level == 3 else lights(me)); A.hp = (1, 2, 3)[level - 1]; keys.say('the leap: he is gone'); keys.stick(-1); yield from me.slip(-(34, 24, 32)[level - 1]); keys.stick(); me.dir = 'right'
        keys.say(('they look for him: into his holes', 'who searches in one gets it harder', 'they fall upon his shape in the first')[level - 1])
        if level == 3: yield from until_(lambda: sum(there(f)() for f in F) > 1, 30); [c.go(after(4 * i, f.strike())) for i, f in enumerate(F)]
        yield from until_(lambda: all(h.dead for h in H), 60); yield from me.stand(4)
        yield from me.stand(6); keys.say('he runs home: seen again'); me.seen(); yield from home(me, x0, (22, 24, 26)[level - 1])
    return film(c, go())
def a_big(level):
    x0 = 52; c = Stage(); c.faces = True; me = Mantis(c, x0, 72, level); G = Mob(c, 97, 71, True, hp=20, speed=.9).come(me, 34)
    def swing(w):                                    # the big one's blow, at nobody
        G.blowing = True; G.held_ = True
        for i in range(5): G.x -= .8 * w; yield
        for i in range(3): G.x += 5 * w; yield
        c.thud(G.x + 14 * w, G.y, 1); c.jolt = 4; grass(c, G.x + 14 * w, G.y, 7, 2); yield from wait(8); G.blowing = False
    def go():
        keys.say('the big one strikes: he leaps over it'); yield from me.stand(2); yield from until_(lambda: G.x - me.x < 44, 30); c.go(after(6, swing(-1))); keys.stick(1); yield from me.slip(58); keys.stick(); keys.say('it strikes the place he left'); yield from me.stand(2); yield from until_(there(G), 40)
        keys.say('it looks left and right and finds nobody'); yield from stalk_to(me, G); keys.say('into its back: a hole twice as large'); yield from fell(me, hp=1); G.shake = True; yield from back(me, 8); G.shake = False; me.dir = 'left'; yield from until_(lambda: not G.lost and G.stunned <= 0, 20)
        keys.say('it turns on him, and he is gone again'); c.go(after(6, swing(1 if me.x > G.x else -1))); w = -1 if me.x > G.x else 1; keys.stick(w); yield from me.slip(w * 52 if me.x + w * 52 > 24 else 24 - me.x); keys.stick(); yield from until_(there(G), 24)
        keys.say('from behind once more: it falls'); yield from stalk_to(me, G); yield from fell(me, hp=30); yield from back(me, 7); yield from home(me, x0, 6)
    return film(c, go())
def a_fight(level):
    x0 = 76; c = Stage(); c.faces = True; c.grasp = 0; me = Mantis(c, x0, 72, level); R = FAR[2]; A = Mob(c, 132, 70, hp=9, speed=.9).come(me, R - 2); D = Beast(c, -30, 76, 'collie', hp=9, dir='right', speed=1.5).come(me, 42, 4)
    def go():
        keys.say('light: two holes, and they come'); yield from me.stand(5); yield from until_(lambda: A.x - me.x < R + 2, 12); K = Beast(c, 190, 66, 'kite', hp=9, speed=1.8).come(me, R + 30, -5); H = yield from row(me, 2)
        keys.say('the leap: only his shape is left there'); keys.stick(-1); yield from me.slip(-30); keys.stick(); me.dir = 'right'; F = (A, K, D); yield from until_(lambda: sum(there(f)() for f in F) > 1, 24); [c.go(after(4 * i, f.strike())) for i, f in enumerate(F)]; yield from until_(lambda: H[0].dead, 40)
        keys.say('slowly, unseen, up to all of them'); L = [f for f in F if not f.hidden]; yield from until_(lambda: all(f.lift <= 0 for f in L), 12); yield from stalk_to(me, min(L, key=lambda f: f.x), speed=1.25); G = Mob(c, -22, 73, True, hp=9, dir='right', speed=1.6); G.way = (26, 73); c.go(after(10, one(lambda: setattr(c, 'flash', 2)))); keys.say('one blow: round, and the great hole'); yield from fell(me, 18, 9); G.come(me, 34); yield from back(me, 7)
        keys.say('heavy: a great hole for the big one'); me.dir = 'left'; yield from until_(lambda: me.x - G.x < R + 8, 14); keys.tap('heavy'); yield from gate(me, lambda: (struck(me, R + 6, 60, .3, 0, 1.2, 0), hole(me, 0, 82, .85, size=1.9, big=True, wait=9, hp=9)), n=(7, 2, 8)); yield from back(me, 7); me.dir = 'right'; yield from home(me, x0, 15)
    return film(c, go())
SCENES = {n: globals()[n] for n in ('arms', 'a_light', 'a_heavy', 'a_hidden', 'a_holes', 'a_big', 'a_fight', 'a_edge')}; LEVELS = dict(a_big=(2,), a_fight=(3,), a_edge=(2,))
