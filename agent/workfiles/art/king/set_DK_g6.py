# set_DK_g6.py: DK_g4 as a hole that drinks: light lifts out of the grass, bends and falls into him; at 3 his cape hangs open on a deep inside, he bursts, and drinks it all back
from parts6_DK_g5 import *
from set_DK_g5 import left
NAME = 'the eclipse, drinking'
LINE = 'A man black as a hole, and all light is pulled into him.'
LEVELS = ('Threads of light lift out of the grass, bend and vanish at his edge.', 'His cape and his crown have cracks, and the light he drank shows in them.', 'The grass round him has gone dark and his cape hangs open on a deep inside. When he is full he bursts, the splinters stop in the air, and he sucks them all back in.')
FLOATS = True
# crowns as band and points: at 2 the points have cracked off, at 3 they hang loose over the band
CROWN = {1: ('''
......kk......
.....bkkk.....
b....bkkkk...k
bk...bkkkk..kk
bkk.kkkkkk.kkk
bkkkkkkkkkkkkk
bnkkkkkkkkkknk
bkkkknbkkkkknk
bnkkkkkkkkkkkk
.bybbbnnnnnnp.
..kkkkkkkkkk..''',), 2: ('''
.......kk.......
.......bkk......
......ybkk......
b.....ybkkk....k
yk....ybkkk...kk
ybk...ybkkk..kkk
ybkk.kybkkk.kkkk
.ykk.kkykkk.knk.''', '''
.yy.b.yW.yb.yby.
.ykkkkkkkkkkkkp.
.yknkkybkkkkknp.
.ykkkkkkkkkkkkp.
.Wyyybbbbbnnnnp.
..kkkkkkkkkkkk..'''), 3: ('''
b....
yk...
ybk..
ybkk.
.ybkk
.ybkk
.ykkk
..kk.''', '''
...k..
..yk..
..ybk.
.ybkk.
.ybkkk
.ybkkk
kybkkk
kkWykk
kkbykk
.kkkk.''', '''
....b
...bk
..kkk
.kbkk
.kbk.
kkbk.
kkkk.
.kk..''', '''
.y..k......k.kn.
.ykkkkkkkkkkkkn.
.ybkkkkkkkkkknp.
.WWyyyybbbbbnnp.
..kkkkkkkkkkkk..''')}
SEAT = {1: ((-7, -26),), 2: ((-8, -28), (-8, -20)), 3: ((-8, -27), (-3, -29), (3, -27), (-8, -19))}
CAPE = {('down', 1): [(-10, -6, 5), (-8, -7, 6), (-3, -8, 7), (-1, -8, 7)], ('down', 2): [(-10, -6, 5), (-8, -8, 7), (-3, -10, 9), (0, -11, 10)], ('down', 3): [(-11, -6, 5), (-9, -9, 8), (-4, -12, 11), (1, -14, 13)],
    ('up', 1): [(-12, -5, 4), (-9, -7, 6.6), (-3, -8, 7), (-1, -8, 7)], ('up', 2): [(-12, -5, 4), (-9, -8, 7), (-3, -10, 9), (0, -11, 10)], ('up', 3): [(-12, -5, 4), (-10, -9, 8), (-4, -12, 11), (1, -14, 13)],
    ('right', 1): [(-11, -5, 2), (-7, -6, 1), (-1, -9, 1)], ('right', 2): [(-11, -5, 2), (-7, -7, 2), (0, -12, 1)], ('right', 3): [(-11, -5, 3), (-7, -8, 2), (0, -15, 1)]}
CUTS = {1: ((.3, 1.4), (.72, 1.2)), 2: ((.2, 2.2), (.48, 1.6), (.78, 2.4)), 3: ((.16, 3.), (.4, 2.), (.62, 2.4), (.86, 3.2))}      # where the hem is torn, how deep
def hem(level, t, walk, side):                             # long torn blades between the cuts
    def f(u):
        s = .03 * math.sin(TAU * ((4 if walk else 1) * t / N + u)); return 1 - max(max(0, h + 1 - abs(u + s - c) * (22 if level == 3 else 18)) for c, h in CUTS[level][int(side and level > 1):])
    return f
CRACK = {('down', 2): ('''
...b.........
...y.........
...by........
.....y.......
....yW..b....
.....WW.y....
......Wyb....
.......W.....
......yWy....
......WWy....''', -6, -8), ('up', 2): ('''
.....b.......
.....y.......
....by.......
....y........
....Wb.......
.....W.......
.....Wy......
......W...b..
......Wyyy...
......WWy....
.....yWW.....
.....WWy.....''', -7, -11), ('right', 2): ('''
......b.
.....by.
.....y..
....Wy..
.b..W...
.yyWW...
...yWy..
...WW.b.
...yWyy.
..yWW...''', -9, -9), ('down', 3): ('''
..b..................
..by.................
...W.................
..yW.................
..Wyb................
.yW..................
.WW.b................
bWyyy..............b.
yWy...............by.
WWy...............yy.''', -11, -9), ('up', 3): ('''
.......b.............
......by.............
......W..............
.....yW..............
....yW...............
....WWb..............
.b.yWy.............b.
.yyWW.............yb.
..yWy.............y..
..WW.............yWb.
.yWW.............Wy..''', -11, -10), ('right', 3): ('''
.......b.
......by.
......W..
.b...WW..
.yy.yWy..
..yWWy...
..yWW.b..
.yWWyyy..
yWWy.....
.Wy......''', -12, -9)}      # one crack that grows out of the hem and branches, never two alike halves
def full(t, walk):                                    # the event of 3: how open the cape hangs, how far the cracks have run (0 hem, 1 crown), how bright, his chin, the crown's points
    if walk: return .7 + .12 * math.sin(TAU * t / 12), 0, .85 + .3 * math.sin(TAU * t / 12), 0, 0
    o = key(t, (0, .7), (4, .78), (8, .6), (10, .35), (11, .35), (13, 1.2), (16, 1.15), (20, .9), (22, .15), (23, .35)); run = key(t, (0, 0), (4, 0.), (9, 1.3), (11, 1.4), (12, 0.), (23, 0.))
    hot = key(t, (0, .7), (4, .8), (9, 1.5), (11, 1.7), (13, .1), (20, .2), (22, 1.3)); chin = 1 if t in (8, 9, 10, 22, 23) else -1 if 12 <= t <= 17 else 0
    lift = key(t, (0, 0), (8, 0), (10, -1), (12, 4), (16, 4.5), (20, 2), (22, -1), (23, 0)); return o, run, hot, chin, lift
def crowned(level, t, walk, lift, hot):
    P = [rows(x, y, g) for g, (x, y) in zip(CROWN[level], SEAT[level])]; o = {}
    if level == 1: return P[0]
    b = P[-1]; top = min(y for _, y in b)
    if level == 2:
        for p in P[:-1]: o.update(p)
        if hot < .7: b = {p: {'W': 'y', 'y': 'b', 'b': 'n'}.get(c, c) if p[1] < top + 2 else c for p, c in b.items()}
        return {**o, **b}
    lo = []
    for i, p in enumerate(P[:-1]):                    # they sway a beat apart, fly up when he bursts, and are pulled down hard
        dy = -lift * (.8, 1.25, 1.)[i] - .9 - .6 * math.sin(TAU * ((4 if walk else 2) * t / N + i * .3)); dx = (i - 1) * max(0, lift) * .6 - (1 if walk else 0)
        q = move(p, round(dx), round(dy)); o.update(q); lo.append(max(y for _, y in q))
    o = {**rim(o), **b}
    if hot > .3:                                      # light stands in the break between band and points
        for x in range(-6, 6):
            y = next((y for y in range(top + 2, top - 5, -1) if (x, y) in b and (x, y - 1) not in b), top) - 1
            if max(lo) >= top - 2 and o.get((x, y), 'k') == 'k': o[x, y] = 'W' if hot > 1. and -4 < x < 3 else 'y' if x < 2 or hot > 1. else 'b'
    return o
def depth(S, c, w, t, hot, low):                      # the inside of him seen through a gap: c(y) its middle, w(y) its half width: a lit lining, black, and far down one cold light
    o = {}
    for x, y in S:
        h = w(y); u = h - abs(x - c(y))
        if h < .6 or u < 0: continue
        r = math.hypot((x - c(low)) / .8, (y - low + 3) / 1.6)
        o[x, y] = 'W' if r < .75 * hot else 'y' if r < 1.3 * hot else 'b' if r < 1.75 * hot else ('W' if hot > 1.1 else 'y' if hot > .4 else 'n') if u < 1 and x < c(y) else ('y' if hot > 1.1 else 'b' if hot > .4 else 'n') if u < 1 else 'k'
    return o
SHARDS = {'down': ((.425, 22, 18, 2.4), (.365, 26, 10, 1.6), (.915, 21, 15, 2.1), (.075, 24, 11, 1.7), (.58, 19, 10, 1.6)), 'up': ((.09, 22, 18, 2.4), (.59, 21, 15, 2.1), (.44, 23, 12, 1.8), (.95, 20, 10, 1.6), (.37, 25, 10, 1.6)),
    'right': ((.455, 21, 18, 2.4), (.385, 25, 12, 1.8), (.945, 21, 14, 2.), (.085, 24, 10, 1.6), (.585, 19, 11, 1.7))}   # splinters: which way, how far, how long, how wide: one great one, one half of it, three shards; every side breaks its own way
def burst(t, d):                                         # out in three quick steps, they stand, they turn a little, they fall back in
    if not 11 <= t <= 21: return {}, 0
    o = {}
    for i, (a, far, L, w) in enumerate(SHARDS[d]):
        late = (0, 1.6, .5, .9, 2.4, 1.6, .3, 2.2, 1.)[i]
        k = 1 - (1 - min(1, max(0, t - 10.4 - late * .35) / 2.8)) ** 2 if t < 16 + late else 1 - min(1., (t - 15.4 - late) / 3.6) ** 2.4
        if k < .3: continue
        turn = .02 * math.sin((t - 13) * .7 + i) if 13 <= t < 17 else 0; b = a + (.18 * (1 - k) if t > 16 else 0); fast = t in (11, 12) or t > 17 + late
        x, y = math.cos(TAU * b) * far * k * 1.05, -6 - 5 * k - math.sin(TAU * b) * far * k * .95; o.update(sliver(x, y, b + turn, L * (1.35 if fast else 1), w * (.7 if fast else 1)))
    return o, 1
RENT = (-.6, -1.6, -1.8, -2.4, -3.2, -3.6, -2.8, -2.8, -3.6, -4., -4.6), (.4, 1, 2, 1.2, 2.2, 3.2, 3.2, 4.2, 3.4, 4.4, 5)      # from behind his cape is torn open from the nape to the hem: the two edges of it, row by row
def dress(fr, level, t, head):
    d, walk, b = fr.dir, fr.act == 'walk', fr.bob; side, up = d == 'right', d == 'up'; T = t % N; big_ = level == 3; ev = big_ and not walk
    OPEN, run, hot, chin, lift = full(T, walk) if big_ else (0, 1, .7, 0, 0); v = SPEED[d] if walk else (0, 0)
    TH = threads(level, d, walk); S0 = shape(CAPE[d, level]); DOOR = [h.door(S0, v) for h in TH]; AGE = [since(T, q[2]) for q in DOOR]; quiet = ev and 9 <= T <= 20      # where each thread goes in, and how long ago
    hit = max([max(0., 1 - a / 4) for a in AGE if a >= 0] or [0])
    if level < 3: chin = 1 if hit > .4 and not walk else 0; hot = .72 + .7 * hit
    swing = lambda y: (1.2 if walk else .7) * math.sin((TAU * t / 6 if walk else TAU * t / N) - y * .12) * min(1, max(0, (y + 9) / 9))
    draw = sum((-1 if x < 0 else 1) * (ease((a + 8) / 8) if a < 0 else 1 - ease(a / 2)) for (x, _, _), a in zip(DOOR, [since(T, q[2], 8) for q in DOOR]) if a < 2) if level < 3 and not walk else 0      # his whole hem is drawn towards the light that comes
    fling = max(0, OPEN - .62) * 3.4 if ev else 0
    K = [(y + (b if y < -5 else 0), l + (-fling + draw * (2.6 if draw < 0 else 1)) * max(0, y + 10) / 10, r + ((0 if side else fling) + draw * (1 if draw < 0 or side else 2.6)) * max(0, y + 10) / 10) for y, l, r in CAPE[d, level]]
    if walk and side: K = [(y - (1 if y > -2 else 0), l - (3 if y > -2 else 1 if y > -8 else 0), r) for y, l, r in K]
    S = shape(K, swing, hem(level, T, walk, side))
    if not quiet:
        for (x, y, _), a in zip(DOOR, AGE): S = lip(S, x, y, a, 2.6 if walk or side else 4.4)
    def heat(y):
        h = .42 + .1 * level + .15 * math.sin(TAU * (y / 30 + t / N))
        for (x, e, _), a in zip(DOOR, AGE): h += .9 * max(0, 1 - a / 4) * max(0, 1 - abs(y - e) / 7) if a >= 0 and x < 0 else 0
        if ev and 18 <= T <= 22: h += .5                # they are all back
        return h * (1 if hot > .5 or not big_ else .5)
    F = {1: [(.28, .24, 1., 'n', .15), (.74, .78, 1.1, 'n', .15)], 2: [(.24, .2, 1.1, 'n', .2), (.76, .82, 1.4, 'n', .15)], 3: [(.86, .9, 1.2, 'n', .3)] if d == 'down' else [(.17, .1, .9, 'n', .3), (.86, .91, 1.2, 'n', .3)]}[level]
    cape = fold(S, F)
    if (d, level) in CRACK:                           # the light he has drunk, in the cracks: it wells up from the hem, the thin ends go out first
        g, x0, y0 = CRACK[d, level]; q = rows(x0, y0 + b, g); lo, hi = max(y for _, y in q), min(y for _, y in q)
        for p, c in q.items():
            if p not in S or any(e not in S for e in n4(p)): continue
            z = (lo - p[1]) / max(1, lo - hi); m = hot * (1 if z < run else max(0, 1 - (z - run) * 3)) * (1 + .25 * math.sin(TAU * (2 * t / N) - z * 4))
            cape[p] = {'W': 'W' if m > .75 else 'y' if m > .5 else 'b', 'y': 'y' if m > .75 else 'b' if m > .4 else 'n', 'b': 'b' if m > .7 else 'n'}[c] if m > .15 else cape[p]
    cape = lit(cape, heat)
    if big_ and not side:
        if d == 'down': c, w = (lambda y: -.5 + swing(y) * .5), (lambda y: OPEN * (1. + 6.4 * min(1, max(0, (y - b + 9) / 9)) ** .7) if y > -9 + b else 0)
        else:
            e_ = lambda T_: lambda y: T_[max(0, min(10, y - b + 9))]; l_, r_ = e_(RENT[0]), e_(RENT[1])
            c, w = (lambda y: (l_(y) + r_(y)) / 2 - .6 + swing(y) * .5), (lambda y: OPEN * 1.75 * (r_(y) - l_(y)) / 2 if y >= -9 + b else 0)
        cape.update(depth(S, c, w, t, hot, -1))
    elif big_:                                        # from the side the cape stands open in front of him, the inside is a lit slit
        pass
    him = {p for p in fr.px if p[1] > fr.head[3] and p[1] >= -10 + b}; legs = {p: {'r': 'n', 'u': 'n', 'o': 'b'}.get(c, 'k') for p, c in fr.px.items() if p in him and p[1] > (-4 if walk else -3)}
    hd = move(smokehead(fr), 0, chin); cr = move(crowned(level, T, walk, lift, hot), 0, b + chin)
    if level == 1 and hit > .3: cr = {p: {'b': 'y', 'y': 'W'}.get(c, c) for p, c in cr.items()}
    if d == 'down' and big_:
        body = rim(cape); body.update(rows(-7, -11 + b, '..yk......kn..\nybkkkkkkkkkknn\n.kbbkkkkknnk..\n...kbyWynk....'))
    elif d == 'down':
        tr = {p: 'k' for p in him if p[1] < -2}
        for y in range(-9 + b, -2):
            for x, c in ((-5 - (y > -6), 'b' if y < -5 else 'n'), (4 + (y > -6), 'n')):
                if (x, y) in tr: tr[x, y] = c
        body = {**rim(cape), **legs, **tr}; body.update(rows(-6, -10 + b, ('nnkkkkkkkknk\n.kbnkkkknnk.\n...kbnn.....', 'bbkkkkkkkknn\n.kbbkkkknnk.\n...kbyn.....')[level - 1]))
        if level == 2: body.update({p: cape[p] for p in cape if cape[p] in 'Wy' and p[0] > -5 or (p in tr or p in legs) and cape[p] in 'Wyb'})
    elif up: body = {**legs, **{(x, y + b): 'k' for x in range(-4, 4) for y in (-13, -12, -11)}, **rim(cape)}
    else:
        fr_ = {p: 'k' for p in him if p[0] > -3}
        body = {**legs, **rim(fr_), **rim(cape)}
        if big_:                                      # the slit: the open front of him
            for y in range(-9 + b, -1):
                n_ = round(OPEN * (1 + 2.6 * math.sin(math.pi * (y - b + 10) / 11)))
                for i in range(n_): body[3 - i, y] = ('y' if hot > 1. or y < -6 else 'b') if i == n_ - 1 else {-5: 'y', -4: 'W', -3: 'W', -2: 'b'}.get(y, 'k') if i == max(0, n_ - 3) and hot > .4 else 'k'
                if n_: body[4, y] = 'k'
    if not quiet:
        for (x, y, _), a in zip(DOOR, AGE): body = gulp(body, S, x, y, a)
    front = {**hd, **rim(cr)}; behind = plug(body, front); glow, ground = {}, {}
    if ev and 11 <= T <= 15: ground.update(lawn(t, fr.act, d, 0, 2, 17, 6, (.7, 1.1, 1., .7, .35)[T - 11]))      # for a moment the grass has its light back
    if big_: ground.update(dim(t, fr.act, d, 0, 2, 22, 6.3, 1 if not ev else key(T, (0, 1), (10, 1.15), (12, .15), (15, .2), (21, 1.1))))
    for q in TH:
        if quiet: continue
        g, l_ = q.draw(T, v); glow.update(g); ground.update(l_)
    if ev:
        g, on = burst(T, d); glow.update(g)
    glow = {p: c for p, c in glow.items() if p not in body and p not in front}      # his edge swallows it, nothing ever lies on him
    return Look(*map(clip, (body, behind, front, glow, ground)))
AHEAD = {'down': ((.42, .09), (.1, .12)), 'up': ((.56, -.14), (.94, .14)), 'right': ((.05, .37), (.15, .26))}      # walking, the light comes to him from ahead: where it lifts off, how far it turns
def threads(level, d, walk):
    S = Stream
    if walk: n = level + 1; f = {'right': 20}.get(d, 22); return [S(*(lambda a, w: (a, f + 2 * level * (d != 'right'), w))(*AHEAD[d][i % 2]), i * 24 // n, 11, (1.05, 1.15, 1.25)[level - 1], *((2., 4.) if level == 3 else (8., 5.)), .5, 0. if d == 'up' else 5.) for i in range(n)]
    if level == 1: return [S(.32, 24, .18, 0, 11, 1.05, tail=.5, up=3.), S(.88, 25, .2, 12, 11, 1.05, tail=.5, up=5.)]
    if level == 2: return [S(.33, 27, .17, 0, 12, 1.15, tail=.5, up=3.), S(.9, 26, .2, 8, 12, 1.15, tail=.5, up=5.), S(.19, 27, .24, 16, 12, 1.15, tail=.5, up=3.)]
    return [S(.33, 29, .5, 13, 13, 1.25, 2., 4., .5, 3.), S(.0, 30, .5, 16, 13, 1.25, 2., 4., .5, 3.), S(.62, 28, .2, 18, 13, 1.2, 2., 4., .5, 2.)]
dress = turned(dress)
