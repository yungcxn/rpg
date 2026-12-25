# himself_parts.py: the seven parts that can lead, drawn small on the settled body, and the ways one hands over to the next; the way back to the man
from himself_fx import *
from himself_fx import put as put_
NAMES = ('dust', 'gullet', 'wings', 'tail', 'clay', 'storm', 'fire')
SAYS = dict(dust='the mane: dust', gullet='the gullet: iron', wings='the wings: hooks', tail='the tail: plates', clay='the paws: red clay', storm='the horns: storm', fire='the heart: his fire')
AT_ = dict(dust='nape', gullet='jaws', wings='wrist', tail='tail1', clay='near', storm='horn', fire='belly')
def bits_(way, x, y, tone='W'): o = {}; [o.update({(math.floor(x) + a, math.floor(y) + b): tone}) for a, b in way]; return o
def tail(px, q, p, g, L, t):
    T = red.crv(p.tail); n = len(T)
    if L == 1: x, y, _ = T[-6]; red.lay(px, red.mass([(x, y, 2.7), (x - 1, y - 1, 2.3)], 'rwk')); red.lay(px, red.mass([(x - .5, y - 1.5, 1.7), (x - 2, y - 5 * g, 1), (x - 1.5, y - 8 * g, .4)], 'suw'))
    if L > 1:
        for j in range(6):
            i = round(n * (.3 + .125 * j)); i = min(i, n - 2); x, y, r = T[i]; a, b, _ = T[max(0, i - 4)]; d = math.hypot(x - a, y - b) or 1; ux, uy = (x - a) / d, (y - b) / d; nx, ny = (-uy, ux) if ux > 0 else (uy, -ux); h = (5.5, 7, 7.5, 7, 6, 5)[j] * g * (1.12 if L == 3 else .95) + .7 * math.sin(t * .9 + j * 1.7) * (t % 40 < 9)
            red.lay(px, red.mass([(x, y, 2.3), (x + nx * h * .55 + ux * 1.4, y + ny * h * .55 + uy * 1.4, 1.5), (x + nx * h + ux * 3, y + ny * h + uy * 3, .4)], 'suw' if L == 2 else 'rwk', (-.1, -.9))); L == 3 and px.update({(round((x + nx * 2) * red.K[0]) + m, round((y + ny * 2) * red.K[1])): 'so'[m] for m in (0, 1)})
    if L == 3:
        x, y, _ = T[-8]
        for s in (1, -1): red.lay(px, red.mass([(x, y, 2), (x - 4 - s, y - 3 - s * 3 * g, 1.5), (x - 6 - 2 * s, y - 6 - s * 6 * g, .4)], 'rwk')); px.update(bits_([(0, 0), (-1, -1), (-2, -1 - s)], x - 2, y - 2 - s, 's' if t // 7 % 3 else 'o'))
def storm(px, q, p, g, L, t):
    H = p.horn; (x1, y1, _), (x0, y0, _) = H[-1], H[-2]; d = math.hypot(x1 - x0, y1 - y0) or 1; ux, uy = (x1 - x0) / d, (y1 - y0) / d; K = red.K; long = (3, 6, 6)[L - 1] * g
    x, y = H[-2][0], H[-2][1] - q.h; red.lay(px, red.mass([(H[0][0], H[0][1] - q.h, 1.9), (x, y, 1.7), (x1, y1 - q.h, 1.2), (x1 + ux * long, y1 + uy * long - 2.5 * g - q.h, .5)], 'suw', (-.35, -1.1)))
    if L > 1: red.lay(px, red.mass([(x1 + 1, y1 - q.h, 1.2), (x1 + 2.5, y1 - 3 * g - q.h, .9), (x1 + 4.5, y1 - 6.5 * g - q.h, .4)], 'suw', (-.35, -1.1)))
    k = t % (26, 15, 7)[L - 1]
    if k < 4 and g > .7:                            # a snap runs from the horn's point down the mane
        N = red.crv([(x1 + ux * long, y1 + uy * long - 2, 0), *[(a - 3, b - 4, 0) for a, b, _ in p.neck[::-1]], (p.trunk[1][0], p.trunk[1][1] - 6, 0)], 5); n = (6, 10, 16)[L - 1]; i0 = k * n // 3 if L < 3 else 0; o = {}
        for i in range(i0, min(len(N), i0 + n)): a, b, _ = N[i]; z = (0, 2, -1, 1, -2)[(i + t) % 5]; o[round(a * K[0]) + z, round(b * K[1])] = 'W'; o[round(a * K[0]) + z, round(b * K[1]) + 1] = 'W' if i % 2 else 's'
        px.update({(a + 1, b): 'k' for a, b in o if (a + 1, b) not in o}); px.update(o)
def dust(px, q, p, g, L, t):                        # the mane stands off him heavy with it, blade over blade
    N = red.crv(p.trunk + p.neck, 8)
    for j in range(6): x, y, r = N[round((.12 + .165 * j) * (len(N) - 1))]; a = (-(.75 + .16 * j), -(1.15 - .13 * j)); w = .8 * math.sin(t * .2 + j); ln = (8, 10, 11)[L - 1] * g; red.lay(px, red.leaf((x + 1, y), (x + a[0] * ln + w, y - r * .5 + a[1] * ln), 6.4, -1.6, 'urw' if j % 2 else 'ruw', (.12, -.5)))
def threads(px, q, p):                              # and runs out of it in threads down his flank
    me = q.me; g = me.lead['dust'][0]; t = me.c.t; L = me.level; N = red.crv(p.trunk + p.neck, 8); K = red.K
    if g < .5: return
    for j in range(3 + L):
        x, y, r = N[round((.1 + .8 * j / (2 + L)) * (len(N) - 1))]; x = round((x - 1 + j % 2 * 2) * K[0]); top = round(y * K[1]); fall = (t * 1.5 + j * 13) % 38
        for i in range(10):
            v = round(top + fall - i)
            if top <= v <= 0: z = x + (0, 0, 1, 1)[(v + j) // 2 % 4]; px[z, v] = 'k' if i == 9 else 'u' if i < 5 else 'w'; i < 3 and px.update({(z + 1, v): 'u'})
def gullet(px, q, p, g, L, t):
    K = red.K; x, y, _ = p.neck[-1]; b = .5 * math.sin(t * .13); red.lay(px, red.mass([(x - 3, y + 6, 2.2), (x + .5, y + 7.5 + b, 3.6 * g), (x + 4, y + 5.5 + b, 3.2 * g), (x + 6.5, y + 2.5, 1.6)], 'suw' if L > 1 else 'ruw', (-.05, -.8))); X, Y = round((x + 1) * K[0]), round((y + 7) * K[1])
    if g > .6: px.update(bits_([(-2, 0), (-1, 1), (3, 1), (4, 1), (1, 3), (2, 3)], X, Y, 'w')); hot = 'o' if math.sin(t * .13) > 0 else 's'; px.update(bits_([(0, 0), (1, 0), (0, 1), (1, 1), (2, 0)], X, Y, hot))
    hx, hy = round(p.head[0] * K[0]), round((p.head[1] - q.h) * K[1])
    for i, h in ((8, 2), (11, 3), (13, 2)): px.update({(hx + i, hy + 7 + m): 'W' if m < h - 1 else 's' for m in range(round(h * g))})
def wings(px, q, p, g, L, t):
    K = red.K; x, y = p.wrist; red.lay(px, red.mass([(x, y, 2), (x - 1 * g, y - 5 * g, 1.7), (x + 2.5 * g, y - 9 * g, 1.2), (x + 6 * g, y - 8.5 * g, .4)], 'suw', (-.2, -1)))
    for i, (a, b) in enumerate(p.tips):
        for v in (.42, .7)[:1 + (i < 2)]: X, Y = round(lerp(x, a, v) * K[0]), round(lerp(y, b, v) * K[1]) + 1; g > .5 and px.update({**bits_([(-1, 0), (2, 0), (0, -1), (1, 1)], X, Y, 'k'), **bits_([(0, 0), (1, 0)], X, Y, 's' if (t // 6 + i) % 4 else 'o')})
def clay(px, q, p, g, L, t):
    S = p.trunk[-1]; dx, up = q.me.m['fn']
    for j, (a, b, r) in enumerate(((.4, -4, 2.9), (0, -8, 3.2), (-1, -12.5, 3.5))):
        if g * 3.2 > j: x, y = S[0] + a + dx * .8, b - up; red.lay(px, red.mass([(x - 1.2, y + 1, r * .8), (x + 1.2, y + .4, r * .8), (x + .6, y - 1.8, r * .66)], 'suw', (-.12, -.9))); X, Y = round(x * red.K[0]), round(y * red.K[1]); px.update(bits_([(0, -1), (1, 0), (0, 1), (0, 2)] if j % 2 else [(-1, -1), (-1, 0), (0, 1), (1, 2)], X, Y, 'k'))
    y = -9 + (t * .7) % 22
    if t // 31 % 2 and y < 0: px.update(bits_([(0, 0), (1, 0), (0, 1)], S[0] * red.K[0] + 6, y, 'u'))
def fire(px, q, p, g, L, t):                        # ribs from the throat to the breast, the light stands between them and climbs with every beat
    K = red.K; S = p.trunk[-1]; N = red.crv([(S[0] + 2, S[1] + 6, 0), (S[0] + 3, S[1] + 1, 0), (p.neck[1][0] + 1.5, p.neck[1][1] + 3, 0), (p.neck[2][0] + 1.5, p.neck[2][1] + 2.5, 0)], 7); m = 4 + L
    for j in range(m):
        x, y, _ = N[round(j / (m - 1) * (len(N) - 1))]; X, Y = round(x * K[0]), round(y * K[1]); on = math.sin(t * .2 - j * .8); w = round((4.5 - .35 * j) * g)
        for i in range(-w, w + 1):
            v = Y + round(abs(i) ** 1.5 * .22)
            for d_, c in ((0, 'W' if on > .75 and abs(i) < 2 else 's' if on > -.2 and abs(i) < w - 1 else 'o'), (1, 'o' if on > .3 and abs(i) < w - 1 else 'r'), (2, 'k')):
                if (X + i, v + d_) in px: px[X + i, v + d_] = c
HOOK = dict(dust='tail', gullet='head', wings='wing', tail='tail', clay='arm', storm='head', fire='wing'); DRAW = dict(dust=dust, gullet=gullet, wings=wings, tail=tail, clay=clay, storm=storm, fire=fire)
STANCE = dict(tail=dict(tail=.75), wings=dict(wing=.4), storm=dict(mane=.35, head=(0, -1)), dust=dict(mane=.3), gullet=dict(head=(1, 1)), clay={}, fire={})
def parted(me, first):
    """me.lead {name: [how far it is there, how hot 1 .. 0, -1 gone out]}"""
    me.lead = {n: [float(n == first), 0.] for n in NAMES}
    for n in NAMES:
        def go(px, q, p, n=n):
            g, hot = me.lead[n]
            if g <= .06: return
            was = dict(px); DRAW[n](px, q, p, g, me.level, me.c.t)
            if hot: px.update({k: (v if v == 'k' else ('W' if hot > .6 else 's' if v in 'rusW' else 'o') if hot > 0 else {'s': 'w', 'W': 'w', 'o': 'w', 'u': 'w', 'r': 'w'}.get(v, 'k')) for k, v in px.items() if was.get(k) != v and (hot < 0 or hot > .25 or v in 'suW')})
        me.part(HOOK[n], go)
    me.part('wing', threads); stance(me)
def stance(me):
    m = dict(gait.REST)
    for n, (g, _) in me.lead.items():
        for k, v in STANCE[n].items(): m[k] = tuple(a + b * min(1, g) for a, b in zip(m[k], v)) if isinstance(v, tuple) else m[k] + v * min(1, g)
    me.rest = m
def grow(me, n, k, over=1.25): me.lead[n][0] = max(0, k + (over - 1) * math.sin(math.pi * F.clamp(k)) * 1.3); stance(me)
def run_(me, A, B, n, back=0):                      # the light runs along him from part to part, under his hide: a seam that opens ahead and closes behind
    c = me.c; t0 = c.t; way = red.crv([(*A, 0), *[(*me.spot(v), 0) for v in (('belly', 'chest') if A[0] < 0 < B[0] else ('chest', 'belly') if B[0] < 0 < A[0] else ())], (*B, 0)], 12); N = len(way)
    def d(px, m):
        k = (c.t - t0) / n
        if not 0 <= k < 1.3: return px
        q = k if not back else (k / .55 if k < .55 else 1); hi, lo = round(N * min(1, q)), round(N * max(0, q - .5)); o = {}
        for i in range(lo, hi):
            x, y, _ = way[i]; x, y = round(x) + (0, 1, 1, 0, -1)[i // 3 % 5], round(y); u = (i - lo) / max(1, hi - lo)
            if (x, y) in px: o[x, y] = 'W' if u > .75 else 's' if u > .4 else 'o'; u > .5 and o.setdefault((x, y + 1), 's' if u > .75 else 'o'); u > .8 and o.setdefault((x + 1, y), 's')
        glow = {(x + a, y + b) for x, y in o for a in (-2, -1, 0, 1, 2) for b in (-2, -1, 0, 1, 2) if abs(a) + abs(b) < 4}; px = {k_: ('o' if v == 'r' else 'r' if v == 'w' else v) if k_ in glow else v for k_, v in px.items()}
        return {**px, **{(x + a, y + b): 'k' for x, y in o for a, b in ((-1, 0), (0, -1)) if (x + a, y + b) in px}, **o}
    me.post.append(d)
def rest_to(me, n, how='both'): yield from me.play(Key(me.rest, n, how=how)); me.m = dict(me.rest); me.calm = True
def shake_(me, a, b):
    """like a wet beast: the old part flies off as dust, the new one rises out of it"""
    c = me.c; x, y, up = me.at(AT_[a]); yield from me.play(Key(dict(me.rest, chest=(-1, 2.5), head=(-2, 3), hip=(0, 1)), 4, how='both'))
    c.puff_dust(x - 2, me.y + 2, 11, -1, 1, 20, 1.2, 3, max(0, up - 8)); c.burst('dirt', x, me.y + 1, up, 9, 2.4, lift=1.6, shape='chip', rest=16, glow=False)
    for i in range(10):
        s = math.sin(i * 2.2) * (1 - i / 14); grow(me, a, max(0, 1 - i / 4), 1); i > 3 and grow(me, b, F.ease(i, 3, 9)); me.m = {**me.rest, 'chest': (1.8 * s, 1.5), 'head': (-2.6 * s, 2 + 2.6 * abs(s)), 'hip': (-1.4 * s, .8), 'flap': 4 * s, 'mane': .5 * abs(s), 'swing': -5 * s, 'wing': .25}; i % 2 == 0 and c.bit(me.x + random.uniform(-14, 14), me.y + 1, 22, 2.6 * s, 0, 1.6, .2, 24, 'rruw', shape='flake', rest=8, glow=False)
        if i == 4: x, y, up = me.at(AT_[b]); c.puff_dust(x, me.y + 2, 8, 1, 1, 14, 1, 3, max(0, up - 6))
        yield
    me.lead[a][0] = 0; grow(me, b, 1); yield from rest_to(me, 4)
def seams_(me, a, b, L=2):
    """the light goes out in one part, runs along his seams to the next, wakes it"""
    c = me.c; A, B = me.spot(AT_[a]), me.spot(AT_[b]); n = 9; me.lead[a][1] = 1; yield; yield; me.lead[a][1] = -1
    if L == 1: run_(me, A, F.mix(A, B, .45), 6, 0); yield from me.play(Key(dict(me.rest, head=(-2, 2)), 9, how='both')); c.burst('ember', me.x, me.y + 1, 12, 3, 1.2, lift=1, life=9); yield from me.play(Key(dict(me.rest, chest=(0, 2), head=(1, 4)), 5, how='both')); n = 7
    run_(me, A, B, n)
    if L == 3: run_(me, me.spot('jaws'), B, n); sear(c, me.x, me.y + 1, 30, 6, 34); R = rays(8, 40, 6); t0 = c.t; c.each.insert(0, lambda sc, t: t - t0 < 30 and turf(sc, R, F.snap(t - t0, 0, 9), 1 - (t - t0) / 24, me.x, me.y + 1))
    P = [Key(dict(me.rest, hip=(0, -1.5), hot=2), 3, how='both'), Key(dict(me.rest, chest=(0, -2), hot=2, wing=.25), 3, how='both'), Key(dict(me.rest, head=(1, -3), hot=2, wing=.2), 3, how='both')]; i = 0
    for _ in me.play(*(P if A[0] < B[0] else P[::-1])): i += 1; grow(me, a, max(0, 1 - i / 6), 1); yield
    me.lead[a] = [0., 0.]; x, y, up = me.at(AT_[b]); c.jolt = 1 + L; c.burst('ember', x, me.y + 1, up, 5 + 3 * L, 2.2, lift=1.4, life=15); c.lit(me.x, me.y, 26 + 6 * L, 6)
    for i in range(7): grow(me, b, F.ease(i, -1, 4), 1.35); me.lead[b][1] = 1 - i / 7; me.m = {k: tuple(lerp(u, w, .3) for u, w in zip(v, me.rest[k])) if isinstance(v, tuple) else lerp(v, me.rest[k], .3) for k, v in me.m.items()}; yield
    me.lead[b][1] = 0; yield from rest_to(me, 3)
def turned(me):                                     # his head over his own shoulder: me.look 0 ahead .. 1 behind him
    me.look = 0.; own = red.HEADS[2, True]; back = tuple('\n' + '\n'.join(r[::-1].rjust(16, '.') for r in (l.ljust(16, '.') for l in v.split())) for v in own)
    def shape_(o, m, me):
        k = me.look
        if k: o['neck'] = [o['neck'][0], *[(*F.mix(v[:2], w, k), v[2]) for v, w in zip(o['neck'][1:], ((4.5, -27), (-1, -31.5)))]]
        if k: o['mane'] *= 1 - .6 * k; to = (-14, -36) if k >= .5 else (0, -35); o['head'] = F.mix(o['head'], to, k); o['horn'] = [(*F.mix(v[:2], w, k), v[2]) for v, w in zip(o['horn'], ((-3, -34), (3, -38), (8, -39.5), (11, -42)))] if k >= .5 else [(x + (o['head'][0] - 5) * .8, y + (o['head'][1] + 30) * .8, r) for x, y, r in o['horn']]
        red.HEADS[2, True] = back if k >= .5 else own
    me.shapes.append(shape_); me.part('head', lambda px, q, p: red.HEADS.__setitem__((2, True), own))
def breath_(me, a, b):
    """he turns to the part and blows it hot"""
    c = me.c; behind = b in ('tail', 'wings', 'fire'); low = b in ('clay', 'gullet'); old = me.lead[a]; me.calm = False
    if behind: ks = [Key(dict(me.rest, chest=(-1, 0), head=(-2, -2)), 7, how='both')]
    else: ks = [Key(dict(me.rest, chest=(-1, 2.5), head=(-5, 9)) if low else dict(me.rest, chest=(-1, -1.5), head=(-3, -5), mane=.6), 7, how='both')]
    i = 0
    for _ in me.play(*ks): i += 1; me.look = EASE['both'](i / 7) if behind else 0; old[1] = -1 if i > 3 else 0; grow(me, a, 1 - .5 * i / 7, 1); yield
    me.m['grin'] = 1; t0 = c.t; c.jolt = 1
    def jet(sc, t):
        k = t - t0
        if not 0 <= k < 13: return
        s = me.spot('jaws') if not behind else (me.p.head[0] * red.K[0] + 1, (me.p.head[1] + 8.5) * red.K[1]); e = me.spot(AT_[b]); e = e if b != 'storm' and b != 'dust' else (e[0] - 4, e[1]); d = math.dist(s, e) or 1; ux, uy = (e[0] - s[0]) / d, (e[1] - s[1]) / d; rise = 10 if b in ('storm', 'dust') else 2; px = {}; hi, lo = F.snap(k, -1, 4), F.ease(k, 6, 13)
        for j in range(round(d * 2) + 14):
            v = j / (d * 2)
            if not lo <= v <= hi * 1.2: continue
            w = 1.2 + 5.2 * min(1, v) * (1 - .5 * max(0, v - 1) * 5 * .5); mx, my = s[0] + ux * d * v, s[1] + uy * d * v - rise * 4 * v * (1 - v) * (v < 1)
            for m in range(-round(w * 2), round(w * 2) + 1):
                z = m / 2 / w; n = red.grain(v * 5 - k * .8, z * 2 + 9, 4); h = 1.15 - abs(z) - .45 * v + (n - .5) * 1.3 - .5 * lo
                if h > 0: X, Y = math.floor(mx - uy * m / 2 + .5), math.floor(my + ux * m / 2 + .5); px[X, Y] = 'W' if h > 1.05 else 's' if h > .62 else 'o' if h > .3 else 'r' if h > .12 else 'w'
        put_(c, sc, fd.mend({p: v for p, v in px.items() if p[1] < 3}, 6), me.x, me.y, z=3)
    c.each.append(jet)
    for i in range(12):
        grow(me, a, max(0, .5 - i / 8), 1); grow(me, b, F.ease(i, 3, 10)); me.lead[b][1] = F.ease(i, 1, 4) - .3 * F.ease(i, 9, 12); me.m['head'] = (me.m['head'][0] + .35 * math.sin(i * 1.4), me.m['head'][1]); me.m['hot'] = 2; me.m['grin'] = float(i < 10); i % 3 == 0 and c.rise_('ember', me.x + me.spot(AT_[b])[0], me.y + 1, -me.spot(AT_[b])[1], 1, 4, .8, 16); yield
    me.lead[a] = [0., 0.]; i = 0
    for _ in me.play(Key(dict(me.rest, hot=1), 7, how='both')): i += 1; me.look = 1 - EASE['both'](i / 7) if behind else 0; me.lead[b][1] = .7 - .1 * i; yield
    me.look = 0; me.lead[b][1] = 0; me.m = dict(me.rest); me.calm = True
def swap(way, rule):
    def scene(L):
        c = Stage(); me = Him(c, 100, 86, L); parted(me, 'dust'); turned(me)
        def g():
            strip.say(rule); yield from me.stand(8)
            for a, b in zip(NAMES, NAMES[1:] + NAMES[:1]): strip.say(SAYS[b]); yield from way(me, a, b); yield from me.stand(8)
        return reel(c, g())
    return scene
def ages(L):
    """one change of weapon at each age: the tail hands over to the horns"""
    c = Stage(); me = Him(c, 100, 88, L); parted(me, 'tail')
    if L == 3:                                      # the storm of the grown one: dust hangs over his back and flickers
        def cloud_(sc, t):
            g = me.lead['storm'][0]
            if g <= .1: return
            o = red.torn((-30, 26, 26), lambda x, up: 1.12 - (abs(x) / (25 * g)) ** 2.2 - (abs(up - 11 - 3 * math.sin(x * .16 + 1)) / (4 + 5.5 * red.grain(x / 6 + t * .04, 1, 2) * g)) ** 2, 0, (3.2, 7), -t * .3, 5, 0); k = t % 25; o = fd.mend({q: 'k' if v == 'w' else 'w' if q[1] > -12 else 'u' for q, v in o.items()}, 9)
            if k < 4 and g > .8:                    # it lights from within and comes down to the horns
                o = {q: ('s' if v == 'u' else 'o' if v == 'w' else v) if abs(q[0] - 4) < 13 - 2 * k else v for q, v in o.items()}; x = 6; f = {}
                for y in range(-7, 10): x += (1, 1, 1, -2, 1, 2, -1)[(y + t // 2) % 7]; f.update({(x, y): 'W', (x + 1, y): 's'})
                o.update({(x + a, y): 'k' for x, y in f for a in (-1, 1)}); o.update(f)
            put_(c, sc, o, me.x - 6, me.y, 40, z=-1)
        c.each.append(cloud_)
    def g():
        strip.say(('the whelp: a thorn on its tail', 'half grown: a ridge of plates', 'a young adult: a split tail, lit')[L - 1]); yield from me.stand(26); strip.say(('one spark. it has to try twice', 'the light runs through him to the horns', 'from both ends at once, the turf cracks')[L - 1]); yield from seams_(me, 'tail', 'storm', L); strip.say(('the horns snap now and then', 'forked horns, sparks down the mane', 'and a storm hangs over his back')[L - 1]); yield from me.stand(40)
    return reel(c, g())
SWAPS = dict(swap_a=swap(shake_, 'he shakes the old one off'), swap_b=swap(seams_, 'the light runs to the next part'), swap_c=swap(breath_, 'he blows the next part hot'), ages=ages)
def back_a(L):
    """the fire goes out, he is a crust, it falls off the man"""
    c = Stage(); X, Y = 100, 86; me = Him(c, X, Y, L); man = Man(c, X, Y, 'right'); man.hidden = True; cut = [-60.]; W = rays(7, 26, 3); n = [0.]
    def out_(px, m):
        o = {}
        for (x, y), v in px.items(): e = cut[0] + 5 * red.grain(y / 3, x / 5, 3) - x; o[x, y] = v if e < 0 else 'o' if e < 1.5 and v != 'k' else {'k': 'k', 'w': 'k', 'r': 'w', 'u': 'w', 's': 'u', 'o': 'k', 'W': 'k'}.get(v, v)
        if n[0]:
            for way in W: o.update({q: 's' if i % 4 else 'W' for i, (a, b) in enumerate(way[:round(len(way) * n[0])]) for q in ((a, round(b * 1.8) - 15),) if q in o})
        return o
    me.post.append(out_)
    def g():
        strip.say('the dragon'); yield from me.stand(14); strip.say('the fire goes out of him, from the tail on'); me.calm = False; m0 = dict(me.m); i = 0
        for _ in me.play(Key(dict(head=(1, 5), chest=(0, 2), hip=(0, 1), wing=-.1), 15, how='both')): i += 1; cut[0] = lerp(-34, 34, i / 14); i % 3 == 0 and c.rise_('uuww', X + cut[0], Y, 18, 2, 4, .7, 26, glow=False); yield
        strip.say('only a crust is left'); yield from wait(6)
        for k in (.35, .7, 1): n[0] = k; c.jolt = 2; me.tremble = 1; c.burst('ember', X, Y + 1, 14, 3, 1.4, lift=1, life=9); yield from wait(3)
        n[0] = 0; me.tremble = 0; strip.say('it falls off the man'); shatter(c, me, 20, 1.9, None, 1.5, 26, 4); c.jolt = 5; c.puff_dust(X - 12, Y + 2, 8, -1, 1, 18); c.puff_dust(X + 12, Y + 2, 8, 1, 1, 18); man.hidden = False; man.live = False; man.act = 'hurt'; yield from wait(7); man.shake = 1; yield from wait(4); man.shake = 0; man.live = True; man.act = 'idle'; yield from wait(26)
    return reel(c, g())
def back_b(L):
    """the wings hang, close over his back and are cloth"""
    c = Stage(); X, Y = 100, 84; me = Him(c, X, Y, L, 'up'); man = Man(c, X, Y, 'up'); man.hidden = True; M = dict(on=0, w=24., h=30., shut=0., cloth=0.)
    def mantle(sc, t):
        if not M['on']: return
        px = {}; w, h, k = M['w'], M['h'], M['shut']; old = red.K[:]; red.K[:] = 1, 1, 1; n = 5
        for s in (-1, 1):
            for j in range(n):                      # his own blades, from the shoulder to the hem, the outer ones first; shut they lie edge to edge
                v = 1 - j / (n - 1); a = (s * w * .3 * v, -h + 2 * v); b = (s * w * lerp(1.15 + .15 * j, .04 + .92 * v, k), lerp(-h * .55 * v - 2, -1 + 1.5 * math.sin(j * 2 + (t * .4) * (1 - k)) * (1 - M['cloth']), k)); red.lay(px, red.leaf(a, b, lerp(6.5, max(4.5, w * .62), k), s * -2 * (1 - k), 'rwk', (-.3 if s < 0 else -.02, -1.05)), ink='k')
        red.K[:] = old; px = {q: v for q, v in px.items() if q[1] <= 1}; put_(c, sc, px, X, Y, z=3)
    c.each.append(mantle)
    def to(n, how='both', **k):
        a = {i: M[i] for i in k}
        for i in range(n): q = EASE[how]((i + 1) / n); M.update({j: lerp(a[j], v, q) for j, v in k.items()}); yield
    def g():
        strip.say('the dragon, from behind'); yield from me.stand(14); strip.say('his wings hang'); yield from me.play(Key(dict(hang=.8, head=(0, 4), chest=(0, 3), tail=-.3), 9, how='both')); yield from wait(3); M['on'] = 1; strip.say('they close over his back'); yield from to(7, 'into', shut=1.); me.hidden = True; c.jolt = 3; c.puff_dust(X - 16, Y + 2, 7, -1, 1, 16); c.puff_dust(X + 16, Y + 2, 7, 1, 1, 16); yield from wait(3)
        strip.say('and are cloth'); man.live = False; man.act = 'idle'; yield from to(5, 'into', w=12., h=23., cloth=1.); man.hidden = False; man.z = 2; yield from to(5, 'out', w=7.5, h=14.); M['on'] = 0; man.lift = 0; man.live = True; c.puff_dust(X, Y + 3, 5, 1, 1, 12); yield from wait(26)
    return reel(c, g())
def back_c(L):
    """he breathes himself out"""
    c = Stage(); X, Y = 74, 88; me = Him(c, X, Y, L); man = Man(c, X + 62, Y - 2, 'right'); man.hidden = True; line = [-60.]; S = dict(t0=None)
    def gone_(px, m):
        if line[0] < -50: return px
        o = {}
        for (x, y), v in px.items():
            e = x + 9 * (red.grain(x / 5, y / 4, 6) - .5) - line[0]
            if e > 0: o[x, y] = v if e > 4 else 'u' if e < 1.3 else 'w' if v != 'k' else 'k'
        return o
    me.post.append(gone_)
    def breath(sc, t):
        if S['t0'] is None: return
        a = t - S['t0']; k = F.snap(a, 0, 14); go = F.ease(a, 20, 44)
        if a < 44: x0, x1 = 24 + 26 * F.ease(a, 14, 34), 28 + 54 * k + 10 * go; mid, w = (x0 + x1) / 2, (x1 - x0) / 2 + 6; h = 9 + 19 * F.ease(a, 2, 14); put_(c, sc, pall(a, w, h * (1 - .45 * go), 12, F.ease(a, 24, 40), .85 * go, -.7, mid), X, Y + 3, 0, z=4)
        if a < 12: e = me.spot('jaws'); put_(c, sc, {(x, y): 'r' if red.grain(x / 5 - a, y / 2, 3) < .55 else 'w' for x in range(round(e[0]) - 1, round(e[0]) + 16) for y in range(-34, 0) if abs(y - e[1] - (x - e[0]) * .5) < 1.5 + (x - e[0]) * .5 + 2 * red.grain(x / 3, a, 5) and (x - e[0]) > (a - 6) * 3}, X, Y, z=5)
    c.each.append(breath)
    def g():
        strip.say('the dragon'); yield from me.stand(12); strip.say('he draws breath'); yield from me.play(Key(dict(chest=(-2, -2), head=(-4, -5), wing=.35, mane=.3, hot=2), 8, how='both')); strip.say('and breathes himself out'); S['t0'] = c.t; c.jolt = 2; i = 0
        for _ in me.play(Key(dict(chest=(2, 2), head=(5, 3), grin=1, wing=-.3, hot=2), 3, how='out'), Key(dict(chest=(2, 2.5), head=(5, 4), grin=1, wing=-.4, hot=2), 19, how='line')): i += 1; line[0] = lerp(-34, 38, F.ease(i, 3, 22)); i > 3 and c.bit(X + line[0], Y + 1, random.uniform(6, 26), 2.4, 0, .4, .06, 16, 'rruw', shape='flake', rest=2, glow=False); yield
        me.hidden = True; strip.say('the man walks out of it'); man.hidden = False; man.live = False; man.act = 'walk'
        for i in range(26): man.x += 1.1; man.i = i // 3; yield
        man.act = 'idle'; man.live = True; yield from wait(20)
    return reel(c, g())
BACKS = dict(back_a=back_a, back_b=back_b, back_c=back_c)
