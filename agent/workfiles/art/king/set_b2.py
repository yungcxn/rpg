# set_b2.py: set_b mended (the user 2026-12-30: the sash "its not clear from where, both strands could flow behind him, one on the left one on the right"): one knot at the small of his back, over the cape, both ends start there. the sash: a slim prince in white, a violet sash whose end flies, a navy cape on one shoulder, a tall narrow crown
from parts_a import *
NAME = 'the sash, mended'
LINE = 'A slim prince in a white uniform: a broad violet sash runs over his chest to one knot at the small of his back, and both its ends flow behind him, one to the left, one to the right.'
LEVELS = ('White uniform, the sash knotted behind him, two short ends, a short cape on one shoulder.',
    'Both ends are long and flow, gold cords and an epaulette, the cape reaches his boots.',
    'Capes from both shoulders with gold edges, the sash tied over them; two long silk ends with a sheen that runs along them and sparks at the fringe; the tall crown lights his hair.')
CROWN = {1: '''
......kk......
.....kWsk.....
.k...ksuk...k.
kWk.kWssuk.kuk
ksk.ksssuk.kuk
ksskWssssuksuk
ksssssipsoosuk
kWsssippnsoouk
kkWsssppsooukk
.kkuuooouuukk.
...kkkkkkkk...''', 2: '''
......kk......
.....kWsk.....
.....ksuk.....
.k..kWssuk..k.
kWk.ksssuk.kuk
kskkWkssukskuk
ksskskssuksouk
kssssssssoosuk
kWsssWiipsoouk
kssbsipppsbouk
kWssssppnsoouk
kkWssssssooukk
.kkuuooouuukk.
...kkkkkkkk...''', 3: '''
......kk......
.....kWyk.....
.....kyyk.....
.....kWsk.....
....kWssuk....
.k..ksssuk..k.
kWkkksssukkkyk
kykWkWssukskyk
ksskskssuksouk
kWssssssssoouk
kssssWiipsoouk
kWbsWiippnsbuk
kssssippnsoouk
kuuuuuuuuuuuwk
kkWssssssooukk
.kkuuooouuukk.
...kkkkkkkk...'''}
CHEST = {1: '''
...kksssssukk...
..kWWWWWWipknk..
.kWWWWWWippknbk.
.kWkWWWippkbnbk.
.kWkWWippWkbnnk.
.kykWippWykbnnk.
.kokippWkyknnnk.
..kkssssuukksuk.''', 2: '''
...kksssssukk...
.kkssWWWWipkbkk.
kWssuWWWipkbnbnk
ksusuWWippkbnbnk
.kWksssippkbnnnk
.kykWippWskbnnnk
.kokippyWykbnnnk
..kkssssuukbnnnk''', 3: '''
...kksssssukk...
.kkssWssWipsskk.
kWssuWWWipksssuk
ksusuWsippkusuuk
.kWksssippWskyk.
.kykWippWsWkyyk.
.kokippssyykyok.
..kkssssuuuuku..'''}
BACK = {1: '''
....kksssukk....
..knkWWWWWWWkk..
.kbnkipWWWWWWyk.
.kbnbkpiWWWWWyk.
.kbnnkppiWWWkyk.
.kbnnkWppiWWkyk.
.knnnkWWppiWkyk.
.knnnkyWWppikok.
..kuskksssuukk..''', 2: '''
....kksssukk....
.kkbkWWWWWWsskk.
kbnbnkipWWWssuuk
kbnbnkppiWWusuuk
kbnnnkWppiWWkyk.
kbnnnnkWppiWkyk.
kbnnnnkWWppikyk.
kbnnnnkyWWppkok.
kbnnnnkkssuukk..'''}
SIDE = {1: '''
...ksssuk..
..kyWWWWWk.
..kyWWWipk.
..kyWWippk.
..kyWippWk.
..kyippWyk.
..kippWWyk.
..kssssuuk.''', 2: '''
...ksssuk..
..kyWWWWWk.
..kyWWWipk.
..kyWWippk.
..kyWipssk.
..kyippWsk.
..kippWWyk.
..kssssuuk.'''}
SIDE[3] = SIDE[2]
def crown(fr, lv, t, b):
    d = fr.dir; px = rows(-7, 0, CROWN[lv]); h = len(CROWN[lv].split())
    if lv > 1: px = glint(px, t, 14, 2 if lv == 2 else 1.7, 1 + lv - 1)
    if d == 'up': px = {p: {'i': 'y', 'p': 'b'}.get(c, c) for p, c in px.items()}
    return move(px, {'down': 0, 'up': 0, 'right': -1, 'left': 1}[d], -16 - h + b)
def tail(lv, t, walk, n, lift, ph):                                       # the free end of the sash from 0,0 to the left: a flat silk band that turns over, light on its face, dark on its back, cut slanting with a gold edge
    k = 2 * math.pi; f = 4 if walk else 2; px = {}
    at_ = lambda i: (lift - .1 if walk else lift + .08) * i + (1.9 if walk else 1.7) * min(1, i / 5) * math.sin(k * (t / N * f + ph) - i * .56)
    ys = [round(at_(i)) for i in range(n)]
    for i in range(1, n): ys[i] = max(ys[i - 1] - 1, min(ys[i - 1] + 1, ys[i]))
    for i, y in enumerate(ys):
        u = (i + 2) / 8 + ph; back = int(u) % 2 and 10 < i < n - 6; edge = abs(u % 1 - (0 if u % 1 < .5 else 1)) < .13 and 9 < i < n - 6
        h = 2 if edge or i < 8 or n < 10 and i < 4 else 3 if i < 12 else 4; sheen = lv == 3 and abs((t * 1.6 - ph * 10) % (n + 8) - i) < 1.6
        for j in range(h):
            c = ('p' if j < 1 else 'n') if back else ('W' if sheen else 'i') if j < (1 if i < 8 else 2) else 'p'
            if i > n - 5 and j >= (n - i) * 1.3 - .3: continue
            if i > n - 6 and j + 1 >= (n - i) * 1.3 - .3: c = 's' if j < 3 else 'u'
            px[-i, y + j] = c
    return inked(px), (1 - n, ys[-1])
KNOT = '''
.kkkk.
kiippk
kpnnpk
kippnk
.kkkk.'''
ENDS = {1: ((9, .5, 0), (8, .62, .35)), 2: ((17, .1, 0), (15, .24, .35)), 3: ((23, .04, 0), (20, .2, .35))}   # length, fall, phase: the first is the near one from the side, the left one from the front
def end(lv, k, t, walk, more=0, up=0., near=0): n, lift, ph = ENDS[lv][k]; return tail(lv, t, walk, n + more, lift - up, .1 if near else ph)   # near: from the side they run beside each other
NAVY = 'bbnnnbbnnnnn'
def cape(y0, y1, left, right, t, walk, amp=1., gold=True, pat=NAVY):
    px = drape(y0, y1, left, right, pat); s = set(px)
    if gold:
        for x, y in rim(px, 1, lambda x, y: y > y0 + 3): px[x, y] = 's' if (x + 1, y) in s and x < (curve(left, y) + curve(right, y)) / 2 + 2 else 'u'
    k = 2 * math.pi; m, w = (curve(left, y1) + curve(right, y1)) / 2, max(1, (curve(right, y1) - curve(left, y1)) / 2)
    px = {(x, y - round(1.7 * ((x - m) / w) ** 2 * max(0, (y - y0 - 2) / (y1 - y0 - 2)))) if y1 - y0 > 6 and w > 4 else (x, y): c for (x, y), c in sorted(px.items(), key=lambda q: q[0][1])}
    return inked(rowshift(px, lambda y: amp * (1.1 if walk else .6) * math.sin(k * t / N * (4 if walk else 1) - (y - y0) * .4) * max(0, (y - y0 - 3) / (y1 - y0))))
def leg(x0, sx, lift, far):                                               # white breeches, black boots, from the hip to the foot in profile
    px = {}; W, y_ = ('y', 'b') if far else ('W', 'y')
    for i in range(5):
        x = x0 + round(sx * i / 4); y = -4 + i - (lift if i > 2 else 0)
        for j, c in enumerate((W, W, y_) if i < 3 else ('n', 'n', 'k') if far else ('b', 'n', 'n')): px[x + j, y] = c
        if i == 4: px[x + 3, y] = 'n'
    return inked(px)
def arm(sx, lv):
    px = {}
    for i in range(6):
        x = -2 + round(sx * i / 5 * .8)
        for j, c in enumerate('WWb' if i < 5 else 'ook'): px[x + j, -9 + i] = c
    if lv > 1: px.update({(-3, -10): 's', (-2, -10): 's', (-1, -10): 'u', (0, -10): 'u', (-3, -9): 's', (-1, -9): 'u'})
    return {**px, **{p: 'k' for p in ((x, y + 1) for x, y in px if y == -4)}}
def spark(t, at0, d, walk):                                               # level 3: gold sparks the fringe shakes off
    px = {}; vx, vy = SPEED[d] if walk else (0, 0)
    for i in range(3):
        a = (t + i * 8) % N
        if a > (3 if walk else 6): continue
        x, y = at0; x = round(x - vx * .45 * a - (0 if walk else a * .4) + i); y = round(y - vy * .3 * a + a * .6 + i - 1)
        px.update(rows(x, y, ('sW\nus', '.s\nsu\n.k', 'su\n.k', 's\nk')[a // (1 if walk else 2)]))
    return clip(px)
def dress(fr, lv, t):
    walk = fr.act == 'walk'; br = 0 if walk or t % 12 not in (7, 8, 9, 10) else 1; b = fr.bob + br; d = fr.dir; hd = headpx(fr)
    if lv == 3: hd = {p: 'o' if c == 'u' and fr.part.get(p) == 'hair' and p[0] < 1 and p[1] < fr.head[2] + 8 else c for p, c in hd.items()}
    hd = move(hd, 0, br); cr = crown(fr, lv, t, b); gl = {}; behind = {}; front = {}; i = fr.i; far = {}
    if d in ('down', 'up'):
        s = 1 if d == 'down' else -1; body = {}
        for side, ph in ((-1, 0), (1, 3)):
            j = (i + ph) % 6; dy = (1, 0, -1, -1, -1, 0)[j] if walk else 0; dy = dy if d == 'down' else -dy if dy < 0 else 0
            x = -4 if side < 0 else 0
            body.update(move(rows(x - 1, -4, '.kWWyk.\n.kWWyk.\n.kWyyk.\n.kbnnk.\n.kkkkk.'), 0, dy))
        g = (CHEST if d == 'down' else BACK).get(lv, BACK[2]).split(); body.update(move(rows(-8, -4 - len(g) + (1 if d == 'down' else 1), '\n'.join(g)), 0, b))
        T = {}; kx = -2 if d == 'down' else 1
        for k in (0, 1):
            p, e = end(lv, k, t, walk, 3 if d == 'down' else 1, .1 if walk and d == 'down' and lv > 1 else 0)
            if k == (d == 'down'): p = mirror(p); e = (-1 - e[0], e[1])
            T.update(move(p, kx, -6 + b)); gl.update(spark(t, (e[0] + kx, e[1] - 5), d, walk) if lv == 3 and k == 0 else {})
        if d == 'down':
            if lv == 2: front = move(cape(-9, 0, ((-9, 3), (0, 3)), ((-9, 5), (-6, 7), (0, 9)), t, walk, 1, True, 'bnnbn'), 0, b)
            if lv == 3: behind = cape(-9, 1, ((-9, -6), (-5, -8), (1, -10)), ((-9, 5), (-5, 7), (1, 10)), t, walk, 1, True, 'bbnnkkkkkkkknnnn')
            behind = {**T, **behind}
        else:
            if lv == 2: front = move(cape(-11, 0, ((-11, -5), (-8, -8), (0, -10)), ((-11, -4), (0, -3)), t, walk, 1, True, 'bbnnbn'), 0, b)
            if lv == 3:
                front = {**cape(-11, 1, ((-11, -5), (-9, -7), (-3, -9), (1, -11)), ((-11, 4), (-9, 6), (-3, 8), (1, 10)), t, walk, 1, True, 'bbbnnbbbnnnbbnnnn')}
                front.update(move({(x + i, y): c for i in range(7) for y in (-10 + i * 4 // 6,) for x, c in ((-6, 'i'), (-5, 'p'), (-4, 'n'))}, 0, b))
                front.update(move(rows(-8, -12, '....ksssssuuk...\n.kksusssuusukk..\n.ksusukkkkusuuk.\n.kukuk....kukuk.'), 0, b))
            front.update(T); front.update(move(rows(-1, -8, KNOT), 0, b))
        return _end(body, behind, {**front, **hd, **cr}, gl)
    if d == 'left':
        r = at(fr.act, 'right', t); q = _side(r, lv, t, walk, br); near = {}
        if lv < 3: near = mirror(cape(-10, {1: -4, 2: 0}[lv], ((-10, -4), (-4, -5 - lv), (0, -8)), ((-10, -1), (-7, -1), (0, -2)), t, walk, .8)); near = move(near, 0, b if lv == 1 else 0)
        return _end(mirror(q[0]), mirror(q[1]), {**near, **mirror(q[3]), **hd, **cr}, mirror(q[2]))
    B, H, G, F = _side(fr, lv, t, walk, br); return _end({**B, **F}, H, {**hd, **cr}, G)
def _side(fr, lv, t, walk, br):
    b = fr.bob + br; i = fr.i; near, fr_ = (STRIDE[i], STRIDE[(i + 3) % 6]) if walk else (0, 1); g = {}
    body = {**leg(-1, fr_, LIFT[(i + 3) % 6] * walk, True), **leg(-2, near, LIFT[i] * walk, False), **move(rows(-6, -11, SIDE[lv]), 0, b), **move(arm(-near if walk else 0, lv), 0, b)}
    w = 2 if walk else 0
    behind = {1: lambda: cape(-10, -2, ((-10, -4), (-2, -8 - w)), ((-10, 0), (-2, -1)), t, walk), 2: lambda: cape(-10, 0, ((-10, -4), (-5, -6 - w), (0, -8 - 2 * w)), ((-10, 0), (0, -1)), t, walk),
        3: lambda: cape(-10, 1, ((-10, -5), (-5, -8 - w), (1, -13 - 2 * w)), ((-10, 0), (1, -1)), t, walk, 1.2)}[lv]()
    p, e = end(lv, 0, t, walk, 0, (0, 0, .02, -.06)[lv] + .1 * walk); q, _ = end(lv, 1, t, walk, (0, -1, -3, -3)[lv], (0, .75, .56, .44)[lv], 1)
    if lv == 3: g = spark(t, (e[0] - 4, e[1] - 6), 'right', walk)
    return body, {**move(q, -5, -8 + b), **behind}, g, {**move(p, -4, -7 + b), **move(rows(-7, -9, KNOT), 0, b)}
def _end(body, behind, front, glow): return seal(Look(body, behind, front, clip(glow)))
