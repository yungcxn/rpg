# set_DK_o3.py: the bargain, both halves whole: the prince in wine and gold, the other one in violet cloth and black glass; standing the claw creeps over to the prince and his own hand throws it back
from parts3_DK_h3 import *
NAME = 'the bargain, two in one'
LINE = 'Half of him is the prince, half is somebody else. When he stands still the claw reaches over for the other half, and his own hand throws it back.'
LEVELS = ('split down the middle: a violet coat, a black glove that twitches', 'half the crown is black glass, the glove is a claw, its cape is torn and late', 'the other half has outgrown him: an arm down to the grass, a blade of glass on the shoulder; it goes for his throat. The prince has a train of red and white.')
GOLD = {1: '.....kk kk..kWs kWk.kss kWskkss kWsskso kssWsWs ksWsWrr kssossw .koooou ..kkkkk', 2: '.....kk ....kWs kk..kWs kWk.kss kWskkss kWsskso kssWsWs ksWsWrr kssossw .koooou ..kkkkk', 3: '.....kk ....kWs ....kWs kk..kWs kWk.kss kWk.kss kWskkss kWsskso kssWsWs ksWsWrr kssossw .koooou ..kkkkk'}
DARK = {1: 'k...... pk..k.. ik.kik. pk.kpk. inkkpk. epkipnk ipnppnk innipnk epppink ipnnpk. kkkkk..', 2: 'k...... pk...k. ik..kik ipk.kpk enk.kpk ipkkink inkkipk epnkpnk ipnpipk innpipk epppink innnnpk kkkkkk.',
        3: 'k....... pk...... ik....k. ipk..kik enk..kpk ipk.kink innkkipk epnkipnk ipnpinpk innpipnk epppiepk innnnnpk pkpkpkk. kkkkkk..'}
def crown(level, b, d):
    low = -16 + b; g, k = grid(width(GOLD[level]), -7, low), grid(width(DARK[level]), 0, low); pl = lambda q: {p: 's' if c == 'r' else c for p, c in q.items()}
    if d == 'down': return over(g, k)
    if d == 'up': return over(turn(pl(g)), turn(k))
    near, far = (g, k) if d == 'right' else (k, g)     # in profile the near half is seen whole, the points of the far one stand up behind it
    n = over(turn(pl(near)), near) if d == 'right' else over(turn(near), near); m = {p: c for p, c in over(turn(far), far).items() if p[1] < low - 4}
    return move(over(move(m, 1, 0), n), -1 if d == 'right' else 0, 0)
FACE = {'o': 'p', 'u': 'n', 'w': 'k', 'W': 'e', 'k': 'k', 'r': 'k'}
def other(fr, px, dark):                              # which px of the head are his
    e = eyes(fr, 'e', 'k'); return {p: (e.get(p) or FACE.get(c, c)) if dark(*p) else c for p, c in px.items()}
CLAW = {'down': ('.kkk. knpik kpnpk kiknk .k.k.', '.kkkk. knppik kpnnpk kikpik kekiek k.kk.k', '.kkkkk. kinppik kpnnnpk kikpkik kikikik kekekek k.k.k.k'),
        'left': ('.kkk.. keipk. .knnpk keiipk .kkkk.', '.kk.... keikk.. .kiipk. kkknnpk eiiippk kkknppk .keiipk ..kkkk.', '.kkk..... keiikk... .kkiipkk. .kkknnppk keiiinppk .kkkknppk ..keiippk .keikkkk. ..kk.....')}
BRIGHT = {'down': 'ksWk kook .kk.', 'grab': '.kkk kWok kook .kk.'}
def reach(t, act): return 0. if act == 'walk' else ease(t, 4, 11, 14, 17)       # slow over, a moment, thrown back
def seamx(y, t, r, level): return crack(y) - (round(r * (0, 1, 2)[level - 1]) if y > -11 else 0)
def darkcape(keys, sw, b, t, n, deep, back=False):
    q = cloth(keys, folds([(0, 0, 'k'), (.16, .1, 'n'), (.3, .2, 'k'), (.5, .4, 'p'), (.62, .5, 'n'), (.72, .6, 'k'), (.9, .84, 'p')] if not back else [(0, 0, 'n'), (.14, .1, 'k'), (.34, .26, 'p'), (.46, .38, 'n'), (.56, .5, 'k'), (.74, .7, 'n'), (.84, .8, 'k'), (.93, .92, 'p')]), sw, b)
    return hemmed(tongues(q, n, deep, t), 'iei', 1)
TRUNK = {1: '..kssopikk.. .krrsopkknk. .krrsopkkpk. .krwsopkknk. .krrsopkkpk. .kosospnink. .krwropkknk. .krwwopnkpk. ..kkkkkkkk..',
         2: '..ksWspnkikk .kssWspnikkk krrsssppkknk .krrsoiknpkk .krwsopkpnkk .kososnkpkkk .krrwopnpnkk .krwwonkknk.',
         3: '..kWWspnkikk .ksWWspnikkk .krsWsppkkkk .krsWoiknpkk .krsWspkpnkk .koWssnkpkkk .krrsopnpnkk .krwwonkknk.'}
SLEEVE = ('rw', 'Wy', 'Wy')
SPIKE = '.......kk.. ......kek.. ......kipk. .....keipk. .....kipnk. ....keipnk. ....kipnk.. ...keipnk.. ...kipnk... ..kkpnk.... ..kkkk.....'
def dress(fr, level, t):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; f = level - 1; late = at(fr.act, 'right' if d == 'left' else d, (t - 1) % N); r = reach(t, fr.act)
    sw, sl = hang(fr, t), hang(late, t - 1.6, 2.0, 1.); hd = head(fr); cr = crown(level, b, d); st = STRIDE[t % 6] if walk else 0; sd = STRIDE[(t - 1) % 6] if walk else 0
    grip = 11 <= t % N <= 16 and not walk and f; ground, front = {}, {}
    if d in ('down', 'up'):
        side = (lambda q: q) if d == 'down' else turn
        lo = (0, 1, 2)[f]; red = cloth([(-10, -5, -1), (-8, -7, -1), (-4, -8, -1), (lo, (-8, -9, -10)[f], -1), *([(4, -16, -2)] if f == 2 else [])], folds([(0, 0, 'r'), (.3, .25, 'w'), (.45, .4, 'r'), (.75, .72, 'w')] if d == 'down' else [(0, 0, 'r'), (.25, .2, 'w'), (.4, .35, 'r'), (.7, .66, 'w'), (.85, .82, 'r')]), sw, b)
        red = hemmed(red, 'so' if f < 2 else 'Ws', 1); red = hemmed(red, 'o', 1, 1) if f else red
        dk = darkcape([(-10, 0, 5), (-8, 0, 7 + f), (-4, 0, 8 + 1.5 * f), (0, 1 - (d == 'up'), 9 + 2.5 * f), (2 + 2 * f - (f == 2), 1 - (d == 'up'), 9 + 3.5 * f)], sl, b, t, 2 + (f > 0), 2 + f, d == 'up')
        neck = {(x, y): 'k' for x in range(-4, 4) for y in (-12 + b, -11 + b)} if d == 'up' else {}; cape = over(neck, inked(side(dk)), inked(side(red))); legs_ = over({p: c for p, c in feet(fr).items() if (p[0] < 0) == (d == 'down')}, {p: {'u': 'n', 'w': 'k', 'o': 'p'}.get(c, 'k') for p, c in feet(late).items() if (p[0] >= 0) == (d == 'down')})
        hd = other(fr, hd, (lambda x, y: x > crack(y) - 1) if d == 'down' else (lambda x, y: x < -crack(y)))
        spikes = {}
        if f == 2: spikes = side(rows(5, -17 + b, SPIKE))
        if d == 'down':
            c = grid(width(TRUNK[level]), -6, -2); c = {(x, y + (b if y < -4 else 0)): v for (x, y), v in c.items()}
            for y in range(-10 + b, -2):              # what the claw wins the seam gives up
                z = seamx(y, t, r, level)
                for x in range(z, 0): c[x, y] = 'p' if (x + y) % 3 else 'n'
                c[z, y] = hue(y, t, r > .5)
            rest = [(6, -9 + b), ((8, 9, 13)[f], (-6, -6, -8)[f]), ((7, 9, 14)[f], (-5, -4, -3)[f] + (sd > 1) - (sd < -1))]; over_ = [(6, -9), (6, -6), ((3, 2, 2)[f], (-6, -7, -9)[f])]
            P = mixp(rest, over_, r); up = r > .45; h = CLAW['left' if up else 'down'][f]; shake = [0, 1, -1, 1, 0][min(4, max(0, t % N - 17))] if not walk and 17 <= t % N < 22 else 0
            da = arm([(x, y) for x, y in P[:2]] + [(P[2][0] + shake, P[2][1])], 'nk' if f < 2 else 'pk', h, (-4 - f, -2) if up else (-1 - (f > 1), 1))
            br = [(-7, -9 + b), (-8, -7), (-8, -5 - (st > 1) + (st < -1))]; gr = [(-7, -9), (-7, -6), ((-4, -3, -4)[f], (-5, -5, -7)[f])]; g = ease(t, 9, 12, 16, 20) if f and not walk else 0
            ba = arm(mixp(br, gr, g), SLEEVE[f], BRIGHT['grab' if g > .6 else 'down'], (0, 0) if g > .6 else (-1, 1))
            body = over(cape, legs_, c, hd, cr); s = {(crack(y), y): hue(y, t, r > .5) for y in range((-10, -20, -20)[f] + b, -10 + b) if (crack(y), y) in body}
            body = over(body, s, spikes); front = over(da, ba)
        else:
            s = {(-1 - crack(y), y): hue(y, t, r > .5) for y in range(-19 + b, lo) if y < -16 + b and f or y > -11}
            el = inked({(x, y): 'p' if x == -9 - f else 'n' for y in range(-8, -3) for x in (-9 - f, -8 - f)}) if f else {}
            body = over(el, legs_, cape, spikes, hd, cr, s)
        if f and walk: ground = prints(fr, t, lambda a: 'k.k.k kpkpk .kkk.' if a < .4 else 'k.k.k .pkp.' if a < .75 else '.k.k. ..p..', 6, ((0, 3 if d == 'down' else -3),))
        return done(Look(body, {}, front, {}, ground))
    # in profile: the near half whole, the far cape longer behind it, the far hand comes round his front
    debt = d == 'left'; mine = other(fr, hd, lambda x, y: True) if debt else hd; mine = turn(mine) if debt else mine; cr = turn(cr) if debt else cr; pull = 2.5 if walk else 0
    s1 = lambda q, a: (lambda v: -abs(q(v)) * .8 - pull * v * a); k = lambda q: [(-10, -4, 0), (-8, -5, 0), (-4, -6, -1)] + q
    red = hemmed(hemmed(cloth(k([((-2, 1, 2)[f], (-8, -11, -12)[f], -2)]), folds([(0, 0, 'w'), (.15, .15, 'r'), (.45, .4, 'w'), (.6, .55, 'r')] if f else [(0, 0, 'r'), (.4, .35, 'w')]), s1(sw, 1), b), ('o', 'so', 'Ws')[f], 1), 'wo'[f > 0], 1, 1)
    if f and not debt:                                # the prince's own riches: a gold edge down the front of the cape, at 3 a lining of white
        for y in range(-7 + b, 3):
            xs = [x for x, z in red if z == y]
            if xs: red[max(xs), y] = 's' if y % 3 else 'o'; red.update({(max(xs) - 1, y): 'W'} if f == 2 else {})
        red = hemmed(red, 'W', 1, 2) if f == 2 else red
    vio = darkcape(k([(0, -8 - 2 * f, -2), (2 + f, -11 - 4 * f, -4)]), s1(sl, 1.3), b, t, 2 + (f > 0), 2 + f, True)
    ft = {p: c for p, c in feet(at(fr.act, 'right', t)).items()}; ft = {p: {'u': 'n', 'o': 'p', 'w': 'k', 'r': 'n'}.get(c, c) for p, c in ft.items()} if debt else ft
    chest = grid('.kipkk knkkpk knkipk kkiknk knkkpk kieiek knkkpk knnkpk .kkkk.' if debt else '.kWsok krsWsk krrsok krwrsk krrwok kosook krrwrk kwrrrk .kkkk.', -2, -2); chest = {(x, y + (b if y < -4 else 0)): c for (x, y), c in chest.items()}
    g = ease(t, 9, 12, 16, 20) if f and not walk else 0; sx = sd if debt else st
    dr, br = [(-1, -9 + b), (-2, -6), (-1 + sx, -4)], [(-1, -9 + b), (-2, -7), (-1 + sx, -5)]
    up = r > .45
    if debt:
        near = arm(mixp(dr, [(-1, -9), (1, -6), (3, (-6, -7, -8)[f])], r), 'nk' if f < 2 else 'pk', turn_(CLAW['left'][f]) if up else CLAW['down'][f], (-2, -2) if up else (-2, 1)); far = arm([(4, -7), (5, -7 + (f > 1) * -1)], SLEEVE[f], '.kk kWk kok .kk') if g > .5 else {}
    else:
        near = arm(mixp(br, [(-1, -9), (0, -6), (3, -6)], g), SLEEVE[f], BRIGHT['down'], (-1, 1) if g < .5 else (0, -1)); far = rows((-1, -2, -3)[f] + round(3 * (1 - r)), (-10, -11, -12)[f], CLAW['left'][f]) if up else arm(mixp([(3, -8 + b), (7, -7), (7 + sd * .6, -4 + (sd > 1) - (sd < -1))], [(3, -9), (8, -9), (7, -8)], min(1, r / .45)), 'pk', CLAW['down'][2], (-1, 1)) if f == 2 else {}
    sp = rows(-13, -16 + b, turn_(SPIKE)) if f == 2 and debt else rows(-4, -11 + b, '.kkkk.. kWWsok. kWsoouk ksoouk. .kkkk..') if f == 2 else {}
    body = over(inked(vio), ft, inked(red) if not debt else inked({p: c for p, c in red.items() if p[1] < -3}) if 0 else {}, chest, mine, cr); front = (over(near, sp, far) if up else over(far, near, sp)) if not debt else over(far, near, sp)
    if debt: body = over(body, {})
    if f and walk: ground = prints(at(fr.act, 'right', t), t, lambda a: 'k.k.k kpkpk .kkk.' if a < .4 else 'k.k.k .pkp.' if a < .75 else '.k.k. ..p..', 6, ((0, 3),))
    q = Look(body, {}, front, {}, ground); q = done(q)
    return Look(*(turn(getattr(q, n)) for n in ('body', 'behind', 'front', 'glow', 'ground'))) if debt else q
def turn_(g): return ' '.join(r[::-1] for r in g.split())
