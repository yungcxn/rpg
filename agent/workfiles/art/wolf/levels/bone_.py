# bone_.py: Too Much Bone: his skeleton outgrew the hide. 2: shoulder blades and hips stand up under it. 3: ears flat, the head hangs between the blades, the back is a row of knuckles, and all of it moves by itself
# st = (right blade, left blade: px up or down; which knuckle is up, 1 at the tail to 5 at the nape, 0 none; how far the back arches, 0 to 4)
import numpy as np
from scene import *
from beast import Form, V
FORM = {2: Form(1, m=-.5, coat=1, claw=2), 3: Form(1, m=-.3, coat=1, claw=3)}
HI = {2: 4.2, 3: 6.3}; DROP = {2: (.5, -.8), 3: (1.0, -3.2)}; SEEN = {}; N = 5
def drive(P, s):                                    # a blade goes with its foreleg: up when the hand is under him, down when it reaches; an arm thrown up throws it up
    h = P.rh if s < 0 else P.lh
    if h is None: return 0
    return max(-2.2, min(2.2, (7 - h[1]) * .32)) if h[2] < 14 else min(3.5, (h[2] - 12) * .4)
def mass(B, F, lv, i, P):
    SEEN.clear(); T, D, w = F.T, F.D, F.w; st = (tuple(P.st) + (0, 0, 0, 0))[:4]; up = beast.BREATH[i % 8] * .9; top = lv == 3; arch = st[3]
    t, a, b, ra, rb, m, g, k = B.p[1]; B.p[1] = (t, a + V(0, 0, 1.2 if top else .9), b + V(0, 0, 1.0 if top else .6), ra - (1.1 if top else .7), rb - (1.1 if top else .7), m, g, k)     # the belly goes up
    B.p[0][2][:] *= V(.95, .92, .86) if top else V(1, .96, .94)
    B.cap(T((0, -5.6, 14 + arch * 1.0)), T((0, -1.6, 18 + arch * 1.5 + up)), 2.0, 2.6, 'body', k=2)
    if top:                                         # the hide of the back, drawn up with the spine between the blades: a hood behind his head
        B.ell(T((0, -2.6, 18.4 + arch * 2.0)), (w + .6 * arch, 2.0, 3 + arch * 1.15), 'web', k=1.4)
        for s in (-1, 1):
            for q in (0, 1, 2): B.cap(T((s * .8, .2, 18.4 + arch * 3.3 - q * 3.1)), T((s * 4.6, -.1, 15.4 + arch * 3.2 - q * 3.1)), .9, .8, 'rib', k=.3)
    for s in (-1, 1):
        h = HI[lv] + drive(P, s) * (1 if top else .8) + st[0 if s < 0 else 1] + (up * .8 if top else up * .5); z = 20.4 + h; r = 2.1 if top else 1.8; g = max(0, st[0 if s < 0 else 1]) if top else 0; h -= g * .3; z -= g * .3; r += g * .1
        fy = -1.0 if top else -1.8; foot, tip, back, out = T((s * (w + 1.6), .6, 18.4)), T((s * (w + (1.0 + g * .25 if top else .2)), fy, z - .6)), T((s * (w - .4), fy - 3.4 - g * .5, z - 3.6)), T((s * (w + (3.6 + g * .3 if top else 3.5)), fy - .6, z - (2.4 if top else 3.0)))
        B.cap(foot, tip, 3.0, r, 'blade', k=1.2).cap(foot + D((-s * .8, -2.2, -.6)), back, 2.6, r - .5, 'blade', k=1.2).cap(tip, back, r, r - .5, 'blade', k=1.2).cap(tip, out, r, r - .2, 'blade', k=1.2).cap(foot, out, 2.6, r - .2, 'blade', k=1.2)
        B.cap(T((s * (w + (4.4 + g * .3 if top else 3.4)), fy - .8, z - 1.6)), T((s * (w + 4.4), fy + 1.4, 18.6)), 1.1, .8, 'ridge', k=.3)
        q = F.hip + V(s * 3.0, .6, 1.9 if top else 2.9); B.cap(q, q + V(s * .5, -1.8, -.1), 1.5, 1.2, 'hip', k=.8)
        e = F.re if s < 0 else F.le; d = e - (F.rs if s < 0 else F.ls); d = d / (np.linalg.norm(d) + 1e-6)
        if top: B.cap(e, e + d * 1.6 + V(0, -.7, 0), 1.5, 1.15, 'knob', f'arm{s}', .6)
        if top:
            hd = F.rh if s < 0 else F.lh; o = V(s * 1.5, .9, .4); B.cap(e + o * .8, e * .25 + hd * .75 + o, .9, .7, 'long', f'arm{s}', .4)
            L = [p for p in B.p if p[5] == 'leg' and p[6] == B.g[f'leg{s}']]; kn = L[1][1]; B.ell(kn + V(s * .6, .5, .3), (1.5, 1.4, 1.5), 'knob', f'leg{s}', .5).cap(L[0][1] + V(s * 2.6, -.4, .6), kn + V(s * 1.5, 0, .3), 1.0, .8, 'long', f'leg{s}', .4)
        for y in ((-3.0, -5.8) if top else (-1.6, -4.4)): B.cap(T((s * 2.2, y, 20.2 + y * .8 + arch * 1.2)), T((s * 3.2, y + 1.4, 15.6 + y * .35 + arch * .8)), .9, .7, 'rib', k=.4)
    if top:
        for j in range(N):
            u = j / (N - 1); y = -9.4 + 11.0 * u; z = 15.8 + 8.2 * u ** .85 + up * u + arch * (1.7 * math.sin(math.pi * min(1, u * 1.02)) + max(0, u - .6) * 5.4); z += {0: 1.7 if j < 4 else .8, 1: .5}.get(abs(st[2] - 1 - j), 0) if st[2] else 0
            B.ell(T((0, y, z)), (1.1, 1.0, 1.3), 'knuckle' if j % 2 else 'knuckle_', k=.3)
    dy, dz = DROP[lv]; q = V(0, dy, dz) * (1 if P.tilt > -20 else .5); F.head.c = F.head.c + q; F.mouth = F.mouth + q
    for j, p in enumerate(B.p):
        if p[5] == 'mane' and p[6] == B.g.get('head'): B.p[j] = (p[0], p[1], p[2] + q, p[3] - .4, p[4] - .3, *p[5:])
BONE = {'blade', 'knob', 'hip', 'knuckle', 'knuckle_', 'rib', 'ridge', 'long'}; HIDE = {2: dict(body='kww', haunch='knn', arm='kwu'), 3: dict(body='kkn', haunch='knn', arm='knn')}; EDGE = {2: ('ow', 'uww'), 3: ('su', 'uun')}
def colour(lv, st, i, facing, own, name, v, p, x, y):
    """bone under hide leaves here as b (lit) or p (in shade); paint() finds its upper edge, whatever way he is turned"""
    H = HIDE[lv]
    c = ('b' if v > .3 else 'p') if name in BONE else 'kkn'[(v > -.3) + (v > .3)] if name == 'web' else 'W' if name == 'claw' else own() if name in ('head', 'ear', 'muzzle', 'jaw', 'brow', 'cheek', 'nose') else H['haunch' if name in ('haunch', 'leg', 'tail', 'tailtip', 'paw') else 'arm' if name in ('arm', 'fore') else 'body'][(v > -.1) + (v > .72)]
    SEEN[x - 32, y - 46] = c, name
    return c
def paint(px, F, S, dep, lv, i, P, view):
    hx, hy, _ = S(F.head.c)
    if view == 'front':                             # facing us the kit clears what stands behind his ears: the blades come back there
        new = {q: c for q, (c, n) in SEEN.items() if (n in BONE or n == 'web') and (q not in px or lv == 3 and abs(q[0] - hx) < 7.5 and q[1] < hy - 6)}; px.update(new)
        for (x, y) in new:
            for a, b in beast.N4: px.setdefault((x + a, y + b), 'k')
    else: px.update({q: 'b' for q, (c, n) in SEEN.items() if n == 'blade' and px.get(q) == 'k' and (q[0], q[1] - 1) not in SEEN and q[1] < hy - 6})      # the far blade where only its rim looks over the near one: no black lump
    bone = {q: c for q, c in px.items() if c in 'bp'}; lit, dim = EDGE[lv]
    def edge(x, y): c, n = SEEN.get((x, y), (' ', '')); return c not in 'bp' or own != 'blade' and n != own
    for (x, y), c in bone.items():
        own = SEEN.get((x, y), 'b ')[1]; flat = own[:4] == 'knuc'; n = 0 if edge(x, y - 1) or not flat and edge(x - 1, y) and edge(x, y - 3) else 1 if edge(x, y - 2) or edge(x - 1, y - 1) and edge(x, y - 4) else 2; px[x, y] = (dim[0] + dim[2] * 2)[n] if own in ('long', 'rib') or own == 'hip' and lv == 3 else (lit[0] + 'kk')[n] if flat else (lit + dim[2])[n] if c == 'b' else (dim[0] + 'kk')[n]
FLAT = {'front': ('...............',) * 3 + ('....kkkkkkk....', '..kkPPPEQQQkk..', '.kEPPPPEPQQQDk.', 'kEEPPPPPPQQQDDk', 'kEkkPPuuwQQkkDk'), 'side': ('......................',) * 4 + ('......kkkkk...........', '..kkkkEPPPPkk.........', '.kDDDDEEPPPPPkk.......', '..kkkkDPPukkuuuk......')}
def head(px, view, jaw, lv, st):                    # 3: the ears lie back, the crown is bare with a ridge down its middle; the face stays
    if lv < 3: return px
    n = 7 if view == 'back' else 8; out = {q: c for q, c in px.items() if n - 8 <= q[1] < (3 if view == 'back' else 99)}; ax = 8 if view == 'side' else 7
    out.update({(x - ax, y - 8): c for y, r in enumerate(FLAT['side' if view == 'side' else 'front'][:n]) for x, c in enumerate(r) if c != '.'})
    if view == 'back': out.update({(0, y): c for y, c in zip(range(-4, 3), 'EsskssE')}); out.update({(a, y): 'Q' for y in range(-3, 3) for a in (-1, 1)})
    return out
# ---- what lives: st over time. RESET: (frame, right, left, knuckle, arch) from the first crack on; the head keeps still through all of it
RESET = ((0, 0, 0, 1, 0), (4, 0, -1, 2, 1), (8, 1, -1, 3, 1), (11, 2, -2, 4, 2), (14, 3, -2, 5, 2), (17, 4, -3, 0, 2), (22, 1, 1, 0, 2), (24, -3, 4, 0, 1), (30, -2, 1, 5, 1), (33, -2, -2, 4, 0), (36, -1, -1, 2, 0), (39, 0, 0, 0, 0)); LONG = 40
def grind(t, lv):                                   # the blades turn past each other, slow, and a knuckle travels up the back
    a = math.sin(t / 48 * math.tau); r = round(1.35 * a) if lv == 3 else round(.9 * a); k = (t % 48 - 20) // 3; return r, -r, k + 1 if lv == 3 and 0 <= k < 5 else 0, 0
def back(me, k):                                    # where a knuckle is, px round his feet
    u = (k - 1) / 4; a, b = me.at('tail'), me.at('nape'); return a[0] + (b[0] - a[0]) * (.25 + .65 * u), -(min(a[1], -14) + (b[1] - min(a[1], -14)) * (.2 + .8 * u))
def tufts(me, k, n=3, power=1.0, life=16):          # the hide jumps over a knuckle: locks of loose hair go up in one short fan, turn over and sink
    x, up = back(me, k); c, t0 = me.c, me.c.t; L = [(-90 + (j - (n - 1) / 2) * 38 + random.uniform(-9, 9), random.uniform(.8, 1.15) * power, random.choice((-1, 1))) for j in range(n)]; x += me.x; y = me.y + 1
    def d(sc, t):
        k = t - t0
        if k > life: return
        px = {}
        for a, p, s in L:
            q = 1 - (1 - min(1, k / 7)) ** 2; r = math.radians(a); ox, oy = math.cos(r) * (2 + 6 * q) * p, math.sin(r) * (2 + 6 * q) * p + max(0, k - 5) ** 2 * .07; b = r + s * k * .11; m = 5 if k < 9 else 4 if k < 13 else 2
            for i in range(m): w = b + s * i * .22; px[round(ox + math.cos(w) * (i - m / 2)), round(oy + math.sin(w) * (i - m / 2))] = 'u' if i < 2 and k < 6 else 'n'
        sc.put(Cell(px, True), x, y, lift=up + 1, shadow=False, z=-1 if me.dir == 'down' else 4)
    c.each.append(d)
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
            now = [r for r in RESET if r[0] <= w][-1]; me.st = now[1:]
            if now[0] == w and w <= 14: tufts(me, now[3])
        else: me.st = grind(q if q < 62 else (w - LONG) % 104 if w - LONG < 96 else 0, lv)
    elif lv == 3 and abs(me.vx) > 2.6: me.st = (0, 0, 5 - t // 2 % 7 if t // 2 % 7 < 5 else 0, 0)      # at a gallop the row runs as a wave from neck to tail
    else: me.st = (0, 0, 0, 0)
def fissure(c, x, y, way, n, life=46, wait=0, gap=3):
    """a crack that runs through the sod from his paw: dark, turned earth along its near lip, wide where it starts; closes from its far end"""
    t0 = c.t + wait; r = random.Random(random.randrange(999)); a = math.radians(way); side = r.choice((-1, 1)); pts = [(math.cos(a) * gap, math.sin(a) * gap * .62)]; twig = {}
    for i in range(1, n):
        side = -side if i % 5 == 0 else side; b = a + side * .5; pts.append((pts[-1][0] + math.cos(b), pts[-1][1] + math.sin(b) * .62))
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
PAD = {2: (('gg..n', 'gggg.', 'ggggn', '.gg..'), ('.gg.', 'gggg', 'gggg', 'n.n.')), 3: (('.uuu.....n', 'kkkkggnnn.', 'kkkknnnnnn', '.kk..gnnn.', '.........n'), ('.uuuu', '.kkkk', '.kkkk', '..gg.', '.nnnn', 'nnnnn', 'n.n.n'))}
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
        for j, a in enumerate((-34, 4, 38) if not big else (-50, -18, 8, 34, 62)): fissure(c, x, y, a if me.f > 0 else 180 - a, (13, 17, 12, 15, 11)[j] + 6 * big, wait=j % 2)
        tufts(me, 5, 3, 1.1)
    elif big: [fissure(c, x, y, a if me.f > 0 else 180 - a, 10, 30) for a in (-24, 28)]
ARCHED = P(tilt=-4, rh=(6.8, 5, 1.8), lh=(6.8, 7, 1.8), hip=(0, 1.5, 1), chest=(0, -1, 1), head=(0, 1, -1), rf=(5.4, -5.5, 0), lf=(5.4, -3, 0))
UP = P(ARCHED, tilt=-9, chest=(0, -2, 2.5), hip=(0, 2, 2), head=(0, 2, -2.2), rh=(7.6, 5, 1.8), lh=(7.6, 6, 1.8))
SLAM = P(tilt=16, squat=4, rh=(8, 11, 1.8), lh=(8, 11, 1.8), chest=(0, 2, -6), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1, head=(0, 1, 0))
SCRIPT = ((8, (0, 0, 1, 1)), (7, (0, -1, 2, 1)), (6, (1, -1, 3, 2)), (5, (0, 1, 4, 3)), (4, (1, 0, 5, 3)), (2, (3, -1, 0, 3)), (6, (5, -2, 0, 4)), (2, (3, 2, 0, 4)), (8, (1, 5, 0, 4)), (2, (4, 5, 5, 4)), (3, (6, 6, 4, 4)), (3, (5, 6, 3, 4)), (3, (6, 5, 2, 4)), (3, (5, 6, 1, 4)), (3, (6, 5, 0, 4)), (9, (6, 6, 0, 4)), (1, (3, 3, 0, 2)))
def PEAK(level):
    """the resetting: his back breaks from the tail up, crack by crack, the blades go up over his head one after the other, his eyes never leave you, and all of it comes down at once"""
    c = Stage(176, 100); me = Wolf(c, 88, 64, level, 'down'); m = me.mind; a, b = Foe(c, 160, 62), Foe(c, 16, 66, dir='right'); a.way = lambda: (120, 64); b.way = lambda: (56, 66); a.speed = b.speed = .7; n0 = sum(q[0] for q in SCRIPT)
    def bones():
        yield from wait(16)
        for n, st in SCRIPT:
            m['script'] = st
            if n > 3 and st[2]: tufts(me, st[2], 4, 1.2)
            if n > 5: c.jolt = max(c.jolt, 1)
            yield from wait(n)
        m['script'] = (-2, -2, 0, 0); yield from wait(14)
        for k in (5, 4, 3, 2, 1): m['script'] = (-1 if k > 2 else 0, -2 if k > 3 else -1 if k > 1 else 0, k, 0); tufts(me, k, 2, .7); yield from wait(4)
        m.pop('script')
    def s():
        yield from me.stand(16); yield from me.play(Key(ARCHED, 26, how='both')); yield from me.play(Key(UP, 14, how='both')); yield from me.play(Key(UP, n0 - 41)); yield from me.play(Key(SLAM, 3, 4, 'into')); c.jolt = 5; c.stop = 2
        for j, w in enumerate((-12, 30, 90, 150, 192, 214, -34)): fissure(c, me.x, me.y + 3, w, (32, 24, 16, 24, 32, 20, 20)[j], 58, j % 3, 9)
        for q in (-1, 1): c.burst('uuuw', me.x + 11 * q, me.y + 5, 1, 7, 2, 0 if q > 0 else 180, 80, lift=2.2, shape='chip', rest=30, glow=False); c.burst('lggg', me.x + 12 * q, me.y + 4, 1, 6, 2.2, 0 if q > 0 else 180, 70, lift=1.7, shape='leaf', rest=24, glow=False)
        a.way = b.way = None; a.hit(2.2, 0, 3.4, stun=30, spin=14, size=1.6); b.hit(-2.2, 0, 3.4, stun=30, spin=-14, size=1.6)
        yield from me.play(Key(SLAM, 12)); a.wreck(1.8, 12, 1); b.wreck(1.8, 12, -1); yield from me.play(Key(P(SLAM, jaw=0, squat=2, tilt=10), 8, how='both')); yield from me.play(Key(me.rest, 14, -4, 'both'))
        while len(c.sc.frames) < 170: yield from me.stand(1)
    return c.film(s(), bones(), n=164)
