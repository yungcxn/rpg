# set_L14.py: the bead robe: a wide flat crown, and from its rim hang strings of beads, white above, then rose, red, purple; at level 3 they fall to the ground over a purple cape and a gold coat
from parts3_L10 import *
NAME = 'the bead robe'
LINE = 'He is dressed in his crown: it hangs down to his feet.'
LEVELS = ('a wide flat crown with short strings of beads at his ears and at the nape, over a red coat and a purple cape',
          'the strings reach his shoulders and lie on a broad collar of beads; they swing late and clatter',
          'the strings fall to the ground, long ones and short ones, over a purple cape with a gold hem; he pushes them apart with his hands, and in the walk they fly open')
GOLD = '|'
#        a string by the height it has reached: letter pairs (lit, shaded), a gold bead between the colours
BLOCK = {'W': 'Wy', 'e': 'ei', 'r': 'rw', 'p': 'pn', '|': 'so', 'i': 'ip'}
BAND = {1: 'WWW|rrr|', 2: 'WW|WWW|eee|rrr', 3: 'WW|WWW|eeee|rrrr|ppppppp'}
def strand(x, y, n, way, colours, off=0, lit=-9):     # one string, 2 px wide: way(v, l) its lean at depth v (px sideways a px down), colours from off on, lit: how far down a light has run
    o = {}; fx, fy = float(x), float(y); last = None
    for l in range(n):
        a = way(l / max(1, n - 1), l); h = math.hypot(a, 1); c = BLOCK[colours[min(len(colours) - 1, l + off)]]; p = round(fx), round(fy)
        if last and p[1] - last[1] > 1: o[last[0], last[1] + 1] = c[0]; o[last[0] + 1, last[1] + 1] = c[1]
        if lit - 2 < l <= lit: c = ('W' if l > lit - 1 else 'e') + c[1]
        o[p] = c[0]; o[p[0] + 1, p[1]] = c[1]; last = p; fx += a / h; fy += 1 / h
    return o
def beads(x, y, n, way, colours, off=0, lit=-9):      # a string of beads: one of 2 px, then only its thread, so that every bead stands alone
    o = {}; fx, fy = float(x), float(y); last = None
    for l in range(n):
        a = way(l / max(1, n - 1), l); h = math.hypot(a, 1); c = BLOCK[colours[min(len(colours) - 1, l + off)]]; p = round(fx), round(fy); m = l % 3
        if last and p[1] - last[1] > 1: o.setdefault((last[0], last[1] + 1), c[1])
        if lit - 2 < l <= lit: c = 'W' + c[1]
        if m < 2: o[p] = c[0]; o[p[0] + 1, p[1]] = c[1]
        else: o[p[0] + 1, p[1]] = c[1]
        last = p; fx += a / h; fy += 1 / h
    return o
#       the crown: a wide flat rim seen a little from above, its points stand on the front edge, dark velvet inside, the back edge as a thin line of gold
CR = {1: '''
.......WW.......
..W...sWso...o..
.sss..ssoo..ooo.
sssswwsssowwooou
ssssssssooooooou
.uoooooooouuuuw.''', 2: '''
.........WW.........
..W......so......s..
.sss.W..sWso..s.ooo.
sssswssrsrrowoowooou
ssWsssssWssooooosoou
.srssrssrrsoowoowoo.
..uoooooooouuuuuuw..''', 3: '''
..........WW..........
...W.....WsWo.....s...
..sWs.W..srro..s.oso..
sssWwsWssrrowsosooooou
ssWssssWsssWsooosoosou
srrssrrssrrssowoorworw
.ssssssssssssooooooou.
..uuoooooooooouuuuuw..'''}
BRD = {1: 16, 2: 20, 3: 22}
def crown14(fr, lv):
    w = BRD[lv]; x0 = -(w // 2) - (1 if fr.dir in ('right', 'left') else 0); g = CR[lv].split(); return move(rows(x0, -15 - len(g), CR[lv]), 0, fr.bob), x0, w
def late(fr, t, g, amp=.32, idle=.0, turns=4):         # the lean of string group g now: behind the step; standing still but for the clatter after the hands let go
    if fr.act == 'walk': return amp * wave(t, turns, .3 + .07 * g)
    a = 13 + g * 1.4; return idle * (keys(t, (a - .5, 0), (a + 1, 1), (a + 2.6, -.55), (a + 4, .22), (a + 5.5, 0)))
def hands_open(t): return keys(t, (3.5, 0), (7, 1), (11.5, 1), (12.6, -.12), (14, 0))
def fringe(fr, lv, t, x0, w):                         # from the side one short string hangs from the front of the crown, clear of his face
    if fr.dir in ('up', 'down'): return {}
    o = {}
    for i in range(1):
        e = late(fr, t, i, .25, .4) - .3 * (fr.act == 'walk'); o |= strand(x0 + w - 2 - (lv == 3), -16, 3 + (lv > 2), lambda v, l, e=e: e, {1: 'Wrr', 2: 'Wer', 3: 'WWer'}[lv])
    return o
COAT = {1: '''
..rrsorr..
.rrrsorrr.
rkrrsorrkw
rkrrsorrkw
skrrsorwko
okrrsorwku
.rrrsorrw.
.ssssoooo.''', 3: '''
..ppsopn..
.pppsoppn.
pnppsoppnk
pnppsoppnk
osssWsooou
pnppsoppnn
.pppsoppn.
.ssssoooo.'''}
FLANK = {1: '''
.rrrso.
rrrrso.
rwrrso.
rwrrso.
ssssoo.
rrrrso.
rwrrso.
rwrrso.''', 3: '''
.pppso.
ppppso.
pnppso.
pnppso.
sssWso.
ppppso.
pnppso.
ssssoo.'''}
COLLAR = '.kkkkkkkkkkkk. pppppppnnnnnnn ssWsssWoosoooo'
def cape(fr, lv, t):
    br = fr.bob; d = fr.dir; go = fr.act == 'walk'; y1 = {1: -1, 2: 1, 3: 1}[lv]; w1 = {1: 9, 2: 10, 3: 12}[lv]; c0 = 7 if lv == 3 else 5; s = lambda q: swing(fr, t, 1.5 if d in ('down', 'up') else .7, .5, .1) * q
    if d in ('down', 'up'):
        up_ = d == 'up'
        def tone(u, q, x, y):
            if not up_: return 'p' if .15 < u < .85 else 'n' if u > .9 else 'p'
            f = abs(u - .5) * 2; return 'i' if .06 < u < .16 + .05 * q or abs(u - .4 - .06 * q) < .05 * (q > .2) else 'n' if abs(u - .27) < .05 * (q > .3) or abs(u - .62 - .08 * q) < .06 * (q > .2) or u > .9 else 'p'
        px = sheet((-11 if up_ else -10) + br, y1, lambda q: -c0 - (w1 - c0) * q ** 1.2 + s(q), lambda q: c0 - 1 + (w1 - c0) * q ** 1.2 + s(q), tone, lambda u: round(abs(2 * u - 1) ** 2 * 2.4))
    else:
        L = {1: 6, 2: 8.5, 3: 9.5}[lv] + (1.5 if go else 0); lift = 1. if go else 0
        p = curve((-2.5, -10.5 + br), (-3.5, -7.5 + br), (-2.5 - L * .5, -4.5 - lift * .3), (-L, y1 - 1 - lift + s(1))); px = ribbon(p, lambda q: 3.5 + (2.5 + lv) * q, lambda q, v: 'n' if v < .22 or .46 < v < .6 and q > .2 else 'i' if .8 < v < .92 and q > .3 else 'p', 80)
        low = {}
        return {q: c for q, c in px.items()} | {q: 'r' for q in px if (q[0], q[1] + 1) not in px and q[0] < -3} | {q: 'e' for q in px if (q[0], q[1] + 2) not in px and (q[0], q[1] + 1) in px and q[0] < -3 and lv == 2}
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    for x, y in low.items():
        px[x, y] = 'r' if x < 4 else 'w'
        if lv == 2 and x % 3: px[x, y - 1] = 'W' if x % 3 == 1 else 'y'
        if lv == 3: px[x, y] = 's' if x < 4 else 'o'; px[x, y - 1] = 'r' if x < 4 else 'w'
    return px
def tails(fr, lv, t, x0, w):                          # the strings that hang from the crown: beside his face from the front, down his back from behind, at the nape from the side
    S = beads if lv == 3 else strand; d = fr.dir; b = fr.bob; go = fr.act == 'walk'; o = []; col = BAND[lv]; top = -16 + b; n = {1: 8, 2: 12, 3: 19}[lv]; k0 = {1: 0, 2: 1, 3: 3}[lv]; run = lambda i: ((t - i * 5) % N) * 1.6 if lv == 3 and i % 2 == 0 else -9
    if d == 'down':
        for i, x in enumerate({1: (-8, 6), 2: (-10, -7, 5, 8), 3: (-11, 9)}[lv]):
            m = x + .5; g = 0 if m < 0 else 2; e = late(fr, t, g * .7, [0, .22, .16, .1][lv], .4 if lv < 3 else .16, 2); k = (.2 if abs(m) > 9 else .06) * (lv == 3) * (1 if m > 0 else -1)
            o.append(S(x, top - (lv > 1 and i in (0, 3)), n - (go and lv == 3) - 1 * (lv > 1 and i in (0, 3)) , lambda v, l, e=e, k=k: (k if l > 6 else 0) + e * min(1, v * 1.6), col, k0, run(i)))
    elif d == 'up':
        xs = {1: range(-7, 7, 3), 2: range(-10, 9, 3), 3: (-8, -5, -1, 3, 6)}[lv]
        n, k0 = {1: (6, 0), 2: (9, 3), 3: (19, 3)}[lv]
        for i, x in enumerate(xs):
            m = x + .5; e = late(fr, t, i, [0, .2, .16, .1][lv], .34 if lv < 3 else .2, 2); u = round((m / 10) ** 2 * 1.6)
            o.append(S(x, top, n + 2 - u - (go and lv == 3) - (9 if lv == 3 and i % 2 else 3 if lv == 3 else 0), lambda v, l, e=e, k=.03 * m * (lv == 3): k * (l > 5) + e * min(1, v * 1.6), col, k0, run(i)))
    else:
        for i in range({1: 2, 2: 3, 3: 4}[lv]):
            e = late(fr, t, 3 - i, [0, .14, .08, .08][lv], .36, 2) - ((.3 + .05 * i) if go else 0); x = x0 + 1 + 3 * i
            o.append(S(x, top - (i == 0), n - (go and lv == 3) - (8 if lv == 3 and i % 2 else 0), lambda v, l, e=e, j=i: ((-.05 * (3 - j) if lv == 3 and not go else 0) + e * min(1, v * 2)), col, k0, run(i)))
    return o
def robe(fr, lv, t):                                  # level 3: from the collar to the ground
    S = beads; d = fr.dir; b = fr.bob; go = fr.act == 'walk'; o = []; col = BAND[3]; f = 0 if go else hands_open(t)
    if d == 'down':
        for i, x in ((1, -3), (2, 1), (0, -6), (3, 4)):
            s = -1 if x < 0 else 1; inner = i in (1, 2)
            if inner and go: continue                 # in the walk his knees throw the two middle strings aside: the gold coat is open
            e = late(fr, t, i * .7, .1, .35, 2)
            k = (1.7 if inner else .7) * s if go else s * f * (.62 if inner else .4)
            o.append(S(x, -7 + b, 10 - go, lambda v, l, e=e, k=k: .05 * x / 4 + e * v + k * (1 if v < .5 else .1 if not go else .3), col, 9))
    elif d in ('right', 'left'):
        for i, x in enumerate((-4, -1, 2)):
            e = late(fr, t, i, .1, .3, 2) - (.5 if go else 0) - (f * .5 * (1 - i) if not go else 0); e = e + (f * .7 if i == 2 and not go else 0)
            o.append(S(x, -8 + b, 11 - go, lambda v, l, e=e: e * (.5 + .5 * v), col, 9))
    return o, f
PEARL = ('ss so', '.s so o.', 'so ou', 's. .o'); LYING = ('eW ri', 'eW ri', 'er .w', 'r')
def loose(fr, lv, t):                                 # one bead comes off when they clatter: it drops, hops, lies, is gone
    if lv == 1: return {}
    births = ((3, 1), (15, -1)) if fr.act == 'walk' and lv == 3 else ((3, 1),) if fr.act == 'walk' else ((15, 1),) if lv == 2 else ((13.5, -1), (16.5, 1)); o = {}
    for a, s in births:
        k = (t - a) % N; x = s * {2: 9, 3: 12}[lv] - (s < 0)
        if fr.dir in ('right', 'left'): x = -12 - 3 * lv + (4 if s > 0 else 0)
        if k < 11:
            hop = -abs(math.sin(pi * (k - 3) / 4)) * 4 * (3 <= k < 7) - abs(math.sin(pi * (k - 7) / 2)) * 1.5 * (7 <= k < 9); y = -6 + .9 * k * k if k < 3 else 3 + hop; dx, dy = drift(fr, max(0, k - 2))
            o |= rows(round(x + s * min(k, 9) * .5 + dx), round(y + dy), ('eW rw', 'We wr')[int(k) % 2 if k < 9 else 0] if k < 10 else 'er')
    return o
def dress(fr, level, t):
    lv, d = level, fr.dir; f = side(fr, t); up = lambda p: move(p, 0, fr.bob); pr = d in ('right', 'left')
    brd, x0, w = crown14(f, lv); hang = tails(f, lv, t, x0, w); bt = boots(f, 'ssu', 'rrw', 'ppn', 'pnn'); rb, open_ = robe(f, lv, t) if lv == 3 else ([], 0); tl = {}; rl = {}
    for q in hang: tl = {**tl, **rim(q)} if not tl else {**tl, **{p: c for p, c in rim(q).items() if c != 'k' or p not in tl}}
    for q in rb: rl = {**rl, **{p: c for p, c in rim(q).items() if c != 'k' or p not in rl}}
    if d == 'down':
        body = stack(cape(f, lv, t), bt, up(rows(-5, -10, COAT[1 if lv < 3 else 3])))
        if lv == 3:
            body |= rl
            if open_ > .3: r = round(4 * open_); body |= rim(rows(-4 - r // 2 - 1, -6, 'So oo'.replace('S', 's'))) | rim(rows(2 + r // 2, -6, 'oo ou'))
        if lv > 1: body |= rim(up(rows(-7, -10, COLLAR)))
        body.update(headpx(fr)); body |= tl
        if lv == 2: body.update({(x, y): 'k' for x in range(-9, 9) for y in range(-16 + fr.bob, -7) if (x, y) not in body})     # it is dark behind the strings
    elif d == 'up':
        body = stack(bt, cape(f, lv, t), *([up(rows(-7, -10, '.sssWssssooooo. ssssssssoooooou'))] if lv == 3 else [])); body.update(headpx(fr)); body |= tl
    else:
        body = stack(cape(f, lv, t), bt, up(rows(-4, -10, FLANK[1 if lv < 3 else 3])))
        if lv < 3: body = stack(body, up(sleeve(f, 'r', 'w', 's')))
        body |= rl
        if lv > 1: body |= rim(up(rows(-4, -10, '.ppppnn. sssssoo.')))
        body.update(headpx(f)); body = {**body, **tl} if lv < 3 else {**body, **tl}
    if d == 'down': body.update({p: c for p, c in fr.px.items() if p in headpx(fr) and (fr.part[p] == 'face' or c in 'oesW' and p[1] <= fr.head[3])})
    if d == 'down' and lv == 3: body.update(headpx(fr))
    fg = up(fringe(f, lv, t, x0, w)); body.update(rim(fg) if pr else fg); body.update(rim(brd))
    if pr and d == 'left': body = mirror(body); body.update({p: c for p, c in headpx(fr).items() if p[1] > -14 + fr.bob})
    if lv > 1: body.update({p: c for p, c in glint({p: c for p, c in body.items() if p[1] < -15 + fr.bob}, t, 'so', 20, 24, 40, -12).items() if c == 'W'})
    lb = loose(f, lv, t); return Look(close(body), glow=inside(mirror(lb) if d == 'left' else lb))
