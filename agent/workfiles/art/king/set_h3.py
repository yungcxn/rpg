# set_h3.py: the winter king, drawn anew: a frozen waterfall for a cape, a gold crown shut in clear ice that grows and breaks. His snow, ground frost and breath are those of set_h.py
from parts3_h3 import *
NAME = 'the winter king'; LINE = 'His cape is a frozen waterfall: it cracks when he walks and freezes over again when he stands.'
LEVELS = ('a short fringe of icicles over a blue travelling coat, a thin gold crown shut in ice', 'the ice hangs to the ground in two falls, the crown grows a tall point and loses it again, frost climbs his coat', 'the fall runs out over the grass and freezes to a pool, icicles hang from the crown, light goes through it')
FLAKE = ('W. yW', 'Wy .W', '.W Wb', 'y. .y', 'y')
FROST = ('W..y yWyW .yWb', '.W. yWy .b.', 'W. yb', 'y')
BREATH = ('.W W.', '.WW yWy', '.yWy yy..', 'y..y .y..')
C1 = art(-7, -25, """
......kk......
.....kWyk.....
..k..kWybk.k..
.kWk.kWybkkWk.
kWykbkWybkbyyk
kWybkWWybkWybk
kWyybWyybbWbbk
kyWsssossooubk
kkbyyWybbybbkk
..kkkkkkkkkk..""")
C2 = art(-8, -29, """
.......k........
......kWk.......
......kWyk......
.....kWWyk......
.....kWyybk..k..
..k..kWyybk.kWk.
.kWk.kWyybk.kWyk
.kWykkWynbkkWWyk
kWWybkWynbkkWybk
kWyybkWsnbbWybbk
kWsybWWsobyWsbnk
kyssosssossoouwk
kWyybWyybbybbbnk
kkkyyyWybybbbkkk
...kkkkkkkkkk...""")
C3 = art(-8, -31, """
.......k........
......kWk.......
......kWybk.....
.....kWWybk.....
.k...kWyybk..k..
kWk..kWyybk.kWk.
kWyk.kWyybkkWWyk
kWybkkWynbkkWybk
kWybkkWynbkkWybk
kWybykWsnbkWybbk
kWsybyWsobyWysuk
kWsoyyWsobybsouk
kyssossssosoouuk
kWoousouuouuuwbk
kyWybyyWybbybbnk
kWykkbkkykkbkWyk
kWyk........kWyk
.kWk.........kyk
..k...........k.""")
B1 = art(-9, -12, """
...kkkkkkkkkkkk...
..kWWWyWWyyWyybk..
.kWWyybWyyybWybnk.
.kWyybnWyyybnWybk.
.kWybnkWyybnkWybk.
.kWybkkWyybnkWybk.
.kWybk.kWybkkkWyk.
.kWyk..kWybkWkWyk.
..kWk..kWyk.kkkWk.
..kWk...kWk...kWk.
...k....kWk....k..
........kWk.......
.........k........""")
B2 = art(-11, -12, """
....kkkkkkkkkkkkkk....
...kWWWyWWyyyWyyybk...
..kWWyybWyyybnWyybnk..
..kWyybnWyyybnWyybnk..
..kWyybnWyyybnpWybnk..
.kWWyybnWyyybnpWybbnk.
.kWyybnpkWyybnpWWybnk.
.kWyybnpkWyybnpkWybnk.
.kWyybnkWkWybnkWkWybnk
.kWyybkkWkWybnkykWybnk
.kWWybkWykWybnkykWyybk
..kWybkykkWybkWykkWybk
..kWykkyk.kWykyk..kWyk
..kWyk.k..kWykk...kWk.
...kWk....kWk......k..
....k......k..........""")
B3 = art(-12, -12, """
.....kkkkkkkkkkkkkk.....
...kkWWWyWWyyyWyyybkk...
..kWWyyybWyyybnWyybbnk..
..kWyyybnWyyybnWyyybnk..
..kWyybbnWyyybnpWyybnk..
.kWWyybnpWyyybbnWyybbnk.
.kWyyybnpWWyyybnWWyybnk.
.kWyyybnpkWyyybnpWyybnk.
.kWyybbnpkWyyybnpWyybpnk
.kWyybnkWkWyyybnpkWybpnk
kWWyybnkWkWyybbnWkWybpnk
kWyyybnkykWyybnkykWyybnk
kWyyybnWykWyybnWykWyybnk
kWyyybbWybWyybbWybWyybbk
kWyyybbyybbyyybbybbyybnk
.kkyybbbbbbyybbbbnbbnkk.
...kkkkkkkkkkkkkkkkkk...""")
F1l = art(-9, -10, """
..kkkk.
.kWWyk.
.kWybk.
.kWybkk
.kWykWk
.kWykWk
.kWk.k.
.kWk...
..k....""")
F1r = art(4, -10, """
kkkkk..
kWyybk.
kWyybk.
.kWybk.
.kWybk.
kykWbk.
kykWbk.
.kkWk..
...k...""")
F2 = art(-11, -10, """
...kkkkk......kkkkk...
..kWWyybk....kWyyybk..
.kWWyyybk....kWyyyybk.
.kWyyybnk....kWyyybnk.
.kWyybbnk....kWyyybnk.
.kWyybnpk....kWWyybnk.
.kWyybnk......kWyybnk.
.kWWybnk......kWyybnk.
.kWyykWk......kWkWybk.
.kWyykWkk....kkykWybk.
.kWybkykWk..kWyk.kWyk.
.kWybkk.kk..kykk.kWyk.
..kWyk.......kk..kWk..
..kWk.............k...
...k..................""")
F3 = art(-12, -10, """
....kkkk........kkkk....
...kWWyykk....kkWyybk...
..kWyyybnk....kWyybbnk..
..kWyybbnk....kWyybbnk..
..kWyybnk......kWybbnk..
..kWyybnk......kWybnk...
.kWyyybnk......kWybbnk..
.kWyybnnk......kWyybnk..
.kWyybnk........kWyybnk.
kWWyybnk........kWyybnk.
kWyyybnkkk....kkkWyybbnk
kWyyyWybyykkkkWyyyWybbnk
.kkWyyyybbyyWWyybbyybbk.
...kkWyybbbyyybbbnnkkk..
.....kkkkkkkkkkkkkk.....""")
R1 = art(-10, -10, """
..kkkkkk...
.kWWyyybk..
.kWyybyybk.
.kWybnWybk.
.kWybkWybk.
.kWybkWykk.
kWybkkWyk..
kWyk.kWk...
.kWk..k....
..k........""")
R2 = art(-12, -10, """
.....kkkkk....
....kWWyybk...
...kWyyybnk...
...kWyybbnk...
...kWyybnkk...
..kWWyybnk....
..kWyybkWk....
..kWyybkWyk...
.kWWybnkWyk...
.kWyybkkWyk...
.kWybk.kWk....
.kWyk..kWk....
..kk....k.....""")
R3 = art(-19, -10, """
............kkkkk.......
...........kWWyybk......
..........kWyyybnk......
..........kWyybbnk......
.........kWWyybnk.......
.........kWyyybnk.......
.........kWyybbnk.......
........kWWyybnnk.......
.......kWWyyybnk........
......kWWyyybbnk........
...kkkWWyyybbbnkkkk.....
.kkWWWyyyWyybybbnyWykk..
kWyyyyWyybyyybbbyyybbnk.
.kkbbyyybbbynnnbbbbkkk..
...kkkkkkkkkkkkkkkk.....""")
R3w = art(-16, -10, """
.........kkkkk..
........kWWyybk.
.......kWyyybnk.
......kWWyybbnk.
......kWyyybnk..
.....kWyyybnnk..
....kWWyybknyk..
...kWWyybnkWybk.
..kWWyybnkWyybk.
.kWWyybnk.kWybk.
kWWybbnk.kWyybk.
kWybnkk..kWybk..
.kkkk.....kkk...""")
F3w = art(-12, -10, """
....kkkk........kkkk....
...kWWyykk....kkWyybk...
..kWyyybnk....kWyybbnk..
..kWyybbnk....kWyybbnk..
..kWyybnpk....kWWybbnk..
..kWyybnpk.....kWyybnk..
..kWyybnk......kWyybnk..
..kWyybnk......kWyybnk..
..kWyybnkk....kkWyybnk..
..kWybkWWk....kWkWybnk..
..kWybkWyk....kWykWybk..
..kWybkWyk....kWykWybk..
..kWybkyk......kykWybk..
..kWyk.kk......kk.kWyk..
...kWk............kWk...
...kk..............k....""")
B3w = art(-12, -12, """
.....kkkkkkkkkkkkkk.....
...kkWWWyWWyyyWyyybkk...
..kWWyyybWyyybnWyybbnk..
..kWyyybnWyyybnWyyybnk..
..kWyybbnWyyybnpWyybnk..
.kWWyybnpWyyybbnWyybbnk.
.kWyyybnpWWyyybnWWyybnk.
.kWyyybnkkWyyybnkWyybnk.
.kWyybbnkkWyyybnkWyybpnk
.kWyybnkWkWyyybnkkWybpnk
kWWyybnkWkWyybbnkWWybpnk
kWyyybnkykWyybnkWykWybnk
kWyyybkWykWyybnkWykWyynk
kWyybnkWykWyybnkykkWyybk
.kWybnkWkkWWybnkykkWybk.
.kWyybkkk.kWybnkk.kWyybk
..kWybk...kWyybk...kWybk
..kWyk.....kWyk.....kWk.
...kWk.....kWk.......k..
....k.......k...........""")
TR = "nnbnnnnnnn nbbnnknnnn nbbnnknnnn nbnnnknnnn uouusouuuw nbbnnknnnn nbbnnknbnn bbbnnknnbn"
def crown(level, t, walk):                            # one breath of the ice in 24: the points shoot up, the tallest last; 13 it cracks, 14 the tip is off
    c = (C1, C2, C3)[level - 1]; cut = (-19, -20, -21)[level - 1]; lose = (3, 5, 7)[level - 1]; mid = (-2, 3) if level == 1 else (-3, 2)
    up = ramp(t, -5, 3) if t < 14 else ramp(t, 19, 27); n = round(lose * (1 - up)); top = min(y for _, y in c); m = 2 if 15 <= t < 17 else 1 if t in (17, 18) else 0      # the low points are back first
    c = shorter(c, mid[0], mid[1], cut, n); c = shorter(c, mid[1] + 1, 9, cut, m); c = shorter(c, -9, mid[0] - 1, cut, 1 if 16 <= t < 18 else 0)
    if t in (12, 13):
        for x, dy in ((-2, 1), (-1, 1), (0, 0), (1, 0), (2, -1)):
            if c.get((x + (level == 1), top + lose + dy - 1), 'k') != 'k' and (t == 13 or x > -1): c[x + (level == 1), top + lose + dy - 1] = 'k'
    if 5 <= t < 11: c = sheen(c, -26 + (t - 5) * 6, .5, 1.4 + level * .4, dict(b='y', y='W', n='b', o='s', u='o', s='W'))
    return rim(c)
def fallen(level, t, d, walk):                         # the tip that broke off: tilts, falls beside him, breaks on the ground
    c = (C1, C2, C3)[level - 1]; top = min(y for _, y in c); lose = (3, 5, 7)[level - 1]
    if not 14 <= t < 22: return {}
    vx, vy = SPEED[d] if walk else (0, 0); a = t - 14; tip = {p: q for p, q in c.items() if p[1] < top + lose and q != 'k' and -4 < p[0] < 4}; X = 1 if d != 'right' else -4; side = 1 if d != 'right' else -1
    if a < 4 and level == 1: return move(rows(X + side * (3, 6, 8, 9)[a] - round(vx * a * .5), top + (1, 5, 13, 22)[a], ('.W Wy yb .b', '.Wy Wyb yb.', '.Wy Wyyb .bb.', 'yW. Wyb .yb')[a]), 0, 0)
    if a < 4: return {p: q for p, q in rim(move(turnpx(tip, (0, 0, 1, 1)[a]), X + side * (3, 7, 10, 12)[a] - round(vx * a * .5), top + (1, 5, 13, 24)[a])).items()}
    return move(rows(X + side * 13 - 3, (0, -1, 0, 1)[a - 4], BURST[a - 4]), -round(vx * (a - 2)), -round(vy * (a - 4)))
F3w = art(-12, -10, """
....kkkk........kkkk....
...kWWyykk....kkWyybk...
..kWyyybnk....kWyybbnk..
..kWyybbnk....kWyybbnk..
..kWyybnpk....kWWybbnk..
..kWyybnpk.....kWyybnk..
.kWWyybnk......kWyybnk..
.kWyyybnk......kWyybnpk.
.kWyybnkk......kWyybnpk.
.kWyybkWk......kWkWybnk.
.kWyybkWyk....kWykWybnk.
.kWybnkWyk....kWykWyybk.
.kWybkkWk......kWkkWybk.
..kWyk.k........k.kWyk..
..kWk..............kWk..
...k................k...""")
B3w = art(-12, -12, """
.....kkkkkkkkkkkkkk.....
...kkWWWyWWyyyWyyybkk...
..kWWyyybWyyybnWyybbnk..
..kWyyybnWyyybnWyyybnk..
..kWyybbnWyyybnpWyybnk..
.kWWyybnpWyyybbnWyybbnk.
.kWyyybnpWWyyybnWWyybnk.
.kWyyybnkkWyyybnkWyybnk.
.kWyybbnkkWyyybnkWyybpnk
.kWyybnkWkWyyybnkkWybpnk
kWWyybnkWkWyybbnkWWybpnk
kWyyybnkykWyybnkWykWybnk
kWyyybkWykWyybnkWykWyynk
kWyybnkWykWyybnkykkWyybk
.kWybnkWkkWWybnkykkWybk.
.kWyybkkk.kWybnkk.kWyybk
..kWybk...kWyybk...kWybk
..kWyk.....kWyk.....kWk.
...kWk.....kWk.......k..
....k.......k...........""")
TR = "nnbnnnnnnn nbbnnknnnn nbbnnknnnn nbnnnknnnn uouusouuuw nbbnnknnnn nbbnnknbnn bbbnnknnbn"
SIDE = 'nnnnbn nnnnbn nnnnbn nnnnbn uuuuso nnnnbn nnnnbn nnnnbn'
def collar(l, r, y, bow): return rim({**{(x, y - bow(x)): 'W' if x < r - 2 else 'y' for x in range(l, r + 1)}, **{(x, y + 1 - bow(x)): 'yWWu'[(x - l) % 4] for x in range(l, r + 1)}})
def dress(fr, level, t, head):
    b, d = fr.bob, fr.dir; walk = fr.act == 'walk'; i = t % 6; sw = SW[fr.i] if walk else 0; br = 0 if walk or 3 <= t < 16 else 1; s0 = shift(t, fr.act, d, .55 * (level > 1)); s = (lambda k: 0) if not walk else (lambda k: -abs(s0(k))) if d in ('right', 'left') else (lambda k: 0)
    behind, body, front, glow, ground = {}, {}, {}, {}, {}
    leg = legs(fr, dict(r='n', u='u', b='w', n='u', o='u', p='n', i='n', e='b', s='b'), -3)
    X = -20 + (t - 4) * 6; lit = lambda px: sheen(sheen(px, X - 2.4, .6, 1, {'b': 'i', 'y': 'e', 'n': 'p'}) if level > 1 else px, X, .6, 1.5) if not walk and 4 <= t < 12 else px       # light that goes through leaves him rose
    at = lambda px: move(sway(px, lambda y: s(max(0, y + 10) / 11)), 0, b + br)
    high = 0 if walk or level == 1 else 9 * ramp(t, 1, 12) if t < 14 else max(0, 9 - (t - 13) * 4)       # frost climbs his coat, breaks off with his breath
    hug = 1 if not walk and 8 <= t < 14 else 0
    u = i if d in ('right', 'left') else (i - 1) % 6; cl, cr = (u < 3) * walk, (u >= 3) * walk           # which side of the ice this step has cracked
    def broken(px, xl, xr, y0, lean=0):
        if walk and level == 1 and d != 'up': return splitl(px, xl, y0, lean, 0, -1, 0, 'n')
        if not walk and 13 <= t < 22:                  # standing: one crack when the tip breaks, it freezes over from below
            last = max(y for _, y in px) - (t - 13) * 2; return {**px, **{p: c for p, c in splitl(px, xl, y0, lean, 0, -1, 0, 'n').items() if p[1] <= last}}
        return splitl(splitl(px, xl, y0, lean, int(cl and (level > 1 or d == 'up')), -1, 0, 'n'), xr, y0 + 1, lean, int(cr and (level > 1 or d == 'up')), 1, 5, 'n') if walk else px
    def grown(px):                                     # the icicles of the hem lose their tips with the crown's and hang longer again
        k = 0 if walk or level == 3 or t < 17 else 2 if t < 20 and level > 1 else 1; px = {p: c for p, c in px.items() if c != 'k' or any(px.get((p[0], p[1] + v), 'k') != 'k' for v in (1, 2))}
        if k: px = {(x, y): ('W' if (x, y + k + 1) not in px and c != 'k' else c) for (x, y), c in px.items() if all((x, y + v) in px for v in range(1, k + 1)) or y < -4}
        return rim(px)
    def cracked(px, y):                                # from the front the columns break across
        if walk: return snap(snap(px, -1, y, int(cl)), 1, y + 1, int(cr))
        return snap(px, 1, y, 0) if 13 <= t < 19 else px
    if d == 'down':
        top = -10 + b + br; tr = rim(creep(rows(-5, top, TR), high, top + 7)); al = rim(limb(-6, top + 1, -6 + hug, top + 6 + sw, 'b', 'n', 'ou')); ar = rim(limb(4, top + 1, 4 - hug, top + 6 - sw, 'n', 'n', 'uu')); body = {**leg, **tr, **al, **ar}
        if level == 1: front = at(cracked(lit(grown({**F1l, **F1r})), -6))
        else:
            ice = lit(grown(F2) if level == 2 else F3w if walk else F3)
            behind = at(cracked(ice, -4))
        front.update(collar(-6 - (level > 1), 5 + (level > 1), top - 1, lambda x: -(abs(x + .5) < 4)))
        if level == 3 and not walk: front.update({p: c for p, c in lit(F3).items() if p[1] > -1})
    elif d == 'up':
        top = -11 + b + br; body = {**leg, **rim(rows(-5, top, TR.replace('k', 'n'))), **at(broken(lit(grown((B1, B2, B3w if walk else B3)[level - 1])), -4, 5, -8))}
        front = collar(-6, 5, top, lambda x: -(abs(x + .5) > 4))
    else:
        top = -10 + b + br; tr = rim(creep(rows(-3, top, SIDE), high, top + 7)); arm = rim(limb(-1, top + 1, sw - 1 + hug * 2, top + 6 - hug, 'b', 'n', 'ou'))
        body = {**leg, **tr, **at(broken(lit((R1, R2, R3w if walk else R3)[level - 1]), -6, -4, -8, (-.35, -.35, -.8)[level - 1])), **arm}; front = collar(-6, 3, top, lambda x: 0)
    front = {**front, **head, **move(crown(level, t, walk), 0, b)}; back = {'right': -1}.get(d, 0) * walk; glow = {p: c for p, c in fallen(level, t, d, walk).items() if -33 <= p[0] <= 32 and p[1] < 20}; x0 = 5 if d == 'down' else 6
    if level == 2 and d != 'up':
        glow.update(drift(BREATH, t, 2, lambda i, k: (x0 + (7 if d == 'right' and not walk else 3) * k + back * 9 * k, -11 + b - 4 * k) if k < .7 else None))
    if level != 2 and d != 'up' and 14 <= t < 23: k = (t - 14) / 9; glow.update(cell(BREATH[int(k * 4)], x0 + (7 if d == 'right' and not walk else 3) * k + back * 9 * k, -11 + b - 4 * k))
    if level == 3:
        glow.update(drift(FLAKE, t, 5, lambda i, k: ((-13, 9, -7, 13, 2)[i] + 2.5 * math.sin(k * 6 + i) + back * 10 * k, (-24, -20, -34, -30, -37)[i] + 20 * k))); ground = patch(t, fr.act, d, 15 + .8 * wave(t, 1), 6.5, FROST, back=14, many=.2, cy=1)
        if walk: ground = {**plates(t, d, 0), **ground}
        else:
            hit = {(14, 4), (12, 3), (11, 4), (9, 4), (8, 5), (6, 5), (13, 5), (12, 6)} if 18 <= t < 23 else set()       # the tip cracks the pool
            p = pool(-1 if d != 'right' else -5, 3, 15.5 if d != 'right' else 16.5, 4.6, 1); p.update({((x if d != 'right' else -x - 8), y): 'W' if t < 21 else 'y' for x, y in hit if p.get(((x if d != 'right' else -x - 8), y), 'k') != 'k'})
            if 4 <= t < 12: p = sheen(sheen(p, X - 2.4, .6, 1.2, {'b': 'i', 'y': 'e', 'n': 'p'}), X, .6, 1.2)
            body, front = [{q: 'n' if c == 'k' and q[1] >= 1 and q in p and p[q] != 'k' else c for q, c in l.items()} for l in (body, front)]
            behind = {**p, **{q: 'n' if c == 'k' and q[1] >= 1 and q in p and p[q] != 'k' else c for q, c in behind.items()}}; glow = {**{q: c for q, c in ground.items() if q in p and q not in body and q not in front}, **glow}
    return Look(body, {**plug(behind, body, front), **behind}, front, glow, ground)
dress = turned(dress)
