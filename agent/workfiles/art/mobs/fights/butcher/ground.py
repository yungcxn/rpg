# ground.py: the butcher's end for the game's sheet, from the side: the seam gives, he comes apart, the skull stays
import math
from show import Cell, ink, rot, ground_
import draw
SIDE = 1; HEAD = -29; MID = -17
def line(v): return -SIDE + (1 if v % 4 < 2 else 0) + round((-v - 16) * .12) * SIDE
def ease(t): return t * t * (3 - 2 * t)
def lump(px):                                   # the biggest piece that hangs together
    left, best = set(px), set()
    while left:
        now, todo = set(), [left.pop()]
        while todo:
            q = todo.pop(); now.add(q); hit = [n for n in ((q[0] + 1, q[1]), (q[0] - 1, q[1]), (q[0], q[1] + 1), (q[0], q[1] - 1)) if n in left]
            left.difference_update(hit); todo += hit
        best = max(best, now, key=len)
    return {q: v for q, v in px.items() if q in best}
BODY = draw.load()['walk1_r'].px
def tear(k):                                    # stitch by stitch from the belly to the brow
    g = ease(k); top, low = min(v for _, v in BODY), max(v for _, v in BODY); a, b = MID + (top - MID) * g, MID + (low - MID) * min(1, g * 1.6); px = dict(BODY)
    for v in range(round(a), round(b) + 1):
        w = 1 + round(2.4 * max(0, 1 - abs(v - (a + b) / 2) / max(1, (b - a) / 2)) * g); l = line(v)
        for u in range(-w, w + 1):
            if (l + u, v) in px: px[l + u, v] = 'W' if abs(u) == w and v % 4 == 0 else 'r' if abs(u) == w else 'k' if g > .5 and abs(u) < w - 1 else 'w'
    return Cell(px)
def halves():
    L, R = {}, {}; bone = {(u, v) for u in range(-12, 11) for v in range(-60, HEAD)}
    for (u, v), w in BODY.items():
        if v < HEAD and (u, v) in bone: continue
        (L if u < line(v) else R)[u, v] = w
    L, R = lump(L), lump(R)
    for h, w in ((L, -1), (R, 1)):
        for u, v in [p for p in h if (p[0] - w, p[1]) not in h and (p[0] - w, p[1]) in BODY]:
            h[u, v] = 'r'
            for j in (1, 2):
                if h.get((u + w * j, v), 'k') != 'k': h[u + w * j, v] = 'W' if v % 4 == 0 and -26 < v < -8 else 'i' if j == 1 else 'r'
    return Cell(ink(L)), Cell(ink(R))
def apart(k):                                   # k 0 to 1: they stand, lean away from each other, lie
    px = {}
    for h, w in zip(halves(), (-1, 1)):
        q = ground_(rot(h, w * 84 * k)).px if k else h.px; dx = round(w * (3 + 5 * k)); dy = 2 if w > 0 else 0
        for (x, y), v in q.items(): px[x + dx, y + dy] = v
    return Cell(px)
def skull():
    p = draw.P(); draw.horns(p, 0, 0, ((3, -9), (-3, -11), (-7, -17)), ((8, -9), (14, -12), (15, -18))); p.art(draw.SKULL, 0, -11)
    return {(u - 6, v): w for (u, v), w in ink(p.px).items()}
def all_():
    F = {'fx_hook': draw.load()['fx_hook'], 'fx_tear1': tear(.45), 'fx_tear2': tear(1), 'fx_apart': apart(0), 'fx_falls1': apart(.3), 'fx_falls2': apart(.68), 'fx_halves': apart(1)}
    S = skull(); F['fx_skull'] = Cell(S); F['fx_skull_dark'] = Cell({p: 'k' if w == 'r' else w for p, w in S.items()}); return F
