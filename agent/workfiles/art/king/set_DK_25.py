# set_DK_25.py: the crown bites: crown above, collar below, one jaw of dark steel with few long teeth, hinged at his ears; it shuts on his face
from parts3_DK_24 import *
NAME = 'the crown bites'
LINE = 'The crown has teeth down, the collar has teeth up, and his face is in between.'
LEVELS = ('an iron collar with teeth creeps up his chin', 'the crown has teeth too: two fangs beside his face, and they snap', 'crown and collar are one great jaw of dark steel, hinged at his ears. Standing it shuts on him like a visor and leaves only his eyes; he cranks it open again')
CROWN = {1: '''
..W....W....y..
.Wy...Wyb...yb.
.yyn.WyybnnWbn.
.yybWyybbnybbn.
.WyobbyobbnobN.
.nbbnbbbnnbnnN.''', 2: '''
.......W.......
.W....Wyb....y.
Wyn...Wyb...Wbn
Wybn.WyobnnWybn
.yybWyyoubybbn.
.yybbyyoubnbbn.
.WWyoyyybbobbn.
.nbbnbbbnnbnnN.''', 3: '''
........W........
.......Wyb.......
.W.....Wyb.....y.
Wyn....Wyb....Wbn
Wybn..WysbnnnWybn
.yybn.Wyoubn.ybn.
.yybbWyyoubnybbn.
..WyybbyoubnbbN..
..WyoyWWyybbobn..
..nbbnbbbbnnbnN..'''}
CROWN = {k: v.replace('N', 'n') for k, v in CROWN.items()}
DARK = dict(W='W', y='b', b='n', n='n')                # the steel of 2 and 3: a level darker, only edges and teeth are light
CROWN = {k: v if k == 1 else ''.join(c if c == 'W' and (i % 3 or k == 2) else DARK.get(c, c) for i, c in enumerate(v)) for k, v in CROWN.items()}
UP = {2: (-10, -19, '''
..kkkkkkkk
.kybbbbbbb
kybnnobnnn
kbnnkkkkkk
kkyWk.....
.kyWk.....
.kyWk.....
..kWk.....
...k......'''), 3: (-11, -19, '''
..kkkkkkkkk
.kybbbbbbbb
kybnonnnonn
kbnnnnnnnnn
kkkyWWkkkkk
..kyWWk....
..kyWWk....
..kbyWk....
...kyWk....
...kyWk....
....kWk....
....kk.....''')}                                      # the left half of the crown's jaw: a band with a long fang beside his face
LOW = {2: (-10, -11, '''
.kk.......
kybk......
kybnk.....
kybbnkkW..
.kybbbyWkk
.kkybobbyy
..kkybbbbb
....kkknnn
......kkkk'''), 3: (-12, -16, '''
.kkkk.......
kkybnk......
kyonnk......
kyonnk......
kybnkk......
kybnk.......
kybnk..kk...
kybbnk.kWk..
.kybbnkkWyk.
.kybbbnyWyk.
..kybobnyynk
...kybbbnnbb
....kkybobbb
......kkknnn
........kkkk''')}                                    # and of the collar's: hinges up at his ears, one long tooth under each eye
SUP = {2: (-6, -19, '''
.kkkkkkkkkkkkkk..
kybbbbbbbbbbbbbk.
kbnnonnnnonnnnnbk
.kkkkkkkkkkkkbbnk
............kyWk.
............kyWk.
............kyWk.
.............kWk.
..............k..'''), 3: (-7, -19, '''
.kkkkkkkkkkkkkkkk..
kybbbbbbbbbbbbbbbk.
kbnnonnnnnonnnnnnbk
kbnnnnnnnnnnnnbbbnk
.kkkkkkkkkkkkkkyWWk
.............kkyWWk
..............kyWWk
..............kbyWk
...............kyWk
...............kyWk
................kWk
.................k.''')}                             # the same in profile, to the right
SLOW = {2: (-6, -12, '''
kkkk...........
kybnk..........
kybnnk.....kk..
.kybbnkk..kWk..
.kkybbbnkkkWykk
...kybbobbyyybk
....kkybbbbobbk
......kkknnnnkk
.........kkkkk.'''), 3: (-8, -16, '''
..kkkkk...........
.kybbnnk..........
.kybonnk..........
.kybnnnk..........
.kybnnk...........
..kybbnk..........
..kybbnk.....kk...
...kybbnk...kWk...
...kkybbnkk.kWyk..
....kybbbbnkkWykkk
.....kybbobbbyyybk
......kkybbbbobbnk
........kkkybbbnnk
...........kkkkkk.''')}
def whole(spec, even=True):                           # both halves, the right one a tone down
    x, y, g = spec; h = rows(x, y, g); return h | {p: {'y': 'b', 'b': 'n', 'W': 'y'}.get(c, c) if c != 'W' or p[1] % 2 else 'W' for p, c in mirror(h).items()}
def shear(px, k, x0): return {(x, y + round(k * max(0, x - x0))): c for (x, y), c in px.items()}
def jaws(d, k, level, cr):                            # (the dark of the mouth, the collar's jaw, the crown's jaw with the crown on it): k 0 open .. 1 shut
    if d == 'right':
        u = shear(over(rows(*SUP[level]), cr), -lerp(.24, 0, k), -6); l = shear(rows(*SLOW[level]), lerp(.14, -.12 if level == 3 else -.06, k), -5); return {(x, y): 'k' for x in range(1, 8) for y in range(-14, -8)} if k > .8 else {}, l, u
    dy = round(lerp(0, 2, k)); up_ = -round(lerp(0, 3 if level == 3 else 2, k)); u = move(over(whole(UP[level]), cr), 0, dy - 1); l = whole(LOW[level])
    if d == 'up': u = {p: c for p, c in u.items() if p[1] < -14 or 'W' not in (c,) and p[1] < -15}; u = move(over({p: ('b' if c in 'Wy' else c) for p, c in whole(UP[level]).items() if p[1] <= -16}, cr), 0, dy - 1); l = {p: {'W': 'b', 'y': 'b'}.get(c, c) if p[1] < -4 and abs(p[0] + .5) < 6 else c for p, c in l.items() if not (abs(p[0] + .5) < 7 and p[1] < -6)}
    l = {(x, y + (up_ if abs(x + .5) < 8 or level == 2 else round(up_ * .4))): c for (x, y), c in l.items()}
    dark = {(x, y): 'k' for x in range(-9, 9) for y in range(-15, -5) if abs(x + .5) < 9 - max(0, y + 9) * 1.6}
    if d == 'up':                                     # from behind the collar is one closed plate in two lames, his hair above it
        back = {(x, y): 'k' if y in (-13, -9) else 'b' if y in (-12, -8) and x < 4 - (y + 12) else 'n' for x, y in dark if y >= -13}
        l = move(back, 0, up_) | l
    return dark, l, u
def bite(fr, t, level):                               # how far shut, 0..1: it creeps, waits a finger's breadth away, snaps, is cranked open again
    if fr.act == 'walk': return 0 if level == 1 or fr.dir == 'up' else (0, 0, 0, 0, 0, 0, .2, .4, .1, 0, 0, 0)[t % 12]
    if level == 3: return keyed(t, (0, 1), (8, 1), (9, .7), (10, .7), (11, .35), (12, .35), (13, 0), (18, 0), (22, .35), (23, .4)) if t else 1
    return keyed(t, (1, 0), (10, .45), (13, .45)) if t in range(1, 14) else (1, 1, 1, 1, 1, .8, .7, .4, .3, .1, 0)[(t - 14) % N] if (t - 14) % N < 11 else 0
def collar1(d, k):                                    # level 1: the lower bar alone, its teeth up at his chin
    if d == 'right': a = -4; X = range(a, 10); f = lambda x: lerp(-10, lerp(-4, -9, k), max(0, (x - a) / 14) ** .8)
    else: X = range(-9, 9); f = lambda x: lerp(-6, -9, k) - lerp(5, 2, k) * (abs(x + .5) / 10) ** 2
    b, g = {}, {}
    for x in X:
        y = round(f(x)); u = (x - X[0]) / len(X)
        for j in range(3): b[x, y + j] = ('W' if u < .4 else 'y') if j == 0 else ('y' if u < .3 else 'b' if u < .75 else 'n') if j == 1 else 'n'
        if (x - X[0]) % 5 == 2: b[x, y + 1] = 'o' if u < .6 else 'u'
    if d != 'up':
        for x in (0, 4, 8) if d == 'right' else (-5, -1, 3):
            for j in range(3): g[x, round(f(x + .5)) - 1 - j] = 'W'; g[x + 1, round(f(x + .5)) - 1 - j] = 'W' if j < 2 and x < 0 else 'y'
    return over(ringed(g), ringed(b))
COAT = '..wuuwkwwk.. .wuuwwkkwwk. .wukuuwkwkwk wuwkuuwkwkwk wuwkuowkokwk wuwkuuwkwkwk ybnkuuwkwybn ybnkuowkokbn .kkkuuwkwkk. ..kwuuwkwwk.'
HIDE = [(0, 0, 'u'), (.2, .18, 'w'), (.72, .7, 'k')]
BACK3 = [(0, 0, 'u'), (.12, .08, 'w'), (.3, .28, 'k'), (.36, .34, 'w'), (.6, .6, 'k'), (.68, .7, 'w'), (.84, .86, 'k')]
SPARK = ('..s.. .sWs. .oWWs ..o..', 's...s ..W.. .o..s ...u.', '..... ...s. u.... ....o')
CAPE = {1: ([(-10, -6, 5), (-5, -8, 7), (0, -9, 8)], [(-10, -6, 0), (-5, -8, -1), (0, -10, -2)]), 2: ([(-10, -6, 5), (-5, -9, 8), (1, -11, 10)], [(-10, -7, 0), (-5, -9, -1), (1, -13, -2)]), 3: ([(-10, -7, 6), (-5, -11, 10), (1, -14, 13), (4, -15, 14)], [(-10, -7, 0), (-5, -10, -1), (1, -16, -2), (4, -21, -2)])}
HEMS = {1: ((-12, -5, 3), (-5, 1, 2), (1, 5, 3), (5, 13, 2)), 2: ((-13, -5, 3), (-5, 2, 2), (2, 13, 3)), 3: ((-22, -8, 4), (-8, 0, 2), (0, 7, 3), (7, 16, 4))}
def dress(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; up, side = d == 'up', d == 'right'; k = bite(fr, t, level); shut = k > .9
    front, glow, ground = {}, {}, {}
    m = dict(o='u', u='w', w='n') if k > .6 and level > 1 else {}
    if shut and level == 3: m = dict(o='w', u='w', w='k')
    hd = {p: m.get(c, c) for p, c in head.items() if p[1] >= -17 + b}
    legs = dimmed(feet(fr, -2), dict(u='w', w='n', o='u', r='w')); sw = hang(fr, t, 1.1 + .4 * (level == 3), .7)
    c = cloth(CAPE[level][side], folds(HIDE if level < 3 else BACK3), (lambda v: -abs(sw(v)) - 1.5 * v * walk) if side else sw, b)
    c = ringed(hemmed(tongues(c, fingers(t, walk, *HEMS[level])), 'uo' if level < 3 else 'ou', 1))
    if level == 1: cr = atop(CROWN[1], fr, t, on='yb'); q = move(collar1(d, k), 0, b); hd = over(hd, eyes(fr))
    else:
        cr = move(atop(CROWN[level], fr, t, -19, 2, 'yb', 'W'), side * 1, -b)
        dark, q, u = jaws(d, k, level, cr); q, u, dark = (move(z, 0, b) for z in (q, u, dark)); hd = over(dark, hd)
    if side:
        trunk = move(ringed(grid('..wuk. .wuuwk .wwuuk .wwuok .kwuuk .wwuok .kwuuk .wwuuw.', -4, -3)), 0, b)
        body = over(legs, trunk, c, sidearm(fr, t, 'uwk', 'yb'), hd, cr if level == 1 else {}, q)
    elif up: body = over(legs, ringed(suit(COAT, -6, -10, fr, t)), c, hd, cr if level == 1 else {}, q)
    else: body = over(c, legs, ringed(suit(COAT, -6, -10, fr, t)), hd, cr if level == 1 else {}, q)
    if level > 1: body = over(body, u)
    if shut and level == 3 and not up: body.update({(x, y): 'n' if y > -10 + b else 'b' if x < 1 else 'n' for (x, y), c in body.items() if c in 'Wy' and -13 + b <= y <= -6 + b and (-7 < x < 6 if not side else x < 8)})
    if shut and level == 3 and d == 'down': body.update({(x, y): 'k' for x in range(-5, 5) for y in range(-14 + b, -10 + b)})
    if not up: body.update(eyes(fr, below='u' if shut and level == 3 else None))
    t0 = 0 if level == 3 else 14
    if not walk and t0 <= t < t0 + 3:                     # the snap: sparks off the iron, flakes of rust fall
        for x, y in ((9, -13), (-12, -13)) if not side else ((7, -12),): glow.update(move(rows(x, y, SPARK[t - t0]), (t - t0) * (1 if x > 0 else -1), -(t - t0) + b))
    if not walk:
        for a, x, v in ((t0, -9, -.5), (t0 + 1, 8, .6))[:level]: glow.update(fall(t, a, 5, x, -9, v, 2, ('ou uk', '.o uk', '... uwk'), 3))
    return done(Look(body, {}, front, glow, ground))
dress = turned(dress)
FLOATS = False
