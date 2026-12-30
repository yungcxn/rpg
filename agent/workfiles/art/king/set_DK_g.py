# set_DK_g.py: the eclipse: a man as black as a hole, one side of him burns, and by level the gold fire inside breaks him open
from parts_g import *
NAME = 'the eclipse'; LINE = 'The light king turned inside out: a man black as a hole with one burning edge, and the fire he swallowed is breaking out of him.'
LEVELS = ('a black king with one burning edge and two lit slits for eyes, flares lick off the edge', 'gold cracks open across his chest and back, the cape splits into long torn blades, his steps burn', 'he is broken open: the fire stands in his chest and splinters of him hang in the air and turn about him')
FLOATS = True
C = ("""......kk......
......kkk.....
k.....kkk.....
kk...kkkk...kk
kkk..kkkk..kkk
kkkk.kkkk.kkkk
kkkkkkkkkkkkkk
kkkkkkkkkkkkkk
kkkkkkkkkkkkkk
kkkkkkkkkkkkkk
..kkkkkkkkkk..""", """.......k........
.......kk.......
k......kk......k
kk.....kkk....kk
kkk....kkk....kk
kkk...kkkk...kkk
kkkk..kkkk..kkkk
.kkkk.kkkk.kkkk.
.kkkkkkkkkkkkkk.
kkkkkkkkkkkkkkkk
kkkkkkkkkkkkkkkk
kkkkkkkkkkkkkkkk
kkkkkkkkkkkkkkkk
..kkkkkkkkkkkk..""", """........k.......
k......kk.......
kk.....kk.......
kk.....kkk......
kkk....kkk......
.kk...kkkk....k.
.kkk..kkkk...kk.
.kkkk.kkkk..kkk.
..kkkkkkkkkkkkk.
kkkkkkkkkkkkkkk.
kkkkkkkkkkkkkkkk
kkkkkkkkkkkkkkkk
kkkkkkkkkkkkkkkk
kkkkkkkkkkkkkkkk
..kkkkkkkkkkkk..""")
def poly(keys, dx=lambda y: 0, jag=None):              # a black shape out of rows
    sp = span(keys, dx); px = {(x, y) for y, (l, r) in sp.items() for x in range(l, r + 1)}; last = max(sp); l, r = sp[last]
    if jag:
        for x in range(l, r + 1):
            for j in range(1, jag(x) + 1): px.add((x, last + j))
            for j in range(0, -jag(x)): px.discard((x, last - j))
    return px
def burn(S, t, power, side=-1, top=True, off=0, every=False):       # the burning edge: only where the shape ends to the left or above; one clean line, hot in one place that climbs, dying out away from it
    out = {p: 'k' for p in S}; low = max(y for _, y in S) - 5; first = {}
    for x, y in S: first[y] = min(x, first.get(y, 99))
    for x, y in S:
        a = (x + side, y) not in S; c = top and (x, y - 1) not in S
        if not (a or c) or (c and not a and x > 3): continue
        v = .5 + .5 * math.sin(2 * math.pi * (y / 34 + (2 * t + off) / N))
        out[x, y] = ('W' if v > .9 else 's' if v > .4 else 'o') if power > 1 else ('o' if v > .7 else 'r') if power > .7 else ('r' if v > .6 else 'w')
        if not every and y > low and x > first[y] + 1: out[x, y] = 'r' if a and x < 5 else 'k'
        elif power > 1 and a and v > .75 and (x - side, y) in S: out[x - side, y] = 'o'
        elif power > 1 and a and v > .3 and y % 5 and (x - side, y) in S: out[x - side, y] = 'r'
    return out
FLARE = ('s. .s', 's.. oo. .rs', 'o.. r.. .oo ..s', 'r.. .r. ..o', 'r')
CRACK = {('down', 2): "o....... .s...... .so..... ..Wo.... ..oWs... ....s.oo ...o.s.. ...o..s. .......o", ('down', 3): "sW...... .sWs.... .oWWs..o ..oWWsso ...sWWo. ..o.oWWs .o...sWs .....oWo ......s.",
    ('up', 2): "...o....... ...so...... ....s...... ....Wo..... ..osoWs.... .o....sWo.. .......oso. ........os. ..........o", ('up', 3): ".sW........ ..sWs..... ..oWWs.... ...oWWs... ....sWWo... ..oso.oWWs. .so....sWWs .o......oWs .........so ..........o",
    ('right', 2): "....o .o.so .so.. ..W.. ..oso ...so ..o.. ..o..", ('right', 3): "..sWs .oWWo .sWs. oWWo. .sWWs ..oWo .so.s .o..."}
def dress(fr, level, t, head):
    b, d, br = fr.bob, fr.dir, breath(fr, t); s = shift(t, fr.act, d); walk = fr.act == 'walk'; i = fr.i; sw = SW[i] if walk else 0; pulse = wave(t, 3)
    arms = [None]; layers = []; add = lambda S, p, off=0: layers.append(burn(S, t, p, top=S is not arms[0] and p > 1, off=off)); top = -11 + b + br
    side = d == 'right'; f = {1: 0, 2: 1, 3: 2}[level]
    torn = lambda x: ((0, 1, 0, 2, 1, 0, 0, 2)[x % 8] if level == 1 else (0, 1, 3, 1, -1, -3, 0, 2)[x % 8] if level == 2 else (1, 3, 5, 2, -1, -4, -2, 0)[(x + 1) % 8])
    hang = lambda y: s(max(0, y - top) / 10)
    step = [(2, -1), (1, 0), (0, 0), (-1, 2), (0, 1), (0, 0)][i] if walk else (0, 0)
    if not side:
        cape = poly([(top, -5, 4), (top + 1 + (level == 1), -7 - f, 6 + f), (-6, -7 - f, 6 + f), (-2, (-8, -11, -12)[f], (7, 10, 11)[f])], hang, torn)
        body = poly([(top, -4, 3), (top + 1, -6, 5), (-5, -4, 3), (-3, -4, 3)]); legL = poly([(-4, -4, -2), (0 - max(0, step[0]), -4, -2)]); legR = poly([(-4, 1, 3), (0 - max(0, step[1]), 1, 3)])
        armL = poly([(top + 1, -7 - f // 2, -5 - f // 2), (-4 + sw, -8 - f // 2, -6 - f // 2), (-3 + sw, -7 - f // 2, -7 - f // 2)]); armR = poly([(top + 1, 4 + f // 2, 6 + f // 2), (-4 - sw, 5 + f // 2, 7 + f // 2), (-3 - sw, 6 + f // 2, 6 + f // 2)])
        if d == 'down': add(cape, 1.2); add(legR, .8); add(legL, .8); add(body, .4); add(armR, .4, 7); add(armL, 1.2, 4)
        else: add(legL, .6); add(legR, .6); add(cape, 1.2)
    else:
        pull = 3 if walk else 0
        cape = poly([(top, -5, 1), (top + 3, -6 - f // 2, 0), (-5, -8 - f - pull, -1), (-1, -9 - f * 2 - pull, -3)], (lambda y: -abs(hang(y))) if walk else hang, lambda x: round(torn(x) * .5)); body = poly([(top, -3, 3), (-5, -3, 3), (-3, -3, 3)])
        st = [(-3, 3), (-1, 1), (0, 0), (3, -3), (1, -1), (0, 0)][i] if walk else (0, 1); leg = lambda q, up: poly([(-4, -1, 1), (0 - up, -1 + q, 1 + q)]); arm = poly([(top + 2, -1, 1), (-4, -1 + sw, 1 + sw), (-3, sw, sw)])
        add(leg(st[1], step[1]), .4); add(leg(st[0], step[0]), .6); add(body, .4); add(cape, 1.2); add(arm, .8)
    hd = poly([(-19 + b, -6, 5), (-14 + b, -6, 5), (-12 + b, -5, 4), (-11 + b, -4, 3)] if not side else [(-19 + b, -6, 5), (-14 + b, -5, 5), (-13 + b, -5, 6), (-11 + b, -4, 4)])
    body = {}
    for q in layers: body.update(rim({p: c for p, c in q.items()}))
    def face(q): q = {**q}; return q
    body.update(rim(burn(hd, t, 1, off=3))); g = C[level - 1]; crow = set(rows(-7 if level == 1 else -8, (-26, -29, -30)[level - 1] + b, g)); cr = burn(crow, t, 1.2, off=9, every=True)
    yb = max(y for _, y in crow)
    for x in range(-7, 7):                             # the band's lower edge smoulders, brightest on the lit side
        if (x, yb - 1) in crow and (x + 7) % 4 != 3: cr[x, yb - 1] = ('s' if x < -4 else 'o' if x < 0 else 'r' if x < 5 else 'w') if level > 1 else 'o' if x < -4 else 'r' if x < 0 else 'w'
    front = rim(cr); glow = {}
    blink = t in (17,)
    if d == 'down' and not blink:
        for x, y, c in ((-4, -14, 's'), (-3, -13, 'W'), (-2, -13, 'o'), (3, -14, 's'), (2, -13, 'W'), (1, -13, 'o')): glow[x, y + b] = c
    if side and not blink:
        for x, y, c in ((4, -14, 's'), (3, -13, 'W'), (2, -13, 'o')): glow[x, y + b] = c
    k = CRACK.get((d, level))
    if k:
        g = rows({'down': -4, 'up': -5, 'right': -3}[d] if d != 'right' else -7, top + 2 - (level == 3), k); dim = {'W': 'Wss', 's': 'sso', 'o': 'oru'}
        front.update({(x, y): dim[c][min(2, max(0, round(1 - pulse * 1.2 + (abs(y - top - 4) > 3) * .6)))] for (x, y), c in g.items() if (x, y) in body and all(q in body for q in n4((x, y)))})
    back = -1 if side and walk else 0; n = (2, 3, 4)[level - 1]
    edgepts = [(-8, -20), (-9, -8), (-7, -24), (-10, -4)]
    glow.update(drift(FLARE, t, n, lambda j, k: (edgepts[j][0] - f - 1 - 4 * math.sin(k * 2.6) + back * 8 * k, edgepts[j][1] + b - 7 * k)))   # tongues that jump off the burning edge
    behind = {}
    if level == 3:                                     # splinters of him, black with a lit edge, that hang about the broken side
        SH = ("...k ..kk .kkk kkkk kkk. .k..", "..kk .kkk kkk. kk.. k...", "kk.. kkkk .kkk ..k.", ".k. kkk .kk ..k")
        for j, (x, y, ph) in enumerate(((13, -17, 0.), (12, -8, .3), (-16, -13, .55), (12, -27, .8))):
            S = set(rows(round(x + 1.2 * wave(t, 1, ph) + back * 3), round(y + b * 0 + 2 * wave(t, 1, ph + .25)), SH[j])); behind.update(rim(burn(S, t, 1.2, off=j * 5, every=True)))
    ground = {}
    if level > 1: ground = prints(t, fr.act, d, level)
    front = {**front}; behind = {**plug(body, front), **behind}
    return Look(body, behind, front, {p: c for p, c in glow.items() if -39 < p[0] < 38 and -49 < p[1] < 20}, ground)
def prints(t, act, d, level):                         # where he trod the grass smoulders: burnt marks that glow, then go black
    out = {}
    if act != 'walk':
        return rows(-9, 0, "k.w....... .kw.r...... ...kwk....") if t % 12 < 6 else rows(-9, 0, "k.w....... .kr.w...... ...kwk....")
    vx, vy = SPEED[d]; m = math.hypot(vx, vy); far = 24 if level == 2 else 34
    for j in range(9):
        a = (t % 3 + j * 3)                           # steps since the foot was there: 3 a stride
        if a * m > far: continue
        k = a * m / far; foot = -1 if (t // 3 - j) % 2 else 1; x, y = -vx * a, -vy * a
        x, y = (x + foot * 3 - 1, y) if d in ('down', 'up') else (x - 1, y + foot)
        out.update(rows(round(x), round(y), 'ks soo kr.' if k < .2 else 'ko rok kr.' if k < .45 else 'kr wkr .k.' if k < .7 else 'k. .kw'))
    return {p: c for p, c in out.items() if -39 < p[0] < 38 and -20 < p[1] < 20}
dress = turned(dress)
