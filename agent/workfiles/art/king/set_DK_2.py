# set_DK_2.py: four sides: from each side somebody else stands there, with the same two eyes: the heir, an old king, a veiled queen, a soldier
from parts3_DK_1b import *
import copy
FLOATS = True                                         # at level 3 a second person stands clear of him
NAME = 'four sides'
LINE = 'Turn him and somebody else stands there: the heir, an old king, a veiled queen, a soldier, all with the same two eyes.'
LEVELS = ('one boy with four crowns and four collars; the shadow he throws is not his own, it is the one who comes next', 'four robes, four ways to stand and to walk, and the shadow on the grass opens its eyes', 'the shadow turns black, gets up from the grass and walks along beside him, black, with nothing lit but its crown and its eyes')
CROWN = {'heir': {1: '.k....kk....k. ksk..kssk..kok kWsk.ksok.ksok ksskksrrokssok kWssssrrsssouk ksooooooooouuk .kkkkkkkkkkkk.',
              2: '.......kk....... .k....kWsk....k. ksk..kssook..kok kWsk..ksok..ksok kssskksrrokkssok kWssssorrossssok ksrssWssssosrook ksoooooooooooouk .kkkkkkkkkkkkkk.',
              3: '.......kk....... ......kWsk...... .kk..kssook..kk. kWsk..ksok..ksok kssk.kssook.ksok kWsskksrroksssok ksWssssrrsssssok kssrssWssosrsouk ksoooooooooooouk .kkkkkkkkkkkkkk.'},
         'old': {1: '......kk...... ...kkksokkk... ..ksnbsonnok.. .kosbnsonnouk. koskbnsonnkouk ksWsssooooouuk kurouuruuurouk .kkkkkkkkkkkk.',
              2: '.......kk....... ....kkksokkk.... ..kksnbsonookk.. .kosbbnsonnnouk. kosbbnnsonnnnouk ksWsskksokkooouk kssrssoosooroouk kuuouuuouuuouuwk .kkkkkkkkkkkkkk.',
              3: '.......kk....... ......krrk...... ......ksok...... ...kkkksokkkk... ..kssbbsonnook.. .kosbbnsonnnouk. kosbbnnsonnnnouk kWskbnnsonnnkouk ksWsskksokkooouk kssrssorroosrook kuuouuuouuuouuwk .kkkkkkkkkkkkkk.'},
         'queen': {1: '......kk...... ...k.kWsk.k... .k.skksokko.k. kskskssokoskok ksksssrrsosook kWssossoosoouk ksooooooooouuk .kkkkkkkkkkkk.',
              2: '.......kk....... ....k.kWsk.k.... ...kWkksokksk... .k.kskksokkok.k. kskkskksokkokkok ksssssorrososook kWsrssososssrook ksoooooooooooouk .kkkkkkkkkkkkkk.',
              3: '.......kk....... ......kWsk...... ......ksok...... ....k.ksok.k.... ...kWkksokksk... .k.kskksokkok.k. kWkkskksokkokksk kskssksrroksokok ksssssorrossosok kWsrssosososrook ksoooooooooooouk .kkkkkkkkkkkkkk.'},
         'soldier': {1: '..k...kk...k.. .kyk.kyyk.kbk. .kyk.kWbk.kbk. kyybkkybkkybnk ksWssssoooouuk kouokouokouowk .kkkkkkkkkkkk.',
              2: '.......kk....... ..kk..kyyk..kk.. .kyyk.kWbk.kybk. .kWbk.kybk.kybk. kyybbkkybkkybbnk ksWsssssooooouuk ksrskosrokosrkuk kooooouuuuuuuuwk .kkkkkkkkkkkkkk.',
              3: '.......kk....... ......kyyk...... ..k...kWbk...k.. .kyk..kybk..kbk. .kWyk.kybk.kybk. .kWbk.kybk.kybk. kyybbkkybkkybbnk ksWssssssoooouuk ksrskosrokosrkuk kooooouuuuuuuuwk .kkkkkkkkkkkkkk.'}}
WHO = dict(down='heir', right='old', up='queen', left='soldier')
NEXT = dict(heir='soldier', old='heir', queen='old', soldier='queen')
GREY = dict(w='b', u='y', n='b'); STEEL = dict(w='n', u='b', o='y'); INKY = dict(u='n', w='k', o='o')
RED = folds([(0, 0, 'r'), (.16, .12, 'w'), (.22, .18, 'r'), (.38, .32, 'w'), (.46, .4, 'k'), (.52, .46, 'w'), (.62, .6, 'r'), (.76, .74, 'w'), (.9, .88, 'k')])
WINE = folds([(0, 0, 'r'), (.12, .16, 'w'), (.24, .3, 'k'), (.32, .38, 'w'), (.46, .54, 'r'), (.52, .62, 'w'), (.72, .78, 'k'), (.8, .86, 'w')])
VEIL = folds([(0, 0, 'i'), (.07, .05, 'p'), (.2, .16, 'n'), (.3, .26, 'p'), (.42, .42, 'n'), (.62, .62, 'k'), (.7, .72, 'n'), (.84, .84, 'p'), (.9, .9, 'k')])
GOWN = folds([(0, 0, 'p'), (.1, .08, 'n'), (.3, .24, 'k'), (.4, .34, 'n'), (.48, .46, 'w'), (.52, .56, 'k'), (.7, .7, 'n'), (.85, .82, 'k')])
def recol(fr, hair, rest={}): return {p: (hair if fr.part[p] == 'hair' else rest).get(c, c) for p, c in head(fr).items()}
def shut(o, f, on):                                   # lids down
    return {**o, **{p: 'u' if c == 'W' else 'w' for p, c in eyes(f).items()}} if on else o
def plume(fr, t):                                     # the red crest of the soldier's crown: up from the middle blade and down his neck, late on every step
    walk = fr.act == 'walk'; o = {}; w = lambda u: (1.6 if walk else .8) * u * math.sin(2 * math.pi * (t / 6 if walk else t / N) - u * 3); n = 60
    way = ((-1, -26), (-4, -28), (-7, -28), (-9.5, -25), (-10.5, -21), (-10.5, -18 - walk))
    for i in range(n + 1):
        u = i / n; k = min(4, int(u * 5)); v = u * 5 - k; x = lerp(way[k][0], way[k + 1][0], v) - w(u) - 1.5 * walk * u; y = lerp(way[k][1], way[k + 1][1], v) + fr.bob + w(u) * .4; h = .7 + .8 * math.sin(math.pi * min(1, u * 1.1 + .1)) if u < .85 else .8
        nx, ny = (.4, 1) if u < .4 else (1, .3)
        for j in range(-3, 4):
            q = j / 3 * h; o[round(x + nx * q), round(y + ny * q)] = 'e' if j < -1 and .15 < u < .5 else 'r' if j < 1 else 'w'
    return ringed(o)
def top(who, fr, level, t, blink=False, crest=True):              # head, hair or beard or veil, and the crown, of one of the four
    b = fr.bob; dx = -1 if who in ('old', 'soldier') else 0; cr = crown(CROWN[who][level], -16 + b, t, dx=dx)
    if who == 'heir': return over(shut(head(fr), fr, blink), cr)
    if who == 'old':
        h = recol(fr, GREY); h.update({p: c for p, c in h.items()})
        long = ('...... kyyWWk .kyWyWk ..kyWk ...kk', '...... kyyWWk .kyWyWk .kyWWyk ..kyWk ..kyWk ...kk', '...... kyyWWk .kyWyWk .kyWWyk ..kyWyk ..kyWk ..kyWk ...kyk ....k')[level - 1]
        return over(shut(h, fr, blink), rows(0, -12 + b, long), cr)
    if who == 'soldier':
        h = {p: (STEEL if fr.part[p] == 'hair' and (p[0] < 0 or p[1] < -14 + b) else {}).get(c, c) for p, c in head(fr).items()}
        return over(shut(h, fr, blink), rows(-4, -14 + b, 'yyb kyb .kb .kybb ..kkkk'), plume(fr, t) if level == 3 and crest else {}, cr)
    f = at('idle', 'down', 0)
    k = [(-16, -7, 6), (-12, -8, 7), (-9, -9, 8), (-8, -9, 8)]
    v = ringed(cloth(k, VEIL, lambda v: .8 * v * wave(t, 1), b)); face = rows(-4, -14 + b, '.wwwwww. wuuuuuuw wuuuuuuw .uuuuuu. ..uuuu.. ...rr...')
    if level == 3: v.update({(x, y): 'so'[x % 2] if x < 5 else 'uw'[x % 2] for x, y in v if (x, y + 1) in v and v[x, y + 1] == 'k' and (x, y + 2) not in v and v[x, y] != 'k'})
    return over(v, face, shut(eyes(f, 'W', 'k'), f, blink), cr)
GLANCE = {1: '..kuk .kuuk .kouu koWku .koou ..kuu', 2: '..kuk .koou kooou oWkou .koou ..kou'}   # her face over the shoulder: a cheek, then an eye that finds you
def queenback(fr, level, t):                          # she walks away: the veil from behind, a plait with gold rings down the middle, roses at its edge
    b = fr.bob; walk = fr.act == 'walk'; f = level - 1; sw = hang(fr, t, 1.7, .5); n = 0 if walk else clock(t, (0, 0), (8, 1), (10, 2), (15, 1), (17, 0))
    skirt = {1: [(-9, -6, 5), (-6, -6, 5), (-3, -9, 8), (0, -10, 9)], 2: [(-9, -5, 4), (-6, -6, 5), (-4, -10, 9), (-1, -12, 11), (1, -13, 12)], 3: [(-9, -5, 4), (-6, -6, 5), (-4, -9, 8), (-1, -11, 10), (4, -13, 12), (8, -16, 15)]}[level]
    veil = {1: [(-17, -7, 6), (-13, -8, 7), (-9, -9, 8), (-6, -10, 9)], 2: [(-17, -7, 6), (-12, -7, 6), (-9, -9, 8), (-7, -7, 6), (-5, -5, 4), (-2, -6, 5)],
            3: [(-17, -7, 6), (-12, -7, 6), (-9, -9, 8), (-7, -7, 6), (-5, -5, 4), (0, -6, 5), (4, -7, 6)]}[level]
    s = cloth(skirt, RED if level == 1 else GOWN, sw, b); s = biggest(tongues(s, lambda x: 1.4 * (abs(x + .5) / 12) ** 2 + .7 * wave(t, 4 if walk else 1, x / 14), ('w', 'or', 'osr')[f]))
    v = cloth(veil, VEIL, lambda q: sw(q * q) * 1.1, b); v = biggest(tongues(v, lambda x: (2, 3, 4)[f] * (abs(x + .5) / 10) ** 2 + (.6, 1, 1.4)[f] * (1 + wave(t, 4 if walk else 1, x / 9)), ('i', 'ip', 'eip')[f]))
    o = over(ringed(s), ringed(v)); bot = (-5, -1, 2)[f]; w = 0
    for y in range(-13 + b, bot):                     # the plait
        q = (y - b + 13) / 18; m = round(sw(q * q) * .8); k = (y - b) % 4; last = y == bot - 1
        for x, c in zip(range(-2, 2), 'kk' * 2 if last else ('wuwk', 'uwwu', 'wwuk', 'ksok')[k]): o[x + m, y] = c
    if level == 3:
        for x, y in ((-10, 3), (8, 2), (-4, 6), (3, 5), (-7, -1)):     # gold roses sewn into it, each lit in its turn
            m = round(sw(min(1, (y + 17) / 28) ** 2) * 1.1); on = t % N // 5 == abs(x) % 5
            if all((x + m + a, y + c) in s for a in (-1, 0, 1, 2) for c in (0, 1, 2)): o.update({(x + m, y): 's' if not on else 'W', (x + 1 + m, y): 'o', (x + m, y + 1): 'o', (x + 1 + m, y + 1): 'u'})
    if n: o.update(rows(-9 if n == 2 else -8, -14 + b, GLANCE[n]))
    return over(o, move(crown(CROWN['queen'][level], -16 + b, t), -1 if n == 2 else 0, 0))
def swing(px, fr, x0, x1, dy): return {(x, y + (dy if x0 <= x <= x1 and -8 <= y <= -4 else 0)): c for (x, y), c in px.items()}
COAT = {1: '', 2: '..krrrrrrk.. .kkrrssrrkk. knnkrWorknnk kbnnkskknnnk kbnnkokknnkk kbnksskoknkk kookkkkkkook .knnnkknnkk. .kbnnkknnnk.', 3: '.kssrrrrook. kssskrrksouk knskkWokksnk kbnnkkkknnnk kbnnkskknnkk kssssssooouk kookkrrkkook .kbnkrwknkk. .kbnkrwknkk.'}
def body(who, fr, level, t):
    b = fr.bob; walk = fr.act == 'walk'; f = level - 1; q = at(fr.act, fr.dir, t); behind = {}
    if level == 1:                                    # the same boy: black coat, red cape
        bd = {p: ({'u': 'n', 'w': 'k', 'o': 'o'} if fr.part[p] in ('tunic', 'leg') else {}).get(c, c) for p, c in fr.px.items() if p not in headpx(fr)}
        c = {'heir': rows(-6, -11 + b, '.krrrrrrrrk. .krWsrrsook. ..kkrssrkk..'), 'old': rows(-6, -11 + b, '.kWyWk.... kyWyWybk.. .kbybybk..'),
             'queen': {}, 'soldier': rows(-5, -11 + b, '.kyyybk... kyWyyybbk. kybbbbbnk. .kssooouk.')}[who]
        s1 = hang(fr, t, 1.6, .5); s2 = s1 if who in ('heir', 'queen') else lambda v: -abs(s1(v)) - (v if walk else 0)
        cp = cloth({'heir': [(-10, -6, 5), (-7, -8, 7), (0, -9, 8)], 'queen': [(-10, -6, 5), (-7, -8, 7), (0, -9, 8)], 'old': [(-12, -7, -2), (-9, -9, 2), (-4, -9, 3), (0, -11, 3)]}.get(who, [(-11, -6, 0), (-7, -9, 2), (-3, -11, 2), (0, -13, 2)]), RED, s2, b)
        cp = ringed(hemmed(biggest(tongues(cp, fingers(t, walk, (-11, -1, 1), (-1, 10, 1)))), 'w'))
        return (over(cp, bd, c) if who == 'heir' else over(cp, {p: q for p, q in bd.items() if p[1] > -1}) if who == 'queen' else over(cp, {p: q for p, q in bd.items() if fr.part[p] != 'cape' and (p[0] > -2 or p[1] > -1)}, c)), behind
    sw = hang(fr, t, 2, .6)
    if who == 'heir':
        cp = cloth([(-10, -6, 5), (-8, -8, 7), (-3, -9 - f, 8 + f), (1 + f, -10 - 2 * f, 9 + 2 * f)], RED, sw, b)
        cp = biggest(tongues(cp, fingers(t, walk, *(((-13, -4, 2), (-4, 4, 2), (4, 13, 2)) if level == 2 else ((-16, -8, 3), (-8, 8, 2), (8, 16, 3)))), ('o', 'uo')[f - 1]))
        s = STRIDE[t % 6] if walk else 0; c = grid(COAT[level], -6, -2); c = swing(swing(c, fr, -6, -4, -(s > 0)), fr, 3, 5, -(s < 0))
        c = {(x, y + (b if y < -4 else 0)): v for (x, y), v in c.items()}
        return over(ringed(cp), feet(fr), c), behind
    if who == 'old':                                  # bent under his years: the back is higher than the shoulder, small dragging steps
        s2 = lambda v: -abs(sw(v)) * .7 - (1.5 * v if walk else 0)
        k = [(-15, -6, -2), (-13, -9, 0), (-10, -10, 3), (-5, -9, 4), (0, -10 - f, 4)] + ([(3, -19, 3)] if level == 3 else [(1, -12, 4)])
        c = cloth(k, WINE, s2, b); c = biggest(tongues(c, fingers(t, walk, *(((-15, -5, 1.5), (-5, 6, 1.5)) if level == 2 else ((-23, -12, 2), (-12, -5, 3), (-5, 5, 2)))), ('o', 'uo')[f - 1]))
        fur_ = rows(-10, -13 + b, '.kyyWk..... kyWWyWyk... kbyWWyWWyk. .kbybyyWyyk ..kkbbybbk. ....kkkkk..') if level == 2 else rows(-11, -14 + b, '..kyyWk..... .kyWWyWyk... kyWkWWyWWyk. kbyWWykWyWyk .kbyyWyyWyk. ..kbbybkyyk. ....kkbbbk.. ......kkk...')
        s = STRIDE[t % 6] // 2 if walk else 0; arm = rows(-2 + s, -7 + b, 'kwwk krwk kssk .kok ..k.')
        ft = {p: c_ for p, c_ in feet(fr, -1).items()}
        return over(ringed(c), ft if level == 2 else {}, arm, fur_), behind
    if who == 'queen':                                # a small waist, a wide skirt, and she does not step: she glides
        c = cloth([(-9, -6, 5), (-6, -5, 4), (-3, -7 - f, 6 + f), (1 + f, -9 - f, 8 + f)], GOWN, lambda v: sw(v) * .6, b)
        lap = cloth([(-10, -9, 8), (-6, -10, 9), (-4, -10, 9)] if level == 2 else [(-10, -9, 8), (-6, -10, 9), (-1, -11, 10), (4, -15, 14)], VEIL, sw, b)
        lap = biggest(tongues(lap, fingers(t, walk, *(((-12, -5, 3), (-5, 5, 3), (5, 12, 3)) if level == 2 else ((-18, -9, 4), (-9, 9, 3), (9, 17, 4)))), ('p', 'ip')[f - 1]))
        c = biggest(tongues(c, fingers(t, walk, (-12, -4, 1.6), (-4, 4, 1.6), (4, 12, 1.6)), ('sr', 'osr')[f - 1]))
        bod = rows(-5, -9 + b, 'kkpkrrkpkk knkrWrrknk knkrrrwknk .kpkrwkpk. ..kssook.. .kpkkkknk.')
        return over(ringed(lap), ringed(c), bod), behind
    s2 = lambda v: -.7 * abs(sw(v)) - (2 * v if walk else 0)  # the soldier (drawn to the right, turned over): straight back, square cape, he stamps
    c = cloth([(-10, -6, 0), (-8, -7, 1), (-3, -9 - (f < 2), 0), (0, -10 - (f < 2) * 2, -1)] + ([(2, -14, -4)] if level == 3 else []), RED, s2, b); c = hemmed(c, 'o' if level == 2 else 's', 1)
    lg = {p: {'u': 'b', 'w': 'n', 'r': 'n', 'o': 'b'}.get(q_, q_) for p, q_ in fr.px.items() if p[1] >= -4 and p[0] > -4 and fr.part[p] != 'cape'}
    tr = rows(-3, -10 + b, '.kyyybk. kyWyybbk kybyybnk kyyybbnk .kssook. .kybbnk. .kbkbnk.')
    s = STRIDE[t % 6] // 2 if walk else 0; arm = rows(-3 + s, -5 + b, 'kybk kybk kook .kk.')
    pl = rows(-6, -11 + b, '..kyyyk.. .kyWyybk. kyWyybbnk ksssooook kybbbbnk. .kkkkkk..') if level == 2 else rows(-7, -12 + b, '...kyyyk... .kkyWyybk.. kyyWyybbbk. kWyyybbbnnk kssssooouuk .kybbbbnnk. ksssoouuk.. .kkkkkkk...')
    return over(ringed(c), lg, tr, arm, pl), behind
def nod(who, fr, t):                                  # each has his own way to stand: the heir draws himself up, the queen bows her head, the soldier stamps
    return 0 if fr.act == 'walk' else {'heir': -(t % N in range(8, 14)), 'queen': t % N in range(12, 17), 'soldier': t % N == 17}.get(who, 0)
def one(who, fr, level, t, blink=False, crest=True, away=True):
    if who == 'queen': fr = copy.copy(fr); fr.bob = 0       # she glides: no step lifts her
    if who == 'queen' and away: return queenback(fr, level, t)
    hd = top(who, fr, level, t, blink, crest)
    if who == 'old' and blink: hd = move(hd, 1, 1)          # he nods off
    bd = body(who, fr, level, t)[0]
    hd = move(hd, 0, nod(who, fr, t))
    if fr.act == 'idle' and who == 'soldier' and t % N in (15, 16): bd = {**{p: c for p, c in bd.items() if not (p[1] >= 0 and p[0] > 0)}, **{p: ('k' if p[1] == -1 else c) for p, c in bd.items() if p[1] == -1 and p[0] > 0}}
    return over(bd, hd)
SHADE = dict(s='o', o='u', u='w', w='k', r='w', y='b', b='n', n='k', e='r', i='p', p='n', W='y')
DIM = dict(SHADE, w='w', n='n')
FAR = dict(heir=(-18, -9), old=(-18, -9), queen=(-18, -10), soldier=(-18, -10))   # clear of him, a step further back: grass between the two
def other(who, fr, out, t, u, black=0):                        # the next one, all in black: 0 he lies on the grass as the king's shadow, 1 he stands beside him; (his px, his eyes)
    d = {'heir': 'down', 'queen': 'up'}.get(who, 'right'); f = at(fr.act, d, (t - 2) % N); q = one(who, f, 1 if who == 'heir' else 2, (t - 2) % N, crest=False, away=False); m = nod(who, f, (t - 2) % N)
    n = at(fr.act, 'down', (t - 2) % N); m2 = nod('heir', n, 0); g = one('heir', n, 1, 0, crest=False, away=False); X0 = -1 if d == 'right' else 0      # all four stand up as a man seen from the front, head, neck, cape: a black profile is a lump; the crown is his own
    q = {**{p: 'k' for p in g if p[1] > -17 + n.bob}, **{(x - X0 - (d == 'right'), y): c for (x, y), c in q.items() if y <= -17 + m}}
    if u < .5: q = dict.fromkeys(g, 'k')                     # flat on the grass only a crown with points is a crown
    ey = move(eyes(n), 0, 0); top_ = min(y for _, y in q); px = {}
    lean, tall = .42 * (1 - u), .96 + .04 * u; dx, dy = out[0] * u - 10 * (1 - u), out[1] * u; to = lambda x, y: (round(x + dx + lean * y), round(y * tall + dy))
    for Y in range(round(top_ * tall + dy) - 1, round(3 * tall + dy) + 1):
        y = round((Y - dy) / tall)
        for X in range(-33, 24):
            c = q.get((round(X - dx - lean * (Y - dy) / tall), y))
            if c and (u >= .5 or not (-11 <= y <= -10 and not -7 <= round(X - dx - lean * (Y - dy) / tall) <= 6)): px[X, Y] = c if y <= -17 + m and c in 'soWyb' else 'k'
    if u < .5:
        for _ in (0, 1): px.update({(x + 1, y): 'k' for x, y in list(px) if (x + 1, y) not in px and ((x + 2, y) in px or (x + 3, y) in px) and any((x + 1 + a, y + 1) in px for a in (-1, 0, 1)) and any((x + 1 + a, y - 1) in px for a in (0, -1, -2)) and y > -14})
        return {p: 'k' if black else 'n' for p in px}, {to(*p): 'W' for p in ey}
    for x, y in list(px):                             # a thin edge of light down his left side
        if px[x, y] == 'k' and (x - 1, y) in px and (x - 2, y) not in px and y > out[1] * u - 11: px[x, y] = 'n'
    return ringed({p: c for p, c in px.items() if p[0] > -33}), {to(*p): c for p, c in ey.items()}
def slide(t, a, b, n=8):                              # 0 behind him .. 1 clear of him: he starts slowly, comes, settles, and goes the same way back
    u = min(1, max(0, min(t - a, b - t) / n)); return u * u * (3 - 2 * u)
PRINT = dict(old=('wwwww .wwkw', '.w.ww'), soldier=('kw.kw kw.kw', '.w..w w..w.'))
PETAL = ('rr. erw', '.rr rw.', 'r. rw .w', 'rw')
def dress(fr, level, t):
    d = fr.dir; who = WHO[d]; f = at(fr.act, 'right', t) if d == 'left' else fr; walk = fr.act == 'walk'; b = fr.bob; back, glow, ground = {}, {}, {}
    px = one(who, f, level, t, t % 24 in (13, 14) if who != 'old' else t % 24 in range(12, 18) and not walk)
    if level > 1 and f.dir == 'right': ground = prints(f, t, lambda a: PRINT[who][a > .7], 6)
    l = NEXT[who]; u = 0 if level < 3 else 1 if walk else slide(t, 2, 22); out = FAR[who]; back, ey = other(l, f, out, t, u, level == 3)
    if level == 1 or level == 2 and not walk and not 6 <= t <= 19: ey = {}
    if level < 3: ground, back = {**ground, **back, **ey}, {}
    elif u < .5: back.update(ey)
    else:
        back.update(ey); ground = {**ground, **{(x + round(out[0] * u), y + round(out[1] * u)): 'n' for x in range(-7, 8) for y in range(-1, 3) if (x / 7.5) ** 2 + ((y - .5) / 2) ** 2 <= 1 and (x + y) % 2}}
    if level == 3:
        if who == 'queen':                            # petals off her rose
            for x, t0, s in ((-13, 0, 1), (12, 9, -1), (-10, 16, 1)):
                k = (t - t0) % N
                if k < 11: glow.update(rows(round(x + s * 2 * math.sin(k * .7)), round(-14 + k * 1.5), PETAL[k // 2 % 3 if k < 9 else 3]))
        if who == 'soldier' and (walk and t % 6 < 3 or not walk and t in (18, 19, 20)):     # his nailed boots strike sparks
            k = t % 6 if walk else t - 18; glow.update(rows(2 + 2 * k, -1 - 2 * k, ('.s sW os', 's. .s u.', 'o. .u')[k])); glow.update(rows(-6 - 2 * k, -k, ('s. Ws', '.s o.', 'u.')[k]))
        if who == 'old':                              # cold breath
            k = t % 12
            if k < 8: glow = rows(7 + k, -12 + b - k // 3, ('Wy', 'WW yW', '.WW WWy .yb', '.Wy yWW .by', 'y.W .yy', 'y.y ..b', '.y b.', 'b')[k])
    q = done(Look(px, back, glow=glow, ground=ground))
    return turnq(q) if d == 'left' else q
