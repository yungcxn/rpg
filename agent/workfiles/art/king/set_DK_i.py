# set_DK_i.py: nobody. the old world crown hovers and goes on without him; the robe under it is empty, in pieces from 2 on, each piece a beat behind the last
from parts_i import *
import set_i
NAME = 'nobody'; FLOATS = True
LINE = 'The crown used him up: it hovers over a hood and a robe with nobody inside, and they still follow it.'
LEVELS = ('Hood and robe stand open and empty, the rust red lining shows; the crown hangs a hand above.', 'One side is gone and a hole is torn in the back, a sleeve hangs on nothing; walking, bare feet press prints into the grass.', 'Only scraps are left, wide apart, in the shape of a king; they drift, close up, drift, and threads of cloth tear loose.')
def cut(px, f): return {p: c for p, c in px.items() if not f(*p)}
def oval(cx, cy, rx, ry): return lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1
def inside(keys, hem=None, sw=None, top='k'):                                         # the lining, seen from the front through the open robe: deep above, lit below
    y0 = keys[0][0]; o = cloth(keys, 'u', ((.1, 2, 'w', y0), (.36, 1, 'o', y0 + 6), (.5, 2, 'w', y0), (.72, 1, 'o', y0 + 8), (.95, 2, 'w', y0)), hem, sw)
    return {(x, y): top if y < y0 + 3 else 'w' if y < y0 + 5 and c != 'k' else c for (x, y), c in o.items()}
CL = lambda y0: ((.06, 1, 'b', y0), (.3, 1, 'k', y0 + 2), (.5, 1, 'b', y0 + 3), (.6, 1, 'k', y0 + 2), (.9, 3, 'k', y0 + 1))
HOOD = dict(down=(-8, -21, '''
......kkkk......
....kknnnnkk....
...kbnnnnnnnk...
..kbnnuuuwnnkk..
..kbnuwkkkwnnk..
.kbnnukkkkkwnnk.
.kbnuwkkkkkwwnk.
.kbnuwkkkkwwwnk.
.knnukkkkwwuwnk.
.knnukkkkwwuwnk.
.kknukkkwwuuwkk.
..kknukkwwuuwk..
...kkukkwuuwk...'''), right=(-8, -21, '''
.....kkkk.....
...kknnnnkk...
..kbnnnnnnuk..
.kbnnnnknnwuk.
kbnnnnknnnkwuk
kbnnnnknnnkkwk
kbnnnknnnnkkwk
knnnnknnnnkkuk
kknnnknnnnkwuk
.kknnnknnnkwk.
.kkknnknnkwuk.
..kkknnknkwk..
....kkkkkkk...'''), up=(-8, -21, '''
......kkkk......
....kknnnnkk....
...kbnnnknnnk...
..kbnnnnknnnnk..
..kbnnnnnknnkk..
.kbnnnnnnknnnkk.
.kbnnnnnnknnnnk.
.kbnnknnnknnkkk.
.knnnknnnknnkkk.
.knnnnknnknknkk.
.kknnnknnknkkkk.
..kknnnkknnkkk..
....kkkkkkkk....'''))
def hood(d): return rows(*HOOD[d])
def sleeve(s, sp, dy, w=5):                                                           # an empty sleeve that hangs from nothing on the side s, its mouth open downwards
    o = {}; end = -1
    for y in range(-10, end):
        k = (y + 10) / 9; m = 6 + sp * k ** .7; h = 1.3 + (w / 2 - .5) * k ** 1.3
        for x in range(round(m - h), round(m + h) + 1): o[x, y] = 'b' if s < 0 and x > m + h - 1 and y < -3 else 'k' if s > 0 and x > m + h - 1.4 else 'k' if abs(x - m) < .5 and y > -6 else 'n'
    m = 6 + sp; h = w / 2 + .8
    for x in range(round(m - h), round(m + h) + 1): o[x, end] = 'o' if s < 0 and x > m else 'u'; o[x, end + 1] = 'k' if h - abs(x - m) > 1 and (x - m) * s < 1 else 'w'
    if s < 0: o = {(-1 - x, y): c for (x, y), c in o.items()}
    return ring(move(o, 0, dy))
def prints(fr, t, lv):                                                                # bare feet with nobody on them: a pair a stride, they fill again
    if lv < 2: return {}
    o = {}; vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0)
    FOOT = {'down': '.kk. knnk knnk .kk. k.k.', 'up': 'k.k. .kk. knnk knnk .kk.', 'right': '.kk..k kknnk. .kkk.k', 'left': 'k..kk. .knnkk k.kkk.'}[fr.dir]
    if fr.act == 'idle': return {}
    for j in range(8):
        a = t % 3 + 3 * j; side = 1 if (t // 3 - j) % 2 else -1
        if a * 6 > 36 + 12 * (lv - 2): break
        dx, dy = (side * 4 - 2, 0) if vx == 0 else (-3, side * 2)
        g = rows(round(dx - vx * a), round(dy - vy * a), FOOT)
        if a > 5: g = {p: c for p, c in g.items() if (p[0] + p[1]) % 2 or c == 'n'}
        o.update({p: ('b' if a < 6 else 'n') if c == 'n' and lv == 3 else 'n' if c == 'k' and a > 5 else c for p, c in g.items() if -37 < p[0] < 36 and -47 < p[1] < 19})
    return o
UP = {1: 8, 2: 10, 3: 12}
def dress(fr, lv, t): return done(_dress(fr, lv, t))
def _dress(fr, lv, t):
    if fr.dir == 'left':
        r = _dress(at(fr.act, 'right', t), lv, t)
        return Look(mirror(r.body), mirror(r.behind), over({p: c for p, c in mirror(r.front).items()}, hover(fr, lv, t)), mirror(r.glow), prints(fr, t, lv))
    walk = fr.act == 'walk'; f = lambda ph, a=1.: round(a * wave(t, 2 if walk else 1, -ph)); apart = {1: 0, 2: 1, 3: 1.5 + 1.2 * wave(t, 1)}[lv]; ap = round(apart)
    lag = lambda k: (wave(t, 4, -.3 * k) * 1.5 if walk else wave(t, 1, -.25 * k) * 1.2) * k ** 1.4
    behind, body, front, glow = {}, {}, {}, {}
    if fr.dir == 'down':
        k3 = ((-11, -5, 4), (-7, -6, 5), (-1, -8, 7)) if lv == 1 else ((-9, -5, 4), (-5, -6, 5), (0, -9, 8)) if lv == 2 else ((-2, -4, 3), (2, -5, 4))
        back = inside(k3, {1: None, 2: tails((0, .55, 0, -2), (.55, 1, 0, -3)), 3: tails((0, .5, 2, 0), (.5, 1, 3, 0))}[lv], lag, 'k' if lv < 3 else 'w'); behind = ring(back)
        def panel(s, y0, y1, a0, a1, b0, b1, hem=None, d=0):                          # one half of the front, from the outer edge a to the opening b
            ks = ((y0, -a0, -b0), (y1, -a1, -b1)) if s < 0 else ((y0, b0 - 1, a0 - 1), (y1, b1 - 1, a1 - 1))
            c = cloth(ks, 'n', ((.1, 2, 'b', y0), (.6, 1, 'k', y0 + 2)) if s < 0 else ((.3, 1, 'b', y0 + 2), (.8, 2, 'k', y0 + 1)), hem, lag)
            e = {}
            for y in {y for _, y in c}: xs = [x for x, z in c if z == y]; e[(max(xs) if s < 0 else min(xs)), y] = 'u'
            return ring(move({**c, **e}, 0, d))
        if lv == 1: body = over(panel(-1, -11, 0, 7, 9, 1, 4), panel(1, -11, 0, 7, 9, 1, 4), sleeve(-1, 2.5, 0), sleeve(1, 2.5, 0), hood('down'))
        elif lv == 2:
            d = f(.15); body = over(panel(-1, -9, 1, 8, 11, 2, 5, tails((0, 1, 1, -2)), 0), panel(1, -9, -5, 8, 8, 2, 4, tails((0, .4, -6, -7), (.4, 1, -4, -6)), 0), move(sleeve(-1, 3, d), -1, 0), move(sleeve(1, 3, f(.3)), 4, 1), move(hood('down'), 0, -2 + f(.05)))
        else:
            d = f(.12); m = cloth(((-11, -7, 6), (-9, -10, 9), (-6, -10, 9)), 'n', ((.08, 3, 'b', -11), (.3, 1, 'k', -10), (.72, 1, 'b', -10), (.93, 3, 'k', -10)), tails((0, .5, -7, -8), (.5, 1, -7, -8)))
            m.update({(x, -11): 'uo'[x < 0] for x in range(-7, 7)}); m = cut(m, lambda x, y: x in (0, 1) or (x == 2 and y > -10))
            body = over(panel(-1, -2, 4, 8, 11, 3, 5, tails((0, 1, 4, 0)), f(.45)), panel(1, -2, 4, 8, 11, 3, 5, tails((0, 1, 3, -1)), f(.5)), ring(move(m, 0, d - 1)), move(sleeve(-1, 3, f(.25), 5), -5 - ap, 0), move(sleeve(1, 3, f(.35), 5), 5 + ap, 0), move(hood('down'), 0, -4 + f(.03)))
    elif fr.dir == 'up':
        if lv == 1:
            c = cloth(((-11, -5, 4), (-8, -7, 6), (0, -9, 8)), 'n', CL(-9), None, lag); body = over(ring(c), sleeve(-1, 2.5, 0), sleeve(1, 2.5, 0), hood('up'))
        elif lv == 2:                                                                 # the back is torn open: the inside of his front shows
            c = cloth(((-10, -6, 5), (-7, -8, 7), (1, -11, 10)), 'n', CL(-8), tails((0, .3, 1, -2), (.3, .55, 0, -3), (.55, 1, 1, -4)), lag); h = lambda x, y: -8 < y < -1 and abs(x - 2.5 - (y + 5) * .3) < 3.4 - abs(y + 4) * .7
            for p in c:
                if h(*p): c[p] = 'k' if p[1] < -5 else 'w' if p[0] < 3 else 'u'
            body = over(ring(c), move(sleeve(-1, 3, f(.15)), -1, 0), move(sleeve(1, 3, f(.3)), 4, 1), move(hood('up'), 0, -2 + f(.05)))
        else:
            m = cloth(((-11, -7, 6), (-9, -10, 9), (-6, -10, 9)), 'n', ((.08, 3, 'b', -11), (.3, 1, 'k', -10), (.5, 2, 'b', -10), (.7, 1, 'k', -10), (.93, 3, 'k', -10)), tails((0, .5, -7, -8), (.5, 1, -7, -8)))
            sk = [ring(move(cloth(((-2, l0, r0), (4, l1, r1)), 'n', ((.15, 2, 'b', -2), (.85, 1, 'k', -1)), tails((0, 1, e, e - 3)), lag), 0, f(ph))) for l0, r0, l1, r1, e, ph in ((-9, -5, -12, -6, 3, .4), (-2, 1, -3, 2, 4, .5), (4, 8, 5, 11, 3, .6))]
            body = over(*sk, ring(move(m, 0, f(.12) - 1)), move(sleeve(-1, 3, f(.25), 5), -5 - ap, 0), move(sleeve(1, 3, f(.35), 5), 5 + ap, 0), move(hood('up'), 0, -4 + f(.03)))
    else:
        bk = (1.5 + wave(t, 4)) if walk else .6 + .6 * wave(t, 1)
        hd = hood('right')
        def cuff(dx, dy, w=3):                                                        # the near sleeve, held a little forward, its mouth to the front
            o = {}
            for y in range(-10, -3):
                k = (y + 10) / 6; l = -3 + dx * k - k; r = l + w + 2 * k
                for x in range(round(l), round(r) + 1): o[x, y] = 'b' if x < l + 1.3 else 'k' if x > r - 1 else 'n'
            y = -3
            for x in range(round(-4 + dx), round(-4 + dx + w + 3)): o[x, y] = 'u'; o[x, y + 1] = 'k' if x > -4 + dx else 'w'
            return ring(move(o, 0, dy))
        a = round(1.2 * wave(t, 4, .25)) if walk else 0
        if lv == 1:
            c = cloth(((-11, -5, 2), (-8, -6, 3), (0, -9 - bk, 4)), 'n', CL(-9))
            for y in range(-10, 1): r = round(edge(((-11, -5, 2), (-8, -6, 3), (0, -9 - bk, 4)), y)[1]); c[r, y] = 'o'; c[r - 1, y] = 'w'
            body = over(ring(c), cuff(2 + a, 0), hd)
        elif lv == 2:
            ks = ((-10, -5, 3), (-7, -6, 4), (1, -11 - bk, 4)); c = cloth(ks, 'n', CL(-8), tails((0, .3, 1, -1), (.3, .55, 1, -3), (.55, 1, -1, -5))); inn = lambda x, y: y > -8 and x > -1 - (y + 8) * .1
            for p in c:
                if inn(*p): c[p] = 'k' if p[1] < -5 else 'w' if (p[0] + 9) % 3 else 'u'
            body = over(ring(c), move(cuff(4 + a, f(.3)), 2, 1), move(hd, 1, -2 + f(.05)))
        else:
            m = cloth(((-11, -6, 3), (-9, -8, 4), (-6, -9, 4)), 'n', ((.1, 3, 'b', -11), (.4, 1, 'k', -10), (.6, 1, 'b', -10), (.9, 2, 'k', -10)), tails((0, .5, -7, -8), (.5, 1, -7, -8))); m.update({(x, -11): 'o' for x in range(-6, 4)})
            sk = [ring(move(cloth(((-2, l0, r0), (4, l1 - bk * q, r1 - bk * q)), base, folds, tails((0, 1, e, e - 3))), 0, f(ph))) for l0, r0, l1, r1, e, ph, q, base, folds in ((-1, 2, 0, 4, 3, .4, .2, 'u', ((.2, 2, 'w', -2), (.7, 1, 'o', 0))), (-9, -4, -14, -7, 3, .6, 1, 'n', ((.15, 2, 'b', -2), (.85, 1, 'k', -1))), (-3, 0, -5, -1, 4, .5, .6, 'n', ((.15, 1, 'b', -2), (.8, 1, 'k', -1))))]
            body = over(*sk, ring(move(m, 0, f(.12) - 1)), move(cuff(3 + a, f(.3), 4), 4 + ap, 2), move(hd, 2, -4 + f(.03)))
    if lv == 3:                                                                       # threads of cloth tear loose and rise
        glow = crumbs(fr, t, {'down': ((-15, -4), (14, -5), (-9, 1), (9, -9), (-11, -12)), 'up': ((-14, -5), (13, -4), (6, 1), (-10, -12), (10, -12)), 'right': ((-13, 0), (-10, -8), (-8, -14), (-15, 2), (-9, -4))}[fr.dir], 'bnnkk', 9, .5, 1.1, ((0, 0), (1, 0), (0, 1), (1, -1), (-1, 1), (2, -1)))
    return Look(body, behind, over(front, hover(fr, lv, t)), glow, prints(fr, t, lv))
def hover(fr, lv, t):                                                                 # the crown leads: it dips before the cloth does; its own dark inside shows below
    c = move(set_i.crown(at('idle', fr.dir, t), lv, t, fr.dir), {'right': 1, 'left': -1}.get(fr.dir, 0), -UP[lv] + round(1.2 * wave(t, 2 if fr.act == 'walk' else 1, .12)))
    return plug(c)
