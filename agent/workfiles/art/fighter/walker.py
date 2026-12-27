# walker.py: his body for the page of 12-27, round 3: drawn by hand on the player's face, 26 high, arms short and close; four sets, each with a hat
# that grows by level and a walk of its own. figure(set, level, view, move, phase) -> {(x, y): letter} round his soles, facing right for 'right'
import functools, math, os, sys
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from man import ink
def rows(text, y0, table=None): return {(x - 7, y0 + y): (table or {}).get(c, c) for y, r in enumerate(text) for x, c in enumerate(r) if c != '.'}
RED = dict(y='o', b='r', n='w')
CAP = ('......yybb......', '....yybbbbbb....', '...yybbbbbbbn...', '...ybbbbbbbbn...', '..yybbbbbbbbnn..', '..kkkkkkkkkkkk..', '.yyybbbbbbbnnnn.', '.bbbbbbnnnnnnnn.')
CLOTH = ('......yybb......', '.....ybbbbn.....', '....orrrrrrw....', '...orrrrwwwrw...', '...rrwwwrrrrw...', '..rwwrrrrrrwww..', '..rrrrrwwwwrrw..', '..wwwwwrrrrwww..')
POINT = ('.......yb.......', '......ybbn......', '.....orrrrw.....', '....orrrwwrw....', '....rrwwrrrrw...', '...rwwrrrrwwrw..', '...rrrrwwwrrww..', '..rrwwwrrrrrwww.', '..ssssssssssooo.')
ROLL1 = ('......w.ww......', '....wwuwwuww....', '...wuwwuwwuww...', '..yybnnybbnnb...', '.yybbnybbbnbbnn.', '.ybbnnbbbnnbbnn.', '..bbnnbbnnbnnn..')      # a thick ring of cloth, his hair stands out of it
ROLL2 = ('......w.ww......', '....wwuwwuww....', '..yywwuwwuwwbb..', '.yybbnnybbnnybn.', '.ybbnnybbbnbbbnn', 'yybbnnbbbnnbbbnn', '.bbnnbbbnnbbbnn.', '..nnnbbnnnbnnn..')
ROLL3 = ('......w.ww......', '....wwuwwuww....', '..oowwuwwuwwrr..', '.oorrwworrwworw.', 'oorrwworrrwrrrww', 'orrsssssssssoorw', 'orrwwrrrwwrrrwww', '.rwwrrrwwrrrwww.', '..wwwrrwwwrwww..')
CONE = ('.......ss.......', '......ssoo......', '.....ssoouu.....', '....ssooouuu....', '..sssooooouuuu..', '.ssssoooooouuuu.', 'sssoooooooouuuuu', '.wwwwwwwwwwwwww.')
HOOD = ('.......bb.......', '.....yybbb......', '....yybbbbbn....', '...yybbbbbbbn...', '..yybbbbbbbbnn..', '..ybbbnnnnbbbn..', '..ybnnwwwwnnbn..', '..ybwwwwwwwwbn..')
HATS = dict(a=((CAP, None), (CLOTH, None), (POINT, None)), b=((ROLL1, None), (ROLL2, RED), (ROLL3, None)), c=((CONE, None), (CONE, dict(s='o', o='r', u='w', w='k')), (CONE, dict(s='y', o='n', u='k', w='s'))), d=((HOOD, None), (HOOD, dict(RED, w='w')), (HOOD, dict(RED, w='w', y='s'))))
FACE = dict(right=('..wwwoowwoooo...', '...wwoouuowwo...', '....wwouuoWko...', '.....wowwwoooo..', '......wwwww.....'), down=('...wwwwowowow...', '...uwooooooou...', '...uowwoowwou...', '....uWkookWu....', '.....wuuuuw.....'),
    up=('...wuwwuwwuww...', '...wwuwwwwuww...', '...wwwwwwwwww...', '....wwwwwwww....', '......uuuu......'))
# what he wears a level, not only his hat (12-27: below the head the levels shared 0.97 of the outline and changed 0.12 of the px)
def wear(down, right, sleeve, trouser, band=None, skirt=None, cape=None, up=None): return dict(down=down, right=right, up=up, sleeve=sleeve, trouser=trouser, band=band, skirt=skirt, cape=cape)
WEAR = dict(
    a=(wear(('....ybwoowbn....', '....yoooouun....', '....booouuun....', '....bbouuunn....', '....rrrrrrww....', '....bbbnnbnn....'), ('....ybbooo......', '....ybboou......', '....ybbouuu.....', '....bbbouu......', '....rrrrrw......', '....bbbnnn......'), ('yb', 'ou', 'ou', 'ou'), ('bbn', 'nnn')),
       wear(('....ybrwwrbn....', '....ybbrrbbn....', '....ybnrwnbn....', '....bbbnwbnn....', '....rrrssrww....', '....bbbnnbnn....'), ('....ybbbrr......', '....ybbbbrw.....', '....ybbbbnn.....', '....bbbbnn......', '....rrrrsw......', '....bbbnnn......'), ('yb', 'yb', 'yb', 'bn'), ('bbn', 'nnn'), 'rw', (1, 'n', 'ybn', 0, 0)),
       wear(('...WWbsrrsbnn...', '...WybsrrsbnW...', '....ybbsrsbn....', '....bbbsrsnn....', '....rrrsssww....', '....ybnrwnnn....'), ('...WWbbbsr......', '...WybbbbsrW....', '....ybbbbsr.....', '....bbbbnsw.....', '....rrrrss......', '....ybbbnr......'), ('Wy', 'yb', 'yb', 'ss'), ('rrw', 'www'), 'rw', (4, 's', 'ybn', 1, 1))),
    b=(wear(('...oouwwuuuu....', '...ooouuouuu....', '....oouuouu.....', '....ouuouuu.....', '....bbbbbbnn....', '....bbbnnbnn....'), ('....uooooo......', '....uoooou......', '....uuoouuu.....', '....uuouuu......', '....bbbbbn......', '....bbbbnn......'), ('oo', 'ou', 'ou', 'uu'), ('bbn', 'nnn'), None, None, None, ('...oouuuuuuu....', '...ooouuuuuu....', '....oouwuuu.....', '....ouuwuuu.....', '....bbbbbbnn....', '....bbbnnbnn....')),
       wear(('...rruwwwurw....', '...orrwuwrwu....', '....orrrrwu.....', '....orrwwru.....', '....rrsssrww....', '....rrrwwrww....'), ('....urrooo......', '....uurroo......', '....urrrruu.....', '....rrwuuu......', '....rrrrsw......', '....rrrrww......'), ('oo', 'ou', 'rw', 'rw'), ('rrw', 'www'), 'rw', None, None, ('...rruuuuurw....', '...orruuurwu....', '....uurrwuu.....', '....orrwrwu.....', '....rrrrrrww....', '....rrrwwrww....')),
       wear(('...WssrrwuuuW...', '...rrrrwsuuu....', '...rrrrwsouu....', '....rrwsouu.....', '....ssssssoo....', '....rrrwwrww....'), ('...Wssrrrs......', '...rrrrrrs......', '...rrrrrwsu.....', '....rrrwsuu.....', '....sssssoo.....', '....rrrrww......'), ('rr', 'rw', 'ss', 'rw'), ('nnk', 'kkk'), 'so', (4, 's', 'rrw', 2, 1), None, ('...WssrrrrwwW...', '...rrrrrrrww....', '...rrrrrrwww....', '....rrrrrww.....', '....ssssssoo....', '....rrrwwrww....'))),
    c=(wear(('....ybwuuwbn....', '....ybbwwbbn....', '....bbbkbbnn....', '....bbbkbbnn....', '....wwwwwwkk....', '....ybbkbbnn....'), ('....ybbbbw......', '....ybbbbn......', '....ybbbbnn.....', '....bbbbnn......', '....wwwwwk......', '....ybbbnn......'), ('yb', 'yb', 'yb', 'ou'), ('uuw', 'www'), None, (1, 'n', 'ybn', 0, 0)),
       wear(('....ybrkkrbn....', '....ybbrrbbn....', '....bbbrwbnn....', '....bbbrwbnn....', '....rrrrrrww....', '....ybbrwbnn....'), ('....ybbbrr......', '....ybbbbr......', '....ybbbbnr.....', '....bbbbnr......', '....rrrrrw......', '....ybbbbnr.....'), ('yb', 'yb', 'yb', 'yb'), ('nnk', 'kkk'), 'rw', (3, 'r', 'ybn', 1, 1)),
       wear(('...ssnrrrrnk....', '....bnnrrwkk....', '....bnnrrwkk....', '....nnnnrwkk....', '....ssssssoo....', '....bnnnrwkk....'), ('...ssnnnnr......', '....bnnnnrr.....', '....bnnnnkr.....', '....nnnnkr......', '....ssssso......', '....bnnnnkr.....'), ('bn', 'bn', 'nn', 'nk'), ('rrw', 'www'), 'so', (4, 's', 'bnk', 1, 2), None, ('...ssnnnnnnkk...', '....bnnnnnkk....', '....bnnnnnkk....', '....nnnnnkkk....', '....ssssssoo....', '....bnnnnnkk....'))),
    d=(wear(('....brrrrrrw....', '....yorrwubn....', '....yboouubn....', '....bbouuunn....', '....wwwwwwkk....', '....ybbbbbnn....'), ('...brrrrw.......', '....ybrrwu......', '....ybboouu.....', '....bbbouu......', '....wwwwwk......', '....ybbbnn......'), ('ou', 'ou', 'ou', 'ou'), ('bbn', 'nnn')),
       wear(('...orrrrrrrrw...', '....yrrrrwbn....', '....ybrrwbbn....', '....bbbbbbnn....', '....rrrssrww....', '....ybbbbbnn....'), ('...orrrrrw......', '....yrrrwn......', '....ybbbbnn.....', '....bbbbnn......', '....rrrrsw......', '....ybbbnn......'), ('yb', 'bn', 'rw', 'rw'), ('bbn', 'nnn'), 'rw', (1, 'n', 'ybn', 0, 0), (2, 'w', 1)),
       wear(('...orrrrrrrrw...', '....yrrrrwbn....', '....bbssbbnn....', '....bbbbbbnn....', '....ssssssoo....', '....bbbnnbnn....'), ('...orrrrrw......', '....yrrrwn......', '....ybbbbnn.....', '....bbbbnn......', '....ssssso......', '....bbbbnn......'), ('yb', 'bn', 'ss', 'rw'), ('rrw', 'www'), 'so', (2, 's', 'rrw', 2, 0), (5, 's', 2))))
# how he walks: bob of the body a phase, sway to the side, how far a hand swings, the lean (px at the head)
GAIT = dict(a=dict(bob=(0, 1, 0, 0, 1, 0), sway=(0,) * 6, hand=3, lean=0), b=dict(bob=(1, 1, 0, 1, 1, 0), sway=(-1, -1, 0, 1, 1, 0), hand=2, lean=0), c=dict(bob=(0, 0, 0, 0, 0, 0), sway=(0,) * 6, hand=1, lean=0), d=dict(bob=(0, 1, -1, 0, 1, -1), sway=(0,) * 6, hand=4, lean=1))
WALK = ((4, 0), (1.33, 0), (-1.33, 0), (-4, 0), (-2, 2), (2, 2)); RUN = ((4, 0), (-1, 0), (-6, 1), (-6, 4), (-1, 4), (4, 2)); KNEE = {'walk': (1, 1, 0, 1, 2, 2.4), 'run': (2, 1, 0, .5, 4, 4)}
BACKS = {k: dict(o='b', u='b', s='b', r='b', w='n', k='n', W='W') for k in 'abd'} | {'c': dict(u='b', w='n', r='n')}
def spans(pts, w, tone):                             # a limb as clean rows: from point to point, w px wide, tone lit to dark
    out = {}
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, round(max(abs(y1 - y0), abs(x1 - x0) / 1.5)))
        for i in range(n + 1):
            x, y = x0 + (x1 - x0) * i / n, round(y0 + (y1 - y0) * i / n)
            for j in range(w): out[round(x - (w - 1) / 2) + j, y] = tone[j * len(tone) // w]
    return out
def shoe(x, y, dark, side): t = ('ww', 'www') if dark else ('uw', 'uuw'); x = round(x); return {(x + i - 1, y - 1 + j): c for j, r in enumerate(t) for i, c in enumerate(r)} if side else {(x + i - 1, y + j - 1): c for j, r in enumerate((t[1], t[1])) for i, c in enumerate(r)}
def tail(k0, n, back, lift, t, w=2, drop=1.0, flat=False):       # an end of his cloth: it leaves the knot, falls or stands out by the pace, a wave runs along it
    q = []; x, y = k0
    for j in range(n + 1): f = j / n; q.append((k0[0] - back * j * 1.55, k0[1] + drop * j * (1 - lift) * 1.2 + math.sin(t - j * .8) * (.35 + f) * .8))
    out = {}
    for j, ((a, b), (c, d)) in enumerate(zip(q, q[1:])):
        for i in range(4):
            x, y = a + (c - a) * i / 4, b + (d - b) * i / 4; ww = w if j < n - 1 else 1
            for m in range(ww): out[(round(x) + m, round(y)) if flat else (round(x), round(y) + m)] = 'r' if m < ww - 1 or flat and m == 0 else 'w'
    return out
@functools.lru_cache(maxsize=None)
def figure(st, level, view, move='idle', phase=0):
    g = GAIT[st]; go = move != 'idle'; run = move == 'run'; ph = phase % 6 if go else 0; t = (phase / 6 if go else phase / 8) * math.tau; bob = (1 if phase % 8 in (3, 4, 5, 6) else 0) if not go else (0, 1, -1, 0, 1, -1)[ph] if run else g['bob'][ph]
    sway = g['sway'][ph] if go and view != 'right' else 0; side = view == 'right'; lean = (2 if run else g['lean'] if go else 0) if side else 0; wide = st == 'b'; body = {}; back = {}; front = {}
    hip = -6 + bob; cyc = RUN if run else WALK; G = WEAR[st][level - 1]; tone, dark = G['trouser']; band = G['band']; legs = []
    for n in (1, 0):                                 # far leg first
        p = (ph + 3 * n) % 6; ax, up = cyc[p] if go else ((-1.6, 0), (1.8, 0))[n]; tn = dark if n and side else tone; L = {}
        if side:
            hx = (.6 if n else -.4) + (0 if go else (.6 if n else -.6)); kn = KNEE[move][p] if go else .4; ank = (ax, -3 - up); mid = ((hx + ax) / 2 + kn, (hip + ank[1]) / 2); L.update(spans([(hx, hip), mid, ank], 3, tn))
            if band and not G['skirt']: L.update({k: (('r' if level == 2 else 's') if c in 'br' else 'w') for k, c in L.items() if ank[1] - 1 <= k[1] <= ank[1]})
            L.update(shoe(ax + .4, -1 - up, n, True))
        else:                                        # to us or away: the one ahead longer and lit, the one behind short and dark
            s = 1 if n else -1; ahead = (1, 1, 0, -1, -1, 0)[p] if go else 0; lift = ((0, 0, 0, 1, 2, 1)[p] * (2 if run else 1)) if go else 0; x = .5 + s * (2.1 if not wide else 2.6) + sway * .5; dn = -1 - lift + (1 if ahead > 0 and view == 'down' and False else 0); tn = dark if ahead < 0 else tone; L.update(spans([(x, hip), (x, dn - 2)], 3, tn))
            if band and not G['skirt']: L.update({k: (('r' if level == 2 else 's') if c in 'br' else 'w') for k, c in L.items() if k[1] >= dn - 3})
            L.update(shoe(x, dn, ahead < 0, False))
        legs.append((n, L))
    for n, L in sorted(legs, key=lambda q: -q[0]): body.update(ink(L))
    T = rows(G[view] or G['down'], -11 + bob, BACKS[st] if view == 'up' and not G['up'] else None); T = {(x + sway, y): c for (x, y), c in T.items()}
    if side: T = {(x + round(lean * (-6 + bob - y) / 9), y): c for (x, y), c in T.items()}
    if level > 1 and st in 'ab' and view != 'up': fall = round(math.sin(t) * .8) if go else 0; x = 3 if side else -2; T.update({(x + (fall if j > 1 else 0), -6 + bob + j): ('s' if level == 3 and j == 3 else 'r') for j in range(4)})
    if G['skirt']:                                   # the skirt of what he wears: it swings after the legs. open: 0 closed, 1 split in front, 2 only behind him
        n_rows, hem, (lit, mid, low), opening, flare = G['skirt']; sw = round(math.sin(t + .6) * (2 if run else 1)) if go else round(math.sin(t) * .6)
        for j in range(n_rows):
            y = -5 + bob + j; out = min(flare, j) if n_rows > 1 else 0; a, b = (-3 - out, 3 + (out if opening < 2 else -1 - j // 2)) if side else (-3 - out, 4 + out); k = sw * (j + 1) // 3
            for x in range(a, b + 1):
                gap = (opening == 1 and x > b - 1 - j) if side else view == 'down' and (opening == 1 and abs(x - .5) < .6 + j * .6 or opening == 2 and abs(x - .5) < 2.2 + j * .4)
                if view == 'up' and n_rows > 2:          # from behind: a slit, and the half over the lifted foot rides up, else his step is hidden
                    up_now = go and ((ph + 3 * (x > .5)) % 6) in (3, 4, 5); gap = j >= n_rows - 2 and x in (0, 1) or up_now and j == n_rows - 1
                    if up_now and j == n_rows - 2 and x not in (0, 1): T[x + k // 2 + sway, y] = hem; continue
                if not gap and y < -1: T[x + (k if side else k // 2) + sway - (1 if side and go and j > 0 else 0), y] = hem if j == n_rows - 1 else lit if x == a else low if x > b - 3 else mid
    body.update(ink(T)) if False else body.update({k: 'k' for k in ink(T) if k not in T and (k not in body)}); body.update(T)
    A = []                                           # arms: shoulder, elbow, fist: short, close to him, the fist never past the hip's own width
    for n in (0, 1):
        p = (ph + 3 * (1 - n)) % 6; s = math.cos(p / 6 * math.tau) if go else 0; h = g['hand'] * (1.35 if run else 1); q = {}; S = G['sleeve']
        if side:
            sx = (0 if not n else 1) + lean; hand = (sx + s * h + (.6 if not go else 0), -6 + bob - abs(s) * (1.2 if not run else 0) - (3 if run else 0)); el = (sx + s * h * .35 - (1.2 if not go or run else .4), -8 + bob); q.update(spans([(sx, -11 + bob + 1), el], 2, S[0])); q.update(spans([el, (hand[0], hand[1] - 1)], 2, S[3]))
        else:
            m = 1 if n else -1; sx = .5 + m * (4.9 if not wide else 5.7) + sway; y1 = -5 + bob - (1 if s * (1 if view == 'down' else -1) < -.3 else 0) - (2 if run else 0); inn = (1 if abs(s) > .3 and s > 0 and view == 'down' else 0) + (run and s > 0); hand = (sx - m * inn, y1); q.update(spans([(sx - m * .5, -10 + bob), (sx + (m * .5 if not wide else 0), -8 + bob)], 2, S[0])); q.update(spans([(sx + (m * .5 if not wide else 0), -8 + bob), (hand[0], y1 - 1)], 2, S[3]))
        hx, hy = round(hand[0] - .5), round(hand[1])
        if band: q.update({(hx + i, hy - 1): c for i, c in enumerate(band)})
        q.update({(hx + i, hy + j): c for j, r in enumerate(('so', 'ou') if n == 0 or not side else ('ou', 'uw')) for i, c in enumerate(r)}); A.append((s, n, q))
    for s, n, q in A:
        rim = {k: 'k' for k in ink(q) if k not in q}
        if side and n == 1: [body.setdefault(k, c) for k, c in {**rim, **q}.items()]
        else: body.update({k: ('n' if side and k in T and st != 'b' else 'k') for k in rim if k not in body or side or (k in T and abs(k[0]) > 2)}); body.update(q)
    if G['cape']:                                    # a mantle over both shoulders, its hem lags behind the step
        n_rows, hem, flare = G['cape']; M = {}; sw = round(math.sin(t + 1) * (1.6 if run else 1)) if go else 0
        for j in range(n_rows):
            y = -11 + bob + j; out = min(flare, j); a, b = (-3 - out - (j * (2 if run else 1) // 3 if go else 0), 2 - j // 2) if side else (-4 - out, 5 + out)
            for x in range(a, b + 1): M[x + round(lean * (5 - j) / 9) + (sw if j == n_rows - 1 and side else 0) + sway, y] = hem if j == n_rows - 1 else 'o' if x == a else 'w' if x > b - 3 or (x + j) % 4 == 3 and j else 'r'
        if view == 'down': M = {k: c for k, c in M.items() if abs(k[0] - .5 - sway) > (k[1] + 11 - bob) * .9 - .6}
        body.update({k: 'k' for k in ink(M) if k not in M and (k not in body or k[1] > -8 + bob)}); body.update(M)
    head, table = HATS[st][level - 1]; hh = len(head); y0 = -16 + bob + (0 if go or bob == 0 else 0); hx = sway + lean; F = rows(FACE[view], y0); H = rows(head, y0 - hh + (1 if st in 'cd' else 0), table); cx = -1 if side else 0
    if st == 'd':                                    # the hood goes on down beside the face; from behind it is all cloth, a point behind
        tb = table or {}; f = lambda c: tb.get(c, c)
        if side: F.update({(x, y0 + j): f('y' if x == -5 else 'n' if x == -2 + (j > 2) else 'b') for j in range(5) for x in range(-5, -1 + (j > 2))}); H.update({(-6, y0 - 3): f('b'), (-6, y0 - 2): f('b'), (-7, y0 - 2): f('n'), (-6, y0 - 1): f('n')})
        elif view == 'up': F = {(x, y): f('y' if x < -3 else 'n' if x > 3 or (x == 0 and y > y0) else 'b') for x in range(-5, 7) for y in range(y0, y0 + 5)}; H = {k: f('b') if k[1] > y0 - 4 and -4 < k[0] < 5 else c for k, c in H.items()}
        else: F.update({(x, y0 + j): f(c) for j in range(4) for x, c in ((-5, 'y'), (-4, 'b'), (5, 'b'), (6, 'n'))})
    K = {(x + hx + (cx if side and k == 1 else 0), y): c for k, Q in enumerate((F, H)) for (x, y), c in Q.items()}; ends = {}
    n_ends = {'a': (0, 1, 2), 'b': (1, 1, 2), 'c': (0, 0, 2), 'd': (0, 1, 2)}[st][level - 1]; kx, ky = (hx - 6, y0 - 2) if side else (hx + 5 + (st == 'd'), y0 - 2) if view == 'down' else (hx + 1, y0 - 1); pace = 0 if not go else .55 if not run else .95; long = (4, 5, 10)[level - 1] + (st == 'd')
    for j in range(n_ends):
        if side: ends.update(tail((kx, ky + j), long - 2 * j, .45 + pace * .55 if go else .35 + .25 * j, pace, t + j, 2))
        elif view == 'down': ends.update(tail((kx, ky + j), long - 1 - 3 * j, -(.62 - .5 * j if level == 3 else .35), .1 + pace * .3, t + j * 1.5, 2, flat=True))
        else: ends.update(tail((kx - 1 - (1 if j == 0 else -1) * (n_ends > 1), ky), long - j, (.32 if j == 0 else -.32) * (n_ends > 1) + math.sin(t) * .08, 0, t + j, 3 if n_ends == 1 else 2, flat=True))
    if st == 'b': tb = table or {}; C = 'yb' if level == 1 else 'or'; knot = {(kx + (0 if side else 1) - i, ky - 1 + j): (C[0] if i + j == 0 else C[1]) for i in range(2 + (level == 3)) for j in range(2 + (level > 1))}; ends = {**({k: ('b' if c == 'r' else 'n') for k, c in ends.items()} if level == 1 else ends), **knot}
    E = ink(ends) if ends else {}
    if view != 'up': body = {**E, **body} if side or view == 'down' else body
    body.update({k: 'k' for k in ink(K) if k not in K and (k not in body or k[1] <= y0 + 3)}); body.update(K)
    if view == 'up' and E: body.update(E)
    for y in range(-7, 0):                           # no grass through a hole of one or two px between his legs and hem
        for x in range(-8, 9):
            if (x, y) not in body and sum(k in body for k in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))) >= 3: body[x, y] = 'k'
    return body
if __name__ == '__main__':
    from PIL import Image; import man as kit; inv = {c: r[:3] for r, c in kit.stage.BACK.items()}; W, H, K = 36, 38, 4; cols = [(v, m, p) for v in ('down', 'right', 'up') for m, p in (('idle', 0), ('walk', 0), ('walk', 2), ('run', 3))]
    o = Image.new('RGB', (len(cols) * W, 12 * H), (136, 196, 77))
    for r, (st, l) in enumerate((s, l) for s in 'abcd' for l in (1, 2, 3)):
        for c, (v, m, p) in enumerate(cols):
            for (x, y), q in figure(st, l, v, m, p).items():
                X, Y = c * W + 19 + x, r * H + 33 + y
                if 0 <= X < o.width and 0 <= Y < o.height: o.putpixel((X, Y), inv[q])
        b = figure(st, l, 'right'); d = figure(st, l, 'down'); print(st, l, 'high', max(y for _, y in d) - min(y for _, y in d) + 1, 'wide', *(max(x for x, _ in q) - min(x for x, _ in q) + 1 for q in (b, d)), 'px', len(b))
    o.resize((o.width * K, o.height * K), 0).save(f'{kit.ROOT}/agent/scratch/fighter/walker.png')
