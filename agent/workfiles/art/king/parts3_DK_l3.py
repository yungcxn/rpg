# parts3_DK_l3.py: what DK_l3 and DK_l4 share: a shadow laid on the grass, black that climbs, eased moves, hands with long fingers
from parts_k import *
ease = lambda k: k * k * (3 - 2 * k)
def hold(t, a, b, c, d):                                         # 0, up from a to b, held, down from c to d, eased
    t %= N; return 0 if t <= a or t >= d else ease((t - a) / (b - a)) if t < b else 1 if t <= c else ease((d - t) / (d - c))
def mix(P, Q, k): return [(a + (c - a) * k, b + (d - b) * k) for (a, b), (c, d) in zip(P, Q)]
def fan(px, x0, y0, n=11, dark='k', lit='n'):                    # pleats that run together towards the foot: black px of a shape recoloured
    o = dict(px)
    for (x, y), c in px.items():
        if c in 'kn' and all((x + a, y + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            a = math.atan2(y0 - y, x - x0) / math.pi * n * 2; o[x, y] = lit if a % 1 < .36 else dark
    return o
def laid(px, shear, sx, sy, at=(0, 0), edge='n'):                # an upright shape laid on the grass: flat black, a cold edge towards the light
    s = set()
    for y in range(-FEET + 1, 1):
        for x in range(-CX + 1, W - CX - 1):
            if (round((x + shear * y) / sx), round(y / sy)) in px: s.add((x + at[0], y + at[1]))
    return {p: edge if (p[0] - 1, p[1]) not in s and (p[0] + 1, p[1]) in s and (p[0] - 1, p[1] + 1) in s or (p[0], p[1] - 1) not in s and (p[0], p[1] + 1) in s and p[0] % 4 else 'k' for p in s}
def climb(px, top, t, turns=1, dark='k', keep='W'):              # shadow that climbs his cloth in a few broad tongues
    return {(x, y): dark if y > top + 2.2 * math.sin(x * .8 + 2 * math.pi * turns * t / N) and c not in keep else c for (x, y), c in px.items()}
def pool(rx, ry, t, cx=0, cy=0, turns=1):                        # the shadow under them, its edge crawls
    o = {}
    for x in range(-rx - 6, rx + 7):
        for y in range(-ry - 4, ry + 5):
            r = (abs(x / rx) ** 1.6 + abs(y / ry) ** 1.6) ** .625; a = math.atan2(y / ry, x / rx)
            if r < 1 + .12 * math.sin(a * 5 + 2 * math.pi * turns * t / N) + .05 * math.sin(a * 7 - 2 * math.pi * turns * t / N): o[x + cx, y + cy] = 'k'
    return {p: 'n' if (p[0], p[1] - 1) not in o and p[0] % 5 else c for p, c in o.items()}
def late(fr, t, n=2): return at(fr.act, fr.dir, (t - n) % N).bob if fr.act == 'walk' else 0
def turned(dress, fr, level, t):                                 # left is the right drawing turned over
    q = dress(at(fr.act, 'right', t), level, t); return Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)))
def closed(q):
    for n in ('behind', 'glow', 'ground'): setattr(q, n, inside(getattr(q, n)))
    return finish(q)
