# set_L14.py: the bead robe: a flat board of a crown, and from its edge hang strings of beads, white above, then rose, red, purple; at level 3 they are all he wears over a gold coat
from parts3_L10 import *
NAME = 'the bead robe'
LINE = 'He is dressed in his crown: it hangs down to his feet.'
LEVELS = ('a flat crown with a short fringe of beads at the brow and at the nape, over a long purple cape',
          'the strings reach his shoulders and lie on a broad collar of beads; they swing late and clatter',
          'the strings fall to the ground all round him and are his robe; he pushes them apart with his hands, and in the walk they fly open')
GOLD = '|'
#        a string by the height it has reached: letter pairs (lit, shaded), a gold bead between the colours
BLOCK = {'W': 'Wy', 'e': 'ei', 'r': 'rw', 'p': 'pn', '|': 'so', 'i': 'ip'}
BAND = {1: 'WW|WW|rr', 2: 'WW|WWW|eee|rrr', 3: 'WW|WWW|eeee|rrrr|ppppppp'}
def strand(x, y, n, way, colours, off=0):             # one string, 2 px wide: way(v, l) its lean at depth v (px sideways a px down), colours from off on
    o = {}; fx, fy = float(x), float(y); last = None
    for l in range(n):
        a = way(l / max(1, n - 1), l); h = math.hypot(a, 1); c = BLOCK[colours[min(len(colours) - 1, l + off)]]; p = round(fx), round(fy)
        if last and p[1] - last[1] > 1: o[last[0], last[1] + 1] = c[0]; o[last[0] + 1, last[1] + 1] = c[1]
        o[p] = c[0]; o[p[0] + 1, p[1]] = c[1]; last = p; fx += a / h; fy += 1 / h
    return o
TOP = {1: '..W.. ..s.. .sso.', 2: '..W.. .sWo. .rro. sssoo', 3: '...W... ..sso.. ..rro.. .ssrwo. sssooou'}   # the point in the middle of the board, two smaller at its corners
def board(x0, w, y1, d, lv):                          # a flat slab, seen a little from above: dark lacquer in a gold frame, thick at the front; y1 the lowest row
    o = {}
    for j in range(d + 1):
        a, b = x0 + round(j * .5), x0 + w - 1 - round(j * .5); y = y1 - 1 - j
        for x in range(a, b + 1):
            u = (x - a) / (b - a); edge = x in (a, b) or j == d
            o[x, y] = ('W' if x < a + 2 else 's' if u < .7 else 'o') if j == 0 else ('s' if u < .5 else 'o') if edge else ('r' if u < .55 else 'w')
    for x in range(x0, x0 + w): o[x, y1] = 'o' if (x - x0) / w < .55 else 'u'
    m = x0 + w // 2; g = TOP[lv].split(); y = y1 - 1 - d; o |= rows(m - len(g[0]) // 2 - (w % 2 == 0), y - len(g) + 1, TOP[lv])
    if 1:
        n = {1: 2, 2: 2, 3: 3}[lv]; e = round(d * .5); o |= rows(x0 + e, y - n + 1, {1: 's. ss', 2: 'W. ss', 3: 'W. ss sss'}[lv]); o |= rows(x0 + w - {1: 2, 2: 2, 3: 3}[lv] - e, y - n + 1, {1: '.o oo', 2: '.s oo', 3: '..s .oo ooo'}[lv])
    if lv > 1:
        for x in (m - 8, m + 5) if lv == 3 else (m - 6, m + 4): o |= rows(x + (x < m), y - 1, 's. so' if x < m else '.o oo')
    return o
BRD = {1: (16, 2, 18), 2: (19, 2, 22), 3: (22, 3, 26)}    # wide from the front, deep, long from the side
CR = {1: '''
wwwwwwwwwwkk
sssrssooroou
uuuuuuuuuuww''', 2: '''
wwwwwwwwwwkk
ssWsrrwooWou
uuuuuuuuuuww''', 3: '''
wrwwrwwrwwrk
ssWrWrrWrWou
uuuuuuuuuuww'''}
def crown14(fr, lv):
    w, d, long = BRD[lv]; pr = fr.dir in ('right', 'left'); w = long if pr else w; x0 = -(w // 2) - (w % 2 == 0) * 0 - (1 if pr else 0)
    return topped(fr, CR[lv], .1, 1, 4, -16), move(board(x0, w, -21, d, lv), 0, fr.bob), x0, w
def late(fr, t, g, amp=.32, idle=.0, turns=4):         # the lean of string group g now: behind the step; standing still but for the clatter after the hands let go
    if fr.act == 'walk': return amp * wave(t, turns, .3 + .07 * g)
    a = 13 + g * 1.4; return idle * (keys(t, (a - .5, 0), (a + 1, 1), (a + 2.6, -.55), (a + 4, .22), (a + 5.5, 0)))
def hands_open(t): return keys(t, (3.5, 0), (7, 1), (11.5, 1), (12.6, -.12), (14, 0))
def fringe(fr, lv, t, x0, w):                         # short strings at the brow, over the hair: they never come near his eyes. from the side they hang from the front of the board
    if fr.dir == 'up': return {}
    if fr.dir == 'down': return {k: c for i, x in enumerate((-5, -2, 1, 4)) for k, c in rows(x + (-1 if x < 0 else 0) * (lv > 1), -15, 'Wy' if i in (0, 3) or lv > 1 else 'Wy rw').items()}
    o = {}
    for i in range(1 + (lv > 1)):
        e = late(fr, t, i, .25, .4) - .3 * (fr.act == 'walk'); o |= strand(x0 + w - 3 - 3 * i, -19, 3 + (lv > 2), lambda v, l, e=e: e, {1: 'Wrr', 2: 'Wer', 3: 'WWer'}[lv])
    return o
COAT = {1: '''
..rrsorr..
.rrrsorrw.
rkrrsorrkw
rkrrsorwkw
okrssoowku
.krrsorwk.
.rrrsorww.
.ssssoooo.''', 3: '''
..ssssoo..
.sssssooo.
ssusssoouo
ssusssooou
osWWssWWou
sussssooou
.usssooou.
.usssooou.'''}
FLANK = {1: '''
.rrrso.
rrrrso.
rwrrso.
rwrrso.
ssssoo.
rrrrso.
rwrrso.
rwrrso.''', 3: '''
.sssoo.
ssssoo.
susoou.
susoou.
WWsWWo.
ssssou.
sssoou.
ssssou.'''}
COLLAR = '.rrrrrwww. ssssssoooo'
def cape(fr, lv, t):                                  # levels 1 and 2
    br = fr.bob; d = fr.dir; go = fr.act == 'walk'; y1 = {1: -1, 2: 1}[lv]; w1 = {1: 9, 2: 10}[lv]; s = lambda q: swing(fr, t, 1.5, .5, .1) * q
    if d in ('down', 'up'):
        up_ = d == 'up'
        def tone(u, q, x, y):
            if not up_: return 'p' if .15 < u < .85 else 'n' if u > .9 else 'p'
            f = abs(u - .5) * 2; return 'i' if .06 < u < .16 + .05 * q or abs(u - .4 - .06 * q) < .05 * (q > .2) else 'n' if abs(u - .27) < .05 * (q > .3) or abs(u - .62 - .08 * q) < .06 * (q > .2) or u > .9 else 'p'
        px = sheet((-11 if up_ else -10) + br, y1, lambda q: -5 - (w1 - 5) * q ** 1.2 + s(q), lambda q: 4 + (w1 - 5) * q ** 1.2 + s(q), tone, lambda u: round(abs(2 * u - 1) ** 2 * 2.4))
    else:
        L = {1: 6, 2: 9}[lv] + (4 if go else 0); lift = 2.4 if go else 0
        p = curve((-2.5, -10.5 + br), (-3.5, -7.5 + br), (-2.5 - L * .5, -4.5 - lift * .3), (-L, y1 - 1 - lift + s(1))); px = ribbon(p, lambda q: 3.5 + (2.5 + lv) * q, lambda q, v: 'n' if v < .1 or .4 < v < .54 and q > .2 else 'i' if v > .8 and q > .3 else 'p', 80)
        low = {}
        return {q: c for q, c in px.items()} | {q: 'r' for q in px if (q[0], q[1] + 1) not in px and q[0] < -3} | {q: 'e' for q in px if (q[0], q[1] + 2) not in px and (q[0], q[1] + 1) in px and q[0] < -3 and lv == 2}
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    for x, y in low.items():
        px[x, y] = 'r' if x < 4 else 'w'
        if lv == 2 and x % 3: px[x, y - 1] = 'W' if x % 3 == 1 else 'y'
    return px
def tails(fr, lv, t, x0, w):                          # the strings that hang from the board: at the sides of his face from the front, down his back from behind, at the nape from the side
    d = fr.dir; b = fr.bob; go = fr.act == 'walk'; o = []; n = {1: 7, 2: 13, 3: 22}[lv]; col = BAND[lv]; top = -19 + b
    if d in ('down', 'up'):
        xs = {1: (x0, x0 + w - 2), 2: (x0, x0 + 3, x0 + w - 5, x0 + w - 2), 3: (x0, x0 + 3, x0 + w - 5, x0 + w - 2)}[lv]
        if d == 'up': xs = {1: (-7, -4, -1, 2, 5), 2: (-10, -7, -4, -1, 2, 5, 8), 3: (-10, -7, -4, -1, 2, 5, 8)}[lv]; n = {1: 5, 2: 9, 3: 18}[lv]; top = -15 + b; col = col[-n:] if lv < 3 else col[3:]
        for i, x in enumerate(xs):
            m = x + .5; g = i * 1. if d == 'up' else (0 if m < 0 else 2); open_ = (.16 if lv == 3 else 0) * m / 9
            ev = late(fr, t, g * .7, [0, .3, .2, .13][lv], .42, 2)
            o.append(strand(x, top, n + (1 if abs(m) < 5 and d == 'up' and lv > 1 else 0) - (go and lv == 3), lambda v, l, e=ev, k=open_: (k if l > 6 else 0) + e * min(1, v * 1.6), col))
    else:
        xs = {1: (x0, x0 + 3), 2: (x0, x0 + 3, x0 + 6), 3: (x0, x0 + 3, x0 + 6)}[lv]
        for i, x in enumerate(xs):
            ev = late(fr, t, 2 - i, [0, .2, .16, .1][lv], .4, 2) - ((.42 + .1 * i) if go else 0)
            o.append(strand(x, top, n - (2 - i) * (lv > 1), lambda v, l, e=ev, j=i: ((-.07 * (3 - i) if lv == 3 and not go else 0) + e * min(1, v * 2) + (.08 * math.sin(2 * pi * (v * 1.1 - 2 * t / N)) if go else 0)), col))
    return o
def robe(fr, lv, t):                                  # level 3: from the collar to the ground
    d = fr.dir; b = fr.bob; go = fr.act == 'walk'; o = []; col = BAND[3]; f = 0 if go else hands_open(t)
    if d == 'down':
        for i, x in ((1, -3), (2, 1), (0, -6), (3, 4)):
            s = -1 if x < 0 else 1; inner = i in (1, 2)
            if inner and go: continue                 # in the walk his knees throw the two middle strings aside: the gold coat is open
            e = late(fr, t, i * .7, .1, .35, 2)
            k = (1.7 if inner else .7) * s if go else s * f * (.62 if inner else .4)
            o.append(strand(x, -7 + b, 10 - go, lambda v, l, e=e, k=k: .05 * x / 4 + e * v + k * (1 if v < .5 else .1 if not go else .3), col, 9))
    elif d in ('right', 'left'):
        for i, x in enumerate((-4, -1, 2)):
            e = late(fr, t, i, .1, .3, 2) - (.5 if go else 0) - (f * .5 * (1 - i) if not go else 0); e = e + (f * .7 if i == 2 and not go else 0)
            o.append(strand(x, -8 + b, 11 - go, lambda v, l, e=e: e * (.5 + .5 * v), col, 9))
    return o, f
PEARL = ('ss so', '.s so o.', 'so ou', 's. .o'); LYING = ('eW ri', 'eW ri', 'er .w', 'r')
def loose(fr, lv, t):                                 # one bead comes off when they clatter: it drops, hops, lies, is gone
    if lv == 1: return {}
    births = ((3, 1), (15, -1)) if fr.act == 'walk' and lv == 3 else ((3, 1),) if fr.act == 'walk' else ((15, 1),) if lv == 2 else ((13.5, -1), (16.5, 1)); o = {}
    for a, s in births:
        k = (t - a) % N; x = s * {2: 9, 3: 12}[lv] - (s < 0)
        if fr.dir in ('right', 'left'): x = -12 - 3 * lv + (4 if s > 0 else 0)
        if k < 12:
            hop = -abs(math.sin(pi * (k - 3) / 4)) * 4 * (3 <= k < 7) - abs(math.sin(pi * (k - 7) / 2)) * 1.5 * (7 <= k < 9); y = -6 + .9 * k * k if k < 3 else 3 + hop; dx, dy = drift(fr, max(0, k - 2))
            o |= rows(round(x + s * min(k, 9) * .5 + dx), round(y + dy), ('eW rw', 'We wr')[int(k) % 2 if k < 9 else 0] if k < 11 else 'r')
    return o
def dress(fr, level, t):
    lv, d = level, fr.dir; f = side(fr, t); up = lambda p: move(p, 0, fr.bob); pr = d in ('right', 'left')
    band, brd, x0, w = crown14(f, lv); hang = tails(f, lv, t, x0, w); bt = boots(f, 'ssu', 'rrw', 'ppn', 'pnn'); rb, open_ = robe(f, lv, t) if lv == 3 else ([], 0); tl = {}; rl = {}
    for q in hang: tl = {**tl, **rim(q)} if not tl else {**tl, **{p: c for p, c in rim(q).items() if c != 'k' or p not in tl}}
    for q in rb: rl = {**rl, **{p: c for p, c in rim(q).items() if c != 'k' or p not in rl}}
    if d == 'down':
        body = stack(*([cape(f, lv, t)] if lv < 3 else []), bt, up(rows(-5, -10, COAT[1 if lv < 3 else 3])))
        if lv == 3:
            body |= rl
            if open_ > .3: r = round(4 * open_); body |= rim(rows(-4 - r // 2 - 1, -6, 'So oo'.replace('S', 's'))) | rim(rows(2 + r // 2, -6, 'oo ou'))
        if lv > 1: body |= rim(up(rows(-5, -10, COLLAR)))
        body.update(headpx(fr)); body |= tl
    elif d == 'up':
        body = stack(bt, *([cape(f, lv, t)] if lv < 3 else [up(rows(-5, -10, COAT[1 if lv < 3 else 3]))]))
        body.update(headpx(fr)); 
        if lv == 3:
            for i, x in enumerate((-13, 11)): body |= {p: c for p, c in rim(strand(x, -8 + fr.bob, 11, lambda v, l, s=(-1, 1)[i]: .16 * s + late(f, t, i * 5, .3, .4) * v, BAND[3], 9)).items()}
        if lv == 2: body |= rim(up(rows(-8, -10, '.rrrrrrrrwwwww. ssssssssoooooooo')))
        body |= tl
    else:
        body = stack(*([cape(f, lv, t)] if lv < 3 else []), bt, up(rows(-4, -10, FLANK[1 if lv < 3 else 3])))
        if lv < 3: body = stack(body, up(sleeve(f, 'r', 'w', 's')))
        body |= rl
        if lv > 1: body |= rim(up(rows(-4, -10, '.rrrrww. sssssoo.')))
        body.update(headpx(f)); body = {**body, **tl} if lv < 3 else {**body, **tl}
    fg = up(fringe(f, lv, t, x0, w)); body = {**rim(band), **{p: c for p, c in body.items() if p not in band or tl.get(p, 'k') != 'k' and d != 'up'}}
    if d == 'up': body.update(rim(band))
    if pr: body.update(rim(fg))
    else: body.update(fg)
    body.update(rim(brd))
    if pr and d == 'left': body = mirror(body); body.update({p: c for p, c in headpx(fr).items() if p[1] > -14 + fr.bob})
    if lv > 1: body.update({p: c for p, c in glint({p: c for p, c in body.items() if p[1] < -16}, t, 's', 20, 24, 40, -12).items() if c == 'W'})
    lb = loose(f, lv, t); return Look(close(body), glow=inside(mirror(lb) if d == 'left' else lb))
