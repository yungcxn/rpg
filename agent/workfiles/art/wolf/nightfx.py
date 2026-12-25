"""nightfx.py: what the night leaves on the grass, out of the picked clips' own drawing (night.py Dark, fang, burst_, wisp, spark4), as clawfx.py's sheet:
nightfx_<level>.png, .txt; tight.py nightfx_1 nightfx_2 nightfx_3 after it. blot<s> and its torn rim<s>: picture i is the blot i + 2 px round, drawn all rims
first, then all blots, so they run together. fang<a>: a claw out of the edge that leans a step further in, _low a shorter one in front. slash, slash_up,
slash_down: torn past who is struck. wisp<k>, rag<k>: a flake. star: one that let go"""
from game import *
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))      # another night.py lies further on the path
import clawfx
from night import sky, rimmed, fang, burst_, wisp, spark4, lerp
LEAN = (10, 24, 38, 52)                              # px from its foot to the middle it closes on
def dull(px, l): return {q: {'W': 'n', 'y': 'n', 'i': 'p', 'b': 'n'}.get(v, v) if l > 1 else {'i': 'p'}.get(v, v) for q, v in px.items()}      # no star in it: the game sets them, they stand still
def blot(r, l, se):
    ins = {(x, y) for x in range(-round(r * 1.3) - 2, round(r * 1.3) + 3) for y in range(-round(r * .65) - 2, round(r * .65) + 3) if math.hypot(x, y * 2.1) / r + (soft(x, y, se) - .5) * .5 < 1}
    px = dull({q: sky(q[0], q[1], 0, l) for q in ins}, l) if l < 3 else {q: 'k' if soft(q[0] * .3, q[1] * .7, 8) > .74 else 'n' for q in ins}
    return px, {q: v for q, v in rimmed(ins, l, 0, se, tear=.3).items() if v != 'k'}
def film(fn, n):                                     # the first thing fn puts on a stage, picture by picture
    c, shot = clawfx.tape(); c.bit = lambda *a, **k: None; c.me = None; c.dead_ = []; fn(c); c.each[:] = c.each[:1]; out = []
    for t in range(n): c.t = t; out.append(shot(t))
    while out and not out[-1]: out.pop()
    return out
def still(P):                                        # a flake flies by code: its picture stays on its point
    o = []
    for px in P: a = round(sum(x for x, _ in px) / len(px)); b = round(sum(y for _, y in px) / len(px)); o.append(({(x - a, y - b): v for (x, y), v in px.items()}, 2))
    return o
def rows(l):
    for s, se in ((0, 11), (1, 47)):
        P = [blot(r, l, se) for r in range(2, 25)]; yield f'blot{s}', 'right', [(p, 2) for p, _ in P]; yield f'rim{s}', 'right', [(q, 2) for _, q in P]
    H = (19, 28, 40)[l - 1]
    for a, w in enumerate(LEAN):
        for low, m in (('', 1), ('_low', .74)):
            F = []
            for k in range(22):
                up = 1 - (1 - min(1, (k + 1) / 5)) ** 3; shut = max(0, min(1, (k - 8) / 3)) ** 2; end = max(0, (k - 14) / 8); g = H * m * up * (1 - end); out = -.22 * w * (1 - shut); tx = lerp(out, w * .8, shut); ty = lerp(g, g * .42, shut)
                if g < 3: continue
                F.append((dull(fang(out * 1.3 * (1 - shut) + w * .1 * shut, 0, g * (.62 + .5 * shut), tx, ty, (1.9, 2.5, 3.3)[l - 1] * (1 - end * .5), l, 0, 0, 0, -1), 1) if l == 1 else fang(out * 1.3 * (1 - shut) + w * .1 * shut, 0, g * (.62 + .5 * shut), tx, ty, (1.9, 2.5, 3.3)[l - 1] * (1 - end * .5), l, 0, 0, 0, -1), 2))
            yield f'fang{a}{low}', 'right', F
    for n, ang in (('slash', 24), ('slash_down', 78), ('slash_up', -70)): random.seed(5); yield n, 'right', [(p, 2) for p in film(lambda c: burst_(c, 0, 7, 14, l, 1, 1, ang), 5)]
    for big, n in ((0, 'wisp'), (1, 'rag')):
        for s in range(4): random.seed(40 + s); yield f'{n}{s}', 'right', still(film(lambda c: wisp(c, 0, 0, 20, l, 0, .3, 20, big=big), 20))
    yield 'star', 'right', still(film(lambda c: spark4(c, 0, 0, 20, 0, 0, 18, big=2), 18))
if __name__ == '__main__': [clawfx.sheet(l, rows, 'nightfx') for l in (1, 2, 3)]
