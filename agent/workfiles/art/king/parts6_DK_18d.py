# parts6_DK_18d.py: what DK_18d and DK_18e share: the smoke man of DK_18c carried on hands, his crown and cloth, arms and bodies of the buried in two depths, torn earth, crumbs, breath, ash
from parts5_DK_l5 import *
from parts3_DK_17 import solidtone, keyed, over, ringed, turnq, hang, glint
man_ = again('DK_18c').base.man                        # his trunk, arms and legs under the smoke head
STEP = ((1, 0), (-1, 0), (0, 1), (0, -1))
def h01(*a): return random.Random(hash(a) & 0xffffffff).random()
def ease(u): u = max(0., min(1., u)); return u * u * (3 - 2 * u)
def pick(s, u): return s[min(len(s) - 1, max(0, int(u * len(s))))]
def shaded(cells, tones): return solidtone({p: '#' for p in cells}, tones)
# ---- the last hand: ink wherever cloth or flesh would touch the grass, no pin holes
def finish(body, behind={}, front={}, glow={}, ground={}):
    a = {p: c for p, c in {**behind, **body, **front}.items() if -33 < p[0] < 32 and -45 < p[1] < 20}; ink_ = {(x + i, y + j) for (x, y), c in a.items() if c != 'k' for i, j in STEP} - set(a); a.update({p: 'k' for p in ink_})
    for x, y in {(x + i, y + j) for x, y in a for i, j in STEP} - set(a):
        if all((x + i, y + j) in a for i, j in STEP): a[x, y] = 'k'
    keep = lambda px: {p: c for p, c in px.items() if -33 <= p[0] <= 32 and -45 <= p[1] <= 20}
    return Look(keep(a), {}, {}, keep(glow), keep(ground))
# ---- the man
from set_DK_18b import crown_
def crown(fr, level, t):                               # the crown of DK_18b px for px; at 3 its tips are white and gold runs up inside the black between the needles
    px = glint(crown_(level), t, 3, 1.6, 2, 'so', 'W')
    if level == 3:
        for x in (-5, -1, 3): px[x, min(y for (i, y), c in px.items() if i == x and c in 'so')] = 'W'
        inner = [p for p, c in px.items() if c == 'k' and p[1] < -18 and all((p[0] + i, p[1] + j) in px for i, j in STEP)]
        for x, y in inner:
            a = (-18 - y) - (t - {-3: 0, 1: 8, -4: 16}.get(x, -99)) % 24
            if -3 <= a <= 0: px[x, y] = 'so uu'.replace(' ', '')[-a]
    return move(px, -1 if fr.dir == 'right' else 0, 0)
def under(d, L, sag=0, low=4, walk=False):             # black from his hem down into the grave, frayed at its foot: he stands on it, no grass and no shadow under him
    a, b = (-8, 7) if d != 'right' else (-9, 6); return {(x, y): 'k' for y in range(-L - 3 + sag, low + 2) for x in range(a + max(0, y - low + 3) * 2, b - max(0, y - low + 3) * 2) if y < low or (x * 5) % 7 < 3}
def shade(gx, gy, y0=0):                               # the black under him runs along the arm down into its grave: an arm out of the dark, no stem
    return {(round(gx) + x, y): 'k' for y in range(y0, round(gy)) for x in range(-5 + (y - y0) // 4, 6 - (y - y0) // 4)}
def held(kind, x, y, tone, flip, r=1.6):               # a hand that still bears him while its arm goes back into the black under him
    return over(limb([(x, y), (x, y + 2)], r, r, tone), hand(kind, x, y, tone, flip))
def cloth(keys, folds, sw=lambda v: 0, hem=lambda u: 0, trim='p', lit='b'):   # keys (y, left, right) under the neck; folds (u at the top, at the hem, wide at the top, at the hem, letter); trim: letters of the lowest rows, the last one lowest
    o = {}; y0, y1 = keys[0][0], keys[-1][0]; Y = int(y1 + max(hem(i / 20) for i in range(21))) + 1; low = {}
    from parts_a import curve
    for y in range(y0, Y + 1):
        v = (y - y0) / max(1, y1 - y0); q = min(y, y1); a = round(curve([(k[0], k[1]) for k in keys], q) + sw(min(v, 1.2))); b = round(curve([(k[0], k[2]) for k in keys], q) + sw(min(v, 1.2)))
        for x in range(a, b + 1):
            u = (x - a) / max(1, b - a)
            if y > y1 + round(hem(u)): continue
            c = 'k'
            for u0, u1, w0, w1, l in folds:
                if abs(u - (u0 + (u1 - u0) * min(v, 1))) * 2 < w0 + (w1 - w0) * min(v, 1): c = l
            o[x, y] = c; low[x] = max(low.get(x, -99), y)
    for (x, y) in list(o):
        if (x - 1, y) not in o: o[x, y] = lit
        elif (x + 1, y) not in o: o[x, y] = 'p'
        d = low[x] - y
        if d < len(trim) and trim[-1 - d] != '.': o[x, y] = trim[-1 - d]
    return o
def tongues(*p):                                       # a hem in tongues: (u of its middle, half as wide, px long)
    return lambda u: max([0., *(l * (1 - (abs(u - m) / w) ** 1.6) for m, w, l in p if abs(u - m) < w)])
def lean(px, dx, top, foot):                           # his weight to a side: the cloth shears, all above top goes whole
    return {(x + round(dx * min(1., max(0., (foot - y) / (foot - top)))), y): c for (x, y), c in px.items()}
SHOE = {'down': 'knbnk knnnk kbnnk .kkk.', 'right': 'kbnk.. knnnk. kbnnnk .kkkk.'}
def shoe(d, x, y): return rows(x, y - 3, SHOE['down' if d != 'right' else d])
# ---- the buried
def limb(pts, r0, r1, tones):                          # an arm along points, r0 thick at the root, r1 at the wrist, round in its light
    n = len(pts) - 1; R = lambda i: r0 + (r1 - r0) * i / n
    return ringed(shaded(mask([((*pts[i], R(i)), (*pts[i + 1], R(i + 1))) for i in range(n)]), tones))
NEAR, MID, FAR = 'yyybbn', 'ybbnn', 'bnnkk'
DIM = {NEAR: {}, MID: dict(W='y', y='b', b='n', n='k'), FAR: dict(W='b', y='n', b='n', n='k')}
HANDS = dict(cup='''
.kk.........
kybk.....kk.
kyybkkkkkybk
kybybybybyyk
.kyyyyyybbk.
..kWyybbbk..
...kyybnk...''', bear='''
.kk.kk...
kybkybkk.
kybkybkbk
kyyyybybk
.kWyybbk.
..kyybk..''', open='''
.....kk....
.kk.kybk...
kybkkybkkk.
.kybkybkybk
.kybkybkybk
..kyyyybbk.
kkkyyybbk..
ybyWyybbk..
.kkyyybk...
...kyybk...''', curl='''
..kkkkk...
.kybkybk..
kybkybkbk.
kykybkybk.
.kWyyybbk.
..kyybbk..
..kyybk...''', fist='''
..kkkkk.
.kybybyk
kyybkbbk
kWyyybbk
.kyybbk.''')
WRIST = dict(cup=6, bear=4, open=5, curl=4, fist=4)
def hand(kind, x, y, tone=NEAR, flip=False):           # x, y: where the wrist ends, the hand stands above it
    g = HANDS[kind].split(); px = {(a - WRIST[kind], b - len(g) + 1): c for (a, b), c in rows(0, 0, HANDS[kind]).items()}
    if flip: px = {(-a, b): c for (a, b), c in px.items()}; px = {p: dict(W='y').get(c, c) for p, c in px.items()}
    return move({p: DIM[tone].get(c, c) for p, c in px.items()}, round(x), round(y))
def arm(root, wrist, bend, kind, tone=NEAR, flip=False, r=(1.35, 1.1), at_=.45):   # an arm out of the ground: the elbow bend px out of the line
    (x0, y0), (x1, y1) = root, wrist; e = (x0 + (x1 - x0) * at_ + bend, y0 + (y1 - y0) * at_)
    return over(limb([(x0, y0), e, (x1, y1)], *r, tone), hand(kind, x1, y1, tone, flip))
BUST = dict(front='''
.....kkkkkk.....
....kyyyybbk....
...kyWyybbbnk...
...kyyyybbbnk...
...kykkybkknk...
...kkkkbkkkbk...
....kybkbbnk....
.kkkkkbkbnkkkk..
kyyybkkkknnbbnk.
kyyyybbkbbnbbnnk
kybbybkkkbknbnnk
.kknyyybbbnnkkk.
...kyybbkbnnk...
...kybbbkbnnk...
...kbkkbkbknk...
...kybbbkbnnk...
...kybbbkbnnk...''', back='''
.....kkkkkk.....
....kyyyybbk....
...kyWyybbbnk...
...kyyybbbbnk...
...kybbbbbnnk...
....kbbbnnnk....
.kkkkkybbnkkkk..
kyyyyykyknbbbnk.
kyWyybbkbbnbbnnk
kyybkybynbknbnnk
.kkyybbkbbnnkkk.
...kybbybbnnk...
...kybbkbbnnk...
...kybbybbnnk...
...kbbbkbbnnk...
...kybbybbnnk...''', side='''
......kkkkk...
....kkyyybbk..
...kyyWyybbbk.
...kyyyybbkkk.
...kybbybkkbk.
....kbbbbbbnk.
.kkkknbbkkbk..
kyyybbknnnk...
kyWyyybbkbnk..
kyyybbybknnk..
kybbybbbkbnk..
.kyybbbbbnnk..
.kyybbbkbnnk..
.kybbbbbbnk...
.kybbbbkbnk...
.kybbbbbbnk...''')
def bust(kind, x, y, tone=NEAR, nod=0, flip=False):    # head, shoulders, ribs: y is the row of the shoulders; nod: the head sinks between them
    px = rows(-7, -8, BUST[kind]); px = {(a, b + (nod if b < -2 else 0)): c for (a, b), c in sorted(px.items(), key=lambda q: q[0][1] < -2)}
    if flip: px = {(-a, b): c for (a, b), c in px.items()}
    return move({p: DIM[tone].get(c, c) for p, c in px.items()}, round(x), round(y))
def sunk(px, y): return {p: c for p, c in px.items() if p[1] <= y}     # what is under the grass is not seen
# ---- earth
CLODS = dict(big='''
...l.......l.....
..ukk.uu..kuul...
.uwwkuwwkuwwkuuk.
uwwwkwwkkwwkkwwwk
.kwkkkwwkkkwwkkk.
..kk...kk...k....''', small='''
...l....l..
.uuk.uukuu.
uwwkuwwkwwk
.kwwkkkwkk.
...k...k...''', low='''
..uu..uu..
.uwwkuwwk.
..kk..kk..''')
PIT = dict(big='''
.....wwkkww.......
...wkkkkkkkkwwl...
.wkkkkkkkkkkkkkkw.
wkkkkkkkkkkkkkkkkw
.wkkkkkkkkkkkkkww.
...wwkkkkkkkwww...''', small='''
...wkkkww...
.wkkkkkkkkw.
wkkkkkkkkkkw
.wwkkkkkkww.''', low='''
..wkkw..
.wkkkkw.
..wkww..''')
def clods(kind, x, y, flip=False):
    g = CLODS[kind].split(); px = rows(-(len(g[0]) // 2), 0, CLODS[kind]); px = {(-a, b): c for (a, b), c in px.items()} if flip else px; return move(px, round(x), round(y) - 2)
def pit(kind, x, y): g = PIT[kind].split(); return move(rows(-(len(g[0]) // 2), -(len(g) // 2), PIT[kind]), round(x), round(y))
CRUMB = ('.uu. uuwk .wk.', '.uu uwk wk.', 'uuk .wk', 'uw. .k.')
def crumb(x, y, vx, vy, a, life, floor, drag=(0, 0), big=0):   # a clod that jumps off, turns in the air, lands on floor, hops once, breaks and lies; a: its age in steps
    if not 0 <= a < life: return {}
    g = .55; y_ = y + vy * a + g * a * a; land = (-vy + math.sqrt(max(0, vy * vy + 4 * g * (floor - y)))) / (2 * g); k = a - land
    if k > 0: y_ = floor - max(0, 1.6 * k - .55 * k * k) if k < 3 else floor; x_ = x + vx * land + vx * .45 * min(k, 3.)
    else: x_ = x + vx * a
    s = CRUMB[min(3, (0 if k <= 0 else 2 if a < life - 2 else 3) + (0 if big else 1))]; px = rows(-1, -1, s)
    if int(a) % 2 and k <= 0: px = {(b, -c): l for (c, b), l in px.items()}
    return move(px, round(x_ - drag[0] * a), round(y_ - drag[1] * a))
BREATH = ('.W. yW. .b.', '..WW. .yWWb yWyb. .bb..', '.yWW.. yWWyyb .byybb ..b.b.', '..yy... .yyWyb. y..byyb ..b..b.', '.y..b.. ...yy.b b..b... ...b...', '..y.... .....b. .b.....')
def breath(x, y, a, life=9, rise=1.3, side=1, drag=(0, 0)):    # cold breath out of a grave: a puff that opens, leans over and tears
    if not 0 <= a < life: return {}
    u = a / life; px = rows(-3, -2, BREATH[min(5, int(u * 6))]); px = {(-p[0], p[1]): c for p, c in px.items()} if side < 0 else px
    return move(px, round(x + side * 5 * u * u - drag[0] * a), round(y - rise * a * (1.2 - .5 * u) - drag[1] * a))
FLAKE = ('.Wi. iWip .pk.', '.ii. ipkk .kn.', 'ink. .kkn ..k.', '.nk nk.', 'n. .n')
def flake(x, y, vx, vy, a, life, sway=1.5, ph=0.):     # a flake of burnt skin: it leaves glowing, turns black, curls, goes out
    if not 0 <= a < life: return {}
    u = a / life; px = rows(-1, -1, FLAKE[min(4, int(u * 5))])
    if (int(a) + int(ph * 7)) % 4 > 1: px = {(-p[0], p[1]): c for p, c in px.items()}
    return move(px, round(x + vx * a + sway * math.sin(a * .9 + ph * 6)), round(y + vy * a * (1.15 - .4 * u)))
def litgrass(cells, seed=1, long=3):                   # what shines out of the ground catches the blades round the torn earth: they lean out from it, long and short, joined at their foot
    o = {}; S = set(cells); low = {}; high = {}
    for x, y in S: low[x] = max(low.get(x, -99), y)
    for x in range(min(low) - 2, max(low) + 3):
        near = [low[i] for i in (x - 2, x - 1, x, x + 1, x + 2) if i in low]
        if not near: continue
        y = min(near) if x not in low else low[x]; n = 1 + int(h01(seed, x // 2) * long) - (x not in low)
        for j in range(1, n + 1): o[x + (1 if j == n and n > 1 and h01(seed, x // 2, 2) > .5 else 0), y + j] = 'l'
    return o
def rimmed(px, c='b'):                                 # a far body: only the light on its upper left edge tells it from the black
    return {(x, y): c if l != 'k' and (px.get((x - 1, y)) in (None, 'k') and (x * 2 + y) % 7 < 5 or px.get((x, y - 1)) == 'k' and px.get((x, y - 2)) is None) else l for (x, y), l in px.items()}
def underlit(px, y0, n=3):                             # light from the grave on the lowest rows of a body: each letter one step up
    up = {'n': 'b', 'b': 'y', 'y': 'W'}; return {(x, y): up.get(c, c) if y > y0 - n + (x % 3 == 0) else c for (x, y), c in px.items()}
def furrow(fr, t, tracks, seed=3):                      # what waded through the grass tears it open: long wounds behind it that stay where they are, grown over at their end; tracks (x, y, half as wide, how long) from where it stands
    o = {}; vx, vy = SPEED[fr.dir]
    for n, (x, y, w, long) in enumerate(tracks):
        for k in range(long):
            gx, gy = (x - math.copysign(k, vx), y) if vx else (x, y - math.copysign(k, vy)); K = round(vx * t if vx else vy * t); at_ = (round((gx if vx else gy)) + K) % (128 if vx else 144)
            r = h01(seed, n, at_ // 3); W = w * (1 - (k / long) ** 2) + (r - .5) * (3.2 if vy else 1.8); bent = round(1.4 * math.sin(2 * math.pi * at_ * 6 / (128 if vx else 144) + n))
            if k > 7 and h01(seed, n, at_ // 2, 9) < .3: W = 0 if k < long * .6 else -1
            for j in range(-math.floor(W), math.floor(W) + 1):
                e = abs(j) >= math.floor(W); c = ('u' if r > .55 else 'w') if e and (j < 0 or r > .8) else 'w' if e or h01(seed, n, at_ // 2, j) > .72 else 'k'
                if k > long * .35 and h01(seed, n, at_ // 2, j, 1) < (k / long - .35) * 1.5: continue
                o[(round(gx), round(gy) + j) if vx else (round(gx) + j + bent, round(gy))] = c
    return o
def drape(top, low, tones, x0, x1, trim='p'):           # cloth that runs along x between two curves (x, y): tones from above to below, its lower edge in trim
    from parts_a import curve
    o = {}
    for x in range(x0, x1 + 1):
        a, b = round(curve(top, x)), round(curve(low, x))
        for y in range(a, b + 1): o[x, y] = trim if y == b else 'b' if y == a else pick(tones, (y - a) / max(1, b - a))
    return o
# ---- fire that eats what bears him
def burnt(px, key, f, seed=0, keep=2.6):               # the fire runs along key (a px -> how far along) and stands at f: before it all is fresh, on it embers, behind it black, then nothing
    o = {}
    for (x, y), c in px.items():
        d = f - key(x, y) + (h01(seed, x // 2, y // 2) - .5) * 3.2
        if d > keep + 1.8: continue
        o[x, y] = c if d < -3 or c == 'k' and d < 1 else {'y': 'b', 'W': 'y', 'b': 'n'}.get(c, 'k') if d < -1.2 else ('p' if c != 'k' else 'k') if d < 0 else ('W' if h01(seed, x, y) > .8 else 'i') if d < 1.3 else 'p' if d < 2.1 and (x + y) % 2 else 'n' if (x * 3 + y) % 4 == 0 else 'k'
    return o
def charred(px): return {p: {'W': 'b', 'y': 'n', 'b': 'n' if (p[0] + p[1]) % 5 == 0 else 'k', 'n': 'k'}.get(c, c) for p, c in px.items()}
RIFT = dict(front=((-4, 0), (-3, 1), (-2, 1), (-1, 2), (-1, 3), (0, 4), (1, 4), (2, 5), (0, 5), (3, 2), (2, 3), (4, 1)), back=((1, -1), (0, 0), (0, 1), (-1, 2), (0, 3), (1, 4), (0, 5), (-3, 1), (-2, 2), (3, 2), (2, 3), (4, 1)), side=((-3, 1), (-2, 2), (-1, 2), (0, 3), (0, 4), (1, 5), (-2, 4), (-1, 5), (2, 2)))
def husk(kind, x, y, gy, nod=0, flip=False, heat=1., tones='bnnkkk'):   # one burnt black: head and trunk each one smooth mass, the eyes are holes into the fire; -> px, the ink of its outline
    g = [p for p, c in bust(kind, 0, 0, NEAR, nod, flip).items()]; S = set(g); inn = {p for p in g if all((p[0] + i, p[1] + j) in S for i, j in STEP)}
    head_ = {p for p in inn if p[1] < -1 + nod}; o = {**shaded(inn - head_, tones), **shaded(head_, 'b' + tones)}
    if kind != 'back':
        for a, b in (((-2, -4), (1, -4)) if kind == 'front' else ((2, -5),)): a = -a if flip else a; o[a, b + nod] = 'i' if heat > .5 else 'p'; o[a, b + nod + 1] = 'p' if heat > .5 else 'k'
    for p in head_:
        if (p[0], p[1] + 1) not in head_ and p[1] > -4: o[p] = 'k'
    rift = {(-a if flip else a, b + nod + 1) for a, b in RIFT[kind]} & inn; o.update({p: 'k' for p in rift})
    X, Y = round(x), round(y); return sunk(move(ringed(o), X, Y), gy), {(a + X, b + Y) for a, b in grow_(o) | rift}
def grow_(px): return {(x + i, y + j) for x, y in px for i, j in STEP} - set(px)
def cracks(px, seams, heat, t, seed=0):                # the seams between black bodies glow in long joined lines, hottest in the depth: seams are the px of their outlines that others lie against
    o = dict(px)
    for x, y in seams:
        if px.get((x, y)) != 'k' or any((x + i, y + j) not in px for i, j in ((2, 0), (-2, 0), (0, 2), (0, -2))): continue
        h = heat(x, y) + .2 * math.sin(2 * math.pi * (t / 12 + y / 14)) + (h01(seed, x // 5, y // 4) - .5) * .5
        if h > .28: o[x, y] = 'W' if h > 1.15 and y % 3 else 'i' if h > .62 else 'p'
        if h > .8:                                     # where it is hot the bodies on both sides of it take the light
            for i, j in ((0, -1), (-1, 0), (0, 1)) if h > 1. else ((0, -1),):
                if o.get((x + i, y + j)) in ('n', 'k') and (x + i, y + j) not in seams: o[x + i, y + j] = 'p'
    return o
def smoulder(px, t, seed=0, much=.5):                  # an ember runs along the lowest edge of cloth, slow, in stretches, never all of it
    low = {}; o = dict(px)
    for (x, y), c in px.items():
        if c != 'k' and (x, y + 1) in px and px[x, y + 1] == 'k' and (x, y + 2) not in px: low[x] = y
    for x, y in low.items():
        h = .5 + .5 * math.sin(2 * math.pi * (t / 24 + x / 13 + h01(seed) )) + .25 * math.sin(2 * math.pi * (t / 8 - x / 5)); o[x, y] = 'W' if h > 1.12 else 'i' if h > 1 - much * .6 else 'p'
        if h > .75 and px.get((x, y - 1)) in ('n', 'k', 'b'): o[x, y - 1] = 'p'
    return o
WISP = ('kk kn nk .k', '.kk .kn kn. pk.', 'kk.. .kk. .kn. ..pk ...n', '.k.. ..k. .p.. ..n.', 'n. .. .n')
def wisp(x, y, a, life=9, fall=1.2, side=1, drag=(0, 0)):   # his own smoke: it runs down from his hem, thins and spreads
    if not 0 <= a < life: return {}
    px = rows(-1, 0, WISP[min(4, int(a / life * 5))]); px = {(-p[0], p[1]): c for p, c in px.items()} if side < 0 else px
    return move(px, round(x + side * 1.5 * math.sin(a * .7) - drag[0] * a), round(y + fall * a - drag[1] * a))
def ashway(fr, t, tracks, seed=5):                     # what he leaves: black ash that lies where they stood, embers in it that go out
    o = {}; vx, vy = SPEED[fr.dir]
    for p, c in furrow(fr, t, tracks, seed).items():
        far = (p[0] if vx else p[1]) * (-1 if (vx or vy) > 0 else 1); r = h01(seed, (p[0] + round(vx * t)) % 128 if vx else p[0], (p[1] + round(vy * t)) % 144 if vy else p[1]); o[p] = 'n' if c == 'u' else 'k' if c == 'w' else ('i' if r > .93 and far < 20 else 'p' if r > .84 and far < 26 else 'k')
    return o
def dark(side, top, low, y0=0):                         # the black under him that parts him from those who carry him; from the side only under his feet and his cape
    return {(x, y): 'k' for y in range(top + y0, low) for x in range(*((-9 - (y - top) // 2, 9 + (y - top) // 2) if not side else (-9 - (y - top) // 2, 6 + max(0, y - top - 4) // 2)))}
