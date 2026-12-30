# set_DK_l3.py: the standing shadow, small (the user 2026-12-30 on DK_l: "again as an idea, but way smaller"): the same collar, eyes, crown and long arms, a head higher than he is
from parts3_DK_l3 import *
import set_l
NAME = 'the standing shadow, small'
LINE = 'A young king, and behind him his own shadow has got up. The gold goes out of his crown and into the crown of the shadow.'
LEVELS = ('His shadow lies on the grass, crowned like him, and moves a hand when he does not.', 'It has risen half out of the ground, opens its eyes and holds him by the shoulder.',
    'It stands behind him in a great black collar and wears the gold of his crown. When he rests, it lays its hand on him.')
CROWN = '''
......kk......
.k...ksok...k.
ksk.kssook.kuk
kskkkssookkkuk
ksskssooouskuk
.ksssooooouuk.
.kuwuwuwuwuwk.'''
SIDECROWN = '''
......kk....
.k...ksok.k.
ksk.kssookuk
kskkkssookuk
ksskssooouuk
.ksssoooouuk
.kuwuwuwuwk.'''
DIM = dict(s='u', o='w', u='w', w='n')
HALF = [(0, -17), (6, -17), (9, -22), (11, -32), (9, -30), (8, -33), (6, -28), (0, -28)]
BACK = [(-3, -17), (-8, -17), (-12, -22), (-17, -31), (-14, -29), (-13, -33), (-10, -28), (-3, -27)]
def collar(d, lit):                                              # the great pleated collar: it stands up and out like a fan, its edge takes the light
    s = {(x, y) for x, y in poly([(-1 - x, y) for x, y in reversed(HALF)] + HALF)} if d != 'right' else poly(BACK); cx, cy, n = (-.5, -12, 13) if d != 'right' else (-2, -13, 13); o = {}
    for x, y in s:
        a = math.atan2(cy - y, x - cx) / math.pi * n + (.5 if d != 'right' else 0); o[x, y] = 'n' if a % 1 < .36 else 'k'
        if y < -19 and (abs(x + .5) > 5 if d != 'right' else x < -6) and ((x - 1, y) not in s or (x + 1, y) not in s or (x, y - 1) not in s): o[x, y] = ('u' if lit else 'b') if x < -2 and (x + 1, y) in s else ('w' if lit else 'n')
    return ink4(o)
def bust(d, lit, t, eyes=1, nod=0):
    if d == 'right': h = poly([(-9, -28), (-1, -28), (1, -25), (1, -24), (0, -23), (0, -20), (-2, -17), (-8, -17)]); E = rows(-3, -26, 'Wy. .yW'); c = rows(-10, -34, SIDECROWN)
    else: h = poly([(-5, -28), (4, -28), (4, -22), (3, -18), (-4, -18), (-5, -22)]); E = rows(-5, -26, 'Wy....yW .yW..Wy.'); c = rows(-7, -34, CROWN)
    if d == 'up': h = {}; E = {}
    h = dict.fromkeys(h, 'k')
    if eyes: h.update({q: v for q, v in E.items() if eyes == 1 or q[1] == -25})
    if not lit: c = swap(c, 'souw', 'uwwn')
    else: c.update({q: 'W' for q in glint(c, t, 'so', .1, 2)})
    return put(collar(d, lit), move(put(h, c), 0, nod))
def arm(P, tones, curl=0., way=1, n=3):                          # long, thin, the fingers hang
    a = stroke(P, 3.4, 2.2, tones); x, y = P[-1]; o = ink4(a)
    for i in range(n):
        X = round(x + (i - (n - 1) / 2) * 2); o = put(o, ink4({(round(X - way * curl * j / 3), round(y) + j): 'n' if j else tones[0] for j in range(1, 5 - (i != 1))}))
    return put(o, a)
HAND = '''
..kkkkk
.kbbnnk
kbbbnnk
kbkbknk
kbknknk
knknknk
.kknkkk
...k...'''
def grip(x, y): return rows(x, y - 3, HAND)                        # its hand over his shoulder: long fingers on the pale cape
SKIN = dict(o='y', w='b', u='b'); HAIR = dict(u='b', w='n')
RED = str.maketrans('ybn', 'orw')
def man(fr, level, t):                                           # his own face and hair, a warm cape: the one living thing in the picture
    d, b = fr.dir, fr.bob; hd = headpx(fr); warm = lambda px: {p: c.translate(RED) for p, c in px.items()}
    sw = swing(fr, t, 1.5, .6, .4)
    feet = {p: {'r': 'n', 'u': 'b', 'w': 'n', 'o': 'b'}.get(c, c) for p, c in fr.px.items() if p[1] > -4}
    if d == 'right': C = cloth(span([(-11, -5, 3), (-7, -6, 3), (0, -9, 3)], b, sw), [(0, 0, 'b'), (.14, .1, 'y'), (.26, .18, 'b'), (.5, .4, 'n'), (.62, .52, 'b'), (.8, .74, 'n'), (.92, .84, 'k')], 1.2, [(1, 1, 'yyybbn')])
    else: C = cloth(span([(-11 - (d == 'up'), -5, 4), (-8, -7, 6), (0, -9, 8)], b, sw), [(0, 0, 'b'), (.1, .06, 'y'), (.2, .14, 'b'), (.32, .28, 'n'), (.4, .36, 'b'), (.58, .62, 'n'), (.66, .7, 'b'), (.84, .86, 'n')], 2.4, [(1, 1, 'yyyyybbbbn')])
    C = warm(C)
    if d == 'down':                                              # open in front over a black coat
        for x, y in list(C):
            w = 1.2 + 2.2 * max(0, (y + 9) / 9); m = -.5 + sw((y + 10) / 10)
            if y > -10 + b and abs(x - m) <= w: C[x, y] = 'k' if abs(x - m) <= w - 1 else 'o' if x < m else 'w'
        C.update({(-1, y + b): 'y' for y in (-8, -6)})
    if level > 1: C = climb(C, (0, -2, -3)[level - 1], t)
    neck = {p: 'w' for p, c in fr.px.items() if c == 'r' and fr.head[3] < p[1] <= -10 + b}
    cr = set_l.crown(fr, 1); cr = swap(cr, 'Wsouri', ('Wsouww', 'oouwkk', 'WWybnn')[level - 1])      # the crown of DK_l, its gold going
    if level == 1: cr.update({q: 'W' for q in glint(cr, t, 'so', .3, 2)})
    return put(feet, ink4(C), neck, hd), cr
SHADE = '''
..........kk..........
.....k...kkkk...k.....
....kkk..kkkk..kkk....
....kkkk.kkkk.kkkk....
.....kkkkkkkkkkkk.....
.....nnnnnnnnnnnn.....
......kkkkkkkkkk......
kkk..kkkkkkkkkkkk..kkk
kkkkkkkkkkkkkkkkkkkkkk
knkkkkkkkkkkkkkkkkkknk
.knkkkkkkkkkkkkkkkknk.
..knkknkkkkkkkknkknk..
...kknkknkkkknkknkk...
....kkkkknkknkkkkk....
.....kkkkkkkkkkkk.....
...kkkkkkkkkkkkkkkk...
..kkkkkkkkkkkkkkkkkk..
..kkkkkkkkkkkkkkkkkk..
...kkkkkkkkkkkkkkkk...
...kkkkkkkkkkkkkkkk...
...kkkkkkkkkkkkkkkk...
...kkkkkkkkkkkkkkkk...
..kkkkkkkkkkkkkkkkkk..
..kkkkkkkkkkkkkkkkkk..
..kkkkkkkkkkkkkkkkkk..
..kkkkkkkkkkkkkkkkkk..
..kkkkkkkkkkkkkkkkkk..
..kkkkkkkkkkkkkkkkkk..
..kkkkkkkkkkkkkkkkkk..
..kkkkkkkkkkkkkkkkkk..
....kkkkkkkkkkkkkk....'''                                        # his shadow at level 1, before it leans over the grass
MOTE = ('.s.|sWo|.o.', '.s|so|.o', 's.|so|.u', '.s|ou|u.', 'o.|.u')
def light(level, t, d, walk, on):                                # what goes out of his crown: a bit of gold climbs over the black face into the other crown
    o = {}; x0 = (-2, -7) if d != 'right' else (-10, -9); y1 = -26 if level == 2 else -29
    for i, b in enumerate((12,) if level == 2 else (11, 23)):
        k = ((t - b) % N) / 9
        if k < 1: o.update(rows(round(x0[level - 2] - 1 + math.sin(k * 6)) + (13 if i and d != 'right' else 0), round(-23 + (y1 + 22) * k ** 1.3), MOTE[int(k * 5)].replace('|', ' ')))
    return {p: c for p, c in o.items() if p in on}
def dress(fr, level, t):
    if fr.dir == 'left': return turned(dress, fr, level, t)
    d, walk = fr.dir, fr.act == 'walk'; T = t % N; body, cr = man(fr, level, t); body = put(body, cr); back, front, ground = {}, {}, {}
    eyes = 0 if T == 21 else .5 if T in (20, 22) else 1; b = late(fr, t); L = -1 if d == 'right' else 1
    if level == 1:
        k = hold(t, 4, 9, 15, 20) if not walk else .5 + .5 * wave(t, 2)
        P = mix([(7, -15), (13, -12), (14, -5)], [(7, -15), (14, -17), (19, -13)], k); x, y = P[-1]; g = 1 - hold(t, 9, 12, 13, 16) if not walk else 1; out = k
        s = put(rows(-11, -30, SHADE), stroke(P, 4, 2.6, 'k'), *(stroke([(x + i * (1 - out), y + i * out), (x + 2 * i * (1 - out) + 2 * out, y + 2 * (1 - out) + 1.4 * i * out), (x + 1.6 * i * (1 - out) + (5 - abs(i)) * out * g, y + (5 - abs(i)) * (1 - out) + (3.2 * i + 1 + 2 * (1 - g)) * out)], 1.6, 1, 'k') for i in (-1, 0, 1)))
        lean = lambda y: -y * .27 + 1.2 * -y / 26 * wave(t - 2, 4 if walk else 1); s = {(x + round(lean(y)), y): c for (x, y), c in s.items()}
        ground = {p: 'n' if (p[0], p[1] - 1) not in s and (p[0], p[1] + 1) in s else s[p] for p in s}; ground = mirror(ground) if d == 'right' else ground
        return closed(Look(body, {}, {}, {}, ground))
    lift = hold(t, 5, 9, 16, 21) if not walk else 0; lag = -2 if walk and d == 'right' else 0
    if level == 2:
        f = [(0, 0, 'n'), (.1, .1, 'k'), (.3, .3, 'n'), (.36, .36, 'k'), (.7, .7, 'n'), (.76, .76, 'k')]; K = [(-18, -7, 6), (-5, -8, 7)] if d != 'right' else [(-18, -10, -1), (-3, -14, -2)]
        g = put(ink4(cloth(span(K), f, 0, (), lambda u: 3 + 2 * math.sin(u * 13 + 2 * math.pi * t / N))), bust(d, False, t, eyes)); dx, dy = (5, 2) if d != 'right' else (-2 + lag, 2)
        back = move(sway(g, lambda y: .8 * -y / 30 * wave(t - 2, 4 if walk else 1)), dx, dy + b)
        front = grip(3, -9 + fr.bob) if d != 'right' else grip(-7, -9 + fr.bob)
        ground = pool(12, 4, t, 4 * L, -1)
    else:
        g = bust(d, True, t, eyes, round(lift)); f = [(0, 0, 'k'), (.12, .08, 'n'), (.18, .13, 'k'), (.8, .84, 'n'), (.86, .89, 'k')]
        sw = lambda v: 1.4 * v * wave(t - 2, 4 if walk else 1, -.1)
        if d == 'right':
            g = put(ink4(cloth(span([(-19, -13, 0), (-12, -14, -1), (0, -17, -2)], 0, sw), f, 1.5)), g, )
            rest, on = [(-9, -16), (-12, -11), (-10, -6)], [(-9, -16), (-10, -10), (-5, -10)]
        else:
            g = put(ink4(cloth(span([(-18, -8, 7), (-12, -9, 8), (0, -10, 9)], 0, sw), f, 1.5)), g); g = put(g, arm([(-9, -17), (-11, -11), (-10, -5)], 'bnn', .5))
            rest, on = [(8, -17), (10, -11), (9, -5)], [(8, -17), (11, -12), (7, -10)]
        back = move(g, lag, b - 3)
        if lift < .5: back = put(back, move(arm(mix(rest, on, lift), 'bnn' if d == 'right' else 'nnn', .5, -1), lag, b))
        else: back = put(back, move(ink4(stroke(mix(rest, on, lift), 3.4, 2.4, 'bnn')), 0, 0)); front = grip(round(3 + 2 * (1 - lift)), -9) if d != 'right' else grip(round(-7 - 2 * (1 - lift)), -9)
        ground = pool(14, 4, t, 0 if d != 'right' else -5, 0)
    if d == 'up' and level > 1: front = move(put(back, front) if level == 2 else back, 3 if level == 2 else 7, 2); back = {}      # seen from behind it stands between us and him: he peeps out at its left
    front = put(light(level, t, d, walk, back or front), front)
    return closed(Look(body, back, front, {}, ground))
