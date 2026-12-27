# kindle_load.py: the six loads of the Kindled Palm, the buster's sizes: across its way a body is at most ACROSS[stage] px, tongues and all; what is
# long trails behind. held (way None): the tongues stand up; way 0..1: the more it flies the more they lie back along the way (ahead is +x)
from kindle_fire import *
ACROSS = (9, 13, 16, 19, 22, 26)
def tongue(px, a, r, l, w, way, t, j=0, side=1, heat=.9, out=.35, **k):     # one tongue off a core of radius r at angle a: out of it first, then where the wind takes it
    u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); dx, dy = lerp(-.12, -1, way), lerp(-1, -.06 + v * .12, way); l *= 1 + .14 * math.sin(t * .8 + j * 2.3); c = math.sin(t * .6 + j * 1.9) * .9
    q = lambda k: (u * r + u * l * out * min(1, k * 2) + dx * l * max(0, k - .12) - dy * c * k, v * r + v * l * out * min(1, k * 2) * (1 - way * .5) + dy * l * max(0, k - .12) + dx * c * k)
    return lick(px, [(u * r * .5, v * r * .5), q(.25), q(.6), q(1)], w, side, heat, **{**dict(fat=.3, root=.9, along=.75), **k})
def laid(P, way): return [(lerp(x, y, way), lerp(y, -x, way)) for x, y in P]                    # a drawing that stands on its root, laid down along the way: its foot becomes its head
def one(t, way=0):                                    # 1: one flame standing on its foot, broad below, its tip turned away from him; a low tongue on either side of it
    px = {}; b = lambda p, a, ph: laid(sway(p, t, a, ph), way); e = way * 5
    lick(px, b([(1, 6), (4.6, 3), (4.6, -1 - e), (6.4, -4 - e * 1.5)], .5, 1), 3.8, -1, .74)
    lick(px, b([(0, 6.6), (-.6, 2), (0, -3 - e * .7), (2.4, -7 - e * 1.6), (2, -10.4 - e * 2.2)], .7, 0), 7.2, -1, 1.08, .22, .8, along=.95, cold=.8)
    lick(px, b([(-1.4, 6), (-4, 3), (-2.6, -.6 - e), (-3.6, -3 - e)], .4, 3), 3.6, 1, .6, seam='r'); return px
def two(t, way=0):                                    # 2: crossed at the root, one deep red, one bright: they lean apart and lash, in flight a swallow's tail
    px = {}; e = way * 7; s = lambda p, a, ph: laid(sway(p, t, a, ph), way)
    lick(px, s([(-6, 2), (-8.4, -2), (-7.4, -6 - e * .5)], .5, 1), 2.6, 1, .5, seam=None, tones='orrw')
    lick(px, s([(4, 7), (0, 4), (-4.8, 0), (-4, -5 - e * .7), (-7.4 + way, -8 - e * 1.5)], .7, 0), 5.4, 1, 1.0, .34, .3, along=.55, tones='sorr', cold=.8)
    lick(px, s([(-4, 7), (0, 4), (4.6, -.6), (3.6, -6 - e * .7), (7 - way, -10 - e * 1.5)], .7, 2), 5.4, -1, 1.25, .3, .3, along=.85, cold=.7); return px
def three(t, way=0):                                # 3: three flames wrung into one spearhead: the point ahead, three barbs behind (held they stand up), dark cuts where one turns over the next
    px = {}; L = 1 + way * .5; up = (1 - way) * .12
    s = lambda p, ph=0: spun([(x + max(0, -x - 3) * up * .45 + (math.sin(t * .8 + ph) * .7 if x < -5 else 0), y - max(0, -x - 3) * up + (math.sin(t * .7 + ph) * .9 if x < -5 else 0)) for x, y in p], lerp(-16, 0, way))
    lick(px, s([(3, 2), (-3, 2), (-9 * L, 1), (-13 * L, 2)], 4), 5.6, 1, .8, .3, .8, along=.8, tones='sorr')
    lick(px, s([(6, 1), (0, 5), (-4 * L, 7.2), (-7.4 * L, 6.4)], 0), 5, 1, .7, .35, .4, along=.7); lick(px, s([(6, -1), (0, -5), (lerp(-5, -10, way), -7.4), (lerp(-11, -28, way), lerp(-6.4, -4.4, way))], 2), 5.4, -1, .8, .35, .4, along=.7)
    lick(px, s([(-5, 5), (0, 3.4), (5, 1.4), (12, 0)]), 6, 1, .3 + way * .15, .4, .4, along=-.4, cold=.45); lick(px, s([(-7, -4), (-1, -3.4), (5, -2), (11, -.4)]), 5.4, -1, .46 + way * .16, .45, .4, along=-.42, cold=.7, seam='k')
    lick(px, s([(-5, .6), (0, .8), (5, -.4), (10, -.2)]), 3, 1, .56 + way * .2, .5, .5, along=-.4, cold=.4, seam='w'); return px
# 4: pressed till it goes dark: one torn mass, its nose ahead (held: ahead and down), wide behind. each tongue: its way from the nose back, width, hot side; the tears are open behind
DARK = (([(5, -3), (-1, -7.4), (-9, -7), (-13, -10.6)], 7, -1), ([(6, 3), (2, 7), (-5, 7.6), (-9, 11.4)], 6.4, 1), ([(9, 1), (2, -3), (-8, -2.4), (-17, -5.6)], 9, -1), ([(10, 1), (3, 3), (-9, 4), (-24, 1)], 8.4, 1))
TEARS = (([(0, -.6), (-6, .8), (-13, .6), (-21, -2.6)], 3.4), ([(-6, -5.4), (-10, -5), (-16, -7.6)], 2.6))
STOOD = ([(5, 8), (10.6, 4), (8, -1), (11.6, -6.4)], [(-2, 9), (-9, 6.4), (-8, 1), (-12.4, -2.6)], [(3, 9), (5, 2), (0, -5), (4.4, -15.4)], [(0, 9), (-5.4, 3), (-2.6, -3), (-8, -10.6)]), ([(1, 3), (-.4, -3), (-1.6, -8), (-2, -13)], [(7.4, 4), (5.6, -1), (6.6, -5), (8, -10)])      # the same as it stands before his palms, and its tears
_ink = ink
def ink(px): q = _ink({p: c for p, c in px.items() if c != '.'}); [q.pop(p, None) for p, c in px.items() if c == '.']; return q     # '.' is a tear: the grass is seen through it and no line runs round it
def four(t, way=0):                                   # 4: the only dark one: wine and red, no ink in it, bright on nothing but the thin rim of its nose
    px = {}; beat = t // 3; mix_ = lambda P, H: [(lerp(p[0], q[0], way), lerp(p[1], q[1], way)) for p, q in zip(H, P)]
    s = lambda P, ph: [(x + math.sin(t * .6 + ph - i) * i * lerp(.8, .4, way), y + math.sin(t * .7 + ph - i) * i * .4) for i, (x, y) in enumerate(P)]
    for j, (P, w, side) in enumerate(DARK): lick(px, s(mix_(P, STOOD[0][j]), j * 1.9), w, side if way > .5 else (1, 1, 1, 1)[j], (.5, .62, .8, .74)[j], .34, .8, seam='w', tones='rrrw', cold=.62, along=.42, bow=1.05)
    k = t % 12; a, b = lerp(-4 + (t // 12 % 2) * 7, -13 - k * .9, way), lerp(-12 - k * .9, -4 + (t // 12 % 2) * 7, way); lick(px, [(a, b), (a + 1, b - 2), (a, b - 4 + k * .2)], 3 - k * .16, 1, .4, seam=None, tones='rrrw') if k < 9 else None      # what tears off it behind
    a, b = spun([(1, 0)], (1 - way) * 24)[0]; nose = lambda x, y: x * a + y * b
    rim = [(x, y) for x, y in px if nose(x, y) > lerp(5, 1, way) and (round(x + a * 1.3), round(y + b * 1.3)) not in px]
    for q in rim: px[q] = 'o'
    for q in sorted(rim, key=lambda q: -nose(*q))[:2]: px[q] = 'W'; px[round(q[0] - a * 1.4), round(q[1] - b * 1.4)] = 'o'
    for j, (P, w) in enumerate(TEARS):
        S = spine(s(mix_(P if len(P) > 3 else [P[0], *P], STOOD[1][j]), j * 1.9 + 3.8), 8)
        for x, y in px:
            i = min(range(len(S)), key=lambda i: math.dist(S[i], (x, y)))
            if math.dist(S[i], (x, y)) < w * .5 * (.4 + .6 * i / (len(S) - 1)) + (noise2(i, j, beat % 3) - .5) * .7: px[x, y] = '.'
    return px
MOUTHS = ((-68, 12, 2.6), (150, 10, 3.4), (48, 7, 4.6))
CROWN = ((-172, 9, 4), (-140, 6, 5), (-112, 12, 5.4), (-80, 7, 5.4), (-48, 10, 5), (-18, 5, 4.4), (14, 8, 4.4), (48, 4, 4.4), (84, 7, 4), (120, 4, 5), (152, 8, 4))
MANE = ((176, 25, 5.4), (146, 15, 5), (-150, 21, 5.4), (112, 20, 5), (-114, 13, 5), (76, 8, 4.4), (-76, 17, 5), (40, 4, 4), (-40, 5, 4), (4, 3, 4))
def five(t, way=0, k=1):                              # 5: it fits between no two hands: the white skin torn open in three mouths, a crown of tongues none like the next, in flight a mane
    px = {}; R = 7.4
    for j, (a, l, w) in enumerate(MANE if way > .4 else CROWN):
        u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); l *= (1 if way > .4 else .8) + .14 * math.sin(t * .8 + j * 2.3)
        if way > .4: P = [(u * R * .5, v * R * .5), (u * R * .9 - l * .05, v * (R + 1.4)), (u * R * .8 - l * .45, v * (R + 3) - math.sin(t * .6 + j) * .5), (u * R * .7 - l, v * (R + 4.4) * (1.05 if abs(v) > .5 else 1.6) + math.sin(t * .6 + j * 2))] if abs(a) > 50 else [(u * R * .6, v * R * .6), (u * R, v * R), (u * (R + l), v * (R + l))]
        else: P = [(u * R * .6, v * R * .6), (u * R, v * R), (u * (R + l * .6) - v * 1.6, v * (R + l * .6) + u * 1.6), (u * (R + l) + v, v * (R + l) - u - l * .25)]
        lick(px, P, w, 1 if a > 0 or way <= .4 else -1, .86, .3, .9, along=.62, bow=1 if way > .4 else .9, seam='k' if way > .4 else 'w')
    for x in range(-9, 10):
        for y in range(-9, 10):
            d = math.hypot(x, y); n = soft(x + 20, y + t * .5 + 30, 4) - .5; th = math.degrees(math.atan2(y, x))
            if d > R + n * 1.4: continue
            v = math.hypot(x + 1.4 - way * 3, y + 1.6) / R + n * .6; px[x, y] = 'W' if v < .68 else 's' if v < .96 else 'o' if v < 1.25 else 'r'
            for a, w, r in MOUTHS:
                o = abs((th - a * (1 + way * .4) + 180) % 360 - 180) * d / 57; h = (d - r) * w / 24 + (noise2(round(d), 3, w) - .5) * 1.4
                if d > r and o < h: px[x, y] = 'k' if o < h - 1 else 'r'
    return px
def chip(t, way=0): px = spark(t); (lick(px, [(-2, 0), (-6, 1 - t % 3), (-10, t % 2)], 3, 1, .6, .3, 1, seam=None) if way else None); return px
HELD = (chip, one, two, three, four, five)
@functools.lru_cache(maxsize=4000)
def _load(stage, t, way): return HELD[stage](t, way)
def load(stage, t, way=0): return dict(_load(stage, t % 90, round(way * 4) / 4))
def fly(stage, t): return load(stage, t, 1)
BODIES = tuple((lambda t, s=s: load(s, t)) for s in range(6))
def turned(px, deg):                                   # a drawing turned about its middle, by px: only for the frames between two ways
    a = math.radians(deg); u, v = math.cos(a), math.sin(a); R = round(max((math.hypot(x, y) for x, y in px), default=0)) + 1
    return {(x, y): c for x in range(-R, R + 1) for y in range(-R, R + 1) if (c := px.get((round(x * u + y * v), round(y * u - x * v))))}
def scaled(px, k, kx=None): kx = kx or k; xs = [x for x, _ in px]; ys = [y for _, y in px]; return {(x, y): c for x in range(math.floor(min(xs) * kx), math.ceil(max(xs) * kx) + 1) for y in range(math.floor(min(ys) * k), math.ceil(max(ys) * k) + 1) if (c := px.get((round(x / kx), round(y / k))))}
HOT = dict(r='o', o='s', s='W', w='r', W='W', n='k', b='n', k='k', u='o')
def born(stage, k, t, way=0):                         # k 0 to 3: the old one shuts, white; the new one bursts out of it too wide, then too tall, then is itself
    if stage == 1: z = (.5, .8, 1.1, 1)[k]; q = move(scaled(load(1, t, way), z), 0, 6 * (1 - z)); return {p: HOT.get(c, c) for p, c in q.items()} if k < 2 else q      # the first flame grows up from the palm, never lies across it
    hot = lambda q, n=1: {p: HOT.get(c, c) for p, c in (hot(q, n - 1) if n > 1 else q).items()}
    if stage == 4 and k: return hot(scaled(load(3, t, way), .8, 1.1), 2) if k == 1 else scaled(load(4, t, way), 1.12, .94) if k == 2 else load(4, t, way)
    return hot(scaled(load(max(0, stage - 1), t, way), .72), 2) if k == 0 else hot(scaled(load(stage, t, way), .74, 1.16), 2) if k == 1 else hot(scaled(load(stage, t, way), 1.16, .92)) if k == 2 else load(stage, t, way)
