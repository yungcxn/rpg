# kindle_fire.py: the fire of the Kindled Palm, cut like a woodcut: hooked licks laid over each other, flat tones, a dark line where one
# lies on the next. every element is px {(x, y): letter} by its age, round its own middle or root; x ahead, y down. nothing here glows round a limb
from scene import *
def spine(pts, n):
    P = [pts[0], *pts, pts[-1]]; out = []
    for j in range(1, len(P) - 2):
        a, b, c, d = P[j - 1:j + 3]
        for i in range(n): t = i / n; out.append(tuple(.5 * (2 * b[z] + (c[z] - a[z]) * t + (2 * a[z] - 5 * b[z] + 4 * c[z] - d[z]) * t * t + (3 * b[z] - a[z] - 3 * c[z] + d[z]) * t ** 3) for z in (0, 1)))
    return out + [pts[-1]]
def lick(px, pts, w, side=1, heat=1, fat=.3, root=.6, seam='w', tones='Wsor', cold=.62, along=.5, bow=.8):
    """one tongue along pts, w px wide where it is fattest (fat 0..1), a point at its end (bow under 1 a full flame, over 1 a thorn). side: which edge is the hot one (1 right of its
    way). what it is laid over keeps a line of seam. returns its px"""
    S = spine(pts, 10); n = len(S) - 1; xs = [x for x, _ in S]; ys = [y for _, y in S]; q = {}; R = math.ceil(w / 2) + 1
    for x in range(math.floor(min(xs)) - R, math.ceil(max(xs)) + R + 1):
        for y in range(math.floor(min(ys)) - R, math.ceil(max(ys)) + R + 1):
            i = min(range(n + 1), key=lambda i: (S[i][0] - x) ** 2 + (S[i][1] - y) ** 2); k = i / n; h = w / 2 * (root + (1 - root) * k / fat if k < fat else (1 - (k - fat) / (1 - fat)) ** bow)
            d = math.dist(S[i], (x, y))
            if d > h + .22: continue
            a, b = S[max(0, i - 1)], S[min(n, i + 1)]; o = ((b[0] - a[0]) * (y - S[i][1]) - (b[1] - a[1]) * (x - S[i][0])) / (math.dist(a, b) or 1) / max(.8, h)
            v = heat - (1 - o * side) / 2 * cold - k * along; q[x, y] = tones[0] if v > .58 else tones[1] if v > .36 else tones[2] if v > .12 else tones[3]
    if seam:
        for x, y in list(q):
            for a, b in N4:
                if (x + a, y + b) in px and (x + a, y + b) not in q: px[x + a, y + b] = seam
    px.update(q); return q
def grid(text, x0, y0): return {(x + x0, y + y0): c for y, r in enumerate(text.split()) for x, c in enumerate(r) if c != '.'}
def sway(pts, t, a=.8, ph=0): n = len(pts) - 1; return [(x + math.sin(t * .7 + ph - i * 1.1) * a * i / n, y + math.cos(t * .7 + ph - i) * a * .4 * i / n) for i, (x, y) in enumerate(pts)]
def blown(pts, k, y0=7): return [(x - k * (y0 - y), y + k * (y0 - y) * .22) for x, y in pts] if k else pts      # what stood up leans back in its own wind
def spun(pts, deg): a = math.radians(deg); return [(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)) for x, y in pts] if deg else pts
# the six bodies, as they stand between his palms; wind 0 held, about .9 in flight
def spark(t): return grid(('.....r. ....or. r.osW.. .rWWs.. ..sWor. ..o..r. ..r....', '..r.... ..or... ..sW..r .rWWso. rsoWo.. ...so.. ....r..')[t // 3 % 2], -3, -3)
def scrap(px, x, y, t, ph=0):                        # a torn bit off a tip, on its way up
    k = (t / 9 + ph) % 1; q = grid(('.r. ror .o.', '.r. .rr r..', 'r.. .r. ...')[int(k * 3)], 0, 0); px.update({(round(x + a), round(y + b - k * 4)): c for (a, b), c in q.items()})
def flame(t, wind=0, runs=False):
    px = {}; b = lambda p, a, ph=0: blown(sway(p, t, a, ph), wind)
    if runs: [lick(px, sway(p, t, 1, j * 2), w, -1, h, .3, .5, along=.75) for j, (p, w, h) in enumerate((([(0, 6), (-6, 6), (-11, 3), (-15, 5)], 3.4, .8),))]
    lick(px, b([(1, 6), (4.4, 2), (3.4, -2), (6, -5)], .6, 1), 4, -1, .75); lick(px, b([(-1, 6), (-4.6, 3), (-5.4, -1)], .5, 3), 3.4, 1, .7)
    lick(px, b([(0, 7), (-1.6, 2), (1.6, -3), (-1, -8), (-5, -9.4)], .8), 6.4, 1, 1.1, .26, along=.85, cold=.7); scrap(px, *blown([(-4, -14)], wind)[0], t); return px
def twin(t):                                         # two that will not stand together: crossed at the root, the low one deep red, the tall one bright
    px = {}; lick(px, sway([(-3, 1), (-8, 1), (-10, -4)], t, .5, 1), 3, 1, .6, seam=None); lick(px, sway([(4, 8), (0, 6), (-4.6, 2), (-3.6, -3), (-7, -7), (-11, -7)], t, .7), 5.4, 1, .82, .4, .2, along=.6)
    lick(px, sway([(5, 1), (9, -1), (9, -5)], t, .5, 3), 3, -1, .6, seam=None); lick(px, sway([(-4, 8), (0, 6), (5, 2), (3.4, -4), (6.4, -9), (4, -14), (7, -17)], t, .8, 2), 5.4, -1, 1.2, .35, .2, along=.85, cold=.7)
    scrap(px, -11, -13, t, .4); return px
def knot(t, turn=0):                                         # fire tied to itself, four ends that lash, none like the next
    px = {}; s = lambda p, ph: spun(sway(p, t, .9, ph), turn)
    for j, (p, w, a, h) in enumerate((([(1, 1), (-3, 5), (-7, 5), (-9, 9)], 4, 1, .8), ([(0, 0), (5, 4), (9, 3), (12, 8), (15, 8)], 5, -1, .95), ([(0, 1), (3, -5), (7, -5), (8, -11)], 4.4, 1, .9), ([(1, 1), (-3, -5), (-9, -4), (-11, -11), (-16, -12)], 5.4, -1, 1.0))): lick(px, s(p, j * 1.7), w, a, h, .4, .35, along=.75)
    lick(px, s([(-7, -4), (-11, -2), (-15, -2)], 1), 2.8, 1, .5, seam=None); lick(px, s([(9, 4), (13, 3), (14, 0)], 1), 2.6, 1, .5, seam=None)
    lick(px, spun([(-4, 0), (-1, -4), (3, -4.6)], turn), 3.6, -1, .62, .5, .8, along=.1, cold=.5, seam='w'); lick(px, spun([(-2, 5), (2, 3.6), (5, .6)], turn), 3.6, -1, .6, .5, .8, along=.1, cold=.5, seam='w'); lick(px, spun([(-5, 3.4), (0, .4), (5.4, -2.4)], turn), 3.4, 1, .98, .5, .5, along=.3, cold=.5, seam='k'); return px
def inside(P, x, y): return sum((a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0] for a, b in zip(P, P[1:] + P[:1])) % 2
def slab(px, *facets):                               # a plate of cooled fire: flat facets, one tone each, inked round
    q = {(x, y): c for P, c in facets for x in range(math.floor(min(a for a, _ in P)), math.ceil(max(a for a, _ in P)) + 1) for y in range(math.floor(min(b for _, b in P)), math.ceil(max(b for _, b in P)) + 1) if inside(P, x + .01, y + .01)}
    px.update({(x + a, y + b): 'k' for x, y in q for a, b in N4}); px.update(q)
def coal(t, wind=0):                                         # pressed till it goes dark: two plates of cooled fire, the white heat forces them apart; what burns stands in one torn sheet behind it
    px = {}
    for j, (p, w, a, h) in enumerate((([(-6, 0), (-10, -4), (-9, -9), (-12, -12)], 5, 1, .75), ([(7, 0), (11, -4), (10, -8), (13, -12)], 5, -1, .8), ([(-4, -4), (-5, -10), (-2, -13), (-4, -17)], 6, 1, .85), ([(3, -4), (7, -10), (5, -15), (8, -21)], 7, -1, 1.1), ([(0, -5), (2, -11), (0, -14)], 5, -1, 1), ([(-6, 4), (-10, 6), (-11, 10)], 4, 1, .9))): lick(px, blown(sway(p, t, .9, j * 2), wind, 2) if j < 5 else sway(p, t, .9, j), w, a, h, .3, .9, along=.75)
    px.update({(x, y): 'W' if abs(x + y * 1.35) < 3 else 's' for x in range(-7, 8) for y in range(-6, 7) if abs(x + y * 1.35) < 5 and abs(x - y) < 12})
    slab(px, ([(-10, 1), (-9, -4), (-4, -4), (-3, 0), (-5, 1)], 'w'), ([(-9, -4), (-6, -8), (0, -9), (-1, -5), (-4, -4)], 'n'), ([(0, -9), (5, -7), (2, -4), (0, -3), (-3, 0), (-4, -4), (-1, -5)], 'w'))
    slab(px, ([(8, -5), (10, 1), (5, 3), (2, 0), (4, -2)], 'n'), ([(10, 1), (7, 7), (0, 9), (2, 3), (5, 3)], 'w'), ([(2, 0), (5, 3), (2, 3), (0, 9), (-5, 6), (-2, 2), (0, 2)], 'n'))
    px.update({p: c for p, c in zip(((3, 7), (4, 6), (4, 5), (5, 4), (6, 4), (7, 3), (-5, -8), (-4, -8), (-3, -8), (-2, -8), (-6, -7), (-7, -6), (-7, -5)), 'rrororbbbbbbb')}); return px
def sun(t, R=8.6, wind=0, k=1):                      # it does not fit between two hands any more: the skin tears open in three mouths, each corona tongue as long as it likes. R under 7: the small ball of the heavies, whole
    px = {}; C = ((-168, 6, 4), (-140, 9, 5), (-112, 7, 5), (-84, 11, 6), (-52, 8, 5), (-24, 9, 5), (8, 5, 4), (36, 6, 4.6), (74, 4, 4), (108, 6, 4.6), (146, 5, 4)); B = ((-66, 15, 3), (28, 11, 4.6), (158, 14, 3.6)); z = R / 8.6; big = R > 7; C = C if big else ((-150, 11, 5), (-108, 6, 5), (-72, 14, 6), (-30, 7, 5), (14, 6, 5), (64, 5, 4), (118, 8, 5), (170, 5, 5))
    for j, (a, l, w) in enumerate(C):
        l *= (1 + .16 * math.sin(t * .8 + j * 2.3)) * k * (.35 + .65 * z); u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); P = [(u * R * .6, v * R * .6), (u * R * .93, v * R * .93), (u * (R + l * .6) - v * 1.6, v * (R + l * .6) + u * 1.6 - l * .1), (u * (R + l) + v * .6, v * (R + l) - u * .6 - l * .3)]
        if wind: P = [(x - wind * max(0, math.hypot(x, y) - R * .7) * (1.5 - .5 * u), y) for x, y in P]
        lick(px, P, w * (.4 + .6 * z), 1, .78, .3, .9, along=.7)
    for x in range(-10, 11):
        for y in range(-10, 11):
            d = math.hypot(x, y); e = soft(x + 20, y + t * .5 + 30, 4) - .5; th = math.degrees(math.atan2(y, x))
            if d > R + e * 1.4: continue
            v = math.hypot(x + 1.6 * z, y + 1.8 * z) / R + e * (.6 if big else 1.3) + (0 if big else .16); px[x, y] = 'W' if v < .7 else 's' if v < .98 else 'o' if v < 1.2 else 'r'
            for a, w, r in B if big else ():
                o = abs((th - a + 180) % 360 - 180) * d / 57 ; h = (d - r) * w / 28 + (noise2(round(d), 3, w) - .5)
                if d > r and o < h: px[x, y] = 'k' if o < h - 1 else 'w'
    return px
BODIES = (spark, flame, twin, knot, coal, sun)

def pair(t):                                         # the twins in flight: they change places all the way, over and under, a barb torn off each
    px = {}; a = t * .55
    for j in ((0, 1) if math.sin(a) > 0 else (1, 0)):
        g = 1 if j else -1; at = lambda i: (8 - i * 4.8, g * math.cos(a - i * .7) * (4.6 + i * .5)); P = [at(i) for i in range(6)]
        for q in (1.6, 3): x, y = at(q); z = 1 if y > 0 else -1; lick(px, [(x, y), (x - 4, y + z * 3), (x - 9, y + z * 3.4)], 3.2, z, .62, .3, .8, seam=None, along=.5)
        lick(px, P, 6 if j else 5.4, g, 1.15 if j else .82, .3, .08, along=1 if j else .7)
    return px
def fly(stage, t):                                   # what leaves his palms: each keeps its face in the air
    if stage == 0: px = spark(t); lick(px, [(-3, 0), (-7, 1 - t % 3)], 2, 1, .5, .3, 1, seam=None); return px
    return flame(t, .5, True) if stage == 1 else pair(t) if stage == 2 else knot(t, t * 24) if stage == 3 else coal(t, .6) if stage == 4 else sun(t, wind=.7)
def wedges(R, n, t, ang=0, seed=0, wide=360, hollow=0, w=.5, tones='Wsor', heat=1.15, curl=8):    # a burst: few solid torn wedges, none like the next
    px = {}
    for j in sorted(range(n), key=lambda j: noise2(j, 9, seed)):
        a = math.radians(ang + (j + .5) / n * wide - wide / 2 + (noise2(j, 1, seed) - .5) * wide / n * .7); l = R * (.5 + .85 * noise2(j, 2, seed)); u, v = math.cos(a), math.sin(a); c = curl * (noise2(j, 4, seed) - .5); q = R * hollow * 1.1
        lick(px, [(u * q, v * q), (lerp(q, l, .5) * u - v * c * .25, lerp(q, l, .5) * v + u * c * .25), (u * l + v * c * .3, v * l - u * c * .3)], R * w * (.8 + .5 * noise2(j, 3, seed)) * (1 - hollow * .75), 1 if j % 2 else -1, heat - hollow * .7, .3 if hollow else .16, max(.05, .8 - hollow * 5), along=.75, tones=tones, bow=1.15)
    return px
def blow(stage, t):                                  # where each lands, t 0 to 5: every body comes apart as what it is
    k = min(1, (t + 1) / 2); h = max(0, t - 1) * .17; f = max(0, 1 - max(0, t - 2) * .22)
    if stage == 0: return wedges(6 * k + 1, 4, t, 20, 3, hollow=h, w=.6)
    if stage == 1:                                   # one flame goes up where it struck
        px = wedges(9 * k, 5, t, 10, 7, hollow=h, w=.55 * f); lick(px, [(1, 3), (4, -4), (1, -11 * k), (5, -17 * k)], 6 * f, -1, 1.1, .3, along=.85) if t < 5 else None; return px
    if stage == 2:                                   # the two part for good: one over the foe, one under it
        px = wedges(6 * k, 4, t, 0, 5, hollow=h, w=.6 * f)
        for g in (-1, 1): lick(px, [(-3, g * 1), (3, g * 7 * k), (11 * k, g * 10 * k), (21 * k, g * 8)], 6.5 * f, g, 1.1 if g < 0 else .85, .3, .3, along=.85, bow=1.1); [lick(px, [(x, y * g * k), (x + 1, (y + 4) * g * k), (x + 5, (y + 8) * g * k)], 4 * f, g, .7, .3, .8, bow=1.1, seam=None) for x, y in ((3, 6), (11, 9))]
        return px
    if stage == 3:                                   # it comes undone: the four ends fly each their way
        px = wedges(6 * k, 5, t, 0, 11, hollow=h, w=.6 * f); q = 2 + t * 2.2
        for j, (a, l, c) in enumerate(((-150, 9, 5), (-62, 12, -5), (-8, 14, 6), (58, 10, -4))): u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); lick(px, [(u * q, v * q), (u * (q + l * .4) - v * c * .45, v * (q + l * .4) + u * c * .45), (u * (q + l * .8) + v * c * .2, v * (q + l * .8) - u * c * .2), (u * (q + l * 1.3), v * (q + l * 1.3) - 2)], 5.4 * f, 1, .95 - t * .1, .45, .02, along=.75, bow=1.2)
        return px
    if stage == 4:                                   # the plates fly, the heat they held back stands white
        px = wedges(15 * k, 6, t, -12, 4, hollow=h, w=.5 * f)
        for j, (a, r, P) in enumerate(((-140, 9, ((-4, 1), (-1, -4), (4, -2), (2, 3))), (-50, 12, ((-3, 2), (0, -4), (5, -1), (1, 3))), (20, 13, ((-3, -2), (3, -3), (4, 2), (-1, 4))), (120, 8, ((-3, -1), (1, -3), (4, 1), (0, 3))))): r = r * .6 + t * 3; a = math.radians(a); slab(px, ([(x + math.cos(a) * r, y + math.sin(a) * r + t * t * .3) for x, y in spun(P, t * 30 + j * 50)], 'nwnw'[j]))
        return px
    px = wedges(25 * k, 7, t, -14, 21, hollow=h, w=.42 * f, curl=20); core = 9 * k          # the sun: all of it at once, white to the root of its spikes, then torn from the middle
    if t < 3: px.update({(x, y): 'W' if d < core * .8 else 's' for x in range(-12, 13) for y in range(-12, 13) if (d := math.hypot(x, y * 1.15) + (soft(x + 19, y + 9, t + 3) - .5) * 9) < core})
    return px
