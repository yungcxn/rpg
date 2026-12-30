# set_DK_23b.py: the king they beheaded: 1 the cut round his neck is sewn, 2 the head has tipped over on a flap, 3 he carries it by the hair and tries to put it back
from parts5_DK_26b import *
NAME = 'the king they beheaded'
LINE = 'They cut off his head with the crown nailed to it. He still carries both.'
LEVELS = ('His neck is cut through and sewn up with coarse black thread. The seam leaks at every step.',
          'The seam is torn, the head has tipped over and he holds it with one hand. It slips, blood gushes, he shoves it back.',
          'He carries his head by the hair, its eyes follow you and its lips move. He lifts it onto the stump, it looks at you, it does not hold.')
CROWN = {1: '''
..W.....W.....s.
..Ws....Ws...so.
..Wso..Wsso..so.
..Wso.kWssokssu.
..Wssssssssooou.
ynuyuuuyuuuyuuny
y.sssssssssooo.y''', 2: '''
........W.......
..W.....Ws....s.
..Ws....Ws...so.
yyWso..Wsso.sso.
.nWso..Wsso.sou.
..nssokssskossu.
..Wssssssssooou.
ynuyuuyuuuyuwwny
y.sssssssssooo.y''', 3: '''
........W.......
..W.....Ws....s.
..Ws....Ws...syy
yyWso..Wsso..no.
.nWso..Wsso.nso.
..nso.kWssoksou.
..Wsnosssskossu.
..Wssssssssooou.
ynuyuuyuuuyuwwny
y.ssossssosooo.y
..wuuuuuuuuuww..'''}
NAILS = {1: ((-5, 3), (3, 4)), 2: ((-5, 4), (2, 3), (4, 3)), 3: ((-5, 4), (-2, 2), (4, 4))}
def topped(d, lv, lip=0):           # the head with the crown nailed on it, as one thing: px, eye px
    f = still('idle', d); h = head5(f, '23'); e = eyes(f, 'W', 'k')
    if d == 'down':
        h |= {(x, -11): 'p' for x in (-1, 0)}
        for x in (-1, 0): h |= {(x, -11): 'k'} if lip else {}
        if lv == 3: e |= {(x, y - 1): 'W' for (x, y), c in list(e.items()) if c == 'W'}
        if lip == 2: h |= {(-1, -10): 'k', (0, -10): 'k', (-2, -10): 'n', (1, -10): 'n'}
    if d != 'up': h |= {p: 'b' for p, c in h.items() if c == 'n' and f.part.get(p) == 'face' and p[1] > -15}
    for x, n in NAILS[lv]:
        for j in range(n):
            if h.get((x, -17 + j), 'k') not in 'W' and (x, -17 + j) in h: h[x, -17 + j] = 'r'
    h.update(rim(bend(rows(-8, -18 - len(CROWN[lv].split()), CROWN[lv]), 0, 1, 4)) if d != 'right' else rim(rows(-9, -18 - len(CROWN[lv].split()), CROWN[lv])))
    ks = {1: (-5, -1, 3), 2: (-5, -2, 2), 3: (-5, -2, 2)}[lv]
    for x, n in zip(ks, (6, 4, 5) if d != 'up' else (4, 3, 4)): h.update({(x - (d == 'right'), -18 + j - (lv == 3)): 'r' for j in range(n) if (x - (d == 'right'), -18 + j - (lv == 3)) not in e})
    return h, e
def placed(d, lv, deg, tx, ty, **k):                  # the same turned and set down somewhere, inked anew, the eyes laid in again so they stay clear
    h, e = topped(d, lv, **k); h.update(e); ks = list(e)
    if not deg: return {(x + tx, y + ty): c for (x, y), c in h.items()}
    h = {p: c for p, c in h.items() if c != 'k' or p in e or all((p[0] + a, p[1] + b) in h for a, b in N4)}; o, at_ = turnhead(h, deg, (0, -13), ks); o = close(o)
    for p, q in zip(ks, at_):
        if e[p] == 'W':
            j = min((i for i in range(len(ks)) if e[ks[i]] == 'k'), key=lambda i: abs(ks[i][0] - p[0]), default=None); o[q] = 'W'
            if j is not None: o[at_[j]] = 'k'
    return {(x + tx, y + ty): c for (x, y), c in o.items()}
def spot(deg, tx, ty, x, y): q = turnhead({}, deg, (0, -13), ((x, y),))[1][0]; return q[0] + tx, q[1] + ty     # where a point of the upright head has gone
def soak(m, hd, deep, mid=-1):                        # the shirt drinks it from the throat down
    o = {}
    for (x, y), c in m.items():
        if (x, y) in hd: continue
        lim = -10 + deep - abs(x - mid) * .55 + (hashed(x, 's') - .5) * 3
        o[x, y] = ('r' if c == 'W' else 'r' if c == 'y' and hashed(x, y) > .35 else 'w') if c in 'Wy' and y < lim else ('w' if c in 'Wy' and y < lim + 1 and hashed(x, 'q') > .4 else c)
    return o
def soaked(m, d, b):                                  # level 1: blood from the collar down to the belt in long runs, white only at the edges
    mid = {'down': -1, 'right': 2, 'up': 0}[d]; o = {}
    for (x, y), c in m.items():
        if c in 'Wyr' and -11 + b < y < 0 and abs(x - mid) <= (4 - (y > -6) if d == 'down' else 1 + (y < -6)) and d != 'up':
            if y < (-2, -4, -1, -3, -1, -2, -5)[(x - mid) % 7] + b: o[x, y] = 'w' if (x - mid) % 3 == 2 and y > -8 else 'r'
    return o
def cape(fr, t, lv, b):                               # red, wet and dark towards the hem
    d, walk = fr.dir, fr.act == 'walk'; W_ = (lambda p=0.: wave(t, 4, -p)) if walk else (lambda p=0.: 0.); pat = 'wrwwkwrrwwkwwrwwkw'
    def tone(u, v, x, y):
        e = 1 - .14 * abs(math.sin(math.pi * (2 + lv) * u + 1))
        return '' if v > e else 'r' if v > e - .1 else pick(pat, u)
    if d == 'right':
        L = ((-9, 0), (-13, 1), (-19, 2))[lv - 1]; lift = 2.5 if walk else 0
        top = curve((0, -10 + b), (-5, -9), (L[0] * .75, -4 - lift), (L[0], L[1] - 3 - lift * .4)); low = curve((-1, -4), (L[0] * .4, L[1] - 3), (L[0] * .8, L[1] - .6), (L[0] + 1, L[1] + 1))
        return patch(lambda u, v: (lerp(top(u)[0], low(u)[0], v), lerp(top(u)[1], low(u)[1], v) + 1.1 * W_(.5 * u) * u), lambda u, v, x, y: 'r' if u > .92 or v > .92 else pick('wrrwwkwwrwwk', v), 46, 36)
    w, y1 = ((8, -1), (10, 0), (12, 2))[lv - 1] if d == 'down' else ((8, 1), (10, 4), (12, 8))[lv - 1]
    return patch(lambda u, v: (lerp(-6, 5, u) + (2 * u - 1) * (w - 6) * v ** .7 + W_(.3 * v) * v, lerp(-10 + b * (1 - v), y1 - (0 if d == 'down' else 2.4 * abs(2 * u - 1) ** 2), v)), tone)
def arm_to(a, m, b):                                  # shoulder, elbow, fist: a thin white sleeve with blood on it, a corpse blue fist
    o = {}
    for (x0, y0), (x1, y1) in ((a, m), (m, b)):
        n = max(abs(x1 - x0), abs(y1 - y0), 1); tall = abs(y1 - y0) >= abs(x1 - x0)
        for i in range(n + 1):
            x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n); o[x, y] = 'W'; o[(x + 1, y) if tall else (x, y + 1)] = 'y'
    o[m] = 'r'; o[m[0], m[1] + 1] = 'w'; o = {p: c for p, c in o.items() if abs(p[0] - b[0]) + abs(p[1] - b[1]) > 1}
    return stack(o, {(b[0] + x, b[1] + y): c for (x, y), c in rows(-1, -1, 'bb. bbn .nn').items()})
STUMP = ('''
.bb..yW...
.brr.WW..b
.brkkyWkrn
..brkykrrn
..brrrrrn.
..brbbrnn.''', '''
.bb..yW...
.brr.WW.rb
.rrrrWyrrn
..brryrrrr
..rrrrrrn.
..brrbrnn.''')
def pose(t, walk, d, lv):                             # lv 3: the head's turn and place, does the hand hold its hair (0) or its jaw (1)
    H = {'down': (-20, -16, 9), 'up': (20, 16, 9), 'right': (18, 15, 9)}[d]; s = 1 if H[0] > 0 else -1
    if walk: a = (2, 4, 2, -2, -4, -2)[t % 6] * s; return H[0] + a, H[1] + (1, 1, 0, -1, -1, 0)[t % 6] * (d == 'right'), H[2] + (0, 0, -1, 0, 0, -1)[t % 6], 0
    k = seq(t, (0, 0), (8, .12), (9, .3), (10, .5), (11, .72), (12, .9), (13, 1), (17, 1.0), (18, .55), (19, 0))
    a = H[0] * (1 - k); x = H[1] * (1 - k) ** .8; y = H[2] * (1 - k) - 5 * math.sin(math.pi * min(1, k)) * (t < 17) - 3 * k
    if t == 17: a, x, y = -s * -14, s * 3, -2
    if t == 19: y += 2; a += s * 12
    if t in (20, 21): a -= s * 6
    return round(a), round(x), round(y), k
def dress(fr, level, t):
    lv, d, walk, b = level, fr.dir, fr.act == 'walk', fr.bob
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), lv, t))
    hd = head5(fr, '23'); m = soak(man5(fr, '23'), hd, (0, 5, 5)[lv - 1], {'down': -1, 'right': 2, 'up': 0}[d]); glow, ground = {}, {}; st = t % 3 if walk else 0
    if lv > 1: m = {p: c for p, c in m.items() if fr.part.get(p) != 'cloth' or p[1] < -8} if d == 'right' else m
    if d == 'up': body = stack(rim(m), cape(fr, t, lv, b))
    else: body = stack(cape(fr, t, lv, b), {}); body.update(rim(m))
    cx = {'down': -1, 'up': 0, 'right': 0}[d]
    if lv == 1:
        off = 1 if walk else seq(t, (0, 1), (10, 2), (11, 3), (14, 2), (15, 0), (18, 1)); h = placed(d, 1, 0, off, -3 + b); ln = 9 if d != 'right' else 7; x0 = {'down': -5, 'up': -5, 'right': -4}[d]
        body.update(soaked(body, d, b)); nk = {(x0 + i, -14 + b + j): c for j, r in enumerate(('rrrrrrrrr', 'rrWrrrrrr', '.brrbrrn.', '.rrrrrrr.')) for i, c in enumerate(r[:ln]) if c != '.'}
        body.update(rim(nk)); body.update(h); body.update(nk)
        for i in range(0, ln, 3): body.update({(x0 + 1 + i + (j == 0) * (off > 1), -14 + b + j): 'k' for j in range(5)}); body[x0 + 2 + i, -14 + b] = 'k'
        if not walk and 11 <= t < 17:                 # it runs out of the open side of the cut
            for i in range(min(12, (t - 10) * 4)):
                if t > 14 and i < (t - 14) * 4: continue
                x, y = x0 - 1 - round(3 * math.sin(min(1, i / 7) * 1.5)), -13 + i; glow |= {(x, y): 'W' if i == 3 else 'r', (x + 1, y): 'r' if i < 8 else 'w'}
            if t > 12: ground |= {(x0 - 7 + x, 1 + y): c for (x, y), c in rows(0, 0, '.rrrr.. rrWrrrw .wrrww.').items()}
        if not walk and 13 <= t < 18:                 # the heel of his hand shoves it back
            s_ = x0 + ln; hx = s_ + off + 1; body.update(arm_to((s_ - 1, -8), (s_ + 4, -7), (hx, -14)))
        a, g_ = drips(t, ((x0 + 5, -3, 3, 0 if walk else 3),), 12 if walk else N); glow |= a; ground |= g_
    elif lv == 2:
        s = -1 if d == 'up' else 1
        ang = (24, 24, 20, 17, 17, 20)[t % 6] if walk else seq(t, (0, 22), (6, 24), (9, 34), (10, 62), (11, 80), (14, 66), (15, 14), (16, 6), (18, 11), (20, 17), (22, 22))
        tx, ty = s * round((4 if d == 'down' else 2) + ang * .09), round(-3 + ang * .09) + b; over_ = d == 'up' and not walk and 10 <= t < 15
        h = placed('up' if d == 'up' else 'down', 2, s * ang, tx, ty)
        if over_: h = placed('down', 2, 180, (0, -1, 0, 0, 1)[t - 10], (0, 4, 5, 4, 1)[t - 10])           # seen from behind it falls right back: it hangs upside down and looks at you
        flesh = rows(-6 + cx, -15 + b, ' '.join(STUMP[t % 8 < 3].split())); flesh = flesh if s > 0 else {(2 * cx - 1 - x, y): c for (x, y), c in flesh.items()}
        gush = 0 if walk else seq(t, (0, 0), (10, 2), (11, 3), (14, 2), (15, 0))
        body.update(rim(flesh)); hand = spot(s * ang, tx, ty, s * 5, -11); sh = (s * 5 + cx, -8 + b)
        n0 = spot(s * ang, tx, ty, 0, -10); body.update(rim(ribbon(curve((cx + s, -11 + b), n0), lambda q: 4.4, lambda q, v: 'w' if hashed(round(q * 6), round(v * 3)) > .62 else 'r', 20)))
        body.update(arm_to(sh, (sh[0] + s * 5, max(sh[1] + 2, hand[1] + 4)), hand) if not over_ else {}); body.update(h)
        if not over_: body.update(rim({(hand[0] + x * s, hand[1] + y): c for (x, y), c in rows(-1, -1, '.bb bbn .bn').items()}))
        body.update({(cx - s * 5, -14 + b): 'k', (cx - s * 6, -13 + b): 'k', (cx - s * 4, -12 + b): 'k', (cx - s * 7, -14 + b): 'k'})
        body.update(runs(((cx - s * 3, -9 + b, 5 + st), (cx, -9 + b, 7 - st))))
        if gush:                                      # it shoots out of the neck in one long arc and comes down beside him
            q = t - 10; x0, y0 = cx - s, -16 + b
            for k, (vx, hi) in enumerate(((9, 9), (5, 12), (12, 5))):
                for i in range(13):
                    u = i / 12
                    if not (q * .3 - .55 < u <= q * .34 + .25): continue
                    x, y = round(x0 - s * vx * u), round(y0 - hi * 4 * u * (1 - u) + 18 * u * u); glow[x, y] = 'w' if u > .8 else 'r'; glow[x, y + 1] = 'W' if i == 5 and not k else 'r'
        if 12 <= t < 23 and not walk: ground |= {(x - s * 12, y + 3): c for (x, y), c in rows(-3, 0, '..rrrr. rrrWrrw .wrrrw. ..ww...' if t < 20 else '..rrr.. .wrrrw. ..ww...').items()}
        a, g_ = drips(t, ((cx - s * 7, -7, 3, 11), (cx, 0, 3, 2))); glow |= a; ground |= g_
        ground |= smear(fr, t, ((-2, 1, 1, 26, 3, .55), (2, 2, 1, 22, 4, .5))) if walk else {}
    else:
        ang, tx, ty, k = pose(t, walk, d, lv)
        lip = (0, 1, 2, 1, 0, 0, 1, 2)[t % 8] if walk or t < 8 or t > 19 else 0
        f = 'down'; h = placed(f, 3, ang, tx, ty + b, lip=lip)
        body.update(rim(move(rows(-5 if d != 'down' else -6, -10 - len(STUMP[0].split()) + 1 - (t % 8 < 3), STUMP[t % 8 < 3]), 0, b)))
        body.update(runs(((cx - 3, -9 + b, 6 + st), (cx + 1, -9 + b, 8 - st), (cx + 3, -9 + b, 4 + (t // 4) % 2)))) if d != 'up' else body.update(runs(((-3, -9 + b, 9), (0, -9 + b, 6), (3, -9 + b, 12))))
        s = -1 if d == 'down' else 1; g1 = spot(ang, tx, ty + b, 5 * -s, -15); g2 = spot(ang, tx, ty + b, 6 * s, -11); fist = g2 if k > .6 else g1
        sh = ({'down': -6, 'up': 6, 'right': 1}[d], -8 + b); body.update(h); body.update(arm_to(sh, (sh[0] + s * 4, sh[1] + 4) if k > .6 else ((sh[0] + fist[0]) // 2, max(sh[1], fist[1]) + 1), fist))
        nx, ny = spot(ang, tx, ty + b, 0, -9)
        if k < .3: body.update(rim(rows(nx - 3, ny - 1, 'rrrrr. .rrWrr .w.r..'))); 
        a, g_ = drips(t, ((nx, ny + 1, max(ny + 4, 5), 3), (nx + 2, ny + 1, max(ny + 4, 6), 15), (cx + 1, 0, 3, 9))) if k < .3 else ({}, {}); glow |= a; ground |= g_
        ground |= pool(tx * .7 - 1, 5, 9, 3, 2) if not walk else smear(fr, t, ((nx, 2, -2, 26, 3, .8), (0, 1, 2, 20, 4, .6)) if d != 'right' else ((4, 2, -16, 30, 3, .75), (1, 1, 2, 28, 4, .6)))
    return finish(body, glow, ground)
