# set_L17.py: the paper town: his cape is a stiff folded card with a town printed on it; when he stops it stands up behind him, and a step folds it flat again
from parts3_L16 import *
FLOATS = True                                           # a card that is falling flat may lie loose for a step
NAME = 'the paper town'
LINE = 'When he stops, his town stands up behind him.'
LEVELS = ('Two card houses stand up behind him with tabs and white cut edges; walking they lie flat, printed on a stiff folded cape.',
          'A town wall with a gate and two towers stands up; it goes flat with a clap, and scraps of paper fly.',
          'A whole hill of houses in three rows with a keep; the windows light up one after the other, flags fly on the roofs, and a folded paper bird circles.')
CROWN = {1: '''
......s......
s....sso....s
so...sso...so
sso.ssooo.sso
ssossssooossoo
ssossssooossoo
uuuuuuuuuuuuw''', 2: '''
.....sssoo.....
sso..sssoo..sso
sso..sssoo..sso
sssoosssoossoo.
sssoossosoossoo
sWsoossksoossou
sssoossksoossou
uuuuuuuuuuuuuuw''', 3: '''
.......W.......
......sro......
..W..srrwo..W..
.srw.sssoo.srw.
srrwwsskoosrrww
sssoossksoossso
sksoosssoosskso
sksoossssoossko
sssoossssoossoo
uuuuuuuuuuuuuuw'''}
FRONT = {1: '''
.WWWWkWWyy.
bbbbWWWyybbn
bbybbWybbnbn
bbybbsbbbnbn
bbybbsbbbnbn
obybbsbbbnbu
..bbbsbbbn..
..WWWWWyyy..''', 2: '''
.WWWWkWWyyy.
WbbbWWWybbyy
bbybbWybbnbn
bbybbsobbnbn
bbybbsobbnbn
obybbsobbnbu
..bbbsobbn..
..WWWWWyyy..''', 3: '''
.WWWWkWWyyy.
WWbbWWWybyyy
ssbbbWybbbou
bbybbsobbnbn
bWWWWssyyyyn
obybbsobbnbu
..bbbsobbn..
..WWWWWyyy..'''}
SIDE = '''
.WWWyy..
WWbbWWW.
bbbbbyb.
bybbbbs.
bybbbbs.
bybbbbs.
WWWWyyy.'''
#    a card house by its foot: roof rows, wall rows; * is a window that lights up in its turn
HOUSE = {'a': '''
...rw....
..rrww...
.rrrwww..
rrrrwwww.
rrrrrwwww
.WWWWyy..
.W*Wy*y..
.WWWWyy..
.WkWWyy..''', 'b': '''
..rw...
.rrww..
rrrwww.
rrrrwww
.WWWyy.
.W*Wyy.
.WWWyy.''', 'c': '''
...s...
..rw...
.rrww..
rrrwww.
.WWyy..
.*Wy*..
.WWyy..
.W*yy..
.WWyy..
.WWyy..''', 'tower': '''
W.WW.yy.
WWWWWyyy
WWWWWyyy
.WWWyyy.
.W*Wyyy.
.WWWyyy.
.WWWy*y.
.WWWyyy.
.WWWyyy.
.WWWyyy.''', 'wall': '''
WW.WW.WW
WWWWWWWW
WyyyyyyW
WWWWWWWW
WWWWWWWW''', 'gate': '''
W.WW.WW.yy.y
WWWWWWWyyyyy
WWrrrrwwwyyy
WWkkkkkkkyyy
WWkuwuwuky*y
WWkuwuwukyyy
WWkuwuwukyyy
WWkuwuwukyyy''', 'keep': '''
W.WW.W.yy.y.y
WWWWWWWyyyyyy
.WWWWWWyyyyy.
.W*WW*Wyy*yy.
.WWWWWWyyyyy.
.WWkkkkkyyyy.
.WWkuwukyyyy.
.WWkuwukyyyy.
.WWkuwukyyyy.'''}
def card(k, x, y, up, lit=0., wob=0):                  # a drawing that stands on its foot at x, y; up 0..1: how far it has stood up; lit: how many of its windows burn
    g = HOUSE[k].split(); h = len(g); n = max(1, round(h * up)); o = {}
    for j in range(n):                                 # from the foot; lying down it gets shorter
        r = g[h - 1 - min(h - 1, int((j + .5) / up))] if up > 0 else g[-1]
        for i, c in enumerate(r):
            if c != '.': o[x + i + round(wob * j / h), y - j] = ('s' if lit else 'b') if c == '*' else c
    if k in 'abc':                                     # cut out of card: a white edge left round the red roof, a tab folded out at the foot
        o = {(p[0] + a, p[1] + b): 'W' if a <= 0 else 'y' for p, c in o.items() if c in 'rw' for a, b in ((-1, 0), (0, -1), (1, 0))} | o
        m = x + len(g[0]) // 2; o |= {(m - 1, y + 1): 'W', (m, y + 1): 'W', (m + 1, y + 1): 'y'}
    return o
#    the town: (row, drawing, x of its left side, y of its foot, step at which its window lights); row 0 is nearest to the eye
TOWN = {'down': {1: [(0, 'a', -18, 0, 5), (0, 'b', 9, 0, 9)],
                 2: [(1, 'wall', -17, -1, 0), (1, 'wall', 9, -1, 0), (0, 'tower', -13, 0, 5), (0, 'tower', 5, 0, 9), (0, 'b', -23, 1, 7), (0, 'b', 16, 1, 11)],
                 3: [(2, 'c', -14, -8, 4), (2, 'c', 7, -8, 10), (1, 'a', -20, -4, 6), (1, 'a', 11, -4, 3), (0, 'b', -24, 1, 8), (0, 'b', 17, 1, 5), (0, 'b', -14, 1, 11), (0, 'b', 8, 1, 7)]},
        'up': {1: [(0, 'a', -14, 2, 5), (0, 'b', 4, 2, 9)],
               2: [(1, 'gate', -6, 0, 3), (0, 'tower', -14, 1, 5), (0, 'tower', 5, 1, 9), (0, 'b', -21, 3, 7), (0, 'b', 13, 3, 11)],
               3: [(2, 'keep', -7, -3, 4), (1, 'c', -14, -2, 10), (1, 'c', 7, -2, 6), (1, 'a', -21, 1, 3), (1, 'a', 12, 1, 8), (0, 'b', -15, 4, 5), (0, 'b', -4, 4, 9), (0, 'b', 8, 4, 11)]},
        'right': {1: [(0, 'a', -14, -1, 5), (0, 'b', -22, 0, 9)],
                  2: [(1, 'tower', -13, -1, 5), (1, 'wall', -20, -1, 0), (0, 'tower', -26, 0, 9), (0, 'b', -16, 2, 7)],
                  3: [(2, 'c', -13, -7, 4), (1, 'a', -20, -4, 6), (0, 'b', -26, 2, 9), (0, 'b', -14, 2, 8)]}}
#    the card the town stands on, his cape laid down: (half its breadth or its two ends, upper and lower row), the hill of level 3: a line of heights
BASE = {'down': {1: (-19, 18, -1, 1), 2: (-24, 23, -1, 2), 3: (-25, 24, -1, 2)}, 'up': {1: (-15, 14, -1, 4), 2: (-22, 21, 0, 4), 3: (-23, 22, 0, 5)}, 'right': {1: (-23, -4, -1, 1), 2: (-27, -4, -1, 3), 3: (-28, -4, -1, 3)}}
def base(d, lv, u, flat_):                                    # gold rim, folds across it
    x0, x1, y0, y1 = BASE[d][lv]; m = -4 if d == 'right' else 0; x0, x1 = round(m + (x0 - m) * u), round(m + (x1 - m) * u); o = {}
    for y in range(y0, y1 + 1):
        for x in range(x0 + (y == y0), x1 + 1 - (y == y0)): o[x, y] = 'o' if y == y1 and x > (x0 + x1) / 2 else 's' if y == y1 else 'b' if (x - m) % 7 == 0 else 'W' if y == y0 else 'y'
    if flat_ and y1 - y0 > 3:                                      # folded, the roofs are a print again
        for x in range(x0 + 2, x1 - 5, 7): o |= {p: c for p, c in rows(x, max(y0 + 1, (y0 + y1) // 2 - 1), '.rw.. rrww. bbbb.').items() if p in o and p[1] < y1}
    return o
def hill(d, u):
    o = {}; m = -8 if d == 'right' else -.5; w = 19 if d == 'right' else 21
    for x in range(-28, 28):
        e = abs(x - m) / w
        if e < 1 and not (d == 'right' and x > -4):
            h = round((13 if d != 'up' else 9) * u * (1 - e ** 1.5)) // 3 * 3
            for y in range(-h, 1): o[x, y] = 'W' if y == -h else 'y' if x < m + 6 else 'b'
    return o
UP0, FOLD = 19, 15
def rise(t, row):                                      # it folds at 15 from behind to the front, lies at 18, and stands up again from the front to the back
    a = (t - UP0 - row * 1.4) % N; down = (t - FOLD - (2 - row) * .5) % N
    if FOLD <= t < UP0: return max(0., 1 - max(0, t - FOLD - (2 - row) * .5) / 2.2)
    a = (t - UP0 + (N if t < FOLD else 0)) - row * 1.4
    if a <= 0: return 0.
    return 1.25 * ease(a / 2.5) if a < 2.5 else 1 + .25 * (1 - (a - 2.5) / 1.) if a < 3.5 else 1.
def flag(x, y, t, ph): return {(x, y): 'u', (x, y - 1): 'u', (x, y - 2): 'u'} | {(x + 1 + i, y - 2 + round(.8 * wave(t, 3, ph - i * .25)) * (i > 0) + j): 'r' if i < 2 else 'w' for i in range(3) for j in range(2 if i < 2 else 1)}
def town(fr, lv, t):                                   # rows from the back to the front
    d = 'right' if fr.dir == 'left' else fr.dir; u0 = min(1, rise(t, 0)); ls = [base(d, lv, .7 + .3 * u0, u0 < .4)]
    if lv == 3 and rise(t, 1) > .1: ls.append(hill(d, min(1.1, rise(t, 1))))
    for row, k, x, y, on in sorted(TOWN[d][lv], key=lambda a: -a[0]):
        u = rise(t, row); a = (t - UP0) % N - 4 - row
        if u <= .3: continue
        q = card(k, x, y, u, on <= t < FOLD, 1.4 * sin(a * 2.2 + x) * max(0, 1 - a / 4) if a >= 0 else 0); ls.append(q)
        if lv == 3 and k in ('c', 'keep') and u >= 1: top = min(q, key=lambda p: p[1]); ls.append(flag(top[0], top[1] - 1, t, x * .1))
    return ls
def board(fr, lv, t):                                  # the cape while he walks: a stiff card in folds like a map, gold edge, the town printed on it, one corner bent; the hem of 2 is cut in battlements
    d = fr.dir; b = fr.bob; back = d != 'right'; clap = [0, 0, 1, 2, 1, 0][t % 6]; o = {}; W_, H_ = {1: (20, 12), 2: (22, 14), 3: (28, 15)}[lv]; n = 4 if lv < 3 else 6; ink_ = {}
    if d == 'down': ink_ = {(x + dx, y + dy): c for dx, dy, k in SPOTS[lv] for (x, y), c in rows(0, 0, SPOT[k]).items()}
    else: g = PRINT[lv].split(); ink_ = rows((W_ - len(g[0])) // 2, max(3, (H_ - len(g)) // 2 + 1 - (not back)), PRINT[lv])
    for i in range(W_):
        f = i * n / W_; panel, v = int(f), f % 1; zig = round((1.3 + .3 * lv) * (v if panel % 2 == 0 else 1 - v)); k = W_ - 1 - i; e = abs(i - W_ / 2 + .5); cut = 2 if lv == 2 and (i // 3) % 2 == 1 else 0; zig -= round(1.3 * clap * max(0, e - 5) / (W_ / 2 - 5)) if back and (i < W_ / 2) == (t % 12 < 6) else 0   # the outer panels clap at their folds, one after the other
        y0 = -11 + b + (zig if e > 6 else 0) if back else -11 + b + zig + round(k * (.32 - .07 * clap)); y1 = -12 + b + H_ + zig - cut if back else -12 + b + zig + round(H_ * .8) + round(k * (.36 - .07 * clap)) - cut
        for y in range(y0, y1 + 1):
            j = y - (-11 + b + zig + (0 if back else round(k * (.34 - .07 * clap)))); c = 'y' if panel % 2 and v > 1 - 2.2 * n / W_ or i > W_ * .84 else 'W'; ear = (k if back else i) + y1 - y
            if ear < 3 and lv != 2: continue
            if ear < 6 and lv != 2 and (k if back else i) > 0 and y < y1: c = 'n' if ear == 3 else 'b'
            elif y == y1 or i in (0, W_ - 1) or y == y0: c = 's' if i < W_ * .6 else 'o'
            elif (i, j) in ink_: c = c if ink_[i, j] == 'W' else ink_[i, j]
            elif v < n / W_ and panel and j % 3: c = 'b'   # the fold, a broken line
            o[i - W_ // 2 if back else -4 - round(k * .8), y] = c
    return {(x, y): c for (x, y), c in o.items() if y < 9}
SCRAP = ('WWy .Wy', '.Wr rrw', 'WW yW .y', '.yW yW.')
PLANE = ('...Wy.... ...WWy... W..WWybWs WWWWWWyb. .yWWWyb.. ...yb....', '.......Ws W.WWyyyb. WWWWWWyb. .yWWWyb.. ...yb....', '.......Ws W.....yb. WWWWWWyb. .yyyyyb.. ..WWyb... ..Wyb.... ..yb.....')
def scraps(fr, lv, t):                                 # a clap throws off chips of card; at level 3 a paper plane flies out of the town
    o = {}; go = fr.act == 'walk'; d = fr.dir
    for j in range(lv):
        a = (t - (j * 8 + 3 if go else FOLD + 3 + j)) % N
        if a > 7: continue
        gx, gy = left_behind(fr, a) if go else (0, 0); x0 = ((-18, 17, -20)[j] if d in ('up', 'down') else -24 + 3 * j); s_ = -1 if x0 < 0 else 1
        o |= rim(rows(round(x0 + s_ * a * 1.1 + gx * .6), round((-4 if d in ('up', 'down') else -11) - 6 * sin(a / 7 * pi) + a * .8 + gy * .6), SCRAP[(a // 2 + j) % 4]))
    if lv == 3:
        a = (t - (2 if go else 1)) % N
        if a < 13: x, y = -29 + a * 4, -30 - 7 * sin(a / 12 * pi) + a * .6; o |= rim(rows(round(x), round(y), PLANE[(0, 1, 2, 1)[a % 4]]))
    return inside(mirror(o) if d == 'left' else o)
PRINT = {1: '''
..r.......r...
.rrr.....rrr..
rrrrr...rrrrr.
bWWWb...bWWWb.
bWbWb...bWbWb.
bbbbb...bbbbb.''', 2: '''
b.b.b......b.b.b
bbbbb......bbbbb
bWWWbb.bb.bbWWWb
bWbWbbbbbbbbWbWb
bWWWbbWWWWbbWWWb
bWWWbWrrrrWbWWWb
bbbbbbrrrrbbbbbb''', 3: '''
........rr........
.......rrrr.......
..r...rrrrrr...r..
.rrr..bWWWWb..rrr.
rrrrr.bWbbWb.rrrrr
bWWWb.bWWWWb.bWWWb
bWbWb.bWnnWb.bWbWb
bWWWb.bWnnWb.bWWWb
bbbbbbbbnnbbbbbbbb'''}
SPOT = {'h': '..r.. .rrr. rrrrr bWWWb bWbWb bbbbb', 't': 'b.b b.b bbb bWb bbb', 's': '.r. rrr bWb bbb'}
SPOTS = {1: ((1, 5, 's'), (16, 4, 's')), 2: ((1, 4, 't'), (18, 4, 't')), 3: ((1, 5, 'h'), (22, 4, 'h'))}   # from the front he covers the middle: a house at each side
BACK = '''
.WWWWWWWyyy.
WbbbbbbbbnnW
bbybbbbbbnbn
bbybbbbbbnbn
bbybbbbbbnbn
obybbbbbbnbo
..bbbbbbbn..
..WWWWWyyy..'''
def dress(fr, level, t):
    d, lv = fr.dir, level; go = fr.act == 'walk'; lift = -1 if not go and t in (UP0 + 2, UP0 + 3, UP0 + 4) else 0; up = lambda p: move(p, 0, fr.bob + lift); bt = boots(fr, 'WWy', 'uuw', 'uuw', 'uww')
    cr = move(glint(crown(fr, CROWN[lv], t=t, tilt=.06), t, at0=6), 0, lift); tw = [board(fr, lv, t) if d != 'left' else board(at('walk', 'right', t), lv, t)] if go else town(fr, lv, t)
    if d == 'down': ls = tw + [bt, up(rows(-6, -10, FRONT[lv]))]
    elif d == 'up': ls = [bt, up(rows(-6, -10, BACK))] + tw + [up(rows(-5, -11, 'WWWWWWWyyy'))]
    else:
        ls = tw + [bt, up(rows(-4, -10, SIDE)), up(sleeve(fr, 'b', 'n', 'W'))]
        if d == 'left': ls = [mirror(q) for q in ls]
    body = stack(*ls); body.update(move(headpx(fr), 0, lift)); body.update(rim(cr)); return Look(close(inside(body)), glow=scraps(fr, lv, t))
