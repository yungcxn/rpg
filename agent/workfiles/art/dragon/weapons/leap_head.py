# leap_head.py: his lean head, one look for all three sets: jaws that open by degrees (gape 0..1), long teeth, and the charge between them (hold 0..3): it lights gums, snout, throat and grass from below
from leap_light import *
lay, mass = red.lay, red.mass
BLUE_ = lambda px: {q: BLUE.get(v, v) for q, v in px.items()}      # what is drawn into him is not caught by Each.blue
# the fangs, from the root in his lip, beside the end of his snout: x, y, px long, hook back (px at the tip), thickness; from above, from below (only seen when he opens them: shut they would cross his eye). they are the weapon's, their size the body's
ABOVE = {1: ((-2, 0, 6.4, -1.8, .95),), 2: ((-3, 0, 7.4, -2.2, 1.05), (-7, 0, 2.6, -.5, .5)), 3: ((-3.4, 0, 9, -3.4, 1.25), (-8, 0, 4, -1.2, .7))}
BELOW = {1: (), 2: ((-1, 3, 3, -.6, .6),), 3: ((-1, 3, 4.4, -1.2, .7), (-6, 3, 2.4, -.4, .5))}
FRONT = {1: ((-1, 6), (1, 5)), 2: ((-1, 7), (1, 8)), 3: ((-1, 10), (1, 9), (-.5, 4), (.5, 5))}      # from the front: how far out (1 the corner of his mouth), px long, no two alike
CORNER = (4, 5, 6)                                   # px from the middle to the corner of his mouth, by his body
LIT_ = dict(k='k', W='W', i='i', n='b', p='b', w='b', b='y', u='y', y='W', r='i')      # his coat one tone up in the light of what he holds
CHAR = dict(p='n', r='w', n='k', u='w', s='s', W='n', y='n', b='k', w='k')      # and gone black in the coat of fire
class Leaper(Dragon):
    """gape 0..1 how far his jaws stand open, hold 0..3 what he has between them; coal: he is the black beast of the falling star"""
    def __init__(s, c, x, y, level, dir='right', rest=None):
        s.gape = 0.; s.hold = 0.; s.black = False; s.coated = 0; s.tail_ = 60; s.fire = None
        super().__init__(c, x, y, level, dir, rest); s.part('head', s._mouth)
        if not hasattr(c, 'D'): c.D = Drops(c)
        c.each.append(s._light)
    def live(s): m = super().live(); m['jaw'] = 1. if s._open() > .3 else m['jaw']; return m
    def cell(s):
        c = super().cell(); f = s.f
        if s.black: return Cell({p: 'k' for p in c.px})
        if s.hold > .3 and s.dir != 'up': c = s._under_light(c)
        if s.hold > .3 and s.dir == 'up': q = dict(c.px); s._behind(q, s.c.t); c = Cell(q, True)
        if s.coated and s.dir in ('up', 'down'): return s._vertical(c)
        if s.coated:
            q = {(p[0] * f, p[1]): v for p, v in c.px.items()}; s.fire, rim = map(BLUE_, coat(set(q), s.c.t, s.coated, s.tail_)); x1 = max(p[0] for p in q); far = {1: 15, 2: 34, 3: 99}[s.coated]
            q = {p: CHAR.get(v, v) if p[0] > x1 - far + 5 * noise2(p[1], 0, 2) else v for p, v in q.items()}; q.update(rim); c = Cell({(p[0] * f, p[1]): v for p, v in q.items()}, True)
        return c
    def _vertical(s, c):                             # the coat as he flies up or down the view: from the front his face is black in it and it stands up behind him, from behind it hangs down off him to the ground he left
        q = dict(c.px); t = s.c.t; down = s.dir == 'down'; g = s.coated; ys = [p[1] for p in q]; y0, y1 = min(ys), max(ys); reach = (.45, .7, 1.1)[g - 1] * (y1 - y0); near_ = lambda y: (y1 - y if down else y - y0) < reach; way = 90 if down else 270; P = []
        rim = [p for p in q if near_(p[1]) and ((p[0] - 1, p[1]) not in q or (p[0] + 1, p[1]) not in q or (p[0], p[1] + (-1 if down else 1)) not in q)]
        for p in rim:
            if (p[0] * 2 + p[1]) % 5 == 0: n = noise2(p[0] // 3, p[1] // 3, 6 + t // 4); P += bow(p[0], p[1], way + (p[0] > 0) * (-26 if down else 26) + (p[0] < 0) * (26 if down else -26), 4 + 11 * n * n, 2.3, 1.05, .1, 20 * (n - .5), 3, .4)
        for i, (x, l, w) in enumerate(((-9, .8, 4.4), (3, 1, 6), (13, .55, 3.6))[:1 + g]): P += bow(x, y0 + 8 if down else y1 - 6, way + 7 * math.sin(t * .7 + i * 2), s.tail_ * l, w, 1.05, .12, 30 * math.sin(t * .5 + i), 8, .5)
        s.fire = BLUE_(under_(flame(P, t, 6, 'WWsor' if g > 1 else 'Wsorr', .8, (0, 3 if down else -3), 2.6, None, .14), 'w'))
        return Cell({p: (CHAR.get(v, v) if near_(p[1]) else v) if p not in rim or noise2(p[0], p[1] + t, 3) < .4 else 'W' for p, v in q.items()}, True)
    def draw(s, sc):
        s.fire = None; super().draw(sc)
        if s.fire and not s.hidden: sc.put(Cell({(p[0] * s.f, p[1]): v for p, v in s.fire.items()}, True), s.x, s.y, lift=round(s.m['lift']), shadow=False, z=s.z + .3)
    def _open(s): return max(s.gape, .9 * (s.m['grin'] > .5), (0, .5, .56, .64)[math.ceil(s.hold)] if s.hold > .2 else 0)
    def _fang(s, px, x, y, l, k, w, d, hot):         # a sickle of bone, two px of gum over its root; against what he holds it is a dark hook
        z = (.8, .92, 1.)[s.body - 1]; o = {}; l *= z; k *= z
        if hot:
            for i in range(fl(l) + 1): u = i / l; X, Y = fl(x + 3 * w * u * (1 - u) + k * u * u), fl(y + d * i); o[X, Y] = 'k'; u < .55 and w > .8 and o.__setitem__((X - 1, Y), 'w')
        elif w < .75:
            for i in range(fl(l) + 1): X, Y = fl(x + k * i / l), fl(y + d * i); o[X, Y] = 'W' if i else 's'; o.setdefault((X + 1, Y), 'k')
        else: lay(o, mass([(x, y, w), (x + .8 * w - .12 * k, y + d * l * .5, w * .84), (x + k, y + d * l, .38)], 'Wsu', (-.5, -.3))); o[fl(x), fl(y)] = 's'; o[fl(x) + 1, fl(y)] = 'u'
        px.update(o)
    def _mouth(s, px, q, p):
        L = s.level; t = s.c.t; hot = s.hold > .3
        if s.dir == 'up': return
        if not q.side: return s._front(px, q, t)
        x, y = s.posed.spot('maw'); wide = s._open() > .3
        if hot: px.update({(fl(x) - 2 + a, fl(y) + 2 + b): v for (a, b), v in BLUE_(charge(s.hold, t, (.85, 1., 1.1)[s.body - 1])).items()})
        for x0, y0, l, k, w in ABOVE[L]: s._fang(px, x + x0, y + y0, l, k, w, 1, hot)
        for x0, y0, l, k, w in BELOW[L] if wide else (): s._fang(px, x + x0, y + y0 + 2, l, k, w, -1, hot)
    def _behind(s, px, t):                           # from behind: it is hidden, its glow stands out at both sides of his head, unlike
        x, y = s.spot('nape'); y += (7, 9, 9)[s.body - 1]; w = (6, 7, 9)[s.body - 1]; g = max(1.7, s.hold); P = []
        for f, a, l in ((1, 34, 6 + 2 * g), (1, -4, 4 + 1.4 * g), (-1, 150, 5 + 1.6 * g), (-1, 186, 5 + 1.8 * g)): P += bow(x + f * (w - 3), y - 4, a, l * (.8 + .3 * math.sin(t * .9 + a)), 1.8 + .5 * g, 1, .2, 30 * f, 3)
        for p, v in BLUE_(flame(P, t, 4, HEAT[max(1, min(3, math.ceil(g)))] + 'r', .6, (0, 1), 2.2)).items(): abs(p[0] - x) >= w - 1 and px.__setitem__(p, v)
    def _front(s, px, q, t):
        x, y = s.posed.spot('maw'); x, y = fl(x), fl(y); w = CORNER[s.body - 1]; hot = s.hold > .3
        if hot:                                      # what burns is shut in his mouth, low and broad, and never lies on the breast
            g = min(2, math.ceil(s.hold) - 1); tone = ('ybn', 'Wyb', 'WWy')[g]
            for b, n in enumerate((w, w, w - 1, w - 2)):
                for a in range(-n, n + 1): d = math.hypot(a * 1.1, (b - 1.2) * 1.7) / (w - .4) + .6 * (soft(a * 1.4 + t * .4, b * 1.6 - t * .5, 6) - .5); px[x + a, y + b] = 'k' if abs(a) == n else tone[max(0, min(2, int(d * 3)))] if d < 1.1 else 'n'
            px.update(BLUE_(flame([q for f, a, l in ((1, 40, 4), (-1, 146, 3)) for q in bow(x + f * (w - 1), y + 1, a, l * (.7 + .5 * s.hold) * abs(math.sin(t * .5 + a)), 1.4, .9, .2, 30 * f, 3)], t, 4, 'WWsor' if g else 'sorr', .5, (0, 1), 2.2)))
        for a, l in FRONT[s.level]: s._fang(px, x + a * w, y, l * .8, -a * .8, .95 if l > 5 else .6, 1, hot)
    def _under_light(s, c):                          # what faces it takes its light: one tone up near it, the under sides first, never a wash over all of him
        cx, cy = s.spot('maw'); cx *= s.f; g = min(3, s.hold); R = (7 + 5 * g) * (1 if s.dir != 'down' else .62); px = dict(c.px)
        for (x, y), v in c.px.items():
            if v not in 'npwuby' or v == 'k': continue
            d = math.hypot(x - cx, (y - cy) * (.8 if y > cy else 1.35)) / R; faces = c.px.get((x + s.f, y), 'k') in 'k' or c.px.get((x, y + 1), 'k') == 'k' or c.px.get((x + s.f, y + 1), 'k') == 'k'
            if s.dir == 'down':                      # the breast has only an edge of it
                if y > cy + 3 and y < cy + 13 and faces and abs(x - cx) < 9 and d < .9: px[x, y] = LIT_[v]
                continue
            if y < cy - 3 and d > .5: continue
            if d < (.95 if faces else .42): px[x, y] = LIT_[v] if d > .3 or g < 2 else LIT_[LIT_[v]]
        return Cell(px, True)
    def _light(s, sc, t):
        if s.hidden or s.black or s.hold <= .3: return
        x, y, up = s.at('maw'); lit_grass(sc, x, s.y + 2, 9 + 7 * s.hold, t, 'oo' if s.hold <= 1 else 'so' if s.hold <= 2 else 'Ws', .42 + .06 * s.hold); s.c.D.drip(x, s.y + 1, up, s.hold, t, s.f)
