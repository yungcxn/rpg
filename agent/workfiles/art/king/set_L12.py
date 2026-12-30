# set_L12.py: the unseen court: white gloves hold his long train up by the hem and small shoes hurry under it, and nobody is in them
from parts4_L11 import *
FLOATS = True                                         # gloves and shoes without arms and legs are the idea
NAME = 'the unseen court'
LINE = 'Servants nobody can see carry his train: only their white gloves and their shoes show.'
LEVELS = ('a white train with a gold hem; one pair of gloves carries its end, one pair of shoes walks under it',
          'a longer train and two servants; when he stands, one loses his grip, the end falls and he snatches it up again',
          'more hands on a longer train; one servant runs beside him, and when he stands and his crown slips, sets it straight')
CROWN = {1: '''
.....sWo.....
s.....s.....o
ss...sso...oo
.ss..sso..oo.
.ss.ssooo.oo.
ssssssssssoou
sspsssisoopou
ouuuuuuuuuuww''', 2: '''
......W......
.....sso.....
Ws....s....oo
sss..sso..ooo
.sss.sso.ooo.
.sssssssoooo.
sssssssoooooo
sspssiisospoo
ouuuuuuuuuuuw''', 3: '''
.......W.......
...W..sWo..W...
W..s..sso..o..W
s.sss.sso.ooo.o
sssssssssoooooo
sipsipsWoppopnu
sppsppsWoppopnu
sppsppsWoppopnu
sssssssssoooooo
ouuuuuuuuuuuuuw'''}
FRONT = {1: '''
.WWWWWWWWyy.
WWpppssopnyy
yWppppppnnyn
yWpipppppnyn
yWpipppppnyn
oysssssooouu
..pippppnn..
..pippppnn..''', 2: '''
.WWsssssoyy.
WWWppssoppyy
yWppppppnnyn
yWpipppppnyn
yWpipppppnyn
oysssssooouu
..pippppnn..
..ssssssoo..''', 3: '''
.WWssWsooyy.
WWWWssoWyyyy
yWWppppppyyn
yWpipppppnyn
yWpipppppnyn
oysWssWsoouu
..pippppnn..
..ssssssoo..'''}
SIDE = '''
.WWsss..
WWWppps.
yWpppps.
yWppppo.
yWpppps.
yWppppo.
ossssou.'''
def sail(n0, n1, P, sag, tone, n=150, m=60):     # cloth from the neck n0..n1 to a hem that hangs from held points P; tone(s, d, u, q, r): d 0 at a held point, 1 in the middle between two, r px above the hem
    o = {}; k = len(P) - 1
    for i in range(n + 1):
        s = i / n; j = min(k - 1, int(s * k)); u = s * k - j; (ax, ay), (bx, by) = P[j], P[j + 1]; w = 4 * u * (1 - u); g = sag[j]
        hx, hy = ax + (bx - ax) * u + g[0] * w, ay + (by - ay) * u + g[1] * w; nx, ny = n0[0] + (n1[0] - n0[0]) * s, n0[1] + (n1[1] - n0[1]) * s; long = math.hypot(hx - nx, hy - ny) or 1
        for z in range(m + 1):
            q = z / m; x = nx + (hx - nx) * q; y = ny + (hy - ny) * q + 1.6 * 4 * q * (1 - q) * (abs(hx - nx) / long); c = (round(x), round(y)); e = (x - c[0]) ** 2 + (y - c[1]) ** 2; r = (1 - q) * long
            if c not in o or e < o[c][0]: o[c] = (e, tone(s, w, u, q, r))
    return {c: v for c, (_, v) in o.items()}
TRAIN = {1: (-20, (0,)), 2: (-24, (0, 12)), 3: (-27, (0, 9))}      # from the side: how far the train goes, and where gloves hold it, counted from its end
EVENT = 7, 9, 11, 14                                  # one loses his grip; the cloth lies; he has it again; it is up
def slipping(t): return event(t, *EVENT) - .25 * event(t, 14, 15, 15, 17)
def hold(fr, lv, t):                                  # from the side: (x, y) of each pair of gloves, from the end on; how far the end has slipped
    go = fr.act == 'walk'; x0, at_ = TRAIN[lv]; f = 0 if go or lv == 1 else slipping(t); H = []
    for i, a in enumerate(at_): H.append([x0 + a + (.9 * wave(t, 2, i * .3) if go else 0), (-3.4 if i == 0 else -8) + (1.2 * wave(t, 4, -i * .28) if go else .6 * wave(t, 1, i * .3))])
    if lv == 1 and not go: H[0][1] -= 2 * event(t, 8, 10, 13, 16)
    return H, f
def border_(e, u, lv, q):                             # the hem, from below: a thin violet edge under a broad band of gold: on it the white gloves are seen
    if q < .25: return None
    return ('p' if lv > 1 else 'o') if e == 0 else ('o' if u > .72 or e == 1 and u > .4 else 's') if e < (5, 5, 4)[lv - 1] else 'o' if e == 5 and lv == 3 else None
def train(fr, lv, t):                                 # it falls from his shoulders, lies in folds on the grass and is drawn up wherever a hand has the hem
    H, f = hold(fr, lv, t); go = fr.act == 'walk'; b = fr.bob; r = .7 * wave(t, 4, .2) if go else .3 * wave(t, 1); g = 2 if lv < 3 else 3; x0 = round(H[0][0]) + 1; ye = H[0][1] + 4.5 * f; o = {}
    pts = [(0, -10 + b), (-3, -9.4 + b * .5)]                        # its upper edge: a sag, a hand, a sag, down to the end
    for hx, hy in sorted(H[1:], reverse=True): pts += [((pts[-1][0] + hx) / 2, (pts[-1][1] + hy) / 2 + 2.8 + r), (hx + 1.5, hy), (hx - 1.5, hy)]
    pts += [((pts[-1][0] + x0) / 2 - 1, (pts[-1][1] + ye) / 2 + 1.4 + r), (x0, ye - 2)]; line = line_(*[(-x, y) for x, y in pts]); hx, hy = H[0]
    for x in range(x0, 0):
        hi = round(line(-x)); d = (x - hx) / {1: 6, 2: 7, 3: 8}[lv]; y1 = hy + 2 + 4.5 * f; low = round(min(g - (x > -4) + 1.1 * sin(x * .95 + r), y1 + (g - y1) * ease(d) if d < 1 else g))
        for y in range(hi, low + 1):                  # folds fall from the hands, and a hand's breadth between them
            q = (y - hi) / max(1, low - hi); e = low - y; k = (x + .5 * r * q + (2.4 if go else 1.2) * q) % 7
            o[x, y] = border_(e, ((x + (1.6 if go else 1)) % 7) / 7, lv, q) or ('y' if k < 1.6 and q > .08 or k < 2.5 and q > .45 else 'W')
    return o, H, f
def run(t, n, go, way=1):                             # two shoes that hurry: (dx, dy, how) near and far; standing they shift their weight
    if not go: k = (t + n * 7) % 24 in (2, 3, 4); return (3, 0, 'flat'), (-3, -k, 'tip' if k else 'flat')
    a = ((t + n) % 3); X = (4, 0, -4); return (X[a], 0, 'flat' if a < 2 else 'tip'), (X[(a + 1) % 3] - 1, -1, 'tip' if a == 1 else 'flat')
def aside(fr, lv, t):                                 # everything from the side, to the right: layers behind him, layers before the train
    tr, H, f = train(fr, lv, t); go = fr.act == 'walk'; back, fore = [], []
    for i, (x, y) in enumerate(H):
        y0 = 4 if i == 0 else 5; bend_ = f if i == 0 else 0
        for dx, dy, how in reversed(run(t, i * 2 + 1, go)): back.append(shoe(how, x - (1 if i == 0 else 0) + dx, y0 + dy))
        if i == 0:                                    # the end: two hands, one above the other; it slips out, they open, dart down and have it again
            late = event(t, EVENT[0] + 2, EVENT[2], EVENT[2], EVENT[3]) if f else 0; open_ = lv > 1 and not go and EVENT[0] <= t < EVENT[2]
            fore += [glove('open' if open_ else 'grip', x - 1, y - 3 + 5 * late), glove('open' if open_ else 'grip', x + 3, y + 2 + 3 * late)]
        else: fore += [glove('grip', x, y)]
    return back, [tr], fore
def squire(fr, lv, t):                                # the fourth: he runs a beat behind; standing he sees that the crown has slipped, reaches up, pushes it straight and dusts his hands. (gloves, shoes, how crooked the crown is)
    go = fr.act == 'walk'; side = fr.dir in ('left', 'right'); up = 0 if go else event(t, 4, 7, 11, 14); push = 0 if go else event(t, 8, 9, 10, 12); slip = 0 if go else 1 if t < 3 or t > 21 else 2 if t < 9 else 0
    if side: x, y, w = -8, -9, 1
    elif fr.dir == 'down': x, y, w = -14, -5, 1
    else: x, y, w = 15, -5, -1
    if go and side: b = wave(t, 4, -.35); g = [glove('up', x - 5, y - 5 + b)]
    elif go: b = wave(t, 4, -.35); g = [glove('up', x + 3 * w, y - 9 + b, w), glove('grip', x + 1 * w, y - 1 + 1.5 * wave(t, 4, -.5), w)]
    else:
        tx, ty = (-11, -17) if side else (-10 * w - (w < 0), -17); clap = t in (15, 17); e = lambda p, q, k: p + (q - p) * k
        g = [glove('push' if up > .7 else 'up' if up > .1 else 'grip', e(x, tx + push * w, up) + clap * w, e(y, ty, up), w), glove('up' if up > .1 else 'grip', e(x + 3 * w - 6 * side, tx - 1 * w, up) - clap * w, e(y + 3 - 3 * side, ty + 6, up), w)]
    if side and up <= .1: g = g[:1]
    s = [shoe(('tip' if up > .5 else how), x + 2 * w + dx * w, (5 if side else 3) + dy - (up > .5 and dx < 0), w) for dx, dy, how in reversed(run(t, 2, go))]
    return g, s, slip
def fair(lv):                                         # from behind: white cloth, a gold hem, over it a thin violet edge from level 2 on; long folds from the neck to the hands, blue where it hangs through
    def tone(s, w, u, q, r):
        if lv > 1 and r < 1.1: return 'p'
        if r < (3, 4, 5)[lv - 1]: return 'o' if s > .7 or .47 < s < .53 or .24 < s < .28 else 's'
        if lv == 3 and r < 6: return 'o'
        for a, wide, q0 in ((.27, .022, .22), (.50, .035, .42), (.73, .035, .18)) if lv < 3 else ((.30, .022, .15), (.44, .018, .3), (.62, .025, .2)):
            if abs(s - a) < wide * (.6 + q) and q > q0: return 'y'
        return 'y' if s > .88 and q > .2 else 'W'
    return tone
HANDS = {1: ((-2, 6), (9, 5)), 2: ((-12, 4), (-5, 8), (5, 8), (12, 4)), 3: ((-11, 0), (-14, 9), (13, 9))}      # from behind: every glove on the hem, from left to right
SEWN = ('s.s.s sssss ooooo', 's.s.o ssooo ooouu')
def behind(fr, lv, t):                                # it comes towards us: long folds to every hand, the hem hangs through between them
    go = fr.act == 'walk'; b = fr.bob; w = 1.2 * wave(t, 4) if go else .5 * wave(t, 1); P = [[x, y] for x, y in HANDS[lv]]; n = len(P) - 1; f = 0
    for i, p in enumerate(P): p[1] += (1 + 1.2 * wave(t, 4, i * .31)) if go else .6 * wave(t, 1, i * .27); p[0] += .9 * wave(t, 2, i * .1) if go else 0
    if not go and lv > 1: f = slipping(t); P[n][1] += 5 * f; P[n][0] -= 2.5 * f
    if lv == 1 and not go: P[0][1] -= 2 * event(t, 8, 10, 13, 16); P[1][1] -= 2 * event(t, 9, 11, 14, 17)
    Q = [(-7, -8), (-9, 2)] + P + [(6, -9)] if lv == 1 else [(-7, -9)] + P + [(6, -9)]
    g = {1: [(0, 0), (0, 1.5), (w, 2.5), (1, 1)], 2: [(1, 1), (0, 2), (w, 3), (0, 2), (-1, 1)], 3: [(1, 1), (.6, 1), (w, 4), (-1.4, 2)]}[lv]
    px = sail((-4, -11 + b), (3, -11 + b), Q, g, fair(lv))
    if lv == 3:
        for k, (x, y) in enumerate(((-8, -2), (3, -2), (-2, 4))): px |= {p: c for p, c in rows(round(x + .5 * w), y + (1 if go else 0) + b, SEWN[k == 1]).items() if p in px}
    gl, sh = [], []; open_ = lv > 1 and not go and EVENT[0] <= t < EVENT[2]
    for i, (x, y) in enumerate(P):
        way = 1 if x < 0 or lv == 1 and i == 0 else -1; late = 5 * (event(t, EVENT[0] + 2, EVENT[2], EVENT[2], EVENT[3]) - f) if i == n and f else 0
        gl.append(glove('open' if i == n and open_ else 'grip', x - 1 * way, y + late, way))
    who = {1: [(4, 11)], 2: [(-10, 12), (9, 12)], 3: [(-13, 15), (12, 15)]}[lv]
    for i, (x, y) in enumerate(who): sh += [shoe('back', x + (2 if k else -2), y + (0 if not go else (-1, 0, 1)[(t + i + k) % 3])) for k in (0, 1)]
    return px, gl, sh
def before(fr, lv, t):                                # from the front: the cape on his shoulders, and behind him the train goes off to one side, low, in the hands of those who carry it
    go = fr.act == 'walk'; b = fr.bob; w = .8 * wave(t, 4) if go else .3 * wave(t, 1); f = 0 if go or lv == 1 else slipping(t); X = {1: (15,), 2: (20, 11), 3: (23, 13)}[lv]
    o = sheet(-9 + b, 2, lambda q: -7 - (2 + lv * .5) * q + w * q, lambda q: 7 + 3 * q, lambda u, q, x, y: 'n' if abs(x + .5) < 7.2 else border_(2 - y, u, lv, q) if border_(2 - y, u, lv, q) else 'W' if x < 0 else 'y', lambda u: (0, 0, 1, 2, 2, 2, 2, 1, 0, 0)[min(9, int(u * 10))])
    H = [(x + (.8 * wave(t, 2, i * .3) if go else 0), (-3 if i == 0 else -7) + (1.1 * wave(t, 4, -i * .28) if go else .6 * wave(t, 1, i * .3)) + 0) for i, x in enumerate(X)]; xe = round(H[0][0]); ye = H[0][1] + 6 * f
    if lv == 1 and not go: H[0] = (H[0][0], H[0][1] - 2 * event(t, 8, 10, 13, 16)); ye = H[0][1]
    pts = [(5, -8)] + [q for hx, hy in H[1:] for q in ((hx / 2 + 3, -5.5 + w), (hx - 1.5, hy), (hx + 1.5, hy))]; pts += [((pts[-1][0] + xe) / 2, (pts[-1][1] + ye) / 2 + .8 + w), (xe, ye - 2)]; line = line_(*pts)
    for x in range(6, xe + 1):
        u = (x - 6) / (xe - 6); hx, hy = H[0]; hi = round(line(x)); d = (hx - x) / 7; y1 = hy + 2 + 4 * f; low = round(min(1 + .7 * sin(x * .9 + w), y1 + (1 - y1) * ease(d) if d < 1 else 1))
        for y in range(hi, low + 1): e = low - y; q = (y - hi) / max(1, low - hi); o[x, y] = border_(e, u, lv, q) or ('y' if (x + (y > -3)) % 6 < 2 and q > .2 else 'W')
    gl, sh = [], []; open_ = lv > 1 and not go and EVENT[0] <= t < EVENT[2]
    for i, (x, y) in enumerate(H):
        late = event(t, EVENT[0] + 2, EVENT[2], EVENT[2], EVENT[3]) if f and i == 0 else 0
        gl += [glove('open' if open_ else 'grip', x + 1, y - 3 + 5 * late, -1), glove('open' if open_ else 'grip', x - 3, y + 2 + 3 * late, -1)] if i == 0 else [glove('grip', x, y, -1)]
        sh += [shoe(how, x + 1 - dx, 3 + (i > 0) + dy, -1) for dx, dy, how in reversed(run(t, i * 2 + 1, go))]
    return o, gl, sh
PUFF = ('WW. WWy', '.WW. WWWy .yy.', '.WW. W..y .yy.', 'WW')
def dust(fr, lv, t):                                  # the shoes hurry: a puff now and then, and a bigger one where the end of the train falls
    o = {}; go = fr.act == 'walk'; d = fr.dir; x, y = {'right': (TRAIN[lv][0] - 4, 2), 'left': (-TRAIN[lv][0] + 3, 2), 'up': (11, 12), 'down': (20, 2)}[d]
    if go: a = t % 12; dx, dy = drift(fr, a); s = .4
    else: a, dx, dy, s = (t - 9 if lv > 1 else 99), 0, 0, 0
    if 0 <= a < 6: o = rows(round(x + dx * s), round(y + dy * s - a * .4), PUFF[min(3, a // 2)])
    return inside(o)
def ground(fr, lv, t):                                # the shadow of the train on the grass
    d = 'right' if fr.dir == 'left' else fr.dir; o = {}
    if d == 'right': o = {(x, y): 'n' for x in range(TRAIN[lv][0], -3) for y in (4, 5) if (x + y) % 2}
    if d == 'up': o = {(x, y): 'n' for x in range(-11, 11) for y in range(4 + lv * 3, 8 + lv * 3) if (x + y) % 2}
    if d == 'down': o = {(x, y): 'n' for x in range(8, 16 + 2 * lv) for y in (2, 3) if (x + y) % 2}
    return inside(mirror(o) if fr.dir == 'left' else o)
def dress(fr, level, t):
    d, lv = fr.dir, level; up = lambda p: move(p, 0, fr.bob); bt = boots(fr, 'ppn', 'sso', 'WWy', 'Wyy'); cr = crown(fr, CROWN[lv], t=t); cr = glint(cr, t, at0=16) if lv > 1 else cr; sg, ss = [], []
    if lv == 3: sg, ss, slip = squire(fr, lv, t); cr = bend(cr, (0, .1, .2)[slip] * (-1 if d in ('down', 'left') else 1), 0) if slip else cr
    if d == 'down': o, gl, sh = before(fr, lv, t); ls = [*sh, o, *gl, *ss, bt, up(rows(-6, -10, FRONT[lv]))]
    elif d == 'up': o, gl, sh = behind(fr, lv, t); ls = [bt, *ss, *sh, o, up(rows(-5, -11, 'sWWWWWWWyo .sssssooo.')), *gl]
    else: bk, tr, fo = aside(fr, lv, t); ls = [*bk, *tr, *fo, bt, up(rows(-4, -10, SIDE)), up(sleeve(fr, 'W', 'y', 's'))]
    late = sg
    if d == 'left': ls = [mirror(q) for q in ls]; late = [mirror(q) for q in sg]
    body = stack(*ls); body.update(headpx(fr)); body.update(rim(cr))
    for q in late: body.update(rim(q))
    return Look(close(inside(body)), glow=dust(fr, lv, t), ground=ground(fr, lv, t))
