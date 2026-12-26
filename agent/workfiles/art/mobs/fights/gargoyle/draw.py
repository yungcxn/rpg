# draw.py: the gargoyle's whole frames from three sides, out of the picked parts (flint.py); the stand down and right is the pick px
# for px. stone is no frame: chalk() is a palette swap with dead eyes. the wings, the head and the arms are parts he can lose
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True; sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from show import *
from flint import read, lay; MINE = os.path.dirname(os.path.abspath(__file__))
import stage
CHALK = dict(n='y', b='W', y='W'); DIM = dict(W='y', y='b', b='n')
def poly(*pts):
    im = Image.new('1', (128, 128)); from PIL import ImageDraw; ImageDraw.Draw(im).polygon([(x + 64, y + 90) for x, y in pts], fill=1, outline=1)
    return {(x - 64, y - 90) for x in range(128) for y in range(128) if im.getpixel((x, y))}
def ball(x, y, a, b): return {(i, j) for i in range(int(x - a) - 2, int(x + a) + 3) for j in range(int(y - b) - 2, int(y + b) + 3) if ((i - x) / a) ** 2 + ((j - y) / b) ** 2 <= 1}
def tube(*pts):                                 # (x, y, r) along a line of joints
    out_ = set()
    for (a, b, r), (c, d, q) in zip(pts, pts[1:]):
        n = max(1, round(math.hypot(c - a, d - b) * 2))
        for i in range(n + 1): u = i / n; out_ |= ball(a + (c - a) * u, b + (d - b) * u, r + (q - r) * u, r + (q - r) * u)
    return out_
def shade(s, light='b', mid='n', deep='k', rim='y'):    # flat planes, light from the upper left, ink round it
    px = {q: mid for q in s}
    for x, y in s:
        if (x - 1, y - 1) not in s: px[x, y] = rim
        elif (x - 3, y - 2) not in s: px[x, y] = light
        elif (x + 2, y + 1) not in s and deep != 'k': px[x, y] = deep
    return ink(px)
def art(text, x, y): return {(x + i, y + j): c for j, r in enumerate(text.split()) for i, c in enumerate(r) if c != '.'}
def mir(px, dim=True): return {(-1 - x, y): (DIM.get(c, c) if dim else c) for (x, y), c in px.items()}
def move(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
NAPE = '''
...kkkkkkkk...
..kWWWWyyybk..
.kWWyyykybbbk.
kyWyyyykybbbbk
kyyyyyykybbbbk
kbyyyyykbbbbnk
knbyyyykbbbnnk
.kbbyyykbbbnk.
.knbbbbkbbnnk.
..knnbbknnnk..
...kkkkkkkk...'''
THROAT = '''
...kkkkkkkk...
..kWWWWyyybk..
.kWWWyyyybbbk.
kyyyyyyybbbbbk
kkkyyyybbbbkkk
kbkkkyybbkkknk
kbb11yybb22bnk
kybkkyybbkkbnk
kyyybkkkkbbbnk
kybkkkkkkkkbnk
kbkwwwwwwwwkbk
kbkwwkkkkwwkbk
kbkwkkkkkkwkbk
.kbkwkkkkwkbk.
.kbbkkkkkkbbk.
..kkbbbnnnkk..'''
SPOUT = '''
...kkkkkkk....
..kWWWWWWWk...
.kbyyyyyyWWk..
kbbbyyyyyyyyk.
knbbbyyyyyyyyk
knbbbyykkyyyyk
knnbbbykkkkkyk
knnbbbbb11kyk.
knnnbbbykkyyyk
knnnbbbyyyyyyyk
.knnnbbbkkkkkkk
..knnbkwwwwwk..
..knnbkwwkkk...
..knnbbkwwwwk..
...knnbbkkkkkk.
...kknnbbbbbbyk
.....kknnnnnkk.'''
CLAW = 'WkWkW'
HOOK = '..kkkk.. .kyybnk. kyybbnnk kbkbknnk kWkWkWk. kW.Wk.Wk .k..k..k'      # a raised hand, the claws hang from it
RAKE = '.kkkk... kyybbkkk kbbnnWWk .knnkkk. kbbnnWWW kbnnkkk. .knnnWWk ..kkkkk.'   # a hand that tore forward
def wing(up, lv=2):                             # his left one from the front: a bone, three fingers, skin that hangs in bows; root at 0, 0
    if up: w, tips, end = (-11, -17), ((-29, -15), (-25, -3), (-14, 4)), (-1, 8)
    else: w, tips, end = (-13, -5), ((-27, 7), (-21, 17), (-11, 16)), (-1, 9)
    pts = [(0, 0), w]
    for a, b in zip(tips, (*tips[1:], end)): pts += [a, ((a[0] + b[0]) * .5 * .78 + w[0] * .22 * .6, (a[1] + b[1]) * .5 * .8 + w[1] * .2)]
    pts.append(end); skin = poly(*[(round(x), round(y)) for x, y in pts]); px = {q: 'n' for q in skin}
    for q in skin:
        if (q[0] + 2, q[1] + 3) not in skin or (q[0], q[1] + 3) not in skin: px[q] = 'b'
    for t in tips:
        for q in tube((*w, .4), (*t, .4)): px[q] = 'y'
    for q in tube((0, 0, 1.6), (*w, 1.4)): px[q] = 'y'
    for q in tube((0, -1, .6), (w[0], w[1] - 1, .8)): px[q] = 'W'
    if lv == 3:                                 # the glass of the pick: bands of light that run over the skin
        for q in skin:
            if px[q] in 'nb' and (q[0] + q[1]) % 13 in (0, 1, 2, 3): px[q] = 'Wyyb'[(q[0] + q[1]) % 13]
    if lv == 1: return ink({q: {'y': 'b', 'W': 'y'}.get(c, c) for q, c in px.items()})
    for q in poly((w[0] - 1, w[1] + 1), (w[0] + 3, w[1] - 1), (w[0] - 3, w[1] - 9)): px[q] = 'W'                         # the flint splinters of the pick
    for q in poly((w[0] - 6, w[1] + (1 if up else 4)), (w[0] - 2, w[1]), (w[0] - 11, w[1] - 5)): px[q] = 'W'
    return ink({q: c for q, c in px.items()})
def layers(way, pose, lv, wings='lr', head=None, gape=False, turned=0, arms='lr'):   # head: 'd' 'r' 'l' 'u' the way it looks, '' none; turned: px it stands out of the neck
    P, L = read(lv, 'right' if way == 'r' else 'down'); q = {k: {p: L[c][5 if lv == 3 else 0] if c in L and c not in '1234' else c for p, c in px.items()} for k, (z, px) in P.items()}; head = way if head is None else head; S = []
    add = lambda z, px, dx=0, dy=0: S.append((z, move(px, dx, dy)))
    def face(z, x, y):                          # x, y: the neck
        if head == '': return
        if turned: add(z - .2, ink({(i, j): ('W' if i < 0 else 'y') if (j * 2 - i) % 6 < 2 else 'k' if (j * 2 - i) % 6 == 2 else 'b' if i < 1 else 'n' for i in range(-4, 5) for j in range(-2 - turned, 4)}), x, y)
        y -= turned
        if head in 'lr': px = {**(art(SPOUT, -7, -13) if gape else move(q['head'], -7, 13 + 1) if way == 'r' else move(read(lv, 'right')[0]['head'][1], -7, 14)), **{}}; px = {**px, **move(read(lv, 'right')[0]['horn'][1], -7, 14)}
        else: px = art(NAPE if head == 'u' else THROAT if gape else '', -7, -12) if head == 'u' or gape else move(read(lv, 'down')[0]['head'][1], 0, 13); D = read(lv, 'down')[0]; px = {**px, **move(D['hornl'][1], 0, 13), **move(D['hornr'][1], 0, 13)}
        add(z, mir(px, False) if head == 'l' else px, x, y)
    if pose.startswith('fly'):
        up = pose == 'fly1'; dy = 1 if up else -1
        if way == 'r':
            if 'r' in wings: add(0, {p: {'W': 'y', 'y': 'b', 'b': 'n'}.get(c, c) for p, c in wing(up, lv).items()}, 8, -18 + dy)
            add(1, shade(tube((-13, -9, 3), (-21, -5, 2))), 0, dy); add(1.1, art(CLAW, -25, -4), 0, dy); add(1, shade(tube((5, -13, 2.6), (11, -7, 2))), 0, dy); add(1.1, art(CLAW, 9, -6), 0, dy)
            add(2, shade(ball(-3, -15, 12, 6.4)), 0, dy); add(3, shade(ball(-11, -12, 6, 5), 'y', 'n', 'n', 'W'), 0, dy); add(3.1, shade(tube((-9, -9, 2.6), (-16, -3, 2))), 0, dy); add(3.2, art(CLAW, -20, -2), 0, dy)
            add(5, shade(tube((3, -15, 3), (6, -8, 2.6), (13, -3, 2.2))), 0, dy); add(5.1, art(CLAW, 12, -2), 0, dy); face(7, 8, -14 + dy)
            if 'l' in wings: add(6, wing(up, lv), -3, -19 + dy)
        else:
            W1, W2 = wing(up, lv), mir(wing(up, lv)); z = 4 if way == 'u' else 0
            if 'l' in wings: add(z, W1, -5, -18 + dy)
            if 'r' in wings: add(z, W2, 5, -18 + dy)
            if way == 'u': face(1, 0, -17 + dy)
            add(2, shade(ball(0, -14, 10, 7)), 0, dy)
            for w in (-1, 1):
                if way == 'd': add(2.5, shade(tube((w * 4, -9, 3), (w * 5, -5, 2)), 'n', 'n', 'n', 'n'), 0, dy); add(2.6, art('WkWk', w * 5 - 2, -3), 0, dy)
                else: add(3, shade(tube((w * 7, -10, 4), (w * 11, -6, 3), (w * 8, -2, 2)), 'y' if w < 0 else 'b', 'n', 'n', 'W' if w < 0 else 'y'), 0, dy); add(3.1, art(CLAW, w * 8 - 2, -1), 0, dy)
            if way == 'd':
                for w in (-1, 1): add(5, shade(tube((w * 7, -15, 3.6), (w * 14, -10, 3.2), (w * 9, -3, 2.6)), 'b', 'n', 'n', 'y' if w < 0 else 'b'), 0, dy); add(5.1, art(HOOK, w * 9 - 4, -5), 0, dy)
                face(6, 0, -13 + dy)
            else: add(5, {(0, j): 'W' if j % 3 == 0 else 'b' for j in range(-20, -8)}, 0, dy)
        return S
    if way == 'r':
        d = dict(walk1=(0, 0, 0, 0), walk2=(0, 1, 2, -3), wind=(-2, -2, 0, 0), hit=(4, 2, 0, 0), sit=(0, 0, 0, 0))[pose]; bx, by, sx, sy = d
        add(0, q['fleg'], 0 if pose != 'walk2' else -3, 0); add(1, q['body'], bx // 2, by if by < 0 else 0); add(3, q['shin'], sx, sy); add(4, q['haunch'])
        if 'l' in wings: add(2, q['wing'], bx, by)
        elif wings != 'x': add(2, shade(ball(-13, -23, 2.6, 3)), bx, by)
        if pose == 'wind': add(8.5, shade(tube((-2, -19, 3.8), (-7, -29, 3.4), (3, -37, 2.8)), 'b', 'n', 'n')); add(8.6, art(HOOK, 1, -40))
        elif pose == 'hit': add(8.5, shade(tube((1, -16, 3.8), (11, -11, 3.6), (21, -5, 2.8)), 'b', 'n', 'n')); add(8.6, art(RAKE, 20, -8))
        elif 'l' in arms: add(5, q['arm'], 3 if pose == 'walk2' else 0, 0)
        face(7, 7 + bx, -14 + by)
        return S
    a, by = dict(walk1=(0, 0), walk2=(0, 1), wind=(0, -2), hit=(0, 3), sit=(0, 0))[pose]; up = way == 'u'; heel = lambda px: {p: ('n' if c == 'W' and p[1] > -3 else c) for p, c in px.items()} if up else px
    wz, wx = (4.5, 6) if up else (0, 0)
    if 'l' in wings: add(wz, q['wingl'], wx, by + (1 if up else 0))
    if 'r' in wings: add(wz, q['wingr'], -wx, by + (1 if up else 0))
    add(1, q['back'], 0, by)
    if up: add(3.4, shade(ball(0, -15, 12, 8), 'b', 'n', 'n')); face(5, 0, -20 + by); add(4.6, {(0, j): 'W' if j % 3 == 0 else 'b' for j in range(-19, -8)} | {(1, j): 'k' for j in range(-19, -8)} | {(-1, j): 'k' for j in range(-19, -8)})
    l1, l2 = (-2, 0) if pose == 'walk2' else (0, 0), (0, 0); add(3, heel(q['legl']), 0, l1[0]); add(3, heel(q['legr']), 0, 0)
    if pose in ('wind', 'hit'):
        add(2, heel(q['arml']))
        if pose == 'wind': add(1.5 if up else 6.5, shade(tube((8, -18, 3.6), (20, -25, 3.4), (15, -36, 2.8)), 'b', 'n', 'n')); add(1.6 if up else 6.6, art(HOOK, 10, -39))
        elif up: add(1.5, shade(tube((12, -18, 3.6), (18, -28, 3.4), (8, -37, 2.8)), 'b', 'n', 'n')); add(1.6, art('.k..k..k kWkkWkkW kWkWkWWk kybbnnnk .kybnnk. ..kkkk..', 3, -43))
        else: add(7.5, shade(tube((9, -17, 3.8), (13, -8, 3.6), (4, -1, 3)), 'b', 'n', 'n')); add(7.6, art(HOOK, 0, -2))
    else: add(2, heel(q['arml']), 0, 0); add(2, heel(q['armr']), 0, -2 if pose == 'walk2' else 0)
    if not up: face(6, 0, -13 + by)
    return S
def fig(*a, **k):
    px = {}
    for z, p in sorted(layers(*a, **k), key=lambda t: t[0]): px.update(p)
    q = Cell({p: ('W' if c in '1234' else c) for p, c in ink(px).items()}); q.eyes = [p for p, c in px.items() if c in '1234']; return q
def chalk(c, high=99, rim=True):                # stone from the ground up to so many px; the line it climbs is bright
    out_ = {}
    for (x, y), v in c.px.items():
        e = -y + (x * 7 + y * 3) % 5 - 2
        out_[x, y] = CHALK.get(v, v) if e < high else 'W' if rim and e < high + 2 and v != 'k' else v
    return Cell(out_, c.glow)
def husk(way, lv=2, crack=0, pose='walk1'):     # the crust he slipped out of: the same statue with nothing in it, open where he went
    c = chalk(held(way, pose, lv)); px = dict(c.px); r = random.Random(3)
    x, y, a, b = dict(d=(-.5, -12, 6, 9.5), r=(7, -14, 6.4, 10), u=(-.5, -12, 4.5, 9))[way]
    for p in list(px):
        d = ((p[0] - x) / a) ** 2 + ((p[1] - y) / b) ** 2 + .16 * math.sin(p[1] * 1.9) + .1 * math.sin(p[0] * 2.3)
        if d < .7: px[p] = 'k' if (p[0] - x) / a + (p[1] - y) / b > -.75 else 'n'
        elif d < 1.02: px[p] = 'b'
    for k in range(crack):
        q = [(-14, -20), (13, -17), (-9, -6)][k]
        for i in range(12): p = (q[0] + round(i * .7 * (1 if q[0] < 0 else -1)), q[1] + i // 2 + (i % 3 == 0)); px[p] = 'k' if p in px else px.get(p, 'k') if p in px else 'k'
    return Cell({p: v for p, v in px.items() if p in c.px})
def skull(lv=2):                                # the head alone, throat open
    D = read(lv, 'down')[0]; px = {**art(THROAT, -7, -12), **move(D['hornl'][1], 0, 13), **move(D['hornr'][1], 0, 13)}
    return Cell(ink({p: ('k' if c in '1234' else c) for p, c in px.items()}))
def pick(way, lv):                              # the stand is the picked picture itself
    im = Image.open(os.path.join(MINE, '..', '..', '..', 'picks', f"mob-gargoyle-{dict(d='down', r='right')[way]}-{lv}.png")).convert('RGBA').crop((0, 0, 64, 48)); p = im.load()
    return Cell({(x - 32, y - 47): stage.BACK[p[x, y][:3]] for x in range(64) for y in range(48) if p[x, y][3]})
_hold = {}
def held(way, pose, lv=2, wings='lr', head=None, gape=False, turned=0, arms='lr'):
    k = (way, pose, lv, wings, head, gape, turned, arms); 
    if k not in _hold:
        q = fig(way, pose, lv, wings, head, gape, turned, arms)
        if pose == 'walk1' and way != 'u' and (wings, head, gape, turned, arms) == ('lr', None, False, 0, 'lr'): e = q.eyes; q = pick(way, lv); q.eyes = e
        _hold[k] = q
    return _hold[k]
def load(lv=2):
    F = {f'{n}_{w}': held(w, n, lv) for w in 'dru' for n in ('walk1', 'walk2', 'wind', 'hit', 'fly1', 'fly2')}
    F['_count'] = (len(F), 6); return F
def page(out):                                  # his frames for the page: level 2 from three sides, then the other two ranks
    def sheet_(lv, cols, extra, name):
        s = Scene(cols * 72 + 8, 3 * 60 + 10); s.frame()
        for j, w in enumerate('dru'):
            for i, n in enumerate(('walk1', 'walk2', 'wind', 'hit', 'fly1', 'fly2')): s.put(held(w, n, lv), 38 + i * 72, 58 + j * 60)
            for i, q in enumerate(extra(w)): s.put(q, 38 + (6 + i) * 72, 58 + j * 60) if q else None
        s._close(); s.frames[0].save(f'{out}/{name}.png'); print(name, s.frames[0].size)
    sheet_(2, 9, lambda w: (chalk(held(w, 'walk1')), held(w, 'walk1', head=w, gape=w != 'u', turned=12), husk(w)), 'garg_sheet')
    for lv in (1, 3): sheet_(lv, 7, lambda w: (chalk(held(w, 'walk1', lv)),), f'garg_level{lv}')
if __name__ == '__main__':
    page('/home/can/Documents/rpg/agent/scratch/mobs/films')
