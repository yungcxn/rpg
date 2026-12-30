# set_DK_3.py: the held face: a black man under a crown of hooks, and before him, on a gold arm, his face
from parts3_DK_3 import *
NAME = 'the held face'
LINE = 'His face is only what he holds up before it.'
LEVELS = ('His face hangs from the crown on a gold arm. It slips, and somebody looks at you over it.',
          'The face is tied on with silk ribbons, and gold leaf breaks off its rim when he lifts it.',
          'He holds three faces like cards: the boy, the man, the old one. When they sink they fan out, and the face of the boy weeps gold.')
CROWN = {1: '''
......WW......
WW....so....so
.Ws..Wsso..so.
.Wso.Wsso.sso.
.Wso.Wsso.sso.
.WssWssssossu.
.ssssssssssou.
.sppssippssip.
.ouuuuuuuuuuw.''', 2: '''
.......WW.......
.......so.......
......Wsso......
WW....Wpio....so
.Ws...Wiio...so.
.Wso.W.ss.o.sso.
.Wso.Ws.sso.sso.
.WssoWssssossso.
.Wssssssssssssu.
.sWssssssssssou.
.sipssiWpssipsu.
.ouuuuuuuuuuuuw.''', 3: '''
.......WW.......
......Wsso......
......Wpio......
.WW..WpWiio..so.
.Ws..Wipiio..so.
..W...Wsso..so..
WWWs.W.ss.o.sso.
.Wso.Ws.s.o.ssou
.WssoWsssso.ssou
.WsssWssssossssu
.sssssssssssssou
.WiWssWiWssWiWsu
.oouuuuuuuuuuuw.
..wwwwwwwwwwww..'''}
DARK = '''
..kkkkkkkkkk..
..nkkkkkkkkk..
.pnkkkkkkkkkk.
.pnkkkkkkkkkk.
.pnkkkkkkkkkk.
.pnkkkkkkkkkk.
.pnkkkkkkkkkk.
..pnkkkkkkkk..
...ppkkkkkk...'''
MAN = '.sssssoo. snnnnnnno snuunuuno suuuuuuuo sukkuukku suuuuuuuu onuwwuunu .onnnnnu. ..onnnu..'
OLD = '.sssssoo. sWWWWWWyo sWeeeeWyo seeeeeeeo sekkeekko seeuueeeo oWWWWWWyu .oWWWWyu. ..WWWWy.. ...WWy...'
BACKS = '.sssssoo. swwwwwwwo swnwwwnwo swwwwwwwo swkkwkkwo swwwwwwwo onwwwwwnu .onwwwnu. ..ouuuu..'      # a mask from inside: a rim, two holes
def hand(fr, t, lv, i):                               # the other two behind the first like cards in a hand: they open when it slips, a beat late each; 0 shut .. 1 open, rows down
    if fr.act == 'walk': return .3, low(fr, t - i, lv)
    n = low(fr, t - i, lv); return max(0, n) / 8, n
def face(fr):                                         # his own face to the px under one row of hair, in a gold rim
    b = fr.bob; o = {}
    if fr.dir == 'down':
        for (x, y), c in headpx(fr).items():
            r = y - b
            if r < -16 or r > -11: continue
            o[x, y] = c if c != 'k' or r == -12 and x in (-2, 1) else 's' if x < 0 else 'u'
        o |= {(x, -17 + b): 'W' if x == -3 else 's' if x < 2 else 'o' for x in range(-4, 4)}; o[-6, -16 + b] = o[5, -16 + b] = 'k'; o[-5, -16 + b] = 's'; o[4, -16 + b] = 'u'; o |= {(x, -10 + b): 'o' if x < 0 else 'u' for x in range(-3, 3)}
        return o
    for (x, y), c in headpx(fr).items():              # in profile it is a shell, two px of skin before a gold edge
        r = y - b
        if -17 < r <= -11 and x >= 1 and (c != 'k' or (x, r) == (3, -13)): o[x, y] = c
    o |= {(0, y + b): 's' if y < -12 else 'o' for y in range(-17, -10)}; o |= {(x, -17 + b): 's' for x in range(1, 5)}; o |= {(x, -10 + b): 'u' for x in range(1, 4)}
    return o
def low(fr, t, lv):                                   # how far the face hangs under the head: standing it slips, he lifts it, it slips
    if fr.act == 'walk': return lag(fr, t, 1) - fr.bob
    return tide(t, (0, 7), (7, 7), (10, -1), (11, 0), (17, 0), (20, 8), (22, 7))
FRONT = {1: [(-10, -5, 4), (-8, -7, 6), (-4, -8, 7), (1, -9, 8)], 2: [(-10, -6, 5), (-8, -8, 7), (-4, -8, 7), (-1, -11, 10), (3, -14, 13)], 3: [(-10, -6, 5), (-8, -9, 8), (-4, -10, 9), (0, -14, 12), (3, -17, 16), (5, -20, 18)]}
SIDE = {1: [(-10, -9, -2), (-7, -11, 0), (-3, -12, 1), (1, -13, 1)], 2: [(-10, -9, -2), (-7, -11, 0), (-3, -12, 1), (0, -16, 2), (2, -19, 3)], 3: [(-10, -9, -2), (-7, -11, 1), (-3, -13, 1), (0, -20, 3), (3, -28, 4)]}
CUT = {1: ((-10, -3, 2), (-3, 3, 1.4), (3, 9, 2)), 2: ((-15, -7, 3), (-7, 0, 2), (0, 7, 2), (7, 14, 3)), 3: ((-21, -12, 4), (-12, -4, 3), (-4, 4, 2), (4, 11, 3), (11, 19, 4))}
CUTR = {1: ((-13, -6, 2), (-6, 2, 1.4)), 2: ((-19, -12, 2), (-12, -5, 2), (-5, 3, 2)), 3: ((-28, -19, 2), (-19, -11, 3), (-11, -4, 3), (-4, 4, 2))}
FOLD = folds([(0, 0, 'i'), (.07, .05, 'p'), (.2, .17, 'n'), (.26, .22, 'k'), (.36, .3, 'p'), (.42, .37, 'k'), (.6, .63, 'p'), (.65, .69, 'k'), (.78, .8, 'p'), (.84, .87, 'n'), (.92, .94, 'k')])
BACK = folds([(0, 0, 'i'), (.06, .04, 'p'), (.2, .14, 'n'), (.26, .19, 'k'), (.32, .25, 'p'), (.44, .4, 'n'), (.5, .47, 'k'), (.57, .54, 'p'), (.68, .68, 'n'), (.74, .74, 'k'), (.8, .8, 'p'), (.9, .9, 'n'), (.95, .95, 'k')])
PROF = folds([(0, 0, 'i'), (.08, .08, 'p'), (.3, .26, 'n'), (.36, .32, 'k'), (.46, .46, 'p'), (.56, .58, 'k'), (.72, .72, 'p'), (.8, .8, 'k')])
def robe(fr, t, lv):
    walk = fr.act == 'walk'; sw = hang(fr, t, 3, .5); e = ('ip', 'eip', 'eip')[lv - 1]
    if fr.dir == 'right': s0 = sw; sw = lambda v: (-abs(s0(v)) - 1.5 * v if walk else s0(v) * .6) * v
    k, f, h = ((SIDE, PROF, CUTR) if fr.dir == 'right' else (FRONT, BACK if fr.dir == 'up' else FOLD, CUT)); return biggest(tongues(cloth(k[lv], f, sw, fr.bob), fingers(t, walk, *h[lv]), e))
def arm(*pts):                                        # the gold arm: from the crown out, down, and to the face
    o = {}
    for (x, y), (u, v) in zip(pts, pts[1:]):
        n = max(abs(u - x), abs(v - y), 1)
        for i in range(n + 1): o[round(lerp(x, u, i / n)), round(lerp(y, v, i / n))] = 's' if (y == v or i < n / 2) else 'o'
    return o
def silk(x, y, n, t, w, ph=0., way=0., a='e', b='i'):  # a ribbon two px wide with a cut end: it hangs, or streams a beat late
    o = {}
    for i in range(n):
        v = i / n; q = round(x + way * v * i + (1.6 if w else .9) * v * math.sin(2 * math.pi * (t / (6 if w else 24) - .8 * v + ph)))
        fold_ = (i // 3) % 2; o[q, y + i] = a if not fold_ else b; o[q + 1, y + i] = b
    o.pop((q, y + n - 1), 0); return o
def tear(fr, t, x, y):                                # the held face weeps gold: it swells under the eye, falls, breaks on the ground
    return fall(t, 11, x, y, 4, ('.s .o', 'Ws so', '.W Ws so'), ('s.s oso', 's...s .o.o.', 'o...o'))
def leaf(fr, t, x, y):                                # gold leaf breaks off the rim when he lifts it, and rocks down
    a = (t - 8) % N if fr.act == 'idle' else t % 12
    if a > 10: return {}
    if fr.act == 'walk': return onto(fr, t, a * .55, rows(x, y + a, ('Ws so', '.Ws so.', 'so')[min(2, a // 4)]))
    return rows(round(x - 2 - 2.5 * math.sin(a * .8) - a * .3), y + round(a * 1.6), ('Ws so', '.Ws so.', 'Wss', 'ss. .so')[a // 2 % 4] if a < 9 else 'so')
def dress(fr, level, t):
    lv, d, b = level, fr.dir, fr.bob; w = fr.act == 'walk'
    if d == 'left':                                   # turned over, but the crown is lit from the same side, the rest is mirrored
        q = dress(at(fr.act, 'right', t), lv, t); return done({**mirror(q.body), **crown(CROWN[lv], fr, t, x0=-(lv > 1), k=-.08, wide=99, dx=0)}, fr, glow=mirror(q.glow))
    dn = low(fr, t, lv); C = lambda x0: crown(CROWN[lv], fr, t, x0=x0 - (lv > 1), k=.08, wide=99); R = robe(fr, t, lv)
    air = {}
    if d == 'down':
        hd = rows(-7, -18 + b, DARK); hd |= eyes(fr, 'W', 'i') if t not in (4, 5) else eyes(fr, 'p', 'p'); m = move(face(fr), 0, dn); y = -13 + b + dn; L = [R, hd]
        if lv > 1: L += [silk(-8, y, 11, t, w, 0, -.3), silk(6, y, 9, t, w, .3, .3)]
        body = stack(*L, m); body |= C(-7); 
        if lv < 3: body = stack(body, arm((7, -18 + b), (9, -18 + b), (9, y), (6, y)))
        else:
            (o1, d1), (o2, d2) = hand(fr, t, lv, 1), hand(fr, t, lv, 2); x1, x2 = round(2 + 4 * o1), round(6 + 7 * o2); y1, y2 = -17 + b + d1, -16 + b + d2
            body = stack(R, hd, *L[2:], arm((8, -21 + b), (x2 + 5, -21 + b), (x2 + 5, y2)), rows(x2, y2, OLD), rows(x1, y1, MAN), m) | C(-7); air = tear(fr, t, 1, -11 + b)
        if lv == 2: air = leaf(fr, t, -6, -15)
    elif d == 'right':
        hd = rows(-12, -18 + b, '.kkkkkkkk .knkkkkkk kpnkkkkkk kpnkkkkkk kpnkkkkkk kpnkkkkkk kpnkkkkkk .kpnkkkk. ..kkkkkk.'); hd |= {(-6, -13 + b): 'W', (-5, -13 + b): 'i'} if t not in (4, 5) else {(-6, -13 + b): 'p', (-5, -13 + b): 'p'}
        q = SWING[fr.i] if w else 0; sl = patch(quad((-7, -9 + b), (-3, -9 + b), (-9 + q, -3), (-3 + q, -3)), lambda u, v, x, y: ('eip'[int(u * 2.9)]) if v > .9 else 'ippnk'[int(u * 4.9)], 16, 20)
        m = move(face(fr), 0, dn); body = stack(R, sl, hd); body |= C(-14)
        ribs = [silk(-1, -13 + b + dn, 10, t, w, 0, -.5 if w else -.1)] if lv > 1 else []
        if lv < 3: body = stack(body, *ribs, m, arm((-1, -20 + b), (4, -20 + b), (4, -18 + b + dn)))
        else:                                         # one before the other, the old one first in the row
            (o1, d1), (o2, d2) = hand(fr, t, lv, 1), hand(fr, t, lv, 2); x1, x2 = round(3 + 3 * o1), round(6 + 6 * o2); shell = face(fr)
            old = {q: {'o': 'e', 'u': 'W', 'w': 'y'}.get(c, c) for q, c in shell.items()}; man = {q: {'o': 'u', 'u': 'w', 'W': 'k'}.get(c, c) for q, c in shell.items()}
            for q in (old, man): q.update({p: 's' for p in shell if p[0] == 0})
            old.update({(x, -10 + b + j): 'Wy'[x > 2] for x, j in ((1, 0), (2, 0), (3, 0), (2, 1), (3, 1), (3, 2))}); old.update({q: 'k' for q, c in shell.items() if c == 'W'})
            body = stack(body, *ribs, arm((-1, -20 + b), (x2 + 3, -20 + b), (x2 + 3, -18 + b + d2)), move(old, x2, d2), move(man, x1, d1), m)
        if lv == 3: air = tear(fr, t, 2, -11 + b)
        if lv == 2: air = leaf(fr, t, 4, -16)
    else:
        hd = rows(-7, -18 + b, DARK); body = stack(R, *([arm((-8, -18 + b), (-10, -18 + b), (-10, -13 + b + dn), (-8, -13 + b + dn))] if lv < 3 else []), hd)
        body |= {(x, -14 + b): 's' if x < -1 else 'o' for x in range(-6, 6)}
        if lv > 1: body = stack(body, silk(-3, -13 + b, 13 + 2 * lv, t, w, .1, -.12), silk(1, -13 + b, 10 + 2 * lv, t, w, .4, .15), rows(-4, -15 + b, 'ee.ei. eieiii .ii.ii'))
        else: body = stack(body, rows(-2, -15 + b, 'Wso so.o? ouu'.replace('?', '')))
        body |= C(-7)
        if lv == 3:
            (o1, d1), (o2, d2) = hand(fr, t, lv, 1), hand(fr, t, lv, 2); x1, x2 = round(-10 - 4 * o1), round(-14 - 7 * o2)
            cards = stack(arm((-8, -21 + b), (x2 + 3, -21 + b), (x2 + 3, -16 + b + d2)), rows(x1, -17 + b + d1, BACKS), rows(x2, -16 + b + d2, BACKS)); body = {**cards, **body}
    return done(body, fr, glow=air if d != 'up' else {})
