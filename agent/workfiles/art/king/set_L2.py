# set_L2.py: the forbidden lining: a plain grey brown cloak, and inside it a gold tree on red; it opens with the step like a door and shuts like a book
from parts4_L1 import *
NAME = 'the forbidden lining'
LINE = 'He looks like the poorest boy in the land until he moves.'
LEVELS = ('A short, worn cloak with a patch, tied with a rope; the slit in front shines, and walking it opens a hand wide.',
          'One half stays thrown back over his white shirt and shows its red side; in the stride it swings round, and gold leaves fall out of it.',
          'Standing, a deep turned over collar and one turned corner show what is inside; walking, the cloak opens from the hem up: a gold tree on red.')
CROWN = {1: ('''
......s......
.....sWo.....
....sWrro....
s...srrro...s
ss..srrwo..so
sWsssorwosssou
ssoooosooooouu
.uuuuuuuuuuuw.''', '''
........s....
.......sWo...
......sWrro..
s....ssrrro.s
ss..sssrrwo.o
sWsssssorwosou
ssoooooosooouu
.uuuuuuuuuuuw.''', '''
......s......
.....sso.....
.....soo.....
s....soo....s
ss..ssoou..so
sWsssssoossou.
ssoooooooooou.
.uuuuuuuuuuw..'''), 2: ('''
......s......
.....sso.....
s...sWrro...s
ss.sWrrrro.so
sWssrrrrwosso
sssorrrwwoosu
sWsssrwwosoou
ssooooooooouu
.uuuuuuuuuuw.''', '''
........s....
.......sso...
s..s..sWrro..
ss.ssssrrrro.
sWssssorrrwo.
sssossorrwwou
sWsssssorwsou
ssooooooooouu
.uuuuuuuuuuw.''', '''
......s......
.....sso.....
s...ssooo...s
ss.ssooouo.so
sWsssooouosso
sssosooouoosu
sWsssssssooou
ssooooooooouu
.uuuuuuuuuuw.'''), 3: ('''
.......W.......
ss....sWo....so
sWs..sWrro..sso
.sWssWrrrrossо.
..ssorrrrwosoo.
ss.sorrrwwos.so
sWssssrwwosssou
.ssssssssssoou.
.sroosroosroou.
.uuuuuuuuuuuuw.'''.replace('о', 'o'), '''
.........W.....
ss..s...sWo....
sWs.ss.sWrro.s.
.sWssssWrrrros.
..ssssorrrrwoo.
ss.sssorrrwwos.
sWsssssorwwosou
.ssssssssssoou.
.sroosroosroou.
.uuuuuuuuuuuuw.''', '''
.......s.......
ss....sso....so
sWs..ssooo..sso
.sWsssooouosso.
..sssooooouooo.
ss.ssooouuos.so
sWssssoouosssou
.ssssssssssoou.
.sroosroosroou.
.uuuuuuuuuuuuw.''')}
TREE = '''
...........................
...........................
............sso............
............soo............
.............o.............
........ss...o...ss........
.......ssoo..o..ssoo.......
..........oo.s.oo..........
...ss......osso......ss....
..ssoo......ss......ssoo...
.....oooo...ss...oooo......
.........oo.so.oo..........
...........osso............
............sso............
...........ssoso...........
.........sso...oss.........'''
SIDETREE = '''
.........ss.....
...ss...sso.....
..ssso...o...ss.
...oo.o.oo..ssso
.......oso.oo...
......oossoo....
.....ossso......
....sssoo.oo....
...ssso.....oo..
.osss.o......ss.
ss.s...ss...ssso
...s....sso..oo.
..ss......ss....'''
def crown(fr, lv, t, s):
    g = CROWN[lv][{'down': 0, 'right': 1, 'up': 2}[s]]; px = bend(rows(-7 if lv < 3 else -8, -17 - len(g.split()), g), 0, 1, 4)
    px = glint(px, t, over='so', at0=13, per=24)
    if s != 'up' and lv > 1:                           # the stone wakes when the cloak opens
        k = opening(fr, lv, t); g = 14 + round(k * 14); px = {p: ('i' if c == 'r' else 'r' if c == 'w' else c) if k > .3 and abs(p[0] - p[1] - g) < 1.5 else c for p, c in px.items()}
    return px
def opening(fr, lv, t):                                # 0 shut, 1 open: opens fast with the step, shuts like a book; standing only a breath
    if fr.act == 'idle': return (.1, .12, .14)[lv - 1] * ease(.5 + .5 * math.sin(2 * pi * t / 12)) + (.2, .24, .26)[lv - 1] * pulse(t, 8, 11, 12, 17)
    if lv == 3: u = t % 12; return .3 + .7 * (ease((u + 1) / 6) if u < 7 else 1 - ease((u - 6) / 5.5))
    u = t % 6 / 6; hi, lo = ((.88, .15), (1., .2))[lv - 1]
    return lo + (hi - lo) * (ease((u + .1) / .6) if u < .5 else 1 - ease((u - .5) / .5) ** 1.5)
def swing(t, fr, k, a): return a * wave(t, 4 if fr.act == 'walk' else 1, -.2 * k) * k
def wool(u, x, y, lv): return 'w' if .28 < u < .36 or .6 < u < .7 or u > .87 else 'u'   # the poor side: few long folds
def rope(o, y, knot, t, fr):                            # a rope tied round it, its two ends hang and swing
    r = {p: 'sou'[(p[0] + 30) % 3] for p in o if p[1] == y and o[p] != 'k'}; k = round(wave(t, 4 if fr.act == 'walk' else 1) * .8); d = {(x, y + 1): 'w' for x, _ in r}
    return {**o, **d, **r, **({**{(knot - 2, y + 1): 'k', (knot + 2, y + 1): 'k'}, **rows(knot - 1, y - 1, 'sso soo'), **rows(knot - 1 + k, y + 1, 's.o o.o o.u')} if knot is not None else {})}
def patch(o, x, y, tone='ob'):                         # a patch with its stitches
    g = rows(x, y, 'wwwww wybbw wbbnw wbnnw wwwww'); return {**o, **{p: c for p, c in g.items() if p in o and o[p] != 'k'}}
def lining(v, q, x, y, plain=False, thin=False):       # the inside, v 0 at its free edge: a gold hem, then red with gold thread
    if thin: return 's' if v < 1 else 'o' if v < 2 else 'r'
    if v < 1: return 'W' if (y % 5 == 0) else 's'
    if v < 2: return 'o'
    return 'r' if plain else ('s' if (x + 2 * y) % 9 == 0 else 'o' if (x + 2 * y) % 9 == 1 else 'r')
def half(fr, lv, t, a, right, q, y):                   # (outer edge, where the lining begins, where the gap begins) of one half in this row, measured from the middle
    base, hem, spread, lin, gap = ((5.8, 7., 2.5, 4.4, 0), (5.8, 7.5 if right else 11, 7.5 if right else 1.5, 9.5 if right else 2.5, 2.8), (6., 11, 9.5, 11.5, 5.6))[lv - 1]
    if lv == 3 and fr.act == 'idle': H = 7.4 - 1.2 * math.sin(pi * min(1, q * 1.4)) + (3. if right else 5.) * max(0, q - .5) ** 1.3 / .406
    else: H = base + (hem - base) * q ** .7
    H += a * spread * q ** .8; g = (max(0, a - .35) / .65 if lv > 1 else 0) * gap * min(1, 1.8 * q); l = a * lin * min(1, 1.6 * q)
    if lv == 3 and g < 2.2: g = 0                      # no black slot: shut, or wide enough for his shirt and legs
    if fr.act == 'idle': g = 0; l = (1 if q > .2 else 0) * (right or a > .22 or lv == 1) + round(max(0, a - .18) * (6, 8, 11)[lv - 1] * q)
    if lv == 2 and right: g = max(g, 2.6 + 2.6 * q); l = max(l, 1.6 + 3.2 * q ** .6)     # its edge stays thrown back: his shirt, then the red
    return H, g + l, g
def tongue(u, t, go, side_=0): return round(max(0, 1.9 * math.sin(2 * pi * (1.7 * u + .2 * side_ + .12 + (t / 12 if go else .04 * wave(t))))) - .25)   # the hem breaks: between two folds it hangs higher
def frontcloak(fr, lv, t, a):
    y1 = (-2, 1, 3)[lv - 1]; o = {}; all_ = a; go = fr.act == 'walk'
    for y in range(-10, y1 + 1):
        q = (y + 10) / (y1 + 10); sw = swing(t, fr, q, (.7, 1., 1.3)[lv - 1])
        for right in (0, 1):
            a = all_ if right or lv < 3 or not go else .3 + .45 * (opening(fr, lv, t - 2) - .3)              # the wind takes one side first and wider
            if lv == 2 and right and y > -2: continue      # that half is thrown back over his shoulder: it hangs shorter
            H, L, g = half(fr, lv, t, a, right, q, y); e = round(H + (sw if right else -sw))
            for i in range(0, e + 1):
                x = i if right else -1 - i; lift = round(a * (1, 3 if right else 1, 3)[lv - 1] * (i / max(1, e)) ** 2) - (i > e - 2 and lv < 3); lift += tongue(i / max(1, e), t, go, right) if lv == 3 else 0
                if y > y1 - max(0, lift) - (lv == 1 and (x - round(sw)) % 5 == 1): continue   # the poor hem is worn to notches
                if i < g - .5: continue
                if i < L - .001: o[x, y] = 'w' if lv == 2 and right and i > L - 1.1 and i > g + 2 else lining(i - max(0, g - .5) + (lv == 2 and right), q, x, y, fr.act == 'idle', lv == 1 and L > 2.5)
                else:
                    o[x, y] = 'w' if lv == 3 and q > .35 and tongue(i / max(1, e), t, go, right) else wool(.5 + (i + .5) / (2 * e + 1) * (1 if right else -1), x, y, lv); m = i - e + (7 if not right else 0); f = y1 - lift - y; f = f if f < 1 else y1 - y
                    if lv == 3 and fr.act == 'idle' and f <= m and not right: o[x, y] = ('s' if right == 0 else 'o') if f in (0, m) or i == e else 'r'   # one corner lies turned over
    return o
def inner(fr, lv):                                     # what he wears under it: a white shirt, a gold belt
    return front(fr, '.WWWWWWWWWy. .WWWWWWWWyy. .WWWWyWWWyy. .WWWWyWWWyy. .WWWWyWWWyy. .sssssssooo. .WWWWkkWWyy. .WWWy..WWyy.', '.. .. .. .. ..', '.. .. .. .. ..', ax=(-5, 3))
def lapel(fr, lv, t):                                  # what stays turned over when he stands
    if fr.act == 'walk': return rows(-7, -11, '''
.ssss...sssoo.
ssrrsso.srrsoo
srrrrssosrrrso
.ssssso..sooo.''')
    return rows(-9, -11, '''
..sssssss.sssssso.
.ssrrrrrsssrrrrsso
ssrrsrrrsorrrsrrso
srrsrsrrsorrsrsrso
.ssrrrrrsorrrrsso.
...ssrrrsorrsso...
.....ssrsorso.....
.......ssso.......''')
def backcloak(fr, lv, t, a):
    walk = fr.act == 'walk'; y1 = (-1, 3, 7 if walk else 8)[lv - 1]; o = {}; red = set(); A = a * walk
    for y in range(-11, y1 + 1):
        q = (y + 11) / (y1 + 11); sw = swing(t, fr, q, (.7, 1.1, 1.5)[lv - 1])
        if lv == 1: l = r = 5 + 2.4 * q ** .75
        elif lv == 2: l = 5 + 5.5 * q ** .8; r = 5 + (3.5 + 5 * A) * q ** .7
        elif walk: l = r = 5 + (8 + 5.5 * a) * q ** .6
        else: l = r = 8 - 1. * math.sin(pi * min(1, q * 1.5)) + 6.4 * max(0, q - .5) ** 1.2 / .435
        x0, x1 = round(-l + sw), round(r - 1 + sw)
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, x1 - x0)
            up = (x - round(sw)) % 5 == 2 if lv == 1 else round(5 * u ** 1.5 + 2 * (1 - u) ** 4) if lv == 2 else round(3.4 * abs(2 * u - 1) ** 2)
            if y > y1 - up: continue
            foot = y1 - up - y; c = wool(u, x, y, lv); w0 = max(1, x1 - x0)
            if lv == 1:                                # a slit in the middle of the back
                m = abs(x - round(sw)); w = (y + 6) / 5 * (.6 + 3.4 * a)
                if y > -6 and m < w: c = lining(w - m - .3, q, x, y)
            elif lv == 2:                              # the right half folds over: the fold runs from the neck to the hem
                f = .92 - (.10 + .62 * a) * q ** .55 if walk else .9 - .44 * q ** .8
                if u > f: c = lining((u - f) * w0 + 1, q, x, y, not walk); c = c if foot or c == 'W' else 'o'
                elif foot == 0 and walk: c = 'o'
            o[x, y] = c
    return o
def backwalk(fr, t, a):                               # level 3 from behind, walking: the cloth opens from the hem upward, its edge curls over, folds run through it
    y1 = 7; o = {}; red = {}; g = min(1, max(0, (a - .3) / .7)); ph = 2 * pi * t / 12
    for y in range(-11, y1 + 1):
        q = (y + 11) / (y1 + 11); sw = swing(t, fr, q, 1.4); w = 5 + (7.5 + 3 * g) * q ** .62
        open_ = ease((g * 1.75 - .8 * (1 - q)) * .95) * .8 + .16 * q                                        # how much of this row has turned over: the hem goes first
        x0 = round(-w + 1.5 * g * q + sw); x1 = round(w - 1 + (2.5 * math.sin(pi * min(1, g * 1.1)) + 1) * q ** 2 + sw); W_ = x1 - x0
        e_ = x1 - open_ * W_ + 1.6 * math.sin(q * 5.5 - ph) * min(1, open_ * 3) * (.3 + .7 * q)                      # the curling edge
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, W_); z = math.sin(2 * pi * (2.3 * u + .15) - ph); up = round(2.6 * abs(2 * u - 1) ** 2 + max(0, 1.7 * z) - .2); foot = y1 - up - y
            if foot < 0: continue
            d = x - e_; f = math.sin(2 * pi * (2.1 * (x1 - x) / max(8, W_) + .25 * q) - ph)                        # d px into the lining, f its folds
            if open_ < .05 or d < 0: c = 'o' if foot < 1 else 'k' if -1 <= d and open_ > .2 and q > .3 else 'w' if d > -2.6 and open_ > .1 or z > .55 and q > .3 else 'u'
            elif d < 1: c = 'W' if (y - t) % 7 < 2 else 's'
            elif d < 2.2 + 1.2 * q * (g < .95): c = 's' if q > .6 and d < 2 else 'o'
            elif d < 3.4 + q: c = 'w'                  # the roll throws its shade on the red
            elif foot < 1 or x == x1: c = 's'
            elif foot < 2: c = 'o'
            else: c = 'w' if f > .72 and q > .4 else 'r'; red[x, y] = c
            o[x, y] = c
    for y0, r in enumerate(TREE.split()):
        y = -9 + y0; k = round(swing(t, fr, (y + 11) / 18, 1.5) + 1)
        for i, c in enumerate(r):
            p = (i - 13 + k, y)
            if c != '.' and p in red: o[p] = c if red[p] == 'r' else 'u'
    return o
def backrest(fr, t, a):                                # level 3 from behind, standing: long folds, a broken hem, one corner turned over that lifts as he breathes
    y1 = 8; o = {}; n = 5 + 24 * max(0, a - .06)
    for y in range(-11, y1 + 1):
        q = (y + 11) / (y1 + 11); sw = swing(t, fr, q, 1.); x0 = round(-6.5 - 6.5 * q ** 1.7 + sw); x1 = round(5.5 + 4.5 * q ** 1.4 + sw)
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, x1 - x0); z = math.sin(2 * pi * (2.9 * u - .12)); up = round(2.2 * max(0, u - .55) ** 1.5 * 3 + 2.4 * max(0, .18 - u) * 5 + max(0, 2.1 * z) - .3); foot = y1 - up - y
            if foot < 0: continue
            d = n - (x1 - x) - foot * .75              # inside the turned over corner
            c = 's' if 0 <= d < 1 or d >= 0 and foot < 1 else 'o' if 0 <= d < 2 else 'r' if d >= 0 else 'w' if -1.6 < d else 's' if foot < 1 and u < .6 else 'o' if foot < 1 else 'w' if z > .5 and q > .35 or u > .93 else 'u'
            o[x, y] = c
    return o
def backcollar(lv, walk):
    if walk: return rows(-7, -12, """
...ssssssso...
.ssrrrrrrrrso.
ssrrrssrrrrrso
.sorrrrssrroo.
...ssooooo....""")
    return rows(-9, -12, """
....sssssssso....
..ssrrrrrrrrsso..
.srrwrrrsrrrwrso.
srrwrrsrsrsrrwrso
srwrrrrssrrrrrwoo
.sowrrsrsrsrrwoo.
..sowrrrsrrrwoo..
...ssorrsrroo....
.....ssrsoo......
.......sso.......""")
def sidecloak(fr, lv, t, a):                           # to the right: the poor side outside; walking it lifts off his back, turns over and flies
    walk = fr.act == 'walk'; y1 = (-2, 1, 3)[lv - 1]; o = {}
    if walk and lv > 1:                                # columns from his neck to the far end: it falls from the neck and runs out over the grass, a brown edge above, red under it, gold round it
        A = min(1, a * 1.05); deg = math.degrees; red = {}; R0 = (15 + 1.5 * A, 17.5 + 4 * A)[lv - 2]; th0, th1 = (58 - 24 * A, 53 - 31 * A)[lv - 2], (86 - 10 * A, 84 - 20 * A)[lv - 2]
        for x in range(-27, 1):
            for y in range(-11, 7):
                px_, py_ = -1.5 - x, y + 10.5; r = math.hypot(px_, py_); th = deg(math.atan2(py_, px_)); q = r / R0
                th -= (3, 4)[lv - 2] * q * math.sin(2 * pi * (t / 6 - .6 * q)); v = (th - th0 + 14 * max(0, .5 - q)) / (th1 - th0 + 14 * max(0, .5 - q)); R = R0 + 1.3 * math.sin(v * 13 - 2 * pi * t / 6) - 2.5 * v * (1 - A)
                if not 0 <= v <= 1 or r > R: continue
                e = R - r; m = (.62, .1)[lv - 2] + (.38, .9)[lv - 2] * (1 - A); d = (v - m) * r * math.radians(th1 - th0)
                if v < m: c = 'o' if e < 1 else 'w' if .3 < v / m < .45 or .75 < v / m < .85 else 'u'
                elif d < 1: c = 's'
                elif e < 1.2: c = 's' if v < .7 else 'o'
                elif e < 2.2: c = 'o'
                else: c = 'w' if v > .93 or .5 < v < .56 and q > .4 and lv == 2 else 'r'; red[x, y] = 1
                o[x, y] = c
        if lv == 3:                                    # the same tree: its roots at the hem, its leaves towards his neck
            k = 4 * math.sin(2 * pi * (t / 6 - .4)); c_, s_ = math.cos(math.radians(k)), math.sin(math.radians(k))
            for j, r in enumerate(SIDETREE.split()):
                for i, c in enumerate(r):
                    x, y = -20 + i, -7 + j; x, y = round(-1.5 + (x + 1.5) * c_ - (y + 10) * s_), round(-10 + (x + 1.5) * s_ + (y + 10) * c_)
                    if c != '.' and (x, y) in red: o[x, y] = c
        return o
    back = ((2.5, 6), (4, 13), (7, 22))[lv - 1]; back = back[0] + (back[1] - back[0]) * (a if walk else a * .15)
    for y in range(-10, y1 + 1):
        q = (y + 10) / (y1 + 10); sw = swing(t, fr, q, (.8, 1.2, 1.8)[lv - 1])
        x0 = round(-4.6 - back * q ** (1.1 if walk else .9) + sw); x1 = round(3 - (5 * a * min(1, 2.2 * q) if walk else 0)); lin = 1 + 2.6 * a if walk else 1 + round(a * 4 * q)
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, x1 - x0)
            if y > y1 - (1 - u) ** 1.5 * 1.4 * a * walk - (lv == 1 and (x - round(sw)) % 4 == 1) - (lv == 2) * round(3 * u ** 2) - (lv == 3 and not walk) * round(2 * u ** 4): continue
            d = x1 - x; c = lining(d, q, x, y) if d < lin and (q > .15 or walk) else wool(.1 + .86 * u, x, y, lv)
            if lv == 3 and y > y1 - 2: c = 's' if y == y1 - (not walk) * round(2 * u ** 4) else 'o' if u < .7 else c
            if lv == 3 and u < .3 and y1 - y < 7 * (.3 - u) / .3: c = 'r' if y1 - y > 1 and x > x0 and y1 - y < 7 * (.3 - u) / .3 - 1 else 's'
            o[x, y] = c
    return o
def sidecollar(walk):
    if walk: return rows(-5, -11, '.sssss. ssrrrso .ssssoo')
    return rows(-6, -11, '''
..ssssso..
.srrrrrsso
ssrrrrrrso
srrrssrrou
ssrrrrsou.
.ssssoou..''')
LEAF = ('.ss sso oo.', 'ss. .so .o.', '.ss .so oo.', '.ss .oo ...', '... so. .o.')
def leaf(x, y, a, life, side_):                         # a leaf off the gold tree: it rocks as it falls, lies, thins
    q = a / life; g = rows(0, 0, LEAF[(0, 1, 2, 1, 0, 0, 3, 3)[min(7, int(q * 8))]]); f = min(1, q / .62)
    return move(mirror(g) if side_ else g, round(x + 2.2 * math.sin(f * 7)), round(y + 9 * f ** 1.3))
def loose(fr, lv, t):                                   # what comes off the inside: gold leaves, from level 2
    walk = fr.act == 'walk'; s = fr.dir if fr.dir != 'left' else 'right'; o = {}
    if lv > 1:
        for i, (b, x, y) in enumerate((((16, 5, -5), (4, -9, -4), (21, 9, -2)) if walk else ((12, 1, -3), (13, -4, -1)))[:lv if walk else 1]):
            g = (t - b) % N; life = 5 if walk and s == 'down' else 11
            if g < life:
                dx, dy = drift(fr, g) if walk else (0, 0); x = x if s != 'right' else -12 - 3 * i if walk else 3
                o |= leaf(x + dx * .8, y + dy * .8 + (4 if s == 'up' else 0), g, life, i % 2)
    return keep(o)
def lastlight(px, fr, lv, t):                          # when it shuts the light runs along the hem from the middle outward and goes out
    a = (t - 15) % N if fr.act == 'idle' else -1
    if not 0 <= a < 6: return px
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    r = a * 2.4; return {(x, y): ('W' if a < 2 else 's') if y == low[x] and r - 2.5 < abs(x + .5) < r + .8 else c for (x, y), c in px.items()}
def dress(fr, level, t):
    lv, d, b = level, fr.dir, fr.bob; s = 'right' if d == 'left' else d; up = lambda p: move(p, 0, b); a = opening(fr, lv, t); bt = boots(fr, s, 'u', 'w', 'r')
    if s == 'down':
        c = frontcloak(fr, lv, t, a)
        if lv == 1: c = rope(patch(c, -6, -10), -5, 3, t, fr)
        c = lastlight(c, fr, lv, t); behind = {}
        if fr.act == 'walk': behind = sheet(-9, (-1, 0, 1)[lv - 1], lambda q: -5 - 3 * q, lambda q: 4 + 3 * q, lambda u, q, x, y: 'r' if (x + 1) % 4 else 'w')
        q = steps(fr); lg = {} if lv < 2 or fr.act == 'idle' else rows(-6, -5, 'WWWWyWWWWyyy WWWWyWWWWyyy WWWyyWWWWyyy ' + ('ssssssooooo.' if q['l'] > 0 else '.sssssoooooo'))      # a long shirt, his boots step under it
        ls = [up(behind), bt, up(inner(fr, lv)), lg, up(c)] + ([up(lapel(fr, lv, t))] if lv > 2 else [])
    elif s == 'up':
        c = backcloak(fr, lv, t, a) if lv < 3 else backwalk(fr, t, a) if fr.act == 'walk' else backrest(fr, t, a)
        if lv == 1: c = rope(patch(c, 1, -11), -5, None, t, fr)
        ls = [bt, up(lastlight(c, fr, lv, t))] + ([up(backcollar(lv, fr.act == 'walk'))] if lv == 3 else [])
    else:
        ls = [bt, up(side(fr, '.WWWy. WWWWWy WWWWWy WWWWyy WWWWyy WWWWyy ssssoo .rrrww', 'Wy'))] if fr.act == 'walk' else [bt]
        c = sidecloak(fr, lv, t, a)
        if lv == 1: c = rope(c, -5, None, t, fr)
        if fr.act == 'walk': arm = side(fr, '......', 'Wy'); ls = [bt, ls[1], up(c), up(arm)] if lv == 1 else [up(c), bt, ls[1]]
        else: ls.append(up(lastlight(c, fr, lv, t)))
        if lv == 3: ls.append(up(sidecollar(fr.act == 'walk')))
        if lv == 2 and fr.act == 'idle': ls.append(up(rows(-3, -10, 'ssssso .srrso .srso. ..so..')))
    gl = loose(fr, lv, t); gl = mirror(gl) if d == 'left' else gl
    if d == 'left': ls = turned(ls)
    cr = up(crown(fr, lv, t, s)); cr = mirror(cr) if d == 'left' else cr
    body = stack(*map(keep, ls)); body.update(headpx(fr)); body.update(rim(cr))
    return Look(close(body), glow=gl)
