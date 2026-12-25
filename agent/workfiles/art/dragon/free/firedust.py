"""firedust: his red dust is fine as flour, and it burns.
1 the sheet off his mane catches at its far end and burns down like paper; 2 a furnace: glowing jaws and breast, burnt blade tips; breathes a low bank of dust over the grass, claps his teeth, the fire runs through it
3 the storm as it is, he black before it, then the whole of it takes fire from the ground up and tears away over him"""
import red
from red import *

red.SIDE[2]['rest'].update(neck=[(3, -19.5, 4.7), (6, -23, 3.9), (7.5, -25.5, 3.5)], head=(5, -30), horn=[(10, -28, 1.9), (3, -32, 1.6), (-3, -33.5, 1), (-5, -36.5, .4)], tips=[(-27, -19), (-26, -11), (-19, -4)], root=(-2, -16.5), wrist=(-12, -20), mane=.95)
red.FRONT[2]['rest'].update(head=-31, horn=[(4, 2, 1.8), (10, .5, 1.6), (15, -1.5, 1.1), (17, -5.5, .4)], tips=[(25, -11), (22, -4), (16, -2)], wrist=(14, -21), mane=.45)

red.SIDE[2].update(low=dict(trunk=[(-8, -11.5, 4), (-4, -15.5, 4.7), (1, -20, 6)], neck=[(1, -21, 5.2), (2, -26, 4.3), (3, -29.5, 3.6)], head=(0, -34), horn=[(5, -32, 1.9), (-3, -34, 1.6), (-9, -34, 1), (-12, -36.5, .4)], root=(-4, -18), wrist=(-14, -24), tips=[(-28, -26), (-28, -16), (-21, -7)], mane=.4),
    breathe=dict(trunk=[(-8, -11.5, 4), (-3, -14.5, 4.4), (3, -17, 5.2)], neck=[(3, -18, 4.6), (7, -20, 3.8), (10, -20.5, 3.4)], head=(8, -25), horn=[(13, -23, 1.9), (6, -28, 1.6), (0, -31, 1), (-1, -34.5, .4)], root=(-2, -17), wrist=(-13, -25), tips=[(-29, -27), (-29, -16), (-22, -7)], mane=1.2),
    up=dict(tail=[(-9, -11, 3.7), (-15, -10, 3.1), (-20, -9, 2.4), (-25, -13, 1.6), (-26, -19, .8)], trunk=[(-8, -11.5, 4), (-3, -15.5, 4.6), (2, -20, 5.5)], neck=[(2, -21, 4.7), (5, -26, 3.9), (7, -28.5, 3.5)], head=(5, -34), horn=[(10, -32, 1.9), (3, -36, 1.6), (-3, -37.5, 1), (-5, -40.5, .4)], root=(-2, -19), wrist=(-13, -28), tips=[(-28, -33), (-31, -22), (-26, -11)], mane=1.35, far=1))
red.FRONT[2].update(low=dict(head=-35, sh=(8.5, -20, 4.2), wrist=(16, -25), tips=[(27, -16), (25, -7), (18, -4)], mane=.3), breathe=dict(head=-26, wrist=(17, -26), tips=[(29, -20), (28, -10), (20, -5)], mane=1.1),
    up=dict(head=-34, sh=(8, -19.5, 3.8), wrist=(18, -28), tips=[(30, -31), (31, -19), (25, -8)], mane=1.3, tail=[(5, -9, 3), (13, -7, 2.6), (21, -8, 1.9), (24, -15, .8)]))
BREATH, CLAP, LIT = 59, 75, 77
red.KEYS[2][:] = [(46, 'rest', ease), (56, 'low', ease), (57, 'low', ease), (61, 'breathe', snap), (69, 'breathe', ease), (74, 'low', ease), (76, 'rest', snap), (79, 'up', snap), (87, 'up', ease), (98, 'rest', ease)]
red.KEYS[3][-2:] = [(130, 'up', ease), (143, 'rest', ease)]; red.GRIN[3] = (107, 131)

# he grows up: 1 a whelp (big skull, short snout, big eyes and paws, buds for horns, stubs for wings), 2 half grown (all leg and neck, lean, wings too long for him), 3 a young adult, red.py's own build
red.AGE.update({1: (.86, .86, .84), 2: (.9, .93, .82)}); red.PAWS[1] = '.kkkk.\nkrrrmk\nksrsmk\nkskskk'
red.YOUTH.update({1: dict(horn=.5, wing=1, arm=1, tail=.72, neck=.75, mane=.95, blade=.85, claw=0, seat=((0, 0), (0, 0))), 2: dict(horn=.8, wing=.95, arm=1, tail=1, neck=1.12, mane=.85, blade=.85, seat=((0, 0), (0, 0)))})
red.FRONT[2]['up'].update(horn=[(4, 2, 1.8), (10, 0, 1.6), (15, -4, 1.1), (17, -10, .4)], mane=1.1)
red.SIDE[1]['rest'].update(wrist=(-8, -24), tips=[(-19, -20), (-19, -13), (-14, -8)]); red.SIDE[1]['low'].update(wrist=(-8, -21), tips=[(-19, -14), (-18, -8), (-13, -5)]); red.SIDE[1]['up'].update(tips=[(-24, -31), (-26, -21), (-19, -12)])
red.FRONT[1]['low']['head'] = -24; red.FRONT[1]['rest'].update(head=-30.5, wrist=(12, -23), tips=[(20, -16), (19, -9), (14, -7)]); red.FRONT[1]['up'].update(tips=[(26, -24), (26, -14), (19, -9)])
red.HEADS[1, True] = ('''
...kkkkkk......
.kkrrrrrrk.....
krrrrrrrrrk.kk.
krrrkkrrrrrkrrk
krrrkekkrrrrrrk
kmrrkeekrrrrrkk
kmrrrkkrrrmkskk
kmmrrrrwkkksk..
.kmmrrksk..kk..
.kkwjjjkkksk...
...kkwjjjjk....
.....kkkkk.....''', '''
.......kk.kkk..
..kkkkkrrkrrrk.
.krrrrrrrrrrrrk
krrrkkrrrrrrrkk
krrrkekkrrrkkk.
krrrkeekrkkksk.
kmrrrkkrmksk...
kmmrrrmkksk....
kwmmrrkkk.kkk..
.kwmjjkwwkksk..
..kwwjjjjjjk...
...kkkkkkkk....''')
red.HEADS[1, False] = ('''
...kkkkkk...
.kkrrrrrrkk.
krrrrrrrrrmk
krrrrrrrrrmk
kkkrrrrrrkkk
kekkrrrrkkek
keeekrrkeeek
.kkekrrkekk.
..kkrrrrkk..
..krkrrkmk..
..ksrrrrsk..
...kjssjk...
....kkkk....''', '''
...kkkkkk...
.kkrrrrrrkk.
krrrrrrrrrmk
krrrrrrrrrmk
kkkrrrrrrkkk
kekkrrrrkkek
keeekrrkeeek
.kkekrrkekk.
.kkrkrrkrkk.
.ksrrrrrrsk.
.kskskksksk.
.kwkkkkkkwk.
.kjkkwwkkjk.
..kjssssjk..
...kkkkkk...''')
red.HEADS[2, True] = ('''
....kkkk........
..kkrrrrk....kk.
.krrrrrrkkkkkrrk
.krrkkkrrrrkrrkk
kmrrkeEkrrrrrrrk
kmmrrkkrrrrmkskk
kwmmrrrwkkkwksk.
.kwmmrkssk.kkk..
.kwwjjjksk.kskk.
..kwwjjjkkkskjk.
...kkkwwjjjwkk..
......kkkkkk....''', '''
......kkk.kkkk..
...kkkrrkkrrrrk.
.kkrrrrrrrrrkrk.
.krrkkeEkrrrrrmk
.krrrrkkrrrkkkk.
.kmrrrrrrmkkssk.
.kmmrrrmkssk.kk.
.kwmmrmkksk.....
.kwwmjjkkwkkskk.
..kwwjjjkkwwskk.
...kkwwjjjjjjjk.
.....kkkwwwkkk..
........kkk.....''')
red.HEADS[2, False] = ('''
...kkkkkk...
.kkrrrrrrkk.
krrrrrrrrrmk
krkkrrrrkkmk
kmekkrrkkewk
.kmeEkkEewk.
.kmkrrrrkwk.
..kmrrrrwk..
..kmrrrmwk..
..ksrrrmsk..
.kskrrrrksk.
.ksrrrrmwsk.
.kskkrrkksk.
..krkrrkmk..
..ksrrrrsk..
...kswwsk...
...kjjjjk...
....kkkk....''', '''
...kkkkkk...
.kkrrrrrrkk.
krrrrrrrrrmk
krkkrrrrkkmk
kmekkrrkkewk
.kmeEkkEewk.
.kmkrrrrkwk.
.kkrkrrkwkk.
.ksrkrrkmsk.
.kskrrrrksk.
.kskskksksk.
.kwkkkkkkwk.
.kwkwwwwkwk.
..kjkwwkjk..
..kjsjjsjk..
...kjjjjk...
....kkkk....''')
def shrunk(put, k):
    """what he throws off is thrown as far as he is big"""
    return lambda px, x, y, up=0: put(px, x * k, y, up * k)

plain = red.wing
def wing(px, q, root, wrist, tips, wide, bow, far=False, s=1, turned=False):
    """level 2: the ends of his blades are char, a seam of ember eats on in them"""
    o = {}; plain(o, q, root, wrist, tips, wide, bow, far, s, turned)
    if q.lv == 2:
        for i, (x, y) in enumerate(tips):
            glow = 'o' if wave(q.t, 4, i * .3 + far * .2) > -.5 and not far else 'u'
            for (a, b), c in list(o.items()):
                d = math.hypot(a - x * s * K[0], b - y * K[1])
                if c in 'rw' and d < 7: o[a, b] = 'w' if d < 5.6 else glow
    px.update(o)
red.wing = wing
def at_head(px, q, p):
    if q.lv != 2: return
    if q.side:
        x, y = round(round(p.head[0]) * K[0]), round((round(p.head[1]) - q.h) * K[1])
        for i, j, c in ((8, 6, 's'), (9, 6, 'o'), (10, 6, 'o'), (9, 7, 'o'), (10, 7, 'o')): px[x + i, y + j] = c
    else:
        y = round((round(p.head) - q.h) * K[1])
        for i, j, c in ((4, 13, 'o'), (7, 13, 'o'), (4, 15, 'o'), (5, 15, 's'), (6, 15, 's'), (7, 15, 'o')): px[i - 6, y + j] = c
def at_body(px, q, p):
    """level 2 draws breath: the fire climbs behind his breast, seam after seam"""
    if q.lv != 2: return
    hot = lambda j: bump(q.t, 48 + j * 2, 51 + j * 2, 60 + j * 2, 68 + j * 2); tone = lambda h, i=0: 's' if h > .75 and 0 <= i <= 1 else 'o'
    if q.side:
        N = crv([(p.trunk[-1][0] + 1, p.trunk[-1][1] + 5, 5.5)] + p.neck)
        for j in range(4):
            x, y, r = N[round((.06 + .24 * j) * (len(N) - 1))]; h = hot(j); x, y = round((x + r * .2) * K[0]), round((y + r * .1 - q.b) * K[1])
            for i in range(5 if h > .6 else 3 if h > .2 else 0):
                for m in (0, 1):
                    if px.get((x + i, y + i // 2 + m)) in tuple('rwu'): px[x + i, y + i // 2 + m] = 's' if h > .7 and i in (1, 2) else 'o' if not m or h > .7 else 'u'
    else:
        sy = p.sh[1] - q.b
        for j, y in enumerate(list(range(round((sy + 5) * K[1]), round(-6 * K[1]), 3))[::-1]):
            h = hot(j)
            if h > .2: px.update({(x, y): tone(h, x + 1) for x in range(-3, 3) if h > .6 or -3 < x < 2})
AT.update(head=at_head, arm=lambda px, q, p: at_body(px, q, p), body=lambda px, q, p: q.side or at_body(px, q, p))

def shade(px, q):
    """level 3 stays black until the fire has torn off over him"""
    if q.lv != 3 or not STAMP + 2 <= q.t < STAMP + 32: return
    line = mix(40, -40, ease(q.t, STAMP + 20, STAMP + 32))
    for k, c in px.items():
        if k[0] + k[1] * .3 < line - 8 and c in 'rwus': px[k] = {'r': 'w', 'w': 'k', 'u': 'w', 's': 'u'}[c]
red.shade = shade
def body(px, q):
    red.GRIN[2] = (59, CLAP) if q.t < CLAP + 3 else (CLAP + 3, 90); red.body(px, q)

def mend(o, small=5):
    """loose crumbs of a colour take the colour beside them, loose crumbs of the whole go"""
    for piece in islands(o):
        if len(piece) < small: [o.pop(c) for c in piece]
    for tone in sorted(set(o.values())):
        for piece in islands([c for c in o if o[c] == tone]):
            if len(piece) < 3:
                near = [o[e] for x, y in piece for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if e in o and o[e] != tone]
                if near: o.update(dict.fromkeys(piece, max(sorted(near), key=near.count)))
    return o
def tongues(x0, x1, tall, t, seed, foot=None, hot=0., cell=(3.4, 10), cut=0.):
    """fire as one sheet: white at its foot, sand, orange, a last rim of red, soot at the tips; tall(x): how high it stands there now; foot(x): from where up; cut: how far it has gone out, it breaks up from its thin places"""
    o = {}; t = t // 2 * 2
    for x in range(x0, x1 + 1):
        h = tall(x); f = foot(x) if foot else 0
        if h < 2: continue
        for up in range(max(0, int(f)), int(f + h * 1.3) + 2):
            v = (up - f) / h; n = (.75 - max(0, v - .9)) * grain((x + v * 2.2 * math.sin(t * .5 + x * .16)) / cell[0], (up - t * 1.9) / cell[1], seed) + .25 * grain(x / 1.9, (up - t * 2.6) / 6, seed + 5)
            d = 1.02 - v + (n - .5) * 1.75 * (.35 + .65 * min(1, v * 1.6)) + hot - 2.6 * max(0, v - .8)
            if d > cut: o[x, -up] = 'W' if d > max(1.3, cut + 1) else 's' if d > max(.9, cut + .62) else 'o' if d > cut + .34 else 'r' if d > cut + .1 else 'w'
    return mend(o, 12)
def singe(o, d, seed, wide=1.):
    """a sheet of dust burns like paper: d(x, up) is how many px behind the edge of the fire a place lies; ember, white heat, soot, nothing"""
    r = {}
    for (x, y), c in o.items():
        v = d(x, -y) + (grain(x / 4, y / 4, seed) - .5) * 6
        if v < 5.5 * wide: r[x, y] = c if v < -1.4 * wide else 'o' if v < 0 else 's' if v < 1.3 * wide else 'o' if v < 2.3 * wide else 'w' if v < 3.4 * wide else 'k'
    return mend(r, 4)
FLAKE = ({(0, 0): 'k', (1, 0): 'k', (1, 1): 'w', (2, 1): 'k'}, {(0, 1): 'k', (1, 1): 'k', (2, 0): 'w'}, {(0, 0): 'w', (1, 0): 'k', (0, 1): 'k'}, {(0, 0): 'k', (1, 0): 'k', (2, 0): 'w'})
def flakes(put, q, rows, y=4):
    """soot sinks, turning, lies a while and is gone: rows (frame, x, height)"""
    for j, (at, x, up) in enumerate(rows):
        a = (q.t - at) % LOOP; h = up - .75 * a; hot = a < 7
        if a < 60 and h > 0: put({k: 'o' if hot and c == 'w' else c for k, c in FLAKE[(j + a // 5) % 4].items()}, x + 2.5 * math.sin(a * .32 + j) - a * .08, y, h)
        elif a < 60 and h > -7: put({(0, 0): 'k', (1, 0): 'k', (2, 0): 'w'}, x + 2.5 * math.sin(up / .75 * .32 + j) - up / .75 * .08, y)
def embers(put, q, rows, y=4, g=.17):
    """a spark of burning dust thrown up: a hot head, a tail that points back along its way; rows (frame, x, height, vx, vu)"""
    for at, x, up, vx, vu in rows:
        a = (q.t - at) % LOOP
        if a > 13: continue
        px, h, lies = fly(a, vx, vu, g, up)
        if lies: lies < 4 and put({(0, 0): 'u', (1, 0): 'w'}, x + px, y); continue
        up1 = vu - g * a; s = 1 if vx > 0 else -1; tail = (0, 1) if up1 > .8 else (-s, 0) if up1 > -.6 else (0, -1); put({(0, 0): 'W' if a < 4 else 's', tail: 's' if a < 4 else 'o', (tail[0] * 2, tail[1] * 2): 'o'}, x + px, y, h)

def burst(put, q):
    """level 1: red's sheet off the mane; from its far end the fire eats it back to his neck"""
    a = q.t - 15
    if not 0 <= a < 22: return
    k = snap(a, 0, 4); fade = ease(a, 6, 22) * .6; foot = (lambda x: max(17, 25 + x * .7)) if q.side else (lambda x: 33 - abs(x) * .75); c, w = (-7 - a * .5, 8 + 12 * k) if q.side else (-a * .3, 7 + 14 * k)
    thick = lambda x, up: 1.3 - (abs(x - c) / w) ** 2.6 - (max(0, up - foot(x)) / ((5 + (22 if q.side else 19) * k) * (1 - .5 * fade))) ** 2.2 - .5 * fade if up > foot(x) - 9 else 0
    K1 = red.AGE[1][0]; o = torn((-30, 26, 55), lambda x, up: thick(x / K1, up / K1), -.5 - .4 * ease(a, 0, 14), (9, 3.6), a * .8, 9 + q.side, 0); edge = mix(56, 18, clamp((a - 3) / 16)) if q.side else mix(61, 28, clamp((a - 3) / 16))
    o = singe(o, (lambda x, up: (up * .8 - x * .75) / K1 - edge) if q.side else (lambda x, up: (up - x * .3) / K1 - edge), 3, .85); o and put({(x, y + 3): c for (x, y), c in o.items()}, 0, -3)

def bank(put, q, near):
    """level 2: the dust he breathes out, a low bank that rolls over the grass to both sides, then the fire that runs through it, and its soot"""
    t = q.t; a = t - BREATH
    if not 0 <= a < 46: return
    x0 = 25 if q.side else 0; k = snap(a, 2, 15); lo, hi = x0 - (x0 + 38) * k - 1, x0 + (38 - x0) * k + 1; y = 9 if near else 4; high = (8.5 if near else 16) * snap(a, 1, 9)
    ran = lambda x: t - LIT - abs(clamp((x + 33) / 66) * 66 - 33 - x0) / (62 if q.side else 38) * 8 - 1.6 * (noise(x // 4, 7, near) - .5)
    puff = lambda x: high * ((.3 + 1.45 * grain(x / 7 + a * .07, a * .07, 21 + near)) if near else (.5 + grain(x / 8 + a * .06, a * .05, 21))) + 5 * math.exp(-(min(abs(x - lo - 6), abs(x - hi + 6)) / 5) ** 2) * (1 - ease(a, 8, 18)) - high * .8 * ease(a, 6, 14) * (1 - clamp(min(x - lo, hi - x) / 14)) ** 1.5
    hem = lambda x: 4.5 * grain(x / 5, 3, 51 + near)
    if t < LIT + 11:
        thick = lambda x, up: 1.5 - (up / max(1, puff(x))) ** 2.6 - 1.1 * clamp(1 - min(x - lo, hi - x) / 5) - (up < hem(x)) if ran(x) <= 0 and lo < x < hi else 0
        o = torn((-37, 37, 30), thick, -.8, (9, 4.2), a * .5, 14 + near, .9)
        o = {(x, v): 'u' if c == 'r' and -v > puff(x) * (.72 + .5 * grain(x / 6 - a * .07, v / 3, 12)) else c for (x, v), c in o.items()}
        for piece in islands(o) if t > LIT else ():
            if len(piece) < 45: [o.pop(c) for c in piece]
        if near: o = {**{(x, v - 1): 'w' for x, v in o if (x, v - 1) not in o and grain(x / 4, a * .1, 3) > .55}, **o}
        o and put(o, 0, y)
    def tall(x):
        r = ran(x)
        if r < -1: return 0
        top = (11 if near else 21 if q.side and x > 14 else 34) * (.5 + .75 * grain(x / 7, 2, 31 + near) + .22 * grain(x / 3.4, t // 2 * .3, 33)) * (1 if q.side else .6 + .5 * min(1, abs(x) / 22))
        return top * snap(r, -1, 3) * (1 - ease(r, 5, 12)) * (1 - clamp((abs(x) - 28) / 9))
    if LIT + 5 <= t:
        low = lambda x: max(0, ran(x) - 7) * 1.5 + hem(x)
        o = torn((-37, 37, 46), lambda x, up: 1.3 - abs((up - low(x)) / (12 if near else 20) - .5) ** 2 * 4 - 1.05 * ease(ran(x), 6, 17) - .9 * clamp((abs(x) - 27) / 9) if ran(x) > 4 and up > low(x) else 0, -1.1, (11, 3.6), -a * .9, 24 + near, 0)
        o and put(recolour(o, r='w', w='k'), 0, y)
    if t >= LIT - 1: o = tongues(-38, 38, tall, t, 40 + near, hem); o and put(o, 0, y)
def breath(put, q):
    """level 2: out of his jaws, narrow and fast, it tears open as it falls and goes over into the bank"""
    a = q.t - BREATH
    if not 0 <= a < 12: return
    head, last = snap(a, -2, 3), ease(a, 4, 12); o = {}
    for x in range(20, 39) if q.side else range(-24, 25):
        for up in range(0, 24):
            if q.side: dx, dy = x - 20, 18 - up; far = math.hypot(dx, dy) / 23; turn = math.atan2(dy, max(.1, dx)) - .42 - .6 * far
            else: dx, dy = x, 15 - up; far = math.hypot(dx * .75, dy) / 17; turn = math.atan2(dx, max(.1, dy)) * .55
            if dx < 0 and q.side or dy < -1 and not q.side or not last <= far <= head: continue
            n = .7 * grain(turn * 8, far * 2.6 - a * .7, 71) + .3 * grain(x / 2.5, up / 2.5 - a, 72); m = 1.5 - (abs(turn) / (1.05 - .35 * far)) ** 2.4 - .55 * far - .8 * clamp(1 - (head - far) / .3) * (head < 1) + (n - .5) * 2.7
            if m > .5 or far < .22: o[x, -up] = 'u' if n > .56 else 'r' if n > .4 else 'w'
    o and put(mend(o, 5), -2 if q.side else 0, 5, 0)
STRIKE = ('.........so..|s......Wso...|.sW...Wso....|..sWWWWs.....|oWWWWWWWWWso.|..sWWWs......|.sW..sWs.....|.o.....Wso...|.........o...', '..........o..|o.......so...|.s.....W.....|.............|os.......Wsso|.............|.s.....W.....|o.......so...|..........o..')
def spark(put, q):
    """his teeth strike, once; the spark drops into the dust"""
    a = q.t - CLAP
    if 0 <= a < 3: o = {}; grid(o, STRIKE[a > 1].replace('|', '\n'), -3, -4); put(o, 21 if q.side else -1, 6, 27 if q.side else 19)
    if 1 <= a < 3: put({(0, 0): 'W', (1, 0): 'W', (0, -1): 's', (1, -1): 's', (0, -2): 's', (0, -3): 'o', (0, -4): 'o'}, 22 if q.side else 0, 8, 13 - a * 5)

def powder(put, q):
    """level 3: red's storm, whole, then the fire climbs it from the ground, stands, and tears away upward"""
    a = q.t - STAMP
    if not 0 <= a < 40: return
    k = snap(a, 0, 5); mid = -5 * ease(a, 5, 30); off = heavy(a, 19, 36) * 46; rise = heavy(a, 9, 16) * 70
    crest = lambda x: (44 * k + 15 * k * math.exp(-((x + 14) / 12) ** 2) + 12 * k * math.exp(-((x - 21) / 9) ** 2)) * (1 - .1 * ease(a, 9, 16))
    if rise < 66:
        thick = lambda x, up: 1.25 - (abs(x - mid) / (16 + 26 * k)) ** 3.2 - (up / (crest(x) + 1)) ** 2.4 - .5 * max(0, 3 - up) * noise(x // 3, 1)
        o = torn((-38, 38, 55), thick, -.3 - .75 * ease(a, 0, 20), (15, 5), a * .8 if a < 8 else 6.4 + (a - 8) * 1.1, 4 + q.side, 0); o = singe(o, lambda x, up: rise - up, 6, 1.4) if rise else o; o and put(o, 0, -1)
    if a > 20:
        low = lambda x: 4 + (a - 20) * 1.9 * (.7 + .6 * grain(x / 6, 1, 78)); o = torn((-37, 37, 54), lambda x, up: 1.42 - abs((up - low(x)) / 30 - .5) ** 2 * 4 - 1.05 * ease(a, 24, 39) - .9 * clamp((abs(x - mid) - 26) / 10) - 1.2 * clamp((up - crest(x) * .8 + 2) / 9) if up > low(x) else 0, -1.1, (14, 4), -a * .9, 25 + q.side, 0)
        o and put(recolour(o, r='w', w='k'), 0, -2)
    if rise > 4:
        side = lambda x: 1 - clamp((abs(x) - 24 + 9 * (grain(x / 3.2, q.t // 2 * .22, 80) - .5)) / 14) ** 2
        foot = lambda x: off * (.6 + .8 * grain(x / 5, 1, 77)) + 3.5 * grain(x / 4, 2, 79)
        o = tongues(-38, 38, lambda x: min(rise, crest(x) * .95, 58 - foot(x)) * side(x), q.t, 60 + q.side, foot, .12, (4.2, 15), 1.5 * ease(a, 20, 34)) if a < 34 else {}; o = {c: v for c, v in o.items() if c[1] > -56}; o and put(o, 0, -1)

LICK = ('.o|so', '...o|.so.|Wso.', '....r.|..oo..|.ssor.|Wsso..', '...r..|.o..or|..soo.|.Wso..|.o....', '..o...|....r.|..oow.|..ow..|......', '...w..|..kw..|......|......|......', '..kw.|.kww.|..w..|.....|.....|.....|.....', '...kk.|..ww..|......|......|......|......|......|......|......')
def lick(put, q):
    """level 2 at rest: he breathes out, a small flame licks from each nostril and goes off as a rag of soot"""
    for at in (6, 34, 112):
        a = (q.t - at) % LOOP // 3
        if a >= len(LICK): continue
        rows = LICK[a].split('|')
        for s in (1,) if q.side else (1, -1): o = {}; grid(o, '\n'.join(rows), 0, 1 - len(rows), s < 0); put(o, 21 if q.side else 3 * s + (s > 0) - 1, 5, 27 + q.h if q.side else 17 + q.h)

SOOT = {2: ([(83, 30, 22), (85, -8, 24), (86, 12, 18), (88, -30, 20), (89, -20, 27)], [(82, 26, 20), (83, -26, 22), (85, 14, 26), (86, -15, 25), (88, 33, 16)]), 3: ([(126, -30, 44), (128, 26, 40), (130, 6, 50), (132, -14, 48), (134, 32, 30)], [(126, 30, 42), (128, -28, 44), (130, -6, 52), (132, 16, 48), (134, -34, 30)]), 1: ([(23, -26, 30), (27, -22, 26), (31, -14, 26)], [(23, 12, 38), (27, -17, 36), (31, 17, 26)])}
CHAR = [(-29, 3, 4, 81), (-17, 9, 5, 80), (3, 10, 4, 79), (17, 8, 5, 80), (30, 4, 4, 82)]
def flat(put, q):
    red.flat(put, q)
    if q.lv == 2 and LIT <= q.t < 140:
        for j, (x, y, n, at) in enumerate(CHAR):
            o = dyed(n, 1 - ease(q.t, 116 + j * 4, 126 + j * 4), j + 3) if q.t >= at else None; hot = ease(q.t, 90, 116)
            o and put({(i, v): 'k' if (i, v - 1) in o else 'o' if noise(i, j, 3) > hot else 'w' for i, v in o}, x, y)
EMBER = {1: ([(22, -20, 34, -.5, .5), (24, -14, 38, -.7, .9), (27, -8, 40, .3, 1)], [(21, -4, 50, -.6, .6), (24, 6, 46, .8, .8), (27, -10, 42, -.8, .7)]),
    2: ([(77, 28, 8, .3, 2.6), (78, 20, 8, -.4, 3), (80, 8, 6, .5, 2.7), (82, -12, 14, -.5, 2.9), (84, -26, 12, -.3, 2.7)], [(78, 6, 6, .5, 2.4), (79, -8, 6, -.6, 2.6), (81, 20, 10, .5, 2.9), (82, -24, 10, -.3, 3), (84, 31, 8, .1, 2.6)]),
    3: ([(118, -26, 6, -.3, 3.2), (119, 28, 6, .2, 3), (124, -34, 30, 0, 1.4), (125, 24, 36, .4, 1.6), (127, 2, 44, -.6, 1.2), (129, -18, 42, -.4, 1.4)], [(118, 28, 6, .2, 3.2), (119, -28, 6, -.2, 3), (124, 33, 30, .1, 1.4), (125, -26, 36, -.3, 1.6), (127, -4, 46, .7, 1.1), (129, 16, 42, .5, 1.4)])}
def under(put, q):
    if q.lv == 1: burst(put, q)
    if q.lv == 2: bank(put, q, 0)
    if q.lv == 3: powder(put, q)
def over(put, q):
    put = shrunk(put, red.AGE[1][0]) if q.lv == 1 else put
    if q.lv == 1: dust(put, q)
    if q.lv == 2: lick(put, q); breath(put, q); bank(put, q, 1); spark(put, q)
    if q.lv == 3: stamp(put, q)
    flakes(put, q, SOOT[q.lv][not q.side]); embers(put, q, EMBER[q.lv][not q.side])
