# set_L11.py: his own coat of arms: a mantle comes out from under his crown, red with a gold inside; standing it hangs down both sides in tongues with rolled tips, walking it streams
from parts4_L11 import *
NAME = 'his own coat of arms'
LINE = 'When he stops, the cloth under his crown falls and rolls up round him, and he is a coat of arms.'
LEVELS = ('a red cloth falls from under his crown to his elbows, its tip rolls up and shows the gold inside',
          'it falls to his knees in tongues that roll up one after the other; a gold crown on his blue coat, a shield on his back',
          'it falls to the ground in five tongues with a white seam; when he walks it streams far behind him with his crown on it')
CROWN = {1: '''
......s......
.s...sWo...s.
sso..rsw..soo
.sorrrsowwso.
sssssssssssoo
sbssrssossbou
ouuuuuuuuuuww''', 2: '''
......sW......
.s...srso...s.
sWso..so..soso
.so.rrsoww.so.
.srrrrsowwwwo.
sssssssssssoou
sbbsWrrosbboou
ouuuuuuuuuuuww''', 3: '''
.......W.......
......sso......
..s..sWsoo..s..
.sso..rsw..soo.
sWssorrsowsosoo
.sso.rrsoww.oo.
..srrrrsowwwo..
sssssssssssssou
sWbbssrrWssbbou
ouuuuuuuuuuuuww'''}
FRONT = {1: '''
.nbbbbbbbbn.
bbbbbbbbsonn
bnbbbbssobkn
bnbbssobbnkn
bnssobbbbnkn
oosobbbbnkuo
..nkbbbkn..
..nnkbknn..''', 2: '''
.WbbbbbbbbW.
WWbbbbbbbbyy
bbbsbssbsonn
snbssssoonko
bnbssssoonkn
oobuuuuuwnuo
..nkbbbnn..
..nnkbknn..''', 3: '''
.WWsssssoyy.
WWbbbbbbbbyy
sWbsbssbsoyo
snbssssoonko
bnbsWsWsonkn
oobuuuuuwnuo
..skbbbno..
..sskbkoo..'''}
SIDE = {1: '''
.nbsss..
nbbbbbn.
nbbbbnn.
nbbbbsn.
nbbbssn.
nbbbbsn.
osssssu.''', 2: '''
.WWsss..
WWbbbbn.
nbbbbsn.
nbbbssn.
nbbbbsn.
nbbbbbn.
osssssu.''', 3: '''
.WWsss..
WWWbbbs.
nbbbbsn.
nbbbssn.
nbbbbsn.
nbbbbbn.
osssssu.'''}
#        standing: the tongues of the mantle, each a way down (x, y) from under the crown, the tip last; the sweeps of the two sides are not the same
SWEEP = {'left': {1: [((-6, -14), (-8, -9), (-11, -2))],
                  2: [((-6, -13), (-8, -7), (-9, 2)), ((-6, -14), (-9, -9), (-13, -1))],
                  3: [((-6, -13), (-8, -6), (-8, 5)), ((-6, -13), (-9, -8), (-12, 4)), ((-6, -14), (-10, -9), (-16, 1))]},
         'right': {1: [((-6, -14), (-8, -11), (-8, -7))],
                   2: [((-6, -13), (-8, -8), (-8, 0)), ((-6, -14), (-9, -10), (-11, -5))],
                   3: [((-6, -13), (-8, -6), (-9, 4)), ((-6, -14), (-9, -9), (-13, -1))]}}
BACK = {1: [((-6, -13), (-8, -8), (-9, -3))], 2: [((-5, -12), (-5, -6), (-6, 2)), ((-6, -13), (-8, -8), (-11, -1))],
        3: [((-4, -12), (-5, -5), (-6, 5)), ((-5, -12), (-8, -6), (-11, 4)), ((-6, -13), (-9, -8), (-16, 1))]}      # the same from the side
def rolling(t, k):                                    # they come loose, hang, swing, and roll up one after the other: 0 rolled, 1 on the way, 2 hangs
    a = 9 + 2.4 * k; return 0 if t < 3 or t >= a + 2 else 1 if t < 4 or t >= a else 2
def mantle(fr, lv, t):
    d = fr.dir; L = []; sw = lambda k: (1.4 * event(t, 3, 5, 5, 8) - .9 * event(t, 6, 8, 8, 11)) if rolling(t, k) == 2 else 0; br = round(.5 + .5 * wave(t, 2)) * (t > 20 or t < 3)
    def one(pts, k, way, w0=6): *q, (x, y) = pts; m = sw(k) * way; return tongue([*q[:1], *[(a + m * .5, b) for a, b in q[1:]], (x + m, y - (br if k % 2 else 0))], w0, rolling(t, k), way, 'ssW'[lv - 1])
    if d in ('right', 'left'): return [one(p, i, 1) for i, p in enumerate(BACK[lv])]
    under = sheet(-13, {1: -5, 2: -1, 3: 1}[lv], lambda q: -8 - 1.5 * lv * q, lambda q: 7 + 1.5 * lv * q, lambda u, q, x, y: 'w')      # the cloth they are cut from
    l, r = SWEEP['left'][lv], SWEEP['right'][lv]; o = [under]
    for i, p in enumerate(l): o.append(one(p, 2 * i, 1 if d == 'down' else -1))
    for i, p in enumerate(r): o.append(one(p, 2 * i + 1, -1 if d == 'down' else 1))
    return o
#          walking: the whole cape on one knot at his neck, one ragged cloth: how long, how broad, tongues at its end
LONG = {1: (14, 9, 2), 2: (19, 11, 3), 3: (25, 14, 3)}
CUT = {1: ((0, .02), (.3, .16), (.42, 0), (.8, .10)), 2: ((0, .10), (.16, .0), (.34, .17), (.42, .02), (.66, .16), (.74, .05)), 3: ((0, .12), (.12, .0), (.28, .17), (.35, .03), (.52, .0), (.60, .20), (.68, .04), (.88, .14))}
def flying(fr, lv, t):                                # walking, seen from the side and from the front: the whole mantle streams out from under the crown, three long folds in it, its end cut in tongues
    side = fr.dir != 'down'; long, wide = {1: (14, 9), 2: (19, 11), 3: (24, 14)}[lv]; m = 1 if side else -1; x0 = -5 if side else -6; ph = lambda s: wave(t, 4, -.62 * s); long *= 1 if side else .82
    drop = 7 if side else 6
    A = lambda s: (m * (x0 - long * s ** .92), -14 + drop * s ** .8 + 1.1 * s * ph(s)); B = lambda s: (m * (x0 + 2 - (long - 2) * s ** 1.15 + (0 if side else 0)), -8 + (drop + wide - 12 + 3) * s ** .7 + 1.3 * s * ph(s + .12))
    def end(v):
        d = 0
        for i, (a, c) in enumerate(CUT[lv]):
            if v >= a: d = c + (.025 if lv < 3 else .012) * sin(2 * pi * 4 * t / N + 2.2 * i)
        return 1 - max(0, d)
    def tone(s, v):
        k = v + .03 * ph(s + .2) * s
        if v > .84 and s > .25: return 's' if ph(s + .1) > -.35 else 'o'                # the lower edge turns over: the gold lining
        if s > .72 and v < .16 and ph(s) < 0: return 'o'
        return 'w' if .24 < k < .36 or .58 < k < .72 or s < .08 or v > .76 and s > .2 else 'r'
    c = Cloth(A, B, tone, end); px = dict(c.px)
    if lv > 1:                                        # the white seam along the cut end
        px |= {p: 'W' if l == 'r' else l for p, l in c.px.items() if (p[0] - m, p[1]) not in c.px and abs(p[0]) > 11}
    if lv == 3:                                       # his crown sewn on, it rides the wave
        x, y = c.at(.45, .47); px |= {p: l for p, l in rows(round(x) - 2, round(y) - 2, 's.s.s sssso ooouu').items() if p in px}
    return px
def banner(fr, lv, t):                                # walking away: it hangs long down his back and streams towards us, its end cut in tongues; one after the other turns its end up and shows the gold
    long, wide, n = LONG[lv]; ph = 2 * pi * 2 * t / N; o = {}
    P = lambda s, v: ((v - .5) * (11 + (wide - 5) * min(1, 1.5 * s)) + 3.2 * s * sin(ph - 2.4 * s), -10 + (long * .55 + 10) * s + .9 * s * sin(ph + 7 * v))
    def end(v): u = (v * n) % 1; return 1 - .28 * abs(2 * u - 1) ** 1.6 - (0, .12, .03)[int(v * n)]
    for i in range(121):
        s = i / 120
        for j in range(61):
            v = min(.999, j / 60)
            if s > end(v): continue
            x, y = P(s, v); c = (round(x), round(y)); e = (x - c[0]) ** 2 + (y - c[1]) ** 2
            if c not in o or e < o[c][0]: o[c] = (e, s, v)
    def tone(s, v):
        q = v + .05 * sin(ph - 2.4 * s) * s; m = int(v * n); u = (v * n) % 1
        if s > .72 and u > .5 - .3 * sin(ph + 2.1 * m): return 's' if u < .8 else 'o'
        return 'w' if .30 < q < .36 or .62 < q < .70 or q > .93 else 'r'
    px = {c: tone(s, v) for c, (_, s, v) in o.items()}
    if lv > 1: px |= {(x, y): 'W' for (x, y), (_, s, v) in o.items() if s > .5 and (x, y + 1) not in o and px[x, y] == 'r'}      # the white seam
    return px
FIELD = {1: '''
.rrrrrrrrrww.
rrrrwrrrrwrrw
rrrwrrrrrwrrww
rrrwrrrrrwrrww
rrwrsrssrowrww
rrwrssssoorrww
rrwrssssoorwww
rwrruuuuuwrwww
ssssssssssoooou
.uuuuuuuuuuuww.''', 2: '''
.ssssssssssou.
.sbbbbbbbbbno.
.sbbbbsbbbbno.
.sbsbsssbsbno.
.sbsssssoobno.
.sbssssooobno.
.sbbsssoobnno.
..sbuuuuwbno..
...sbbbbnno...
....sobnno....
.....soou.....''', 3: '''
sssssssssssssou
sbbbbbbbbbbbbno
sbbbbbbsbbbbbno
sbsbbbsssbbbobo
sbssbssssobsobo
sbsssssssssoobo
sbbsWssWssWobno
sbbsssssssoobno
.sbbuuuuuuwbno.
..sbbbbbbbnno..
...sobbbbnno...
.....sobno.....
.......u.......'''}
SHRED = ('Wrr. .rrw ..w.', '.Wr Wrw .w.', 'Wr. .rw ..w', 'Wr .w', 'rw')
def collar(fr):                                       # walking: how it comes out from under the crown and goes over into the cloth that flies
    return sheet(-14, -8, lambda q: -8, lambda q: 7, lambda u, q, x, y: 'r' if u < .7 else 'w')
def shreds(fr, lv, t):                                 # walking, scraps of the red tear off the tongues, turn over and stay behind
    o = {}
    if fr.act != 'walk' or lv < 2: return o
    for i in range(2 if lv == 3 else 1):
        a = (t + i * 13) % 24
        if a > 8: continue
        dx, dy = drift(fr, a); x0, y0 = {'down': (11 + 3 * lv - 5 * i, 1), 'up': (-6 + 11 * i, 3 + 3 * lv), 'right': (-15 - 3 * lv, -7 + 7 * i), 'left': (11 + 3 * lv, -7 + 7 * i)}[fr.dir]
        o |= rows(round(x0 + dx * .3), round(y0 + dy * .3 - (2.4 * sin(pi * a / 9) if fr.dir != 'down' else 0)), SHRED[a // 2])
    return {p: c for p, c in o.items() if -32 < p[0] < 31 and -44 < p[1] < 19}
def dress(fr, level, t):
    d, lv = fr.dir, level; side = d in ('left', 'right'); up = lambda p: move(p, 0, fr.bob)
    bt = boots(fr, 'nnn', 'sso', 'uuw', 'uww'); cr = crown(fr, CROWN[lv], t=t); cr = glint(cr, t, at0=9) if lv > 1 else cr
    L = [up(l) for l in (([collar(fr), banner(fr, lv, t)] if d == 'up' else [flying(fr, lv, t)] if d == 'down' else [flying(fr, lv, t)]) if fr.act == 'walk' else mantle(fr, lv, t))]
    if d == 'down': ls = L + [bt, up(rows(-6, -10, FRONT[lv]))]
    elif d == 'up': f = FIELD[lv].split(); ls = [bt] + L + [up(rows(-(len(f[0]) + 1) // 2, -10, FIELD[lv]))]
    else: ls = L + [bt, up(rows(-4, -10, SIDE[lv])), up(sleeve(fr))]
    if d == 'left': ls = [mirror(q) for q in ls]
    body = stack(*ls); body.update(headpx(fr)); body.update(rim(cr)); return Look(close(body), glow=shreds(fr, lv, t), ground=lawn(13, 3, t, seed=5) if lv == 3 else lawn(8, 2, t, seed=5, n=5) if lv == 2 else {})
