# set_DK_26.py: he wears who he was: on his back hangs the player himself, empty, flat as a coat, his arms knotted at the king's throat
from parts3_DK_26 import *
NAME = 'he wears who he was'
LINE = 'His cape is the boy you played before. Empty.'
LEVELS = ('The sleeves of the old red cape are knotted at his throat, small limp hands hang from them, the hair is the hood.',
          'The hood has a face with two holes for eyes; when he walks it fills with air and lifts its head behind him.',
          'It has eyes again, the only bright ones, and leans on his shoulder: its empty boots dangle under the hem. He pulls the knot tight and the air goes out of it.')
CROWN = {1: '''
......ss......
.ss..Wsso..so.
Wsso.ssoo.soou
sbno.ybno.obnu
ssoosssoosooou
ouuuuuuuuuuuww''', 2: '''
......ss......
.....Wsso.....
.ss..ssso..so.
Wsso.syWo.soou
sybo.sybo.oybu
sbno.sbno.obnu
ssoosssoosooou
ooouuuuuuuuwww
uyuuyuuyuuyuuw''', 3: '''
......Ws......
.....Wsso.....
.....sWyo.....
.Ws..sybo..so.
Wsso.sybo.soou
sWyo.sbno.oWyu
syboosssoooybu
sbnosWsooouobu
ssssssssoooouu
oykoykoykoykuw
uuuuuuuuuuwwww'''}
HAIR = {'u': 'b', 'w': 'n', 'o': 'n'}
def boyhead(d, lv, open_=1, look=0, blink=0):         # the player's own head, as cloth: flat, no light in it but the eyes; d the way it faces
    f = kingkit_frame('idle', d); h = {p: c for p, c in headpx(f).items()}
    e = eyes(f)
    for p, c in e.items(): h[p] = 'k'
    if d == 'down':
        for x in (-3, -2, 1, 2): h[x, -11] = 'k' if lv == 2 else 'u'     # holes, two px high
        h |= {(x, -10): 'u' for x in range(-3, 3)}
        if lv == 3 and open_:
            h |= eyes(f)
            if look: h |= {(-3, -12): 'k', (-2, -12): 'W'} if look < 0 else {(1, -12): 'W', (2, -12): 'k'}
        elif lv == 3: h |= {p: 'u' for p in e} | {(x, -11): 'w' for x in (-3, -2, 1, 2)}
        for p in ((-4, -19), (-3, -18), (-2, -18), (-1, -18), (0, -18), (1, -18), (2, -18), (3, -19)): h[p] = 'k'   # the dent of a crown
    elif lv == 3: h |= eyes(f) if open_ else {p: 'w' for p in e}
    return h
def kingkit_frame(a, d, i=0):
    import kingkit; return kingkit._frame(a, d, i)
def hollow(d):                                        # level 1: only the hair, hanging empty: a dark hole where the face was
    f = kingkit_frame('idle', d); h = headpx(f); top = min(y for _, y in h)
    return {(x, y): c if f.part[x, y] == 'hair' or c == 'k' else 'w' if y == top + 11 else 'k' for (x, y), c in h.items() if y < top + 12}
RED = 'rrrrwrrrrrwwrrrrwrrwww'
def tail(fr, t, lv, d):                               # the red cape under it
    n, a = (4, 1.6) if fr.act == 'walk' else (1, .8); W_ = lambda p: a * wave(t, n, -p)
    if d == 'down':
        w, y1 = ((10, 0), (12, 1), (14, 1))[lv - 1]
        P = lambda u, v: (lerp(-6, 5, u) + (2 * u - 1) * (w - 6) * v ** .7 + W_(.3 * v) * v, lerp(-10 + fr.bob * (1 - v), y1 - 3 * (1 - abs(2 * u - 1)), v))
        return patch(P, lambda u, v, x, y: 'o' if v > .95 and (u < .3 or u > .8) else pick('rrrwrrwwwwwwwwrrwrww', u + .02 * W_(.5 * v)))
    if d == 'up':
        w, y1 = ((10, 3), (11, 5), (12, 8))[lv - 1]; T = (2, 3, 3)[lv - 1]
        def P(u, v):
            tng = abs(math.sin(math.pi * T * u)) ** .7; e = y1 - 3.4 * (1 - tng) - 1.6 * abs(2 * u - 1) ** 2 + (W_(.1 + u * .5) if v > .5 else 0) * .6
            return lerp(-7, 6, u) + (2 * u - 1) * (w - 7) * v ** .6 + W_(.35 * v) * v * .7, lerp(-10 + fr.bob * (1 - v), e, v)
        return patch(P, lambda u, v, x, y: 'o' if v > .95 and u < .75 else pick(RED, u + .03 * W_(.5 * v) * v))
    walk = fr.act == 'walk'; air = walk and lv > 1; hx, hy, _ = headat(fr, t, lv, d)
    w, y1 = ((11, 1), (14, 1), (18, 2))[lv - 1] if not walk else ((10, 0), (18, -2), (22, -2))[lv - 1]
    top = curve((-1, -10 + fr.bob), (hx + 3, hy - 11), (-w + 3, lerp(hy - 9, y1, .55)), (-w - 1, y1 - 4)) if air else curve((-1, -10), (-4 - lv * .6, -9), (-w * .72, -3 + lv * .3), (-w, y1 - 1))
    low = curve((-1 - lv * .3, -1), (-w * .5, y1), (-w + 1, y1 + 1)) if not air else curve((-1, -3), (-w * .4, -1.5 + lv * .4), (-w * .72, y1 + 1), (-w + 2, y1 + 2))
    def P(u, v):                                      # u along the cloth from his neck to its end, v from the back edge to the inner one
        a, b_ = top(u), low(u); k = W_(.55 * u) * u * .8; return lerp(a[0], b_[0], v), lerp(a[1], b_[1], v) + k
    return patch(P, lambda u, v, x, y: '' if air and u > .84 and abs(v - .5) < (u - .84) * 1.5 else 'o' if u > .94 or v > .93 and u > .35 else pick('rrrrwwrrrrwwww' if lv > 1 else 'rrrrrwwwww', v), 60, 40)
KNOT = ('''
uu..........uw
.uuu......uuw.
...uuuuuuuw...
.....ouuw.....
...uuw..uuw...
...kkk..kkk...
...soo..soo...
..soou..soou..
..o.o....o.u..''', '''
uu..........uw
ouuu......uuuw
..uuuuuuuuuw..
.....ouuw.....
...uuw..uuw...
..uuw....uuw..
..kkk....kkk..
..soo....soo..
.soou....soou.
.o.o......o.u.''')
def coat(fr, lv, t, d):                               # the king himself: black and grey, buttoned to the chin
    b = fr.bob
    if d == 'down':
        lo = (-3, -3, -2)[lv - 1]
        def tone(u, v, x, y):
            if v > .93: return 'b' if u < .5 else 'n'
            if x in (-1, 0) and lv > 1: return 'k' if x else ('y' if (y + 20) % 3 == 0 else 'n')
            return pick('nkkkkkkkkkn', u)
        o = patch(lambda u, v: (lerp(-4.4, 3.4, u) + (2 * u - 1) * 1.2 * max(0, v - .5), lerp(-10 + b, lo, v)), tone, 30, 24)
        up = pull(fr, t)
        return stack(arm(fr, -1, 'b', 'n', 'yn', y=-9 + b, n=5) if not up else {}, arm(fr, 1, 'n', 'k', 'bn', y=-9 + b, n=5), o)
    o = patch(lambda u, v: (lerp(-2.6, 1.6, u) + (u - .3) * 1.6 * max(0, v - .4), lerp(-10 + b, -3, v)), lambda u, v, x, y: 'b' if v > .93 else pick('kknnkb', u), 24, 24)
    return o
def pull(fr, t): return fr.act == 'idle' and 13 <= t <= 16
def knot(fr, lv, t, d):
    b = fr.bob + (1 if pull(fr, t) else 0); s = round(1.2 * wave(t, 4, -.2)) if fr.act == 'walk' else 0; n = 6 if lv == 1 else 6
    if d == 'down':
        px = g(-7, (-3, -2, -2)[lv - 1], KNOT[lv > 1]); return {(x + (s if y > -6 else 0), y + b): c for (x, y), c in px.items()}
    if d == 'right':
        px = rows(-3, -10, '''
uuuu..
.uuuuu
...uwu
...kkk
...soo
...sooo
...o.u'''if lv == 1 else '''
uuuuu.
ouuuuu
..uuwu
...uuw
...uuw
...kkk
...soo
...sooo
...o.u''')
        return {(x + (round(s * .8) if y > -7 else 0), y + b): c for (x, y), c in px.items()}
    return rows(-7, -11 + b, '.uuu......uuu. uuuuw....uuuww uuuw......uuww')
def headat(fr, t, lv, d):                             # where the empty head hangs: dx, dy, does it look
    walk = fr.act == 'walk'; w = wave(t, 4, -.25)
    if walk: up = 0 if lv == 1 else 1; dy = round(1.1 * w); awake = 1
    else: up = 0; dy = round(keyed(t, [(0, 0), (12, 0), (14, 2), (18, 2), (22, 0)]) * (1 if lv > 1 else .6)); awake = not 14 <= t <= 19
    if d == 'down': return ((10, 10, -12)[lv - 1], (4, 4 - 4 * up, 1 - 2 * up)[lv - 1] + dy, awake)
    if d == 'up': return (0, (10, 11 - 5 * up, 10 - 5 * up)[lv - 1] + dy, awake)
    return ((-6, -8 - 2 * up, -9 - 2 * up)[lv - 1], (8, 8 - 7 * up, 6 - 6 * up)[lv - 1] + dy, awake)
def skull(fr, t, lv, d):
    dx, dy, awake = headat(fr, t, lv, d); walk = fr.act == 'walk'
    if lv == 1:
        if d == 'down': return rows(-9, -13 + fr.bob, '.uw..........uw. uuuw........uuuw uwuuw......uwuww .uuww......uuww. ..uw........ww..'.replace('w.', 'w.'))
        return move(hollow('left' if d == 'right' else 'down'), dx, dy)
    look = 0 if walk else ((1 if lv == 3 else -1) if 6 <= t <= 12 else 0)
    return move(boyhead('left' if d == 'right' else 'down', lv, awake, look), dx, dy)
def shoes(fr, t, lv, d):                              # level 3: his empty legs and boots come out under the end of the cape
    if lv < 3: return {}
    walk = fr.act == 'walk'; n, a = (4, 1.3) if walk else (1, .6); s, r = round(a * wave(t, n, -.4)), round(a * wave(t, n, -.15))
    if d == 'up': return {**rows(-7 + s, 6, '.uuw .uuw .uw. kwwk wwk.'), **rows(2 + r, 7, 'uuw. uuw. .uw. kwwk .kww')}
    if d == 'down':                                   # in front they hang out under the hem, one on each side, late on the step; the pull of the knot jerks them up
        l, m = (round(1.5 * wave(t, 4, -.4)), round(1.5 * wave(t, 4, .1))) if walk else (0, 0); j = -1 if not walk and 14 <= t <= 16 else 0
        return {**rows(-14 - l, -1 + min(0, l) + j, '..uuw ..uuw ..uww .ouuw uuuww knnnk'), **rows(9 + m, -1 + min(0, m) + j, 'uww.. uww.. uww.. ouuw. uuwww knnnk')}
    x, y = (-27, -2) if walk else (-21, 0); return {**rows(x - 1, y - 1 + s, '.uu... nuuw.... nuuuuuuu nwwwwwww'), **rows(x + 3 - walk, y + (min(r, 0) if walk else 1), '.......uw. .......uw. .uu...uuw. nuuuuuuw.. nwwwwww...')}
PUFF = ('Wy', '.WW WWy .y.', '.WWy WWWy yyb. ', 'W..W .W.y y..b', 'y...b')
def sigh(fr, t, lv, d):                               # the air goes out of the empty head: at the pull of the knot, and once in the walk
    a = t - 14 if fr.act == 'idle' else t - 9
    if lv == 1 or not 0 <= a < 9: return {}
    dx, dy, _ = headat(fr, t, lv, d); k = min(4, a // 2); x, y = {'down': (dx + (-9 if lv == 3 else 6), dy - 15), 'right': (dx - 9, dy - 16), 'up': (6, dy - 16)}[d]
    s = -1 if d == 'right' or d == 'down' and lv == 3 else 1; return rows(x + s * round(a * .7), y - round(a * .6), PUFF[k])
def dress(fr, level, t):
    lv = level; d = side(fr); rt = fr.dir != 'left'
    if d == 'right': HH = {'u': 'n', 'w': 'n', 'o': 'n'}
    else: HH = HAIR
    hd = head(fr, HH, {'o': 'e', 'w': 'k', 'u': 'i'}) if fr.dir != 'up' else head(fr, HAIR, HAIR)
    if fr.dir != 'up' and lv == 3: hd |= eyes(fr, 'n', 'k')
    elif fr.dir != 'up' and lv == 2: hd |= eyes(fr, 'y', 'k')
    F = lambda px: flip(px, rt)
    lg = legs(fr, 'n', 'k', 'b', 'n'); tl = F(tail(fr, t, lv, d)); kn = F(knot(fr, lv, t, d)); ct = F(coat(fr, lv, t, d)); sk = F(skull(fr, t, lv, d))
    cr = crown(CROWN[lv], fr, t, dx={'right': -1, 'left': 1}.get(fr.dir, 0) * 1)
    air = F(sigh(fr, t, lv, d))
    sh = F(shoes(fr, t, lv, d))
    if d == 'down': ls = [sh, tl, lg, *([sk] if lv > 1 else []), ct, *([sk] if lv == 1 else []), kn, *([rim(rows(-8, -7, '.bb.... bbnbbyy .nnnnny'))] if pull(fr, t) else [])]
    elif d == 'up': ls = [lg, sh, tl]
    else: ls = [lg, sh, tl, sk, ct, F(arm(fr, 1, 'b', 'n', 'yb', y=-8 + fr.bob, n=4)), kn]
    body = stack(*ls); body.update(hd if d != 'up' else {**rows(-5, -13 + fr.bob, 'knnkkkkkkk ' * 4), **rim(hd)}); body.update(cr)
    if d == 'up': body.update(stack(kn, sk) if lv > 1 else stack(sk, kn))
    return done(body, fr, glow=air)
