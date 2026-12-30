# set_L6.py: he ran from his crowning: the great robe on by one sleeve, a street of flags caught in it, the crown askew, one boot gone
from parts3_L4 import *
NAME = 'he ran from his crowning'
LINE = 'He tore half the feast away with him and never took it off.'
LEVELS = ('The great robe hangs on him by one sleeve, the other sleeve drags empty, and one boot is missing.', 'A line of five flags has caught in the robe and flies behind him.', 'Two long lines of flags stream after him, and sink round him when he stops.')
CROWN = {1: '''
s.....W.....o.
ss...sWo...oo.
sWs..sWo..soo.
sWsrrsWorrsoou
sWssrsWsrsooou
ssrsssWsssorou
.sooooooouuuu.''', 2: '''
.......W.......
......sWo......
sW....sWo....so
sWo...sWo...soo
.sWo.sWWoo.sou.
.sWorsWWoorsou.
.sWssrWWsrssou.
ssrsssrrsssroou
ssssssssssoooou
.oosooroosoouu.''', 3: '''
.......WW.......
......sWWo......
......sWso......
sW.....Wo.....so
sWo...sWWo...soo
sWWo..sWso..sooo
.sWorrsWsorrsou.
.sWWorsWsorsoou.
.sWssssWssssoou.
ssrsssrWWrsssrou
ssssssssssooooou
.osyoosryoosyou.
.oooooooouuuuuu.'''}   # clear points, red velvet between them
def crown(fr, lv, t, look_):                           # it sits askew, a little late on the step
    g = CROWN[lv]
    if fr.dir == 'up': g = g.replace('W', 's').replace('y', 'o').replace('sr', 'ss').replace('rs', 'ss')
    c = bend(rows(-7 if lv < 3 else -8, -16 - len(g.split()), g), 0, 1, 4)
    k = -.17 if fr.dir != 'up' else .17; late = at(fr.act, fr.dir, t - 1).bob if fr.act == 'walk' else 0; k *= -1 if look_ else 1
    return {(x + (1 if k < 0 else -1), y + round(k * (x + .5)) + late - fr.bob): q for (x, y), q in c.items()}
def legs(fr, s):                                       # one boot, one bare foot
    q = steps(fr)
    if s != 'right':
        def leg(x, dy, a, b, c): return rows(x, -3, f'nnk {a}{a}{b} {a}{a}{b} {c}{c}{b}' + (f' {c}{b}{b}' if dy > 0 else ''))
        boot, bare = ('b', 'n', 'n'), ('o', 'u', 'e'); l, r = (boot, bare) if s == 'down' else (bare, boot)
        return stack(leg(-4, q['l'], *l), leg(1, q['r'], *r))
    def leg(p, a, b, c):
        dx, dy = p; o = {}
        for y in range(-3, 1): x = round(-1.5 + dx * (y + 3) / 3); o |= {(x + j, y + dy): 'n' if y == -3 else c if y == 0 and j < 3 else a if j < 2 else b for j in range(3 + (y == 0))}
        return o
    return stack(leg(q['far'], 'u', 'w', 'u'), leg(q['near'], 'b', 'n', 'n'))
def lift(fr, t):                                       # how high the feast flies: walking all the way; standing a breeze lifts it once and it sinks again
    return 1. if fr.act == 'walk' else pulse(t, 6, 11, 12, 20)
def robe(fr, lv, t, s):                                # the robe along the ground behind him: a broad band out of his one sleeve, ermine along its lower edge
    walk = fr.act == 'walk'; h = lambda k: (abs(wave(t, 2, -.25 * k)) * 2.4 if walk else .8 * lift(fr, t)) * k; e = lv - 1
    if s == 'down': P = [(-5, -8), (-9, -3), (-14, 2 - h(.5)), (-20 - 1.4 * e, 5 - h(1)), (-24 - 2 * e, 7 + e - h(.8))]; W0 = lambda q: 5 + 6 * ease(q * 1.5) + e
    elif s == 'right': P = [(-3, -8), (-8, -4), (-14, 0 - h(.5)), (-21 - e, 2 - h(1)), (-26 - 1.4 * e, 4 - h(.7))]; W0 = lambda q: 5 + 5 * ease(q * 1.5) + e
    else: sw = 2 * wave(t, 4 if walk else 1); P = [(4, -8), (2, -3), (-1 + sw * .3, 2 - h(.4)), (-3 + sw * .7, 7 + e), (-5 + sw, 11 + 2 * e - h(1))]; W0 = lambda q: 9 + 9 * ease(q * 1.2) + 1.5 * e
    turn = s == 'up'
    def tone(q, v):
        if q > .94: return 'W' if v < .6 else 'y'
        edge = v if not turn else abs(2 * v - 1)
        if (v > .82 if not turn else v < .1 or q > .9): return 'k' if lv > 1 and int(q * 40) % 7 == 3 else 'W' if not turn or v < .5 else 'y'
        if lv == 3 and (.7 < v <= .82 if not turn else False) : return 's'
        return pick('rrwrrrrwrw' if not turn else 'rrrwrrrrwrrwww', v)
    f = curve(*P); g = (lambda q: f(q)) ; o = ribbon(g, W0, (lambda q, v: tone(q, 1 - v)) if s != 'up' else (lambda q, v: tone(q, 1 - v)), 130)
    return o
def loose(fr, lv, t, s):                               # the other sleeve, empty: from the front it hangs limp off his free shoulder and folds on the grass, its cuff open and dark; from the side and behind it flops after the robe
    walk = fr.act == 'walk'; h = 2 * abs(wave(t, 2, .15)) if walk else 1.4 * lift(fr, t)
    if s == 'down':
        w = 1.3 * wave(t, 4, .1) if walk else .7 * lift(fr, t); f = curve((7, -9), (9 + w * .3, -6), (8 + w * .7, -2), (8.5 + w, 1)); hang = ribbon(f, lambda q: 4 + .8 * q, lambda q, v: 'r' if v < .3 or .5 < v < .74 else 'w', 60)
        x = round(6 + w); return {**rim(hang), **rim(rows(x, 0, '..rrrw.. ..rwrw.. ..srso.. WWWWWWyy WWkkkkyy yWkkkkyb ..yyyb..'))}
    P = {'right': [(-8, -1), (-11, 5), (-15, 8 - h), (-20, 9 - h * .4)], 'up': [(-4, -6), (-10, -4), (-14, 0 - h), (-17, 5 - h * .5)]}[s]
    return ribbon(curve(*P), lambda q: 3.6 + 1.6 * q, lambda q, v: ('W' if v < .6 else 'y') if q > .8 else 's' if q > .72 else 'r' if v < .6 else 'w', 60)
LINES = {                                              # the lines of flags, sunk and flying: they hang in his robe at the first point; flying, all on the side he comes from, one long low arc each
 ('down', 2): ([(-24, 9), (-16, 12), (-8, 13), (0, 12), (7, 9)], [(-6, -8), (-12, -11), (-19, -12), (-25, -13), (-31, -12)]),
 ('down', 3): ([(-25, 9), (-14, 13), (-3, 13), (8, 13), (18, 9)], [(-6, -8), (-12, -11), (-19, -12), (-25, -13), (-31, -12)]), ('down', 4): ([(-6, -7), (-12, -5), (-18, -2), (-24, 0), (-30, 4)], [(-7, 1), (-12, 8), (-18, 11), (-25, 12), (-31, 11)]),
 ('right', 2): ([(-22, 7), (-15, 11), (-7, 12), (1, 11), (9, 7)], [(-5, -8), (-12, -11), (-19, -12), (-25, -13), (-31, -12)]),
 ('right', 3): ([(-24, 7), (-13, 12), (-2, 13), (9, 12), (19, 8)], [(-5, -8), (-12, -11), (-19, -12), (-25, -13), (-31, -12)]), ('right', 4): ([(-6, -9), (-12, -7), (-18, -5), (-24, -3), (-29, -3)], [(-7, 3), (-12, 9), (-18, 11), (-25, 12), (-31, 11)]),
 ('up', 2): ([(8, -2), (13, 4), (19, 6), (25, 6), (31, 3)], [(7, -6), (13, -5), (19, -2), (25, 3), (30, 10)]),
 ('up', 3): ([(8, -2), (13, 4), (19, 6), (25, 6), (31, 3)], [(7, -7), (13, -6), (19, -3), (25, 1), (31, 4)]), ('up', 4): ([(5, 4), (10, 11), (16, 13), (23, 13), (30, 12)], [(6, 0), (11, 6), (17, 10), (24, 12), (31, 13)])}
def feast(fr, lv, t, s):                               # the flags: they rise as he runs and sink round him when he stops
    if lv == 1: return []
    o = []
    for n, key in enumerate(((s, 2),) if lv == 2 else ((s, 4), (s, 3))):
        a, b = LINES[key]; k = lift(fr, t) if fr.act == 'walk' else .12 * lift(fr, t); P = []
        for i, (p, q) in enumerate(zip(a, b)):
            z = i / 4; w = (2.2 * z * wave(t, 2, -.3 * z - n * .2)) if fr.act == 'walk' else 0; P.append((p[0] + (q[0] - p[0]) * k + (w if s != 'right' else 0), p[1] + (q[1] - p[1]) * k + (w if s == 'right' else w * .7)))
        o.append(bunting(curve(*P), 4 if key[1] == 4 or lv == 2 and (s != 'down' or fr.act == 'walk') else 5, (0, 2)[n], t, blow={'down': 0, 'up': 0, 'right': -2.5}[s] * (fr.act == 'walk'), phase=n * .3, size=6 if fr.act == 'walk' else 5))
    return o
PETAL = ('.rr rrw .w.', 'rr. .rw', '.r rw', 'w')
def petals(fr, lv, t, s):
    o = {}
    for i in range(1 + lv):
        a = (t - 24 // (1 + lv) * i) % N; x, y = ((-14, -2), (-20, -12), (10, -10), (-24, -4))[i]
        if a < 11: dx, dy = drift(fr, a); o |= move(rows(-1, -1, PETAL[a // 3]), x + round(dx * .35 + 2 * wave(t, 3, i * .3)), y + round(dy * .35 + a * 1.1))
    return keep(o)
def prints(fr, t):                                     # a boot, a bare foot, a boot
    o = {}
    if fr.act == 'idle' or fr.dir == 'down': return o
    for n in range(8):
        a = (t - 3 * n) % N
        if a > 14: continue
        dx, dy = drift(fr, a); left = n % 2 == 0; g = ('nn nn .. nn' if left else 'n.n nn. .n. .n.') if fr.dir != 'right' and fr.dir != 'left' else ('n.nnn n.nnn' if left else '...n. nnn.n ...n.')
        o |= move(rows(0, 0, g), (-4 if left else 2) + dx if fr.dir in ('up', 'down') else dx - 2, dy + (-1 if fr.dir in ('up', 'down') else 0 if left else -2))
    return keep(swap(o, 'n', 'w'))
def dress(fr, lv, t):
    d, b = fr.dir, fr.bob; s = 'right' if d == 'left' else d; up = lambda p: move(p, 0, b); look_ = fr.act == 'idle' and 7 <= t < 15
    other = at('idle', {'down': 'left', 'right': 'left', 'left': 'right', 'up': 'right'}[d], t) if look_ else fr; tip = -1 if fr.act == 'idle' and 8 <= t < 14 else 0   # standing he goes up on his toes and looks back at what comes after him
    R = up(robe(fr, lv, t, s)); E = up(loose(fr, lv, t, s)); F = feast(fr, lv, t, s)
    if s == 'right': man = up(side(fr, '.WWWy. WWWWWy WWWWWy WWWWyy WWWWyy uuuuuw bnnnnk bnnnnk', 'rw', cuff='W', w=2.6))
    elif s == 'down': man = up(front(fr, '.WWeoWy. .WWWoWyy. .WWWyWyy. .WWWyWyy. .WWWyWyy. .uusouuw. .bbnbnnk. .bbnbnnk.', 'rr rr rw rw WW oo', 'Wy Wy Wy Wy ou'))
    else: man = up(front(fr, '.WWWWWWy. .WWWWWWy. .WWWyWyy. .WWWWWWy. .WWWyWyy. .uuuuuuw. .bbnbnnk. .bbnbnnk.', 'Wy Wy Wy Wy ou', 'rr rr rw rw WW oo'))
    collar = {'down': rows(-8, -10, '..WWW. .WWWWy WWyWWy WWWWy. .yWy..'), 'right': rows(-6, -10, '.WWWWWy WWWyWWy yWWWWy. .yWyWy.'), 'up': rows(-6, -11, '.......WWWW. .....WWWyWWy ...WWWyWWWyy .WWyWWWyyy.. .WWWWyy......')}[s]
    Lg = legs(fr, s)
    if s == 'up': ls = [E, Lg, man, R, up(collar)] + F
    elif fr.act == 'walk': ls = F[-1:] + [E, R] + F[:-1] + [Lg, man, up(collar)]
    else: ls = [E, R] + F[:-1] + [Lg, man, up(collar)] + F[-1:]
    ls = [move(q, 0, tip) if q in (man,) else q for q in ls]; hd = move({p: c for p, c in headpx(other).items()}, 0, tip); cr = move(up(crown(fr, lv, t, look_)), 0, tip)
    if d == 'left': ls = turned(ls); cr = mirror(cr)
    if lv > 1: cr = gleam(cr, t, 17)
    body = stack(*map(keep, ls)); body.update(hd); body.update(rim(cr)); g = petals(fr, lv, t, s); g = mirror(g) if d == 'left' else g
    return Look(close(whole(body)), glow={p: c for p, c in g.items() if p not in body}, ground={**(lit(fr, t) if lv == 3 else {}), **prints(fr, t)})
