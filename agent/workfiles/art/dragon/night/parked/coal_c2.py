"""coal_c2: Star Coal. He is hollow stone and one night lies behind him: cracks, wings and the print of a fist are holes onto it. The night stands still in the world, the wing moves over it; its stars flare one after another as the light runs out from his heart"""
from coal import *
WEARS = ('white', 'black', 'pink')
WIDE = .6
SOOT = False
GONE = '~'                                                               # a tongue of the base's fire: taken away again in after()
def dot(x, y, big):
    """a star: 0 two px, 1 a small cross, 2 the flare"""
    if big == 0: return {(x, y): 'W', (x + 1, y): 'y'}
    o = {(x + a, y + b): 'y' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}
    if big > 1: o = {**{(x + a * 2, y + b * 2): 'y' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}, **dict.fromkeys(o, 'W')}
    return {**o, (x, y): 'W'}
def band_at(q, x, y):
    """how far x y is from the middle of the pale band, 1 its half width"""
    if q.side: a, b = ((-46, -34), (6, -66)) if q.w else ((-42, -30), (8, -62)); d = ((x - a[0]) * (b[1] - a[1]) - (y - a[1]) * (b[0] - a[0])) / math.dist(a, b)
    else: d = y + (66 if q.w else 47) - .012 * x * x + .1 * x
    return d / 4.6 + (soft(x * .7 + 30, y * .7 + 70, 8) - .5) * .8
def stars(q):
    """the stars of a view, places of the world: (x, y, 0 small 1 one that can flare, when)"""
    o = []; step = 10 if q.lv > 1 else 9
    for i in range(-7, 8):
        for j in range(1, 11):
            s = noise(i, j, 11 + q.side + 2 * q.w)
            if s < .2: continue
            x, y = i * step + round(noise(i, j, 3) * 6) + (j % 2) * 5, -j * step + round(noise(i, j, 5) * 6); near = q.lv == 3 and abs(band_at(q, x, y)) < 1
            o.append((x, y, int(s > .62 or near), math.hypot(x, y + 24)))
    return o
SKY = {}
def night(q):
    """the night of this frame: x y of the body -> letter"""
    key = (q.lv, q.side, q.w); t = q.t % LOOP
    if key not in SKY: SKY[key] = stars(q)
    up = lift(q); lit = {}
    for x, y, can, far in SKY[key]:
        age = t - 39 - far * .42; big = 0
        if can and q.lv > 1: big = 2 if 2 <= age < 5 and q.lv > 2 else 1 if 0 <= age < 8 or 14 <= (age + 40 * noise(round(x), round(y))) % 34 < 20 else 0
        lit.update(dot(x, y, big))
    def at(x, y):
        y -= up
        if (x, y) in lit: return lit[x, y]
        a = soft(x * .3 + 60, y * .3 + 90, 3)
        if q.lv == 3:
            d = abs(band_at(q, x, y))
            if d < .5: return 'y' if soft(x * .7 + 9, y * .7 + 80, 5) > .58 else 'b'
            if d < .8: return 'b'
            if d < 1.5: return 'p'
        return 'p' if a > (.5 if q.lv > 1 else .3) else 'n'
    return at
def frame(q):
    k = (q.t, q.lv, q.side, q.w)
    if getattr(q, 'sky_', None) is None or q.sky_[0] != k: q.sky_ = (k, night(q)); q.was = {}; q.heat = {}; q.shut_ = False
    return q.sky_[1]
DIM = dict(W='y', y='b', b='p', p='n', n='k')
def lining(q, x, y, u, v, c, far):
    at = frame(q); o = at(x, y)
    if q.open < .12 and q.lv > 1:                                         # shut: the same band grown along the blades, still
        d = abs(u - .6 + .5 * (soft(x * .6 + 5, y * .6 + 40, 9) - .5)); g = soft(x * .8, y * .8 + 60, 4); o = ('y' if g > .62 else 'b') if d < .13 and q.lv > 2 else 'p' if d < .32 else 'n'
    if far and q.side: o = DIM.get(o, o)
    if not q.shut_: q.was[x, y] = o
    return o
GLASS = ('plate', 'thorn', 'fin')                                         # at 3 his slabs are the night itself, cut like glass
def hide(q, x, y, c, part):
    frame(q)
    if q.lv > 2 and part in GLASS: c = dict(A='y' if soft(x * .9, y * .9 + 30, 7) > .6 else 'b', B='p', C='n').get(c, c)
    if not q.shut_: q.was[x, y] = c
    return c
def light(q, x, y, v, part):
    frame(q)
    if part == 'flame': q.shut_ = True; return GONE
    if part == 'rim': return 'b' if v > .5 else 'p'
    if part == 'vein': return ('b' if v > .86 else 'k') if q.coat in ('black', 'violet') else 'W' if v > .7 else 'y'
    if part == 'head': return 'y' if v > .8 and q.coat in ('black', 'violet') else 'b' if v > .5 else 'p' if v > .22 else 'D'
    q.heat[x, y] = v, part; return CRACK
CRACK = '1'                                                              # a px of a crack: cracks() paints them all at once, as whole lines
def cracks(px, q):
    """few cracks, each thick and whole: where the stone is open it is open 2 px wide, its upper edge in shade, the night under it; what would be a short bit stays a quiet seam in the hide's own shade"""
    dark = q.coat in ('black', 'violet'); all_ = {p for p, c in px.items() if c == CRACK}; run = set(); quiet = 'D' if dark else 'C'
    for p in all_:
        x, y = p; v = q.heat[p][0]; m = soft(x * .3 + 7, y * .3 + 50 + 20 * q.side, 6)
        if v >= .22 and (q.lv < 2 or m > mix(.4, .3, clamp(q.glow * 2 - .5))): run.add(p)
    left = set(run)
    while left:
        bit, todo = set(), [left.pop()]
        while todo:
            x, y = p = todo.pop(); bit.add(p)
            for e in ((x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
                if e in left: left.discard(e); todo.append(e)
        if len(bit) < (3, 6, 9)[q.lv - 1]: run -= bit
    px.update({p: quiet for p in all_ - run}); wide = set()
    if q.lv > 1:
        for x, y in run:
            if q.heat[x, y][1] in ('trunk', 'leg', 'arm', 'tail') and (x, y + 1) not in run and px.get((x, y + 1)) in ('A', 'B', 'C', 'D') and px.get((x, y + 2), 'k') != 'k': wide.add((x, y + 1)); q.heat[x, y + 1] = q.heat[x, y]
    for x, y in run | wide:
        v = q.heat[x, y][0]; hot = q.glow > .6
        if (x, y) in run and (x, y + 1) in wide: c = ('b' if hot and v > .4 else 'p') if dark else 'n'
        else: c = ('y' if v > .75 and dark else 'b' if v > .55 else 'p') if hot else 'b' if dark and v > .4 else 'p'
        px[x, y] = c
def seats(q, P):
    """his own stars, from the heart outward: (x, y)"""
    n = len(P.back) - 1; at = lambda u, d: (P.back[round(u * n)][0], P.back[round(u * n)][1] - P.back[round(u * n)][2] * d); x, y = P.breast
    if q.lv == 1: return [(x - (1 if q.side else 0), y - (1 if q.side else 2))]
    if q.side: S = [(x - 1, y), at(.66, .1), at(.4, .35), at(.12, .1), (P.tail[0] + 1, P.tail[1] + 1)] if not q.w else [(x + 2, y - 3), at(.7, 0), at(.42, .3), at(.12, .1), (P.tail[0] + 1, P.tail[1] + 1)]
    else: (a, b), (c, d) = (mix(w.elbow, w.knuckle, late(q) if q.w else 0) for w in (P.near, P.far)); S = [(x, y), (a + 1, b + 3), (c - 1, d + 3), (P.tail[0], P.tail[1] + 1)]      # open, the wyvern's elbows are before his eyes
    return S if q.lv > 2 else S[:1] + S[2:3]
def own(px, q, x, y, big, wide):
    """a star on him, in a drop of night that opens and shuts round it: on light stone a bare star is only a few odd px"""
    x, y = round(x), round(y); dark = q.coat in ('black', 'violet'); r = 1.5 if dark else 2.4 * wide
    if big or not dark:
        for a in range(-2, 3):
            for b in range(-2, 3):
                k = x + a, y + b; d = math.hypot(a, b)
                if d <= r and px.get(k, 'k') != 'k': px[k] = 'n' if not dark and b < 0 and d > r - 1 else 'p'
    if dark or wide > .6: px.update({k: c for k, c in dot(x, y, big).items() if px.get(k) is not None and (dark or px[k] != 'k')})
HOLE = {True: ((4, -7), (4.6, -3), (2.6, -1), (4, 2), (1.6, 3.4), (1, 8.5), (-1.4, 4), (-3.6, 2.4), (-2.4, -1), (0, -3)), False: ((2.6, -7), (2, -2.6), (5.4, .4), (2, 2.4), (2.4, 9), (-1, 4), (-3.4, 2.6), (-2.4, -1.6), (-4.6, -4), (-.6, -3.4))}
def hollow(px, q, x, y):
    """over his heart a piece of the stone is gone: there he is open, the night behind it"""
    x, y = round(x), round(y); at = frame(q); o = {k for k in poly([(x + a, y + b) for a, b in ((u * (.5, .72, 1)[q.lv - 1], v * (.4, .6, 1)[q.lv - 1]) for u, v in HOLE[q.side])]) if px.get(k)}
    for a, b in o:
        d = math.hypot(a - x, (b - y)) + 1.5 * soft(a, b, 4); c = at(a, b); top = (a, b - 1) not in o or (a - 1, b) not in o
        px[a, b] = 'k' if top else c if c in 'Wy' and d > 3 else 'b' if d < 1.6 + 2 * q.glow else 'p' if d < 5.6 + q.glow else 'n'
def after(px, q, P):
    for p in [p for p, c in px.items() if c == GONE]:
        x, y = p
        if p in q.was: px[p] = q.was[p]
        elif any(e in q.was for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))): px[p] = 'k'
        else: del px[p]
    cracks(px, q); on = set(px); t = q.t % LOOP; S = seats(q, P); n = len(S); hollow(px, q, *S[0])
    for i, (x, y) in enumerate(S):
        slow = (t - 4 - i * 24 / n) % 48; rest = 1 if 2 <= slow < 10 else 0; go = t - 38 - i * 4
        big = 2 if 1 <= go < 5 or i == 0 and 3 <= slow < 6 else 1 if i == 0 or 0 <= go < 34 else rest
        own(px, q, x, y, min(big, 1 if q.lv == 1 else 2), 1 if i == 0 else max(bump(slow, 0, 4, 8, 12), bump(go, -1, 3, 31, 36)))
    if q.lv == 1:
        for i, (x, y) in enumerate(P.ears[:1] if q.side else P.ears): px.update(dot(round(x), round(y), 2 if 44 <= t < 47 or 58 <= t < 60 else 1 if 40 <= t < 74 else 0))
    comet(px, q, P); q.loose = {k: px.pop(k) for k in list(px) if k not in on}          # what flies is not his body: over() sets it, so his shadow stays his
# ---- what flies off him
def drop(way, n, L):
    """a falling star: a bright cross and behind it the way it came, thin, broken, gone; way(a) its place a frames ago"""
    o = {}; x0, y0 = way(0)
    for j in range(60):
        x, y = way(j * .25); d = math.hypot(x - x0, y - y0)
        if d > n: break
        k = d / max(1, n); p = round(x - x0), round(y - y0)
        if d < 1.5: continue
        o.setdefault(p, 'y' if k < .62 else 'b')
    return {**o, **dot(0, 0, 1), **(dict.fromkeys(((1, 0), (-1, 0), (0, 1), (0, -1)), 'W') if L > 1 else {})}
def falling(put, q, P):
    """stars that come off him: each is born as a glint, hangs a moment, falls on a slant in one stroke, flares in the grass and goes out there in a few sparks"""
    L = q.lv; far = (14, 26, 38)[L - 1]
    def one(age, s):
        at = (q.t - age) % LOOP; wide = 44 <= at < 72; k = noise(s, 1); out = -1 if q.side or s % 2 == 0 else 1
        if wide: x, up, v = (-4 - k * far * .8 if q.side else out * (.4 + .45 * k) * far), (16, 34, 46)[L - 1] + 8 * noise(s, 3), (.6, 1.4)
        else: x, up, v = (-(9, 17, 21)[L - 1] - 5 * k if q.side else out * ((13, 19, 24)[L - 1] + 3 * k)), (13, 20, 24)[L - 1] + 5 * noise(s, 3), (.4, .85)
        go = lambda a: max(0, a - 7) - 2.5 * (1 - math.exp(-max(0, a - 7) / 2.5)); land = 7 + up / v[1] + 2.5; a = min(age, land); laid = age - land
        way = lambda b, a=a: (x + out * v[0] * go(a - b), up - v[1] * go(a - b)); x1, h = way(0)
        if laid >= 15: return
        if laid <= 0: put(dot(0, 0, 0 if age < 2 or age > 5 else 1) if age < 7 else drop(lambda b: (way(b)[0], -way(b)[1]), min((4, 6, 7.5)[L - 1] * (1.2 if wide else 1), 1.2 * v[1] * (age - 6)), L), x1, 1, h + 1)
        elif laid < 7: put(dot(0, 0, 2 if laid < 4 and L > 1 else 1), x1, 1, 1)
        else: r = 1.5 + .35 * (laid - 7); put({(round(i * r), j): 'y' if laid < 10 else 'b' for i, j in ((-1, 0), (1, 1), (0, -1))[:3 if laid < 12 else 1]}, x1, 1, 1)
    bits(q, {1: [(4, 1), (54, 2)], 2: [(92, 1), (26, 2), (47, 3), (55, 4)], 3: [(88, 1), (6, 3), (24, 2), (45, 5), (49, 8), (53, 9), (58, 12)]}[L], 80, one)
def over(put, q, P): falling(put, q, P); q.loose and air(put, q, q.loose, 0, 0)
def breath(px, q, P): pass                                                # painted by after(), over the hole in his breast
def comet(px, q, P):
    """a comet: from the side it leaves the jaws with a long tail and bursts into stars; from the front it comes at us"""
    L = q.lv; t = q.t % LOOP - 45; x0, y0 = P.mouth; long = (10, 18, 27)[L - 1]; a = rad(P.aim); c, s = math.cos(a), -math.sin(a); end = 11
    if t < 0: return
    if q.side:
        way = lambda u: (x0 + c * (4 + long * (1 - .84 ** max(0, u)) * 1.1), y0 + s * (4 + long * (1 - .84 ** max(0, u)) * 1.1) + .012 * max(0, u) ** 2)
        if t < end:
            h = way(t); r = (.9, 1.4, 2)[L - 1]; b = mix(way(t - 7), h, clamp((t - 5) / 9))
            for k, col in ((1.35, 'p'), (1, 'b'), (.62, 'y')): px.update(tube([(*mix(h, b, .75 * k + .2), .3), (*mix(h, b, .4 * k), r * k * .6), (*h, r * k)], col * 2, n=6))
            px.update(dot(round(h[0]), round(h[1]), min(2, L - 1 + (t % 4 < 2))))
        mx, my = way(end)
    else:
        mx, my = x0 + .5, y0 + 4
        if t < end:
            k = (.4 + .6 * snap(t, 0, 5)) * (1 if t % 4 < 2 else .8); r = (4, 7, 11)[L - 1] * k
            for wide, l, col in ((3.4, 1.12, 'k'), (2.6, 1, 'p'), (1.6, .86, 'b'), (.9, .7, 'y')):
                for d in (0, 90, 180, 270): px.update(tube([(mx, my, wide * (.6, .85, 1.1)[L - 1]), (mx + math.cos(rad(d)) * r * l, my + math.sin(rad(d)) * r * l, .3)], col * 2, n=6))
            px.update(dot(round(mx), round(my), min(2, L)))
    for i in range((3, 5, 7)[L - 1]):
        age = t - end - i * .4
        if not 0 <= age < 13 + 3 * noise(i, 9): continue
        d = rad(P.aim + (i - (1, 2, 3)[L - 1]) * (34 if L > 1 else 50)) if q.side else rad(188 + i * 164 / (2, 4, 6)[L - 1]); go = (1 - .8 ** age) * (6, 9, 13)[L - 1] * (.6 + .7 * noise(i, 4))
        px.update(dot(round(mx + math.cos(d) * go * (1 if q.side else 1.8)), round(my - math.sin(d) * go * .8 + .05 * age * age), 1 if age < 8 and L > 1 else 0))
def trace(q, age, seed):
    """the print of his fist: for a moment the ground is a hole onto the night as well; it closes from its rim, a star is left"""
    L = q.lv; life = (20, 28, 38)[L - 1]
    if age >= life: return {}
    k = min(1, .35 + age / 4) * (1 - ease(age, life * .35, life * .85)); rx, ry = (4.5, 7, 9.5)[L - 1] * k, (1.8, 2.6, 3.4)[L - 1] * k; o = {}
    for x in range(-11, 12):
        for y in range(-4, 5):
            d = math.hypot(x / max(rx, .4), y / max(ry, .4)) + (soft(x + seed * 5, y, 2) - .5) * .5
            if d < 1: o[x, y] = 'p' if d > .62 else 'n'
    for i, (x, y) in enumerate(((3, 1), (-4, 0), (0, -1), (6, 0))[:L + 1]):
        if (x, y) in o or i == 0: o.update({p: c for p, c in dot(x, y, 1 if (age + i * 5) % 14 < 5 and L > 1 else 0).items() if p in o or i == 0})
    return o
