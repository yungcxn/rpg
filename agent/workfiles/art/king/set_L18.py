# set_L18.py: the dancer: he walks on and every few steps he turns once round, an arm over his head, his cape swings round him a beat late; standing he holds a pose
from parts3_L16 import *
from parts4_L10 import spun, limb, keys
NAME = 'the dancer'
LINE = 'Every few steps he turns once round and does not get slower.'
LEVELS = ('a short rose cape and red heels; he holds one arm over his head, and in the walk he turns half round, goes a step backwards and turns on',
          'a cape to the ground that he holds out with one hand; he turns a whole circle, it swings round him and the heels strike sparks',
          'two capes, one over the other: in the turn both fly round him, the wine red one below a beat later, and petals of silk come off')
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
#        how a turn goes: whole is how much of the circle he has turned: he leans against it for two steps, starts slowly, whirls, ends slowly; his cape comes a beat late and swings past
RING = ('down', 'right', 'up', 'left')
def whole(act, lv, t):
    if act == 'walk': return (.5 * ease((t - 7) / 4.5) + .5 * ease((t - 14) / 4.5)) if lv == 1 else ease((t - 7.5) / 7.5)
    return ease((t - 13.5) / 6.5)
def openness(act, lv, t):
    if act == 'walk': return (.55 * event(t, 7.5, 10.5, 11.5, 14) + .55 * event(t, 14.2, 17, 18, 21.5)) if lv == 1 else event(t, 7.5, 11, 13.5, 19.5)
    return (.6, 1, 1)[lv - 1] * event(t, 13.5, 16.5, 18.5, 22.5)
def leaning(act, lv, t):                              # px his head goes to the side: away first, then into the turn, then a little back
    a = 6 if act == 'walk' else 12; return keys(t, (a, 0), (a + 1.8, -2), (a + 3.4, 0), (a + 5, 1.6), (a + 8, 1.2), (a + 10, -.7), (a + 11.5, 0))
def cone(act, lv, t, late, base, r, drop, tones, lining, edge, high, n):   # the cape in the turn
    t = t - late; op = openness(act, lv, t); over = .9 * sin(pi * max(0, min(1, (t - (15.5 if act == 'walk' else 20)) / 4))); yaw = pi / 2 - base - 2 * pi * whole(act, lv, t) - over
    return op, *spun(yaw, 2.7 - 1.4 * op, r[0] + (r[1] - r[0]) * op, drop[0] + (drop[1] - drop[0]) * op, tones, lining, edge, high, 2.2 * op, yaw + 2.2, n, .2 + .5 * op, .5 + .6 * op, t * .9)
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
def held(b, y1, pat, edge, a, mir, w):               # the cape in the pose: he holds it out at the hip, the folds run to his hand and the hem goes up there; a: how much
    hx, hy = 5 + 5.5 * a, -6 + b; rt = lambda q: 4.5 + (hx + .5 - 4.5) * min(1, q * 2.6) if q < .5 else hx + .5 + (w + 2.5 - hx) * (q - .5) * 2 * (1 - .3 * a)
    def tone(u, q, x, y):
        if x < 0 or a < .3: return pick(pat, u)
        f = math.atan2(y - hy + 1.5, x - hx) * 2.1; return pat[2 + int((f % 1) * 3) % 3] if q > .3 else pick(pat, u)
    px = border(sheet(-10 + b, y1, lambda q: -5 - (w - 5) * q ** .8, rt, tone, lambda u: round(4.5 * a * max(0, (u - .55) / .45) ** 1.3 + .8 + .8 * sin(u * 13))), edge); return mirror(px) if mir else px
def dress(fr, level, t):
    lv = level; act = fr.act; go = act == 'walk'; turn = whole(act, lv, t); d = RING[(RING.index(fr.dir) + int(turn * 4 + .5)) % 4]; f = at(act, d, t); b = f.bob; side = d in ('left', 'right'); left = d == 'left'
    base = {'down': 0, 'right': 1, 'up': 2, 'left': 3}[fr.dir] * pi / 2; op = openness(act, lv, t); whirl = op > (.3 if turn < .6 else .8); pose = 0 if go else event(t, 19.5, 22.5, 9 + N, 12 + N) if t > 14 else 1 - ease((t - 9) / 3)
    lean = leaning(act, lv, t) + (.0 if go else -.8 * pose); up1 = -1 if op > .7 and lv > 1 else 0; arm = max(pose, op ** .7); br = 0 if go else .5 * wave(t, 2)
    up = lambda p: move(p, 0, b); A, AL, B, BL = ('e', 'i', 'p'), ('r', 'w', 'w'), ('r', 'r', 'w'), ('o', 'u', 'w'); cr = crown(f, CROWN[lv], t=t, tilt=.06); sw = 1.3 * wave(t, 4, -.15) if go else (1 - pose) * .6 * wave(t, 1)
    S1, S2 = 'so' if lv == 1 else 'ei'; ff = at(act, 'right', t) if left else f; bt = boots(ff, 'WWy', 'WWy', 'WWy', 'rrw')
    if pose > .5 and not side: bt = {(x - 2 if x < 0 else x, y - (x < 0 and y < 0 and 0)): c for (x, y), c in bt.items()}      # his weight on one leg, the other foot set out
    if whirl and not side: bt = {(x + (1 if x < 0 else -1), y): c for (x, y), c in bt.items()}      # his feet close in the turn
    man = rows(-4, -10, SIDE) if side else rows(-6, -10, FRONT[lv] if d == 'down' else BACKS)
    # the arms: one goes up in a curve beside the crown, the other one lies low before him or holds the cape
    if side: hi = limb([(-.5, -8.5), (2 + 6 * arm, -6.5 - 4 * arm), (1 + 8 * arm, -4 - 15 * arm - br)], S1, S2, 'W', 'o') if arm > .15 else sleeve(ff, S1, S2, 'W'); lo = {}
    else:
        hi = limb([(-5, -8.5), (-7.5 - 4.5 * arm, -7 - 6 * arm), (-7 - 2 * arm, -4 - 18 * arm - br)], S1, S2, 'W', 'o') if arm > .15 else {}
        lo = limb([(4.5, -8.5), (7.5 + 1.5 * arm, -7.5), (6.5 + 3.5 * arm * pose + 1.5 * op, -5)], S1, S2, 'W', 'o') if arm > .15 else {}
        if d == 'up': hi, lo = mirror(hi), mirror(lo)
    hi, lo, man = up(hi), up(lo), up(man); far, near = [], []; col = [up(rows(-5, -11, 'esssssooop' if d == 'down' else 'sssssssooo .eeeeeiip.'))] if d == 'up' else []
    if whirl:
        if lv == 3: _, x, y = cone(act, lv, t, 1.3, base, (13, 17), (12, 7), B, BL, 'so', 9.5, 7); far.append(x); near.append(y)
        _, x, y = cone(act, lv, t, .5, base, *{1: ((8, 11.5), (8, 4.5)), 2: ((11, 16.5), (11, 5.5)), 3: ((9, 13.5), (8, 3.5))}[lv], A, AL, 'so', 10.5, 6); far.append(x); near.append(y)
        ls = [*far, bt] + ([man] if d != 'up' else [man]) + near + ([rows(-6, -10 + b, ' '.join(FRONT[lv].split()[:4]))] if d == 'down' else []) + col + [lo, hi]
    else:
        w1, y1 = {1: (8, -4), 2: (11, 1), 3: (10, -3)}[lv]; pat = 'eiiipeeiiippeiiipp'; low = []; W2 = 13 + pose; mir = d == 'up'
        one = lambda T, w, y, q: held(b, y, T, 'so', pose, mir, w) if pose > .05 and not side else hung(f, d, lv, t, op * .45, q, 5, w, y, 'so', sw)
        if lv == 3: low = [one('rrrrwrrrrwwrrrrww', 13, 2, B)]
        ls = low + [one(pat, w1, y1, A)]
        ls = [bt, man] + ls + col + [lo, hi] if d == 'up' else ls + [bt, man, lo, hi]
    if left: ls = [mirror(l) if l is bt or l is man or l is hi else l for l in ls]
    body = stack(*[l for l in ls if l]); lay = lambda px: ({(x + round(lean * min(1, max(0, -y - 2) / 9)), -3): c for (x, y), c in px.items() if y == -2} if up1 else {}) | {(x + round(lean * min(1, max(0, -y - 2) / 9)), y + (up1 if y < -2 else 0)): c for (x, y), c in sorted(px.items(), key=lambda a: a[0][1])}
    head = headpx(f); body = lay(body); body.update(lay(head)); body.update(lay(rim(drops(f, lv, t, op, d)))); body.update(lay(rim(cr))); return Look(close(inside(body)), glow=strike(fr, lv, t) | {p: c for p, c in petals(fr, lv, t).items() if p not in body})
