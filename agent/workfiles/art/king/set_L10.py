# set_L10.py: the shadow full of people: he walks alone in white and gold, but his shadow on the grass is a crowd with spears, a ladder and flags, and they do what he does a beat late
from parts3_L10 import *
NAME = 'the shadow full of people'
LINE = 'He is alone, but his shadow is a crowd: he waves, and they all wave back.'
LEVELS = ('two people walk at his side, only in his shadow; when he waves they throw up their arms',
          'a troop with spears, a ladder and a red flag; the cape is long and has their red on its hem',
          'a whole host with spears, a ladder and flags; the flags lie in colour on the grass; the little gold people of his crown and of his hem hold hands')
# --- the shadow: drawn upright, then laid over to the right on the grass, three rows a px; grass stays open round each of them
def lean(px, x, y): return {(x + a + b // 3, y - b): c for (a, b), c in px.items()}    # px by (sideways, height)
def pic(text, x=0, h=0, c='n'):                       # a grid of #, its lowest row at height h
    g = text.split(); return {(x + i, h + len(g) - 1 - j): c for j, r in enumerate(g) for i, q in enumerate(r) if q == '#'}
def bar(x0, h0, x1, h1, c='n'): return line(x0, h0, x1, h1, c)
MAN = '.####. ###### ###### ###### .####.'
def legs(i, front, walk):
    if not walk: return pic('##..## ##..##', -3)
    if front: return pic(('##..## ##....', '##..## ....##')[i % 6 < 3], -3)
    return pic(('.####. ##..##', '..##.. ..##..', '..###. .##.##')[i % 3], -3)
def flagged(x, h, wide, tall, t, lag, back, cols):    # cloth from its pole, back -1 or 1 the side to which it flies
    o = {}
    for i in range(1, wide + 1):
        d = round(1.1 * wave(t, 4, lag - i * .09) * min(1, i / 3)); cut = i == wide
        for j in range(tall):
            if cut and j in (tall // 2, tall // 2 - (tall % 2 == 0)): continue
            o[x + back * i, h - j + d] = cols[1] if j == tall - 1 or (i + 1) % 4 == 0 else cols[0]
    return o
def person(kind, t, lag, walk, up, front, back, cols='rw'):   # up 0..1: arms and what they carry go up
    i = int(t - lag * 3) % 6; b = (1 if i in (2, 5) else 0) if walk else round(1.4 * math.sin(pi * min(1, up)) * (up < .97)); o = {}
    o = legs(i, front, walk) | pic(MAN, -3, 10 + b) | pic('.####. ######## ######## ######## .######. .######.', -4, 4 + b) | pic('.######. .######. .######.', -4, 2)
    if kind == 'girl': o |= pic('.######. .######. ######## ########', -4, 3) | pic('## ##', -5 - (walk and i % 3 == 0), 10 + b)      # a skirt, a plait
    def arm(s, a):                                    # it lies at his side until it goes up
        if a < .15: return {}
        x = 4 if s > 0 else -5; h = 8 + b; e = h + round(7 * a); return {(x + s * (k > h) * 1 + s * j, k): 'n' for k in range(h - 1, e + 1) for j in (0, 1)}
    if kind in ('man', 'girl'): return o | arm(-1, up) | arm(1, up)
    hh = 7 + b + round(5 * up); o |= arm(-1, up) | bar(4, hh, 5, hh, 'n') | bar(4, hh - 1, 5, hh - 1, 'n')
    if kind == 'ladder':
        q = hh - 5; o |= bar(6, q, 6, q + 17, 'n') | bar(10, q, 10, q + 17, 'n')
        for z in (2, 6, 10, 14): o |= bar(6, q + z, 10, q + z, 'n')
        return o
    top = hh + {'spear': 11, 'fork': 10, 'flag': 16, 'banner': 20}[kind]; o |= bar(6, max(0, hh - 7), 6, top, 'n')
    if kind == 'spear': o |= pic('..#.. .###. .###. ..#..', 4, top)
    if kind == 'fork': o |= pic('#.#.# #.#.# #####', 5, top)
    if kind == 'flag': o |= flagged(6, top, 8, 5, t, lag, back, cols)
    if kind == 'banner': o |= flagged(6, top, 10, 6, t, lag, back, cols)
    return o
RIDER = '''
......####..........
.....######.........
.....######.........
.....######.........
......####....#.#...
.....######...###...
....########.#####..
....###############.
....########.#######
.....######..####.##
.#...##########.....
##.############.....
##.############.....
#..############.....
#..###########......'''
HOOF = ('...##......##....... ..##.##...##.##..... .##...##.##...##....', '...##......##....... ...####....####..... ...#..#....#..#.....', '...##......##....... ....###.....###..... ....###.....###.....')
HALT = '...####....####..... ...##.#....##.#..... ...##.#....##.#.....'
def rider(t, lag, walk, up, face, cols):
    i = int(t - lag * 3) % 6; b = (0, 1, 1, 0, 1, 1)[i] if walk else round(up); o = pic(HOOF[i % 3] if walk else HALT, -9) | (pic('...##......##.......', -9, 3) if b else {}) | pic(RIDER, -9, 3 + b) | bar(-6, 11 + b, -8, 9 + b + round(6 * up), 'n') | bar(-5, 11 + b, -7, 9 + b + round(6 * up), 'n')
    if not walk and up > .5: o = {p: c for p, c in o.items() if not (p[0] > 1 and p[1] < 3)} | pic('.#### ##..#', 3, 4)
    top = 25 + b + round(2 * up); o |= bar(-8, 9 + b + round(6 * up) - 3, -8, top, 'n') | flagged(-8, top, 9, 6, t, lag, -1, cols)
    return {(a * face - (face < 0), h): c for (a, h), c in o.items()}
CART = '...##....##...... ..####..####..... ..####..####..... #..##....##...#.. ##.####.####.##.. ###############.. ###############.. .#############.## .################ '
WHEEL = ('...#####......... ..##.#.##........ ..#######........ ..##.#.##........ ...#####......... ....###..........', '...##.##......... ..##...##........ ..#.###.#........ ..##...##........ ...##.##......... ....###..........')
def cart(t, walk, face):                              # a high wheel, sacks on it, the shaft goes ahead
    b = (t % 6 == 2) if walk else 0; o = pic(WHEEL[t // 2 % 2 if walk else 0], -9) | pic(CART, -9, 6 + b)
    return {(a * face - (face < 0), h): c for (a, h), c in o.items()}
KING = '''
#..##..##..#
############
############
.##########.
.##########.
.##########.
.##########.
..########..
...######...
..########..
.##########.
.##########.
.##########.
############
############
..###..###..
..###..###..
..###..###..'''
#        who goes where round him (their feet), by the way he looks: they come behind him. (kind, x, y, beat late, colours of the flag)
CROWD = {
 'down': {1: (('man', -21, 0, .3), ('girl', 16, 3, .5)),
          2: (('flag', -25, -6, .3, 'rw'), ('girl', -16, 10, .7), ('ladder', 14, -4, .4), ('spear', 17, 15, .5)),
          3: (('banner', -23, -7, .4, 'rw'), ('flag', 15, -9, .3, 'so'), ('spear', -26, 12, .5), ('flag', -9, 19, .6, 'so'), ('man', 17, 18, .4))},
 'up': {1: (('man', -21, 6, .3), ('girl', 16, 9, .5)),
        2: (('flag', -25, 1, .3, 'rw'), ('girl', -16, 17, .7), ('ladder', 14, 4, .4), ('spear', 4, 19, .5)),
        3: (('banner', -23, -1, .4, 'rw'), ('flag', 16, -3, .3, 'so'), ('spear', -26, 17, .5), ('flag', -8, 19, .7, 'so'), ('ladder', 13, 19, .6))},
 'right': {1: (('man', -22, -4, .3), ('girl', -14, 13, .5)),
           2: (('flag', -20, -9, .3, 'rw'), ('spear', -27, 8, .5), ('ladder', -13, 17, .4), ('girl', 5, 18, .7)),
           3: (('flag', -22, -14, .3, 'so'), ('spear', -27, 4, .5), ('man', -20, 19, .4), ('ladder', -4, 18, .6), ('banner', 12, 19, .4, 'rw'))}}
CROWD['left'] = CROWD['right']
def cheer(t, n, gap): a = 5 + n * gap; return keys(t, (a, 0), (a + 2.5, 1), (15 + n * .4, 1), (18 + n * .4, 0))
def hail(t): return keys(t, (2, 0), (5, 1), (12.5, 1), (16, 0))       # his own arm
def shadow(fr, lv, t):
    walk = fr.act == 'walk'; o = {}; caps = {}; d = fr.dir; front = d in ('down', 'up'); back = -1; face = 1; d = 'right' if d == 'left' else d
    def lay(px):
        for x, y in px:
            for a in (-1, 0, 1):
                for b in (-1, 0, 1): o.pop((x + a, y + b), None)
        for p in [p for p in px]: o.pop(p, None)
        o.update(px)
    lots = CROWD[d][lv]; K = [('king', 0, 0, 0)]
    for n, (kind, x, y, lag, *cols) in enumerate(sorted([*lots, *K], key=lambda a: a[2])):
        up = 0 if walk else cheer(t, n, [0, 1, .7, .5][lv]); cols = cols[0] if cols else 'rw'
        px = pic(KING, -6, -1) if kind == 'king' else rider(t, lag, walk, up, face, cols) if kind == 'rider' else cart(t, walk, face) if kind == 'cart' else person(kind, t, lag, walk, up, front, back, cols)
        lay(lean(px, x, y)); a = 7.5 + n * [0, 1, .7, .5][lv]
        if not walk and lv > 1 and kind in ('girl', 'spear', 'ladder') and a < t < a + 7: caps |= lean(pic('.###. #####', -2, round(16 + 11 * math.sin(pi * (t - a) / 7))), x, y)      # he throws his cap up and it comes down on his head
    o |= caps
    return inside(mirror(o) if fr.dir == 'left' else o)
# --- the man
CROWN = {1: '''
.Ws...Ws...so..
.ss...ss...oo..
s..s.s..o.o..o.
.sssssssoooooo.
.sssssssooooou.
ouuuuuuuuuuuuuw''', 2: '''
.Ws..Ws..so..ou
.ss..ss..oo..ou
s..ss..so..oo..
.ss.ss.soo.oo..
.srrssrrooiiou.
ssssssssooooooo
ouuuuuuuuuuuuuw''', 3: '''
......WWs......
......Wss......
.WW....s....so.
.Ws..sssoo..oo.
s..ss.sso.oo..o
.ss...sso...oo.
.srrs.rrw.srwo.
.srrssrrwsorwo.
ssssssssooooooo
ouuuuuuuuuuuuuw'''}
FRONT = {1: '''
..WWWWsoWyyy..
...yrrWWWyyWb.
...WWrrWWyWWyb
...WWWrrWyWWyb
...WWWWrryWyyb
...rrrrrrrwyou
...WWWWWWyyboo
...WyWWWyWyb..
...WyWWWyWyb..''', 2: '''
.ssssWsoWsooo.
..ssyrWWWyooob
...WrrrWWyWWyb
...WWrrrWyWWyb
...WWWrrryWyyb
...sssWsoooyou
...WWWrrWyyboo
...WyWrrWWyb..
...ssssssooo..''', 3: '''
.WsssWsoWsooo.
sssssrWWrooooo
...sWrrrrWooWb
...WsWrrWoWWyb
...WWsssoyWyyb
...sssWWoooyou
...WWWrrWyyboo
...WyWrrWWyb..
...ssssssooo..'''}
def arm_front(fr, t, lv):                             # his right arm, at the left of the picture: it hangs, and goes up bent to wave
    if fr.act == 'walk': a = 0; w = (0, 1, 1, 0, -1, -1)[fr.i]
    else: a = hail(t); w = 0
    wag = 1.6 * math.sin(2 * pi * (t - 5) / 4) * (5 <= t <= 13) * a
    ex, ey = -7.5 - 2.2 * a, -6 - 1.8 * a; hx, hy = -7 - 3.2 * a + wag, -3 - 14.5 * a - w * .7
    p = curve((-5.3, -9), (ex, ey), (hx, hy)); top = 'ss' if lv > 1 else 'Wy'
    return ribbon(p, lambda s: 3.1 - .5 * s, lambda s, v: 'o' if s > .84 else ('s' if v < .6 else 'o') if s > .68 else top[v > .6] if s < .2 else ('y' if v > .68 else 'W') if a < .5 else ('y' if v < .3 else 'W'), 60)
HEM = {1: (-4, 8, 7), 2: (0, 10, 9), 3: (3, 14, 13)}
def frieze(px, lv, shift=0):                                   # the hem: gold; at 2 a red band on it; at 3 little gold people hand in hand on the red
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    o = dict(px); n = {1: 0, 2: 2, 3: 5}[lv]
    for x, y in low.items():
        for j in range(n + 1):
            if (x, y - j) in o: o[x, y - j] = ('o' if x > 3 else 's') if j == 0 else 'w' if x > 3 else 'r'
    if lv == 3:
        for cx in range(-14 + shift, 14 + shift, 5):
            if cx not in low or min(low.get(cx - 1, -99), low.get(cx + 1, -99)) < low[cx] - 1: continue
            for (x, y), c in rows(cx - 1, low[cx] - 5, '.W. sss .s.s s.s' if cx < 4 else '.s. ooo .o.o o.o').items():
                if (x, y) in o and low.get(x, -99) != y: o[x, y] = c
    return o
def cape(fr, lv, t):                                  # seen from the front it is the inside, blue; from behind white in three long folds
    y1, a, b = HEM[lv]; s = lambda q: swing(fr, t, [0, .9, 1.3, 1.8][lv], .5) * q; br = fr.bob; up = fr.dir == 'up'
    def tone(u, q, x, y):
        if not up: return 'n' if .3 < u < .7 else 'b' if u < .8 else 'n'
        for m, w, c in ((.3 - .06 * q, .05, 'y'), (.56 + .02 * q, .06, 'y'), (.72 + .06 * q, .05, 'b')):
            if abs(u - m) < w * min(1, q * 3): return c
        return 'W' if u < .62 else 'y' if u < .9 else 'b'
    px = sheet((-11 if up else -10) + br, y1, lambda q: -5 - (a - 5) * q ** 1.25 + s(q), lambda q: 4 + (b - 4) * q ** 1.25 + s(q), tone, lambda u: round(abs(2 * u - 1) ** 2 * [0, 2, 2.4, 3][lv]))
    return frieze(px, lv, round(s(1)))
def flank(fr, lv, t):                                 # from the side: it falls from the shoulder, streams low in the walk
    br = fr.bob; go = fr.act == 'walk'; L = [0, 6, 8, 11][lv] + 1.5 * go; ey = [0, -5, -1, 1][lv] - (.8 + .3 * lv) * go; w = swing(fr, t, .9, .4, .2)
    p = curve((-2, -10 + br), (-3.4, -7.8 + br), (-2.6 - .5 * L, -4.2 + ey * .4 - .4 * w), (-L, ey - 1 + w * go))
    n = {1: 0, 2: .17, 3: .34}[lv]
    def tone(s, v):
        if s > .95: return 's' if v > .4 else 'o'
        if s > .95 - n:
            if lv == 2: return 'r' if v > .3 else 'w'
            return ('s' if v > .3 else 'o') if .7 < s < .9 and int(v * 9) % 2 == (s < .8) and .1 < v < .92 else 'r' if v > .3 else 'w'
        return 'b' if v < .14 or .5 < v < .6 and s > .25 else 'y' if v < .28 or .6 < v < .68 else 'W'
    return ribbon(p, lambda s: 3.4 + (2.4 + 1.5 * lv) * s, tone, 110)
SIDE = {1: '.WWWWs. WWWWWs. yWWWrs. yWWrrW. yWWWWW. ssssso. WWWWWW. yWWWWW. ssssso.', 2: '.WWWWs. WWWWrs. yWWrrs. yWrrrW. yWWWWW. sssWso. WWWrWW. yWWrWW. ssssso.', 3: '.WssWs. ssWWrs. yWWrrs. yWrrsW. yWWsWW. sssWso. WWWrrW. yWWrrW. ssssso.'}
def arm_side(f, t, lv):
    if f.act == 'walk':
        s = sleeve(f, 'W', 'y', 's'); return s | (rows(-3, -10, '.sss ssso .so.') if lv > 1 else {})
    a = hail(t); wag = 1.4 * math.sin(2 * pi * (t - 5) / 4) * (5 <= t <= 13) * a
    p = curve((-.5, -9), (-1 + 5 * a, -6.5 + .3 * a), (-.5 + 9.5 * a + wag, -3.5 - 11 * a))
    q = ribbon(p, lambda s: 2.9 - .5 * s, lambda s, v: 'o' if s > .84 else 's' if s > .68 else 'W' if v > .35 else 'y', 60); return q | (rows(-3, -10, '.sss ssso .so.') if lv > 1 else {})
def dance(fr, lv, t, cr):                             # the people of the crown skip one after the other, from left to right
    if lv < 2: return cr
    ys = [y for _, y in cr]; lo = max(ys) - 4; n = int(((t - 6) % N) / 1.5) if fr.act == 'idle' else t % 12; o = {}
    return {(x, y - (1 if y <= lo and (x + 8) // 4 == n else 0)): c for (x, y), c in cr.items()} | {p: c for p, c in cr.items() if p[1] > lo}
def dress(fr, level, t):
    lv, d = level, fr.dir; f = side(fr, t); up = lambda p: move(p, 0, fr.bob); bt = boots(f, 'WWy', 'sso', 'WWy', 'Wyy'); cr = dance(fr, lv, t, topped(fr, CROWN[lv]))
    if d == 'down': body = stack(cape(fr, lv, t), bt, up(rows(-7, -11, FRONT[lv])), up(arm_front(fr, t, lv)))
    elif d == 'up':
        a = mirror(arm_front(fr, t, lv)); body = stack(bt, *([up(a)] if fr.act == 'idle' and hail(t) > .1 else []), cape(fr, lv, t), up(rows(-6, -11, ('.WWsssoooyy. ..ssssoooo..' if lv < 3 else 'WssssWsooooo .sssssooooo.'))))
    else:
        body = stack(flank(f, lv, t), bt, up(rows(-4, -11, SIDE[lv])), up(arm_side(f, t, lv)))
        if d == 'left': body = mirror(body)
    body.update(headpx(fr)); body.update(rim(cr))
    if lv > 1: body.update({p: 'W' for p, c in glint(cr, t, at0=18, span=44, x0=-14).items() if c == 'W' and cr.get(p) in ('s', 'o', 'u')})
    return Look(close(body), ground=shadow(fr, lv, t))
