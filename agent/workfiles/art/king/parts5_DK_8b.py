# parts5_DK_8b.py: what DK_8b and DK_21b share: thin grey fingers with dark joints, grids by their lowest row, cells near an edge
from parts3_DK_6 import *
from man5 import man, head, CAST
def line(a, b):                                       # the px of a 1 px line, a first
    n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1); return [(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)) for i in range(n + 1)]
def low(text, x0, y): g = text.split(); return rows(x0, y - len(g) + 1, text)
def finger(a, b, c):                                  # from the knuckle over the bent joint to a black nail
    o = {p: 'W' for p in line(a, b) + line(b, c)}; o[b] = 'y'; o[c] = 'k'; return o
def bones(back, fs, thumb=None, wrist=None, pull=(0, 0), low='W', bare=False):   # a hand alone: back rows (y, x0, x1), four fingers, a thumb, a wrist 2 px wide that is gone after a few px; low: y for a hand under another; bare: what it lies on shows between the fingers; pull: how far the arm trails while the tips hold
    px, py = pull; hx, hy = round(px / 2), round(py / 2); o = {}; w = {}
    b = {(x + hx, y + hy): 'y' if x == x1 or y == back[-1][0] and x % 2 else 'W' for y, x0, x1 in back for x in range(x0, x1 + 1)}
    if back:                                          # the bones of the back run on from the fingers
        r = wrist[0] if wrist else ((back[0][1] + back[0][2]) // 2, back[0][0])
        for f in fs: b.update({p: 'y' for p in line((f[0][0] + hx, f[0][1] + hy), (r[0] + hx, r[1] + hy))[1:3] if p in b})
    if wrist:
        q = line((wrist[0][0] + hx, wrist[0][1] + hy), (wrist[1][0] + px, wrist[1][1] + py))
        for i, (x, y) in enumerate(q): c = 'ybn'[min(2, i * 3 // len(q))]; w[x, y] = c; w.setdefault((x + 1, y), c)      # into the dark within a few px
    for f in ([thumb] if thumb else []) + list(fs):
        j = finger((f[0][0] + hx, f[0][1] + hy), *f[1:]); j = {p: low if c == 'W' else c for p, c in j.items()}; o = over(o, {} if bare else {p: 'k' for p in grow(j)}, j)      # each finger black beside the one before
    return over({p: 'k' for p in grow({**b, **w})}, w, o, b) if back else o
