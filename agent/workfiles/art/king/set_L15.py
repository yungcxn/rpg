# set_L15.py: the roofed king: his cape is a palace, roof under roof with turned up eaves; the roofs lift with his breath and come down one after the other, tock tock tock, and the swallows under the eaves fly out and come home
from parts3_L11 import *
NAME = 'the roofed king'
LINE = 'He wears his palace: his shoulders have eaves.'
LEVELS = ('a red tiled roof with a gold edge over his shoulders, a white coat below it, a small roof for a crown',
          'a second roof at the hip with a white wall between, and a swallow that lives under the eave',
          'three roofs down to the ground with a gate in front; the windows light up one by one, three swallows live under the eaves; walking, the gate is open and light falls out')
CROWN = {1: '''
......s......
.....sWo.....
......o......
....ssroo....
s..srrrwwo..o
sssrrrrwwwooo
.sssssssoooo.
.WsyWsWysyoy.
.ouuuuuuuuuw.''', 2: '''
......sW......
......so......
.s...ssoo...o.
.ss.srrwwo.oo.
..ssssssoooo..
...WsWsWoyo...
s.ssrrrrwwoo.o
sssrrrrrwwwooo
.ssssssssoooo.
.WsyWsWysysyo.
.ouuuuuuuuuuw.''', 3: '''
.......W.......
......sWo......
.......o.......
.s....ssoo...o.
.ss..srrwwo.oo.
..sssssssoooo..
...WksWskWoyo..
s..ssssssoooo.o
ss.srrrrrwwwooo
.ssrrrrrrwwwwo.
.sssssssssoooo.
.WksWksWksykyo.
.ouuuuuuuuuuuw.'''}
def roof(l0, r0, l1, r1, y, h, hot=0, tip=3):         # a roof from its ridge l0..r0 to its eaves l1..r1: rows of tiles that run down, a gold edge, the tips turned up
    o = {}
    for i in range(h):
        q = (i / (h - 1)) ** 1.5; a, b = round(l0 + (l1 - l0) * q), round(r0 + (r1 - r0) * q)
        for x in range(a, b + 1):
            u = (x - a + .5) / (b - a + 1); n = max(3, round((r1 - l1) / 4)); f = u * n % 1
            o[x, y + i] = ('s' if u < .62 else 'o') if i == h - 1 else 'w' if f > .7 or u > .88 else 'r'
    e = y + h - 1
    for k in range(tip): o[l1 - 1 - (k > 0), e - k] = 'W' if k == 2 else 's'; o[r1 + 1 + (k > 0), e - k] = 's' if k == 2 else 'o'
    return {p: 'W' if hot and c in 'so' else c for p, c in o.items()}
def wall(l, r, y, h, lit, every=4):                   # a white wall under the eave, dark posts, windows: lit(n) -> is there light in window n
    o = {}; mid = (l + r) / 2
    for x in range(l, r + 1):
        k = (x - l) % every; n = (x - l) // every
        for j in range(h): o[x, y + j] = ('W' if x < mid + 2 else 'y') if k != 2 or x > r - 1 else ('s' if lit(n) else 'n')
    return o
def lifts(fr, lv, t):                                 # how high every roof is held now, from the shoulders down, and which one has just landed
    n = lv; o, hot = [], []
    for i in range(n):
        if fr.act == 'walk': o.append((0, 0, -1, -1, -1, 0)[(t - 1 - i) % 6] ); hot.append(0); continue
        up, dn = 3 + (n - 1 - i), 12 + 2 * i; o.append(-1 if up <= t % N < dn else 0); hot.append(t % N in (dn, dn + 1) and lv > 1)
    return o, hot
#        shoulders, hip, ground: ridge left right, eaves left right, y, rows
R = {'wide': {1: ((-6, 5, -10, 9, -11, 5),), 2: ((-6, 5, -9, 8, -11, 4), (-9, 8, -13, 12, -4, 4)), 3: ((-6, 5, -9, 8, -11, 3), (-9, 8, -12, 11, -5, 3), (-12, 11, -16, 15, 1, 3))},
     'side': {1: ((-4, 1, -9, 3, -11, 5),), 2: ((-4, 1, -8, 3, -11, 4), (-7, 3, -12, 6, -4, 4)), 3: ((-4, 1, -8, 3, -11, 3), (-7, 3, -11, 5, -5, 3), (-9, 5, -14, 8, 1, 3))}}
GATE = {0: 'soooou suwwuu suwwuu susouu suwwuu', 1: 'soooou uWssWw usWWsw usssow uossow'}
def palace(fr, lv, t):
    side = fr.dir in ('left', 'right'); T = R['side' if side else 'wide'][lv]; dy, hot = lifts(fr, lv, t); L = []; go = fr.act == 'walk'
    lag = lambda i: round(.9 * i * wave(t, 4, -.1 - .12 * i)) if go and side else 0
    for i in reversed(range(lv)):
        l0, r0, l1, r1, y, h = T[i]; s = lag(i) if lv > 1 else 0
        q = move(roof(l0, r0, l1, r1, y, h, hot[i]), s, dy[i])
        if i:                                         # the wall between this roof and the one over it
            lit = (lambda n, i=i: True) if go else (lambda n, i=i: lv == 3 and i == 2 and t % N >= 13 + 1.6 * abs(n - 3) or lv == 2 and n in (1, 3) or lv == 3 and i == 1 and n in (0, 4))
            q = {**move(wall(l0 + 1, r0 - 1, y - 4, 5, lit), s, 0), **q}
        L.append(q)
    return L
BIRD = {'open': '..n.... ..nk... n..kk.. .kkkkkW n..kk.. ..nk... ..n....', 'shut': 'n...... .kkkkkW n.kk...'}   # it flies to the right
def swallows(fr, lv, t):                               # they live under the eaves: the roof that lands sends them out, a wide arc, and home again; walking they go round and round
    if lv < 2: return {}
    o = {}; side = fr.dir in ('left', 'right'); T = R['side' if side else 'wide'][lv]; go = fr.act == 'walk'
    for n in range((0, 0, 1, 3)[lv]):
        a = ((t - 5 * n) % 24) / 14 if go else (t - 13 - 1.5 * n) / (8 - .5 * n)
        if not 0 <= a <= 1: continue
        k = min(n, lv - 1) % 2 if n < 2 else 1; w = -1 if side or n != 1 else 1; x0 = T[k][2] if w < 0 else T[k][3]; y0 = T[k][4] + 2
        x = x0 + w * (2 + (12 - 2 * n) * sin(pi * a)); y = y0 - (9 + 2 * n) * sin(pi * a) * (.4 + .8 * a) - 2 * n * sin(pi * a)
        out = a < .5; q = rows(-3, -3, BIRD['open']) if .12 < a < .9 and (t + n) % 4 < 3 else rows(-3, -1, BIRD['shut'])
        o |= move(mirror(q) if (w < 0) == out else q, round(x), round(y))
    o = mirror(o) if fr.dir == 'left' else o; return {p: c for p, c in o.items() if -33 < p[0] < 32 and -44 < p[1] < 19}
def coat(fr, lv, t):                                  # level 1: under the roof a white coat with a red lining, long behind him
    w = wave(t, 4 if fr.act == 'walk' else 1) * (1.3 if fr.act == 'walk' else .5); d = fr.dir; tone = lambda u, q, x, y: ('s' if u < .6 else 'o') if q > .94 else pick('WWyWWWyWWyyy', u)
    if d == 'down': return sheet(-8, -1, lambda q: -7 - 2 * q + w * q, lambda q: 6 + 2 * q + w * q, lambda u, q, x, y: ('s' if u < .6 else 'o') if q > .94 else pick('rrwrrrrrwwww', u))
    if d == 'up': return sheet(-8, 0, lambda q: -7 - 2 * q + w * q, lambda q: 6 + 2 * q + w * q, tone, lambda u: round(2 * abs(u - .5) * 1.4))
    return sheet(-8, 0, lambda q: -6 - (2 + 2 * (fr.act == 'walk')) * q + w * q, lambda q: 1, tone, lambda u: round((1 - u) * 1.6))
FRONT = {1: 'WWWsoWWyyy WWWsoWWyyy oWyWsWyWyu oWyWoWyWyu .WyWsWyyy. .ssssoooo.', 2: '.WWWsoWWyy. .WWyWsWyyy. .ssssoooo..'}
def light(fr, lv, t):                                 # what falls out of the gate and the windows on the grass
    if lv < 3 or fr.dir == 'up': return lawn(9, 2, t, seed=5, n=5) if lv > 1 else {}
    o = lawn(17, 3, t, (0, 5), seed=5)
    if fr.act == 'walk' and fr.dir == 'down': o |= rows(-4, 6, '.ssssss. ssssssss .l.ll.l.')
    return o
def dress(fr, level, t):
    d, lv = fr.dir, level; up = lambda p: move(p, 0, fr.bob); bt = boots(fr, 'www', 'sso', 'uuw', 'uww'); cr = crown(fr, CROWN[lv], tilt=.06, dip=0, y=-16, t=t); cr = glint(cr, t, at0=8) if lv > 1 else cr
    P = palace(fr, lv, t); go = fr.act == 'walk'
    if d == 'down':
        if lv == 1: ls = [coat(fr, lv, t), bt, up(rows(-5, -8, FRONT[1]))] + P
        elif lv == 2: ls = [bt] + P + [up(rows(-3, -8, 'soooou WsssoW WWsoyy WyssWy sssooo'))]
        else: ls = [move(bt, 0, 4)] + P + [move(rows(-3, -1, GATE[int(go)]), 0, 0), up(rows(-3, -8, 'soooou WsssoW WWsoyy WyssWy sssooo'))]
        if lv == 3 and go: ls.append(move({p: c for p, c in bt.items() if p[1] > -2}, 0, 4))
    elif d == 'up': ls = [move(bt, 0, 3 if lv == 3 else 0)] + ([coat(fr, lv, t)] if lv == 1 else []) + P
    else:
        body = [up(rows(-4, -10, '.WWsso.. WWWWWs.. yWWWWWo. yWWWWso. yWWWWWo. yWWWWso. yWWWWWo. osssssu.'))]
        arm = up(sleeve(fr, 'W', 'y', 's'))
        if lv == 1: ls = [coat(fr, lv, t), bt] + body + [arm] + P
        else:                                         # the palace is open at his near side: trunk, arm and legs in the gate
            top = up(rows(-4, -8, 'soooooou sWWWWWyu sWWWWWyu sWWWWWyu sWWWWWyu sWWWWyyu')); a = {p: c for p, c in arm.items() if p[1] > -8 + fr.bob}
            door = rows(-4, -2, ' '.join(['s' + ('ssssss' if go else 'wwwwww') + 'u'] * 5)) if lv == 3 else {}; low = {p: c for p, c in move(bt, 0, 3).items() if lv == 3 and p[1] > -2 and -4 < p[0] < 4}
            ls = [move(bt, 0, 3 if lv == 3 else 0)] + P + [door, low, top, a]
        if d == 'left': ls = [mirror(q) for q in ls]
    body = stack(*ls); body.update(headpx(fr)); body.update(rim(cr)); return Look(close(body), glow=swallows(fr, lv, t), ground=light(fr, lv, t))
