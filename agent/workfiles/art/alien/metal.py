# metal.py: the Shard's three metals, each a drawing of its own over the scenes of shard.py: gold (caster), mirror (glass), iron (lode)
import math
import shard
from shard import SL, SW, ink, lerp
OF = dict(caster='gold', glass='mirror', lode='iron')
DUSK = 'ssooiipppnnn'                                # the mirror's other world, from its sun to its night
REACH = 'nnnnpppppiio'                               # the same along what he holds: night at the hand, the last light of it at the tip
LEARNT = [None]                                      # the mob whose shape is held, None: his own
def way(level, at, ang, tg, big, lag):               # the tongue's middle line and half widths: f(k) -> x, y, along, over, under
    L, bow, off, _, pf = tg; L *= SL[level - 1] * big; w = SW[level - 1] * big ** .8; bow *= SL[level - 1] * big; a = math.radians(ang + off); u, v = math.cos(a), math.sin(a)
    def f(k):
        z = bow * 4 * k * (1 - k) + lag * k * k; d = (bow * 4 * (1 - 2 * k) + 2 * lag * k) / max(1, L); m = math.hypot(1, d); p, s = pf[max(0, min(40, int(k * 40)))]
        return at[0] + u * L * k - v * z, at[1] + v * L * k + u * z, ((u - v * d) / m, (v + u * d) / m), p * w, s * w
    return L, f
def fill(f, k0, k1, L, paint, wide=lambda k, p, s: (p, s)):
    """px between k0 and k1 of the way; paint(k, r) with r from -1 (its upper edge) to 1 gives the letter"""
    px = {}; n = max(2, math.ceil((k1 - k0) * L * 2))
    for i in range(n + 1):
        k = k0 + (k1 - k0) * i / n; x, y, (u, v), p, s = f(k); p, s = wide(k, p, s); nx, ny = -v, u
        if ny < 0 or ny == 0 and nx > 0: nx, ny, p, s = -nx, -ny, s, p
        q = -p
        while q <= s:
            c = paint(k, q / max(.6, s if q > 0 else p))
            if c: px[math.floor(x + nx * q + .5), math.floor(y + ny * q + .5)] = c
            q += .5
    return px
def gold(level, L, f, t, hot):                       # poured: thin at the hand, all its weight in a lump at the end; a dark cold skin over the melt, fine cracks in it that burst bright as it strikes
    def wide(k, p, s):
        if L < 16 or p + s > (13, 15, 17)[level - 1]: return p * .95, s * .95
        h = lerp(.5, .72, min(1, k / .62)); e = max(0, 1 - ((k - .8) / .2) ** 2) ** .5 if k > .6 else 0; r = (2.6, 3.6, 4.8)[level - 1] * e; return max(.9, p * h * (k < .9), r), max(.9, s * h * (k < .9), r + (.9 if not hot and .7 < k < .94 else 0))
    cr = [(.2, .5), (.36, -.4), (.5, .45), (.62, -.5)][4 - (2, 3, 4)[level - 1]:]
    def paint(k, r):
        if k > (.8, .74, .68)[level - 1] + .05 * math.sin(r * 5): return 'W' if r < -.45 or hot and r < .1 or (k * L + r * 3 - t * .4) % 13 < 1.6 else 's' if r < .45 else 'o'
        for a, b in cr:                              # a crack zigzags across, more of them open as it strikes
            d = abs((k - a) * L - 1.6 * b * (abs((r * 2 + 4) % 2 - 1) * 2 - 1) * 1.4 - r * b * 2)
            if d < (.55 if not hot else 1.1): return 'W' if hot and d < .6 or (k * L - t * .5) % 16 < 2 else 's' if r < .2 else 'o'
        return 'y' if r < -.7 and .1 < k < .5 else 'g' if r < 0 else 'n'
    px = fill(f, 0, 1, L, paint, wide)
    if not hot:                                      # it drips off its lowest side
        x, y, *_ = f(.84); x = round(x); col = [b for a, b in px if a == x]; d = t % 26; h = min(d / 4, 3); foot = max(col) if col else round(y)
        for j in range(round(h) + 1): px[x, foot + j] = 's' if j < h else 'W'
    return ink(px)
def flat(P, tone, lit):                              # a splinter: hard corners, one flat tone, a second beside it, white where its upper edge catches light
    xs, ys = [a for a, _ in P], [b for _, b in P]; px = {}
    for x in range(math.floor(min(xs)) - 1, math.ceil(max(xs)) + 2):
        for y in range(math.floor(min(ys)) - 1, math.ceil(max(ys)) + 2):
            n = False
            for (a, b), (c, d) in zip(P, P[1:] + P[:1]):
                if (b > y) != (d > y) and x < (c - a) * (y - b) / (d - b) + a: n = not n
            if n: px[x, y] = tone(x, y)
    return {q: 'W' if lit and (q[0], q[1] - 1) not in px else c for q, c in px.items()}
def mirror(level, L, f, t, hot):                     # flat splinters in a row with air between, none like the next; they lock into one blade as they strike
    n = 2 if FAN[0] else max(1, min((3, 4, 5)[level - 1], round(L / 7))); cut_ = [0]; [cut_.append(cut_[-1] + 1.62 ** -(i * .8)) for i in range(n)]; cut_ = [c / cut_[-1] for c in cut_]; out = {}; skew = (.5, -.35, .6, -.5, .4, -.3); W_ = min((3.8, 4.9, 6)[level - 1], L * .24) * (.6 if FAN[0] else 1)
    for i in range(n):
        gap = .4 if hot else 1.7; a0, a1 = cut_[i] * L + gap / 2, cut_[i + 1] * L - gap / 2; end = i == n - 1; o = 0 if hot else ((1.5, -1.3)[i % 2] * min(1, i) + math.sin(t * .11 + i * 1.7) * .6)
        w0, w1 = W_ * (.45 if not i else .95 - .1 * (i % 2)), W_ * (1, .8)[i % 2]; b0, b1 = max(f(a0 / L)[3:]) * .92, max(f(min(1, a1 / L))[3:]) * .92; broad = max(b0, b1) > W_ * 1.25; w0, w1 = (b0, b1) if broad else (w0, w1); end = end and not broad and n > 1
        def at(l, z): x, y, (u, v), *_ = f(max(0, min(1, l / L))); return x - v * (z + o), y + u * (z + o)
        s0, s1 = skew[i], skew[(i + 1) % 6]
        P = [at(a0 + s0 * 2.4, -w0), at(a1 + s1 * 2.4, -w1), at(a1 - s1 * 2.4, w1 * .8), at(a0 - s0 * 2.4, w0 * .8)] if not end else [at(a0 + s0 * 2.4, -w0), at(L + 2, 1), at(a0 - s0 * 2.4, w0 * .8)]
        c0 = f((a0 + a1) / 2 / L); u, v = c0[2]
        def tone(x, y, i=i, c0=c0, u=u, v=v):
            q = (x - c0[0]) * u + (y - c0[1]) * v; z = -(x - c0[0]) * v + (y - c0[1]) * u; k = (cut_[i] + cut_[i + 1]) / 2 + (q + z * .7) / L * .9 + (.06, -.04)[i % 2]
            return 'W' if ((cut_[i] * L + q + z * .8) - t * .8) % 46 < 2 else REACH[max(0, min(11, int(k * 12)))]
        out.update(ink(flat(P, tone, L > 11 or i == 0)))
    return out
def thin(p): return min(1, .62 + max(0, p - 5) * .12)
def iron(level, L, f, t, hot):                       # black and wet; its edge is spines that rise in a wave, all of them forward on the blow
    if LEARNT[0] and LEARNT[0] != 'crab':            # what it has learnt is smooth: full width, a cold light along its upper edge, few spines on its back, all of them up as it strikes
        px = fill(f, 0, 1, L, lambda k, r: 'W' if r < -.35 and (k * L + r * 3 - t * .7) % 34 < 2.2 else 'y' if r < -.72 else 'b' if r < -.38 else 'n' if r < .4 else 'k', lambda k, p, s: (p * .96 + .3, s * .96 + .3)); n = max(1, round(L / 6.5)) if not FAN[0] else 0
        for i in range(n):
            x, y, (u, v), p, s = f(.16 + .62 * i / n); up_ = v * 1 if u < 0 else -v; nx, ny = (v, -u) if -u < 0 or u == 0 else (-v, u); e = p if u >= 0 else s; l = (2.2 + .4 * level) * (1.7 if hot else .8 + .35 * math.sin(i * 1.3 - t * .2))
            for j in range(round((l + 1) * 2) + 1): q = j / 2 - 1; px[math.floor(x + nx * (e + q) - u * q * .5 * (-1 if hot else 1) + .5), math.floor(y + ny * (e + q) - v * q * .5 * (-1 if hot else 1) + .5)] = ('W' if hot else 'y') if q > l - 1 else 'b'
        return ink(px)
    px = fill(f, 0, 1, L, lambda k, r: 'y' if r < -.2 and (k * L - t * .8) % 22 < 4 else 'b' if r < -.45 else 'n' if r < -.05 else 'k', lambda k, p, s: (p * thin(p) + .5, s * thin(s) + .5))
    n = min((5, 7, 9)[level - 1], max(2, round(L / 3.6)))
    for side in (-1, 1):
        for i in range(n):
            k = .14 + .8 * i / n + (.05 if side > 0 else 0); x, y, (u, v), p, s = f(k); w = .5 + .5 * math.sin(i * 1.1 - t * .22 + side); l = ((2.6 + 1.1 * level) * (.45 + .75 * w) if not hot else 3.4 + 1.3 * level) * min(1, .35 + L / 34); lean = .35 if not hot else 1.5
            nx, ny = -v * side, u * side; m = math.hypot(1, lean); dx, dy = (nx + u * lean) / m, (ny + v * lean) / m; e = (p if side < 0 else s) * thin(p if side < 0 else s) * .85
            for j in range(round((l + e) * 2)):
                q = j / 2; h = 1.3 * (1 - q / (l + e)); a, b = x + dx * q, y + dy * q
                for z in (-h, 0, h): px[math.floor(a + u * z + .5), math.floor(b + v * z + .5)] = ('W' if w > .8 or hot else 'y') if q > l + e - 1.2 else 'b' if q > (l + e) * .6 and dy < .2 else 'n' if side < 0 or dx * u + dy * v > .9 else 'k'
    return ink(px)
DRAW = dict(gold=gold, mirror=mirror, iron=iron)
def tongue(metal, level, at, ang, tg, t, big=1.0, lag=0, hot=False):
    L, f = way(level, at, ang, tg, big, lag); return DRAW[metal](level, L, f, t, hot) if L >= 4 else {}
# ---- a mob, or any drawn thing, in the metal
import random, functools
from scene import Cell, EASE, soft, P, Key, kept, tentacle, curve
NOW = ['gold']                                       # which of the three the scenes wear: wear(kind)
OIL = dict(gold=dict(k='n', g='o', l='s', W='W'), mirror=dict(k='n', g='p', l='i', W='W'), iron=dict(k='k', g='n', l='b', W='W'))
def oil(c, s, lv): m = NOW[0]; return ('p' if math.sin(s * .4) > .2 else 'n') if m == 'mirror' and c == 'k' else OIL[m].get(c, c) if c in 'kglW' else c
def lit(px, q): return px.get((q[0], q[1] - 1), 'k') == 'k' or px.get((q[0] - 1, q[1]), 'k') == 'k'
@functools.lru_cache(maxsize=None)
def cells_(x0, x1, y0, y1, n, seed):                 # px of a box -> which of its splinters
    R = random.Random(seed); S = [(i + R.uniform(.1, .9) * n, j + R.uniform(.1, .9) * n) for i in range(x0 - n, x1 + n, n) for j in range(y0 - n, y1 + n, n)]; sk = lambda a, b, u, v: abs(a - u + (b - v) * .35) * 1.0 + abs(b - v - (a - u) * .3) * 1.15
    return {(x, y): min(range(len(S)), key=lambda i: sk(x, y, *S[i])) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}
def split(px, n=6, seed=3):
    xs, ys = [x for x, _ in px], [y for _, y in px]; w = lambda v, k: math.floor(v / k) * k; return cells_(w(min(xs), 12), w(max(xs), 12) + 12, w(min(ys), 12), w(max(ys), 12) + 12, n, seed)
FACE = [1]                                           # which way the mob that is cast looks: its spines stand on the back, never on the head
def marks(px):                                       # its eyes, teeth, claws: small bright spots, they stay what they are in every metal
    return {q for q, c in px.items() if c in 'We' and sum(px.get((q[0] + a, q[1] + b), 'k') in 'We' for a in (-1, 0, 1) for b in (-1, 0, 1)) < 7}
def line(px, q): return px[q] == 'k' and sum(px.get((q[0] + a, q[1] + b), '.') == 'k' for a in (-1, 0, 1) for b in (-1, 0, 1)) < 7      # a drawn line of it, no black plane
def rim(px, q): return any((q[0] + a, q[1] + b) not in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
def cast(px, level, t=0, seams=True, up=0.0):
    if not px: return {}
    m = NOW[0]; out = {}; RK = shard.RANK; ys = [y for _, y in px]; y0, y1 = min(ys), max(ys); h = max(1, y1 - y0); xs = [x for x, _ in px]; x0, w = min(xs), max(1, max(xs) - min(xs)); M = marks(px)
    if m == 'gold':                                  # a statue of it: bronze below and in the shade, the melt above and in every seam, a light that runs down it
        for (x, y), v in px.items():
            if v == 'k': out[x, y] = 'k' if (x * .7 + y * 1.1 - t * .5) % 19 > 2.4 or lit(px, (x, y)) and rim(px, (x, y)) else 'o'; continue
            q = RK.get(v, 1); k = (y - y0) / h + (soft(x * .7, y * .7, 4) - .5) * .9; e = lit(px, (x, y)); run = (x * .5 + y - t * .7) % 24 < 2.5
            out[x, y] = 'W' if (x, y) in M else ('W' if run or q > 3 and e else 's' if q > 1 or e else 'o') if k < .52 else 'o' if k < .62 else ('y' if e and q > 2 else 'g' if q > 1 or e else 'n')
        return out
    if m == 'mirror':                                # set out of splinters: each one flat, each with its own piece of the dusk; its own lines, eyes and teeth stay drawn over them
        C = split(px, 7 if len(px) > 420 else 6); g = {}; [g.setdefault(C[q], []).append(q) for q in px]; tone = {}
        for i, Q in g.items():
            k = sum(x for x, _ in Q) / len(Q); j = sum(y for _, y in Q) / len(Q); tone[i] = max(0, min(10, int(((k - x0) / w * .3 + (j - y0) / h * .7) * 9.5 + (i * 7 % 5 - 2) * .9 + 1)))
        for i, Q in g.items():
            n = tone[i]
            for q in Q:
                x, y = q; top = px.get((x, y - 1), 'k') == 'k' and (x, y - 2) not in px and px[q] != 'k'
                out[q] = 'k' if rim(px, q) and px[q] == 'k' or line(px, q) else 'W' if q in M or top or (x - y * .6 - t * 1.1) % 52 < 2.2 else 'n' if px[q] == 'k' else 'k' if seams and len(px) > 420 and any(r in px and C[r] != i and DUSK[tone[C[r]]] == DUSK[n] for r in ((x + 1, y), (x, y + 1))) else DUSK[n]
        return out
    L = sorted(LUM.get(v, 60) for v in px.values() if v != 'k'); mid, top_ = (L[len(L) // 3], L[len(L) * 4 // 5]) if L else (0, 0)      # black and wet: smooth, its own lines in it, a cold light along the top of every part, spines on its back alone
    for q, v in px.items():
        x, y = q; r = rim(px, q); a = px.get((x, y - 1), 'k') == 'k'; low = px.get((x, y + 1), 'k') == 'k' or px.get((x + 1, y), 'k') == 'k'
        if q in M: out[q] = 'W'; continue
        if v == 'k': out[q] = 'k'; continue
        top = a and (x, y - 2) not in px; run = (x + y * .6 - t * .6) % 30 < 3
        l = LUM.get(v, 60); out[q] = 'W' if top and run else 'y' if top or run and a else 'b' if a or l >= top_ and l > mid and not low or run else 'k' if low and l < mid else 'n'
    return {**ridge(px, level, t, up), **out}
LUM = {c: .3 * r + .59 * g + .11 * b for c, (r, g, b, *_) in shard.stage.BACK.items()} if not isinstance(next(iter(shard.stage.BACK)), tuple) else {q: .3 * c[0] + .59 * c[1] + .11 * c[2] for c, q in shard.stage.BACK.items()}
def ridge(px, level, t, up=0.0):                     # a row of spines from the nape to the tail, laid back; up: they stand, all of them, as it learns and as it strikes
    if up >= 1: return bristle(px, level, t, up)
    top = {}; [top.__setitem__(x, min(y, top.get(x, 99))) for x, y in px]; xs = sorted(top); f = FACE[0]; w = xs[-1] - xs[0]; out = {}
    for i, x in enumerate(xs[::4] if f > 0 else xs[::-4]):
        k = abs(x - (xs[0] if f > 0 else xs[-1])) / max(1, w); l = 2 + (math.sin(t * .2 - i) > -.2); y = top[x]
        if not .1 < k < .56 or (x, y + 3) not in px: continue
        for j in range(1, l + 1): out[x - round(j * .6) * f, y - j] = 'y' if j == l else 'b'
    return ink(out) if out else {}
def bristle(px, level, t, k=1.0, far=1.0, only=False):
    out = {}; O = set(px); xs = [x for x, _ in O]; cx = (min(xs) + max(xs)) / 2; ys = [y for _, y in O]; cy = (min(ys) + max(ys)) / 2; ring = sorted((q for q in O if any((q[0] + a, q[1] + b) not in O for a, b in ((1, 0), (-1, 0), (0, -1)))), key=lambda q: math.atan2(q[1] - cy, q[0] - cx)); was = None
    for q in ring:
        if was and math.dist(q, was) < 3.1 or q[1] > max(ys) - 2: continue
        was = q; nx = sum(a for a in (-2, -1, 1, 2) for b in (-2, -1, 0, 1, 2) if (q[0] + a, q[1] + b) not in O); ny = sum(b for b in (-2, -1, 1, 2) for a in (-2, -1, 0, 1, 2) if (q[0] + a, q[1] + b) not in O); m = math.hypot(nx, ny) or 1; w = .5 + .5 * math.sin(math.atan2(q[1] - cy, q[0] - cx) * 3 + t * .3); l = (1.4 + (1.6 + .5 * level) * w) * far * k
        for j in range(round(l * 2) + 1): r = j / 2 + .6; a = round(q[0] + nx / m * r), round(q[1] + ny / m * r); out[a] = ('W' if w > .8 else 'y') if r > l and w > .35 else 'b' if r > l * .6 else 'n'
    return out if only else ink(out)
def facets(px, t, n=9, turn=.3):                     # a ball of flat plates that rolls: the plates turn with it, the light on them stays where the sun is
    xs, ys = [x for x, _ in px], [y for _, y in px]; cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2; r = max(max(xs) - min(xs), max(ys) - min(ys)) // 2 + 2; a, b = math.cos(t * turn), math.sin(t * turn); C = cells_(-r - 6, r + 6, -r - 6, r + 6, n, 5); of = {}; g = {}; out = {}
    for x, y in px: u, v = x - cx, y - cy; i = C[round(u * a + v * b), round(v * a - u * b)]; of[x, y] = i; g.setdefault(i, []).append((u, v))
    tone = {i: max(0, min(11, int(5.2 + (sum(u for u, _ in Q) * .5 + sum(v for _, v in Q)) / len(Q) / r * 5.5 + (i * 7 % 3 - 1) * 1.3))) for i, Q in g.items()}; hot_ = {i for i in g if (i * 5 + t // 3) % 23 == 0}
    for (x, y), i in of.items():
        edge = any(q not in px for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))); seam = any(of.get(q, i) != i for q in ((x + 1, y), (x, y + 1))); up_ = of.get((x, y - 1), i) != i or of.get((x - 1, y), i) != i
        out[x, y] = 'k' if edge else 'W' if i in hot_ else 'n' if seam else 's' if up_ and tone[i] < 5 else DUSK[tone[i]]
    return out
CUT = [(1.0, .02), (1.02, .16), (.93, .3), (1.04, .43), (.98, .58), (.92, .71), (1.03, .86)]      # corners of the cut stone he shuts himself in: how far, where round
CRACK = [(-1.01, -.4), (-.58, -.24), (-.42, .1), (-.12, .0), (.02, .36), (.46, .2), (.6, -.12), (1.01, -.02)]
def shell(c, me, m, R, st):                          # the shell he rolls in. gold: one dark shell, a crack of melt turns in it; mirror: a cut stone, straight edges, a corner ahead
    if NOW[0] == 'iron': return _shell(c, me, m, R, st)
    def ball(sc, t):
        if not st['on']: return
        k = min(1, st['k']); a0 = st['a']; far = {}; gold_ = NOW[0] == 'gold'; px = {}
        if k >= 1:
            for i in (1, 2, 4, 5): w = i / 6 * math.tau + a0; far.update({(round(math.cos(w) * (R + j) + (j > 3) * math.sin(w) * -1.6), round(math.sin(w) * (R + j) - R + (j > 3) * math.cos(w) * 1.6)): ('g' if j < 4 else 's') if gold_ else ('p' if j < 4 else 'W') for j in range(7)})
            far = ink(far)
            for i in (0, 3): w = i / 6 * math.tau + a0; far.update(small(m, 'crab', (math.cos(w) * (R - 1), math.sin(w) * (R - 1) - R), math.degrees(w), .5))
        V = [(math.cos(w * math.tau + a0) * r * R * 1.08, math.sin(w * math.tau + a0) * r * R * 1.08) for r, w in CUT]; n = len(V); ca, sa = math.cos(-a0), math.sin(-a0); side = lambda i, j, x, y: ((V[j][0] - V[i][0]) * (y - V[i][1]) - (V[j][1] - V[i][1]) * (x - V[i][0])) / math.dist(V[i], V[j])
        look = lambda i, j: ((V[i][0] + V[j][0]) * .5 + (V[i][1] + V[j][1]) * .85) / 2 / R; plane = lambda g: 'oippnnnnn'[max(0, min(8, int((g + .95) * 4.7)))]
        for x in range(-22, 23):
            for y in range(-22, 23):
                if (math.degrees(math.atan2(y, x * me.f)) - 180) % 360 > 360 * k + 2: continue
                if gold_:                            # dark and whole, one crack from rim to rim, a fork off it, the melt stands in it
                    r = math.hypot(x, y) / R
                    if r > 1: continue
                    u, v = (x * ca - y * sa) / R, (x * sa + y * ca) / R; z = next(lerp(p_[1], q_[1], (u - p_[0]) / (q_[0] - p_[0])) for p_, q_ in zip(CRACK, CRACK[1:]) if u <= q_[0]); d = abs(v - z) * .8; e = abs((u - .22) - (v - .1) * .45) if v > z else 9; w_ = .085 * (1 - .6 * abs(u + .1)); light = x * .55 + y * .85; m_ = (u * 7 + v * 3 - t * .25) % 9
                    px[x, y] = 'W' if d < w_ * .6 and m_ < 3 else 's' if d < w_ else 'o' if d < w_ + .025 or e < .05 and v < .7 else 'y' if light < -R * .74 and r < .93 else 'g' if light < -R * .34 and r < .95 else 'n' if light < R * .4 else 'k'
                    continue
                if any(side(i, (i + 1) % n, x, y) < 0 for i in range(n)): continue
                q = [side(0, 2, x, y), side(2, 4, x, y), side(4, 6, x, y)]; i = min(range(3), key=lambda i: q[i]); D_ = side(6, 3, x, y)      # one great plane cut across the front, three beside it, never a wheel of them
                on_ = q[i] >= 0; g_ = (look(3, 6) * .35 + (.12 if D_ > 0 else -.3)) if on_ else look(2 * i, 2 * i + 2) * 1.25; e_ = min(side(j, (j + 1) % n, x, y) for j in range(n))
                px[x, y] = 'W' if e_ < 1.2 and x * .5 + y < -R * .25 or 0 <= q[i] < .9 and g_ < .5 or (x - y * .7 - t * 1.4) % 44 < 2.2 else 'k' if on_ and abs(D_) < .5 else plane(g_)
        px = {(x, y - round(R)): c_ for (x, y), c_ in px.items()}; sc.flat(Cell({(x, y): 'g' for x in range(-15, 16) for y in range(-2, 4) if (x / 13) ** 2 + ((y - .5) / 2.8) ** 2 <= 1}), me.x, me.y); sc.put(Cell({**far, **ink(px)}, True), me.x, me.y, lift=me.lift, shadow=False, z=3)
    return ball
_shell = shard.shell
def oiled(px, lv, t=0):                              # plates that turn (the shell he rolls in): their seams stay, each metal lies on them its own way
    if NOW[0] == 'mirror' and len(px) > 300: return facets(px, t)
    m = NOW[0]; T = dict(gold=dict(k='n', g='o', l='s'), mirror=dict(k='p', g='i', l='o'), iron=dict(k='k', g='n', l='b'))[m]; out = {}
    for (x, y), c in px.items():
        e = lit(px, (x, y)) and (x, y - 1) not in px; out[x, y] = 'W' if m != 'iron' and (e or c == 'l' and (x * .7 + y) % 9 < 1.5) else 'y' if e else T.get(c, c)
        if m == 'gold' and c == 'k' and any(px.get((x + a, y + b)) in ('g', 'l') for a, b in ((1, 0), (0, 1), (-1, 0))): out[x, y] = 'g'
        if m == 'mirror' and c == 'k' and y > -9 and (x + y * .5) % 11 < 6: out[x, y] = 'n'
    return {**bristle(px, lv, t, 1, 1.2), **out} if m == 'iron' and len(px) > 300 else out
def tongue_(level, at, ang, tg, t, big=1.0, loose=0.0, live=1.0, f=1, crease=0, edge=True, style=None, lag=0): return tongue(NOW[0], level, at, ang, tg, t, big, lag, HOT[0])
HOT = [False]; FAN = [False]                         # it strikes; three tongues at once
# ---- what it sheds
class Mote:
    def __init__(s, lv, x, y, up, vx, vy, vu, z=2): s.m = NOW[0]; s.lv, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.z = lv, x, y, up, vx, vy, vu, z; s.t = 0; s.seed = random.randrange(99); s.down = 0; s.point = 0; s.life = 70; s.a = s.seed * 11
    def step(s, me):
        s.t += 1
        if s.down:
            s.point = math.atan2(me.y - s.y, me.x - s.x); s.down += 1; go = dict(gold=99, mirror=16 + s.seed % 8, iron=2 + s.seed % 4)[s.m]
            if s.down > go:                          # what is his comes back: a splinter flies, a burr slides over the grass
                d = math.dist((s.x, s.y), (me.x, me.y)); v = min(6 if s.m == 'mirror' else 4, (s.down - go) * .5); s.x += (me.x - s.x) / max(1, d) * v; s.y += (me.y - s.y) / max(1, d) * v; s.up = min(11, s.up + 1.3) if s.m == 'mirror' else 0; s.a += 31; s.life = s.t if d < 7 else s.life
            return
        s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vx *= .94; s.vy *= .94; s.vu -= dict(gold=.34, mirror=.2, iron=.42)[s.m]; s.a += 23
        if s.up <= 0:
            s.up = 0; s.vu = -s.vu * .4 if s.m == 'iron' and s.vu < -1 else 0
            if not s.vu: s.down = 1; s.life = s.t + dict(gold=30, mirror=60, iron=50)[s.m]
    def draw(s, sc):
        flat_ = False
        if s.m == 'gold':                            # a drop, long as it falls; on the ground it splats, dims and is a crumb of bronze
            if not s.down: n = 1 + (abs(s.vu) > 1) + (s.lv > 1); px = {(0, 0): 'W', (1, 0): 'o', (0, 1): 's', **{(0, -j): 's' for j in range(1, n + 1)}}
            else: k = s.down; r = (3, 3, 2, 2, 1)[min(4, k // 5)]; px = {(a, 0): ('W' if k < 3 else 's' if k < 9 else 'o' if k < 15 else 'u' if k < 21 else 'n') for a in range(-r, r + 1)}; px.update({(a, -1): px[0, 0] for a in range(-r + 2, r - 1)}); flat_ = k > 12
        elif s.m == 'mirror':                        # a splinter, turning over: broad, a line, broad; it stands in the grass till it is called
            c = 'spipno'[s.seed % 6]
            if s.down and s.up <= 0: px = {(0, 1): 'k', (0, 0): c, (1, 0): 'k', (0, -1): c, (1, -1): 'n', (0, -2): c, (1, -2): c, (1, -3): 'W' if (s.t + s.seed) % 14 < 5 else c, (1, -4): 'W'}
            else: k = (s.a // 40) % 4; px = [{(0, 0): 'W', (1, 0): 'W', (2, 0): 'W', (3, 0): 'W', (1, 1): c, (2, 1): c, (3, 1): 'n', (2, 2): c, (3, 2): 'n', (3, 3): 'k'}, {(0, 0): 'W', (1, 1): c, (2, 2): c, (3, 3): 'n'}, {(0, 0): 'W', (0, 1): c, (0, 2): c, (0, 3): c, (1, 1): 'W', (1, 2): c, (1, 3): 'n', (2, 2): 'W', (2, 3): 'n', (3, 3): 'k'}, {(0, 3): 'n', (1, 2): c, (2, 1): c, (3, 0): 'W'}][k]
        else:                                        # a needle: it turns as it flies; on the ground it points at him, as filings do, and slides home
            w = math.radians(s.a) if not s.down else s.point; l = 3 + (s.lv > 1) + s.seed % 2; u, v = math.cos(w), math.sin(w) * (1 if not s.down else .6); m_ = max(abs(u), abs(v), .01); px = {(round(u / m_ * j), round(v / m_ * j)): 'y' if j == l - 1 else 'b' if j == l - 2 else 'n' if j else 'k' for j in range(l)}
        cell = Cell(ink(px) if s.m == 'gold' and not flat_ else px, True); sc.flat(cell, s.x, s.y) if flat_ else sc.put(cell, s.x, s.y + 1, lift=s.up, shadow=False, z=s.z)
# ---- its way through the air
def draw(s, sc, t):
    for m in s.motes: m.draw(sc)
    W = s.way
    if len(W) < 2 or not any(q[5] for q in W[1:]): return
    me = s.c.me; px = {}; n = len(W); S = []; m = NOW[0]
    for i in range(1, n):
        if not W[i][5]: continue
        A, B = W[i - 1], W[i]; st = max(2, round(max(math.radians(abs(B[2] - A[2])) * B[3] / .8, math.hypot(B[0] - A[0], B[1] - A[1]) / 1.5)))
        for j in range(st):
            q = (j + 1) / st; age = (n - i - q) / 4
            if age < 1: S.append((*(lerp(A[k], B[k], q) for k in range(4)), age, abs(B[2] - A[2])))
    if m == 'gold':                                  # the melt is thrown long: thick and white at its head, it tears into drops that hang behind
        for x, y, a, L, age, _ in S:
            a = math.radians(a); w = L * .36 * (1 - age) ** .7; r = L * (1 - .05 * age) - w
            while r <= L * (1.02 - .05 * age):
                X, Y = round(x + math.cos(a) * r), round(y + math.sin(a) * r)
                if age < .3 or soft(X * 1.2, Y * 1.2, 7) > age * .85 - .1: px[X, Y] = 'W' if age < .22 else 's' if age < .48 else 'o' if age < .74 else 'u'
                r += .5
    elif m == 'mirror':                              # every few degrees one splinter stays standing in the air, flat, and goes from sun to night
        was = None; far = 0; Q = []
        for x, y, a, L, age, _ in S:
            far += abs(a - was) if was is not None else 99; was = a
            if far > 13 + 140 / max(12, L): far = 0; Q.append((x, y, a, L, age))
        for j, (x, y, a, L, age) in enumerate(Q):
            g = (1 - age) ** .6; o = (.62, .5, .7)[j % 3]; e = (1.02, .93, 1.1)[j % 3]; c = 'sosoipippnnn'[min(11, int(age * 9) + j % 3)]; at = lambda d, r: (x + math.cos(math.radians(a + d)) * L * r, y + math.sin(math.radians(a + d)) * L * r); d = 6.5 * g; px.update(ink(flat([at(-d * .3, o + (1 - g) * .2), at(-d, e - .16), at(d * .2, e), at(d, o + .16)], lambda *_: 'W' if age < .12 else c, True)))
    else:                                            # a comb: black needles along the arc, their points forward, thinning out to nothing
        was = None; far = 0; f = 1 if len(S) < 2 or S[-1][2] >= S[0][2] else -1
        for x, y, a, L, age, _ in S:
            far += abs(a - was) if was is not None else 99; was = a
            if far < 5.5: continue
            far = 0; l = L * (.46 * (1 - age) + .06)
            for k in range(round(l * 2) + 1): r = L * 1.06 - l + k / 2; b = math.radians(a + f * 7 * (k / 2 / max(1, l)) ** 2); q = k / 2 / max(1, l); X, Y = round(x + math.cos(b) * r), round(y + math.sin(b) * r); px[X, Y] = ('W' if age < .35 else 'y') if q > .86 else 'b' if q > .6 else 'n' if q > .3 or age > .5 else 'k'
    if px: px = {(x - round(me.x), y): c for (x, y), c in px.items() if y <= 1 + 5 * soft(x, 0, 4)}; sc.put(Cell(px if m == 'mirror' else ink(px), True), me.x, me.y, shadow=False, z=.3)
# ---- where it bites, and what stays in the turf
def splash(c, x, y, up, way=0, size=1.0, wide=200, n=None, z=3):
    c.wounds = [w for w in getattr(c, 'wounds', []) if c.t - w[0] < 3]; near_ = sum(abs(w[1] - x) < 12 for w in c.wounds); c.wounds.append((c.t, x))      # many small bites in one body are one wound, no pole of them
    if near_: return
    lv = c.metal.level; t0 = c.t; R = random.Random(t0 + round(x)); m = NOW[0]; n = round((n or (6, 8, 9)[lv - 1]) * (1 if m != 'iron' else 1.7)); T = [(way + ((i + .5) / n - .5) * wide + R.uniform(-9, 9), R.uniform(.55, 1.1) * (12, 15, 18)[lv - 1] * size, R.random()) for i in range(n)]; N = dict(gold=6, mirror=11, iron=10)[m]
    def d(sc, t):
        k = (t - t0) / N
        if k > 1: return
        px = {}; q0 = t - t0
        if m == 'gold':
            for a, l, r in T[::2] if len(T) > 4 else T: # thin drips, each a heavy drop on a thread of 8 px at most, white, gold, coral, dark, gone
                b = math.radians(way + (a - way) * (.55 if wide < 200 else 1)); e = lambda u: l * .8 * (1 - (1 - u) ** 2.2); P0 = lambda u: (math.cos(b) * e(u), math.sin(b) * e(u) + 7 * u * u); X, Y = P0(k); n_ = min(8, e(k) * .7) * (1 - k * .75); r2 = (1.1 + .7 * r) * size ** .3 * (1.15 - .55 * k); ux, uy = math.cos(b), math.sin(b) - .5 * k; c_ = min(3, int(k * 4))
                for j in range(round(n_ * 2)): q = j / 2; px[round(X - ux * q), round(Y - uy * q)] = 'soun'[min(3, c_ + (q > n_ * .5))]
                for a_ in range(-3, 4):
                    for b_ in range(-3, 4):
                        if math.hypot(a_, b_) <= r2: px[round(X + a_), round(Y + b_)] = 'Wsou'[c_] if a_ + b_ < 1 else 'soun'[c_]
            r = (5.5, 7, 4, 0)[min(3, q0)] * min(1.35, size ** .6)
            if r > 0:                                # the wound itself: a torn star of melt, two frames white, then gold
                for a in range(-12, 13):
                    for b in range(-12, 13):
                        w = math.atan2(b, a); d_ = math.hypot(a, b * 1.15) / (r * (.72 + .5 * abs(math.sin(w * 2.5 + t0))))
                        if d_ < 1: px[a, b] = ('W' if d_ < .75 else 's') if q0 < 2 else 's' if d_ < .5 else 'o'
        elif m == 'mirror':
            for i, (a, l, r) in enumerate(T):        # it breaks: big flat splinters fly off, each turning, small when they go
                b = math.radians(a); e = l * (.25 + .75 * (1 - (1 - k) ** 2.6)); g = (3.2 + 2.6 * r) * size ** .5 * (1 - k ** 2 * .8); w = math.radians(a + (q0 * 17 + 40) * (1 if i % 2 else -1) * (.3 + r)); X, Y = math.cos(b) * e, math.sin(b) * e + 5 * k * k; at = lambda d, s: (X + math.cos(w + d) * g * s, Y + math.sin(w + d) * g * s); px.update(ink(flat([at(0, 1.5), at(2.2, .8), at(3.6, 1.0), at(5.0, .55)], lambda *_: 'W' if q0 < 2 else 'soipnpois'[i % 9], q0 % 4 < 2)))
        else:                                        # needles shoot out of the wound at once, hang there, and are drawn back in
            g = 1 if q0 > 0 else .6; g = g if k < .5 else 1 - (k - .5) * 1.9
            for i, (a, l, r) in enumerate(T):
                b = math.radians(a); e = l * g * (1.15 if i % 2 else .72)
                for j in range(round(e * 2) + 1): q = j / 2; h = 1.25 * (1 - q / max(1, e)) * size ** .4; [px.__setitem__((round(math.cos(b) * q - math.sin(b) * z_), round(math.sin(b) * q + math.cos(b) * z_)), 'W' if q0 < 1 or q > e - 1.6 else 'b' if q > e * .62 else 'n' if z_ < 0 else 'k') for z_ in (-h, 0, h)]
        if px: sc.put(Cell(ink(px) if m != 'mirror' else px, True), x, y + 1, lift=up, shadow=False, z=z)
    c.each.append(d); c.metal.spray(x, y, up, way, round((2, 3, 5)[lv - 1] * size), 2.2 * size ** .5, wide * .6)
def scar(c, x, y, l=12, f=1, life=38):               # gold: a run of melt that dims and crusts; mirror: a clean cut, splinters stand in it; iron: a row of thorns comes up and sinks again
    lv = c.metal.level; t0 = c.t; m = NOW[0]; R = random.Random(t0 * 3 + round(x)); S_ = [(round((i / l - .5) * l * 1.5 + R.uniform(-1, 1)), R.randint(-2, 2), R.randint(2, 4), R.uniform(.5, 1), R.random()) for i in range(round(l * .8))]
    def d(sc, t):
        px = {}; up = {}
        for i, (a, b, n, e, q) in enumerate(S_):
            k = (t - t0) / life / e
            if k >= 1: continue
            if m == 'gold': [px.__setitem__((a + j, b // 2 + (j > 1)), 'W' if k < .08 else 's' if k < .3 and j < n else 'o' if k < .5 else 'u' if k < .72 else 'n') for j in range(n + (k < .5))]
            elif m == 'mirror':
                [px.__setitem__((a + j * f, b // 2), 'g') for j in range(n)]
                if q < .24 and k < .85: h = round((3 + 3 * q * 4) * (1 - k ** 3)); c_ = 'soipn'[i % 5]; [up.__setitem__((a + (j > 2) * f, b - j), 'W' if j == h else c_) for j in range(h + 1)]; [up.__setitem__((a + f, b - j), c_) for j in range(max(0, h - 2))]
            else:
                [px.__setitem__((a + j * f, b // 2), 'g') for j in range(n)]; w = math.sin(math.pi * min(1, k * 1.6) ** .5) if k < .62 else 0; h = round((2 + 2.2 * lv * q) * w)
                if i % 2 == 0 and h > 0: [up.__setitem__((a + round(j * .3 * f), b - j), 'y' if j == h else 'b' if j > h * .5 else 'k') for j in range(h + 1)]
        sc.flat(Cell(px, True), x, y) if px else None; sc.put(Cell(ink(up), True), x, y, shadow=False, z=-1) if up else None
    c.each.append(d); c.burst('turf', x, y, 1, 4 + l // 4, 1.6, 180 if f < 0 else 0, 120, lift=1.6, shape='leaf', rest=16, glow=False)
# ---- the third hand, level 3: the metal itself reaches out of him behind and holds the first shape
ROOT = dict(caster=(-9, -29), glass=(-8, -17), lode=(-11, -15))
def reach3(me):
    r = ROOT[me.kind]; p = me.live(); r = (r[0] - (r[1] + 7) * (p.lean if me.side_ == 'right' else 0), r[1] + p.sink) if me.kind != 'lode' else (r[0] + p.lean * 8, r[1] + p.sink * .7); t = me.c.t
    if me.side_ != 'right': r = (r[0] * .6, r[1])
    rest = ((-27 if me.kind == 'glass' else -21) + math.sin(t * .09), dict(caster=-20, glass=-24, lode=-19)[me.kind] + math.sin(t * .13) * 1.2); k = me.lash; to = (me.tailto[0], -me.tailto[1]); e = (lerp(rest[0], to[0], k), lerp(rest[1], to[1], k) - (9 * math.sin(math.pi * min(1, k)) if 0 < k < 1 else 0)); g = me.load; return r, (lerp(r[0], e[0], g), lerp(r[1], e[1], g))
def older(me):
    m = me.c.metal; k = [n for n in m.know if n != m.name][::-1]
    if len(k) < 2 or me.level < 3 or me.load < .06: return {}
    r, e = reach3(me); t = me.c.t; u = max(0, min(1, me.lash)); w = NOW[0]; mid = (min(r[0], e[0]) * .55 + r[0] * .45 - 3, min(r[1], e[1]) - 6 * (1 - u)); px = {}; W = curve([r, mid, e]); n = len(W)
    if w == 'gold':
        for i, (x, y) in enumerate(W): q = i / n; h = lerp(2.6, 1.5, q) + .5 * math.sin(q * 9 - t * .4); [px.__setitem__((math.floor(x + .5), math.floor(y + z / 2 + .5)), 'W' if (i - t * 1.2) % 26 < 4 else 's' if z < h else 'o') for z in range(-round(h * 2), round(h * 2) + 1)]
        d = t % 22; x, y = W[n // 2]; [px.__setitem__((round(x), round(y + 2 + j)), 's') for j in range(min(4, d // 4))]; px = ink(px)
    elif w == 'mirror':
        N = 5
        for i in range(N):
            a, b = W[int((i + .12) / N * (n - 1))], W[int((i + .86) / N * (n - 1))]; d = math.dist(a, b) or 1; ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; h = 2.6 - .2 * i; o = math.sin(t * .12 + i * 2) * .7; at = lambda s, z: (a[0] + ux * s * d - uy * (z + o), a[1] + uy * s * d + ux * (z + o)); px.update(ink(flat([at(0, -h * .5), at(.9, -h), at(1.1, h * .5), at(.2, h)], lambda *_, i=i: 'npiio'[i] if (t * .3 - i * 2) % 15 > 1.4 else 'W', True)))
    else:
        for i, (x, y) in enumerate(W): q = i / n; h = lerp(3, 1.4, q); [px.__setitem__((math.floor(x + .5), math.floor(y + z / 2 + .5)), 'b' if z < -h and (i + t) % 20 < 12 else 'n' if z < 0 else 'k') for z in range(-round(h * 2), round(h * 2) + 1)]
        for i in range(3, n - 3, 6): x, y = W[i]; l = 2.5 + 2 * math.sin(i * .5 - t * .25); [px.__setitem__((round(x - j * .4), round(y - 2 - j)), 'y' if j > l - 1 else 'b' if j > 1 else 'n') for j in range(max(0, round(l)))]
        px = ink(px)
    a = math.degrees(math.atan2(e[1] - mid[1], e[0] - mid[0])) if u > .1 else 118; return {**px, **m.kept(k[1], e, lerp(118, 178, u) if u else 118, .62)}
# ---- light held: how it learns
def learn(c, me, m, f, quick=True):
    keys = shard.keys; w = NOW[0]; keys.press('light', 1); n0, n1, n2, n3 = (3, 3, 8, 13) if quick else (6, 4, 13, 16); way, f.way = f.way, None; f.stunned = 60; f.vx = f.vy = 0; gap = abs(f.x - me.x); far = 24 * SL[m.level - 1]; up_ = f.y - f.high * 1.5 - (me.y - 14); big = max(.55, min(1.15, math.hypot(gap - 16, up_) / far)); m.to('arch', n0, big); want = 16 + math.sqrt(max(60, (far * big) ** 2 - up_ ** 2)); k_ = [0.0]; aim = max(-68, math.degrees(math.atan2(up_, want - 16)) - 10); G = shard.G
    yield from me.play(Key(P(sink=1, lean=-.1, near=(10, -18), hang=G(-10)), n0, (gap - want) * .5, 'both', ang=min(-62, aim - 24)), Key(P(sink=2, lean=.24, near=(16, -14), head=(4, 2), hang=G(20)), n1, (gap - want) * .5, 'both', ang=aim)); f.shake = 1; c.jolt = 1; splash(c, f.x, f.y, f.high * 1.6, -90, .5, 160); side = 1 if me.x < f.x else -1
    def skin(s):
        o, s.over = s.over, []; px = s.cell().px; s.over = o; k = k_[0]; xs = [x for x, _ in px]; ys = [y for _, y in px]; x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys); h = max(1, y1 - y0); out = {}; t = c.t
        if w == 'gold':                              # poured over it from above: white where it runs, and behind the front a dark skin sets, cracked
            for (x, y), v in px.items():
                d = (k * 1.5 - .1) - ((y - y0) / h + .42 * soft(x * 1.7, 0, 2) - .1)
                if d > 0: out[x, y] = 'k' if v == 'k' and d > .3 else 'W' if d < .13 else 's' if d < .3 else 'o' if d < .42 or abs(soft(x * 1.1, y * 1.1, 6) - .5) < .05 else 'g' if lit(px, (x, y)) or v in 'Wsyo' else 'n'
            return out
        if w == 'mirror':                            # splinter by splinter: each comes flying from his hand, flat, and clicks into its place
            full = cast(px, m.level, t); C = split(px); g = {}; [g.setdefault(C[q], []).append(q) for q in px]; order = sorted(g, key=lambda i: sum(x for x, _ in g[i]) / len(g[i]) * side + (i * 5 % 7)); hx, hy = (me.x + me.f * (me.hand()[0] + 9) - s.x), me.hand()[1] - 6 + me.y - s.y + s.lift
            for j, i in enumerate(order):
                q = (k * 1.25 - j / len(order) * .8) / .3
                if q <= 0: continue
                Q = g[i]; e = 1 - (1 - min(1, q)) ** 2; cx, cy = sum(x for x, _ in Q) / len(Q), sum(y for _, y in Q) / len(Q); dx, dy = (hx - cx) * (1 - e), (hy - cy) * (1 - e) - 9 * math.sin(math.pi * e); one = {(round(x + dx), round(y + dy)): 'W' if 1 <= q < 1.35 and full[x, y] != 'k' else full[x, y] for x, y in Q}; out.update(ink(one) if q < 1 else one)
            return out
        front = k * 1.5; FACE[0] = s.f; full = cast(px, m.level, t)      # a wave of spines goes over it from the near side; behind them it lies smooth, black, and is seen for what it is
        for (x, y), v in px.items():
            d = front - (((x - x0) if side > 0 else (x1 - x)) / max(1, x1 - x0) + (soft(x, y * 1.4, 5) - .5) * .4)
            if d > .12: out[x, y] = 'W' if d < .2 and v != 'k' and lit(px, (x, y)) else full[x, y]
        B = bristle(px, m.level, t * 1.6, 1, 1.4); FACE[0] = 1; far_ = lambda q: front - ((q[0] - x0) if side > 0 else (x1 - q[0])) / max(1, x1 - x0); [out.setdefault(q, v) for q, v in B.items() if .02 < far_(q) < .42 and q not in px]; return out
    f.over.append(skin); beat = P(sink=2, lean=.24, near=(16, -14), head=(4, 2), hang=G(20))
    for i in range(n2):
        k_[0] = (i + 1) / (n2 - 1); f.stunned = 24; yield from me.play(Key(P(sink=2 + i % 2 * .6, lean=.24, near=(16, -14), head=(4, 2 + i % 2 * .5), hang=G(20)), 1))
    if w == 'gold' and not quick: yield from me.play(Key(beat, 3))
    f.over.remove(skin); f.shake = 0; keys.stage(1); f.flash = 1; c.jolt = 3; x0, y0 = f.x, f.y; t0 = c.t; n = n3; m.hide = True; to = [0, 0]; raw = {(x * (f.f if f.f < 0 else 1), y): v for (x, y), v in shard.cellof(f.kind).px.items()}
    if w == 'gold':                                  # the shell is knocked off: bronze plates fly, still in the curve of his body
        splash(c, x0, y0, f.high, -90, .7, 300); R = random.Random(t0); B = [(R.uniform(-1, 1), R.uniform(1.2, 3), R.randrange(4), R.uniform(-.4, .4)) for _ in range(9 if not f.big else 15)]
        def plates(sc, t):
            k = t - t0
            if k < 26:
                for j, (vx, vu, r, vy) in enumerate(B): h_ = f.high * (.4 + 1.2 * (j % 3) / 2) + vu * k - .2 * k * k; sc.put(Cell(ink([{(0, 0): 'g', (1, 0): 'g', (2, 0): 'n', (0, 1): 'y', (1, 1): 'n'}, {(0, 0): 'g', (0, 1): 'g', (1, 1): 'n', (0, 2): 'n'}, {(0, 0): 's', (1, 0): 'n', (1, 1): 'n'}, {(0, 0): 'n', (1, -1): 'g', (2, -1): 'g', (1, 0): 'n'}][(r + k // 3) % 4 if h_ > 0 else r]), True), x0 + vx * 8 + vx * 2.4 * min(k, 14), y0 + vy * k + 1, lift=max(0, h_), shadow=False, z=3)
        c.each.append(plates)
    C = split(raw); g = {}; [g.setdefault(C[q], []).append(q) for q in raw]; order = sorted(g, key=lambda i: sum(x for x, _ in g[i]) / len(g[i]) * side)
    def double(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        off = (20 if f.big else 14) * EASE['out'](min(1, k * 2.6)); out = {}; FACE[0] = f.f; Q = cast(raw, m.level, t, True, 1.0 if w == 'iron' and k < .16 else 0); FACE[0] = 1; hx, hy = to[0] - me.x, to[1]; X = lambda x: x0 - side * off + x - me.x; Y = y0 + 1 - me.y; k2 = max(0, (k - .5) / .5)
        if w == 'gold':                              # it steps off, melts from the head down, runs over the grass to him and climbs into his hand
            a = min(1, k2 * 2.4); b = max(0, (k2 - .3) / .7); top = min(y for _, y in Q)
            if a < 1: [out.__setitem__((round(X(x * (1 + .5 * a))), round(Y + y * (1 - a * .85))), v if a < .3 or v == 'k' else 'W' if y < top * .6 else 's' if y < top * .3 else 'o') for (x, y), v in Q.items()]
            if a > .2:                               # the run: from the pool to his feet, then up
                P0 = (X(0), Y - 1); P1 = ((X(0) + hx) / 2, Y); P2 = (hx - 2 * side, Y - 1); P3 = (hx, hy); W = curve([P0, P1, P2, P3]); N = len(W); s0, s1 = int(max(0, b * 1.15 - .35) * N), int(min(1, b * 1.25 + .1) * N)
                for i in range(s0, min(N, s1)): x, y = W[i]; r = 2.6 * math.sin(math.pi * min(1, max(.12, (i - s0 + 2) / max(1, s1 - s0)))) ** .5; [out.__setitem__((round(x), round(y + z / 2)), 'W' if z < 0 and i > s1 - 9 else 's' if z < r else 'o') for z in range(-round(r * 2), round(r * 1.4) + 1)]
            out = ink(out)
        elif w == 'mirror':                          # it stands there in pieces, air between them; then they fly to his hand one after another
            if k2 <= 0: out = {(round(X(x)), round(Y + y)): v for (x, y), v in Q.items()}
            for j, i in enumerate(order if k2 > 0 else ()):
                q = max(0, min(1, (k2 * 1.6 - j / len(order) * .6))); q = q * q * (3 - 2 * q); G_ = g[i]; cx, cy = sum(x for x, _ in G_) / len(G_), sum(y for _, y in G_) / len(G_); gapx, gapy = cx * .1 * min(1, k2 * 5), (cy + 7) * .1 * min(1, k2 * 5); dx, dy = lerp(X(gapx), hx - cx, q), lerp(Y + gapy, hy - cy, q) - 10 * math.sin(math.pi * q)
                if q < .97: out.update(ink({(round(x + dx), round(y + dy)): Q[x, y] if not 0 < q < .1 else 'W' for x, y in G_ if Q[x, y] != 'k'}))
        else:                                        # only its outline walks off, hollow; the black fills it; then all of it is pulled to his hand in points
            hollow = max(0, 1 - k * 5)
            for (x, y), v in Q.items():
                if hollow > 0 and (x, y) in raw and raw[x, y] != 'k' and soft(x, y, 3) < hollow * 1.4: continue
                x_, y_ = X(x), Y + y; d = math.hypot(x_ - hx, y_ - hy); u = max(0, min(1, k2 * 1.9 - d / 60 + .1 - .45 * soft(y * 2.4, 1, 8))); u = u ** 1.6; out[round(lerp(x_, hx, u)), round(lerp(y_, hy, u))] = v if u < .5 or v != 'k' else 'n'
        sc.put(Cell(out, True), me.x, me.y + 1, shadow=False, z=2)
    c.each.append(double)
    for i in range(n):
        h = me.hand(); to[:] = [me.x + me.f * h[0], h[1]]; yield from me.play(Key(P(sink=1, lean=-.12 * min(1, i / 6), near=(13, -13), hang=G(-10)), 1, -.4, 'line', ang=-40)); f.stunned = 6
        if i == n - 5: m.know = ([q for q in m.know if q != f.kind] + [f.kind])[-m.level:]; m.now = SHAPES[f.kind]; m.big = .3; m.to(f.kind, 6, 1.0); m.hide = False
    keys.let('light'); f.way = way
SHAPES = shard.SHAPES
_px = shard.Metal.px
def px(s, at, ang, f=1): HOT[0] = s.c.me.smearing or s.hot > 0; FAN[0] = s.name in ('tripod', 'fan', 'crown'); LEARNT[0] = s.name if s.name in shard.CAST_ else None; o = _px(s, at, ang, f); HOT[0] = FAN[0] = False; LEARNT[0] = None; return o
_small = shard.small
def small(m, n, at, ang, k):
    was = LEARNT[0], FAN[0]; LEARNT[0], FAN[0] = n if n in shard.CAST_ else None, n == 'tripod'; o = _small(m, n, at, ang, k); LEARNT[0], FAN[0] = was; return o
_shed, _spray = shard.Metal.shed, shard.Metal.spray
def shed(s, x, y, up, vx, vy, vu, n=1, z=2):         # gold drips all the time; glass and iron lose nothing unless they strike
    if NOW[0] == 'gold' or vx or vy or vu: _shed(s, x, y, up, vx, vy, vu, n, z)
def spray(s, x, y, up, way, n, power=2.4, wide=80): _spray(s, x, y, up, way, n if NOW[0] == 'gold' else max(1, round(n * .55)), power, wide)
_studs = shard.EXTRA['ogre']
def studs(m, at, ang, L, f):                         # the club's spikes sit on its head at every size it is held
    k = L / (28 * SL[m.level - 1])
    if k > .95: return _studs(m, at, ang, L, f)
    w = SW[m.level - 1] * k ** .8; out = {}
    for r, z in ((.66, -7), (.88, -6.6), (.72, 6.2), (1.0, 0)):
        for j in range(-2, 3): q = shard.on(at, ang, L * r + (j if not z else 0), z * w * .9 + (j if z > 0 else -j if z < 0 else 0)); out[round(q[0]), round(q[1])] = shard.oil('W' if j > 1 else 'l' if j > 0 else 'g', r * 40, m.level)
    return ink(out)
REST_ = dict(caster=-50, glass=-24, lode=-50)     # how high he carries it: the splinters lie forward
_go = shard.Cast.go
def go(s, dx, dy=0, run=False, hold=None, ang=None, **k): return _go(s, dx, dy, run, hold, (-10 if run else -20) if ang is None and s.kind == 'glass' else ang, **k)
shard.Cast.go = go
_scrap = shard.Mob.scrap
def scrap(s, way=1):                                 # a big one that breaks falls away from him and behind him, never into his lap
    n = len(s.c.pieces); _scrap(s, way)
    if not s.big: return
    me = s.c.me; a = 1 if s.x > me.x else -1
    for i, p in enumerate(s.c.pieces[n:]): p.vx = a * (1.9 + .55 * (i % 5)); p.vy = -.55 + .1 * (i % 3); p.y = min(p.y, me.y) - 4; p.rest = 12; p.z = -1; p.bounce = 0
shard.Mob.scrap = scrap
def wear(kind):                                      # from here on the scenes of shard.py are played by this one, in its metal
    NOW[0] = OF[kind]; shard.WHO = kind; shard.STANCE['right'] = (shard.STANCE['right'][0], REST_[kind])
    for n in ('oil', 'oiled', 'cast', 'Mote', 'splash', 'scar', 'older', 'learn', 'small', 'shell'): setattr(shard, n, globals()[n])
    shard.tongue = tongue_; shard.EXTRA['ogre'] = studs; shard.Metal.draw = draw; shard.Metal.px = px; shard.Metal.shed = shed; shard.Metal.spray = spray
