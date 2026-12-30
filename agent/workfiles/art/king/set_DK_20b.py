# set_DK_20b.py: the eyes that stay, new: he leaves himself behind, first a shape with his eyes, then three of him, then his face
from parts5_DK_20b import *
NAME = 'the eyes that stay'
LINE = 'He leaves himself behind. He goes on without eyes, and the one who stays where he stood looks at you.'
LEVELS = ('He slips out of himself: a black shape of him stays half behind, and his eyes are in it. Then it is sucked back into him.',
          'Three of him stand round him in the dark. One of them always looks at you, then the others open their eyes, and all rush into him at once.',
          'His face stays behind on strands of red skin, and its mouth opens. Where it was his head is a wet hole. It slaps home and sits crooked.')
FLOATS = True
CROWN = {1: '''
....k...........
...kk.....k.....
...kyk....kk....
..kkyk.k..kbk.k.
..kyyk.kk.kbk.kk
.kkyykkykkkbkkbk
.kybbbnnnnnnnnnk
.kkkkkkkkkkkkkkk
..knbbnnnnnnnkk.
....b..yn..n....
....n..bn..k....
........k.......''', 2: '''
...k............
...kk...........
...kbk..k...k...
....bk..kk..kk..
k..kbk.kbk..knk.
kk.kbk.kbk.kknkk
kbkkybkkbnkknkkn
kybbbbnnnnnnnnnk
.kkkkkkkkkkkkkkk
.kkbkybkbnknkkk.
.kbbbbnnnnnnnnk.
....b..yn..n....
....n..bn..k....
........k.......''', 3: '''
..k.............
..kk........kk..
...kk..k...kk...
...kbk.kk..kk...
k..kbk.kbk.knk..
kk.kbk.kbk..knkk
kbkkbk.kbk..knkk
.kbkybkkbnkkknkk
kybbbbbnnnnnnnnk
kkkkkkkkkkkkkkkk
.kkbkybkbnknkkk.
.kbbbbnnnnnnnnk.
...bb..yk..nn...
...k.........k..'''}
def his(fr, seeing=False):                             # his own head, the eyes gone: two pits; for a moment they are back
    h = head(fr, '20'); b = fr.bob
    if fr.dir == 'up': return h
    for x, y in eyes(fr): h[x, y] = 'k'; h[x, y - 1] = 'k'
    if fr.dir == 'down': h.update({(x, y + b): c for x, y, c in ((-4, -14, 'e'), (-1, -14, 'e'), (0, -14, 'e'), (3, -14, 'i'), (-4, -12, 'e'), (3, -12, 'i'))})
    if seeing: h.update(eyes(fr, 'W', 'b'))
    return h
def tears(fr, t, lv):                                  # two runs, never the same length, down over his chest; wet px run down them one after the other
    d, b = fr.dir, fr.bob
    if d == 'up': return {}
    if d == 'right': return move(over(run(3, -11, 7 + lv, wet=(t * .7) % 16)), 0, b)
    return move(over(run(-3, -11, 6 + lv, wet=(t * .5) % 12), run(2, -11, 4 + 2 * lv, wet=(t * .5 + 7) % 12), run(-2, -11, 2, 'w'), run(1, -11, 3, 'w')), 0, b)
KEYS = {'down': {1: [(-10, -6, 5), (-5, -8, 7), (-1, -9, 8)], 2: [(-10, -7, 6), (-5, -10, 8), (1, -12, 10)], 3: [(-11, -7, 6), (-6, -10, 9), (0, -14, 11), (4, -20, 12)]},
        'up': {1: [(-11, -5, 4), (-8, -7, 6), (-1, -8, 7)], 2: [(-11, -5, 4), (-8, -8, 7), (1, -11, 10)], 3: [(-11, -6, 5), (-8, -9, 8), (0, -12, 11), (5, -13, 19)]},
        'right': {1: [(-11, -4, 0), (-6, -6, -1), (-1, -8, -2)], 2: [(-11, -5, 0), (-6, -8, -1), (1, -13, -2)], 3: [(-11, -5, 0), (-6, -9, -1), (0, -15, -2), (4, -23, -3)]}}
PAT = {'down': 'bnkkkkknkk', 'up': 'bnkknkkkbnkkknk', 'right': 'bnkkbnkkk'}
def cloth(fr, t, lv):
    d = fr.dir; s = walkway(fr, t, .8 + .5 * lv, idle=.7); sw = (lambda v: -abs(s(v)) - (1.5 * v if fr.act == 'walk' else 0)) if d == 'right' else s
    return cape(KEYS[d][lv], PAT[d], sw, fr.bob, torn(3 + lv, 2 + lv, lv * 7 + 1), '.nw'[: lv - 1] if lv < 3 else 'wr', .3)
def shape(x, y, low, looks, crowned=False):              # himself, left standing: his own outline, black, a thin cold edge; low: how far down there is something of him; crowned: the whole king, crown, shoulders and cape
    fr = at('idle', 'down', 0); px = set(fr.px); o = {}
    if crowned: px = set(headpx(fr)) | set(move(rows(-8, 0, CROWN[2]), 0, -32 + 5)) | set(cape(((-10, -7, 6), (-5, -9, 8), (0, -10, 9)), 'k', lambda v: 0, 0, torn(5, 3, 5), 'k', .3)); px = {(x, y) for x, y in px if y < 2 and not (-12 <= y <= -11 and not -5 <= x <= 4)}     # a neck between head and shoulders
    for a, b in px:
        if not crowned and b > low + (a * 2 + 40) % 7 % 4: continue
        o[x + a, y + b] = 'n' if (a - 1, b) not in px or (a, b - 1) not in px and a < 3 else 'k'
    if crowned: o.update({(x + a, y - 10): 'n' for a in range(-4, 4) if (x + a, y - 10) in o})      # where his chin ends and the cape begins
    if crowned: o.update({(x + a, y + b): 'b' if b == -19 else 'n' for b in (-19, -16) for a in range(-7, 7) if (x + a, y + b) in o})     # the band of the crown
    if looks: o.update({(x - 3, y - 12): 'W', (x - 2, y - 12): 'b', (x + 1, y - 12): 'b', (x + 2, y - 12): 'W'})
    return o
def lag1(t): return keyed(t, [(0, .2), (13, 1)]) if t < 17 else (.45, 0, 0, 0, 0, 0, .1)[t - 17]      # slow out of him, back in two steps
def lag2(t): return (.8, .92)[t] if t < 2 else 1 if t < 18 else (.5, .15, 0, 0, .25, .55)[t - 18]
WAY1 = {('idle', 'down'): (-9, -1), ('idle', 'right'): (-10, 0), ('idle', 'up'): (-7, 5), ('walk', 'down'): (-10, -3), ('walk', 'right'): (-11, 0), ('walk', 'up'): (-7, 7)}
ROW = {'down': ((-21, -1), (20, -6), (-5, -17)), 'right': ((-21, -1), (20, -6), (-6, -17)), 'up': ((-20, 5), (20, 3), (0, 17))}
def visage(x, y, n, lean=0, home=False):               # his face and the hair over it, px for px; two hollows with one light in each; the mouth goes down n px and pulls the skin with it; torn off below and on one side
    h = head(at('idle', 'down', 0), '20'); o = {}
    for (a, b), c in h.items():
        if b >= -19 or home: o[a, b] = c
    for a in (-3, -2, 1, 2): o[a, -13] = o[a, -12] = 'k'
    o.update({(-3, -12): 'W', (2, -12): 'W', (-4, -12): 'e', (3, -12): 'i', (-4, -13): 'i', (-4, -14): 'e', (3, -13): 'i', (-4, -11): 'r', (-3, -11): 'r', (-2, -11): 'e', (-1, -11): 'e', (0, -11): 'e', (1, -11): 'i', (2, -11): 'r', (3, -11): 'w'})
    if n:
        for i in range(n):
            y_ = -11 + i; thin = i > 2 and i < n - 1
            o.update({(-1, y_): 'k', (0, y_): 'k', (-2, y_): 'e' if i < 3 else 'w', (1, y_): 'e' if i < 2 else 'r' if i == 2 else 'w', (-3, y_): 'r' if i % 3 != 1 else 'w', (2, y_): 'r' if i % 3 else 'w'})
        if n > 3: o[-1, -11] = 'y'
        if n > 4: o[0, -12 + n] = 'y'
    f = -11 + max(1, n); o.update({(-3, f): 'w', (-2, f): 'r', (-1, f): 'e', (0, f): 'r', (1, f): 'r', (2, f): 'w', (-2, f + 1): 'r', (0, f + 1): 'w', (1, f + 1): 'r', (1, f + 2): 'r', (-2, f + 2): 'w', (1, f + 3): 'w'})
    if not home:
        for b in range(-19, -10):                      # the torn side: hair and skin end in red
            e = (4, 5, 4, 5, 5, 4, 3, 4, 4)[b + 19]
            for a in range(e, 8): o.pop((a, b), None)
            o[e, b] = 'r' if b % 3 else 'w'
        o[5, -16] = 'W'
    return rim({(x + a + round(lean * (b + 14) / 6), y + b + (1 if home and a < 0 else 0)): c for (a, b), c in o.items()})
HOLE = {'down': '.rrrWrrrr. rrwkkkkwrr rwkkkkkkwr Wkkkkkkkkr rkkkkkkkwr rwkkkkkwrW .rrwkkwrr.', 'right': '.rrWr rwkkr wkkkr wkkkW wkkkr rwkkr .rrr.'}
def hollow(fr):                                        # where it was: a hole with a wet red rim, one looks into it
    b = fr.bob
    if fr.dir == 'up': return head(fr, '20')
    if fr.dir == 'right':
        q = {p: ('k' if c in 'eir' else c) for p, c in head(fr, '20').items() if p[0] <= 2 or p[1] - b < -16}; q.update(move(rows(0, -16, HOLE['right']), 0, b)); return q
    q = head(fr, '20'); q.update(move(rows(-5, -16, HOLE['down']), 0, b)); return q
SPLASH = ('r..........r .rr......rr. ..Wr....rW.. ............ .rr......rr. rw........wr', 'r............r .r..........r. ..............  .............. rr..........rr w............w r............r')
FAR = {('idle', 'down'): (-15, 1), ('idle', 'right'): (-16, 1), ('idle', 'up'): (-11, 7), ('walk', 'down'): (-16, -5), ('walk', 'right'): (-19, 0), ('walk', 'up'): (-9, 10)}
def off3(fr, t):                                       # (how far off, mouth, lean, state): it slips off, hangs, screams, is torn back
    walk = fr.act == 'walk'; z = t if not walk else (t - 3) % N
    if z < 15: return keyed(z, [(0, .9), (9, 1)]), (1, 1, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 6)[z], (-1 if walk and fr.dir == 'right' else 0), 'away'
    if z < 17: return (.66, .3)[z - 15], (5, 3)[z - 15], -2, 'fly'
    if z < 22: return 0, 1, 0, 'home'
    return (.4, .7)[z - 22], 1, 0, 'away'
def dress(fr, level, t):
    lv, d, b, walk = level, fr.dir, fr.bob, fr.act == 'walk'; m = man(fr, '20'); dx = -1 if d == 'right' else 0; back, front, glow, ground = {}, {}, {}, {}
    k, n, lean, how = off3(fr, t) if lv == 3 else ((lag1, lag2)[lv - 1](t), 0, 0, '')
    h = his(fr, lv < 3 and k == 0 and t < 22) if lv < 3 or how == 'home' and d == 'up' else hollow(fr); trunk = {p: c for p, c in m.items() if p not in headpx(fr)}
    c = cloth(fr, t, lv); body = over(rim(c), trunk, h) if d != 'up' else over(trunk, rim(c), h)
    if lv == 3 and how == 'home' and d != 'up':
        q = visage(0, b, 1, 0, True)
        if d == 'right': q = move({p: c_ for p, c_ in q.items() if p[0] > -4}, 2, 0); q = {p: c_ for p, c_ in q.items() if p[0] < 6 and (p[1] > -17 + b)}
        body.update({p: c_ for p, c_ in q.items() if c_ != 'k' or p in body})
    body.update({p: q for p, q in tears(fr, t, lv).items() if p in body and not (how == 'home' and p[1] < -9)})
    cr = crown(CROWN[lv], fr, (-15, -14, -15)[lv - 1], dx); body.update(cr)
    fw = 0 if lv == 3 or d == 'up' or walk and lv == 1 else round((1 if walk else 1.5) * k)      # standing he sways away from it
    if fw: body = {(x + (fw if y < -5 else fw - 1 if y < -1 else 0), y): c_ for (x, y), c_ in sorted(body.items(), key=lambda q: -q[0][0])} | {(x, y): c_ for (x, y), c_ in body.items() if y >= -1}
    behind = front if d == 'up' else back
    if lv == 1 and k:
        X, Y = WAY1[fr.act, d]; behind.update(shape(round(X * k), round(Y * k) + b, -5, True))
    if lv == 2 and k:
        for i in ((2, 1, 0) if d != 'up' else (0, 1, 2)):
            X, Y = ROW[d][i]; behind.update(shape(round(X * k), round(Y * k), 9, t not in (18, 19, 20, 21) if i == 2 else (13, 8)[i] <= t < 20, True))
    if lv == 3 and how != 'home':
        X, Y = FAR[fr.act, d]; sway = round(.8 * math.sin(2 * math.pi * t / 6)) if walk else 0; x, y = round(X * k), round(Y * k) + sway + b
        q = visage(x, y, n, lean); behind.update(q)
        S = {'down': (-5, -13), 'right': (1, -11), 'up': (-5, -14)}[d]
        for i, (y0, y1, sag) in enumerate(((-2, -17, 1), (0, -14, 2), (2, -11, 3))):      # strands of his skin, still wet
            ln = thread((S[0], S[1] + y0 + b), (x + 4, y + y1), sag if how != 'fly' else 0, (t / 12) % 1 if i == 1 else None, 'rrw' if i != 1 else 'rwr')
            glow.update({p: c_ for p, c_ in ln.items() if p not in q and not (p[1] < -16 + b and p in cr)})
    if lv == 3:
        a = (t - 3 if walk else t) - 17
        if a in (0, 1) and d != 'up': q = SPLASH[a]; ground.update(rows(-(len(q.split()[0]) // 2) + 2 * (d == 'right'), -15 + b - 2 * a, q))
    return seal(Look(body, back, front, glow, ground))
dress = both(dress)
