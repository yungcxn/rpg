# set_L5.py: the riders on the hem: gold horsemen on the border of his cape; his step is the crank: he walks, they gallop, he stands, they rear and breathe
from parts3_L4 import *
NAME = 'the riders on the hem'
FLOATS = True
LINE = 'When he walks, the gold horsemen on his cape gallop.'
LEVELS = ('One gold rider on the blue border of his cape.', 'Three riders hunt a stag round the hem.', 'A long train, and two riders leave the cloth and gallop over the grass.')
HEAD = {1: '......s s....ss ss....s .s.ss.s .ssWsss sssssss bssbssb .uuuuuu', 2: '......W .....ss s....ss ss....s sW.ss.s .ssWsss sssssss rssbssr .uuuuuu',
        3: '.......W ......Ws s.....ss ss.....s sWs.ss.s .ss.sW.s ..sssssW .sWssWss .rssbssr ..uuuuuu'}
GALLOP = ('....W....s. ...rW...sss ...rr..ssos .s.rrssso.. s.sssssso.. ..ssssssoo. .sso....oo. ss........o', '....W...... ...rW....s. ...rr...sss ...rrssssos .ssssssso.. s.sssssso.. ..sso..oo.. ...ss.oo...', '.....W...s. ....rW..sss ....rr.ssos ..ssrssso.. .ssssssso.. s.ssssso... ...ssoo.... ....oso....', '....W....s. ...rW...sss ...rr..ssos .s.rrssso.. s.sssssso.. ..sssssso.. ..ss...oo.. ..s....o...')
REAR = ('........s.. ..W....sss. .rW...ssoss .rr..sss..o ..rrssso.o. ..ssssso... s.ssss..... .ssso...... ..s.oo.....', '........s.. ..W....sss. .rW...ssos. .rr..sss.oo ..rrssso... ..ssssso... s.ssss..... .ssso...... ..s.oo.....')
STAND = ('....W....s. ...rW...sss ...rr..ssos ..srrssso.. .ssssssso.. s.sssssso.. s.s.o.s.o.. ..s.o.s.o..', '....W...... ...rW....s. ...rr...sss ..srrsssos. .ssssssso.. s.sssssso.. ..s.o.s.o.. ..s.o.so...')
STAG = ('.....W.W.W. ......WWW.. .......sWs. .ssssssso.. sssssssso.. .sssssoss.. ss.......o. s.........o', '.....W.W.W. ......WWW.. .......sWs. .ssssssso.. sssssssso.. ..sssso.... ...ss.oo... ....s.o....', '.....W.W.W. ......WWW.. .......sWs. .ssssssso.. sssssssso.. .ssssssso.. ..s.o.s.o.. ..s.o.s.o..')
def horse(fr, t, k):                                   # rider k as he is now, his feet in row 0; k 0 rears once in a loop
    if fr.act == 'walk': g = GALLOP[(t + k) % 4]
    else: g = (REAR[t % 4 // 2] if 9 <= t < 17 else STAND[1] if t in (7, 8, 17, 18) else STAND[0]) if k == 0 else STAND[(t + 6 * k) % 24 // 4 == 2]
    r = g.split(); return rows(-5, 1 - len(r), g)
def stag(fr, t): g = STAG[t % 2 if fr.act == 'walk' else 2]; return rows(-5, -7, g)
SIZE = {'down': ((12, 0), (16, 2), (18, 4)), 'up': ((11, 1), (14, 5), (16, 13)), 'right': ((14, 0), (18, 2), (27, 5))}
def cape(fr, lv, t, s):                                # wine cloth with a flat stiff border: px, and the border's cells with the row of the hem below them
    w, y1 = SIZE[s][lv - 1]; walk = fr.act == 'walk'; top = -10; o, band = {}, {}; y1 -= fr.bob; L = 10
    a = lambda q: q * 1. * wave(t, 4, -.2 * q) if walk else 0
    w += 0 if walk else .8 * wave(t, 3 if lv == 1 else 2)
    for y in range(top, y1 + 1):
        q = (y - top) / (y1 - top)
        if s == 'right': x0, x1 = -5 - (w - 5) * q ** (.38, .45, .55)[lv - 1] + a(q) - 2 * q * walk, 1 - 3 * q * (1 + walk)
        else: x0, x1 = -5 - (w - 5) * q ** (.38 if s == 'down' else .5) + a(q), 4 + (w - 5) * q ** (.38 if s == 'down' else .5) + a(q)
        x0, x1 = round(x0), round(x1)
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, x1 - x0); lift = (2.5 if lv < 3 else 3) * (1 - u) ** 2 if s == 'right' else (2, 2.6, 3)[lv - 1] * abs(2 * u - 1) ** 2.2
            k = round(y1 - lift) - y
            if k < 0: continue
            lap = min(abs(x - (-5 if x < 0 else 4)), 9) < 1 + (lv != 2) if s == 'down' else x1 - x < 1 + (lv != 2) if s == 'right' else 0      # the wine lining turned out along the front
            if k == 0: c = 's' if u < .6 else 'o'
            elif lap: c = 'r' if u < .5 else 'w' if s == 'down' else 'r'
            elif k <= L - 1: c = 'n'; band[x, y] = y + k
            elif k == L: c = 'o' if u < .7 else 'u'
            else: c = pick('rrrwrrrwrrww' if s != 'right' else 'rrwrrrwrrw', u)
            o[x, y] = c
    for (x, y), c in list(o.items()):                  # the light lies along its upper edge
        if c == 'n' and (x, y - 1) not in o and x < 4: o[x, y] = 'b'
    return o, band
def ride(fr, lv, t, s, o, band, out):                  # they go round the hem to the right, seen only where the border is; out: who has left it
    n = (1, 4, 4)[lv - 1]; gap = (30, 14, 15)[lv - 1] if s != 'down' else (30, 22, 24)[lv - 1]; long = n * gap; walk = fr.act == 'walk'
    for k in range(n):
        if k in out: continue
        x = (k * gap + (t * long / N if walk else 0) + {'down': (12, 11, 12), 'up': (16, 21, 22), 'right': (6, 18, 13)}[s][lv - 1]) % long - long / 2 if s != 'down' else (k * gap - (9, 10, 11)[lv - 1] + (t * long / N if walk else 0) + long / 2) % long - long / 2; x = round(x)
        near = [h for (a, b), h in band.items() if abs(a - x) < 2]
        if not near: continue
        px = stag(fr, t) if lv > 1 and k == n - 1 else horse(fr, t, k)
        for (a, b), c in px.items():
            p = (a + x, b + max(near) - 2)
            if p in band: o[p] = c
    return o
def path(s, v):                                       # once round him on the grass, v 0..1: in front of him to the right, behind him back to the left; what is seen of the rider there
    a = 2 * pi * v; x, y = -22 * cos(a), {'down': 5, 'right': 6, 'up': 8}[s] + {'down': 9, 'right': 8, 'up': 9}[s] * sin(a); return round(x), round(y), sin(a), cos(a)
def rider(s, v, t):
    x, y, front, side = path(s, v % 1); g = GALLOP[t % 4]; px = rows(-5, 1 - len(g.split()), g); return move(px if front > 0 else mirror(px), x, y)
def riders(fr, lv, t, s):                              # level 3: they run out over the grass, round him, and back in: (behind him, before him, the gold thread they draw, who is out)
    if lv < 3: return {}, {}, {}, ()
    ls = [t / N + i / 2 for i in (0, 1)] if fr.act == 'walk' else [.06 + .38 * (t - 4) / 14] if 4 <= t <= 18 else []; back, fore, line = {}, {}, {}
    for i, v in enumerate(ls):
        for j in range(3, 28):
            q = v - j * .0085
            if fr.act == 'idle' and q < .05 or j > 14 and j % 5 > 26 - j: continue
            x, y, front, _ = path(s, q % 1); line[x, y - 1] = 's' if j < 12 else 'o' if j < 20 else 'u'
        o = rim(rider(s, v, t + i)); (fore if sin(2 * pi * v) > 0 else back).update(o)
    return back, fore, line, (0, 1)[:len(ls)]
DUST = ('.ss sso .o.', '.s. sso o..', 's.. .o. o..', 's. .o')
def dust(fr, lv, t, s):                                # gold dust kicked off the hooves
    if fr.act == 'idle': return {}
    o = {}; at_ = {'down': ((-13, 2), (13, 3), (-9, 4)), 'up': ((-11, 5), (12, 6), (2, 9)), 'right': ((-11, 2), (-19, 4), (-26, 4))}[s][:lv]
    for i, (x, y) in enumerate(at_):
        a = (t - 5 * i) % (N // 2)
        if a < 8: dx, dy = drift(fr, a); o |= move(rows(-1, -1, DUST[a // 2]), x + round(dx * .22), y + round(dy * .22) - round(3 * sin(pi * a / 8)))
    return keep(o)
def dress(fr, lv, t):
    d, b = fr.dir, fr.bob; s = 'right' if d == 'left' else d; up = lambda p: move(p, 0, b)
    c, band = cape(fr, lv, t, s); far, near, line, out = riders(fr, lv, t, s); c = up(ride(fr, lv, t, s, c, band, out)); bt = boots(fr, s, 'u', 'w', 'W')
    collar = ('.ssssssssssoo. srrrrrrrrrrrwo sssssssoooooou' if s != 'right' else '.sssss.. srrrrrso ssssssoo') if lv == 1 else ('.sssssssssssso ssooooooooooou' if s != 'right' else '.ssssss ssooooo')
    collar = rows(-7 if s != 'right' else -6, -10 - (lv == 1), collar)
    if s == 'down': ls = [c, bt, up(rows(-4, -10, 'WWWWWWWy WWWWWWyy WWsWWsyy WWWWWWyy WWsWWsyy WWWWWWyy sssssooo WWWWWyyy')), up({p: q for p, q in collar.items() if not -4 < p[0] < 3 and p[1] > -11})]
    elif s == 'up': ls = [bt, c, up(collar)]
    else: ls = [c, bt, up(side(fr, '.WWWy. WWWWWy WWWWWy WWWWyy WWWWyy WWWWyy ssssoo WWWWyy', 'Wy')), up(move(collar, 0, 0))]
    cr = up(glint(bend(sym(HEAD[lv], -17), 0, 1, 4), t, 'so', at0=4, per=24, span=60))
    g = {**line, **dust(fr, lv, t, s)}
    if d == 'left': ls = turned(ls); far, near, g = mirror(far), mirror(near), mirror(g)
    body = stack(*map(keep, ls)); body.update(headpx(fr)); body.update(rim(cr)); body = close({**keep(far), **body, **keep(near)}); return Look(body, glow={p: c for p, c in g.items() if p not in body})
