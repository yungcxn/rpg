# parts_c.py: what the sets c, d, DK_c, DK_d share: ink rims, half grids with a dark side, cloth in long folds, fleece out of curls, prints that stay on the ground
from kingkit import *
import kingkit
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
DARK = {'W': 'y', 'y': 'b', 'b': 'n', 'n': 'k', 's': 'o', 'o': 'u', 'u': 'w', 'w': 'k', 'r': 'w', 'p': 'n', 'k': 'k', 'e': 'i', 'i': 'p'}
def rim(px, c='k'): return {**{(x + a, y + b): c for x, y in px for a, b in N4 if (x + a, y + b) not in px}, **px}
def half(cx, y0, text, dark=DARK, even=False):       # left half with the middle column last (even: the middle column is doubled), the right half one tone down
    o = {}
    for y, r in enumerate(text.split()):
        n = len(r) - 1
        for x, c in enumerate(r):
            if c == '.': continue
            o[cx - n + x, y0 + y] = c
            if x < n or even: o[cx + n - x + (1 if even else 0), y0 + y] = dark.get(c, c)
    return o
def tone(px, m): return {p: m.get(c, c) for p, c in px.items()}
def beat(fr, t, lag=0):                              # -1..1, one swing a stride (walk) or a breath (idle), lag in steps
    return math.sin(2 * math.pi * ((t - lag) / 6 if fr.act == 'walk' else (t - lag) / 24))
def bobat(fr, t, lag=0): return kingkit.at(fr.act, fr.dir, (t - lag) % N).bob
def cloth(top, bot, edge, tones, t, fr, folds=3., amp=1., hem=None, light=.35, tear=None, phase=0.):
    # edge(k) -> (left, right) at k 0 top .. 1 hem; hem(u) px added to the length at u -1..1; tones light, mid, dark; amp px of swing at the hem
    o = {}; L = bot - top
    for y in range(top, bot + 6):
        k = (y - top) / L; kk = min(k, 1.15); a, b = edge(kk); sw = amp * kk ** 1.4 * beat(fr, t, 2.2 * kk); a, b = a + sw, b + sw
        for x in range(round(a), round(b) + 1):
            u = (x - (a + b) / 2) / max(1, (b - a) / 2)
            if y > bot + (hem(u) if hem else 0): continue
            if tear and tear(u, y): continue
            v = math.sin((u * folds + phase + .16 * beat(fr, t, 2 * kk)) * math.pi) - light * (u + .25) - .25 * (k - .4)
            o[x, y] = tones[0] if v > .52 else tones[1] if v > -.42 else tones[2]
    return o
CURL = '.WW. WWsW WsWs .ssu'
CURL2 = '.WWW. WWsWs WsWWs WWssu .suu.'
LOCK = 'WWW WWs WWs WsW .Ws .su ..u'
def fleece(rowsof, t, fr, stamp=CURL, sx=4, sy=3, dark=None, amp=.8, top=-10, bot=0, pal=None, seed=0, shade=.35):
    # curls laid like shingles: rowsof(y) -> [(left, right)]; dark: the tone map of the shaded side
    st = rows(0, 0, stamp); w = max(x for x, _ in st) + 1; h = max(y for _, y in st) + 1; o = {}; R = random.Random(seed)
    for j, y in reversed(list(enumerate(range(top, bot + 1, sy)))):
        k = (y - top) / max(1, bot - top); sw = round(amp * k * beat(fr, t, 2 * k)); by = bobat(fr, t, round(k))
        for a, b in rowsof(y):
            n = max(1, round((b - a + 1) / sx)); step = (b - a + 1) / n
            for i in range(n + (j % 2)):
                x = a + step * (i + (0 if j % 2 else .5)) - w / 2 + (0 if n > 1 else 0); x = min(max(x, a - 1), b - w + 2); u = (x + w / 2 - (a + b) / 2) / max(1, (b - a) / 2)
                full = 2 * ((x + w / 2) / 10) if len(rowsof(y)) > 1 else u; d = full + .5 * k > .45 + shade
                for (px, py), c in st.items(): o[round(x) + px + sw, y + py + by] = (dark or {}).get(c, c) if d else c
    return tone(o, pal) if pal else o
def prints(fr, t, shape, every=3, life=15, side=3, off=0):   # shape(age 0..1, n) -> px round 0,0; what his feet leave on the ground, drifting by SPEED
    if fr.act != 'walk': return {}
    vx, vy = SPEED[fr.dir]; o = {}
    for n in range(0, N, every):
        t0 = n + off; age = (t - t0) % N
        if age >= life: continue
        t1 = t - age; dx, dy = round(vx * t) - round(vx * t1), round(vy * t) - round(vy * t1); s = side if (n // every) % 2 else -side
        x, y = (s, 0) if fr.dir in ('down', 'up') else (0, 1 if s > 0 else -1)
        for (a, b), c in shape(age / life, n).items():
            q = (a + x - dx, b + y - dy)
            if -39 < q[0] < 38 and -49 < q[1] < 20: o[q] = c
    return o
def feet(fr, t):                                     # two feet: front/back (x, y) and side (x, lift) of the near and far foot
    if fr.act == 'idle': return ((-3, 0), (2, 0)) if fr.dir in ('down', 'up') else ((0, 0), (-2, 0))
    i = fr.i
    if fr.dir in ('down', 'up'):
        D = (1, 0, -1, -2, -1, 0); return (-3, D[i]), (2, D[(i + 3) % 6])
    X = (3, 2, 0, -3, -2, 1); L = (0, 0, 0, 0, -2, -2); return (X[i], L[i]), (X[(i + 3) % 6] - 1, L[(i + 3) % 6])
def stamp(px, dst, x=0, y=0):
    for (a, b), c in px.items(): dst[a + x, b + y] = c
    return dst
def glint(px, t, start, letters='so', to='W', width=1.2, slope=.7, span=44, speed=2.4):   # a hard glint that runs over metal from the upper left; px: only letters light up
    d = ((t - start) % N) * speed - 14
    return {(x, y): to for (x, y), c in px.items() if c in letters and abs(x + 8 + (y + 24) * slope - d) < width}
def ride(t0, t, life): a = (t - t0) % N; return a / life if a < life else None
def sidehead(fr): return {p: c for p, c in headpx(fr).items()}
def mass(edge, top, bot, t, fr, tones='Wsuw', marks='curl', amp=1., lift=0., sx=5, sy=4, hem='curl', seed=1, lightx=0., cut=(.42, .86)):
    # one warm mass of wool: edge(y) -> (left, right); its rim is bumpy, the curls are only dark smiles on three planes of light
    o = set(); st = []; j = 0
    y = top + 2
    while y <= bot - 1:
        a, b = edge(y); n = max(1, round((b - a + 1) / sx)); w = (b - a + 1) / n
        for i in range(n if j % 2 else n + 1):
            x = a + w * (i + (.5 if j % 2 else 0)); x = min(max(x, a + 1.6), b - 1.6); st.append((x, y, j, i))
            for p in range(-3, 4):
                for q in range(-3, 4):
                    if (p / 2.75) ** 2 + (q / 2.55) ** 2 <= 1: o.add((round(x) + p, y + q))
        y += sy; j += 1
    R = random.Random(seed)
    if hem == 'lock':
        for x0 in range(round(edge(bot)[0]), round(edge(bot)[1]), 4):
            n = 2 + R.randrange(3)
            for q in range(-2, n + 1):
                for p in range(4 if q < n - 1 else 3 if q < n else 1): o.add((x0 + p + (q > 1), bot - 1 + q))
    for q in range(top + 1, bot - 1): o |= {(x, q) for x in range(math.ceil(edge(q)[0]) + 1, math.floor(edge(q)[1]))}
    y1 = max(q for _, q in o); out = {}
    def plane(x, q): a, b = edge(q); return .55 * (2 * (x - lightx - a) / max(1, b - a) - 1) + .75 * (q - top) / max(1, y1 - top)
    for x, q in o:
        v = plane(x, q); out[x, q] = tones[0] if v < cut[0] else tones[1] if v < cut[1] else tones[2]
    for x, q, j, i in st:
        x = round(x)
        if marks == 'curl': M = ((0, -1, 0), (1, 0, 1), (1, 1, 1), (0, 2, 1), (-1, 2, 1), (-2, 1, 0))
        else: M = tuple((round(.6 * math.sin((q + r) * .9)) + 1, r, 1 if r > -2 else 0) for r in range(-2, 3))
        for p, r, hard in M:
            if (x + p, q + r) in out: i0 = tones.index(out[x + p, q + r]); out[x + p, q + r] = tones[min(3, i0 + 1 + (hard and i0 == 0))]
    H = max(1, y1 - top)
    fin = {}
    for (x, q), c in out.items(): k = max(0, (q - top) / H); fin[x + round(amp * k ** 1.3 * beat(fr, t, 2 * k)), q + bobat(fr, t, round(k * 1.4)) - round(lift * k)] = c
    ys = {q for _, q in fin}                         # a row lost by the late step is filled from above
    for q in range(min(ys), max(ys)):
        for x in range(-30, 30):
            if (x, q) not in fin and (x, q - 1) in fin and (x, q + 1) in fin: fin[x, q] = fin[x, q - 1]
    return fin
BALL = '.WWW. WWWWs WWWWu WWWsu .uuu.'
LOCK4 = '.WWs. .WWsu WWWsu WWsu. .Wsu. .Wsu. ..su. ..u..'
PLANES = ({}, {'W': 's', 's': 'u', 'u': 'u'}, {'W': 'u', 's': 'u', 'u': 'w'})
GOLDS = ({'W': 's', 's': 's', 'u': 'o', 'H': 'W'}, {'W': 's', 's': 'o', 'u': 'u', 'H': 's'}, {'W': 'o', 's': 'u', 'u': 'w', 'H': 'o'})
def wool(edge, top, bot, t, fr, st=BALL, planes=PLANES, sx=5, sy=4, amp=1., cut=(.35, .95), jag=0):
    # curls as balls (or locks), shingled from the hem up, each in the light of its place on the whole mass
    px = rows(0, 0, st); w = max(x for x, _ in px) + 1; o = {}; ys = list(range(top, bot + 1, sy))
    for j, y in reversed(list(enumerate(ys))):
        a, b = edge(y); n = max(1, round((b - a + 1 - w) / sx)); odd = j % 2; k = (y - top) / max(1, ys[-1] - top); sw = round(amp * k * beat(fr, t, 2 * k)); by = bobat(fr, t, round(k * 1.4))
        xs = [a + (b - a + 1 - w) * i / n for i in range(n + 1)] if not odd else [a] + [a + (b - a + 1 - w) * (i + .5) / n for i in range(n)] + [b - w + 1]
        order = xs[::-1]
        for i, x in enumerate(order):
            u = (x + (w - 1) / 2 - (a + b) / 2) / max(1, (b - a) / 2); v = .6 * u + .45 * k; pl = planes[0 if v < cut[0] else 1 if v < cut[1] else 2]
            for (p, q), c in px.items(): o[round(x) + p + sw, y + q + by + (jag * ((i * 7 + j) % 3) if y == ys[-1] else 0)] = pl.get(c, c)
    for q in range(min(y for _, y in o), max(y for _, y in o)):
        X = [x for x, y in o if y == q] or [0]
        for x in range(min(X), max(X)):
            if (x, q) not in o: o[x, q] = planes[1].get('u')
    return o
RING = '.HHs. HHsso HHso. .Hsso .HHso ..Hso .HHso HHso. Hsso. .so.. ..o..'
def motes(t, shapes, seeds, life=12, rise=.9, drift=0., sway=1.):   # small drawn clusters: seeds [(x, y, t0)], shapes young to old
    o = {}
    for i, (x, y, t0) in enumerate(seeds):
        for part in (0,):
            a = (t - t0) % N
            if a >= life: continue
            g = shapes[min(len(shapes) - 1, a * len(shapes) // life)]
            o.update(rows(round(x + drift * a + sway * math.sin(a * .6 + i * 2)), round(y - rise * a), g))
    return o
def litgrass(t, spots, a='l', b='s'):                # blades of grass that catch his light, brighter and dimmer
    o = {}
    for i, (x, y) in enumerate(spots):
        s = math.sin(2 * math.pi * (t / 12 + i * .37))
        g = f'{b}.{a} .{a}.' if s > .4 else f'{a}.{a} .{a}.' if s > -.5 else f'{a}.. .{a}.'
        o.update(rows(x, y, g))
    return o
def seal(q, fr):                                     # ink where colour would touch the grass, and in lone holes
    p = kingkit.flat(q)
    for _ in range(2):
        for (x, y), c in list(p.items()):
            if c != 'k' and fr.px.get((x, y)) != c:
                for a, b in N4:
                    if (x + a, y + b) not in p: q.behind[x + a, y + b] = p[x + a, y + b] = 'k'
        for x in range(-26, 27):
            for y in range(-46, 6):
                if (x, y) not in p and all((x + a, y + b) in p for a, b in N4): q.behind[x, y] = p[x, y] = 'k'
    return q
