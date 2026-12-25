# scale.py: the Shoal, a lean hunter whose metal is hundreds of small scales. python3 scale.py writes parts/scale1..3_right|down|up.txt
# canvas 64x48, his feet at y 46, middle x 32. heads, trunks, hands and feet are rows; limbs and tail are curves of flat tones
import math, sys
sys.dont_write_bytecode = True
D = '/home/can/Documents/rpg/agent/workfiles/art/alien/parts'
def rows(x0, y0, text): return {(x0 + x, y0 + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c not in '. '}
def part(name, px, tail):
    x0, y0, x1, y1 = min(x for x, _ in px), min(y for _, y in px), max(x for x, _ in px), max(y for _, y in px)
    return f'part {name} at {x0} {y0} {tail}\n' + '\n'.join(''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1))
def curve(pts):
    P = [pts[0], *pts, pts[-1]]; out = []
    for a, b, c, d in zip(P, P[1:], P[2:], P[3:]):
        m = max(2, round(math.dist(b[:2], c[:2]) * 4))
        for i in range(m): t = i / m; out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in range(3)))
    return out + [tuple(pts[-1])]
def limb(pts, tones, straight=False):
    """points (x, y, width); tones across from the lit upper left to the dark lower right"""
    way = curve(pts) if not straight else [tuple(a[j] + (b[j] - a[j]) * i / 40 for j in range(3)) for a, b in zip(pts, pts[1:]) for i in range(41)]; px = {}; best = {}
    for i, (x, y, w) in enumerate(way):
        a, b = way[max(0, i - 2)], way[min(len(way) - 1, i + 2)]; d = math.dist(a[:2], b[:2]) or 1; u, v = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        if v + u * .6 < 0: u, v = -u, -v
        r = w / 2
        for X in range(math.floor(x - r - 1), math.ceil(x + r + 2)):
            for Y in range(math.floor(y - r - 1), math.ceil(y + r + 2)):
                q = math.hypot(X - x, Y - y)
                if q <= r and q < best.get((X, Y), 9): best[X, Y] = q; o = ((X - x) * u + (Y - y) * v + r) / (2 * r) if r else 0; px[X, Y] = tones[max(0, min(len(tones) - 1, int(o * len(tones))))]
    return px
BEATS = '''beat breath 0,0 0,0 0,0 0,1 0,1 0,1 0,0 0,0
beat lag 0,0 0,0 0,0 0,0 0,1 0,1 0,1 0,0
beat sway 0,0 0,1 0,1 0,1 0,0 0,0 0,-1 0,-1
beat arms 0,0 0,0 0,0 0,1 0,1 0,1 0,1 0,0
light 1 yWWyyyyy
light 2 yyWWyyyy
light 3 yyyWWyyy
light 4 yyyyWWyy
light 5 yyyyyWWy
light A yyWWWyyg
light B gyyWWWyy
light C ygyyWWWy
light D yygyyWWW
light E WyygyyWW
light F WWyygyyW
light G WWWyygyy
light H yWWWyygy
light 6 sssssskk
light 7 ooooookk'''
HEAD = {'right': rows(30, 13, '''
nnn.............
.nnnnnnn........
..nnnnnnnng.....
...nnnnnnnggg...
....nnnnnnngggg.
....nnnbbnkkgggg
....nnbbbkssokk.
.....nbybbkkbbb.
.....nbbbbbbbbbb
.....nbkkkkWkWkb
......nbbbbbbkk.
.......nnbbbb...
'''), 'down': rows(26, 13, '''
.....n.....
....nnk....
...nnnnn...
..nnngnnn..
.nnnggnnnn.
gnnnggnnnng
ggnnngnnngg
gggngggnggg
bkgggggggkn
bsskgggkssn
bbkokgkokbn
.bbkkbkkbn.
.nbbbybbbn.
..bbkbkbn..
.nkWkWkWkn.
..nbbbbnn..
...nbbnn...
''')}
CLAW = dict(reach='.nn.\nnnnW\nnnn.\nnnkW\n.kW.', ahead='nn.\nnkW\nnk.\nW.W', low='nnn.\nnnnn\nnnkW\nWkn.\n..W.', left='.nnk\nnnnn\nW.nW\n..W.', right='nnk.\nnnnn\nWn.W\n.W..')
def blade(root, turn, long, wide, light='1', curl=.5, dark=False):
    '''one scale of the mane: rooted, broad below its middle, its point laid back; lit along its upper edge'''
    px = {}; x, y = root; a = math.radians(turn); n = round(long * 4)
    for i in range(n + 1):
        k = i / n; w = wide * min(1, .55 + k * 1.6) * (1 - k ** 1.7) + .3; q = a + curl * k; u, v = math.cos(q), -math.sin(q); nx, ny = v, -u
        if ny > 0: nx, ny = -nx, -ny
        for j in range(-6, 7):
            o = j / 12 * w; X, Y = math.floor(x + nx * o + .5), math.floor(y + ny * o + .5)
            px[X, Y] = (light if k > .84 else 'g' if o > -.1 and k > .3 else 'n') if dark else light if k > .6 and o > -.1 and (k > .8 or o > .4) else px.get((X, Y), 'n' if k < .18 else 'g')
        x += u / 4; y += v / 4
    return px
def sleeve(a, b, w, n, side, light='123', out=1.8):
    '''scales down a forearm: a flat plane, a lit edge, the points of n plates off its outer side'''
    d = math.dist(a, b); u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; nx, ny = v * side, -u * side; px = {}
    for X in range(12, 54):
        for Y in range(10, 47):
            t = (X - a[0]) * u + (Y - a[1]) * v; o = (X - a[0]) * nx + (Y - a[1]) * ny
            if not -.5 <= t <= d: continue
            f = t / d * n; j = max(0, min(n - 1, int(f))); f -= j
            if -w / 2 <= o <= w / 2 + out * max(0, 1 - f * 1.5): px[X, Y] = light[j] if o < 1 - w / 2 and .2 < f < .7 else 'n' if f > .75 and o < w / 2 - .8 else 'g'
    return px

def ink(px):
    out = dict(px)
    for (x, y), c in px.items():
        if c != 'k':
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): out.setdefault(q, 'k')
    return out
def j(*pts): return limb(pts, 'nnk', True)
def d(*pts): return limb(pts, 'nk', True)
def at(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
def foot(x, y, wide=5): return {**{(x + i, y): 'n' for i in range(wide)}, **{(x + i, y - 1): 'n' for i in range(wide - 2)}}
def mane(roots, wide, lights='12345'):
    out = []
    for (x, y, turn, long), li in zip(roots, lights): out.append(ink(blade((x, y), turn, long, wide, li)))
    return out
def right(l):
    P = []
    if l == 1:
        P += [('tail', limb([(28, 32, 3.4), (22.5, 34, 2.8), (17, 32, 2.2), (12.5, 32.5, 1.6), (8.5, 36, 1)], 'nk'), 'move sway z 0')]
        P += [('farm', {**d((35, 27, 2.4), (39.5, 34, 2), (45, 35, 1.8)), **rows(45, 34, CLAW['ahead'])}, 'move arms z 0')]
        P += [('far', {**d((30, 33, 4), (37.5, 36, 3), (35.5, 41, 2), (38.5, 45, 2)), **foot(37, 45)}, 'z 1')]
        P += [('legs', {**j((29, 33, 4.6), (30.5, 37.5, 3.4), (24.6, 41, 2.2), (26, 44.4, 2)), **foot(25, 45)}, 'z 2')]
        P += [(f'mane{i}', px, 'move breath z 3') for i, px in enumerate(mane([(35, 21, 160, 2.6), (31.5, 24, 150, 3), (30.2, 27, 165, 3), (28.6, 30, 175, 2.6)], 2.2))]
        P += [('body', limb([(29, 32.5, 4), (30.5, 29, 4.4), (33, 25.5, 6), (36, 22.5, 3.4), (37, 20, 3)], 'nnk'), 'move breath z 4')]
        P += [('head', HEAD['right'], 'move lag z 5')]
        P += [('arm', ink({**j((33.5, 26, 3.2), (35, 32, 2.4), (43, 30, 2.2)), **rows(43, 28, CLAW['reach']), **sleeve((36.4, 31.6), (43, 30), 2.8, 2, -1, out=1.8)}), 'move arms z 6')]
    if l == 2:
        P += [('tail', limb([(27, 33, 3.4), (21, 34, 2.8), (15, 30, 2.2), (11.5, 25, 2), (13, 21, 1.6)], 'nk'), 'move sway z 0')]
        P += [('farm', {**d((37, 28, 2.4), (42, 32.5, 2), (47, 31, 1.8)), **rows(46, 30, CLAW['ahead'])}, 'move arms z 0')]
        P += [('far', {**d((29, 34, 4), (38, 36.5, 3), (35.5, 41, 2), (39, 45, 2)), **foot(38, 45)}, 'z 1')]
        P += [('legs', {**j((28, 33.5, 4.4), (30, 38, 3.2), (22.6, 41, 2.2), (23.5, 45, 2)), **foot(22, 45)}, 'z 2')]
        P += [(f'mane{i}', px, f'move wave{i} z 3') for i, px in enumerate(mane([(35, 23.5, 143, 7), (33, 25, 150, 9.5), (31, 27.5, 158, 10), (29.5, 30, 168, 8.5), (27, 32.5, 176, 6)], 2.8))]
        P += [('body', limb([(27.5, 33.5, 4), (30, 30.5, 4.4), (33.5, 27.5, 6), (37, 25, 3.4), (38.5, 22.5, 3)], 'nnk'), 'move breath z 4')]
        P += [('head', at(HEAD['right'], 2, 2), 'move lag z 5')]
        P += [('arm', ink({**j((33.5, 28.5, 3.2), (35, 35, 2.4), (43, 37.5, 2.2)), **rows(43, 36, CLAW['reach']), **sleeve((36, 35.3), (43, 37.3), 3, 2, -1, out=2)}), 'move arms z 6')]
    if l == 3:
        P += [('tail', limb([(29, 32, 3.4), (24.5, 37, 2.8), (19, 41.5, 2.2), (12.5, 43, 1.8), (7, 40.5, 1.4)], 'nk'), 'move sway z 0')]
        P += [('farm', {**d((35, 24, 2.4), (40.5, 28.5, 2), (45, 25, 1.8)), **rows(44, 22, 'W.W.\nnn.W\nnnkk\n.nk.')}, 'move arms z 0')]
        P += [('far', {**d((31, 33, 4), (37, 36.5, 3), (35.5, 41, 2), (38.5, 45, 2)), **foot(37, 45)}, 'z 1')]
        P += [('legs', {**j((30, 33, 4.6), (31, 37.5, 3.4), (25.6, 41, 2.2), (26.5, 45, 2)), **foot(25, 45)}, 'z 2')]
        P += [('body', limb([(30, 32.5, 4), (30.5, 28.5, 4.4), (32, 24, 6.4), (34.5, 20.5, 3.4), (36, 17.5, 3)], 'nkk'), 'move breath z 4')]
        P += [('head', at(HEAD['right'], -1, -3), 'move lag z 5')]
        P += [('arm', ink({**j((31, 24.5, 3.2), (25.5, 27, 2.4), (20, 29.5, 2.2)), **rows(16, 28, '.nnn\nWnnn\n.nnk\nWn.W\n.W..')}), 'move arms z 6')]
        P += shoal('right')
    return P
DART = dict(e='ggL|.n.', ne='..L|gg.|ng.', n='.L|gg|.n', nw='L..|.gg|.gn', w='Lgg|.n.', sw='.gn|.gg|L..', s='.n|gg|.L', se='ng.|gg.|..L')
WIND = ('e', 'ne', 'n', 'nw', 'w', 'sw', 's', 'se')
def dart(x, y, u, v, light, cold=False):
    """one scale of the school, 2 or 3 px, its lit point along its way (u, v)"""
    R = DART[WIND[round(math.atan2(-v, u) / math.tau * 8) % 8]].split('|'); m = len(R) // 2 if len(R) > 2 else 0; R[m] = R[m].replace('gg', 'gy' if R[0][0] != 'L' else 'yg') if cold else R[m]; h, w = len(R), len(R[0])
    return {(round(x) + X - w // 2, round(y) + Y - h // 2): light if c == 'L' else c for Y, r in enumerate(R) for X, c in enumerate(r) if c != '.'}
def near(x, y, u, v, light, s=1):
    """a scale of the school that passes between us and his back: nearer, so larger, and inked"""
    px = {}; x, y = round(x), round(y)
    for X in range(-4, 5):
        for Y in range(-4, 5):
            a, b = X * u + Y * v, Y * u - X * v; b = -b if u < 0 else b
            if abs(a) <= 2.7 * s and abs(b) <= 1.7 * s * (1 - (abs(a) / 3.1 / s) ** 2): px[x + X, y + Y] = light if a > 1.2 * s and b < .4 else 'n' if b > .7 or a < -1.7 * s else 'g'
    return ink(px)
def swimmer(f, x, y, u, v, z, q, light): return near(x, y, u, v, light, 1 if abs(x - 32) < 9 else .75) if f == 'up' and z and 19 < x < 45 and y < 35 else dart(x, y, u, v, light, q < .62 and f != 'up')
# the school's way at level 3: it leaves him at the hip, bows out behind him, passes behind his back at shoulder height and comes past before him at one side. (x, y, before him)
WAY = dict(right=[(29, 33, 0), (21, 35, 0), (12, 33, 0), (8.5, 26, 0), (14, 21.5, 0), (24, 22.5, 0), (33, 26.5, 0), (43, 29, 0), (50.5, 30.5, 1), (52.5, 35, 1), (47, 39, 1), (40, 38, 1)],
    down=[(31, 32, 0), (22, 35.5, 0), (13, 35, 0), (8.5, 28.5, 0), (13, 22.5, 0), (24, 21.5, 0), (38, 21.5, 0), (48, 22.5, 1), (54.5, 27, 1), (55, 33.5, 1), (50, 38, 1), (43, 38, 1)])
WAY['up'] = [(35, 33, 1), (42, 33, 1), (50, 29.5, 1), (52, 23.5, 1), (46.5, 19.5, 1), (39, 21, 1), (32.5, 25.5, 1), (26, 32, 1), (19.5, 37, 1), (12, 38, 1), (7.5, 32.5, 0), (9, 26, 0), (14, 23, 0)]      # seen from behind the same ring passes before his back
LANES = dict(right=((-2.7, 13), (0, 20), (2.7, 14)), down=((-2.7, 13), (0, 20), (2.7, 14)), up=((-3, 10), (0, 18), (3, 12)))
def school(f, beat, way=None, lanes=None):
    """its scales at a beat 0..8: [(lane, k, x, y, u, v, before, share of the way)], each on its way to the next one's place"""
    W = curve(way or WAY[f]); N = len(W) - 1; out = []
    for r, (o, m) in enumerate(lanes or LANES[f]):
        lo = .0 if r == 1 else (.4, 0, .25)[r] if f != 'up' else (.52, 0, .06)[r]
        for k in range(m):
            q = (k + beat / 8) / m; q = min(1, lo + (1 - lo) * (1 - (1 - min(1, q)) ** 1.7)); i = min(N - 2, max(2, round(q * N))); x, y, z = W[round(q * N)]; a, b = W[i - 2], W[i + 2]; d = math.dist(a[:2], b[:2]) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d
            g = min(1, q * 4) * o * (.55 + .5 * math.sin(q * 3)) + .5 * math.sin(q * 9); g *= 1 - .8 * max(0, q - .5) / .5 if f == 'up' and lanes else 1; out.append((r, k, x - v * g, y + u * g, u, v, z > .5, q))
    return out
def shoal(f):
    global SWIM; SWIM = ''; out = []; go = [school(f, b) for b in range(8)]
    for n, (r, k, x, y, u, v, z, q) in enumerate(go[0]):
        SWIM += f'\nbeat swim{n} ' + ' '.join(f'{round(g[n][2]) - round(x)},{round(g[n][3]) - round(y)}' for g in go); out.append((f'loose{n}', swimmer(f, x, y, u, v, z, q, 'ABCDEFGH'[int(q * 20 + r * .7) % 8]), f'move swim{n} z {(5 if f == "up" else 9) if z else -1}'))
    return out
SWIM = ''
WAVE = ''.join(f'\nbeat wave{i} ' + ' '.join('%d,%d' % ((0, 0), (0, 0), (1, 1), (3, 2), (3, 2), (2, 1), (0, 0), (0, 0))[(b - i) % 8] for b in range(8)) for i in range(5)); WAVE += WAVE.replace('wave', 'wavr').replace(' 1,1', ' -1,1').replace(' 3,2', ' -3,2').replace(' 2,1', ' -2,1')
WAVU = ''.join(f'\nbeat {n}{i} ' + ' '.join('%d,%d' % (x * g, y) for x, y in (((0, 0), (0, 0), (1, 0), (1, 1), (2, 1), (1, 1), (1, 0), (0, 0))[(b - i) % 8] for b in range(8))) for n, g in (('wavu', 1), ('wavv', -1)) for i in range(4))      # from behind: never a px over one a beat
def back(roots, wide, lights):
    """the mane seen from before: it stands up behind his head, a fan of blades on both sides"""
    return [ink(blade((x, y), t, n, wide, c, .3 if t > 90 else -.3, True)) for (x, y, t, n), c in zip(roots, lights)]
def down(l):
    P = []
    if l == 1:
        P += [('tail', limb([(32, 33, 3), (38, 39, 2.6), (45, 41, 2), (50, 37, 1.2)], 'nk'), 'move sway z 0')]
        P += [('legs', {**d((34, 35, 4), (36.5, 38, 3), (35, 41.5, 2), (36.5, 44.4, 2)), **foot(35, 45), **j((29, 35, 4), (26.5, 39, 3), (28, 42.5, 2), (26.5, 44.4, 2)), **foot(24, 45)}, 'z 2')]
        P += [('body', limb([(32, 34.5, 5.4), (32, 31, 4.6), (32, 28, 7.6), (32, 25.5, 9.4)], 'nnk'), 'move breath z 4')]
        P += [('head', HEAD['down'], 'move lag z 6')]
        P += [('armL', ink({**j((26, 26, 3.2), (22, 31.5, 2.4), (21.5, 38, 2)), **rows(19, 37, CLAW['left']), **sleeve((22, 31), (21.5, 37), 2.4, 2, 1, out=2)}), 'move arms z 5')]
        P += [('armR', ink({**d((38, 26, 3.2), (42, 31, 2.4), (43, 36, 2)), **rows(42, 35, CLAW['right']), **sleeve((42, 30.5), (43, 35), 2.4, 2, -1, '234', out=2)}), 'move arms z 5')]
    if l == 2:
        P += [('tail', limb([(32, 34, 3), (40, 38, 2.6), (47, 38, 2), (51, 33, 1.8), (50, 28, 1.6)], 'nk'), 'move sway z 0')]
        P += [('legs', {**d((34, 35.5, 4), (38.5, 38, 3), (37, 41.5, 2), (39, 44.4, 2)), **foot(38, 45), **j((29, 35.5, 4), (24.5, 39, 3), (26, 42.5, 2), (24, 44.4, 2)), **foot(21, 45)}, 'z 2')]
        P += [(f'mane{i}', px, f'move {"wave" if i % 2 == 0 else "wavr"}{i // 2} z 1') for i, px in enumerate(back([(29, 25, 131, 9), (35.5, 25, 46, 10), (28, 27, 147, 9.5), (36.5, 27, 31, 7.5), (27, 29, 166, 6), (37.5, 29, 12, 6.5)], 2.3, '223344'))]
        P += [('body', limb([(32, 35, 5.4), (32, 32, 4.6), (32, 30, 7.6), (32, 28, 9.4)], 'nnk'), 'move breath z 4')]
        P += [('head', at(HEAD['down'], 0, 2), 'move lag z 6')]
        P += [('armL', ink({**j((26, 28.5, 3.2), (20.5, 33.5, 2.4), (21.5, 39.5, 2)), **rows(19, 38, CLAW['left']), **sleeve((20.5, 33), (21.5, 38.5), 2.6, 2, 1, out=2.4)}), 'move arms z 5')]
        P += [('armR', ink({**d((38, 28.5, 3.2), (43.5, 33, 2.4), (43, 38, 2)), **rows(42, 37, CLAW['right']), **sleeve((43.5, 32.5), (43, 37), 2.6, 2, -1, '234', out=2.4)}), 'move arms z 5')]
    if l == 3:
        P += [('tail', limb([(32, 33, 3), (28, 38, 2.6), (21, 41, 2), (15, 38, 1.4)], 'nk'), 'move sway z 0')]
        P += [('legs', {**d((34, 34.5, 4), (36, 38, 3), (34.5, 41.5, 2), (36, 44.4, 2)), **foot(34, 45), **j((29.5, 34.5, 4), (27.5, 38.5, 3), (29, 42.5, 2), (27.5, 44.4, 2)), **foot(25, 45)}, 'z 2')]
        P += [('body', limb([(32, 34, 5.2), (32, 30, 4.6), (32, 25, 7.8), (32, 21.5, 8.8)], 'nkk'), 'move breath z 4')]
        P += [('head', at(HEAD['down'], 0, -3), 'move lag z 6')]
        P += [('armL', ink({**j((27, 22.5, 3), (21.5, 27, 2.4), (16.5, 30, 2.2)), **rows(13, 29, '.nnn\nWnnn\n.nnk\nWn.W\n.W..')}), 'move arms z 5')]
        P += [('armR', ink({**d((37, 22.5, 3), (42, 27.5, 2.4), (46, 31.5, 2.2)), **rows(45, 30, 'nnn.\nnnnW\nknn.\nW.nW\n..W.')}), 'move arms z 5')]
        P += shoal('down')
    return P
# ---- from behind: his own frame, not a mirror: his right hand is on the right. the spine is the thing; the tail comes toward us and swings to one side
NAPE = {l: rows(27, y, """
.....n.....
....nnk....
...nnnnk...
..nnnnnnk..
.nnnnnnnkk.
nnnnnnnnkkk
gnnnnnnnkkg
ggnnnnnkkgg
ggknnnnkkgg
.gknnnkkkg.
..kknnkkk..
....nkk....
""") for l, y in ((1, 13), (2, 15), (3, 10))}
TRUNK = {1: rows(24, 22, """
......nnnnn......
....nnnnnnnnk....
..nnnnnnnnnnnkk..
.nnnnnnnnnnnnkkk.
.nnnnnnnnnnnnkkk.
.nnnnnnnnnnnkkk..
..knnnnnnnnkkkk..
...kknnnnnnkkk...
.....nnnnnkk.....
.....nnnnnkk.....
.....nnnnnkk.....
....nnnnnnnkk....
...nnnnnnnnnkk...
...nnnnnnnnnkk...
....nnn...nkk....
""")}
TRUNK[2] = at(TRUNK[1], 0, 1); TRUNK[3] = rows(24, 18, """
......nnnnn......
...nnnnnknnnnn...
.nnnnnnnknnnnnnn.
.nnnnnnnknnnnnnk.
.nnnnnnnknnnnnnk.
..nnnnnnknnnnnk..
..knnnnnknnnnkk..
...knnnnknnnkk...
....knnnknnkk....
.....nnnknnk.....
.....nnnknnk.....
.....nnnknnk.....
.....nnnknnk.....
....nnnnknnnk....
...nnnnnknnnkk...
...nnnnnknnnkk...
....nnn...nnk....
""")
SCALE = {7: '..1gg..|.11ggg.|111gggn|.1gggn.|..ggn..|...n...', 3: '1gg|ggn|.n.', 5: '.1gg.|1gggn|.ggg.|..n..', 2: '1g|gn'}
def plate(x, y, w, light):
    """one scale of the spine seen flat from behind, its point down"""
    R = SCALE[w].split('|'); return {(x + X - w // 2, y + Y): light if c == '1' else c for Y, r in enumerate(R) for X, c in enumerate(r) if c != '.'}
SPINE = {1: ((21, 3), (24, 5), (28, 5), (32, 3), (35, 3)), 2: ((24, 5), (28, 5), (32, 3), (35, 3)), 3: ()}
def spine(l, more=0, lights='12345'):
    px = {}
    for (Y, w), li in zip(SPINE[l][::-1], lights[len(SPINE[l]) - 1::-1]): px.update(plate(32, Y - more // 2, w + more, li))
    return ink(px)
TAILUP = {1: [(32, 34, 3.6), (31.5, 38, 3), (26, 41.8, 2.4), (19.5, 41.5, 1.8), (14.5, 37, 1.2)], 2: [(32, 35, 3.6), (31, 40, 3), (24, 43.2, 2.4), (15.5, 41, 2), (13, 34.5, 1.8), (14.5, 28.5, 1.2)], 3: [(32.5, 33, 4), (37.5, 35, 3.2), (43.5, 39.5, 2.6), (49.5, 39.5, 2), (53.5, 34.5, 1.4)]}
def tailup(pts, on, lights='45'):
    """the tail toward us; at its root the row of the spine runs out, two scales, a small one"""
    px = ink(limb(pts, 'nk'))
    if on:
        way = curve(pts); s = {}
        for d, w, li in zip((5.5, 8.5), (3, 2), lights): x, y, _ = way[next((i for i, q in enumerate(way) if math.dist(q[:2], way[0][:2]) > d), -1)]; s.update(plate(round(x), round(y) - 1, w, li))
        px.update(s)
    return px
LEGUP = {1: (((29, 35, 4.6), (26.5, 38.5, 3.2), (28, 42, 2), (26.5, 44, 2)), ((35, 35, 4.6), (37.5, 38.5, 3.2), (36, 42, 2), (37.5, 44, 2))),
    2: (((29, 35.5, 4.6), (24.5, 38.5, 3.2), (26, 42, 2), (24.5, 44, 2)), ((35, 35.5, 4.6), (39.5, 38.5, 3.2), (38, 42, 2), (39.5, 44, 2))),
    3: (((29.5, 34.5, 4.4), (27.5, 38, 3.2), (29, 42, 2), (27.5, 44, 2)), ((34.5, 34.5, 4.4), (36.5, 38, 3.2), (35, 42, 2), (36.5, 44, 2)))}      # hip, knee, heel, toes; left, right
def toes(x, y): return {**{(x + i, y): 'n' for i in range(5)}, **{(x + i, y - 1): 'n' for i in range(1, 4)}}
RUFF = [(35.5, 28.5, -20, 7), (28.5, 28.5, 202, 8.5), (36, 26.5, 14, 11), (28, 26.5, 163, 10), (35, 25, 44, 11), (29, 25, 134, 12)]
def ruff(roots, wide, lights): return [ink(blade((x, y), t, n, wide, c, .3 if 90 < t < 270 else -.3)) for (x, y, t, n), c in zip(roots, lights)]
def up(l):
    P = [('tail', tailup(TAILUP[l], l < 3), 'move sway z 5')]
    L, R = LEGUP[l]
    P += [('legs', {**j(*L), **toes(round(L[3][0]) - 2, 45), **(j if l == 3 else d)(*R), **toes(round(R[3][0]) - 2, 45)}, 'z 2')]
    if l < 3:
        if l == 1: A, B = ((26, 26, 3.2), (22, 31, 2.4), (21, 36, 2)), ((38, 26, 3.2), (42, 31.5, 2.4), (42.5, 38, 2))
        else: A, B = ((26, 28.5, 3.2), (20.5, 33, 2.4), (21, 38, 2)), ((38, 28.5, 3.2), (43.5, 33.5, 2.4), (42.5, 39.5, 2))
        w, o = (2.4, 2) if l == 1 else (2.6, 2.4)
        P += [('armR', ink({**j(*A), **rows(19, round(A[2][1]) - 1, CLAW['left']), **sleeve((A[1][0], A[1][1] - .5), (A[2][0], A[2][1] - 1), w, 2, 1, out=o)}), 'move arms z 1'), ('armL', ink({**d(*B), **rows(41, round(B[2][1]) - 1, CLAW['right']), **sleeve((B[1][0], B[1][1] - .5), (B[2][0], B[2][1] - 1), w, 2, -1, '234', out=o)}), 'move arms z 1')]
        P += [('body', ink(TRUNK[l]), 'move breath z 3')]
    if l == 2:
        P += [(f'mane{i}', px, f'move {"wavu" if i % 2 else "wavv"}{i // 2} z 4') for i, px in enumerate(ruff(RUFF, 2.9, '443322'))]
    if l == 3:
        P += [('armR', ink({**j((27, 22.5, 3), (22, 27.5, 2.4), (18, 31.5, 2.2)), **rows(14, 30, '.nnn\nWnnn\n.nnk\nWn.W\n.W..')}), 'move arms z 1'), ('armL', ink({**d((37, 22.5, 3), (42.5, 27, 2.4), (47.5, 30, 2.2)), **rows(47, 29, 'nnn.\nnnnW\nknn.\nW.nW\n..W.')}), 'move arms z 1')]
        P += [('body', ink(TRUNK[3]), 'move breath z 3')]
    P += [('head', ink(NAPE[l]), 'move lag z 6')]
    if l < 3: P += [('spine', spine(l), 'move breath z 7')]
    if l == 3: P += shoal('up')
    return P
def write(name, parts, path=D): open(f'{path}/{name}.txt', 'w').write(BEATS + (SWIM if any('swim' in p[2] for p in parts) else '') + (WAVE if any('wave' in p[2] for p in parts) else '') + (WAVU if any('wavu' in p[2] for p in parts) else '') + '\n' + '\n'.join(part(*p) for p in parts) + '\n')
if __name__ == '__main__':
    for l in (1, 2, 3):
        for f in ('right', 'down', 'up'): write(f'scale{l}_{f}', dict(right=right, down=down, up=up)[f](l))
