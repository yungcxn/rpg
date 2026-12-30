# parts3_DK_14.py: what DK_14, DK_15, DK_16 share: stiff things that a man wears: edges between keyed rows, ropes, pegs, pennons, dust, a trunk under it
from parts3_DK_26 import *
from parts_a import grow
from parts3_DK_1 import tongues, fingers, clock, biggest, turnq, lit
def edges(keys, y):                                   # keys (y, left, right): the edge at a row
    if y <= keys[0][0]: return keys[0][1:]
    for (a, l, r), (b, m, s) in zip(keys, keys[1:]):
        if a <= y <= b: k = (y - a) / (b - a); return lerp(l, m, k), lerp(r, s, k)
    return keys[-1][1:]
def shell(keys, tone, push=lambda v: (0, 0), low=lambda u: 0):       # rows between the keyed edges; push(v) moves left and right edge; low(u): rows more or less at the hem; tone(u, v, x, y)
    a, b = math.ceil(keys[0][0]), math.floor(keys[-1][0]); o = {}
    for y in range(a, b + 5):
        v = min(1, (y - a) / max(1, b - a)); l, r = edges(keys, y); p, q = push(v); l, r = round(l + p), round(r + q)
        for x in range(l, r + 1):
            u = (x - l + .5) / (r - l + 1)
            if y <= b + low(u): c = tone(u, v, x, y); o |= {(x, y): c} if c else {}
    return o
def line(a, b):                                       # the px from a to b
    n = max(1, round(max(abs(b[0] - a[0]), abs(b[1] - a[1])))); return [(round(lerp(a[0], b[0], i / n)), round(lerp(a[1], b[1], i / n))) for i in range(n + 1)]
def rope(a, b, sag=0., tones='su'):                   # a cord with its sag, two tones by turns
    n = max(2, round(max(abs(b[0] - a[0]), abs(b[1] - a[1])))); o = {}
    for i in range(n + 1): k = i / n; o[round(lerp(a[0], b[0], k)), round(lerp(a[1], b[1], k) + sag * 4 * k * (1 - k))] = tones[(i // 2) % len(tones)]
    return o
def pennon(root, long, h, t, way, cols, wind=1., drop=0., turns=4, split=3):   # a long flag from a pole: way 1 right, -1 left; drop 0 flies, 1 hangs dead; cols: light, body, shade
    o = {}
    for i in range(long):
        k = i / max(1, long - 1); w = wind * k * 1.7 * math.sin(2 * math.pi * (turns * t / N) - i * .42); th = max(1, round(h * (1 - .45 * k)))
        for j in range(th):
            if i >= long - split and th > 1 and abs(j - (th - 1) / 2) < .6: continue
            x, y = root[0] + way * (i * (1 - drop) + drop * j * .9 * (1 - .5 * k)), root[1] + (j + w) * (1 - drop) + drop * i
            o[round(x), round(y)] = cols[0] if j == 0 else cols[2] if j == th - 1 and th > 1 or (i % 6 in (4, 5) and drop < .5) else cols[1]
    return o
DUST = ('.sW. sWsu .uu.', '..s.. .sWsu ssuuw .uw..', '.s..s. su..uw .u..w.', 's....u .u..w.')
def puff(x, y, age, way=1, pics=DUST): p = pics[min(len(pics) - 1, max(0, int(age * len(pics))))]; q = rows(0, 0, p); q = q if way > 0 else {(-a, b): c for (a, b), c in q.items()}; return move(q, round(x + way * 4 * (1 - (1 - age) ** 2)), round(y - 2 * age))
def trunk(fr, pat, belt=None, y0=-10, y1=-3, x0=-4):  # his body under it: 8 px wide in front, pat dark to light by column; belt (row, letters)
    b = fr.bob; r = fr.dir == 'right'; x0 = -3 if r else x0; w = 6 if r else 8; o = {(x, y): pick(pat, (x - x0 + .5) / w) for y in range(y0 + b, y1 + 1) for x in range(x0, x0 + w)}
    if belt: o |= {(x, belt[0] + b): belt[1][(x - x0) % len(belt[1])] for x in range(x0, x0 + w)}
    return rim(o)
def pool(y0, y1, w, grow_=1., x0=-.5):                # light that falls out of an opening on the grass: one joined patch, wider away from it, brighter near it, its end round
    o = {}
    for y in range(y0, y1 + 1):
        k = (y - y0) / max(1, y1 - y0); h = (w + (y - y0) * grow_) * (1 if k < .55 else .86 if k < .9 else .55)
        for x in range(math.ceil(x0 - h), math.floor(x0 + h) + 1): o[x, y] = 's' if k < .45 and abs(x - x0) < h - 1.5 else 'l'
    return o
