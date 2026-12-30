# set_L3.py: the king he will be: a contour of gold line, always the outline of his own level 3, goes a step ahead of him; at level 3 it fits and he wears it
from parts3_L1 import *
NAME = 'the king he will be'
LINE = 'A grown king of gold line walks one step ahead of him, and he grows into it.'
LEVELS = ('The line is broken and far too big for him; he wears plain blue and a low crown.',
          'The line is whole and touches him at crown and shoulders: there its gold stays on him.',
          'It fits: the line is now the edge of his armour, the hem of his cape and his tall crown, and at every step the next one is already drawn ahead.')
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
@functools.lru_cache(maxsize=None)
def grown(s, act='idle', i=0):                         # the px he fills at level 3, standing
    fr = kingkit_frame(act, s, i); ls = man(fr, 3, 0, s); return frozenset(stack(*ls, headpx(fr), crowned(fr, 3, s)))
def kingkit_frame(act, s, i): import kingkit; return kingkit._frame(act, s, i)
def scaled(S, kx, ky, dx=0., dy=0.): return {(x, y) for x in range(-34, 34) for y in range(-47, 21) if (math.floor((x + .5 - dx) / kx), math.floor((y + .5 - dy) / ky)) in S}
@functools.lru_cache(maxsize=None)
def contour(s, kx, ky, dx, dy):                        # its line in order along the edge, and the dark px on its outer side
    S = scaled(grown(s), kx, ky, dx, dy); S = {p for p in S if sum((p[0] + a, p[1] + b) in S for a, b in N4) > 1}
    out = {p for p in S if any((p[0] + a, p[1] + b) not in S for a, b in N4)}
    cx, cy = dx, dy - 14 * ky; line = sorted(out, key=lambda p: math.atan2(p[0] + .5 - cx, -(p[1] - cy)))
    return tuple(line), frozenset(S)
def line(s, k, dx, dy, t, dash=0, part=1., glow=None, own=(), low=0):   # dash: how much of 12 px is drawn; part: drawn from the feet up; own: his px, it never lies over him
    L, S = contour(s, round(k[0], 2), round(k[1], 2), round(dx), round(dy)); o = {}; n = len(L); y0, y1 = max(p[1] for p in L), min(p[1] for p in L)
    for i, (x, y) in enumerate(L):
        if dash and (i + t // 2) % 17 >= dash: continue
        if y < y0 - (y0 - y1) * part: continue
        g = ((i / n - t / N * 2) % 1); c = 'W' if glow is None and g < .05 or glow else 's' if x < dx + 6 else 'o'
        o[x, y] = c
    dark = {(x + a, y + b): 'k' for x, y in o for a, b in N4 if (x + a, y + b) not in S}
    return {p: c for p, c in {**dark, **o}.items() if p not in own and -33 < p[0] < 32 and -45 < p[1] < 20}
AHEAD = {'down': (0, 1), 'up': (0, -1), 'right': (1, 0), 'left': (-1, 0)}
CHIP = ('sss. ..so ...o', '.ss sso o..', 's.. so. .oo', '.so oo. ...', '.oo ..u ...')
def chips(fr, t, spots, life=7):                       # bits of the line that drop off it: (x, y, birth)
    o = {}
    for x, y, b in spots:
        a = (t - b) % N
        if a < life: dx, dy = drift(fr, a) if fr.act == 'walk' else (0, 0); o |= rows(round(x + dx * .7), round(y + a * a * .25 + dy * .7), CHIP[min(4, a * 5 // life)])
    return {p: c for p, c in o.items() if -33 < p[0] < 32 and -45 < p[1] < 20}
def lit(px, m={'s': 'W', 'o': 's', 'u': 'o'}): return {p: m.get(c, c) for p, c in px.items()}
def dress(fr, level, t):
    lv, d = level, fr.dir; s = 'right' if d == 'left' else d; ls = man(fr, lv, t, s); cr = crowned(fr, lv, s); walk = fr.act == 'walk'; ax, ay = AHEAD[s]
    body = stack(*map(keep, ls)); hd = headpx(kingkit_frame(fr.act, s, fr.i)); body.update(hd); body.update(rim(cr)); body = close(body); own = set(body); g = {}; fit = 0
    if lv == 1:
        if walk: u = t % 6 / 6; a = 6 + 2.5 * math.sin(2 * pi * u); k = (1.3, 1.24); g = line(s, k, ax * a * 1.2, ay * a + (2 if s != 'up' else 1), t, 13, own=own)
        else: a = pulse(t, 8, 12, 14, 18); k = (1.32 - .18 * a, 1.26 - .12 * a); g = line(s, k, 0, 2, t, 13, own=own)
        g |= chips(fr, t, ((15, -14, 3), (-18, -6, 15)))
    elif lv == 2:
        if walk: u = t % 3; a = (7, 5, 2)[u]; g = line(s, (1.14, 1.1), ax * a * 1.4, ay * a + 1, t, 0, own=own); fit = u == 2
        else: a = pulse(t, 7, 11, 14, 18); g = line(s, (1.16 - .1 * a, 1.12 - .07 * a), 0, 1, t, 0, own=own); fit = 11 <= t <= 13
        g |= chips(fr, t, ((13, -12, 11), (-15, -10, 14), (10, -24, 12)))
    else:
        if walk:
            u = t % 6; a = (13, 12, 10, 7, 4, 0)[u]; part = (.35, .75, 1, 1, 1, 1)[u]; fit = {5: 1, 0: 2}.get(u, 0)
            if s == 'up': a = min(a, 10)
            g = line(s, (1, 1), ax * a * 1.15, ay * a, t, 0, part, own=own) if a else {}
        elif 6 <= t < 16:
            u = t - 6; part = (.2, .45, .75, 1, 1, 1, 1, 1, 1, 1)[u]; a = (8, 8, 8, 8, 8, 7, 5, 3, 1, 0)[u]; g = line(s, (1, 1), ax * a, ay * a, t, 0, part, own=own) if a > 1 else {}; fit = {8: 1, 9: 2}.get(u, 0)
        g |= chips(fr, t, ((15, -10, 16), (-17, -8, 17), (9, -27, 15)) if not walk else ((14, -8, 5), (-16, -6, 17)))
    if fit:
        keepface = set(hd); body = {p: ({'s': 'W', 'o': 's', 'u': 'o'}.get(c, c) if p not in keepface and (lv == 2 and p[1] < -8 or lv == 3 and (p[1] > -10 if fit == 1 else p[1] < -8)) else c) for p, c in body.items()}
    elif lv > 1:
        gl = glint(cr, t, over='so', at0=0); body.update(gl)
    if d == 'left':
        L = mirror(body); L.update({p: c for p, c in headpx(fr).items() if p not in mirror(rim(cr))}); body = L; g = mirror(g)
    return Look(close(body), glow=g)
