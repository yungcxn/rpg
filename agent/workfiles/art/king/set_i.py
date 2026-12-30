# set_i.py: the old world crown. the ring out of a machine, its light runs round it (ids 0..7 round his head, 0 the brow), down the cables and the cape
from parts_i import *
NAME = 'the old world crown'
LINE = 'His crown is a ring out of one of the old machines: thick dark metal, and a cold light that still runs round it.'
LEVELS = ('A dark ring with one broken tooth, one light wanders round it; long coat, cape of rust red.', 'The teeth stand up, two lights chase each other, a collar of cables; the cape parts in two tails.', 'The machine is awake: tall lit teeth, the light runs down the cables and the seams of the cape and leaves the hem as sparks.')
SEE = dict(down=(7, 0, 1), right=(5, 6, 7), up=(3, 4, 5), left=(1, 2, 3))
C = {1: (-7, -24, '''
.kk...kk...kk.
kbnk.kbnk.kbnk
kbnk.kbnk.kbnk
.kbnk.kbnk.kbk
.kbnk.kbnk.kbk
k111k2222k333k
k444k5555k666k
knbbnnnnnnnnnk
.kkkkkkkkkkkk.'''), 2: (-8, -27, '''
kk.....kk....kk.
kbk...kbnk..kbnk
kbnk..kbnk..kbnk
kbnk..kbbnk.kbnk
.kbnk.kbbnk..kbk
.kbnk..kbnk.kbnk
.kbsnk.kbsnkkbsk
k111kk2222kk333k
k444kk5555kk666k
knbbnnkbnnnknnnk
.knnnnnnnnnnnnk.
..kkkkkkkkkkkk..'''), 3: (-8, -29, '''
k......kk.....k.
kkk...kbyk...kkk
kbyk..kbynk..kyk
kbynk.kbyynk.kyk
.kbyk.kbyynk.kyk
.kbynk.kbynkkbyk
kkbynkkkbynkkbyk
kskbskskbsskkbsk
ksssuussssuuussk
k111kk2222kk333k
k444kk5555kk666k
kuuuuwuuuuwwuuuk
.knnnnnnnnnnnnk.
..kkkkkkkkkkkk..''')}
def power(lv, t, k):                                                                  # 0 dark .. 3 white: how much light is in segment k now
    p = {1: (t / 3,), 2: (t / 3, t / 3 + 4), 3: (t / 3, t / 3 + 4)}[lv]; d = min((q - k) % 8 for q in p)
    return max(0 if lv == 1 else 1, 3 if d < 1 else 2 if d < 2.4 else 0)
def crown(fr, lv, t, d):
    x0, y0, g = C[lv]; o = rows(x0, y0 - 1 + fr.bob, g); see = SEE[d]
    for p, c in list(o.items()):
        if c in '123456': v = power(lv, t, see[(int(c) - 1) % 3]); o[p] = ('bbyW', 'nbyy')[c in '456'][v]
        elif lv == 3 and c in 'Wy': v = power(3, t, see[0 if p[0] < -4 else 2 if p[0] > 3 else 1]); o[p] = 'byyW'[v] if c == 'y' else 'yyWW'[v]
    if lv == 1:                                                                       # the broken tooth, on his left
        lo, hi = {'down': (3, 9), 'left': (-2, 3), 'up': (-9, -3), 'right': (9, 9)}[d]
        for q in [q for q in o if q[1] < -22 + fr.bob and lo <= q[0] <= hi]: del o[q]
        for q in [q for q in o if q[1] == -22 + fr.bob and lo <= q[0] <= hi]: o[q] = 'k'
    return o
def lit(head, lv, t, fr):                                                             # the light on his hair, from the crown down
    if lv < 2: return head
    y = -15 + fr.bob; return {p: {'u': 'y', 'w': 'b'}.get(c, c) if fr.part[p] == 'hair' and (p[1] < -18 + fr.bob or lv == 3 and p[1] == y - 1 and p[0] % 3 == 0) else c for p, c in head.items()}
FRONT = {1: (-7, -10, '''
..kbbnkknbnk..
.kuokbnnbnkwk.
.kuokknbnkuwk
.kuuknbnnkuwk
.kuuknbnnkuwk.
.kuwknbnnkwwk.
.kuwknbnnkwwk.
.kwwknbnnkwwk.
.kkkknnnnkkkk.'''), 2: (-8, -11, '''
...knnbbbnnnk...
..kbbykkkkybnk..
.kbnkkbnybkknnk.
.knknkknbnkknnk.
.kkuknybnkkyknk.
.kuuknkkbnkkkwk.
.kuukyknbnkykwk.
.kuwkkknbnkkkwk.
.kuwknnnbnnnkwk.
.kwwkknnbnnkkwk.
..kkkkkkkkkkkk..'''), 3: (-8, -11, '''
..kknbbybbbnkk..
.kbbykkkkkkybnk.
kbnkkbbyybbkknnk
kbkknkkkkkknkknk
.kkuknbyybnkykk.
.kuuknnyynnkkwk.
.kuukknyynkkywk.
.kuwkknyynkkkwk.
.kwwknnyynnkkwk.
.kwwknnyynnkwwk.
..kkkkkkkkkkkk..''')}
def dress(fr, lv, t): return done(_dress(fr, lv, t), fr)
def _dress(fr, lv, t):
    if fr.dir == 'left':
        r = _dress(at(fr.act, 'right', t), lv, t); f = lambda q: mirror(q); hd = lit(headpx(fr), lv, t, fr)
        old = mirror(headpx(at(fr.act, 'right', t))); body = {p: c for p, c in f(r.body).items() if p not in old or p in hd}
        return Look(over(body, hd), f(r.behind), over({p: c for p, c in f(r.front).items() if p[1] > -15 + fr.bob}, move(crown(fr, lv, t, 'left'), 0, 0)), f(r.glow), f(r.ground))
    b, walk, w3 = fr.bob, fr.act == 'walk', wave(t, 1); st = wave(t, 4); lag = lambda k: (wave(t, 4, -.25 * k) * 1.4 if walk else wave(t, 1, -.2 * k) * .9) * k ** 1.5
    head = lit(headpx(fr), lv, t, fr); cr = crown(fr, lv, t, fr.dir); behind, front, ground = {}, {}, {}
    pulse = lambda n: 'W' if n % 8 == 0 else 'y' if n % 8 in (7, 6, 5) else 'b'
    if fr.dir == 'down':
        keys = {1: ((-9, -6, 5), (0, -8, 7)), 2: ((-9, -7, 6), (-4, -8, 7), (0, -9, 8)), 3: ((-9, -7, 6), (-4, -8, 7), (1, -10, 9))}[lv]
        hem = {1: None, 2: tails((0, .32, 0, -2), (.32, .68, -4, -4), (.68, 1, 0, -2)), 3: tails((0, .28, 1, -2), (.28, .72, -4, -4), (.72, 1, 1, -2))}[lv]
        c = cloth(keys, 'w', ((.06, 2, 'u', -9), (.9, 1, 'k', -5), (.2, 1, 'k', -5)), hem, lag); behind = ring(c)
        body = over(steps(fr), move(rows(*FRONT[lv]), 0, b if lv > 1 else b), head)
        for (x, y), c in swing(fr).items(): body[x, y] = c
        if lv == 3:
            for p, c in body.items():
                if c == 'y' and p[1] > -9: body[p] = pulse(t - p[1])
    elif fr.dir == 'up':
        body = over(steps(fr), head)
        keys = {1: ((-11, -4, 3), (-8, -7, 6), (0, -8, 7)), 2: ((-11, -5, 4), (-8, -6, 5), (-3, -7, 6), (0, -9, 8)), 3: ((-11, -5, 4), (-8, -7, 6), (-3, -8, 7), (1, -10, 9))}[lv]
        hem = {1: None, 2: tails((0, .49, 1, -2), (.49, .52, -5, -5), (.52, 1, 1, -2)), 3: tails((0, .34, 1, -2), (.34, .66, 1, -2), (.66, 1, 0, -2))}[lv]
        folds = [(.12, 2, 'o', -9), (.3, 2, 'w', -6), (.46, 2, 'o', -8, -3), (.62, 3, 'w', -7), (.9, 4, 'w', -8)]
        c = cloth([(y + b, l, r) if y < -4 else (y, l, r) for y, l, r in keys], 'u', folds, hem, lag)
        if lv == 3:
            for u, y1 in ((.21, 1), (.5, 2), (.79, 1)):
                for y in range(-7, y1):
                    l, r = edge(keys, y); x = round(l + u * (r - l) + lag((y + 11) / 14))
                    if (x, y) in c and (x, y + 1) in c: c[x, y] = pulse(t - y); c[x + 1, y] = 'w'
        front = ring(c)
        if lv > 1: front.update(rows(-8 if lv == 3 else -7, -13 + b, '''
..kkkkkkkkkkkk..
.knbbynnnnybbnk.
kbnkkkbbbbkkknnk
kbkbbykkkkybnknk
.kkkkkkkkkkkkkk.''' if lv == 3 else '''
..kkkkkkkkkk..
.knbbynnybnnk.
kbnkkkkkkkknnk
.kkkkkkkkkkkk.'''))
    else:
        back = 1.5 * max(0, st) + 1 if walk else .7 + .7 * w3
        coat = cloth(((-10 + b, -3, 2), (-6, -3, 3), (-2, -4, 3)), 'n', ((.95, 1, 'b', -9), (.72, 1, 'k', -5)))
        body = over(boots(fr), ring(coat), head)
        keys = {1: ((-10 + b, -4, 0), (-6, -7, -1), (0, -9 - back, -2)), 2: ((-10 + b, -5, 1), (-6, -7, -1), (0, -10 - back, -2)), 3: ((-10 + b, -5, 1), (-6, -7, -1), (0, -11 - back, -2))}[lv]
        hem = {1: None, 2: tails((0, .5, 0, -3), (.5, 1, -1, -3)), 3: tails((0, .34, 1, -3), (.34, .68, 1, -2), (.68, 1, 0, -2))}[lv]
        c = cloth(keys, 'u', ((.15, 2, 'o', -9), (.45, 1, 'w', -7), (.72, 2, 'w', -6), (.98, 2, 'w', -5)), hem)
        if lv == 3:
            for y in range(-7, 1):
                l, r = edge(keys, y); x = round(l + .33 * (r - l))
                if (x, y) in c: c[x, y] = pulse(t - y); c[x + 1, y] = 'w'
        a = ARM[fr.i] if walk else 0
        front = over(ring(c), ring(limb(-2, -9 + b, -2 + a, -5 + b, 3, 'bnn', 'oow')))
        if lv > 1: front.update(rows(-7, -11 + b, '''
.kkkkkkkkkk.
knbbyknnbbnk
kbnkkbybkknk
..kkkkkkkkk.''' if lv == 2 else '''
.kkkkkkkkkkk.
knbbyknnbybnk
kbnkkbybkknnk
.kkkkkkkkkkk.'''))
    glow = {}
    if fr.dir != 'up': front = {p: c for p, c in front.items() if p not in head}
    if lv == 3:                                                                       # the light leaves the hem, and lies on the grass
        glow = crumbs(fr, t, {'down': ((-11, -1), (10, 0), (-9, 1), (9, 1)), 'up': ((-10, 1), (9, 1), (-3, 4), (5, 4)), 'right': ((-13, 0), (-10, 2), (-7, 3), (-13, -2))}[fr.dir], 'Wybbn')
        ground = {(x, y): 'l' for x in range(-15, 16) for y in range(-2, 6) if (x / 14.5) ** 2 + ((y - 1.5) / 3.4) ** 2 <= 1 and (x - y * 3 + (t // 4) * 3) % 9 < (5 if abs(x) < 11 else 3) and (y + x // 5) % 2}
    return Look(body, behind, plug(over(front, cr)), glow, ground)
