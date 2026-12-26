# shears_skin.py: the Shears in three textures, outline and grip as in shears.py: a From the Smith (work in the steel), b What They Have Cut (it has
# stayed on them), c Not Steel At All (bronze, black glass, a black horn).
# each a blade first: dark body, one bright edge, a wound root. masses are tones by place, every small thing is a stroke laid AFTER the turning:
# it keeps its px at any angle. moves, timing, foes and the ground are shears.py's own; blade, smear, glint, threads and scrap are the look's
import shears as S
from shears import *
Q = random.Random(11); NAME = 'abc'
EDGE = {1: [(5, -2.4), (8, -4.4), (13, -3.4), (19, .8), (18, 1.9), (6, 2)],
    2: [(5, -1.6), (9, -3.2), (15, -2.8), (27, .3), (27, 1.3), (6, 1.8)],
    3: [(5, -2.4), (7, -6.4), (13, -6.6), (24, -3), (30, 1.4), (29, 2.8), (6, 2.6)]}
# a square heel and a straight back: a knife, no leaf. c3: the rings of the horn stand out of its back, close at the root, wide apart to the tip
RIDGE = ((7.8, 1.5), (11.6, 1.6), (16.4, 1.3))
KNIFE = [(5.8, -1.6), (6.2, -3.8), (10.4, -3.9), (20.8, 1.3), (20.2, 2.1), (6, 2.1)]
FORM = dict(a1=KNIFE, b1=KNIFE, c1=KNIFE,
    c3=[(5.4, -2.4), (6.4, -4.4)] + [q for u, h in RIDGE for q in ((u - 1.3, -4.3 + (u - 6) * .13), (u - .8, -4.3 + (u - 6) * .13 - h), (u + 1.1, -4.3 + (u - 5) * .13 - h), (u + 1.4, -4.3 + (u - 5) * .13))] + [(30, 1.4), (29, 2.8), (6, 2.6)])
def form(key): return FORM.get(key) or EDGE[int(key[1])]
def across(key, u):                                     # the blade's back and edge at u
    P = form(key); o = []
    for (a, b), (c, d) in zip(P, P[1:] + P[:1]):
        if min(a, c) <= u <= max(a, c) and a != c: o.append(b + (d - b) * (u - a) / (c - a))
    return (min(o), max(o)) if o else (0, 0)
def wave(v0, a, f, p, u0, u1, c): return [(u0 + i * .5, v0 + a * math.sin((u0 + i * .5) * f + p), c) for i in range(int((u1 - u0) * 2) + 1)]
def line(u0, v0, u1, v1, c): n = max(1, math.ceil(max(abs(u1 - u0), abs(v1 - v0)) * 2)); return [(lerp(u0, u1, i / n), lerp(v0, v1, i / n), c) for i in range(n + 1)]
# ---- what lies in a blade: base(u, v) -> tone or None (a nick), marks: strokes [(u, v, tone)], over: strokes that may stand out of the outline. t: the look's own slow step
def a1(t):                                              # three long planes of the hammer from hilt to tip; one after another turns to the light as he goes
    lit = (0, 1, 2, 1)[t // 2 % 4]
    def base(u, v):
        if v > .9: return 'W'
        a, b = -3.9 + max(0, u - 10.4) * .48, .9; i = min(2, int((v - a) / (b - a) * 3)) if v > a else 0
        return 'y' if i == lit else 'nbn'[i]
    return base, [], []
def a2(t):
    m = []
    for i in range(6): u = 7.2 + i * 3; v = lerp(-1.6, -.5, i / 5); m += line(u, v + .7, u + 1.3, v - .7, 'W' if t % 14 == i else 's')
    return lambda u, v: 'W' if v > .6 else 'y' if v < -1.9 + (u - 9) * .07 else 'b', m, []
def a3(t):                                              # folded and twisted: the layers run the length in slow waves; a gleam walks along them
    def base(u, v):
        if v > 1.3: return 'W'
        c = 'b' if v > .6 else 'nbyyWWyb'[int((v + 1.8 * math.sin(u * .5)) / 5 % 1 * 8)]; return {'n': 'b', 'b': 'y', 'y': 'W', 'W': 'W'}[c] if 0 <= u + v - (t % 24) * 2.2 < 3.4 else c
    return base, [], []
NICK = ((10.2, 1.9), (15, 1.6))
RUST = ((6.8, -.8, 2.5), (13.2, -1.5, 1.6))
def b1(t):                                              # one calm body of dark iron, rust has eaten three patches into it; the edge a single line but for two nicks; a tuft of wool caught at the root
    def base(u, v):
        if any(v > 2.2 - b + abs(u - a) * 1.7 for a, b in NICK): return None
        d = min(math.hypot(u - a, v - b) - r for a, b, r in RUST)
        return 'W' if v > .9 else ('u' if d < -1.1 and u < 9 else 'w') if d < 0 else 'n'
    return base, [], [('v', (8, -3.4 + math.sin(t * math.pi / 4) * .4, 0))]
CURL = [{(x - len(r) // 2, y - len(R_) // 2): c for y, r in enumerate(R_) for x, c in enumerate(r) if c != '.'} for R_ in (('.WW', 'WWy', '.y.'), ('.WWW.', 'WWyWW', 'WyyWy', 'y.yyw', 'w..w.'), ('..WWW..', '.WWyWWW', 'WWyWWyW', 'WyyWyWy', 'yWyyyyw', 'w.yw.y.', '...w.w.'))]
def b2(t):                                              # old linen wound round the root, the edge has cut it open; one red thread alone over the bare steel
    c = []
    for i in range(17):
        u = 5.8 + i * .25; a, b = across('b2', u); c += line(u - .5, a - .3, u + .5, (.1, -.5, .3)[i // 4 % 3], 'u' if i in (3, 4, 8, 9, 10, 15) else 's')
    return lambda u, v: 'W' if v > .4 else 'y' if v > -.9 else 'b', [], [('t', line(14, across('b2', 14)[0] - .3, 16.4, across('b2', 16.4)[1] + .1, 'r')), ('t', c)]
SHAG = ((8, .2, 5), (12, -.6, 5)); LUMP = ((15.6, -4.2, 0), (12.4, -4.8, 1), (8.6, -4.2, 2))    # a hank: where it sits, how long it hangs; a lump of curls
def b3(t):                                              # dark steel, a torn piece of fleece grown fast on its back behind the root: curls, and under them dirty hanks that hang
    s = lambda i: math.sin(t * math.pi / 4 + i)
    return lambda u, v: 'W' if v > .9 else 'b' if v > -.6 or v > -4.4 + (u - 8) * .16 and v < -2.8 + (u - 8) * .14 else 'n', [], [('h', (u, v, n, s(i) * .8, i)) for i, (u, v, n) in enumerate(SHAG)] + [('l', (u, v + s(i) * .5, r)) for i, (u, v, r) in enumerate(LUMP)]
def c1(t):                                              # bronze gone black and wine, torn flakes of pale blue crust on it, a little gold worn bare at the root; the edge thin and white as bone
    def base(u, v):
        if v > 1.1 or u > 18.6: return 'W'
        z = soft(u * .95 + 2, v * .95 + 30, 8) - max(0, v) * .12
        return 's' if math.hypot(u - 7, v + .4) < 1.1 else ('y' if z > .6 else 'b') if z > .53 else 'n' if v < -1.6 + (u - 8) * .16 else 'w'
    return base, [], []
CHIP = ((10.4, 3.2, 2.6), (17.4, 3, 2.5), (22.6, 2.2, 1.2), (13.4, -4.8, 2.6), (20.6, -3.2, 1.9))
def c2(t):                                              # black, all of it; one white line, broken where the bites are
    def base(u, v):
        d = min(math.hypot(u - a, v - b) - r for a, b, r in CHIP)
        if d < 0: return None
        if d < 1 and t // 3 % 9 < 5 and math.hypot(u - CHIP[t // 3 % 9][0], v - CHIP[t // 3 % 9][1]) < 3: return 'y'       # one bite after another catches the light
        return 'W' if .3 < v + (u - 9) * .01 < 1.35 else 'k'
    return base, [], []
def c3(t):                                              # a black horn: ridges stand out of its back and die out before the edge, a long split, the edge ground to bone
    m = []
    for i, (u, h) in enumerate(RIDGE):                  # a ring: a knuckle on the back, lit on its crown, its groove dies out half way to the edge
        a = -4.3 + (u - 5.5) * .13 - h; g = t % 16 in (i * 2, i * 2 + 1)
        for k in range(12 - 2 * i):
            e = k / 2; w = e * e * .05
            m += [(u - .9 + w + z, a + .5 + e, ('W' if g else 'y') if e < .6 and z else 'b' if e < 2.6 else 'n') for z in ((0, .5, 1) if e < 2 else (1,))] + [(u + 1.3 + w, a + 1.4 + e, 'k')]
    split = line(29, 1.1, 23, .4, 'k') + line(23, .4, 19.5, -.7, 'k')
    return lambda u, v: 'W' if v > .9 else 'w' if v > -.2 else 'n', m + split, []
LOOK = dict(a1=a1, a2=a2, a3=a3, b1=b1, b2=b2, b3=b3, c1=c1, c2=c2, c3=c3)
# grip: shank, its winding, ring, the ring's far side. a dark or red winding and a black gap part the blade from his sleeve
GRIP = dict(a1=('w', 'r', 'b', 'n'), a2=('r', 'w', 'y', 'b'), a3=None, b1=('w', 'r', 'n', 'w'), b2=('w', 'k', 'y', 'b'), b3=None, c1=('w', 'k', 'w', 'w'), c2=('r', 'w', 'n', 'k'), c3=None)
COLLAR = ('a1', 'b1', 'b2', 'c1')
HORN = dict(a3=('w', 'e', 'u'), b3=('k', 'u', 'w'), c3=('k', 'b', 'n'))     # its rings, its lit rim, its body
def grip(key, u, v, bare):
    l = int(key[1]); G = GRIP[key]; h = HORN.get(key)
    if bare and u < -.6: return (G[2] if G else h[2] if key != 'a3' else 'w') if u > -4.5 and abs(v) < 1.2 else None
    if key in COLLAR and 3.4 <= u <= 5.8: return ('w' if u < 4.9 else 'k') if abs(v) < 3.3 else None         # a dark collar, broader than the shank: here the hand ends and the blade begins
    if key != 'a3' and 0 <= u <= 5.6 and abs(v) < (1.4, 1.3, 1.6)[l - 1]:
        if u > 4.7: return 'k'
        a, b = G[:2] if G else ('r', 'w'); return b if int(u + v * .6 + 4) % 3 == 0 else a
    if l == 1: q = math.hypot(u + 3, v - 2.2); return ('s' if key == 'c1' and abs(u + 5.6) < 1.1 and v < 3 else G[2] if u < -4 or v < 1 else G[3]) if 2.2 < q < 4 and (u < -1.5 or v < 1) else None
    if l == 2: q = math.hypot(u + 3.4, (v - .6) * 1.05); return ('W' if key != 'c2' and v < -.8 and u < -3 else G[2] if v < 2 else G[3]) if 2.4 < q < 4.4 else None
    if key == 'a3' and -.5 <= u <= 5.4 and abs(v) < 1.5: return 'u' if v < 0 else 'w'
    for j in range(34):
        t = j / 33; a = -1.9 - t * 7.6; q = 4.6 - 3.3 * t; w = 1.7 - 1.2 * t
        if math.hypot(u + 3.4 - math.cos(a) * q, v + 2.4 - math.sin(a) * q * .95) < w: return h[0] if j % 5 == 0 else h[1] if math.hypot(u + 3.4, v + 2.4) > q + (0 if key == 'a3' else .5) else h[2]
@functools.lru_cache(maxsize=20000)
def skin(key, ang, tall, way, bare=False, t=0):         # -> px round the hand
    P = form(key); k = tall / 10; base, marks, over = LOOK[key](t); a = math.radians(ang); cu, cv = math.cos(a), math.sin(a); body = set()
    at = lambda u, v: (round(u * k * cu - v * way * cv), round(u * k * cv + v * way * cu))
    def f(u, v):
        u /= k; v *= way; return base(u, v) if inside(P, u, v) else grip(key, u, v, bare)
    px = shape(f, ang, (32, 12))
    for u, v, c in marks:
        p = at(u, v)
        if p in px: px[p] = c
    px = ink(px)
    for kind, q in over:
        if kind == 'l':                                 # a lock of fleece, lit from above at any angle; steel shows dark round it
            x, y = at(q[0], q[1])
            for (i, j), c in ink(CURL[q[2]]).items(): px[x + i, y + j] = c if c != 'k' else {None: 'k', 'k': 'k', 'W': 'W', 'y': 'y'}.get(px.get((x + i, y + j)), 'n')
        elif kind == 'h':                               # a hank hangs straight down at any angle: lit crown, pale strands, a dirty torn end
            x, y = at(q[0], q[1]); n, sw, i = q[2:]; w = {}
            for c in range(-2, 3):
                m = n - (1, 0, 3, 1, 4)[(c + 2 + i) % 5] - abs(c)
                for r in range(m): w[x + c + round(sw * r / n), y + r - 1 + abs(c) // 2] = 'W' if r < 1 + (c < 0) else 'w' if r == m - 1 else 'b' if c == (i % 3) - 1 and r > 2 else 'y'
            px.update({p: 'n' for p, q_ in ink(w).items() if q_ == 'k' and px.get(p, 'k') != 'k'})
            [px.setdefault(p, 'k') for p in ink(w)]; px.update(w)
        elif kind == 'v':                               # a wisp caught on the back
            x, y = at(q[0], q[1]); w = {(0, -1): 'W', (-1, 0): 'W', (0, 0): 'W', (1, 0): 'y', (-1, 1): 'y', (0, 1): 'b'}
            [px.setdefault((x + i, y + j), 'k') for i, j in ink(w)]; px.update({(x + i, y + j): c for (i, j), c in w.items()})
        else:
            e = {at(u, v): c for u, v, c in q}; [px.setdefault(p, 'k') for p in ink(e)]; px.update(e)
    return px
# ---- the look's own stuff: what it sheds, throws, drags
def bit(key, q):                                        # one piece of it, drawn: 5 to 12 px, a shape, a dark side
    P = {'a1': (ink({(0, 0): 'W', (1, 0): 'y', (2, 0): 'b', (1, 1): 'n'}), ink({(0, 0): 'b', (1, 0): 'b', (0, 1): 'n'})),
        'a2': ({(0, 0): 's', (1, 0): 's', (2, 1): 's', (3, 1): 'o'}, {(0, 1): 's', (1, 0): 's', (2, 0): 'o'}),
        'a3': ({(0, 1): 'y', (1, 0): 'W', (2, 0): 'W', (3, 0): 'y', (4, 1): 'b', (4, 2): 'b'}, {(0, 0): 'W', (1, 1): 'W', (2, 1): 'y', (3, 0): 'b'}),
        'b1': (ink({(0, 0): 'u', (1, 0): 'u', (1, 1): 'w'}), ink({(0, 0): 'n', (1, 0): 'n', (0, 1): 'w'}), ink({(0, 0): 'u', (1, 0): 'w', (1, 1): 'w', (2, 1): 'w'}), {(1, 0): 'W', (2, 0): 'W', (0, 1): 'W', (1, 1): 'y', (2, 1): 'y', (3, 2): 'y'}),
        'b2': (ink({(0, 0): 's', (1, 0): 's', (2, 0): 'u', (1, 1): 's', (2, 1): 's', (3, 1): 'u'}), ink({(0, 0): 's', (1, 0): 'u', (0, 1): 's'}), {(0, 1): 's', (1, 0): 's', (2, 0): 'u', (3, 1): 's', (4, 1): 'u'}, ink({(0, 0): 'u', (1, 0): 's', (2, 1): 's'}), {(0, 0): 'r', (1, 0): 'r', (2, 1): 'r', (3, 1): 'r'}),
        'b3': tuple({(x, y): c for y, r in enumerate(R_) for x, c in enumerate(r) if c != '.'} for R_ in (('.WW..', 'WyyWW', 'y.by.', 'w..w.'), ('..WW.', 'WWyyW', '.b.yy', '.w..w'), ('.WW.', 'Wyyb', 'y.y.', 'w...'))),
        'c1': (ink({(0, 0): 'y', (1, 0): 'y', (2, 0): 'b', (1, 1): 'b'}), ink({(0, 0): 'y', (1, 0): 'y', (0, 1): 'b'}), ink({(0, 0): 'w', (1, 0): 'w', (1, 1): 's'})),
        'c2': (ink({(0, 0): 'W', (0, 1): 'k', (1, 1): 'k', (0, 2): 'k', (1, 2): 'k'}), {(0, 0): 'W', (1, 0): 'k', (1, 1): 'k', (2, 1): 'k', (0, 1): 'k'}, {(0, 0): 'W', (1, 1): 'k', (0, 1): 'k', (1, 0): 'k'}),
        'c3': (ink({(0, 1): 'W', (0, 0): 'y', (1, -1): 'b', (2, -1): 'n', (3, 0): 'n'}), ink({(0, 0): 'y', (1, 0): 'b', (2, 1): 'n'}), ink({(0, 0): 'W', (1, 0): 'W', (2, 1): 'w'}))}[key]
    return P[q % len(P)]
LIGHT = dict(a3=.08, b3=.07, b2=.09, b1=.09, a2=.1)     # how fast it falls; iron, bronze, glass and horn drop
def shed(h, x, y, up, n, way=0, wide=120, power=1.6, lift=1.6, rest=20):
    for i in range(n): a = math.radians(way + (i / max(1, n - 1) - .5) * wide + Q.uniform(-12, 12)); p = power * Q.uniform(.5, 1.15); h.c.pieces.append(Piece(bit(h.look, Q.randrange(30)), x, y + Q.uniform(-1, 2), max(1, up), math.cos(a) * p, math.sin(a) * p * .5, lift * Q.uniform(.6, 1.2), max(.05, LIGHT.get(h.look, .15) * (1 if power < 1 else 2)), Q.choice((-.12, .1, .14)), rest=rest, bounce=.25 if h.look in ('a1', 'c1', 'c2', 'c3') else 0))
THREAD = dict(a2=('s', 's', 's'), b2=('s', 'r', 'u'), c2=('W', 'y', 'W')); STEP = dict(a1=3, a2=2, a3=2, b1=4, b2=9, b3=4, c1=2, c2=3, c3=2); LOOP = dict(a1=8, a2=14, a3=24, b1=8, b3=8, c1=24, c2=9, c3=16)
class Blade(S.Half):
    def __init__(s, key, off=False): super().__init__(int(key[1]), off); s.key = key; s.q = None
    def live(s, h):
        s.t += 1
        if not h.held or not h.calm: return
        k = {'1': 18, '2': 12, '3': 14}[s.key[1]]; k = k // 2 if abs(h.vx) > 1 else k
        if s.t % k == (k // 2) * s.off: x, y, up = h.tip(s.reach * (.45 + .4 * Q.random())); shed(h, x, y + 1, max(3, up), 1, 180 if h.f > 0 else 0, 60, .5, .7, 14)
    def draw(s, h, at, ang):
        S_ = h.dir in ('left', 'right'); k = 1 if S_ else lerp(1, .74, abs(math.sin(math.radians(ang)))); w = (1 if not s.off else -1) * (h.f if h.dir != 'down' else 1); ang = ang % 360
        if s.q is None or abs((ang - s.q + 180) % 360 - 180) > 3.5: s.q = ang     # a breath or a bob does not turn it: its px stand still
        a = round(s.q) % 360; t = s.t // STEP[s.key] % LOOP.get(s.key, 1); t = a // 25 % 3 + 3 * t if s.key == 'c2' else t; q = {(x + at[0], y + at[1]): v for (x, y), v in skin(s.key, a, round(k * 10), w, h.dir == 'down', t).items()}
        if s.l == 3:                                    # the fleece round his fist, as it was, in the steel look alone: on the others it hid the winding and looked like his sleeve
            for i in range({'a3': 3}.get(s.key, 0)): b = lock((3.4, 2.8, 2)[i], i + 3 * s.off + 1); dx, dy = -h.f * (1 + i * 2.6) - max(-3, min(3, h.vx)) * i * .6, 1 + i * .6 + math.sin(s.t * .22 + i) * (.4 + i * .5) - (i * 1.2 if abs(h.vx) > 1 else -i); q.update({(x + round(at[0] + dx), y + round(at[1] + dy)): v for (x, y), v in b.items()})
        if s.key == 'b2':                               # the linen's torn end hangs short; as he runs it streams, and the red thread's end with it
            r = math.radians(s.q); v = max(-1, min(1, (h.vx * h.f) / 2.2 if h.calm else .5))
            for j, (u, n) in enumerate(((9, 6 + round(4 * abs(v))), (15, round(9 * abs(v)) if abs(v) > .6 else 0))):
                x, y = at[0] + math.cos(r) * u * k, at[1] + math.sin(r) * u * k
                for i in range(n):
                    e = i / n; p = round(x - h.f * i * (.3 + .65 * abs(v)) + math.sin(s.t * .3 - i * .6) * e), round(y + 1 + i * (.85 - .7 * abs(v)) + math.cos(s.t * .3 - i * .5 + j) * e * abs(v) * 1.8); q.setdefault(p, 'r' if j else 's')
                    if j == 0 and i < n - 2: q.setdefault((p[0], p[1] + 1) if abs(v) > .4 else (p[0] - h.f, p[1]), 'u')
        q.update({(round(at[0]) + i, round(at[1]) + j): 'e' if i + j < 1 else 'o' for i in (0, 1) for j in (0, 1)})
        return {p: v for p, v in q.items() if h.dir == 'up' or not (-7 < p[0] < 6 and -23 < p[1] < -12)}
    def under(s, h, at, ang):
        px = super().under(h, at, ang); T = THREAD.get(s.key)
        return {p: (v if s.key == 'a2' else T[p[0] // 3 % 3]) for p, v in px.items()} if px else px
NOW = ['a']
class Him(S.Shearer):
    def __init__(s, c, x, y, level, dir='right'): super().__init__(c, x, y, level, dir); s.look = f'{NOW[0]}{level}'; s.weapon, s.off = Blade(s.look), Blade(s.look, True)
    def carry(s, act):
        super().carry(act)
        if act == 'idle' and s.c.t - s.snip_ == 8: x, y, up = s.tip(s.weapon.reach * .7); shed(s, x, y + 1, max(3, up), 3 + (s.l > 1), 0, 150, .9, 1.1, 14)
# ---- the way of a half: made of what the blade is made of. tone(a across -1 inner..1 outer, t along, k its age, x, y, seed)
def faceted(a, t, k, x, y, z): return None if k > 1 and soft(x, y, z) < (k - 1) * .13 else 'W' if a < -.2 else 'b' if a > .62 else 'n' if a < -.04 or .3 < a < .42 else 'y'     # the blade's long planes, drawn out
def hair(a, t, k, x, y, z): return 'W' if k < 4 else 'y'
def wound(a, t, k, x, y, z): q = t + a * .06; return 'W' if a > .35 or not .3 < q < .5 else 'u' if .38 < q < .41 or q > .47 else 's'
def layers(a, t, k, x, y, z): return None if k > 1 and soft(x, y, z) < (k - 1) * .13 else 'WWyWby'[int((a * 1.1 + .45 * math.sin(t * 13) + 5) * 3) % 6]
def nicked(a, t, k, x, y, z):                           # white iron light, one dark groove along it where the nicks are, flakes of rust off its outer side
    return ('n' if k < 3 else None) if abs(a + .12) < .3 + .03 * k and .3 < t < .9 else 'W' if a > -.66 else None if soft(x, y, z) < .35 + k * .1 else 'u' if soft(x, y, z + 3) > .5 else 'w'
def woolly(a, t, k, x, y, z):                            # a fleece torn along: hanks of unlike length on the outer side, dirt in their ends, the clean line of steel inside
    c = abs(math.sin(t * 13 + 1.3 * math.sin(t * 7))) ** .8; m = .05 + .95 * c
    return None if a > m or k > 1 and a > -.4 and soft(x, y, z) < (k - 1) * .14 else 'W' if a < -.45 else 'w' if a > m - .16 else 'b' if a > m - .36 or c < .3 else 'y' if a > .05 else 'W'
def crusted(a, t, k, x, y, z): return 'W' if a < -.25 else None if soft(x, y, z) < .12 + k * .14 else 'y' if soft(x * .7, y * .7, z + 5) > .58 else 'n' if a > .5 else 'w'
def glassy(a, t, k, x, y, z): return None if k > 0 and soft(x, y, z) < k * .16 else 'W' if abs(a + .1) < .24 else 'k'
def ringed(a, t, k, x, y, z):                            # bone white cut, the horn's rings stand off its outer side, further apart to the tip
    q = (t ** .6 * 8 - a * a * .4) % 1; return None if k > 1 and soft(x, y, z) < (k - 1) * .13 else 'W' if a < -.1 else None if q < .24 and a > .55 else 'k' if q < .3 else 'b' if a > .72 or q > .86 else 'n'
WAY = dict(a1=(2.9, faceted), a2=(1.6, hair), a3=(4.6, layers), b1=(3.4, nicked), b2=(1.7, wound), b3=(5.4, woolly), c1=(2.9, crusted), c2=(3, glassy), c3=(4.6, ringed))
def smear(h, off, a0, a1, step=0, big=1.0, n=5, up=None):
    l, key = h.l, h.look; P = S.arc(h, a0, a1, step, big, up); f = (1 if not off else -1) * (h.f if h.dir != 'down' else 1); y0 = h.y; seed = Q.randrange(99); W, tone = WAY[key]; W *= big ** .5; hx, hy, hf = h.x, h.y - 8, h.f; o = []
    if l == 3: o = [(*P[i], bit(key, seed + i), i / 22) for i in ((6, 13) if big < 1.2 else (3, 9, 15))]
    def d(sc, k):
        k0 = (0, 0, .3, .55, .74, .86, .93)[min(6, k)]; T = {}
        if key == 'a2' and k < 7:                       # a seam: a gold stitch across the line every few px, they stay a moment longer than the light and fall
            for z in range(2, 21, 3):
                if z / 22 < k0 - .3: continue
                (x0, y_), (x1, y1) = P[z], P[z + 1]; r = math.hypot(x1 - x0, y1 - y_) or 1; ux, uy = (x1 - x0) / r, (y1 - y_) / r
                for i in range(-6, 7): e = i / 2; T[round(x0 - uy * e + ux * e * .6), round(y_ + ux * e + uy * e * .6 + max(0, k - 3) * 1.5)] = 's' if e < 2 else 'o'
        if key in ('b2', 'c2') and k < 6:               # threads of three cloths, or drawn glass, dragged after the tip in loops
            for z in range(3 if key == 'b2' else 0):
                a, b = P[round(22 * (.06 + .26 * z))], P[min(22, round(22 * (.42 + .28 * z)))]
                if k > 3 + z: continue
                for i in range(25): t = i / 24; g = (5 + 3 * k) * 4 * t * (1 - t); X, Y = round(lerp(a[0], b[0], t) - hf * g * .8 + math.sin(i * .8 + k) * .8), round(lerp(a[1], b[1], t) + (g * .35 if not off else g * .2) + k); T[X, Y] = THREAD[key][z]
        px = S.sliver(P, W * (1, 1, .85, .65, .5, .35, .3)[min(6, k)], lambda a, t, x, y: tone(a * f, t, k, x, y, seed), k0, 1., f if l == 3 else 0)
        z = 1.2 if h.dir != 'up' and l < 3 else -.2; key == 'a2' and lay(sc, ink(px) if k < 4 else px, y0, z, True); lay(sc, T, y0, z + .1 if key == 'a2' else 1.1, True); key == 'a2' or lay(sc, ink(px) if k < 4 else px, y0, z, True)
        for x, y, q, t in o:
            if t >= k0 - .2 and k < 5: e = k * .8; vx, vy = x - hx, y - hy; r = math.hypot(vx, vy) or 1; sc.put(Cell(q), x + vx / r * (4 + e), y0, lift=y0 - y - vy / r * (4 + e) + k * .4, shadow=False, z=1.1)
    fx(h.c, n + (l == 3) + (big > 1.2) + (key == 'a2'), d)
    def fall():                                         # what came off the way falls where it was
        for i in ((8, 15) if big < 1.2 else (5, 10, 15, 19)): x, y = P[i]; h.c.pieces.append(Piece(bit(key, seed + i), x, y0 + Q.uniform(-2, 4), max(2, y0 - y), Q.uniform(-.4, .4) + .3 * hf, 0, Q.uniform(.2, .8), LIGHT.get(key, .13) + .03, Q.choice((-.1, .1)), rest=14, bounce=0))
    later(h.c, 4, fall)
GLINT = dict(a1='Wy', a2='Ws', a3='Wy', b1='Wu', b2='Ws', b3='Wy', c1='Wy', c2='Wk', c3='Wn')
def meet(h, x, y, up, size=1.0):                        # where the edges pass each other
    l, key = h.l, h.look; L = round((5, 7, 9)[l - 1] * size); A, D = GLINT[key]; far = 0 if h.f > 0 else 180
    ARMS = ((1, 34), (1, 146), (.55, 90)) if key != 'c2' else ((1, 28), (.8, 62), (1, 150), (.6, 100), (.7, 118))        # glass: it cracks, a star with uneven arms
    def d(sc, k):
        q = L * (1, 1.25, .7, .35)[k]; px = {}
        for s, a in ARMS:
            for i in range(-round(q * s * 2), round(q * s * 2) + 1): e = i / 2; w = (1.3 if key != 'c2' else .7) * (1 - abs(e) / (q * s + .1)); [px.__setitem__((round(math.cos(math.radians(a)) * e), round(math.sin(math.radians(a)) * e + j)), A if k < 2 else D) for j in range(-round(w), round(w) + 1)]
        sc.put(Cell(ink(px) if k < 2 else px, True), x, y + 3, lift=up + 3, shadow=False, z=7 if l < 3 else -5)
    fx(h.c, 4, d); key[0] == 'a' and h.c.burst('spark', x, y + 1, up, 3 + l, 2.2, far, 120, life=10, lift=1); shed(h, x + 4 * h.f, y + 1, up, round((2, 2, 2)[l - 1] * size), far, 130, 1.9, 1.7, 16)
def tuft(h, n=1.0):                                     # what a shut clips off: the foe's own, and what the look throws
    def on(g):
        if g.hidden: return
        T = S.hue(h, g); far = 0 if h.f > 0 else 180; wool(h.c, g.x + 8 * h.f, g.y, g.high + 3, (3, 3, 5)[h.l - 1], (2.8, 2.8, 3.1)[h.l - 1], far, 90, (1.4, 1.4, 2.2)[h.l - 1], 2, 15, (T[0], T[1], T[1] if h.l < 3 else T[2])); shed(h, h.x + 14 * h.f, h.y + 2, 10, (4, 6, 7)[h.l - 1], far, 170, 1.8, 2.2, 20)
    return on
def snippets(c, x, y, up, n, way=0, power=1.7, rest=24, tone='s'): shed(c.me, x, y, up, n, way, 120, power, 1.6, rest)
def cradle(h, n, T=()):                                 # shears.py's, the threads in the look's own colours
    C = THREAD[h.look]
    def d(sc, k):
        if h.weapon.thread != 'cradle': return
        a, b = h.hand(), h.hand(True); lo, hi = {}, {}
        for j, q in enumerate((.55, .8, .98)):
            r = h.weapon.reach * q; u, v = math.radians(h.turned(h.ang)), math.radians(h.turned(h.ang2)); A = h.x + a[0] + math.cos(u) * r, h.y + a[1] + math.sin(u) * r; E = h.x + b[0] + math.cos(v) * r, h.y + b[1] + math.sin(v) * r; B_ = 5 + 2 * j + math.sin(k * .9 + j * 2) * 1.5; G = [g for g in T if not g.hidden and g.held_]
            if G: B_ = max(B_, abs(max((g.x * h.f for g in G)) - (A[0] + E[0]) / 2 * h.f) + 6 + 2 * j)
            for i in range(61): t = i / 60; m = math.sin(t * math.pi) ** .7 * B_; (lo if t < .5 else hi)[round(lerp(A[0], E[0], t) + m * h.f), round(lerp(A[1], E[1], t) + (j - 1) * 2 * math.sin(t * math.pi))] = 'W' if (i + k * 2) % 17 < 2 else C[j] if (i + j * 5) % 13 else 'o' if h.look == 'a2' else C[j]
        lay(sc, lo, h.y, -.45); lay(sc, hi, h.y, 1.2)
    h.weapon.thread = 'cradle'; fx(h.c, n, d)
def again3(h, foe, on=None):
    x, y = h.hand(); shed(h, h.x + x, h.y, 8, 4, 180 if h.f > 0 else 0, 90, 1.2); yield from h.play(B('shears_shear', 0, 4, ang=-78, ang2=62, how='out', go=-2, at=(6, -11), h2=(6, -4))); yield from S.shut(h, foe, on, 1.6, key=False, go=gap(h, foe, stand_off(h, foe)) if foe else 4)
for f in (smear, meet, tuft, snippets, cradle, again3): setattr(S, f.__name__, f)
S.Shearer = Him
SAY = dict(a1='BLACK IRON, EVERY HAMMER BLOW IN IT', a2='BLUED STEEL, SEWN WITH GOLD', a3='FOLDED STEEL, WAVE UPON WAVE', b1='RUST-EATEN IRON, TWO NICKS, A TUFT OF WOOL', b2='OLD LINEN ROUND IT, ONE RED THREAD', b3='FLEECE AND HORN GROWN OVER IT', c1='OLD BRONZE GONE BLACK, A CRUST ON IT', c2='BLACK GLASS, CHIPPED', c3='ONE BLACK HORN, SPLIT, GROUND SHARP')
def scene(look, fn):
    def film(level): NOW[0] = look; Q.seed(11 + level); S.R.seed(7); return fn(level)
    return film
def arms(level):
    c = Land(); h = Him(c, 34, 62, level)
    def go(): keys.say(SAY[h.look]); yield from h.stand(14); keys.stick(1); yield from h.go(34); yield from h.go(50, run=True); keys.stick(); setattr(h, 'snip_', c.t + 12); yield from h.stand(48)
    return c.film(go(), n=90)
SCENES = {f'{k}_{n}': scene(k, fn) for k in NAME for n, fn in (('arms', arms), ('light', S.b_light))}; LEVELS = {}
