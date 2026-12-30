# set_DK_e.py: the long king: his shadow at sunset stood up
from parts_e import *
NAME = 'the long king'
LINE = 'a shadow at sunset that stood up: thin, far too tall, arms to the ground, a small crown far up and two eyes; the dusk still glows in his hem'
LEVELS = ('half again as tall as a man, on long thin legs, arms down to the shins, a narrow torn coat; his eyes blink slowly',
          'taller, the coat has become long strips that wander like weed under water; his fingers reach the grass and draw dark furrows',
          'too tall for himself: the back folds over, the elbows stand above the shoulders like a spider, the head hangs down and looks at you; the evening burns along his edge')
def crown(lv, dirr):
    g = {1: 's.s.o sssoo uouou', 2: 's..s..o s.ssoso ssssooo uoruoru', 3: 's...s...o s.s.s.o.o sssssooou ssrssoruo .uouuouu.'}[lv]
    return rows(-(len(g.split()[0]) // 2), -len(g.split()), g)
def head(lv, d, t):                                   # hung at its crown rim: 0,0 the middle under the crown
    shut = t % 24 in ((5, 6), (13, 14), (20,))[lv - 1]; e = 'k' if shut else 's' if lv < 3 else 'W'; f = 'k' if shut else 's' if lv < 3 else 'o'
    if d == 'up': h = {1: 'nnkkk nkkkk nkkkk .kkk.', 2: 'nnkkk nkkkk nkkkk nkkkk .kkk.', 3: 'nnnkkkk nnkkkkk nkkkkkk nkkkkkk .kkkkk. ..kkk..'}[lv]
    elif d == 'down': h = {1: f'nkkkk n{e}k{e}k nkkkk .kkk.', 2: f'nkkkk n{e}k{e}k n{f}k{f}k nkkkk .kkk.', 3: f'nnkkkkk n{e}{f}k{e}{f}k nk{f}k{f}kk nkkkkkk .nkkkk. ..kkk..'}[lv]
    else: h = {1: f'nkkkk nkk{e}k nkkkk .kkk.', 2: f'nkkkk nkk{e}k nkk{f}k nkkkk .kkk.', 3: f'nnkkkkk nkkk{e}{f}k nkkkk{f}k nkkkkkk .nkkkk. ..kkkk.'}[lv]
    w = len(h.split()[0]); return {**rows(-(w // 2), 0, h), **crown(lv, d)}
def dusk(s, v, y, lit=.24):                           # black above, the evening red low down
    if y > -4: return 'r' if v < lit else 'w'
    if y > -9: return 'u' if v < lit else 'w' if v < .8 else 'k'
    if y > -14: return 'w' if v < .6 else 'k'
    return 'n' if v < lit or .5 < v < .64 else 'k'
def limb(pts, w0, w1, lit='n', n=80):
    c = curve(*pts); return ribbon(c, lambda s: w0 + (w1 - w0) * s, lambda s, v: ('u' if c(s)[1] > -5 else 'b' if s < .3 else lit) if v < .4 else 'w' if c(s)[1] > -9 else 'k', n)
def hand(x, y, f=1, lv=1, spread=0):                  # long fingers that hang
    g = {1: 'nk. n.k n.k', 2: 'nkk. n.kk n.kk n..k', 3: 'nnkk. n.kkk n.k.k u.w.w u...w'}[lv]; q = rows(-1, 0, g); q = q if f > 0 else {(-a, b): c for (a, b), c in q.items()}
    return move(q, round(x), round(y))
def strip(x0, y0, x1, y1, w, t, ph, n, a):            # a strip of the coat that wanders
    c = curve((x0, y0), (x0 + (x1 - x0) * .3 + a * .4 * wave(t, n, ph), y0 + (y1 - y0) * .35), (x0 + (x1 - x0) * .7 + a * .8 * wave(t, n, ph - .15), y0 + (y1 - y0) * .7), (x1 + a * 1.2 * wave(t, n, ph - .3), y1))
    return ribbon(c, lambda s: w * (.8 + .5 * s if s < .4 else 1 - (s - .4) * 1.62), lambda s, v: dusk(s, v, c(s)[1], .3))
def dress(fr, level, t):
    d, lv = fr.dir, level; go = fr.act == 'walk'; n = 2 if go else 1; w = lambda ph=0., k=1: wave(t, n * k, ph); side = d in ('right', 'left')
    top = (-24, -29, -31)[lv - 1]; hip = (-13, -15, -17)[lv - 1]; lean = lambda y: (1.6 if go else 1.1) * (.6, 1, 1.2)[lv - 1] * w(-.012 * y) * min(1, max(0, -y / 30)) ** 1.3 * 1.6
    P = lambda x, y: (x + lean(y), y); st = 1.0 if go else 0.; ls = []; gr = {}
    if not side:
        L = [(max(0, 2.2 * w(.0)) * st, -3), (max(0, -2.2 * w(.0)) * st, 3)]; sw = 1.5 * w(.1) * st; m = -1 if d == 'up' else 1
        legs = [limb([P(x * .5, hip), P(x * .9, hip / 2), (x, 0 - up)], 2.2, 1) for up, x in L]
        torso = ribbon(curve(P(0, top), P(-.4, (top + hip) / 2), P(0, hip + 3)), lambda s: (5.5, 6, 8)[lv - 1] * (1 - s) ** 1.5 + (3.2, 3.6, 3.6)[lv - 1] * s ** .5, lambda s, v: 'b' if v > .9 and s < .3 else 'n' if v > .8 or (.36 < v < .5) else 'k')
        k = {1: [(-1.5, -20, -3, -2, 4), (1.5, -20, 3, -4, 4)], 2: [(-1.5, -24, -4, 0, 3.6), (1.5, -24, 4, -2, 3.6), (0, -20, 0, -4, 3)], 3: [(-3, -28, -8, 1, 4.5), (3, -28, 9, 0, 4.5), (-1, -22, -3, 2, 4), (1, -22, 4, -1, 4)]}[lv]
        coat = [strip(*q, t, .17 * i, n, (1, 1.8, 2)[lv - 1]) for i, q in enumerate(k)]
        if lv == 1: A = [([P(-3, -23), P(-5.5, -16), P(-5 , -9 + sw)], 1), ([P(3, -23), P(5.5, -16), P(5, -9 - sw)], -1)]
        elif lv == 2: A = [([P(-3.5, -28), P(-8.5, -17), P(-8, -5 + sw)], 1), ([P(3.5, -28), P(8.5, -17), P(8, -5 - sw)], -1)]
        else: A = [([P(-4, -30), P(-10, -36 + sw), P(-12, -24), (-11 + w(.3), -6 + sw)], 1), ([P(4, -30), P(10, -35 - sw), P(13, -23), (12 + w(.6), -6 - sw)], -1)]
        arms = [stack(limb(p, 1.8, 1, n=120), hand(*p[-1], f, lv)) for p, f in A]
        hy = (-29, -34, -31)[lv - 1]; hx = round(lean(hy) * 1.15 + (w(.05) * 1.5 if lv == 3 else 0)); h = move(head(lv, d, t), hx, hy + (1 if lv == 3 and w(.2) > .5 else 0))
        neck = limb([P(0, top + 2), (hx, hy + 3)], 1.6, 1.6)
        ls = [*coat, *legs, torso, neck, *arms, h] if d == 'down' else [*legs, *arms, h, neck, torso, *coat] if lv < 3 else [*legs, *arms, h, torso, *coat]
        hands = [p[-1] for p, _ in A]
    else:
        f = 1; X = (4.5, 5.5, 6.5)[lv - 1] * st; a, b = X * w(0), -X * w(0); la, lb = max(0, w(.25)) * 2 * st, max(0, -w(.25)) * 2 * st
        P = lambda x, y: (x + .7 * lean(y), y)
        if lv == 3: spine = [P(-2, hip + 2), P(-4, -26), P(-1, -34), P(5, -36), P(9, -33)]; hx, hy = 10, -30
        else: spine = [P(-1, hip + 2), P(-2, (hip + top) / 2), P(0, top), P(2.5, top - 3)]; hx, hy = (4, top - 5) if lv == 1 else (5, top - 5)
        hx, hy = round(hx + .7 * lean(hy)), hy + (1 if lv == 3 and w(.2) > .5 else 0)
        legs = [limb([P(-1, hip), ((x - 1) * .5 + 1.5 * (l > .3), hip / 2 - l), (x - (0 if st else (-1.5 if i else 1.5)), -l)], 2.2, 1) for i, (x, l) in enumerate(((b, lb), (a, la)))]
        torso = ribbon(curve(*spine), lambda s: ((5.5, 6.5, 3), (5.5, 7, 3), (5.5, 8, 4))[lv - 1][int(min(2.9, s * 3))] if False else (3.4, 3.8, 4)[lv - 1] + 2 * sin(pi * min(1, s * 1.25)) - 2 * max(0, s - .7) / .3, lambda s, v: ('b' if s > .35 else 'n') if v < .14 else 'n' if .45 < v < .58 else 'k', 120)
        k = {1: [(-2, -21, -8, -1, 5)], 2: [(-2, -26, -13, -1, 5), (-2, -20, -7, 1, 4)], 3: [(-4, -31, -19, -4, 4.6), (-4, -25, -12, 0, 4.6), (-2, -19, -7, 2, 4)]}[lv]
        coat = [strip(x0, y0, x1 - go * lv, y1, wd, t, .17 * i, n, (1, 1.8, 2)[lv - 1]) for i, (x0, y0, x1, y1, wd) in enumerate(k)]; r = 3 * w(.5) * st
        def arm(r, far):
            o = 2 if far else 0
            p = {1: [P(o, -23), P(o - .5 + r * .3, -16), P(o + 1 + r, -9)], 2: [P(o, -28), P(o - 1 + r * .3, -17), P(o + 2 + r, -5)], 3: [P(o, -32), P(o - 1 + r * .4, -40 + far), P(o + 6 + r * .6, -24), P(o + 7 + r, -6)]}[lv]
            return stack(limb(p, 2, 1, n=120), hand(*p[-1], 1, lv)), p[-1]
        A1, h1 = arm(-r, 1); A2, h2 = arm(r, 0); ls = [*coat, A1, legs[0], legs[1], torso, move(head(lv, d, t), hx, hy), A2] if lv < 3 else [A1, *coat, legs[0], legs[1], torso, move(head(lv, d, t), hx, hy), A2]; hands = [h1, h2]
        if d == 'left': ls = [mirror(q) for q in ls]; hands = [(-1 - x, y) for x, y in hands]
    body = close(stack(*ls))
    if lv > 1 and go:                                 # furrows his fingers draw: short strokes, the older the shorter
        for h, (x, y) in enumerate(hands):
            for a in range(1, 8):
                if (t - a) % 6 not in ((0, 1, 2), (3, 4, 5))[h]: continue
                dx, dy = drift(fr, a)
                for j in range(lv):
                    for i in range(max(1, 6 - a)): gr[(round(x) - 1 + dx + i + j % 2 * 2, 2 * j - 1 + dy) if side else (round(x) - 1 + 2 * j + dx, dy + i + j % 2 * 2)] = 'n' if a < 4 else 'w'
        gr = {(x, y): c for (x, y), c in gr.items() if -20 < y < 20}
    return Look(body, ground=gr)
