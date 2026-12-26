# leap_head.py: his lean head, one look for all three sets: jaws that open by degrees (gape 0..1), long teeth, and the charge between them (hold 0..3): it lights gums, snout, throat and grass from below
from leap_light import *
lay, mass = red.lay, red.mass
UPPER = {1: '''
...kkkkkk..........
.kkrrrrrrkk........
krrrrrrrrrrkk...kk.
krrrkkrrrrrrrkkkrrk
krrrkekkrrrrrrrrrrk
kmrrkeekrrrrrrrrrkk
kmrrrkkrrrrrrmkkkk.
kmmrrrrrmkkkkk.....
.kmmrrrk...........''', 2: '''
....kkkk.............
..kkrrrrkk.......kk..
.krrrrrrrrkkk..kkrrk.
.krrkkkrrrrrrkkrrrrkk
kmrrkeEkrrrrrrrrrrrrk
kmmrrkkrrrrrrrrrrmkkk
kwmmrrrrrrmkkkkkknk..
.kwmmrrrmknnnnnnnk...
.kwmmrrkkkkkkkkkk....''', 3: '''
....kkkkk..............
..kkrrrrrkk.......kkk..
.krrrrrrrrrkk...kkrrrk.
.krrrkkkrrrrrkkkrrrrrkk
.kmrrkeEkrrrrrrrrrrrrrk
.kmmrrkkrrrrrrrrrrrmkkk
.kmmmrrkkkrrrrrmkkkkk..
.kwmmrkpppkkkkkknnnk...
.kwmmkpkppnnnnnnnkk....'''}
LOWER = {1: '''
.kkwjjjkkkkkkkkk
...kkwjjjjjjjjjjk
.....kkkkkkkkkkk.''', 2: '''
.kwwjjjknnnnnnnnk..
..kwwjjjjjjjjjjjjk.
...kkwwwjjjjjjjjk..
......kkkkkkkkkk...''', 3: '''
.kwwjkppnnnnnnnnnk...
.kwwjjkkjjjnnnnnjjk..
..kwwjjjjjjjjjjjjjjk.
...kkwwwwjjjjjjjjkk..
......kkkkkkkkkkk....'''}
HINGE = {1: (6, 9), 2: (7, 9), 3: (6, 9)}            # where the lower jaw hangs: column, first row
WIDE_ = {1: 6, 2: 7, 3: 9}; SET = {1: (1, 0), 2: (2, 1), 3: (2, 0)}
# teeth: root column, root row, px long, hook back (px at the tip), thickness; from above, from below. unlike, the front ones the long ones
ABOVE = {1: ((14.4, 6, 6.4, -1.8, .95), (10.6, 7, 2, 0, .4)), 2: ((17, 7, 7.4, -2.6, 1.05), (11.4, 8, 2, 0, .4)), 3: ((19, 7, 10, -6, 1.2), (13.4, 8, 3, -1.4, .5), (9.4, 8, 2, 0, .3))}
BELOW = {1: (), 2: ((13.2, 0, 3.6, -1, .6),), 3: ((16, 0, 6.4, -3.6, .95), (11.4, 0, 2.2, 0, .4))}
class Leaper(Dragon):
    """gape 0..1 how far his jaws stand open, hold 0..3 what he has between them; coal: he is the black beast of the falling star"""
    def __init__(s, c, x, y, level, dir='right', rest=None):
        s.gape = 0.; s.hold = 0.; s.black = False; s.coated = 0; s.tail_ = 60; s.fire = None
        super().__init__(c, x, y, level, dir, rest); s.shapes.append(s._set); s.part('head', s._mouth)
        if not hasattr(c, 'D'): c.D = Drops(c)
        c.each.append(s._light)
    def _with(s, fn, *a):                            # his own settled head is left out from the side, this one is laid in its place
        k = (s.level, True); old = red.HEADS.get(k); r = UPPER[s.level].strip('\n').split('\n'); e = '\n' + '\n'.join(['.' * len(r[2])] * (len(r) + 3)); red.HEADS[k] = (e, e)
        try: return fn(*a)
        finally: red.HEADS.__setitem__(k, old) if old else red.HEADS.pop(k)
    def cell(s):
        c = s._with(super().cell); f = s.f
        if s.black: return Cell({p: 'k' for p in c.px})
        if s.hold > .3 and s.dir != 'up': c = s._under_light(c)
        if s.hold > .3 and s.dir == 'up': q = dict(c.px); s._behind(q, s.c.t); c = Cell(q, True)
        if s.coated and s.dir in ('up', 'down'): return s._vertical(c)
        if s.coated:
            q = {(p[0] * f, p[1]): v for p, v in c.px.items()}; s.fire, rim = coat(set(q), s.c.t, s.coated, s.tail_); x1 = max(p[0] for p in q); far = {1: 15, 2: 34, 3: 99}[s.coated]
            q = {p: {'r': 'w', 'w': 'k', 'u': 'w', 'n': 'k'}.get(v, v) if p[0] > x1 - far + 5 * noise2(p[1], 0, 2) else v for p, v in q.items()}; q.update(rim); c = Cell({(p[0] * f, p[1]): v for p, v in q.items()}, True)
        return c
    def _vertical(s, c):                             # the coat as he flies up or down the view: from the front his face is black in it and it stands up behind him, from behind it hangs down off him to the ground he left
        q = dict(c.px); t = s.c.t; down = s.dir == 'down'; g = s.coated; ys = [p[1] for p in q]; y0, y1 = min(ys), max(ys); reach = (.45, .7, 1.1)[g - 1] * (y1 - y0); near_ = lambda y: (y1 - y if down else y - y0) < reach; way = 90 if down else 270; P = []
        rim = [p for p in q if near_(p[1]) and ((p[0] - 1, p[1]) not in q or (p[0] + 1, p[1]) not in q or (p[0], p[1] + (-1 if down else 1)) not in q)]
        for p in rim:
            if (p[0] * 2 + p[1]) % 5 == 0: n = noise2(p[0] // 3, p[1] // 3, 6 + t // 4); P += bow(p[0], p[1], way + (p[0] > 0) * (-26 if down else 26) + (p[0] < 0) * (26 if down else -26), 4 + 11 * n * n, 2.3, 1.05, .1, 20 * (n - .5), 3, .4)
        for i, (x, l, w) in enumerate(((-9, .8, 4.4), (3, 1, 6), (13, .55, 3.6))[:1 + g]): P += bow(x, y0 + 8 if down else y1 - 6, way + 7 * math.sin(t * .7 + i * 2), s.tail_ * l, w, 1.05, .12, 30 * math.sin(t * .5 + i), 8, .5)
        s.fire = under_(flame(P, t, 6, 'WWsor' if g > 1 else 'Wsorr', .8, (0, 3 if down else -3), 2.6, None, .14), 'w')
        return Cell({p: ({'r': 'w', 'w': 'k', 'u': 'w', 'n': 'k'}.get(v, v) if near_(p[1]) else v) if p not in rim or noise2(p[0], p[1] + t, 3) < .4 else 'W' for p, v in q.items()}, True)
    def draw(s, sc):
        s.fire = None; super().draw(sc)
        if s.fire and not s.hidden: sc.put(Cell({(p[0] * s.f, p[1]): v for p, v in s.fire.items()}, True), s.x, s.y, lift=round(s.m['lift']), shadow=False, z=s.z + .3)
    def spot(s, name):
        if name != 'maw': return s._with(super().spot, name)
        if s.dir in ('right', 'left'): x, y = s._at(); return x + (14, 15, 16)[s.level - 1], y + (9, 9, 9)[s.level - 1] + s._drop(14) * .5
        x, y = s.spot('jaws'); return x, y - 1
    def _at(s): s.p is None and s._with(super().cell); K = red.AGE[s.level]; return round(round(s.p.head[0]) * K[0]), round((round(s.p.head[1]) - s.breath[1]) * K[1])
    def _set(s, o, m, me):
        if s.dir in ('right', 'left'): a, b = SET[s.level]; o['head'] = (o['head'][0] - a, o['head'][1] - b)
    def _open(s): return max(s.gape, .9 * (s.m['grin'] > .5), (0, .5, .56, .64)[math.ceil(s.hold)] if s.hold > .2 else 0)
    def _drop(s, i): return s._open() * WIDE_[s.level] * max(0, i - HINGE[s.level][0]) / 9
    def _mouth(s, px, q, p):
        L = s.level; S = red.SKIN[L]; t = s.c.t; hot = s.hold > .3
        if s.dir == 'up': return
        if not q.side: return s._front(px, q, t)
        x0, y0 = round(round(p.head[0]) * red.K[0]), round((round(p.head[1]) - q.h) * red.K[1]); g = {}; low = {}; U = UPPER[L].strip('\n').split('\n'); D = LOWER[L].strip('\n').split('\n'); h = HINGE[L][1]
        lines = lambda i: 'w' if not hot else 'kwr'[min(2, math.ceil(s.hold) - 1)] if i < 9 + 2 * L - 3 * (s.hold > 2) else 'kwo'[min(2, math.ceil(s.hold) - 1)]
        for j, r in enumerate(D):
            for i, v in enumerate(r):
                if v != '.': low[i, h + j + fl(s._drop(i))] = v
        for i in range(HINGE[L][0], len(D[1]) - 1):                            # the inside of his mouth, dark, or lit by what he holds
            w_ = s._drop(i); m_ = max(0, i - HINGE[L][0] - (5 if not hot else 6 + L)) * (.62 if not hot else .3)          # wide open one sees the grass between his jaws, no wall
            for y in range(h - 1, h + fl(w_) + 1):
                if m_ and w_ > 2 and abs(y - h + .5 - w_ / 2) < min(m_, w_ / 2 - .4): continue
                g[i, y] = 'p' if y > h - 1 or s._open() > .1 else 'k'
        g.update(low)
        for j, r in enumerate(U):
            for i, v in enumerate(r):
                if v != '.' and not (j == len(U) - 1 and v == 'k' and L == 2 and i > 9 and s._open() > .1): g[i, j] = v
        for (i, y), v in g.items(): px[x0 + i, y0 + y] = lines(i) if v == 'p' else S.get(v, v) if not (hot and v == 'n') else ('w', 'r', 'o')[min(2, math.ceil(s.hold) - 1)]
        if hot: cx, cy = s.spot('maw'); px.update({(fl(cx) + a, fl(cy) + b): v for (a, b), v in charge(s.hold, t, 1.1 if s.hold <= 1 else 1.05).items()})
        o = {}
        for (r, y, l, k, w), d in [(q_, 1) for q_ in ABOVE[L]] + [(q_, -1) for q_ in BELOW[L]]:
            Y = y if d > 0 else h + 1 + s._drop(r)
            if hot and w < .7: continue
            if hot:                                  # against the light a tooth is a dark hook, two px at its root, without a rim
                for i in range(fl(l) + 1): u = i / l; X = fl(x0 + r + 3 * w * u * (1 - u) + k * u * u); Z = fl(y0 + Y + d * i); o[X, Z] = 'k'; u < .55 and w > .8 and o.__setitem__((X - 1, Z), 'w')
            elif w < .7:                             # the small ones: a wedge, dark beside it, no rim of its own
                for i in range(fl(l) + 1): X, Z = fl(x0 + r + k * i / l), fl(y0 + Y + d * i); o[X, Z] = 'W' if i else 's'; i == 0 and o.__setitem__((X - 1, Z), 's'); o.setdefault((X + 1, Z), 'k')
            else:
                for a in (-2, -1, 0, 1, 2): o[fl(x0 + r) + a, fl(y0 + Y) - d] = 'k' if abs(a) == 2 else 'r'; abs(a) < 2 and o.__setitem__((fl(x0 + r) + a, fl(y0 + Y)), 'w' if a else 's')
                lay(o, mass([(x0 + r, y0 + Y + d, w), (x0 + r + .8 * w - .12 * k, y0 + Y + d * l * .5, w * .84), (x0 + r + k, y0 + Y + d * l, .38)], 'Wsu', (-.5, -.3))); o[fl(x0 + r), fl(y0 + Y + d)] = 's'; o[fl(x0 + r) + 1, fl(y0 + Y + d)] = 'u'
        px.update(o)
    def _behind(s, px, t):                           # from behind: it is hidden, its glow stands out at both sides of his head, unlike
        x, y = s.spot('brow'); y += (9, 11, 11)[s.level - 1]; w = (6, 6, 8)[s.level - 1]; g = max(1.7, s.hold); P = []
        for f, a, l in ((1, 34, 6 + 2 * g), (1, -4, 4 + 1.4 * g), (-1, 150, 5 + 1.6 * g), (-1, 186, 5 + 1.8 * g)): P += bow(x + f * (w - 3), y - 4, a, l * (.8 + .3 * math.sin(t * .9 + a)), 1.8 + .5 * g, 1, .2, 30 * f, 3)
        for p, v in flame(P, t, 4, HEAT[max(1, min(3, math.ceil(g)))] + 'r', .6, (0, 1), 2.2).items(): abs(p[0] - x) >= w - 1 and px.__setitem__(p, v)
    def _front(s, px, q, t):
        L = s.level; x, y = s.spot('jaws'); x, y = fl(x), fl(y); w = (4, 5, 6)[L - 1]; hot = s.hold > .3; o = {}
        if hot:                                      # the mouth itself, dark, its lip above and its jaw under it: what burns is shut in there and never lies on the breast
            y -= (2, 5, 1)[L - 1]; w = (4, 4, 6)[L - 1]; g = min(2, math.ceil(s.hold) - 1); tone = ('sor', 'Wso', 'WWs')[g]
            for b, n in enumerate((w - 1, w, w, w - 1, w - 1, w - 2)):
                for a in range(-n, n + 1):
                    d = math.hypot(a * 1.25, (b - 2.6) * 1.5) / (w - .6) + .6 * (soft(a * 1.4 + t * .4, b * 1.6 - t * .5, 6) - .5); px[x + a, y - 3 + b] = 'k' if abs(a) == n or b == 0 else tone[max(0, min(2, int(d * 3)))] if d < 1 else 'w'
            P = [q for f, a, l in ((1, 40, 4), (-1, 146, 3), (1, 84, 2.4)) for q in bow(x + f * (w - 2), y - 2, a, l * (.7 + .5 * s.hold) * abs(math.sin(t * .5 + a)), 1.4, .9, .2, 30 * f, 3)]
            px.update(flame(P, t, 4, 'WWsor' if g else 'sorr', .5, (0, 1), 2.2))
            for b, n in ((3, w - 1), (4, w - 2), (5, w - 3)): px.update({(x + a, y + b): 'k' if abs(a) == n or b == 5 else 'o' if b == 3 and abs(a) < n - 1 else 'r' for a in range(-n, n + 1)})
        for a, l in ((-w, (5, 6, 8)[L - 1]), (w, (4, 7, 7)[L - 1]), *(((-w + 3, 3), (w - 3, 4)) if L > 2 else ())):
            if hot: o.update({(fl(x + a * (.72 if i < l - 3 else .55)) + (0 if i > 1 else 1 if a < 0 else -1), y - 3 + i): 'k' for i in range(min(l, 5))})
            else: lay(o, mass([(x + a, y - 4, 1), (x + a * 1.05, y - 4 + l * .5, .8), (x + a * (.8 if L == 3 else .95), y - 4 + l, .4)], 'Wsu', (-.5, -.3)))
        px.update(o)
    def _under_light(s, c):                          # what faces it takes its light: one tone up near it, the under sides first, never a wash over all of him
        cx, cy = s.spot('maw'); cx *= s.f; g = min(3, s.hold); R = (7 + 5 * g) * (1 if s.dir != 'down' else .62); px = dict(c.px)
        for (x, y), v in c.px.items():
            if v not in 'rwu': continue
            d = math.hypot(x - cx, (y - cy) * (.8 if y > cy else 1.35)) / R; faces = c.px.get((x + s.f, y), 'k') in 'k' or c.px.get((x, y + 1), 'k') == 'k' or c.px.get((x + s.f, y + 1), 'k') == 'k'
            if s.dir == 'down':                      # the breast has only an edge of it
                if y > cy + 3 and y < cy + 13 and faces and v == 'w' and abs(x - cx) < 9 and d < .9: px[x, y] = 'r'
                continue
            if y < cy - 3 and d > .5: continue
            if d < (.95 if faces else .42): px[x, y] = {'w': 'r', 'r': 'o', 'u': 's'}[v] if d > .3 or g < 2 else {'w': 'o', 'r': 's', 'u': 's'}[v]
        return Cell(px, True)
    def _light(s, sc, t):
        if s.hidden or s.black or s.hold <= .3: return
        x, y, up = s.at('maw'); lit_grass(sc, x, s.y + 2, 9 + 7 * s.hold, t, 'oo' if s.hold <= 1 else 'so' if s.hold <= 2 else 'Ws', .42 + .06 * s.hold); s.c.D.drip(x, s.y + 1, up, s.hold, t, s.f)
