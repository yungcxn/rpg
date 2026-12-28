# w_sleeves.py: Long Sleeves (plans/form-fighter.txt, sleeves). SHAPES: the looks of three levels, and birth, peak and end of a (The Very End),
# b (On Four Cloths), c (In Here, Out There). the cloth itself: w_sleeves_cloth.py. python3 blaze.py w_sleeves shapes
from w_sleeves_look import *
def stage_(lv, x, pose=None, lift=0, gust=None, flare=0, dir='right', seed=5):
    c = Air(seed=seed); me = Lad(c, x, GY, lv, Sleeved(lv)); me.dir = dir; me.lift = lift
    def go():
        for i in range(12):
            if gust: me.gust = gust
            me.flare = flare
            if pose is None: yield from me.stand(1)
            else: yield from me.keep(1, pose)
    return c, me, go
def rel(me, n, pts): x, y = me.hand(n); return [(x, 0, GY - y)] + [(me.x + a, d, u) for a, d, u in pts]      # from his fist on, places round his feet
# --- a: The Very End
class Horned(Foe):                                   # the banger; bare: its horn is off
    bare = False
    def cell(s):
        q = super().cell()
        if not s.bare: return q
        px = {(x, y): v for (x, y), v in q.px.items() if not is_horn(x * (1 if s.f > 0 else -1), y)}; return Cell({**{(x + a, y): v for a, y, r in ((-4, -21, 'ksk.kwk'), (-4, -22, '.k...k.')) for x, v in enumerate(r) if v != '.'}, **{b: 'k' for b in ink(px)}, **px}, q.glow)      # a stump, splintered
def is_horn(x, y): return y <= -21 or y <= -16 and x > 3 or y <= -18 and x < -5
def horn(ang, f=-1): return rot(Cell({(x * f - 6 * f, y + 23): v for (x, y), v in BANG('walk')[0].px.items() if is_horn(x, y)}), ang)
def lay_cell(a, lit, cell, x, y, tint=None, keep=None):
    for (dx, dy), v in cell.px.items():
        X, Y = round(x) + dx, round(y) + dy
        if 0 <= X < W and 0 <= Y < H and (keep is None or keep[Y, X]):
            a[Y, X] = NUM[(tint or {}).get(v, v)]
            if lit is not None: lit[Y, X] = True
def a_birth():                                       # he turns, the cloth runs round him: he is the middle of it, its end already looks at the horn
    c, me, go = stage_(3, 62, P['wide'].but(near=(-9, -12), far=(10, -11), sink=0), gust=(1.2, .3)); f = Horned(c, 178, GY, True)
    def way():
        x, y = me.hand(1); up = GY - y; q = [(x, 0, up)]
        for i in range(1, 11): th = math.radians(i * 42); r = min(12 + i * 14, 38 + i * 1.5); q.append((me.x + math.cos(th) * r, math.sin(th) * r * .85, up - 2 + 7 * math.cos(th - .5)))
        return q + [(me.x + 64, 16, up + 12), (me.x + 78, 6, up + 24)]
    c.back.append(lambda a, t: (shade(a, way(), 3.4), swept(a, 62, 0, 42, 330, 200, 1.8), swept(a, 62, 0, 52, 20, 90, 1.6), cloth(a, c.lit, way(), lambda q: 2.8 + 2.4 * q, lambda q: 88 - 40 * max(0, q - .8) / .2, 3, t, fold=(10, 60), wave=.6, z=lambda q: np.interp(q, np.linspace(0, 1, 13), [k[1] for k in way()]), look=LOOK[3], bar='star')))
    c.front.append(lambda a, t: dust(a, c.lit, shed(way(), 12, 4, 5, 3)))
    return c.film(go(), n=12)
def crack_star(a, lit, x, y, r, seed=4, ang=0):       # the crack at the very end: a torn star, long along the blow, white, sand, orange
    dx, dy = XX - x, YY - y; ca, sa = math.cos(ang), math.sin(ang); u, v = dx * ca + dy * sa, dy * ca - dx * sa; d = np.hypot(u / 1.35, v); th = np.arctan2(v, u / 1.35); n = 13; w = (th / math.tau % 1) * n; i = np.floor(w).astype(np.int64); k = np.abs(w - i - .5) * 2; L = lambda j: .3 + 1.0 * hash_(j % n, j * 0, seed); R = r * (.26 + .74 * k ** 2.4 * np.where(w - i < .5, L(i), L(i + 1)))
    for m, s in ((1.12, 'k'), (1.0, 'o'), (.8, 's'), (.56, 'W')): q = d < R * m + (1 if s == 'k' else 0); a[q] = NUM[s]; lit[q] = True
def a_peak():
    c, me, go = stage_(3, 30, P['cross'].but(near=(12, -10), far=(-6, -8)), gust=(-1.4, .5)); f = Horned(c, 176, GY + 2, True); f.bare = True; f.stunned = 99; f.lean = .3
    def way(): x, y = me.hand(0); return [(x, 0, GY - y), (56, 0, 7), (86, 0, 5), (117, 0, 18), (128, 0, 44), (110, 0, 67), (85, 0, 64), (72, 0, 42), (84, 0, 20), (112, 0, 11), (138, 0, 24), (158, 0, 27)]
    wide = lambda q: 3 + 4.6 * math.sin(min(1, q * 1.25) * math.pi * .62) - 3.6 * max(0, q - .8) / .2
    def back(a, t): shade(a, way(), wide); swept(a, 100, 6, 52, 20, 160, 2.6); swept(a, 96, 2, 34, 200, 350, 1.6, 5)
    def front(a, t):
        cloth(a, c.lit, way(), wide, 55, 3, t, fold=(12, 48), wave=1, tip='none', look=dict(lining='bbn')); crack_star(a, c.lit, 164, GY - 27, 22, 11, ang=-.35); [lay_cell(a, c.lit, Cell({(0, 0): 'W', (1, 0): 's', (0, 1): 's', (-1, 0): 'k', (2, 0): 'k', (0, -1): 'k', (1, 1): 'k'}, True), x, y) for x, y in ((186, 44), (194, 52), (178, 22), (198, 40), (184, 60))]; lay_cell(a, c.lit, horn(-50), 188, 30); dust(a, c.lit, shed(way(), 16, 8, 8, 4))
    c.back.append(back); c.front.append(front); return c.film(go(), n=12)
def a_end():                                         # the cloth comes down on itself before him, a slack bridge from his fist, its end last
    c, me, go = stage_(3, 34, P['guard'].but(sink=0, near=(5, -8), far=(9, -11)), gust=(-.5, .2)); f = Horned(c, 184, GY + 2, True); f.bare = True; f.stunned = 99; f.lean = .15
    def way(): x, y = me.hand(1); return [(x, 0, GY - y), (56, 0, 8), (72, 0, 3), (100, -4, .5), (76, 6, .5), (106, 13, .5), (82, 22, .5), (100, 27, 1), (115, 20, 8), (122, 10, 24), (128, 4, 39), (140, 2, 45), (152, 0, 38), (155, 0, 25)]
    def back(a, t):
        shade(a, way(), 5); [swept(a, 96, 4, r, a0, a1, w, r) for r, a0, a1, w in ((62, 10, 80, 3), (54, 120, 160, 2), (50, 220, 320, 2.4))]; cloth(a, c.lit, way(), lambda q: 3 + 2.6 * q, lambda q: 78 - 72 * min(1, max(0, (q - .66) * 7)) + 180 * (q > .72), 3, t, fold=(10, 60), wave=.6, look=LOOK[3], bar='star'); hole(a, 158, 34, 6, 2); lay_cell(a, c.lit, horn(-62), 160, 92)
    c.back.append(back); c.front.append(lambda a, t: dust(a, c.lit, shed(way(), 14, 6, 8, 2))); return c.film(go(), n=12)
# --- b: On Four Cloths
def ropes(me, spec):                                 # from his fists up over a knee of cloth, higher than he, and down: (fist, knee x, up, foot x, depth, up)
    out = []
    for n, kx, ku, x, d, u in spec: hx, hy = me.hand(n); h = GY - hy; out.append([(hx, 0, h), (hx + (kx - hx) * .3, d * .1, h + (ku - h) * .72), (kx, d * .35, ku), (kx + (x - kx) * .62, d * .7, ku * .66 + u * .3), (kx + (x - kx) * .92, d * .95, ku * .26 + u * .7), (x, d, u)])
    return out
def low(k): return [(x, d, 0) for x, d, u in line(k)[0] if u < 26] or [k[-1]] * 2
HOLES = ("""
...........g..............
.....g..g.gg...g..........
....gg.ggllgg.gg..gg......
...glbgbbbgbbgbblggbg.....
..gbbngnbnnbnnnbngbnbbg...
.gbnnnnnbnnnnnnbnnnnnbngg.
..gknnnnnnnnnnbnnnnnnnkkbn
...gknnkknnnknnnnnkknkgbnn
....gkkkkkkkkkknkkkkkg.gg.
.bng.ggkkkkkkkkkkkgg......
bnnlg...gggkkkkgg.........
.kng.......ggg.....bn.....
..................gnkg....""", """
......g......g...........
..g..gg..g..gg..g........
..gg.lgggbg.lbggg..g.....
.gbbgbbngbbbgbnbbgbg.bng.
gbnnnnnnnnbnnnbnnnbbbnnlg
.gnnnbnnnnnnnnnnnbnkkknkg
.gkkknnnknnnnnkknnkkg.gg.
...gkkkkkkkkkkkkkkkg.....
....ggkkkkkkkkkkgg.......
.bn....gggkkkgg..........
gnnkg.....gg......bn.....
.gg..............gnk.....""", """
........g...g..........
....g.gggg.gg.g........
.bnggbgbbbgbbggg.g.....
bnnlbbnnbnnnbnbbgbg....
.knggnnnnnnnbnnnnnbbg..
..gggknnbnnnnnnnbnnnbg.
...gkknnnnknnnnnnnkkkg.
....gkkkkkkkkknkkkkkg..
......ggkkkkkkkkkkgg.bn
.........gggkkkkgg..gnk
.....bn......ggg.......
....gnkg...............""")
HOLES = [[r for r in q.split('\n') if r] for q in HOLES]
def hole(a, x, d, r=8, seed=1):                       # where a cloth went into the ground: a torn rent, its far wall navy earth in the light, blades hanging over it, sods folded out, chips; r under 7: only its narrow middle
    y = GY + d * TILT; q = HOLES[int(seed) % 3]; f = 1 if seed // 3 % 2 else -1; h, w = len(q), max(map(len, q)); k = min(1, r / 7)
    for j, row in enumerate(q):
        for i, c in enumerate(row):
            u, v = (i - w / 2) * k, (j - h * .5) * k; X, Y = math.floor(x + f * u + .25), math.floor(y + v + .25)
            if c != '.' and 0 <= X < W and 0 <= Y < H and (c not in 'gl' or GRASS(a)[Y, X]): a[Y, X] = NUM[c]
def turf_(a, x, d, n=9, seed=1, r=9, up=9):          # clods that fly there
    g = random.Random(seed); y = GY + d * TILT
    for _ in range(n):
        A = g.uniform(math.pi * 1.08, math.pi * 1.92); R = g.uniform(.5, 1.2); X, Y = round(x + math.cos(A) * r * R), round(y + math.sin(A) * up * R)
        for dx, dy, v in ((0, 0, 'w'), (1, 0, 'k'), (0, -1, 'g'), (1, -1, 'l')) if g.random() < .6 else ((0, 0, 'w'), (0, -1, 'g')):
            if 0 <= X + dx < W and 0 <= Y + dy < H: a[Y + dy, X + dx] = NUM[v]
HANG = Pose(view='down', sink=0, near=(-7, -6), far=(8, -6), feet=((-3, 0), (3, 0)))      # he stands up there, fists low at his sides, the cloths rise from them
NIB = (8, 172, 20, 160)
def b_scene(lift, spec, pose=HANG, foes=(), w=4.6, plant=(), stab=(), mark=(), x=104, loose=None, gust=(-.3, .5)):
    c, me, go = stage_(3, x, pose, lift, gust=gust); fs = [crab(c, u, v) for u, v in foes]
    for i in stab: fs[i].stunned = 99; fs[i].sq = .7
    wide = lambda q: w * (.62 + .5 * math.sin(min(1, q * 1.15) * math.pi)) + .8 * max(0, q - .85) / .15
    def one(a, t, i, k): cloth(a, c.lit, k, wide, lambda q: NIB[i] + (26 if i % 2 else -26) * q, 3, t, seed=i + 1, fold=(16, 52), wave=.7, look=LOOK[3], bar='star')
    def back(a, t):
        R = ropes(me, spec); [swept(a, *m) for m in mark]; [shade(a, low(k)[::12], w * .8) for k in R]; [hole(a, u, d, 7, i) for i, (*_, u, d, up) in enumerate(spec) if up < 3]; [one(a, t, i, k) for i, k in enumerate(R) if spec[i][4] < 0]
    def front(a, t):
        for i, k in enumerate(ropes(me, spec)):
            if spec[i][4] >= 0: one(a, t, i, k); dust(a, c.lit, shed(k, 4, i + 5, 6, 3))
        if loose: cloth(a, c.lit, rel(me, *loose), 3.6, lambda q: 10 + 60 * q, 3, t, seed=7, fold=(14, 40), wave=.7, look=LOOK[3], bar='star')
        [turf_(a, spec[i][3], spec[i][4], 14, i, 11, 12) for i in plant]
    c.back.append(back); c.front.append(front); return c, go
def b_birth():                                       # he has just left the grass: two carry, the third goes in, the fourth still falls from his wrist
    c, go = b_scene(9, [(0, 78, 44, 58, -14, 1), (1, 134, 50, 158, -10, 1), (0, 84, 47, 70, 34, 1)], HANG.but(far=(10, -15)), [(188, GY + 6)], 4, (2,), loose=(1, [(16, 6, 16), (15, 12, 4), (24, 18, .5), (15, 26, .5), (30, 30, .5)])); return c.film(go(), n=12)
def b_peak():                                        # he hangs in them like on ropes, their knees over his head, one planted far ahead, one far behind
    c, go = b_scene(25, [(0, 74, 66, 22, -20, 1), (1, 142, 72, 188, -26, 1), (0, 86, 58, 66, 40, 1), (1, 124, 62, 146, 34, 3)], HANG, [(147, GY + 19), (104, GY + 12), (34, GY + 14)], 4.8, (3, 0), stab=(0,), mark=((104, 0, 70, 15, 60, 2.2), (104, 0, 70, 130, 170, 2))); return c.film(go(), n=12)
def slab(a, x, y, n=0):                              # turf on edge: dark earth, the grass on its back
    for v, row in enumerate(((' kwwwwk', ' kuwwwk', '  kuwwk', '   llgk', '    kk'), ('kwwwk', 'kwwuk', 'kwuk', 'kgll', ' kk'), (' kwwk', 'kuwwk', 'kglk', ' kk'))[n % 3]):
        for u, c in enumerate(row):
            if c != ' ' and 0 <= y - v < H and 0 <= x + u - 3 < W: a[y - v, x + u - 3] = NUM[c]
def fallen(a, lit, x, y, r, t, grow=1.0, seed=2, squash_=.45):       # all four come down with him, still turning: one night on the grass round him, four corners dragged the same way round, pleats out of its middle
    dx, dy = XX - x, (YY - y) / squash_; d = np.hypot(dx, dy); u = d / (r * grow); th = (np.arctan2(dy, dx) - 1.15 * u ** 1.3) % math.tau; R = np.full_like(d, .56)
    for at, far, wide in ((.25, .50, .62), (1.95, .38, .55), (3.05, .56, .60), (4.75, .40, .66)): z = np.abs((th - at + math.pi) % math.tau - math.pi) / wide; R = np.maximum(R, .56 + far * np.clip(1 - z, 0, 1) ** .9)
    R = r * grow * (R + .03 * np.sin(th * 15 + seed) + .07 * (noise(th * 3, d * 0, seed) - .5)); m = d < R; e = edge(m); a[edge(m | e)] = NUM['g']; a[e] = NUM['k']
    g = np.sin(th * 11 + .7 * np.sin(d / 15) + seed) + .3 * np.sin(d / 7 - t * .3); a[m] = NUM['n']; a[m & (g > -.1)] = NUM['p']; a[m & (g < -1.05)] = NUM['k']; h = hash_(XX.astype(np.int64), YY.astype(np.int64), seed + 4); a[m & (h < .024)] = NUM['s']; big_ = m & (h > .996)
    for q in ((0, 0), *N4): a[np.roll(np.roll(big_, q[1], 0), q[0], 1) & m] = NUM['W' if q == (0, 0) else 's']
    fold = m & (d > R - (4 + 5 * np.sin(th * 2 + 1.2) + 2 * np.sin(th * 7))) & (np.sin(th * 2 + 1.2) > -.1); a[fold] = NUM['y']; a[fold & (np.sin(th * 23) < .1)] = NUM['b']; a[edge(fold) & m & (d < R - 2)] = NUM['k']; a[m & edge(~m) & ~fold] = NUM['i']; lit[m | e] = True      # the hem turned up here and there: its lining
def b_end():
    c, me, go = stage_(3, 104, P['crouch'].but(view='down', near=(-8, -4), far=(9, -4), sink=4), gust=(0, 1.8), flare=.7); K = CRAB('hurt')[1]
    def back(a, t):
        swept(a, 104, 0, 92, 300, 20, 3); swept(a, 104, 0, 96, 120, 190, 3)
        for i, (x, y) in enumerate(((26, 60), (172, 56), (184, 88), (34, 100), (120, 40), (74, 46), (132, 108))): slab(a, x, y, i); slab(a, x + 7, y + 3, i + 1); turf_(a, x + 3, (y - GY) / TILT, 10, i, 13, 17)
        fallen(a, c.lit, 104, GY - 5, 74, t); lay_cell(a, c.lit, rot(K, 180), 14, GY - 6); lay_cell(a, c.lit, rot(K, 180), 192, GY - 40); lay_cell(a, c.lit, rot(K, 90), 180, GY + 20)
    c.back.append(back); c.front.append(lambda a, t: dust(a, c.lit, [(40, 38, 2), (62, 30, 1), (150, 32, 3), (170, 44, 1), (128, 26, 1), (84, 34, 2), (30, 60, 1), (186, 64, 2), (112, 40, 1)])); return c.film(go(), n=12)
# --- c: In Here, Out There
def suck(a, lit, at, n, r, f, seed):                  # what the mouth draws in: blades of grass and dust in short bent strokes, thicker the nearer
    g = random.Random(seed)
    for i in range(n):
        A = g.uniform(-1.0, 1.0); R = g.uniform(.35, 1) * r; L = .10 + .10 * (1 - R / r); q = [(at[0] + f * math.cos(A * v) * v * R, at[1] + math.sin(A * (.5 + .5 * v)) * v * R * .8) for v in (1, 1 - L, 1 - 2 * L)]; trace(a, q, 'gyg'[i % 3], 1 + (R < r * .6), lit)
        if i % 3 == 0: dust(a, lit, [(*q[-1], 1)])
def streaks(a, lit, at, m, i, t, n=7, seed=6):         # stars that fly out of the mouth, drawn long
    g = random.Random(seed)
    for _ in range(n):
        y = at[1] - 8 + g.uniform(-13, 13); x = at[0] + g.uniform(2, 34); L = g.uniform(5, 12); q = [(x, y), (x + L, y - .3 * L)]
        if x + L < W - 2 and (i[int(y), int(x)] or not m[int(y), int(x)]): trace(a, q, 's', 1, lit); dust(a, lit, [(*q[1], 2)])
def ghost(cell): return {v: 'k' if v in 'kwnr' else 'n' if v in 'bug' else 'p' for v in LET[1:]}
RIME = dict(o='W', u='y', w='b', r='y', b='y', n='b', y='W', s='W')
def swallow(a, lit, foe, x, y, inside, all_, line_, f=1, over=False):       # a foe half in: outside itself, inside a shape of night
    out = (~all_ | inside | over) & ((XX - line_) * f > 0); lay_cell(a, lit, foe, x, y, ghost(foe), keep=inside & ~out); lay_cell(a, lit, foe, x, y, keep=out)
def hang(me, n, *pts): return rel(me, n, pts)
def c_birth():                                       # the mouth is turned to us, one night in it; the crab goes in head first
    c, me, go = stage_(3, 50, P['wide'].but(view='right', near=(3, -8), far=(11, -14), lean=.1, sink=0, feet=((-5, 0), (5, 0))), gust=(1.1, .3)); K = rot(CRAB('walk')[1].flip(), 28)
    def back(a, t):
        pool(a, 108, GY + 6, 34); swept(a, 104, 2, 46, 300, 70, 2)
        for i, d in enumerate((2, 6, 10)): trace(a, [(140 + i, GY + d), (156 - i * 2, GY + d + 1), (172 - i * 5, GY + d)], 'w', 1); trace(a, [(141, GY + d + 1), (164 - i * 5, GY + d + 1)], 'g', 1)      # its claws held on to the grass
    def front(a, t):
        i, m = bell(a, c.lit, me.hand(1), (116, 48), 19, 27, 10, t, 2, bow=(0, 5)); suck(a, c.lit, (122, 52), 12, 62, 1, 5); swallow(a, c.lit, K, 131, 66, i, m, 124, over=True); cloth(a, c.lit, hang(me, 0, (10, 5, 5), (14, 9, .5), (21, 14, .5), (31, 16, .5), (38, 23, .5)), 3.4, lambda q: 188 + 66 * min(1, q * 3), 3, t, seed=6, look=dict(LOOK[3], lining='pnn'), bar='star')
    c.back.append(back); c.front.append(front); return c.film(go(), n=12)
def c_peak():                                        # one mouth high and turned to us, it takes; the other low and turned away, it gives
    c, me, go = stage_(3, 100, P['wide'].but(near=(-8, -18), far=(10, -8), sink=0), gust=(.6, 1.2), flare=.5); K = CRAB('hurt')[0]
    def back(a, t): pool(a, 48, GY + 8, 30); pool(a, 134, GY + 12, 26); swept(a, 102, 0, 62, 130, 230, 2.6); swept(a, 102, 0, 62, 320, 50, 2.6)
    def front(a, t):
        i, m = bell(a, c.lit, me.hand(0), (48, 38), 21, 29, -14, t, 1, bow=(2, 6)); suck(a, c.lit, (40, 40), 18, 46, -1, 5); swallow(a, c.lit, rot(CRAB('walk')[1], -30), 25, 55, i, m, 32, -1); lay_cell(a, c.lit, rot(K, 160), 13, 22)
        at = (142, 72); u = XX - at[0]; v = (YY - at[1] + u * .22) / (9 + np.maximum(u, 0) * .2); F = np.where(u > 0, 1.15 - np.abs(v) + .9 * (noise((u - t * 5) / 11, YY / 2.6, 5) - .5) - np.maximum(0, u - 30) / 34, 0); j = F > .3; a[edge(j)] = NUM['k']; night(a, j, t, at, 0, 7, 'p'); c.lit |= j
        streaks(a, c.lit, at, m, i, t); lay_cell(a, c.lit, K, at[0] + 24, 74, RIME); lay_cell(a, c.lit, rot(K.flip(), 180), 190, 46, RIME); dust(a, c.lit, [(178, 38, 3), (198, 64, 2), (190, 80, 2), (172, 40, 2), (201, 30, 1), (178, 84, 1), (200, 74, 1)]); bell(a, c.lit, me.hand(1), at, 8, 17, -10, t, 5, True, bow=(0, 3))
    c.back.append(back); c.front.append(front); return c.film(go(), n=12)
LEG_ = Cell({**{(x, y): 'n' for x in range(-2, 2) for y in range(-7, 0)}, **{(x, y): 'n' for x in range(-6, 2) for y in (0, 1, 2)}, **{(-5, 0): 'b', (-4, 0): 'b', (-1, -4): 'b', (-1, -5): 'b'}, **{q: 'k' for q in ink({**{(x, y): 'n' for x in range(-2, 2) for y in range(-7, 0)}, **{(x, y): 'n' for x in range(-6, 2) for y in (0, 1, 2)}}) if q not in {**{(x, y): 'n' for x in range(-2, 2) for y in range(-7, 0)}, **{(x, y): 'n' for x in range(-6, 2) for y in (0, 1, 2)}}}}, True)      # a leg of the big one, kicked out of the cloth
def c_end():                                         # the cloth has let go of him: wound tight round the big one, that fights in it, standing
    c, me, go = stage_(3, 46, P['guard'].but(sink=0, near=(4, -8), far=(10, -12), hands='palm'), gust=(.8, .2)); f = Horned(c, 134, GY + 4, True); f.stunned = 99; f.hidden = True; B = BANG('hurt')[0].flip(); X0, Y0 = 134, GY + 9; coil_ = [(X0 + math.cos(th) * R, math.sin(th) * R * .9, GY - Y0 + u) for i in range(10) for th, R, u in ((-i * .95, 9 + 2.5 * i, 14 + 7.4 * i - .22 * i * i),)] + [(X0 + 34, 18, 72), (X0 + 48, 14, 80)]
    def front(a, t):
        wr = lambda x, d, u: (X0 + x, d, GY - Y0 + u); s_ = math.sin(t * .5); lay_cell(a, c.lit, rot(LEG_, -38), X0 - 11, Y0 - 7); back_ = lambda q: np.interp(q, np.linspace(0, 1, len(coil_)), [k[1] for k in coil_]); cloth(a, c.lit, coil_, lambda q: 2.4 + 2.8 * q, lambda q: 88 - 30 * max(0, q - .8) / .2, 3, t, seed=9, fold=(10, 60), wave=.6, z=back_, look=LOOK[3], bar='star'); lay_cell(a, c.lit, B, X0, Y0)
        for i, (l, r, u0, u1, w) in enumerate(((-6, 7, 4, 7, .9), (-8 - s_, 9, 11, 17, 1.0))): cloth(a, c.lit, [wr(l, 0, u0), wr(l * .6, 0, u0 * .8 + u1 * .2 - 1.5), wr(0, 0, (u0 + u1) / 2 - 2), wr(r * .6, 0, u0 * .2 + u1 * .8 - 1.5), wr(r, 0, u1)], lambda q, w=w: w * (.8 + .3 * math.sin(q * math.pi)), 90, 3, t, seed=i * 3 + 1, fold=(6, 60), wave=.2, tip='none', look=dict(LOOK[3], outer=('npp', 'pnn')[i % 2]))
        lay_cell(a, c.lit, Cell({q: v for q, v in B.px.items() if is_horn(-q[0], q[1])}, True), X0, Y0); dust(a, c.lit, [(94, 34, 2), (176, 70, 3), (184, 52, 1), (104, 70, 2), (102, 20, 2), (172, 20, 1)])
        cloth(a, c.lit, hang(me, 0, (10, 5, 5), (14, 9, .5), (21, 14, .5), (31, 16, .5), (38, 23, .5)), 3.6, lambda q: 188 + 66 * min(1, q * 3), 3, t, seed=6, look=dict(LOOK[3], lining='pnn'), bar='star')
    c.back.append(lambda a, t: (pool(a, 136, GY + 7, 26), swept(a, 134, 10, 44, 10, 170, 3), swept(a, 134, 10, 36, 190, 300, 2))); c.front.append(front); return c.film(go(), n=12)
def c_big():                                         # its own horn goes in at one sleeve and comes out of the other behind it
    c, me, go = stage_(3, 40, P['wide'].but(view='right', near=(5, -15), far=(11, -10), lean=.1, sink=0, feet=((-5, 0), (5, 0))), gust=(-1.0, .4), flare=.4); f = Horned(c, 106, GY + 2, True); f.hidden = True; B = BANG('hurt')[0]; F_ = B.flip()
    def front(a, t):
        x, y = me.hand(0); cloth(a, c.lit, [(x, 0, GY - y), (54, 0, 34), (74, 0, 58), (112, 0, 70), (150, 0, 66), (176, 0, 46)], lambda q: 3 + 4 * q, lambda q: 88 - 30 * q, 3, t, seed=3, fold=(12, 60), tip='none', look=LOOK[3])
        i2, m2 = bell(a, c.lit, (176, 34), (156, 58), 8, 15, 8, t, 5, bow=(6, 4), root=7); i1, m1 = bell(a, c.lit, me.hand(1), (82, 58), 9, 18, -6, t, 2, bow=(0, 3)); crack_star(a, c.lit, 110, 56, 17, 4)
        swallow(a, c.lit, F_, 99, GY + 3, i1, m1, 86); H_ = Cell({(u, v + 23): q for (u, v), q in F_.px.items() if (v <= -21 or v <= -16 and u < -3) and u < 3}); [a.__setitem__((slice(55 + j, 56 + j), slice(119, 153)), NUM[q]) for j, q in enumerate('kssok')]; lay_cell(a, c.lit, H_, 124, 57); c.lit[55:60, 119:153] = True
        dust(a, c.lit, [(140, 40, 2), (134, 72, 1), (128, 44, 1), (78, 34, 2), (176, 74, 2), (150, 80, 1)])
    c.back.append(lambda a, t: (pool(a, 70, GY + 6, 22), pool(a, 100, GY + 4, 14), pool(a, 158, GY + 6, 24), swept(a, 108, 8, 56, 20, 160, 2.4))); c.front.append(front); return c.film(go(), n=12)
def lazy(file, name, *a):
    import importlib; return getattr(importlib.import_module('w_sleeves_' + file), name)(*a)
SHAPES = {**{f'look_{l}': (functools.partial(lazy, 'rest', 'look_still', l), {1: 20, 2: 57, 3: 112}[l]) for l in (1, 2, 3)}, **{n: (globals()[n], 9) for n in ('a_birth', 'a_peak', 'a_end', 'b_birth', 'b_peak', 'b_end', 'c_birth', 'c_peak', 'c_end', 'c_big')}}
SCENES = {'look': functools.partial(lazy, 'rest', 'look_clip'), **{f'{k}_{n}': functools.partial(lazy, k, f'{k}_{n}') for k in 'abc' for n in ('rule', 'fight')}}
