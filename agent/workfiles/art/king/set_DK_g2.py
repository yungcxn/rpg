# set_DK_g2.py: set_DK_g mended (the user 2026-12-30: level 1 fine, 2 and 3 "too much"): the eclipse: the player's own outline black as a hole, one thin lit edge, few gold cracks that open and close
import parts2_a as cut
from parts_g import *
import set_DK_g as old
NAME = 'the eclipse, mended'
LINE = 'The light king turned inside out: a man black as a hole, one thin burning edge on the side of the light, and gold that shows through him for a moment and closes again.'
LEVELS = ('A black king with one burning edge and two lit eyes.',
    'One gold crack opens and closes in his cape, the edge of the crown is gold.',
    'A full dark cape with gold inside its folds, a whole crown lit on every edge.')
FLOATS = True                                         # level 1 is the picked one, its sparks fly
CROWN = {2: '''
.......kk.......
.......skk......
......skkk......
k.....skkk.....k
sk....skkk....sk
skk..skkkkk..skk
skkk.skkkkk.skkk
skkkskkkkkkskkkk
skkkkkkWskkkkkkk
skkkkkkosukkkkkk
.skkkkkkukkkkkk.
.osssssooooouuw.
..kkkkkkkkkkkk..''', 3: '''
.......kk.......
......kWsk......
......skkk......
.....sskkkk.....
.k....skok....k.
kWk..skkokk..kWk
skk..skkokk..skk
skkk.skkkkk.skkk
skkkskkkkkkskkkk
skkkkkkWskkkkkkk
skkkkkWssokkkkkk
.skkkkkookkkkkk.
.skkkkkkkkkkkkk.
.Wssssssoooooou.
..kkkkkkkkkkkk..'''}
CRACK = {('up', 2): '....o.. ....s.. ...so.. ...s... ..so... ..o.... .so.... .o.....', ('up', 3): '.....o....... .....s....... ....so....o.. ....s.....s.. ...sW.....so. ...s.......s. ..Ws.......so ..so........s .ss......... .o..........',
    ('down', 2): 'o.. so. .s. .so ..s ..o', ('down', 3): 'o....... so...... .s...... .Wo..... ..s..... ..so....',
    ('right', 2): '...o ..so ..s. .so. .o..', ('right', 3): '.....o ....so ....s. ...Ws. ..ss.. ..so.. .so... so....'}
AT = {('up', 2): (-3, -9), ('up', 3): (-7, -9), ('down', 2): (5, -7), ('down', 3): (6, -7), ('right', 2): (-6, -8), ('right', 3): (-9, -7)}
def lit(S, t, power, top=True):                       # one line of light where he ends to the left, thinner on top; hot in one place that climbs slowly
    out = {p: 'k' for p in S}; low = max(y for _, y in S); far = min(x for x, _ in S)
    for x, y in S:
        a = (x - 1, y) not in S and (y < low - 1 or x < far + 3); c = top and (x, y - 1) not in S and x < 0
        if a or c: v = .5 + .5 * math.sin(2 * math.pi * (y / 40 + t / N)); out[x, y] = ('s' if v > .55 else 'o') if power == 2 else ('o' if v > .75 else 'r') if power == 1 else 'w'
    return out
def cape(lv, d, t, walk):
    k = 2 * math.pi; p = 2 if walk else 0; e = lv == 3
    keys = {'down': [(-10, -5, 4), (-8, -7 - e, 6 + e), (-4, -8 - e, 7 + e), (0, -9 - 3 * e, 8 + 3 * e)], 'up': [(-11, -4, 4), (-9, -6 - e, 5 + e), (-4, -7 - 2 * e, 6 + 2 * e), (0, -9 - 3 * e, 8 + 3 * e)],
        'right': [(-10, -4, 1), (-7, -5 - e, 0), (-3, -7 - 3 * e - p, -1), (0, -9 - 5 * e - p, -2)]}[d]
    if e: keys[-1] = (1, *keys[-1][1:])
    f = lambda y: (1.1 if walk else .7) * math.sin(k * t / N * (4 if walk else 1) - y * .45) * min(1, max(0, (y + 7) / 7))
    return old.poly(keys, f, lambda x: (0, 0, -1, -1, 0, 0, 0)[x % 7] if e else (0, 0, 1, 0)[x % 4])
def dress(fr, lv, t, head):
    if lv == 1: return old.dress(fr, 1, t)
    b, d, walk = fr.bob + breath(fr, t), fr.dir, fr.act == 'walk'; s = SW[fr.i] if walk else 0; pw = 2 if lv == 3 else 1
    C = lit(cape(lv, d, t, walk), t, pw); him = {p for p in fr.px if p[1] >= -10 + b and (fr.part.get(p) not in ('hair', 'face') and p[1] > fr.head[3])}
    legs = {p: 'k' for p in him if p[1] > -4}
    if d == 'down':                                   # the player's trunk and arms, black on black, told by the edges alone
        T = lit({(x, y) for x, y in him if y < -2}, t, pw, False)
        for x, y, c in ((-1, -9, 'w'), (0, -8, 'w'), (1, -7, 'w'), (3, -7, 'w'), (3, -6, 'w'), (3, -5, 'w'), (-3, -6, 'w'), (-3, -5, 'w')): T[x, y + b] = c
        for x, k in ((-5, s), (4, -s)): T[x, -4 + (k > 0) - (k < 0)] = 'w'
        if lv == 3: T.update(rows(-6, -9 + b, 'ookkkkkkkkww\n.kokkkkkkwk.\n..kookkwwk..\n...ksWok....'))     # the collar's edge and its clasp
        body = {**rim(C), **legs, **rim(T)}
    elif d == 'up': body = {**legs, **{(x, y + b): 'k' for x in range(-4, 5) for y in (-13, -12, -11)}, **rim(C)}
    else:
        T = {(x, y): 'k' for x, y in him if x > -3}; T.update({(round(s * (y + 9) / 5 * .7) - 1, y + b): 'w' for y in range(-8, -3)}); body = {**legs, **rim(T), **rim(C)}
    H = {p for p in fr.px if p[1] <= fr.head[3] and fr.part[p] in ('hair', 'face', 'ink')} ; hd = lit(move({p: 'k' for p in H}, 0, breath(fr, t)).keys(), t, 1, False)
    g = CROWN[lv]; n = len(g.split()); cr = rows(-8, -14 - n + b, g); hot = .5 + .5 * math.sin(2 * math.pi * t / N)
    if d == 'right': cr = move(cr, 0, 0)
    if lv == 2: cr = {p: {'s': 'o', 'o': 'r', 'W': 's', 'u': 'w'}.get(c, c) if p[1] < max(y for _, y in cr) - 1 or c != 's' else c for p, c in cr.items()}
    front = rim(cut.glint(cr, t, 4, 1.3, 2, 'sou')); glow = {}
    if d != 'up' and t != 17:                         # the player's own eyes, lit
        for x, y, c in ((-3, -12, 'W'), (-4, -12, 's'), (2, -12, 'W'), (3, -12, 's')) if d == 'down' else ((3, -13, 'W'), (4, -13, 's')): glow[x, y + b] = c
    x0, y0 = AT[d, lv]; pulse = wave(t, 1 if lv == 2 else 2, .1) if not walk else wave(t, 2)     # the cracks: shut, a thread, open, shut
    for (x, y), c in rows(x0, y0, CRACK[d, lv]).items():
        v = pulse * 1.3 + .45 - abs(y - y0 - 4) * .16
        if (x, y) in body and all(q in body for q in n4((x, y))) and v > -.35: front[x, y] = c if v > .45 else {'W': 's', 's': 'o', 'o': 'r'}[c] if v > 0 else 'w'
    front = {**hd, **front}
    return Look(body, plug(body, front), front, glow, {})
_two = turned(dress)
def dress(fr, lv, t):
    if lv == 1: return old.dress(fr, 1, t)
    q = _two(fr, lv, t); return q
