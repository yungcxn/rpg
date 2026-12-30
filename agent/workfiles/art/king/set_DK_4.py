# set_DK_4.py: played backwards: the cape flies ahead of him, scraps fly into its torn hem and mend it, his prints lie there before he steps; at rest all of it comes apart again
from parts3_DK_3 import *
NAME = 'played backwards'
LINE = 'Everything on him happens backwards.'
LEVELS = ('The cape flies ahead of him, and his footprints lie there before he steps.',
          'Torn to the shoulders: scraps fly in from the way he goes and mend it. When he stops, cape and crown come apart again.',
          'Hardly anything holds: long red rags stream ahead, and when he stops the crown bursts into the air and rushes back together.')
FLOATS = True
CROWN = {1: '''
....WW........
....Wso....Ws.
Ws..Wso...Wso.
Wso.Wsso.Wsso.
.ssoWsssoWsou.
.Wsssssssssou.
.sybsskskyboou
.ouuuuuuuuuuw.''', 2: '''
.....WW.........
.....Wso........
.....Wso....Ws..
.Ws..Wsso..Wso..
.Wso.Wsso..Wso.o
W.ssoWsssoWsso.u
WssssWssssWssoou
.Wsssssssssssou.
.sybsskyybkoyou.
.ouuuuuuuuuuuuw.''', 3: '''
......WW........
......Wso.......
......Wso....W..
.W....Wsso..Ws..
.Wso..Wsso..Wso.
.Wso.WsssoW.Wsoo
W.ssoWsyssWsWsso
WssosWsbysWssooU
.ssssssbssssssu.
.Wssssssssssoou.
.syksybskyboyku.
.oouuuuuuuuuuuw.'''.replace('U', 'u')}
SEEDS = {1: ((.2, .95), (.8, .95)), 2: ((.12, .74), (.5, .84), (.9, .72), (.28, 1.02), (.75, 1.04)), 3: ((.05, .55), (.42, .66), (.8, .55), (.15, .86), (.55, .93), (.97, .84), (.35, 1.1), (.8, 1.12))}
FIX = {1: .78, 2: .55, 3: .38}                        # so far from the neck the cloth holds
AHEAD = dict(down=(.25, 1), right=(1, -.1), up=(.75, -.6))
# the cape: two corners at the neck, two at the hem, by level
SHAPE = {'down': {1: ((-7, -10), (6, -10), (-3, 7), (17, 2)), 2: ((-7, -10), (6, -10), (-4, 10), (21, 5)), 3: ((-7, -10), (6, -10), (-6, 13), (25, 7))},
         'right': {1: ((-2, -11), (-3, -7), (20, -16), (17, -2)), 2: ((-2, -11), (-3, -7), (24, -20), (21, 0)), 3: ((-2, -11), (-3, -7), (25, -23), (23, 3))},
         'up': {1: ((-1, -12), (6, -6), (9, -27), (19, -9)), 2: ((-1, -12), (6, -5), (9, -34), (24, -10)), 3: ((-1, -12), (6, -5), (10, -39), (27, -10))}}
BASE = {1: 0, 2: .3, 3: .4}
def burst(t, walk, lv=1):                                   # 0 whole, 1 apart: it drifts apart slowly and rushes back together
    return 0 if walk else max(BASE[lv], keyed(t, [(0, 0), (2, 0), (12, 1), (15, 1), (22, 0)]))
# the rags its hem is torn into: (middle, half the breadth, how long, where the tear begins)
RAG = {1: ((.17, .2, 1, .72), (.5, .19, .92, .7), (.85, .19, 1.02, .74)), 2: ((.13, .16, .92, .5), (.48, .2, 1.02, .46), (.86, .17, .86, .52)), 3: ((.09, .12, .84, .34), (.36, .15, 1.02, .3), (.65, .13, .8, .36), (.92, .11, 1, .32))}
def cape(fr, t, lv):
    w = fr.act == 'walk'; a, b, c, d = SHAPE[fr.dir][lv]; B = burst(t, w, lv); ax, ay = AHEAD[fr.dir]; seeds = SEEDS[lv]; amp = (1.1 + .5 * lv) * (1 if w else .5); bb = fr.bob
    nx, ny = -ay, ax
    def at_(u, v):
        x = lerp(lerp(a[0], b[0], u), lerp(c[0], d[0], u), v); y = lerp(lerp(a[1], b[1], u), lerp(c[1], d[1], u), v) + bb * (1 - v)
        k = amp * (1 if fr.dir == 'down' else 1.5) * v ** .8 * math.sin(2 * math.pi * ((t / 6 if w else t / 24) + 1.15 * v + .15 * u)); bul = 2.2 * math.sin(math.pi * v) * (1 if fr.dir == 'down' else -.6)      # the wave runs home, from the hem to the neck
        return x + nx * k * .8, y + ny * k * .8 + (bul if fr.dir != 'down' else 0)
    def who(u, v):
        if v < FIX[lv] + .06 * math.sin(u * 9): return -1, 9
        q = sorted((math.hypot((u - p) * 1.1, v - z), i) for i, (p, z) in enumerate(seeds)); return q[0][1], (q[1][0] - q[0][0]) if len(q) > 1 else 9
    if fr.dir == 'right': c, d = (c[0] - (lv == 3), c[1] + 3), (d[0] - 1 - (lv == 3), d[1] + 2)
    TG = RAG[lv]
    def left_(u, v):                                  # how far inside the rags the cloth is here: under 0 it is torn away
        if v < .02: return 1
        return max(min(1 - (v / l) ** 6, (h * (1 - max(0, (v - z) / (l - z)) ** 1.6) if v < l else -1) - abs(u - c_ - .05 * math.sin(7 * v + i * 2))) if v > z else 1 for i, (c_, h, l, z) in enumerate(TG))
    def P(u, v):
        if left_(u, v) < 0: return None
        x, y = at_(u, v); i, _ = who(u, v)
        if i >= 0 and B:
            p, z = seeds[i]; far = (3 + 1.2 * lv) * (.7 if fr.dir == 'right' else 1) * (z - FIX[lv] + .35); x += B * far * (ax + (p - .5) * abs(ay) * 1.3 + .3 * math.sin(i * 2.4)); y += B * far * (ay + (p - .5) * abs(ax) * 1.3 + .3 * math.cos(i * 2.4))
        return x, y
    FO = ((0, 'r'), (.07, 'w'), (.2, 'k'), (.27, 'r'), (.33, 'w'), (.5, 'k'), (.57, 'w'), (.72, 'w'), (.86, 'k'))
    def tone(u, v, x, y):
        i, e = who(u, v); edge = left_(u, v)
        if v > .3 and edge < .045:                    # a red rim, gold only where the rag ends
            l = min(RAG[lv], key=lambda q: abs(u - q[0]))[2]; return ('s' if u < .5 else 'o') if v > l - .09 else 'r' if u < .6 else 'w'
        if lv > 1 and (i >= 0 and (e < .05 or v < FIX[lv] + .03 + .06 * math.sin(u * 9))): return 'u' if B > .1 or int(v * 9 + u * 5) % 3 else 'w'
        if B > .1 and i < 0 and v > FIX[lv] - .05 + .06 * math.sin(u * 9): return 'u'
        c = [q for s, q in FO if u >= s][-1]
        return 'w' if c == 'r' and v > .8 else c
    n = 44 + 14 * lv; return patch(P, tone, n, n)
def boot(fr, t, lv):                                  # his prints lie ahead and are gone when he has stepped
    o = {}
    if fr.act != 'walk':
        for x, y in ({'down': ((-9, 5), (-7, 11)), 'right': ((9, 0), (16, 3)), 'up': ((-14, -20), (-10, -28))}[fr.dir]): o |= rows(x, y, 'nn. nnn .nn' if fr.dir != 'right' else 'nn.n nnnn')
        return o
    for k in range(9):
        r = 3 * k - t % 3; n = (t + r) // 3 % 2
        if 0 < r < 7:
            x, y = ((-5, 1)[n], -1) if fr.dir != 'right' else (0, (-1, 2)[n])
            o |= onto(fr, t, -r, rows(x, y, 'nn. nnn .nn' if fr.dir != 'right' else 'nn.n nnnn'))
    return o
CHIP = ('sr rw', '.s. srw .w.', 'orw .w.', 'ro .r')
BIG = ('.sr orw rw.', '.ss. orrw .rw.', 'ssr. .rrw ..w.', '.s. orw .rw')
def chips(fr, t, lv):                                 # scraps of his own cape come flying from where he goes, faster and faster, into the hem
    if fr.act != 'walk': return {}
    o = {}; a, b, c, d = SHAPE[fr.dir][lv]; ax, ay = AHEAD[fr.dir]
    for i in range(1 + lv):
        k = (t + i * 24 / (1 + lv) * 1.5) % 12
        if k > 8: continue
        u = (.2, .75, .45, .95)[i]; p = k / 8; far = (7 + 3 * lv) * (1 - p * p); s = (u - .5) * 14 * (1 - p)
        x = lerp(c[0], d[0], u) + ax * far - ay * s * .8; y = lerp(c[1], d[1], u) + ay * far + ax * s * .8
        o |= rows(round(x), round(y), (CHIP if lv < 3 or i % 2 else BIG)[int(k) // 2 % 4])
    return o
CUTS = ((-3.5, -20), (2.5, -23), (6, -18), (-6, -19), (0, -26))
def part(x, y, cx, b): return min(range(5), key=lambda j: (x - cx - CUTS[j][0]) ** 2 * 1.2 + (y - b - CUTS[j][1]) ** 2 * .6)
def shards(px, fr, t, cx, lv):                            # the crown in five splinters
    B = burst(t, fr.act == 'walk', lv) * (.55 if lv == 2 else 1) if lv > 1 else 0
    if lv > 1: px = {(x, y): ('W' if t == 22 and fr.act != 'walk' else 'y' if t == 23 and fr.act != 'walk' else 'u') if c in 'so' and (x + 1, y) in px and part(x, y, cx, fr.bob) != part(x + 1, y, cx, fr.bob) else c for (x, y), c in px.items()}
    if not B: return rim(px)
    P = {}
    for (x, y), c in px.items():
        i = part(x, y, cx, fr.bob); P.setdefault(i, {})[x, y] = c
    o = []
    for i, q in P.items():
        a, b = CUTS[i]; k = 5 * B * (1 + .15 * i); dx, dy = (a - .3) / 6, (b + 17.5) / 6; o.append(move(q, round(dx * k), round(dy * k * .8 - 5 * B)))
    return stack(*o)
def uncut(px):                                        # a mark that would be sliced by the page's edge goes as a whole
    todo = set(px); o = {}
    while todo:
        st = [todo.pop()]; got = set(st)
        while st:
            x, y = st.pop()
            for p in [(x + a, y + b) for a in (-2, -1, 0, 1, 2) for b in (-2, -1, 0, 1, 2)]:
                if p in todo: todo.remove(p); st.append(p); got.add(p)
        if all(-33 < x < 32 and -45 < y < 20 for x, y in got): o.update({p: px[p] for p in got})
    return o
def dress(fr, level, t):
    lv, d, b, w = level, fr.dir, fr.bob, fr.act == 'walk'
    if d == 'left': q = dress(at(fr.act, 'right', t), lv, t); return Look(mirror(q.body), glow=mirror(q.glow), ground=mirror(q.ground))
    hd = {p: {'o': 'u', 's': 'o', 'u': 'w'}.get(c, c) if fr.part[p] == 'face' and lv > 9 else c for p, c in headpx(fr).items()}
    cp = cape(fr, t, lv); lg = legs(fr, 'n', 'k', 'n', 'k'); x0 = -7 - (lv > 1) - (d == 'right')
    if d == 'right':
        coat = patch(quad((-4, -10 + b), (1, -10 + b), (-4, -2), (2, -2)), lambda u, v, x, y: 'so'[u > .5] if y == -5 + b else pick('bnnk', u), 20, 24)
        body = stack(lg, coat, arm(fr, 1, 'b', 'n', 'oo', y=-9 + b, n=5), cp, hd)
    elif d == 'down':
        coat = cut(patch(quad((-6, -10 + b), (5, -10 + b), (-6, -3), (5, -3)), fold('bnnkknnkk'), 24, 20), lambda x, y: 1) | {(x, -5 + b): 's' if x < 0 else 'o' for x in range(-6, 6)}; body = stack(lg, coat, arm(fr, -1, 'b', 'n', 'oo', y=-9 + b), cp, hd)
    else:
        coat = patch(quad((-6, -10 + b), (5, -10 + b), (-7, -2), (6, -2)), lambda u, v, x, y: 'so'[u > .5] if y == -5 + b else pick('bnnknnknkk', u), 28, 20)
        body = stack(cp, lg, coat, arm(fr, -1, 'b', 'n', 'oo', y=-9 + b), arm(fr, 1, 'n', 'k', 'ou', y=-9 + b), hd)
    cr = {p: c for p, c in crown(CROWN[lv], fr, t, x0=x0, k=.08, wide=99).items() if c != 'k'}
    cs = shards(cr, fr, t, -1 if d == 'right' else 0, lv)
    body |= cs
    return done(body, fr, glow=uncut(chips(fr, t, lv)), ground=uncut(boot(fr, t, lv)))
