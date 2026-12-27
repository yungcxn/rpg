# kindle_load.py: the six loads of the Kindled Palm, the buster's sizes: across its way a body is at most ACROSS[stage] px, tongues and all; what is
# long trails behind. held (way None): the tongues stand up; way 0..1: the more it flies the more they lie back along the way (ahead is +x)
from kindle_fire import *
ACROSS = (9, 13, 16, 19, 22, 26)
def tongue(px, a, r, l, w, way, t, j=0, side=1, heat=.9, out=.35, **k):     # one tongue off a core of radius r at angle a: out of it first, then where the wind takes it
    u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); dx, dy = lerp(-.12, -1, way), lerp(-1, -.06 + v * .12, way); l *= 1 + .14 * math.sin(t * .8 + j * 2.3); c = math.sin(t * .6 + j * 1.9) * .9
    q = lambda k: (u * r + u * l * out * min(1, k * 2) + dx * l * max(0, k - .12) - dy * c * k, v * r + v * l * out * min(1, k * 2) * (1 - way * .5) + dy * l * max(0, k - .12) + dx * c * k)
    return lick(px, [(u * r * .5, v * r * .5), q(.25), q(.6), q(1)], w, side, heat, **{**dict(fat=.3, root=.9, along=.75), **k})
def laid(P, way): return [(lerp(x, y, way), lerp(y, -x, way)) for x, y in P]                    # a drawing that stands on its root, laid down along the way: its foot becomes its head
def one(t, way=0):                                    # 1: one hooked flame, a barb at its back
    px = {}; b = lambda p, a, ph: laid(sway(p, t, a, ph), way); e = way * 4
    lick(px, b([(-1, 5), (-4.4, 2), (-4.6, -2 - e)], .5, 3), 3.4, 1, .62); lick(px, b([(1, 5), (4.4, 1), (3.4, -3 - e), (5, -5 - e * 1.6)], .6, 1), 3.6, -1, .72)
    lick(px, b([(0, 5.4), (-1, 1), (1.4, -4 - e * .7), (-1, -7 - e * 1.6), (-4.4, -7.6 - e * 2)], .8, 0), 6.6, 1, 1.12, .24, along=.85, cold=.7); return px
def two(t, way=0):                                    # 2: crossed at the root, one deep red, one bright: they lean apart and lash, in flight a swallow's tail
    px = {}; e = way * 7; s = lambda p, a, ph: laid(sway(p, t, a, ph), way)
    lick(px, s([(-6, 2), (-8.4, -2), (-7.4, -6 - e * .5)], .5, 1), 2.6, 1, .5, seam=None, tones='orrw')
    lick(px, s([(4, 7), (0, 4), (-4.8, 0), (-4, -5 - e * .7), (-7.4 + way, -8 - e * 1.5)], .7, 0), 5.4, 1, 1.0, .34, .3, along=.55, tones='sorr', cold=.8)
    lick(px, s([(-4, 7), (0, 4), (4.6, -.6), (3.6, -6 - e * .7), (7 - way, -10 - e * 1.5)], .7, 2), 5.4, -1, 1.25, .3, .3, along=.85, cold=.7); return px
def three_a(t, way=0):                                # 3: three flames wrung into one spearhead: the point ahead, three barbs behind (held they stand up), dark cuts where one turns over the next
    px = {}; L = 1 + way * .5; up = (1 - way) * .12
    s = lambda p, ph=0: spun([(x + max(0, -x - 3) * up * .45 + (math.sin(t * .8 + ph) * .7 if x < -5 else 0), y - max(0, -x - 3) * up + (math.sin(t * .7 + ph) * .9 if x < -5 else 0)) for x, y in p], lerp(-16, 0, way))
    lick(px, s([(3, 2), (-3, 2), (-9 * L, 1), (-15 * L, 2.6)], 4), 5.6, 1, .8, .3, .8, along=.8, tones='sorr')
    lick(px, s([(6, 1), (0, 5), (-5 * L, 7.4), (-10 * L, 7)], 0), 5, 1, .7, .35, .4, along=.7); lick(px, s([(6, -1), (0, -5), (-5 * L, -7.4), (-11 * L, -6.4)], 2), 5, -1, .8, .35, .4, along=.7)
    lick(px, s([(-5, 5), (0, 3.4), (5, 1.4), (12, 0)]), 6, 1, .3 + way * .15, .4, .4, along=-.4, cold=.45); lick(px, s([(-7, -4), (-1, -3.4), (5, -2), (11, -.4)]), 5.4, -1, .46 + way * .16, .45, .4, along=-.42, cold=.7, seam='k')
    lick(px, s([(-5, .6), (0, .8), (5, -.4), (10, -.2)]), 3, 1, .56 + way * .2, .5, .5, along=-.4, cold=.4, seam='w'); return px
def three_b(t, way=0):                                # 3: one flame bitten open: a torn hook round a black bite, jagged inside
    px = {}; a = lerp(0, 0, way); g = lambda q, r: (math.cos(math.radians(q)) * r, math.sin(math.radians(q)) * r)
    for j, (q, l) in enumerate(((118, 6), (160, 9), (200, 11), (238, 9), (275, 6))): tongue(px, q, 6.4, l * (1 + way * .6), 4.4, way, t, j, -1, .72, out=.2)
    lick(px, [g(58, 6), g(100, 7), g(150, 7), g(200, 7), g(250, 7.2), g(295, 7), g(335, 8)], 8, 1, 1.05, .5, .3, along=.05, cold=.8)
    for q in (120, 178, 232): lick(px, [g(q, 6), g(q + 12, 3.4), g(q + 30, .6)], 3.4, 1, 1.1, .2, 1, along=.4, seam='k')
    return px
def three_c(t, way=0):                                # 3: three flames thrown forward from one root, three claws of one paw, the middle one longest
    px = {}; e = 1 + way * .6
    for j, (y, l, h) in enumerate(((-6, 9, .9), (6, 8, .74), (0, 14, 1.15))): d = math.sin(t * .7 + j * 2) * .8; lick(px, spun([(-4, y * .5), (1, y * 1.15), (l * .55, y * 1.2), (l, y * .45)], lerp(-50, 0, way)), 6, -1 if y < 0 else 1, h, .4, .6, along=.2, cold=.7); lick(px, spun([(-2, y * .5), (-6 * e, y * .8 + d), (-12 * e, y * .6 - d)], lerp(-50, 0, way)), 4.4, 1, .7, .2, 1, along=.6)
    return px
THREE = [three_a]
def three(t, way=0): return THREE[0](t, way)
PLATES = (((-8.4, -1.4), (-6, -6.6), (-.6, -8), (1, -4), (-2, -1), (-6, 1)), ((3, -7), (7.4, -4.4), (8.6, 0), (4.4, .6), (2.4, -3)), ((1, 1.6), (4.4, 3), (8, 2.6), (5.4, 6.6), (.4, 7.6), (-2, 4.4)), ((-7.6, 3.2), (-3.4, 1.6), (-3.6, 6.4), (-6, 6)))
def four(t, way=0):                                   # 4: pressed till it goes dark: four uneven black plates, a white fork of heat drives them apart, fire out of every gap, one plate already loose
    px = {}; e = 1 + way * 1.5
    for j, (a, l, w, h) in enumerate(((-168, 8, 4.4, .7), (-126, 11, 5.4, 1.02), (-90, 6, 4.6, .85), (-46, 9, 4.6, .8), (-20, 5, 3.6, .7), (172, 9, 5, .85), (140, 6, 4, .7), (78, 4, 3.6, .75))): tongue(px, a, 6.6, l * (e if abs(a) > 60 else 1), w, way, t, j, 1 if j % 2 else -1, h, out=.24 if way else .3)
    beat = (t // 3) % 4
    px.update({(x, y): 'W' if (d := math.hypot(x, y * 1.1) + (soft(x + 19, y + 7, 4) - .5) * 3) < 4.8 + (beat == 0) else 's' if d < 7 else 'o' for x in range(-9, 10) for y in range(-8, 9) if math.hypot(x, y * 1.1) < 7.8})
    for j, P in enumerate(PLATES):
        cx, cy = sum(x for x, _ in P) / len(P), sum(y for _, y in P) / len(P); o = .25 * (beat == 0) + .1; P = [(x + cx * o * .4, y + cy * o * .4) for x, y in P]; n = len(P); m = (cx + .6, cy + .8); h = n // 2 + 1
        slab(px, (P[:h] + [m], 'n'), (P[h - 1:] + [P[0], m], 'k')); X, Y = P[1]; px[round(X + .8), round(Y + 1.4)] = 'b'; px[round(X + 1.8), round(Y + 1)] = 'b'
    x, y = laid([(-7, -11 + math.sin(t * .5))], 0)[0] if not way else (-15 - way * 3, -4 + math.sin(t * .5) * 1.4); slab(px, ([(x + a, y + b) for a, b in spun(((-2.6, 0), (0, -2), (2.4, .4), (.4, 2)), t * 13)], 'n')); return px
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
def scaled(px, k, kx=None): kx = kx or k; xs = [x for x, _ in px]; ys = [y for _, y in px]; return {(x, y): c for x in range(math.floor(min(xs) * kx), math.ceil(max(xs) * kx) + 1) for y in range(math.floor(min(ys) * k), math.ceil(max(ys) * k) + 1) if (c := px.get((round(x / kx), round(y / k))))}
HOT = dict(r='o', o='s', s='W', w='r', W='W', n='k', b='n', k='k', u='o')
def born(stage, k, t, way=0):                         # k 0 to 3: the old one shuts, white; the new one bursts out of it too wide, then too tall, then is itself
    hot = lambda q, n=1: {p: HOT.get(c, c) for p, c in (hot(q, n - 1) if n > 1 else q).items()}
    if stage == 4 and k: return hot(scaled(load(3, t, way), .8, 1.1), 2) if k == 1 else scaled(load(4, t, way), 1.12, .94) if k == 2 else load(4, t, way)
    return hot(scaled(load(max(0, stage - 1), t, way), .72), 2) if k == 0 else hot(scaled(load(stage, t, way), .74, 1.16), 2) if k == 1 else hot(scaled(load(stage, t, way), 1.16, .92)) if k == 2 else load(stage, t, way)
