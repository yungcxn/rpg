# set_L16.py: every arrow that missed: they all still stick in his cape, and new ones keep coming; the people have tied ribbons to them
from parts3_L16 import *
NAME = 'every arrow that missed'
LINE = 'Every arrow that ever missed him still sticks in his cape.'
LEVELS = ('a worn blue cape with three arrows in it, and a crown with a notch shot out of it',
          'six arrows, two of them snapped; a new one comes flying, sticks, and shakes the others until one falls into the grass',
          'a great fan of arrows, and people have tied ribbons to the shafts, one even to the crown: he comes home')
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
#      arrows: root, way of the tail, long, feather, snapped; the first is the one that falls and comes anew
A = {'down': {1: [(-9, -4, 174, 11, 'W', 0), (8, -6, 24, 11, 'W', 0), (9, -2, -6, 11, 'W', 0)],
              2: [(-11, -5, 166, 12, 'W', 0), (10, -6, 24, 12, 'W', 0), (12, -2, 0, 11, 'W', 0), (-12, -1, 188, 11, 'W', 0), (-7, -8, 142, 7, 'W', 1), (11, 0, -26, 8, 'W', 1)],
              3: [(-11, -4, 170, 12, 'W', 0), (9, -7, 36, 14, 'W', 0), (10, -4, 12, 13, 'W', 0), (-10, -7, 146, 14, 'W', 0), (11, -1, -12, 12, 'W', 0), (-11, -1, 194, 12, 'W', 0)]},
     'up': {1: [(-4, -4, 214, 10, 'W', 0), (4, -6, 14, 11, 'W', 0), (2, -3, -52, 9, 'W', 0)],
            2: [(-7, -4, 204, 11, 'W', 0), (6, -7, 20, 12, 'W', 0), (7, -3, -16, 11, 'W', 0), (-3, -1, 236, 9, 'W', 0), (-6, -7, 160, 7, 'W', 1), (2, -3, -62, 5, 'W', 1)],
            3: [(-10, -3, 190, 12, 'W', 0), (6, -8, 32, 14, 'W', 0), (10, -4, 8, 12, 'W', 0), (-7, -8, 150, 14, 'W', 0), (9, 0, -20, 11, 'W', 0), (-7, 1, 214, 10, 'W', 0), (0, -4, 262, 5, 'W', 1)]},
     'right': {1: [(-8, -5, 176, 11, 'W', 0), (-7, -2, 200, 10, 'W', 0), (-6, -8, 152, 10, 'W', 0)],
               2: [(-10, -5, 172, 12, 'W', 0), (-10, -2, 192, 12, 'W', 0), (-7, -8, 150, 12, 'W', 0), (-5, -9, 124, 6, 'W', 1), (-10, 0, 214, 7, 'W', 1)],
               3: [(-13, -4, 176, 11, 'W', 0), (-11, -7, 158, 13, 'W', 0), (-13, -1, 194, 11, 'W', 0), (-11, 2, 214, 10, 'W', 0)]}}
HIT, OFF, DOWN = 5, 13, 16                              # a new one sticks; the old one sags; it lies
def quiver(fr, lv, t):                                 # every arrow where it is now: [(x, y, a, long, feather, snapped)], and those in the air and in the grass
    d = 'right' if fr.dir == 'left' else fr.dir; go = fr.act == 'walk'; L = {}; air = {}; lie = {}; hit = snap(t, HIT, HIT + 7) if lv > 1 else 0.
    for i, (x, y, a, n, f, s) in enumerate(A[d][lv]):
        side = 1 if cos(math.radians(a)) > 0 else -1
        lift = (9 if d != 'right' else -6 * side) if go else 0; a += side * lift + (3.5 * wave(t, 4, i * .23) if go else 2.2 * wave(t, 1, i * .19)); a += 9 * hit * (-1) ** i
        if d == 'right' and go: x -= 3; y -= 2
        y += fr.bob * (y < -4)
        if i == 0 and lv == 1 and not go: a -= side * 26 * event(t, 7, 12, 14, 17) - side * 6 * event(t, 17, 18, 18, 20)
        if i == 0 and lv > 1:
            x0, y0, a0 = x, y, a
            if HIT - 3 <= t < HIT: r = (HIT - t) * 8; dx, dy = deg(a0); air |= rim(arrow(round(x0 + dx * r), round(y0 + dy * r), a0, n - 3, f, head=True)); continue
            if t < HIT or t >= DOWN: 
                k = (t - DOWN) % N
                if k < 11 and k >= 0:
                    dx, dy = left_behind(fr, k); gx, gy = x0 + side * 10 + dx, 5 + dy; lie |= rim(arrow(round(gx), round(gy), 180 if side < 0 else 14, n - 4 if k < 9 else 5, f, snapped=k >= 9))
                continue
            if t >= OFF: k = t - OFF; a -= side * (14 + 24 * k); x += side * k * 1.5; y += k * k * 1.2
        L[i] = x, y, a, n, f, s
    return L, air, lie
def ribbons(fr, L, t):                                 # tied to the shafts of level 3: a knot and a long end that turns over as it waves
    o = {}; go = fr.act == 'walk'
    for j, (i, a_, b_) in enumerate(((1, 'r', 'w'), (3, 'r', 'w')) if fr.dir in ('up', 'down') else ((1, 'r', 'w'),)):
        if i not in L: continue
        x, y, a, n, f, s = L[i]; dx, dy = deg(a); x += dx * n * .45; y += dy * n * .45; out = 1 if dx > 0 else -1; q = j * .3; e = deg({'down': 90 - 42 * out, 'up': -90 + 20 * out, 'right': 184 - 14 * j, 'left': 184 - 14 * j}[fr.dir] if go else -90)
        long = 12 if go else 8; am = 1.5 if go else .9; w = lambda s: am * (.4 + s) * wave(t, 4 if go else 1, q - s * .9)
        o |= rim(ribbon(lambda s: (x + e[0] * long * s - e[1] * w(s), y + e[1] * long * s + e[0] * w(s)), lambda s: 1.8 + 1.4 * s, lambda s, v: 'W' if s < .1 else '.' if s > .86 and .3 < v < .7 else b_ if (v < .38 if go and fr.dir in ('right', 'left') or out < 0 and not go else v > .62) or (s * 1.9 + q - (t / 6 if go else t / 24)) % 1.9 < .2 else a_, 40))
    return o
PATCH = 'uuo uwu'
def cape(fr, lv, t):
    go = fr.act == 'walk'; b = fr.bob; d = fr.dir; sw = wave(t, 4, -.15) if go else .5 * wave(t, 1); br = 0 if go else (wave(t, 1) > .3); hit = snap(t, HIT, HIT + 5) if lv > 1 else 0
    if d == 'down':
        w = {1: 5, 2: 8, 3: 11}[lv] + (2 if go else 0); y1 = {1: 0, 2: 1, 3: 2}[lv] - (2 if go else 0)
        jag = lambda u: [0, 1, 0, 2, 3, 3, 3, 3, 1, 0, 2, 0][min(11, int(u * 12))]
        return border(sheet(-9 + b, y1, lambda q: -6 - w * q ** .8 + sw * q - 2 * hit * q, lambda q: 5 + w * q ** .8 + sw * q - hit * q, folds('ybbbnnnnnnnnbbbn'), jag), 'yb' if lv < 3 else 'Wy')
    if d == 'up':
        w = {1: 5, 2: 8, 3: 12}[lv] - (1 if go else 0); y1 = {1: 0, 2: 2, 3: 5}[lv] + (1 if go else 0)
        tong = {1: [2, 1, 0, 0, 1, 0, 0, 0, 2, 1, 0, 2], 2: [3, 2, 1, 1, 3, 1, 0, 0, 1, 3, 1, 2], 3: [5, 3, 1, 1, 4, 1, 0, 0, 0, 1, 4, 2, 1, 3, 5]}[lv]; k = round(1.2 * sw)
        px = sheet(-11 + b, y1, lambda q: -5 - w * q ** .75 + sw * q, lambda q: 4 + w * q ** .75 + sw * q, folds('yyybbbbnnbbybbbbnnbbbnnn', .06), lambda u: tong[min(len(tong) - 1, int(u * len(tong)))] - (k if int(u * 4) % 2 else -k) * (y1 > 0))
        px = border(px, 'yb' if lv < 3 else 'Wy')
        px |= {p: c for p, c in rows(-6 - (lv > 1), -2 + b, PATCH).items() if p in px}
        return px
    back = {1: 5, 2: 8, 3: 13}[lv] + (5 if go else 0) + hit * 2; low = {1: 0, 2: 1, 3: 3}[lv]
    f = lambda s: (-3.5 - back * s ** 1.3, -10 + b + (9 + low - (3 if go else 0)) * s + (sw * 1.3 * s if go else 0))
    ends = 'bbnbbybbn'
    px = ribbon(f, lambda s: 4 + (4 + lv * 1.7) * s, lambda s, v: '.' if s > .93 and v in () else ('y' if lv < 3 else 'W') if s > .93 else 'nnbbbbnbbyybby'[min(13, int(v * 14))], 90)
    return px
DARN = {2: ((-7, -7), (3, -1)), 3: ((-4, -9), (4, -1), (-10, -1))}
def stitches(fr, lv, px):                              # old holes, sewn up with red thread
    o = {}
    for x, y in DARN.get(lv, ()): o |= rows(x, y + (fr.bob if y < -4 else 0), 'r.r .n. r.r')
    return {p: c for p, c in o.items() if px.get(p, 'k') != 'k'}
FEATHER = ('.WW WWy .y.', 'WW. .Wy ..y', '.W .W yy', 'W. .y')
def down(fr, lv, t, L):                                # small feathers that a hit or a hard step shakes off
    o = {}; go = fr.act == 'walk'
    for j, (t0, i) in enumerate(((HIT, 1), (17, 2)) if lv > 1 else ((14, 0),)):
        if i not in L: continue
        a = (t - t0) % N
        if a > 8: continue
        x, y, w, n = L[i][:4]; dx, dy = deg(w); gx, gy = left_behind(fr, a) if go else (0, 0)
        o |= rows(round(x + dx * n + 2 * sin(a * .9) + gx * .7), round(y + dy * n + a * 1. + gy * .7), FEATHER[min(3, a // 2)])
    return inside(o)
def dress(fr, level, t):
    d, lv = fr.dir, level; up = lambda p: move(p, 0, fr.bob); bt = boots(fr, 'uuw', 'yyb', 'uuw', 'uww'); cr = glint(crown(fr, CROWN[lv], t=t, tilt=0), t, at0=14)
    L, air, lie = quiver(fr, lv, t); ck = cape(fr, lv, t); ar = [arrow(x, y, a, n, f, s) for _, (x, y, a, n, f, s) in sorted(L.items())]; rb = [ribbons(fr, L, t)] if lv == 3 else []
    if d == 'down': ls = ar[::-1] + rb + [ck, bt, up(rows(-6, -10, FRONT[lv]))]
    elif d == 'up': ls = [bt, ck | stitches(fr, lv, ck)] + ar[::-1] + rb + [up(rows(-5, -11, 'rrrrrrrrww .rrrrrwww.'))]
    else:
        ls = [ck] + ar[::-1] + rb + [bt, up(rows(-4, -10, SIDE[lv])), up(sleeve(fr, 'W', 'y', 'u'))]
        if d == 'left': ls = [mirror(q) for q in ls]; air = mirror(air); lie = mirror(lie)
    body = stack(*ls); body.update(headpx(fr)); body.update(rim(cr))
    g = down(fr, lv, t, L); g = mirror(g) if d == 'left' else g
    return Look(close(inside(body)), glow=g | (inside(air) if len(inside(air)) > 9 else {}), ground=inside(lie) if len(inside(lie)) > 9 else {})
