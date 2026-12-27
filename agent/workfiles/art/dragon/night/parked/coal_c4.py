"""coal.c4 Smoke: his fire went out long ago, the smoke stayed. It is heavy and goes down: it wells out of cracks and jaw, creeps along his back to the tail, falls off him and lies round his paws, lit blue from below by what still glows
in him. He opens and the wings tear it off him, for a moment he stands bare; then it comes back along the ground and shuts round him"""
from coal import *
WEARS = ('black', 'white', 'pink')
SOOT = False
SMOKE = dict(black='wpby', violet='knby', white='knpb', pink='wpib', red='kwrb')       # dark side, body, lit side, hot: each coat its own smoke
def turnings(q, n=1, at=0.): return math.sin(2 * math.pi * (q.t * n / LOOP + at))
def drift(x, y, t, cell, seed=0):
    """a grain that creeps back and down through the smoke and is the same again after a loop: 0 to 1"""
    n = round(40 / cell); u, v = (.84 * x - .54 * y) / cell + n * t / LOOP, (.84 * y + .54 * x) / cell; i, j = math.floor(u), math.floor(v); a, b = u - i, v - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b); c = lambda i, j: noise(i % n, j, seed)
    return mix(mix(c(i, j), c(i + 1, j), a), mix(c(i, j + 1), c(i + 1, j + 1), a), b)
def lumps(o, least):
    """what hangs together, of at least so many px"""
    left = set(o); keep = {}
    while left:
        bit, todo = [], [left.pop()]
        while todo:
            x, y = p = todo.pop(); bit.append(p)
            for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if e in left: left.discard(e); todo.append(e)
        if len(bit) >= least: keep.update({p: o[p] for p in bit})
    return keep
def cloud(q, balls, hot=0., from_=(-.12, .9), least=10):
    """balls (x, y, radius, torn 0 to 1, seed) as one mass -> {px: letter}: each px takes the ball that stands out most there, lit from below; its edge is eaten and frayed by a grain that creeps through it, in clusters, never a circle's steps; torn: how much more of it is eaten"""
    tones = SMOKE[q.coat]; z = {}; grain = {}
    for x, y, r, torn, seed in balls:
        if r < 1.25: continue
        R = math.ceil(r * 1.3) + 1; cx, cy = round(x), round(y); wild = min(.85 * (r - 1), 3.4)
        for i in range(-R, R + 1):
            for j in range(-R, R + 1):
                p = cx + i, cy + j; dx, dy = p[0] - x, p[1] - y; far = math.hypot(dx, dy * 1.12)
                if far > r + wild * .5: continue
                if p not in grain: grain[p] = .6 * drift(*p, q.t, 5) + .4 * drift(*p, q.t, 2.5, 3)
                g = grain[p] - .5; deep = r - far + 2 * wild * g - torn * r * .7
                if deep <= 0: continue
                top = min(deep, r) * (1.25 if seed in (3, 4) else 1) + seed % 3 * .3
                if top > z.get(p, (-1,))[0]: z[p] = top, .8 * (dx * from_[0] + dy * from_[1]) / r + .3 * (1 - min(1, deep / r)) * (dy > 0) + 1.1 * (drift(p[0], p[1] - 2, q.t, 5) - grain[p]) + hot
    o = {p: 0 if l < -.52 else 1 if l < .2 else 2 if l < .72 else 3 for p, (_, l) in z.items()}; near = lambda p: [o[n] for n in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)) if n in o]
    for _ in range(2):
        for p in list(o):
            n = near(p)
            if len(n) < 2: del o[p]
            elif n.count(o[p]) < 2: o[p] = sorted(n)[len(n) // 2]
    o = lumps(o, least); at = lambda x, y: (x, y) in o
    for x, y in [p for p in o if any(at(p[0] - a, p[1]) and at(p[0], p[1] - b) and at(p[0] - a, p[1] - b) and at(p[0] - 2 * a, p[1]) and at(p[0], p[1] - 2 * b) and not at(p[0] + a, p[1]) and not at(p[0], p[1] + b) for a in (-1, 1) for b in (-1, 1))]: del o[x, y]     # no square corners
    for k in (0, 3, 2):                                                  # no tone in bits
        some = {p: k for p, c in o.items() if c == k}
        for p in set(some) - set(lumps(some, 5)): o[p] = 1 if k != 3 else 2
    return {p: tones[k] for p, k in o.items()}
def strand(q, x, y, long, r, drift, seed, torn=.0, n=None):
    """a thread of smoke that hangs from x y: balls on a slow snake, thick at its root, thin at its end; drift: px its end lies to the side"""
    n = n or max(3, round(long / 1.7)); o = []
    for i in range(n + 1):
        v = i / n; s = math.sin(2 * math.pi * (q.t * 2 / LOOP - v * .8) + seed) * long * .14 * v; o.append((x + drift * v ** 1.4 + s, y + long * v, r * (1 - .72 * v) + .5, torn * v, seed + i))
    return o
def ribbon(q, P, r, grown=1., seed=0, thin=.2, sway=2.):
    """a band of smoke along the points P: lumps creep down it, its loose end swings; grown: how much of it is there, from its root on"""
    C = crv(P, 10); way = [0]; [way.append(way[-1] + math.dist(a, b)) for a, b in zip(C, C[1:])]; o = []; long = way[-1]; n = round(long / 1.6); t = q.t / LOOP
    for i in range(n + 1):
        u = i / n; j = min(range(len(C)), key=lambda j: abs(way[j] - u * long)); (a, b), (c, d) = C[max(0, j - 1)], C[min(len(C) - 1, j + 1)]; m = math.hypot(c - a, d - b) or 1; w = sway * u * math.sin(2 * math.pi * (u * long / 24 - 2 * t) + seed); x, y = C[j]
        k = clamp(grown * 1.5 - .5 * u) * min(1, .45 + u * 4) * (1 - (1 - thin) * u ** 1.6) * (1 + .3 * math.sin(2 * math.pi * (u * long / 10.5 - 3 * t) + seed)); o.append((x - (d - b) / m * w, y + (c - a) / m * w, r * k, 0, i % 7 + seed))
    puffs = 2 * q.lv; rows = list(o)
    for i in range(puffs if r > 2.4 else 0):                              # billows roll along it, now on the one side now on the other
        u = (i + 2 * t) / puffs % 1; x, y, rr, _, _ = rows[min(n, round(u * n))]; a, b = rows[max(0, round(u * n) - 2)][:2]; c, d = rows[min(n, round(u * n) + 2)][:2]; m = math.hypot(c - a, d - b) or 1; s = (1 if i % 2 else -1) * rr * .62; o.append((x - (d - b) / m * s, y + (c - a) / m * s, rr * .78 * min(1, 5 * u, 4 * (1 - u)), 0, 3 + i % 2))
    return o
def away(q):
    """how far the smoke is thrown off him: 0 it lies close, 1 torn off"""
    t = q.t % LOOP; return snap(t, 36, 52) * (1 - ease(t, 62, 95)) if t < 95 else 0.
def ring(q):
    """the bank round his feet -> (balls behind him, balls before him): (x, y on the ground, up, radius). a ball's size hangs on where it is, so the ring turns by one place in a loop and closes; high behind him, open before his paws.
    torn off, each side of it rolls up into one curl that stands on the grass and comes back low"""
    L = q.lv; N = {1: 6, 2: 13, 3: 20}[L]; k = away(q); low = q.low; mid = (low[0] + low[1]) / 2 if not q.w else (0 if not q.side else -6); rx = {1: 11, 2: 17, 3: 24}[L] * (1 if q.side else .84); ry = {1: 1.6, 2: 3, 3: 4.5}[L]; back_, front_ = [], []; roll = .5 - .5 * math.cos(math.pi * min(1, k)) if q.t < 60 else k
    span = {1: (.84, .62), 2: (.9, 1.16), 3: (.78, 1.46)}[L] if q.side else {1: (.86, 1.1), 2: (.84, 1.1), 3: (.76, 1.2)}[L]
    for i in range(N):
        u = (i + q.t / LOOP) / N; a = math.pi * (span[0] + span[1] * u); s = math.sin(a); behind = s < .42; end = min(1, 5 * u, 5 * (1 - u)) ** .7; rear = clamp(.5 - .5 * math.cos(a)) if q.side else abs(math.cos(a)); lump = .72 + .5 * abs(math.sin(2.6 * math.pi * u * {1: 1, 2: 2, 3: 3}[L] / 2 + .4))
        r = ({1: 3.4, 2: 4.8, 3: 6}[L] * (.6 + .55 * rear) if behind else {1: 2, 2: 2.4, 3: 3.1}[L]) * lump * end * (1 + .09 * math.sin(4 * math.pi * q.t / LOOP + 7 * u)); x, y, up = mid + math.cos(a) * rx, s * ry, r * .62 + (rear * lump * {1: 1, 2: 3, 3: 6}[L] * end if behind else 0)
        side_ = -1 if u < .5 + .12 * q.side else 1; v = (u if side_ < 0 else 1 - u) * 2; far = {1: 15, 2: 28, 3: 45}[L] * (1 if side_ < 0 or not q.side else .92); big = {1: 3, 2: 4.7, 3: 5.8}[L]; half_ = N // 2; m = round(v * half_ - .5)
        if m < 3: X, Rr = side_ * (far - (0, 1.15, .5)[m] * big), big * (1, .8, .7)[m]; Up = Rr * .7 + (0, 0, big * 1.05)[m]                  # the puff that leads, one behind it, one that tips over them
        else: w = (m - 3) / max(1, half_ - 3); X, Rr = side_ * (far - big * (2.1 + (3.4 if L > 2 else 2.2) * w)), big * ((.62 - .3 * w) * (1, .8)[m % 2] if L > 2 else .56 - .2 * w); Up = Rr * .75
        X += side_ * 1.2 * math.sin(2 * math.pi * 3 * q.t / LOOP + m)
        if q.t > 60: X, Up, Rr = X * (.55 + .45 * k), Up * (.5 + .5 * k), Rr * (1.04 - .04 * k) * (k ** (5 - m) if m < 3 else 1)
        if not q.side: tip = clamp(.5 + 1.3 * math.cos(a)); r *= 1.12 - .5 * tip; up *= 1 - .62 * tip          # from the front it leans on one side of him, the other lies low
        x, y, up, r = mix(x, X, roll), mix(y, 1, roll), mix(up, Up, roll), mix(r, Rr, roll); (back_ if y < 1.01 and behind or roll > .5 else front_).append((x, y, up, r, .42 * roll * (m < 3)))
    return back_, front_
def lay_ring(put, q, balls):
    if not balls: return
    y = round(sum(b[1] for b in balls) / len(balls)); put(cloud(q, [(x, y_ - y - up, r, torn, i % 6) for i, (x, y_, up, r, torn) in enumerate(balls)] + curls(q, -y), .05, least=18), 0, y)
def curls(q, y):
    """the draught of the wings pulls a hook of smoke up out of each side of what was torn off"""
    L = q.lv; k = bump(q.t % LOOP, 38, 50, 58, 75)
    if L < 2 or k < .05: return []
    o = []; h = {2: 11, 3: 19}[L] * k
    for s, m in ((-1, 1), (1, .75)): x = s * {2: 28, 3: 45}[L] * (.6 + .4 * snap(q.t, 38, 50)) * (.55 + .45 * away(q) if q.t > 60 else 1) * (.92 if s > 0 and q.side else 1); o += ribbon(q, [(x - s * 3, y - 3), (x + s * 3, y - h * m * .45), (x + s * 1, y - h * m * .9), (x - s * h * .32, y - h * m * 1.05), (x - s * h * .42, y - h * m * .78)], {2: 2.4, 3: 3.8}[L], 1.4 * k, 3 + s, .24, 1.2)
    return o
def under(put, q, P):
    b, _ = ring(q); lay_ring(put, q, b)
    if q.mane: air(put, q, q.mane, 0, 0)
def over(put, q, P):
    _, f = ring(q); lay_ring(put, q, f) if f else None
    if q.puff: air(put, q, q.puff, 0, 0)
def tail_of(q):
    if not q.w: p = (S if q.side else F)[q.lv]; return swing(p.tail, p.tail2, go(q).up, q)
    T = arms.rig(q).tail; k = mix(.72, 1, late(q)); x0 = T[0][0] if q.side else 0; return [(x0 + (x - x0) * k, y, w) for x, y, w in T]
def crest(q, P, px):
    top = {}
    for (x, y) in px: top[x] = min(top.get(x, 9), y)
    C = (P.back[::-1] if q.side else []) + crv(tail_of(q), 8); o = []; s = 0; last = None; free_ = {1: 3, 2: 6, 3: 8}[q.lv] * (1 - clamp(q.open * 1.4))
    for x, y, r in C: s += math.dist(last, (x, y)) if last else 0; last = x, y; o.append((x, max(y - r - free_, top.get(round(x), y - r)), s))
    return o
def mane(q, P, px):
    """it wells out of the cracks of his back, lies on it from the nape to the hip, pours off behind him and creeps away over the grass; from the front it hangs heavy over one shoulder and runs down that side, on the other only a little of it creeps out low"""
    L = q.lv; k = away(q); g = 1 - min(1, k * 1.25); t = q.t / LOOP
    if g <= 0: return []
    if q.side:
        C = crest(q, P, px); long = C[-1][2]; at = lambda u: min(C, key=lambda c: abs(c[2] - u * long))[:2]; r = {1: 2, 2: 3, 3: 4.2}[L]; up = 10 * k; low = at(1); back_ = {1: 5, 2: 12, 3: 20}[L]; e = {1: .7, 2: .62, 3: .56}[L]
        W = [at(u) for u in ((.06, .18, .3, .42, e) if L > 1 else (.3, .45, .6, e))]; W = [(x, y + r * .25 - up * (i / 4)) for i, (x, y) in enumerate(W)]; x, y = W[-1]
        o = ribbon(q, W + [(x - back_ * .35, mix(y, -6, .45) - up), (x - back_ * .7, -7 - up * .5), (x - back_ * 1.25, -4 - up * .3)], r, g, 0, .5, .9)
        for i in range({1: 2, 2: 3, 3: 5}[L]):                           # the wells: a lump swells out of a crack, sinks along the back and is lost in the band
            v = (t * 2 + i / 5 * 2.4 + noise(i, 7)) % 1; u = mix(.1 + .09 * i, .2 + .09 * i, v); x, y = at(u); o.append((x, y - 1.6 * math.sin(math.pi * v), r * (.5 + .5 * math.sin(math.pi * v)) * g, .5 * v ** 2, i))
        return o
    x, y = abs(P.near.shoulder[0]), P.near.shoulder[1]; w = {1: 10, 2: 15, 3: 20}[L]; r = {1: 2.7, 2: 3.3, 3: 4.6}[L]; sway_ = 1.6 * turnings(q, 1); up = 7 * k
    if L == 1: return ribbon(q, [(-x * .5, y - 1), (-(x + 3), y - 1 - up), (-(x + 5), y * .5 - up), (-(x + 6) - sway_ * .4, -3), (-(x + 9) - sway_, -2)], 3.2, g, 0, .7, .6)     # a whelp has a small one, over one shoulder
    o = ribbon(q, [(-x * .3, y - 5), (-(x + 5), y - {2: 7, 3: 10}[L] - up), (-w, y - {2: 2, 3: 4}[L] - up), (-(w + 2) - sway_ * .5, y * .55), (-(w + {2: 6, 3: 9}[L]) - sway_, -4), (-(w + {2: 13, 3: 21}[L]) - 2 * sway_, -2.5)], r, g, 0, .62, 1.6)
    o += ribbon(q, [(w * .8, -8), (w + 3, -5), (w + {2: 8, 3: 12}[L] + sway_, -3), (w + {2: 13, 3: 20}[L] + 2 * sway_, -2)], r * .62, g, 5, .45, .8)
    return o
def after(px, q, P):
    balls = mane(q, P, px); q.mane = cloud(q, balls, .14) if balls else {}; top = {}
    for x, y in px: top[x] = min(top.get(x, 9), y)
    px.update({p: c for p, c in q.mane.items() if p in px and p[1] <= top[p[0]] + 3})
    beard(px, q, P); drips(px, q, P)
def beard(px, q, P):
    """it runs over his lower jaw with every breath out, falls and is drawn back under the throat"""
    L = q.lv; k = away(q); x, y = P.mouth; long = {1: 5, 2: 6, 3: 7.5}[L] * (1 - .8 * k) * (.82 + .18 * turnings(q, 2, .3)); r = {1: 1.2, 2: 1.8, 3: 2.3}[L]
    if long < 3: return
    if q.side: b = strand(q, (x * 2 + P.jaw[0]) / 3, y + 2.5, long, r, -6, 1)
    else: b = strand(q, x, y + 1, long * .72, r * .8, 1.5, 1)
    px.update(cloud(q, b, .1))
def drips(px, q, P):
    """open, what is left of it runs off the ends of his wings"""
    L = q.lv; k = bump(q.t % LOOP, 42, 50, 64, 74)
    if L < 2 or k < .15: return
    b = []
    for j, a in enumerate((P.far, P.near)):
        for i, (x, y) in enumerate(a.tips): out = 1 if x > a.shoulder[0] else -1; b += strand(q, x, y, {2: 6, 3: 10}[L] * k * (1, .75, .6, .5)[i % 4], {2: 1.3, 3: 1.8}[L], -2.5 * out, i + 3 * j)
    o = cloud(q, b, .1); px.update({p: c for p, c in o.items() if p not in px})
def light(q, x, y, v, part):
    """hardly any fire: at rest only a dull blue in the great cracks, awake a pale one"""
    v = min(v, .46) if q.glow < .4 else v * .85
    if q.coat == 'white' and q.glow < .4 and part not in ('flame', 'head'): return 'p' if v > .22 else 'n'
    if part == 'flame': return SMOKE[q.coat][3 if v > .7 else 2 if v > .4 else 1]                                # where the Coal has small flames, he smokes
    return dict(F='W', G='W', H='y', D='y')[ember(v)] if part in ('vein', 'rim') and q.coat not in ('black', 'violet') else ember(v)
def lining(q, x, y, u, v, c, far):
    """the hem of his wings is smoke already: the skin runs out into it along a slow wave, dark where it begins, lit where it hangs"""
    if q.lv < 2: return c
    t = q.t / LOOP; e = {2: .76, 3: .58}[q.lv] + .09 * math.sin(2 * math.pi * (v * 2.5 - 2 * t)) + .05 * math.sin(2 * math.pi * (v * 6 + t) + 1); d, m, l, _ = SMOKE[q.coat]
    return c if u < e else d if u < e + .09 else m if u < e + .3 or far else l
def breath(px, q, P):
    """no fire: slow heavy smoke rolls out of his jaws with a glowing heart in it, it sinks as it goes, from the front to both sides of his breast"""
    L = q.lv; t = q.t % LOOP; a = rad(P.aim); c, s = math.cos(a), -math.sin(a); b = []; q.puff = {}; heart = []
    for i in range((3, 6, 8)[L - 1]):
        age = t - 43 - i * 2.2; life = 27 - i
        if not 0 <= age < life: continue
        far = (1.1, 1.6, 2.2)[L - 1] * (1 - .93 ** age) / .07; r = (1.7, 2.5, 3.5)[L - 1] * (1, .66, .85)[i % 3] * (.45 + .55 * min(1, age / 5)) * (1 + age / 40) * (1 - ease(age, life - 14, life)); side_ = -1 if i % 2 else 1
        if q.side: x, y = P.mouth[0] + c * far - s * side_ * .09 * age, P.mouth[1] + s * far + c * side_ * .09 * age + .011 * age * age
        else: r *= .8; x, y = P.mouth[0] + .5 + side_ * (1.5 + far * .78), P.mouth[1] + 1 + far * .3 + .006 * age * age
        b.append((x, y, r, .55 * clamp((age - 12) / 12), i))
        if age < 16 and i % 3 != 1: heart.append((x, y + .2 * r, r * .46 * (1 - age / 26)))
    q.puff = cloud(q, b, .12)
    for x, y, r in heart:
        if r > .7: q.puff.update(tube([(x, y, r), (x + .4, y, r)], 'WW' if r > 1.2 else 'yy', n=2))
def trace(q, age, seed):
    """his fist presses smoke out of the grass, a low ring that runs out"""
    L = q.lv; n = {1: 5, 2: 7, 3: 9}[L]; k = clamp(age / 26); far = {1: 4, 2: 7, 3: 10}[L] * (1 - (1 - k) ** 2.2)
    if age > 28: return {}
    return cloud(q, [(math.cos(a) * far, math.sin(a) * far * .42 - 1.2, {1: 1.6, 2: 2.2, 3: 2.9}[L] * (.6 + .6 * min(1, age / 5)) * (1 - .75 * k ** 2), .35 * k, i) for i in range(n) for a in (2 * math.pi * (i + .3 * noise(i, seed)) / n,)], .2 * (1 - k))
