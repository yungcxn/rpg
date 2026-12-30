# set_DK_u.py: the gold thread: velvet that swallows the light, one flat black; only the gold stitches on it show the cloth, and they move
from parts2_o import *
NAME = 'the gold thread'
LINE = 'His clothes are so black that you see only the gold embroidery on them, and the embroidery walks.'
LEVELS = ('a gold border along the hem and two eyes in the black', 'a gold vine climbs his back and his cuffs are stitched', 'the whole pattern in gold, an open woven crown, and a loose thread that trails behind and is pulled in again')
CROWN = {1: '''
..k...kk...k..
.kok.kssk.kuk.
kokokkookkokuk
kskkskkkkskkuk
kokkkskkokkkuk
.kskksssukksk.
kkkskkkkkkukkk
kssoossooouuuk
.kkkkkkkkkkkk.''', 2: '''
......kk......
..k..kssk..k..
.kok.kook.kok.
kskskskkskskuk
kokokkeikkokuk
kskkskrpkskkuk
kokkkskkokkkuk
kkskksssukksuk
kskskkkkkkukuk
kssoossooouuuk
kuokuokuokuokk
.kkkkkkkkkkkk.''', 3: '''
......kk......
.....kWsk.....
..k..kssk..k..
.kWkksoksk.sk.
.kskskkkkskok.
ksksskeiksksok
kokokkrpkkokok
kskkskkkkskkuk
kokkkskkskkkuk
kkskksssskksuk
kskskkokkkukuk
kWssossssoouuk
kokuokuokuokuk
.kkkkkkkkkkkk.'''}
TW = dict(s='o', o='u', u='w')
def crown(level, b, d):
    g = CROWN[level].split(); px = rows(-7, -16 - len(g) + 1 + b, ' '.join(g))
    return px if d == 'down' else {p: {'e': 's', 'i': 's', 'r': 'o', 'p': 'o'}.get(c, c) for p, c in px.items()}
def thread(pts, t, run, tones='osos', glint_=3):      # stitches along a path of cloth points: a light runs down the thread
    o = {}; n = max(1, len(pts))
    for i, p in enumerate(pts): o[p] = 'W' if 0 <= run - i < 2 else 's' if 0 <= run - i < glint_ + 2 else tones[i % len(tones)]
    return o
SEWN = {('up', 1): '', ('up', 2): """
....s....
...s...s.
..o...ss.
..o..o...
...o.....
.s..o....
.ss..o...
...o.o...
....o....""", ('up', 3): """
......sso......
.....s...o.....
......o.o......
.sss...s...oss.
s...o..o..s...o
s.s.o..o..o.s.o
s..o...o...o..o
.o....o.o....o.
..oooo...oooo..""",
    ('down', 1): '...soos...', ('down', 2): """
..soo..oos..
.....ss.....
....o..o....
....s..s....
....o..o....
....s..s....
....o..o....
...s....s...""", ('down', 3): """
.sWso..osss.
s...o..o...o
s.s.s..s.o.o
.s..o..o..o.
....s..s....
....o..o....
....s..s....
..so....oo..""",
    ('side', 1): '', ('side', 2): """
.s...
o....
o.ss.
.o...
..o..
s..o.
.s.o.
..o..""", ('side', 3): """
.sso..
s...o.
s.s.o.
s..o..
.o....
..oo..
....o.
.s..o.
..oo.."""}
def shape(level, side, b, walk, sw):                  # the cape: rows from the neck to the hem, broad at the shoulder at once as his own is
    f = level - 1; hem = (-1, 0, 2)[f]
    if side: p = 2.5 if walk else 0; return cloth([(-10, -4, 0), (-9, -5, 1), (-5, -5 - f, 1), (hem, (-6, -9, -13)[f], (0, -1, -3)[f])], lambda *a: 'k', lambda v: -abs(sw(v)) * .9 - p * v, b)
    w = (7, 9, 10)[f]; return cloth([(-10, -5, 4), (-9, -6, 5), (-6, -7, 6), (-3, -7 - f, 6 + f), (hem, -w, w - 1)], lambda *a: 'k', sw, b)
def border(px, t, run, level, up=0, step=1):          # the stitched hem, one line that rides the lowest cells; a light runs along it
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    deep = max(low.values()); xs = [x for x in sorted(low)[1:-1] if low[x] > deep - 3]; o = {}
    for i, x in enumerate(xs):
        p = (x, low[x] - 1 - up)
        if p in px and i % step == 0: o[p] = 'W' if 0 <= run - i < 2 else 's' if 0 <= run - i < 5 else 'os'[i // 2 % 2] if x < 5 else 'ou'[i // 2 % 2]
    return o
def sew(text, x0, y0, sw, rip, px, run):              # an ornament on the cloth: every row goes with the row of cloth it is sewn to
    o = {}; g = text.split()
    for j, r in enumerate(g):
        v = j / max(1, len(g) - 1)
        for i, c in enumerate(r):
            p = (x0 + i + round(sw(v)), y0 + j + round(rip(i / len(r)) * v))
            if c != '.' and p in px: o[p] = ('W' if c == 's' else 's') if 0 <= run - i - j * .7 < 2.5 else c
    return o
def loose(fr, t, side_x, side_y, level):                      # the thread that came off the hem: it lies behind him, grows, and is drawn in again
    walk = fr.act == 'walk'; k = .5 - .5 * math.cos(2 * math.pi * t / N); n = round((14 if walk else 11) * (.35 + .65 * k)); o = {}; sh = {}
    dx, dy = {'down': (0, -1), 'up': (0, 1), 'right': (-1, 0), 'left': (1, 0)}[fr.dir] if walk else {'right': (-1, 0), 'left': (1, 0)}.get(fr.dir, (1, 0))
    x, y = side_x, side_y; last = None
    for i in range(n):
        a = 1.7 * math.sin(i * .55 - (2 * math.pi * t / 6 if walk else 2 * math.pi * t / N)) * min(1, i / 4)
        p = (round(x + dx * i + (a if dx == 0 else 0)), round(y + dy * i + (a if dy == 0 else i * .12)))
        for q in ([p] if not last else [(p[0], last[1]), p]): o[q] = 's' if i % 3 else 'W' if i == n - 2 else 'o'
        last = p
    if last: o[last[0], last[1]] = 's'; o[last[0] + dx, last[1] - 1] = 'o'
    for a, b in o:
        if (a, b + 1) not in o: sh[a, b + 1] = 'n'
    return clip({**sh, **o})
def dress(fr, level, t):
    b, d = fr.bob, fr.dir; f = level - 1; walk = fr.act == 'walk'; side = d in ('left', 'right'); sw = hang(fr, t, 1.6, .8); run = t * 2.5 % 60; cr = crown(level, b, d)
    rip = lambda u: (.9 if walk else .55) * math.sin(2 * math.pi * (u + (t / 6 if walk else t / N)))
    man = {p: 'k' for p, c in fr.px.items() if p[1] >= -16 + b}; eyes = [p for p, c in headpx(fr).items() if c == 'W']; st = {}
    shut = not walk and t in (17, 18)
    for x, y in eyes:
        man[x, y] = 'k' if shut else 'W'; man[x + (-1 if x < 0 and d != 'left' else 1), y] = 'y' if not shut else 'k'
    cape = shape(level, side, b, walk, sw)
    low = max(y for _, y in cape); w = max(abs(x + .5) for x, _ in cape); new = {}
    for (x, y), c in cape.items():                    # the hem hangs lowest in the middle and rolls with the wind
        if not side and y > low - (.8, 1.2, 1.6)[f] * ((x + .5) / w) ** 4 + .2: continue
        k = round(rip(x / 14) * .8) if y > -4 else 0
        for j in range(min(0, k), max(0, k) + 1): new[x, y + j if y + j <= low else low] = c
    cape = new
    st.update(border(cape, t, run, level))
    if level > 1: st.update(border(cape, t, run - 3, level, 2, 3))
    base = [p for p in cape if p[1] >= max(y for _, y in cape) - 1]; rear = min(base) if side else max(base)
    if side:
        g = SEWN['side', level]; ssw = lambda v: -abs(sw(v)) * .9 - ((2.5 if walk else 0) + 1.2 * f) * v
        if g: st = {**sew(g, -4 if level == 2 else -5, -9 + b, ssw, rip, cape, run), **st}
        swing = round(STRIDE[t % 6] * .7) if walk else 0; cuff = {}
        if level > 1:
            cuff = {**rows(-1 + swing, -5 + b, 'sso' if level == 2 else 'sWo oso')}
            if level == 3: cuff.update(rows(-1, -10 + b, 'sso')); cuff.update({(1 + (y > -7) * (swing > 0) - (y > -7) * (swing < 0), y + b): 'o' if y % 2 else 'u' for y in range(-8, -5)})
        else: cuff = rows(0, -10 + b, 'so')
        if d == 'left': cape, st, cuff = turn(cape), turn(st), turn(cuff)
        body = over(man, cape, {p: 'k' for p in man if p[1] >= -1}, st, cuff, {p: c for p, c in man.items() if p[1] <= -11 + b})
    elif d == 'up':
        g = SEWN['up', level]; body = over(man, cape, {p: c for p, c in man.items() if p[1] < -11 + b})
        if g: w = len(g.split()[0]); st = {**sew(g, -(w // 2) - (w > 9), -11 + b + (level < 3) , sw, rip, cape, run), **st}
        st.update(rows(-3, -11 + b, 'soosou' if level > 1 else '.oss..')); body = over(body, st)
    else:
        g = SEWN['down', level]; w = len(g.split()[0]); fr_ = {p: 'k' for p in man if p[1] > -11 + b}
        cu = {}
        if level > 1:
            i = [0, 1, 1, 0, -1, -1][t % 6] if walk else 0; c = 'so' if level == 2 else 'Ws'
            cu = {**rows(-6, -5 + b + i, c + ' ' + 'os'), **rows(4, -5 + b - i, 'ou uo')}
        body = over(cape, fr_, st, sew(g, -(w // 2), -10 + b, lambda v: 0, rip, fr_, run), cu, {p: c for p, c in man.items() if p[1] <= -11 + b})
        body = {p: c for p, c in body.items()}
    ground = loose(fr, t, (-1 - rear[0] if d == 'left' else rear[0] - (2 if d == 'up' else 0)), rear[1], level) if level == 3 else {}
    return done(Look(over(body, glint(cr, t, 4, 1.6) if level > 1 else cr), {}, {}, {}, ground))
