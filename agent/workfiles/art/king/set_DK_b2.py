# set_DK_b2.py: set_DK_b mended (the user 2026-12-30: level 1 fine, 2 and 3 "too much", "no skeleton"): the mourner, his own dimmed face behind a thin veil; the sash as in b2: one knot behind him, one end left, one right
from parts2_a import *
import set_DK_b as old, set_b2 as light
NAME = 'the mourner, mended'
LINE = 'The prince in mourning: a black veil falls from a silver crown, his own face dim behind it, and the violet sash is the only colour he has left.'
LEVELS = ('The veil is closed to the ground, face and sash show dimly through it.',
    'The veil is open in front: his face, and the sash on his chest, tied behind him with two short ends.',
    'The veil is long, thin and wide with a silver hem, the sash ends flow out left and right, the silver crown glows.')
CROWN3 = '''
......kk......
.....kWyk.....
.....kyik.....
.....kWpk.....
.k..kWWybk..k.
kWk.kWkkyk.kyk
kyk.kWkkyk.kbk
kWykWykkbykybk
kWyyWyipbyyybk
kWWWWippnyyybk
kybybyppbybybk
kkWWWWyyyyybkk
.kknnbbbbnnkk.
...kkkkkkkk...'''
def crown(lv, t, d):
    if lv == 2: return old.crown(2, t, d)
    px = rows(-7, 0, CROWN3)
    if d == 'up': px = swap(px, 'pi', 'nb')
    g = glint(px, t, 3, 1.4, 2, 'ybn'); return {p: {'y': 'W', 'b': 'y', 'n': 'b'}[px[p]] if c != px[p] else c for p, c in g.items()}
def face(fr, lv, b):                                                      # the player's own face and hair, one or two tones down
    q = {p: c for p, c in fr.px.items() if p[1] <= fr.head[3] and fr.part[p] in ('hair', 'face', 'ink')}
    q = {p: ('y' if lv == 2 else 'W') if c == 'W' else c for p, c in q.items()}
    q = {p: {'o': 'u' if lv == 3 else 'n', 'u': 'w' if lv == 3 else 'n', 'w': 'k', 'r': 'k'}.get(c, c) if fr.part[p] != 'hair' else {'u': 'n', 'w': 'k'}.get(c, c) for p, c in q.items()}
    if lv == 2: q = {p: 'b' if fr.px.get((p[0], p[1] + fr.bob * 0)) == 'o' and c == 'n' else c for p, c in q.items()}
    return q
def veil(lv, t, d, walk, b, part):                                        # part: the back of the veil, or the thin front strands that hang over his face
    y1 = {2: 0, 3: 1}[lv]; w = (lv - 2) * 1
    if part == 'front':
        px = {}
        for x0, x1, y0, y2, out in ((-6, -5, -15, -9 + lv, -.12), (3, 5, -15, -9 + lv, .12)) if d == 'down' else ():
            for y in range(y0, y2 + 1):
                for x in range(x0, x1 + 1): px[x + round((y + 15) * out), y] = 'b' if x == x0 and y < -11 else 'n' if (x - x0) % 2 == 0 else 'k'
        return move(px, 0, b)
    L, R = {'down': (((-15, -5), (-10, -5), (-8, -7), (-4, -8), (0, -9 - w), (2, -10 - w)), ((-15, 4), (-10, 4), (-8, 6), (-4, 7), (0, 8 + w), (2, 9 + w))),
        'up': (((-16, -5), (-11, -5), (-8, -6), (-4, -7 - w), (0, -8 - 2 * w), (2, -10 - w)), ((-16, 4), (-11, 4), (-8, 5), (-4, 6 + w), (0, 7 + 2 * w), (2, 9 + w))),
        'right': (((-16, -6), (-11, -5), (-8, -6), (-4, -7 - 2 * w), (0, -9 - 4 * w - walk), (2, -14 - 3 * w - walk)), ((-16, -3), (-12, -4), (-8, -2), (0, -1), (2, -3)))}[d]
    px = drape(-15 if d == 'down' else -16, y1, L, R, {('down', 2): 'bnkkkkkkkkkkkknkk', ('up', 2): 'bnkkknkkkkknkkknkk', ('right', 2): 'nkknkkknkk', ('down', 3): 'bnkkkkkkkkkkkkkknkk', ('up', 3): 'bnkknkkkbnkkkknkkknkk', ('right', 3): 'bkknkkbkknkkk'}[d, lv])
    f = 4 if walk else 1; k = 2 * math.pi; s = set(px)
    for x, y in [(x, y) for x, y in s if (x, y + 1) not in s and y > -3]:
        px[x, y] = ('y' if x % 3 == 0 else 'b') if lv == 3 else 'b' if x % 3 == 0 else 'n'
    amp = (.7, 1.2)[lv - 2] * (1.2 if walk else 1); px = rowshift(px, lambda y: amp * math.sin(k * (t / N * f) - y * .4) * min(1, max(0, (y + 9) / 8)))
    return {(x, y + (b if y < -4 else 0)): c for (x, y), c in sorted(px.items(), key=lambda q: -q[0][1])} | {p: c for p, c in px.items() if p[1] >= -4}
def coat(d, lv, walk, i, b):                                              # black, buttoned, the sash across it, the arms swing
    s = STRIDE[i] if walk else 0
    if d == 'down':
        px = rows(-6, -10, '.kkkkkkkkkk.\nknnkkkkkpppk\nknknnkkpppkk\nknknkkpppknk\nknknkpppkknk\nknkkpppkkknk\n.kkkkkkkkkk.')
        if lv == 3: px.update(rows(-6, -10, '............\n.b......ipp.\n.......ipp..\n......ipp...\n.....ipp....\n....ipp.....'))
        for x, k in ((-6, s), (4, -s)): px.update(rows(x, -5 + (k > 0) - (k < -1), 'nn\nuw\nkk' if x < 0 else 'nk\nwu\nkk'))
    else:
        px = rows(-2, -10, 'nnnpk.\nnnnppk\nnnppnk\nnppnnk\nnppnnk\nppnnnk\nkkkkk.')
        if lv == 3: px.update(rows(-2, -10, 'bnnip.\nnnnip.\nnnip..\nnip...\nnip...\nip....'))
        for j in range(5):
            x = round(s * j / 5 * .7); px.update(rows(x - 1, -8 + j, 'knnk' if j < 4 else 'kuuk'))
    return move(px, 0, b)
def legs(fr): return {p: c if c == 'k' else 'n' for p, c in fr.px.items() if p[1] > -4}
DUSK = lambda px: swap(px, 'su', 'yb')
ENDS = {2: ((12, .3, 0), (11, .36, .35)), 3: ((15, .06, 0), (14, .08, .35))}
def end(lv, k, t, walk, ph=None, up=0.):
    n, lift, p = ENDS[lv][k]; px, tip = light.tail(lv, t, walk, n, lift - up, p if ph is None else ph)
    return DUSK(px if lv == 3 else swap(px, 'i', 'p')), tip
def petal(t, x0, y0, d, walk):                                            # a petal comes off the end, turns over and lies down
    vx, vy = SPEED[d] if walk else (0, 0); a = t % N
    if a > (4 if walk else 15): return {}
    x = round(x0 - vx * .6 * a + (0 if walk else 1.6 * math.sin(a * .7))); y = round(min(3, y0 + a * .7 - vy * .4 * a)); return rows(x, y, ('ip\n.p', 'ipn', '.i\npn', 'pp\n.n')[a // 2 % 4] if a < 13 else 'pn')
def dress(fr, lv, t):
    if lv == 1: return old.dress(fr, 1, t)
    if fr.dir == 'left':
        q = dress(at(fr.act, 'right', t), lv, t); return Look(mirror(q.body), mirror(q.behind), mirror(q.front), mirror(q.glow), mirror(q.ground))
    d, walk, i = fr.dir, fr.act == 'walk', fr.i; br = 0 if walk or t % 12 not in (7, 8, 9, 10) else 1; b = fr.bob + br
    cr = crown(lv, t, d); cr = move(cr, -1 if d == 'right' else 0, -15 - max(y for _, y in cr) + b)
    hd = move(face(fr, lv, b), 0, br); back = inked(veil(lv, t, d, walk, b, 'back')); T = {}; g = {}; kx = {'down': 0, 'up': 0, 'right': -4}[d]
    for k in (0, 1):
        if d == 'right': p, e = end(lv, k, t, walk, .1, .12 * walk + (.06, -.24)[k]); p = move(p, kx - k, -8 + 2 * k + b); e = (e[0] + kx, e[1] - 7)
        else:
            p, e = end(lv, k, t, walk, None, .1 if walk and lv == 3 else 0)
            if k: p = mirror(p); e = (-1 - e[0], e[1])
            p = move(p, kx, -6 + b); e = (e[0], e[1] - 6)
        T.update(p)
        if lv == 3 and k == 0: g = petal(t, e[0], e[1], d, walk)
    knot = move(DUSK(rows(-1 if d == 'up' else -7, -8 if d == 'up' else -9, light.KNOT)), -2 if d == 'up' else 0, b)
    if d == 'down': q = Look({**legs(fr), **coat(d, lv, walk, i, b), **hd}, {**T, **back}, {**veil(lv, t, d, walk, b, 'front'), **cr}, clip(g))
    elif d == 'up': q = Look({**legs(fr), **back}, {}, {**T, **knot, **cr}, clip(g))
    else: q = Look({**legs(fr), **coat(d, lv, walk, i, b), **hd, **back}, {}, {**T, **knot, **cr}, clip(g))
    return seal(q)
