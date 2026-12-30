# parts4_L1.py: what L1, L2, L3 got in the third round: a stroke of thick wet paint along a line, seen as relief with a flat dry end
from parts3_L1 import *
LIGHT = (-.45, -.9)
def pasted(p, w, tone, n=260, lay=None):                       # {px: letter} of a band along p(s), w(s) wide; tone(s, v, d, l): v across, d px in from the nearer edge, l > 0 where that edge looks to the light; lay: the brush is held this way all along
    o = {}
    for i in range(n + 1):
        s = i / n; x, y = p(s); x1, y1 = p(min(1, s + .02)); x0, y0 = p(max(0, s - .02)); dx, dy = x1 - x0, y1 - y0; h = math.hypot(dx, dy) or 1; q = w(s); m = max(2, int(q * 3)); nx, ny = lay or (-dy / h, dx / h)
        for j in range(m + 1):
            v = j / m; a, b = x + nx * q * (v - .5), y + ny * q * (v - .5); c = (round(a), round(b)); e = (a - c[0]) ** 2 + (b - c[1]) ** 2; g = (nx * LIGHT[0] + ny * LIGHT[1]) * (1 if v > .5 else -1)
            if c not in o or s - o[c][1] > .14 or e < o[c][0]: o[c] = (e, s, v, (.5 - abs(v - .5)) * q, g)
    r = {c: (tone(s, v, d, g), s) for c, (_, s, v, d, g) in o.items()}
    return {c: a for c, (a, _) in r.items() if a != '.'}, {c: s for c, (a, s) in r.items() if a != '.'}
def edged(px, at_, upto):                              # ink round the wet part of it, none round the dry end
    return {**{(x + a, y + b): 'k' for (x, y) in px if at_[x, y] <= upto for a, b in N4 if (x + a, y + b) not in px}, **px}
def span_(p, n=60): return sum(math.dist(p(i / n), p((i + 1) / n)) for i in range(n))
