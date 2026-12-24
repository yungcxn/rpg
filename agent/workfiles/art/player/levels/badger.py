# badger.py: set badger, The Badger: a small grim beast's hide, dusty brown, black bands, one pale stripe. his own hair stays free at all levels.
# 2 a thick collar; 3 the hide on his shoulders, a pale stripe down its back and one over each shoulder; 4 shut over his chest with a bone toggle, his red as its hem; 5 to the ground, ragged, open in front, the stripes twice as wide.
# at rest it is drab; on a blow the hair stands up and a lighter fold runs over it from the nape to the hem.
from him import *
def grid(ax, ay, text): return {(ax + x, ay + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r.strip()) if c != '.'}
def mir(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def at(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
# ---- drawn by hand, 0,0 = the middle of his neck in the first red row; right is mirrored for left
G = dict(
collar_down=grid(-8, -1, '''
.uu..........uu.
uuuurrrrrrrruuuw
uuuuurrrrrruuuww
uwuuwwurruwwuwww
wwwuwwwwwwwwwwww
.www.wwwwww.www.
..w...w..w...w..'''),
collar_right=grid(-7, -2, '''
.uuu........
uuuuu.......
uuuuuurrrr..
uuwuuuwurru.
wwwuwwwwwuww
.wwwwwwwwwww
.ww.wwwwwww.
..w..w.w..w.'''),
collar_up=grid(-8, -1, '''
.uuuuuuuuuuuuuw.
uuuuuuuuuuuuuuuw
uuuwuuuwuuuuwuww
uwwwuwwwuwwuwwww
wwwwwwwwwwwwwwww
.www.wwwwwww.ww.
..w...w...w...w.'''),
hide_down=grid(-9, 0, '''
...uukkrrrrkkuw...
..uuwkkurrukkwuw..
.uuwkWkuurukWkwww.
.uwwkWku..ukWkwww.
.uwwkWku..ukWkwww.
.uwwkWku..ukWkwww.
.wwwkWk....kWkwww.
..w.kkw....wkk.w..
.....w......w.....'''),
hide_right=grid(-5, 0, '''
uuurrrr..
uwwwrrr..
wwwwwwu..
wwwwwwu..
wwwuwwu..
wwwuwwu..
wwww.w...
.w.......'''),
hide_up=grid(-9, -1, '''
....uuukWWkuuu....
..uuuuwkWWkwuuuw..
.uuwwwwkWWkwwwwuw.
.uwwwwwkWWkwwwwww.
.uwwuwwkWWkwuwwww.
.wwwuwwkWWkwuwwww.
.www.wwkWWkww.www.
..w...wkWWkw...w..
.......kkkk.......'''),
hip_down=grid(-9, 0, '''
...uukkrrrrkkuuw..
.uuwkkwurruwkkwuw.
uuwkWkwwrrwwkWkwww
uwwkWkkkkkkkkWkwww
uwwkWkkksskkkWkwww
uwwkWkwkkkkwkWkwww
uwwkWkuwkkwwkWkwww
uwwkWkuwwkwwkWkwww
wwwkWkwwwkwwkWkwww
wwwkkkwwwkwwkkkwww
.wrkwrwwrkwrwkrww.
..rrrrrrrrrrrrrr..'''),
hip_right=grid(-5, 0, '''
uuurrrr..
uwwwrrrr.
wwwwwwww.
wwwwwwwww
wwwwwkkkk
wwwwwkssk
wwuwwwkkk
wwuwwwwww
wwwwuwww.
wwwwwwww.
rwwrwwrr.
.rrrrrr..'''),
hip_up=grid(-9, -1, '''
....uukkWWkkuuu...
..uuuwkkWWkkwuuw..
.uuwwwkkWWkkwwwuw.
uuwwwwkkWWkkwwwwww
uwwuwwkkWWkkwuwwww
uwwuwwkkWWkkwuwwww
uwwwwwkkWWkkwwwwww
uwuwwwkkWWkkwwwuww
wwuwwwkkWWkkwwwuww
wwwwwwkkWWkkwwwwww
.wwrwwrkkkkrwwrww.
..rrrrrrrrrrrrrr..'''),
long_down=grid(-9, -1, '''
.u..............u.
.uuukkrrrrkkuuuw..
uuuwkWkrrrrkWkwuuw
.uwkWWkurrukWWkww.
uuwkWWkkkkkkWWkwww
uwwkWWkksskkWWkwww
uwwkWWkukkukWWkwww
uwkWWku....ukWWkww
uwkWWku....ukWWkww
uwkWWku....ukWWkww
wwkWWkw....wkWWkww
uwkkWkw....wkWkkww
wwwkkkr....rkkkwww
wrwwkwr....rwkwrww
rrwrrr......rrrwrr'''),
long_right=grid(-5, -1, '''
.........
uuurrrr..
uwwwrrrr.
wwwwwwww.
wwwwwwkk.
wwwwwksk.
wwwwwkkk.
wwwuwwww.
wwwuwwww.
wwwwwuww.
wwwwwuwww
wwwwwwwww
wwrwwwwrw
rrrrrwrrr
..rrrrr..'''),
long_up=grid(-9, -1, '''
.u.uukkkWWkkkuuw.w
.uuuwkkkWWkkkwuuww
uuwwwkkkWWkkkwwww.
.uwwwkkkWWkkkwwwuw
uuwwkkkkWWkkkkwwww
uwwukkkkWWkkkkuwww
uwwukkkkWWkkkkuwww
uwwwwkkkWWkkkwwwww
uwuwwkkkWWkkkwwuww
wwuwkkkkWWkkkkwuww
uwwwkkkkWWkkkkwwww
wwwukkkkWWkkkkuwww
rwwwwkkkkkkkkwwrww
rrwrrwkwkkwkrrrrwr
.rrrrrrwwkrrrrrrw.'''),
)
HEADS = {}
for d_ in D4: f_ = frame('idle', d_, 0); HEADS[d_] = {q: c for q, c in f_.px.items() if q[1] < f_.neck[1] - (d_ != 'up')}
@functools.lru_cache(maxsize=None)
def seat(act, dir, i):                               # which way his drawn head looks in this frame and how far it is off its place at rest; the whirl turns, a thrust ducks
    fr = frame(act, dir, i); best = (.72, dir, None)
    if fr.roll: return dir, 0, 0
    for d, t in HEADS.items():
        for ox in range(-8, 9):
            for oy in range(-6, 8):
                n = sum(fr.px.get((x + ox, y + oy)) == c for (x, y), c in t.items()) / len(t)
                if n > best[0]: best = (n, d, (ox, oy))
    if best[2]: return best[1], *best[2]
    f = frame('idle', dir, 0); return dir, (fr.head[1] - f.head[1] if dir != 'left' else fr.head[0] - f.head[0]), fr.head[2] - f.head[2]
def pull(m, k, to, stiff, damp, most):               # a spring that lags, swings past and settles
    m['v' + k] = (m.get('v' + k, 0) + (to - m.get(k, 0)) * stiff) * damp; m[k] = max(-most, min(most, m.get(k, 0) + m['v' + k])); return m[k]
HEAVY = {2: (.5, .5, 1.2), 3: (.34, .66, 2.6), 4: (.27, .72, 3.2), 5: (.2, .78, 4)}       # stiff, damp, most: the more hide, the later it comes and the longer it swings
N = 6                                                # the hide down his back in six lengths, each hangs from the one above
FALL = {3: (.30, .74, .34), 4: (.22, .78, .30), 5: (.155, .82, .26)}                       # weight, what is kept of its way, how much a length takes from the one above
def spine(h, v, level, d):                           # its angles from hanging straight, + is away behind him (from the front: to the right); d his fall this frame
    m = h.mem; a = m.setdefault('a', [0.] * N); w = m.setdefault('w', [0.] * N); K, D, C = FALL[level]; side = v in ('right', 'left'); f = {'right': 1, 'left': -1}.get(v, 1)
    if m.get('was', v) != v: a[:] = [q * .3 for q in a]; w[:] = [(-5 - 3 * i if side else 9 + 2 * i) for i in range(N)] if side != (m['was'] in ('right', 'left')) else [6 + 3 * i for i in range(N)]
    m['was'] = v; ph = h.ph if h.arc else -1; walk = h.act in ('walk', 'run'); beat = math.tau * h.t / (7.2 if h.act == 'run' else 9)
    if side:
        u = max(-2, h.vx * f); T = min(66, u * 13.5); A = (10 if h.act == 'run' else 6) if walk else 0
        if ph == 0 and h.arc in ('chop', 'sweep', 'cleave'): T = -14
        t0, hold, up_ = m.get('fling', (-99, 0, 0))
        if 0 <= h.t - t0 < hold: T = max(T, up_)
    else: T, A, beat = -h.vx * 9, (9 if h.act == 'run' else 6) if walk else 0, beat / 2
    if h.act == 'idle': A, beat = 3.2 + .6 * level, h.t * .075 + h.phase0; T += 3 * side       # never quite still: the air moves it, slow as it is heavy
    for i in range(N):
        up = a[i - 1] if i else 0; to = T * (.5 + .13 * i) + A * math.sin(beat - i * .85) * (.5 + .14 * i); w[i] = (w[i] + (to - a[i]) * K + (up - a[i]) * C * .4 - d * (2 + i) * (1 if side else .4)) * D; a[i] += w[i]
        if side and a[i] < -5:                         # it slaps against his back and springs off
            if w[i] < -7 and i == 3: m['slap'] = h.t
            a[i] = -5; w[i] *= -.4
        a[i] = max(-45 if not side else -5, min(125 if side else 45, a[i]))
    if h.t < m.get('shake', -1): k = 1 if (m['shake'] - h.t) // 2 % 2 else -1; a[:] = [q * .6 + k * (5 + 3 * i) + 6 * side for i, q in enumerate(a)]
    return a
def swing(h, v, level, y):                           # s: the side of the hide aside, g: down; hs, hg the hood's own, late after the hide
    m = h.mem; st, da, most = HEAVY[level]; ly = m.get('ly', y); m['ly'] = y; d = max(-3, min(3, y - ly)) if abs(y - ly) < 14 else 0
    side = v in ('right', 'left'); walk = h.act in ('walk', 'run'); to = -h.vx * (1 if side else .5); drop = -abs(h.vx) * .5 if side else 0
    if not side and walk: drop = -abs(h.vy) * (.6 if v == 'down' else .85) + math.sin(math.tau * h.t / 7.2) * (.7 if v == 'down' or h.act == 'walk' else 1.6); to += (1.5, 2.2, 1.1, -1.5, -2.2, -1.1)[h.i % 6] * (.6 if level == 2 else 0)
    if side and walk: to += math.sin(math.tau * h.t / 7.2) * .9
    if h.t < m.get('shake', -1): to += 4 * (1 if (m['shake'] - h.t) // 2 % 2 else -1)
    s = pull(m, 's', to, st, da, most); g = pull(m, 'g', drop - d * .9, .34, .68, 2.4 if level == 2 else 4)
    t = math.sin(math.tau * h.t / 7.2); pull(m, 'o', 0 if side or level < 3 else (1.7 + .7 * t) * min(1, h.vy / 3) if h.vy > 0 else (1.3 + .8 * t) * min(1, -h.vy / 3), .35, .7, 2.4)
    hs = pull(m, 'hs', s * .8, .4, .66, 2.4); hg = pull(m, 'hg', g * .9 - d * .8, .42, .7, 2.2); return s, g, hs, hg, spine(h, v, level, d) if level > 2 else None
def along(a, tall):                                  # the way aside and the height lost at each row, down angles a
    X, Y = [0.], [0.]; step = tall / N / 4
    for q in a:
        for _ in range(4): X.append(X[-1] + math.sin(math.radians(q)) * step); Y.append(Y[-1] + (1 - math.cos(math.radians(q))) * step)
    return lambda k: (X[min(len(X) - 1, max(0, round(k * (len(X) - 1))))], Y[min(len(Y) - 1, max(0, round(k * (len(Y) - 1))))])
def hang(px, dx, dy, s, g, tall, low=99, a=None):    # laid at a place: its upper two rows sit, below it swings s px aside (or down the angles a) and g px longer or shorter at its hem; no row torn, none under low
    if not px: return {}
    R = {}; [R.setdefault(y, []).append((x, c)) for (x, y), c in px.items()]; lo = max(R); hi = min(R); way = along(a, tall) if a else None; g -= way(1)[1] if way else 0
    end = min(max(3, round(lo + g * min(1, lo / tall))), low - dy); out = {}
    for y in range(hi, 2): out.update({(x + dx, y + dy): c for x, c in R.get(y, ())})
    for Y in range(2, end + 1):
        y = 2 + round((Y - 2) * (lo - 2) / max(1, end - 2)); k = (Y - 1) / tall; o = way(k)[0] if way else s * min(1.1, k) ** 1.25; out.update({(x + dx + round(o), Y + dy): c for x, c in R.get(y, ())})
    return out
# ---- the hide down his spine, seen from the side: a heavy ribbon, from its outer edge in: dark, the pale stripe, dark, brown
BAND = {3: ('ukWkw', 8, (-1.6, -.3, -1.2, -.5, -2)), 4: ('ukWkkw', 11, (-.6, 0, -1.6, 0, -2, -.5)), 5: ('ukWWkkw', 13.6, (-.8, .3, -1.6, -2.4, .4, -1.5, 0))}
UNDER = {4: ('rrrrw', 13.2, (-1.2, 0, -.6, .2, -1)), 5: ('rrrrrw', 16.2, (-1.4, 0, -.8, .4, -.4, 0))}       # his own red cape under it
BOW = (40, 20, 6, 2, 4, 8)                           # it follows his shoulder and back at rest
def ribbon(ax, ay, a, level, g, low, hair=(), band=BAND, off=0):       # hair: (from, to, length, tip) belts along it where the hair stands up
    prof, L, jag = band[level]; L += g * .6; w = len(prof); seg = L / N; P = [(ax - (3.6, 4, 4.4)[level - 3] + off, ay - .6)]; D = []
    for i in range(N): q = math.radians(a[i] + BOW[i] * max(0, 1 - abs(a[i]) / 50)); P.append((P[-1][0] - math.sin(q) * seg, P[-1][1] + math.cos(q) * seg)); D.append(q)
    best = {}
    for i in range(N * 12 + 13):                     # laid down in close strokes across, the later never over the nearer
        u = i / 12; j = min(N - 1, int(u)); fr = u - j; x0, y0 = P[j][0] + (P[j + 1][0] - P[j][0]) * fr, P[j][1] + (P[j + 1][1] - P[j][1]) * fr; b = max(0, min(N - 1.001, u - .5)); b0 = int(b); q = D[b0] + (D[b0 + 1] - D[b0]) * (b - b0); nx, ny = -math.cos(q), -math.sin(q)
        for z in range(w * 3):
            e = (z + .5) / 3 - w / 2; n = w - 1 - z // 3; k = u * seg
            if k > L + jag[n]: continue
            p = round(x0 + nx * e), round(y0 + ny * e); off = abs((z % 3) - 1) + abs(x0 + nx * e - p[0]) + abs(y0 + ny * e - p[1])
            if p[1] <= low and off < best.get(p, (9,))[0]: c = prof[n]; best[p] = (off, 'k' if c == 'W' and k > L + jag[n] - 1.2 else c)
    out = {p: c for p, (_, c) in best.items()}
    for k0, k1, long, tip in hair:                   # hairs stand off its outer edge, bent to the nape
        for k in range(1, round(L)):
            if k0 <= k < k1 and k % 3 == 1:
                u = k / seg; j = min(N - 1, int(u)); q = D[j]; x0, y0 = P[j][0] + (P[j + 1][0] - P[j][0]) * (u - j), P[j][1] + (P[j + 1][1] - P[j][1]) * (u - j)
                for r in range(1, long + 1): out[round(x0 - math.cos(q) * (w / 2 + r - .4) + math.sin(q) * r * .7), round(y0 - math.sin(q) * (w / 2 + r - .4) - math.cos(q) * r * .7)] = tip if r == long else 'w'
    return {p: c for p, c in out.items() if p[1] <= low}
def bristle(px, top, at_, wide, out=False, tip='W'):  # the hair stands up in a belt at_ rows below the nape: its tips show, its edge grows ragged
    q = dict(px); X = {}
    for x, y in px: a = X.setdefault(y, [x, x]); a[0], a[1] = min(a[0], x), max(a[1], x)
    for (x, y), c in px.items():
        k = at_ - (y - top)
        if 0 <= k < wide and c in 'uw':
            if tip != 'w': q[x, y] = 'u' if k < 1.6 else 'w' if k < 3.6 else c           # a lighter fold that runs down him, no single white px
            elif (x + round(3 * noise2(x // 4, y // 3, 5))) % 4 == 0 and (k < 1.5 or y % 3 == 0): q[x, y] = tip; q[x, y - 1] = 'w' if (x, y - 1) in px else q.get((x, y - 1), 'w')
        if out and 0 <= k < wide and y % 2 and x in X[y] and c in 'uwkW': q[x + (1 if x == X[y][1] else -1), y - 1] = 'u' if c != 'W' else 'W'
    return q
def raised(h, level):                                # how his hair stands now: (rows down from the nape, belt, ragged, tip) or None. before a heavy it rises from the hem up and stays, on the blow a pale wave runs down it
    m = h.mem; w = m.get('wave'); up = m.get('up', 0)
    if w and up < .3:
        t0, big, tip = w; k = (h.t - t0) * (1.6 if big else 1.2 if tip == 'W' else .8)
        if k <= 18: return k, 5 if big else 2.5, big or level == 2 and tip == 'W', tip
        m.pop('wave')
    if up > .05: return 15, 15 * up, up > .5 and level > 3, 'w'
def tips(h, px, top, level):
    r = raised(h, level); return bristle(px, top, *r) if r else px
def belts(h, level):
    r = raised(h, level)
    if not r: return ()
    k, wide, big, tip = r; return ((k - wide, k + .1, (1 + (level > 3) if big else 1), 'u'),)
def dress(h, fr, level):
    q = tumble(h, fr, level) if fr.roll else worn(h, fr, level)
    if getattr(h.c.sc, 'night', False): q.front, q.behind = ({p: {'W': 'e', 's': 'o'}.get(c, c) for p, c in d.items()} for d in (q.front, q.behind))      # by night the stripe is dull, no lamp
    return q
def worn(h, fr, level):
    v, ox, oy = seat(fr.act, fr.dir, fr.i); left = v == 'left'; V = 'right' if left else v; px, part = (mir(fr.px), mir(fr.part)) if left else (fr.px, fr.part); m = h.mem
    ax, ay = -ox if left else ox, oy + (-11 if v == 'up' else -10); s, g, hs, hg, a = swing(h, v, level, h.y - h.lift + oy); s, hs = (-s, -hs) if left else (s, hs); low = (1 if v in ('right', 'left') else 0) + (1 if level == 5 else 0) + (oy if fr.act not in ('walk', 'run') else 0) if 0 else fr.feet + (1 if level < 5 or v in ('right', 'left') else 2)
    side = V == 'right'
    if side: s, hs = min(s, 1.2), min(hs, 1.2)
    name = {2: 'collar_', 3: 'hide_', 4: 'hip_', 5: 'long_'}[level] + V; q = hang(G[name], ax, ay, s, g, (6, 9, 10, 12)[level - 2], low, None if side or level == 2 else a); lim = m.get('lim')
    if V != 'right' and level > 2: q = parted(q, ax, ay, m.get('o', 0), V, level)
    if lim is not None: q = rolled_up(q, ay + lim)
    front = {}
    if side and level > 3 and lim is None: front.update(ink(ribbon(ax, ay, a, level, g, low, (), UNDER, 1.5)))
    front.update(ink(tips(h, q, ay, level)))
    if side and level > 2: b = ribbon(ax, ay, a, level, g, low, belts(h, level)); front.update(ink(b if lim is None else rolled_up(b, ay + lim)))
    front = {p: c for p, c in front.items() if p[1] <= low}
    front = {q: c for q, c in front.items() if part.get(q) != 'face' and (V == 'up' or part.get(q) != 'hand') and not (part.get(q) == 'hair' and q[1] < ay - 1)}
    al = {**px, **front}; behind = {(x + a, y + b): 'k' for (x, y), c in al.items() if c != 'k' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in al}
    body = {p: 'u' if side and level > 3 and c == 'r' and p not in front and part.get(p) == 'cloth' and p[0] < ax - 1 and p[1] < ay + 3 else c for p, c in px.items()}
    return Look(mir(body) if left else body, *((mir(behind), mir(front)) if left else (behind, front)))
def parted(q, ax, ay, o, V, level):                  # he runs towards us: the air opens the hide in front, both sides stream outward and his legs come free; from behind only the hem fans
    if o < .25: return q
    out = {}; tall = (9, 10, 12)[level - 3]; mid = ax - (.5 if V == 'down' else -.5)
    for (x, y), c in sorted(q.items(), key=lambda e: -abs(e[0][0] - mid)):
        k = max(0, min(1.1, (y - ay - 1) / tall)); w = -1 if x < mid else 1; d = o * k ** 1.3 * (1 if V == 'down' else .8)
        if V == 'down' and level > 3 and k > .35 and abs(x - mid) < 1 + d * 1.5: continue
        out[x + round(w * d), y - round(o * .5 * k)] = c
    if V != 'down': [out.setdefault((x - w, y), out[x, y]) for x, y in list(out) for w in (-1, 1) if (x - 2 * w, y) in out and (x - w, y) not in out]
    return out
def rolled_up(q, y0):                                # the hide still rolled: what hangs ends at y0 in a thick roll
    out = {p: c for p, c in q.items() if p[1] <= y0}; X = [x for x, y in out if y >= y0 - 1] or [x for x, _ in out]
    if X: a, b = min(X), max(X); [out.__setitem__((x, y0 + 1 + r), ('w' if x % 4 == 1 else 'u', 'u', 'w')[r]) for x in range(a, b + 1) for r in range(3) if r == 1 or a < x < b]
    return out
BACK_AT = dict(right={1: 215, 2: 275, 3: 350, 4: 20, 5: 165, 6: 200, 7: 215}, down={1: 270, 2: 270, 3: 90, 4: 90, 5: 90, 6: 270, 7: 270}, up={1: 270, 2: 270, 3: 90, 4: 90, 5: 90, 6: 270, 7: 270})      # where his back points in the tumble
HALF = {2: 48, 3: 78, 4: 100, 5: 124}
def tumble(h, fr, level):                            # in the roll the hide goes round with him, a thick crust on his back; its loose end is flung after the spin
    left = fr.dir == 'left'; px, part = (mir(fr.px), mir(fr.part)) if left else (fr.px, fr.part); X = [x for x, _ in px]; Y = [y for _, y in px]; side = fr.dir in ('right', 'left')
    if side and fr.i in (1, 6, 7):            # going down and coming up his head is upright: the hide hangs from his neck, not over his hair
        a = [q * (.7, .7, .85, 1)[level - 2] for q in {1: (26, 34, 46, 60, 74, 84), 6: (18, 26, 40, 56, 66, 70), 7: (58, 74, 88, 96, 92, 80)}[fr.i]]; q = {}; h.mem.update(a=a, w=[0.] * N)
        if level > 3: q.update(ink(ribbon(0, -9, a, level, 0, 1, (), UNDER, 1.5)))
        q.update(ink(ribbon(0, -9, a, level, 0, 1)) if level > 2 else ink(hang(G['collar_right'], 0, -8, -2.5, 0, 6, 1))); front = {p: c for p, c in q.items() if not (p in px and p[1] < -9) and part.get(p) != 'hand' and p[1] <= 1}
        body = {p: 'w' if level > 3 and c in 'ri' and part.get(p) == 'cloth' and p[1] < fr.hem - 1 else c for p, c in px.items()}; al = {**px, **front}; behind = {(x + a, y + b): 'k' for (x, y), c in al.items() if c != 'k' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in al}; h.mem.pop('ly', None)
        return Look(mir(body) if left else body, *((mir(behind), mir(front)) if left else (behind, front)))
    cx, cy = (min(X) + max(X)) / 2, (min(Y) + max(Y)) / 2; rx, ry = max(5.5, (max(X) - min(X)) / 2) + .6, max(5.5, (max(Y) - min(Y)) / 2) + .6; cy = min(cy, -ry); a0 = BACK_AT['right' if side else fr.dir][fr.i]; half = HALF[level]; q = {}
    deep = (.4, .5, .58, .66)[level - 2]; R = math.ceil(max(rx, ry)) + 7; h.mem.pop('ly', None)
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            u, w = (x - cx) / rx, (y - cy) / ry; r = math.hypot(u, w); a = math.degrees(math.atan2(w, u))
            if side:
                off = (a - a0 + 540) % 360 - 180; e = off + half; long = (0, 3, 5, 6.5)[level - 2] * max(0, 1 - e / 58) ** .8 if e >= 0 else 0; rim = 1 + long / rx
                if e < 0 or off > half or r > rim or r < 1 - deep + long / rx * .8: continue
                k = rim - r; d = k * rx; wide = 1 + (level == 5) * .8; q[x, y] = ('w' if (x + 2 * y) % 5 == 0 or w > .5 else 'u') if level == 2 else 'u' if d < 1 else 'k' if d < 1.9 else 'W' if d < 1.9 + wide and e > 36 and off < half - 12 else 'k' if d < 3.4 + wide or level == 3 else 'r' if d < 4.4 + wide else 'w'
            elif r <= 1:
                z = x - round(cx); q[x, y] = 'W' if level > 2 and z in (-1, 0) else 'k' if level > 2 and -4 <= z <= 3 else 'w' if (z + 2 * (y + fr.i * 2)) % 5 == 0 or u * .6 + w > .75 else 'u'
    if not side and level > 2:                       # its loose end flies off the ball, away from the turn
        w = -1 if a0 == 270 else 1; long = (3, 4, 5)[level - 3]; x0 = round(cx); y0 = round(cy + w * ry)
        for z in range(-4, 4):
            for r in range(-2, long + (-2, 0, -1, 1, 0, -1, 0, -2)[z + 4]): q[x0 + z + round(r * .35 * (-1) ** fr.i), y0 + w * r] = 'W' if z == -1 else 'k' if -3 <= z <= 1 else 'u' if z < 2 else 'w'
    keep = lambda p: part.get(p) in ('hand', 'face') and (not side or p not in q or math.hypot((p[0] - cx) / rx, (p[1] - cy) / ry) < .8)
    if side: front = {p: c for p, c in ink(q).items() if not keep(p) and p[1] <= 1}; behind = {}
    else:
        seen = fr.i in ((1, 7) if fr.dir == 'down' else (6, 7)); behind = {p: c for p, c in ink(q).items() if p[1] <= 1}
        boots = sum(c == 's' for c in px.values()) > 5     # his soles look at us: then his back does not
        if boots:                                      # so it lies behind him, a ragged half round the side it is flung to, its dark bands in the middle
            wild = {}
            for x in range(-R, R + 1):
                for y in range(-R, R + 1):
                    u, e = x - cx, (y - cy) * (-1 if a0 == 270 else 1); r = math.hypot(u / (rx + 1.2), e / (ry + 1.2)); lim_ = 1 + (.16 if (round(math.degrees(math.atan2(e, u)) / 24) + fr.i) % 2 else -.08)
                    if e > -ry * .25 and r <= lim_: wild[x, y] = 'k' if abs(u) < 3 and level > 2 else 'w' if u > 2 or (x + 2 * y) % 5 == 0 else 'u'
            behind = {p: c for p, c in ink({**wild, **{p: c for p, c in q.items() if (p[1] - cy) * (-1 if a0 == 270 else 1) > ry - 1}}).items() if p[1] <= 1}
        front = {} if level < 3 or boots else {p: c for p, c in behind.items() if not (part.get(p) in ('hand', 'face') or px.get(p) == 'k' and any(part.get((p[0] + a, p[1] + b)) == 'hand' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))))}
    al = {**behind, **px, **front}; behind = {**{(x + a, y + b): 'k' for (x, y), c in al.items() if c != 'k' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in al}, **behind}
    return Look(dict(fr.px), *((mir(behind), mir(front)) if left else (behind, front)))
# ---- what he sheds: drawn tufts that rock down, clods, dust beaten out of the old hide, scuffed grass
def bits(*t): return [{(x - 1, y): c for y, r in enumerate(g.split('/')) for x, c in enumerate(r) if c != '.'} for g in t]
TUFT = bits('.uu/uuw/ww.', 'uu./.uuw/..w', '.u./uuw/.ww'); GUARD = bits('.Wu/Wuk/kk.', 'Wu./.ukk/..k', '.W./uuk/.kk'); CLOD = bits('uu/uw/kk', '.uu/uww/.kk', 'uw/ww/.k')
def shed(c, T, x, y, up, n, power=1.2, way=0, wide=70, lift=1.2):
    for i in range(n):
        a = math.radians(way + ((i + .5) / n - .5) * wide + random.uniform(-8, 8)); v = power * random.uniform(.7, 1.1); _fly(c, T, [x, y, max(1, up), math.cos(a) * v, math.sin(a) * v * .5, lift * random.uniform(.8, 1.2)], T is not CLOD)
def _fly(c, T, q, fur):
    t0, k0, lie = c.t, random.randrange(9), [None]; vals = set()
    def d(sc, t):
        n = t - t0
        if lie[0] is None:
            q[0] += q[3] + (math.sin(n * .3 + k0) * .45 if fur and q[5] < 0 else 0); q[1] += q[4]; q[2] += q[5]; q[5] = max(q[5] - (.25 if fur else .26), -2 if fur else -9); q[3] *= .93 if fur else 1; q[4] *= .93 if fur else 1
            if q[2] <= 0: q[2] = 0; lie[0] = t if fur or q[5] > -1.2 else None; q[5] *= -.35; q[3] *= .4; q[4] *= .4
        px = T[(k0 + ((lie[0] or t) - t0) // 5) % len(T)]; low = max(b for _, b in px); sink = 0 if lie[0] is None else (t - lie[0]) * (low + 1) // 9
        if sink <= low: sc.put(Cell({(a, b - low + sink): v for (a, b), v in px.items() if b + sink <= low}), q[0], q[1], lift=q[2], shadow=False)
    c.each.append(d)
def scuff(c, x, y, rx, ry, life=40, torn=False):     # grass laid flat where the hem drags; torn: a furrow, earth in its middle
    t0 = c.t; X, Y = round(x), round(y); px = {}; R = math.ceil(rx) + 3
    for a in range(-R, R + 1):
        for b in range(-math.ceil(ry) - 2, math.ceil(ry) + 3):
            q = math.hypot(a / rx, b / ry) + (soft(a * 1.5 + X, b * 2.4 + Y, 3) - .42) * 1.3
            if q < 1: px[a, b] = 'w' if torn and q < .6 and soft(a * 1.2 + Y, b * 2 + X, 7) > .36 else 'g'
    def d(sc, t):
        k = (t - t0 - life * .5) / (life * .5)
        if k < 1: sc.flat(Cell({q: v for q, v in px.items() if soft(q[0] * 1.3 + X, q[1] * 1.6 + Y, 9) > k}), X, Y)
    c.each.append(d)

BIG = ('l3', 'heavy', 'heavy2')
def kick(h, power, down=0, hold=3):                  # his blow goes through the hide: its end last and widest, held up for some frames, then its weight brings it down
    m = h.mem; w = m.get('w'); m['fling'] = (h.t, hold, power * 6); m['vs'] = m.get('vs', 0) - power * .14 * h.f; m['vg'] = m.get('vg', 0) - down
    if w:
        for i in range(N): w[i] += power * (.6 + .22 * i) * (1 if h.dir in ('right', 'left') else (-1) ** (h.t // 7) * .6)
def live(c, h, level):
    m = h.mem; ph = h.ph if h.arc else -1; big = m.get('move') in BIG; f = h.f; side = h.dir in ('right', 'left')
    if ph == 0 and big and level > 2: m['up'] = min(1, m.get('up', 0) + (.12 if level == 3 else .2))        # before a heavy the hair rises
    elif ph != 0 and m.get('up'): m['up'] = max(0, m['up'] - .34)
    if ph > 0 and m.get('ph', -1) in (0, -1): kick(h, (0, 9, 10, 11)[level - 2] * (1.7 if big else 1), 1.6 if big else .8, 7 if big else 4); m['wave'] = (h.t, big, 'W') if big or level > 2 else None
    if m.pop('slap', None) and h.t - m.get('beaten', -99) > 12:
        m['beaten'] = h.t; hard = big and h.t - m.get('hit', -99) < 30 or h.t - m.get('rolled', -99) < 30
        if level > 3 and hard: scuff(c, h.x - 8 * f, h.y + 1, 2 + level, 2.2, 30); c.dust(h.x - 8 * f, h.y, level - 1, f)
        if level == 5 and hard: c.jolt = max(c.jolt, 2)
    m['ph'] = ph; k = (h.t + h.phase0 * 9) % 110
    if h.act == 'idle' and not m.get('wave') and not m.get('quiet'):
        if k == 40 and level > 3: m['wave'] = (h.t, False, 'e')
        if k == 78 and level > 2: shed(c, TUFT, h.x + random.choice((-9, 9)), h.y + 1, 9, 1, .25, lift=.2)
        if k == 90 and level == 5: m['shake'] = h.t + 5
def step(c, h, level, run):
    f = h.f if h.dir in ('left', 'right') else 0; m = h.mem; k = m['steps'] = m.get('steps', 0) + 1; back = (180 if f > 0 else 0) if f else 270 if h.dir == 'down' else 90; bx, by = h.x - 7 * f, h.y + (1 if f else -2 if h.dir == 'down' else 2)
    if level > 3 and (run or k % 2): scuff(c, bx - 2 * f + (0 if f else 5 * (-1) ** k), by, 3 + .8 * (level - 3), 1.6, 24 + 6 * (level - 4))
    if run and level > 2 and k % (7, 5, 4)[level - 3] == 2: shed(c, TUFT, bx - 2 * f, by, 8, 1, 1, back, 40, .8)
    if run and level > 3 and k % 6 == 4: shed(c, CLOD, bx, by + 1, 1, 1, 1, back, 40, 1.3)
def rolled(c, h, level):
    f = h.f; m = h.mem; m['rolled'] = h.t + 14; m['up'] = 0; m['wave'] = None; shed(c, TUFT, h.x - 4 * f, h.y, 7, 1, 1.1, 180 if f > 0 else 0, 80, 1)
    def on():
        for i in range(15):
            if level > 3 and i in (4, 7, 10): scuff(c, h.x, h.y + 1, 4 + level - 4, 1.8, 30)
            if i == 7 and level > 3: shed(c, CLOD, h.x, h.y + 1, 1, 1, 1.2, 180 if f > 0 else 0, 50, 1.4)
            yield
        kick(h, (0, 9, 12, 14)[level - 2], 1.5, 5); m['wave'] = (h.t, level > 3, 'W')
    c.go(on())
def struck(c, h, level, move): h.mem['move'] = move
def landed(c, h, level, move, foe):                  # fur flies up off his back, never off the foe
    big = move in BIG; f = h.f; way = 0 if f > 0 else 180; h.mem['hit'] = h.t
    n = ((0, 1), (0, 1), (0, 1), (0, 1 + (move == 'heavy2')))[level - 2][big]
    if n: shed(c, GUARD if level > 3 and big else TUFT, h.x - 6 * f, h.y - 2, 12, n, .9 + .3 * big, 180 - way, 70, 1.1 + .3 * big)
    if big and level > 3:
        scuff(c, h.x + 5 * f, h.y + 1, (7, 9)[level - 4], (1.8, 2.3)[level - 4], 40, True); shed(c, CLOD, h.x + 8 * f, h.y + 2, 1, 1, 1.5, way, 70, 1.9)
PELT = [{(x - 6, y - 2): 'w' if c in 'Wk' else c for y, r in enumerate(g.split('/')) for x, c in enumerate(r) if c != '.'} for g in ('..uuuuuuuu../.uuuWWkuuuuw/uuukWWkuuuww/.wwkWWkwwww./..w......w..', '...uuu....../..uuuuuu..../.wuuWWkuuu../...wuWWkuuuw/......wuuww.', '.....uu...../...uuuuuu.../..uukWWkuuw./..wukWWkuww./....wwwww...')]
def thrown(c, h, P_, n, scale=1):                    # the rolled skin on its way through points (frame, x, up), it turns as it flies
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k >= n: return
        j = max(q for q in range(len(P_) - 1) if P_[q][0] <= k); a, b = P_[j], P_[j + 1]; u = (k - a[0]) / (b[0] - a[0]); e = u * u if b[2] < a[2] else 1 - (1 - u) ** 2
        sc.put(Cell(ink(PELT[(1, 2, 0)[k // 3 % 3] if k < n - 3 else 0]), True), h.x + lerp(a[1], b[1], u), h.y, lift=lerp(a[2], b[2], e), shadow=False, z=1.2)
    c.each.append(d)
def slam(c, h, size):                                # the weight of it comes down on his shoulders or on the grass
    c.jolt = max(c.jolt, size); [c.dust(h.x + (11 + size) * f, h.y + 1, 2 + size, -f) for f in (-1, 1)]; scuff(c, h.x, h.y + 1, 8 + 2 * size, 2 + .6 * size, 34, size > 2)
def rise(c, h, level):
    h.act, h.arc, h.dir = 'idle', None, 'down'; m = h.mem; m['quiet'] = True
    if level == 2:                                   # he swings a rolled skin up over his head, it drops on his shoulders and its hair stands up
        thrown(c, h, ((0, 11, 5), (6, 7, 27), (10, 0, 11)), 10); h.act = 'swing'
        for i in range(10): h.i = 0 if i < 3 else 1 if i < 7 else 3; yield
        h.act = 'idle'; h.set_level(2); m = h.mem; m.update(quiet=True, g=2.4, vg=.8, wave=(h.t, True, 'W')); shed(c, TUFT, h.x + 8, h.y + 1, 11, 1, 1.1, 0, 30, 1.2); shed(c, TUFT, h.x - 8, h.y + 1, 9, 1, .8, 180, 30, 1); c.jolt = 1
        for i in range(10):
            if i == 4: m['shake'] = h.t + 5
            yield
    elif level == 3:                                 # the roll on his shoulders comes undone: it falls down his back, the pale stripe with it, and is strapped
        h.dir = 'up'
        for i in range(3): yield
        h.set_level(3); m = h.mem; m.update(quiet=True, open=True)
        for i in range(8): m['lim'] = round(1 + 5 * (i / 7) ** 1.6); yield
        m.pop('lim'); m.update(vg=2.6, wave=(h.t, True, 'W'), o=2.2); slam(c, h, 1); shed(c, TUFT, h.x, h.y + 1, 5, 2, 1.1, 0, 300, 1)
        for i in range(6): yield
        h.dir = 'down'; yield; yield; m.pop('open'); m['shake'] = h.t + 4; m['vg'] = -1.5
        for i in range(4): yield
    elif level == 4:                                 # once round himself: the hide flies out, falls shut over his chest, the pin goes through and the flat hood drops on his nape
        m['up'] = 1
        for i in range(3): m['up'] = 1; yield
        h.set_level(4); m = h.mem; m.update(quiet=True, open=True, bare=True)
        for i, d in enumerate(('right', 'right', 'up', 'up', 'left', 'left', 'down', 'down')): h.dir = d; side = d in ('right', 'left'); m.update(was=d, fling=(h.t, 3, 85), o=2.4, a=[(34 + 11 * j if side else 12 + 4 * j) * (.8 + .4 * (i % 2)) for j in range(N)], w=[0.] * N); yield
        m.pop('open'); m.update(vg=2, wave=(h.t, True, 'W')); shed(c, GUARD, h.x + 8, h.y + 1, 10, 1, 1.1, 0, 30, 1.2); shed(c, TUFT, h.x - 8, h.y + 1, 7, 1, .9, 180, 30, 1); slam(c, h, 1)
        for i in range(4): yield
        m.pop('bare'); m.update(hg=-2.2, vhg=1.8); yield
        for i in range(4): yield
    else:                                            # the hair rises all over him, he shakes, then the whole weight falls to the hem: the ground answers, a pale wave runs down it
        x0 = h.x
        for i in range(8): m['up'] = min(1, .2 + i * .14) + .34; h.x = x0 + (i % 2) * (i > 2); yield
        h.x = x0; h.set_level(5); m = h.mem; m.update(quiet=True, lim=8)
        for i in range(3): m['lim'] = (8, 9, 11)[i]; yield
        m.pop('lim'); m.update(vg=3.4, o=2.4, vo=1.5, wave=(h.t, True, 'W')); slam(c, h, 3); shed(c, CLOD, h.x + 8, h.y + 2, 1, 1, 1.4, 0, 50, 1.8); shed(c, CLOD, h.x - 8, h.y + 2, 1, 1, 1.4, 180, 50, 1.8); shed(c, GUARD, h.x - 9, h.y + 1, 9, 1, 1.2, 160, 30, 1.1)
        for i in range(5): m['o'] = max(m.get('o', 0), 2.2 - i * .4); yield
        m['shake'] = h.t + 6
        for i in range(6): yield
    h.mem.pop('quiet', None)
PASSIVES = {}
