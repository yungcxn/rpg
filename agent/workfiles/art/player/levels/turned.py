# turned.py: The Turned Coat, he wears the cape with its worn side out: at rest a drab man of the road, at every move the red inside shows
# each cloth is drawn by hand for a side (GRID, x -10..9): '.' leaves what is there, '_' takes it away; a hood hangs on the head, a coat on the neck
from him import *
GRID = {}
def grid(name, top, rows, x0=-10): GRID[name] = {(x + x0, top + y): c for y, r in enumerate(rows.split()) for x, c in enumerate(r) if c != '.'}
grid('coat2down', -10, '''
............kuukk...
...........ruuuuwk..
..........ruuuuuwwk.
.........ruuuuuuuwk.
........kruuwuuuuwk.
........kruuwuuwuwwk
.........kruuwuwuuwk
..........krruwuwuwk
...........kkrruwuwk
.............kkrrurk
...............kkkk.''')
grid('coat2right', -10, '''
....kkkrrrrkk.......
...kuuukkrrkkk......
..kuuuuuukkuwk......
..kuuuuuuuuurk......
.kuuuwuuuuwrk.......
.kuuuwuuuwrkw.......
.kuuwuuuwrkw........
kuuuwuwrrkw.........
kuuwurrkww..........
kurrrkkwww..........
.kkkk...............''')
grid('coat2up', -11, '''
.....kkr............
...kkuuurr..........
..kuuuuuukrr........
..kuuuuuuuukr.......
.kuuuuuuuuuuwk......
.kuuuwuuuuwurk......
.kuuuwuuuuwrk.......
kuuuwuuuuwrk........
kuuuwuuwrrk.........
kuuwuurrkk..........
kuurrrkk............
.kkkkk..............''')
grid('coat3down', -10, '''
..kuuukrrrrrrkuukk..
..kwuuuukrrruuuuuwk.
...kwwuukkruuuuuuwk.
....kkkk.ruuuuuuuwk.
........kruuwuuuuwk.
........kruuwuuwuwwk
.........kruuwuwuuwk
..........krruwuwuwk
...........kkrruwuwk
.............kkrrurk
...............kkkk.''')
grid('coat4down', -10, '''
...kuukrrrrrrkuukk..
..kuuuukrrrrkuuuwk..
..kuuuuurkkruuuuwwk.
..kuuuwurwwruuuuwwk.
.kuuuuwurwwruwuuuwwk
.kuuuwuurwwruwuuuwwk
.kuuuwuurwwruuwuuwwk
.kuuuwuurkkruuwuuwwk
.krrrrrrrkkrrrrrrrrk
..kkkkkkkuukkkkkkkk.''')
grid('coat4right', -10, '''
..kkuuuuurrrrk......
..kuuuuuukrrkk......
..kuuuuuuuuurk......
.kuuuuuuuuuurk......
.kuuuwuuuuwurk......
.kuuuwuuuuwurk......
kuuuwuuuuwuurk......
kuuuwuuuuwuurk......
krrrrrrrrrrrrk......
.kkkkkkkkkkkk.......''')
grid('coat4up', -11, '''
...kkuuuuuuuuwkk....
..kuuuuuuuuuuuwwk...
..kwwuuuuuuuuwwwk...
..kuwwwuuuuuwwwwk...
.kuuuuwwwwwwwwuuwk..
.kuuuuuwwwwwwuuuwk..
.kuuuuuuuwwwuuuuwwk.
kuuuuuuuwwwkuuuuwwk.
kuuuuuuwwwkuuuuuwwk.
krrrrrrwwkrrrrrrrrk.
.kkkkkkkkkkkkkkkkk..''')
grid('coat5down', -10, '''
...kkukrrrrrrkuuk...
..kuuuukrrrrkuuuwk..
.kuuuuuuwkkwuuuuuwk.
.kuuuwuuwwwwuuuwuuwk
kuuuuwuuwwwwuuuwuuwk
kuuuwuuukwwkuuuwuuwk
kuuuwuuwkwwkwuuuwuwk
kuuwuuuwkkkkwuuuwuwk
kuwkuuuwkuukwwuukuwk
kuk_kurwkuukwrrk_kwk
krk.krwkkkkkkwrk.krk
.k...kk......kk...k.''')
grid('coat5right', -10, '''
...kuuuuurrrrk......
..kuuuuuukrrrk......
.kuuuuuuuuuurk......
.kuuuwuuuuwurk......
.kuuuwuuuuwurk......
kuuuuwuuuwuuurk.....
kuuuwuukuwuuurk.....
kuuwwukwkuwuuurk....
kuwkuukwwkuwuurk....
kuk_kurwwkuuukrk....
krk.krrwwwkrrkkk....
.k...kkkkkkkk.......''')
grid('coat5up', -11, '''
....................
...kkuuuuuuuuuwkk...
..kuuuuuuwuuuuuwwk..
.kuuuuuuuwuuuuuuwwk.
.kuuuwuukkkuuwuuwwk.
kuuuwuuukwwkuuwuuwwk
kuuuwuuukwwkuuwuuwwk
kuuwuuukrwwrkuuwuwwk
kuuwuuukrwwrkuuwuwwk
kuwkuukrwwwwrkuukwwk
kuk_kukrwwwwrkuk_kwk
krk.krkkkkkkkkrk.krk
.k...k........k...k.''')
grid('hood3down', -19, '''
...._...............
...__...............
...kk..........kk...
..kuur........rwk...
..kurr........rwk...
..kurr........rwk...
..kurr........rwk...
..kurr........rwk...
..kuurr......rrwwk..''')
grid('hood3right', -18, '''
....kk..............
...kurk.............
..kuuurk............
..kuuurrk...........
..kuuuurrk..........
..kuuuuurrk.........
..kuuwuuurrk........
..kwuuwuuurrk.......
..kwwuuwwrrk........
...kkwwwkkk.........''')
grid('hood3up', -17, '''
...kkk.......kkkk...
..kurrkkkkkkkrrwk...
..kuuurrrrrrruuwk...
..kuuuuuuuuuuuwwk...
..kuuuuuuuuuuwwwk...
..kwuuwuuuuwuuwwk...
...kwuuwuuwuuwwk....
....kwuuwwuuwwk.....
.....kkwuuwwkk......
.......kkkk.........''')
grid('hood4down', -20, '''
....................
...._kkr....rkk.....
...kuur......rwk....
..kuur........rwk...
..kuur........rwk...
..kuur........rwk...
..kuur........rwk...
..kuur........rwk...
..kuur........rwk...
..kuuur......rwwwk..''')
grid('hood4right', -21, '''
.......kkk..........
.....kkuurk.........
....kuuuuurk........
...kuuuuuuurk.......
..kuuuuuuuurk.......
..kuuuuuuuuurk......
..kuuwuuuuuurk......
..kuuwuuuuurk.......
..kuuuwuuurk........
..kwuuwuuurk........
..kwwuuuwurk........
..kwwwuuwrrk........
...kkkwwkkk.........''')
grid('hood4up', -20, '''
.....kk.....kk......
....krrkkkkkrrk.....
...kurwwwwwwwrwk....
..kuurrwwwwwrruwk...
..kuuuurrrrruuwwk...
..kuuuuuuuuuuuwwk...
..kuuuuuuuuuuuwwk...
..kuuuuuuuuuuuwwk...
..kuuwuuuuuuwuwwk...
..kuuuwuuuuwuuwwk...
...kwuuuwuwuuwwk....
....kwuuuwuuwwk.....
.....kkwuuuwkk......
.......kkwkk........
.........k..........''')
grid('hood5down', -22, '''
.......kkkkkk.......
.....kkuuuuwwkk.....
....kuuuuuuuwwwk....
...kuuurrrrrrwwwk...
..kuuurkkkkkkrwwk...
..kuuurkuwwukrwwk...
..kuurkwuwwwwkrwk...
..kuurkwwowowkrwk...
..kuurw.......rwk...
..kuur........rwk...
...kur........rwk...
...kuur......rwwk...''')
grid('hood5right', -22, '''
.......kkkkk........
.....kkuuuurkk......
....kuuuuuuurwk.....
...kuuuuuuuuurwk....
..kuuuuuuuuuwrkuk...
..kuuuwuuuuwrkwuk...
..kuuuwuuwurk.......
..kuuuwuuwurk.......
..kuuuuwuurk........
..kuuuuwuurk........
...kwuuuwurk........
...kwwuuwurk........
....kkwwkkk.........''')
grid('hood5up', -22, '''
.......kkkkkk.......
.....kkrrrrrrkk.....
....kruuuuuuuurk....
...kuuuuuuuuuuuwk...
...kuuuuuuuuuuwwk...
..kuuuuuuwuuuuuwk...
..kwuuuuuwuuuuwwk...
..kuuuuuuuuuuuwwk...
..kuuwuuuuuuuwwwk...
..kuuwuuuuuuwuwwk...
...kuuwuuuuwuwwk....
...kwuuwuuuwuwwk....
....kwuuwuwuwwk.....
.....kwuuwwuwk......
......kwuuwwk.......
.......kwuwk........
........kkk.........''')
def side(d): return 'right' if d == 'left' else d
def turned(px, d): return {(-1 - x, y): c for (x, y), c in px.items()} if d == 'left' else px
BLOWS = {a for a in STRIPS if a not in ('idle', 'walk', 'run', 'hurt', 'roll', 'carry', 'spin')}
ROUND = {'sweep', 'cleave', 'reap', 'spin'}
HEAD = {}
for d_ in ('down', 'right', 'up'): f_ = frame('idle', d_, 0); HEAD[d_] = {q: c for q, c in f_.px.items() if f_.part[q] in ('hair', 'face')}
@functools.lru_cache(maxsize=None)
def seat(act, dir, i):                               # where his drawn head sits in a frame and which way it looks: (d, ox, oy) off its place at rest, None while he tumbles
    f = frame(act, dir, i); px = f.px; best = (0,)
    if act == 'roll':
        if i not in ((0, 1, 6, 7, 8) if f.back else (0, 8)): return None
        a, b = f.head, frame('idle', dir, 0).head; return dir, round((a[0] + a[1] - b[0] - b[1]) / 2), a[2] - b[2]
    for d in sorted(D4, key=lambda q: q != dir):
        T = turned(HEAD[side(d)], d)
        for ox in range(-7, 8):
            for oy in range(-6, 9):
                n = sum(px.get((x + ox, y + oy)) == c for (x, y), c in T.items()) / len(T)
                if n > best[0]: best = (n, d, ox, oy)
    return best[1:] if best[0] > .86 else None
# the cloth: a drawn coat is cut into sheets; each hangs from its top row on an angle chain left and right and is turned over from its free edge:
# what has turned shows the red inside. at rest every px lies where it was drawn
N = 4
RED = {2: .2, 3: .37, 4: .56, 5: 1.0}                # how much of the cloth a blow turns over, from the hem up: a hem, a third, half, all of it
WIDE = {2: 20, 3: 22, 4: 25, 5: 30}                  # and how wide it throws it
def calm(px):                                        # no lone px in the cloth: one that stands alone takes the tone round it, a fold stays a line
    for _ in range(2):
        new = dict(px)
        for (x, y), c in px.items():
            q = [px[p] for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if p in px]
            if q and c not in q or c == 'r' and q.count(c) == 1 and len(q) == 4 and len(set(q)) == 2: new[x, y] = max(sorted(set(q) - {c}) or [c], key=q.count)
        px = new
    return px
class Sheet:
    def __init__(s, px, free, ph=0, slits=()):       # free: the side of its open edge, -1 left, 1 right; slits: where along its width it is torn open, seen once it flies
        s.free, s.ph, s.slits = free, ph, slits; rows = {}
        px = {q: c for q, c in px.items() if c != '_'}
        for x, y in px: rows.setdefault(y, []).append(x)
        ys = sorted(rows); s.top, s.low = ys[0], ys[-1]; a, b = ys[min(1, len(ys) - 1)], ys[-2]; s.root = (min(rows[a]), max(rows[a])); s.hem = (min(rows[b]), max(rows[b])); s.tex = []
        for (x, y), c in px.items():
            l, r = min(rows[y]), max(rows[y])
            if c != 'k' or l < x < r and y not in (ys[0], ys[-1]) and (x, y - 1) in px and (x, y + 1) in px: s.tex.append((x, y, c, l - .5, r + .5))
    def lay(s, C, T, t, fit=1.0, wave=0.0, up=False, back=False, torn=0.0, share=1.0):     # torn 0..1: how far the slits stand open; C (left, right) chains of angles, T 0..1 how far it is turned over -> px
        out, grid_ = {}, []; H = s.low - s.top + 1
        for i in range(9):
            u = i / 8; tail = sum(u > q for q in s.slits) if torn else 0; x0, x1 = lerp(*s.root, u), lerp(*s.hem, u); rx, ry = (x1 - x0) / N, H / N; X = Y = 0; row = [(0, 0)]
            for j in range(N):
                a = lerp(C[0][j], C[1][j], u) + wave * (.3 + .6 * j) * math.sin(u * 2.5 + j * 1.2 - t * .62 + s.ph + tail * 1.5); X += (rx * math.cos(a) - ry * math.sin(a)) * fit - rx; Y += (rx * math.sin(a) + ry * math.cos(a)) * fit - ry; row.append((X, Y))
            grid_.append(row)
        thr = T * 1.15
        for x, y, c, l, r in s.tex:
            for a in (-.4, -.2, 0, .2, .4):
                for b in (-.4, -.2, 0, .2, .4):
                    u, v = (x + a - l) / (r - l), (y + b + .5 - s.top) / H
                    if torn and any(abs(u - q) < .12 * torn * (v - .5) * 2 for q in s.slits): continue
                    i, p = min(7, int(u * 8)), 0; p = u * 8 - i; j = min(N - 1, int(v * N)); q = v * N - j; G = grid_
                    dx, dy = (lerp(lerp(G[i][j][k], G[i + 1][j][k], p), lerp(G[i][j + 1][k], G[i + 1][j + 1][k], p), q) for k in (0, 1)); o = 1 - u if s.free > 0 else u
                    e = (1 - v) * .95 + .1 * math.sin(u * 8 - t * .7 + s.ph) if up else o * .72 + (1 - v) * .55; k = c
                    if up and o < .5: e = min(e, o * 1.3 + (1 - v) * .5)
                    if share < 1: e = (1 - v + .16 * o + .05 * math.sin(u * 7 - t * .5 + s.ph)) / share
                    if back or e < thr:
                        f = math.sin((u * 2.3 + v * .35) * math.tau + s.ph + t * .12)
                        k = 'w' if f < -.62 or not back and e > thr - .1 or back and v < .35 else 'r'

                    Q = (round(x + a + dx), min(s.low, round(y + b + dy))); old = out.get(Q)
                    if old is None or a == b == 0: out[Q] = k
        return calm(out)
def cutup(level, d):                                 # the sheets of a drawn coat and what of it never moves
    G = GRID[f'coat{level if level != 3 or d == "down" else 2}{d}']; still = {}
    if d == 'right': L = [Sheet(G, 1, 0, (.5, .8) if level == 5 else ())]
    elif d == 'up': L = [Sheet({q: c for q, c in G.items() if q[0] < -1}, 1, 0, (.42,)), Sheet({q: c for q, c in G.items() if q[0] > -2}, -1, 2, (.58,))] if level == 5 else [Sheet(G, 1)]
    elif level < 4:
        stay = {-10: 2, -9: 1, -8: -1, -7: -2}; still = {q: c for q, c in G.items() if level == 3 and q[0] <= stay.get(q[1], -99)}; L = [Sheet({q: c for q, c in G.items() if q not in still}, -1)]
    else: still = {q: c for q, c in G.items() if -2 < q[0] < 1}; L = [Sheet({q: c for q, c in G.items() if q[0] < -1}, 1, 0, (.45,) if level == 5 else ()), Sheet({q: c for q, c in G.items() if q[0] > 0}, -1, 2, (.55,) if level == 5 else ())]
    return L, still
def lining(d): x0, x1, a = {'right': (-4, 3, 1), 'down': (-7, 6, 2), 'up': (-6, 5, 0)}[d]; return Sheet({(x, y): 'r' for y in range(-10, 0) for x in range(x0 - (y > -5) * a, x1 + (y > -5) * a)}, 1, 1.2)
CUT = {(l, d): cutup(l, d) for l in (2, 3, 4, 5) for d in ('right', 'down', 'up')}; LINING = {d: lining(d) for d in ('right', 'down', 'up')}
def want(h, fr, d, M, level):                        # where the cloth is driven: (near back edge, near front edge, inside's two edges, how far turned, waves); angles: + is behind him, in front and back view + is outward
    sp = math.hypot(h.vx, h.vy); t = h.t; i = fr.i
    if fr.act in BLOWS:
        if fr.act in ('back', 'back_cut'): return ((.75, .55, .9, .9, .35, 0), (.95, .1, .9, .3, 1, .12), (.6, 0, .7, .2, 1, .1), (.5, .2, .5, .3, .4, .05))[i]
        if fr.act in ('sweep', 'cleave', 'reap', 'spin'): return ((-.1, -.2, -.1, -.2, .1, 0), (1.4, .8, 1.1, .6, 1, .14), (1.2, .6, 1, .5, 1, .12), (.1, -.1, .3, .1, .45, .05))[i]
        if fr.act == 'chop': return ((.25, .1, .1, .1, .12, 0), (1.45, .95, 1.6, 1.3, 1, .14), (1.35, .9, 1.6, 1.2, 1, .12), (.1, -.1, .1, 0, .5, .04))[i]
        return ((-.15, -.35, 0, -.2, .06, 0), (1.4, .85, 1.6, 1.3, .95, .14), (1.15, .65, 1.4, 1.1, .95, .12), (.1, -.1, .1, 0, .4, .04))[i]
    if fr.act == 'roll': return (.4, .2, .5, .3, .6, .08) if side(d) != 'right' else (1.25, .5, 1.3, .7, 1, .12)
    fl = M.get('flare', 0)
    if fl > 0: q = min(1, fl / 7); return (1.02 if d in ('left', 'right') else .85) * q, .36 * q, 1.1 * q, .5 * q, .95 * q, .13 * q
    if fr.act == 'run' or sp > 2.6:
        b = .14 * math.sin(i / 6 * math.tau * 2)     # two beats a stride: his weight drops, the cloth is thrown up a moment later
        return {'down': (.12 + b * .6, .0, 0, 0, .4 + b, .06) if level < 4 else (.72 + b, .2 + b * .5, .8, .4, .62 + b, .13), 'up': (.5 + b, .3, 0, 0, .5 + b, .13)}.get(d, (1.02 + b, .34 + b * .6, 1.15 + b, .5 + b, .6 + b, .15))
    if fr.act in ('walk', 'carry') or sp > .8: b = .1 * math.sin(i / 6 * math.tau * 2); return .34 + b, .1 + b, .4, .3, .3 + b * 1.6, .06
    k = (t + 13 * level) % 104 - 80; g = math.sin(math.pi * k / 24) if k > 0 and t > 30 else 0       # at rest a breath of wind now and then lifts the edge, no more
    return .3 * g, .34 * g, .1 * g, .1 * g, .34 * g, .05 * g
def cloth(h, fr, level, d, M):
    if M.get('d') != d:
        if M.get('d'): M['flare'] = 9
        M['C'] = [[[.5 * bool(M.get('d'))] * N, [0.0] * N] for _ in range(4)]; M['d'] = d
    a, b, fa, fb, T, wave = want(h, fr, d, M, level); blow = fr.act in BLOWS and fr.i in (1, 2); b *= .55 if blow and level > 4 else .8 if blow and level > 3 else 1; fb *= .6 if blow and level > 4 else 1; go = min(1.0, math.hypot(h.vx, h.vy) / 3)
    for (A, W), aim in zip(M['C'], (a, b, fa, fb)):
        for j in range(N):
            to = aim if j == 0 else lerp(aim * 1.1, A[j - 1], .55) * (1 - (.17 if level < 4 else .1) * j * (fr.act in BLOWS and aim > .5)); W[j] = (W[j] + (to - A[j]) * .42) * .6; A[j] = max(-.3, min((1.05, 1.12, 1.25, 1.35)[level - 2], A[j] + W[j]))
    Z = M.setdefault('T', 0.0); M['T'] = Z = Z + (T - Z) * (.75 if T > Z and fr.act in BLOWS else .5 if T > Z else .24)
    C = [q[0] for q in M['C']]; most = max(abs(v) for q in C[:2] for v in q)
    L, still = CUT[level, side(d)]; out, behind = dict(still), {}; s = side(d); up = d == 'up'
    if most < .05 and Z < .05: return dict(GRID[f'coat{level if level != 3 or s == "down" else 2}{s}']), {}, 0
    neg = lambda q: [-v for v in q]; fit = M.setdefault('fit', 1.0); way = (-1 if fr.act in ('back', 'back_cut', 'hook') else 1) if fr.act in BLOWS and s != 'right' else 0     # seen from the front or the back a blow throws the whole coat to one side, never two wings
    blow = fr.act in BLOWS and fr.i in (1, 2); most = WIDE[level] if blow else min(23, WIDE[level])
    g = min(1.0, M.get('hang', 1.0) * 1.05); C = [[v * g for v in q] for q in C]
    for _ in range(6):                               # never wider than it may be: what stands off too far hangs a little steeper
        out, behind = dict(still), {}
        for m, S_ in enumerate(L):
            if s == 'right': pair = C[0], C[1]
            elif way and (len(L) == 2 or level == 4 and up): lead = len(L) == 1 or (m == 0) == (way > 0); q = (.8, .5) if lead and len(L) == 2 else (.6, .4) if lead else (.42, .22); a_, b_ = ([way * abs(v) * q[0] for v in C[0]], [way * abs(v) * q[1] for v in C[1]]); pair = (a_, b_) if way > 0 else (b_, a_)
            elif len(L) == 2: k = .5 if up else 1 if blow else .72; pair = ([v * k for v in C[0]], [v * k for v in C[1]]) if m == 0 else (neg([v * k for v in C[1]]), neg([v * k for v in C[0]]))
            elif up: pair = [v * .4 for v in C[0]], neg([v * (.4 if level > 3 else -.25) for v in C[0]])
            else: pair = neg(C[1]), neg(C[0])
            p = S_.lay(pair, Z * (.62 if up and not blow else 1), h.t, fit, wave, up, torn=0 if way else max(0, min(1, Z * 2.4 - .9)), share=RED[level]); out.update(ink(p))
        if level > 3 and not up:
            pair = (C[2], C[3]) if s == 'right' else ([abs(v) * (1 if way > 0 else .2) for v in C[2]], neg([abs(v) * (1 if way < 0 else .2) for v in C[2]])) if way else ([v * .75 for v in C[2]], neg([v * .75 for v in C[2]])); p = LINING[s].lay(pair, 1, h.t, fit, wave * 1.2, back=True); behind = ink(p if level > 4 else {q: 'w' for q in p})
        xs = [x for q in (out, behind) for x, _ in q]; wide = max(*xs, 6) - min(*xs, -6)
        if wide <= most or blow or g < .8: break     # the rest the fit does: the hem rises
        g *= .9; C = [[v * .9 for v in q] for q in C]
    M['trail'] = k = M.get('trail', 0) + ((d == 'down' and fr.act == 'run' and level < 4) - M.get('trail', 0)) * .3
    if k > .2:                                       # running toward us the cloth is blown up behind his back: it stands round both shoulders, its hem beats
        g_ = {}
        for x in range(-13, 15):
            for y in range(-18, -1):
                beat = math.sin(h.t * .55 + x * .5) * .09 + math.sin(h.t * .55) * .05; q = math.hypot((x - 1.5) / (8.6 + level * .4), (y + 6.5) / 8.5 if y < -6 else (y + 6.5) / 5) / (k + beat)
                if q < 1: g_[x, y] = 'r' if q > (.86, .78)[level - 2] and y < -4 else 'w' if x > 7 and y > -9 or (x * 2 + y) % 9 < 1 else 'u'
        behind = ink(calm(g_))
    M['hang'] = g
    M['fit'] = max(.7, min(1.0 + (.05 * level if level < 5 else .5) * blow, fit - (wide - most) * .06 if wide > most else fit + (.12 if blow else .03)))
    return out, behind, Z
def dress(h, fr, level):
    M = h.mem; body = dict(fr.px); at = seat(fr.act, fr.dir, fr.i)
    if M.get('tick') != h.t: M['tick'] = h.t; M['flare'] = max(0, M.get('flare', 0) - 1)
    if at is None: return tumble(h, fr, level, body, M)
    d, ox, oy = at; px, behind, Z = cloth(h, fr, level, d, M); glow = {}
    turn = M['turn'] = (lambda v, to: v + (to - v) * (.5 if to > v else .3))(M.get('turn', 0), level > 3 and fr.act in ROUND and fr.i in (1, 2)); M['about'] = M.get('about', 0) + turn * .55
    if turn > .12 and 'whirl' not in M:               # a blow that goes round: the coat goes round with him and stands off like a bell
        px, behind = skirt(level, M['about'], 8 + (3.5 if level < 5 else 4.6) * turn, turn, turn * (.5 if level < 5 else 1), 1, .35); Z = min(1, .2 + turn); M['C'] = [[[.2 + .7 * turn] * N, [0.0] * N] for _ in range(4)]; M['T'] = Z
    if 'whirl' in M: px, behind = skirt(level, *M['whirl']); Z = 1
    M['Z'] = Z
    hands = set()
    if fr.act in BLOWS or fr.act == 'carry': hands = {q for q, a in fr.part.items() if a == 'hand'}; hands |= {(x + a, y + b) for x, y in hands for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if fr.px.get((x + a, y + b)) == 'k'}
    move = lambda p: {(x + ox, min(1 + round(h.lift), y + oy)): c for (x, y), c in turned(p, d).items()}
    if Z: body.update({q: 'w' if q[1] > fr.neck[1] + 2 and level < 5 else 'r' if fr.px[q] in 'rip' else c for q, c in body.items() if fr.part.get(q) == 'cloth' and c != 'k'})
    def lay(px):
        for q, c in px.items():
            if q in hands: continue
            if c == '_': body.pop(q, None)
            else: body[q] = c
    lay(move(px))
    if level > 2:
        H = GRID[f'hood{level}{side(d)}']
        for z in (.35, .75) if level > 4 and d != 'up' else ():      # at 5 a blow turns the hood's edge out too
            if Z > z: H = {(x, y): 'r' if c in 'uw' and 'r' in (H.get((x + 1, y)), H.get((x - 1, y)), H.get((x, y + 1))) else c for (x, y), c in H.items()}
        k = M.get('hood', 1); y1 = max(y for _, y in H)       # k: how far the hood is drawn up, 0 it lies on his nape
        lay(move(H if k == 1 else ink({(x, y): 'u' if c == 'k' else c for x in range(-9, 9) for y in range(y1 - 24, y1) for c in [H.get((x, round(y1 + (y - y1) / max(.12, k))), '_')] if c != '_'})))
    if level > 2 and h.c.sc.night and Z > .3: glow = {q: 'u' for q in move({q: 'r' for q, c in px.items() if c == 'r'}) if body.get(q) == 'r'}; glow = {(x, y): c for (x, y), c in glow.items() if sum(q in glow for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))) > 1}      # by night the inside keeps its red while it is open, dull, no light, only his own cloth
    return Look(body, move(behind), {}, glow)
SPIN = (15, 50, 110, 180, 250, 312, 335, 355, 360)   # how far he has turned in each frame of the side roll
def tumble(h, fr, level, body, M):                   # head over heels: hood and coat lie close round him, the open hem runs over the ball as he turns and shows its red
    f = -fr.back; i = fr.i; px = {(x if f >= 0 else -1 - x, y): c for (x, y), c in fr.px.items()}; M.update(d=fr.dir, flare=6, T=.8, C=[[[.6] * N, [0.0] * N] for _ in range(4)])
    xs, ys = [x for x, _ in px], [y for _, y in px]; cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2; rx, ry = (max(xs) - min(xs)) / 2 + 1, (max(ys) - min(ys)) / 2 + 1; near4 = lambda q: [(q[0] + a, q[1] + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    skin = {q for q, c in px.items() if c in 'oseW'}; todo = set(skin); face = set()
    while todo:                                      # his face is the lump of skin with an eye in it, the rest are hands and soles
        st = [todo.pop()]; g = list(st)
        while st:
            for q in near4(st.pop()):
                if q in todo: todo.remove(q); st.append(q); g.append(q)
        if any(px[q] in 'eW' for q in g): face |= set(g)
    keep = skin | {n for q in skin - face for n in near4(q) if px.get(n) == 'k'}; hem = math.pi + math.radians(SPIN[i]) - 1.1; half = {2: .45, 3: .55, 4: .8, 5: 1.15}[level]; up = -1 if fr.dir == 'up' else 1; run = cy - ry * up + (i - .5) / 7 * 2 * ry * up
    sole = {q for q in skin - face if px[q] == 's'}; sole |= {n for q in sole for n in near4(q) if n in skin - face} if not f else set()
    if not f: keep = face | {n for q in skin - face - sole for n in (q, *near4(q)) if n in px and n not in sole and (n in skin or px[n] == 'k')}     # from front and back the cloth lies over his soles too: bare they were two eyes, on top two ears
    ball = set(px) if f else {(x, y) for x in range(min(xs), max(xs) + 1) for y in range(min(ys), max(ys) + 1) if abs((x - cx) / rx) ** 2.4 + abs((y - cy) / ry) ** 2.4 < .92} | keep
    for _ in range(level > 4): ball |= {n for q in ball for n in near4(q) if n[1] <= 0}
    out = {}
    for x, y in ball - keep:
        u, v = (x - cx) / rx, (y - cy) / ry; a = math.atan2(v, u); r = math.hypot(u, v); off = (a - hem + math.pi) % math.tau - math.pi
        red = abs(off) < half and r > .95 - half * .45 if f else 0 <= (y - run) * up + u * u * 2.5 < {2: 1, 3: 2, 4: 3, 5: 5}[level]
        fold = abs(off) < half + .16 if f else -1 <= (y - run) * up + u * u * 2.5 < 0
        swirl = (a + r * 1.6 - math.radians(SPIN[i])) % 1.5 < .2 and r > .35 if f else ((y - run) * up + u * u * 2.5) % 4 < 1 and -.75 < u - .3 * math.sin((y - run) // 4 * 2.1 + i) < .45
        out[x, y] = 'r' if red else 'w' if fold and r > .5 or u + v > .75 or swirl else 'u'
    if level < 3:                                    # no hood yet: his hair stays, only the strip over the shoulder goes round
        strip = {q for q in out if f and abs((math.atan2((q[1] - cy) / ry, (q[0] - cx) / rx) - hem + math.pi) % math.tau - math.pi) < 1.2 and math.hypot((q[0] - cx) / rx, (q[1] - cy) / ry) > .45 or not f and -1 <= (q[1] - run) * up + ((q[0] - cx) / rx) ** 2 * 2.5 < 5}
        own = px if f else {q: 'w' if any(n in sole for n in (q, *near4(q))) else c for q, c in px.items()}; out = {**{q: 'r' if c in 'ip' else c for q, c in own.items() if q not in strip}, **{q: out[q] for q in strip if f or q in px}}
    if not f and level > 2:                          # the open hem comes after him over the side he rolls away from: one broad torn end and a short one, both slanted
        k = math.sin(math.pi * i / 8); lean = .5 if i % 8 < 5 else -.4; tops = {}
        for x, y in out: tops[x] = min(tops.get(x, y), y) if up > 0 else max(tops.get(x, y), y)
        for x0, w, h_ in ((-5, 6, 2 + .7 * level), (3, 4, 1 + .5 * level)) if i < 5 else ():
            for n in range(1, round(h_ * k) + 1):
                for a in range(w):
                    x = round(cx) + x0 + a + round(lean * n)
                    if a < w * (1 - (n - 1) / (h_ * 1.25)) and x in tops: out[x, min(1, tops[x] - n * up)] = 'w' if a == 0 or n == 1 else 'r'
    out = calm(out); out.update({q: px[q] for q in keep})
    if level > 2 and face:                           # his face lies in the hood's shade, his own hair round it; a red rim only on the crown's side
        fx, fy = sum(x for x, _ in face) / len(face), sum(y for _, y in face) / len(face); top = math.radians(SPIN[i]) - math.pi / 2
        out.update({n: 'r' if (n[0] - fx) * math.cos(top) + (n[1] - fy) * math.sin(top) > 1.6 and level > 3 else 'w' for q in face for n in near4(q) if n not in keep and n in out})
    out = ink(out); return Look({(x if f >= 0 else -1 - x, y): c for (x, y), c in out.items()})
def skirt(level, spin, R, up, red, floor=1, hang=1.0):                 # the coat in a full turn: from the neck it slopes out like a bell, folds wind round it and come after the turn, its ends hang; at 5 it is torn in tongues; up: how high the hem has risen
    front, back = {}, {}; y0 = -10; wide = max(0, min(1, (R - 8) / 4)); low = 1 - up - 1.5 * wide
    for i in range(161):
        th = math.pi * i / 160
        for j in range(45):
            v = j / 44; lag = th - spin + v * 1.1; beat = math.sin(lag * 3)
            if level == 5 and v > 1 - .4 * wide * max(0, -beat - .25) ** .6: continue
            r = 4.5 + (R * (1 + .06 * beat * v) - 4.5) * math.sin(min(1, v * 1.08) * math.pi / 2) ** .95; drop = v ** 3 * (1.1 * beat + 1.6 * abs(math.cos(th)) ** 3) * (.5 + .5 * hang)
            x, y = math.cos(th) * r - .5, lerp(y0, low - r * .2, v ** 1.15) + drop; s = math.sin(th) * r * .2; f = math.sin(lag * 6 + .9)
            front[round(x), min(floor, round(y + s))] = 'w' if f < -.8 or f < -.3 and v > .85 else 'r' if v > 1 - red else 'u'; back[round(x), min(0, round(y - s))] = 'w'
    return ink(calm(front)), ink(calm(back))
RAG = ({(0, 0): 'u', (1, 0): 'u', (0, 1): 'u', (1, 1): 'w', (2, 0): 'w'}, {(0, 0): 'u', (0, 1): 'u', (1, 1): 'w', (0, 2): 'w'}, {(0, 0): 'u', (1, 0): 'u', (1, 1): 'w'})
def rag(c, x, y, up, vx, vu, n=0):                   # a scrap of the coat's edge, turns over in the air, lies for a moment
    c.pieces.append(Piece(dict(RAG[n % 3]), x, y, up, vx, random.uniform(-.25, .35), vu, g=.2, spin=.22, rest=3, bounce=0))
class Dust(Puff):                                    # a puff without its loose px
    def cell(s): px = super().cell(); return {(x, y): c for (x, y), c in px.items() if sum(q in px for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))) > 1}
def road(c, x, y, up, n, way=0, size=2.6, spread=1.0):     # the road's dust, beaten out of the cloth: small, low, torn, soon gone
    size = min(1.7, size * .6); n = min(2, (n + 1) // 2); up *= .4
    for i in range(n): c.puffs.append(Dust(x + random.uniform(-3, 3) * spread, y, up + random.uniform(-2, 2) * spread, size * random.uniform(.6, 1.05), 'wwk' if c.sc.night else 'uuw', round(random.uniform(6, 9)), vx=way * random.uniform(.4, 1.2) + random.uniform(-.25, .25), vu=random.uniform(.05, .35), grow=1.5, wait=i // 2))
def live(c, h, level):
    M = h.mem; Z = M.get('Z', 0); hot = M.get('hot', 0)
    if Z > .6: M['hot'] = min(20, hot + 1)
    elif Z < .2 and hot:                             # it falls shut: the hem slaps his legs and lets go of the road's dust
        if hot > 4: [road(c, h.x + s * (4 + level), h.y, 2, (0, 0, 1, 1, 2, 3)[level], s, 1.8 + .25 * level) for s in (-1, 1)]
        M['hot'] = 0
    out = h.act in BLOWS and h.ph == 2
    if out and not M.get('out'):
        big = h.arc in ('chop', 'sweep')
        road(c, h.x - h.f * 7, h.y, 9, level - 1 + big, -h.f, 2 + .2 * level)
        if level == 5 and big: rag(c, h.x - h.f * 9, h.y, 11, -h.f * random.uniform(.8, 1.5), random.uniform(.6, 1.3))
    M['out'] = out
def step(c, h, level, run):
    b = {'right': -1, 'left': 1}.get(h.dir, 0)
    if run and level > 2 and h.dir != 'down': road(c, h.x + b * 6, h.y, 2, level - 2, b, 1.6 + .2 * level)
def rolled(c, h, level):
    road(c, h.x, h.y, 5, level + 1, -h.f, 2 + .3 * level)
    if level == 5: rag(c, h.x - h.f * 4, h.y, 9, -h.f * random.uniform(.5, 1.2), random.uniform(.7, 1.3), 1)
def struck(c, h, level, move): pass
def landed(c, h, level, move, foe):
    if move in ('l3', 'heavy', 'heavy2'): road(c, foe.x + h.f * 3, foe.y, foe.high + foe.lift, level - 1, h.f, 2 + .25 * level)
def whirl(c, h, level, n, R, dirs, up=0, red=(.2, .75), rise_=0):     # he turns on his heel under the coat: slow, fast, and it opens wide
    for k in range(n):
        q = k / (n - 1); wide = min(1, math.sin(math.pi * q * .8) * 1.12); spin = EASE['both'](q) * math.tau * len(dirs) / 4; h.dir = dirs[min(len(dirs) - 1, int(EASE['both'](q) * len(dirs)))]
        h.mem['whirl'] = spin, max(7, 8 + (R - 8) * wide), up * wide, lerp(*red, wide), 1 + round(rise_ * math.sin(math.pi * q)); h.lift = rise_ * math.sin(math.pi * q); yield
    h.lift = 0; h.mem.pop('whirl', None); h.mem.update(d='down', flare=2, T=.8, C=[[[.45] * N, [0.0] * N] for _ in range(4)]); h.dir = 'down'
def strip(x, y, ang, l, bend, t, turned_):           # a torn piece of the road's cloth in the air: broad, bowed, blunt torn end; turned_: its brown side is up
    out = {}
    for i in range(round(l * 2)):
        k = i / (l * 2); a = ang + bend * k + .4 * k * math.sin(t * .8 - k * 3); x += math.cos(a) * .5; y += math.sin(a) * .5; b = 2.2 + 1.5 * min(1, k * 2)
        for j in range(-8, 9):
            q = j / 8
            if k > .78 + .22 * abs(math.sin(q * 3.6 + .7)): continue
            c = 'w' if .25 < q < .6 and k > .2 else 'u' if turned_ else 'r'; out[round(x - math.sin(a) * q * b), min(1, round(y + math.cos(a) * q * b))] = 'r' if turned_ and q < -.8 else c
    return calm(out)
def thrown(c, h, n):                                 # the strip is swung up from behind his back, over his head, and comes down on his shoulder
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        e = EASE['both'](k); a = lerp(-math.pi - .5, .95, e); L = min(16, 5 + 26 * k) * (1 - .25 * max(0, k - .7) / .3); over = a > -1.9
        sc.put(Cell(ink(strip(lerp(-4, 2, e), lerp(-8, -10, e), a, L, -1.9 * math.sin(math.pi * min(1, k * 1.15)), t, True))), h.x, h.y, lift=h.lift, shadow=False, z=1 if over else 0)
    d.stays = True; c.each.append(d)
def rise(c, h, level):
    h.act = 'idle'
    if level == 2:                                   # he slings a strip of the road's cloth over one shoulder
        yield from h.stand(3, 'right'); thrown(c, h, 11)
        for d in ('right',) * 4 + ('down',) * 6: h.dir = d; yield
        h.set_level(2); h.mem.update(d='down', flare=2, T=1.0, C=[[[.7] * N, [.25] * N] for _ in range(4)])
        yield from h.stand(9, 'down')
    elif level == 3:                                 # his back to us: the hood is drawn up out of the cloth, and he looks round
        yield from h.stand(3, 'right'); yield from h.stand(3, 'up'); h.set_level(3); h.mem['hood'] = 0
        for k in range(9): h.mem['hood'] = (0, .15, .4, .75, 1.12, 1.2, 1.1, 1, 1)[k]; road(c, h.x, h.y, 15, 3, 0, 2.2) if k == 4 else None; yield
        h.mem.pop('hood'); yield from h.stand(3, 'right'); h.mem['flare'] = 6; yield from h.stand(4, 'down')
    elif level == 4:                                 # one full turn, and the coat has changed sides: out goes the red, in comes the road
        h.set_level(4); road(c, h.x, h.y, 2, 4, 0, 2.6, 2); yield from whirl(c, h, 4, 15, 12, ('down', 'right', 'up', 'left', 'down'), 1)
        [road(c, h.x + s * 8, h.y, 2, 3, s, 2.6) for s in (-1, 1)]; yield from h.stand(5, 'down')
    else:                                            # two turns off the ground, wide open; the hem tears, he lands and it falls shut round him
        h.set_level(5); road(c, h.x, h.y, 2, 5, 0, 2.8, 2)
        for k, _ in enumerate(whirl(c, h, 5, 19, 11.5, ('down', 'right', 'up', 'left') * 2 + ('down',), 3.6, (.25, 1), 6)):
            if k in (8, 10, 12): [rag(c, h.x + s * 13, h.y, 8 + h.lift, s * random.uniform(.6, 1.3), random.uniform(.8, 1.5), k // 2 + s) for s in (-1, 1)]
            yield
        c.dust(h.x - 6, h.y, 5, -1); c.dust(h.x + 6, h.y, 5, 1); [road(c, h.x + s * 9, h.y, 2, 4, s, 3) for s in (-1, 1)]; yield from h.stand(5, 'down')
