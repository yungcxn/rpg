# silhouette.py: the outlines of the beekeeper -> silhouette.png, silhouette_look.png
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
CAGE = '''
.uuu.
uWkyu
uykyu
.uuu.'''
BEE = [(0, 0), (1, 0), (0, 1), (1, 1)]
def hive(f, x, y, side=True): return f.grid(x - 7, y - 1, HIVESIDE if side else HIVE)     # 12 high
def crook(f, x, y, h):               # upright, foot to hook
    f.limb('u', (x, y), (x, y - h), w=1); y -= h
    return f.limb('u', (x, y), (x + 1, y - 3), (x + 4, y - 4), (x + 6, y - 2), (x + 5, y), w=1)
def ribbon(f, *pts): return f.limb('r', *pts, w=1)
def cage(f, x, y): return f.grid(x - 2, y, CAGE)
def swarm(f, *pts, seed=1):          # one cloud: lumps of bees lit from the upper left, a ragged rim of whole bees
    im = dict(Fig().poly('w', *pts, line=False).px); r = seed; at = 0
    for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n):
            at -= 1
            if at > 0: continue
            r = (r * 1103515245 + 12345) & 0x7fffffff; at = 3 + (r >> 16) % 3
            x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n); out = -1 if x0 + x1 < sum(p[0] for p in pts) * 2 / len(pts) else 1
            for a, b in BEE: im[x + a * out + (0 if (r >> 20) % 2 else out), y + b - 1] = 'w'
    lx, ly = min(x for x, y in im), min(y for x, y in im)
    for x, y in list(im):            # the lit side one tone up
        if (x + 2, y + 2) in im and (x + 4, y + 5) in im and (x - 1, y) in im: im[x, y] = 'u'
    taken = set()
    for x, y in sorted(im, key=lambda p: ((p[0] * 7919 + p[1] * 104729 + seed) ^ (p[0] * p[1])) % 251):
        spot = [(x + a, y + b) for a in range(-1, 4) for b in range(-1, 3)]
        if any(p in taken for p in spot) or not all((x + a, y + b) in im for a in range(3) for b in range(2)): continue
        taken.update(spot); im[x, y] = im[x, y + 1] = 'o'; im[x + 1, y] = im[x + 1, y + 1] = 'k'; im[x + 2, y] = im[x + 2, y + 1] = 's'
    return f.add(im)
def loose(f, *at):                   # bees come off the cloud: a pair each
    for x, y in at: f.grid(x, y, 'yy.y\nsoks\n.oko')
    return f
def smock(f, a, b, c, d): return f.poly('p', a, b, c, d)
def sleeve(f, *pts): f.limb('p', *pts, w=3); x, y = pts[-1]; return f.limb('e', (x, y), w=2)
def leg(f, *pts): f.limb('n', *pts, w=2); x, y = pts[-1]; return f.grid(x, y + 1, 'www')
def down():
    f = leg(leg(Fig(), (-4, -6), (-4, -2)), (2, -6), (3, -2)); smock(f, (-3, -15), (3, -15), (5, -5), (-6, -5)); crook(f, 13, 0, 23)
    sleeve(f, (3, -12), (8, -8), (13, -11))
    swarm(f, (-4, -14), (3, -14), (7, -10), (6, -6), (2, -2), (0, 1), (-2, -3), (-8, -6), (-8, -10))
    ribbon(f, (-3, -13), (0, -10), (3, -13)); cage(f, 0, -10); return loose(hive(f, 0, -27, False), (-15, -19), (8, -29))
def right():
    f = leg(leg(Fig(), (-4, -6), (-4, -2)), (0, -6), (0, -2)); smock(f, (-4, -15), (0, -15), (2, -5), (-6, -5)); crook(f, 15, 0, 23)
    swarm(f, (0, -13), (6, -14), (9, -11), (8, -7), (5, -2), (3, -2), (2, -7)); ribbon(f, (3, -13), (6, -11)); cage(f, 7, -11)
    hive(f, 0, -26); return sleeve(f, (-3, -12), (3, -6), (14, -8)) and loose(f, (-14, -14), (10, -20))
def wind():        # the crook back over the shoulder, the queen swings out behind on her ribbon
    f = leg(leg(Fig(), (-5, -7), (-8, -2)), (0, -7), (5, -6), (6, -2)); smock(f, (-9, -16), (-3, -17), (3, -7), (-7, -6))
    f.limb('u', (-4, -15), (-21, -25), w=1); ribbon(f, (-21, -25), (-25, -22), (-24, -17), (-28, -13), (-28, -10)); cage(f, -28, -10)
    swarm(f, (-4, -16), (3, -16), (6, -13), (6, -8), (3, -4), (0, -7)); hive(f, -6, -28)
    return sleeve(f, (-7, -14), (-3, -10), (-6, -16))
def flung():       # let go: he hangs over the front foot, the beard tears off his chest after her
    f = leg(leg(Fig(), (-3, -7), (-9, -4), (-13, -2)), (3, -7), (8, -6), (8, -2)); smock(f, (1, -15), (7, -13), (5, -6), (-5, -7))
    swarm(f, (5, -10), (12, -12), (17, -15), (19, -21), (25, -25), (32, -23), (35, -18), (31, -14), (24, -11), (17, -10), (11, -7), (6, -6)); loose(f, (38, -20), (33, -10), (13, -20))
    f.limb('u', (12, -7), (23, -2), w=1); ribbon(f, (32, -27), (37, -29), (41, -26), (46, -27)); cage(f, 48, -29)
    hive(f, 7, -25); return sleeve(f, (3, -11), (8, -5), (13, -7))
def bare():        # without his bees: a thin man, bent, a hand down for the cage
    f = leg(leg(Fig(), (-7, -8), (-9, -2)), (-3, -8), (-3, -2)); f.poly('p', (-8, -14), (-3, -17), (5, -14), (5, -10), (-2, -7), (-9, -6))
    ribbon(f, (18, -2), (22, -5), (26, -2), (29, -4)); cage(f, 16, -3)
    hive(f, 9, -19); return sleeve(f, (2, -11), (5, -4), (13, -3))
def unmasked():    # his own bees on the bare face: knees giving in, elbows out, both hands on it, a plume off his shoulder
    f = leg(leg(Fig(), (-2, -7), (-7, -5), (-6, -2)), (2, -7), (7, -5), (6, -2))
    swarm(f, (-6, -10), (-11, -14), (-13, -20), (-10, -26), (-4, -29), (2, -27), (4, -22), (0, -13), seed=5); loose(f, (-20, -25), (8, -28), (-18, -13))
    smock(f, (-4, -14), (4, -14), (5, -6), (-5, -6))
    f.poly('e', (-5, -21), (-2, -24), (3, -24), (6, -21), (5, -15), (2, -13), (-1, -13), (-4, -15))
    swarm(f, (-5, -15), (-1, -14), (3, -12), (1, -8), (-5, -9), seed=2)
    sleeve(f, (-5, -11), (-10, -12), (-3, -18)); return sleeve(f, (5, -11), (11, -12), (4, -18))
def mask():        # the basket on the ground, on its side
    return Fig().grid(-6, -7, '...uuoow....\n..uouow.kk..\n.ouououwkkw.\noouououwkkkw\nouuououwkkkw\n.uuououwkkw.\n..uuuuuw.kk.\n...uuuww....')
def beast():       # the queen on a grazer, the last of the bees still coming
    f = loose(Fig(), (-17, -20), (-21, -13), (-9, -25)); swarm(f, (-6, -8), (-11, -12), (-9, -17), (-3, -20), (2, -17), (3, -11), (0, -7), seed=3)
    ribbon(f, (-2, -8), (-6, -6), (-5, -2)); return cage(f, -1, -10)
POSES = [down, right, wind, flung, bare, unmasked]
if __name__ == '__main__':
    X = [46, 82, 136, 172, 244, 292]; made = [p().cell() for p in POSES]; g, b, m = mob('grazer', 1), beast().cell(), mask().cell()
    rows = []
    for y, one in ((40, True), (86, False)):
        t = (lambda c: c.flat()) if one else (lambda c: c)
        rows.append((y, [(player('idle', 'down' if one else 'right'), 14)] + [(t(c), x) for c, x in zip(made, X)] + [(t(m), 314), (t(g), 356), (t(b), 354)]))
    sheet(__file__, 400, 92, rows)
