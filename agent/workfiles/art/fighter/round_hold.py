# round_hold.py: what sticks, in set b of The Round Hands. hand(): the print of his open hand that stays on the shell; line(): the thin line from his palm to it;
# land(): the grass round a point combed flat, out from it or in toward it; ruts(): what a foe that digs in tears; shed(): a part of a big one that flies off before the rest
from round_turn import *
PRINT = ('..#.#...', '#.#.#...', '#.#.#.#.', '#.#.#.#.', '#######.#', '.#######.', '..####...')      # four fingers, no two as long, the thumb off the heel
TONE = {1: ('W', 's', 'W'), 2: ('W', 'y', 'b'), 3: ('k', 'k', 'n')}
def hand(l, d=1, a=0, grow=1.0, i=0):               # 7 px wide, seen flat on the shell; d: which way its thumb looks; at 2 it shines, at 3 a lit violet lip runs round its upper left
    q = {}
    for y, r in enumerate(PRINT):
        for x, v in enumerate(r):
            if v == '#': q[(3 - x) * -d, y - 3] = 1
    if grow < 1: q = {p: 1 for p in q if p[1] >= 3 - 6 * grow}
    if l == 1: q = {(x, y): 's' if y > 1 and (x + y) % 3 == 0 else 'W' for x, y in q}
    elif l == 2: q = {(x, y): 'W' if y < 0 or (x + i // 4) % 7 == 0 else 'y' if y < 2 else 'b' for x, y in q}
    else: q = {p: 'k' for p in q}
    if a: q = {p: v for p, v in rot(Cell(q, True), a).px.items()}
    if l == 1: return q
    out = {}
    for x, y in q:
        for u, v in N4:
            if (x + u, y + v) not in q: out[x + u, y + v] = 'k' if l == 2 else ('i' if v == -1 else 'p' if v == 0 else 'k')
    out.update(q); return out
def line(l, A, B, sag=0.0, t=0, a=0.0, b=1.0, tight=0):      # from the palm A to the print B, px of the stage. sag: how far its middle hangs. a, b: which part of it is there. tight: it hums, one px to and fro
    n = max(2, round(math.dist(A, B) * 1.5)); q = {}; hum = (t % 2 * 2 - 1) * tight; P = []
    for i in range(n + 1): k = i / n; P.append((A[0] + (B[0] - A[0]) * k, A[1] + (B[1] - A[1]) * k + sag * 4 * k * (1 - k) + hum * .5 * math.sin(k * math.pi)))
    steep = abs(B[1] - A[1]) > abs(B[0] - A[0]) * 1.2; at = (lambda x, y, o: (round(x + o), round(y))) if steep else (lambda x, y, o: (round(x), round(y + o)))
    for i, (x, y) in enumerate(P):
        k = i / n; j = i + t // 2
        if not a <= k <= b: continue
        end = k < .15 or k > .88
        if l == 1:                                   # dust: broken strokes of unlike length, one px, two where it lies thick
            g = noise2(j // 5, 3, 7)
            if not end and (j % 5 > 1 + g * 5 or g < .12): continue
            q[at(x, y, 0)] = 'W'
            if g > .45 and j % 5 < 3: q[at(x, y, 1)] = 's'
        else:                                        # a band of three px, torn open along its lower edge
            g = noise2(j // 4, 5, 3); q[at(x, y, 0)] = ('W' if (j - t) % 13 < 5 else 'y') if l == 2 else 'k'
            if g > .22 or end: q[at(x, y, 1)] = 'b' if l == 2 else 'k'
            if l == 2 and g < .85: q[at(x, y, -1)] = 'y' if j % 13 > 4 else 'W'
            if l == 3: q[at(x, y, -1)] = 'i' if (j - t) % 11 < 4 else 'p'
    if l == 1: return q
    out = {}
    if l == 2:
        for x, y in q:
            for u, v in N4:
                if (x + u, y + v) not in q: out[x + u, y + v] = 'n' if v < 0 else 'k'
    else: out = {(x, y + 1): 'k' for (x, y), v in q.items() if v == 'k' and (x, y + 1) not in q}
    out.update(q); return out
def land(c, x, y, r0=10, r1=34, n=26, seed=1, inn=False, keep=26, grow=5, w=0, l=2):      # one torn wide ring of combed grass, out from (x, y); inn: every blade leans toward it. w: only that side
    R = random.Random(seed); S_1 = [(i * 360 / n + R.uniform(-5, 5), R.uniform(0, .3), R.uniform(.72, 1), R.uniform(-9, 9)) for i in range(n)]; T = {1: 'su', 2: 'Wb', 3: 'pw'}[l]
    def d(k):
        q = {}; g = EASE['out'](min(1, (k + 1) / grow)); old = max(0, (k - keep) / 12)
        for i, (a, u, v, bend_) in enumerate(S_1):
            if w and math.cos(math.radians(a)) * w < .25: continue
            lo, hi = r0 + (r1 - r0) * u, r0 + (r1 - r0) * v; m = round((hi - lo) * g)
            for j in range(m):
                z = j / max(1, m); t = math.radians(a + bend_ * z); r = (hi - j) if inn else lo + j; X, Y = round(r * math.cos(t)), round(r * RY * math.sin(t))
                if soft(j * .5, i * 7, 4) < .22 or noise2(X, Y, 2) < old: continue
                q[X, Y] = T[0] if j > m - 5 and k < 8 and i % 2 == 0 and not inn else 'g'; q.setdefault((X, Y + 1), 'g') if j % 7 < 5 else None
            if not inn and i % 3 == 0 and k < keep + 6: t = math.radians(a + bend_); X, Y = round((hi + 2) * g * math.cos(t)), round((hi + 2) * g * RY * math.sin(t)); q.update({(X + e, Y + f): v_ for e, f, v_ in ((0, -1, 'g'), (1, -1, 'g'), (-1, 0, 'w'), (0, 0, 'n'), (1, 0, 'w'), (2, 0, 'n'), (0, 1, 'n'))})      # a sod torn up at its edge
        return q
    lie(c, d, x, y, keep + 12)
def draws(c, me, f, stage=1):                       # he pulls: for one frame's worth, blades and dust go toward him; the further the stage the wider they come from
    w = 1 if f.x > me.x else -1; R = 30 + 14 * stage
    for j in range(1 + (stage > 1)):
        a = random.uniform(-38, 38) + (0 if w > 0 else 180); a = a + 180 if stage > 1 and j else a; t = math.radians(a); x, y = me.x + R * math.cos(t), me.y + R * RY * math.sin(t)
        c.burst('turf', x, y, 1, 1, 2.2 + .5 * stage, a + 180, 10, lift=.5, shape='leaf', rest=3, life=13 + 2 * stage, glow=False)
def ruts(c, f, w, seed=0, on=lambda: True):                          # two torn furrows under a foe that digs in and is dragged; they grow with it. w: which way it wants to go
    x0, y0, H, t0 = f.x, f.y, [], c.t
    def d(k):
        if on() and not f.hidden and f.lift < 3 and k < 90: H.append(round(f.x - x0))
        if not H: return {}
        lo, hi = min(H) - 6, max(H) + 6; q = {}; n = len(H); old = max(0, (k - n - 14) / 16)
        for x in range(lo, hi + 1):
            for y in (-1, 3):
                v = soft(x * .5, y * 5, seed + 2)
                if v < .25 or noise2(x, y, 4) < old: continue
                q[x, y] = 'n' if v > .6 else 'w'; q[x, y + 1] = 'g'; q.setdefault((x, y - 1), 'g') if v > .5 else None
        for x in range(hi - 2, hi + 4) if w < 0 else range(lo - 3, lo + 3):
            if noise2(x, 1, 6) > .3 + old: q[x, 0] = 'g'; q[x, 1] = 'w'; q[x, 2] = 'n'
        return q
    lie(c, d, x0, y0, 130)
def shed(c, b, pick, vx, vu, spin, z=8, n=26):      # part of a big one: the px that pick(x, y) names, x along its bell, leave it and fly
    if b.hidden: return
    q = {p: v for p, v in b.cell().px.items() if pick(p[0] * b.f, p[1])}
    if not [v for v in q.values() if v != 'k']: return
    b.lost.append(pick)
    if not q: return
    mx, my = round(sum(x for x, _ in q) / len(q)), round(sum(y for _, y in q) / len(q)); cell = Cell(ink({(x - mx, y - my): v for (x, y), v in q.items()}), True); x0, y0, h, t0 = b.x + mx, b.y, b.lift - my, c.t
    def d(sc, t):
        k = t - t0; u = h + vu * k - .21 * k * k
        if k > n or u < 0 and k > n - 6: return
        a = round(spin * k / 15) * 15; r = rot(cell, a) if a else cell; e = max(0, (k - n + 7) / 7); r = Cell({p: v for p, v in r.px.items() if noise2(p[0] // 2, p[1] // 2, 3) > e}, True) if e else r; sc.put(r, x0 + vx * k, y0 + 1, lift=max(3, u), shadow=False, z=z)
    c.each.append(d)
class Bared(Big):                                   # a big one that can lose its horn and its front before the rest breaks
    def __init__(s, *a, **k): super().__init__(*a, **k); s.lost = []
    def cell(s):
        q = super().cell()
        for pick in s.lost: q = Cell(ink({p: v for p, v in q.px.items() if v != 'k' and not pick(p[0] * s.f, p[1])}), True)
        return q
