# set_DK_21b.py: the hand on his shoulder: one big dead hand that has him, and behind it there is nobody
from parts5_DK_21b import *
NAME = 'the hand on his shoulder'
LINE = 'There is always a hand on his shoulder. Go round him: nobody is there.'
LEVELS = ('a dead hand, too large for a man, lies on his shoulder; it closes slowly, he sinks under it, his eyes go to it, it lets go',
          'it is as large as his chest and holds him round the body, only his toes touch the ground; it squeezes in one jerk and his eyes roll white; walking, it pushes him along',
          'it carries him like a doll, his legs hang in the air; it turns him to look at him, one finger strokes his crown straight, and it closes again')
FLOATS = True
CROWN = {1: '''
.o...........
.o...o.......
.ou..ou..o...
oou.oou..ou.u
ouu.ouuwouuwu
oouuoouuouuww
wuwwuuwwuwwuw
ouuuuuuuuuwww''', 2: '''
.o............
.o....o.......
.ou..oou...o..
oou..ouu..ou.u
oouw.ouuw.ouwu
ouuwoouuwouuww
oouuuouuuouuww
wuwwuwwuwwuwwk
ouuuuuuuuuuwww''', 3: '''
.o.............
.o.....o.......
.ou...oou...o..
oou...ouu..oou.
oouw.oouuw.ouu.
ouuw.ouuuw.ouwu
oouuwoouuuwouuw
oouuuuouuuuouww
wuwwuwwuwwuwwuk
wuwwuwwuwwuwwuk
ouuuuuuuuuuuwww'''}
CROWN = {k: ' '.join(''.join('u' if c == 'o' and i and r[i - 1] != '.' else c for i, c in enumerate(r)) for r in v.split()) for k, v in CROWN.items()}
LIFT = {1: 0, 2: 4, 3: 14}                            # how far off the ground it has him
def crowned(level, d, crook=1.):                      # rust, pushed down on one side; crook 0: set straight
    w = len(CROWN[level].split()[0]); n = len(CROWN[level].split()); c = rows(-(w // 2) - (d == 'right'), -17 - n + 1, CROWN[level]); k = (.15, .16, .18)[level - 1] * crook
    return ringed(tilt(mirror(c) if d == 'up' else c, -k if d == 'up' else k))
def gaze(d, look_):                                   # his own eyes torn open, white under the white: you | hand | white (rolled up)
    o = {}
    if d == 'up': return o
    for x, i in ((-3, 1), (2, -1)) if d == 'down' else ((2, 1),):
        y = -12 if d == 'down' else -13; o.update({(x, y): 'W', (x + i, y): 'k', (x, y + 1): 'W'})
        if look_ == 'white': o.update({(x + i, y): 'W', (x + i, y + 1): 'W', (x, y + 1): 'y'})
        if look_ == 'up': o.update({(x, y): 'W', (x + i, y): 'W'}); o[max(x, x + i), y] = 'k'
        if look_ == 'hand':
            o.update({(x, y): 'W', (x + i, y): 'W', (x + i, y + 1): 'W'}); o[(max(x, x + i) if d == 'down' else x), y + 1] = 'k'
    return o
def legs(d, y0, n, sway):                             # two legs that hang, toes down; sway: px at the toes, they come late
    o = {}
    for j, x in enumerate((-4, 1) if d != 'right' else (0, -3)):
        px = {}
        for i in range(n + j % 2 * (n > 5)):
            s = round(sway * (i / n) ** 1.3)
            for a in (0, 1): px[x + a + s, y0 + i] = 'uw'[a] if i < n - 2 else 'nb'[a == 0]
        e = n - 1 + j % 2 * (n > 5); px.pop((x + (1 if j == 0 or d == 'right' else 0) - (1 if d == 'right' else 0) + round(sway * (e / n) ** 1.3), y0 + e), None)
        o = over(o, ringed(px))
    return o
def rag(y0, y1, l, r, sway):                          # what of his robe hangs out under the hand
    px = {}
    for x in range(l, r + 1):
        u = (x - l) / max(1, r - l); b = y1 - (0, 2, 1, 0, 2, 3, 1, 0, 1, 2, 0)[(x - l) % 11]
        for y in range(y0, b + 1): px[x + round(sway * (y - y0) / max(1, y1 - y0)), y] = 'u' if u < .3 else 'k' if (x - l) % 5 == 4 else 'w'
    return ringed(px)
def step(t, *ks):                                     # hard steps: ks (t, value)
    v = ks[-1][1]
    for a, b in ks:
        if t >= a: v = b
    return v
def level1(fr, t):
    d = fr.dir; walk = fr.act == 'walk'; b = fr.bob
    k = 0 if walk else step(t, (0, 0), (8, 1), (11, 2), (18, 1), (20, 0)); sink = 0 if walk else step(t, (0, 0), (9, 1), (12, 2), (19, 1), (20, 0))
    m = man(fr, '21'); hd = head(fr, '21'); body = {p: c for p, c in m.items() if p not in hd}; lag = (0, 1, 1, 0, -1, -1)[t % 6] if walk else 0
    if sink: body = {(x, y): c for (x, y), c in body.items() if not (y < -10 + sink + 1 and (x > 1 if d == 'down' else x < -1 if d == 'up' else x < 0))}
    if d == 'down': hand = clench(rows(-3, -10, F1), -4, k, k // 2); fr_ = frays([(13, -6), (13, -4)], lambda j, i: (i, i * .7), 7, t, walk)
    elif d == 'right': hand = clench(rows(-16, -11, S1), -5, k, -(k // 2)); fr_ = frays([(-17, -6), (-16, -4)], lambda j, i: (-i, i * .3), 6 + walk, t, walk)
    else: hand = clench(rows(-16, -13, B1), -7, min(k, 1)); fr_ = frays([(-11, 2), (-9, 3), (-6, 2)], lambda j, i: (-i * .3, i), 5, t, walk)
    hand = move(ringed(hand), 0, sink + b); fr_ = move(fr_, lag * (d == 'right'), sink + b)
    top = move(over(hd, move(gaze(d, 'hand' if 10 <= t < 15 and not walk else 'you'), 0, b), move(crowned(1, d), 0, b)), 0, sink // 2)
    return Look(over(body, top, fr_, hand) if d == 'up' else over(fr_, body, top, hand, move(gaze(d, 'hand' if 10 <= t < 15 and not walk else 'you'), 0, b + sink // 2)))
def held(d, level, t, walk, crook, look_, back):      # the man in the hand: his idle body, lifted, without his legs
    fr = at('idle', d, 0); L = LIFT[level]; hd = head(fr, '21'); m = {p: c for p, c in man(fr, '21').items() if p not in hd and p[1] < -2}
    up = over(hd, gaze(d, look_), crowned(level, d, crook)); up = {(x - round(back * (d == 'right') * min(1, (-9 - y) / 9)), y - back * (y < -10)): c for (x, y), c in up.items()}
    if back and d == 'down': up.update({(x, y): 'k' for x in (-1, 0) for y in (-11, -10)})
    return move(m, 0, -L), move(up, 0, -L)
def level2(fr, t):
    d = fr.dir; walk = fr.act == 'walk'; q = 0 if walk else step(t, (0, 0), (10, 2), (14, 1), (17, 0)); push = (0, 1, 2, 2, 1, 1)[t % 6] if walk else 0      # a shove, then he hangs
    back = 1 if q == 2 else 0; m, up = held(d, 2, t, walk, 1, 'white' if q == 2 else 'you', back)
    sw = -1.4 - push if walk and d == 'right' else (math.sin(2 * math.pi * t / 6) if walk else 0); lg = over(rag(-6, -2, -5, 4, sw * .4), legs(d, -5, 6, sw))
    sq = lambda i, k: (k[0] + (-q if (k[0] < 6 if d == 'down' else False) else -q * .7 if d == 'right' and k[0] > 4 else 0) , k[1] + (-7 - k[1]) * .035 * q, k[2])
    if d == 'down':
        hand = over(fan(FAN[2], sq)); th = ringed(pale(rows(-15 + q // 2, -19, T2))); fr_ = frays([(-15, -4), (-14, -2), (-11, -2)], lambda j, i: (-i * .8, i * .5), 8, t, walk)
        o = over(fr_, m, lg, up, hand, th, move(gaze(d, 'white' if q == 2 else 'you'), 0, -4 - back))
    elif d == 'right':
        hand = over(ringed(rows(-13, -18, U2)), joined(pale(rows(-18, -15, S2)), fan(SIDE[2], sq, 1))); fr_ = frays([(-18, -9), (-19, -7), (-17, -5)], lambda j, i: (-i, i * .35), 8 + 2 * walk, t, walk); o = over(fr_, m, lg, up, hand)
    else:
        hand = ringed(pale(rows(-12, -18, B2))); fr_ = frays([(12, -8), (12, -6), (10, -4)], lambda j, i: (i * .7, i * .5), 9, t, walk); o = over(lg, m, up, fr_, hand)
    return Look(move(o, push if d == 'right' else 0, (0, push, -push)[('right', 'down', 'up').index(d)]))
STROKE = {9: (8, -29), 10: (12, -37), 11: (7, -37), 12: (4, -37), 13: (1, -36), 14: (-2, -36), 15: (-4, -35), 16: (-4, -35), 17: (1, -37), 18: (9, -38), 19: (9, -38)}      # where the tip of the first finger is while it strokes
def turned_(px, a): return {(x + round(a * max(0, -10 - y) / 10), y): c for (x, y), c in px.items()}      # the fist turns him: he leans out of the wrist
def level3(fr, t):
    d = fr.dir; walk = fr.act == 'walk'; ev = not walk; up_f = ev and 9 <= t < 20; jerk = ev and t in (20, 21)
    a = step(t, (0, 0), (3, .3), (5, .6), (7, 1), (20, .6), (21, .3), (22, 0)) if ev else 0; crook = step(t, (0, 1), (12, .75), (13, .5), (14, .25), (15, 0), (20, 1.25), (22, 1)) if ev else 1
    m, up = held(d, 3, t, walk, crook, 'white' if jerk else 'up' if ev and t in (9, 10) else 'you', 1 if ev and t == 20 else 0); m = {p: 'k' if d == 'down' and p[1] == -24 and abs(p[0]) < 2 else c for p, c in m.items()}
    late_ = step(t, (0, 0), (5, .3), (7, .6), (9, 1), (21, 2), (22, -1), (23, 0)) if ev else 0; u = math.sin(2 * math.pi * t / 12)
    sw = (-3.4 + .9 * u if d == 'right' else 1.6 * u) if walk else -1.5 * late_
    lg = over(rag(-12, -9, -4, 3, sw * .3), legs(d, -9, 5, sw)); arm = {'down': (5, -25), 'right': (-2, -25)}.get(d); arm = move(ringed(sway(rows(*arm, A3), lambda y: sw * .4 * max(0, y + 23) / 7)), 0, 0) if arm else {}
    pinch = lambda i, k: (k[0] - (2 if k[0] < 6 and d == 'down' else 2 if k[0] > 4 and d == 'right' else 0) * jerk, k[1] + (-14 - k[1]) * .08 * jerk, k[2])
    F = {'down': FAN[3], 'right': SIDE[3]}.get(d); F = [None, *F[1:]] if F and up_f else F; tip = STROKE.get(t) if up_f else None; long = 14 if d != 'right' else 12
    if d == 'down':
        fr_ = frays([(-19, -9), (-20, -7), (-16, -6)], lambda j, i: (-i * .8, i * .45), long, t, walk)
        o = over(fr_, m, lg, up, fan(F, pinch), {} if up_f else arm, ringed(pale(rows(-22 + jerk, -28, T3))), lifted(12, -19, 14, -26 if t == 9 else -33, tip) if up_f else {})
    elif d == 'right':
        fr_ = frays([(-20, -14), (-21, -12), (-18, -10)], lambda j, i: (-i * .8, i * .5), long, t, walk)
        o = over(fr_, m, lg, up, ringed(rows(-16, -29, U3)), joined(pale(thinner(rows(-20, -23, S3), (-10, -6, -3))), fan(F, pinch)), {} if up_f else arm, lifted(-7, -21, -11, -27 if t == 9 else -34, tip and (3 - tip[0], tip[1])) if up_f else {})
    else:
        fr_ = frays([(18, -14), (18, -11), (16, -9)], lambda j, i: (i * .8, i * .5), long, t, walk)
        o = over(mirror(lifted(12, -19, 14, -26 if t == 9 else -33, tip)) if up_f else {}, lg, m, up, fr_, ringed(pale(thinner(rows(-13, -26, B3), (-3, 1, 4)))))
    o = turned_(o, -a if d == 'up' else a); dy = round(.5 + .5 * math.sin(2 * math.pi * t / 12)) if walk else 0
    return Look(move(o, 0, dy - 1), ground={(x, y): 'g' for x in range(-7, 8) for y in range(-1, 3) if abs(x) > 4 and (x + y) % 2 and (x / 7.5) ** 2 + ((y - .5) / 2) ** 2 <= 1})
KEEP, BACK = str.maketrans('Wyb', '123'), str.maketrans('123Wyb', 'Wybybn')          # the hand was too clean, a white glove: every tone of it one darker, dead flesh; the man keeps his, his eyes are the only white
def kept(f): return lambda *a, **k: {p: c.translate(KEEP) for p, c in f(*a, **k).items()}
man, head, gaze, legs = kept(man), kept(head), kept(gaze), kept(legs)
def dress(fr, level, t):
    if fr.dir == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    q = {1: level1, 2: level2, 3: level3}[level](fr, t); return done(Look(*({p: c.translate(BACK) for p, c in x.items()} for x in (q.body, q.behind, q.front, q.glow)), q.ground))
