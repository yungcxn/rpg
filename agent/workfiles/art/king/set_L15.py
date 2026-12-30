# set_L15.py: the roofed king: his cape is a palace of slate roofs over timber walls, eave under eave; the roofs lift with his breath and come down tock tock tock, the windows light up, and the gate opens on him
from parts3_L11 import *
NAME = 'the roofed king'
LINE = 'He wears his palace: his shoulders have eaves.'
LEVELS = ('A slate roof with a gold edge over his shoulders, a coat of dark timber below it, a small roof for a crown.',
          'A second roof at the hip with a timber wall between, its windows lit, and a swallow that lives under the eave.',
          'A third roof down to the ground and a gate: the roofs clap down, the windows light up one by one, the gate opens and light falls out; walking it stands open.')
CROWN = {1: '''
......s......
.....sWo.....
......o......
....ssboo....
s..sbbbnno..o
sssbbbbnnnooo
.sssssssoooo.
.WsyWsWysyoy.
.ouuuuuuuuuw.''', 2: '''
......sW......
......so......
.s...ssoo...o.
.ss.sbbnno.oo.
..ssssssoooo..
...WsWsWoyo...
s.ssbbbbnnoo.o
sssbbbbbnnnooo
.ssssssssoooo.
.WsyWsWysysyo.
.ouuuuuuuuuuw.''', 3: '''
.......W.......
......sWo......
.......o.......
.s....ssoo...o.
.ss..sbbnno.oo.
..sssssssoooo..
...WksWskWoyo..
s..ssssssoooo.o
ss.sbbbbbnnnooo
.ssbbbbbbnnnno.
.sssssssssoooo.
.WksWksWksykyo.
.ouuuuuuuuuuuw.'''}
def tier(l0, r0, l1, r1, y, h, hot=0, k=0., curl=1.6, tip=2, front=1):   # a roof from its ridge l0..r0 to its eaves l1..r1: rows of slates, a gold edge that rises towards its ends; k: how fast it falls towards the back; front 0: no tip there
    o = {}
    for i in range(h):
        q = (i / (h - 1)) ** 1.3; a, b = round(l0 + (l1 - l0) * q), round(r0 + (r1 - r0) * q); n = max(2, round((r1 - l1) / (4 if front else 6)))
        for x in range(a, b + 1):
            u = (x - a + .5) / (b - a + 1); e = 2 * u - 1; e = e if front or e < 0 else 0; z = y + i + round(k * (r1 - x)) - round((curl if not k else 0) * abs(e) ** 3); f = u * n % 1
            o[x, z] = ('W' if hot else 's' if u < .62 else 'o') if i == h - 1 else 'n' if f > .7 or u > .84 else 'y' if i == 0 and u < .4 or hot and u < .5 else 'b'
    for x, w, c in ((l1, -1, 's'), (r1, 1, 'o'))[:1 + front]:
        z = max(j for i, j in o if i == x)
        for j in range(1, tip + 1): o[x + w * min(j, 2), z - max(0, j - 1)] = 'W' if j == tip and w < 0 else c
    return o
def wall(l, r, y, h, lit, every=5, k=0., x1=0):         # timber under the eave: posts and planks, a window in every field: lit(n) 0..1
    o = {}
    for x in range(l, r + 1):
        i = (x - l) % every; n = (x - l) // every; z = y + round(k * (x1 - x))
        for j in range(h): o[x, z + j] = 'w' if i == 0 or x == r else ('s' if lit(n) else 'n') if i in (2, 3) and j in (h - 4, h - 3) else 'u'
    return o
def lifts(fr, lv, t):                                 # how high every roof is held now, from the shoulders down, and which one has just landed
    o, hot = [], []
    for i in range(lv):
        if fr.act == 'walk': o.append((0, 0, -1, -1, -1, 0)[(t - 1 - i) % 6]); hot.append(0); continue
        up, dn = 2 + (lv - 1 - i), 9 + 2 * i; o.append(-1 if up <= t % N < dn else 0); hot.append(lv > 1 and t % N == dn)
    return o, hot
#    a roof: ridge left right, eaves left right, y, rows, how fast it falls to the back
R = {'wide': {1: ((-6, 5, -10, 9, -11, 5, 0),), 2: ((-6, 5, -9, 8, -11, 4, 0), (-9, 8, -13, 12, -4, 4, 0)), 3: ((-6, 5, -9, 8, -12, 3, 0), (-9, 8, -12, 11, -6, 3, 0), (-12, 11, -16, 15, 0, 3, 0))},
     'side': {1: ((-4, 1, -9, 3, -11, 5, 0),), 2: ((-4, 1, -9, 3, -12, 4, 0), (-11, -2, -16, -2, -4, 4, .12)), 3: ((-4, 1, -8, 3, -12, 3, 0), (-10, -2, -14, -2, -7, 3, 0), (-16, -2, -21, -2, -1, 4, .11))}}
def lamp(t, n, go): return go or 11 + 1.5 * n <= t % N < 23
def palace(fr, lv, t):
    side_ = fr.dir in ('left', 'right'); T = R['side' if side_ else 'wide'][lv]; dy, hot = lifts(fr, lv, t); L = []; go = fr.act == 'walk'
    for i in reversed(range(lv)):
        l0, r0, l1, r1, y, h, k = T[i]; s = round(.8 * i * wave(t, 4, -.1 - .12 * i)) if go and side_ else 0
        q = move(tier(l0, r0, l1 + (s if side_ else 0), r1, y, h, hot[i], k, front=int(not (side_ and i))), 0, dy[i])
        if i: q = {**wall(l0 + 1, r0 - (0 if side_ else 1), y - 5, 7, lambda n: lamp(t, n + 2 * (i == 2), go), k=k, x1=r1), **q}
        L.append(q)
    return L
def leafs(t, go):                                     # how far the gate stands open, 0..1: slow, quick, slow
    return 1. if go else event(t, 13, 17, 21, 24)
MAN = 'wWWWyw wuWyww wuuuww wossow wuuuww wuuuww'
def gate(fr, t):                                      # at 3: the arch before him, two door leaves, behind them the light and himself in it
    go = fr.act == 'walk'; a = leafs(t, go); o = {}; w = round(4 * a)
    for y in range(-8, 3):
        for x in range(-6, 6):
            e = x + .5; cut = y == -8 and abs(e) > 3 or y == -7 and abs(e) > 5
            if cut: continue
            if abs(e) > 5 or y == -8 or y == -7 and abs(e) > 4: o[x, y] = 's' if y == -8 and e < 1 else 'o' if e < 1 else 'u'
            else: o[x, y] = 's' if y < 2 else 'W' if a > .5 else 'u'
    inner = {p for p in o if abs(p[0] + .5) < 5 and p[1] > -8 and not (p[1] == -7 and abs(p[0] + .5) > 4)}
    man = {**boots(fr, 'uuw', 'sso', 'uuw', 'uww'), **move(rows(-3, -8, MAN), 0, fr.bob)}; o |= {p: c for p, c in man.items() if p in inner and c != 'k'}
    for x, y in inner:                                # the leaves swing to the sides
        e = abs(x + .5) - .5
        if e >= w and y < 2: z = e - w; o[x, y] = 'k' if w and e == w else 's' if y == -3 and z == 0 else 'w' if e % 2 == 1 or y in (-6, 0) else 'u'
    return o
BIRD = {'open': '.nn....... ..nnn..... ...nnn.... nn..nnnnk. ..nnnWWr.. nn..WW....', 'shut': 'nn........ ..nnnnnnk. nn.nnnWr.. ...nnWW... ..nnn..... .nn.......'}   # a swallow, to the right: forked tail, a long bent wing, white belly, red throat
def swallow(fr, lv, t):                                # it lives under the eave: the last roof that lands sends it out, a wide turn beside him, and home again; walking it flies along at his side
    if lv < 2: return {}
    side_ = fr.dir in ('left', 'right'); T = R['side' if side_ else 'wide'][lv][lv - 1]; go = fr.act == 'walk'; a = t / N if go else (t - 9 - 2 * lv + 2) / 12
    if not 0 <= a <= 1: return {}
    w = -1 if side_ else 1; x0 = T[2] if w < 0 else T[3]
    if go: x, y = (-23 + 2 * sin(2 * pi * a), -16 + 4 * sin(4 * pi * a)) if side_ else (x0 + 8 + 2 * sin(2 * pi * a), -9 + 5 * sin(4 * pi * a)); q = rows(-4, -3, BIRD['open']) if t % 6 < 3 else rows(-4, -1, BIRD['shut']); right = side_ or cos(2 * pi * a) > 0
    else: x, y = -23 - 4 * sin(pi * a) if side_ else x0 + 6 + 5 * sin(pi * a), (-10 if side_ else -4) - 9 * sin(pi * a) + 5 * sin(2 * pi * a); right = (a < .5) == (w > 0); q = rows(-4, -3, BIRD['open']) if t % 4 < 2 else rows(-4, -1, BIRD['shut'])
    o = move(q if right else mirror(q), round(x), round(y)); o = mirror(o) if fr.dir == 'left' else o; return {p: c for p, c in o.items() if -33 < p[0] < 32 and -44 < p[1] < 19}
def coat(fr, lv, t):                                  # timber below the lowest roof of 1 and 2: planks, a gold foot
    go = fr.act == 'walk'; w = wave(t, 4 if go else 1) * ((.7 if fr.dir in ('left', 'right') else 1.2) if go else .5); d = fr.dir; tone = lambda u, q, x, y: ('s' if u < .6 else 'o') if q > .92 else pick('ouuwuuwuuwuww', u)
    if d == 'down': return sheet(-8, -1, lambda q: -7 - 2 * q + w * q, lambda q: 6 + 2 * q + w * q, lambda u, q, x, y: ('s' if u < .6 else 'o') if q > .94 else pick('wwkwwwwwwkww', u))
    if d == 'up': return sheet(-8, 0, lambda q: -7 - 2 * q + w * q, lambda q: 6 + 2 * q + w * q, tone, lambda u: round(2 * abs(u - .5) * 1.4))
    return sheet(-8, 0, lambda q: -6 - (2 + 2 * go) * q + w * q, lambda q: 1, tone, lambda u: round((1 - u) * 1.6))
FRONT = {1: 'WWWsoWWyyy uuwsowuuww uuwsowuuww suwsowuuwo ouwsowuuwo .ssssoooo.', 2: '.WWWsoWWyy. .uuwsowuuw. .ssssoooo..'}
def light(fr, lv, t):                                 # what falls out of the gate on the grass
    if lv < 3 or fr.dir == 'up': return {}
    a = leafs(t, fr.act == 'walk')
    if a < .4: return {}
    if fr.dir == 'down': return {p: c for p, c in rows(-7, 3, '..ssssssssss.. .ssllssssllss. .l.ll.ll.ll.l.').items()} if a > .8 else rows(-3, 3, 'ssssss .l.ll.')
    return {}
def pennant(cr, t):                                    # a small flag on the crown's tip
    x, y = min(cr, key=lambda p: p[1]); k = [round(.8 * min(1, i / 2) * wave(t, 3, -.13 * i)) for i in range(5)]
    return {(x, y - j): 'W' if j == 3 else 'o' for j in range(1, 4)} | {(x + 1 + i, y - 3 + k[i] + j): 'w' if j and i > 1 else 'r' for i in range(4) for j in range((2, 2, 2, 1)[i])}
SIDE = {1: '.WWsso.. uuuuww.. uuuuuww. uuuuuww. uuuuuww. uuuuuww. uuuuuww. osssssu.', 2: '.WWsso.. uuuuww.. uuuuuww. uuuuuww. sssssoo. uuuuuww. uuuuuww. osssssu.'}
def dress(fr, level, t):
    d, lv = fr.dir, level; go = fr.act == 'walk'; up = lambda p: move(p, 0, fr.bob); side_ = d in ('left', 'right'); bt = boots(fr, 'uuw', 'sso', 'uuw', 'uww'); cr = crown(fr, CROWN[lv], tilt=.06, dip=0, y=-16, t=t); cr = glint(cr, t, at0=8) if lv > 1 else cr
    if lv == 3: cr = {**pennant(cr, t), **cr}
    P = palace(fr, lv, t)
    if d == 'down':
        if lv == 1: ls = [coat(fr, lv, t), bt, up(rows(-5, -8, FRONT[1]))] + P
        elif lv == 2: ls = [coat(fr, lv, t), bt] + P + [up(rows(-3, -8, 'soooou WWWWyy uusouw uusouw ssssoo'))]
        else: ls = P[:2] + [gate(fr, t)] + P[2:]
    elif d == 'up':
        ls = [bt] + ([coat(fr, lv, t)] if lv < 3 else []) + P
        if lv > 1: ls.append(move(rows(-4, 0, GABLE.replace('L', 's' if lv == 2 or lamp(t, 1, go) else 'n')), 0, R['wide'][lv][-1][4] - 4 + lifts(fr, lv, t)[0][-1]))
    else:
        body = up(rows(-4, -10, SIDE[min(lv, 2)])); arm = up(sleeve(fr, 'W', 'y', 's')); ls = ([coat(fr, lv, t)] if lv == 1 else []) + P[:-1] + [bt, body, arm] + P[-1:]
        if d == 'left': ls = [mirror(q) for q in ls]
    body = stack(*ls); body.update(headpx(fr)); body.update(rim(cr)); return Look(close(body), glow=swallow(fr, lv, t), ground=light(fr, lv, t))
GABLE = '''
....s....
...sbo...
..sbbno..
.sbbbnno.
suLLuLLwo
.uLLuLLw.
.uLLuLLw.'''
