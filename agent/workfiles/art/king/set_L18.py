# set_L18.py: the dancer: he walks on and every few steps he turns once round; his cape is cut as a full circle and flies up into a flat disc
from parts3_L16 import *
NAME = 'the dancer'
LINE = 'Every few steps he turns once round and does not get slower.'
LEVELS = ('a short rose cape and red heels; in the walk he turns half round, goes a step backwards and turns on',
          'a cape to the ground; he turns a whole circle, the cape flies up as a flat disc and the heels strike sparks',
          'two capes, one over the other: two discs in the turn, the lower one later and wine red inside; he ends in a pose and holds it')
CROWN = {1: '''
......s......
.....sWo.....
s....sso....o
ss..sssoo..oo
.sssssroooou.
.ouuuuuuuuuw.''', 2: '''
......W......
.....sso.....
s....sso....o
ss..ssWoo..oo
.sssssooooou.
.srsssrooorw.
.ouuuuuuuuuw.''', 3: '''
......W......
.....sWo.....
s....sso....o
ss...sso...oo
.ss.ssWoo.oo.
.sssssioooou.
.ssisspooiou.
.sssspWipoou.
.ouuuuuuuuuw.'''}
FRONT = {1: '''
.ssssWyoooo.
ssossWyouoou
soossWyououu
soossWyououu
sossWWyyouou
oWrrrrrrwwyu
..eeeiiipp..''', 2: '''
.eeisWyoiip.
eeiisWyoiiip
eeiisWyoiiip
WWWssWyooWWy
osssrrrrooou
o.eeiiiiip.u
.eeeeiiippp.''', 3: '''
.eeWWWWyiip.
eeiWWWyyiiip
eeisWWyyoiip
WWWssWyooWWy
osssrsorooou
o.eerriiip.u
.eeerriippp.'''}
BACKS = '''
.eesssooii.
eissssossip
eissssossip
sossssossou
sosssoossou
oWrrrrrrwWu
..eeiiipp..'''
SIDE = '''
.ssso..
osssoW.
osssoW.
osssoW.
osssoW.
rrrrrw.
.eeiip.'''
#        how a turn goes: at step t0 + k he looks to these sides, seen from 'down'; the cape opens and sinks: how flat it flies, 0 hangs, 1 a disc
RING = ('down', 'right', 'up', 'left')
HALF = {8: 1, 9: 1, 10: 2, 11: 2, 12: 2, 13: 2, 14: 3, 15: 3}
FULL = {10: 1, 11: 1, 12: 2, 13: 2, 14: 3, 15: 3}
TURN = {('walk', 1): HALF, ('walk', 2): FULL, ('walk', 3): FULL, ('idle', 1): {14: 1, 15: 1, 16: 2, 17: 2, 18: 3, 19: 3}, ('idle', 2): {14: 1, 15: 2, 16: 2, 17: 3}, ('idle', 3): {14: 1, 15: 2, 16: 2, 17: 3}}
def openness(act, lv, t, late=0.):
    t = t - late
    if act == 'walk': return .5 * event(t, 7, 10, 13, 18) if lv == 1 else event(t, 8, 10.5, 14.5, 18.5)
    return (.4, .8, .8)[lv - 1] * event(t, 13, 15, 17, 21)
def disc(cx, cy, r, flat_, a, tones, edge, n=6, tip=0.):   # the cape seen a little from above while it flies: broad folds run out from the neck and turn with him, the hem waves and leans
    o = {}
    for y in range(round(cy - r * flat_) - 3, round(cy + r * flat_) + 4):
        for x in range(round(cx - r) - 1, round(cx + r) + 2):
            u = (x - cx) / r; v = (y - cy - tip * u) / (r * flat_); w = math.atan2(v, u) / (2 * pi); q = math.hypot(u, v); lim = 1 + .09 * sin(2 * pi * (w * n + a)); far = 1.35 / (r * flat_) * abs(sin(2 * pi * w)) + 1.3 / r * abs(cos(2 * pi * w))
            if q > lim: continue
            f = (w * n + a + .12 * q) % 1; o[x, y] = (edge[0] if v < .15 else edge[1]) if q > lim - far else tones[0] if f < .3 else tones[1] if f < .72 else tones[2]
    return o
def hung(fr, d, lv, t, op, tones, w0, w1, y1, edge, sw=0., wrap=0., arm=0.):   # the cape while it hangs, and while it lifts: the hem goes out and up
    b = fr.bob; s = -1 if d == 'left' else 1; W_ = w1 + op * 9; Y = y1 - op * 6; jag = lambda u: round(1.2 + 1.1 * sin(u * 2 * pi * (2 + (lv > 1)) + t * (.9 if op > .1 else 0) + .8)) * (y1 > -3)
    pat = {'b': tones[0] + tones[1] * 3 + tones[2] + tones[0] * 2 + tones[1] * 3 + tones[2] * 2 + tones[0] + tones[1] * 3 + tones[2] * 2}['b']
    if d in ('left', 'right'):
        W_ += 1; return mirror(q) if d == 'left' and (q := hung_side(b, W_, Y, w1, pat, sw, op, jag)) else hung_side(b, W_, Y, w1, pat, sw, op, jag)
    c = -.5; px = sheet(-10 + b, round(Y), lambda q: c - w0 - max((W_ - w0) * q ** .7, 8 * arm * min(1, q * 9)) + sw * q - wrap * q, lambda q: c + w0 + (W_ - w0) * q ** .7 + sw * q, folds(pat, .05), jag); return border(px, edge)
def hung_side(b, W_, Y, w1, pat, sw, op, jag):
    px = sheet(-10 + b, round(Y), lambda q: -5 - (W_ - 5) * q ** .8 * 1.15 - abs(sw) * q, lambda q: -1 + (2 + op * 9) * q * (op > .15), folds(pat, .05), jag); return border(px, 'so')
def drops(fr, lv, t, op, d):                           # thin chains of the crown: they hang at his temples and swing out in the turn
    o = {}; b = fr.bob; go = fr.act == 'walk'
    if d not in ('down', 'up'): xs = ((-5, -1),) if d == 'right' else ((4, 1),)
    else: xs = ((-7, -1), (6, 1))
    for x, s in xs:
        for j in range(2 + lv // 2 + (lv == 3)):
            out = op * 1.3 * (j + 1) + (.4 * wave(t, 4, -.1 * j) if go else 0) * (j > 0); c = 's' if j < 1 + lv // 2 + (lv == 3) else ('r', 'W', 'W')[lv - 1]
            o[round(x + s * out), -16 + b + round((j + 1) * (1 - .55 * op))] = c
    return o
SPARKS = ('.s. sWs .s.', 's.s .W. o.o', 's..o .... o..u', 'u...u')
def strike(fr, lv, t):                                 # the heels strike sparks in the turn
    o = {}; go = fr.act == 'walk'; at0 = ((10, -5), (13, 5)) if go else ((15, 4),)
    if lv == 1: at0 = at0[:1]
    for t0, x in at0:
        a = t - t0
        if 0 <= a < 4: gx, gy = drift(fr, a) if go else (0, 0); g = SPARKS[a]; w = len(g.split()[0]); o |= rows(round(x - w // 2 + gx * .6), round(2 - a * .7 + gy * .6), g)
    return o
PETAL = ('.ee eei .p.', 'ee. .ip', '.e eip', 'i. .p')
def petals(fr, lv, t):                                 # off the hem of the upper disc fly a few petals of silk
    o = {}; go = fr.act == 'walk'; t0 = 12 if go else 16
    for j in range(lv - 1 + (lv == 3)):
        a = (t - t0 - j) % N
        if a > 9: continue
        w = 2.1 * j + .6 + a * .22; r = 14 + a * 1.4; gx, gy = drift(fr, a) if go else (0, 0)
        o |= rows(round(cos(w) * r + gx * .7), round(-9 + sin(w) * r * .4 + a * 1.1 + gy * .7), PETAL[min(3, a // 3)])
    return inside(o)
def dress(fr, level, t):
    lv = level; act = fr.act; go = act == 'walk'; k = TURN[act, lv].get(t, 0); d = RING[(RING.index(fr.dir) + k) % 4]; f = at(act, d, t); b = f.bob
    op = openness(act, lv, t); op2 = openness(act, lv, t, 1.6); spin = t / 3.
    pose = 0 if go else event(t, 19, 21, 2 + N, 5 + N) if t > 12 else 1 - ease((t - 2) / 4)
    up = lambda p: move(p, 0, b); bt = boots(f, 'WWy', 'WWy', 'WWy', 'rrw'); sw = 1.3 * wave(t, 4, -.15) if go else (1 - pose) * .6 * wave(t, 1)
    A, B = ('e', 'i', 'p'), ('r', 'r', 'w'); cr = crown(f, CROWN[lv], t=t, tilt=.06)
    w1, y1 = {1: (8, -4), 2: (11, 1), 3: (10, -3)}[lv]
    S1, S2 = 'so' if lv == 1 else 'ei'; d2 = op2 > .55 and lv == 3; d1 = op > .55 and lv > 1; low = []; side = d in ('left', 'right')
    if lv == 3: low = [disc(-.5, -7 + b, 13 + 9 * op2, .26, -spin * .8, B, 'so', 7, 1.2 * cos(t - .8)) if d2 else hung(f, d, lv, t, op2, B, 5, 14 + pose, 2, 'so', sw * .8, 3 * pose)]
    cape = disc(-.5, -9 + b, (10 if lv == 2 else 7) + 8 * op, .36, spin * .8, A, 'so', 6, 1.2 * cos(t)) if d1 else hung(f, d, lv, t, op, A, 5, w1, y1, 'so', sw, 0 if lv == 3 else 2 * pose, pose)
    man = {'down': rows(-6, -10, FRONT[lv]), 'up': rows(-6, -10, BACKS), 'right': rows(-4, -10, SIDE), 'left': mirror(rows(-4, -10, SIDE))}[d]
    if pose > .5 and not side: bt = {(x - 1 if x < 0 else x, y): c for (x, y), c in bt.items()}      # the end pose: a foot set out, an arm that holds the cape open
    reach = ribbon(curve((-5, -8.5), (-8, -8.5), (-12, -9.5 - pose)), lambda q: 2.4 - q, lambda q, v: 'o' if q > .78 else 'W' if q > .64 else S1 if v < .6 else S2, 30) if pose > .5 else {}
    if side:
        slv = up(sleeve(f, S1, S2, 'W')) if d == 'right' else mirror(up(sleeve(at(act, 'right', t), S1, S2, 'W')))
        if pose > .5: slv = ribbon(curve((-.5, -8.5), (3, -8), (7, -10)), lambda q: 2.4 - q * .8, lambda q, v: 'o' if q > .78 else 'W' if q > .64 else S1 if v < .6 else S2, 30); slv = mirror(slv) if d == 'left' else slv
        bt = bt if d == 'right' else mirror(boots(at(act, 'right', t), 'WWy', 'WWy', 'WWy', 'rrw'))
    if d1: ls = [bt] + low + ([] if d2 else [up(man)]) + [cape, up(rows(-5, -11, 'esssssooop'))]
    elif d2: ls = [cape, bt] + low + [up(man)] + ([slv] if side else []) + ([cape] if d == 'up' else [])
    elif d == 'up': ls = [bt, up(man)] + low + [cape, up(rows(-5, -11, 'sssssssooo .eeeeeiip.'))] + ([reach] if reach else [])
    else: ls = low + [cape, bt, up(man)] + ([slv] if side else [reach] if reach else [])
    body = stack(*ls); head = headpx(f); body.update(head); body.update(rim(drops(f, lv, t, op, d))); body.update(rim(cr)); return Look(close(inside(body)), glow=strike(fr, lv, t) | {p: c for p, c in petals(fr, lv, t).items() if p not in head and p not in cr})
