# set_DK_o2.py: the bargain, all debt: the whole man is a case of black glass; standing it cracks open down the middle and the prince shines out, walking it is shut
from parts3_DK_h3 import *
from parts_g import turned
NAME = 'the bargain, paid'
LINE = 'The debt has taken all of him: a king of black glass. When he stands still he cracks open, and the prince inside looks out.'
LEVELS = ('black glass up to his chin, his face is still his own', 'the glass has closed over his face; when it opens, his own eyes look out', 'a crown of tall black glass, a cape of long shards; what shines out of him lights the grass')
GOLD = '......kk...... .....kWsk..... .....kssk..... .kk..kWok..kk. kWsk.kssk.ksok kssk.kWok.kook .kssksWosksok. .kWssWrosssok. .kssssrrossok. .koWsosWosouk. ..kkkkkkkkkk..'
GOLDB = GOLD.replace('r', 's')
GLASS = {1: '......kk...... .....kWsk..... .....kssk..... .kk..kWok..kk. kynk.kssk.knpk kbnk.kWok.kkpk .kbnksWoskkpk. .kbnkWroskkpk. .knkssrrosknk. .kkiosWosoikk. ..kkkkkkkkkk..',
         2: '........kk........ .......kWnk....... .......kynk....... ..kk...kynk...kk.. ..kyk..kynk..kpk.. ..kyk.kkynkk.kpk.. ..kynkkyynnkkpnk.. ..kybkybynnpkpnk.. ...kybybynnppnk... ...kybbkynnkpnk... ...kbbnkbnnkpnk... ...kbnnkbnkkpnk... ....kkkkkkkkkk....',
         3: '........kk........ .......kWnk....... .......kWnk....... .......kynk....... kk.....kynk.....kk kWk...kkynkk...kek kyk...kyynnk...kpk kynk.kkyynnkk.kpnk .kyk.kWkynnkpkkpk. .kybkkykynnkpkppk. .kybnkykynnkpkpnk. ..kybkybynnppkpk.. ..kybbybynnppnpk.. ...kybbkynnkppk... ...kbbnkbnnkpnk... ....kkkkkkkkkk....'}
FRONT = {1: (-10, '.....kkybkkk ....kybnkkbk ...kybnkkkbk ...kbnkkknbk ...kbnkknnbk ...kbkknnkbk ....kbknkkbk ....kkbkkkbk ......kbkkbk .......kkbkk .........kk.'),
         2: (-11, '........kkkkk ......kkybbnk .....kyybbnnk ....kyybbnnkk ....kybbnkkkn ...kkkbnkkknn ...kybkkkknnk ..kyybnkkknnk ..kybbnkknnkk .kyybnkkknnkk .kybbnkkbnkkk kyybnkkkybnkk kybnkkkkkbnkk kkkkk..kkkkkk'),
         3: (-14, '..kk......... ..kWk........ ..kyk........ ..kyyk..kkkkk ..kyybkkybbnk ..kkybbkybbnn ...kybbkbbnnk ...kkkkkknnkk ...kyybnkkkkn ..kyybnkkkbnk ..kybbnkkkbnk ..kybbnkkybnk .kyybnkkkybnk .kybbnkkybbnk .kybnkkkybnkk kyybnkkkybnkk kybnkkkkybnkn kkkkk..kkkkkn')}
BACK = {1: (-11, '...kkkkkk ..kybnkkk .kybnkkkb .kbnkkkbk .kbnkkkbk .kbnkkbnk kybkkkbkk kbnkkbkkn kbnkkbknk kbkkbnknk kkkkbnknk ...kbnnkk ...kkkkkk'),
        2: (-11, '........kkkkk ......kkybbnk .....kyybbnnk ....kyybbnnkk ....kybbnkkkn ...kkkbnkkknn ...kybkkkknnk ..kyybnkkknnk ..kybbnkknnkk .kyybnkkknnkk .kybbnkkbnkkk kyybnkkkybnkk kybnkkkkkbnkk kkkkkkkyybnkn ......kkkkkkk'),
        3: (-14, '..kk......... ..kWk........ ..kyk........ ..kyyk..kkkkk ..kyybkkybbnk ..kkybbkybbnn ...kybbkbbnnk ...kkkkkknnkk ...kyybnkkkkn ..kyybnkkkbnk ..kybbnkkkbnk ..kybbnkkybnk .kyybnkkkybnk .kybbnkkybbnk .kybnkkkybnkk kyybnkkkybnkk kybnkkkkybnkn kkkkkkkyybnkn ......kkkkkkk')}
HORN = '.kk.... kWyk... .kyyk.. .kybnk. ..kybnk ..kybbn'    # from the side the splinter that stands off his shoulder
SIDE = {1: (-13, -10, '.......kkkkkkk..... .......kbnkybnk.... ......kybkkbnkpk... ......kbnkybkkpk... ......kbnkbnknpk... .....kybkkbknnpk... .....kbnkkbnknpk... .....kbkkybkknpk... ....kybkkbnkkkpk... ....kbkkkbnkkpk.... ....kkk..kkkkk.....'),
        2: (-13, -10, '........kkkkkkkk... .......kybnkybnkk.. ......kybnkkbnkkpk. ......kbnkkybnkkpk. .....kybnkkbnkkkpk. .....kbnkkkbnkknpk. ....kybnkkybkknnpk. ....kbnkkkbnknnkpk. ...kybkknkbkknkkpk. ..kybnknkkkknkkkpk. .kybnnnkkbkkkkkpk.. kkbnkkk.kkkkkkkk... .kkk...............'),
        3: (-19, -11, '..............kkkkkk..... ............kkkWybnkkk... ...........kybkWybnkknk.. ...........kbnkybnkkknpk. ..........kybnkkbnkkknpk. ..........kbnkkkkbkknnpk. .........kybnkkkybknnkpk. ........kybnkkkkbnknkkpk. .......kybnkkknybnkkknpk. ......kybnkkknkbnkkknkpk. ....kkybnkkknkkbnkkknkpk. ..kkybnnkkknkkybnkkkkpkk. kkybnnkkknkkkkbnkkkkkpk.. kbbkkkkkkkkbnkkkkkkkkkk.. kkk......kkkk............')}
MASK = {'down': 'knnnkkkkknpk kbnnkkkkknpk kbnkkkkkkkpk knnkkkkkknpk .knkkkkkknk. .kknkkkknkk.', 'up': 'knnnkkkkknpk kbnnnkkkknpk kbnnkkkkkkpk .knnkkkkkpk. ..kkkkkkkk..'}
COAT = 'kksWsokk ksrWorsk krrsorrk krrWowrk krrsowrk koosooik krrsowrk krwWowrk krrsowrk kwwoowwk'
OPEN = (0, 1, 1, 2, 2) + (3,) * 11 + (2, 1) + (0,) * 6      # slow open, long look, quick shut
VEIN = {'down': {2: [], 3: [[(5, -5), (7, -3), (8, 0)]]}, 'up': {2: [], 3: [[(5, -5), (7, -3), (8, 0)]]}, 'right': {2: [[(2, -6), (0, -5), (-1, -2)]], 3: [[(2, -7), (0, -5), (-1, -2)]]}}
SLIM = 'kwssok. kwrrsok kwksrok kwkrrsk kwkrwsk kwksssk kwkoosk kwrkrsk kwrrrsk kwwoook'
SEAM = {-13: 1, -14: 2, -15: 3, -16: 3, -17: 2, -18: 2, -19: 3, -20: 3, -21: 2, -22: 1, -23: 0, -10: -1, -9: -1, -8: -2, -7: -2, -6: -1, -5: -2, -4: -3, -3: -3, -2: -2, -1: -3, 0: -3, 1: -3}
def crack(y): return SEAM.get(round(y), 0 if y < -20 else 0 if y < -9 else -3)      # slanted: from the right of his brow between the eyes to his left foot; at the eyes it lies so that both look out
def fork(px, level, d, b, t):                          # short arms that leave it, one tone darker the further out
    L = {1: [], 2: [], 3: [[(-1, -20), (-3, -18), (-4, -17)]]}[level]
    o = {}
    for l in L:
        q = path(l); q = q[1:]
        for i, (x, y) in enumerate(q):
            p = (x, y + b)
            if px.get(p, 'k') != 'k' or p in px and y < -9: o[p] = 'i' if i < len(q) * .55 else 'p'
    return o
def crown(g, d, b): return grid(width(g), -len(g.split()[0]) // 2 - (d == 'right'), -16 + b)
UPON, UNDER = {'y': 'W', 'b': 'y', 'n': 'b', 'p': 'i'}, {'W': 'y', 'y': 'b', 'b': 'n', 'n': 'k', 'p': 'n'}
def cut(q, top=-6):                                    # glass is not cloth: every long splinter is broken across once, a bright edge and a dark plane under it
    o = dict(q)
    for (x, y), c in q.items():
        a = abs(x + .5); z = top + [0, 1, 2, 3, 0, 1, 2, 3, 4, 1, 2, 3, 4, 5][int(a) % 14]
        if y == z: o[x, y] = UPON.get(c, c)
        elif z < y <= z + 2: o[x, y] = UNDER.get(c, c)
    return o
def case(level, fr, t, walk):
    q = plate(level, fr.dir if fr.dir != 'left' else 'right', t, walk); q = cut(q) if level > 1 else q; b = fr.bob      # the shoulders go with the head
    return {**q, **{(x, y - 1): c for (x, y), c in q.items() if y <= -8}} if b else q
def plate(level, d, t, walk):                          # the body of the case; walking its two halves clatter against each other along the seam
    i = t % 6; hop = lambda p: -1 if walk and (i + p) % 6 in (2, 3) else 0
    if d == 'right':
        x, y, g = SIDE[level]; return {(a - (1 if walk and b > -4 and i in (1, 2, 3) else 0), b): c for (a, b), c in over(rows(x, y, width(g)), rows(-12, -14, HORN) if level == 3 else {}).items()}
    y, g = (FRONT if d == 'down' else BACK)[level]; return both(g, y, dy=(hop(0), hop(3)))
def dress(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; f = level - 1; k = 0 if walk else min(OPEN[t % N], (2, 3, 3)[f]); hot = k > 0 or not walk and t % N in (0, 23, 18)
    inner, glass, ground, glow = {}, {}, {}, {}
    if d != 'right':
        inner = cloth([(-10, -5, 4), (-1, -7, 6)], folds([(0, 0, 'r'), (.3, .3, 'w'), (.5, .5, 'r'), (.75, .75, 'w')])) if d == 'up' else grid(COAT, -4, -1)
        inner = over(feet(fr), inner, head, crown(GOLD if d == 'down' else GOLDB, d, b))
        glass = case(level, fr, t, walk); glass.update(veins(glass, VEIN[d].get(level, ()), t, hot))
        if level > 1:
            m = move(rows(-6, -16, MASK[d]), 0, b); glass = over(glass, m, eyes(fr, 'W', 'i'))
        cr = crown(GLASS[level], d, b)
        top = -9 if level == 1 else min(y for _, y in cr) + 1
        full = apart(over(glass, cr, fork(over(glass, cr), level, d, b, t), eyes(fr, 'W', 'e') if d == 'down' else {}), k, crack) if level > 1 else over({p: c for p, c in apart(glass, k, crack).items()}, head, cr)
        src = over(glass, cr) if level > 1 else glass
        for (x, y) in src:
            if y >= (-20 + b if k else top) and y < 0:
                z = crack(y)
                if x == z - 1 and k and full.get((x - k, y)): full[x - k, y] = hue(y, t, True)
                if x == z and (k or d == 'down' or level == 1): full[x + k, y] = hue(y, t, hot)      # behind him the glass is whole until it opens
        gap = {p: c for p, c in inner.items() if crack(p[1]) - k <= p[0] < crack(p[1]) + k} if k else {}
        body = over(gap, full)
    else:
        inner = over(feet(fr), grid(SLIM, -3, -1), head, crown(GOLDB, d, b))
        glass = case(level, fr, t, walk); glass.update(veins(glass, VEIN[d].get(level, ()), t, hot))
        cr = crown(GLASS[level], d, b)
        if level > 1:
            m = {p: 'k' if c == 'k' else 'n' if p[0] < 0 and p[1] < -12 + b else 'k' for p, c in head.items() if p[1] >= -16 + b}; m.update({(-4, -14 + b): 'b', (-4, -15 + b): 'b', (-3, -13 + b): 'n'}); glass = over({(x, y + b): 'k' for x in (-5, -4, -3) for y in (-12, -11, -10)}, glass, m, cr)
            for p, c in eyes(fr, 'W', 'i').items(): glass[p] = c
        front = lambda y: (9, 4, 2, 0)[k] + (0, 0, 1, 1, 0, 1)[y % 6] - (y < -16)      # first only a line of light on the glass, then it slides back off his face
        shell = {p: c for p, c in glass.items() if p[0] < front(p[1]) or k < 2}
        inner = {p: c for p, c in inner.items() if p[0] >= front(p[1]) - 1 or p[1] > -4}
        body = over(inner, shell) if k > 1 else over(feet(fr), glass)
        if level == 1: body = over(body, head, cr)
        if k:
            for y in range(-26, 0):
                xs = [x for x, yy in shell if yy == y and x <= front(y)]
                if xs and (level > 1 or y > -10) and (k > 1 or (max(xs) + 1, y) in body): body[max(xs), y] = hue(y, t, True)
    if walk and f:                                        # every step cracks the ground he stands on: a bright splinter mark that goes dark
        ground = prints(fr, t, lambda a: ('i.k.i .kWk. k.i.k' if a < .3 else 'p.k.i .kik. k.p.k' if a < .65 else 'pk. kip .k.'), 5, ((0, -3), (3, 2)))
    if k == 3 and d != 'up':                             # what shines out of him lies on the grass before him
        far = 5 + 2 * f - (t % 8 > 4)
        for a in range(2, far):
            for w in range(-1 - a // 2, 2 + a // 2):
                c = 'l' if abs(w) < a // 2 + 1 or (w + a) % 2 else '.'
                if c != '.': ground[(w, 1 + a) if d == 'down' else (4 + a, w * 2 // 3)] = c
    if not walk:
        X = [(-4, -8, -2.4), (3, -6, 2.3), (4, -12, 1.8)] if d != 'right' else [(4, -8, 1.4), (3, -13, 2.2), (-6, -8, -1.7)]
        glow.update(chips(t, 17, X[:level], 6))
    return done(Look(body, {}, {}, glow, ground))
dress = turned(dress)
