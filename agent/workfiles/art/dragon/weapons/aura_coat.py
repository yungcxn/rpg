"""aura_coat: what a dusted foe wears: pale powder on his edges and tops, his own colours seen through it; 1 his legs, 2 to half, 3 all of him.
the count blows off him as so many torn pennants, one over the other with a gap; he draws a thin broken line behind him"""
from aura_feet import *
def pennant(x, y, way, long_, t, seed, lv=1):
    """one torn rag of powder, off x y to the side way: two px at its root, one at its end, a gap in it"""
    px = {}; t = t + seed * 5
    for i in range(long_):
        k = i / long_; b = fl(y + 1.4 * k * math.sin(t * .2 - i * .75 + seed) - 1.5 * k); a = fl(x + way * i)
        if i > 3 and noise2((i - t // 2) // 3, seed, 5) < .06 + .34 * k: continue
        px[a, b] = 's' if k < .8 else 'u'
        if k < .8: px[a, b + 1] = 'u'
        if k < .4: px[a, b + 2] = 'w'
    return px
def coat(foe, n, lv=1):
    count = n if callable(n) else lambda f: n; old = foe.cell; high = -min(y for _, y in old().px); foe.line_ = []; foe.wore = float(count(foe))
    def cell():
        c = old(); a = foe.c.t - getattr(foe, 'singed', -99)
        if a < 80:                                  # the coat has burnt off him: soot, red at its edge at first; it wears off in crumbs
            px = dict(c.px)
            for (x, y), v in c.px.items():
                m = noise2(x // 2, y // 2, 21)
                if v not in 'kW' and m > .22 + a / 110: px[x, y] = 'b' if a < 26 and m < .4 + a / 110 else 'w' if m < .8 else 'k'
            c = Cell(px, c.glow)
        foe.wore += (count(foe) - foe.wore) * .3; k = foe.wore
        if k < .1: return c
        cut_ = high * (.3 * k if k <= 1 else .3 + .34 * (k - 1) if k <= 2 else .64 + .6 * (k - 2)); px = dict(c.px)
        for (x, y), v in c.px.items():
            edge = cut_ + 2.6 * (noise2(x // 3, 2, 3) - .5) + y
            if edge < 0 or v == 'k': continue
            up = c.px.get((x, y - 1)); lies = up in (None, 'k'); m = float(vn(x / 2.6 + 40, y / 1.9 + 20, 3))
            if lies or edge < 1 and k < 2.9: px[x, y] = 's'            # it lies on every edge that looks up; where it ends a hard pale line
            elif m > (.6, .47, .3)[min(2, max(0, math.ceil(k) - 1))]: px[x, y] = 's' if m > .8 else 'w' if m < .42 else 'u'
        return Cell(px, c.glow)
    foe.cell = cell; foe.trailed = (foe.x, foe.y, 0)
    def off(sc, t):
        k = round(count(foe))
        if foe.hidden: foe.line_ = []; return
        if t - getattr(foe, 'singed', -99) < 56 and t % 6 == 0: foe.c.puff(foe.x, foe.y, foe.high + foe.lift + 4, 2.6, 'nbbk', 18, vu=.7)
        x, y, i = foe.trailed; lee = -foe.f
        if k and math.hypot(foe.x - x, foe.y - y) >= 3 and foe.lift < 1: foe.trailed = (foe.x, foe.y, i + 1); foe.line_.append((foe.x + lee * 4, foe.y + 1.2 * math.sin(i * .7), i, t))
        foe.line_ = [q for q in foe.line_ if t - q[3] < 80 and noise2(q[2], 9, 5) > (t - q[3] - 45) / 35 and t < START.get('n', 9999) - 12 + q[2] % 9]; g = {}
        for a, b, i, _ in foe.line_:
            if noise2(i, 3, 2) > .2: X, Y = fl(a), fl(b); g.update({(X, Y): 's', (X + 1, Y): 's' if i % 3 else 'u', (X + 1, Y + 1): 'u'})
        sc.flat(Cell(g, True), 0, 0)
        for j in range(k): h = (4, max(11, high * .5), max(18, high * 1.02))[j]; view(sc, pennant(foe.x + lee * (foe.w * .72 + (1, 0, -3)[j]), foe.y - foe.lift - h, lee, (13, 16, 18)[j] + 2 * foe.big, t, j * 2, lv), foe.y, .1)
    foe.c.each.append(off)
