"""coal.c4 Smoke: his fire went out long ago, the smoke stayed. It is heavy and goes down: it wells out of cracks and jaw, creeps along his back to the tail, falls off him and lies round his paws, lit blue from below by what still glows
in him. He opens and the wings tear it off him, for a moment he stands bare; then it comes back along the ground and shuts round him"""
from coal import *
WEARS = ('black', 'white', 'pink')
SOOT = False
SMOKE = dict(black='wpby', violet='knby', white='knpb', pink='wpib', red='kwrb')       # dark side, body, lit side, hot: each coat its own smoke
def turnings(q, n=1, at=0.): return math.sin(2 * math.pi * (q.t * n / LOOP + at))
def cloud(q, balls, hot=0., from_=(-.12, .9)):
    """balls (x, y, radius, torn 0 to 1, seed) as one mass -> {px: letter}: each px takes the ball that stands out most there, lit from below; torn: how far its edge is eaten"""
    tones = SMOKE[q.coat]; z = {}
    for x, y, r, torn, seed in balls:
        if r < 1.25: continue
        R = math.ceil(r * 1.25) + 1; cx, cy = round(x), round(y)
        for i in range(-R, R + 1):
            for j in range(-R, R + 1):
                dx, dy = cx + i - x, cy + j - y; a = math.atan2(dy, dx); e = r * (1 + .13 * math.sin(3 * a + seed * 2.4 + 2 * math.pi * q.t / LOOP) + .07 * math.sin(5 * a - seed)); d = math.hypot(dx, dy) / e
                if d > 1 or torn > 0 and soft(cx + i + seed * 17, cy + j, 3) < torn * (.45 + .8 * d * d): continue
                h = math.sqrt(1 - d * d); p = cx + i, cy + j; top = h * e + seed % 3 * .3
                if top > z.get(p, (-1,))[0]: z[p] = top, (dx * from_[0] + dy * from_[1]) / e + .22 * h + hot
    o = {p: 0 if l < -.3 else 1 if l < .34 else 2 if l < .86 else 3 for p, (_, l) in z.items()}; near = lambda p: [o[n] for n in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)) if n in o]
    for _ in range(2):
        for p in list(o):
            n = near(p)
            if len(n) < 2: del o[p]
            elif o[p] not in n: o[p] = sorted(n)[len(n) // 2]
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
    return o
def away(q):
    """how far the smoke is thrown off him: 0 it lies close, 1 torn off"""
    t = q.t % LOOP; return snap(t, 36, 52) * (1 - ease(t, 62, 95)) if t < 95 else 0.
def ring(q):
    """the bank round his feet -> (balls behind him, balls before him): (x, y on the ground, up, radius). a ball's size hangs on where it is, so the ring turns by one place in a loop and closes; high behind him, open before his paws.
    torn off, each side of it rolls up into one curl that stands on the grass and comes back low"""
    L = q.lv; N = {1: 6, 2: 13, 3: 20}[L]; k = away(q); low = q.low; mid = (low[0] + low[1]) / 2 if not q.w else (0 if not q.side else -6); rx = {1: 11, 2: 17, 3: 24}[L] * (1 if q.side else .84); ry = {1: 1.6, 2: 3, 3: 4.5}[L]; back_, front_ = [], []; roll = .5 - .5 * math.cos(math.pi * min(1, k)) if q.t < 60 else k
    span = {1: (.84, .62), 2: (.9, 1.16), 3: (.78, 1.46)}[L] if q.side else {1: (.86, 1.3), 2: (.88, 1.24), 3: (.8, 1.4)}[L]
    for i in range(N):
        u = (i + q.t / LOOP) / N; a = math.pi * (span[0] + span[1] * u); s = math.sin(a); behind = s < .42; end = min(1, 5 * u, 5 * (1 - u)) ** .7; rear = clamp(.5 - .5 * math.cos(a)) if q.side else abs(math.cos(a)); lump = .72 + .5 * abs(math.sin(2.6 * math.pi * u * {1: 1, 2: 2, 3: 3}[L] / 2 + .4))
        r = ({1: 3.4, 2: 4.8, 3: 6}[L] * (.6 + .55 * rear) if behind else {1: 2, 2: 2.4, 3: 3.1}[L]) * lump * end * (1 + .09 * math.sin(4 * math.pi * q.t / LOOP + 7 * u)); x, y, up = mid + math.cos(a) * rx, s * ry, r * .62 + (rear * lump * {1: 1, 2: 3, 3: 6}[L] * end if behind else 0)
        side_ = -1 if u < .5 + .12 * q.side else 1; v = (u if side_ < 0 else 1 - u) * 2; far = {1: 15, 2: 28, 3: 45}[L] * (1 if side_ < 0 or not q.side else .92); big = {1: 3, 2: 4.7, 3: 5.8}[L]; half_ = N // 2; m = round(v * half_ - .5)
        if m < 3: X, Rr = side_ * (far - (0, 1.15, .5)[m] * big), big * (1, .8, .7)[m]; Up = Rr * .7 + (0, 0, big * 1.05)[m]                  # the puff that leads, one behind it, one that tips over them
        else: w = (m - 3) / max(1, half_ - 3); X, Rr = side_ * (far - big * (2.1 + (3.4 if L > 2 else 2.2) * w)), big * ((.62 - .3 * w) * (1, .55)[m % 2] if L > 2 else .56 - .2 * w); Up = Rr * .75
        X += side_ * 1.2 * math.sin(2 * math.pi * 3 * q.t / LOOP + m)
        if q.t > 60: X, Up, Rr = X * (.55 + .45 * k), Up * (.5 + .5 * k), Rr * (.72 + .28 * k)
        x, y, up, r = mix(x, X, roll), mix(y, 1, roll), mix(up, Up, roll), mix(r, Rr, roll); (back_ if y < 1.01 and behind or roll > .5 else front_).append((x, y, up, r, .42 * roll * (m < 3)))
    return back_, front_
def lay_ring(put, q, balls):
    if not balls: return
    y = round(sum(b[1] for b in balls) / len(balls)); put(cloud(q, [(x, y_ - y - up, r, torn, i % 6) for i, (x, y_, up, r, torn) in enumerate(balls)] + curls(q, -y), .05), 0, y)
def curls(q, y):
    """the draught of the wings pulls a hook of smoke up out of each side of what was torn off"""
    L = q.lv; k = bump(q.t % LOOP, 38, 50, 58, 84)
    if L < 2 or k < .05: return []
    o = []; h = {2: 11, 3: 19}[L] * k
    for s, m in ((-1, 1), (1, .75)): x = s * {2: 28, 3: 45}[L] * (.6 + .4 * snap(q.t, 38, 50)) * (.92 if s > 0 and q.side else 1); o += ribbon(q, [(x - s * 3, y - 3), (x + s * 3, y - h * m * .45), (x + s * 1, y - h * m * .9), (x - s * h * .32, y - h * m * 1.05), (x - s * h * .42, y - h * m * .78)], {2: 2.4, 3: 3.8}[L], 1.4 * k, 3 + s, .24, 1.2)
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
    """bands of it: from the nape along his back and off behind him, from the front down over both shoulders"""
    L = q.lv; k = away(q); g = 1 - min(1, k * 1.25)
    if g <= 0: return []
    if q.side:
        C = crest(q, P, px); long = C[-1][2]; at = lambda u: min(C, key=lambda c: abs(c[2] - u * long))[:2]; a, b, c = at(.1), at(.3), at(.5); e = {1: 8, 2: 15, 3: 25}[L]; r = {1: 2.2, 2: 2.9, 3: 4.3}[L]; up = 12 * k
        o = ribbon(q, [(a[0], a[1] + 1), (b[0], b[1] - 2 - up * .4), (c[0], c[1] - 4 - up), (c[0] - e * .55, c[1] - 4 - up), (c[0] - e, c[1] - 1 - up), (c[0] - e * 1.3, c[1] - 6 - up)], r, g, 0, .1, 3)
        return o + (ribbon(q, [(b[0] - 2, b[1] + 2), (c[0], c[1] + 3), (c[0] - e * .6, c[1] + 6), (c[0] - e, c[1] + 11), (c[0] - e * 1.35, c[1] + 10)], r * .9, g, 3, .12, 2.4) if L > 2 else [])
    x, y = abs(P.near.shoulder[0]), P.near.shoulder[1]; w = {1: 9, 2: 14, 3: 21}[L]; r = {1: 2.2, 2: 3, 3: 4.4}[L]; o = []
    for s_, h in ((-1, 1), (1, .8)) if L > 1 else ((1, .62),):                 # a whelp has one band only, over one shoulder
        o += ribbon(q, [(s_ * x * .8, y + 1), (s_ * (x + 4), y - 8 * h - 6 * k), (s_ * (w - 2), y - 7 * h - 8 * k), (s_ * (w + 2), y + 6), (s_ * (w + 5 * h), y + 15 * h)], r * (.75 + .25 * h), g, 2 * s_ + 2, .3, 1.8)
    return o
def after(px, q, P):
    balls = mane(q, P, px); q.mane = cloud(q, balls, .05) if balls else {}; top = {}
    for x, y in px: top[x] = min(top.get(x, 9), y)
    px.update({p: c for p, c in q.mane.items() if p in px and p[1] <= top[p[0]] + 3})
    beard(px, q, P); drips(px, q, P)
def beard(px, q, P):
    """it runs over his lower jaw with every breath out, falls and is drawn back under the throat"""
    L = q.lv; k = away(q); x, y = P.mouth; long = {1: 5, 2: 7, 3: 9}[L] * (1 - .8 * k) * (.82 + .18 * turnings(q, 2, .3)); r = {1: 1.2, 2: 1.8, 3: 2.3}[L]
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
        age = t - 43 - i * 2.4; life = 32 - i
        if not 0 <= age < life: continue
        far = (1.1, 1.6, 2.2)[L - 1] * (1 - .93 ** age) / .07; r = (1.7, 2.5, 3.5)[L - 1] * (1, .66, .85)[i % 3] * (.45 + .55 * min(1, age / 5)) * (1 + age / 40) * (1 - ease(age, life - 14, life)); side_ = -1 if i % 2 else 1
        if q.side: x, y = P.mouth[0] + c * far - s * side_ * .09 * age, P.mouth[1] + s * far + c * side_ * .09 * age + .011 * age * age
        else: r *= .8; x, y = P.mouth[0] + .5 + side_ * (1.5 + far * .78), P.mouth[1] + 1 + far * .3 + .006 * age * age
        b.append((x, y, r, .3 * clamp((age - 12) / 10), i))
        if age < 16 and i % 3 != 1: heart.append((x, y + .2 * r, r * .46 * (1 - age / 26)))
    q.puff = cloud(q, b, .12)
    for x, y, r in heart:
        if r > .7: q.puff.update(tube([(x, y, r), (x + .4, y, r)], 'WW' if r > 1.2 else 'yy', n=2))
def trace(q, age, seed):
    """his fist presses smoke out of the grass, a low ring that runs out"""
    L = q.lv; n = {1: 5, 2: 7, 3: 9}[L]; k = clamp(age / 26); far = {1: 4, 2: 7, 3: 10}[L] * (1 - (1 - k) ** 2.2)
    if age > 28: return {}
    return cloud(q, [(math.cos(a) * far, math.sin(a) * far * .42 - 1.2, {1: 1.6, 2: 2.2, 3: 2.9}[L] * (.6 + .6 * min(1, age / 5)) * (1 - .75 * k ** 2), .35 * k, i) for i in range(n) for a in (2 * math.pi * (i + .3 * noise(i, seed)) / n,)], .2 * (1 - k))
