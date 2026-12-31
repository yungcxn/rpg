# parts6_DK_g5.py: what DK_g5 and DK_g6 share: the man black as a hole under the crown of DK_g4: his silhouette, folds, lit edge, cold fire, the crowns, grass that takes the light
from kingkit import *
from parts5_DK_l5 import smokehead
from parts_g import rim, plug, span, turned, n4
TAU = 2 * math.pi
def lerp(a, b, k): return a + (b - a) * k
def ease(k): k = max(0., min(1., k)); return k * k * (3 - 2 * k)
def key(t, *ks):                                      # a value out of (t, v) points, eased between them, looping after 24
    t %= N; ks = [(ks[-1][0] - N, ks[-1][1]), *ks, (ks[0][0] + N, ks[0][1])]
    for (a, u), (b, v) in zip(ks, ks[1:]):
        if a <= t <= b: return lerp(u, v, ease((t - a) / (b - a))) if b > a else v
def hash_(*a):                                        # 0..1, the same for the same numbers
    h = 2166136261
    for v in a: h = ((h ^ (int(v) & 0xffff)) * 16777619) & 0xffffffff; h ^= h >> 13
    return (h & 0xffff) / 65536
def over(*ls):                                        # lower first
    o = {}
    for l in ls: o.update(l)
    return o
def clip(px): return {(x, y): c for (x, y), c in px.items() if -33 <= x <= 32 and -45 <= y <= 20}
# cold fire: tongues are bent spines with a belly, the hottest px of all of them wins; W root, y, b, n where it ends
def tongue(x, y, ang, L, R, t, ph=0., turns=3, wig=1.5, bend=0., cut=0., hot=1.):   # samples (x, y, r, heat); ang in turns: 0 right, .25 up, .5 left; bend: how far it turns on its way; cut: the part of it that has already gone
    o = []; n = max(3, round(L * 1.6)); a = ang
    for i in range(n + 1):
        s = i / n; w = wig * s * math.sin(TAU * (turns * t / N - s * .75 + ph)); ca, sa = math.cos(TAU * a), -math.sin(TAU * a)
        if s >= cut: o.append((x - sa * w, y + ca * w, R * (.72 + 1.1 * s * (1 - s)) * (1 - s ** 1.7) + .35, hot * (1 - .92 * s)))
        x += ca * L / n; y += sa * L / n; a += bend / n
    return o
def flame(samples, tones='Wybn', at=(.78, .5, .2)):
    f = {}
    for x, y, r, h in samples:
        for i in range(math.floor(x - r), math.ceil(x + r) + 1):
            for j in range(math.floor(y - r), math.ceil(y + r) + 1):
                q = math.hypot(i - x, j - y) / max(r, .5)
                if q <= 1: v = h * (1 - .55 * q * q); f[i, j] = max(f.get((i, j), 0), v)
    return {p: tones[0] if v > at[0] else tones[1] if v > at[1] else tones[2] if v > at[2] else tones[3] for p, v in f.items()}
def sweep(px, least=3):                               # crumbs under least px fall away, 1 px holes close
    for p in {q for p in px for q in n4(p) if q not in px}:
        near = [px[q] for q in n4(p) if q in px]
        if len(near) == 4: px[p] = max(near, key='nbyW'.find)
    todo, out = set(px), {}
    while todo:
        st = [todo.pop()]; g = list(st)
        while st:
            x, y = st.pop()
            for a in (-1, 0, 1):
                for b in (-1, 0, 1):
                    if (x + a, y + b) in todo: todo.remove((x + a, y + b)); st.append((x + a, y + b)); g.append((x + a, y + b))
        if len(g) >= least: out.update({p: px[p] for p in g})
    return out
# the man
def shape(keys, sw=lambda y: 0, hem=None):            # rows between two edges, the hem cut by hem(u) rows more or less, u 0..1 across
    sp = span(keys, sw); px = {(x, y) for y, (l, r) in sp.items() for x in range(l, r + 1)}; last = max(sp); l, r = sp[last]
    if hem:
        for x in range(l, r + 1):
            h = round(hem((x - l) / max(1, r - l)))
            for j in range(1, h + 1): px.add((x, last + j))
            for j in range(0, -h): px.discard((x, last - j))
    return px
def fold(S, lines, base='k'):                         # black cloth; lines (u at the top, u at the hem, half width there in px, letter, from which part of the height on): long folds that fan out
    o = dict.fromkeys(S, base); ys = [y for _, y in S]; a, b = min(ys), max(ys)
    for y in range(a, b + 1):
        row = [x for x, v in S if v == y]
        if not row: continue
        l, r = min(row), max(row); k = (y - a) / max(1, b - a)
        for u0, u1, w, c, k0 in lines:
            if k < k0: continue
            m = l + (r - l) * lerp(u0, u1, k); h = w * (k - k0) / max(.01, 1 - k0)
            for x in row:
                if abs(x - m) <= max(.5, h): o[x, y] = c
    return o
def lit(px, heat, S=None, far='p', top=True):         # the burning edge: his outermost px to the left, 2 px deep where heat(y) is strong; violet, coming and going, where he ends to the right
    S = set(px) if S is None else S; o = dict(px); low = max(y for _, y in S); L, R = {}, {}
    for x, y in S: L[y] = min(x, L.get(y, 99)); R[y] = max(x, R.get(y, -99))
    for x, y in px:
        h = heat(y)
        if x == R[y]: o[x, y] = far if y < low - 1 else 'k'
        elif top and (x, y - 1) not in S and x < 0: o[x, y] = 'y' if h > .7 else 'b' if h > .25 else 'n'
        if x == L[y] and (y < low or x < min(L.values()) + 3):
            o[x, y] = 'W' if h > .8 else 'y' if h > .45 else 'b' if h > .12 else 'n'
            if h > .6 and (x + 1, y) in px and (x + 2, y) in S: o[x + 1, y] = 'y' if h > 1.1 else 'b'
    return o
# what comes off the fire: drawn flakes of cold flame, young to old, standing (they rise) and streaming (the head at the right)
FLAKE = ('..n... .nyn.. .nyyn. nyWWb. nyWyb. .byb.. ..n...', '..n.. .nb.. .nyb. nyWb. nyyb. .bb..', '..n. .nb. nyb. .byn ..n.', '.n. nb. .yb .n.', '.n nb .n')
STREAM = ('....nnn.. .nnbbyybn nbbyyWWWb .nnbbyybn ....nnn..', '...nnn. .nbbyyn nbbyWWb ..nbbbn', '.nnbn. nbyyyb ..nnn.', 'nbbn. .nbyb', 'nb. .nb')
def flake(x, y, k, side=False):
    g = (STREAM if side else FLAKE)[min(4, int(k * 5))]; r = g.split(); return rows(round(x) - len(r[0]) // 2, round(y) - len(r) // 2, g)
def shred(x, y, ang, t, k, big_=1.):                  # what tears off a long tongue: a wavy wisp of fire without ink, so it stays light and is no leaf: the thick end towards him, it stretches, thins and goes out; ang: the way it flies
    return sweep(flame(tongue(x, y, ang, (8 - 4 * k) * big_, (1.75 - 1.2 * k) * big_, t, k * .6, turns=4, wig=1.8, hot=1.05 - .55 * k), 'yybn'))
def mane(E, t, tongues, P, w=4):                      # the fire behind a walking man seen from the side: one body that starts all along the edge E {y: x} of his cape and ends in tongues (y at the cape, half its height there, how long, phase), blown back and a little up; light at the cape, it thins into the wind
    o = {}
    for x in range(-33, 0):
        for y in range(-30, 6):
            if y > max(E) - 1: continue
            e = E[max(y, min(E))]
            d = e + 1 - x; best = 0
            if d < -1: continue
            d = max(0, d); lo, hi = tongues[0][0] - tongues[0][1], tongues[-1][0] + tongues[-1][1]; v = y + .17 * d - 1.9 * min(1, d / 9) * math.sin(TAU * (w * t / N - d / 30 + .1))      # which line of the wind this px lies on
            for i, (y0, h, L, ph) in enumerate(tongues):
                l = L * P * (1 + .16 * math.sin(TAU * (w * t / N + ph))); 
                if d > l: continue
                m = h * (1 - (d / l) ** 1.15) + .35; q = abs(v - y0) / m
                if q <= 1: best = max(best, 1.14 - .95 * d / l - .4 * q * q * min(1, d / 6))
            root = 6 * P * min(1, (v - lo) / 5, (hi - v) / 2) + .8 * math.sin(TAU * (w * t / N - v / 7))      # what joins them
            if d < root: best = max(best, 1.05 - .5 * d / root)
            if best: o[x, y] = 'W' if best > .97 else 'y' if best > .58 else 'b' if best > .26 else 'n'
    return o
def spark(x, y, dx, dy, k):                           # a spark with a tail along its way
    if not 0 <= k < 1: return {}
    n = 3 if k < .6 else 2; m = max(abs(dx), abs(dy), .01); return {(round(x - dx / m * i), round(y - dy / m * i)): ('Wybn' if k < .5 else 'ybnn')[i] for i in range(n, -1, -1)}
def lawn(t, act, d, cx, cy, rx, ry, v, seed=0):       # one joined patch of lit grass out of long strokes, its rim frays; a few blades stand up in it with a cold tip; the strokes belong to the ground, the patch goes with him
    vx, vy = SPEED[d] if act == 'walk' else (0, 0); ox, oy = round(vx * t), round(vy * t); o = {}; tips = {}
    if v <= .1: return o
    inside = lambda x, y, m=1.: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < v * m
    for y in range(-14, 20):
        for x in range(-32, 32):
            X, Y = (x + ox) % 64, (y + oy) % 48; h = hash_((X + 2 * Y) // 5, Y, seed)
            r = (Y + X * 2 + X % 3) % 5; tall = 3 if inside(x, y, .4) else 2      # blade by blade, never a flat puddle: 2 to 3 px high, dark between them
            if inside(x, y, .2 + h * .95) and r < tall and (X % 3 or inside(x, y, .35)) and (r or hash_(X, Y // 5, 3) > .3): o[x, y] = 'l'
            if X % 5 == Y * 3 % 5 and Y % 3 == 0 and hash_(X, Y, 5) > .35 and inside(x, y, .8): tips.update({(x, y - 1): 'y' if inside(x, y, .5) else 'l', (x, y): 'l'})
    o = {p: c for p, c in o.items() if any(o.get(q) for q in ((p[0] - 1, p[1]), (p[0] + 1, p[1])))}; o.update(tips); return o
# what the hole drinks (DK_g6)
class Stream:                                         # light that lifts out of the grass and is drawn round him and in, like water to a drain: all turn the same way, slowly at first, then faster and faster
    def __init__(s, a0, far, turn, t0, life, r=.7, near=8., high=5., tail=.2, up=7.): s.a0, s.far, s.turn, s.t0, s.life, s.r, s.near, s.high, s.tail, s.up = a0, far, turn, t0, life, r, near, high, tail, up
    def age(s, t): return ((t - s.t0) % N) / s.life
    def at(s, k, v=(0, 0)):
        e = max(0., (k - .14) / .86) ** 1.5; a = TAU * (s.a0 + s.turn * e); r = lerp(s.far, s.near, e); w = 2.2 * math.sin(k * 8.5 + s.a0 * 9) * min(1, k * 3) * (1 - k); q = (1 - k) * s.life * .22 * (1 - e)
        return -.5 + math.cos(a) * r - math.sin(a) * w + v[0] * q, .5 + math.sin(a) * r * .5 + math.cos(a) * w * .7 - lerp(0, s.high, ease(k * 1.4)) - s.up * ease((k - .1) / .22) * (1 - ease((k - .42) / .4)) + v[1] * q      # up out of the grass first, then over and into him
    def draw(s, t, v=(0, 0)):                         # (before him, behind him)
        k = s.age(t)
        if k >= 1.35: return {}, {}
        x, y = s.at(0, v); x, y = round(x), round(y)
        if k < .14: return {}, rows(x - 1, y - 2, '..y .ll lyl lll' if k > .07 else '... .l. .ll lll')      # a tuft lights up, then the light comes off it
        n = 60; o = []; m = min(1, max(0, (k - .14) / .86)); m = s.a0 + s.turn * m ** 1.5
        for i in range(n):
            q = k - i / n * s.tail * (.62 + .5 * min(1, k))
            if .1 < q <= 1: x, y = s.at(q, v); o.append((x, y, s.r * (1.25 if i < 8 else 1.02 - .75 * i / n), 1.15 - 1. * i / n))      # a head, then a tail that thins
        far = math.hypot(o[0][0] - o[-1][0], o[0][1] - o[-1][1]); m_ = math.hypot(*v) or 1; ux, uy = (v[0] / m_, v[1] / m_) if any(v) else (0, 1)
        if k < .7 and far < 8: o += [(o[-1][0] + ux * j * .5 + .7 * math.sin(j * .5 + t), o[-1][1] + uy * j * .5, s.r * (.75 - .03 * j), .62 - .035 * j) for j in range(1, int((8 - far) * 2 * min(1, (k - .1) * 5)))]      # young it still hangs on where it came from, a wisp, never a dot
        f = sweep(flame(o, at=(.84, .5, .2)), 4)
        f = {**{(x, y + 1): 'n' for (x, y), c in f.items() if c in 'Wy' and (x, y + 1) not in f}, **f}
        back = math.sin(TAU * m) < -.15; return ({}, f) if back else (f, {})
    def door(s, S, v=(0, 0)):                         # where and when its head comes to his edge
        near = {(a + i, b + j) for a, b in S for i, j in ((0, 0), (1, 0), (-1, 0), (0, 1))}
        for i in range(20, 101):
            x, y = s.at(i / 100, v)
            if (round(x), round(y)) in near: return x, y, s.t0 + s.life * i / 100
        return *s.at(1, v), s.t0 + s.life
def since(t, t0, before=2.): return (t - t0 + before) % N - before    # steps since t0, less than 0 shortly before it
def lip(S, x, y, a, most=4.4):                                  # his edge reaches out for the light before it is there, closes over it and snaps back: whole rows of the cape pulled into one point
    g = 0 if a < -4 or a > 3 else ease((a + 4) / 4) if a < 0 else 1 - ease(a / 3)
    if g < .15: return S
    out = set(S); x, y = round(x), round(y); hem = max(v for _, v in S)
    for j in range(-5, 5):
        pull = round(most * g * (1 - abs(j) / 5.5) ** 1.6); row = [u for u, v in S if v == y + j]; col = [v for u, v in S if u == x + j]
        if row and y < hem and min(abs(x - min(row)), abs(x - max(row))) < 5:
            left_ = abs(x - min(row)) < abs(x - max(row)); e = min(row) if left_ else max(row); out |= {(e - i if left_ else e + i, y + j) for i in range(1, pull + 1)}
        elif col and y >= hem - 1: out |= {(x + j, max(col) + i) for i in range(1, min(3, pull) + 1)}
    return out
def gulp(px, S, x, y, a):                             # the light he has swallowed: it flares in the lip where it went in, then runs away both ways along his edge, dimmer and dimmer
    if not -1 <= a < 7: return px
    o = dict(px); rim_ = {p for p in S if any(q not in S for q in n4(p))}; hem = max(v for _, v in S); far = max(0, a - .5) * 2.4
    for p in S:
        if p not in px or p[1] >= hem and a > 0: continue
        deep = 0 if p in rim_ else 1 if any(q in rim_ for q in n4(p)) else 2; q = abs(math.hypot(p[0] - x, p[1] - y) - far)
        v = (1.25 - q / (4.2 if a < 1.5 else 3.2)) * (1 - max(0, a) / 8.5) - (0, .42, 1.)[deep]
        if v > .12: o[p] = 'W' if v > .8 else 'y' if v > .5 else 'b' if v > .27 else 'n' if px[p] == 'k' else px[p]
    return o
def sliver(x, y, ang, L, w):                          # a splinter of light: broad near its foot, a long sharp point outward, two facets: white and blue, dark under it
    o = {}; ca, sa = math.cos(TAU * ang), -math.sin(TAU * ang); n = round(L * 3); up = 1 if ca > 0 else -1
    for i in range(n + 1):
        s = i / n; h = w * min(s / .22, (1 - s) / .78) + .2
        for j in range(-8, 9):
            q = j / 8 * w * 1.1
            if abs(q) > h: continue
            p = round(x + ca * (s - .5) * L - sa * q * -up), round(y + sa * (s - .5) * L + ca * q * -up); f = -abs(q); c = 'b' if s < .12 else 'W' if q > -.1 * w else 'y' if q > -.62 * w else 'b'
            if p not in o or f > o[p][0]: o[p] = f, c
    o = {p: c for p, (_, c) in o.items()}; return {**{(a, b + 1): 'n' for (a, b), c in o.items() if (a, b + 1) not in o and c != 'W'}, **o}
def chance(*a): v = math.sin(sum(n * q for n, q in zip(a, (12.9898, 78.233, 37.719)))) * 43758.5453; return v - math.floor(v)
def dim(t, act, d, cx, cy, rx, ry, v, seed=4):        # the grass he has drunk dry: long blades without light, black under him, navy further out, then single ones; they belong to the ground
    vx, vy = SPEED[d] if act == 'walk' else (0, 0); ox, oy = round(vx * t), round(vy * t); o = {}
    if v < .3: return o
    for y in range(-18, 21):
        for x in range(-34, 34):
            X, Y = (x + ox) % 64, (y + oy) % 48; Z = Y + int(chance(X, 1, seed) * 8); r, i = Z % 8, Z // 8 % 6; g = chance(X, i, seed); n = 6 + int(g * 3)      # each column has its own blades, 6 to 8 long, r from tip to root
            if r < 8 - n: continue
            m = y - r + 5; q = ((x - cx) / rx) ** 2 + ((m - cy) / ry) ** 2 + (chance(X, i, seed + 1) - .5) * .7       # a blade is in or out as a whole
            if q < v and chance(X, i, seed + 2) > .6 * q / v - .25: o[x, y] = 'k' if q < v * .5 and r > 8 - n + 2 and chance(X, i, seed + 3) < .75 - q / v else 'n'
    return {(x, y): c for (x, y), c in o.items() if any((x + a, y + b) in o for a in (-2, -1, 1, 2) for b in (-2, 0, 2))}      # no lone scratch
