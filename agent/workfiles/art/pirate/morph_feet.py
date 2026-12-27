# morph_feet.py: what is under the pirate's boots on the page pirate-morph: his steps (a deck board under each boot, prints full of black
# water, silver out of his coat; the same walk under all three, told by plan()) and the dash on a wave. all of it is drawn from the
# frame's number alone, so the clip loops without a seam
from morph_kit import *
W0, H0, Y0, X0, NEAR = 176, 84, 58, 26, 5                                   # NEAR: a boot lands so far ahead of his middle
SET, GO_ = Pose(sink=1.4, lean=.1, plait=1), Pose(sink=2, lean=-.13, feet=((7, 0), (-5, 0)), tail=3, plait=3)
LEGS = ((60, 2.2, False, 12, 10), (40, 4, True, 10, 14), (-100, 4, True, 14, 8))      # way, speed, run, still before, still after
@functools.lru_cache(maxsize=None)
def plan():
    """frames of the clip, steps [(t, x, side, run, f, leg)], halts [(from, to, x, f)]: when and where each boot comes down"""
    t, x, steps, halts = 0, X0, [], []; halts.append((0, 12, X0, 1)); t = 12
    for j, (dx, v, run, _, rest) in enumerate(LEGS):
        f = 1 if dx > 0 else -1; stride = 3.2 if run else 2.2; n = math.ceil(abs(dx) / v - 1e-6) - 1; i = 1 if run else 0
        while i * stride <= n * v: steps.append((t + max(0, math.ceil(i * stride / v - 1e-6) - 1), x + f * (i * stride + NEAR), len(steps) % 2, run, f, j)); i += 3
        t += n; x += dx; halts.append((t, t + rest, x, f)); t += rest
    a, z = halts[0], halts.pop(); halts[0] = (z[0] - t, a[1], z[2], z[3]); return t, steps, halts
def walk(c, me):
    me.man = None; me.c.dust = lambda *a, **k: None
    for j, (dx, v, run, before, after_) in enumerate(LEGS):
        if j == 0: yield from me.stand(before - 2); yield from me.play(Key(SET, 2))
        yield from me.go(dx, v, run); n = after_ if j == 2 else after_ - 2
        if run: yield from me.play(Key(GO_, 2), Key(me.rest, 4, how='both')); n -= 6
        if j == 2: me.dir = 'right'
        yield from me.stand(n)
        if j < 2: yield from me.play(Key(SET, 2))
class Treader(Both):                                # his breath begins with the clip, so its end meets its start
    def live(s): p = super().live(); p.i = s.c.t % plan()[0] // 6 if s.calm else p.i; return p
def steps(fx):
    c = Stage(W0, H0, seed=5); me = Treader(c, X0, Y0); N = plan()[0]
    c.each.append(lambda sc, t: fx(sc, t, me))
    def twice(): yield from walk(c, me); yield from walk(c, me)          # the second time is kept: coat and plaits swing over the seam
    return c.film(twice(), n=2 * N)[N:]
def since(t, t0): N = plan()[0]; return (t - t0 + 40) % N - 40               # frames since t0, from -40 on, round the loop
def rnd(i, j=0): return noise2(i * 7 + 3, j * 13 + 5, 77)
# ---- a: Still Aboard
@functools.lru_cache(maxsize=None)
def boards():                                       # [(x, row, frame the boot meets it, frame it goes, slant, broken, halt)]: laid along his way, one row a boot
    N, S, H = plan(); out = []; gone = set()
    for j, (a, b, x, f) in enumerate(H):
        f = 1 if j == 0 else f; late = [i for i, s in enumerate(S) if 0 <= (a - s[0]) % N < 4]; early = [i for i, s in enumerate(S) if 0 <= (s[0] - b) % N < 1]; gone |= set(late) | set(early)
        out += [(x + f * dx, dy, a + k, b + z, 0, False, True) for dx, dy, k, z in ((1, 1, -1, 4), (3, 5, 3, 1), (-4, -3, 6 if j else 8, -2))]
    for i, (t, x, side, run, f, leg) in enumerate(S):
        if i in gone: continue
        out.append((x - f, 3 if side else -1, t, t + (8 if run else 9), (rnd(i) - .5) * 26 if run else 0, run and i in (len(S) - 4, len(S) - 8, 11), False))
    return out
def board(ang, high, seed, l=7, wet=0, broken=0, shut=0):       # one board: high(u) px over the turf at u along it, three rows, the near one its edge; shut: how far the grass is over it
    px = {}; a = math.radians(ang); u0, v0 = math.cos(a), math.sin(a); l0, l1 = -l - rnd(seed) * 1.5, l + rnd(seed, 1) * 1.5
    for y in range(-6, 7):
        for x in range(-13, 14):
            u, v = x * u0 + y * v0, -x * v0 + y * u0; r = math.floor(v + 1.5)
            if not 0 <= r <= 2 or not l0 + (r % 2) * 1.2 <= u <= l1 - (r > 1) * 1.4 * rnd(seed, 3): continue
            if broken and abs(u + (1.5, -1, 1)[r]) < broken: continue
            if shut and noise2(x, seed, 8) < shut * (.7 + .25 * r): continue
            n = round(u); top = max(0, round(high(u)) - 1)
            c = ('o' if noise2(n // 4 + 9, seed, 3) > .3 else 'u', 'w' if noise2(n // 4 + seed * 5, 7, 3) > .66 else 'u', 'w')[r]
            if r == 1 and (n == round(l0) + 2 or n == round(l1) - 2): c = 'k'
            if wet and r < 2 and soft(x * .7 + seed * 9, y * 2, 5) > 1 - wet * .5: c = 'y' if r == 0 else 'b'
            if shut: c = 'w' if r < 2 else 'k'
            px[x, y - top] = c
            if r == 2 and top > 1: px['shade', x, y] = 'g'
    return px
def aboard(sc, t, me):
    N = plan()[0]; all_ = {}; shut_ = {}; chips = {}
    for i, (x, dy, t0, t1, ang, broken, halt) in enumerate(sorted(boards(), key=lambda q: q[1])):
        a = since(t, t0); z = since(t, t1); L = (t1 - t0) % N; z = z if a > L - 1 else -9
        if a < -3 or a > L + 3: continue
        f = -1 if 65 < t0 < 100 else 1; base = {-1: 2}.get(a, 1); k = (a == -1) * -f; shut = {-3: .7, -2: .4}.get(a, 0) if z < 0 else (.3, .5, .7, .85)[z]
        if halt and a > 4 and z < 0: base = 2 if dy > 0 and (a + dy * 2) % 24 in (8, 9, 10, 11, 12) else 1
        hi = (lambda u: 1 + abs(u) * .3) if broken and a >= 0 else (lambda u: base + .16 * k * u)
        b = board(ang, hi, i, 11 if halt else 7, max(0, .8 - max(0, a) * .12), (broken and a >= 0) * 1.2, shut)
        shut_.update({(q[1] + round(x), q[2] + Y0 + dy): c for q, c in b.items() if len(q) > 2}); q_ = {(q[0] + round(x), q[1] + Y0 + dy): c for q, c in b.items() if len(q) < 3}; (shut_ if shut else all_).update(q_ if shut else ink(q_))
        if broken and 0 <= a < 9:                   # its splinters
            for j, w in enumerate((-1.4, .5, 1.6)):
                u = Y0 + dy - 4 - (2.8 + j * .5) * a + .38 * a * a; X = x + w * a; g = (1, 0, -1, 0)[(a // 2 + j) % 4]
                if u < Y0 + 4: chips.update(ink({(round(X + d), round(u - d * g * .6)): 'o' if d < 1 else 'u' for d in (-2, -1, 0, 1, 2)[j % 2:]}))
    if shut_: sc.flat(Cell(shut_, True), 0, 0)
    if all_: sc.flat(Cell(all_, True), 0, 0)
    if chips: sc.put(Cell({(p - round(me.x), q - Y0): c for (p, q), c in chips.items()}, True), me.x, Y0, shadow=False, z=1)
# ---- b: Black Prints
PRINT = {False: ('.kk.kkkk.', 'knn.knnnk', '.nn..nnn.'), True: ('.kkk.kkkkk.', 'knnn.knnnnk', '.nn...nnnn.')}      # heel and ball of a boot, toe to the right; run: dragged
def printed(run, f): return {((x - len(PRINT[run][0]) // 2) * f, y - 1): c for y, r in enumerate(PRINT[run]) for x, c in enumerate(r) if c != '.'}
FISH = (('y...WW.', '.yWWWkW', 'y..yyy.'), ('yy.....', 'yyWW...', '..WWWW.', '..yWWkW', '....yWW'), ('y.y', '.y.', '.WW', 'yWW', 'yWk', '.W.'))
def fish(ang):                                      # a small pale fish from above, its head the way it swims: along, slanting, at us
    k = round(ang / (math.pi / 4)) % 8; q, fx, fy = ((0, 1, 1), (1, 1, 1), (2, 1, 1), (1, -1, 1), (0, -1, 1), (1, -1, -1), (2, 1, -1), (1, 1, -1))[k]; R = FISH[q]
    return {((x - len(R[0]) // 2) * fx, (y - len(R) // 2) * fy): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
def swim(px, g, rx, ry):                            # it turns at g on its round, seen only where there is water
    px.update({w: c for (u, v), c in fish(math.atan2(math.cos(g) * ry * 1.6, -math.sin(g) * rx)).items() for w in [(round(u + rx * math.cos(g)), round(v + ry * math.sin(g)))] if w in px})
def pond(rx, ry, t, seed=40):                       # black water that lies in the grass: its far rim in shadow, rings that run out on it
    px = {}
    for x in range(-20, 21):
        for y in range(-8, 9):
            d = math.hypot(x / max(1, rx), y / max(.6, ry)) + (soft(x + seed, y * 2 + 30, 2) - .5) * .3
            if d < 1: px[x, y] = 'k' if d > .84 or y < -ry * .5 else 'n'
    if rx > 11:
        for r in ((t % 26) / 26 * 1.1, ((t + 13) % 26) / 26 * 1.1):
            for a in range(0, 360, 5):
                q = round(math.cos(math.radians(a)) * rx * r), round(math.sin(math.radians(a)) * ry * r)
                if r > .35 and px.get(q) == 'n' and (a // 30) % 3 != 1: px[q] = 'b'
    return px
def halts_at(t):
    N, _, H = plan()
    for a, b, x, f in H:
        q = since(t, a); L = (b - a) % N; z = q - L
        if q >= 0 and z < 9: yield q, z, x, f, L
def prints(sc, t, me):
    N, S, H = plan()
    for i, (t0, x, side, run, f, leg) in enumerate(S):
        a = since(t, t0)
        if a < 0 or a > 25 or any(abs(x - hx) < 13 and hq > 3 and 0 <= (hq - a) < 30 and a > hq - 9 for hq, hz, hx, hf, hL in halts_at(t)): continue
        y = Y0 + (3 if side else -1); px = {}
        for (u, v), c in printed(run, f).items():
            low = (a - 11) / 11 - (0 if c == 'k' else .25) + .3 * rnd(u + 20, v + 9 + i)
            c = 'g' if low > .55 else 'k' if low > .3 and c == 'n' else c
            if a > 20 and noise2(u, v, i) < (a - 20) / 5: continue
            px[u, v] = c
        if 3 <= a < 7: q = {3: -3, 4: -1, 5: 2, 6: 3}[a]; [px.update({(q + d, e): 'W' if d == 0 else 'y'}) for d, e in ((0, 0), (1, 0), (0, 1)) if (q + d, e) in px]
        sc.flat(Cell(px, True), x, y)
        if run and a < 5: b = spat(a, i, f); b and sc.put(Cell(b, True), x - 2 * f, y, shadow=False, z=1)
    for q, z, x, f, L in halts_at(t):
        k = EASE['out'](min(1, (q + 1) / 6)) if z < 0 else 1 - (z + 1) / 10; px = pond(15 * k + 1, 5.6 * k + .4, t - me.x // 9)
        if 3 < q and z < 4: swim(px, .3 + q * .2 + x, 10, 2.8)
        sc.flat(Cell(px, True), x + f, Y0 + 2)
def spat(a, i, f):                                  # black water thrown back by a running boot: three bent tongues, then their tips alone
    px = {}
    for j, (way, h) in enumerate(((1.5, 5.5), (2.9, 7.5), (.4, 3.5))):
        h = h * (.8 + .4 * rnd(i, j)); up = h * math.sin(min(1, (a + 1.2) / 7.5) * math.pi); lo = max(0, a - 2) / 4
        for q in range(9):
            v = q / 8
            if v < lo: continue
            X, Y = -f * way * (.6 + a * .42) * (v + .25 * v * v), -up * (1 - (1 - v) ** 1.6)
            for d in ((0, 1) if v < .7 else (0,)): px[round(X + d), round(Y)] = 'y' if v > .75 else 'b' if d == 0 else 'n'
    return ink(px)
# ---- c: Dead Weight
COIN = dict(face=('.WWW..', 'WyyyW.', 'WynyWb', 'WynnWb', 'WyyyWb', '.WWyb.'), half=('.WW.', 'WyW.', 'WynW', 'WynW', 'WyWb', '.Wyb'),
    edge=('W.', 'Wb', 'Wb', 'Wb', 'Wb', '.b'), tip=('..WWW.', '.WyyyW', 'WynnWb', 'WyyWb.', '.WWb..'), flat=('.WWWW.', 'WynyyW', 'bWWWyb', '.bbb..'))
def coin(name):                                     # a silver piece on its feet row 0: a pale rim, a worn head on it, its dark thickness to the lower right
    return {(x - len(r) // 2, y - len(COIN[name]) + 1): c for y, r in enumerate(COIN[name]) for x, c in enumerate(r) if c != '.'}
def bones(k):                                       # a finger and a thumb, bone alone, out of the grass: 0 their tips, 1 open, 2 shut on the coin
    if k == 0: P = ((-4, 1), (-4, 0), (4, 1))
    elif k == 1: P = ((-4, 1), (-4, 0), (-4, -1), (-5, -2), (-5, -3), (-5, -4), (-5, -5), (-4, -6), (4, 1), (4, 0), (5, -1), (5, -2), (6, -3))
    else: P = ((-4, 1), (-5, 0), (-5, -1), (-5, -2), (-5, -3), (-4, -4), (-3, -5), (-2, -5), (-1, -4), (-1, -3), (5, 1), (5, 0), (5, -1), (4, -2), (3, -3), (2, -3))
    px = {p: 'W' for p in P}
    for q in ((), ((-5, -2), (-4, -2), (5, -1)), ((-5, -2), (-6, -2), (-2, -5), (5, -1)))[k]: px[q] = 'y' if q in px else 'W'
    return ink(px)
def taken(sc, a, X, y, hand):                       # it lies, then the grass takes it, or a hand does
    if a < 0 or a > (13 if hand else 9): return
    px = ink(coin('flat'))
    if not hand:
        if a > 4: px = {(p, q + a - 4): c for (p, q), c in px.items() if q + a - 4 <= 1 + (p % 3 == 0)}; px.update({(p, 2 + p % 2): 'g' for p in range(-4, 5) if p % 3})
        sc.flat(Cell(px, True), X, y); return
    sink = (0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 3, 5, 7, 8)[a]; dip = lambda px: {(p, q + sink): c for (p, q), c in px.items() if q + sink <= 1}
    if a >= 11: sc.flat(Cell({(x, 1 + (x % 3 == 0)): 'g' for x in range(-5, 7)}, True), X, y)
    if dip(px): sc.flat(Cell(dip(px), True), X, y)
    if a >= 2 and dip(px): sc.put(Cell(dip(bones(0 if a == 2 else 1 if a < 6 else 2)), True), X, y, shadow=False)
def drop(sc, a, x, y, f, i, run):                   # one coin's way: out of the coat, a hop, a roll that slows, tips over, is taken
    if not 0 <= a < 30: return
    v = (2 if run else .9) * (.7 + (1.1 if run else .5) * rnd(i, 3)); roll = 14; r = min(a, roll); X = x + f * v * (r - r * r / (2 * roll + 4)); up = 0
    if a < 4: up = 7 - a * a * .6
    elif a < 8: up = (3.4 if run else 2) * math.sin((a - 3) / 5 * math.pi)
    if a >= roll + 2: taken(sc, a - roll - 2, X, y, i % (3 if run else 4) == 0); return
    px = coin('edge' if a < 2 else 'tip' if a >= roll else ('half', 'face', 'half', 'edge')[a // 2 % 4]); sc.put(Cell(ink(px), True), X, y, lift=max(0, up), shadow=False)
    sc.flat(Cell({(d, e): 'g' for d in range(-2, 4) for e in (1, 2)}, True), X, y)
SPIN = ('face', 'half', 'edge', 'half')
def silver(sc, t, me):
    N, S, H = plan()
    for i, (t0, x, side, run, f, leg) in enumerate(S):
        if (side or i % 4 > 1) and not run or run and i % 2: continue                    # few: it is seen at every step of the game
        drop(sc, since(t, t0), x - f * 12, Y0 + ((3, 4, -2, -1)[i % 4] if not run else (4, -2, 1, 5, -1)[i % 5]), f if run else -f, i, run)
    for j, (a, b, x, f) in enumerate(H):            # he stands: one spins by his heel, sinks lower and lower, falls over; it is fetched when he has gone
        q = since(t, a + 1); X = x - f * (4 + 9 * EASE['out'](min(1, max(0, q) / 5))); y = Y0 + 3
        if q < 0 or q > 34: continue
        if q >= 19: taken(sc, q - 19, X, y, True); continue
        up = 7 - q * q * .6 if q < 4 else 0; name = SPIN[q % 4 if q < 12 else q // 2 % 4] if q < 16 else ('tip', 'flat', 'tip')[q - 16]; px = ink(coin(name))
        sc.flat(Cell({(d, e): 'g' for d in range(-3, 5) for e in (1, 2)}, True), X, y); sc.put(Cell(px, True), X, y, lift=max(0, up), shadow=False)
        if q == 15: sc.put(Cell({(d * e, -5 + d * (1 - e)): 'W' for d in range(-3, 4) for e in (0, 1)}, True), X, y, shadow=False, z=1)
def _aboard(level): return steps(aboard)
def _prints(level): return steps(prints)
def _silver(level): return steps(silver)
# ---- the dash: The Breaker
def roller(t, H=13, lip=1.0, L=24, light=1):        # a wave from the side, running to the right, its crest over 0: {(x, y): letter}
    px = {}; T = t * 3
    if H < 1.5: return px
    for h2 in range(round(H) + 1):
        v = h2 / H; xl = -L * (1 - v ** .55); xr = 6 * (1 - v) ** 2 - 4.5 * math.sin(math.pi * v ** .85) + 7 * lip * v ** 3
        for x in range(math.floor(xl), round(xr) + 1):
            top = H * max(0, min(1, 1 + x / L)) ** (1 / .55) if x < 0 else H; d = top - h2; e = xr - x
            c = 'W' if d < 1.3 + 1.8 * max(0, v - .5) and v > .22 else 'y' if d < 2.4 else 'n' if e < 2.6 or h2 < 2 else 'b'
            if c == 'b' and soft((x + T) * .8, d * 2.2, 6) > .62: c = 'y'
            if c == 'n' and h2 > 2 and (x - T // 2) % 4 == 0: c = 'b'
            px[x, -h2] = c
    n = round(6 * lip)
    for i in range(n):                              # the lip hangs over the hollow, torn
        for j in range(-1, round(1.5 + 2.4 * rnd(i, t // 2))): px[round(7 * lip) - 2 + i // 2 * 1, -round(H) + 1 + j + i * i // 7] = 'W' if j < 2 else 'y'
    for i in range(5):                              # spray blown back off the crest
        x = 2 - i * 3; q = rnd(i, t); 
        for j in range(round(1 + 3 * q)): px[x - j, -round(H * max(0, 1 + min(0, x) / L) ** 1.8) - j // 2 - 1] = 'W'
    for x in range(1, 9):
        if rnd(x, t // 2) > .35: px[x + 2, 0] = 'W'; px[x + 1, -1] = 'W' if x % 3 else 'y'
    for x in range(-L + 4, 8): px[x, 1] = 'n' if (x + t) % 5 else 'b'
    return px
def foam(sc, a, x, y, f, way=30, n=16):             # what is left of it runs out flat ahead and sinks
    if not 0 <= a < n: return
    F = 8 + way * (1 - (1 - min(1, a / 8)) ** 2); B = -10 + (F + 6) * (a / n) ** 1.3; px = {}
    for v in range(-7, 8):
        e = F * (1 - (v / 8) ** 2 * .35) + (soft(v * 1.6 + 5, 3, 8) - .5) * 12; b = B + (soft(v * 1.3, 9, 4) - .5) * 9
        for u in range(math.floor(b), math.ceil(e) + 1):
            if not b <= u <= e or abs(v) > 6.5 * math.sin(min(1, .25 + (u - b + 2) / 14) * math.pi / 2): continue
            m = soft(u * .9 - a * .5, v * 1.8, 12); c = 'W' if e - u < 2.2 or m > .62 + a * .012 else 'y' if e - u < 4 or m > .5 else 'b' if m > .3 and a < 10 else 'g'
            if a > 9 and noise2(u, v, 5) < (a - 9) / (n - 8): c = 'g' if c != 'W' else None
            if c: px[u * f, v] = c
    if px: sc.flat(Cell(px, True), x, y)
def combed(sc, x0, y, f, a, seed, way=60):         # the wet grass where it went: strokes that all lie one way, foam at their heads while the wave has just gone
    px = {}
    for i in range(38):
        q = way * (i + rnd(i, seed)) / 38; k = a - q / 6.4; v = round((rnd(i, seed + 1) - .5) * 12); l = 4 + int(4 * rnd(i, seed + 2))
        if k < 0 or k > 9 + 8 * rnd(i, seed + 3): continue
        for j in range(l): px[round(x0 + f * (q - 8 - j)), round(y + v + (j > l // 2))] = 'W' if k < 3 and j < 3 else 'y' if k < 6 and j < 2 or k < 15 and j == 0 and i % 2 else 'g'
    sc.flat(Cell(px, True), 0, 0)
def spill(sc, a, x, y, up, vx, n, seed):            # drops with a body: long while they fly, gone where they fall
    for i in range(n):
        w = vx * (.3 + 1.6 * rnd(i, seed)) + (rnd(i, seed + 4) - .5) * 1.2; v = 1.6 + 1.5 * rnd(i, seed + 8); h = up + v * a - .32 * a * a
        if a < 0 or h <= 0: continue
        dy = -1 if v - .48 * a > 0 else 1; sc.put(Cell(ink({(0, 0): 'W', (1, 0): 'y', (round(-w * .6), -dy): 'W', (1 if i % 2 else 0, dy): 'y'}), True), x + w * a, y, lift=h, shadow=False, z=3)
class Rider(Both):
    def live(s): p = super().live(); p.plait = max(-3, min(3, p.plait)); return p
RIDE = Pose(sink=3, lean=.16, tail=9, plait=-4, near=(-9, -9), far=(9, -9), feet=((8, 0), (-7, 0)))
LEAP = Pose(sink=4, lean=.2, near=(-8, -6), far=(6, -6), feet=((5, 0), (-6, 0)), tail=2)
LAND = Pose(sink=5, lean=.22, near=(-9, -8), far=(8, -5), feet=((8, 0), (-7, 0)), tail=5, plait=3)
BACKR = Pose(sink=2, lean=-.1, tail=0, plait=3, near=(-8, -5), far=(9, -18), feet=((6, 2), (-6, 0)))
LANDB = Pose(sink=5, lean=-.1, near=(-8, -5), far=(8, -7), feet=((7, 0), (-8, 0)), plait=-3)
GO = (3, 5, 7, 7, 7, 7, 7, 7, 6, 4); LIFT = (1, 5, 8, 9, 8, 8, 9, 8, 7, 4); OFF = (-9, -3, 2, 4, 5, 5, 6, 7, 10, 14); OFFB = (-10, -4, 0, 1, 1, 2, 2, 4, 8, 13); TALL = (7, 12, 13, 14, 13, 13, 14, 13, 12, 10)
def _breaker(level):
    c = Stage(W0, H0, seed=5); me = Rider(c, 60, 58); me.man = None; st = dict(wave=None, foam=[], comb=[], drops=[])
    def under(sc, t):
        for x0, t0, f, seed in st['comb']: combed(sc, x0, me.y, f, t - t0 - 1, seed)
        for x, t0, f in st['foam']: foam(sc, t - t0, x, me.y + 1, f)
        for q in st['drops']: spill(sc, t - q[0], *q[1:])
        if st['wave']: x, H, lip, f = st['wave']; px = roller(t, H, lip); px = {(a * f, b): v for (a, b), v in px.items()}; sc.put(Cell(ink(px), True), x, me.y + 3, shadow=False, z=2)
    c.each.append(under)
    def ride(f, pose, land):
        x0 = me.x; st['comb'].append((x0, c.t, f, 3 + f)); me.calm = False; p0 = me.p
        for i in range(10):
            me.x += GO[i] * f; me.lift = LIFT[i]; me.p = p0.mix(LEAP, .8) if i == 0 else LEAP.mix(pose, min(1, i / 2)); st['wave'] = (me.x + (OFF if f > 0 else OFFB)[i] * f, TALL[i], min(1, .3 + i * .15), f)
            yield
        st['foam'].append((me.x, c.t, f)); st['drops'].append((c.t + 1, me.x + 20 * f, me.y + 2, 6, f, 6, 9 + f))
        hush = c.burst; c.burst = lambda *a, **k: None; splash(c, me.x + 20 * f, me.y + 1, .6, 7, 1.2); c.burst = hush; d = c.each.pop(); c.each.append(lambda sc, t, d=d, t0=c.t: d(sc, t) if t - t0 < 10 else None)
        for i in range(3): me.lift = (2, 0, 0)[i]; me.p = land; st['wave'] = (me.x + (19 + 5 * i) * f, (7, 4, 2)[i], (1, .8, .3)[i], f); yield
        st['wave'] = None; me.x = x0 + 60 * f; yield from me.play(Key(land, 1), Key(me.rest, 5, how='both')); me.calm = True
    def s(): yield from me.stand(8); yield from ride(1, RIDE, LAND); yield from me.stand(6); yield from ride(-1, BACKR, LANDB); yield from me.stand(8)
    return c.film(s(), n=8 + 19 + 6 + 19 + 8)
SCENES = dict(steps_a=_aboard, steps_b=_prints, steps_c=_silver, dash_a=_breaker); LEVELS = {n: (2,) for n in SCENES}
