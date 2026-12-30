# set_L8.py: the crown that flies apart: running, his gold comes off him and hops after him low along one curve, each piece a beat late; when he stops it comes home, feet to crown
from parts3_L7 import *
NAME = 'the crown that flies apart'
LINE = 'When he runs his gold comes off him in pieces, and when he stops it snaps shut.'
LEVELS = ('Running, the crown breaks into its four points and they tumble after him; standing, they snap back on.',
          'A tall gold collar. Both shoulder plates come off too and hop after him, one behind the other, the crown last.',
          'The whole suit: standing a king in bright plate with red cloth in every joint, running a boy in red with his armour chasing him.')
FLOATS = True
BAND = 'ss.ss.ss.oo.ou sWssssssoooouu .srrsrrorrorw.'
TOP = {1: '''
......so......
.s...sWso...o.
sWs..sWso..soo
sWsorsWsorrsou
ssssrssoorwoou''', 2: '''
......Ws......
.....sWso.....
.s...sWso...o.
sWs..srro..soo
sWsorsrwoorsou
sWsorsWsorrsou
ssssrssoorwoou''', 3: '''
......Ws......
.....sWso.....
.s..sWWsoo..o.
sWs.sWrwoo.soo
sWsosrWrwoosou
sWsssrrwwoosou
.sWsrsrwoorou.
.ssssssooooou.'''}
CIRCLET = {'down': '.....sr..... sWsssrwsooou', 'right': '........sr.. ssWssssssrwo', 'up': 'sWsssssooouu'}   # what stays on his brow in the run
# a loose piece turns over in the air: its face, leaning, its red inside, leaning back
POINTS = ('..W.. ..Wo. .sWo. .sWoo sWsoo ssrou srrrw', 's...... sWs.... .sWWs.. ..sWsor ..osoor ...uorr ....rr.'.replace('...... ', '..... ', 1).replace('sWs....', 'sWs...').replace('.sWWs..', '.sWWs.'), '.....rr ..ssWsr sWWssor ..ooour .....rw', '.....s ...sWo ..sWso rsWso. rrsoo. .rrou. ..rw..')
BREASTS = ('sss...soo sWWs.sooo sWWWssooo sWWWsooou .sWssooou .ssWsooou ..rrrrww.', '.ss...... sWWss.oo. sWWWWssoo .sWWWsooo ..ssWsoou ..rrssou. ...rrwu..',
           'ss.....oo srs...oro srrsssrwo srrrrrrwo srrrrrwwu .srrrrwu. .sssooou.', '......ss. .ss.ssWso sWWssWWso sWWWWWso. sWWWsoo.. .sssorr.. ..sorw...')
CAPS = ('..ssso. .sWWsoo sWWssoo uuuuooo ..sWsou ...ssou ....rr.', '...ss.. .ssWWs. sWWWsso sWssoou .oousou ..rrsou ...rrw.', '.sssso. srrrrro srrrrwo .srrwu. ..oou..', '.ssu... sWWsu.. sWWsusr ssWsuWs .ssouso ..ooour ...oow.')
CROWNS = ('s...s...o ss.sWo.oo sWssWooou sWWsssoou srsssorou .rrrrrww.', '..s...... .sWs.s... .sWWsWo.. .rsWWso.o .rrsWsooo ..rrssou. ...rrwu..',
          's..sso..o ssrrrrwso srrrrrrwo sWwwwwwou sWWsssoou .sWssoou.', '......s.. ...s.sWo. ..sWsWso. s.sWWsor. sWsWsorr. .sssorw.. ..sorw...')
COLLAR = {2: 's............. sWs........oo. sWsso...ssooou .sWsssssooou.', 3: '.s............. sWs............ sWso........oo. sWsso......sooo sWWsssssssooou. .sWsssssooou...'}   # tall, and tallest on one side
SCOLLAR = {2: '.ss.... sWs.... sWsso.o .sWssou', 3: '.ss..... sWs..... sWWs..... sWWsso.so .sWWssoou'}
UCOLLAR = {2: 's............. sWs........oo. sWWssssssoooou .sWssssssooou.', 3: '.s............. sWs............ sWWs.......soo. sWWWsssssssooou sWWWsssssssooou .sWWsssssooou..'}
CAPL = {2: '.sss sWWs sWso rrrw', 3: 'rrrrr .ssss sWWso sWsoo .rrrw'}; CAPR = {2: 'ssoo sooo soou rwww', 3: 'rrwww ssoo. ssoou soouu rwww.'}
SCAP = {2: '.sss. sWWso sWsoo .rrw.', 3: '..sss. .sWWso sWWsso sWssoo .srrw.'}
PLATE = 'rrrrrrwwww sWWsssooou sWWWssooou .sWWssoou. rrrrrrwwww sWssrwsoou sWsorwsoou .ssrrwwou.'
SPLATE = 'rrrrrw sWWsso sWWWso .sWsou rrrrww sWssou sWssou .ssou.'
UPLATE = 'sWWWsssooou sWWWsssooou .sWWsssoou. .rrrrrwwww. ..sWssoou.. ...rrwww...'
COAT = {1: '.rrrrrrw. rrrsorrww .rrsorww. .ssssoou. .rrrrrww. rrrrrrrww rrrrrrwww', 2: '.rrrrrrw. rrrsorrww .rrsorww. .ssssoou. .rrrrrww. rrrsrrrww sssssoooo'}; COAT[3] = COAT[2]
SLEEVE = ('rrw rrw rrw sou .oo', 'rrw rrw rww sou oo.')
def low(g, x, y): return rows(x, y - len(g.split()) + 1, g)
def openat(t, i):                                      # standing: once in the loop the suit takes a breath and opens, then shuts from the feet up; i: 0 plate 1 shoulders 2 collar 3 crown; 0 shut, 1 open
    return ease((t - 8 - .4 * (3 - i)) / 4) if t < 15 + 1.6 * i else 0
def crown_on(lv, t, s, walk):                          # open, the red velvet shows between the band and the points
    if walk: return [low(CIRCLET[s], -6, -16 + (s == 'up'))]
    e = round((1, 2, 2)[lv - 1] * openat(t, 3)); g = TOP[lv] if s != 'up' else TOP[lv].replace('W', 's').replace('rrwwo', 'ssooo').replace('rWrw', 'ssoo').replace('Wrw', 'sso').replace('srro', 'ssoo').replace('srwo', 'ssoo')
    return [rows(-6, -18 - e, ' '.join(['rrrrrrrrwwww'] * (e + 1))), low(BAND, -7, -16), low(g, -7, -18 - e)] if e else [low(BAND, -7, -16), low(g, -7, -18)]
WAY = {'right': ((-14, -7), (-22, -8), (-27, -1), (-26, 8), (-20, 14), (-12, 15)), 'down': ((14, 7), (22, 5), (27, -1), (27, -9), (22, -16), (15, -20)), 'up': ((15.5, -8), (23, -7), (27, 0), (26, 8), (20, 14), (12, 14.5))}   # the one curve they come along, his end first: he has just turned out of it
def even(f, n=80):                                     # the curve by its length
    P = [f(i / n) for i in range(n + 1)]; L = [0]
    for p, q in zip(P, P[1:]): L.append(L[-1] + math.dist(p, q))
    def g(u):
        z = min(1, max(0, u)) * L[-1]; i = max(1, next(i for i, l in enumerate(L) if l >= z - 1e-9)); return mid(P[i - 1], P[i], (z - L[i - 1]) / max(1e-9, L[i] - L[i - 1]))
    return g
PIECES = {1: (POINTS,) * 4, 2: (CAPS, CAPS, CROWNS), 3: (BREASTS, CAPS, CAPS, CROWNS)}
SEAT = {1: (.03, .32, .61, .90), 2: (.03, .39, .76), 3: (.03, .345, .615, .95)}   # where on it each one runs
def flight(lv, t, s, b):                               # they chase him: each hops, turns over and gains on him a beat after the one before it; -> pieces, their shadows on the grass
    f = even(curve(*WAY[s])); o, sh = [], {}
    for i, pics in enumerate(PIECES[lv]):
        z = (t - 2 * i) % N; hop = max(0, sin(2 * pi * z / 8)) * (2.2 if i or lv < 3 else 1.4); u = SEAT[lv][i] - .03 * sin(2 * pi * (t - 2 * i - 1) / 12)
        x, y = f(min(1, max(0, u))); g = pics[(0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 3, 0)[z % 12]].split(); w, h = len(g[0]), len(g); g = [r.replace('s', 'W').replace('o', 's') if lv > 1 and z % 12 == 0 else r for r in g]   # its face catches the sun as it comes round
        o.append(rim(rows(round(x - w / 2), round(y - h / 2 - hop), ' '.join(g)))); gy = round(y + 6); r = (w - 1) / 2 - (hop > 1.5)
        sh |= {(round(x) + a, gy + c): 'n' for a in range(-5, 6) for c in (0, 1) if abs(a) <= r - c and (round(x) + a + gy + c) % 2}
    return o, sh
def cape(fr, lv, t, s):
    walk = fr.act == 'walk'; y1 = (0, 1, 2)[lv - 1]; w = (10, 11, 11.1)[lv - 1] - (walk and lv > 1); sw = lambda q: (1.2 * wave(t, 4, -.2 * q) if walk else .6 * wave(t, 1)) * q; cut = lambda u: (3 if abs(2 * u - 1) > .86 else 1 if abs(2 * u - 1) > .6 else 0)
    gold = lambda u: 's' if u < .5 else 'o' if u < .8 else 'u'
    if s == 'right':
        b = (5, 6, 6)[lv - 1] if walk else (3, 5, 7)[lv - 1]; h = round(2 * walk); return sheet(-10, y1 - h, lambda q: -4 - b * q ** 1.1 + sw(q), lambda q: 0 - 2.5 * q * walk, lambda u, q, x, y: gold(u) if y1 - h - y < 2 else 'r' if (u + .06 * q) % .36 < .22 else 'w')
    tone = lambda u, q, x, y: gold(u) if y1 - cut(u) - y < 2 else 'w' if min(abs(u - f) for f in (.24 - .06 * q, .5, .8 + .05 * q)) < .045 + .02 * (u > .5) or u > .9 else 'r'
    return sheet(-10, y1, lambda q: -5 - (w - 5) * q ** .7 + sw(q), lambda q: 4 + (w - 5) * q ** .7 + sw(q), tone, cut)
def suit_on(lv, t, s):                                 # -> his plates at home under the head, over it; each opens and shuts by itself, red cloth between them
    if lv == 1: return [], []
    e = lambda i, a: round(a * openat(t, i)); L = lv == 3; cx = -8 if L else -7
    if s == 'right': return ([move(rows(-3, -9, SPLATE), 0, e(0, 1))] if L else []) + [move(low(SCOLLAR[lv], -5, -9), 0, -e(2, 1)), move(rows(-5 if L else -4, -9, SCAP[lv]), e(1, -2), 0)], []
    caps = [move(rows(cx - 1, -9, CAPL[lv]), e(1, -2), 0), move(rows(4, -9, CAPR[lv]), e(1, 2), 0)]
    if s == 'up': return ([move(rows(-6, -8, UPLATE), 0, e(0, 2))] if L else []) + caps, [move(low(UCOLLAR[lv], cx, -9), 0, -e(2, 1))]
    return ([move(rows(-5, -9, PLATE), 0, e(0, 1))] if L else []) + caps + [move(low(COLLAR[lv], cx, -9 - (lv == 3)), 0, -e(2, 1))], []
STEEL = ('rrw rrw rrw rrw sso .oo', 'rrw rrw rww rww sou oo.')
def dress(fr, level, t):
    lv, d, b = level, fr.dir, fr.bob; s = 'right' if d == 'left' else d; walk = fr.act == 'walk'; steel = lv == 3 and not walk
    nod = int(not walk and t in (20, 21)); up = lambda p, k=0: move(p, 0, b + k)
    bt = boots(fr, s, *(('s', 'u') if steel else ('w', 'w')), 'r' if steel else 'w'); cp = up(cape(fr, lv, t, s)); arms = STEEL if steel else SLEEVE
    man = up(front(fr, COAT[lv], *arms)) if s != 'right' else up(side(fr, '.rrrr. rrrrrw rrrrrw rrrrrw ssssoo rrrrrw rrrrww', 'rw', 'o', 's'))
    ls = [bt, man, cp] if s == 'up' else [cp, bt, man]; under, over = ([], []) if walk else suit_on(lv, t, s); ls += [up(q) for q in under]
    if s == 'right' and steel: ls.append(up(rows(-3, -4, 'sWo sou .oo')))
    top = [up(q, nod) for q in [*over, *crown_on(lv, t, s, walk)]]; loose, shade = flight(lv, t, s, b) if walk else ([], {})
    if d == 'left': ls, top, loose = ([mirror(q) for q in l] for l in (ls, top, loose)); shade = mirror(shade)
    body = stack(*map(keep, ls)); body.update(move(headpx(fr), 0, nod)); body.update(stack(*map(keep, top)))
    if not walk: body = seam(body, t)
    body = {**stack(*map(keep, loose)), **body}
    return Look(close(body), glow=chips(fr, lv, t, s, d), ground=keep(shade))
def seam(px, t):                                       # the flash that runs up along the plates as one after the other shuts
    a = t - 15
    if not 0 <= a <= 6: return px
    y = -a * 4.4 + 1; return {p: 'W' if c in 'so' and y - 2.2 < p[1] <= y and not (-16 < p[1] < -10 and abs(p[0]) < 6) else c for p, c in px.items()}
CHIP = ('.ss sWo sou', 'sWso .uu.', '.s. sWu .u.', 'so uu', 'su')
def chips(fr, lv, t, s, d):                            # a splinter of his gold jumps off the crown's front point as it snaps shut
    a = life(t, 20, 5)
    if a is None or lv == 1 or fr.act == 'walk': return {}
    q = keep(rim(rows(round(3 + 1.8 * a), round(-31 - 2.2 * a + .5 * a * a), CHIP[min(4, a)]))); return mirror(q) if d == 'left' else q
