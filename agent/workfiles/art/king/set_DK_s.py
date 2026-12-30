# set_DK_s.py: the hall comes along: slabs of a black and navy floor with gold joints rise before each step and sink behind him; black velvet, wine lining, a thin crown like a row of arches
from parts2_o import *
NAME = 'the hall comes along'
LINE = 'He never leaves his throne hall: its stone floor rises out of the grass under every step and sinks again behind him.'
LEVELS = ('one slab of the floor under him, a new one for every step', 'a whole piece of floor with a wine red carpet, a longer cape', 'light falls between columns nobody sees and slides over the floor, his cape and his crown')
SW, SH = 16, 9                                        # a slab: 128 px and 144 px of walk are whole pairs of them
CROWN = {1: '''
..k...kk...k..
.kWk.kWsk.kok.
kWskkWssskksok
ksWsssssosssuk
kWkskskkskskok
kskskskkskskuk
kWsssssssssouk
.kkssoooouukk.
...kkkkkkkk...''', 2: '''
......kk......
.....kWsk.....
..k..ksok..k..
.kWk.kWsk.kok.
.ksk.ksok.ksk.
kWsskWripkssok
ksWsssrpssssuk
kWkskskkskskok
kskskskkskskuk
kWsssssssssouk
kkssssooooouuk
...kksoouukk..''', 3: '''
......kk......
.....kWsk.....
.k...ksok...k.
kWk..ksok..kok
ksk.kWripk.ksk
kWskkWrppkksok
.kWskksoskksk.
kWssWssssossok
kWkskskkskskok
kWkskskkskskok
kskskskkskskuk
kWsssssssssouk
kkssssooooouuk
...kksoouukk..'''}
def crown(level, b, d, t):
    g = [r.center(14, '.') for r in CROWN[level].split()]; px = rows(-7, -16 - len(g) + 1 + b, ' '.join(g))
    if d in ('up',): px = {p: {'r': 's', 'i': 's', 'p': 'o', 'w': 'o'}.get(c, c) for p, c in px.items()}
    return px
TILE = (('k', 'n'), ('n', 'b'))
def light(p): return p % 32 < 11                      # the bands of light between the columns, 32 px from one to the next
LIT = dict(k='n', n='b', b='y', w='r', u='s', o='s', s='W', r='i')
def floor(fr, t, level):                              # slabs that stay where they are in the world; each comes up before him and goes down behind him
    d = fr.dir; walk = fr.act == 'walk'; vx, vy = SPEED[d] if walk else (0, 0); ox, oy = vx * t, vy * t; o = {}; lip = {}
    sx, sy = SPEED[d]; m = math.hypot(sx, sy); ux, uy = sx / m, sy / m; side = d in ('right', 'left'); rx, ry = ((13, 7), (22, 14), (29, 17))[level - 1]
    I0, J0 = round(ox / SW), round(oy / SH); up = {}
    for j in range(J0 - 4, J0 + 5):
        for i in range(I0 - 4, I0 + 5):
            cx, cy = i * SW - ox, j * SH - oy - 1; r = random.Random((i % 8) * 31 + (j % 16) * 7 + 3).random()
            if level == 1 and (abs(cy) > 5 if side else abs(cx) > 9): continue
            g = 1.5 - math.hypot(cx / rx, cy / ry) - (r * .3 if level > 1 else 0); g = min(g, .27) if cy > 10.6 else g; up[i, j] = (g, cx, cy, cx * ux + cy * uy > 2)
    for (i, j), (g, cx, cy, ahead) in sorted(up.items(), key=lambda q: q[0][1]):
        if g <= .2 or g < .5 and abs(cx) > 26: continue
        z = 1 if walk and ahead and .45 < g < .95 else 0; l, y0 = round(cx) - SW // 2, round(cy) - SH // 2 - z; a, b = TILE[(i + j + (level == 1)) % 2]
        for x in range(SW):
            for y in range(SH):
                X, Y = l + x, y0 + y; e = min(x, SW - 1 - x), min(y, SH - 1 - y)
                if g < .28:                           # only a darkness between the blades
                    if (X + round(ox) + Y + round(oy)) % 2 or math.hypot((x - 7.5) / 7, (y - 4) / 3.6) + random.Random(x * 13 + y * 7 + i % 8 * 5 + j % 16).random() * .5 > (1 if g > .2 else .75): continue
                    o[X, Y] = 'n' if a == 'n' else 'k'; continue
                if g < .5:                            # the stone is in the grass still: its corners are covered
                    n = random.Random((x if y in (0, 1, 7, 8) else y + 40) * 17 + (y > 4) * 3 + (x > 7) + i % 8 * 5 + j % 16 * 3).random() * 3.4
                    if min(e) < n - 1 + (e[0] + e[1] < 3): continue
                    o[X, Y] = a if min(e) > 0 else 'k'; continue
                c = a
                if x == SW - 1 or y == SH - 1: c = 'u'
                if x in (0, SW - 1) and y in (0, SH - 1): c = 's'
                if 2 < x < 7 and x + y == 8 or 2 < x < 5 and x + y == 6: c = b
                o[X, Y] = c
        if z:
            for x in range(SW): lip[l + x, y0 + SH] = 'k'
        if g >= .5 and up.get((i, j + 1), (0,))[0] < .5:
            for x in range(SW):
                for h in range(1 + z): lip[l + x, y0 + SH + h] = 'k' if h or x % 5 else 'n'
    o = {**lip, **{p: c for p, c in o.items()}, **{p: c for p, c in lip.items() if o.get(p, 'k') not in 'us'}}
    if level > 1:                                     # the runner, under his way
        for p in list(o):
            q = p[1] + 1 if side else p[0] + .5; w = 5.5 if not side else 3.6
            if abs(q) <= w and (o[p] in 'us' or p not in lip) and all(n in o for n in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1))):
                along = (p[0] + round(ox)) if side else (p[1] + round(oy)); o[p] = 'o' if abs(q) > w - 1 else 'r' if round(abs(q) - .25) + abs(along % 8 - 4) == 2 else 'w'
    if level > 2:
        for p, c in o.items():
            if light(p[0] + round(ox) + (p[1] + round(oy)) * 2 / 3 + (0 if walk else t * 32 / N)): o[p] = LIT.get(c, c)
    return {p: c for p, c in o.items() if -34 < p[0] < 33 and p[1] < 16}
COAT = {1: '.kkkooookkk. kbnkrssrkknk kbnkwnnwkknk kbnkwnkwkknk knkrwnkwrknk knkrwsowrknk knkrwnkwrkkk kkwrwnkwrwkk .kwrknnkrwk.',
        2: '.kkssoosskk. kbkorssrokkk kbkrbnnnrkkk kbkrbnknrkkk kkrrbnknrrkk kkrrssoorrkk knrrbnknrrkk kkrrwnkwrwkk .krrknnkrwk.',
        3: '.kWssssssok. kbksrWsrskkk kbnkbbnnkknk kbnwbnnnwknk knkrbnknrknk knkrsssorknk knrrbnknrrkk kkrrbnknrwkk .krrknnkrwk.'}
def dim(hd, d, b):                                    # half his face lies in the shade
    o = {}
    for (x, y), c in hd.items(): o[x, y] = {'o': 'u', 'u': 'w', 'w': 'k' if (x + y) % 3 == 0 else 'w', 'e': 'u'}.get(c, c) if (x > 0 if d == 'down' else x < 0 if d == 'right' else x > -1) else c
    return o
def shine(px, t, fr):                                 # the same bands of light climb over him
    ox = round(SPEED[fr.dir][0] * t + SPEED[fr.dir][1] * t * 2 / 3) if fr.act == 'walk' else t * 32 / N
    return {(x, y): LIT.get(c, c) if c in 'knwou' and light(x + y / 3 + ox) and all(n in px for n in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))) else 'W' if c == 's' and light(x + y / 3 + ox) and (px.get((x - 1, y)) == 'k' or px.get((x, y - 1)) == 'k') else c for (x, y), c in px.items()}
def trim(px, level):                                  # the gold hem: a thin line, by level a second one of studs, then of small arches above it
    px = hemmed(px, 'o' if level == 1 else 'so' if level > 1.5 else 's')
    if level > 1.5:
        low = {}
        for x, y in px: low[x] = max(low.get(x, -99), y)
        for x, y in low.items():
            for up in ((2,) if level == 2 else (2, 3)):
                p = (x, y - up)
                if p in px and (x - 1, p[1]) in px and (x + 1, p[1]) in px and (x % 3 == 0 if level == 2 else x % 4 == 0 if up == 2 else x % 4 in (1, 2, 3) and x % 4 != 2 or x % 4 == 2): px[p] = 's' if up == 2 and level == 2 else 'o' if up == 2 or x % 4 == 2 else px[p]
    return px
def dress(fr, level, t):
    b, d = fr.bob, fr.dir; f = level - 1; walk = fr.act == 'walk'; hd = dim(head(fr), d, b); cr = crown(level, b, d, t); sw = hang(fr, t); ground = floor(fr, t, level); behind = {}
    ft = swap(feet(fr), 'uwro', 'wwww')
    if d in ('down', 'up'):
        hem = (0, 1, 2)[f]; w = (8, 9, 10)[f]
        fold = folds([(0, 0, 'k'), (.12, .1, 'n'), (.2, .19, 'k'), (.4, .36, 'n'), (.46, .42, 'k'), (.68, .7, 'n'), (.72, .76, 'k')] if level == 1 else [(0, 0, 'k'), (.06, .06, 'n'), (.1, .12, 'b'), (.14, .16, 'n'), (.24, .26, 'k'), (.34, .34, 'n'), (.48, .44, 'k'), (.62, .62, 'n'), (.7, .74, 'k'), (.86, .88, 'n'), (.92, .94, 'k')]) if d == 'up' else folds([(0, 0, 'k'), (.1, .08, 'n'), (.2, .16, 'k'), (.3, .2, 'w'), (.4, .3, 'r'), (.5, .5, 'w'), (.7, .82, 'k'), (.85, .9, 'n'), (.9, .94, 'k')])
        cape = cloth([(-10, -5, 4), (-9, -7, 6), (-4, -7 - f, 6 + f), (hem, -w, w - 1)], fold, sw, b)
        cape = {(x, y): c for (x, y), c in cape.items() if y <= hem - (1, 1.7, 2.6)[f] * ((x + .5) / w) ** 2 + .3}; cape = trim(cape, level if d == 'up' else 1 + (level == 3) * .5)
        if d == 'down':
            c = grid(COAT[level], -6, -2); body = over(cape, ft, {(x, y + (b if y < -4 else 0)): v for (x, y), v in c.items()})
        else: body = over(ft, cape, {(x, -10 + b): 'o' for x in range(-4, 4)} if level < 3 else {**{(x, -10 + b): 's' for x in range(-5, 5)}, **{(x, -9 + b): 'o' for x in range(-6, 6)}})
    else:
        pull = 2.5 if walk else 0; s1 = lambda v: -abs(sw(v)) * .8 - pull * v
        cape = cloth([(-10, -4, 0), (-8, -5, 0), (-4, -6 - f, 0), ((0, 1, 2)[f], (-8, -11, -15)[f], (-1, -2, -4)[f])], folds([(0, 0, 'k'), (.15, .2, 'n'), (.3, .32, 'k'), (.6, .55, 'n'), (.7, .64, 'k'), ((.9, .74, .7)[f], (.88, .74, .72)[f], 'w'), (.9, (1, .86, .82)[f], 'r')]), s1, b)
        cape = trim(cape, level)
        chest = cloth([(-10, -1, 1), (-9, -1, 2), (-5, -1, 1), (-2, -2, 2)], lambda u, v, x, y: 'so'[x > 0] if y <= -10 + b else 'o' if y == -5 else 'b' if x == 2 or level > 1 and x >= 1 else 'n', bob=b)
        swing = round(STRIDE[t % 6] * .7) if walk else 0; arm = {}
        for j in range(6):
            x = -1 + round(swing * j / 5)
            for i, c in enumerate(('kbnk', 'krwk', 'kbbk')[f] if 0 < j < 4 else 'ksok' if j in (0, 4) and (j or f) else 'kuwk' if j == 5 else 'krwk' if level == 2 else 'kbnk'): arm[x - 2 + i, -9 + j + b] = c
        body = over(ft, cape, chest, arm)
        if d == 'left': body = turn(body)
    body = over(body, cr) if level < 3 else shine(over(body, cr), t, fr); body = over(body, {p: c for p, c in hd.items() if p not in cr})
    q = done(Look(body, behind, {}, {}, ground)); p = flat(q)
    for x, y in p:                                    # polished stone gives his edge back, so black does not run into black
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if q.ground.get((x + a, y + b)) == 'k' and (x + a, y + b) not in p: q.ground[x + a, y + b] = 'n'
    return q
