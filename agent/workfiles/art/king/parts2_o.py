# parts2_o.py: what the sets DK_o, DK_s, DK_u share: the player's head and feet under a new cape, cloth in rows, crowns lit from the upper left
from parts_a import *
def grid(text, x0, low):                              # a drawing by its lowest row
    g = text.split(); return rows(x0, low - len(g) + 1, text)
def lit(px, tones='Wsou'):                            # '*' cells of a crown lit from the upper left: light edge, body, shade, dark foot
    o = dict(px); w, s, m, u = tones; free = lambda p: px.get(p, 'k') == 'k'
    for (x, y), c in px.items():
        if c != '*': continue
        a, b, t = free((x - 1, y)), free((x + 1, y)), free((x, y - 1))
        o[x, y] = w if a and (t or y % 2 == 0) and x < 3 or t and x < 0 else s if a or t else u if b and x > -2 else s if x < 0 else m if (x > 2 or free((x, y + 1))) else s
    return o
def turn(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def head(fr, brow=-16):                               # his own hair and face under the crown's rim
    return {p: c for p, c in headpx(fr).items() if p[1] >= brow + fr.bob}
def feet(fr, top=-2): return {p: c for p, c in fr.px.items() if p[1] >= top and (fr.part[p] in ('leg', 'ink', 'tunic')) and p[1] > fr.head[3]}
def hang(fr, t, amp=1.4, idle=.7, lag=.22, turns=1):  # how far cloth hangs to a side at depth v 0..1
    if fr.act == 'walk': return lambda v: amp * v * math.sin(2 * math.pi * (t / 6 - lag * 1.6 * v))
    return lambda v: amp * idle * v * math.sin(2 * math.pi * (turns * t / N - lag * 2 * v))
def cloth(keys, tone, sw=lambda v: 0, bob=0):         # keys (y, left, right): rows between; tone(u, v, x, y) -> letter; the upper half goes with the bob
    ks = [(y + (bob if y <= -7 else 0), l, r) for y, l, r in keys]; y0, y1 = ks[0][0], ks[-1][0]; px = {}
    for y in range(y0, y1 + 1):
        v = (y - y0) / max(1, y1 - y0); l = round(curve([(a, b) for a, b, _ in ks], y) + sw(v)); r = round(curve([(a, b) for a, _, b in ks], y) + sw(v))
        for x in range(l, r + 1):
            c = tone((x - l + .5) / (r - l + 1), v, x, y)
            if c: px[x, y] = c
    return px
def folds(spec):                                      # spec [(u at the top, u at the hem, letter)]: each fold begins there
    def f(u, v, x, y):
        c = spec[0][2]
        for a, b, q in spec:
            if u >= a + (b - a) * v: c = q
        return c
    return f
def hemmed(px, letters, n=1, up=0):                   # the lowest n cells of every column but the ink: a border that follows the cloth
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    o = dict(px)
    for x, y in low.items():
        for j in range(n):
            p = (x, y - up - j)
            if p in o and (x - 1, p[1]) in px and (x + 1, p[1]) in px: o[p] = letters[(x + j) % len(letters)]
    return o
def over(*ds):
    o = {}
    for d in ds: o.update(d)
    return o
def done(q):
    for n in ('behind', 'glow', 'ground'): setattr(q, n, clip(getattr(q, n)))
    return seal(q)
def prints(fr, t, shape, life=5, every=((0, -3), (3, 2))):   # marks where a foot stood, they stay on the grass: shape(age 0..1) -> grid text
    if fr.act != 'walk': return {}
    vx, vy = SPEED[fr.dir]; o = {}
    for n, side in every:
        for lap in (0, 6):
            a = (t - n) % 6 + lap
            if a and a <= life:
                x, y = (side, 0) if fr.dir in ('down', 'up') else (0, -1 if side < 0 else 1)
                o.update(rows(round(x - 1 - vx * a), round(y - vy * a), shape(a / life)))
    return clip(o)
