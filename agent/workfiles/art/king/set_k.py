# set_k.py: the golden mane: his hair is the second cape and grows through the crown
from parts_k import *
NAME = 'the golden mane'
LINE = 'His hair turns to gold and grows with him, braided and heavy, until it falls over the purple cape as a second one.'
LEVELS = ('dark blond hair to the shoulders, a plain crown of five points, a short purple cape', 'gold to the waist, two braids with rings in front, one thick braid down his back, a taller crown with stones',
    'a mane to the ground that lifts and burns bright at its ends, two thick braids in front, sparks come off it')
C1 = ''' ..k....kk....k..
 .ksk..kssk..kok.
 .kskkkksokkkkok.
 .kssoksspoksouk.
 ksssossipossoouk
 ksWsssooooossouk
 .kksssoiposoukk.
 ...kkkkkkkkkk...'''
C2 = ''' .......kk.......
 .k....kWsk....k.
 ksk..ksssok..kok
 ksk.kkkpikkk.kok
 kssksokppkoskkok
 ksoksssksosskouk
 kssossssoosssouk
 ksWspissspiosouk
 ksssppsoopposouk
 .kksssooooooukk.
 ...kkkkkkkkkk...'''
C3 = ''' .......kk.......
 ......kWsk......
 .k...ksssok...k.
 ksk..kspiok..kok
 ksok.ksppok.ksok
 ksskkkssokkkksuk
 .kssksksskoksuk.
 .ksoosskoosoouk.
 kssspissspisoouk
 ksWsppsooppsosuk
 ksssssooooosoouk
 .kksssspioooukk.
 ...kkkkppkkkk...
 ......kkkk......'''
S1 = ''' ...k....kk...k..
 ..ksk..ksok.kok.
 ..kskkkksokkkok.
 ..kssossoossouk.
 .ksssspisspsoouk
 .kWsssooooosoouk
 ..kksssoooooukk.
 ....kkkkkkkkk...'''
S2 = ''' ...k....k....k..
 ..ksk..ksk..kok.
 ..ksk.kssok.kok.
 ..kskkkspokkkok.
 .kssoskppksosouk
 .kssosssoosssouk
 .ksWspisspiosouk
 .ksssppsoppoosuk
 ..kksssooooosuk.
 ....kkkkkkkkkk..'''
S3 = ''' ....k...........
 ...ksk..kk......
 ..kssk.kWsk..k..
 ..ksok.ksok.kok.
 ..ksskkspiokkok.
 .kssoksppoksouk.
 .ksssossssoosouk
 .ksWspisspiosouk
 .ksssppsoppoosuk
 .kssssooooooosuk
 ..kkssssooooukk.
 ....kkkkkkkkk...'''
def crown(fr, level):
    d = fr.dir
    if d in ('down', 'up'):
        c = hang((C1, C2, C3)[level - 1], -8, -16 + (level == 3) if d == 'down' else -15)
        return move(swap(c, 'pi', 'uo') if d == 'up' else c, 0, fr.bob)
    c = move(hang((S1, S2, S3)[level - 1], -8, -16), 0, fr.bob); return mirror(c) if d == 'left' else c
GOLD = {1: ('s', 'u'), 2: ('s', 'u'), 3: ('s', 'u')}
def head(fr, level):
    a, b = GOLD[level]; h = headpx(fr); o = {}
    for (x, y), c in h.items():
        if fr.part[x, y] == 'hair' and c in 'uw':
            low = y - fr.bob >= -15
            c = (a if c == 'u' else b) if not low else c if level == 1 else {'u': 's', 'w': 'u'}[c] if abs(x + .5) > 4.6 or y - fr.bob == -15 else 'w'
        o[x, y] = c
    return o
def clothes(fr):                                                 # his own trunk, hands and legs in midnight blue, the scarf in purple
    h = headpx(fr); o = {}
    for q, c in fr.px.items():
        if q in h: continue
        o[q] = {'r': 'p', 'u': 'b', 'w': 'n'}.get(c, c) if fr.part[q] in ('cloth', 'tunic') else c
    return o
def braid(x, y0, y1, sw, a='s', b='u', m='o', rings=(), wide=4):
    P = {3: (a + a + b, a + m + b, 'wbw'), 4: (a + a + m + b, a + m + b + b, 'w' + b + b + 'w'), 6: (a + a + 'w' + 'w' + m + b, m + a + a + m + b + b, 'w' + m + a + b + b + 'w')}[wide]; o = {}
    for i, y in enumerate(range(y0, y1 + 1)):
        d = round(sw(i / max(1, y1 - y0))); r = P[i % len(P)]
        if y1 - y < 2: r = r[1:-1] if y1 - y == 1 else r[1:2]
        s = (wide - len(r)) // 2
        for j, c in enumerate(r): o[x + d + s + j, y] = c
        for k in rings:
            if y == y0 + k or y == y0 + k + 1:
                for j in range(wide): o[x + d + j, y] = 'Wsou'[min(3, j * 4 // wide)] if y == y0 + k else 'pppn'[min(3, j * 4 // wide)]
    return o
PURPLE = [(0, 0, 'p'), (.12, .1, 'i'), (.2, .2, 'p'), (.42, .36, 'n'), (.5, .44, 'p'), (.72, .66, 'n'), (.78, .74, 'p'), (.86, .86, 'n')]
def mane(level): a, b, c = {1: 'uws', 2: 'suo', 3: 'suo'}[level]; return [(0, 0, a), (.14, .1, b), (.22, .16, a), (.42, .3, c), (.5, .38, a), (.6, .5, b), (.68, .58, a), (.8, .74, c), (.9, .86, b)]
def tips(n, deep, ph=0.): return lambda u: deep * abs(((u * n + ph) % 1) * 2 - 1)
def dress(fr, level, t): return finish(_dress(fr, level, t))
def _dress(fr, level, t):
    d, b = fr.dir, fr.bob
    if d == 'left':
        q = _dress(at(fr.act, 'right', t), level, t); z = [mirror(p) for p in (q.behind, q.body, q.front, q.glow, q.ground)]
        z[1] = {**z[1]}; return Look(z[1], z[0], z[2], z[3], z[4])
    walk = fr.act == 'walk'; sw, late = swing(fr, t, 2), swing(fr, t, 2.4, 1.2, .55, 1, -.12); hd, cr = head(fr, level), crown(fr, level); body = put(clothes(fr), hd); back, front, glow, ground = {}, {}, {}, {}
    if d == 'down':
        w = (9, 9, 9)[level - 1]
        cape = cloth(span([(-10, -6, 5), (-6, -w, w - 1), (-1, -w - level // 2, w - 1 + level // 2)], b, sw), PURPLE, 0); back = ink4(cape)
        if level == 1:
            back = put(back, ink4(cloth(span([(-15, -8, 7), (-7, -9, 8)], b, swing(fr, t, .8)), mane(1), 0, (), tips(4, 2)))); front = {}
        else:
            L = cloth(span([(-15, -8, 7), (-10, -9 - (level == 3), 8 + (level == 3)), ((-4, 2)[level - 2], *((-9, 8), (-12, 11))[level - 2])], b, late), mane(level), 0, (), tips(6, 3, .2 * wave(t))); back = put(back, ink4(L)) if level == 3 else put(back, ink4(L))
            B = ((-7, -3, 1.2, 0, (5,)),) if level == 2 else ((-7, 0, 1.4, 0, (4, 9)), (4, -4, 1.4, .1, (4,)))
            for x, n, a, f, rg in B: front.update(ink4(braid(x, -11 + b, n, swing(fr, t, a, phase=f), rings=rg, wide=3)))
            front = {q: c for q, c in front.items() if q not in hd or q[1] > -11 + b}
        front.update({(x, y + b): c for (x, y), c in rows(-3, -10, 'ksWsok .kppk.').items()} if level > 1 else {})
    elif d == 'up':
        w = (8, 9, 9)[level - 1]; back = {}
        cape = ink4(cloth(span([(-11, -5, 4), (-7, -8, 7), (level - 1, -w - 1 - (level == 1), w + (level == 1))], b, sw), PURPLE, 2))
        hem = (-7, -4, 2)[level - 1]; hw = (7, 8, 10)[level - 1]
        H = cloth(span([(-15, -6, 5), (-11, -7, 6), (hem, -hw, hw - 1)], b, late), mane(level), 1, (), tips((3, 4, 6)[level - 1], 3, .15 * wave(t)))
        body = put({q: c for q, c in clothes(fr).items() if q[1] > -3}, cape, hd, ink4(H)); body = put(body, {q: c for q, c in hd.items() if q[1] < -14 + b})
        if level > 1: front = ink4(braid(-3 if level == 3 else -3, -14 + b, (0, 5)[level - 2], late, rings=((8,), (5, 12))[level - 2], wide=6))
    else:
        w = level; drag = (lambda v: -(2 + level) * v ** 1.3) if walk else (lambda v: -.5 * level * v)
        cape = cloth(span([(-11, -6, 1), (-6, -8, 0), (level // 2, -9 - level // 3, 0)], b, sw, drag), PURPLE, 1); back = ink4(cape)
        arm = ink4(stroke([(-1, -8 + b), (-1 + (fr.i % 6 in (0, 1, 5)) * walk, -5 + b), ((0, 2, 2, 0, -2, -2)[fr.i % 6] if walk else 0, -3 + b)], 2.4, 2, 'bbn'))
        hx = ((0, 2, 2, 0, -2, -2)[fr.i % 6] if walk else 0); arm = put(arm, {(hx, -2 + b): 'o', (hx + 1, -2 + b): 'o', (hx - 1, -2 + b): 'k', (hx + 2, -2 + b): 'k', (hx, -1 + b): 'k', (hx + 1, -1 + b): 'k'})
        hem = (-8, -3, 3)[level - 1]; hw = (3, 5, 9)[level - 1]
        H = cloth(span([(-16, -8, -3), (-11, -8 - level // 2, -3), (hem, -7 - hw, -3)], b, late, (lambda v: drag(v) * 1.2)), mane(level), 0, (), tips((2, 3, 4)[level - 1], 3, .15 * wave(t)))
        front = put(arm, ink4(H)); front = {q: c for q, c in front.items() if q not in hd or hd[q] == 'k' or q[0] < -4}
        if level > 1: front.update(ink4(braid(-3, -12 + b, (-2, 1)[level - 2], late, rings=((6,), (5, 10))[level - 2], wide=3)))
    front = put(front, cr)
    if level > 1:
        A = put(back, body, front); G = glint({q: c for q, c in A.items() if q in cr or level == 3}, t, 's', wide=2 + (level == 3)); glow.update({q: c for q, c in G.items() if q[1] < -13 or level == 3})
    if level == 3:
        X = {'down': [(-13, -3, 0), (12, -5, 7), (-11, -9, 13), (11, -12, 19)], 'up': [(-12, -3, 0), (11, -5, 7), (-10, -9, 13), (10, -12, 19)], 'right': [(-15, -3, 0), (-12, -8, 6), (-17, -1, 12), (-10, -13, 18)]}[d]
        glow.update(sparks(t, X))
        ground = shine(t, fr)
    return Look(body, back, front, glow, ground)
