# set_DK_18.py: the hands under his feet: he has never touched the ground, pale hands come up out of it for every step
from parts3_DK_17 import *
NAME = 'the hands under his feet'
LINE = 'He has never touched the ground: hands come up for every step.'
LEVELS = ('a pale hand rises out of the grass under each foot and carries him', 'more hands hold up the end of his long cape and pass it on, so that it stays clean', 'the hands make him stairs: he stands higher, and the lowest one beckons you up')
FLOATS = True
GOLD = 'Wssoou'; SKIN = 'WWeeei'; FAR = 'eeiiuw'
LIFT_ = {1: 11, 2: 11, 3: 14}
CROWN = {1: '''
......#......
......#......
.#...###...#.
.#...###...#.
###..#k#..###
###..###..###
#k#...#...#k#
###.#.#.#.###
.#..#.#.#..#.
.##.#####.##.
.#####k#####.
.ukuuukuuuku.
.###########.''', 2: '''
......W......
......#......
.....###.....
.W...###...W.
.#...#k#...#.
###..#k#..###
###..###..###
#k#.#.#.#.#k#
###.##.##.###
.#..#k#k#..#.
.##.##i##.##.
.####ipi####.
.#####i#####.
.ukuuukuuuku.
.###########.''', 3: '''
.......W.......
.......#.......
......###......
.W....###....W.
.#....#k#....#.
###...#k#...###
###...###...###
#k#.#..#..#.#k#
###.#.###.#.###
.#..##k#k##..#.
.##.#k#i#k#.##.
.#####kipik###.
.ukuuukuuukuku.
.#############.'''}
PALM = '''
.##...............
.##..########.....
..##.#uuukkkkk....
..###u##########..
..#####uuukkkkkk..
..##############..
...#####uuukkkk...
...#############..
....#######ukkk...
.....#########....
......######......
......#####.......'''
CURLED = '''
.##.........##....
.##........####...
..##.##.##k###k...
..###u##k###k##...
..#####k##k##k....
..#######k###.....
...#####uu###.....
...##########.....
....########......
.....#######......
......######......
......#####.......'''
SMALL = '''
.#...........
.##..#####...
..###uukkkk..
...#########.
...###ukkkk..
...########..
....#####k...
.....####....'''
def hand(kind, up, lift, tone=SKIN, flip_=False, curl=0):     # row 0 is where his sole stands (or the hem lies); up 0..1 how far it has come out of the ground; lift px down to the ground
    if kind == 'palm':
        g = rows(-7, -1, PALM if curl < 2 else CURLED); w = (-1, 0, 1, 2); lo = 11
        if 0 < curl < 2: g = {(x, y - (round(curl * ((x - 2) / 7) ** 1.5) if x > 2 else 0)): c for (x, y), c in g.items()}
    else: g = rows(-6, -1, SMALL); w = (0, 1); lo = 7
    for y in range(lo, lift + 1):
        for x in w: g[x, y] = '#'
    if flip_: g = flipm(g)
    d = round((1 - up) * (lift + 3)); g = {(x, y + d): c for (x, y), c in g.items() if y + d <= lift}
    o = ringed(solidtone(g, tone)) if g else {}
    return {p: c for p, c in o.items() if p[1] <= lift}
HOLE = '''
...kkkkkk...
.wkkkkkkkkw.
.uwwkkkkwwu.
...uwwwwu...'''
def hole(x, y, up): return move(rows(-6, -2, HOLE if up > .35 else '..wkkw.. .uwkkwu. ...uu...' if up > .1 else '........ ..wuw.. ........'), x + (1 if up <= .35 else 0), y)
MOTIF = ('..s..', '.so..', 's.k.o', '.oou.', '..u..')
def brocade(level, w, back=False):                    # black silk, long folds, a woven gold flower in staggered rows; darker where the fold is
    f = folds([(0, 0, 'b'), (.05, .05, 'n'), (.2, .16, 'k'), (.28, .24, 'n'), (.44, .4, 'k'), (.5, .46, 'n'), (.66, .64, 'k'), (.74, .74, 'n'), (.86, .86, 'k')])
    def tone(u, v, x, y):
        c = f(u, v, x, y); cx = int((u - .5) * w * (1 + .3 * v) + 60); cy = y + 60; r = cy // 6; mx, my = (cx + (r % 2) * 4) % 8, cy % 6
        if mx < 5 and my < 5 and v > .1:
            m = MOTIF[my][mx]
            if m in 'sou': return m if c in 'nb' else {'s': 'o', 'o': 'u', 'u': 'w'}[m]
        return c
    return tone
def cape(fr, level, t, L, held=()):
    d = fr.dir; side = d == 'right'; up = d == 'up'; walk = fr.act == 'walk'; sw = hang(fr, t, 1.8, .5)
    if side:
        k = {1: [(-10, -5, 1), (-5, -8, 0), (-1, -11, -1)], 2: [(-10, -5, 1), (-6, -9, 0), (-1, -16, -2), (3, -24, -4), (6, -29, -9)], 3: [(-10, -6, 1), (-4, -10, 0), (3, -15, -1), (9, -19, -2)]}[level]
        px = cloth(k, brocade(level, 12), lambda v: -abs(sw(v)) * .7 - (2 * v if walk else 0)); n = {1: ((-12, -5, 2), (-5, 2, 1)), 2: ((-30, -20, 1), (-20, -11, 2), (-11, 0, 2)), 3: ((-18, -12, 2), (-12, -6, 2), (-6, 0, 2))}[level]
    else:
        k = {1: [(-10, -7, 6), (-5, -9, 8), (-1, -10, 9)], 2: [(-10, -7, 6), (-6, -9, 8), (-1, -12, 10), (4, -18, 9), (9, -25, 4), (12, -28, -8)], 3: [(-10, -8, 7), (-5, -10, 9), (2, -13, 12), (9, -16, 15)]}[level]
        px = cloth(k, brocade(level, 20), sw); n = {1: ((-11, -3, 2), (-3, 3, 1), (3, 10, 2)), 2: ((-29, -18, 2), (-18, -8, 2), (-8, 2, 2), (2, 10, 1)), 3: ((-15, -7, 2), (-7, 1, 2), (1, 8, 2), (8, 15, 2))}[level]
    f = fingers(t, walk, *n); g = lambda x: f(x) * (.4 if held else 1) + max([0, *(k * max(0, 1 - abs(x - a) / 6) for a, k in held)]); return move(ringed(biggest(tongues(px, g, 'so'))), 0, -L)
def him_(fr, L):                                      # his own body in black and gold
    M = dict(r='n', u='n', w='k', o='o'); o = {}; b = 0; src = {}
    for (x, y), c in sorted(fr.px.items(), key=lambda q: -q[0][1]): src.setdefault((x, y - (fr.bob if y < -4 else 0)), ((x, y), c))
    for p, (p0, c) in src.items():
        if p0[1] <= fr.head[3] and fr.part[p0] in ('hair', 'face', 'ink'): o[p] = c
        elif fr.part[p0] == 'cape': o[p] = 'n' if c == 'r' else 'k'
        elif fr.part[p0] == 'hand': o[p] = c
        else: o[p] = M.get(c, c)
    if fr.dir == 'down':
        o.update({(x, -10 + b): 'W' if x < 1 else 'y' for x in range(-4, 4)}); o.update({(0, y + b): 'k' for y in range(-9, -3)}); o.update({(-1, y + b): 's' if y % 2 else 'u' for y in range(-9, -3)})
        o.update(rows(-5, -7 + b, '........o. .......ou. ......o... .....o....'))
        for x, y in list(o):
            if y == -1 and o[x, y] != 'k': o[x, y] = 's' if x < 0 else 'o'
            elif y == -1: pass
    elif fr.dir == 'right':
        o.update({(x, -10 + b): 'W' if x < 1 else 'y' for x in range(-3, 2)}); o.update({(1, y + b): 's' if y % 2 else 'u' for y in range(-9, -3)})
    return move({p: c for p, c in o.items()}, 0, -L)
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    walk = fr.act == 'walk'; side = d == 'right'; up = d == 'up'; L = LIFT_[level]; b = 0; behind, front, ground = {}, {}, {}; vx, vy = SPEED[d]
    sag = 0 if walk else round((2 if level < 3 else 0) * keyed(t, (3, 0), (5, 1), (8, 1), (11, 0)))
    crown_ = move(ringed(glint(solidtone(mask(CROWN[level], 0), GOLD), t, 2, 1.6, 2, 'so', 'W')), -1 if side else 0, -16 + b - L + (sag if level < 3 else 0)); man = move(him_(fr, L), 0, sag)
    if not up: man.update({(x, y - fr.bob - L + sag): 'u' for (x, y) in [(w[0], w[1] - 1) for w in list(eyes(fr))]})
    if not walk and 17 <= t <= 19: man.update({(x, y - fr.bob - L + sag): 'u' for (x, y) in eyes(fr)})
    hs, hem = [], []                                  # hands: (kind, x, base y, up, flip, lift, in front, curl); hem: (x, how high it is held)
    if walk:
        for n, s in ((0, -1), (3, 1)):
            for a in range(6) if level < 3 else range(*dict(down=(-1, 4), up=(1, 6)).get(d, (-2, 7))):   # at 3 the next ones already stand there, lower, and the last ones sink behind him: a stair that walks with him
                if (t - n) % 6 != a % 6: continue
                u = {-2: .4, -1: .52 if side else .35, 0: .62 if level > 2 else .35, 1: .8, 2: 1, 3: 1, 4: .7 if level > 2 else .6, 5: (.55 if side else .3) if level > 2 else .25, 6: .3}[a]; q = a - 2.2
                X, Y = (s * 3, -vy * q * .8) if not side else (-vx * q * .9, 2 * s)
                hs.append(('palm', round(X), round(Y) + 1, u, s > 0 if not side else False, L, (not up and a < 4 or up and a > 3) if not side else s > 0, 0))
    else:
        cu = 1.4 * keyed(t, (12, 0), (15, 1), (17, 1), (21, 0)) if level < 3 else 0; hs = [('palm', 0, 2, 1, up, L, True, cu)]
    if level == 2:                                    # they pass the end of his cape on
        ps = ((-21, 6, 4), (-7, 7, 6)) if not side else ((-21, 4, 7), (-11, 1, 7))
        for n, (X, Y, l_) in ((1, ps[0]), (4, ps[1])):
            if walk:
                a = (t - n) % 6; u = (.4, .9, 1, 1, .7, .3)[a]; q = a - 2.2; X, Y = (X, Y - vy * q * .4) if not side else (max(-25, X + 4 - vx * q * .8), Y); u_ = u
            else: q = keyed(t, (12, 0), (14, 1), (17, 1), (19, 0)) * (n == 1); u = 1 - .4 * q
            hs.append(('small', round(X), round(Y), u, side is False, l_, True, 0))
    if level == 3 and not walk:
        c1 = clock(t, (0, 0), (4, 1.2), (5, 2), (7, 1.2), (8, 0), (10, 1.2), (11, 2), (14, 1.2), (15, 0))
        hs += [('palm', *((15, 5) if side else (-13, 6)), 1, not side, 9, True, 0), ('palm', *((22, 11) if side else (-20, 13)), 1, not side, 5, True, c1)]
        if up: hs[1:] = [('palm', 14, -1, 1, False, 8, False, 0), ('palm', 22, -7, 1, False, 5, False, c1)]
    crumbs = {}
    for k, x, y, u, f, l, fr_, cu in sorted(hs, key=lambda q: q[2]):
        ground.update(hole(x, y, u))
        if walk and u in (.35, .8, .4, .9): crumbs.update(rows(x - 8, y - (3 if u < .5 else 6), '.l.. wuw. .w..' if u < .5 else 'l... uw..')); crumbs.update(rows(x + 6, y - (2 if u < .5 else 4), '.wu ..w' if u < .5 else '..l .uw'))
        s_ = round(sag * u) if k == 'palm' else 0; (front if fr_ else behind).update(move(hand(k, u, l - s_, FAR if side and y < 1 else SKIN, f, cu), x, y - l + s_))
    cp = move(cape(fr, level, t, L, hem), 0, sag)
    body = over(man, cp, crown_) if up else over(cp, man, crown_)
    return done(Look(body, behind, front, crumbs, ground))
