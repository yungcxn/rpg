# set_DK_h3.py: the king of shadow, once more: he does not walk, he pours; at 3 the smoke he sheds stands up behind him as the same king once more
from parts3_DK_h3 import *
from parts_g import turned
import set_DK_h as old
from set_DK_h2 import C2, C3, FACE
from parts2_h import trunk, arms, folds
NAME = 'the king of shadow'
LINE = 'A man of black smoke under a cold blue crown. The smoke he sheds stands up behind him, and it is the same king once more.'
LEVELS = ('A man of smoke who comes apart below the knees.', 'No feet any more: smoke pours off his shoulders and rolls away over the grass, and climbs behind his shoulders in long licks.', 'His smoke stands up as a second king with his crown and his eyes; when it has looked at you he draws it back in.')
FLOATS = True
OLDEYES = {'down': ((-5, -15), (-4, -14), (-3, -14), (-3, -13), (4, -15), (3, -14), (2, -14), (2, -13)), 'right': ((5, -15), (4, -14), (3, -14), (3, -13)), 'up': ()}
def first(fr, t):                                      # level 1 as he knew it, only the eyes are the player's
    q = old.dress(fr, 1, t); E = OLDEYES['right' if fr.dir == 'left' else fr.dir]
    for x, y in E: q.front[-1 - x if fr.dir == 'left' else x, y + fr.bob] = 'k'
    if t % N != 13: q.front.update(eyes(fr, 'W', 'b'))
    return q
def crowned(level, b, dx=0): g, y = ((C2, -28), (C3, -31))[level - 2]; return rows(-8 + dx, y + b, g)
BODY = folds((0, 0, 'b'), (.1, .1, 'n'), (.24, .3, 'k'), (.84, .84, 'p'))
SLIM = folds((0, 0, 'n'), (.2, .2, 'k'), (.78, .78, 'p'))
def swing(t, walk, lag=0.): return math.sin(2 * math.pi * (t - lag) / 6) if walk else .5 * math.sin(2 * math.pi * (t - 2 * lag) / N)
def falls(d, level, t, walk, b, k=0.):                       # the smoke: it wells off his shoulders, sinks, rolls out over the grass, more of it to his right hand, and its ends curl up and tear off
    T = 4 if walk else 2; r = lambda a, e=.15: lambda u: a * (1.07 if level == 3 else 1) * (.6 + u * 1.4 if u < .28 else 1 if u < .6 else lerp(1, e, (u - .6) / .4))
    if d != 'down': return (back if d == 'up' else behind_him)(level, t, walk, b, k)
    pool = [([(1, -4), (3, -1), (5, .4), (9, 1)], r(2.1), 2), ([(-2, -4), (-4, -1), (-6, .4), (-10, 1)], r(2.2), 5)]
    e = 1 if walk else 0                               # he comes on: it falls behind him, so on the screen it lies higher and narrower
    P = [([(4, -9 + b), (7, -8.4 + b), (9, -4.4 - 1.4 * e), (12 - e, -1.4 - 3 * e), (17 - 2.6 * e, -.4 - 6 * e)], r(4, .3), 0), ([(-5, -9 + b), (-8, -8.4 + b), (-9.6, -4.6 - 1.4 * e), (-13 + e, -1.6 - 3.4 * e), (-19 + 2.6 * e, -.6 - 8 * e)], r(4.5, .3), 3)]
    o = heaps([q for p, a, z in P + pool for q in rolling(p, 6, t + z, T / 6, a) if q[2] > 1.4])
    return o
def tongue(t, walk, pts, a, z, k, swell=.16): return sunk(smoke(chain(pts, a, z, 9, swell, (t / 6 if walk else t / N) + k)))
SHRED = ('.kkk. kbnnk knnpk .kkk.', '.kk.. kbnk. .knpk ..kk.', '.kk. kbnk .kpk ..k.', '.kk kpk .k.')
def shreds(t, spots, life, way):                       # what tears off the end of a tongue: it goes on a little by itself, turns and thins out
    o = {}
    for x, y, t0 in spots:
        a = (t - t0) % (2 * life)
        if a < life: o.update(rows(round(x + way[0] * a) - 2, round(y + way[1] * a + math.sin(a)) - 2, SHRED[min(3, int(a / life * 4))]))
    return o
def back(level, t, walk, b, k=0.):                           # from behind: three broad masses that leave the shoulders and tear off low, each at its own height
    s1, s2 = swing(t, walk, 1), swing(t, walk, 2.6); y = -7.4 + b; h = 3 if walk else 1; w = .74 if walk else 1; ch = lambda *a: tongue(t, walk, *a)
    return over(ch([(3.5, y), (6.5, -4), (8.6 * w + 1 + s1, -1), (11 * w + 1 + 1.4 * s2, h - 1)], 3.3, 1., .4), ch([(-4.5, y), (-7.5, -4), (-9.6 * w - 1 + s1, 0), (-12 * w - 1 + 1.4 * s2, h + 1)], 3.4, 1., 0), ch([(-.5, y - .6), (-.8, -4), (-.4 + s1 * .7, 0), (.8 + 1.4 * s2, h + 3.4)], 3.5, 1.1, .7))
def behind_him(level, t, walk, b, k=0.):                     # from the side: it stands off his back from the nape to the ground; walking it streams out behind him in three long tongues
    s1, s2, s3 = swing(t, walk, 1), swing(t, walk, 2.4), swing(t, walk, 4); ch = lambda *a: tongue(t, walk, *a)
    if walk:
        q = 1 - .42 * k
        return over(ch([(1, -3), (-4 * q, -2.6), (-8 * q, -1.4 + .5 * s1), (-12 * q, -1 + s2)], 3.3, 1., .5), ch([(-1, -9 + b), (-7 * q, -9 + s1 * .5), (-14 * q, -7.4 + 1.3 * s2), (-22 * q, -8.6 + 1.5 * s3)], 3.9, 1.2, 0), ch([(-1, -6), (-6 * q, -5.6 + s1 * .5), (-11 * q, -4.4 + s2), (-16.5 * q, -4 + 1.4 * s3)], 3.6, .9, .8))
    return over(ch([(-1, -9), (-5, -8), (-9 + s1, -4.4), (-14 + s2 + 5 * k, -4 - s2)], 3.4 - 1.2 * k, .9, .1), ch([(-1, -6), (-5, -5), (-7.4 + s1 * .6, -1), (-12 + s2, .8)], 3.8, 1., .5), ch([(2, -3), (0, -1.4), (-3, .4), (-6 + s1, 1.4)], 2.6, 1., .8))
HEAD = """...kkkkkkkk...
.kbbnnnnnnppk.
kbbnkkkkkkknpk
kbnkkkkkkkkkpk
kbnkkkkkkkkkpk
kbnnkkkkkkknpk
.kbnnkkkkknpk.
..kkbnnnnpkk.."""
NAPE = """...kkkkkkkk...
.kbbnnnnnnppk.
kbbnnkkkkkknpk
kbnnkkkkkkkkpk
kbnkkkkkkkkkpk
kbnkkkkkkkknpk
.kbnnkkkknppk.
..kknnnpppkk.."""
CHEEK = """..kkkkkkkk...
.kbbnnnnnkk..
kbbnnnkkkkkk.
kbnnnkkkkkkpk
kbnnnkkkkkkpk
kbnnnkkkkkpk.
.kbnnnkkkpk..
..kkbnnppk..."""
def crownlet(t, k, walk):                              # its crown: five licks of smoke on a band, they waver and grow out of the head
    if k < .2: return {}
    o = rows(-6, -19, 'bbnnnnnnnnpp bbbnnnnnnnpp .bnnnnnnnpp.') if k > .5 else rows(-4, -18, 'bnnnnnnp')
    for i, (x, h, w) in enumerate(((-6, 7, 3), (-3, 4, 2), (0, 10, 4), (3, 4, 2), (6, 7, 3))):
        h = h * k * (1 + .1 * math.sin(2 * math.pi * (2 * t / N + i * .3))); out_ = x / 6 * .9; x *= .5 + .5 * min(1, 2 * k)
        for j in range(round(h)):
            v = j / max(1, h); c = x + out_ * v + 1.1 * v * math.sin(2 * math.pi * ((4 if walk else 2) * t / N - v * .6 + i * .27)); m = max(1, round(w * (1 - v) ** .6))
            l = round(c - m / 2)
            for q in range(m): o[l + q, -19 - j] = 'y' if v > .55 and x <= 0 and q == 0 else 'b' if q == 0 and x < 4 or v > .7 else 'n' if x < 4 else 'p'
    return inked(o)
def up(t, walk):                                       # how far it stands (0 drawn in, a hump behind his shoulder), and how far he has walked on without it
    t %= N; e = lambda u: u * u * (3 - 2 * u); z = .26
    if walk: k = e(t / 7) if t < 7 else 1. if t < 14 else 1 - e((t - 14) / 10); return lerp(z, 1, k), e(min(1, t / 13)) if t < 15 else 1 - e((t - 15) / 9)
    k = 0. if t < 2 else e((t - 2) / 9) if t < 11 else 1. if t < 17 else 1 - e(min(1, (t - 17) / 6)); return lerp(z, 1, k), 1
def second(fr, t, walk):                               # the smoke that stands up: head, neck, shoulders and crown of its own, below them it is a stream that runs back into him
    d = fr.dir; k, g = up(t, walk); s = swing(t, walk, 2); m = -1 if d == 'right' else 1
    X, Y = {'down': (18, lerp(-4, -13, g) if walk else -11), 'up': (18, lerp(-3, 4, g) if walk else 1), 'right': (lerp(-8, -21, g) if walk else -19, -7)}[d]; x, y = round(lerp(6 * m, X, k)), round(lerp(2, Y, k))
    base = [(x - 6, y - 6.8, 3.6), (x + 6, y - 7, 3.6), (x, y - 7.4, 4.6), (x - 4, y - 2.6, 3.4), (x + 4, y - 2.8, 3.4), (x + .6 * m, y - 2, 4.6), (x + .3 * m + .4 * s, y + 2, 4.2), (x, y - 13, 4.6)]     # a man's shoulders, and a cloak that runs out below
    low = lambda v: min(v, 1 if d == 'up' else -2)
    stream = rolling([(x + 1 * m, low(y + 3)), (x + 1 * m, low(y + 7)), (lerp(x, 0, .5), -1), (2 * m, -1)], 6, t, 2 / 6, lambda u: lerp(3.8, 2.2, u))
    o = inked(sunk(heaps(stream + base), 'bnkp', 4, 2))
    if k > .5:
        hd = rows(-7, -17, {'up': NAPE, 'down': HEAD, 'right': CHEEK}[d])
        if d != 'up' and (not walk and t % N in (10, 11, 12, 13, 15, 16, 17) or walk and 6 <= t % N <= 15): hd.update({(-3, -12): 'W', (-2, -12): 'b', (2, -12): 'W', (1, -12): 'b'} if d == 'down' else {(2, -13): 'W', (3, -13): 'b'})
        o = over(o, move(over(hd, crownlet(t, (k - .5) / .5, walk)), x, y))
    return o
def plume(d, t, walk):                                 # at 2 it rises too: licks of smoke climb behind his shoulders, one after the other, lean the same way and tear off at the tip
    if d == 'right' and walk: return {}
    o = {}; side = d == 'right'
    for x, top, r, z in (((-3, 17, 3., 0), (-7, 12, 3.2, 8), (-9, 7, 2.6, 16)) if side else ((6, 17, 3., 0), (9, 11, 3.2, 8), (-7, 10, 2.8, 15))):
        u = ((t * (2 if walk else 1) + z) % N) / N; h = top * math.sin(math.pi * min(1, u * 1.15)) ** .8 if u < .87 else 0; w = -1 if side else 1
        if h < 3: continue
        q = chain([(x, -7), (x + 1.6 * w, -9 - h * .4), (x + .4 * w, -9 - h * .72), (x + 3.4 * w, -9 - h)], r, .5, 9); o = over(o, sunk(smoke([(a, b, c) for a, b, c in q])))
        if u > .5: k = (u - .5) / .37; o = over(o, rows(round(x + (3 + 3 * k) * w) - 2, round(-10 - top - 5 * k), SHRED[min(3, 1 + int(k * 3))]))
    return inked(o)
def dress(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; f = level - 2; side = d == 'right'; T = t % N; ground, front = {}, {}
    hd = {p: FACE.get(q, 'k') for p, q in head.items()}
    man = over(trunk(fr, SLIM if side else BODY, -4), arms(fr, 'b', 'n', 'b') if d != 'up' else {})
    cape = inked(falls(d, level, t, walk, b, up(t, walk)[0] if f else 0.))
    cr = crowned(level, b, -1 if side else 0); cr = over(cr, {p: 'W' for p, q in cr.items() if q in 'yb' and 0 <= p[0] + 8 + (p[1] + 20) * .5 - (T * 1.6 - 6) < 1.8})
    twin = second(fr, t, walk) if f else plume(d, t, walk)
    body = over(man, cape) if d == 'up' else over(cape, man); front = over(inked(hd), cr)
    if f:                                              # at 3 the crown gives light: the crests of the smoke near it catch it, it swells and sinks
        r = 13 + 1.6 * math.sin(2 * math.pi * T / (12 if walk else N))
        for q in (body, twin): q.update({p: 'y' for p, c in q.items() if c == 'b' and math.hypot(p[0], (p[1] - b + 19) * .9) < r})
    if T != 3: front.update(eyes(fr, 'W', 'b'))
    if walk: ground = shreds(t, {'right': [(-21, -9, 1), (-16, -2, 6)], 'down': [(-15, -13, 2), (13, -9, 7)], 'up': [(1, 9, 1), (-12, 6, 7)]}[d], 6, [-v * .36 for v in SPEED[d]])
    else: front.update(shreds(t, {'right': [(-15, -7, 4)], 'down': [(-18, -10, 2)], 'up': [(-15, -4, 2)]}[d], 12, (-.15, -.8)))
    return Look(*map(clip, (body, twin, front, {}, ground)))
new = turned(dress)
def dress(fr, level, t): return first(fr, t) if level == 1 else new(fr, level, t)
