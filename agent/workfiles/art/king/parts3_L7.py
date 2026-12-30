# parts3_L7.py: what the sets L7, L8, L9 share: cloth between four corners, soft moves between key places, clusters that live and lie, the crown in its place
from parts3_L1 import *
def lerp(a, b, k): return a + (b - a) * k
def mid(p, q, k): return tuple(lerp(a, b, k) for a, b in zip(p, q))
def patch(A, B, C, D, tone, sag=(0, 0), fine=2.6):     # cloth between the corners A B C D (round): u from A to B, v from A to D; sag: how far its middle hangs out; tone(u, v)
    n = int(max(math.dist(A, B), math.dist(D, C), 1) * fine) + 2; m = int(max(math.dist(A, D), math.dist(B, C), 1) * fine) + 2; o = {}
    for i in range(n + 1):
        for j in range(m + 1):
            u, v = i / n, j / m; h = 16 * u * (1 - u) * v * (1 - v)
            x = (A[0] * (1 - u) + B[0] * u) * (1 - v) + (D[0] * (1 - u) + C[0] * u) * v + sag[0] * h; y = (A[1] * (1 - u) + B[1] * u) * (1 - v) + (D[1] * (1 - u) + C[1] * u) * v + sag[1] * h
            c = (round(x), round(y)); e = (x - c[0]) ** 2 + (y - c[1]) ** 2
            if c not in o or e < o[c][0]: o[c] = (e, u, v)
    r = {c: tone(u, v) for c, (_, u, v) in o.items()}; return {c: q for c, q in r.items() if q != '.'}
def edgeof(px, n=1):                                   # the outer n rows of px of a shape
    o = set(); left = set(px)
    for _ in range(n): e = {p for p in left if any((p[0] + a, p[1] + b) not in left for a, b in N4)}; o |= e; left -= e
    return o
def keyed(t, keys):                                    # (t, value) keys round the loop of 24, eased between
    ks = [(a, v) for a, v in keys]; ks = [(ks[-1][0] - N, ks[-1][1])] + ks + [(ks[0][0] + N, ks[0][1])]
    for (a, v), (b, w) in zip(ks, ks[1:]):
        if a <= t <= b: return lerp(v, w, ease((t - a) / max(1, b - a)))
def life(t, born, long): a = (t - born) % N; return a if a < long else None
def hand(px, lv, fr, t, a, b, at0=13): return glint(px, t, a, at0)
