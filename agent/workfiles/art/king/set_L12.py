# set_L12.py: the unseen court: his great cloak never touches the ground, because somebody holds it up by its corners, and there is nobody: only the prints of their feet in the grass
from parts3_L11 import *
NAME = 'the unseen court'
LINE = 'Somebody carries his cloak, but there is nobody there.'
LEVELS = ('a white cloak with a gold edge; one corner of it is held up in the air',
          'two corners are held, the cloth hangs taut between them and shows its violet inside; small feet press the grass under each',
          'a cloak like a sail, held at five points; standing it is spread out behind him, and one of them loses his grip, stumbles and snatches it up again')
CROWN = {1: '''
.....sWo.....
s.....s.....o
ss...sso...oo
.ss..sso..oo.
.ss.ssooo.oo.
ssssssssssoou
sspsssisoopou
ouuuuuuuuuuww''', 2: '''
...s.....o...
..sW.....oo..
.ss...W...oo.
.ss..sso..oo.
.ss..ssW..oo.
.sss.sso.ooo.
sssssssoooooo
sspssiisospoo
ouuuuuuuuuuuw''', 3: '''
.......W.......
...ss.sso.oo...
..ssW..s..ooo..
.ss..s.s.o..oo.
ss...sWsoo...oo
ss....sso....oo
sss...ssW...ooo
.sss.sssoo.ooo.
.sssssssoooooo.
sssssssssssoooo
sWpWssiisooWpoo
ouuuuuuuuuuuuuw'''}
FRONT = {1: '''
.WWWWWWWWyy.
WWpppppppiyy
yWpissssipyn
yWpppsoppnyn
yWpppsoppnyn
oypppsoppnyu
..pppsoppn..
..ssssssoo..''', 2: '''
.WWsssssoyy.
WWWpssopppyy
yWpissssipyn
yWpipsopinyn
yWpppsoppnyn
oypppsoppnyu
..pppsoppn..
..ssssssoo..''', 3: '''
.WWssWsooyy.
WWWWsssoyyyy
yWppissipnyn
yWpipsopinyn
yWpipsopinyn
oypipsopinyu
..pppsoppn..
..ssssssoo..'''}
SIDE = '''
.WWsss..
WWWppps.
yWpppps.
yWppppo.
yWpppps.
yWppppo.
ossssou.'''
def sail(n0, n1, P, sag, tone, hem, n=150, m=60):     # cloth from the neck n0..n1 to a hem that hangs from held points P; tone(s, d, q): d 0 at a held point, 1 in the middle between two
    o = {}; k = len(P) - 1
    for i in range(n + 1):
        s = i / n; j = min(k - 1, int(s * k)); u = s * k - j; (ax, ay), (bx, by) = P[j], P[j + 1]; w = 4 * u * (1 - u); g = sag[j]
        hx, hy = ax + (bx - ax) * u + g[0] * w, ay + (by - ay) * u + g[1] * w; nx, ny = n0[0] + (n1[0] - n0[0]) * s, n0[1] + (n1[1] - n0[1]) * s; long = math.hypot(hx - nx, hy - ny) or 1
        for z in range(m + 1):
            q = z / m; x = nx + (hx - nx) * q; y = ny + (hy - ny) * q + 1.6 * 4 * q * (1 - q) * (abs(hx - nx) / long); c = (round(x), round(y)); e = (x - c[0]) ** 2 + (y - c[1]) ** 2; r = (1 - q) * long
            if c not in o or e < o[c][0]: o[c] = (e, hem[0] if r < 1 else hem[1] if r < 2 else tone(s, w, u, q))
    return {c: v for c, (_, v) in o.items()}
def white(s, w, u, q):                                # outside: a bright ridge runs to every hand, blue shade lies where the cloth hangs through
    v = w * min(1, q * 1.7); return 'W' if v < .66 else ('y' if u > .5 else 's') if v < .95 else 'p'
def violet(s, w, u, q):                               # inside
    v = w * min(1, q * 1.6); return 'i' if v < .34 and q > .3 else 'p' if v < .93 else 'n'
def pinch(px, x, y, mid, inn):                         # a hand that is not there has drawn the cloth up here: a peak of 2 px, two short folds run from it
    a0 = math.atan2(mid[1] - y, mid[0] - x); o = {}
    for turn, c in ((-.45, 'n' if inn else 'p'), (.45, 'n' if inn else 'y')):
        for r in (2, 3, 4, 5):
            p = round(x + cos(a0 + turn) * r), round(y + sin(a0 + turn) * r)
            if p in px: px[p] = c
    s = 1 if x > mid[0] else -1
    return {(x, y): 'W', (x, y - 1): 'W', (x, y - 2): 'W', (x - s, y): 's', (x - s, y - 1): 'o' if s > 0 else 's'}
#        the held points: standing (spread out for him), walking (they go behind him); neck, points, how each piece of hem hangs, which points are hands, where their corner sticks out
S, G = {}, {}
S['down'] = {1: ((-4, -9), (4, -9), [(-9, -1), (-8, -7), (8, -10), (17, -13), (9, 0)], [(0, 0), (0, 0), (0, 1), (0, 5)], {3: 'r'}),
             2: ((-4, -9), (4, -9), [(-7, 0), (-19, -13), (18, -13), (6, 0)], [(-3, 4), (0, 1), (3, 4)], {1: 'l', 2: 'r'}),
             3: ((-4, -9), (4, -9), [(-5, 1), (-19, 1), (-17, -18), (16, -18), (18, 1), (4, 1)], [(0, 2), (2, 0), (0, 2), (-2, 0), (0, 2)], {1: 'l', 2: 'u', 3: 'u', 4: 'r'})}
G['down'] = {1: ((-4, -9), (4, -9), [(-8, -1), (-8, -8), (7, -12), (13, -18), (8, -1)], [(0, 0), (0, 0), (0, 1), (2, 3)], {3: 'u'}),
             2: ((-4, -9), (4, -9), [(-8, -1), (-14, -19), (13, -19), (7, -1)], [(-3, 2), (0, 4), (3, 2)], {1: 'u', 2: 'u'}),
             3: ((-4, -9), (4, -9), [(-5, 0), (-15, -4), (-13, -23), (12, -23), (14, -4), (4, 0)], [(-1, 3), (1, 0), (0, 5), (-1, 0), (1, 3)], {1: 'l', 2: 'u', 3: 'u', 4: 'r'})}
S['up'] = {1: ((-4, -11), (3, -11), [(-7, -8), (-8, 0), (5, 1), (16, -5), (6, -9)], [(-1, 0), (0, 1), (0, 4), (0, 1)], {3: 'r'}),
           2: ((-4, -11), (3, -11), [(-7, -9), (-18, -3), (17, -3), (6, -9)], [(0, 2), (0, 6), (0, 2)], {1: 'l', 2: 'r'}),
           3: ((-4, -11), (3, -11), [(-7, -10), (-19, -9), (-18, 4), (-1, 9), (17, 4), (18, -9), (6, -10)], [(0, 2), (3, 1), (0, 3), (0, 3), (-3, 1), (0, 2)], {1: 'l', 2: 'l', 3: 'd', 4: 'r', 5: 'r'})}
G['up'] = {1: ((-4, -11), (3, -11), [(-7, -8), (-7, 0), (4, 2), (11, 2), (6, -9)], [(-1, 0), (0, 1), (0, 3), (1, 1)], {3: 'r'}),
           2: ((-4, -11), (3, -11), [(-7, -9), (-12, 4), (11, 4), (6, -9)], [(-1, 1), (0, 5), (1, 1)], {1: 'l', 2: 'r'}),
           3: ((-4, -11), (3, -11), [(-7, -10), (-15, -5), (-13, 8), (-1, 13), (12, 8), (14, -5), (6, -10)], [(0, 1), (3, 1), (0, 3), (0, 3), (-3, 1), (0, 1)], {1: 'l', 2: 'l', 3: 'd', 4: 'r', 5: 'r'})}
S['right'] = {1: ((-3, -11), (-1, -9), [(-6, -11), (-15, -8), (-5, 0), (0, -2)], [(0, 1), (-1, 5), (0, 0)], {1: 'l'}),
              2: ((-3, -11), (-1, -9), [(-6, -12), (-16, -14), (-19, -3), (-4, 0), (0, -2)], [(0, 2), (3, 1), (0, 4), (0, 0)], {1: 'l', 2: 'l'}),
              3: ((-3, -11), (-1, -9), [(-5, -12), (-12, -19), (-23, -15), (-25, -3), (-12, 3), (0, -2)], [(0, 2), (1, 3), (4, 1), (0, 3), (0, 1)], {1: 'u', 2: 'l', 3: 'l', 4: 'd'})}
G['right'] = {1: ((-3, -11), (-1, -9), [(-6, -11), (-20, -8), (-6, 0), (0, -2)], [(0, 2), (-1, 4), (0, 0)], {1: 'l'}),
              2: ((-3, -11), (-1, -9), [(-6, -12), (-21, -13), (-24, -5), (-5, 0), (0, -2)], [(0, 3), (3, 0), (0, 5), (0, 0)], {1: 'l', 2: 'l'}),
              3: ((-3, -11), (-1, -9), [(-5, -12), (-15, -17), (-26, -13), (-27, -4), (-15, 2), (0, -2)], [(0, 3), (0, 4), (4, 0), (0, 4), (0, 2)], {1: 'u', 2: 'l', 3: 'l', 4: 'd'})}
SLIP = {1: {'down': 3, 'up': 3, 'right': 1}, 2: {'down': 2, 'up': 2, 'right': 2}, 3: {'down': 4, 'up': 4, 'right': 3}}
def hands(fr, lv, t):                                 # where everything is held now: each hand has a step of its own; standing one of them loses his grip and snatches it up again
    d = 'right' if fr.dir == 'left' else fr.dir; go = fr.act == 'walk'; n0, n1, P, sg, H = (G if go else S)[d][lv]; P = [list(p) for p in P]; sg = [list(g) for g in sg]; f = 0
    for i in H:
        if go: P[i][1] += 1.2 * wave(t, 2, i * .31); P[i][0] += .8 * wave(t, 2, i * .23 + .25)
        else: P[i][1] += .7 * wave(t, 1, i * .2)
    if not go:
        i = SLIP[lv][d]; f = event(t, 6, 9.6, 12, 15.5) - .25 * event(t, 15, 16, 16, 18); P[i][1] += 6 * f; P[i][0] += (-1 if P[i][0] > 0 else 1) * 3 * f
    return n0, n1, [tuple(p) for p in P], sg, H, f
def cloak(fr, lv, t):
    n0, n1, P, sg, H, f = hands(fr, lv, t); b = fr.bob; inn = fr.dir == 'down'
    px = sail((n0[0], n0[1] + b), (n1[0], n1[1] + b), P, sg, violet if inn else white, 'Ws' if inn else 'so')
    if inn:                                           # from the front it hangs like a curtain from the line between the hands
        w = round(.8 * wave(t, 4 if fr.act == 'walk' else 1))
        for (x, y), c in px.items():
            if c not in 'Ws': k = abs(2 * (x + w * (y > -10)) + 1) // 2; px[x, y] = 'n' if k < 8 else 'pipppnpipppnpi'[min(13, k - 8 + (y + 14) // 9)]
    mid = sum(p[0] for p in P) / len(P), sum(p[1] for p in P) / len(P); tops = {}
    for i in H: tops |= pinch(px, round(P[i][0]), round(P[i][1]), mid, inn)
    return rim(px | tops)
def ground(fr, lv, t):                                # under every hand somebody stands: two small prints; walking they stay behind, and a little dust
    n0, n1, P, sg, H, f = hands(fr, lv, t); o = {}; go = fr.act == 'walk'; d = fr.dir; low = 7
    for i in H:
        x, y = round(P[i][0]), round(P[i][1]); base = (S if not go else G)['right' if d == 'left' else d][lv][2][i]; x, y = base[0], base[1] + low
        if d == 'down' and base[1] < -16: continue
        if d == 'left': x = -1 - x
        if not go:
            sh = round(2 * f) if i == SLIP[lv]['right' if d == 'left' else d] and f > 0 else 0
            o |= rows(x - 2 - sh, y, 'nn n.'); o |= rows(x + 1 + sh, y + (sh > 0), 'nn .n'); continue
        for a in range(0, 7):
            if (t - a + i * 2) % 3: continue
            foot = ((t - a + i * 2) // 3) % 2; dx, dy = drift(fr, a); px, py = x + dx * .8, y + dy * .8
            g = 'nn n.' if a < 5 else 'n'
            px, py = (px + (2 if foot else -1), py) if d in ('up', 'down') else (px, py + (2 if foot else 0)); o |= rows(round(px), round(py), g)
    return {p: c for p, c in o.items() if -33 < p[0] < 32 and -44 < p[1] < 19}
PUFF = ('.W. WWy .y.', '.WW. WWWy .yy.', 'W.Wy .y.y', 'W..y')
def dust(fr, lv, t):
    o = {}; d = 'right' if fr.dir == 'left' else fr.dir; go = fr.act == 'walk'; P = (G if go else S)[d][lv][2]; H = list((G if go else S)[d][lv][4])
    if go:
        for n, i in enumerate(H[:1 + lv // 2 + (lv == 3)]):
            a = (t + n * 5) % 12
            if a < 7: dx, dy = drift(fr, a); o |= rows(round(P[i][0] - 1 + dx * .7), round(P[i][1] + 7 + dy * .7 - a * .5), PUFF[min(3, a // 2)])
    else:
        a = t - 8; i = SLIP[lv][d]
        if 0 <= a < 8: o = rows(round(P[i][0] + (a // 3)), round(P[i][1] + 7 - a // 3), PUFF[a // 2])
    return {p: c for p, c in (mirror(o) if fr.dir == 'left' else o).items() if -33 < p[0] < 32 and -44 < p[1] < 19}
def dress(fr, level, t):
    d, lv = fr.dir, level; up = lambda p: move(p, 0, fr.bob); bt = boots(fr, 'ppn', 'sso', 'WWy', 'Wyy'); cr = crown(fr, CROWN[lv], t=t); cr = glint(cr, t, at0=4) if lv > 1 else cr
    ck = cloak(fr, lv, t)
    if d == 'down': ls = [ck, bt, up(rows(-6, -10, FRONT[lv]))]
    elif d == 'up': ls = [bt, ck, up(rows(-5, -11, 'sWWWWWWWyo .sssssooo.'))]
    else:
        ls = [ck, bt, up(rows(-4, -10, SIDE)), up(sleeve(fr, 'W', 'y', 's'))]
        if d == 'left': ls = [mirror(q) for q in ls]
    body = stack(*ls); body.update(headpx(fr)); body.update(rim(cr)); return Look(close(body), glow=dust(fr, lv, t), ground=ground(fr, lv, t))
