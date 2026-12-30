# set_DK_r.py: the coal prince: charred cloth with a fire inside the weave; every step fans it, standing it goes black but for a few embers that breathe
from parts2_q import *
NAME = 'the coal prince'
LINE = 'He glows when he runs and goes black when he stands: every step fans the fire inside his charred cloak.'
LEVELS = ('The hem glows when he walks; standing, a last ember breathes in it.', 'The glow climbs to his waist, and his steps leave prints that burn out to ash.',
    'He glows up to the collar and his black crown turns red hot; when he stops it all sinks back to a few embers.')
CROWN = {1: '''
......kk......
kk...kABk...kk
kAk..kABk..kBk
kABk.kABk.kBCk
kABBABBCCBBCCk
kABBBBBBBBCCCk
kkBBCBBCBBCCkk
.kkkkkkkkkkkk.''', 2: '''
......kk......
kk...kABk...kk
kAk..kABk..kBk
kABk.kABk.kBCk
kABAkkABkkBBCk
kABBABABCBBBCk
kABBBBBBBBCCCk
kBCBCBCBCBCCCk
kkBBBBBBBCCCkk
.kkkkkkkkkkkk.''', 3: '''
......kk......
.....kABk.....
kk.k.kABk.k.kk
kAkAkkABkkBkBk
kABkAkABkBkBCk
kABkABABCBkBCk
kABBABABCBBBCk
kABBABBBCBBCCk
kkkkkkkkkkkkkk
kAABBBBBBBBCCk
kkBBBBBBBCCCkk
.kkkkkkkkkkkk.'''}
TOP = dict(up=-11, down=-10, right=-10)
PAT = 'kwkkwwkwkkkwwkkwkk'                                                       # the folds: a deep one stays dark longest
SHAPE = {('up', 1): (((-11, -4), (-8, -6), (0, -8)), ((-11, 3), (-8, 5), (0, 7)), 0),
    ('up', 2): (((-11, -5), (-8, -6), (-4, -8), (1, -10)), ((-11, 4), (-8, 5), (-4, 6), (1, 8)), 1),
    ('up', 3): (((-11, -6), (-9, -8), (-3, -8), (1, -10)), ((-11, 5), (-9, 7), (-3, 7), (1, 9)), 2),
    ('down', 1): (((-10, -6), (0, -8)), ((-10, 4), (0, 7)), 0), ('down', 2): (((-10, -6), (-5, -7), (1, -10)), ((-10, 5), (-5, 6), (1, 9)), 1),
    ('down', 3): (((-11, -7), (-8, -8), (1, -11)), ((-11, 6), (-8, 7), (1, 10)), 1),
    ('right', 1): (((-10, -4), (-6, -6), (0, -7)), ((-10, 0), (-6, -1), (0, 0)), 0), ('right', 2): (((-10, -5), (-6, -6), (-3, -8), (1, -10)), ((-10, 0), (-6, -1), (1, -1)), 1),
    ('right', 3): (((-11, -6), (-7, -7), (-3, -9), (1, -13)), ((-11, 1), (-6, 0), (1, 0)), 1)}
CHAR = dict(hair=dict(u='w', w='k'), face=dict(o='w', u='k', w='k'), cloth=dict(r='w', w='k', u='w'), tunic=dict(u='w', w='k', r='w'), leg=dict(u='w', w='k', r='k'), hand=dict(o='w', u='k', r='k'))
REACH = {1: 5, 2: 9, 3: 15}
SCALE = 'kwrros'
def fan(t, y): return math.cos(TAU * ((t - 1) / 3 + y / 10))                     # a breath of air a step, it runs up the cloth
def heat(px, lv, t, turn, shift):                                               # the fire is in the threads: long upright tongues of it between dark folds, hottest at the hem
    s = set(px); o = dict(px); xs = {}
    for x, y in s: xs.setdefault(y, []).append(x)
    for (x, y), c in px.items():
        if any((x + a, y + b) not in s for a, b in N4): continue
        a, b = min(xs[y]), max(xs[y]); u = (x - a) / max(1, b - a); f = math.sin(u * 20 + .7 * math.sin(y * .3 + 1)) * .75 + .3 * math.sin(u * 47 + 2)
        h = (REACH[lv] + f * 2.4 + fan(t, y) * (.6 + lv * .35) + y - 1) / REACH[lv]     # 1 at the hem, 0 where it ends
        v = h * (2.7 + lv * .45) + f * 1.7
        if v > .5: o[x, y] = SCALE[max(1, min(5 if (x * 2 + y) % 3 or v > 5 else 4, int(v)))]
    return o
EMBER = (('..w.', '.wk.'), ('.ww.', 'wrw.'), ('.wr.', 'wrow'), ('.ro.', 'wosr'), ('.wr.', 'wrow'), ('.ww.', 'wrw.'))
SPOTS = {'down': ((-6, -1), (3, -2), (-3, -4), (5, -5), (-7, -4), (0, -8)), 'up': ((-6, -1), (3, -1), (-2, -4), (4, -6), (-6, -6), (0, -9)), 'right': ((-6, -1), (-2, -1), (-5, -4), (-2, -6), (-8, 0), (-3, -9))}
def embers(px, lv, t, d):
    s = set(px); o = dict(px)
    for i, (x, y) in enumerate(SPOTS[d][:2 * lv]):
        b = .5 - .5 * math.cos(TAU * (t / N + i * .37)); g = EMBER[round(b * 3)]
        for q, r in enumerate(g):
            for p, c in enumerate(r):
                if c != '.' and (x + p, y + q) in s and all((x + p + a, y + q + e) in s for a, e in N4): o[x + p, y + q] = c
    return o
def crown(fr, lv, t, walk):
    g = crowned(CROWN[lv], fr); top = min(y for _, y in g); H = max(y for _, y in g) - top; o = {}
    for (x, y), c in g.items():
        if c == 'k': o[x, y] = 'k'; continue
        k = (y - top) / H; o[x, y] = dict(A='u', B='w', C='k')[c]
        if not walk or lv == 1 or lv == 2 and k <= .45:
            if c in 'AB' and (g.get((x, y - 1)) == 'k' or g.get((x, y - 2)) == 'k') and k < .55: o[x, y] = 'o' if c == 'A' else 'u'     # old gold where the soot is rubbed off the points
        elif lv == 2 and k > .45: o[x, y] = dict(A='o', B='r', C='w')[c]
        elif lv == 3:
            hot = fan(t, -14) > 0; o[x, y] = (dict(A='W', B='s', C='o') if k > .6 and hot else dict(A='s', B='o', C='r') if k > .3 or hot else dict(A='o', B='r', C='r'))[c]
    if not walk: o = gleam(o, t, 6, 1.4, 2, dict(w='u', u='o', k='k'))
    return o
def under(px, fr, lv, t, walk):                                                 # his face in the shade; only the fire below lights chin and cheeks
    o = dict(px); chin = fr.head[3]
    if fr.dir == 'up': return o
    b = walk * (lv - 1) + (lv > 1)
    for (x, y), c in fr.px.items():
        if fr.part[x, y] != 'face' or c == 'k': continue
        if c == 'W': o[x, y] = 's' if walk else 'o'; continue
        k = chin - y; 
        if c == 'o': o[x, y] = 'o' if k < b - 1 else 'u' if k < b + 2 else 'w'
        elif c == 'u': o[x, y] = 'u' if k < b else 'w'
    return o
def ash(a, foot):
    if a < 2: return rows(-2, 0, 'wros\n.wr.')
    if a < 4: return rows(-2, 0, 'kwrw\n.ww.')
    return rows(-2, 0, 'nkwn\n.nk.') if a < 7 else rows(-2, 0, 'wn.n\n.nw.') if a < 10 else rows(-1, 0, 'n.n')
def flakes(t, d, walk, lv):                                                     # ash comes off the hem, glows, greys and lies down
    o = {}; vx, vy = SPEED[d]; n = {1: 1, 2: 2, 3: 4}[lv]
    for i in range(n):
        if walk:
            a = (t + i * 5) % 6
            if a > 4: continue
            x0 = {'right': -8 - i % 2 * 2}.get(d, (-9, 7, -4, 9)[i]); x = x0 - vx * a * .5 + (a * (-1 if x0 < 0 else 1) if vy else 0); y = -3 - i % 3 - a * 1.2 - vy * a * .5
            if d == 'down': y = -5 - i % 3 - a * 2
            o.update(rows(round(x), round(y), ('os\nr.', '.o\nr.', 'rw', 'wk\n.w', 'w.\n.k')[a]))
        elif i < lv - 1 + (lv == 1):
            a = (t + i * 11) % N
            if a < 14: o.update(rows(round((9, -12, 12)[i] + math.sin(a * .8 + i)), round(-12 + a), ('uw\n.k', 'wu', '.u\nk.', 'uw')[a // 2 % 4]))
    return clip(o)
def dress(fr, lv, t):
    if fr.dir == 'left': return flipped(dress(at(fr.act, 'right', t), lv, t))
    d, walk = fr.dir, fr.act == 'walk'; body, hd = split(him_in(fr, {**CHAR, **({} if lv == 1 else dict(tunic=dict(u='k', w='k', r='w')) if lv == 2 else dict(cloth=dict(r='u', w='w', u='w')))}), fr); L, R, y1 = SHAPE[d, lv]
    c = cape(fr, t, L, R, PAT, y1, (.9 if walk else .3) * (1 + lv * .15), 4 if walk else 1, top=TOP[d], lean=-2. * walk * (d == 'right'))
    c = hemcut(c, lambda x: y1 - ((x * 5 + 30) % 7 in (1, 2)) - (lv > 1 and (x * 5 + 30) % 11 == 3)); c = inked(c)
    if lv == 3: body.update({p: 'k' for p, l in body.items() if l == 'u' and p[1] < -8 + fr.bob})
    body, c = (heat(body, lv, t, 0, 0), heat(c, lv, t, 0, 0)) if walk else (embers(body, lv, t, d) if d == 'down' else body, embers(c, lv, t, d))
    hd = under(hd, fr, lv, t, walk); cr = crown(fr, lv, t, walk)
    q = Look(body, c, {**hd, **cr}) if d == 'down' else Look(body, {}, {**c, **hd, **cr})
    seal(q); q.glow = flakes(t, d, walk, lv); q.ground = trail(fr, t, ash, life=13) if walk else {}
    return q
