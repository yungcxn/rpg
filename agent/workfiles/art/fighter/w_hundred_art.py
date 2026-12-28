# w_hundred_art.py: what the fists of The Hundred do to the field: prints of knuckles, the scorched fan, the hole of a heel, a blow's own splash, licks
# of flame, coals, smoke. the fists themselves: w_hundred_coal.py
from w_hundred_coal import *
def dot(a, x, y, c, lit=None):
    x, y = round(x), round(y)
    if 0 <= x < W and 0 <= y < H:
        a[y, x] = NUM[c]
        if lit is not None: lit[y, x] = True
def sparks(a, lit, P, seed=1):                      # two sizes: a hooked ember with a dark side, a px pair
    for x, y, big_ in P: [dot(a, x + u, y + v, c, lit) for (u, v), c in ({(0, 0): 's', (1, 0): 'W', (0, 1): 'r', (1, 1): 's', (2, 0): 's', (-1, 1): 'r', (0, 2): 'w'} if big_ else {(0, 0): 'r', (1, 0): 's'}).items()]
def smoke(a, lit, x, y, h=16, w=3, t=0, seed=1, n=0, lean=0, tones='WWy'):      # one wisp that winds up, thick low, torn at its head
    r = random.Random(seed); ph = r.uniform(0, 6); amp = r.uniform(1.2, 2.2) * (h / 14) ** .5
    for j in range(round(h)):
        k = j / h; X = x + lean * k * h + amp * math.sin(k * 4.4 + ph - t * .25) * min(1, k * 3); hw = w * (.35 + .65 * math.sin(math.pi * min(1, k * 1.15 + .12)) ** .7) * (1 - .35 * k)
        if k > .55 and noise(j / 2.2, ph + t * .1, seed) < (k - .55) * 1.5: continue
        x0, x1 = round(X - hw / 2), max(round(X + hw / 2), round(X - hw / 2) + 1); [dot(a, i, y - j, tones[0 if (q := (i - x0 + .5) / (x1 - x0)) < .5 and k < .7 else 1 if q < .8 else 2], lit) for i in range(x0, x1)]
def splash(a, lit, x, y, r=12, ang=0, n=7, seed=1, spread=95, k=0):      # where a fist lands, k its age 0 to 3: long and short needles of light off one place, then only their ends fly on
    g = random.Random(seed); L = Layer(); k = min(3, k); r0, r1 = ((.0, .9), (.25, 1.5), (.8, 1.75), (1.35, 1.9))[k]
    for i in range(n + 2):
        A = ang + ((i + .5) / (n + 2) * 2 - 1) * spread + g.uniform(-10, 10); z = 1.0 if i % 2 else g.uniform(.4, .68); d0, d1 = r * r0 * z, r * r1 * z * g.uniform(.85, 1.15); wd = max(1.4, r * (.26, .2, .13, .08)[k] * (1.15 if i % 2 else .8)); L.lens(x + math.cos(math.radians(A)) * d0, y + math.sin(math.radians(A)) * d0, A, d1 - d0, wd, ('sWW', 'sWW', 'rss', 'wrr')[k], 0, .22 if k < 2 else .5)
    L.stamp(a, lit, 'r' if k < 2 else None)
def small_print(a, lit, x, y, f=1, hot=1.0, t=0):    # four pits close in a slight arc, each 4 by 3: hot 1 to 0 it glows, to -.4 it is black with a lip of pale ash, then only singed grass
    if hot < -1.2: return
    for i, (u, v) in enumerate(((-4, -8), (0, -4), (1, 1), (-1, 6))):
        X, Y = round(x) + u * f, round(y) + v; e = hash_(i, t // 7, 3) * .5 + hot
        if hot < -.4: [dot(a, X + p, Y + q, 'g') for p in range(4) for q in range(3) if hash_(X + p, Y + q, 3) > .2 - hot * .6]; continue
        [dot(a, X + p, Y + q, 'k' if q or p == 0 else 'n') for p in range(4) for q in range(3) if (p, q) not in ((0, 2), (3, 0))]
        [dot(a, X + p, Y + 1, 's' if e > 1.05 else 'r', lit) for p in (1, 2) if e > .5]; [dot(a, X + p, Y + 3, 'r' if e > .7 else 'y' if p < 3 else 'g', None) for p in (1, 2, 3)]
class Prints:                                        # all that was struck into the ground: add(x, y, f); each cools over cool frames and stays
    def __init__(s, c, cool=60): s.c, s.q, s.cool = c, [], cool; c.back.insert(0, s.draw)
    def add(s, x, y, f=1, hot=1.0): s.q.append((x, y, f, hot, s.c.t))
    def draw(s, a, t): [small_print(a, s.c.lit, x, y, f, hot - (t - t0) / s.cool, t) for x, y, f, hot, t0 in s.q]
def sod(a, x, y, r, f=1, seed=1):                    # a piece of turf thrown on its edge: earth to us with a lit side, torn grass on top, black only under it
    g = random.Random(seed); P = [(x - r * 1.3, y + 1), (x - r * g.uniform(.8, 1.2), y - r * .6), (x - r * .1 * f, y - r * g.uniform(.8, 1.1)), (x + r * 1.1, y - r * g.uniform(.4, .8)), (x + r * 1.35, y + 1.5)]; m = ground.poly(P); a[np.roll(m, 1, 0) & ~m] = NUM['k']; a[m] = NUM['n']; a[m & ((XX - x) * f > r * .2)] = NUM['u']; a[m & ((XX - x) * f > r * .2) & (hash_((XX // 2).astype(int), YY.astype(int), seed) > .5)] = NUM['w']
    up = m & ~np.roll(m, 1, 0); a[up] = NUM['g']; a[np.roll(up, 1, 0) & m] = NUM['g']; a[np.roll(up, -1, 0) & ((XX.astype(int) + seed) % 3 == 0)] = NUM['g']
def fan(a, lit, x0, y, L, spread, t=0, k=1.0, hot=1.0, seed=1, f=1, heap=True):      # the ground the great one went over: four grooves of its knuckles that part and widen from him on, grass left between, sods turned up along them, embers in twos and threes, a heap where it stopped
    g = random.Random(seed); u = (XX - x0) * f / L; q = np.clip(u, 0, 1); on_ = (u > .05 * noise(XX * 0, YY / 3, seed)) & (u < k - .07 * noise(XX * 0 + 9, YY / 2.5, seed)); w = spread * (.2 + .8 * q ** .8); was = a.copy()
    sing = on_ & (np.abs(YY - y) < w * 1.12) & (noise(XX / 7, YY / 2.2, seed) > .60); a[sing & (was == NUM['l'])] = NUM['g']
    for i, v in enumerate((-.80, -.28, .26, .78)):
        end = 1 - (.10, .0, .04, .14)[i]; yc = y + v * w + 1.6 * (noise(u * L / 13, np.full_like(u, i * 5.0), seed + i) - .5) * 2; h = (1.0 + spread * .105 * q) * (.55 + .9 * noise(u * L / 8 + 9, np.full_like(u, i * 3.0), seed + 1)) * np.clip((end - u) * L / 8, 0, 1) ** .5; z = (YY - yc) / np.maximum(h, .4); live = noise(u * L / 9 + 30, np.full_like(u, i * 7.0), seed + 2) > .24
        m = on_ & (np.abs(z) < 1) & live; a[m] = NUM['w']; a[m & (z < -.05)] = NUM['n']; a[m & (z < -.45)] = NUM['k']; low = on_ & live & (z >= 1) & ~np.roll(on_ & live & (z >= 1), 1, 0); a[low & (hash_((XX // 4).astype(int), i, seed) > .3)] = NUM['u']
        top = m & ~np.roll(m, 1, 0); a[np.roll(top, -1, 0)] = NUM['g']
        for j in range(max(1, round(L / 24))):       # embers lie in the groove, two or three together, uneven
            U = (j + g.uniform(.2, .9)) / max(1, round(L / 24)) * end; e = g.random()
            if U < k and e < .3 + hot: X = x0 + f * U * L; col = min(W - 1, max(0, round(X))); Y = float(yc[0, col]) + 1; glow = hot > .25 + .5 * hash_(j, t // 8, i); [dot(a, X + p * f, Y + r, ('s' if (p, r) == (0, 0) else 'r') if glow else 'k', lit if glow else None) for p, r in ((0, 0), (1, 0), (2, 0), (1, 1), (-1, 0))[:3 + round(e * 6)]]
    if k > .5: [sod(a, x0 + f * L * U, y + v * spread * (.2 + .8 * U ** .8), r * (.6 + .4 * min(1, spread / 26)), f, seed + j) for j, (U, v, r) in enumerate(((.34, -1.0, 3.4), (.50, .52, 4.4), (.66, -.55, 5), (.72, 1.05, 4.4), (.84, .02, 5.4))) if U < k]
    if k >= 1 and heap: [sod(a, x0 + f * (L * (1.03 - .10 * v * v)), y + v * spread, r, f, seed + 20 + j) for j, (v, r) in enumerate(((-.98, 4.6), (-.55, 7), (-.08, 5.2), (.36, 7.6), (.86, 5)))]
def heel(a, lit, x, y, r=24, t=0, k=1.0, hot=1.0, seed=3, f=1):      # what a heel does: one deep hole, slabs thrown up at its far lip, the turf ahead of it split in short jagged cracks that burn from inside
    g = random.Random(seed)
    for i, (A, l, w0) in enumerate(((-44, .55, 2), (-22, .95, 3), (-5, .6, 2), (12, 1.2, 3), (33, .7, 3), (62, .4, 2))):
        c, s = math.cos(math.radians(A)), math.sin(math.radians(A)); l = l * r * k; q = jag(x + f * c * r * .8, y + s * r * .44, x + f * c * (r * .9 + l), y + s * (r * .5 + l * .55), .45, seed + i, 6); n = len(q)
        for j in range(n - 1): trace(a, q[j:j + 2], 'k', max(1, round(w0 * (1 - j / (n - 1)) * k)))
        if n > 3 and i < 5: sx, sy = q[1]; (trace(a, [(sx, sy), q[1 + i % 2 + 1]], 'k', 1), trace(a, [q[1], (q[1][0] + f * 5, q[1][1] + (4 if i % 2 else -4))], 'k', 1))
        for j in range(max(1, round((n - 1) * .6 * hot))):
            if (j + t // 9) % 5 != 4: trace(a, q[j:j + 2], 'r', 1, lit); trace(a, [q[j], q[j]], 's', 1, lit) if j % 2 == 0 else None
    m = ground.crater(a, x, y, r, seed, sq=2.0, kick=.9 * f, k=k); a[m & (a == NUM['g'])] = NUM['w']; a[m & (a == NUM['l'])] = NUM['b']; low = m & (noise(XX / 5 - t * .05, YY / 2, seed + 2) < .5 * hot) & (a == NUM['k']); a[low] = NUM['r']; a[low & (noise(XX / 2, YY / 2 + t * .1, seed) > .5)] = NUM['s']; lit |= low
def coal(a, lit, x, y, S=3, t=0, seed=1, hot=1.0):   # a splinter on hard edges, one side lit, its heart alive; cold it is black and small
    r = random.Random(seed); P = [(x + u * S * r.uniform(.8, 1.25), y + v * S * r.uniform(.8, 1.2)) for u, v in ((-1.2, .4), (-.7, -.7), (.35, -1.1), (1.2, -.1), (.5, .8))]; m = ground.poly(P); a[ground.grow(m)] = NUM['k']; a[m] = NUM['w']; a[m & (YY < y - .1) & (XX > x - S * .5)] = NUM['r' if hot > .3 else 'u']
    if hot > .3: a[m & (np.hypot(XX - x, YY - y) < max(1, S * .34))] = NUM['s' if hot > .6 or t // 5 % 2 else 'o']; lit |= m
def lick(a, lit, x, y, S, ang, f=1, t=0, seed=1, n=2, L=2.0): return stream_(a, lit, x, y, S, ang, f, t, L, seed, n, .5, 0, .35)      # a loose flame, S its half width, that points back from ang
def bare(foe): o, foe.over = foe.over, []; q = Foe.cell(foe).px; foe.over = o; return q
def burnt(x0, y0, t0=None, c=None):                  # four knuckles burnt into a foe's hide, its own px, never beside it; hot for 40 frames when c and t0 are given
    def g(s):
        q = {}; h = 1 if c is None else 1 - (c.t - t0) / 40; b = bare(s)
        for u, v in ((0, -3), (1, -1), (1, 1), (0, 3)): q[x0 + u, y0 + v] = 's' if h > .5 else 'r' if h > 0 else 'k'; q[x0 + u + 1, y0 + v] = 'W' if h > .75 else 'r' if h > .3 else 'k'; q[x0 + u - 1, y0 + v] = 'k'
        return {p: v for p, v in q.items() if p in b}
    return g
def dirt(a, lit, x, y, n=9, r=16, seed=1, way=0, up=12, k=1.0):       # turf thrown from a place, sods with grass on one side
    g = random.Random(seed)
    for i in range(n): A = math.radians(-90 + way + g.uniform(-62, 62)); d = r * g.uniform(.5, 1.2) * k; [dot(a, x + math.cos(A) * d + u, y + math.sin(A) * d * up / 12 + v, c) for (u, v), c in ({(0, 0): 'l', (1, 0): 'g', (2, 0): 'g', (0, 1): 'n', (1, 1): 'k', (2, 1): 'n', (1, 2): 'k'} if i % 3 else {(0, 0): 'n', (1, 0): 'b', (0, 1): 'k'}).items()]
class Fire:
    """the fists in the air. throw(way in, way out, S0, S1, n, then=fn at contact): leaves small, grows, holds against what it struck for keep frames, burns out"""
    hidden = False
    def __init__(s, c): s.c, s.q, s.i = c, [], 0; c.front.append(s.paint); c.back.append(s.bursts); c.acts.append(s)
    def throw(s, p0, p1, S0, S1, n=5, keep=2, out=5, then=None, f=1, tail=2.2, heat=0.0, push=0, how=1.6, form=FIST, ang=None, carry=None, wings=0, burst=1.0):
        s.i += 1; s.q.append(dict(carry=carry, wings=wings, burst=burst, p0=p0, p1=p1, S0=S0, S1=S1, n=n, keep=keep, out=out, then=then, f=f, tail=tail, heat=heat, push=push, how=how, form=form, ang=math.degrees(math.atan2(p1[1] - p0[1], (p1[0] - p0[0]) * f or .001)) if ang is None else ang, seed=s.i, k=0)); return s.q[-1]
    def tick(s):
        s.q = [q for q in s.q if q['k'] < q['n'] + q['keep'] + q['out']]
        for q in list(s.q):
            q['k'] += 1; k = q['k']; z = min(1, k / q['n']) ** q['how']; q['late'] = late = k - q['n']; q['S'] = q['S0'] + (q['S1'] - q['S0']) * min(1, k / q['n']) ** .8; x, y = (q['p0'][i] + (q['p1'][i] - q['p0'][i]) * z for i in (0, 1)); q['x'], q['y'] = x + q['push'] * q['f'] * (1 - .75 ** max(0, late)), y
            if late <= 0 and q['carry']: q['carry'](x, y, q['S'], k)
            if late == 0 and q['then']: q['then'](x, y)
            if late == q['keep'] + 1: s.c.burst('ember', q['x'], q['y'] + 12, 12, round(3 + q['S'] * .5), 1.6 + q['S'] * .05, 0, 360, lift=1.0, life=18)
    def draw(s, sc): pass
    def paint(s, a, t):
        for q in sorted((q for q in s.q if 'S' in q), key=lambda q: q['S1']):
            k, late, S, x, y = q['k'], q['late'], q['S'], q['x'], q['y']; e = max(0, (late - q['keep']) / (q['out'] + 1)); fist(a, s.c.lit, x, y, S, q['ang'], q['f'], s.c.t + q['seed'] * 3, q['tail'] * (.45 + .55 * min(1, k / 3)), q['heat'], q['seed'], q['form'], eat=e, wings=q['wings'])
    def bursts(s, a, t):                             # behind the figures: who is struck is seen whole before the light
        for q in s.q:
            if 'S' in q and 0 <= q['late'] < 4 and q['burst']: S = q['S']; an = math.radians(q['ang']); splash(a, s.c.lit, q['x'] + math.cos(an) * S * 1.05 * q['f'], q['y'] + math.sin(an) * S, S * 1.25 * q['burst'], q['ang'] if q['f'] > 0 else 180 - q['ang'], 7, q['seed'], 112, q['late'])
