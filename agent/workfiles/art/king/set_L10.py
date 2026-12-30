# set_L10.py: the shadow full of people: he walks alone in white and gold, but his shadow on the grass is a crowd with spears, a ladder and flags, and they do what he does a beat late
from parts3_L10 import *
NAME = 'the shadow full of people'
LINE = 'He is alone, but his shadow is a crowd with flags.'
LEVELS = ('two people walk beside him, only in his shadow; when he stands they lift their arms',
          'a troop with spears, a ladder and a red flag; the little gold people of his crown hold hands',
          'a host with a rider and a cart; their flags lie in colour on the grass, and all go up one after the other when he stops')
A, B = .8, .6                                         # the evening sun stands low in front of him: a thing h high throws its shadow h * A to the right and h * B up the picture
def seg(x0, y0, x1, y1, r0, r1=None):
    r1 = r0 if r1 is None else r1; dx, dy = x1 - x0, y1 - y0; q = dx * dx + dy * dy or 1
    def f(u, h): s = max(0, min(1, ((u - x0) * dx + (h - y0) * dy) / q)); return math.hypot(u - x0 - s * dx, h - y0 - s * dy) <= r0 + (r1 - r0) * s
    return f, (min(x0, x1) - max(r0, r1), min(y0, y1) - max(r0, r1), max(x0, x1) + max(r0, r1), max(y0, y1) + max(r0, r1))
def oval(x, y, a, b): return (lambda u, h: ((u - x) / a) ** 2 + ((h - y) / b) ** 2 <= 1), (x - a, y - b, x + a, y + b)
def box(x0, y0, x1, y1): return (lambda u, h: x0 <= u <= x1 and y0 <= h <= y1), (x0, y0, x1, y1)
def throw(fx, fy, prims):                             # what stands at fx, fy, laid on the grass
    o = {}
    for (f, (a, b, c, d)), col in prims:
        b = max(0, b)
        for y in range(math.floor(fy - d * B) - 1, math.ceil(fy - b * B) + 2):
            for x in range(math.floor(fx + a + b * A) - 1, math.ceil(fx + c + d * A) + 2):
                k = 0
                for i in (-.33, 0, .33):
                    for j in (-.33, 0, .33): h = (fy - y - j) / B; k += h >= 0 and f(x + i - fx - h * A, h)
                if k >= (4 if col == 'n' else 3): o[x, y] = col
    return o
def cloth(x, h, w, t, fly, lag, tall=6.):                # a flag from its pole at x, h: it flies to the left of the pole when they run, hangs when they stand
    wv = lambda u, h: 1.1 * math.sin(2 * pi * ((x - u) / 9 - 4 * t / N + lag)) * (x - u) / w
    return (lambda u, v: x - w <= u <= x and h - tall <= v - wv(u, v) - fly * 0 <= h), (x - w, h - tall - 2, x, h + 2)
def folk(kind, t, lag, walk, up, s=1.):               # one of them: legs, trunk, head and what he carries. up 0..1: arms and tools go up
    st = 2 * pi * (4 * t / N - lag); step = 2.2 * math.sin(st) if walk else 0; bob = (.8 if math.sin(2 * st) > .2 else 0) if walk else 1.6 * up * (up < .95) ; q = []
    q += [(seg(-1.4, 4, -1.6 + step, 0, 1.2), 'n'), (seg(1.4, 4, 1.6 - step, 0, 1.2), 'n'), (seg(0, 4.5 + bob, 0, 8 + bob, 3.2, 2.8), 'n'), (oval(0, 13 + bob, 3.6, 3.7), 'n')]
    hy = 7 + bob + 8 * up; hx = 5.2 - .6 * up
    if kind in ('spear', 'flag', 'banner', 'fork'): 
        q += [(seg(2, 8 + bob, hx, hy, 1.1), 'n'), (seg(-2, 8 + bob, -4.6, 5 + bob + (9 * up if kind != 'fork' else 0), 1.1), 'n')]; top = hy + {'spear': 13, 'flag': 14, 'banner': 17, 'fork': 11}[kind]
        q.append((seg(hx, max(0, hy - 7), hx, top, .75), 'n'))
        if kind == 'spear': q.append((seg(hx, top - 3, hx, top + 1, 1.7, .4), 'n'))
        if kind == 'fork': q += [(seg(hx - 2.4, top, hx + 2.4, top, .8), 'n'), (seg(hx - 2.4, top, hx - 2.4, top + 3, .8), 'n'), (seg(hx + 2.4, top, hx + 2.4, top + 3, .8), 'n')]
        if kind in ('flag', 'banner'): return q, (hx - .7, top, 9 if kind == 'flag' else 12, 7 if kind == 'flag' else 8)
    elif kind == 'ladder':
        q += [(seg(2, 8 + bob, 4.6, 9 + bob + 4 * up, 1.1), 'n'), (seg(-2, 8 + bob, -4.6, 6 + bob + 8 * up, 1.1), 'n')]; b = 3 + 5 * up
        q += [(seg(5, b, 5, b + 20, .7), 'n'), (seg(9.4, b, 9.4, b + 20, .7), 'n')] + [(seg(5, b + z, 9.4, b + z, .75), 'n') for z in (3, 8, 13, 18)]
    elif kind == 'child':
        q = [(seg(-1, 2, -1 + step * .7, 0, 1), 'n'), (seg(1, 2, 1 - step * .7, 0, 1), 'n'), (seg(0, 3 + bob, 0, 5 + bob, 2.4), 'n'), (oval(0, 9 + bob, 3, 3), 'n'), (seg(2, 5 + bob, 4.4, 4 + bob + 7 * up, 1), 'n'), (seg(-2, 5 + bob, -4.4, 4 + bob + 7 * up, 1), 'n')]
    else: q += [(seg(2, 8 + bob, 5.4, 5 + bob + 10 * up, 1.2), 'n'), (seg(-2, 8 + bob, -5.4, 5 + bob + 10 * up, 1.2), 'n')]
    return q, None
def rider(t, lag, walk, up, face=-1):                 # a man on a horse; the horse rears a little when the arms go up
    st = 2 * pi * (4 * t / N - lag); s = 2.4 * math.sin(st) if walk else 0; b = (1.2 * (math.sin(st) > 0) if walk else 0); r = 4 * up; F = face
    P = [(seg(-5 * F, 8 + b, 5 * F, 8 + b + r, 3.3), 'n'), (seg(-5 * F, 7, -5.5 * F + s, 0, 1.3), 'n'), (seg(-3.5 * F, 7, -3 * F - s, 0, 1.3), 'n'), (seg(4 * F, 8 + r, 5 * F + s + r * .6 * F, r * 1.2, 1.3), 'n'), (seg(6 * F, 8 + r, 7 * F - s + r * F, r * 1.6, 1.2), 'n'),
         (seg(6 * F, 9 + b + r, 9.5 * F, 15 + b + r, 2.3, 1.7), 'n'), (seg(9.5 * F, 15 + b + r, 13 * F, 13 + b + r, 1.8, 1.2), 'n'), (seg(-8 * F, 9 + b, -10.5 * F, 4 + b, 1.3), 'n'),
         (seg(0, 11 + b, -.5 * F, 15 + b + r * .5, 2.7), 'n'), (oval(-.5 * F, 20.5 + b + r * .5, 3.4, 3.4), 'n'), (seg(-1, 15 + b, -5.5, 14 + b + 4 * up, 1.1), 'n'), (seg(-5.5, 9 + b + 4 * up, -5.5, 30 + b + 3 * up, .8), 'n')]
    return P, (-6, 30 + b + 3 * up, 11, 8)
def cart(t, walk):
    a = 2 * pi * 2 * t / N if walk else .4; b = .6 * (t % 6 < 2) if walk else 0; Q = [(box(-8, 6 + b, 7, 10 + b), 'n'), (seg(7, 8 + b, 13, 6, .8), 'n')]
    for x, r in ((-4, 4.4), ): Q += [((lambda u, h, x=x, r=r: r - 1.5 <= math.hypot(u - x, h - r) <= r + .4, (x - 5, 0, x + 5, 10)), 'n')] + [(seg(x, r, x + cos(a + k * pi / 2) * r, r + sin(a + k * pi / 2) * r, .6), 'n') for k in range(4)]
    return Q + [(oval(-4, 12 + b, 3.4, 3.2), 'n'), (oval(2.5, 12 + b, 3.2, 2.6), 'n')]
#        who walks where round him (their feet), by the way he goes: they are behind him. (kind, x, y, beat late)
CROWD = {
 'down': {1: (('man', -25, -1, .2), ('man', 13, 0, .3)),
          2: (('ladder', 8, -11, .25), ('spear', -22, -9, .3), ('flag', -29, 0, .2), ('spear', 12, -1, .15), ('child', -20, 3, .35)),
          3: (('rider', -13, -20, .3), ('ladder', 6, -16, .3), ('banner', 15, -11, .25), ('spear', -29, -11, .2), ('flag', -21, -4, .35), ('man', 6, -5, .2), ('fork', 13, 2, .1), ('cart', -23, 7, 0), ('child', -11, 6, .4))},
 'up': {1: (('man', -24, 5, .2), ('man', 12, 5, .3)),
        2: (('spear', -26, 3, .3), ('flag', 13, 4, .2), ('ladder', -18, 11, .25), ('spear', 1, 13, .15), ('child', 13, 13, .35)),
        3: (('banner', -25, 0, .3), ('rider', 15, 3, .25), ('spear', -29, 9, .2), ('ladder', -18, 10, .3), ('flag', 5, 10, .35), ('fork', -8, 14, .1), ('cart', -21, 18, 0), ('man', 4, 17, .2), ('child', 14, 15, .4))},
 'right': {1: (('man', -25, -2, .2), ('man', -21, 6, .3)),
           2: (('spear', -19, -8, .3), ('flag', -29, -3, .2), ('ladder', -19, 3, .25), ('spear', -28, 9, .15), ('child', -12, 9, .35)),
           3: (('rider', -15, -13, .3), ('banner', -29, -10, .2), ('spear', -19, -4, .2), ('ladder', -29, 1, .3), ('flag', -19, 6, .35), ('cart', -23, 15, 0), ('man', -7, 11, .2), ('child', 2, 9, .4))},
 'left': {1: (('man', 11, -3, .2), ('man', 13, 6, .3)),
          2: (('spear', 6, -9, .3), ('flag', 14, -4, .2), ('spear', 7, 3, .25), ('ladder', 13, 8, .15), ('child', 2, 9, .35)),
          3: (('banner', 13, -12, .2), ('rider', 5, -10, .3), ('spear', 14, -3, .2), ('ladder', 9, 4, .3), ('flag', 15, 9, .35), ('fork', 4, 10, .1), ('cart', 12, 18, 0), ('child', -4, 10, .4))}}
def cheer(t, n): return keys(t, (3 + n * .7, 0), (6 + n * .7, 1), (12.5 + n * .5, 1), (15 + n * .5, 0)) if n < 12 else 0
def shadow(fr, lv, t):
    walk = fr.act == 'walk'; o = {}; fl = {}
    def lay(px):
        for p in rim(px):
            if p not in px and p in o: o[p] = 'k'; fl.pop(p, None)
        o.update(px)
        for p in px: fl.pop(p, None)
    lots = sorted(CROWD[fr.dir][lv], key=lambda a: a[2])
    for n, (kind, x, y, lag) in enumerate(lots):
        up = 0 if walk else cheer(t, n * (1.6 if lv == 1 else 1 if lv == 2 else .7)); fg = None
        if kind == 'rider': q, fg = rider(t, lag, walk, up, {'right': 1, 'left': -1, 'down': -1, 'up': 1}[fr.dir])
        elif kind == 'cart': q = cart(t, walk)
        else: q, fg = folk(kind, t, lag, walk, up)
        lay(throw(x, y, q))
        if fg:
            hx, top, w, tall = fg; c = throw(x, y, [(cloth(hx, top, w, t, 1, lag, tall), 'r')]); col = 'rw' if n % 2 == 0 or lv == 2 else 'so'
            lows = {}
            for (a, b) in c: lows[a] = max(lows.get(a, -99), b)
            c = {(a, b): col[b == lows[a]] for a, b in c}; o.update(c)
    king = [(seg(-2, 4, -2, 0, 1.4), 'n'), (seg(2, 4, 2, 0, 1.4), 'n'), (seg(0, 4, 0, 9, 6 if lv > 1 else 5, 3.6), 'n'), (oval(0, 15, 6, 5.4), 'n'), (box(-6, 18, 6, 22), 'n')] + [(seg(x, 21, x, 25, 1.3), 'n') for x in (-5, 0, 5)]
    lay(throw(0, 0, king)); return inside(o)
CROWN = {1: '''
.WW...ss...so.
.so...so...ou.
s.o..s.o..o.u.
.ssssssooooo..
..ss.ssoo.oo..
.ssssssoooooo.
ouuuuuuuuuuuuw'''}
def dress(fr, level, t):
    lv, d = level, fr.dir; f = side(fr, t); body = stack(boots(f, 'WWy', 'sso', 'WWy', 'Wyy')); body.update(headpx(f)); body = mirror(body) if d == 'left' else body
    return Look(close(body), ground=shadow(fr, lv, t))
