"""coal.c3 The Forge: he burns himself up and mends. A mane of low blue fire on back and tail, each breath runs along it as a wave and raises it, moving presses it flat; the heat splits pieces off him, they fall, bounce and burn on in the
grass, the wound shines like an oven's door and shuts. The wyvern's fists are hammers: sparks, and flames stand in the print"""
from coal import *
import coal
WEARS = ('black', 'red', 'violet')
SOOT = False
TONE = {1: 'b', 2: 'y', 3: 'W'}
def frame(q):
    k = (q.t, q.lv, q.side, q.w)
    if getattr(q, 'at_', None) != k: q.at_ = k; q.flame = set()
def turn_of(q):
    """how far the fire lies down: 1 flat along his back, 0 upright"""
    t = q.t % LOOP; walk = .75 * max(bump(t, 6, 12, 16, 24), bump(t, 24, 29, 32, 36), bump(t, 74, 78, 84, 92)) if q.w else 0
    return max(walk, bump(t, 33, 37, 40, 47), .6 * bump(t, 66, 70, 78, 86))
def size_of(q):
    """how high it stands: sucked in as he crouches, tall while he is open"""
    t = q.t % LOOP; return 1 - .55 * bump(t, 24, 32, 34, 38) + .75 * bump(t, 40, 48, 64, 80)
def lick(o, q, x, y, high, wide, lean, seed, root=0., heart=5):
    """one tongue rooted at x y into the heat map o, three clean bands; tongues beside each other melt into one fire; lean: px its tip lies to the side; root: px it reaches below its place; heart: from what height on it has a white one"""
    if high < 2: return
    n = 5 + int(noise(seed, 2) * 3.99); a = 2 * math.pi * (q.t * n / LOOP + noise(seed, 5)); tall = high * (.88 + .16 * math.sin(a)); m = math.ceil(math.hypot(tall + root, lean) * 1.7) + 1
    for i in range(m + 1):
        v = i / m; cx = x + lean * v ** 1.5 + math.sin(a - v * 3.6) * min(1.6, wide * .24) * v; cy = y + root - (tall + root) * v; h = wide / 2 * (1 - v ** 1.5) ** .9
        for i_ in range(math.floor(cx - h), math.ceil(cx + h) + 1):
            d = abs(i_ - cx)
            if d > max(h, .5): continue
            p = i_, round(cy); k = 3 if high > heart and d < h * .42 and v < .34 else 2 if d < h * .72 - .1 and v < .64 else 1; o[p] = max(o.get(p, 0), k)
    s = (a / (2 * math.pi)) % 1                                         # the tip lets go once in a beat and rises on, a leaf that thins
    if high > 8 and .3 < s < .8: k = (s - .3) / .5; lx, ly = x + lean * (1.1 + .3 * k), y - tall - 2 - 5 * k; o.update({(round(lx) + i, round(ly) + j): 1 for i, j in (((0, 0), (0, 1), (1, 1), (1, 2), (0, 2)) if k < .5 else ((0, 0), (0, 1), (1, 1)))})
def fire_of(o): return {p: TONE[k] for p, k in o.items()}
def tail_of(q):
    """the tail's rows of this frame, as the base sets them"""
    if not q.w: p = (S if q.side else F)[q.lv]; return swing(p.tail, p.tail2, go(q).up, q)
    T = arms.rig(q).tail; k = mix(.72, 1, late(q)); x0 = T[0][0] if q.side else 0; return [(x0 + (x - x0) * k, y, w) for x, y, w in T]
def crest(q, P, px):
    """where his fire is rooted: his own upper outline from nape to tail end, but never far above his back, so that it does not climb the open wings: (x, y, px along it)"""
    top = {}
    for (x, y) in px: top[x] = min(top.get(x, 9), y)
    C = (P.back[::-1] if q.side else []) + crv(tail_of(q), 8); o = []; s = 0; last = None; free_ = {1: 3, 2: 6, 3: 8}[q.lv] * (1 - clamp(q.open * 1.4))
    for x, y, r in C:
        s += math.dist(last, (x, y)) if last else 0; last = x, y; o.append((x, max(y - r - free_, top.get(round(x), y - r)), s))
    return o
def pulse(q, s): t = (q.t + 8) % 48 / 48 * 100 - 8; return math.exp(-((s - t) / 12.) ** 2)
def mane(q, P, px):
    L = q.lv; o = {}; flat_, size = turn_of(q), size_of(q)
    if L == 1:                                                          # a whelp: his tail's end is a torch, that is all the fire he has
        x, y = P.tail; high = (9 + 2.5 * pulse(q, 40)) * (.5 + .5 * size) * (1 - .3 * flat_); lick(o, q, x, y, high, 5.4, -2 - 3 * flat_ if q.side else 1 + 2 * flat_, 11, 2); lick(o, q, x + (2.6 if q.side else -2.6), y + 1, high * .55, 4, 1 if q.side else -1, 12, 1); return o
    C = crest(q, P, px); long = C[-1][2]; gap = {2: 4, 3: 4.4}[L]
    first, last = {2: (.26, 1), 3: (.12, 1)}[L] if q.side else {2: (.4, 1), 3: (.3, 1)}[L]; n = round(long * (last - first) / gap)
    for i in range(n + 1):
        u = first + (last - first) * i / max(1, n); x, y, s = min(C, key=lambda c: abs(c[2] - u * long)); part_ = math.sin(math.pi * clamp((u - first) / (last - first) * .74 + .2)) ** .5
        high = {2: 9.5, 3: 11}[L] * ((.62, 1, .78)[i % 3] + .32 * pulse(q, s)) * part_ * size
        if not q.side: high *= 1 - q.open * (1 - .6 * clamp((u - .5) / .25))       # open, the loop between him and his tail stays free
        if L == 2 and i % 4 == 3: continue                              # half grown it stands in groups yet
        lick(o, q, x, y, high * (1 - .5 * flat_), (4, 6, 6.6)[L - 1], -(1.5 + high * (.3 + .9 * flat_)) * (1 if q.side else -.6), i + 20 * L, 2.4)
    if not q.side and L > 1:                                            # from the front it stands on his shoulders, never over his brow
        top = {}
        for (a, b) in px: top[a] = min(top.get(a, 9), b)
        rise = bump(q.t % LOOP, 31, 36, 44, 52); high_ = mix(P.near.shoulder[1] - 6, min(P.near.knuckle[1], P.near.elbow[1]) - 2, rise)      # as the wings go up it goes up with them
        for i, (dx, h) in enumerate({2: ((-11, .8), (11, 1)), 3: ((-17, .7), (-13, 1), (13, .8), (17, 1), (20, .6))}[L]):
            dx *= 1 + .2 * rise; dx = round(dx); y = max(top.get(dx, -9), high_); high = {2: 9, 3: 12}[L] * h * (.85 + .3 * pulse(q, 10 + abs(dx))) * max(size, 1.45 * rise); lick(o, q, dx, y, high * (1 - .5 * flat_), 6, (3 if dx > 0 else -3) * (1 + flat_), 60 + i, 3)
    return o
def low(q, P):
    """while his wings stand open the back is still on fire: from the nape to the hip a low band pressed flat, that runs backward"""
    o = {}; t = q.t % LOOP; k = bump(t, 31, 36, 72, 84); L = q.lv
    if not q.side or L < 2 or k < .1: return o
    wild = lambda i: k * (1 + .2 * math.sin(2 * math.pi * (q.t * 6 / LOOP + i * .3)))
    C = P.back[::-1]; way = [0]; [way.append(way[-1] + math.dist(a[:2], b[:2])) for a, b in zip(C, C[1:])]; gap = 3.6; n = int(way[-1] / gap)
    for (x, y, r_), w in zip(C, way):                                    # the bed the tongues stand in, one bright line that thins to both ends
        if 2 < w < way[-1] - 1 and k > .5:
            for d in (0, 1): p = round(x), round(y - r_) - d; o[p] = max(o.get(p, 0), 3 if d == 0 and t < 47 and abs(math.sin(w * .23 + 2 * math.pi * t * 4 / LOOP)) > .55 else 2)
    for i in range(1, n + 1):
        x, y, r_ = min(zip(C, way), key=lambda c: abs(c[1] - i * gap))[0]; high = {2: 5.5, 3: 7.5}[L] * (.55, 1.15, .7, 1, .5, .85, 1.25)[i % 7] * wild(i)
        lick(o, q, x, y - r_, high, 5, -high * .9, i + 200, 1, 99)
    return o
def wings(q, P):
    """the front edge of the open wing burns, tall at the wrist, small at its end"""
    o = {}; k = bump(q.t % LOOP, 42, 49, 64, 74); L = q.lv
    if k < .1 or L < 2: return o
    for j, a in enumerate((P.near, P.far)):
        way = [a.elbow, a.knuckle, a.tips[0]]; n = {2: 4, 3: 7}[L]; bare = q.w and not q.side; out = 1 if a.tips[0][0] > a.shoulder[0] else -1
        for i in range(n):
            u = i / (n - 1)
            if bare and u < .3: continue                                 # the wyvern's elbow is before his eyes
            x, y = mix(way[0], way[1], u / .3) if u < .3 else mix(way[1], way[2], (u - .3) / .7)
            lick(o, q, x, y, k * {2: 8, 3: 12}[L] * (1 - .55 * u) * (1, .7)[i % 2], 6.4 - 2.8 * u, out * (2 + 2 * u), 80 + i + 10 * j, 2)
    return o
# ---- the pieces: (frame it comes off, where on him, where it comes to lie x y, high of its way, size)
WOUND = {(False, True): dict(thigh=lambda P: (P.hip[0] + 1, P.hip[1] + 3), breast=lambda P: (P.breast[0] - 3, P.breast[1] - 3)), (True, True): dict(thigh=lambda P: (P.hip[0] + 2, P.hip[1] + 2), breast=lambda P: (P.breast[0] + 1, P.breast[1] - 4)),
         (False, False): dict(thigh=lambda P: (P.breast[0] - 4, P.breast[1] - 1), breast=lambda P: (P.breast[0] + 4, P.breast[1] - 4)), (True, False): dict(thigh=lambda P: (P.breast[0] - 3, P.breast[1]), breast=lambda P: (P.breast[0] + 3, P.breast[1] - 3))}
FALLS = {1: [(4, 'breast', 13, 3, 2, 1)], 2: [(2, 'breast', 20, 3, 3, 2), (70, 'thigh', -20, 4, 3, 2), (41, 'back', -26, -1, 12, 1), (43, 'back', 25, 2, 14, 1)],
         3: [(0, 'breast', 28, 3, 3, 3), (64, 'thigh', -28, 5, 3, 3), (22, 'back', -32, 0, 5, 2), (40, 'back', -38, 1, 17, 2), (42, 'back', 37, 0, 20, 3)]}
LUMP = {1: ('''
nnk
kGk''', '''
.k.
nGk'''), 2: ('''
.nnn.
nnkkk
kGFGk''', '''
..nn.
.nnkk
kGGFk'''), 3: ('''
..nnn..
.nnnkk.
nnkkkGk
kkGFFGk''', '''
.nnn...
nnnkkn.
knkGGkk
.kGFFkk''')}
BURN = 62; KNOWN_AT = {}
def at_birth(q, t):
    """the places of his body at the frame t"""
    k = q.lv, q.side, q.w, t
    if k not in KNOWN_AT:
        u = look_at(q.lv, q.side, t); u.v, u.w, u.coat, u.V = q.v, q.w, q.coat, q.V; P = ((wside if q.side else wfront) if q.w else coal.side if q.side else front)({}, u); P.up = lift(u); KNOWN_AT[k] = P
    return KNOWN_AT[k]
def seat(q, P, where): return P.back[len(P.back) // 3][:2] if where == 'back' else WOUND[q.w, q.side][where](P)
def pieces(put, q, behind):
    for n, (at, where, x1, y1, peak, size) in enumerate(FALLS[q.lv]):
        age = (q.t - at) % LOOP
        if (y1 < 2) != behind or age >= BURN + 20: continue
        P = at_birth(q, at); x0, y0 = seat(q, P, where); h0 = P.up - y0; T = 13 + peak * .4; hop = 9; way = 1 if x1 > x0 else -1; x1 -= way * 4; px = {}
        if age < T: s = age / T; x, up, y = mix(x0, x1, s), h0 * (1 - s * s) + peak * 4 * s * (1 - s), mix(1, y1, s)
        elif age < T + hop: s = (age - T) / hop; x, up, y = x1 + way * 4 * s, 5 * 4 * s * (1 - s) * (.5 + .25 * size), y1
        else: x, up, y = x1 + way * 4, 0, y1
        lie = age - T - hop; cold = clamp((lie - 26) / 24)
        s = size if lie < BURN - 22 else max(1, size - 1); rows = LUMP[s][int(age // 3 % 2 if lie < 0 else n % 2)]; grid(px, rows, 0, 0, way < 0 and lie < 0); w = max(p[0] for p in px) // 2; h = max(p[1] for p in px); px = {(a - w, b - h): c for (a, b), c in px.items()}
        if lie < 0: px = {p: {'F': 'W', 'G': 'y'}.get(c, c) for p, c in px.items()}
        if lie >= 0:
            px = {p: {'F': 'W' if cold < .3 else 'y' if cold < .7 else 'b', 'G': 'y' if cold < .5 else 'b' if cold < 1 else 'k'}.get(c, c) for p, c in px.items()}; o = {}; high = (4, 8, 11.5)[size - 1] * min(1, .5 + lie / 6) * (1 - cold)
            lick(o, q, 0, -h + 1, high, (3, 4.6, 6)[size - 1], (-2, 2.4, 1.2)[n % 3] + 1.6 * math.sin(2 * math.pi * (q.t * 3 / LOOP + n * .3)), 40 + n, 1, 7); size > 1 and lick(o, q, 2 - 4 * (n % 2), -h + 2, high * .55, size + 1, 1 - 2 * (n % 2), 50 + n, 0); px = {**fire_of(o), **px}
        elif age % 2 or age > 3: px.update({(-way * (w + 1 + i), -h - 1 + i // 2): 'y' if i < 1 else 'b' for i in range(size)}) if size > 1 else 0
        if lie > BURN - 14: px = {p: c for p, c in px.items() if p[1] > -h + (lie - BURN + 14) / 5}
        put(px, x, y, up)
def scorch(put, q):
    for n, (at, where, x1, y1, peak, size) in enumerate(FALLS[q.lv]):
        age = (q.t - at) % LOOP - (22 + peak * .4); r = (2.2, 4, 5.4)[size - 1] * min(1, .4 + age / 8) * (1 - clamp((age - BURN + 12) / 20))
        if 0 <= age and r > 1: put({(a, b): 'g' for a in range(-7, 8) for b in range(-3, 4) if (a / r) ** 2 + (b / r * 2.1) ** 2 <= 1}, x1, y1)
DOOR = dict(breast=((-4, -2.4), (-1.8, -2.2), (-.4, -4.8), (1.2, -2.6), (4.6, -3.6), (3, -.4), (4.8, 2.4), (1.8, 2), (.6, 5), (-1.4, 2.6), (-4.4, 3.4), (-3, .4)),
            thigh=((-4.6, -1), (-2.4, -3), (-1.6, -2), (1.4, -4.4), (1.8, -2.4), (4.4, -1.8), (2.8, .6), (3.4, 4), (.8, 2.4), (-1.4, 4.4), (-2, 1.8), (-4, 2.2)))
def depths(o):
    """how many px each px of o lies in from its rim, 1 at the rim"""
    d = {}; left = set(o); n = 0
    while left: n += 1; skin_ = {p for p in left if any(e not in left for e in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)))}; d.update(dict.fromkeys(skin_, n)); left -= skin_
    return d
def wound(px, q, P):
    """a piece works loose, is gone, and there he is open like an oven: a ragged hole, white far in, sky and blue to its rim, its upper edge in shade. it cools from the rim inward, the stone grows in after it and shuts"""
    if q.lv < 2: return
    for at, where, *_, size in FALLS[q.lv]:
        if where == 'back': continue
        age = (q.t - at + 8) % LOOP - 8; x, y = seat(q, P, where); x, y = round(x), round(y)
        if age > 54: continue
        dark = q.coat in ('black', 'violet'); k = {2: .8, 3: 1.2}[size]; free_ = lambda p: p in px and p not in q.flame
        o = {p for p in poly([(x + a * k, y + b * k) for a, b in DOOR[where]]) if free_(p)}; d = depths(o)
        if age < 0:                                                      # the light finds the way round the piece that will go
            for (a, b), n in d.items():
                if n == 1 and px[a, b] != 'k' and (a - x) * (1 if q.side else -1) + 5 < (age + 9) * 1.5: px[a, b] = ('y' if age > -4 else 'b') if dark else ('b' if age > -4 else 'n')
            continue
        shut_ = {2: 3.4, 3: 4.4}[size] * ease(age, 16, 54); cool = 1.6 * ease(age, 3, 34); beat_ = .3 * math.sin(2 * math.pi * q.t * 4 / LOOP); left = {p for p, n in d.items() if n + .9 * soft(*p, 4) - .45 > shut_}
        for a, b in left:
            v = d[a, b] - .35 * shut_ - cool + beat_ + .22 * (b - y) / k + 1.1 * (soft(a * 1.4, b * 1.4, size) - .5); px[a, b] = 'k' if (a, b - 1) not in left and d[a, b] < 2 else 'W' if v > 2.1 else 'y' if v > .95 else 'b' if v > -.7 else 'n'
        for a, b in left:
            for e in ((a - 1, b), (a, b - 1), (a + 1, b), (a, b + 1)):
                if e not in left and free_(e) and px[e] != 'k': px[e] = 'k' if e[1] < b or e[0] < a else ('b' if age < 24 and dark else 'k' if dark else 'n')
def light(q, x, y, v, part):
    """at rest snow is only in the fire and in a wound, the cracks stay blue; awake all of it burns"""
    if q.glow < .4: v = min(v, .8)
    frame(q)
    if part == 'flame': q.flame.add((x, y))
    return dict(F='W', G='y', H='b', D='n')[ember(v)] if part == 'flame' else dict(F='W', G='W', H='y', D='y')[ember(v)] if part in ('vein', 'rim') and q.coat not in ('black', 'violet') else ember(v)
def hide(q, x, y, c, part):
    """the fire over him lights his upper edges"""
    if c == 'A' and q.lv > 1 and part in ('trunk', 'tail', 'plate') and q.coat in ('black', 'violet'): return 'G' if soft(x * .6, y * .6, 2) + .35 * wave(q.t, 2, -.02 * x) > .52 else 'H'
    return c
def lining(q, x, y, u, v, c, far):
    """awake the wings burn like paper: a bright line eats in from the hem, behind it the skin is all glow, and it goes out again"""
    k = clamp(q.glow * 1.3 - .3)
    if q.lv < 3 or k <= .05: return c
    t = q.t / LOOP; e = 1.02 - k * (.27 + .07 * math.sin(2 * math.pi * (v * 3 + 2 * t)) + .06 * math.sin(2 * math.pi * (v * 7 - 3 * t) + 2)); hot = q.coat in ('black', 'violet')
    return c if u < e - .05 else 'n' if u < e and hot else 'y' if u < e + .07 else 'b'
def after(px, q, P):
    frame(q); wound(px, q, P); q.fire = o = mane(q, P, px); w = wings(q, P)
    e = low(q, P); px.update({p: TONE[k] for p, k in e.items() if p not in q.flame})
    for p, k in w.items(): o[p] = max(o.get(p, 0), k)
    if q.lv > 0:                                                         # its roots eat into his edge
        top = {}
        for x, y in px: top[x] = min(top.get(x, 9), y)
        px.update({p: TONE[k] for p, k in o.items() if p in px and (p[1] <= top[p[0]] + 1 or p in w and px[p] == 'k')})
def under(put, q, P):
    o = q.fire
    if o: air(put, q, fire_of(o), 0, 0)
    if q.lv > 1: sparks(put, q, P); burst(put, q)
    pieces(put, q, True)
def flat(put, q, P): scorch(put, q)
def over(put, q, P):
    pieces(put, q, False)
def sparks(put, q, P):
    """heat: sparks go up from the fire on his back, a dash that thins"""
    n = {2: 4, 3: 8}[q.lv]
    def one(age, s):
        x = (-20 + 26 * noise(s, 1)) if q.side else (-1 if s % 2 else 1) * (9 + 9 * noise(s, 1)); up = lift(q) + {2: 20, 3: 24}[q.lv] + age * (.75 + .3 * noise(s, 2)); x += 2.4 * math.sin(age * .22 + s) - (age * .25 if q.side else 0); put({(0, 0): 'W', (0, 1): 'y', (1, 1): 'y'} if age < 7 else {(0, 0): 'y', (0, 1): 'b'} if age < 16 else {(0, 0): 'b', (0, 1): 'b'}, x, -1, up)
    bits(q, [(round(i * LOOP / n + 5 * noise(i, 9)), i) for i in range(n)], 25, one)
def burst(put, q):
    """the blow with which he opens: a sheaf of sparks off his back, long streaks that thin as they fall"""
    if q.lv < 2: return
    def one(age, s):
        out = ((s * 7 % 11) / 5 - 1.1) * 2.3; at = lambda a: fly(max(0, a), out, {2: 2.5, 3: 3}[q.lv] + 1.1 * noise(s, 4), .15, lift(q) + {2: 18, 3: 24}[q.lv])[:2]; (x, h), (u, v) = at(age), at(age - 2.4 * (1 - age / 40)); o = arms.line((0, 0), (u - x, h - v)); o = list(o); n = len(o)
        put({(a, b + c): 'W' if i < n * .4 and age < 12 else 'y' if age < 15 and i < n * .75 else 'b' for i, (a, b) in enumerate(o) for c in ((0, 1) if i < n * .5 and age < 14 else (0,))}, x - (4 if q.side else 0), -1, h)
    bits(q, [(40 + i % 3, 100 + i) for i in range({2: 6, 3: 11}[q.lv])], 20, one)
def trace(q, age, seed):
    """the blow of his fist: sparks out over the grass, small flames stand in the cracked print and go out one by one"""
    L = q.lv; f = {}; o = {p: 'b' if v > .5 else 'n' for p, v in crack(q, age, seed).items()}
    if age < 8 and L > 1:
        for i in range(2 + L):
            a = math.pi * (i + .5) / (2 + L); d = 5 + age * (1.2 + .5 * noise(i, seed)) * (.6 + .2 * L); x, y = math.cos(a) * d, -math.sin(a) * d * .6 + age * age * .08; o.update({(round(x), round(y)): 'W' if age < 4 else 'y', (round(x - math.cos(a) * 1.4), round(y + math.sin(a))): 'y' if age < 5 else 'b'})
    for i, (x, h) in enumerate({1: ((1, 1),), 2: ((-3, .6), (3, 1)), 3: ((-4, .6), (4, 1))}[L]): lick(f, q, x, 1 + i % 2, (5, 8, 11)[L - 1] * h * clamp(age / 5) * (1 - ease(age, 20 - 3 * i, 38 - 2 * i)), (3, 4.4, 5.6)[L - 1] * (.6 + .4 * h), i % 2 * 5 - 2.5, 30 + i + seed, 1, 9)
    return {**o, **fire_of(f)}
