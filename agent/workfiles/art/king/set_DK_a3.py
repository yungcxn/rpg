# set_DK_a3.py: set_DK_a2 mended (the user 2026-12-30: "make use of the original face here and another darker crown"): his own face, black iron over it, the train as it was
from parts2_a import *
import set_DK_a as first, set_DK_a2 as old
NAME = 'the blind crown'
LINE = 'An iron crown, too heavy for him: again and again it sinks over his eyes, and then its stone lights up. Behind him lies a long smooth train of shadow.'
LEVELS = ('A low crown of black iron sits deep on his brow, a small pool of shadow lies at his feet.',
    'The iron grows tall and bends inward, the shadow is a train that follows him.',
    'The iron closes like a claw round a great dark red stone; its light falls on his shoulders and runs down the long shadow.')
BAND = '''
kosuuouuuuuwuwwk
kukwkkirkkwkkuwk
kuuuuwuuwuwwwwwk
.kkkkkkkkkkkkkk.'''
CROWN = {1: '''
.kk....kk....kk.
kbnk..kbnk..knwk
kbkk..kbkk..kkuk
knnkkkbnkkkkknuk
knknkkbnkkkknkuk
knkknknnkkknkkwk''' + BAND, 2: '''
..kk........kk..
.kbuk..kk..kuwk.
kbnuk.kirk.kuknk
kbkkkkirrwkkkkuk
kbkkkkkrwkkkkkuk
knkkkkkukkkkkkuk
knnkkkkbnkkkknuk
knknkkkbnkkknkuk
knkknkknnkknkkwk''' + BAND, 3: '''
.......kk.......
......kirk......
.....kiirrk.....
.kk.kkiirrkk.kk.
kbukkbiirrwukuwk
kbnuukiirrwuuknk
kbkkukkirwkkukuk
kbkkkkukkukkkkuk
kbkkkkkuwkkkkkuk
knnkkkkbnkkkknuk
knkkkkkbnkkkknuk
knknkkkbnkkknkuk
knkknkknnkknkkwk''' + BAND}
SINK = {1: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0), 2: (0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 1, 0), 3: (0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 2, 2, 1, 0, 0)}   # standing: slow down, held, quick up
def sunk(lv, t, walk): return 0 if walk else (SINK[lv] + (0,) * 9)[t % N]
def lamp(lv, t, walk):                                                    # how bright the stone is, 0..2: up while the crown lies over his eyes, walking once a stride
    if walk: return 1 if lv == 3 or t % 6 < 3 else 0
    return (0, 1, 2)[min(2, sunk(lv, t, walk) + (lv == 3 and 7 <= t % N < 15))]
def crown(lv, t, walk, back):
    px = rows(-8, 0, CROWN[lv]); L = lamp(lv, t, walk)
    s = {p for p, c in px.items() if c in 'ir' or c == 'w' and lv == 3 and p[1] < 7 and 5 < p[0] + 8 < 11}
    if back: s = {p for p in s if p[1] < len(CROWN[lv].split()) - 4}; px = {p: 'n' if c in 'ir' and p not in s else c for p, c in px.items()}
    if not s: return px
    up = {'w': 'r', 'r': 'i', 'i': 'e'}; dim = {'r': 'w', 'i': 'r'}; e = min(p[0] for p in s if p[1] < 9), min(p[1] for p in s)
    if L < 2: px.update({p: dim.get(px[p], px[p]) for p in s if (L == 0 or p[0] > e[0] + 1) and p[1] != e[1] + 1 and p[1] < 9})
    if L == 2: px.update({p: up[px[p]] for p in s if px[p] != 'i' or p[1] < e[1] + 3})
    return px
def redden(px, lv, t, walk): return {p: ({'o': 'uwr'[0 if lv == 2 else 1 + (lamp(lv, t, walk) > 0)], 'u': 'w'}.get(c, c) if p[1] < -4 else c) for p, c in px.items()}      # what the crown throws on his shoulders: dim gold, at 3 the stone's red
SMOKE = ('.nk.|nkkn|kkk.|.k..', '..nn|.nkk|nkkk|.kk.|.k..', '...n|..nk|.nkk|.kk.|k...', '...n|..nk|.nkk|.k..')
def smoke(lv, t, d, walk):                                                # bits of shadow that come loose from the train and rise
    a = {'down': ((16, 0, 2), (23, -1, 14)), 'up': ((-10, 7, 2), (-18, 8, 14)), 'right': ((-15, 0, 2), (-23, 0, 14))}[d]; a = ((-5, 7, 2),) if walk and d == 'up' else a[:1]
    o = {}
    for x, y, b in a if lv == 3 else ():
        k = ((t - b) % N) / 11
        if k < 1: o.update(rows(round(x + 1.6 * math.sin(k * 5 + b)), round(y - 2 - 8 * k), SMOKE[int(k * 4)].replace('|', ' ')))
    return o
def dress(fr, lv, t):
    if fr.dir == 'left':
        q = dress(at(fr.act, 'right', t), lv, t); g = q.ground if lv > 1 else None; q = Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)))
        if lv == 1: q.ground = ground(fr, 1, t, 'left')
        return q
    d, walk = fr.dir, fr.act == 'walk'; b = fr.bob; low = {1: -15, 2: -15, 3: -14 - (d == 'right')}[lv]
    cr = crown(lv, t, walk, d == 'up'); cr = move(cr, 0, low - max(y for _, y in cr) + (at(fr.act, d, t - 1).bob if walk else 0) + sunk(lv, t, walk))   # it lands a step after his head
    if d == 'right': cr = move({(x, y + round((x + .5) * .1)): c for (x, y), c in cr.items()}, 0, 0)
    if d == 'up': cr = move(cr, 0, 1)
    head = {**{p: 'r' if p[0] < 2 and c == 'r' else 'w' if c == 'r' else 'k' for p, c in fr.px.items() if fr.head[3] <= p[1] <= -9 + b and p not in headpx(fr)}, **headpx(fr)}
    if lv == 1: c = first.gown(1, t, d, walk); body = {}
    else:
        c = redden(old.cape(lv, d, t, walk, b), lv, t, walk)
        body = {p: 'n' if fr.px[p] in 'uorw' else 'k' for p, v in own(fr, {}, -9).items()}
        if lv == 3 and d != 'up': body = {**{p: v for p, v in body.items() if p[1] > -4}, **swap(old.trunk(fr, d, walk, b), 'nb', 'wu')}
    if lv == 1: q = Look({**c, **head}, {}, cr)
    elif lv == 2: q = Look({**{p: v for p, v in body.items() if p[1] > -3}, **c, **head}, {}, cr)
    elif d == 'down': q = Look({**redden(old.warm(body, b), lv, t, walk), **head}, c, cr)
    else: q = Look({**body, **c, **head}, {}, cr)
    if d == 'down':                                                       # a clasp of dim gold on the red cloth, at 3 a belt
        y = max(y for (x, y), c in head.items() if c == 'r'); q.body.update({(-1, y + 1 - (lv == 1)): 'o', (0, y + 1 - (lv == 1)): 'u'})
        if lv == 3: q.body.update({(x, -5 + b): 'o' if x == -1 else 'u' if x < 1 else 'k' for x in range(-4, 4)})
    q.ground = ground(fr, lv, t, d); return seal(q)
def ground(fr, lv, t, d):
    walk = fr.act == 'walk'
    if lv > 1: return {**clip(smoke(lv, t, d, walk)), **old.shadow(lv, t, d, walk)}
    return clip({**first.pool(1, t, d, walk), **(clip(first.torn(1, t, d)) if walk else {})})
