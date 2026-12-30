# set_DK_a2.py: set_DK_a mended (the user 2026-12-30: level 1 fine, 2 and 3 "too much", too far from the player): the blind crown, and under it the same boy at every level
from parts2_a import *
import set_DK_a as old
NAME = 'the blind crown, mended'
LINE = 'The crown has slipped over his eyes and shines; he does not. Behind him lies a long smooth train of shadow.'
LEVELS = ('The crown covers his eyes, a small pool of shadow lies at his feet.',
    'The shadow is a train that follows him, the crown lights his shoulders.',
    'His own body and open cape in black under a glowing crown; its gold runs down the long shadow like light on water.')
CROWN3 = '''
.......kk.......
......kWsk......
.....kWipok.....
......ksok......
.k...kWssok...k.
kWk..kWskok..kuk
ksk.kWskksok.kuk
kWskkWskksokksuk
kWsskssipookssuk
kWsssWspnosoosuk
kkWssssssoooouk.
.kWWssssssssook.
.kuwuwuwuwuwuwk.
.ksWissWissWiok.
.ksipnsipnsipok.
.ksunssunssunok.
.kuwuwuwuwuwuwk.
..kkWsssssookk..
....kkkkkkkk....'''
WARM = lambda px: swap(px, 'byWn', 'wuow')
def crown(lv, t):
    px = rows(-8, 0, CROWN3 if lv == 3 else old.CROWN[lv]); return glint(px, t, 0, {2: 1.4, 3: 1.5}[lv], 2)
def shadow(lv, t, d, walk):
    P = {('down', 0): ((0, 0), (9, 4), (17, -1), (27, 1)), ('down', 1): ((0, 0), (9, 3), (18, 1), (27, -3)), ('up', 0): ((0, 1), (-8, 2), (-13, 9), (-24, 8)), ('up', 1): ((0, 1), (-1, 5), (-7, 6), (-7, 9)),
        ('right', 0): ((-3, 0), (-10, 0), (-16, 3), (-27, 2)), ('right', 1): ((-3, 0), (-10, 0), (-18, 1), (-29, 0))}[d, int(walk)]
    if lv == 2: P = tuple((x * .72, y * .8) for x, y in P)
    else: P = tuple((x * .8, y * .85) for x, y in P)
    s, mid = train(P, (lambda u: 6.5 - 3.5 * u) if lv == 2 else (lambda u: 7.5 - 4 * u), t, 4 if walk else 1, 1.6 if walk else 1.2, ((-.55, 4), (0, 5), (.6, 4)) if lv == 2 else ((-.5, 5), (0, 7), (.55, 5)))
    px = shine(s)
    if lv == 3:                                                           # the crown's gold on it, dashes that wander from his feet to the end
        m = 2 if d == 'up' else 3
        for i in range(m):
            u = .34 + ((i + t / N * (4 if walk else 1)) % m) / m * .6; x, y = mid[int(u * 60)]; n = 3 if u < .5 else 2 if u < .72 else 1; x, y = round(x), round(y)
            for j in range(-n, n + 1):
                if all((x + j, y + e) in s for e in (-1, 1)): px[x + j, y] = 'w' if u > .72 or abs(j) == n and u > .5 else 'o' if abs(j) < n - 1 and u < .5 else 'u'
    return clip(px)
def cape(lv, d, t, walk, b):
    y1 = 1 if lv == 3 else 0
    L, R = {('down', 2): (((-10, -4), (-8, -6), (-4, -7), (0, -8)), ((-10, 3), (-8, 5), (-4, 6), (0, 7))), ('up', 2): (((-11, -4), (-9, -6), (-3, -7), (0, -9)), ((-11, 4), (-9, 5), (-3, 6), (0, 8))),
        ('right', 2): (((-10, -4), (-6, -5 - walk), (-2, -6 - walk), (0, -9 - walk)), ((-10, 2), (-7, 2), (0, 2))),
        ('down', 3): (((-9, -5), (-7, -7), (-3, -8), (1, -11)), ((-9, 4), (-7, 6), (-3, 7), (1, 10))), ('up', 3): (((-11, -4), (-9, -6), (-3, -8), (1, -11)), ((-11, 4), (-9, 5), (-3, 7), (1, 10))),
        ('right', 3): (((-10, -4), (-6, -6 - walk), (-2, -9 - walk), (1, -14 - walk)), ((-10, 2), (-7, -1), (1, -2)))}[d, lv]
    y0 = {'up': -11, 'right': -10, 'down': -10 if lv == 2 else -9}[d]
    px = drape(y0, y1, L, R, {('down', 2): 'kknkkkknkkkkknkkk', ('up', 2): 'kknkkkkknkkkknkkkk', ('right', 2): 'knnnkknnnkkk', ('down', 3): 'knkkkkkkkkkkkkkknkk', ('up', 3): 'kknkkkknkkkkknkkknkk', ('right', 3): 'kknkkkknkkkk'}[d, lv])
    for x, y in rim(px, 1, lambda x, y: y > -7 and (x < 0 or y > -1)): px[x, y] = 'b' if lv == 3 and y > -1 and x % 4 == 0 else 'n'
    lit(px, y0, lv)
    k = 2 * math.pi; px = rowshift(px, lambda y: (1.1 if walk else .7) * math.sin(k * t / N * (4 if walk else 1) - y * .45) * min(1, max(0, (y + 7) / 7)))
    return inked({(x, y + (b if y < -6 else 0)): c for (x, y), c in sorted(px.items(), key=lambda q: -q[0][1])} | {p: c for p, c in px.items() if p[1] >= -6})
def lit(px, y0, lv):                                                      # the crown's light on the shoulders, brighter on the left, dying downwards
    s = set(px)
    for x, y in s:
        k = y - min(v for u, v in s if u == x) + (x > 1) + (lv == 2)
        if y < y0 + 5 and k < 3 and (x < 2 or k < 3): px[x, y] = 'ouw'[k]
HAIR = {'down': '', 'up': '.wkwwkwwk.\nkwkkwkkwkk\n.kkwkkwkk.', 'right': 'wwkwwk\nkwwkw\n.kwk'}
def trunk(fr, d, walk, b):                                                # his tunic, flat, the arms beside it swing against each other
    s = STRIDE[fr.i] if walk else 0
    if d == 'down':
        px = rows(-6, -9, '.knnnnnnnnk.\nknnnnnnnnnnk\nknknnnnnnknk\nknknnnbnnknk\nknknnnbnnknk\n.kkkkkkkkkk.')
        for x, k in ((-6, s), (4, -s)): px.update(rows(x, -5 + (k > 0) - (k < -1), 'nn\nuw\nkk' if x < 0 else 'nn\nwu\nkk'))
    else:
        px = rows(-2, -9, 'nnnnk\nnnnnnk\nnnnnnk\nnnnnnk\nnnnnnk\nkkkkk')
        for i in range(5):
            x = 0 + round(s * i / 5 * .7); px.update(rows(x - 1, -8 + i, 'kbbk' if i < 4 else 'kuuk'))
        px.update(rows(round(s * .7) - 1, -3, '.kk.'))
    return move(px, 0, b)
def warm(px, b):                                                          # the same light on his chest
    for x, y in px:
        k = y - b + 9 + (x > 1)
        if px[x, y] != 'k' and k < 3: px[x, y] = 'ouw'[max(0, k)]
    return px
def dress(fr, lv, t):
    if lv == 1: return old.dress(fr, lv, t)
    if fr.dir == 'left':
        q = dress(at(fr.act, 'right', t), lv, t); return Look(mirror(q.body), mirror(q.behind), mirror(q.front), mirror(q.glow), mirror(q.ground))
    d, walk = fr.dir, fr.act == 'walk'; b = fr.bob + (0 if walk or t % 12 not in (7, 8, 9, 10) else 1)
    cr = crown(lv, t); cr = move(cr, 0, -13 - max(y for _, y in cr) - 1 + b)
    if d == 'right': cr = move({(x, y + round((x + .5) * .16)): c for (x, y), c in cr.items()}, 2, 0)
    if d == 'up': cr = move(cr, 0, -1)
    face = {}
    if d == 'down': face = move(rows(-5, -13, old.FACE[1]), 0, b)
    if d == 'right': face = move(rows(-3, -12, old.SIDEFACE[1]), 0, b)
    if lv == 3: face = WARM(face)
    head = move(drape(-15, -10, ((-15, -5), (-10, -4)), ((-15, 4), (-10, 3)), 'k'), 2 if d == 'right' else 0, b)
    if HAIR[d]: head.update(move(rows(-5 if d == 'up' else -3, -13, HAIR[d]), 0, b))
    c = cape(lv, d, t, walk, b); body = {p: 'b' if p[1] > -4 and fr.px[p] in 'uo' else 'n' if fr.px[p] in 'uw' else 'b' if fr.px[p] == 'r' else 'k' for p, v in own(fr, {}, -9).items()}
    if lv == 3 and d != 'up': body = {**{p: v for p, v in body.items() if p[1] > -4}, **trunk(fr, d, walk, b)}
    if lv == 2: q = Look({**{p: v for p, v in body.items() if p[1] > -3}, **c, **head}, {}, {**face, **cr})
    elif d == 'down': q = Look({**warm(body, b), **head}, c, {**face, **cr})
    else: q = Look({**body, **c, **head}, {}, {**face, **cr})
    q.ground = shadow(lv, t, d, walk); return seal(q)
