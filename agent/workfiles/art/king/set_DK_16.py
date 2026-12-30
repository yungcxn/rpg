# set_DK_16.py: the bell: a bell of black bronze worn over his head, its mouth a hand above the grass and dark inside, his boots under it; one stiff piece that swings half a step after him; its toll lays the grass
from parts3_DK_14 import *
NAME = 'the bell'
LINE = 'He wears a bell of black bronze, and the grass lies down when it tolls.'
LEVELS = ('A bell hangs from his shoulders. Under its lip it is dark, and his boots stick out.',
          'The whole bell, over his head: he looks out of a window in it. Every second step it tolls, and the grass bends away from him.',
          'It is cracked from the lip to the shoulder. Somebody else is in there with him: his arm hangs out and knocks before it tolls.')
CROWN = {1: '''
.....sso.....
.so..s.o..ou.
s..oW...oo..u
s..os...us..u
s..os...us..u
soo.ss.oou.uu
.Wsssssssoou.
.wsswoowoouw.
.uuuuuuuuwww.''', 2: '''
......sso......
.....s...o.....
.so..W...o..ou.
s..o.s...o.o..u
s..oss...ous..u
s..os.....us..u
so.oss...oou.ou
.Wsssssssssoou.
.WsssssssssoouU
.wsswsswoowoow.
.uuuuuuuuuuwww.'''.replace('U', '.'), 3: '''
......ssoo......
......s..o......
.....Wssouu.....
.so..Wssoou..ou.
s..o.Wssoou.o..u
W..o.Wssoou.o..u
s..osssssooou..u
soosu..Ww..uooou
.Wsssssssssssou.
.Wsssssssssooou.
.wsswsswsswoowo.
.uuuuuuuuuuuwww.'''}
# profile: rows from the shoulder down to the lip, half the width: dome, waist, flare, the thick lip
PROF = {1: ((-13, 4.4), (-12, 6), (-11, 6.8), (-9, 7.2), (-7, 8.4), (-5.4, 10), (-4, 10.4)),
        2: ((-21, 4.6), (-20, 6.6), (-18, 7.8), (-14, 8.2), (-11, 8.8), (-9, 9.8), (-7, 11.4), (-5, 12)),
        3: ((-23, 5), (-22, 7.8), (-20, 9.4), (-15, 9.8), (-12, 10.6), (-9, 12.2), (-7, 14.2), (-4, 15))}
def half(lv, y):
    P = PROF[lv]
    if y <= P[0][0]: return P[0][1]
    for (a, p), (b, q) in zip(P, P[1:]):
        if y <= b: return lerp(p, q, (y - a) / (b - a))
    return P[-1][1]
SHARD = ((.05, 'n'), (.1, 'w'), (.16, 'u'), (.21, 'o'), (.27, 'u'), (.42, 'w'), (.7, 'k'), (.93, 'w'), (.97, 'u'), (1.01, 'n'))
BRONZE = ((.05, 'n'), (.1, 'w'), (.16, 'u'), (.21, 'o'), (.27, 'u'), (.42, 'w'), (.84, 'k'), (.93, 'n'), (1.01, 'k'))
LIP = ((.05, 'w'), (.1, 'u'), (.18, 'o'), (.27, 's'), (.4, 'o'), (.66, 'u'), (.9, 'w'), (1.01, 'n'))
UPON = {'k': 'w', 'w': 'u', 'u': 'o', 'o': 's', 'n': 'b', 's': 'W', 'b': 'y'}; DIM = {'s': 'o', 'o': 'u', 'u': 'w', 'w': 'k', 'n': 'k', 'k': 'k'}
RELIEF = '.o.s.o. oososou osooouu .uuuuw.'
def by(table, u): return next(c for a, c in table if u < a)
def bell(lv, lean, up, side):                         # one stiff piece, it leans round his crown: (bronze, the dark of its mouth, place(x, y) -> cell)
    P = PROF[lv]; T, L = P[0][0], P[-1][0]; nar = .92 if side else 1; cx = -1.5 if side else -.5; py = T + 3; o, m = {}, {}; lines = {1: (-9,), 2: (-18, -9), 3: (-20, -9)}[lv]
    def place(x, y): return round(cx + x - lean * (y - py)), round(y + up + lean * x)
    for X in range(-24, 24):
        for Y in range(-34, 10):
            x, y = X - cx, Y - up; x, y = x + lean * (y - py), y - lean * x; f = 1 - min(1, abs(x) / 16) ** 2
            if y > L + .5:                            # looked at from below: a lens of black under the lip, a dull edge of the far side
                w = (half(lv, L) - 1.4) * nar; e = (3 if lv == 1 else 3.6) * math.sqrt(max(0, 1 - (x / w) ** 2)) if abs(x) < w else -1
                if y - L - .5 <= e: m[X, Y] = 'k'
                continue
            w = half(lv, y) * nar
            if y < T - .5 or abs(x) > w: continue
            u = (x + w) / (2 * w)
            if y > L - (2.2, 3.2, 4.2)[lv - 1]: q = by(LIP, u); q = q if y < L - .4 * lv else DIM[q]
            elif y > L - (3.2, 4.2, 5.2)[lv - 1]: q = 'k'
            else:
                q = by(BRONZE if lv < 3 else SHARD, u); r = y - f
                for i, y0 in enumerate(lines):
                    j = math.floor(r - y0 + .5)
                    if j == 0 or j == 2 and i == 0 and lv > 1: q = UPON[q]
                    elif j == 1 and i == 0 and lv > 1 and (round(x) + 60) % 3 == 0: q = UPON[UPON[q]]
                if y < T + 1 and u < .7: q = UPON[q]
            o[X, Y] = q
    return o, m, place
WINDOW = {-17: 3, -16: 5, -15: 6, -14: 6, -13: 6, -12: 6, -11: 6, -10: 5, -9: 3}      # half its width, an arch: he looks out of the bronze
def window(o, fr, lv):
    d, b = fr.dir, fr.bob; r = d == 'right'; hd = headpx(fr); inn = set()
    for y, h in WINDOW.items():
        for x in range(-h, h) if not r else range(6 - h, 12): inn.add((x, y + b))
    o = {p: c for p, c in o.items() if not (r and p in inn and p[0] > 6)}
    for x, y in inn:
        if r and x > 6: continue
        o[x, y] = hd.get((x, y), 'k') if y > -16 + b and (x, y) in hd and not (hd[x, y] == 'k' and not r) else 'k'
    for x, y in inn:
        for a, e, c in ((-1, 0, 's' if y < -13 + b else 'o'), (0, -1, 'o'), (1, 0, 'u'), (0, 1, 'u')):
            q = (x + a, y + e)
            if q not in inn and q in o and not (r and q[0] > 6): o[q] = c
    return o
def swing_(fr, t, lv):                                # (lean, up): walking it hangs off the ground and is half a step late; standing he heaves it up, and it falls and tolls
    if fr.act == 'walk': k = math.sin(2 * math.pi * (t - 1.5) / 6); return (.15 if fr.dir != 'right' else .11) * k + (.09 if fr.dir == 'right' else 0), -.6 * abs(k)
    return keyed(t, ((0, 0), (5, 0), (9, .1), (11, .06), (12, -.05), (14, .04), (16, 0))), keyed(t, ((0, 0), (5, 0), (9, -2), (11, -2), (12, -1), (13, 1), (14, 0)))
BEND = {'l': ('ll... .lll. ...ll', '.ll.. ..lll', '..ll'), 'r': ('...ll .lll. ll...', '..ll. lll..', 'll..'), 'u': ('l.l.l .lll. .....', 'l.l.l .lll.', '.lll.'), 'd': ('..... .lll. l.l.l', '.lll. l.l.l', '.l.l.')}
def laid(t, fr, t0, big, seed=0, life=8):             # the grass bends away from him: blades laid outward along a broken front that runs out and stands up again
    a = (t - t0) % N
    if a >= life: return {}
    k = (a + 1) / life; R = 14 + big * (1 - (1 - k) ** 1.8); o = {}; pic = 0 if k < .6 else 1 if k < .85 else 2
    for i in range(12):
        if i % 4 == seed % 4 or k > .8 and i % 3 == 0 or big < 11 and i % 2: continue
        th = 2 * math.pi * (i + .5 + .15 * (i % 2)) / 12; x, y = R * math.cos(th), 3 + R * .5 * math.sin(th); way = 'l' if x < -.55 * R else 'r' if x > .55 * R else 'u' if y < 3 else 'd'
        o |= rows(round(x) - 2, round(y) - 1, BEND[way][pic])
    return o
def rings(fr, t, lv):
    g = {}
    if lv == 1:
        if fr.act == 'idle' and 12 <= t < 18: g |= puff(11, 3, (t - 12) / 6, 1) | puff(-12, 3, (t - 12) / 6, -1)
        return g
    if fr.act == 'idle':
        for i, t0 in enumerate((12, 16)[:lv - 1]): g |= laid(t, fr, t0, 14 + lv - 4 * i, i + 1)
        return g
    for i, (t0, n, big) in enumerate(((2, 8, 13 + lv), (5, 5, 8))[:lv - 1]):
        for a in range((t - t0) % 6, n, 6): dx, dy = drift(fr, a); g |= move(laid(a, fr, 0, big, (t - a) // 6 % 4 + 2 * i, n), dx, dy)
    return g
CRACK = ((-23, 3.4, 4.6), (-20.5, 4.6, 6), (-19.5, 6.6, 8), (-15, 7, 8.4), (-13, 7.4, 9.4), (-11.5, 6.6, 9.4), (-8, 6.8, 9.6), (-6.5, 8, 11.4), (-3.5, 8, 12.4))      # rows, its left and right edge: from the shoulder to the lip
def crack(o, m, place, at_x):
    cut_ = {(X, Y) for (X, Y) in o for _ in (0,)}; hole = set()
    for i in range(0, 84):
        y = -22 + i * .25
        l, r = edges(CRACK, y)
        for j in range(int((r - l) * 3) + 1): hole.add(place(l + j / 3 + at_x, y))
    hole &= cut_; o = dict(o)
    for x, y in hole:
        if (x - 1, y) in o and (x - 1, y) not in hole: o[x - 1, y] = 'o'
        if (x + 1, y) in o and (x + 1, y) not in hole: o[x + 1, y] = 'u'
    return {p: ('k' if p in hole else c) for p, c in o.items()}
HAND = {'hang': '.uee .eeo eeeu eeeo uekeo .keku .e.e.'.replace('uekeo', 'eueo').replace('.keku', 'e.eu').replace('.e.e.', 'u.e.'), 'knock': '.eeo eeee euee .eeu'}
def knock(t): return clock(t, (0, 0), (4, 1), (6, 2), (7, 1), (8, 2), (9, 1), (10, 0))      # his own arm hangs, comes up, knocks twice, falls
def limb(place, t, walk, lean, flip_):                # the arm of the other one, out of the crack: sleeve, cuff, hand
    k = 0 if walk else knock(t); sx, sy = place(8, -12.5); sw = round(-lean * 14) if walk else 0
    if k: el, ha = (sx + 4, sy + 4), (sx + (0 if k == 2 else 2), sy + 8 - (k == 1))
    else: el, ha = (sx + 3, sy + 5), (sx + 3 + sw, sy + 11)
    px = {}
    for (a, b_), n in ((((sx, sy), el), 3), ((el, ha), 3)):
        for x, y in line(a, b_): px |= {(x + i, y): 'ipn'[i] for i in range(n)}
    h = rows(ha[0] - 1, ha[1] + 1, HAND['knock' if k else 'hang'])
    px |= {(ha[0] + i, ha[1]): 'sso'[i] for i in range(3)}; return rim(px | h)
def dress(fr, level, t):
    lv, d, b, w = level, fr.dir, fr.bob, fr.act == 'walk'
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), lv, t))
    r = d == 'right'; hd = headpx(fr); lean, up = swing_(fr, t, lv); lean *= -1 if d == 'up' else 1; up = round(up) + b
    o, m, place = bell(lv, lean, up, r); lg = move(legs(fr, 'n', 'k', 'o', 'u', -5), 0, 1)
    C = crown(CROWN[lv], fr, t, x0=-(len(CROWN[lv].split()[0]) // 2) - r - (lv > 1), k=.08, wide=99)
    if lv == 1: body = stack({p: c for p, c in m.items()}, lg, o, hd)
    else:
        if lv == 3: o = crack(o, m, place, -12 if r else 0) if d != 'up' else {(-1 - x, y): c for (x, y), c in crack({(-1 - x, y): c for (x, y), c in o.items()}, m, lambda x, y: (lambda q: (-1 - q[0], q[1]))(place(-x, y)), 0).items()}
        if d != 'up': o = window(o, fr, lv)
        else: X, Y = place(0, -16); o |= {p: c for p, c in rows(X - 3, Y, RELIEF).items() if p in o}
        body = stack(m, lg, o); C = move(C, 0, PROF[lv][0][0] + 17 + up - b)
    if lv == 3:
        a = limb(place if d != 'up' else (lambda x, y: (lambda q: (-1 - q[0], q[1]))(place(-x, y))), t, w, lean if d != 'up' else -lean, False)
        body = stack(body) | (mirror(a) if d == 'up' else move(a, -12, 0) if r else a)
    if d != 'up': body |= eyes(fr)
    return done({**body, **C}, fr, ground=rings(fr, t, lv))
