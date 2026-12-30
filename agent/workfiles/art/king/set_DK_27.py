# set_DK_27.py: scratched out: a finely painted king, and over him the strokes of a knife in one slant; the crown and one eye it has missed
from parts3_DK_24 import *
from parts_e import close
NAME = 'scratched out'
LINE = 'Somebody scratched him out of the picture, and he still walks about.'
LEVELS = ('his face is scratched away, but the knife missed one eye', 'the knife goes on over his chest and arms, and flakes of his paint fall in the grass', 'three broad strokes go right through him, from the face to the hem, and he slips apart along them; crown and one wide open eye are whole')
CROWN = {1: '''
......s......
s....Wso....o
W..s.Wso.s..o
Ws.Wo.so.Wo.so
Wso.Wosook.oso
.WsoWsrosoosu.
.WsssWrosooou.
.sWrsssosroou.
..uuuuuuuuww..''', 2: '''
.......s.......
.......W.......
s..s..Wso..s..o
W..W..Wso..W..o
Ws.Wo.Wso.Wo.so
Wso.Wo.so.Wookso
.WsoWsorsosoosu.
.WssssWresooouu.
.ssWrssosssroou.
..sssssssoooou..
..uuuuuuuuuuww..''', 3: '''
........s........
........W........
s...s..Wso..s...o
W...W..Wso..W...o
Ws..Wo.Wso.Wso.so
Wso.Wso.so.Wso.so
.Wso.WsoWosWookso.
.WssoWssrrosoossu.
.sWsssWsreosooouu.
..WrsssWossssroou.
..sssssssssooooo..
..rWrsrWrsrsrsrw..
..uuuuuuuuuuuuww..'''}
for q in CROWN: CROWN[q] = '\n'.join(r.replace('k', '.')[:(13, 15, 17)[q - 1]] for r in CROWN[q].split())
CAPE = [(0, 0, 'r'), (.12, .1, 'w'), (.2, .16, 'r'), (.42, .38, 'w'), (.5, .45, 'r'), (.74, .7, 'w'), (.8, .78, 'r'), (.9, .9, 'w')]
COAT = '..ssrwwrso.. .soruooursoy .kukuoosukwk rwkuuossuwkw rwkuuoosuwkw rwkoorrouwkw rwkuuossuwkw sokuuoosukso oukwuowwukou ..kwuwkwuk..'.replace('y', 'k')
def king(fr, level, t, head):                         # the painting, whole
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; up, side = d == 'up', d == 'right'; z = level - 1
    sw = hang(fr, t, 1.1, .7); legs = dimmed(feet(fr, -2), dict(r='w'))
    if side: c = cloth([(-10, -5, 0), (-6, -7, -1), ((0, 1, 3)[z], (-9, -12, -15)[z], (-2, -2, -1)[z])], folds(CAPE), lambda v: -abs(sw(v)) - 1.5 * v * walk, b)
    else: c = cloth([(-10, -6, 5), (-6, -8 - z // 2, 7 + z // 2), ((0, 2, 4)[z], (-9, -11, -14)[z], (8, 10, 13)[z])], folds(CAPE), sw, b)
    c = ringed(hemmed(hemmed(tongues(c, fingers(t, walk, (-15, -4, 2), (-4, 5, 1), (5, 15, 2))), 'so', 1), 'Wsr' if level > 1 else 'r', 1, 1))
    hd = {p: q for p, q in head.items() if p[1] >= -17 + b}
    if side: body = over(legs, move(ringed(grid('..rwo. .wuuso .wuosk .wuuso .wrros .wuuso .wuosk .wwuuw.', -4, -3)), 0, b), c, sidearm(fr, t, 'rwk', 'so'), hd)
    elif up: body = over(legs, ringed(suit(COAT, -6, -10, fr, t)), c, hd)
    else: body = over(c, legs, ringed(suit(COAT, -6, -10, fr, t)), hd)
    return done(Look(body, {}, {}, {}, {}))
def rnd(*a): return random.Random('/'.join(map(str, a))).random()
#  a cut is (c, y0, y1): the px with x + y = c, from the upper right to the lower left
HEADCUTS = [(-20, -14, -10), (-17, -18, -8), (-14, -16, -9), (-11, -19, -8), (-8, -16, -10)]
BODYCUTS = [(-17, -9, -2), (-13, -10, 2), (-12, -7, -1), (-8, -12, 1), (-4, -10, 3), (-3, -8, -1), (1, -12, 0), (5, -7, 1)]
BROAD = {'down': ((-21, 5, -19, 1), (-8, 4, -9, 7), (5, 3, -10, 6)), 'right': ((-23, 4, -17, 2), (-14, 3, -9, 6), (-5, 3, -9, 4)), 'up': ((-21, 4, -16, 2), (-9, 5, -12, 7), (4, 3, -10, 6))}      # level 3: (first diagonal, how wide, y0, y1)
LIVE = {'idle': [(9, -9, -20, 0), (17, 2, -14, 5)], 'walk': [(0, -14, -18, -4), (3, -2, -15, 3), (6, -9, -20, -2), (9, 3, -11, 5), (12, -17, -14, -2), (15, -5, -17, 2), (18, -11, -19, 0), (21, 0, -13, 4)]}
def tone(a, n): return 'W' if n else 'y'
def dress(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; up, side = d == 'up', d == 'right'
    whole_ = king(fr, level, t, head); px = flat(whole_); glow, front, ground, air = {}, {}, {}, {}
    e = [] if up else [w for w, p, _ in __import__('eyes3').spots(d, fr.act, fr.i)]; eye = max(e) if e else None      # the one the knife missed
    keep = {(eye[0] + i, eye[1] + j) for i in range(-3, 2) for j in (-1, 0, 1)} if eye and not side else {(eye[0] + i, eye[1] + j) for i in range(-1, 3) for j in (-1, 0, 1)} if eye else set()
    live = [(c, y0, y1, (t - t0) % N) for t0, c, y0, y1 in LIVE[fr.act][:9 if walk else (1, 2, 2)[level - 1]]]
    if walk: live = [q for n, q in enumerate(live) if level == 2 or n % 4 == 2]
    if level == 1: live = [(c, max(y0, -20), min(y1, -8), a) for c, y0, y1, a in live]
    if level == 3 and not walk: live = [(BROAD[d][1][0] + 2, -13, 6, (t - 9) % N)]
    if level == 3 and eye: keep = {(eye[0] + i * (-1 if side else 1), eye[1] + j) for i in range(-3, 4) for j in range(-3, 3) if (eye[0] + i * (-1 if side else 1), eye[1] + j) in head}
    if level == 3:                                      # three broad strokes down to the bare ground, thin at both ends; the pieces between them slip along the cuts
        o = {}; broad = BROAD[d]
        def slip(c): n = sum(g + w / 2 <= c for g, w, _, _ in broad); q = (0, 2, -1, 1)[n]; a = (t - 9) % N; return round(q * max(0, 1 - a / 9)) if not walk else (1 if q > 0 else -1 if q else 0) * ((t + n) % 6 < 2)
        for (x, y), c in px.items():
            s = slip(x + y - (b if y < -9 else 0)) if (x, y) not in keep and y > -10 + b else 0; o[x - s, y + s] = c
        px = close({p: c for p, c in o.items() if c != '.'})
        for g, w, y0, y1 in broad:
            for y in range(y0, y1 + 1):
                k = min(1, (y - y0 + 1) / 4, (y1 - y + 1) / 6); m = max(1, round(w * k)); s0 = g + (w - m) // 2
                for i in range(m):
                    p = (s0 + i - y, y + b); q = (s0 + i + 1 - y, y + b); inside = p in px
                    if p in keep or not inside and not any((p[0] + j, p[1] - j) in px for j in range(-3, 4)): continue
                    if m > 2 and i in (0, m - 1) and rnd(g, i, (y + 40) // 3) < .4: continue      # torn edges: the blade has gone over it more than once
                    c = 'y' if m > 2 and rnd(g, i, (y + 41) // 4, 'y') < (.75 if i == 0 else .25) or m == 1 and y % 2 else 'W'
                    if inside: px[p] = c
                    else: air[p] = c
                    if i == m - 1 and m > 1 and y % 4 and y > -9 and (q[0] + 2, q[1]) in px and (q[0] + 2, q[1]) not in keep: px[q[0] + 2, q[1]] = 'W'      # a thin scratch beside it
                    if i == m - 1 and q not in keep:
                        if q in px: px[q] = 'k'
                        else: air.setdefault(q, 'k')
    cuts = [(c, y0, y1, n) for n, (c, y0, y1) in enumerate(HEADCUTS)]
    if level == 2: cuts += [(c, y0, y1, n + 3) for n, (c, y0, y1) in enumerate(BODYCUTS)]
    if level == 3: cuts = []
    if side: cuts = [(c, y0, y1, n) for c, y0, y1, n in cuts if level > 1 or c > -21]
    if (not up or level > 1) and level < 3:
        for y in range(-15, -10):                      # where the face was: bare ground under the paint
            for x in range(-6, 6):
                p = (x, y + b)
                if head.get(p, 'k') != 'k' and p not in keep: px[p] = 'WyuyyoWyb'[(x + y) % 9]
    for c, y0, y1, n in cuts:
        for y in range(y0, y1 + 1):
            p = (c - y, y + (b if y0 < -13 or y < -9 else 0))
            if p in keep: continue
            l = 'y' if y in (y0, y1) or (y * 3 + n) % 9 == 0 else 'W'
            if p in px and px[p] != '.': px[p] = l
            else: air[p] = l; air.setdefault((p[0] + 1, p[1]), 'k')
    for c, y0, y1, a in live:                           # the knife itself: it runs through in three steps, the cut shines, then it dulls
        if a > 8: continue
        far = lerp(y0, y1, min(1, (a + 1) / 3)); 
        for y in range(y0, y1 + 1):
            p = (c - y, y + b)
            if y > far or p in keep and level == 1 or a > 5 and (y + a) % 3 == 0: continue
            if a > 5: air[p] = 'y'; continue
            air[p] = 'W'
            if a < 4 and y0 + 1 < y < y1 - 1: air[p[0] + 1, p[1]] = 'W' if a < 2 else 'y'
        if a < 3: air.update(move(rows(-1, -1, '.s. sWs .s.'), round(c - far), round(far) + b))
        col = 'so' if c % 3 == 0 else 'uw' if c % 3 == 1 else 'rw'
        for m, vx in ((2, -.7), (3, .6))[:1 + (level > 1)]:      # flakes of his paint
            if a >= m:
                x, y = c - (y0 + y1) / 2, (y0 + y1) / 2; q = fall((a - m) % N, 0, 5, x, y, vx, 4 + m, [r.replace('a', col[0]).replace('b', col[1]) for r in ('.aa. aabk .kk.', '.a. aak .bk', '.aa. aabk .kk.')], 4)
                air.update({p: k for p, k in (drifted(q, fr, max(0, a - m - 5)) if q else {}).items()})
    if eye and not walk and (t - 9) % N in (1, 2, 3):    # it shuts when the knife comes by
        px[eye] = 'u'; px[(eye[0] - 1, eye[1]) if not side else (eye[0] + 1, eye[1])] = 'w'
    if level == 3 and eye and (walk or (t - 9) % N not in (1, 2, 3)):      # and it is wide open, two rows high
        q = (eye[0] + (1 if side else -1), eye[1])
        for j in (0, -1): px[eye[0], eye[1] + j] = 'W'; px[q[0], q[1] + j] = 'k'
        for x in range(eye[0] - 3, eye[0] + 4):        # clean, lit skin all round it: this piece of the picture is as good as new
            for y in range(eye[1] - 1, eye[1] + 2):
                if (x, y) in px and head.get((x, y), 'k') != 'k' and x not in (eye[0], q[0]) and (x, y) in keep: px[x, y] = 'u' if x > eye[0] + 1 and not side else 'o'
        for x in (eye[0], q[0]): px[x, eye[1] + 1] = 's'
    cr = atop(CROWN[level], fr, t)
    air = {p: c for p, c in air.items() if p not in cr and p not in keep}
    return done(Look(over(px, cr), {}, {}, clip(air), ground))
dress = turned(dress)
FLOATS = True
