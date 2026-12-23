# figure.py: the beekeeper part by part -> cells.txt (run it after a change, never edit cells.txt); swarm() is the bees
from kit import *
HIVE = '''
......ou.......
....ossoou.....
...ssooooouu...
..wuuuuuuuuuw..
..osssoooouuu..
.wuuuuuuuuuuuw.
.ossssooooouuu.
.wuuuukkkuuuuw.
.osssokkkoouuu.
wuuuuukkkuuuuuw
ossssoooooouuuu
.wwwwwwwwwwwww.'''
HIVESIDE = '''
......ou.......
....ossoou.....
...ssooooouu...
..wuuuuuuuuuw..
..osssoooouuu..
.wuuuuuuuuuuuw.
.ossssooooouuu.
.wuuuuuuuuukkk.
.ossssoooookkk.
wuuuuuuuuuukkkw
ossssoooooouuuu
.wwwwwwwwwwwww.'''
LYING = '''
...uuo.....
.uouuosw...
uuouuosukk.
uuouuosukkw
ouuouosukkw
uuouuoouukw
.uouuoouw..
...uuow....'''
CAGE = '''
...uou...
..ukkku..
.ukkokku.
oWkoookWo
uWWsssWWu
okWwwwWko
ukkssskku
okkwwwkko
ukkssskku
okkkwkkko
.uououou.''', '''
...uou...
..ukkku..
.ukkokku.
okkoookko
uykssskyu
oyywwwyyo
uykssskyu
okkwwwkko
ukkssskku
okkkwkkko
.uououou.'''
BALD = '''
...eeee...
..eeeeeeo.
.eeeeeeeoo
.eeeeeeeoo
.oeeeeeeoo
.oueeeoouo
.ooeeeeoo.
..ooeeoo..
...oooo...'''
SMOCK, SKIN, LEG = ('p', 'p', 'n'), ('e', 'o', 'u'), ('u', 'w', 'w')
def hive(f, x, y, side=True): return f.grid(x - 7, y, HIVESIDE if side else HIVE)
def crook(f, x, y, h):
    f.limb('u', (x, y), (x, y - h), w=1); y -= h
    return f.limb('u', (x, y), (x + 1, y - 3), (x + 4, y - 4), (x + 6, y - 2), (x + 5, y), w=1)
def cage(f, x, y, t=0): return f.grid(x - 4, y - 5, CAGE[t % 2])    # the queen in wicker, her wings beat; x, y her middle
def ribbon(x0, y0, x1, y1, t=0, wave=2):        # from x0, y0; its waves run toward the far end
    n = max(abs(x1 - x0), abs(y1 - y0), 1); px = {}; flat = abs(x1 - x0) >= abs(y1 - y0); last = None
    for i in range(int(n) + 1):
        d = round(math.sin(i * .75 - t * 1.3) * wave * min(1, i / 4)); p = [round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)]; p[flat] += d
        px[tuple(p)] = 'r'
        if last and max(abs(last[0] - p[0]), abs(last[1] - p[1])) > 1:
            q = (p[0], last[1]) if flat else (last[0], p[1]); px[q] = 'r'
        last = p
    return px
def swarm(spine, radii, t=0, ragged=1.6, wings=3, holes=0, more=(), tight=False):   # {px}: one shaggy brown mass along a spine, head first, a few bees on it; t: the crawl
    m = set(); hx, hy = round(spine[0][0]), round(spine[0][1])
    for line, wide in ((spine, radii), *more):
        pts = [(*line[-1], wide[-1])]
        for (a, r0), (b, r1) in zip(zip(line, wide), list(zip(line, wide))[1:]):
            n = max(1, round(math.dist(a, b))); pts += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, r0 + (r1 - r0) * i / n) for i in range(n)]
        for x, y, r in pts:
            for i in range(math.floor(x - r) - 3, math.ceil(x + r) + 4):
                for j in range(math.floor(y - r) - 3, math.ceil(y + r) + 4):
                    if math.hypot(i - x, (j - y) * 1.1) <= r + (noise((i - hx) // 2, (j - hy) // 2, t // 3) - .55) * ragged: m.add((i, j))
    for h in range(holes):          # air between them, drifting to the tail
        k = (.3 + (h / holes + t * .035) % 1 * .6) * (len(spine) - 1); i = min(int(k), len(spine) - 2); a, b = spine[i], spine[i + 1]
        x = a[0] + (b[0] - a[0]) * (k - i) + 3 * math.sin(h * 2.4 + 1); y = a[1] + (b[1] - a[1]) * (k - i) + 3 * math.cos(h * 2.4 + 1)
        m -= {(i, j) for i, j in m if math.hypot((i - x) * .8, j - y) < 2.5}
    for _ in range(2): m = {p for p in m if sum((p[0] + a, p[1] + b) in m for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}
    rim = sorted(p for p in m if p[0] % 2 == 0 and any(q not in m for q in ((p[0] - 1, p[1]), (p[0] + 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)))); cx = sum(p[0] for p in m) / max(1, len(m)); cy = sum(p[1] for p in m) / max(1, len(m))
    for i, (x, y) in enumerate(rim):         # whole bees stand out of the rim
        if noise(x - hx, y - hy, t // 3 + 9) < .2: d = -1 if x < cx else 1; v = -1 if y < cy else 1; m |= {(x + d, y), (x + 2 * d, y), (x + d, y + v), (x + 2 * d, y + v), (x, y + v)}
    out = {(x, y): 'u' if (x + 1, y + 2) in m and (x + 2, y + 4) in m else 'w' for x, y in m}; full = set()
    key = lambda p: (noise(p[0] - hx, p[1] - hy, (p[0] - hx + 90) // 7 % 3 + t // 4), p)
    for x, y in sorted(m, key=key):
        wide = noise(x - hx, y - hy, 5) < .6; W, H = (3, 2) if wide else (2, 3); g = 0 if tight else -1
        if any((x + i, y + j) in full for i in range(g, W + 1) for j in range(0, H + 1)) or not all((x + i, y + j) in m for i in range(W) for j in range(H)): continue
        full.update((x + i, y + j) for i in range(g, W + 1) for j in range(0, H + 1)); top = out[x, y] == 'u'
        for i in range(W):
            for j in range(H): out[x + i, y + j] = ('oks' if top else 'oko')[i if wide else j]
    for x, y in m:                       # fur of the mass between them
        if out[x, y] == 'u' and (x, y) not in full and (x, y + 1) in m and (x, y + 1) not in full and noise(x - hx, y - hy, 7) > .84: out[x, y] = out[x, y + 1] = 'w'
    edge = sorted(p for p in m if (p[0], p[1] - 1) not in m or (p[0] - 1, p[1]) not in m or (p[0] + 1, p[1]) not in m); out = ink(out)
    for i in range(wings if edge else 0):          # wings: two px strokes of snow that jump along the rim
        x, y = edge[(i * len(edge) // wings + t // 2 * 17 + i * (t // 2) * 5) % len(edge)]; d = -1 if x < sum(p[0] for p in edge) / len(edge) else 1
        for q, c in (((x + d, y - 1), 'W'), ((x + 2 * d, y - 2), 'W'), ((x + d, y - 2), 'y')): out[q] = c
    return out
def stray(t):          # a bee that lost the others: a striped body, the wings up or swept back
    return Fig().grid(-2, -4, ('W...\nyW..\n' if t % 2 else '....\nyWW.\n') + 'ksks\n.oko')
def bees(f, spine, radii, t, wings=3): return f.add(swarm(spine, radii, t, wings=wings), line=False)
def sleeve(f, *pts):
    f.bar(SMOCK, *pts, w=4); x, y = pts[-1]; return f.bar(SKIN, (x, y), (x, y), w=3)
def leg(f, *pts):
    f.bar(LEG, *pts, w=3); x, y = pts[-1]; return f.grid(x - 1, y + 1, 'wwkk')
def legs(f, a=((-3, -5), (-3, -2)), b=((2, -5), (2, -2))): return leg(leg(f, *a), *b)
def down(t=0, up=0):
    f = legs(Fig(), ((-4, -5), (-4, -2)), ((3, -5), (3, -2))); f.form(SMOCK, (-6, -14), (6, -14), (7, -4), (-7, -4)); crook(f, 12, 0, 23)
    sleeve(f, (-6, -11 - up), (-11, -8 - up), (-11, -4 - up)); sleeve(f, (6, -11 - up), (9, -9 - up), (12, -10 - up))
    bees(f, [(0, -11), (0, -7), (0, -2)], [9, 9, 4], t); f.add({(-1, -13): 'r', (0, -12): 'r', (1, -13): 'r', (-2, -14): 'r', (2, -14): 'r'}); cage(f, 0, -6, t)
    return hive(f, 0, -26 - up, False)
STEP = [((-3, -5), (-3, -2)), ((2, -5), (2, -2))], [((-2, -5), (-6, -2)), ((2, -5), (5, -2))], [((-2, -5), (-2, -2)), ((1, -5), (1, -2))], [((-2, -5), (3, -2)), ((1, -5), (-3, -2))]
def right(t=0, up=0, beard=True, step=0):      # the far hand on the crook, the beard before it
    f = Fig(); cx = 17 - (step % 2) * 2; sleeve(f, (3, -11), (8, -11), (cx - 1, -11)); crook(f, cx, 0, 23); f.bar(SKIN, (cx, -11), (cx, -11), w=3)
    legs(f, *STEP[step]); f.form(SMOCK, (-6, -14), (3, -14), (4, -4), (-6, -4))
    if beard: bees(f, [(4, -11), (6, -8), (6, -2)], [6.5, 7.5, 4], t); f.add({(6, -14): 'r', (7, -13): 'r', (8, -12): 'r'}); cage(f, 8, -6, t)
    hive(f, 0, -26 - up); return sleeve(f, (-3, -11), (-5, -8), (-3, -5))
def wind(t=0, back=0):
    f = legs(Fig(), ((-5, -5), (-7, -2)), ((1, -5), (5, -4), (6, -2))); f.form(SMOCK, (-9, -14), (-1, -15), (3, -5), (-7, -4))
    X, Y = -20 - back, -26 + back * 2; f.limb('u', (0, -13), (X, Y), w=1); f.add(ribbon(X, Y, X - 6, Y + 11, t, 1)); cage(f, X - 6, Y + 15, t)
    bees(f, [(1, -11), (4, -8), (4, -2)], [6, 7, 3.5], t); hive(f, -5 - back // 2, -27); return sleeve(f, (-6, -11), (-3, -9), (0, -13))
def flung(beard=False):
    f = legs(Fig(), ((-3, -5), (-8, -4), (-11, -2)), ((3, -5), (7, -4), (8, -2))); f.form(SMOCK, (1, -14), (8, -13), (6, -4), (-6, -4))
    f.form(('e', 'e', 'o'), (6, -12), (8, -12), (8, -8), (6, -8)); f.limb('u', (12, -8), (25, -3), w=1); hive(f, 7, -25); return sleeve(f, (3, -10), (7, -6), (13, -7))
def struck():      # the queen in his face: the hive goes, he is on his heels
    f = legs(Fig(), ((-2, -5), (-4, -2)), ((2, -5), (6, -4), (7, -2))); sleeve(f, (3, -11), (8, -13), (11, -10)); f.form(SMOCK, (-9, -14), (-1, -15), (3, -5), (-5, -4))
    f.grid(-10, -22, BALD); return sleeve(f, (-7, -11), (-12, -12), (-14, -9))
def stand():       # bare headed, before the bees are there: he looks up at them, the arms coming open
    f = legs(Fig()); sleeve(f, (3, -11), (7, -9), (8, -6)); f.form(SMOCK, (-6, -14), (4, -14), (5, -4), (-7, -4)); f.grid(-4, -23, BALD); f.px[4, -18] = 'k'; f.px[3, -18] = 'W'; f.px[5, -16] = 'e'; f.px[6, -16] = 'k'
    return sleeve(f, (-5, -11), (-8, -8), (-7, -5))
def point(t=0, high=0):     # the crook over the bees at who has her, a step at a time
    f = Fig(); f.limb('u', (3, -9), (24, -17 - high), w=1).limb('u', (24, -17 - high), (27, -19 - high), (29, -17 - high), (28, -15 - high), w=1); sleeve(f, (3, -11), (8, -10), (13, -13 - high // 2))
    legs(f, *STEP[t]); f.form(SMOCK, (-5, -14), (4, -14), (4, -4), (-6, -4)); hive(f, 1, -26 - t % 2); return sleeve(f, (-3, -11), (-7, -9), (-8, -5))
def claw(t=0, low=0):   # they are on the bare head: bent into both hands, elbows working
    f = legs(Fig(), ((-4, -5), (-6, -2)), ((3, -5), (5, -2))) if not low else Fig().bar(LEG, (-3, -2), (-8, -2), w=3).bar(LEG, (4, -2), (8, -2), w=3)
    d = low * 3; f.form(SMOCK, (-6, -14 + d), (6, -14 + d), (7, -4 + low * 2), (-7, -4 + low * 2)); e = t % 2
    f.grid(-5, -24 + d + e, BALD); bees(f, [(-1, -20 + d + e), (0, -17 + d + e), (-2, -10 + d)], [8.5, 8.5, 3.5], t * 3, wings=4)
    sleeve(f, (-6, -11 + d), (-12, -12 + d - e), (-6, -17 + d + e)); sleeve(f, (6, -11 + d), (12, -13 + d + e), (6, -16 + d - e))
    return cage(f, 0, -7 + d, t)
def dropped(): return Fig().limb('u', (-12, 0), (8, 0), w=1).limb('u', (8, 0), (11, 1), (13, 0), (13, -3), (11, -4), w=1)
def fallen():      # on his side, the bare head to the right
    f = Fig().bar(LEG, (-8, -3), (-13, -2), w=3); f.grid(-16, -3, 'ww\nkk\nkk'); f.form(SMOCK, (-8, -8), (3, -9), (6, -2), (-8, -1)); f.grid(5, -9, BALD)
    return sleeve(f, (2, -5), (7, -1), (12, -1))
def topple(t=0):    # between the knees and the ground
    f = Fig().bar(LEG, (-5, -3), (-11, -2), w=3); f.grid(-14, -3, 'ww\nkk\nkk'); f.bar(LEG, (0, -2), (4, -2), w=3); f.form(SMOCK, (-6, -7), (3, -14), (8, -8), (2, -1), (-6, -1)); f.grid(4, -17, BALD)
    bees(f, [(8, -13), (4, -11), (-1, -7)], [7.5, 5.5, 2.5], t, 4); return sleeve(f, (4, -8), (10, -5), (13, -2))
def bend():        # a hand down for the queen
    f = legs(Fig(), ((-7, -6), (-8, -2)), ((-3, -6), (-2, -2))); f.form(SMOCK, (-9, -13), (-3, -16), (5, -13), (4, -8), (-3, -5), (-9, -5)); hive(f, 8, -19); return sleeve(f, (2, -10), (5, -5), (12, -3))
def figs():
    F = {}
    for t in range(4): F[f'down{t}'], F[f'right{t}'], F[f'wind{t}'] = down(t, t // 2), right(t, t // 2), wind(t, 0)
    for t in range(4): F[f'claw{t}'], F[f'kneel{t}'] = claw(t), claw(t, 1)
    for t in range(2): F[f'windback{t}'] = wind(t, 2); F[f'bare{t}'] = right(0, t, False)
    for t in range(4): F[f'point{t}'], F[f'pointup{t}'] = point(t), point(t, 7)
    for t in range(4): F[f'walk{t}'] = right(0, t % 2, False, t)
    for t in range(2): F[f'stray{t}'] = stray(t)
    F |= dict(flung=flung(), struck=struck(), dropped=dropped(), stand=stand(), fallen=fallen(), windup=wind(1, -4), topple=topple(), bend=bend(), hive=Fig().grid(-7, -11, HIVESIDE), hive_on_side=Fig().grid(-5, -7, LYING), cage0=cage(Fig(), 0, 0), cage1=cage(Fig(), 0, 0, 1))
    return F
if __name__ == '__main__':
    F = figs(); dump(__file__, F, 'made by figure.py: change the parts there')
    fly = [Fig().add(swarm([(12, -16), (6, -14), (-2, -10), (-12, -12)], [7, 7, 5, 2.5], t, 2.2, 4, 2), line=False) for t in (0, 4)]
    look('/tmp/bee_knife.png', [player('idle', 'down'), F['down0'].cell(), F['down1'].cell(), *[F[k].cell() for k in ('right1', 'wind0', 'flung', 'bare0', 'point0', 'pointup1', 'stand', 'claw0', 'claw1', 'kneel1', 'fallen', 'cage0', 'cage1')], *[f.cell() for f in fly]], 270, 134, 7, 44, 6)
