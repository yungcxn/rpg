# parts5_DK_6b.py: what DK_6b and DK_18b share: the cast man, thin limbs with too many joints, things that come out of the ground, slow then sudden
from parts3_DK_17 import *
from man5 import man, head
def line(pts):                                        # px of a broken line, in order, no px twice
    o = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, round(max(abs(x1 - x0), abs(y1 - y0))))
        for i in range(n + 1):
            p = (round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n))
            if p not in o[-1:]: o.append(p)
    return o
def finger(pts, c='y', joint='b', nail='n'):          # 1 px thick, darker where it bends, a black nail
    px = {p: c for p in line(pts)}
    for x, y in pts[1:-1]: px[round(x), round(y)] = joint
    px[round(pts[-1][0]), round(pts[-1][1])] = nail
    return px
def limb(pts, light, dark, w=2):                      # w px thick: the lit side to the upper left
    o = {}
    for i, (x, y) in enumerate(line(pts)):
        for k in range(w): o.setdefault((x + k, y), light if k < (w + 1) // 2 else dark)
    return o
def many(fs): return over(*(ringed(f) for f in fs))   # fingers one over the other, each with its own ink
def at_keys(keys, y):                                 # keys (y, a, b, c..): the row's values
    return [curve([(k[0], k[i]) for k in keys], y) for i in range(1, len(keys[0]))]
def lerp(a, b, u): return a + (b - a) * u
def lines(px, f): return {(x, y + round(f(x, y))): c for (x, y), c in px.items()}
