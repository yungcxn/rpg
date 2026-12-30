# set_L16.py: every arrow that missed: they stick in the face of his long cape, short, all at one slant, as in a shield after a battle; new ones keep coming
from parts4_L11 import *
NAME = 'every arrow that missed'
LINE = 'Every arrow that ever missed him still sticks in his cape.'
LEVELS = ('a worn blue cape to the ground with three arrows in it, and a crown with a notch shot out of it',
          'more arrows and a patched cape; a new arrow comes flying, sticks and shakes the others, and one falls into the grass',
          'the long torn cape is set with arrows in rows like a pattern, and somebody has tied a red ribbon to one')
CROWN = {1: '''
s.....s.....o
ss...sWo...oo
sWs..sso..oW.
sssssssooooW.
ssosssoosooWu
sWssssssooouu
ouuuuuuuuuuuw''', 2: '''
s.....W.....o
ss...sWo...oo
sWs..sso..oo.
sWss.sso.ooW.
ssssssssoooW.
ssrosssorooWu
sWssssssooouu
ouuuuuuuuuuuw''', 3: '''
.......W.......
s.....sWo.....o
ss....sso....oo
sWs..ssooo..oo.
sWss.ssooo.ooW.
.sssssssosoooW.
.sssssssooooWu.
.rrrrirrrrrwww.
.sWssssssoooou.
.ouuuuuuuuuuuw.'''}
FRONT = {1: '''
.rrrrrrrrrw.
WWrrrrrwwyyb
WyWWyWWyWyyb
WyWWyWWyWyyb
WyuuusouuuWb
oyWWyWWyWyuo
..WWyWWyWy..''', 2: '''
.rrrrrrrrrw.
sorrrrrwwsou
uuWuyWWuyuwu
WyWWuyuyWyyb
WyuuusouuuWb
oyWWyWWyWyuo
..WWyWWyWy..''', 3: '''
.rrrrrrrrrw.
ssorrrrwwssu
souWrrrryuou
WyWWrrrrWyyb
WyussWsssuWb
oyWWrrrwWyuo
..WWyrrwWy..'''}
SIDE = {1: '''
.rrrrr..
rrrrrwW.
wWWyWWy.
yWWyWWy.
ywuuuus.
yWWyWWy.
.yWWWWy.''', 3: '''
.rrrrr..
rrrrrwW.
wWWyrry.
yWWrrwy.
ywusssW.
yWWrrwy.
.yWWrwy.'''}
SIDE[2] = SIDE[1]
#      arrows in the cape: (how far down, how far across, feathers); the first is the one that falls and comes anew
A = {'up': {1: [(.78, .66, 'W'), (.60, .20, 'W'), (.93, .36, 'W')],
            2: [(.66, .74, 'W'), (.42, .16, 'W'), (.44, .50, 'W'), (.70, .08, 's'), (.93, .56, 'W'), (.92, .25, 's')],
            3: [(.61, .56, 's'), (.33, .14, 'W'), (.33, .42, 'W'), (.33, .70, 'W'), (.61, .08, 's'), (.61, .32, 's'), (.61, .80, 's'), (.88, .14, 'W'), (.88, .36, 'W'), (.88, .58, 'W'), (.88, .80, 'W')]},
     'right': {1: [(.62, .46, 'W'), (.96, .60, 'W')],
               2: [(.60, .42, 'W'), (.97, .32, 'W'), (.72, .98, 's')],
               3: [(.50, .40, 'W'), (.72, .36, 's'), (.94, .30, 'W'), (.70, .92, 'W'), (.96, .74, 's')]},
     'down': {1: [(-8, -1, 'W'), (-7, -8, 'W')], 2: [(-10, -2, 'W'), (-7, -8, 'W'), (-9, 2, 's')], 3: [(-10, -2, 's'), (-7, -8, 'W'), (-11, 3, 'W')]}}
HIT, OFF, DOWN = 5, 13, 17                              # a new one sticks; the old one sags; it lies
def rag(cuts, k=0.):                                  # a torn hem: cuts (from v, depth) in steps; the tongues lift one after the other
    def f(v):
        d = 0
        for i, (a, b) in enumerate(cuts):
            if v >= a: d = b + k * sin(i * 2.1 + 1)
        return 1 - max(0, d)
    return f
RAG = {1: ((0, .10), (.12, .02), (.34, .08), (.42, 0), (.66, .06), (.74, .02), (.9, .12)),
       2: ((0, .16), (.08, .04), (.26, 0), (.36, .12), (.42, .02), (.62, .05), (.68, .15), (.74, .03), (.92, .14)),
       3: ((0, .22), (.06, .10), (.18, .04), (.27, .20), (.31, .05), (.40, 0), (.56, .03), (.61, .17), (.66, .02), (.80, .08), (.88, .24), (.94, .18))}
FOLD = {'up': 'yybbbbbbnbbbbbbbbbnbbbbbbnn', 'right': 'ybbbbbbbnbbbbbnn', 'down': 'ybbbnnnnnnnnnnnnnnnnnbbn'}
def cape(fr, lv, t):                                   # the whole cape, from the neck to its torn hem
    go = fr.act == 'walk'; b = fr.bob; d = 'right' if fr.dir == 'left' else fr.dir; hit = snap(t, HIT, HIT + 6, .5) * (.4 if go else 1) if lv > 1 else 0; k = .03 * wave(t, 4) if go else .012 * wave(t, 1)
    if d in ('up', 'down'):
        sw = 1.5 * wave(t, 4, -.15) if go else .5 * wave(t, 1); w = {1: 9.2, 2: 11, 3: 13}[lv] - (d == 'down') * .6; y1 = {'up': {1: 3, 2: 5, 3: 9}, 'down': {1: 0, 2: 2, 3: 4}}[d][lv] - (1 if go and d == 'down' else 0)
        h = keys((0, 5), (.16, 6.8 if lv < 3 else 7.6), (.55, w - 1), (1, w)); e = lambda s: (y1 + 11) * s - 11 + b * (1 - s)
        A = lambda s: (-.5 - h(s) + sw * s ** 1.5 + hit * 1.2 * s, e(s)); B = lambda s: (-.5 + h(s) + sw * s ** 1.5 + hit * .6 * s, e(s))
    else:
        sw = wave(t, 4, -.1) if go else .35 * wave(t, 1); far, low = {1: (13, 2), 2: (17, 4), 3: (22, 6)}[lv]
        if go: far += {1: 3, 2: 4, 3: 5}[lv]; low = {1: -1, 2: 0, 3: 2}[lv]
        A = lambda s: (-2.5 - far * s ** (1. if go else 1.15) - 1.5 * hit * s, -10 + b * (1 - s) + (low + 10 - (5 if go else 0)) * s + (1.05 * wave(t, 4, -s * .4) * s if go else 0))
        B = lambda s: (.5 - (4.5 + lv if go else 2.5 + lv) * s ** 1.3, -10 + b * (1 - s) + (low + 10 + (1 if go else 0)) * s + (.8 * wave(t, 4, -s * .4 - .1) * s if go else 0))
    f = FOLD[d]; tone = lambda s, v: pick(f, max(0, min(.999, v + .02 * sin(s * 5 + 2 * pi * t / N) * s)))
    c = Cloth(A, B, tone, rag(RAG[lv], k)); c.px = hemline(c.px, 'y' if lv == 1 else 'yn' if lv == 2 else 'Wyn'); return c
SEAM = {2: ((.36, .30, 'uuuu uuuw uuww'), (.84, .44, 'yyyy yyyb')), 3: ()}
def patches(c, fr, lv):                                # other cloth sewn over the worst holes, red thread round it
    o = {}
    for s, v, g in SEAM.get(lv, ()):
        if fr.dir == 'down': continue
        x, y = c.at(s, v); q = rows(round(x) - 2, round(y) - 1, g); r = [p for p in grow_(q) if (p[0] + p[1]) % 2 and p[1] >= min(b for _, b in q) - 1]; o |= ({p: 'r' for p in r} if fr.dir == 'up' else {}) | q
    return {p: l for p, l in o.items() if p in c.px}
def grow_(px): return sorted({(x + a, y + b) for x, y in px for a, b in N4} - set(px))
def arrows(fr, lv, t, c):                              # (where, feather, how it shakes) of each arrow; the one in the air and the one in the grass
    d = 'right' if fr.dir == 'left' else fr.dir; go = fr.act == 'walk'; way = 1 if d == 'up' else -1; L, air, lie = [], {}, {}
    for i, (a, b, f) in enumerate(A[d][lv]):
        x, y = (a + .6 * (wave(t, 4, -.15) if go else 0), b + fr.bob) if d == 'down' else c.at(a, b)
        beat = (t + i * 5) % 12 if go else 99; tip = {0: 1, 1: -1}.get(beat, 0)
        if not go and lv > 1 and HIT <= t < HIT + 6: tip = (-1, 1, -1, 1, 0, 0)[max(0, min(5, t - HIT - i % 3))] if t - HIT - i % 3 >= 0 else 0
        if i == 0 and lv == 1 and not go: tip = {9: -1, 10: -1, 11: 1, 12: -1, 13: 0}.get(t, 0)
        if i == 0 and lv > 1:
            if HIT - 4 <= t < HIT: r = (HIT - t) * 6; air = rim(stuck(x + way * r, y - r, way, 5, f, hole=True)); continue
            if t == HIT: tip = 0
            elif OFF <= t < DOWN: k = t - OFF; q = stuck(x + way * k * 1.6, y + (0, 1, 4, 9)[k], way, (-1, -1, 0, 0)[k], f, k == 0, d != 'up'); air = rim(q); continue
            elif t >= DOWN or t < HIT - 4:
                k = (t - DOWN) % N; dx, dy = left_behind(fr, k); y0 = {'up': 9, 'right': 6, 'down': 5}[d] + (lv == 3) * 2; q = lying(round(x + way * 7 + dx), round(y0 + dy), way, f)
                if k > 5: q = {p: l for p, l in q.items() if (p[0] * 7 + p[1] * 3) % 6 > k - 6}
                lie = rim(q) if k < 6 else q; continue
        L.append((x, y, f, tip, True))
    return L, way, air, lie
def lying(x, y, way, f): return {(x + way * a, y + b): l for a, b, l in ((-4, 0, 'W'), (-3, 0, 'u'), (-2, 0, 'u'), (-1, 0, 'o'), (0, 0, 'u'), (1, 0, 'u'), (2, 0, 'u'), (1, -1, f), (2, -1, f), (3, -1, f), (2, 1, LO[f]), (3, 1, LO[f]), (1, 1, LO[f]))}
def tied(fr, L, way, t):                               # one ribbon, knotted to a shaft, hangs down over the others
    d = fr.dir; go = fr.act == 'walk'; x, y, *_ = L[{'down': -2, 'up': -1}.get(d, -3 if go else -4)]; x += way * (3 if d != 'down' else 4); y -= 2 if d != 'down' else 3; o = {}
    for i in range(8 if go else 7):
        q = i / 9; sx = (-i * .8 if d in ('right', 'left') and go else 0) + 1.3 * q * wave(t, 4 if go else 1, -q * .8) + (way * .25 * i if d == 'down' else 0); yy = y + i * (.55 if d in ('right', 'left') and go else 1); o[round(x + sx), round(yy)] = 'r' if (i + (t // 3 if go else t // 6)) % 6 else 'w'
    return o
FEATHER = ('.WW WWy .y.', 'WW. .Wy ..y', '.W .W yy', 'W. .y')
def down(fr, lv, t, L, way):                           # a small feather that a hit or a hard step shakes off
    o = {}; go = fr.act == 'walk'; t0 = HIT + 1 if lv > 1 else 14; a = (t - t0) % N
    if a > 8 or not L: return o
    x, y = L[-1][:2]; gx, gy = left_behind(fr, a) if go else (0, 0)
    return inside(rows(round(x + way * 5 + 2 * sin(a * .9) + gx * .7), round(y - 4 + a + gy * .7), FEATHER[min(3, a // 2)]))
def dress(fr, level, t):
    d, lv = fr.dir, level; up = lambda p: move(p, 0, fr.bob); bt = boots(fr, 'uuw', 'yyb', 'uuw', 'uww'); cr = glint(crown(fr, CROWN[lv], t=t, tilt=0), t, at0=14)
    c = cape(fr, lv, t); L, way, air, lie = arrows(fr, lv, t, c); ck = c.px | patches(c, fr, lv); ar = {}
    for x, y, f, tip, h in sorted(L, key=lambda q: (q[1], q[0])): ar.update(stuck(x, y, way, tip, f, h, d != 'up'))
    ar = {**shade(ar, ck), **ar} if d != 'down' else ar; rb = tied(fr, L, way, t) if lv == 3 else {}
    if d == 'down': ls = [ar, rb, ck, bt, up(rows(-6, -10, FRONT[lv]))]
    elif d == 'up': ls = [bt, ck | ar | rb, up(rows(-5, -11, 'rrrrrrrrww .rrrrrwww.'))]
    else:
        ls = [ck | ar | rb, bt, up(rows(-4, -10, SIDE[lv])), up(sleeve(fr, 'W', 'y', 'u'))]
        if d == 'left': ls = [mirror(q) for q in ls]; air = mirror(air); lie = mirror(lie)
    body = stack(*ls); body.update(headpx(fr)); body.update(rim(cr))
    g = down(fr, lv, t, L, way); g = mirror(g) if d == 'left' else g
    return Look(close(inside(body)), glow=g | (inside(air) if len(inside(air)) > 9 else {}), ground=inside(lie) if len(inside(lie)) > 5 else {})
