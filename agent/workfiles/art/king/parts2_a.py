# parts2_a.py: what DK_a2, DK_b2, DK_g2 share: the player's own body in other cloth, a train of shadow along a line, level 1 taken over as it is
from parts_a import *
def own(fr, table, top=-10):                          # the player's trunk, arms and legs under his head, in other letters
    return {p: table.get(c, c) for p, c in fr.px.items() if p[1] >= top + fr.bob and fr.part.get(p) not in ('hair', 'face') and not (p[1] <= fr.head[3])}
def along(pts, u):                                    # a soft line through 4 points
    a, b, c, d = pts; v = 1 - u
    return tuple(v ** 3 * a[i] + 3 * v * v * u * b[i] + 3 * v * u * u * c[i] + u ** 3 * d[i] for i in (0, 1))
def train(pts, wide, t, turns, amp, ends):            # smooth cloth of shadow on the ground: wide(u) half its breadth, ends: (angle, length) of the few fingers it runs out in
    s = set(); k = 2 * math.pi; mid = []
    for i in range(61):
        u = i / 60; x, y = along(pts, u); x2, y2 = along(pts, min(1, u + .02)); x1, y1 = along(pts, max(0, u - .02)); m = math.hypot(x2 - x1, y2 - y1) or 1
        o = amp * u * math.sin(k * (t / N * turns - u * .9)); x += -(y2 - y1) / m * o; y += (x2 - x1) / m * o * .7; w = wide(u); mid.append((x, y))
        for a in range(-math.ceil(w), math.ceil(w) + 1):
            for b in range(-math.ceil(w), math.ceil(w) + 1):
                if (a / w) ** 2 + (b / (w * .55 + .3)) ** 2 <= 1: s.add((round(x + a), round(y + b)))
    (x, y), (x1, y1) = mid[-1], mid[-9]; a0 = math.atan2(y - y1, x - x1)
    for j, (a, n) in enumerate(ends):
        a = a0 + a; X, Y = x + math.cos(a + (a > a0) - (a < a0)) * wide(1) * .7, y + math.sin(a + (a > a0) - (a < a0)) * wide(1) * .45; n += .9 * math.sin(k * (t / N * turns) + j * 2.1)
        for i in range(int(n * 2)):
            v = i / (n * 2); X += math.cos(a) * .5; Y += math.sin(a) * .4; a += (a0 - a) * .06
            for dx in range(2 if v < .75 else 1):
                for dy in range(2 if v < .4 else 1): s.add((round(X + dx), round(Y + dy)))
    return s, mid
def shine(s, c='n'):                                  # a cold light along the upper left edge, broken where it bends
    return {p: c if ((p[0], p[1] - 1) not in s or (p[0] - 1, p[1]) not in s and (p[0] + 1, p[1]) in s) and (p[0], p[1] + 1) in s and (p[0] + 2 * p[1]) % 9 < 7 else 'k' for p in s}
