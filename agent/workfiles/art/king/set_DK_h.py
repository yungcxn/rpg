# set_DK_h.py: the king of shadow, pure: black smoke and cold flame, only the crown and the eyes are solid
from parts_g import *
NAME = 'the king of shadow'; LINE = 'Nothing of him is left but the crown and the eyes: the rest is black smoke and cold flame that keeps trying to be a king.'
LEVELS = ('a man of smoke: from the knees down he comes apart, wisps rise from his back', 'no legs any more, a torn cape of smoke that rises instead of falling, cold flame on the shoulders', 'a pillar of shadow: long smoke hands, the crown burns cold, pieces of him stay behind and go out')
FLOATS = True
S1 = """......kk......
.....kWyk.....
.k...kWyk...k.
kWk.kkWykk.kyk
kWyk.kWyk.kWyk
kWyykWyybkyybk
kWWyyyyyybbbbk
kWkybkyybkybkk
kkyyybbbbbbnkk
..kkkkkkkkkk.."""
S2 = """.......k........
......kWk.......
......kWk.......
kk....kWyk....kk
kWk..kWWyk...kyk
kWyk.kWyyk..kybk
.kWykkWyybkkyybk
.kWWykWyybkyybk.
.kWWyyWyyybybbk.
kWWWyyyyyybbbbbk
kWknkykbkbknkbnk
kkyyyybbbbbbnnkk
..kkbbbbnnnnkk..
....kkkkkkkk...."""
S3 = """.......k........
......kWk.......
k.....kWk......k
kk....kWyk....kk
kWk..kWWyk...kyk
kWk..kWWyk...kyk
kWyk.kWyybk.kybk
.kWykkWyybk.kybk
.kWykWWyybbkyybk
.kWWyWWyybbyybk.
kkWWyyWyyybybbkk
kWWWWyyyyyybbbbk
kWkpkykpkbkpkbnk
kkyyyybbbbbbnnkk
..kkbbbbnnnnkk..
....kkkkkkkk...."""
def smoke(keys, t, amp, torn, dx=lambda y: 0, seed=0., turns=2):   # a mass of smoke: its edges are waves that climb; torn(x) is how its lower end hangs in rags
    sp = {}; out = {}
    for y, (l, r) in span(keys, dx).items():
        A = amp(y); w = lambda q: math.sin(2 * math.pi * (y / 7. + turns * t / N + q)) + .55 * math.sin(2 * math.pi * (y / 4.1 + (turns + 1) * t / N + q * 2.3))
        sp[y] = (round(l + A * w(seed)), round(r + A * w(seed + .37)))
    last = max(sp)
    for y, (l, r) in sp.items():
        for x in range(l, r + 1):
            if y > last - 8 and y > last - torn(x, t): continue
            u = (x - l + .5) / (r - l + 1); f = math.sin(2 * math.pi * (u * 1.9 + y / 24. + t / N + seed)) + .35 * math.sin(2 * math.pi * (u + y / 13. + turns * t / N))
            out[x, y] = 'b' if f > 1.12 and u < .5 else 'n' if f > .72 and u < .85 else 'p' if f < -1.08 and u > .3 else 'k'
    return out
def rags(x, t): return max(0, 2.6 * math.sin(x * 1.25 + 1) + 1.8 * math.sin(x * .55 + 2 * math.pi * t / N * 2) + 1.)
def wisp(x0, y0, h, w, t, ph, lean=0., cols='knnb', turns=2):       # a lick of smoke: thick where it leaves him, it climbs, bends over and thins to a hook
    out = {}; n = round(h * 1.5)
    for j in range(n):
        k = j / n; x = x0 + lean * h * math.sin(k * math.pi * .62) + 1.8 * k * math.sin(2 * math.pi * (turns * t / N - k * .7 + ph)); y = y0 - h * math.sin(k * math.pi * .55); ww = max(1, w * (1 - k) ** .7)
        for q in range(round(ww)): out[round(x - ww / 2 + q), round(y)] = cols[min(len(cols) - 1, int(k * len(cols)))] if q == 0 else 'k'
    return out
def plume(x0, y0, h, w, t, ph, lean=0., lit=1):      # black smoke that stands up off him like fire: broad low down, torn off to a point, a cold edge on its left
    out = {}; h = h * (1 + .13 * wave(t, 2, ph))
    for j in range(round(h)):
        k = j / h; x = x0 + lean * k * h + 1.9 * k * math.sin(2 * math.pi * (2 * t / N - k * .95 + ph)); ww = max(1, w * (.75 + .5 * math.sin(math.pi * min(1, k * 1.5))) * (1 - k) ** .75); n = max(1, round(ww)); l = round(x - (n - 1) / 2)
        for q in range(n): out[l + q, round(y0 - j)] = ('b' if .3 < k < .85 and lit else 'n') if q == 0 else 'n' if q == 1 and n > 4 and k < .5 else 'k'
    return out
def cold(x0, y0, h, w, t, ph, lean=0.):               # a cold flame: white root, sky, blue
    out = {}; h = h * (1 + .2 * wave(t, 3, ph))
    for j in range(round(h)):
        k = j / h; x = x0 + lean * k * h + 1.3 * k * math.sin(2 * math.pi * (3 * t / N - k * .8 + ph)); ww = w * (.7 + .6 * math.sin(math.pi * min(1, k * 1.6))) * (1 - k) ** .6
        n = max(1, round(ww))
        for q in range(n): m = abs(q - (n - 1) / 2) / max(1, n / 2); out[round(x - (n - 1) / 2 + q), round(y0 - j)] = 'W' if m < .4 and k < .35 else 'y' if m < .7 and k < .75 else 'b'
    return out
PIECE = ('.kk. knkk kkpk .kk.', '.nk. kkpk .kk.', 'k.k .nk k..', '.p. k.n', 'n')
BIG = ('..kk.. .knnk. knkkkk kkkpkk .kkkk.', '.kk... knnk.k .kkkkk ..kpk.', '.n..k. .kk.kk ..kpk.', 'k..n .kk. ..p.', 'n.. ..k')
def dress(fr, level, t, head):
    b, d, br = fr.bob, fr.dir, breath(fr, t); s = shift(t, fr.act, d, 1.4); walk = fr.act == 'walk'; sw = SW[fr.i] if walk else 0; side = d == 'right'
    behind, body, front, glow = {}, {}, {}, {}; back = -1 if side and walk else 0; f = level - 1
    fl = 0 if level == 1 else round(1.3 * wave(t, 1)) - 1; b = b if level == 1 else 0; top = -11 + b + fl     # from 2 on he hangs in the air and takes no steps
    trail = lambda y: (-(max(0, y - top) / 10) ** 1.3 * (3 + f) * (1 if walk else .5) if side else s(max(0, y - top) / 10))
    amp = lambda y: min(1.3 + .2 * f, .15 + max(0, y - top) * .13)
    K = {1: [(top, -4, 3), (top + 2, -7, 6), (-5, -6, 5), (2, -3, 2)], 2: [(top, -4, 3), (top + 2, -8, 7), (-6, -7, 6), (4, -2, 1)], 3: [(top - 1, -5, 4), (top + 1, -10, 9), (-6, -7, 6), (-1, -5, 4), (3, -9, 8)]}[level] if not side else \
        {1: [(top, -4, 3), (top + 2, -5, 4), (-5, -5, 3), (2, -3, 1)], 2: [(top, -4, 3), (top + 2, -6, 4), (-6, -6, 3), (4, -2, 0)], 3: [(top - 1, -5, 3), (top + 1, -7, 5), (-5, -6, 4), (-1, -5, 3), (3, -8, 5)]}[level]
    main = smoke(K, t, amp, rags, trail, .1 * level); body = rim(whole(main, 9))
    P = {1: ((-7, top + 4, 8, 4, 0., -.45), (7, top + 5, 6, 4, .4, .5), (-5, -2, 6, 3, .6, -.8), (5, -1, 5, 3, .2, .8)),
         2: ((-8, top + 4, 14, 5, 0., -.45), (8, top + 4, 11, 5, .4, .5), (-7, -4, 9, 5, .65, -1.), (7, -3, 8, 4, .2, 1.), (-3, 2, 5, 3, .3, -1.2), (3, 2, 4, 3, .8, 1.3)),
         3: ((-9, top + 4, 18, 6, 0., -.35), (9, top + 4, 15, 6, .4, .4), (-9, -2, 9, 5, .65, -.9), (9, -2, 8, 5, .2, .9))}[level]
    if side: P = tuple((-3 - .2 * abs(x), y + 1, h * (.95 if j == 0 else 1.05), w, ph, -(.62, 0, 1.15, 0, 1.5)[j] - .3 * walk) for j, (x, y, h, w, ph, ln) in enumerate(P) if j % 2 == 0)
    for x, y, h, w, ph, ln in P[::-1]: behind.update(rim(plume(x, y, h, w, t, ph, ln, x < 0)))
    if level == 1 and not side:                       # arms of smoke that end in nothing
        for m, q in ((-1, sw), (1, -sw)): front.update(rim(under(limb(-7 if m < 0 else 5, top + 2, -8 if m < 0 else 6, top + 7 + q, 'n' if m < 0 else 'k', 'k', '', 2), ())))
    elif level == 1: front.update(rim(limb(-1, top + 3, sw - 1, top + 8, 'n', 'k')))
    if level == 3:                                    # long hands
        def hand(x0, y0, x1, y1, m):
            out = {}; n = 14
            for j in range(n + 1): k = j / n; x = x0 + (x1 - x0) * k + m * 2 * math.sin(k * math.pi); y = y0 + (y1 - y0) * k; w = 4 if k < .5 else 3; out.update({(round(x) + q - 1, round(y)): 'b' if q == 0 and k > .3 else 'n' if q < 2 else 'k' for q in range(w)})
            claw = rows(-3, 0, ".nnkk.. bnkkkk. bn.kk.k b..n..k b..b..n ...b..b"); return {**out, **move(claw if m < 0 else mirror(claw), round(x1), round(y1))}
        g = wave(t, 1)
        if not side: front.update(rim(hand(-9, top + 2, -13 + .7 * g, -8 + g, -1))); front.update(rim(hand(8, top + 2, 12 - .7 * g, -7 - g, 1)))
        else: front.update(rim(hand(2, top + 3, 8 + .7 * g, -9 + g, 0)))
    hd = smoke([(-19 + b + fl, -6, 5), (-14 + b + fl, -6, 5), (-11 + b + fl, -5, 4)] if not side else [(-19 + b + fl, -6, 5), (-14 + b + fl, -5, 5), (-11 + b + fl, -4, 4)], t, lambda y: .25, lambda x, t: 0, lambda y: 0, .6); front.update(rim(hd))
    g, x, y = {1: (S1, -7, -25), 2: (S2, -8, -29), 3: (S3, -8, -31)}[level]; front.update(grid(g, x, y + b + fl))
    X = -8 + (t % N) / N * 32; front.update({(x, y): 'W' for (x, y), c in front.items() if c in 'yb' and y < -16 + b + fl and abs(x + (y + 20) * .4 - X) < .9})
    if t != 13:
        E = {'down': ((-5, -15, 'y'), (-4, -14, 'W'), (-3, -14, 'W'), (-3, -13, 'b'), (4, -15, 'y'), (3, -14, 'W'), (2, -14, 'W'), (2, -13, 'b')), 'right': ((5, -15, 'y'), (4, -14, 'W'), (3, -14, 'W'), (3, -13, 'b')), 'up': ()}[d]; front.update({(x, y + b + fl): c for x, y, c in E})
        if level == 3 and E: glow.update(wisp(-5 if not side else 2, -15 + b + fl, 5, 1, t, .3, -.6 if not side else -1., 'yb', 3))       # the left eye burns
    if level > 1:                                     # cold flame on the shoulders, at 3 on the crown
        sh = ((-8 - f % 2, .0), (7, .5)) if not side else ((-4, .0),)
        for x, ph in sh: glow.update(rim(cold(x, top + 2, 6 if level == 2 else 9, 3 if level == 2 else 4, t, ph, -.25 if x < 0 else .25)))
    if level == 3:                                    # the crown burns: one sheet of cold flame behind its points
        q = {}
        for x, h, ph in ((-4, 9, .2), (0, 13, .6), (4, 10, .9)): q.update({p: {'W': 'y', 'y': 'b', 'b': 'n'}[c] for p, c in cold(x, -23 + fl, h, 6, t, ph, back * .35).items()})
        glow.update({p: c for p, c in rim(q).items() if p not in front})
    vx, vy = SPEED[d] if walk else (0, 0); m = math.hypot(vx, vy); ground = {}
    n = ((8, 12, 12) if walk else (2, 3, 4))[f]; PC = PIECE if level == 1 else BIG
    for j in range(n):                                # pieces of him: they stay where they came off, shrink and go out
        a = (t + j * 24 // n) % 24; k = a * m / 34 if walk else a / 24; r = random.Random(j * 7 + level)
        if k >= 1: continue
        x0 = r.uniform(-6, 6); x, y = (x0 - vx * a, r.uniform(-1, 3) - vy * a) if walk else ((9 + 2 * j) * (-1) ** j * (1 + .3 * k), 1 - 11 * k)
        ground.update(cell(PC[int(k * len(PC))], x - 2, y - 2 - (3 * k if walk else 0)))
        if level == 3 and walk and k < .75: ground.update(cell(('.b. bWy bWb', 'b.y .yb', '.y b.')[int(k * 4)], x - 1, y - 4 - 3 * k))
    ok = lambda q: {p: c for p, c in q.items() if -39 < p[0] < 38 and -49 < p[1] < 20}
    return Look(ok(body), ok({**plug(behind, body, front), **behind}), ok(front), ok(glow), ok(ground))
dress = turned(dress)
