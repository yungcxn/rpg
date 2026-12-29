"""pour_skin: chapter pour, his own cloak runs (12-28): Skins, the wings of He Runs Out on the wyvern: 1 the hem melts, 2 the lower half, 3 all of it, black scales on the flow; it hangs in strands to the grass
a wing is led from pose to pose as drape_wing's were: to(n, how, near=(..), far=(..)) degrees and px, home(n) back under him; edge[far] = elbow, wrist, [three finger ends, where the skin ends at him]"""
import molten
from magma_look import *
from him import shroud, throw
MELT = {1: .84, 2: .5, 3: .06}                       # from where on down the cloak it is melt, 0 shoulder .. 1 hem
class Skins:
    def __init__(s, c, me): s.c, s.me, s.now_, s.k, s.edge, s.tips = c, me, {}, dict(near=0., far=0.), {}, {}
    def lead(s, which, pose): s.now_[which] = tuple(pose); s.k[which] = 1.
    def to(s, n, how='both', **ways):
        a = {w: s.now_.get(w) if s.k[w] > .01 else ways[w] for w in ways}; k0 = dict(s.k)
        for i in range(n):
            t = EASE[how]((i + 1) / n)
            for w, b in ways.items(): s.now_[w] = tuple(lerp(x, y, t) for x, y in zip(a[w], b)); s.k[w] = lerp(k0[w], 1., t)
            yield
    def home(s, n=8, how='both'):
        k0 = dict(s.k)
        for i in range(n): t = EASE[how]((i + 1) / n); s.k.update({w: v * (1 - t) for w, v in k0.items()}); yield
    def step(s):
        me = s.me
        if me.i % (13, 9, 5)[me.level - 1] == 0 and me.wet and s.tips and me.wingless < .5 and me.dir != 'up': q = random.choice(list(s.tips.values())); me.drip.add(me.x + me.f * q[0], me.y + 1, max(1, -q[1] + me.m['lift']), 1.1, 0, 0, 0, 1)
    def bend(s, r, m, me):
        side = me.dir in ('right', 'left')
        for a, w in ((r.far, 'far'), (r.near, 'near')):
            if side and s.k[w] > .01: v = s.now_[w]; throw(a, v[:4], v[4:], min(1., s.k[w]), me.body, side, m['lift'], a is r.near)
            s.edge[w == 'far'] = (a.el, a.kn, [*a.tips, a.at])
def cooled(me, p, t):                                # one px of the cloak: how hot it is there; it runs down him
    L = me.level; x, y = p.x + 3 * p.far, p.y; ragged = .14 * (float(nz(np.array(x * .3 + 9), np.array(2.))) - .5); a = p.v - MELT[L] - ragged; hot = max(me.heat, .4 * me.m['hot'])
    if a < 0: return None
    n = float(nz(np.array(x * .36 + L), np.array(y * .13 - t * .12)))
    if p.open < .3:                                  # folded: crust on every fold, the melt shines out of the valleys between them, in runs that move down; so he is never one black lump
        deep = 1 - abs(p.light - .74) / .3; beat = float(nz(np.array(p.panel * 3.7 + 5 * p.far), np.array(y * .17 - t * .1))); k = deep + 1.1 * (beat - .5) + .6 * hot
        if p.d < 1.2: return 'y' if beat > .5 else 'b'
        return 'W' if k > 1.25 and p.wide > 4 else 'y' if k > .85 else 'b' if k > .5 else 'p' if k > .2 or p.light < .14 else 'n' if p.light < .4 else 'k'
    crust = float(nz(np.array(x * .3 + 40), np.array(y * .22 - t * .05))) > .76 - .03 * L; z = n * .8 - .1 * min(1, 3 * a) + .22 * p.v * (p.d < 6) - .03 * L + .2 - .1 * hot
    if p.d < 1: return 'p'
    if crust and p.d > 2: return 'k'
    return 'n' if z > .62 else 'p' if z > .54 else 'b' if z > .4 else 'y' if z > .17 else 'W'
def worn(me, L):
    def cloth(p, q):
        c = cooled(me, p, me.c.t)
        if c is None: return p.c
        return {'W': 'y', 'y': 'b', 'b': 'p', 'p': 'n', 'n': 'k'}.get(c, c) if p.far else c
    def hem(u, q, far):                              # strands, no two alike, longer the more of him runs
        t = me.c.t; n = float(nz(np.array(u * 9 + 5 * far), np.array(t * .035 + L))); return shroud.worn(u, q) * .5 - (1, 3, 5)[L - 1] * n ** 1.5 * 2 * (1 + .8 * q.open)
    def gap(u, v, q, far):
        k = max(me.bare, me.wingless); g = q.open
        if k > .02:                                  # spent: it is gone from the hem up, rags stay at the bones
            if k > .98: return True
            n = .6 * float(nz(np.array(u * 7 + 9 * far), np.array(v * 5.))) + .4 * noise2(int(u * 22), int(v * 9), 5); bone = abs(u * 4 - round(u * 4)) / 4
            if n < .12 + k * .72 - .25 * (1 - v) and (me.wingless > .1 or bone > .05): return True
        return L > 1 and g > .5 and .3 < v < .9 and float(nz(np.array(u * 11 + 30), np.array(v * 5 - me.c.t * .06 + 9 * far))) > .78       # a hole
    return dict(cloth=cloth, hem=hem, gap=gap)
def sticks(px, q, me):                               # folded and spent: the bones of the fingers stand black under him, before the skin fills again
    if me.bare < .1 or me.wingless > .5: return
    R = getattr(q, 'ribs', {})
    for (far, s), rib in R.items():
        if far or me.falls.k['near'] > .3 and q.side: continue
        for r in rib[1:]:
            C = [shroud.bez(*r, j / 7) for j in range(8)]
            lay(px, bodymass([(x, y, 1.25 - .09 * j) for j, (x, y) in enumerate(C)], 'pnk', (.1, -.7), 6))
