# set_L4.py: three crowns: gold on the head, silver on the shoulders, copper round the hips; each rides on its own, and they clap down one, two, three
from parts3_L4 import *
NAME = 'three crowns'
LINE = 'One crown on the head, one on the shoulders, one round the waist.'
LEVELS = ('A gold crown, and a silver one just begun on his shoulders.', 'The silver crown is whole, points up all round.', 'A copper crown hangs at his hips.')
HEAD = {1: '''
......s
s....ss
ss..sss
sss.sWs
sWsssss
sssosso
.uuuuuu''', 2: '''
......s
.....ss
s....ss
ss.s.sW
sssssWs
sWsssss
srssoss
.uuuuuu''', 3: '''
......W
.....Ws
W....ss
Wy...sW
.ss.osW
.sWsssWs
.ssssWss
.ssrssys
..uuuuuu'''}
def head(fr, lv, t): return bend(sym(HEAD[lv], -17), 0, 1, 4)
def lifts(fr, lv, t):                                  # how high each crown hangs now: standing they rise with a breath and clap down in turn, walking they ride a stride behind each other
    if fr.act == 'idle': return [drop(t, 5, 0, 12, 1), drop(t, 5, 0, 14, 2), drop(t, 5, 0, 16, 3)]
    return [0, (0, 1, 1 + (lv > 1), 1, 0, 0)[(t - 1) % 6], (0, 0, 1, 2, 2, 1)[(t - 1) % 6]]
def tilts(fr, lv, t):
    if fr.act == 'idle': return .8, -.8
    return (.3, .6, 1.)[lv - 1] * wave(t, 4, -.1), -1.3 * wave(t, 4, -.3)
BAND = ' ..WWWWWWWWWW ..yrWyrWyrWy ....bbbbbbbb'
SILVER = '.W.......... .WW......... .WWy.W...... .WWy.WW..... .WWyyWWy..W. ..WWyWWyWWWy' + BAND
NAPE = '.W.......... .WW...W..... .WWy..WW...W .WWy..WWy..W .WWyy.WWy.WW ..WWyWWWyWWW' + BAND
YOUNG = ('..W......... ..WW........ ..WWy.W..... ..WWyyWy..W. ..WWWWWyyWWy ...yWyyWyyWy .....bbbbbbb', '............ ..W......... ..WW..W..... ..WWyyWy..W. ..WWWWWyyWWy ...yWyyWyyWy .....bbbbbbb')
COPPER = '''
s..............
so...s.........
so...so........
soo..so...s....
soou.soo..so..s
.soo.soou.so..s
.sooosoooosooso
..sssssssssssss
..ooWooooWooooW
....uuuuuuuuuuu'''
COLD = {'W': 'y', 'y': 'b', 'b': 'n'}; RED = {**SHADE, 'W': 's'}
def lean(px, k): return {(x, y + round(k * (x + .5) / 10)): c for (x, y), c in px.items()}
def halves(l, r, low, shade, own=''): a, b = sym(l, low, shade, own), sym(r, low, shade, own); return {p: c for q, k in ((a, 0), (b, 1)) for p, c in q.items() if (p[0] >= 0) == k}
def silver(fr, lv, t, up, tilt, s):
    px = halves(*YOUNG, -8, COLD) if lv == 1 else halves(SILVER if s == 'down' else NAPE, NAPE if s == 'up' else SILVER, -8, COLD, 'r')
    return move(lean(bend(px, 0, 1, 6), tilt), 0, -up)
def copper(fr, lv, t, up, tilt, s='up'):               # an open ring: his way of walking lies in the gap
    o = hips(up, tilt); return {p: c for p, c in o.items() if not (s == 'down' and -5 < p[0] < 4) and not (s == 'right' and p[0] > 5)}
def hips(up, tilt): return move(lean(bend(sym(COPPER, -2, RED), 0, 1, 7), tilt), 0, -up)
def inside(px, lo, hi, c, x0, x1): return {(x, y): c for x in range(x0, x1) for y in range(lo, hi)}
def swing(fr, t, k, a): return a * k * wave(t, 4 if fr.act == 'walk' else 1, -.22 * k)
def bent(fr, t, k, a, lag=0):                          # cloth from the side: it streams behind him as he walks, standing it only breathes
    return (2.2 * k ** 1.3 * a + swing(fr, t - lag, k, a * .25)) if fr.act == 'walk' else swing(fr, t - lag, k, .5)
def cape(fr, lv, t, s):
    w = (8.5, 10.5, 9)[lv - 1]; y1 = (1, 2, -2)[lv - 1] + (s == 'up') - fr.bob; pat = ('rrrwrrrwrrww', 'rrrwrrrwrrww', 'bbbnbbbnbbnn')[lv - 1]; o = {}
    for y1, w, pat, short in [(y1, w, pat, 0)] + ([(-3 - fr.bob, w - 1, 'bybbnbbnbbnn', 1)] if lv == 2 else []):
        edge = lambda u: round(1.6 * (1 - u)) if s == 'right' else round(2.4 * abs(2 * u - 1) ** 2)
        def tone(u, q, x, y):
            if y >= y1 - edge(u) - (not short and lv == 1): return ('sso' if short or lv == 2 else 'WWy' if y == y1 - edge(u) else 'yyb')[min(2, int(u * 3.4 / 1.2))]
            return pick(pat, u)
        if s == 'right': o.update(sheet(-9, y1, lambda q: -5 - (w - 4) * q ** .8 - bent(fr, t, q, 1. if lv < 3 else 1.5), lambda q: 0 - 1.5 * q - .6 * bent(fr, t, q, 1.), tone, edge))
        else: o.update(sheet(-9, y1, lambda q: -6 - (w - 5) * q ** .7 + swing(fr, t, q, .9 if lv == 1 else 1.4), lambda q: 5 + (w - 5) * q ** .7 + swing(fr, t, q, .9 if lv == 1 else 1.4), tone, edge))
    return o
LANDS = ('WWWyWWyb', 'rrrwrrww', 'ybbbnbbn')
def strips(fr, t, s):                                  # three lands hang from the hips: white, wine, blue
    o = {}; put = dict(down=((-10.5, -11, 7, 5), (0, 0, 0, 0), (9.5, 10, 7, 5)), up=((-8.5, -10, 8, 8), (0, 0, 9, 11), (8, 9.5, 8, 8)), right=((-10, -13, 7, 4), (-5, -7, 7, 5), (1, -1, 6, 3)))[s]
    for i in (0, 2, 1) if s == 'up' else (0, 2) if s == 'down' else (2, 1, 0):
        xa, xb, w, y1 = put[i]; y1 -= fr.bob; walk = fr.act == 'walk'; y1 -= 2 * (walk and s != 'right'); xb += (i - 1) * 3 * (walk and s != 'right'); f = (lambda q, i=i: -bent(fr, t, q, 2., i)) if s == 'right' else (lambda q, i=i: swing(fr, t - i, q, 1.5))
        o = {**o, **rim(sheet(-4, y1, lambda q: xa - w / 2 + (xb - xa) * q + f(q), lambda q: xa + w / 2 + (xb - xa) * q + f(q), lambda u, q, x, y: pick(LANDS[i], u), lambda u: round(2.2 * (1 - abs(2 * u - 1)) if i != 1 else 2.2 * abs(2 * u - 1))))}
    return o
def sparks(fr, lv, t):                                 # one, two, three: a chip off each edge as it lands; walking, where two edges knock together
    o = {}; idle = ((12, 9, -17, 'gold'), (14, 13, -8, 'silver'), (16, 16, -4, 'copper'))[:lv] if fr.act == 'idle' else ((3, 13, -8, 'silver'), (15, 16, -5, 'copper' if lv == 3 else 'silver'))[:lv]
    for i, (b, x, y, m) in enumerate(idle):
        a = (t - b) % N
        for side in ((1, -1, 1)[i],):
            if a < 6: dx, dy = drift(fr, a) if fr.act == 'walk' else (0, 0); o |= move(chips(x if side > 0 else -1 - x, y, a, m, side), round(dx * .6), round(dy * .6))
    return keep(o)
def gleam(px, fr, t, lag, lv):                         # the light runs over one crown after the other, down him, once in a loop
    return glint(px, t, 'soyu', at0=15 + lag, per=24, span=70, x0=-9) if lv > 1 else px
def dress(fr, lv, t):
    d, b = fr.dir, fr.bob; s = 'right' if d == 'left' else d; up = lambda p: move(p, 0, b); (a0, a1, a2), (g1, g2) = lifts(fr, lv, t), tilts(fr, lv, t)
    sf = gleam(silver(fr, lv, t, a1, g1, s), fr, t, 1, lv); cf = gleam(move(copper(fr, lv, t, a2, g2, s), 0, -2 * (s == 'right')), fr, t, 3, lv) if lv == 3 else {}
    back = [up(cape(fr, lv, t, s))] + ([up(strips(fr, t, s))] if lv == 3 else []); ls = back + [boots(fr, s)] if s != 'up' else [boots(fr, s)]
    ls += [up(front(fr, '.WWWWWWy. .WWWWWWyy. .WWWyWyy. .WWWyWyy. .WWWyWyy. .WWWyWyy. .ssssoo. .WWWWyy.', 'Wy Wy Wy Wy oo', 'yb yb yb yb ou'))] if s != 'right' else [up(side(fr, '.WWWy. WWWWWy WWWWWy WWWWyy WWWWyy WWWWyy ssssoo WWWWyy', 'Wy'))]
    ls += back[::-1] if s == 'up' and lv < 3 else back if s == 'up' else []; ls += ([up({(x, y): 'rrrrrrrrww'[x + 5] for x in range(-5, 5) for y in (-12, -11, -10)})] if s == 'up' and lv == 1 else []) + [up(cf), up(sf)]; cr = up(move(gleam(head(fr, lv, t), fr, t, -3, lv), 0, -a0))
    if d == 'left': ls = turned(ls)
    body = stack(*map(keep, ls)); body.update(headpx(fr)); body.update(rim(cr)); return Look(close(body), glow=sparks(fr, lv, t))
