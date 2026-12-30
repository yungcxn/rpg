# set_DK_21.py: the hand on his shoulder: a long pale hand holds him, its arm fades into nothing; at last two of them cover his eyes from behind
from parts3_DK_20 import *
NAME = 'the hand on his shoulder'
LINE = 'There is always a hand on his shoulder. Go round him: nobody is there.'
LEVELS = ('a long pale hand lies on his shoulder and pats him', 'a second hand reaches down and sets his crown straight', 'both hands come down from above and close over his eyes; two fingers lift, one eye looks out. When he walks they let go and hover at his temples')
FLOATS = True
CROWN = {1: '''
.....s...o.....
..s..s...o..o..
.Ws.Wsk.so.kou.
.Ws.Wsk.so.kou.
.sskssksookoou.
.sssssssoooouw.
.uiuusuuouwiww.''', 2: '''
.......W.......
....s..s..o....
.s.Ws.Wso.so.o.
Ws.Ws.Wso.so.ou
Ws.Ws.Wso.so.ou
.skssksskooksu.
.sssssssoooouw.
.siisssiioooiw.
.uuuuuuuuwwwww.''', 3: '''
........W........
........s........
....Ws..s..so....
.W..Ws.Wso.so..o.
Ws..Ws.Wso.so..ou
Wsk.Ws.Wso.so.kou
.sskssksssoksoou.
.ssssssssssoooow.
.seisssseissoeiw.
.ssssssssooooouw.
..uuuuuuuuwwwww..'''}
C = folds([(0, 0, 'e'), (.1, .08, 'u'), (.3, .26, 'w'), (.72, .74, 'u'), (.9, .92, 'w')])
S = folds([(0, 0, 'e'), (.14, .1, 'u'), (.4, .3, 'w'), (.5, .4, 'e'), (.58, .48, 'u'), (.85, .8, 'w')])
B = folds([(0, 0, 'e'), (.08, .06, 'u'), (.26, .2, 'w'), (.31, .25, 'e'), (.38, .32, 'u'), (.52, .5, 'w'), (.57, .55, 'e'), (.64, .62, 'u'), (.84, .84, 'w')])
def front(u, v, x, y): return 'k' if y > -7 and x == 0 else 'eeuuuwuuww'[min(9, int(u * 10))]
def prof(u, v, x, y): return pick('wuue', u)
P = dict(amp=2.2, leg=('w', 'k', 'w', 'k'), coathem='e',
    capeF={2: [(-10, -7, 6), (-5, -9, 8), (1, -11, 10)], 3: [(-11, -8, 7), (-6, -10, 9), (0, -12, 11), (4, -15, 14)]},
    capeS={1: [(-10, -5, -2), (-6, -6, -2), (-2, -8, -3)], 2: [(-10, -6, -1), (-5, -9, -2), (1, -14, -2)], 3: [(-11, -6, -1), (-6, -10, -1), (0, -16, -1), (4, -23, -2)]},
    capeB={1: [(-11, -5, 4), (-7, -7, 6), (-1, -8, 7)], 2: [(-11, -6, 5), (-6, -9, 8), (1, -11, 10)], 3: [(-11, -7, 6), (-6, -10, 9), (0, -12, 11), (5, -15, 14)]},
    foldF=C, foldS=S, foldB=B, hem={1: 'e', 2: 'ie', 3: 'ei'},
    cutF={2: ((-11, 0, 2), (0, 11, 3)), 3: ((-17, -4, 3), (-4, 6, 2), (6, 17, 3))}, cutS={1: ((-8, -2, 1),), 2: ((-14, -8, 2), (-8, -1, 2)), 3: ((-24, -14, 3), (-14, -6, 2), (-6, 0, 2))},
    cutB={1: ((-8, 0, 1), (0, 8, 2)), 2: ((-11, -2, 3), (-2, 11, 2)), 3: ((-17, -7, 3), (-7, 5, 2), (5, 17, 3))},
    coatF={1: ([(-10, -5, 4), (-6, -5, 4), (-2, -6, 5)], front), 2: ([(-10, -5, 4), (-6, -5, 4), (0, -7, 6)], front), 3: ([(-10, -5, 4), (-6, -5, 4), (0, -8, 7)], front)},
    coatS={1: ([(-10, -4, 1), (-6, -4, 1), (-2, -5, 2)], prof), 2: ([(-10, -4, 1), (-6, -4, 1), (0, -5, 3)], prof), 3: ([(-10, -4, 1), (-6, -4, 1), (0, -6, 4)], prof)})
HOLD = '''
...eWWe...
..eWWWWe..
.WWWWWWWe.
WWkWkWkWWe
We.WkWkWWk
...WkWkWkW
...WkWkekW
...e.WkW.e
.....e.W..
.......e..'''                                        # the hand from above over his shoulder: the thumb apart towards his neck, four long fingers
GRIP = '''
.keWWe....
..WWWWe...
.eWWWWWe..
.WkWkWkWW.
.WkWkWkeWe
.e.WkW..ee
...e.W....'''
PINCH = '''
WWWWe.....
.eWWWWe...
WWWWWWWe..
.e.WWWWWe.
WWW.eWWWWe
..WW.eWWe.'''                                        # finger and thumb round a point of the crown, the wrist to the lower right
def sleeve(pts, t, w=4.2, seed=3):                    # the arm behind the hand: a black cuff that comes apart towards nobody
    px = reach(pts, lambda s: w + 1.2 * s, lambda s, v: 'y' if s < .1 else 'n' if v < .35 else 'k', 50)
    (x0, y0), (x1, y1) = pts[0], pts[-1]; L = (x1 - x0) ** 2 + (y1 - y0) ** 2
    def gone(x, y): s = ((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / L; return 0 if s < .4 else min(1, (s - .4) * 1.5)
    q = fade(px, t, gone, seed); near = biggest(q); return near | {p: c for p, c in q.items() if sum((p[0] + a, p[1] + b) in q for a, b in N4) > 1}
def smoke(t, x, y, dx, dy, seed=0):                   # what the arm loses: a dark flake drifts off its end
    a = (t + seed) % 12
    return {} if a > 7 else rows(round(x + dx * a), round(y + dy * a), ('nn. knn', '.nn nk.', 'nk n.', 'n')[a // 2])
def pat(fr, t, lv):                                   # the hand: up 0..2 px, then it comes down quickly
    if fr.act == 'walk': return (0, 0, 1, 1, 0, 0)[t % 6]
    return clock(t, (0, 0), (6, 1), (7, 2), (9, 0), (11, 1), (12, 2), (13, 0))
SHUT = '''
....kkkkk....
..kkWWeeekk..
.kWWWeeeeeekk
kWWWeeeeeeeek
kWWeewwwwwkk.
kWWeeeeeeeeek
kWeeewwwwwwk.
keeeeeeeeeek.
kueeewwwwkk..
.kuekueeek...
..keekkkk....
..kuek.......
...kk........'''                                      # over his eye from the temple: four fingers one under the other, the thumb apart down his cheek
SHUT2 = '''
...kkkkkk....
.kkWWeeeekk..
kWWeeeeeeeek.
keeewwwwweeek
.keeeeeeeeeek
kWWeeeeeeeeek
keeewwwwwweek
.keeeeeeeeeuk
..kkwwwwweeuk
..keeeukeeuk.
...kkkkkeeuk.
.......keuuk.
........kkk..'''                                      # the other one, a little lower and laid over the first
PART = '''
....kkkkk....
..kkWWeeekkk.
.kWWWeeeeeeek
kWWWeeeeekkk.
kWWeeukkk....
kWWeek.......
kWeeeukkkk...
keeeeeeeeek..
kueeewwwwkk..
.kuekueeek...
..keekkkk....
..kuek.......
...kk........'''                                      # two fingers lift, he sees out between them
OPEN = '''
......kkk....
....kkWeek...
...kWWeek....
.kkWWWek.kk..
kWWWWWekkeek.
kWWWWeeeeek..
keWWeeekkk...
kueWeeeeeek..
.kueeeukkk...
..kueeek.....
...kkeek.....
.....kk......'''                                      # lifted off: the fingers spread beside his temple
COLD = dict(e='W', u='y', i='y', w='b')                 # the same long pale hands as at 1 and 2: pink and round they are no hands
def hand(how, x, y, flip=False): q = {p: COLD.get(c, c) for p, c in rows(x, y, dict(shut=SHUT, over=SHUT2, part=PART, open=OPEN)[how]).items()}; return mirror(q) if flip else q
BACKHAND = '''
..kkkkk.
.kWWWWkk
kWWWWWyk
kWWWykk.
kWWWWWyk
kWWWykk.
kyWWWWyk
.kyykkk.
..kkk...'''                                         # from behind: the fingers go away round his temple
def above(t, d, b):                                   # the two arms of level 3, out of the air above him like those of level 2: one steep, one long and flat
    steep = [(-10, -16 + b), (-13, -24 + b), (-14, -33), (-18, -44)]; flat_ = [(9, -14 + b), (14, -20 + b), (21, -27), (30, -34)]
    if d == 'right': steep = [(0, -17 + b), (-6, -26 + b), (-9, -34), (-14, -44)]; flat_ = [(4, -13 + b), (10, -18 + b), (18, -25), (28, -32)]
    return sleeve(steep, t, 3.8, 5), sleeve(flat_, t, 4.2, 12)
def dress(fr, level, t):
    lv, d, b, walk = level, fr.dir, fr.bob, fr.act == 'walk'; side = d == 'right'; up = d == 'up'
    if d == 'left': q = dress(at(fr.act, 'right', t), lv, t); return turnq(q)
    h = pat(fr, t, lv); sink = 1 if not walk and lv < 3 and t in (9, 10, 13, 14) else 0
    L = man(fr, t, lv, P); A = ('e', 'u', 'oo'); hd = dict(headpx(fr))
    if not walk and lv < 3 and t in (14, 15): hd |= eyes(fr, 'u', 'u')
    hd = move(hd, 0, sink)
    set_ = 0 if walk else clock(t, (0, 0), (4, 1), (13, 2), (14, 3))          # the second hand sets the crown straight
    k = .13 if lv == 1 else (.13 if not walk and 4 <= t < 14 and lv == 2 else 0)
    cr = move(crown(CROWN[lv], fr, t, x0=-7 - (lv == 3) - side, k=-k if up else k, wide=5), 0, sink)
    if up: body = stack(L['legs'], L['cape'], hd)
    elif side: body = stack(L['cape'], L['legs'], L['coat'], arm(fr, 1, *A, y=-9 + b, n=5), hd)
    else: body = stack(L['cape'], L['legs'], L['coat'], arm(fr, -1, *A, y=-9 + b), arm(fr, 1, 'u', 'w', 'ou', y=-9 + b), hd)
    body |= cr; behind, front, glow = {}, {}, {}
    y = b - h + sink
    if lv < 3:
        if d == 'down': sl = sleeve([(9, -12 + y), (13, -18 + y), (18, -24), (23, -28)], t); front = stack(sl, rows(4, -13 + y, HOLD)); glow = smoke(t, 22, -28, .7, -.5)
        elif side: sl = sleeve([(-5, -13 + y), (-10, -18 + y), (-16, -23), (-21, -27)], t); front = stack(sl, rows(-8, -14 + y, mirrored(GRIP))); glow = smoke(t, -22, -28, -.7, -.4)
        else: sl = sleeve([(-6, -12 + y), (-11, -16 + y), (-17, -20), (-22, -23)], t); front = stack(sl, rows(-10, -13 + y, GRIP)); glow = smoke(t, -23, -24, -.7, -.4)
        if lv == 2:                                   # the second hand comes straight from above and holds the crown
            e = (0, 0, 0, 0, 0)[set_] if walk else (0, 3, 1, 0, 0)[set_]; m = -1 if up else 1; x = -13 - side
            q = stack(sleeve([(-8 - side, -27 - e + b), (-9 - side, -33 - e), (-12, -38), (-15, -44)], t, 3.6, 5), rows(x, -28 - e + b, mirrored(GRIP)))
            front |= mirror(q) if up else q
    else:
        how = 'open' if walk else clock(t, (0, 'shut'), (10, 'part'), (17, 'shut')); st, fl = above(t, d, b); gone = smoke(t, -18, -42, -.4, -.3)
        if d == 'down':
            if how != 'open': body |= {(x, y): {'e': 'u', 'u': 'w', 'w': 'w', 'i': 'u'}.get(body.get((x, y)), 'k') for x in range(-9, 9) for y in range(-8 + b, -3 + b + (abs(x + .5) > 4)) if (x, y) in body}   # their shadow on his chest
            if how == 'open': front = stack(st, fl) | hand('open', -15, -20 + b) | hand('open', -15, -19 + b, True)
            else: front = stack(st, fl) | hand(how, -12, -17 + b) | hand('over', 0, -16 + b)
            glow = gone | smoke(t + 6, 27, -33, .3, -.4)
        elif side:
            behind = stack(st); near = mirror(fl); front = stack(near) | hand(how, *((-10, -18 + b) if how == 'open' else (-6, -17 + b))); glow = gone | smoke(t + 6, -27, -29, -.5, -.4)
        else: st, fl = mirror(st), mirror(fl); front = stack(st, fl) | rows(-11, -18 + b, BACKHAND) | mirror(rows(-11, -18 + b, BACKHAND)); glow = mirror(gone) | mirror(smoke(t + 6, 26, -32, .5, -.4))
        if how == 'part' and d != 'up': front |= {p: c for p, c in eyes(fr).items() if d == 'right' or p[0] < 0}
    return done(body, fr, behind=behind, front=front, glow=glow)
def mirrored(text): g = text.split(); return ' '.join(r[::-1] for r in g)
