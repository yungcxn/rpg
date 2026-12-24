# bone_.py: Too Much Bone: his skeleton outgrew the hide. 2: shoulder blades and hips stand up under it. 3: starved: the head hangs low between two hard blades, knuckles down the back, ribs, and all of it moves by itself
# st = (right blade, left blade: px up or down; which knuckle is up, 1 at the tail to 5 at the nape, 0 none, + 10: all below it too; how far the back arches, 0 to 4)
import numpy as np
from scene import *
from beast import Form, V, model
FORM = {2: Form(1, m=-.5, coat=1, claw=2), 3: Form(1, m=-.3, coat=1, claw=3)}
DROP = {2: (.5, -.8), 3: (5.8, -4.4)}; SEEN = {}; N = 5
def drive(P, s):                                    # a blade goes with its foreleg: up when the hand is under him, down when it reaches; an arm thrown up throws it up
    h = P.rh if s < 0 else P.lh
    if h is None: return 0
    return max(-2.6, min(1.5, (7 - h[1]) * .32)) if h[2] < 14 else min(3.5, (h[2] - 12) * .4)
BLADE = dict(front=((6.6, -1.0, 20.0), (2.0, -4.0, 13.4), (.8, 1.6, 16.6)), side=((-1.6, -6.4, 27.2), (-1.4, -4.6, 21.6), (-1.2, -.8, 21.0)))       # a shoulder blade: its hard corner, the two ends of its foot (out from the trunk, fwd, up). facing us it stands wide and low, from the side it leans back
def mass3(B, F, i, P):
    T, D, w = F.T, F.D, F.w; st = (tuple(P.st) + (0, 0, 0, 0))[:4]; up = beast.BREATH[i % 8] * .9; arch = st[3]; side = model.FACE[0] == 'right'
    t, a, b, ra, rb, m, g, k = B.p[1]; B.p[1] = (t, a + V(0, 0, 1.6), b + V(0, -1.6, -.6), ra - 1.6, rb + .2, m, g, k); B.p[0][2][:] *= V(.88, .8, .78); B.p[2][1][2] += .8; B.p[2][2][:] *= V(.94, .9, .86)
    for n, p in enumerate(B.p):
        if p[0] == 'c' and p[5] in ('leg', 'arm', 'fore'): B.p[n] = (*p[:3], p[3] * .77, p[4] * .77, *p[5:])
    for s in (-1, 1):
        o = st[0 if s < 0 else 1] * (1 if side else .45) + drive(P, s) * (.8 if side else .5) + up * .6; q0, q1, q2 = BLADE['side' if side else 'front']; dy = 3.6 * (s > 0) * side
        tip, back, foot, joint = (T((s * (w + x), y + dy, z)) for x, y, z in ((q0[0], q0[1], q0[2] + o), q1, q2, (1.2, 2.6, 18.4)))
        B.cap(foot, tip, 2.0, .45, 'blade', k=.6).cap(back, tip, 1.5, .45, 'blade', k=.5).cap((foot + back) / 2, tip, 1.8, .45, 'blade', k=.5).cap(foot, joint, 1.9, 1.7, 'blade', k=1)
        q = F.hip + V(s * 2.0, .4, 1.8); B.cap(q, F.hip + (V(s * 3.0, -2.2, 6.6) if side else V(s * 4.6, -1.0, 3.6)), 1.3, .45, 'hip', k=.3)
        e = F.re if s < 0 else F.le; d = e - (F.rs if s < 0 else F.ls); d = d / (np.linalg.norm(d) + 1e-6); B.cap(e, e + d * 1.4 + V(0, -1.0, 0), 1.5, .8, 'knob', f'arm{s}', .5)
    if arch: B.cap(T((0, -7.0, 14 + arch * .8)), T((0, -2.0, 17.6 + arch * .8)), 2.2, 2.6, 'body', k=2)
    for j in range(N):                              # the spine: single knuckles with a gap between, from the tail to between the blades; over 10 all below it stay up too
        u = j / (N - 1); y = -10.4 - arch * .3 + (10 + arch * .9) * u; q = abs(st[2] % 10 - 1 - j) if st[2] else 9; z = 18.8 + 6.4 * u + up * u + arch * .85 * math.sin(math.pi * min(1, u + .1)) + (1.6 if st[2] > 10 and j < st[2] % 10 else 0) + (1.8 if q == 0 else .5 if q == 1 else 0)
        B.cap(T((0, y + .5, z - 2.6)), T((0, y - .3, z + .5)), .95 + .1 * arch, .6 + .12 * arch, 'knuckle' if j % 2 else 'knuckle_', k=.1) if side else B.ell(T((0, y, z - 5)), (1.3, 1.0, 1.0), 'knuckle' if j % 2 else 'knuckle_', k=.3)
def mass2(B, F, i, P):
    T, D, w = F.T, F.D, F.w; st = (tuple(P.st) + (0, 0))[:2]; up = beast.BREATH[i % 8] * .9
    t, a, b, ra, rb, m, g, k = B.p[1]; B.p[1] = (t, a + V(0, 0, .9), b + V(0, 0, .6), ra - .7, rb - .7, m, g, k); B.p[0][2][:] *= V(1, .96, .94)     # the belly goes up
    B.cap(T((0, -5.6, 14)), T((0, -1.6, 18 + up)), 2.0, 2.6, 'body', k=2)
    for s in (-1, 1):
        z = 24.6 + drive(P, s) * .8 + st[0 if s < 0 else 1] + up * .5; r = 1.8; foot, tip, back, out = T((s * (w + 1.6), .6, 18.4)), T((s * (w + .2), -1.8, z - .6)), T((s * (w - .4), -5.2, z - 3.6)), T((s * (w + 3.5), -2.4, z - 3.0))
        B.cap(foot, tip, 3.0, r, 'blade', k=1.2).cap(foot + D((-s * .8, -2.2, -.6)), back, 2.6, r - .5, 'blade', k=1.2).cap(tip, back, r, r - .5, 'blade', k=1.2).cap(tip, out, r, r - .2, 'blade', k=1.2).cap(foot, out, 2.6, r - .2, 'blade', k=1.2)
        B.cap(T((s * (w + 3.4), -2.6, z - 1.6)), T((s * (w + 4.4), -.4, 18.6)), 1.1, .8, 'ridge', k=.3); q = F.hip + V(s * 3.0, .6, 2.9); B.cap(q, q + V(s * .5, -1.8, -.1), 1.5, 1.2, 'hip', k=.8)
        for y in (-1.6, -4.4): B.cap(T((s * 2.2, y, 20.2 + y * .8)), T((s * 3.2, y + 1.4, 15.6 + y * .35)), .9, .7, 'rib', k=.4)
def mass(B, F, lv, i, P):
    SEEN.clear(); (mass3 if lv == 3 else mass2)(B, F, i, P)
    dy, dz = DROP[lv]; q = V(0, dy, dz) * (1 if P.tilt > -20 else .5); F.head.c = F.head.c + q; F.mouth = F.mouth + q
    for j, p in enumerate(B.p):
        if p[5] == 'mane' and p[6] == B.g.get('head'): B.p[j] = (p[0], p[1], p[2] + q, p[3] - .4, p[4] - .3, *p[5:])
BONE = {'blade', 'knob', 'hip', 'knuckle', 'knuckle_', 'rib', 'ridge'}; FACE = ('head', 'ear', 'muzzle', 'jaw', 'brow', 'cheek', 'nose')
def colour(lv, st, i, facing, own, name, v, p, x, y):
    """2: bone under hide leaves here as b (lit) or p (in shade), paint() finds its upper edge, whatever way he is turned. 3: paint3() goes by the light in SEEN"""
    bone = name in BONE; c = own() if name in FACE else 'W' if name == 'claw' else 'kwu'[(v > -.1) + (v > .3)] if bone and lv == 3 else 'kw'[v > .22] if lv == 3 else 'pb'[v > .3] if bone else ('kwu' if name in ('arm', 'fore') else 'kww')[(v > -.1) + (v > .72)]
    SEEN[x - 32, y - 46] = v if lv == 3 else c, name; return c
def paint3(px, F, S, view, arch):
    Z = lambda p: S(F.T(p) * V(1, beast.Q, 1))
    hx = S(F.head.c)[0]; open_ = lambda q: px.get(q, 'k') == 'k'; name = lambda x, y: SEEN.get((x, y), (0, ''))[1]
    for (x, y), (v, n) in SEEN.items():             # a bone breaks through at its upper edge only: pale there, brown for three px under it, then hide
        if n not in BONE or open_((x, y)): continue
        d = next((d for d in range(1, 9) if name(x, y - d) != n or open_((x, y - d))), 9)
        if n == 'blade': px[x, y] = 's' if d == 1 and open_((x, y - 1)) and (v > .1 if view == 'side' else abs(x - hx) > 8.5) else 'u' if d < 5 and v > .1 else 'w'
        elif n == 'hip': px[x, y] = 's' if d == 1 and not name(x, y - 1) and view == 'side' else 'u' if d < 3 and v > .1 else 'w'
        elif n[:4] == 'knuc': px[x, y] = 'k' if name(x + 1, y)[:4] == 'knuc' and name(x + 1, y) != n and view == 'side' else ('s' if arch else 'u') if d < 2 and open_((x, y - d)) else 'u' if arch and d < 4 and view == 'side' else 'w'
    if view == 'side':                              # his ribs: three bows on the flank, ink between them
        x0, y0, _ = Z((0, -1.2, 21)); f = 1 if S(V(0, 9, 0))[0] > 0 else -1
        for (x, y), (v, n) in SEEN.items():
            if y > y0 and (n == 'body' and px.get((x, y), 'k') in 'kwu' or n == 'blade' and px.get((x, y)) == 'w'):
                q = (x0 - x) * f + (y - y0 > 4)
                if n == 'body' or 1 < q < 8: px[x, y] = 'u' if round(q) % 2 and 1 < q < 8 else 'k'
    if view == 'back': spine(px, Z, 4)
    for (x, y) in [q for q, c in px.items() if c == 's' and SEEN.get(q, (0, ''))[1] in ('blade', 'hip')]:       # a pale px alone is dirt, not bone
        if not any(px.get((x + a, y + b)) == 's' for a, b in beast.N8): px[x, y] = 'u'
def spine(px, Z, n):                                # seen from behind: the knuckles down the middle of his back
    for j in range(n):
        x, y, _ = Z((0, -9.4 + 2.9 * j, 17.4 + 2.1 * j)); x, y = round(x), round(y); px.update({(x + a, y + b): c for a, b, c in ((-1, 0, 'u'), (0, 0, 'e'), (1, 0, 'u'), (-1, 1, 'k'), (0, 1, 'k'), (1, 1, 'k'))})
def paint(px, F, S, dep, lv, i, P, view):
    if lv == 3: return paint3(px, F, S, view, (tuple(P.st) + (0,) * 4)[3])
    hy = S(F.head.c)[1]
    if view == 'front':                             # facing us the kit clears what stands behind his ears: the blades come back there
        new = {q: c for q, (c, n) in SEEN.items() if n in BONE and q not in px}; px.update(new)
        for x, y in new:
            for a, b in beast.N4: px.setdefault((x + a, y + b), 'k')
    else: px.update({q: 'b' for q, (c, n) in SEEN.items() if n == 'blade' and px.get(q) == 'k' and (q[0], q[1] - 1) not in SEEN and q[1] < hy - 6})      # the far blade where only its rim looks over the near one: no black lump
    def edge(x, y): c, n = SEEN.get((x, y), (' ', '')); return c not in 'bp' or own != 'blade' and n != own
    for (x, y), c in {q: c for q, c in px.items() if c in 'bp'}.items():
        own = SEEN.get((x, y), 'b ')[1]; n = 0 if edge(x, y - 1) or edge(x - 1, y) and edge(x, y - 3) else 1 if edge(x, y - 2) or edge(x - 1, y - 1) and edge(x, y - 4) else 2; px[x, y] = 'uww'[n] if own == 'rib' else 'oww'[n] if c == 'b' else 'ukk'[n]
EARS = dict(front=(10, 'k.............k', 'kk...........kk', 'kPk.........kDk', 'kPEk.......kDDk', '.kPEk.....kDDk.', '.kPiEkkkkkDiDk.', '..kEPPPPPPQDk..', '..kPPPPPPPQQk..', '.kPPPPPPPPQQQk.'),
            side=(9, 'kk.................', 'kEkk...............', '.kEEkk.............', '.kDiEEk............', '..kDiEEk...........', '..kkDiEEk..........', 'PPPkDDEPkk.........', 'PPPPkEPPPPkk.......'))
def head(px, view, jaw, lv, st):
    if lv < 3 or view == 'back': return px
    up, *g = EARS[view]; ax = 7 if view == 'front' else 4; n = len(g) - up
    out = {q: c for q, c in px.items() if q[1] >= n}; out.update({(x - ax, y - up): c for y, r in enumerate(g) for x, c in enumerate(r) if c != '.'}); return out
# ---- what lives: st over time. RESET: (frame, right, left, knuckle, arch) from the first crack on; the head keeps still through all of it
RESET = ((0, 0, 0, 1, 0), (4, 0, -1, 2, 1), (8, 1, -1, 3, 1), (11, 2, -2, 4, 2), (14, 3, -2, 5, 2), (17, 4, -3, 0, 2), (22, 1, 1, 0, 2), (24, -3, 4, 0, 1), (30, -2, 1, 5, 1), (33, -2, -2, 4, 0), (36, -1, -1, 2, 0), (39, 0, 0, 0, 0)); LONG = 40
def grind(t, lv):                                   # the blades turn past each other, slow, and a knuckle travels up the back
    a = math.sin(t / 48 * math.tau); r = round(1.35 * a) if lv == 3 else round(.9 * a); k = (t % 48 - 20) // 3; return r, -r, k + 1 if lv == 3 and 0 <= k < 5 else 0, 0
def live(me):
    m, c, lv = me.mind, me.c, me.level; t = c.t
    if 'script' in m: me.st = m['script']; return
    if me.calm and not me.vx: m['still'] = m.get('still', -1) + 1
    else: m['still'] = -1
    q = m['still']
    if t - m.get('slam', -99) < 7:                  # the blade of the arm that struck slams down as the paw lands
        k = (4, 4, 1, -2, -2, -1, -1)[t - m['slam']]; k = k if lv == 3 else round(k * .5); arm = m.get('arm') or 'r'; me.st = (k if 'r' in arm else 0, k if 'l' in arm else 0, 0, 0)
    elif q >= 0:
        w = (q - 62) % 144
        if lv == 3 and q >= 62 and w < LONG:
            me.st = [r for r in RESET if r[0] <= w][-1][1:]
        else: me.st = grind(q if q < 62 else (w - LONG) % 104 if w - LONG < 96 else 0, lv)
    elif lv == 3 and abs(me.vx) > 2.6: me.st = (0, 0, 5 - t // 2 % 7 if t // 2 % 7 < 5 else 0, 0)      # at a gallop the row runs as a wave from neck to tail
    else: me.st = (0, 0, 0, 0)
def fissure(c, x, y, way, n, life=46, wait=0, gap=3):
    """a crack that runs through the sod from his paw: dark, turned earth along its near lip, wide where it starts; closes from its far end"""
    t0 = c.t + wait; r = random.Random(random.randrange(999)); a = math.radians(way); side = r.choice((-1, 1)); pts = [(math.cos(a) * gap, math.sin(a) * gap * .62)]; twig = {}
    for i in range(1, n):
        side = -side if (i + 1) % (3 + n // 12) == 0 else side; b = a + side * .5; pts.append((pts[-1][0] + math.cos(b), pts[-1][1] + math.sin(b) * .62))
        if n > 14 and i == n // 2: twig[i] = [(pts[-1][0] + math.cos(b - side * 1.1) * j, pts[-1][1] + math.sin(b - side * 1.1) * j * .62) for j in range(1, 5)]
    def d(sc, t):
        k = t - t0
        if k < 0 or k > life: return
        m = n * (1 - (1 - (k + 1) / 5) ** 2 if k < 4 else 1) if k < life - 14 else n * (life - k) / 14; px = {}
        for i, (u, v) in enumerate(pts):
            if i > m: break
            for a_, b_ in [(u, v)] + (twig.get(i, []) if i < m - 3 else []): px[round(a_), round(b_)] = 'k'
            if i < m * .4: px.setdefault((round(u), round(v) + 1), 'n')
            if 1 < i < m * .7 and i % 5 < 3: px.setdefault((round(u), round(v) + (2 if i < m * .4 else 1)), 'u')
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
PAD = {2: (('gg..g', 'gggg.', 'ggggg', '.gg..'), ('.gg.', 'gggg', 'gggg', 'g.g.')), 3: (('..uu....g', '.nnnnggg.', '.nkkngggg', '..nn.ggg.', '........g'), ('.uuu.', '.nnn.', '.nkn.', '.nnn.', '.ggg.', 'ggggg', 'g.g.g'))}
def print_(c, x, y, way, lv, life=80):              # his print; at 3 a deeper hole at its heel, where the end of the bone went in
    t0 = c.t; g = PAD[lv][way in ('up', 'down')]; g = g[::-1] if way == 'up' else g; f = -1 if way == 'left' else 1; w, h = len(g[0]) // 2, len(g) // 2; px = {((i - w) * f, j - h): v for j, r in enumerate(g) for i, v in enumerate(r) if v != '.'}; o = sorted(px, key=lambda q: abs(q[0]) + abs(q[1]) * 2, reverse=True)
    def d(sc, t):
        k = t - t0
        if k <= life: gone = set(o[:round(len(o) * max(0, (k - life + 20) / 20))]); sc.flat(Cell({q: v for q, v in px.items() if q not in gone}, True), x, y)
    c.each.append(d)
def step(me, i, run):
    if i not in ((1,) if run else (0, 3)): return
    h = ('r' if i == 1 else 'l') if run else 'r' if i == 0 else 'l'; a, b = me.at(h + 'h'); print_(me.c, round(me.x + a), round(me.y + min(3, b + 2)), me.dir, me.level)
def blow(me, foe, way, size):
    m, c, lv = me.mind, me.c, me.level
    if m.get('slam') == c.t: return                 # one blow, however many it hits
    if 'script' in m: return
    m['slam'], m['arm'] = c.t, me.smear or m.get('arm') or 'r'; big = size > 1.5; x, y = me.x + 15 * me.f, me.y + 2
    if lv == 3:
        for j, a in enumerate((-34, 4, 38)): fissure(c, x, y, a if me.f > 0 else 180 - a, (12, 16, 11)[j] + 9 * big, wait=j % 2, gap=4)
    elif big: [fissure(c, x, y, a if me.f > 0 else 180 - a, 10, 30) for a in (-24, 28)]
def smear(me, h, sw):
    """2: his claws stay white and go out orange and brown, frayed at the old end. 3: each ribbon is a finger of bones: thin shafts, thick at every joint, sand at the young end, hide at the old"""
    if me.level == 2: return {q: dict(W='W', y='o', b='w')[c] for q, c in sw.items() if c != 'b' or (q[0] + 2 * q[1]) % 5}
    x, y = me.at(h + 'h'); inner = lambda a, b: all((a + u, b + v) in sw for u, v in beast.N4)
    out = {(a, b): dict(W='s', y='u', b='w')[c] for (a, b), c in sw.items() if inner(a, b) or math.dist((a, b), (x, y)) % 11 < 3.4 and c != 'b'}
    return out | {q: 'k' for q in sw if q not in out and sum((q[0] + u, q[1] + v) in out for u, v in beast.N4) > 1}
SIDE = P(tilt=2, squat=2, spin=90, hip=(0, 1, 0), head=(0, 1, -2), rf=(5.4, -6.5, 0), lf=(5.4, -4, 0))
UP = P(SIDE, tilt=-5, squat=1, chest=(0, -1, 1.5), hip=(0, 1.5, 1), head=(0, 1.5, -3))
SLAM = P(tilt=16, squat=4, rh=(8, 11, 1.8), lh=(8, 11, 1.8), chest=(0, 2, -6), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1, head=(0, 1, 0))
SCRIPT = ((5, (-3, -3, 11, 1)), (4, (-4, -4, 12, 2)), (4, (-5, -5, 13, 3)), (3, (-5, -5, 14, 3)), (4, (-5, -5, 15, 4)), (3, (3, -4, 15, 4)), (3, (3, 5, 15, 4)), (2, (4, 5, 15, 4)), (2, (5, 4, 15, 4)), (2, (4, 5, 15, 4)), (1, (5, 5, 13, 2)))
def PEAK(level):
    """the resetting: he turns his side to us and stands still; his back breaks from the tail up, one knuckle after the other, the blades go up, and all of it comes down at once"""
    c = Stage(176, 100); me = Wolf(c, 88, 64, level, 'down'); m = me.mind; a, b = Foe(c, 160, 62), Foe(c, 16, 66, dir='right'); a.way = lambda: (126, 64); b.way = lambda: (54, 66); a.speed = b.speed = .8; n0 = sum(q[0] for q in SCRIPT)
    def bones():
        yield from wait(14); m['script'] = (0, 0, 0, 0); yield from wait(6); m['script'] = (-1, -2, 0, 0); yield from wait(6)
        for n, st in SCRIPT:
            m['script'] = st
            if n > 2 and st[0] < 0: c.jolt = max(c.jolt, 1)
            yield from wait(n)
        for n, q in ((9, 5), (3, 3), (6, 1), (4, -1), (6, -2), (6, -1)): m['script'] = (q, q, 0, 0); yield from wait(n)       # they stand up hard as he lands, then sink
        m.pop('script')
    def s():
        yield from me.stand(14); yield from me.play(Key(SIDE, 7, how='both')); yield from me.play(Key(SIDE, 5)); yield from me.play(Key(UP, 20, how='both')); yield from me.play(Key(UP, n0 - 21)); yield from me.play(Key(SLAM, 3, 4, 'into')); c.jolt = 5; c.stop = 2
        for j, w in enumerate((-12, 30, 150, 192, 214, -34)): fissure(c, me.x, me.y + 3, w, (32, 26, 26, 32, 20, 20)[j], 58, j % 3, 9)
        for q in (-1, 1): c.burst('uuuw', me.x + 11 * q, me.y + 5, 1, 7, 2, 0 if q > 0 else 180, 80, lift=2.2, shape='chip', rest=30, glow=False); c.burst('lggg', me.x + 12 * q, me.y + 4, 1, 6, 2.2, 0 if q > 0 else 180, 70, lift=1.7, shape='leaf', rest=24, glow=False)
        a.way = b.way = None; a.hit(2.2, 0, 3.4, stun=30, spin=14, size=1.6); b.hit(-2.2, 0, 3.4, stun=30, spin=-14, size=1.6)
        yield from me.play(Key(SLAM, 12)); a.wreck(1.8, 12, 1); b.wreck(1.8, 12, -1); yield from me.play(Key(P(SLAM, jaw=0, squat=2, tilt=10), 8, how='both')); yield from me.play(Key(me.rest, 14, -4, 'both'))
        while len(c.sc.frames) < 140: yield from me.stand(1)
    return c.film(s(), bones(), n=136)
