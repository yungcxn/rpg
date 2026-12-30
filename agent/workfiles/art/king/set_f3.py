# set_f3.py: set_f with a larger flag at every level (the user 2026-12-30: "enlarge its cape"): wider, longer, still square; the rest px for px
from parts_e import *
NAME = 'the banner king'
LINE = 'his cape is the flag of the realm, square and heavy as a tapestry with gold fringe, and the crown is a castle wall with battlements'
LEVELS = ('a flag of two fields, red and blue, to his heels; a wall crown with three merlons',
          'the flag is quartered, with a golden tower and a golden crown sewn in, broad and down to the ground; four merlons with red stones, a glint runs along the wall',
          'six fields and the white shield of his house, the end cut into two heavy tails that drag; the crown is a whole keep with towers, and in its windows light goes on and off')
CROWN = {1: (-7, '''
sso..sso..sso
sso..sso..sou
sssssssssssou
sksosskssosku'''), 2: (-7, '''
ss...sss...so
sso..sro..sso
sro..sso..sro
sssssssssssou
srwossrwosrwu
uuouuouuouuuu'''), 3: (-8, '''
......s.s......
......sso......
s.s...u1u...s.o
sso...u1u...sou
u2u.s.sso.s.u4u
u2usosssuosou4u
sskossskoossksu
uuouuuouuuouuuu''')}
PAIR = {'r': 'rw', 'b': 'bn', 'W': 'Wy', 's': 'so'}
TOWER = rows(-2, -2, 's.s.s sssso .sso. .sko. sssso')
def crown(fr, lv, t, d):
    x0, g = CROWN[lv]; n = len(g.split()); px = rows(x0, -18 - n, g)
    lamp = lambda k: 'WWkkWWWk'[(t // 3 + k * 3) % 8]
    px = {p: lamp(int(c)) if c.isdigit() else c for p, c in px.items()}
    if lv == 2: px = glint(px, t, at0=2)
    if lv == 3: px = glint(px, t, at0=10, over='s', per=24)
    return move(bend(px, 0, 1, 4 if lv == 1 else 5), 0, at('walk', fr.dir, t - 1).bob if fr.act == 'walk' else fr.bob)
def field(u, v, lv):                                  # which field of the flag
    if lv == 1: return 'r' if u < .5 else 'b'
    if lv == 2: return 'rb'[(u >= .5) ^ (v >= .5)]
    return 'rb'[(min(2, int(u * 3)) + (v >= .5)) % 2]
def cloth(y0, y1, l, r, lv, t, fr, us=(0, 1), two=0, folds='LLLDLLLLDDLLLDLLLLDD', swing=1., hem=lambda u: 0, len_=1., marks=()):   # the flag: fields, folds as light and shade, a fringe
    n, a = ((4, .8), (4, .9), (2, 1.7))[lv - 1] if fr.act == 'walk' else ((2, .55), (2, .6), (1, 1.2))[lv - 1]; hang = lambda q: swing * a * wave(t, n, -.18 * q) * q ** 1.6
    def tone(u, q, x, y):
        f = PAIR['rb'[(u > .5) ^ (q < .3)] if two else field(us[0] + (us[1] - us[0]) * u, min(q * len_, .99), lv)]; e = y1 - round(hem(u)) - y
        if lv == 1 and e < 1: return 'so'[x % 2]
        if lv > 1 and e < 2: return ('ssu' if e else 'sou')[(x + (t // 6 if e == 0 else 0)) % 3] if e == 0 else 's' if u < .7 else 'o'
        return f[pick(folds, u + .07 * wave(t, n, .1 - .3 * q) * q) == 'D']
    o = sheet(y0, y1, lambda q: l(q) + hang(q), lambda q: r(q) + hang(q), tone, lambda u: round(hem(u)))
    for m, x, y in marks:
        k = round(hang((y - y0) / (y1 - y0))); o |= {p: c for p, c in move(m, x + k, y).items() if p in o}
    return o
SHIELD = rows(-4, -4, '''
sssssssso
sWrWrWryo
sWrrrrwyo
sWWrrwyyo
sWWrrwyyo
sWWrkwyyo
sWrrkwwyo
.sWWWyyo.
..ssooo..''')
def flag(fr, lv, t, d):
    n, a = (2, 1.5) if fr.act == 'walk' else (1, 1.1); w, w2 = a * wave(t, n, -.2) - fr.bob, a * wave(t, n, .1) - fr.bob     # the ends lag, and stay on the ground when he rises
    if d == 'down':
        w1 = (11, 14, 20)[lv - 1]; pw = (.55, .6, 1.)[lv - 1]; hem = (lambda u: min(3, 14 * min(u, 1 - u)) + -(w if u < .5 else w2) * .6) if lv == 3 else lambda u: 0
        return cloth(-10, (0, 2, 5)[lv - 1], lambda q: -6 - (w1 - 6) * q ** pw, lambda q: 5 + (w1 - 6) * q ** pw, lv, t, fr, (1, 0), lv == 3, 'LLLDLDDDLLDLLDD', hem=hem)
    if d == 'up':
        w1 = (11, 14, 18)[lv - 1]; mk = {1: (), 2: ((TOWER, -7, -5), (TOWER, 7, 1)), 3: ((SHIELD, 0, -3), (TOWER, -11, 4), (TOWER, 11, 4))}[lv]; hem = (lambda u: 5.5 * (1 - abs(2 * u - 1)) ** .8 + -(w if u < .5 else w2)) if lv == 3 else lambda u: 0
        return cloth(-11, (1, 6, 13)[lv - 1], lambda q: -6 - (w1 - 5) * q ** .5, lambda q: 5 + (w1 - 5) * q ** .5, lv, t, fr, hem=hem, len_=1.4 if lv == 3 else 1., marks=mk)
    w1 = (11, 17, 25)[lv - 1]; go = 1.5 * (fr.act == 'walk'); hem = (lambda u: abs(u - .3) * 7 * (u < .3) + 2 * (u > .75) + w * .5) if lv == 3 else lambda u: 0
    return cloth(-10, (0, 1, 4)[lv - 1], lambda q: -4.6 - (w1 - 4 + go) * q ** (.8, 1.1, 1.5)[lv - 1], lambda q: -1, lv, t, fr, (0, 1), 0, 'LLDLLLDLLD', 1.3, hem=hem)
def boots(fr, lv, d):
    q = steps(fr); c = 'ssu'[lv - 1]
    if d in ('down', 'up'):
        leg = lambda x, dy: rows(x, -3, 'nnk uuw uuw uww') if dy < 1 else rows(x, -3, 'nnk uuw uuw uuw uww')
        return stack(leg(-4, q['l']), leg(1, q['r']))
    def leg(p, near):
        dx, dy = p; o = {}
        for y in range(-3, 1): x = round(-1.5 + dx * (y + 3) / 3); o |= {(x + j, y + dy): 'nuuu'[y + 3] if j < 2 else 'w' for j in range(3 + (y == 0))}
        return o if near else swap(o, 'un', 'wk')
    return stack(leg(q['far'], 0), leg(q['near'], 1))
def coat(fr, lv, t, d):                               # the same arms on his chest: a tabard
    if d == 'down':
        def tone(u, q, x, y):
            if y == -10: return '.' if -3 < x < 2 else 's' if x < 0 else 'o'
            if y >= -2: return 'so'[(x + (t // 6)) % 2] if lv > 1 else 's' if x < 1 else 'o'
            f = {1: 'b' if x < 0 else 'r', 2: 'br'[(x >= 0) ^ (y > -7)], 3: 'br'[(x >= 0) ^ (y > -7)]}[lv]; return PAIR[f][x in (-1, 3, 2)]
        o = sheet(-10, -2, lambda q: -4, lambda q: 3, tone)
        if lv == 2: o |= rows(-2, -8, 's.so ssoo sroo')
        if lv == 3: o |= rows(-3, -9, 'WWWWyy WWWWyy WWWWyy .WWyy. ..Wy..')
        g = {1: 0, 2: 1, 3: 1}[lv]; i = fr.i if fr.act == 'walk' else 0; l = (0, 0, 0, -1, -1, 0)[i]; r = (-1, -1, 0, 0, 0, 0)[i]
        A = rows(-7, -9, '.bb bbn bnn bnn sso .oo') if g else rows(-7, -9, '.bb bbn bnn bnn .oo'); B = rows(4, -9, 'bn. bnn bnn nnn soo oo.') if g else rows(4, -9, 'bn. bnn bnn nnn oo.')
        pad = {} if lv < 3 else {**rows(-8, -10, '.ssss sssso .uuu.'), **rows(4, -10, 'ssso. ssoou .uuu.')}
        return stack(move(A, 0, l), move(B, 0, r), o, pad)
    if d == 'up': return rows(-6, -11, 'nnnnnnnnnnn ' * 8)
    o = sheet(-10, -2, lambda q: -3, lambda q: 2, lambda u, q, x, y: ('s' if x < 1 else 'o') if y in (-10, -2) else PAIR['rb'[(y > -7) if lv > 1 else 0]][x in (-3, 9)])
    x = -{0: 2, 1: 1, 2: -1, 3: -3, 4: -2, 5: 1}[fr.i] if fr.act == 'walk' else 0; p = curve((-1, -9), (-1.4 + x * .3, -7), (-1 + x * .8, -4))
    a = ribbon(p, lambda s: 1.7 - .3 * s, lambda s, v: 'o' if s > .84 else 's' if s > .7 and lv > 1 else 'b' if v > .5 else 'n', 30)
    return stack(o, a, *([rows(-4, -10, '.ssso ssssoo .uuuu')] if lv == 3 else []))
def embers(fr, t):                                    # what the hearths in the keep send up
    o = {}
    for i in range(3):
        a = (t + i * 8) % 24
        if a < 10: dx, dy = drift(fr, a); o |= rows(round((-6, 5, 0)[i] + (i - 1) * a * .3 + dx * .3) - 1, round(-25 - a * .8 + dy * .3), ('Ws so', 'sW ou', '.s ow', 'o. uw', 'u. .w')[a // 2])
    return o
def dress(fr, level, t):
    d, lv = fr.dir, level; b = fr.bob; head = headpx(fr); up = lambda p: move(p, 0, b); s = d if d in ('down', 'up') else 'right'
    if lv == 3: head = {p: ('u' if c == 'w' and p[1] < -14 + b and (p[0] * 2 + p[1] + t // 6) % 4 == 0 else 'o' if c == 'u' and p[1] < -14 + b else c) for p, c in head.items()}
    f, bt, c = up(flag(fr, lv, t, d)), boots(fr, lv, d), up(coat(fr, lv, t, s))
    ls = [bt, f] if d == 'up' else [f, bt, c]
    if d == 'left': ls = [mirror(q) for q in ls]
    body = stack(*ls); body.update(head); body.update(rim(crown(fr, lv, t, d)))
    return Look(close(body), glow=embers(fr, t) if lv == 3 else {}, ground=lawn(13, 3, t, seed=8) if lv == 3 else lawn(8, 2, t, seed=8, n=5) if lv == 2 else {})
