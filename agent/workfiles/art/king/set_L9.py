# set_L9.py: the cape with two stories: a stiff cape out of five slats that hang from his neck, a wine red face with a gold lion and a white one with a navy castle; the slats go over one after the other like shutters
from parts4_L9 import *
NAME = 'the cape with two stories'
LINE = 'Going left he wears the red lion, going right the white castle, and it turns over like shutters.'
LEVELS = ('A stiff cape with two faces: red with a gold paw when he goes left, white with a dark gate when he goes right.',
          'The paw is a lion\'s head with open jaws, the gate a whole tower; the foot of the cape is cut in points, and a turn throws off embers or feathers.',
          'The lion leaps with its whole body, the tower is a castle with its flag; the red side leaves gold paw prints in the grass, the white one paving stones.')
PAWS = '''
..s.s..
s.s.s.o
s.....o
..sso..
.sssoo.
.sssoo.'''
GATE = '''
n.nnn.n
nnnnnnn
nnbsbnn
nbsssbn
nbsssbn'''
HEAD = '''
....oo.o..
.sssuoouo.
sswssuoouo
sssssuouoo
kWssssuouo
.r.sssuoo.
W.rssuouoo
sssssuoo..
.sss..oo..'''
TOWER = '''
nn.nn.nn
nnnnnnnn
.bnnnnn.
.bnsnnn.
.bnsnnn.
.bnnnnn.
.bnssnn.
.bssssn.
bbssssnn'''
BIGHEAD = '''
.....oo..o..
..sssuooouo.
.ssssouoouoo
sswwssuoouo.
sssssssuoouo
kWsWsssuouoo
.r.rsssouoo.
.rr.sssuouoo
W.Wssssuoo..
sssssouoouo.
.sss..uoo...'''
BIGTOWER = '''
nn.nnn.nn
nn.nnn.nn
nnnnnnnnn
.bnnnnnn.
.bnnsnnn.
.bnnsnnn.
.bnnnnnn.
.bnnnnnn.
.bnsssnn.
.bsssssn.
.bsssssn.
bbsssssnn'''
REARING = '''
..s.oo........oo.
.ssssuo......o..s
sswssuoo....s....
kWsssuoo....s....
.rsssouoo....ss..
s.ssssuossssssss.
.ssssssssssssssss
......sssssssssss
sssssssss...ossss
s...........osso.
.........sssss.ss
.........s....sss'''
CASTLE = '''
.....rr.......
.....rrr......
.....n........
..nn.nn.nn....
..nnnnnnnn....
...bnsnnn.....
n.nbnsnnnn.n.n
nnnbnnnnnnnnnn
bnnnnnnnnnnnnn
bnnnssssnnnnnn
bnnssssssnnnnn
bnnssssssnnnnn
bnnssssssnnnnn'''
LITTLE = '''
n.nn.n
nnnnnn
.bnnn.
.bnsn.
.bnnn.
.bssn.
bbssnn'''
BEHIND = {1: (PAWS, GATE), 2: (HEAD, TOWER), 3: (REARING, CASTLE)}; ASIDE = {1: (PAWS, GATE), 2: (HEAD, LITTLE), 3: (BIGHEAD, TOWER)}
CROWN = {1: '''
..s..s.....
.ss.ss.so.o
sss.ss.so.o
sssssssoooo
srrsrsWWoWu
.uuuuuuuuw.''', 2: '''
..s...s......
.ss..ss.so.oo
sss.sss.so.oo
ssssssssooooo
srrsrrsWWoWWo
.uuuuuuuuuuw.''', 3: '''
..W............
..s...s..WW..oo
.sss..ss.ss..oo
.sss.sss.ss..oo
sssssssssoooooo
sooosooossoosso
srrsrrssWWoWWou
ssssssssooooouu
.uuuuuuuuuuuuw.'''}
SIDECROWN = {1: ('..s..s..s. .ss.ss.ss. sss.ss.sso sssssssooo srrsrrsrro .uuuuuuuw.', 'ss..ss..oo ss..ss..oo ss..ss..oo sssssssooo sWWsWWoWWo .uuuuuuuw.'),
             2: ('...s...s...s ..ss..ss..so .sss.sss.soo ssss.sss.soo sssssssssooo srrsrrsrrorr .uuuuuuuuuw.', '.....ss..... sss..ss..ooo sss..ss..ooo sss..ss..ooo sssssssssooo sWWsWWsWWoWW .uuuuuuuuuw.'),
             3: ('...W...s...s.. ..ss..ss..so.. .sss.sss.sso.o ssss.sss.sso.o ssssssssssoooo sooosooosoosso srrsrrssrrorro ssssssssoooooo .uuuuuuuuuuuw.', '.....WWWs..... sss..ssso..ooo sss..ssso..ooo sss..ssso..ooo ssssssssssoooo sooosooosoosso sWWsWWssWWoWWo ssssssssoooooo .uuuuuuuuuuuw.')}
def crownof(fr, lv, t, d):
    if d in ('left', 'right'):
        g = SIDECROWN[lv][d == 'right']; q = crown(fr, g, -(len(g.split()[0]) // 2), -17, 1, 4)
    else:
        g = CROWN[lv]; q = crown(fr, g, -(len(g.split()[0]) // 2) - 1 + (lv == 3), -17, 1, 4)
        if d == 'up': q = {(-1 - x, y): {'r': 'W', 'W': 'r'}.get(c, c) for (x, y), c in q.items()}; q = {(x, y): {'s': 'o'}.get(c, c) if x > 2 else {'o': 's', 'u': 'o'}.get(c, c) if x < 0 and y < -17 else c for (x, y), c in q.items()}
    return glint(q, t, 'so', 9)
def shape(lv, d):                                      # the rows of the cape: from the neck over the shoulders to the hem; from the side the near edge runs down his back
    top, half, low = ((6, 10, -1), (6, 13, 2), (7, 16, 3 if d == 'down' else 5))[lv - 1]; o = {}
    if d in ('left', 'right'): low = (0, 2, 4)[lv - 1]
    for y in range(-11, low + 1):
        q = (y + 11) / (low + 11)
        if d in ('left', 'right'): back = (14, 18, 24)[lv - 1]; o[y] = (round(-5 - (back - 5) * (.22 * min(1, q * 5) + .78 * q)), round(-3 - 1.6 * q))
        else: h = round(top + (half - top) * q) - (y == -11); o[y] = (-h, h - 1)
    return o
def faces(lv, R, d):                                   # face(side of the cloth, u, x, y): folds, the edge, the picture; from the front the big picture is behind him, a small one stands at each side
    low = max(R); pic = []; side = d in ('left', 'right')
    for n, g in enumerate((ASIDE if side else BEHIND)[lv] if d != 'down' else (PAWS, LITTLE)):
        r = g.split(); r = [q[::-1] for q in r] if side and n == 0 else r; w = len(r[0]); y0 = low - 1 - len(r); a, b = R[y0 + len(r) // 2]
        if d == 'down': y0 -= lv == 3; q = {**rows(R[low][0] + 2 + (lv == 3), y0, g), **rows(R[low][1] - w - (lv == 3), y0, g)} if lv > 1 else {}
        else: q = rows((b - w - (2 if n else 1) if side else (a + b - w + 2) // 2), y0, ' '.join(r))
        pic.append((q, {p for p in rim(q) if p not in q}))
    def f(s, u, x, y):
        a, b = R[min(y, low)]; edge = x <= a or x >= b; z = u * SLATS % 1; w = (b - a + 1) / SLATS
        if y >= low or edge: return ('s' if u < .5 else 'o') if s == 0 else 'u' if y > low or x >= b or lv == 1 else 'o'
        q, r = pic[s]
        if (x, y) in q: return q[x, y]
        if (x, y) in r: return 'r' if s == 0 else 'W' if u < .8 else 'y'
        last = (1 - z) * w < 1 and u < .98
        return ('w' if last or u > .9 else 'r') if s == 0 else ('y' if last or u > .86 else 'W')
    return f
def turnof(t, i, s, gap=.8, long=4.): return min(1, max(0, (t - s - i * gap) / long))
def looks(d, t): return {'down': 'left' if 2 <= t < 10 else 'right' if 14 <= t < 22 else d, 'up': 'left' if 2 <= t < 10 else 'right' if 14 <= t < 22 else d}.get(d, 'down' if 5 <= t < 18 else d)   # standing, he turns his head to the side the cape turns to
ST = dict(down=(3, 15), up=(3, 15), right=(6, 15), left=(6, 15))
def turns(d, go, t):                                   # half turns of slat i; 0 is red, 1 white
    if d in ('down', 'up'): return lambda i: 1 + turnof(t, i, 3) - turnof(t, i, 15) if not go else 1 + turnof(t, i, 3) + turnof(t, i, 15)
    base = 1 if d == 'right' else 0
    if go: return lambda i: base + 2 * turnof(t, i, 8, 1., 6.)
    return lambda i: base + turnof(t, i, 6) + turnof(t, i, 15)
COAT = {1: '.uWyuuuw. uuusouuww .uusouuw. .uusouuw. .wwsswww. .uusouuw. uuusouuww uuusouuww',
        2: '.WWWWWyy. uWWsoyyww .uusouuw. .uusouuw. .wwsswww. .uusouuw. uuusouuww ooosoouuu',
        3: '.WWWWWyy. sWWsoyyoo .WWsoyyw. .uusouuw. .sWssooo. .uusouuw. uuusouuww ssssooooo'}
SIDE = {1: '.Wuuu. uuuuuw uuuuuw uuuuuw wwwwsw uuuuuw uuuuww', 2: '.WWWy. uuuuyw uuuuuw uuuuuw wwwwsw uuuuuw ooooou', 3: '.WWWy. WWWWyw uuuuuw uuuuuw ssssWo uuuuuw ssssoo'}
def dress(fr, level, t):
    lv, d = level, fr.dir; go = fr.act == 'walk'; up = lambda p: move(p, 0, fr.bob); side_ = d in ('left', 'right'); D = 'right' if side_ else d
    R = shape(lv, d); low = max(R); T = turns(d, go, t); tail = lambda y: ((y + 11) / (low + 11)) ** 1.5
    beat = lambda i: (0, .8, 1.1)[lv - 1] * sin(2 * pi * (t / 6 - i * .17)) if go else 0
    hem = lambda i, f: (-1 if i in (0, 4) and not side_ else 0) + (i % 2 if lv == 1 else round((1 - abs(f - .5) * 2) * lv * .9)) + (round(beat(i)))
    if side_: S = {y: (a - round((1.6 + 1.4 * wave(t, 4, -.1)) * tail(y) if go else .7 * pulse(t, 18, 20, 20, 23) * tail(y)), b) for y, (a, b) in R.items()}
    else: s = .9 * wave(t, 4, .08) if go else 0; S = {y: (a + round(s * tail(y)), b + round(s * tail(y))) for y, (a, b) in R.items()}
    cape = slatted(S, faces(lv, S, d), T, hem); cape = move(cape, 0, lag(fr, t))
    if d == 'left':                                    # turned over for the left, the light still from the left
        cape = mirror(cape)
    if side_:
        bt = boots(fr, 'right', 'w', 'w', 'u'); man = up(side(fr, SIDE[lv], 'uw', 'o', 'W' if lv > 1 else 'o')); ls = [bt, man]; ls = turned(ls) if d == 'left' else ls; ls = [cape] + ls
    else:
        bt = boots(fr, d, 'w', 'w', 'u'); man = up(front(fr, COAT[lv], 'uu uu uu uW oo' if lv > 1 else 'uu uu uu uw oo', 'uw uw uw yw oo' if lv > 1 else 'uw uw uw uw oo')); ls = [bt, man, cape] if d == 'up' else [cape, bt, man]
    if d == 'up': ls.append(up(rows(-5, -12, 'soooooooou')))
    e = looks(d, t) if not go else d; h = at('idle', e, t) if e != d else fr
    body = stack(*map(keep, ls)); body.update(headpx(h)); body.update(rim(up(crownof(fr, lv, t, e))))
    return Look(close(body), glow=shed(fr, lv, t, d), ground=prints(fr, t) if lv == 3 and go else {})
EMBER = ('.s. sWs .o.', '.s. so. .ou', 's.. oo. .u.', 'o.. .u.', 'u. .u')
PLUME = ('..W .Wy Wy. y..', '.WW Wyy y..', 'WWy .yy', 'Wy. .yW', '.yy y..')
def shed(fr, lv, t, d):                                # as the last slat claps round it throws off what belongs to the face that shows: embers or a feather
    if lv == 1: return {}
    o = {}; go = fr.act == 'walk'; side_ = d in ('left', 'right'); dx, dy = SPEED[d] if go else (0, 0)
    for j, s in enumerate(ST[d] if not (go and side_) else (10,)):
        for k in range(lv - 1):
            a = life(t, s + 6 + 2 * k, 8)
            if a is None: continue
            red = j == 0 if not side_ else d == 'left' if go else (j == 0) == (d == 'right')
            x = (18, 21)[lv - 2] if d in ('up', 'down') else (21, 26)[lv - 2]; w = -1 if d == 'right' else 1
            y = -4 - 5 * k + (-1.5 * a if red else sin(a * .9) + .9 * a) - dy * .15 * a; o |= rows(round(w * (x + .3 * a) - dx * .1 * a) - 1, round(y), (EMBER if red else PLUME)[min(4, a * 5 // 8)])
    return keep(rim(o))
PAW = '.s.s. s...s .sss. .sso.'; STONE = 'WWWy..WWy yyyb..yyb'
def prints(fr, t):                                     # what he leaves: gold paw prints of the lion, flat stones of the castle's road
    o = {}; d = fr.dir; side_ = d in ('left', 'right')
    for n in range(0, 24, 3):
        a = (t - n) % N
        if a > 5: continue
        red = d == 'left' if side_ else 7 <= n < 19
        x, y = drift(fr, a); f = 1 if n // 3 % 2 else -1; g = rows(x - 2 + (0 if side_ else 4 * f), y - 1 + (4 + 2 * f if side_ else 2), PAW if red else STONE)
        if a > 3: g = {p: {'s': 'o', 'W': 'y', 'y': 'b'}.get(c, c) for p, c in g.items()}
        o |= rim(g, 'w') if red else g
    if d == 'down': o = {p: c for p, c in o.items() if p[1] > -16}
    return {p: c for p, c in o.items() if -33 < p[0] < 32 and -44 < p[1] < 20}
