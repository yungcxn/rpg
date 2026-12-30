# parts3_DK_17.py: what DK_17, DK_18, DK_19 share: masks shaded from the upper left, iron gloves with fingers that move, tubes of cloth
from parts3_DK_6 import *
def mask(text, low=0, mid=None):                      # a grid of '#' (to be shaded), 'k' seams and set letters, its lowest row at low, its middle column at 0
    g = text.split(); w = max(map(len, g)); return rows(-(w // 2) if mid is None else -mid, low - len(g) + 1, text)
def solidtone(px, tones, bias=0.):                    # '#' cells: how far a px lies between the upper left and the lower right edge gives its tone
    o = {}; free = lambda p: px.get(p, 'k') == 'k'
    for (x, y), c in px.items():
        if c != '#': o[x, y] = c; continue
        a = b = 0
        while not free((x - a - 1, y - a - 1)): a += 1
        while not free((x + b + 1, y + b + 1)): b += 1
        o[x, y] = pick_(tones, (a + .5) / (a + b + 1) + bias)
    return o
def pick_(s, u): return s[min(len(s) - 1, max(0, int(u * len(s))))]
def flipm(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def tube(pts, w, tones, crease=0, seam='k', n=60, off=0.):       # cloth along a line through pts, w(s) wide; tones across it from the lit side; a crease every so many px
    best = {}
    P = [(curve([(i / (len(pts) - 1), p[0]) for i, p in enumerate(pts)], k / n), curve([(i / (len(pts) - 1), p[1]) for i, p in enumerate(pts)], k / n)) for k in range(n + 1)]
    run = 0.
    for k in range(n + 1):
        x, y = P[k]; a, b = P[max(0, k - 1)], P[min(n, k + 1)]; dx, dy = b[0] - a[0], b[1] - a[1]; L = math.hypot(dx, dy) or 1; nx, ny = -dy / L, dx / L
        if nx + ny > 0: nx, ny = -nx, -ny
        run += math.hypot(x - P[max(0, k - 1)][0], y - P[max(0, k - 1)][1]); ww = w(k / n)
        for j in range(int(ww * 4) + 1):
            v = j / (ww * 4); qx, qy = x + nx * ww * (.5 - v), y + ny * ww * (.5 - v); p = (round(qx), round(qy)); d = math.hypot(qx - p[0], qy - p[1])
            if p not in best or d < best[p][0]: best[p] = (d, pick_(tones, v), crease and (run + off + v * 2.4) % crease < 1 and v > .3)
    return {p: seam if cr else c for p, (_, c, cr) in best.items()}
