# was_air.py: what goes with him. way(): the torn line he leaves where he went, off the ankle rags, open at its tail. burst(): solid wedges, a
# drawing for each blow (BLOW), never a star. press(): the turf under a foot that was there too short. scraps(): the matter of a level
from was_left import *
FIRE = {1: 'Wsu', 2: 'Wyb', 3: 'Wrw'}
def wedge(px, at, ang, r0, r1, w, tones, seed=0, bow=0):      # a splinter: cut slantwise at its root, straight edges, its point sharp or broken; white at its root
    a = math.radians(ang); u = (math.cos(a), math.sin(a)); L = r1 - r0; sl = (seed % 3 - 1) * .45
    for i in range(round(L * 2) + 1):
        k = i / (L * 2); r = r0 + i / 2; b = bow * k * k * L
        if k > .86 and seed % 3 == 1: break
        for j in range(-round(w), round(w) + 1):
            o = j / 2; h = w / 2 * max(0, 1 - k) ** .85
            if abs(o) > h or i / 2 < o * sl: continue
            z = o + b; p = (round(at[0] + u[0] * r - u[1] * z), round(at[1] + u[1] * r + u[0] * z)); c = tones[0] if k < .5 and abs(o) < h * .62 else tones[1] if k < .78 or o < 0 else tones[2]; q = tones.find(px.get(p, '?')); px[p] = c if q < 0 else tones[min(q, tones.index(c))]
BLOW = dict(                                         # wedges (angle, from, to, width, bow), 0 along the blow
    tap=((-58, 3, 14, 6, .1), (-6, 3, 19, 7, 0), (44, 3, 12, 6, -.1), (168, 4, 11, 5, 0)),
    heel=((-84, 1, 30, 9, .06), (-62, 5, 19, 6, .3), (-112, 5, 17, 6, -.3), (8, 4, 15, 5, .25), (172, 4, 15, 5, -.25)),
    out=((-36, 2, 28, 7, .1), (-14, 2, 40, 9, .03), (8, 2, 33, 8, -.03), (30, 2, 24, 7, -.1), (180, 2, 9, 7, 0)))
def bow(px, at, ang, R, w, half, tones, seed=0, teeth=4):      # a blow's bow wave: thick in its middle, sharp at both ends, its front broken into teeth
    a0 = math.radians(ang); r_ = round(R + w + 8)
    for x in range(-r_, r_ + 1):
        for y in range(-r_, r_ + 1):
            d = math.hypot(x, y); t = (math.atan2(y, x) - a0 + math.pi) % math.tau - math.pi; k = abs(t) / math.radians(half)
            if k >= 1: continue
            q = (t / math.radians(half) + 1) / 2 * teeth + seed * .37; tooth = (q % 1) ** 2 * w * (.35 + .5 * N_(int(q), 3, seed)) * (1 - k); a, b = R - w * .5 * (1 - k * k), R + w * .3 * (1 - k * k) + tooth
            if a <= d <= b: z = (d - a) / max(1, b - a); px[at[0] + x, at[1] + y] = tones[0] if z < .45 and k < .75 else tones[1] if z < .8 else tones[2]
def lens(px, at, ang, r0, r1, w, tones, seed=0):     # one long cut of light: sharp at both ends, widest a third of its way
    a = math.radians(ang); u = (math.cos(a), math.sin(a))
    for i in range(round((r1 - r0) * 2) + 1):
        k = i / 2 / max(.5, r1 - r0); r = r0 + i / 2; h = w / 2 * min(1, k / .3) ** .8 * max(0, min(1, (1 - k) / .7)) ** .7
        for j in range(-round(w), round(w) + 1):
            o = j / 2
            if abs(o) <= h: px[round(at[0] + u[0] * r - u[1] * o), round(at[1] + u[1] * r + u[0] * o)] = tones[0] if abs(o) < h * .55 else tones[1] if o < 0 else tones[2]
def tongue(px, x, y, h, w, lean, tones, seed=0):     # it stands up out of the grass and bends to the middle
    for i in range(round(h * 2)):
        k = i / 2 / h; cx = x + lean * k * k + math.sin(k * 5 + seed) * 1.1; r = w / 2 * (1 - k) ** .7
        for j in range(-round(w), round(w) + 1):
            if abs(j / 2) <= r: px[round(cx + j / 2), round(y - i / 2)] = tones[0] if k > .25 and abs(j / 2) < r * .5 else tones[1] if j * lean > 0 or k > .7 else tones[2]
def burst(blow, level=2, ang=0, size=1.0, flip=False, open=0, only=None):
    """each blow its own drawing. tap a few splinters | twice two bow waves, one behind the other (only=0, 1 one of them) | meet wedges that point inward, from where each blow came
    (only: the angles) | crown tongues out of the grass round it | answer one long cut | heel a spike straight up | out a plume. open 0..1: thinner, further out, torn"""
    px = {}; T = FIRE[level]; th = 1 - open * .6
    if blow == 'twice':
        if only != 1: bow(px, (0, 0), ang, 8 * size + open * 5, 7 * size * th, 78, T, 1, 3)
        if only != 0: bow(px, (0, 0), ang, 21 * size + open * 6, 6.5 * size * th, 72, (T[1], T[1], T[2]) if level > 1 else (T[0], T[1], T[2]), 2, 5)
    elif blow == 'answer': lens(px, (0, 0), ang, -12 * size + open * 14, 36 * size, 8 * size * th, T); wedge(px, (0, 0), ang - 64, 3, 13 * size, 5 * th, T, 2, .2); wedge(px, (0, 0), ang + 116, 3, 11 * size, 5 * th, T, 0, .2)
    elif blow == 'meet':
        for n, a in enumerate(only or (180, -60, 0)): top = len(only or (1, 1, 1)) > 2 and a in (180, 0); L = (25 + open * 7) * size * (.72 if top else 1.15 if n == 1 else 1); r = math.radians(a); lens(px, (math.cos(r) * L, math.sin(r) * L), a + 180, 0, (L - 2) * (1 - open * .4), (7 if top else 13 - n) * size * th, T)
        if open < .3: [px.__setitem__((x, y), T[0]) for x in range(-5, 6) for y in range(-6, 7) if abs(x) * 1.3 + abs(y) < 6.5 * size]
    elif blow == 'crown':
        for n, (x, y, h, w) in enumerate(((-17, -4, 17, 7), (-6, -7, 24, 8), (8, -7, 26, 8), (18, -3, 15, 7), (-12, 4, 11, 6), (2, 6, 13, 7), (13, 4, 10, 6))): tongue(px, x * size * (1 + open * .25), y * size, h * size * (1 - open * .3), w * th * .85, -x * .8, T, n)
    else:
        for n, (a, r0, r1, w, b) in enumerate(BLOW[blow]): wedge(px, (0, 0), a + ang, r0 * size + open * (r1 - r0) * size, r1 * size + open * 3, w * size * (1 - open * .5), T, n, b)
    if open > .3: px = {(x, y): c for (x, y), c in px.items() if soft(x * .8 + 5, y * .8 + 9, 3) < 1.15 - open * .75}
    return {(-x if flip else x, y): c for (x, y), c in ink(px).items()}
def way(dx, level=2, seed=0, fade=0, h=0):           # where he went, 0 to dx: one band of his ankle cloth drawn out all the way back to where he stood: flat, it turns over at its folds, torn into lengths as it goes. h: px higher
    s = 1 if dx > 0 else -1; L = max(2, abs(dx)); px = {}; W0 = (2.8, 3.4, 3.2)[level - 1]; P = spline([(L * q / 6, -3 - h * q / 6 + math.sin(q * 1.9 + seed) * 2.2 * min(1, L / 45)) for q in range(7)]); N = len(P); folds = max(1, round(L / 17)); tone = RAG[level]
    for i, (x, y) in enumerate(P):
        k = i / N; q = k * (folds + 1) + .3; w = W0 * min(1, .3 + k * 1.6) * (1 - fade * .55)
        if k < fade * .55 or (fade and soft(i * .16 + 40, seed + 3) < fade * .72 * (1.35 - k)): continue
        if 0 < round(q) <= folds and abs(q - round(q)) < .1: w = min(w, 1.1)
        for j in range(-6, 7):
            o = j / 2
            if abs(o) <= w / 2 and not (i < 8 and abs(o) < (8 - i) * .15): px[round(s * x), round(y + o)] = tone[int(q) % 2][0 if o < .1 else 1]
    return ink(px)
def laid(dx, seed=0):                                # the grass under his way lies down along it, no more than hairs
    s = 1 if dx > 0 else -1; px = {}
    for q in range(abs(dx) // 3): x = int(N_(q, 1, seed) * abs(dx)); y = round(N_(q, 2, seed) * 6) - 2; px.update({(s * (x + j), y - (j == 0)): 'g' for j in range(3 + q % 3)})
    return px
def press(level=2, way=1):                           # two balls of feet pressed in, the turf shoved back from them, all in the grass' own dark
    px = {}
    for x0, y0 in ((-8, 0), (5, 1)): px.update({(x0 + x, y0 + y): 'g' for x in range(-3, 4) for y in range(-1, 2) if abs(x) + abs(y) * 1.6 < 3.4}); px.update({(x0 - round(way * (5 + q % 2 * 2)) + e, y0 + q - 1): 'g' for q in range(3) for e in (0, 1)})
    return px
def scraps(level, n, r, seed=0, ang=None, up=10):    # its matter in the air: 1 broken stalks, 2 blue rag ends, 3 black flakes with a red thread
    px = {}; S = {1: ('ss..\n..su', '.s\nsu', 'ssu'), 2: ('yyy.\n..bb', '..yb\nyyb.', 'yyb\n..b'), 3: ('.ww\nww.', 'wwr\n..r', 'rrr')}[level]
    for q in range(n):
        a = N_(q, 1, seed) * math.tau if ang is None else math.radians(ang + (N_(q, 1, seed) - .5) * 90); d = r * (.45 + .55 * N_(q, 2, seed)); one = {}; stamp(S[q % 3], (math.cos(a) * d, math.sin(a) * d * .7 - up), int(N_(q, 3, seed) * 4) * 90, one); px.update(ink(one))
    return px
def crack(level, seed=0, L=30):                      # the turf where he sets his foot down: forks to one side, away from him
    px = {}
    for q, (a, l) in enumerate(((-8, 1), (14, .8), (-24, .55), (32, .5), (4, .7), (172, .25))[:3 + level]):
        x, y, d = 0, 0, a
        for j in range(round(L * l * (.7 + level * .2))):
            x += math.cos(math.radians(d)); y += math.sin(math.radians(d)) * .55; d += (N_(q, j // 3, seed) - .5) * 44; d += (a - d) * .15; px[round(x), round(y)] = 'k'
            if j < L * l * .4: px[round(x), round(y) + 1] = 'w' if j % 5 else 'k'
    return px
def swish(a, b, bow=0, level=2, w=4, seed=0):        # the air a hand pulls along, from a to the hand b: widest at the hand, torn, open where it began
    px = {}; L = math.dist(a, b) or 1; n = (-(b[1] - a[1]) / L, (b[0] - a[0]) / L)
    for i in range(round(L * 2) + 1):
        k = i / (L * 2); r = w / 2 * k ** .8; c = 4 * k * (1 - k) * bow; x, y = a[0] + (b[0] - a[0]) * k + n[0] * c, a[1] + (b[1] - a[1]) * k + n[1] * c
        for j in range(-4, 5):
            o = j / 2
            if abs(o) <= r and soft(i * .3 + seed, j * 1.4 + 20, seed) > .62 - k * .6: px[round(x + n[0] * o), round(y + n[1] * o)] = FIRE[level][0 if k > .55 and abs(o) < r * .6 else 1 if k > .3 else 2]
    return ink(px)
def shade(px, head=None):                            # his shadow on the grass; with head it is not his any more: it stands as he stood, and it looks
    out = {(round(x * .95 - y * .36), round(-y * .24) + 1): 'g' for x, y in px if y <= 0}
    if head: x, y = round((head[0] + 1) * .95 - head[1] * .36), round(-head[1] * .24) + 1; out.update({(x, y): 'r', (x + 1, y): 'r', (x + 4, y): 'r', (x + 3, y): 'r', (x + 2, y): 'w', (x, y + 1): 'w', (x + 4, y + 1): 'w'})
    return out
BLOB = lambda r=9: {(x, y): 'g' for x in range(-13, 14) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}
def zig(px, pts):                                    # a thing drawn along the x axis, bent to go through pts (x, y)
    out = {}
    for (x, y), c in px.items():
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            if x0 <= x < x1 or (x < pts[0][0] and x0 == pts[0][0]) or (x >= pts[-1][0] and x1 == pts[-1][0]): k = min(1, max(0, (x - x0) / (x1 - x0))); out[x, y + round(y0 + (y1 - y0) * k * k * (3 - 2 * k))] = c; break
    return out
