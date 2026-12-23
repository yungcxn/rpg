# sets.py [sets]: draws every strip. the man is one table (trunk, legs, arms: the player's place, height and width), a level lays its idea on him
import sys
import os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from eng import *
# how each one breathes: trunk, head, what hangs or sticks out; 1 is a px lower
BREATH = {'a': ((0, 0, 0, 1, 1, 1, 0, 0), (0, 0, 0, 0, 1, 1, 1, 0), (0, 0, 0, 0, 0, 1, 1, 0)),   # the head follows the shoulder
          'b': ((0, 0, 1, 1, 1, 1, 0, 0), (0, 0, 0, 1, 1, 1, 1, 0), (0, 0, 0, 0, 1, 1, 1, 0)),   # long and low, half the time down
          'c': ((0, 0, 0, 1, 1, 0, 0, 0), (0, 0, 0, 0, 1, 1, 0, 0), (0, 0, 0, 0, 1, 1, 1, 0)),   # short, the shafts tremble after
          'd': ((0, 0, 1, 1, 1, 1, 0, 0), (0, 0, 0, 0, 1, 1, 1, 0), (0, 0, 0, 0, 0, 1, 1, 0)),   # the weight pulls him down first, the head last
          'e': ((0, 0, 0, 0, 1, 1, 1, 0), (0, 0, 0, 1, 1, 1, 0, 0), (0, 0, 0, 0, 0, 1, 1, 0)),   # the head sinks first, then the bound chest
          'f': ((0, 1, 1, 0, 0, 0, 0, 0), (0, 0, 1, 1, 1, 0, 0, 0), (0, 0, 0, 1, 1, 0, 0, 0))}   # a small breath with nothing in it
def make(k, f, l):
    global BR, HD, LT
    BR, HD, LT = BREATH[k]; return S[k](f, l)
L = {}  # the skin: Y light, B shade
def skin(t, s, m=None): return {k: {'Y': s[0], 'B': s[1]}.get(c, (m or {}).get(c, c)) for k, c in t.items()}
TD = '''
36 ...urrrrrrrrw
37 ..uuurrrkrrwww
38 ....uuurruwww
39 .....uuuruww
40 .....uuuuwww
41 .....uuuwwww
42 .....uuwwkww
'''
LD = '''
42 .....nnnnnn
43 .....nnnnnn
44 .....nn..nn
45 .....nn..nn
46 ....uuu..uww
'''
TR = '''
36 ....rrrrrrr
37 ....rrrrrrw
38 ....rwwwwuw
39 ....rwwwwuw
40 ....rwwwwuw
41 ....rwwwwuw
42 ....wwwuwkw
'''
LR = '''
42 .....nnnnnn
43 .....nnn.nn
44 .....nnn.nn
45 .....nnn.nn
46 .....uuuu.ww
'''
AL = '''
37 ..uu
38 ..uu
39 ..uu
40 ..ww
41 ..YB
42 ..YB
43 ..YB
'''
AR = '''
37 ............ww
38 ............ww
39 ............ww
40 ............ww
41 ............YB
42 ............YB
43 ............YB
'''
AN = '''
37 ......uu
38 ......uu
39 ......uu
40 ......uw
41 ......YB
42 .......YB
43 .......YB
'''
trunk = lambda b=None: squeeze(b or BR, 36, 43)
def man(f, s, m=None, arms='LR', b=None, td=None, ld=None, al=None, ar=None, an=None, lm=None):
    F = Fig(); F.s = s; b = b or BR
    if f == 'down':
        F.add(px(ld or LD, m=lm)); F.add(skin(px(td or TD), s, m), trunk(b))
        if 'L' in arms: F.add(skin(px(al or AL), s, m), shift(b), 'lrd')
        if 'R' in arms: F.add(skin(px(ar or AR), s, m), shift(b), 'lrd')
    else:
        F.add(px(ld or LR, m=lm)); F.add(skin(px(td or TR), s, m), trunk(b))
        if 'N' in arms: F.add(skin(px(an or AN), s, m), shift(b), 'lrd')
    F.body = [id(q[0]) for q in F.l]
    return F
S = {}
def strip(k):
    def w(fn): S[k] = fn; return fn
    return w
FIX = {'down': ((30, 34, 'W'),), 'right': ((35, 33, 'W'),)}

# a Long Arm
BONE = {'W': 'W', 's': 's'}
@strip('a')
def a(f, l):
    s = 'yb'; g = lambda t, x=0: skin(px(t, 24 + x), s)
    if f == 'down':
        td = TD if l < 3 else '''
36 ...srrrrrrrrw
37 ...WWrrrkrrwww
38 ....kkkkruwww
39 ....WWWWkuww
40 ....kkkkkwww
41 ....sWWWkwww
42 .....kkkkwww
'''
        F = man(f, s, arms='R', td=td)
        arm = {1: g('''
37 ....uu
38 ....uu
39 ...uuu
40 ...uu
41 ..uuw
42 ..YB
43 ..YB
44 ..YB
45 .YYYB
46 .Y.YB
''', -2), 2: g('''
36 ..............uu
37 .............uuYB
38 ............YYYB
39 ...........YYYB
40 .........YYYB
41 ........YYYB
42 ........WYB
43 ........YYB
44 .......YYB
45 .....YYYYB
46 ..YYY.YY.YB
''', -12), 3: g('''
35 ........WWs
36 .......WWWssWWWWWs
37 .......WWssssssWWs
38 .......Wss......s
39 ......WWs
40 ......Ws
41 ......Ws
42 .....WWs
43 ...WWWWWss
44 ..WWs.WWs.Ws
45 .WWs..Ws..Wss
46 .Ws...Ws...Ws
''', -14)}[l]
        F.add(arm, squeeze(BR, 36, 41), 'lrd' if l < 3 else 'lrud')
    else:
        td = TR.replace('rwwww', 'wwwww') if l < 3 else '''
36 ....rrrrrrw
37 ....rrrrrww
38 ....kkkkrww
39 ....WWWWWkw
40 ....kkkkkkw
41 ....sWWWWkw
42 .....kkkkkw
'''
        F = man(f, s, arms='', td=td)
        arm = {1: g('''
37 ........uu
38 .......uuu
39 .......uu
40 ......uuu
41 .....uuw
42 .....YB
43 ....YYB
44 ....YB
45 ...YYYB
46 ...Y.YB
''', -2), 2: g('''
36 ................
37 .................uuB
38 ...............uYYB
39 .............YYYYB
40 ...........YYYBB
41 ..........YYYB
42 ..........WYB
43 ..........YYB
44 .........YYB
45 .......YYYYB
46 ....YYY.YY.YB
''', -12), 3: g('''
35 ..........WWs
36 .........WWWssWWWWWs
37 .........WWssssssWWs
38 .........Wss......s
39 ........WWs
40 ........Ws
41 ........Ws
42 .......WWs
43 .....WWWWWss
44 ....WWs.WWs.Ws
45 ...WWs..Ws..Wss
46 ...Ws...Ws...Ws
''', -13)}[l]
        F.add(arm, squeeze(BR, 36, 41), 'lrd' if l < 3 else 'lrud')
    return F.head(f, s, FIX[f], b=HD)

# b Both Arms
BD = '''
36 ....brrrrrrn
37 ..bbbbrrrrnnnn
38 .....bbrrnn
39 .....bbbrnn
40 .....bbbbnn
41 .....bbbnnn
42 .....bnbknn
'''
BRT = '''
36 ...bbbrrrrrr
37 ...bbbbrrrr
38 ...bbbnnrn
39 ...bbbnnnn
40 ....bbnnnn
41 ....bbnnnn
42 ....nbnnkn
'''
def mirror(g, c=63, m=None): return {(c - x, y): (m or {}).get(v, v) for (x, y), v in g.items()}
HAIR = {'u': 'w', 'w': 'n'}
HAND = {1: ".YYYB\n.Y.YB", 2: ".YYYB\nYY.YB", 3: "...WWWs\n.WWsWWs\nWWs.Ws.Ws\nWs..Ws..W"}
def at(x, y, t): return px('\n'.join(f'{y + i} {r}' for i, r in enumerate(t.split('\n'))), x)
@strip('b')
def b(f, l):
    s = 'yn'; g = lambda *q: skin(merge(*q), s); lm = {'n': 'w'}
    if f == 'down':
        F = man(f, s, arms='', td=BD, lm=lm)
        al = {1: g(line(26, 37, 23, 41, 'bb'), line(23, 41, 22, 44, 'YB'), at(20, 45, HAND[1])),
              2: g(at(19, 37, "......bb\n....bbbb\n..bbbbbb\n.bbbbnn\n...b.bn\n...n.b\n.....b"), line(19, 41, 19, 44, 'YB'), at(16, 45, "..YYB\nYYY.YB")),
              3: g(line(26, 37, 21, 40, 'bb'), line(19, 40, 18, 43, 'Ws'), at(18, 39, 'WWW\nWWWs'), at(13, 43, HAND[3]), at(23, 40, "bb\n.b"))}[l]
        F.add(al, squeeze(BR, 37, 42), 'lrd'); F.add(mirror(al, m={'b': 'n'}), squeeze(BR, 37, 42), 'lrd')
        F.head(f, s, FIX[f], b=HD, hy=2, hair=HAIR)
    else:
        F = man(f, s, arms='', td=BRT, lm=lm)
        n = {1: g(line(31, 38, 34, 41, 'bb'), line(35, 41, 37, 44, 'YB'), at(35, 45, HAND[1])),
             2: g(at(31, 38, "bb\nbbbb\nbbbbbb\n.bnbbb\n.b.n.b\n.n.n"), line(37, 41, 38, 44, 'YB'), at(37, 45, ".YYB\nYY.YYB")),
             3: g(line(31, 38, 37, 41, 'bb'), line(39, 40, 41, 43, 'Ws'), at(38, 39, 'WWW\nWWWs'), at(37, 43, HAND[3]), at(33, 40, "bb\nbb\n.b"))}[l]
        dx = {1: 6, 2: 7, 3: 8}[l]
        far = {(x + dx, y): {'y': 'b', 'b': 'n', 'W': 's', 's': 'u'}.get(c, c) for (x, y), c in n.items() if y > (40 if l < 3 else 37) and x > (34 if l < 3 else 36)}
        far = merge(line(32, 37, {1: 39, 2: 42, 3: 45}[l], {1: 41, 2: 41, 3: 40}[l], 'nn'), {k: c for k, c in far.items() if l != 2 or k[0] > 43})
        F.l.insert(0, (far, squeeze(BR, 37, 42), '')); F.add(n, squeeze(BR, 37, 42), 'lrd')
        F.head(f, s, FIX[f], b=HD, hx=1, hy=2, hair=HAIR)
    return F

# c Pincushion
VANE = ({-2: 'W', 2: 'y'}, {-2: 'W', -1: 'W', 1: 'y', 2: 'b'}, {-1: 'W', 1: 'b'}, {-1: 'y', 1: 'b'})
def arrow(x0, y0, x1, y1, vane=VANE):
    """a shaft from its root in him to its end; grey feathers stand off the last four px"""
    g = line(x0, y0, x1, y1, 's'); n = max(abs(x1 - x0), abs(y1 - y0)); st = abs(y1 - y0) >= abs(x1 - x0)
    for k, v in enumerate(vane):
        i = n - k; x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
        for d, c in v.items(): g[(x + d, y) if st else (x, y + d)] = c
    return g
def spear(x0, y0, x1, y1):
    g = line(x0, y0, x1, y1, 'su'); st = abs(y1 - y0) >= abs(x1 - x0); g.pop((x1 + 1, y1) if st else (x1, y1 + 1), None); return g
VOLLEY = {'down': {1: ((35, 38, 40, 27), (27, 39, 18, 38)),
                   2: ((35, 38, 40, 27), (27, 39, 18, 38), (29, 38, 23, 24), (28, 38, 17, 32), (36, 39, 42, 40, ())),
                   3: ((34, 38, 36, 21), (27, 39, 15, 38), (30, 38, 24, 20), (28, 38, 15, 28), (36, 40, 43, 41, ()), (28, 39, 13, 33))},
          'right': {1: ((29, 38, 19, 30), (28, 40, 18, 38)),
                    2: ((29, 38, 19, 30), (28, 40, 16, 38), (28, 39, 13, 34), (30, 37, 23, 24), (28, 42, 22, 42, ())),
                    3: ((29, 38, 17, 27), (28, 40, 13, 38), (28, 39, 11, 32), (30, 37, 21, 20), (28, 42, 20, 42, ()))}}
@strip('c')
def c(f, l):
    s = 'eb'; d = f == 'down'; F = man(f, s, arms='LR' if d else 'N')
    for q in VOLLEY[f][l]: F.l.insert(0, (arrow(*q), tip(BR, LT, 33) if q[3] < 32 else shift(BR), 'lrud'))
    if l == 3 and d: F.l.insert(3, (spear(36, 38, 46, 19), tip(BR, LT, 28), 'lrud')); F.add(px('38 ..yb\n39 .Wyb\n40 .Wy\n41 W', 31), shift(BR))
    if l == 3 and not d: F.l.insert(0, (spear(31, 37, 26, 16), tip(BR, LT, 28), 'lrud'))
    F.head(f, s, FIX[f], b=HD)
    if l > 1 and d: F.add(px('40 s\n41 s\n42 Ws\n43 Wyb' if 0 else '40 s', 31), shift(BR)) if 0 else 0
    return F

# d Great Blade
def rust(g, *spots):
    """old iron: a brown patch of 2 x 2 at each spot, where there is blade"""
    for x, y in spots:
        for a in (0, 1):
            for b, c in ((0, 'u'), (1, 'w')):
                if (x + a, y + b) in g: g[x + a, y + b] = c
    return g
@strip('d')
def d(f, l):
    s = 'ip'; dn = f == 'down'; F = man(f, s, arms='LR' if dn else 'N', an=AN.replace('YB', 'BB')); x = 0 if dn else 2
    if l == 1:
        F.add(px('''
29 uw
30 uuw
31 .uuw.o
32 ..uuoo
33 ...ooo
34 ..oooWy
35 ..o..Wy
36 ......Wy
''', 18 + x), shift(BR))
    if l == 2:
        F.l.insert(0, (merge(line(29, 38, 19, 34, 'Wy'), px('''
29 ....oo
30 .....o
31 uu...o
32 uuuuuoo
33 .wwuuoo
34 ....woo
35 ....oo
36 ....o
37 ...oo
''', 11)), shift(BR), 'lrud'))
        if dn: F.add(px('38 Wy\n39 WWy\n40 .WWy\n41 ..WWy\n42 ...WWy\n43 ....Wy\n44 .....W', 33), shift(BR))
        else: F.add(px('38 WWW\n39 yWWWW\n40 .yyWWW\n41 ....yyW', 35), shift(BR), 'lrud')
    if l == 3:
        F.l.insert(0, (merge(line(28 + x, 38, 20 + x, 25, 'WWyyb'), px('''
14 .uu
15 .ouw
16 ..uw
17 ..uuw
18 ...uw
19 ...uuw...o
20 ....uw.ooo
21 ....uuooou
22 ...ooooou
23 .oooooou
24 oooouu
25 oou
''', 13 + x)), shift(BR), 'lrud'))
        F.add(rust(line(31, 40, 36, 46, 'WWyyb'), (35, 43)) if dn else rust(line(33, 40, 37, 46, 'WWyyb'), (37, 43)), still, 'lrud')
    return F.head(f, s, FIX[f], b=HD)

# e Chained
def chain(x, y, n, up=False, back=False):
    '''n px of chain: a flat link with its hole, a link on edge, and so on; three px thick'''
    row = ('.yb..', 'ykkbW', '.bb..') if not up else None
    g = {}
    for i in range(n):
        for j in range(3):
            c = ('.yy...', 'WkkbWW', '.bb...')[j][i % 6]
            if c != '.': g[(x + j, y + i) if up else (x + (-i if back else i), y + j)] = c
    return g
CUFF = 'yWbb\nybbn\nbbnn'
def band(x, y, n, o=0):
    '''a chain pulled tight round him: links side by side, two px high'''
    return {(x + i, y + j): ('Wyb', 'ybn')[j][(i + o) % 4] if (i + o) % 4 < 3 else 'k' for i in range(n) for j in range(2)}
@strip('e')
def e(f, l):
    s = 'ep'; dn = f == 'down'
    al, an, ar = AL + '44 ..YB\n', AN + '44 .......YB\n', AR + '44 ............YB\n'
    if l == 3: al, an, ar = al.replace('41 ..YB', '41 ..uw'), an.replace('41 ......YB', '41 ......uw'), ar.replace('41 ............YB', '41 ............ww')
    if l == 3: an = an.replace('YB', 'BB')
    F = man(f, s, arms='LR' if dn else 'N', al=al, an=an, ar=ar)
    x = 25 if dn else 29
    if l > 1:
        if dn: F.l.insert(0, (merge(chain(11, 44, 9), chain(20, 43, 3), px('40 .yb\n41 yb\n42 yb\n43 yb', 22)), still, 'lrud'))
        else: F.l.insert(0, (merge(chain(11, 44, 12), chain(23, 43, 3), px('41 ..yb\n42 .yb\n43 yb', 25)), still, 'lrud'))
    if l < 3: F.add(px('40 yWyb\n41 ybbn', x), shift(BR), 'lrud')
    else:
        w = 12 if dn else 7; X = 26 if dn else 28
        F.add(band(X, 38, w), shift(BR), ''); F.add(band(X, 41, w, 2), shift(BR), '')
        if dn: F.l.insert(0, (merge(chain(52, 44, 9, back=True), chain(43, 43, 3, back=True), px('41 yb\n42 .yb\n43 ..yb', 38)), still, 'lrud'))
        else: F.l.insert(0, (merge(chain(49, 44, 11, back=True), px('42 yb\n43 .yb\n44 ..yb', 35)), still, 'lrud'))
    return F.head(f, s, FIX[f], b=HD)

# f Hollow
@strip('f')
def h(f, l):
    s = 'yb'; dn = f == 'down'
    td = {1: '''
36 ...urrrrrrrrw
37 ..uuurrrrrwww
38 ....uYYYYBww
39 .....ubBBnw
40 .....YYYYBw
41 .....ubBBnw
42 .....uYYBww
43 .....uwuwkw
''', 2: '''
36 ...urrrrrrrrw
37 ..YYurrrrrwYB
38 ....uWWkWsww
39 .....kkkkkk
40 .....WWkkWs
41 .....kkkkkk
42 .....uWkWsw
43 .....ukkkww
''', 3: '''
36 ...YrrrrrrrrB
37 ..YYWWWrrWWsYB
38 ....skb11bks
39 ....WWb11bWs
40 .......bb
41 .......Ws
42 .......ss
43 .......Ws
'''}[l] if dn else {1: '''
36 ....rrrrrrr
37 ....rrrrrrw
38 ....wwwuYYB
39 ....wwwukkk
40 ....wwwuYYB
41 ....wwwukkk
42 ....wwuuuYw
43 .....uwuwkw
''', 2: '''
36 ....rrrrrrr
37 ....rrrrrrr
38 ....wwwWWWs
39 ....wwkkkkk
40 ....wwkWWWs
41 ....wwkkkkk
42 ....wwuukWs
43 .....uwukkk
''', 3: '''
36 ....rrrrrrr
37 ....rrWWWWs
38 ....kkkb11s
39 ....kkWW11s
40 .......s
41 .......W
42 .......s
43 .......W
'''}[l]
    ld = ('''
43 .....nnnnnn
44 .....nn..nn
45 .....nn..nn
46 ....uuu..uww
''' if dn else LR) if l < 3 else ('''
44 .....nnnnnn
45 .....Ws..Ws
46 ....uuu..uww
''' if dn else '''
44 .....nnnnnn
45 .....WWs.Ws
46 .....uuuu.ww
''')
    al = {1: AL, 2: AL.replace('uu', 'YB').replace('ww', 'YB'), 3: '''
37 ..YB
38 ..YB
39 ..YB
40 ..W
41 ..s
42 ..W
43 ..Ws
44 ..Ws
'''}[l]
    ar = {1: AR, 2: AR.replace('ww', 'YB'), 3: '''
37 ............YB
38 ............YB
39 ............YB
40 .............s
41 .............u
42 .............s
43 ............Ws
44 ............Ws
'''}[l]
    an = {1: AN, 2: AN.replace('uu', 'YB').replace('uw', 'YB'), 3: AL and '''
37 ......YB
38 ......YB
39 ......YB
40 ......W
41 ......s
42 ......W
43 ......Ws
44 ......Ws
'''}[l].replace('.......YB', '......YB').replace(' ......', ' ....')
    if l == 2: ld += '''43 ...uu......ww
44 ...uu......ww
45 ...u........w
''' if dn else '''43 ...wuu
44 ...wu
45 ...w
'''
    F = man(f, s, td=td, ld=ld, arms='LR' if dn else 'N', al=al, ar=ar, an=an)
    return F.head(f, s, FIX[f], b=HD)

for k in () if __name__ != '__main__' else (sys.argv[1] if len(sys.argv) > 1 else ''.join(S)):
    for f in ('down', 'right'):
        for l in (1, 2, 3): make(k, f, l).save(f'{k}_{f}_{l}')
