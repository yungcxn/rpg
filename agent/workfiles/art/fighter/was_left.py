# was_left.py: what he leaves standing: himself as a thing, paper thin, two tones and an ink edge. 1 dust and dry grass that still holds his
# shape | 2 his blue rags wound round nothing | 3 his own shadow, got up, red eyed. left() standing, tearing (tear 0..1), being born (born 0..1)
from was_man import *
PALE = set('oysWrei'); SKIN = {1: ('s', 'u'), 2: ('y', 'b'), 3: ('k', 'w')}
N_ = lambda x, y, s=0: noise2(int(x), int(y), s)
def flat(man, own_tail=True):                        # his px as light 0, dark 1, seam 2, no outer ink
    px = man.px; out = {}
    for (x, y), c in px.items():
        if c != 'k': out[x, y] = 0 if c in PALE else 1
        elif all((x + a, y + b) in px for a, b in N4): out[x, y] = 2
    return out
class Bare(Rags): wound = False
def dust(m, F, seed, t):                             # 1: the whole of him, both legs, in dust that lies in slanting drifts: sand and rust as light and dark lie on his own clothes, white only on the edge that faces the blow; no face; his back crumbles
    B = m.belt; H = m.head; px = {}; edge, rear = {}, {}; cap = lambda x, y: y < H[1] - 1 and abs(x - H[0]) < 13
    for x, y in F: edge[y] = max(x, edge.get(y, -99)); rear[y] = min(x, rear.get(y, 99))
    brim = max((y for x, y in F if cap(x, y)), default=-99); top = min(y for _, y in F)
    for (x, y), v in F.items():
        d = x - rear[y]; g = soft(x * 1.1 + seed * 7, y * 1.7, seed); trunk = H[1] - 4 < y < B[1] + 5; own = m.px[x, y]
        if d < (5 if trunk else 2) and g * 6.5 - (1.6 if trunk else 3.4) > d: continue
        drift = soft((x - y * .8) * .22 + 50, (y + x * .3) * .8 + 50, seed + 3)      # long flat streaks, down the wind
        if cap(x, y): c = 'n' if y == brim else 's' if x > H[0] and top + 2 < y < brim - 2 and drift < .62 else 'u'
        elif y < H[1] + 6 and abs(x - H[0]) < 9: c = 'u'
        else: c = 'u' if v == 2 or own in 'wug' or drift > ((.52 if own in 'yWsob' else .42) if y < B[1] else .33) or x - rear[y] < 3 and trunk else 's'
        if x == edge[y] and top + 1 < y: c = 'W'
        px[x, y] = c
    foot = max(y for _, y in F)
    for q in range(6):                               # what is off already, low, down the wind
        a = (N_(q, 5, seed) + t * .06) % 1; y0 = round(foot - 4 - q * 6); x, y = round(rear.get(y0, B[0] - 6) - 1 - a * 12), round(y0 - a * 3)
        for i in range(3 if a < .5 else 2): px[x + i, y] = 's' if i else 'u'
    return px
def worn(m, F, seed, t):                             # 1: himself, dressed as he is, at dusk: cap, coat, sleeves to the wrist, trousers, shoes, all a tone darker than his own; face and hands pale, no eyes; no ink round him; his back third is off already, in turf and dust along his way
    H = m.head; B = m.belt; px = {}; rear, edge = {}, {}; w_ = -1 if m.p.view == 'left' else 1
    for x, y in F: rear[y] = min(x, rear.get(y, 99)); edge[y] = max(x, edge.get(y, -99))
    cap = lambda x, y: y < H[1] - 1 and abs(x - H[0]) < 13; brim = max((y for x, y in F if cap(x, y)), default=-99); near = lambda P, x, y, r: any(math.hypot(x - a, y - b) < r for a, b in P)
    for (x, y), v in F.items():
        own = m.px[x, y]; f = (x - H[0]) * w_
        if cap(x, y): c = 'k' if y == brim else 'b' if own == 'y' else 'n'
        elif near(m.handat, x, y, 3.3): c = 'u' if (x, y + 1) not in F or near(m.handat[1:], x, y, 3.3) and (x, y - 1) in F else 's'
        elif y <= H[1] + 4 and -9 < f < 6.5: c = ('s' if f > 1 and y > brim + 2 else 'u') if f > -2 else 'k'
        elif near(m.footat, x, y, 4.8) and own in 'rw': c = 'r' if own == 'r' and (x, y - 1) not in F else 'w' if own == 'r' else 'k'
        elif y < B[1] + 1: c = 'k' if v == 2 else {'y': 'b', 'r': 'w'}.get(own, 'n')
        else: c = 'k' if v == 2 or own in 'nu' else 'n'
        px[x, y] = c
    for y, x in edge.items():
        for i in (0, 1):
            if px.get((x - i, y)) in ('n', 'k') and brim < y < -3 and (i == 0 or y < B[1]): px[x - i, y] = 'b'
    return flakes(px, rear, seed, t, H)
def flakes(px, rear, seed, t, H):
    out = {}; xs = [x for x, _ in px]; x0, x1 = min(xs), max(xs)
    for (x, y), c in px.items():
        body = abs(x - H[0]) < 11; d = x - rear[y]; r = N_(y // 2, 3, seed) if y % 5 else 1; k = 1 + r * 7 if body and y < -10 else r * 3      # row by row, as grass is torn: long gaps, blades between them
        if d < k - 2.5: continue
        out[x, y] = 'g' if d < k and c in 'nkb' else c
    for (x, y), c in list(out.items()):              # what came off it hangs a little behind, still in his shape
        if x - rear[y] < 9 and abs(x - H[0]) < 11 and y % 3 == (seed + 1) % 3 and N_(x // 3, y, seed) > .35: out.setdefault((x - 9, y - 1), 'n' if c in 'kn' and x % 2 else 'g')
    for q in range(8):                               # low, down the wind, longer near him
        y = -3 - q * 4; at = min((rear[b] for b in range(y - 1, y + 2) if b in rear), default=None)
        if at is None: continue
        a = (N_(q, 5, seed) + t * .06) % 1; X, Y = round(at + 1 - a * 11), round(y - a * 2); L = 5 if a < .35 else 3 if a < .7 else 2
        for i in range(L): out.setdefault((X - i, Y), 'n' if q % 3 == 0 and i < 2 else 'g')
        for i in range(L - 2): out.setdefault((X - i - 1, Y + 1), 'g')
    return out
CAPTONE = 'w'
def risen(m, F, seed, t, w_):                        # 3: his own shadow, got up: longer than he, flat, the lawn seen through its tears, from the knee down in threads that run into what still lies there
    foot = 1; H = m.head; B = m.belt; kn = B[1] * .5; big = 1.08; out = {}; cap = H[1] - 1 + .12 * abs(H[0])
    X = [round(x * big) for x, _ in F]; Y = [y for _, y in F]
    for x in range(min(X) - 1, max(X) + 2):
        for y in range(round(min(Y) * big) - 1, 2):
            u, v = round((x - y * .05) / big), round(y / big); c = F.get((u, v))
            if c is None and not any((u + i, v + j) in F for i, j in ((1, 0), (0, 1))): continue
            if y > kn: continue
            if soft(x * .45 + y * .55 + 7 * seed, y * 1.0 - x * .35, seed + 2) > .68 and H[1] * big + 6 < y: continue
            out[x, y] = 'k'
    at = sorted({x for x, y in out if kn - 2 <= y <= kn}) or [0]; n = 5      # threads: from his knees down into the ink that lies there; some are torn through
    for q in range(n):
        x0 = at[min(len(at) - 1, round((q + .5) / n * (len(at) - 1)))]; x1 = -8 + q * 4; y0 = kn - 1; gap = .35 + .5 * N_(q, 8, seed) if q % 3 == 1 else 9
        for i in range(round((foot + 1 - y0) * 2) + 1):
            k = i / 2 / (foot + 1 - y0); x = x0 + (x1 - x0) * k * k + math.sin(t * .22 + q * 1.7 + k * 3) * k * 1.2; w = (3.2 - q % 2 * 1.4) * (1 - k * .55)
            if abs(k - gap) < .09: continue
            for j in range(-3, 4):
                if abs(j / 2) <= w / 2: out[round(x + j / 2), round(y0 + i / 2)] = 'k'
    head = lambda x, y: y < H[1] * big - 2      # the cloth of his cap keeps a breath of its colour: it is his, nobody's hood
    for (x, y) in list(out):
        if head(x, y) and (x + y * 2 + 60) % 7 < 3 and all((x + i, y + j) in out for i, j in N4): out[x, y] = CAPTONE
    return out
def pool(px, t=0, seed=0):                           # what still lies: ink under him, thinning into the grass' own dark, toward the lower right as every shadow here
    out = {}
    for x, y in px:
        X, Y = round(x * .95 - y * .42), round(-y * .2) + 1; out[X, Y] = 'g' if Y > 3 + 3 * soft(X, Y, seed) or abs(x) > 13 else 'k'
    return out
ONE = [worn]
def left(level, pose, seed=0, tear=0, born=1, t=0, hot=False, lying=True, flip=False):
    """tear: 0 whole, 1 gone: it opens from the side that was struck (ahead) and flies off behind; born: 0 a line where he was, 1 he stands;
    hot: it finishes its blow, its light tone goes one up"""
    m = Quick(level, pose, Bare(level)); F = flat(m); a, b = SKIN[level]; H = m.head; px = {}; w_ = -1 if pose.view == 'left' else 1
    xs = [x for x, _ in F]; ys = [y for _, y in F]; top, foot = min(ys), max(ys)
    if level == 1: px = ONE[0](m, F, seed, t)
    elif level == 3: px = risen(m, F, seed, t, w_)
    else:                                            # 2 wound: slanting bands, each its own width, light above dark, open between
        for (x, y), v in F.items():
            q = y * 1.0 + (x - m.belt[0]) * (.42 if y < m.belt[1] else -.35); W = 5; i = math.floor(q / W); f = q - i * W; w = 3.4 + 1.3 * N_(i, 3, seed)
            if f >= w and N_(i, x // 9, seed + 5) > .45: continue
            px[x, y] = a if f < w * .5 else b
            if v == 2 and f >= 1.2: px[x, y] = 'n'
    hx, hy = round(H[0]), round(H[1] * (1.08 if level == 3 else 1))
    if level == 2:                                   # no face in it: a dark gap where it was
        for i in range(-1, 5):
            for j in range(-2, 4):
                if (hx + i * w_, hy + j) in F: px[hx + i * w_, hy + j] = 'n' if j < 2 else 'k'
    if tear:
        cx = max(xs); keep = {}
        for (x, y), c in px.items():
            d = (cx - x) / (cx - min(xs)) + (soft(x + 9, y * .7 + 30, seed) - .5) * .9
            if d > tear * 1.5 - .15: keep[x, y] = c
            elif N_(x // 4, y // 3, seed + 2) > .45 + tear * .4: s = 5 + 22 * tear * (.5 + N_(x // 4, y // 3, seed)); keep[round(x - s), round(y - s * .35 * N_(y // 3, x // 4, seed) + 3 * tear)] = c
        px = keep
    if born < 1:                                     # whole height at once, never a thing on four legs. 1 the dust closes in on him from the wind side | 2 the turns of cloth stand in the air, apart, and close up | 3 it gets up off the grass
        h = foot - top; g = .25 + .75 * born; B = m.belt
        if level == 1: px = {(x, y): c for (x, y), c in px.items() if soft(x * .8 + 11, y * 1.1, seed) < born * .72 + .012 * (x - B[0])}
        if level == 2: turn = lambda x, y: math.floor((y + (x - B[0]) * (.42 if y < B[1] else -.35)) / 5); px = {(x + round((turn(x, y) % 3 - 1) * 5 * (1 - born)), y): c for (x, y), c in px.items() if (y + (x - B[0]) * (.42 if y < B[1] else -.35)) % 5 < 1.6 + 2.6 * born}
        if level == 3: up = lambda x, y: (round(x + (foot - y) * (1 - g) * .8), round(foot - (foot - y) * g)); px = {up(x, y): c for (x, y), c in sorted(px.items())}; hx, hy = up(hx, hy)
    if level == 1 and ONE[0] is not dust: out = dict(px)
    elif level == 1:
        out = dict(px)
        for x, y in px:
            if (x, y + 1) not in px or (x - 1, y) not in px and N_(x // 2, y, seed) > .3: out[x, y] = 'n' if (x, y + 1) not in px else 'g'
    else: out = ink(px) if level == 2 else dict(px)
    if level == 2 and born == 1:                     # a loose end
        c = m.crown; B = m.belt; at = (min([x for x, y in px if abs(y - B[1]) < 3] or [-6]), B[1] + 1); z = strip([at] + [(at[0] + x, at[1] + y + math.sin(t * .5 + i) * .8) for i, (x, y) in enumerate(((-5, 1), (-9, -1), (-14, 1)))], 1.4, 2.4, 'yb'); out = {**ink(z), **out}
    if level == 3 and tear < .4:                     # two points, never alike: a wide one, a small one lower down. no slit, no line between them
        e = 'W' if hot else 'r'; out.update({(hx + (1 + i) * w_, hy - 1 + j): 'k' for i in range(-1, 5) for j in range(-1, 3)}); out.update({(hx + 1 * w_, hy - 1): e, (hx + 2 * w_, hy - 1): 'r', (hx + 1 * w_, hy - 2): 'r', (hx + 2 * w_, hy - 2): 'r', (hx + 4 * w_, hy): e})
    if level == 3 and lying: out = {**pool({p: 1 for p in F}, t, seed), **out}
    if hot and level < 3: out = {(x, y): {'s': 'W', 'u': 's', 'y': 'W', 'b': 'y'}.get(c, c) if (y > m.belt[1] + 4 if hot == 'foot' else (x - m.belt[0]) * w_ > 5) else c for (x, y), c in out.items()}      # only the limb that strikes
    return out
