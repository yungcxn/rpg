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
def dent(a, lit, x, y, k=0.0, S=9.0, f=1, seed=1):      # where a fist hit the ground: one flat scorched place, blades bent off it; k 0 to 1 its life: it glows, it is singed grass, it is gone
    if k >= 1: return
    r = S * 1.15 * (.7 + .3 * min(1, k * 12)); u, v = (XX - x) / r, (YY - y) / (r * .36); d = np.hypot(u, v) + .55 * (noise(XX / 3.2, YY / 1.7, seed) - .5); live = noise(XX / 2.2, YY / 1.5, seed + 4) > k * 1.25 - .25; grass = (a == NUM['l']) | (a == NUM['g'])
    a[(d < 1.0) & live & grass] = NUM['g']; core = (d < .62 - .5 * k) & live & grass
    if k < .3: a[core] = NUM['w']
    if k < .5: h = core & (noise(XX / 2.6, YY / 1.6 + k * 4, seed + 2) > .32 + k * 1.3); a[h] = NUM['r']; a[h & (d < .32 - .5 * k)] = NUM['s']; lit |= h
    g = random.Random(seed)
    for i in range(9):                               # blades that lie away from it, unequal, longer ahead
        A = (i + g.uniform(-.3, .3)) / 9 * math.tau; l = g.uniform(2.5, 5) * (1.35 if math.cos(A) * f > .2 else .8) * (1 - k) * min(1, k * 9 + .4); X, Y = x + math.cos(A) * r * .98, y + math.sin(A) * r * .38
        for j in range(round(l)):
            px, py = round(X + math.cos(A) * j), round(Y + math.sin(A) * j * .4 - (j > l * .5))
            if 0 <= px < W and 0 <= py < H and a[py, px] == NUM['l']: a[py, px] = NUM['g']
def small_print(a, lit, x, y, f=1, hot=1.0, t=0): dent(a, lit, x, y, min(.99, max(0, .55 - hot * .55)), 8, f, round(x) % 9)      # the stills' word for it: hot 1 to 0
class Prints:                                        # what missed and struck the ground: add(x, y, f); gone after life frames
    def __init__(s, c, life=40): s.c, s.q, s.life = c, [], min(40, life); c.back.insert(0, s.draw)
    def add(s, x, y, f=1, S=8.5): s.q.append((x, y, f, S, s.c.t))
    def draw(s, a, t): s.q = [q for q in s.q if t - q[4] < s.life]; [dent(a, s.c.lit, x, y, (t - t0) / s.life, S, f, t0 % 7) for x, y, f, S, t0 in s.q]
def sod(a, x, y, r, f=1, seed=1):                    # a piece of turf thrown over: its grass side lit and torn, cold earth under it, black only where it lies on
    g = random.Random(seed); t = g.uniform(.5, .9); P = [(x - r * 1.25, y + 1), (x - r * g.uniform(.7, 1.1), y - r * .55 * t), (x + r * .2 * f, y - r * t), (x + r * 1.1, y - r * g.uniform(.3, .7) * t), (x + r * 1.3, y + 1.5)]; m = ground.poly(P); a[(ground.grow(m) if r > 3 else np.roll(m, 1, 0)) & ~m] = NUM['k']; top = np.where(m, np.cumsum(m, 0), 0); a[m] = NUM['n']; a[m & (top > 2) & ((XX - x) * f > 0) & (hash_((XX // 2).astype(int), YY.astype(int), seed) > .4)] = NUM['b']; a[m & (top <= max(2, r * .5))] = NUM['g']; a[m & (top == 1)] = NUM['l' if r > 3 else 'g']
    for i in range(3): X, Y = round(x + g.uniform(-1, 1) * r), round(y - r * t); [dot(a, X + (j > 1) * f, Y + 1 - j, 'g') for j in range(g.randint(2, 4))]
def fan(a, lit, x0, y, L, spread, t=0, k=1.0, hot=1.0, seed=1, f=1, heap=True):      # the ground the great one went over: three grooves of its knuckles that part from him on, whole grass between them, their lower lip turned up in sods; a few fires, a heap where it stopped
    g = random.Random(seed); u = (XX - x0) * f / L; q = np.clip(u, 0, 1); w = spread * (.25 + .75 * q ** .8); grass = (a == NUM['l']) | (a == NUM['g']); lip = []
    for i, v in enumerate((-.78, .02, .80)):
        s0, end = (.10, .0, .16)[i], (.90, 1.0, .94)[i]; yc = y + v * w + 2.2 * (noise(u * L / 17, np.full_like(u, i * 5.0), seed + i) - .5); n_ = noise(u * L / 10 + 9, np.full_like(u, i * 3.0), seed + 1); h = (.8 + spread * .085 * q) * (.35 + 1.1 * n_) * np.clip((end - u) * L / 12, 0, 1) ** .6 * np.clip((u - s0) * L / 10, 0, 1) ** .7
        live = np.clip((noise(u * L / 12 + 30, np.full_like(u, i * 7.0), seed + 2) - .28) * 7, 0, 1); h = h * live ** .7; on_ = (u > s0) & (u < min(end, k)) & (live > .02); z = (YY - yc) / np.maximum(h, .3); edge = on_ & (np.abs(YY - yc) < h + live * 1.6 + 1.4 * noise(XX / 2.5, YY / 1.5, seed + 5)) & grass; a[edge] = NUM['g']; m = on_ & (np.abs(z) < 1); a[m] = NUM['n']; a[m & (z < -.35)] = NUM['k']; wall = m & (z > .45); a[wall] = NUM['b']; a[wall & (hash_((XX // 3).astype(int), i, seed) > .55)] = NUM['n']
        for j in range(3): U = s0 + (end - s0) * (j + g.uniform(.35, .75)) / 3; lip.append((U, i, g.uniform(.6, 1.1), yc, h))
        if k > .3 and i != 1:                        # one small fire a groove, never a row
            U = (.52, 0, .70)[i]; col = min(W - 1, max(0, round(x0 + f * U * L)))
            if U < k and hot > .3: X = x0 + f * U * L; Y = float(yc[0, col]) + 1; [dot(a, X + p * f, Y + r, 's' if (p + t // 6) % 3 == 0 else 'r', lit) for p, r in ((0, 0), (1, 0), (2, 0), (1, -1), (3, 0), (-1, 0), (0, 1))]
    for U, i, z, yc, h in sorted(lip, key=lambda q: q[1]):
        if U < k and (r := (1.6 + spread * .10 * U) * z * 1.3) > 2.6: X = x0 + f * U * L; col = min(W - 1, max(0, round(X))); sod(a, X, float(yc[0, col] + h[0, col]) + 2 + z, r, f, seed + round(U * 90))
    if k >= 1 and heap: [sod(a, x0 + f * (L * (1.02 - .10 * v * v)), y + v * spread, r, f, seed + 20 + j) for j, (v, r) in enumerate(((-.80, 5.6), (-.12, 8), (.44, 6.4), (.92, 5)))]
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
