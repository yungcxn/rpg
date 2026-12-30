# set_L3.py: the king he will be: a drawn line of gold, a crowned man bigger than he is, goes a step ahead of him; at level 3 it fits and he wears it
from parts4_L1 import *
NAME = 'the king he will be'
LINE = 'A grown king of gold line walks one step ahead of him, and he grows into it.'
LEVELS = ('The line is broken and far too big for him, and it always keeps its step ahead; he wears plain blue and a low crown.',
          'The line is whole now. It waits until he has reached it and touches him at crown and shoulders: there its gold stays on him.',
          'It fits: he steps into the line, crown, armour and hem light up white, and at once the next king is drawn ahead of him, stroke by stroke.')
CROWN = {1: (-7, '''
..s...s...s..
.sss.sss.sso.
sssssssssssoo
sbosssbsssobo
.ooooooooouu.'''), 2: (-7, '''
......W......
.....sWo.....
s....syo....s
ss..sbyno..so
sbs.sbyno.sno
sbbssbynossno
sssssssssssoo
sWssssbssssou
.ooooooooouu.'''), 3: (-8, '''
.......W.......
......sWo......
......syo......
W....sbyno....s
ss...sbyno...so
sbs.sbbynno.sno
sbbssbbynnosnno
.sbbsbbynnosno.
.sbbbbWyynnnno.
.sssssWWssssoo.
.sbbsbbsbbsnno.
.ooooooooooouu.''')}
TRUNK = {1: '''
.WWWyWWyy.
bsbbWybbsn
bbsbWybsnn
bbbsssobnn
bbbbWybnnn
uuuuosuuuw
bbbbbnbnnn
bbbbbnbnnn''', 2: '''
.WWWyWWyy.
bbbWWyybnn
bsbbWybbon
bbssWyoonn
bbbbssbnnn
ssssWsoooo
bbbbsobnnn
bbbbsobnnn''', 3: '''
.sssWWsoo.
sbbbWybnno
bWbbbbbnnn
bWbbbbbnnn
bbbbbbnnnn
ssssWWoooo
bbbbsobnnn
sbbbsobnno
sssssooooo'''}
ARM = {1: '.bb bbn bbn bbn WWy .oo', 2: '.bb bbn bbn bbn sso .oo', 3: 'bbn bbn bbn sso sso .oo'}
ARM2 = {1: 'bn. bnn bnn bnn Wyy oo.', 2: 'bn. bnn bnn bnn soo oo.', 3: 'bnn bnn bnn soo soo oo.'}
SIDE = {1: '.WWWy. bbWWyn bbbWyn bbbbbn bbbbnn uuuuuo bbbbnn bbbnnn', 2: '.WWWy. bbWWyn bbbWyn bbbbbn bbbbnn sssssW bbbbnn bbbnnn', 3: '.sWWo. bbsWon bbbson bbbbso bbbbso ssssWo bbbbso bbbsoo ssssoo'}
PAD = {2: ('.ssss sbbbo sbnno .....', 'ssso. sbnno sbnno .....'), 3: ('.sWsss sbbbbo sbbnno sbnnoo .sooo.', 'sssso. sbbnno sbnnno ssnnno .oooo.')}
def hang(t, fr, q, a): return a * q ** 1.4 * (wave(t, 4, -.2 * q) if fr.act == 'walk' else wave(t, 1, -.15 * q))
def fold(u, k): return 'n' if u > .82 or abs(u - .3 - k * .04) < .07 or abs(u - .6 + k * .03) < .06 else 'b'
def cape(fr, lv, t, d):
    y1 = (-3, 0, 3)[lv - 1]; a = (.8, 1.1, 1.5)[lv - 1]; wk = fr.act == 'walk'; k = wave(t, 4 if wk else 1)
    def tone(u, q, x, y):
        c = fold(u, k)
        if lv == 3:
            e = y1 - round(hem(u)) - y
            if e < 1 or u < .03: return 's' if u < .7 else 'o'
            if u > .97: return 'o'
            if e < 2: return 'o' if u < .7 else 'u'
            if d == 'up' and (e == 4 and .12 < u < .88 or 4 <= e and abs(min(u, 1 - u) - .12) < .022): return 's' if u < .6 else 'o'
        elif lv < 3 and y1 - round(hem(u)) - y < 1: return 'y' if u < .6 else 'b'
        return c
    hem = lambda u: round(1.6 * (1 - abs(2 * u - 1))) if lv == 1 else round((0, 2, 3)[lv - 1] * abs(2 * u - 1) ** 2)
    if d == 'down':
        w = (3.6, 5, 7.5)[lv - 1]; return sheet(-9, y1, lambda q: -6 - w * q ** .8 + hang(t, fr, q, a), lambda q: 5 + w * q ** .8 + hang(t, fr, q, a), lambda u, q, x, y: 'b' if tone(u, q, x, y) == 'b' and (u < .1 or .9 < u < .95) else {'b': 'n', 'y': 'b'}.get(tone(u, q, x, y), tone(u, q, x, y)), hem)
    if d == 'up':
        w = (4.2, 5.4, 8.5)[lv - 1]; y1 += (0, 1, 3)[lv - 1]; return sheet(-11, y1, lambda q: -5 - w * q ** .7 + hang(t, fr, q, a), lambda q: 4 + w * q ** .7 + hang(t, fr, q, a), tone, hem)
    w = (3, 5, 12)[lv - 1] + (2, 3, 5)[lv - 1] * wk; hem = lambda u: round((1, 2, 4)[lv - 1] * (1 - u) ** 1.5 * wk)
    return sheet(-10, y1, lambda q: -4.6 - w * q ** (.9, 1., 1.2)[lv - 1] + hang(t, fr, q, a), lambda q: -1, tone, hem)
def man(fr, lv, t, s):                                 # everything of him but head and crown
    up = lambda p: move(p, 0, fr.bob); bt = boots(fr, s, *('uw' if lv < 3 else 'bn'), 'n'); c = up(cape(fr, lv, t, s))
    if lv == 3: bt = {p: ('s' if q == 'b' and p[1] == -2 + 0 * p[0] else q) for p, q in bt.items()}
    if s == 'right':
        ls = [c, bt, up(side(fr, SIDE[lv], 'bn', 'o', 'Wss'[lv - 1], 2))]
        if lv > 1: ls.append(up(rows(-4, -11, ('.ssso. sbbbno sbbnno' if lv == 2 else '..ssss. .sbbbno sbbbnno sbbnno. .sooo..'))))
        return ls
    f = front(fr, TRUNK[lv], ARM[lv], ARM2[lv], ax=(-8, 5) if lv < 3 else (-8, 5)); ls = [c, bt, up(f)]
    pad = up({**rows(-9 if lv == 2 else -10, -11 if lv == 3 else -10, PAD[lv][0]), **rows(4, -11 if lv == 3 else -10, PAD[lv][1])}) if lv > 1 else None
    if s == 'up': ls = [bt, up(f), c]
    return ls + ([pad] if pad else [])
def crowned(fr, lv, s): return move(crown(fr, CROWN[lv][1], CROWN[lv][0]), 0, fr.bob)
def kingkit_frame(act, s, i): import kingkit; return kingkit._frame(act, s, i)
# the grown king as one drawn line, corner by corner: x from his middle, y from his feet; the front is mirrored, the side goes on round him
HALF = ((0, -31), (2.6, -25), (5, -29), (6.6, -24), (9.6, -28), (8, -18), (6.6, -17), (6.6, -12), (4.6, -11), (8.6, -10), (10.2, -7), (10, -3), (12, 3.4), (6.6, 4), (6.4, 6), (1.8, 6), (1.4, 3), (0, 3))
SHAPE = {'down': HALF + tuple((-x, y) for x, y in HALF[-2:0:-1]),
         'right': ((0, -31), (2.6, -25), (5, -29), (6.6, -24), (9.6, -28), (8, -18), (7, -17), (8.6, -14), (7, -12), (4.4, -11), (6.4, -8), (6.2, -4), (4.4, 0), (4.4, 3), (7, 5), (1, 5), (0, 4), (-2, 5), (-14, 5), (-8.4, -3), (-7, -8), (-4.8, -11), (-6.6, -13), (-6.6, -17), (-8, -18), (-9.6, -28), (-6.6, -24), (-5, -29), (-2.6, -25))}
BACK = HALF[:8] + ((5, -11), (10, -10.4), (13, -8), (13.6, -4), (15, 4), (8, 5), (0, 5)); SHAPE['up'] = BACK + tuple((-x, y) for x, y in BACK[-2:0:-1])
BREAKS = {'down': ((-6.6, -13), (6.6, -13), (-10.4, -2), (10.4, -2)), 'right': ((5.6, -2), (-8.6, -3), (-6.6, -14))}   # where the line of level 1 is broken: crown and shoulders stay whole
BREAKS['up'] = BREAKS['down'][:2]
@functools.lru_cache(maxsize=None)
def traced(s, kx, ky, dx, dy):                         # its px in order along the way, the px inside, and which are tips of the crown
    from PIL import ImageDraw
    P = [(round(-.5 + x * kx + dx) + 40, round(y * ky + dy) + 60) for x, y in SHAPE[s]]; im = Image.new('1', (80, 100)); cuts = [(-.5 + x * kx + dx, y * ky + dy) for x, y in BREAKS[s]]; ImageDraw.Draw(im).polygon(P, fill=1, outline=1); g = im.load(); o = []
    for a, b in zip(P, P[1:] + P[:1]):
        n = max(abs(a[0] - b[0]), abs(a[1] - b[1]), 1)
        for i in range(n): o.append((round(a[0] + (b[0] - a[0]) * i / n) - 40, round(a[1] + (b[1] - a[1]) * i / n) - 60))
    o = list(dict.fromkeys(o)); full = {(x - 40, y - 60) for x in range(80) for y in range(100) if g[x, y]} | set(o)
    rim_ = [(x, round(-18 * ky + dy)) for x in range(round(-.5 - 7.6 * kx + dx), round(-.5 + 7.6 * kx + dx) + 1)]
    return tuple(o), frozenset(full), tuple((P[i][0] - 40, P[i][1] - 60) for i in [i for i, q in enumerate(SHAPE[s]) if q[1] <= -28]), tuple(q for q in rim_ if q in full), cuts
def line(s, k, dx, dy, t, gap=0., head=(), own=(), drawn=1., flash=False):   # gap: px left out round each break; head: his face and crown, it never lies over them; own: his px, where he hides it; drawn: how much of it stands
    L, S, tips, brow, cuts = traced(s, round(k[0], 2), round(k[1], 2), round(dx), round(dy)); o = {}; n = len(L); lo = max(y for _, y in L); hi = min(y for _, y in L); edge = (lo - hi) * drawn; gone = (lambda y: y - hi > edge) if s == 'up' else (lambda y: lo - y > edge)     # from behind the crown comes first
    for i, (x, y) in enumerate(L):
        if gap and any(math.hypot(x - a, y - b) < gap for a, b in cuts) or gone(y): continue
        o[x, y] = 'W' if flash or drawn < 1 and gone(y + (2 if s == 'up' else -2)) or (i / n - t / N) % 1 < .05 else 's'
    if sum(p in head or p in own for p in brow) < 3 and not gone(brow[0][1]): o.update({p: 's' if not flash else 'W' for p in brow if p not in o})     # the rim of its crown
    if s == 'down' and not gap and drawn == 1 and not flash:                                                 # its cape falls open in front
        for y in range(-10, 3):
            for m in (-1, 1): o[round(-.5 + m * (2.6 + (y + 10) * .17) * k[0] + round(dx)), y + round(dy)] = 'o'
    dark = {(x + a, y + b): 'k' for x, y in o for a, b in N4 if (x + a, y + b) not in S}
    return {p: c for p, c in {**dark, **o}.items() if p not in own and p not in head and -33 < p[0] < 32 and -45 < p[1] < 20}
def way(fr, lv, t):                                    # -> how far ahead it stands (1 a full step, 0 on him), how much of it is drawn, 1 while it fits
    near = (1, .2, 0)[lv - 1]
    if fr.act == 'walk':                               # it walks before him, then waits on its place in the grass until he has walked into it
        u = t % 12
        if lv == 1: return .92 + .08 * math.sin(2 * pi * u / 6), 1, 0
        return {0: near, 8: .92, 9: .72, 10: .45, 11: near}.get(u, 1), {1: .3, 2: .6, 3: .85}.get(u, 1), u in (11, 0)
    u = t % 24
    if lv == 1: return 1 - .28 * pulse(t, 8, 13, 14, 20), 1, 0
    if u < 8: return 1, 1, 0
    if u < 14: return 1 - (1 - near) * ease((u - 7) / 6), 1, u == 13
    if u < 18: return near, 1, u < 16
    return 1, min(1, (.2, .45, .75, .95, 1, 1)[u - 18]), 0
CHIP = ('sss. ..so ...o', '.ss sso o..', 's.. so. .oo', '.so oo. ...', '.oo ..u ...')
def chips(fr, t, spots, life=7):                       # bits of the line that drop off it: (x, y, birth)
    o = {}
    for x, y, b in spots:
        a = (t - b) % N
        if a < life: dx, dy = drift(fr, a) if fr.act == 'walk' else (0, 0); o |= rows(round(x + dx * .7), round(y + a * a * .25 + dy * .7), CHIP[min(4, a * 5 // life)])
    return {p: c for p, c in o.items() if -33 < p[0] < 32 and -45 < p[1] < 20}
def lit(px, m={'s': 'W', 'o': 's', 'u': 'o'}): return {p: m.get(c, c) for p, c in px.items()}
def dress(fr, level, t):
    lv, d = level, fr.dir; s = 'right' if d == 'left' else d; ls = man(fr, lv, t, s); cr = crowned(fr, lv, s); walk = fr.act == 'walk'
    body = stack(*map(keep, ls)); hd = headpx(kingkit_frame(fr.act, s, fr.i)); body.update(hd); body.update(rim(cr)); body = close(body); own = set(body); g = {}; fit = 0
    a, drawn, fit = way(fr, lv, t); head = set(hd) | set(rim(cr)); k = ((1.24, 1.02), (1.06, 1.02), (.9 + .1 * a, .94 + .06 * a))[lv - 1]; dx, dy = {'down': ((16, 15, 15)[lv - 1], 9), 'right': ((18, 17, 17)[lv - 1], 0), 'up': (0, -12.6)}[s]      # towards the player it stands nearer to him and beside the king, so that both are seen whole
    g = line(s, k, dx * a, dy * a, t, 2.4 if lv == 1 else 0, head=head, own=own if s != 'down' or a < .1 else (), drawn=drawn, flash=fit)
    if lv > 1: g |= chips(fr, t, (((13, -8, 15), (-15, -6, 17)) if not walk else ((-9, 2, 1),) if s == 'right' else ()))
    if fit:
        keepface = set(hd); body = {p: ({'s': 'W', 'o': 's', 'u': 'o'}.get(c, c) if p not in keepface and (lv == 3 or p[1] < -8) else c) for p, c in body.items()}
    elif lv > 1:
        gl = glint(cr, t, over='so', at0=0); body.update(gl)
    if d == 'left':
        L = mirror(body); L.update({p: c for p, c in headpx(fr).items() if p not in mirror(rim(cr))}); body = L; g = mirror(g)
    return Look(close(body), glow=g)
