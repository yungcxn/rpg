# set_L9.py: the cape with two stories: a stiff cape out of slats, a red one with a gold lion and a blue one with a white tower; the slats go over one after the other, clap clap clap
from parts3_L7 import *
NAME = 'the cape with two stories'
LINE = 'Going left he wears the red lion, going right the blue tower, and it turns over like shutters.'
LEVELS = ('A stiff cape in two colours: red when he goes left, blue when he goes right, edged with gold.',
          'Now each side has its picture, a gold lion and a white tower; the slats turn over one after the other.',
          'Wide as his arms, and the coat turns over with it; on the red side he leaves gold paw prints, on the blue side a paved road.')
LION = {2: '''
..ss.......s
.ssss.....s.
sosrs.....s.
sssssssss.s.
.sossssssso.
..ssssssso..
..so.so.so..
..s..o..s.o.
.ss.oo.ss.oo''', 3: '''
...sss.........ss
..sssss.......s.s
.sosoWss......s..
sssssoss......s..
ossssossssssss...
.ssoosssssssssss.
..sosssssssssooo.
...ossssssssooo..
...ss.oo.ss.oo...
...so.o..so..oo..
..ss.oo.ss..oo...'''}
TOWER = {2: '''
W.WW.Wy.yy
WWWWWyyyyy
.WWWWyyyy.
..WWWyyy..
..WWnnyy..
..WWnnyy..
..WWWyyy..
.WWWnnyyy.
WWWWnnyyyy''', 3: '''
......ss.........
......srr........
..W.W.W.y.y......
..WWWWWyyyy......
...WWWyyyy.......
...WWnnyyy...W.y.
...WWnnyyy...WWyy
W.W.WWyyy.y.yWWyy
WWWWWWyyyyyyyWnny
WWWWWnnnyyyyyWWyy
WWWWWnnnyyyyyWWyy'''}
SMALL = {'r': '''
..sss..s.
.sssss..s
sosrss..s
.sssss.s.
..ssssss.
.osossss.
...sssso.
...so.so.
..ss.ss..''', 'b': '''
W.W.y.y
WWWyyyy
.WWWyy.
.WWnyy.
.WWnyy.
.WWWyy.
.WWWyyy
WWnnyyy
WWnnyyy'''}
CROWN = {1: ('...ss... s..sWs.. ss.sWs.. sWsssss. ssrrsrrs .sssssss', '.oo..oo. .oo..oo. .oooooo. .oyoooyu oobooobu ooouuuu.'),
         2: ('....s... ...ss... s..sWs.. ss.sWs.. sWsssWs. sWssssss ssrrsrrs .sssssss', '.oo.oo.. .ooooo.. ..oyo..o ..obo..o .oobo.ou .oooooou oyboooyb ooouuuu.'),
         3: ('.....s.. ....ss.. ....sWs. s...sWs. ss..sWs. sWs.sWWs .sWssWss sWssssss ssrrssrr srWrsrWr .sssssss', '.oo.oo.. .ooooo.. .ooooo.. ..oyo.o. ..obo.oo .oobo.ou .oooooou oooooouu oyyooyyu obboobbu ooouuuu.')}
def crownof(fr, lv, t, s):
    l, r = (g.split() for g in CROWN[lv]); l = [q.ljust(8, '.') for q in l]; r = [q.ljust(8, '.') for q in r]
    if s == 'down': g = [a + b for a, b in zip(l, r)]
    elif s == 'up': g = [(b[::-1].replace('u', 's').replace('y', 'o').replace('b', 'o') + a[::-1].replace('W', 'o').replace('r', 'u').replace('s', 'o')) for a, b in zip(l, r)]
    else: sw = lambda q: q; g = [b[::-1].replace('u', 's') + b for b in r] if s == 'right' else [a[::-1] + a for a in l]
    if s == 'left': g = [q.replace('s', 's') for q in g]; g = [q[:8] + q[8:].replace('s', 'o').replace('W', 's') for q in g]
    return glint(crown(fr, ' '.join(g), -8, -17 + (lv > 0) * 0, 1, 4), t, 'so', 9)
def face(c, w, h, sl, lv, pic=None, at_=None):         # one side of the screen: its colour in slats, gold all round, the picture on it
    dark = {'r': 'w', 'b': 'n'}[c]; o = {}
    for x in range(w):
        for y in range(h):
            e = min(x, w - 1 - x); o[x, y] = ('s' if x < w * .6 else 'o') if e == 0 or y == 0 or y == h - 2 else ('o' if x < w * .6 else 'u') if y == h - 1 else dark if x % sl == sl - 1 or x % (2 * sl) >= sl and y > h * .72 else c
    if pic:
        g = pic.split(); x0, y0 = at_ or ((w - len(g[0])) // 2, (h - 1 - len(g)) // 2 + 1); q = rows(x0, y0, pic)
        q = {p: k for p, k in q.items() if 0 < p[0] < w - 1 and 0 < p[1] < h - 2}; o.update({p: dark for p in rim(q) if p in o and 0 < p[0] < w - 1 and 0 < p[1] < h - 2}); o.update(q)
    return o
def turnof(t, i, starts, gap=.7, long=2.6):            # how many half turns slat i has made: a turn begins at each start and runs from edge to edge
    return sum(ease((t - s - i * gap) / long) for s in starts)
def screen(A, B, w, h, sl, t, starts, x0, y0, lean=lambda y: 0, flap=lambda i: 0):   # the slats, each turned as far as it has come; a gold edge where it stands across
    o = {}; F = (A, B)
    for i in range(math.ceil(w / sl)):
        p = turnof(t, i, starts); k = abs(cos(pi * p)); f = F[int(round(p)) % 2]; n = min(sl, w - i * sl); m = max(1, round(n * k)); a = i * sl + (n - m) // 2; d = round(flap(i)) - (i % 2)
        for y in range(h):
            for x in range(i * sl, i * sl + n):
                if m < n and not a <= x < a + m: c = 'k'
                elif m < n and (x == a or m == 1): c = 's' if x < w * .6 else 'o'
                else: c = f[i * sl + (int((x - a) * n / m) if m < n else x - i * sl), y]
                o[x + x0 + round(lean(y / h)), y + y0 + d] = c
    return o
def clap(t, starts): return [round(s + 1.5) for s in starts]
SIZE = {1: (16, 11, 4), 2: (20, 14, 4), 3: (24, 17, 4)}
COATS = dict(r=('.rrrrrrw. rrsrrrrww .rsrrrw. .ssssoou. .rrrrrww. rrrrrrrww sssssoooo', 'rrw rrw rrw sou .oo', 'rrw rrw rww sou oo.'),
             b=('.bbbbbbn. bbWbbbbnn .bWbbbn. .ssssoou. .bbbbbnn. bbbbbbbnn sssssoooo', 'bbn bbn bbn sou .oo', 'bbn bbn bnn sou oo.'))
def coat(l, r):                                        # split down the middle
    a, b = COATS[l], COATS[r]; return ' '.join(p[:4] + ('s' if i != 3 else 's') + q[5:] for i, (p, q) in enumerate(zip(a[0].split(), b[0].split()))), a[1], b[2]
def pic(lv, c): return None if lv == 1 else (LION if c == 'r' else TOWER)[lv]
def dress(fr, level, t):
    lv, d, b = level, fr.dir, fr.bob; walk = fr.act == 'walk'; up = lambda p: move(p, 0, b); w, h, sl = SIZE[lv]; ground = {}
    beat = lambda i: (1.2 * math.sin(2 * pi * (t / 6 - i * .22)) if walk else 0); ST = (4, 16); y0 = -12 if lv < 3 else -13
    if d in ('down', 'up'):
        bt = boots(fr, d, 'u', 'w', 'W'); half = turnof(t, 2, ST) if lv == 3 else 0; l, r = ('r', 'b') if round(half) % 2 == 0 else ('b', 'r')
        if d == 'up': l, r = r, l
        man = up(front(fr, *coat(l, r)))
    else: c = 'b' if d == 'right' else 'r'; bt = boots(fr, 'right', 'u', 'w', 'W'); X = {'b': '.bbbb. bbbbbn bbbbbn bbbbbn ssssoo bbbbbn bbbbnn', 'r': '.rrrr. rrrrrw rrrrrw rrrrrw ssssoo rrrrrw rrrrww'}[c]; man = up(side(fr, X, {'b': 'yb', 'r': 'rw'}[c], 'o', 's'))
    if d == 'up':
        A, B = (face(c, w, h, sl, lv, pic(lv, c)) for c in 'rb'); sw = (.8 * wave(t, 4) if walk else 0)
        s = screen(A, B, w, h, sl, t, ST, -w // 2, y0, lambda v: sw * v, beat); ls = [bt, man, up(s)]
    elif d == 'down':
        hw = (8, 10, 12)[lv - 1]; hh = h - 1; ps = {c: (SMALL[c] if lv > 1 else None) for c in 'rb'}; tr = [turnof(t, 0, ST)]
        L = [face(c, 2 * hw, hh, sl, lv) for c in 'rb']
        for F, c1, c2 in ((L[0], 'r', 'b'), (L[1], 'b', 'r')):
            q = face(c2, 2 * hw, hh, sl, lv); F.update({p: k for p, k in q.items() if p[0] >= hw})
            if lv > 1:
                for c, right in ((c1, 0), (c2, 1)):
                    g = SMALL[c].split(); x = (1 if lv == 2 else 1) if not right else 2 * hw - 1 - len(g[0]); m = rows(x, 2 + (lv == 3), SMALL[c]); F.update({p: {'r': 'w', 'b': 'n'}[c] for p in rim(m) if p in F and 0 < p[0] < 2 * hw - 1 and 0 < p[1] < hh - 2}); F.update({p: k for p, k in m.items() if 0 < p[0] < 2 * hw - 1})
        sw = (.8 * wave(t, 4) if walk else 0); s = screen(L[0], L[1], 2 * hw, hh, sl, t, ST, -hw, y0, lambda v: sw * v, beat); ls = [up(s), bt, man]
    else:
        c, o = ('b', 'r') if d == 'right' else ('r', 'b'); sw = (12, 16, 20)[lv - 1]; P = pic(lv, c)
        if d == 'left': flipx = lambda q: {(sw - 1 - x, y): k for (x, y), k in q.items()}
        else: flipx = lambda q: q
        A, B = flipx(face(c, sw, h, sl, lv, P)), flipx(face(o, sw, h, sl, lv, pic(lv, o)))
        lean = (lambda v: -(3 + 1.2 * wave(t, 4, -.1)) * v) if walk else (lambda v: 0)
        s = screen(A, B, sw, h, sl, t, (9, 12.5), -sw - 1, y0, lean, beat); ls = [up(s), bt, man]
    if d == 'left': ls = [mirror(q) for q in ls]
    cr = up(crownof(fr, lv, t, d)); body = stack(*map(keep, ls)); body.update(headpx(fr)); body.update(rim(cr))
    return Look(close(body), ground=keep(ground))
