# kindle_art.py: what the three heavies leave in the world: the sky's rain (a), the wheel off the heel (b), what walks under the turf and stands up (c)
from kindle_man import *
LUMPS = (((-2.6, .4), (-1, -2.6), (2.2, -2), (2.6, 1), (.4, 3)), ((-2, -1.6), (1, -3), (3, -.4), (1.4, 2.6), (-1.6, 2)), ((-3, -.4), (-.4, -2), (2.4, -1.4), (1.6, 1.4), (-1, 2.4)))
def piece(t, kind=0, size=1, ang=0):                 # a: a broken piece of the ball: an angular lump, white hot ahead (down), its fire torn off behind it in two uneven rags, a crumb come loose
    px = {}; z = (.8, 1.1, 1.5)[size - 1]; T = lambda P: spun([(x * z, y * z) for x, y in P], ang); L = LUMPS[kind % 3]; g = 1 if kind % 2 else -1; w = math.sin(t * .8 + kind) * .8
    lick(px, T([(-g, 0), (-g * 2.6, -3), (-g * 1.4 + w * .5, -6 - kind % 3)]), 3.4 * z, g, .5, .2, .9, along=.4, bow=1.1); lick(px, T([(g * .4, 0), (g * 1.4, -4), (g * .2 + w, -8 - 2 * (kind % 2)), (g * 2.6 + w, -11 - kind % 3)]), 4.4 * z, -g, .78, .16, .9, along=.7, bow=1.05)
    q = {}; slab(q, (T(list(L)), 'o'), (T([L[0], L[2], L[3], L[4]]), 's'), (T([(L[0][0] * .5, .6), (L[3][0] * .8, L[3][1] * .4), (L[4][0] * .8, L[4][1])]), 'W')); px.update({p: c for p, c in q.items() if c != 'k'}); x, y = T([(g * 3 + w, -9 - 3 * ((t // 2 + kind) % 3))])[0]; px.update({(round(x), round(y)): 'o', (round(x) + 1, round(y)): 'r', (round(x), round(y) + 1): 'r'}); return px
def falling(t, size=1, level=2, kind=0): return piece(t, kind + size, size)
def shower(t, n=7, R=30, level=2):                   # a: the ball comes apart over him: single broken pieces, three sizes, go out, hang, and drop, each at its own time. t 0 to 9
    px = {}
    for j in range(n):
        o = (j / (n - 1) - .5) * 2 + (noise2(j, 3, n) - .5) * .16; z = noise2(j, 6, n + 2); q = min(1.3, max(.1, (t + 1.5) / 7 + (noise2(j, 8, n) - .5) * .5)); h = 9 + 15 * z
        at = lambda k: (o * R * (1 - (1 - min(1, k)) ** 2), -h * math.sin(min(1.2, k) * math.pi * .8) + 26 * max(0, k - .25) ** 2)
        x, y = at(q); u, v = at(q - .12); px.update(ink(move(piece(round(t * 2), j, 1 + (j * 2 + 1) % 3, math.degrees(math.atan2(y - v, x - u)) - 90), x, y)))
    if t < 4: px.update(wedges(15 - t * 2, 6, t, -90, 3, hollow=max(0, t - 1) * .2, w=.5))
    return px
def wake(t, level=2):                                # a: what stays under him as he goes up: the fire the ball lost on its way, broken in three, not a coil, not a sail
    px = {}
    for j, (x, y) in enumerate(((-21, -4), (-23, -27), (-13, -46))[:level]): px.update(ink(move(falling(t + j * 3, 1 + j % 2, kind=j), x, y)))
    return px
def stands(h, t, k=1, seed=0, lips=True, tear=0):    # c: fire that comes up from below, rooted wide in the broken turf, no two tongues of one height, no hole in its middle
    px = {}; s = -1 if seed % 2 else 1; H = h * k; w = 5 + h * .1; m = lambda p, a, ph: sway([(x * s, y) for x, y in p], t, a, ph + seed)
    lick(px, m([(-4, 2), (-7, -H * .14), (-5, -H * .28), (-8, -H * .44)], .9, 1), w * .8, s, .8, .3, .9, along=.7)
    lick(px, m([(4, 2), (8, -H * .16), (6, -H * .36), (9, -H * .52), (8, -H * .66)], .9, 2), w * .85, -s, .84, .3, .9, along=.7)
    if tear < .6: lick(px, m([(0, 2), (-3.4, -H * .2), (2.4, -H * .44), (-2, -H * .68), (3, -H * .86), (2, -H)], 1.2, 0), w * 1.5, s, 1.16, .2, .8, along=.95, cold=.72)
    lick(px, m([(4, 2), (1, -H * .1), (4.6, -H * .26), (2, -H * .42)], .8, 4), w * .6, -s, .7, .35, .8, along=.4); lick(px, m([(-5, 2), (-4, -H * .08), (-6, -H * .2)], .6, 5), w * .5, s, .6, .4, .9, along=.4)
    if tear: px = {p: c for p, c in px.items() if soft(p[0] + 30, p[1] + t, 5) > tear * (.3 - p[1] / h)}
    px = {p: c for p, c in px.items() if p[1] <= 1}
    if lips and k > .2:
        for g, z in ((-1, 1), (1, .8)): slab(px, ([(g * 3, 4), (g * 4, 0), (g * 8 * z, -1 - h * .04 * z), (g * 10, 1), (g * 8, 4)], 'w'), ([(g * 5 * z, 0), (g * 8 * z, -3 - h * .05 * z), (g * 13 * z, 0), (g * 12 * z, 3), (g * 9 * z, 0)], 'g'))
    return px
def under(t, x0=4, x1=40, level=2):                  # c: the ball on its way beneath: behind it a torn black seam that still glows, over it the turf stands up in three plates, each higher, the heat between them
    px = {}; b = 0
    for x in range(x0, round(x1 - 15)):
        q = (x - x0) / (x1 - x0); b += (noise2(x // 3, 2, 6) - .5) * 1.4; b = max(-2, min(2, b)); w = 1 + round(noise2(x // 4, 7, 1) * 2)
        for y in range(w + 1): px[x, round(b) + y] = 'k' if y in (0, w) or q < .2 else ('r', 'o', 's')[min(2, int(q * 4))]
        if noise2(x, 9, 2) > .72: px.update({(x, round(b) - 1): 'k', (x + 1, round(b) - 2): 'g', (x, round(b) - 2): 'l'})
    cx = x1 - 6; d = {}                              # over it the turf is split and stands up in slabs, each its own slant, grass still on them, the heat white between: broken ground, no hill
    for x in range(-15, 16):
        for y in range(-9, 3):
            v = abs(x) / 15 + abs(y + 1) / 10 + (soft(x + 30, y + 20, 6) - .5) * .7
            if v < .95: d[cx + x, y] = 'W' if v < .42 else 's' if v < .6 else 'o' if v < .78 else 'r'
    for (x, y, w, h, a, c) in ((-13, 1, 8, 5, -24, 'u'), (-5, -1, 8, 8, -58, 'w'), (4, -2, 7, 10, 66, 'u'), (12, 1, 9, 5, 28, 'w')):
        P = spun([(-w / 2, 0), (-w / 2 + 1, -h * .55), (0, -h * .5), (w / 2, -h * .62), (w / 2 - .6, 0)], a * .6); G = spun([(-w / 2 - .4, -h * .4), (-w / 2, -h * .8), (0, -h * .72), (w / 2, -h * .9), (w / 2 + .4, -h * .45)], a * .6); slab(d, ([(cx + x + p, y + q) for p, q in P], c), ([(cx + x + p, y + q) for p, q in G], 'g'))
    for j, (x, l) in enumerate(((-9, 9), (0, 14), (8, 8))): q = {}; lick(q, sway([(cx + x, -3), (cx + x + 1, -3 - l * .4), (cx + x - 1, -3 - l * .8), (cx + x + 2, -3 - l)], t, 1, j), 3.4, 1, .9, .2, .9, along=.8); px.update(ink(q))
    px = {p: c for p, c in px.items()}; px.update(ink(d)); return px
def band(t, k=1, R=23, a1=0, sweep=80, flat=.2, w=9, tail=0, tall=1, at=(0, -11), tilt=-.12):       # b: the heel's way burning: one flat torn sheet, broad and white at the heel, ragged and open behind, holes in it. (behind him, before him)
    px = {}; S = sweep * k; N = max(8, round(S / 57 * R * 1.6)); hw = w * tall
    for i in range(N + 1):
        q = i / N; a = math.radians(a1 - S * q); x, y = at[0] + math.cos(a) * R, at[1] + math.sin(a) * R * flat + math.cos(a) * R * tilt
        if q > 1 - tail * .7: continue
        up = hw * (.62 + .3 * q) * (1 - q ** 3 * .75) * min(1, .5 + q * 4); down = hw * .42 * (1 - q) ** .8
        for j in range(-round(up) - 3, round(down) + 3):
            X, Y = round(x - (j < 0) * -j * .5), round(y + j); n = soft(X + t * 2 + 40, Y * 1.6 + 60, 7) - .5; e = -j / up if j < 0 else j / max(.8, down); m = max(q * .9, 0) + tail * .5
            if e > 1 - n * (.5 + 1.1 * q) or soft(X * .8 + t * 1.5 + 9, Y * 1.3 + 31, 11) > 1.02 - m * .62: continue
            v = 1.15 - q * .95 - e * .5 - tail * .5 + n * .3; px[X, Y] = 'W' if v > .72 else 's' if v > .46 else 'o' if v > .16 else 'r' if v > -.3 else 'w'
    q = ink(px); back = lambda x, y: y < at[1] + x * tilt + 1
    return {p: c for p, c in q.items() if back(*p)}, {p: c for p, c in q.items() if not back(*p)}
def cracks(t, size=1.0, seed=0):                     # where the ball went in: a hole with a torn rim, three cracks ahead, one behind, heat in them that dies
    px = {}; hot = max(0, 1 - t / 22)
    for j, (a, l) in enumerate(((-10, 24), (18, 19), (52, 12), (-165, 10), (-48, 13))):
        x = y = 0; b = a
        for i in range(round(l * size)):
            x += math.cos(math.radians(b)); y += math.sin(math.radians(b)) * .5; b = a + (noise2(i // 3, j, seed + 2) - .5) * 80; q = i / l / size
            for v in range(3 if q < .3 else 2 if q < .65 else 1): px[round(x), round(y) + v] = 'k' if v or q > hot * .8 else 'W' if q < hot * .3 else 's' if q < hot * .5 else 'o' if q < hot * .65 else 'r'
    for (x, y) in {(x, y + 1) for x, y in px} - set(px): px[x, y] = 'g'
    return px
def singed(x0, x1, seed=0):                          # under the sun's way the turf is burnt in torn patches, a few stalks still stand
    px = {}
    for x in range(x0, x1):
        for y in range(-2, 3):
            v = soft(x * .6 + seed * 9, y * 1.8 + 20, seed) - abs(y) * .1
            if v > .33: px[x, y] = 'n' if v > .56 else 'w' if v > .47 else 'g'
        if noise2(x, 5, seed) > .8: px[x, -3] = px[x, -2] = 'n'; px[x + 1, -4] = 'g'
    return px
def bent(t, r=17):                                   # at 3 the grass leans away from his palms
    px = {}
    for j in range(16):
        a = j / 16 * math.tau + .2; d = r * (.85 + .35 * noise2(j, 1, 3)) + (t // 6 + j) % 2; x, y = math.cos(a) * d, math.sin(a) * d * .36
        for i in range(3): px[round(x + math.cos(a) * i), round(y - 2 + i * .2 + math.sin(a) * i * .5 - (1 if i == 0 else 0))] = 'g'
    return px
