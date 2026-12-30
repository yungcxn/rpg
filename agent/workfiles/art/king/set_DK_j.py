# set_DK_j.py: the melting gold. the gem king's crown runs down over him: gold, then rust, then black; it hangs in long drops and sets hard, his stones have slid down to where his eyes were
from parts_i import *
import set_j
NAME = 'the melting gold'; FLOATS = True
LINE = 'His crown melts and runs down over him, gold first and black where it sets; two of its stones sit where his eyes were.'
LEVELS = ('The crown sags, gold runs over one eye and a shoulder; a ruby has slid down into its place.', 'A mask of gold with a ruby and a sapphire for eyes, a short mantle of drops that keep falling.', 'Nothing of him is left outside: a gold face with its mouth run open, a cape of long black drops, a pool he stands in.')
C = {1: (-7, -24, '''
..kk......kk..
.kssk.kk..ksk.
.ksok.ksk.ksok
kWsok.ksokksok
kssskkssokssuk
ksWsssssssossk
ksssosssssosuk
kossussosssouk
.kkkkkkkkkkkk.'''), 2: (-8, -25, '''
..kk............
.kssk......kk...
.kssk..kk..kskk.
.kWsk.kssk.kssk.
kkssk.kssokkssok
kWssskkssookssok
ksWsssssssssssok
kssssossssosssuk
kosssussssousouk
.kkkkkkkkkkkkkk.'''), 3: (-9, -27, '''
...kk.............
..kssk.......kk...
..kssk...kk..kskk.
..kWsok.kssk.kssk.
.kkWsok.kWsokkssok
.kssskkkkWsskkssok
kksWssskssssssssok
kssssssssssssssouk
kosssousssssousouk
.kkkkkkkkkkkkkkkk.''')}
def pour(cols, t, cool, sh=None, seed=0):                                             # single streams of gold, each inked: (x, width, first row, last row); below row cool it sets: rust, then black
    o = {}
    for n, (x, w, y0, y1) in enumerate(cols):
        ph = (n * 9 + seed) % 24; g = ((t + ph) % 24) / 24; y2 = y1 + round(1.6 * g); p = {}
        for y in range(y0, y2 + 1):
            c = min(3, max(0, (y - cool) / 2.2)); s = round(sh(y)) if sh else 0; wave_ = (y - y0 - (t + ph)) % 12 < 2
            for i in range(w):
                if y == y2 and w > 2 and i == w - 1: continue
                k = 'souwwkk'[min(6, int(c * 1.4) + (i * 2 + 1) // w + (w > 2 and i == w - 1))]
                p[x + i + s, y] = ('W' if c < .5 else 's' if c < 1.5 else 'u') if wave_ and i == 0 else k
        o.update(ring(p))
    return o
def falls(fr, t, spots, top, floor=1):                                                 # a drop lets go, falls, lies as a splash that turns black
    o = {}; g = {}; vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0)
    for j, x in enumerate(spots):
        a = (t + j * 24 // len(spots)) % 24
        if a < 4: y = round(top + (floor - top) * (a / 4) ** 2); o.update({(x, y - 1): 's', (x, y): 'o', (x + 1, y): 'u', (x, y + 1): 'w'})
        else:
            k = a - 4; px, py = round(x - vx * k), round(floor + j % 3 - vy * k)
            if not (-35 < px < 32 and -46 < py < 18): continue
            if k == 0: s = 's..s .osok ..uk.'
            elif k < 6: s = '.sso. osouk .kkk.'
            elif k < 13: s = '.uuw. wuwkk .kkk.'
            else: s = '.kwk .kk..'
            g.update(rows(px - 2, py, s))
    return o, g
def dark(fr):                                                                          # himself, gone to black
    return {p: {'W': 'w', 'o': 'w', 'e': 'w', 'u': 'w', 'r': 'n', 's': 'u'}.get(c, 'k') for p, c in fr.px.items()}
def crown(fr, lv, dx=0, dy=0): x0, y0, g = C[lv]; return rows(x0 + dx, y0 + dy + fr.bob, g)
MASK = {('down', 2): (-7, -16, """
ssssssssussouw
sssWsssssususw
ssskksssukkusw
sskkkkssukkkuw
sskerkssukkkuw
suskrussskkWyu
suskksssssubkw
susksssssoukuw
ssusssuossouw.
.ssuoskksouuw.
.ss.uokk.ouw..
.so..ok..ouw..
..u..ou..uw...
.....w....w..."""), ('down', 3): (-8, -18, """
ssssssssusssouuw
sWskksssssussouw
sskkkksssukkkuuw
sskkkkkssukkkkuw
susekkksssukkkuw
suserkkssssukkuw
sussrksssssukWyw
ssusuksssssuubnw
.sssuskkkssouuw.
.sssoskkkksouuw.
.ss.ookkkkso.uw.
.so..okkkko..uw.
..u..uokkou..w..
..w...ukku...w..
.......wu......."""), ('right', 2): (-7, -16, """
sssssssssssouw
ssusksssssussw
susnsksssukkuw
suknskssukkkuw
uuknsksssukWyw
wkkknskssusbnw
nknkuskssssouw
knnkwkkskkkuw.
kknnkkkskkkw..
.kkkkkkuskk...
.......u.ou...
.......w.w...."""), ('right', 3): (-7, -18, """
ssssssssssssouuw
susssksssssukkuw
susnsksssssukkkw
ouknsuksssukkkkw
ukknsuksssuWykuw
wknnsusksssybkuw
knnkuousssssuouw
knnkkuksskkkkuw.
kknkkwkssukkkw..
.kkkkkksoukkkw..
.......so.uku...
.......u...w....""")}
def mask(d, lv, t, dy):                                                               # what has set over his face; a shine runs down it, the stones wink
    x0, y0, g = MASK[d, lv]; o = rows(x0, y0 + dy, g); r = y0 + dy + (t % 24)
    for (x, y), c in list(o.items()):
        if c == 's' and r <= y + (x - x0) // 4 < r + 2 and x < 2: o[x, y] = 'W'
    if t % 24 in (9, 10):
        for p, c in list(o.items()):
            if c in 'ey' and d in ('down', 'right'): o[p] = 'W'
    return ring(o)
def top(lv, dx=0, dy=0): x0, y0, g = C[lv]; return {p: c for p, c in rows(x0 + dx, y0 + dy, g.strip().rsplit('\n', 1)[0]).items()}
def black(keys, hem=None, sw=None):                                                   # what has set hard: black with a thin sheen
    y0 = keys[0][0]; return ring(cloth(keys, 'k', ((.12, 2, 'n', y0 + 1), (.42, 1, 'w', y0 + 4), (.68, 1, 'n', y0 + 4)), hem, sw))
def nape(y, l, r): return ring(cloth(((y, l, r), (-10, l + 1, r - 1)), 'k', ((.2, 1, 'w', y + 3), (.32, 1, 'n', y + 1), (.85, 2, 'n', y + 2))))
def drips(n, lo, hi): return tails(*((i / n, (i + 1) / n, lo - (i * 5 % 3), hi) for i in range(n)))
def dress(fr, lv, t): return done(_dress(fr, lv, t))
def _dress(fr, lv, t):
    if fr.dir == 'left': r = _dress(at(fr.act, 'right', t), lv, t); return Look(*(mirror(q) for q in (r.body, r.behind, r.front, r.glow, r.ground)))
    b, walk, d = fr.bob, fr.act == 'walk', fr.dir; hv = ((0, 0, 1, 0, 0, 1)[fr.i] if walk else round(.5 + .5 * wave(t, 1))) if lv == 3 else b
    lag = lambda k: (wave(t, 4, -.25 * k) * 1.3 if walk else wave(t, 1, -.2 * k) * .8) * k ** 1.5; behind, body, front, pool = {}, {}, {}, {}
    if lv == 3:
        for x in range(-16, 16):
            for y in range(-2, 7):
                e = ((x + .5) / (14 + .8 * wave(t, 1))) ** 2 + ((y - 1.6) / 3.4) ** 2 + .13 * math.sin(x * 1.3)
                if e < 1: pool[x, y] = ('k' if y > 1 else 'w') if e > .82 else 'u' if e > .62 else 'W' if (x - y * 2 + t // 2) % 12 < 1 else 'o' if (x - y * 2 + t // 2) % 12 > 8 else 's'
    if d in ('down', 'up'):
        up = d == 'up'; me = dark(fr)
        if lv == 1:
            coat = black(((-10, -5, 4), (-7, -8, 7), (1, -9, 8)), drips(4, 1, -2), lag)
            hd = {p: c for p, c in me.items() if fr.part[p] in ('hair', 'face', 'ink') and p[1] <= fr.head[3]}; hd = {p: ('n' if c == 'u' and p[1] > -16 + b and up else 'k' if c == 'n' else c) for p, c in hd.items()}
            body = over(steps_dark(fr), coat, hd)
            col = [(-6, 3, -17, -7), (-2, 2, -17, -15), (3, 2, -17, -11)] if not up else [(-6, 2, -17, -9), (-2, 3, -17, -4), (3, 2, -17, -11)]
            front = over(pour([(x, w, p + b, q + b) for x, w, p, q in ((-7, 3, -9, -4), (4, 2, -9, -6))], t, -9 + b, None, 5), pour([(x, w, p + b, q + b) for x, w, p, q in col], t, -10 + b), ring(top(1, 0, b)))
            if not up: front.update(ring({(-5, -13 + b): 'e', (-4, -13 + b): 'r', (-5, -12 + b): 'r', (-4, -12 + b): 'w'})); front.update({(2, -12 + b): 'W', (3, -12 + b): 'y'} if t % 24 > 1 else {(2, -12 + b): 'w'})
        elif lv == 2:
            body = over(steps_dark(fr), nape(-16 + b, -7, 5) if up else {}, black(((-11, -6, 5), (-8, -9, 8), (-4, -9, 8), (1, -9, 8)), drips(5, 1, -4 if not up else -2), lag))
            sh = pour(((-9, 2, -9, -4), (-7, 3, -10, -7), (4, 3, -10, -5), (7, 2, -9, -7)), t, -8, None, 5)
            front = over(sh, mask('down', 2, t, b) if not up else pour([(x, w, p + b, q + b) for x, w, p, q in ((-7, 2, -16, -8), (-3, 4, -16, -2), (3, 2, -16, -10))], t, -9), ring(top(2, 0, b)))
        else:
            body = over(nape(-18 + hv, -8, 7) if up else {}, black(((-12, -7, 6), (-9, -9, 8), (-4, -10, 9), (2, -10, 9)), drips(6, 3, -3), lag))
            sh = pour(((-10, 2, -9, -3), (-8, 2, -10, -6), (6, 2, -10, -5), (8, 2, -9, -1)), t, -8, None, 5)
            front = over(sh, move(over(mask('down', 3, t, 0) if not up else pour(((-8, 3, -18, -8), (-3, 5, -18, 1), (4, 2, -18, -11)), t, -9), ring(top(3))), 0, hv))
    else:
        bk = (1.2 + wave(t, 4)) if walk else .5 + .5 * wave(t, 1); sr = lambda y: -bk * max(0, (y + 11) / 11) ** 1.5 * lv * .7; me = dark(fr)
        if lv == 1:
            hd = {p: ('k' if c == 'n' else c) for p, c in me.items() if fr.part[p] in ('hair', 'face', 'ink') and p[1] <= fr.head[3]}
            body = over(boots(fr, 'w', 'n'), black(((-11, -5, 2), (-7, -6, 3), (1, -10 - bk, 4)), drips(3, 1, -2)), hd)
            front = over(pour(((-5, 3, -10, -4),), t, -9, sr, 5), pour([(x, w, p + b, q + b) for x, w, p, q in ((-6, 2, -17, -11), (-3, 3, -17, -7), (2, 3, -17, -12))], t, -10 + b), ring(top(1, 0, b)), ring({(2, -14 + b): 'e', (3, -14 + b): 'r', (2, -13 + b): 'r', (3, -13 + b): 'w'}))
        elif lv == 2:
            body = over(boots(fr, 'w', 'n'), black(((-11, -5, 3), (-7, -7, 4), (1, -9 - bk, 4)), drips(4, 1, -3)))
            front = over(pour(((-8, 2, -7, -3), (-5, 3, -10, -4), (-1, 2, -10, -7)), t, -8, sr, 5), mask('right', 2, t, b), ring(top(2, 0, b)))
        else:
            body = black(((-13, -6, 4), (-9, -8, 5), (-4, -9, 5), (2, -11 - bk, 5)), drips(5, 3, -3))
            front = over(pour(((-9, 2, -6, -1), (-7, 3, -9, -4), (-3, 2, -10, -1), (0, 3, -10, -5)), t, -7, sr, 5), move(over(mask('right', 3, t, 0), ring(top(3, 1))), 1, hv))
    yb = {1: -16, 2: -16, 3: -18}[lv] + hv
    for (x, y), c in list(front.items()):
        if y == yb and c == 'k' and front.get((x, y - 1), 'k') != 'k' and front.get((x, y + 1), 'k') != 'k': front[x, y] = 'o' if x < -2 else 'u'
    drop, lie = falls(fr, t, {1: (5,), 2: (-8, 7), 3: (-14, 13, -4)}[lv] if d in ('down', 'up') else {1: (-6,), 2: (-9, 5), 3: (-16, 7, -10)}[lv], {1: -4, 2: -3, 3: -2}[lv], {1: 1, 2: 2, 3: 4}[lv])
    return Look(body, behind, front, drop, over(pool, lie))
def steps_dark(fr): return {p: {'u': 'w', 'w': 'n', 'k': 'k'}.get(c, 'w') for p, c in steps(fr).items()}
