# drift.py: the Colony as a man of war: 1: a small float with a low torn sail, a dark window, the face looks out of it; no body, only arms and threads that never touch the grass;
# 2: a sail stands up, a bud with an eye of its own hangs on a thread; 3: a great sail, the float torn wide open, more eyes, three buds awake
import math
D = '/home/can/Documents/rpg/agent/workfiles/art/alien/parts'
BEATS = '''beat breath 0,0 0,0 0,-1 0,-1 0,-1 0,0 0,0 0,1
beat lag 0,1 0,0 0,0 0,0 0,-1 0,-1 0,0 0,1
beat sway 0,0 -1,0 -1,0 -1,0 0,0 1,0 1,0 0,0
beat yaws 1,0 0,0 0,0 -1,0 -1,0 0,0 0,0 1,0
light 1 WWWWWWnW
light 2 Wybbbyyb
light 3 bWybbbyy
light 4 bbWybbby
light 5 nbbWynnb
light 6 WWWnWWWW
light 7 WnWWWWWW'''
def part(name, px, tail):
    x0, y0, x1, y1 = min(x for x, _ in px), min(y for _, y in px), max(x for x, _ in px), max(y for _, y in px)
    return f'part {name} at {x0} {y0} {tail}\n' + '\n'.join(''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1))
def rows(x0, y0, text): return {(x0 + x, y0 + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c != '.'}
RX, RY = 13, 10
def bell(f, l):
    """the float: a leaning egg, ribbed from its crown; the window in it dark, its rim hangs in points over it"""
    cx, cy = (30, 22) if f == 'right' else (32, 22); shell, dark = {}, {}; wx, wy, wr, wh = {'right': (34.5, 26.5, 8.5, 7.5), 'down': (32, 26.5, 9.5, 7.5)}[f]
    if l == 3: wh += 1.6; wy -= .6; wr += .8
    for y in range(cy - RY, cy + RY + 1):
        for x in range(cx - RX - 3, cx + RX + 4):
            v = (y - cy) / RY; lean = (-v * 2.2 if f == 'right' else 0); w = RX * math.sqrt(max(0, 1 - v * v)) * (1 if v < 0 else 1 - .12 * v)
            u = (x + .01 - cx - lean) / max(w, .5)
            if abs(u) > 1: continue
            fringe = 1.3 * abs(math.sin((x - cx) * .62)); inn = ((x - wx) / wr) ** 2 + ((y - wy - fringe * .9) / wh) ** 2 < 1
            if inn: dark[x, y] = 'b' if ((x + 1 - wx) / wr) ** 2 + ((y - 1.2 - wy) / wh) ** 2 > .98 and x < wx else 'n'; continue
            rib = any(abs(u - r) * w < .5 for r in (-.72, -.34, .06, .46, .8)) and v > -.86
            shell[x, y] = 'b' if v > .62 or u < -.88 and v > 0 else 'y' if rib or v > .4 or u > .9 or u < -.8 else 'W'
    # torn: the rim is cut in from the window up
    for a, b in ((wx - 3, 6),) if l == 2 else ((wx - 7, 4), (wx - 2, 8), (wx + 4, 3)):      # uneven, one deep: a pair reads as ears
        for j in range(b):
            for i in range(-(b - j) // 3, (b - j) // 3 + 1):
                q = (round(a + i + j * .3), round(wy - wh + 2 - j))
                if q in shell: shell.pop(q); dark[q] = 'n'
    return shell, dark
EYE = {2: '''
W....
WWWW.
WW1WW
.WWW.''', 3: '''
WW....
WWWWW.
WW1WWW
.WWWW.'''}
def flip(px, about): return {(2 * about - x, y): c for (x, y), c in px.items()}
def eyes(f, l):
    y = 25 if l < 3 else 23; out = {}
    if f == 'right': out.update(rows(30, y, EYE[l])); o = {(x, y_): c for (x, y_), c in flip(rows(0, y, EYE[l]), 0).items()}; m = max(x for x, _ in o) - 0; out.update({(x + 42, y_): c for (x, y_), c in o.items() if x + 42 > 37 + (l == 3)})
    else: a = rows(25, y, EYE[l]); out.update(a); out.update({(64 - x, y_): c for (x, y_), c in a.items()})
    if l == 3: s = 1 if f == 'right' else 0; out.update({(q + s, 29 + i): '67'[j % 2] for j, q in enumerate((28, 31, 33, 36)) for i in range(1 + (j in (1, 2)))})
    return out
def arm(x0, y0, n, bend, w0, phase, tone='bn'):
    """an arm of the thing: thick where it comes out, curled at its end, frilled along its light side"""
    px = {}
    for i in range(n * 2):
        k = i / (n * 2); x = x0 + bend * k * k + 1.3 * math.sin(k * 5 + phase) * k; y = y0 + i / 2; w = w0 * (1 - k) ** .8 + .6
        for q in range(-4, 5):
            if abs(q) <= w: px[math.floor(x + q + .5), math.floor(y)] = tone[0] if q < -w * .1 else tone[1]
        if int(y) % 3 == 0 and w > 1.2: px[math.floor(x - w - .5), math.floor(y)] = 'y'
    return px
def thread(x, y, n, phase, bend=0):
    return {(x + round(1.3 * math.sin(i * .62 + phase) * min(1, i / 4) + bend * (i / n) ** 2), y + i): '2345'[i // 2 % 4] for i in range(n)}
def bud(x, y, big=0): return rows(x - 3, y, '''
..WWW..
.WWWWy.
WWyyyyb
WnnnnnW
.nW6nn.
..nnn..''' if big else '''
..WW..
.WWWy.
WynnyW
.nW7n.
..nn..''')
def sail(f, l):
    """ribs under a skin: from the crown back; its points stand over it"""
    px = {}; W_, H = {2: (17, 7), 3: (22, 12)}[l]; x0 = 29 if f == 'right' else 32; top = 12
    if f == 'down': W_, H = {2: (21, 4), 3: (27, 7)}[l]      # from the front broad and low, a comb over the whole float, never a stalk
    for i in range(-W_ // 2, W_ // 2 + 1):
        k = i / (W_ / 2); h = H * max(0, 1 - abs(k) ** 1.6) ** .6 * (1 - .15 * k); saw = (i + 40) % 4; h -= (0, 1.2, 1.8, .8)[saw]
        base = top + 2 + (k * k) * 3.4
        for j in range(math.ceil(h) + 3):
            y = round(base - j); x = x0 + i - round(j * (.35 if f == 'right' else 0)); px[x, y] = 'W' if j >= h + 1 or saw == 0 and j > h * .45 else 'y' if saw == 0 else 'b' if j > 1 or saw == 2 else 'n'
    return px
def small(f):
    """level 1, px by px: a float that lies on the air, its tail end drawn out and turned up, a low torn sail along it, the window high and wide round clear eyes"""
    x, t, w = ONE[f]; q = rows(x, 16, t); dark = {p: c for p, c in q.items() if c == 'n'}; shell = {p: c for p, c in q.items() if c != 'n'}
    e = rows(w, 23, EYE[2]); m = {(2 * w + 12 + (f == 'down') - a, b): c for (a, b), c in e.items()}
    return [part('bell', shell, 'move breath z 6'), part('face', dark, 'move breath z 5'), part('look', {**e, **m}, 'move breath z 7'), part('sail', rows(*((17, 9) if f == 'right' else (16, 9)), CREST), 'move breath z 4')]
ONE = dict(right=(12, '''
W..............WWWWWWWW...........
WW.........WWWWWWWWWWWWWW.........
.WWW....WWWWWyWWWWWWyWWWWWW.......
.yWWWWWWWWWWyWWWWWWWWWWWWWWWy.....
..yWWWWWWWWWWWWWWWWWWWyWWWWWWy....
..yyWWWWWWWyWWWWyynnnnnnyyWWWWy...
...yyyWWWWWyWWybnnnnnnnnnnnbyWWy..
...byyyWWWWyWybnnnnnnnnnnnnnnbyWy.
....byyWWWWWWybnnnnnnnnnnnnnnnbWy.
.....byyWWWWWynnnnnnnnnnnnnnnnnby.
.....bbyyWWyWynnnnnnnnnnnnnnnnnny.
......bbyyWyWybnnnnnnnnnnnnnnnnb..
.......bbyyWyWybnnnnnnnnnnnnnnb...
........bbyyyyyybnnnnnnnnnnnnb....
.........bbbyyyyybbnnnnnnnnbb.....
...........bbb.bbbb.bbbbb.bb......''', 29), down=(14, '''
.............WWWWWW..............
WW.....WWWWWWWWWWWWWWy..........
WWWWWWWWWyWWWWWWWWyWWWWy.......
yWWWWWWWWWWWWWWWWWWWWWWWWy.....
yyWWWWWWyWWWyynnnnnnyyWWWWWy....
.yyWWWWWyybnnnnnnnnnnnnbyWWWy...
..yyWWWWybnnnnnnnnnnnnnnnbyWWy..
..byWWWybnnnnnnnnnnnnnnnnnbyWy..
...yyWWynnnnnnnnnnnnnnnnnnnyWy..
...byWWynnnnnnnnnnnnnnnnnnnyyy..
...bbyWybnnnnnnnnnnnnnnnnnbyy...
....bbyWybnnnnnnnnnnnnnnnbyb....
.....bbyyybnnnnnnnnnnnnnbyb.....
.......bbyyybbnnnnnnnnbbbb......
.........bbb.bbbbb.bbbb.b.......''', 25))
CREST = '''
.......W............
......WWy...W.......
...W.WWbyW.WWy......
..WWyWbbyWWWbyW.W...
.WWbyWbbybbWbbyWWy..
WWbbybbbybbbybbbyWW.
WbbybbbybbbbybbbybWW
bbbybbbybbbbybbbybbb'''
def body(f, l):
    r = f == 'right'; shell, dark = bell(f, l) if l > 1 else (0, 0); P = small(f) if l == 1 else [part('bell', shell, 'move breath z 6'), part('face', dark, 'move breath z 5'), part('look', eyes(f, l), 'move breath z 7'), part('sail', sail(f, l), 'move breath z 4')]
    A = {1: [(27, 8, -3, 1.5, 0), (32, 12, -2, 2, 1), (37, 8, 2, 1.5, 3)], 2: [(28, 9, -3, 1.9, 0), (32, 12, -2, 2.4, 1), (37, 9, 1, 1.8, 3)], 3: [(26, 11, -5, 2, 0), (30, 14, -3, 2.6, 1), (35, 13, 0, 2.4, 2.4), (39, 9, 3, 1.8, 4)]}[l]
    if not r: A = [(x - (1 if x > 30 else 0), n, (1 if x > 32 else -1) * abs(b or 1), w, p) for x, n, b, w, p in A]
    P += [part(f'root{i}', arm(x, 30, n, b, w, p, 'bn' if i % 2 else 'nn'), f'move {("lag", "breath")[i % 2]} z {3 if i % 2 else 2}') for i, (x, n, b, w, p) in enumerate(A)]
    T = {1: [(21, 27, 12, 0, -3), (41, 29, 9, 2, 1)], 2: [(20, 28, 11, 0, -4), (42, 29, 11, 2, 1)], 3: [(19, 27, 8, 0, -4), (24, 30, 15, 1.6, -4), (43, 28, 9, 2, 3)]}[l]
    if not r: T = [(x if x < 32 else 64 - (22 if l == 1 else 20 if l == 2 else 19), *q) for x, *q in T]
    P += [part(f'thread{i}', thread(*t), f'move {("sway", "yaws")[i % 2]} z 1') for i, t in enumerate(T)]
    B = {1: [], 2: [(16, 38, 0)], 3: [(15, 34, 1), (20, 41, 0), (46, 36, 0)]}[l]
    if not r: B = [(x if x < 32 else 64 - x + 2, y, b) for x, y, b in B] if l < 3 else [(15, 34, 1), (20, 41, 0), (47, 36, 0)]
    P += [part(f'bud{i}', bud(*b), f'move {("sway", "yaws")[i % 2]} z 8') for i, b in enumerate(B)]
    return P
if __name__ == '__main__':
    for l in (1, 2, 3):
        for f in ('right', 'down'): open(f'{D}/drift{l}_{f}.txt', 'w').write(BEATS + '\n' + '\n'.join(body(f, l)) + '\n')
