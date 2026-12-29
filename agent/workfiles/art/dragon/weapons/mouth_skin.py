"""mouth_skin: chapter mouth, the melt behind the wyvern's teeth (12-29): light in the slit of his shut jaws, melt that stands in the open ones, a run at the corner, and seams of it between the scales of throat and breast. his own hide stays between the seams, by day black, by night white
letters are blue by hand: what is drawn into him is not turned (arena.Blue). ABCD in px is his bare hide before it is dressed, all else there is cloak, hair, claw"""
from magma_melt import *
from red import crv
def inner(px, c): return c in px and all((c[0] + a, c[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
NIGHT = dict(W='y', y='b', b='p')                   # in a white face the melt is darker than he, or it is gone
DARK = 'kmw'
def mouth(px, q, p):
    tone = (lambda v: NIGHT.get(v, v)) if q.me.coat == 'white' else (lambda v: v); me, L, t = q.me, q.lv, q.me.c.t; full, heat = me.full, me.heat
    if q.back or full < .1: return
    c, m = me.posed.spot('corner'), me.posed.spot('maw'); y = round(m[1])
    if q.side: x0, x1 = round(c[0]) - 1, round(m[0])
    else: mid = round(m[0]); w = L + 1; x0, x1 = mid - w, mid + w
    if not q.grin:                                  # shut: the slit alone, in uneven bits between the teeth
        row = max((y - 1, y, y + 1) if not q.side else (y - 2, y - 1), key=lambda b: sum(px.get((x, b), ' ') in DARK for x in range(x0, x1 + 1)))
        for x in range(x0, x1 + 1):
            n = noise2(x - x0, 3, L) + .35 * math.sin(t * .13 + x * .9) + .5 * heat
            if px.get((x, row), ' ') in DARK and inner(px, (x, row)) and n > .22: px[x, row] = tone('b' if full < .5 or n < .5 else 'W' if n > 1.05 else 'y')
    else:
        hole = {(x, b) for x in range(x0 - 2, x1 + 3) for b in range(y - 3, y + 4) if px.get((x, b), ' ') in DARK}      # its dark rim stays
        for x, b in sorted(hole):
            if x0 - 1 <= x <= x1 + 1 and y - (2 if q.side else 1) <= b < y + 2 + (L > 1) and sum((x + i, b + j) in hole for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) >= 3 and inner(px, (x, b)): px[x, b] = tone('b' if noise2(x, b + t // 4, 2) < .22 or full < .4 else 'W' if b <= y and noise2(x, b - t // 3, 5) > .45 else 'y')
    if L > 1:                                       # it runs down from the corners
        for s in ((x0,) if q.side else (x0, x1)):
            for i in range(1, L + 1): (s, y + i) in px and px.__setitem__((s, y + i), tone('y' if (i - t // 4) % 4 else 'b'))
def seams(px, S, t, L, heat):
    """S {(x, y): (along, across, edge 0 .. 1)}: scales, no two alike; what is between them pulses upward, toward the mouth"""
    for c, (u, v, d) in S.items():
        a, b = u / 4.4, v / 5.; ia, ib = math.floor(a), math.floor(b); E = []
        for i in (-1, 0, 1):
            for j in (-1, 0, 1): m, n = ia + i, ib + j; E.append(math.hypot(m + .5 + .8 * (noise2(m, n, 3) - .5) + .5 * (n % 2) - a, (n + .5 + .7 * (noise2(m, n, 8) - .5) - b) * .9))
        E.sort(); gap = E[1] - E[0]; beat = .5 + .5 * math.sin(u * .28 + t * (.13 + .2 * heat)); wide = .10 + .13 * beat + .1 * heat - .10 * d
        if gap < wide: px[c] = ('W' if gap < wide * .35 and heat > .5 else 'y') if beat + .8 * heat > .3 and d < .8 else 'b'
        elif gap < wide + .1: px[c] = 'p' if beat < .5 else 'n'
def throat(px, q, p):                               # from under the jaw down the neck to the breast: 1 a patch, 2 half of it, 3 throat and breast
    me, L, t = q.me, q.lv, q.me.c.t; S = {}
    if q.back or me.full < .1: return
    if q.side:
        T = p.trunk[-1]; C = crv([*p.neck[::-1], (T[0] + 1.5, T[1] + 1, T[2]), (T[0] + 2., T[1] + 5, T[2] * .8)], 9); n = len(C); far = (.6, .84, 1.05)[L - 1]
        for c, v in px.items():
            if v not in 'ABCD': continue
            i, d = min(((i, math.hypot(c[0] - x, c[1] - y)) for i, (x, y, r) in enumerate(C)), key=lambda q: q[1]); u = i / n
            if d < C[i][2] + 2 and u < far: S[c] = c[1], c[0] + 40, max(0, u / far - .5)
    else:
        y0 = round(p.sh[1]) - 1; h, w = (12, 13, 18)[L - 1], (3.4, 5.4, 8.5)[L - 1]
        for c, v in px.items():
            u = (c[1] - y0) / h; b = w * (1 - .55 * max(0, u)) + 1.4 * (noise2(c[1] // 2, c[0] > 0, 4) - .5)
            if v in 'ABCD' and -.5 < u < 1 and abs(c[0]) < b: S[c] = c[1] - y0, c[0] + 40, min(1, max(0, 1 - (b - abs(c[0])) / 2))
    seams(px, S, t, L, me.heat * me.full)
