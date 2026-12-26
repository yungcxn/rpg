"""dusk: the view goes dark and gets light again, the same in every chapter (round 4).
d = Dusk(c)                 before the first frame; c a Stage (112 or 150 high)
d.k = 0 .. 1                how far the dark has come in from the rims; 1: all of it. set by hand, or
yield from d.to(1, n=10)    eased, in a script; c.go(d.to(0, 14)) beside another one
d.deep = 0 .. 1             a second step down on top, from the rims in as well: night under a storm
d.keep = lambda x, y: ..    px of the view that keep the light (True), whatever k is
d.light(x, y, r, n=3)       a flash: for n frames it is day round a spot of the view, torn at its rim
d.me                        True: he keeps his own colours in the dark (his outline is read by them)
what is drawn as a glowing Cell, or by sc.over, keeps its colours by itself: fire, melt, bolts, a hot eye"""
import math
from arena import RGB, NIGHT, EASE, noise2
BACK = {v: k for k, v in RGB.items() if k != '.'}
DARK = {v: RGB[NIGHT[k]] for v, k in BACK.items()}
class Dusk:
    def __init__(s, c, seed=3):
        s.c, s.k, s.me, s.keep, s.spots, s.seed, s.lit, s.memo, s.deep = c, 0., True, None, [], seed, set(), {}, 0.
        sc = c.sc; draw, close = sc._draw, sc._close
        def _draw(p, cell, x, y, lit=False):
            own = s.me and c.me is not None and cell is s.mine
            if s.k > 0 or s.spots:
                Q = [(x + dx, y + dy + sc.sky) for dx, dy in cell.px]
                s.lit.update(Q) if cell.glow or lit or own else s.lit.difference_update(Q)
            draw(p, cell, x, y, lit)
        def _close():
            if s.day is not None: sc.ground, s.day = s.day, None
            if sc.now is None: return
            s.lit.clear(); n = len(sc.frames); s.mine = s.find(); close()
            if len(sc.frames) > n and s.k > 0: s.shade(sc.frames[-1])
            if len(sc.frames) > n and s.k > 0 and c.jolt > 0:      # a shake lays the frame on the bare ground: that ground is dark too
                s.lit.clear(); s.day = sc.ground; sc.ground = sc.ground.copy(); s.shade(sc.ground)
            s.spots = [(x, y, r, m - 1) for x, y, r, m in s.spots if m > 1]
        sc._draw, sc._close = _draw, _close
    mine = day = None
    def find(s):                                    # his own cell of this frame: the figure at his feet with the most px
        me = s.c.me
        if me is None: return None
        F = [c for _, _, c, x, y, lift, _ in s.c.sc.now['fig'] if x == round(me.x) and abs(y - round(me.y)) < 2]
        return max(F, key=lambda c: len(c.px), default=None)
    def far(s, x, y, w, h):                         # 0 at the rim .. 1 in the middle, torn in lumps of a few px
        if (x, y) not in s.memo:
            e = min(x / w, 1 - x / w, y / h * .8, (1 - y / h) * .8) * 2
            s.memo[x, y] = min(1, e * .75 + .16 * noise2(x // 5, y // 4, s.seed) + .09 * noise2(x // 2, y // 2, s.seed + 1))
        return s.memo[x, y]
    def shade(s, im):
        p = im.load(); w, h = im.size
        for y in range(h):
            for x in range(w):
                if (x, y) in s.lit or (s.k < 1 and s.far(x, y, w, h) >= s.k) or (s.keep and s.keep(x, y)): continue
                if any(math.hypot(x - a, (y - b) * 1.3) < r * (.8 + .4 * noise2(x // 4, y // 3, s.seed + 2)) for a, b, r, _ in s.spots): continue
                v = DARK.get(p[x, y], p[x, y]); p[x, y] = DARK.get(v, v) if s.deep and s.far(x, y, w, h) < s.deep else v
    def light(s, x, y, r, n=3): s.spots.append((x, y, r, n))
    def to(s, k, n=10):
        a = s.k
        for i in range(n): s.k = a + (k - a) * EASE['both']((i + 1) / n); yield
def show(L):
    """the dark comes in, a flash, it gets light"""
    from arena import Stage, Dragon, Foe, film, strip, burnt, Cell, ink, tongues
    c = Stage(); me = Dragon(c, 60, 80, L); Foe(c, 140, 80); Foe(c, 168, 92, big=True); d = Dusk(c)
    def g():
        strip.say('it gets dark'); yield from me.stand(10); yield from d.to(1, 12); yield from me.stand(12)
        t0 = c.t; c.each.append(lambda sc, t: t - t0 < 30 and sc.put(Cell(ink(tongues(-14, 14, 14, t, 3)), True), 110, 90, shadow=False)); d.light(110, 80, 60); yield from me.stand(24)
        strip.say('and light'); yield from d.to(0, 14); yield from me.stand(10)
    return film(c, g())
SCENES = dict(show=show); LEVELS = dict(show=(3,))
