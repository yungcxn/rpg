# set_DK_7c.py: the door: the king of DK_7 in the dark, and one door that stands open on him: a single wedge of gold over the grass, and in it his own long crowned shadow
from parts5_DK_7b import *
NAME = 'the door'
LINE = 'Somewhere a door stands open, and its light falls on nobody but him.'
LEVELS = ('a door ajar: a narrow blade of light runs over the grass and up over him; when he stands it creaks open and falls shut again', 'the door is half open: a wedge of light with dust drifting in it, one half of him lit, and his shadow lies long in it',
          'the door is wide open: half his cape blazes red and gold, the other half is black, the shadow of his crown lies far out on the grass; when he stands the door is pushed and the light swells over him')
AX, AY = -37, -19                                     # where the door is: up to the left, past the cell
def push(level, t): return keyed(t, *(((0, 0), (3, 0), (13, 1), (15, 1), (17, -.25), (19, 0)), ((0, 0), (5, 0), (11, 1), (13, 1), (21, 0)), ((0, 0), (6, 0), (10, 1), (15, 1), (23, 0)))[level - 1])
def slopes(level, k, walk):                           # the wedge's two edges as slopes from the door: the upper one is the door that moves, the lower one its hinge
    if walk: return ((.45, .56), (.36, .61), (.3, .64))[level - 1]
    return ((.45 - .13 * k, .56), (.33 - .12 * k, .61), (.2 - .1 * k, .64 + .02 * k))[level - 1]
UX, UY, VX, VY = .86, .45, -.24, .5                   # how he lies on the grass: up him runs along U, across him along V
DET = UX * VY - UY * VX
def laid(gx, gy): return ((gx + .5) * VY - (gy + .5) * VX) / DET, (UX * (gy + .5) - UY * (gx + .5)) / DET      # grass -> (along the light, across it)
FAR = (25, 25.6, 25.6)                                # the lintel: the light ends on a slant, all of it inside the cell
def wedge(x, y, a, z, level):                    # how deep in the light, the px to its nearest edge; 0 is dark
    r = x - AX; s = (y + .01 - AY) / r
    return max(0, min(min(s - a, z - s) * r, FAR[level - 1] - x - .32 * y, (x + 30.5) * .45))
def crowned(h, v):                               # the crown as its shadow shows it: three broad points
    if h < 4: return abs(v) < 6.5 + h * .3
    return any(abs(v - c) < (top - h) * w for c, top, w in ((-7, 9.5, .42), (0, 12, .45), (7, 9.5, .42)))
def cast(px, long, top=16):                           # the flat man laid down away from the door, his neck a little thinner than he is, so head and crown are seen
    o = set()
    for gx in range(-14, 33):
        for gy in range(-14, 20):
            h, v = laid(gx, gy); h /= long
            if h >= top and crowned(h - top, v) or 0 <= h < top and (math.floor(v * (1.3 if h >= 10 else 1)), -math.floor(h)) in px: o.add((gx, gy))
    return o
def lean(y, b): y -= b; return 1 if y < -17 else 0 if y < -11 else -1 if y < -9 else 1 + (y + 9) * .3          # how the edge of the light runs down over him: crown, face, collar, cape
MOTE = ('.W. WWo .o.', 'WW. .Wo', 'W.. oWW ..o', '.WW oo.')
def dust(fr, level, t, k, lit_):                      # flakes that drift in the light; walking they stay behind him
    o = {}; vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0)
    for i, (x, y, dx, dy) in enumerate(((-22, -7, 9, 3), (15, -5, 8, -2), (-14, 5, 10, 3), (20, 2, 7, -3), (4, 9, 9, 2))[:(0, 3, 5)[level - 1]]):
        life = 14; a = (t - i * 5) % N
        if a >= life: continue
        c = rows(round(x + (dx - vx * 1.2) * a / life + math.sin(a * .7 + i)), round(y + (dy - vy * 1.2) * a / life), MOTE[(a // 3 + i) % 4])
        if all(p in lit_ for p in c): o.update(c)
    return o
def body(fr, level, t):
    side = fr.dir == 'right'; return over(full(fr, level, t), ringed(crown(CROWN[level], -17 + fr.bob, t, dx=-1 if side else 0)))
def dress(fr, level, t):
    walk = fr.act == 'walk'; b = fr.bob; k = 0 if walk else push(level, t); a, z = slopes(level, k, walk); flip = fr.dir == 'left'
    man = mirror(body(at(fr.act, 'right', t), level, t)) if flip else body(fr, level, t); o = {}
    if level == 3 and k > 0 and fr.dir in ('down', 'up'):        # the push goes into the cape on its dark side
        for y in range(-8, 1):
            e = max(x for x, q in man if q == y); man.update({(e + i, y): 'k' for i in range(1, 1 + round(2.4 * k * (y + 9) / 9))})
    for (x, y), c in man.items():
        e = lean(y, b)
        if level == 1: lo, hi = -5 + (y > -10), 1 + e * .4 + 5 * max(k, -.4); v = 2 if lo < x < hi else 1 if lo <= x <= hi else 0
        else: e += (-1, .5)[level - 2] + (3, 7)[level - 2] * k + 3 * (fr.dir == 'right' and -17 <= y - b < -9); v = 2 if x < e else 1 if x < e + 1.5 else 0
        o[x, y] = 'k' if v == 0 or c == 'k' else c if v == 2 else DARKER.get(c, c)
    ground = {}; sh = cast(man, (0, .86, .9)[level - 1]) if level > 1 else set(); ox, oy = world(fr, t)
    for x in range(-32, 33):
        for y in range(-30, 20):
            e = wedge(x, y, a, z, level)
            if not e: continue
            if (x, y) in sh:
                ground[x, y] = 'n'
                continue
            core = level == 3 and abs((y - AY) / (x - AX) - a * .5 - z * .5) * (x - AX) < .7 + 1.3 * k and -28 - 2 * k < x < -11 + 2 * k
            c = 'l' if e < (1.2, 2.2, 2)[level - 1] else 'W' if core else 's'
            ground[x, y] = {'l': 's', 's': 'l', 'W': 's'}[c] if speck(x + ox, y + oy) else c
    return done(Look(over(o, eyes(fr, 'W', 'k')), ground=ground, glow={p: c for p, c in dust(fr, level, t, k, {p for p, c in ground.items() if c in 'lsW'} - set(man)).items() if p not in man}))
