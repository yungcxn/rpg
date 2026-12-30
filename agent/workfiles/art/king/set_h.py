# set_h.py: the winter king: long white fur, a frost pale cape, a crown of clear ice
from parts_g import *
NAME = 'the winter king'; LINE = 'The cold came to him and he put it on: long white fur, a cape like frozen water, and a crown grown out of clear ice.'
LEVELS = ('a ring of short ice points, a fur collar over a blue coat', 'taller ice, a frost cape to the ground with a heavy fur hem, his breath shows', 'the cape is frozen through and ends in blades of ice, a breastplate of ice, snow falls round him and the grass freezes where he treads')
I1 = """......kk......
.....kWyk.....
...k.kWyk.k...
.kkWkkWykkWkk.
kWkWykWykWykyk
kWkWykWybWybyk
kWyWybWybWybyk
kWWWWyyyyybbbk
kkybybyybybbkk
..kkkkkkkkkk.."""
I2 = """.......k........
......kWk.......
...k..kWyk..k...
..kWk.kWyk.kWk..
..kWk.kWyk.kyk..
k.kWykWWybkWyk.k
kkkWykWWybkWykkk
kWkWybWWybWybkyk
kWyWybWWybWybyyk
kWWWWWyyyyyybbbk
kkyWbyyWbyyWbbkk
..kkbbbbbbbbkk..
....kkkkkkkk...."""
I3 = """.......k........
......kWk.......
......kWyk...k..
.k....kWyk..kWk.
kWk..kWWyk..kWyk
kWyk.kWWybkkWyk.
.kWykkWWybkWybk.
.kWWykWWybkWybk.
k.kWykWWybkWybkk
kkkWybWWybWybkyk
kWkWybWWybWybyyk
kWWWWWyyyyyybbbk
kkyWbyyWbyyWbbkk
..kkbbbbbbbbkk..
....kkkkkkkk...."""
def crown(level, b, t):
    g, x, y = {1: (I1, -7, -25), 2: (I2, -8, -28), 3: (I3, -8, -30)}[level]; return grid(g, x, y + b)
def level_line(l, r, y, bow=0): return {x: round(y + bow * (1 - ((x - (l + r) / 2) / max(1, (r - l) / 2)) ** 2)) for x in range(l, r + 1)}
FOLD = [(.1, 'y'), (.26, 'W'), (.4, 'y'), (.5, 'b'), (.68, 'y'), (.78, 'b'), (.9, 'y'), (1, 'b')]
TRUNK = ("nbbynnnn nbbynnnn nbbynnnn nbbynnnn nbbknnnn nbbynnnn nbbynnnn nbbynnnn", "nbbWynnn nbyknbnn nbyknbnn yyyWybbb nbyknbnn nbyknbnn nbyknbnn byykkbbn", "yWWyyybb WWyWybyb yWyWybbb nyWyybbn bWWWyybn yWybbyyb yWkkkbyb ybkkkkbb")
def shards(l, r, y, lean=0, first=0):                          # the hem of level 3 is no fur any more: it froze into blades of ice that stand out over the ground
    px = {}
    for x in range(l, r + 1):
        u = (x - l) % 4; g = (x - l) // 4 + first; deep = ((2, 5, 3, 1), (1, 3, 2, 0), (2, 4, 3, 1))[g % 3][u]
        for j in range(0, deep + 1): px[x + round(lean * j), y + j] = 'W' if u == 0 else ('W' if j < 1 else 'y') if u == 1 else 'b' if u == 2 or j > 0 else 'y'
    return rim(px)
FLAKE = ('W. yW', 'Wy .W', '.W Wb', 'y. .y', 'y')
FROST = ('W..y yWyW .yWb', '.W. yWy .b.', 'W. yb', 'y')
def glint(px, t, turns=1, off=0):                     # a hard light that wanders over the ice from left to right
    X = -9 + ((t * turns + off) % N) / N * 34; return {(x, y): 'W' if c in 'yb' and abs(x + y * .5 + 11 - X) < 1.1 else c for (x, y), c in px.items()}
def dress(fr, level, t, head):
    b, d, br = fr.bob, fr.dir, breath(fr, t); s = shift(t, fr.act, d); walk = fr.act == 'walk'; sw = SW[fr.i] if walk else 0
    behind, body, front = {}, {}, {}; leg = legs(fr, dict(r='n', u='b', w='n', o='b', p='n', i='n', e='b', s='b'), -3); hang = lambda top, n: lambda y: s(max(0, y - top) / n)
    def edge(sp, bow, deep, out=1): l, r = sp[max(sp)]; return rim(fur(level_line(l - out, r + out, max(sp) - bow, bow), deep, t))
    if d == 'down':
        top = -10 + b + br; tr = rim(rows(-4, top, TRUNK[level - 1])); al = rim(limb(-6, top + 1, -6 - (level == 3), top + 6 + sw, 'y', 'b', 'ou')); ar = rim(limb(4, top + 1, 4 + (level == 3), top + 6 - sw, 'b', 'n', 'uu'))
        body = {**leg, **tr, **al, **ar}; K = {1: [(top, -7, 6), (-1, -9, 8)], 2: [(top, -7, 6), (-1, -9, 8)], 3: [(top, -8, 7), (-5, -9, 8), (-1, -11, 10)]}[level]
        c, sp = cloth(K, [(.08, 'W'), (.16, 'y'), (.84, 'n'), (.93, 'y'), (1, 'b')], hang(top, 9), lambda x: -(abs(x) < 6)); behind = rim(c); l0, r0 = sp[max(sp)]
        if level > 1:                                 # the fur runs down both edges and along the hem, open in the middle
            behind = {**behind, **edge(sp, 0, 0)} if level == 2 else {**behind, **shards(l0, r0, max(sp) + 1), **c}
        F = {1: fur(level_line(-6, 5, top - 1, 1), 1), 2: fur(level_line(-8, 7, top, -1), 1), 3: fur(level_line(-8, 7, top + 1, -2), 1)}[level]; front = rim(F)
    elif d == 'up':
        top = -11 + b + br; K = {1: [(top, -4, 3), (top + 2, -7, 6), (0, -9, 8)], 2: [(top, -4, 3), (top + 2, -7, 6), (-1, -9, 8)], 3: [(top, -5, 4), (top + 2, -7, 6), (-3, -8, 7), (1, -10, 9)]}[level]
        c, sp = cloth(K, FOLD, hang(top, 9 if level < 3 else 12), lambda x: -(abs(x) > 6) if level == 1 else 0, lambda y: .03 * math.sin(y * .5 + t * math.pi / 12)); body = {**leg, **rim(c)}
        if level > 1: body.update(edge(sp, 1, 0) if level == 2 else {**shards(*sp[max(sp)], max(sp) + 1), **c})
        front = rim({1: fur(level_line(-6, 5, top + 1), 0), 2: fur(level_line(-7, 6, top + 1, 1), 1), 3: fur(level_line(-8, 7, top + 1, 1), 1)}[level])
    else:
        top = -10 + b + br; tr = rim(rows(-3, top, ("bbbbyn bbbnyn bbbnyn bbbnyn uuuuso bbbnyn bbbnyn bbbnyn", "bbbbyb bbbnyb bbbnyb yyyyWy bbbnyb bbbnyb bbnnyb bnnnyy", "bbbyyb bbbyyb bbbyyb yyyWWy bbbnyb bbnnyb bnnnyy bnnyyy")[level - 1])); arm = rim(limb(-1, top + 1, sw - 1, top + 6, 'y', 'b', 'ou')); pull = 2 if walk else 0
        K = {1: [(top, -5, -1), (0, -8 - pull, -3)], 2: [(top, -5, -1), (-1, -8 - pull * 2, -3)], 3: [(top, -6, -1), (-5, -8 - pull, -3), (0, -11 - pull, -4)]}[level]
        c, sp = cloth(K, [(.3, 'W'), (.5, 'y'), (.65, 'b'), (.9, 'y'), (1, 'b')], (lambda y: -abs(s(max(0, y - top) / 10))) if walk else hang(top, 10))
        body = {**leg, **tr, **rim(c)}
        if level > 1: body.update(edge(sp, 0, 0, 0) if level == 2 else {**shards(*sp[max(sp)], max(sp) + 1, -.5, 1), **c})
        body.update(arm); front = rim({1: fur(level_line(-5, 3, top - 1), 1), 2: fur(level_line(-6, 3, top), 1), 3: fur(level_line(-7, 3, top), 2)}[level])
    front = {**front, **head, **glint(crown(level, b - 1, t), t, 1 if level < 3 else 2, 5)}; glow, ground = {}, {}; back = {'right': -1}.get(d, 0) * walk
    if level == 2 and d != 'up':                      # his breath in the cold
        x0 = 5 if d == 'down' else 6; glow = drift(('.W W.', '.WW yWy', '.yWy yy..', 'y..y .y..'), t, 2, lambda i, k: (x0 + (7 if d == 'right' and not walk else 3) * k + back * 9 * k, -11 + b - 4 * k) if k < .7 else None)
    if level == 3:
        glow = drift(FLAKE, t, 5, lambda i, k: ((-13, 9, -7, 13, 2)[i] + 2.5 * math.sin(k * 6 + i) + back * 10 * k, (-24, -20, -34, -30, -37)[i] + 20 * k)); ground = patch(t, fr.act, d, 15 + .8 * wave(t, 1), 6.5, FROST, back=14, many=.2, cy=1)
    return Look(body, {**plug(behind, body, front), **behind}, front, glow, ground)
dress = turned(dress)
