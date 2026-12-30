# parts3_L16.py: what L16, L17, L18 share: arrows, folds of cloth by a string of tones, flying and lying things
from parts3_L11 import *
def deg(a): a = math.radians(a); return cos(a), -sin(a)
def folds(pat, slant=0., foot=None):                  # tones across the cloth, leaning with the depth; foot: the letters of the last rows of the hem are laid by hem()
    return lambda u, q, x, y: pick(pat, max(0, min(.999, u + slant * (q - .5) * (1 if u > .5 else -1))))
def border(px, letters, skip=()):                     # the lowest px of every column, from the hem up: letters[0] is the hem
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    return px | {(x, y - n): c for x, y in low.items() if x not in skip for n, c in enumerate(letters) if (x, y - n) in px}
def arrow(x, y, a, long=11, fl='W', snapped=False, shaft='u', dark='o', head=False):   # stuck at x, y, its tail towards a (degrees, 90 is up); fl: the letter of its feathers
    x, y = round(x), round(y); dx, dy = deg(a); o = {}; n = max(abs(dx), abs(dy)); nx, ny = (0, 1) if abs(dx) >= abs(dy) * .9 else (1, 0); m = max(1, round(long * n)); lo = {'W': 'y', 'r': 'w', 's': 'u'}[fl]
    p = lambda i: (round(x + dx / n * i), round(y + dy / n * i))
    for i in range(m + 1): o[p(i)] = shaft if i % 5 or snapped else dark
    if snapped: q = p(m); o[q[0], q[1]] = 's'; o[q[0] + nx * (1 if ny == 0 else 0), q[1] - (1 if ny else 0)] = 's'; return o
    for i in range(m - 4, m + 1):                     # two vanes, the hind end cut in
        px, py = p(i)
        for s in (-1, 1): o[px + nx * s, py + ny * s] = fl if s < 0 or (nx and dx < 0) else lo
        if i == m: o.pop((px, py), None)
        elif i == m - 2: o[px, py] = dark
    q = p(m); o.pop(q, None)
    if head: o[p(-1)] = 'y'; o[p(-2)] = 'W'
    return o
def inside(px): return {p: c for p, c in px.items() if -33 < p[0] < 32 and -45 < p[1] < 20}
def streamer(x, y, a, long, t, a_, b_, w=2., ph=0., turns=4, amp=1.2):   # a ribbon from a knot, a wave runs down it
    dx, dy = deg(a)
    f = lambda s: (x + dx * long * s - dy * amp * s * 1.4 * wave(t, turns, ph - s * .8), y + dy * long * s + dx * amp * s * 1.4 * wave(t, turns, ph - s * .8))
    return ribbon(f, lambda s: w, lambda s, v: a_ if v < .5 else b_, 30)
def left_behind(fr, age): x, y = drift(fr, age); return (-abs(x) if fr.dir in ('left', 'right') else x), y     # the way of a thing on the ground in a drawing to the right, which is turned over for the left
