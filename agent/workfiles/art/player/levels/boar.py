# boar.py: The Bristle. A boar's hide, short, stiff: smooth and brown, one ridge of bristles down the back, never spines all over (a hedgehog).
# 2 a brown bristle collar round the scarf; 3 a rust brown hide over shoulders and upper back; 4 the hide to the shins, his red cape under it, a black crest from nape to waist, two short tusks clasp it;
# 5 the hide to the ground, its flanks dark, the crest down to the hem with dull red tips, big tusks: it lies close, stands up before a heavy, falls, rattles when he stands.
from him import *
TONE = dict(zip('0123', 'kwus'))                     # cleft, bristle, lit bristle, dry tip: black shows between them, so it is not his hair
def grid(ax, ay, text): return {(ax + x, ay + y): TONE.get(c, c) for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c != '.'}
def mir(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def moved(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
# 0,0 = the middle of his neck in the first red row; right is mirrored for left
G = dict(
hide2_down=grid(-8, -1, '''
.u............u.
uuw.rrrrrrrr.wuw
uwuu.rrrrrr.uuww
wuwuuu.rr.uuuwuw
uwuwuwuuuuwuwuww
k.uwkuwuwuwkuw.k
..k.k.wkwk.k.k..'''),
hide2_right=grid(-6, -2, '''
..u.......
uuuw.rrr..
.uwuurrru.
uuuwuuuuuw
uwuuwuuwuw
k.uwuwuwwk
..k.wkuk..
....k..k..'''),
hide2_up=grid(-8, -1, '''
...u...uu...u...
.uuu.uuwuuu.uuw.
uuwuuuwuuuwuuwuw
uwuuwuuwuuwuuwww
wuwuuwuuuwuuwuww
k.uwkuwuuwukwu.k
..k.k.kwwk.k.k..'''),
hide3_down=grid(-9, -1, '''
..2............2..
..120.rrrrrr.021..
.uu0120rrrr0210ww.
uuuu0012rr2100uuww
uukuuu0rrr0uuukuww
uuuukukrrrkuuuukww
uukuuukrrrkuukuwkw
ukuuwkkrrrkkuuwkww
wk.wk..krk..wk.kw.
.k......k.......k.'''),
hide3_right=grid(-7, -2, '''
.2..........
.1220.rrr...
..0112rrr0..
.uuu001101..
uuuuuu0001uw
uuuuuuuuuuuw
uuukuuuukuuw
uuukuukuukww
uuuuuukuwkw.
wwkukuwkwk..
.wkwkwk.....
..k..k......'''),
hide3_up=grid(-9, -2, '''
......2..2..2.....
...2.12.12.12..2..
..120110110110021.
..000000000000000.
.uuuuuuuuuuuuuuww.
uuuuuuuuuuuuuuuwww
uuukuuuuuuuukuuwww
uuukuukuuuukkuukkw
kuwkuwkukuwkuwkwk.
.k..k..k.k..k..k..'''),
hide4_down=grid(-9, -1, '''
...u..........u...
..uu.rrrrrrrr.uu..
.uuu0.rrrrrr.0uww.
uuuuu0......0uuuww
uuuuuu0....0uuuuww
uuuuuu0rrrr0uuuuww
uukuuu0rrrr0uuukww
uukuuk0rrrr0kuukww
uuuuuk0rrrr0kuuwww
ukuuuw.krrk.wukwkw
wkuwkw..kk..wkuwkw
.k.wk........kw.k.'''),
hide4_right=grid(-8, -1, '''
......urrr...
.....uurrrr..
....uuu0rr0..
...uuuuu00uw.
...uuuuuuuuw.
..uuuuuuuuuw.
..uuukuuukuw.
..uuukuuukww.
.uuuuuuuuuww.
.uuukuuukwkw.
.uwkukuwkrk..
.uk.wkrrrk...
.k..k........'''),
hide4_up=grid(-9, 0, '''
....uuuuuuuuuw....
..uuuuuuuuuuuuuw..
.uuuuuuuuuuuuuuww.
.uuuuuuuuuuuuuuww.
.uuukuuuuuuuukuww.
.uuukuuuuuuuukuww.
uuuuuuuuuuuuuuuwww
uukuuukuuukuuukwww
uwkukwkwkukwkuwkww
uwk.krrrrrrrwk.kww
wk..krrrrrrwwk..kw'''),
hide5_down=grid(-9, -1, '''
...u..........u...
..uuurrrrrrrruuu..
.uuuu0rrrrrr0uuww.
uuuuuu0rrrr0uuuuww
uuuuuu0....0uuuuww
uukuuuu0rr0uuuuwww
uukuuuu0rr0uuukwww
uuuuuuu0rr0uuukwww
uwuukuk0rr0kuuwwww
uwwukwk0rk0kwwwkww
wwkwuww0k0wwwwkwww
wwkwwkw...wwkwkwkw
.k.kw.k...k.wk.k..'''),
hide5_right=grid(-8, -1, '''
......urrr...
.....uurrrr..
....uuu0rr0..
...uuuuu00uw.
...uuuuuuuww.
..uuuukuuuww.
..uuuukuuwww.
..uwuuuuuwww.
.uuwuuuukwww.
.uwwkuuwkwww.
uwwwkuwwwwkw.
uwkwwwkwwwkw.
wk.kwrkwrwkr.'''),
hide5_up=grid(-9, 0, '''
....uuuuuuuuuw....
..wuuuuuuuuuuuww..
.wwuuuuuuuuuuuwww.
.wwuuuuuuuuuuuwww.
wwwuukuuuuuukuwwww
wwwuukuuuuuukuwwww
wwkuuuuuuuuuuuwkww
wwkwuuuuuuuuuwwkww
wwwwukuuuuuukwwwww
wkwwwkwuuwuwkwwkww
wkwkwwkwwwwkwwkwkw
.krkwrk.rk.kwrkrk.'''),
tusks4_down=grid(-4, 2, '''
s......s
us....su
.uskksu.'''),
tusks5_down=grid(-6, 1, '''
s..........s
ss........ss
uss......ssu
.ussu..ussu.
..uwk..kwu..'''),
tusks4_right=grid(1, 1, '''
..s
us.'''),
tusks5_right=grid(0, 1, '''
...s
..su
.su.
uu..'''))
def laid(px, s=0, g=0, f=0, run=0):                         # the stiff hide as it hangs: its hem lags s px aside and g px down, on a blow (f) its edges stand up; no row torn
    X = [x for x, _ in px]; Y = [y for _, y in px]; out = {}
    for y in range(min(Y) - 3, max(Y) + 4):
        k = max(0, min(1.1, y / 9)) ** (1 + .7 * min(1, run))
        for x in range(min(X) - 5, max(X) + 6):
            u = x - s * k; w = abs(u + .5) / 8; c = px.get((round((u + .5) / (1 + .13 * f * min(1, w * 1.4)) - .5), round(y - g * k + 1.7 * f * w + run * k * (3 + 1.4 * max(0, min(1, (1 - u) / 7))))))
            if c: out[x, y] = c
    return out
def spring(h, ay):                                   # s aside, g down of the hem; the crest's rows (0 the nape): R how far up, B how far bent, each a moment after the one above
    m = h.mem; y = h.y - h.lift + ay; ly = m.get('ly', y); d = y - ly if abs(y - ly) < 14 else 0; m['ly'] = y; side = h.dir in ('left', 'right'); t = h.t
    gait = 0 if h.act not in ('walk', 'run') else (1.3, .4, -1, 1.3, .4, -1)[h.i % 6] * (.8 if h.act == 'walk' else 1.7) if side else (1, 1, 0, -1, -1, 0)[h.i % 6] * (.9 if h.act == 'walk' else 1.5); hit = h.arc and h.ph in (2, 3)
    top = 5 if side and h.act == 'run' else 3.2; want = max(-top, min(top, gait - h.vx * (1.15 if h.act == 'run' else .7) - (h.f * 2 if hit and side else 0)))
    m['vs'] = (m.get('vs', 0) + (want - m.get('s', 0)) * .36) * .68; m['s'] = max(-top - .4, min(top + .4, m.get('s', 0) + m['vs']))
    m['vg'] = (m.get('vg', 0) + (-d - abs(h.vx) * .3 - h.vy * .35 - m.get('g', 0)) * .4) * .66; m['g'] = max(-2, min(1.6, m.get('g', 0) + m['vg']))
    R, V, B, up = m.setdefault('R', [0.] * 5), m.setdefault('V', [0.] * 5), m.setdefault('B', [0.] * 5), m.get('up', (-99, -99, 0)); fo = m.get('force')
    for i in range(5):                               # up from the hem to the nape, down again from the nape to the hem
        on = up[0] + (4 - i) * m.get('beat', 1.4) <= t < up[1] + i * 2.4; a = up[2] if on else 0; r = t - m.get('rattle', -99) - i * 1.5
        if not on and 0 <= r < 15: a = .34 + .22 * math.sin(r * 2.1)
        if hit and level_of(h) > 3 and up[2] > .6: a *= .55
        V[i] = (V[i] + (a - R[i]) * (.7 if a > R[i] else .16)) * .62; R[i] = fo if fo is not None else max(-.1, min(1.12, R[i] + V[i]))
        prev = B[i - 1] if i else max(-1, min(1, abs(h.vx) * .22 + d * .3 + (.8 if hit else 0) + abs(gait) * .2 * (not side))); B[i] += (prev - B[i]) * .62
    beat = (1, .2, -1, 1, .2, -1)[h.i % 6] * (11 if h.act == 'walk' else 22) if side and h.act in ('walk', 'run') else 0; W = m.setdefault('W', [0.] * 5)
    for i in range(5): W[i] += ((W[i - 1] if i else beat) - W[i]) * .6     # each footfall runs through the crest from the nape to the hem
    m['f'] = m.get('f', 0) + ((1 if fo or up[0] <= t < up[1] else 0) * (fo or up[2]) - m.get('f', 0)) * .4
    m['run'] = m.get('run', 0) + ((side and h.act == 'run') - m.get('run', 0)) * .3; return m['s'], m['g'], m['f'], R, B, W, m['run']
def level_of(h): return h.level
def tufts(*T): return [grid(-(len(t.split('/')[0]) // 2), 0, t.replace('/', '\n')) for t in T]
CROWN = {4: tufts('w/k', 'w.w/kkk/.k.', 'w..w/kkwk/.kk.', 'w.w..w/kk.wkk/.kwkk./..kk..', 'u..u..u/kk.w.kk/.kkwkk./..kkk..', '..u...u../u.k.u.k.u/kkwkkkwkk/.kwkkkwk./.kkwkwkk./..kwkwk../...kkk...'),       # from behind: a tuft by how high it is
         5: tufts('r/k', 'r.r/kkk/.k.', 'r..r/kwkk/.kk.', 'r.r..r/kk.wkk/.kwkk./..kk..', 'r..r..r/kk.w.kk/.kkwkk./..kkk..', 'r...r...r/kk..w..kk/.kk.w.kk./..kkwkk../...kkk...', '..r..r..r../..r..r..r../r.kk.k.kk.r/rkkwkkkwkkr/.kkwkkkwkk./.kkkwkwkkk./..kkwkwkk../...kkkkk...')}
SIDE = tufts('.k', '.w/kk', 'u.u/kwk', '.u.../uw.u./wkkwu/kkkkk')      # from the front: behind his left shoulder
SPINE = {4: [(-2, -1), (-4, 1), (-5, 3), (-5, 5), (-6, 7)], 5: [(-2, -2), (-4, 1), (-5, 4), (-6, 7), (-7, 10)]}     # the ridge's root from the nape down, seen from the side
TALL = {4: ((2.6, 3, 2.4, 1.4, 0), (9, 8, 5.4, 2.4, 0)), 5: ((3, 3.8, 3, 2.2, 1), (11.4, 9.6, 6.2, 2.8, .6))}               # how high it is there, lying and standing: a boar's mane, high over the shoulders, gone at the hem
def crest(level, V, R, B, W):                        # one ridge, a dense brush: it lies along his back and stands up as a comb, the tips one ragged edge
    px = {}; at = lambda L, k: lerp(L[int(k)], L[min(4, int(k) + 1)], k % 1); big = level > 4; teeth = (6, 8)[level - 4]
    if V == 'right':
        X, Y = [x for x, _ in SPINE[level]], [y for _, y in SPINE[level]]
        def strand(k, share, tone):
            r, b, w = max(0, min(1.1, at(R, k))), max(-.4, at(B, k)), at(W, k); a = math.radians(180 - (lerp(lerp(70, 62, k / 4), lerp(66, 12, k / 4), min(1, r)) - b * 12 + w)); L = lerp(at(TALL[level][0], k), at(TALL[level][1], k), r) * lerp(1, share, min(1, r))
            for m in range(round(L * 2) + 1): px[round(at(X, k) + math.cos(a) * m / 2), round(at(Y, k) - math.sin(a) * m / 2)] = tone(L - m / 2, L, r)
        for i in range(60, -1, -1): strand(i / 15, .74, lambda d, L, r, i=i: 'w' if d < 1.4 + r and L > 1.5 and level > 4 and r < .3 else ('k', 'w', 'w', 'u')[i // 3 % 4] if r >= .3 and level > 4 and L - d > 1.5 else 'k')      # standing, single bristles are seen, brown in wine: a black oval was a beetle's shell
        for i in range(teeth - 1, -1, -1): strand(i / (teeth - 1) * 3.9, 1 if i % 2 else .84, lambda d, L, r, i=i: 'r' if level > 4 and d < lerp(1.2, 1.4, r) and (r < .3 or i < 5) else 'u' if level > 4 and r >= .3 and d < L * .5 else 'u' if d < 1.7 * r - .2 and level < 5 else 'w' if d < L * (.55 if level > 4 else .4) else 'k')
    elif V == 'up':                                  # rows from the nape to the waist or the hem, the lower one over the one above, each smaller
        rows = (4, 5)[level - 4]; T = CROWN[level]
        for j in range(rows):
            k = j / (rows - 1); r = max(0, at(R, k * 4)); q = T[max(0, min(len(T) - 1, round(lerp(3 - 3 * k, len(T) - 1 - (len(T) - 2) * k, r))))]; low_ = max(y for _, y in q); px.update(moved(q, round(at(B, k * 4) * .4), round(j * 2.2) + 2 - low_ - round((2.4 - j) * r if j < 2 else 0)))
    else:
        r = max(0, R[0]); T = SIDE[(r > .25) + (r > .5) + (r > .75)]; low_ = max(y for _, y in T); q = moved(T, -7, 1 - low_ - round(r)); px.update(q); px.update(mir(q))
        for x in range(-5, 5):                       # and the brush on his nape comes up over his hair
            u = x + .5; tooth = x % 3 == 1; top = round(-(5.5 + (6.6, 8.2)[big] * r) + abs(u) * .55 - (x == 1) + (0 if tooth else 1.6))
            for y in range(top, -4): px[round(x + u * .12 * r), y] = ('r' if big else 'u') if tooth and y < top + 1 + big else 'w' if y < top + 3 and not x % 2 else 'k'
    return px
TUMBLE = dict(right={1: 205, 2: 262, 3: 345, 4: 30, 5: 170, 6: 200, 7: 205}, down={1: 270, 2: 270, 3: 270, 4: 90, 5: 90, 6: 270, 7: 270}, up={1: 270, 2: 270, 3: 270, 4: 90, 5: 90, 6: 270, 7: 270})     # where his back points
def tumbled(px, part, V, i, level):              # in the roll the hide goes round with him: what was cape is hide, bristles stand off his back and trail behind the spin
    a0 = TUMBLE[V][i]; X = [x for x, _ in px]; Y = [y for _, y in px]; cx, cy, rx, ry = (min(X) + max(X)) / 2, (min(Y) + max(Y)) / 2, (max(X) - min(X)) / 2, (max(Y) - min(Y)) / 2; body, out = dict(px), {}
    half, n, L = ((38, 4, 3.4), (56, 5, 3.6), (66, 7, 6), (78, 8, 6.4))[level - 2]; half *= (.7 if i in (1, 6, 7) else 1) if V == 'right' else .42; n = n if V == 'right' else (n + 1) // 2; spin = 38 if V == 'right' else 0
    for (x, y), c in px.items():
        a = math.degrees(math.atan2((y - cy) / ry, (x - cx) / rx)); away = abs((a - a0 + 180) % 360 - 180); q = math.hypot((x - cx) / rx, (y - cy) / ry)
        if level > 2 and c != 'k' and part.get((x, y)) != 'face' and c not in 'oseW' and (part.get((x, y)) == 'cloth' or away < half * .8 and q > (.8, .66, .5)[level - 3]): body[x, y] = 'k' if (x * 2 + y) % 5 == 0 else 'w' if level > 4 and away > half * .6 else 'u'
        elif c == 's' and V != 'right': body[x, y] = 'u'
    q = {}
    for j in [i / 3 for i in range(3 * n - 2)] + list(range(n)):      # the same brush as on his back: dense, only its teeth stand out
        e = (j / (n - 1) - .5) * 2; a = a0 + e * half; r = math.radians(a); b = math.radians(a - spin); tooth = isinstance(j, int); l = L * (1 - .4 * abs(e)) * ((1, .8)[j % 2] if tooth else .6)
        for m in range(round(l * 2) + 1):
            d = l - m / 2; q[round(cx + math.cos(r) * (rx - 1.5) + math.cos(b) * m / 2), round(cy + math.sin(r) * (ry - 1.5) + math.sin(b) * m / 2)] = ('r' if level > 4 else 'u') if tooth and d < 1.5 else 'w' if d < 2.4 or level < 4 else 'k'
    return body, {q: c for q, c in ink(q).items() if q[1] <= 1}, {}
ROUND = ('down', 'left', 'up', 'right')
def faces(fr): return ROUND[(ROUND.index(fr.dir) + fr.i) % 4] if fr.act == 'spin' else fr.dir     # in the spin his frames turn through all four sides
def worn(h, fr, level, S):
    face = faces(fr); left = face == 'left'; V = 'right' if left else face; px, part = (mir(fr.px), mir(fr.part)) if left else (fr.px, fr.part)
    if fr.roll: return Look(*(mir(p) if left else p for p in tumbled(px, part, V, fr.i, level)))
    ax, ay = {'right': fr.head[1] - 7 if not left else -8 - fr.head[0], 'up': fr.head[0] + 5, 'down': fr.head[0] + 6}[V] , fr.head[2] + (9 if V == 'up' else 10)
    s, g, f, R, B, W, run = S; s = -s if left else s; body, behind, front = dict(px), {}, {}; low = lambda q: {p: 'k' if p[1] == 1 else c for p, c in q.items() if p[1] <= 1}
    lay = lambda q, into: into.update(low(moved(q, ax, ay)))
    lay(ink(laid(G[f'hide{level}_{V}'], s, g, f * (1.2 if level < 4 else .8), run)), front)
    top = moved(crest(level, V, R, B, W), ax + round(s * .3), ay) if level > 3 else {}; top = low({q: c for q, c in ink(top).items() if q in top or q not in front})
    (behind if V == 'down' else front).update(top)
    if V == 'right' and top:                         # no grass between the ridge, the hide and his head
        for _ in (0, 1): front.update({q: 'k' for q in {(x - 1, y) for x, y in front} if q not in front and q not in px and sum((q[0] + a, q[1] + b) in front or (q[0] + a, q[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 2})
    if level > 3 and V != 'up': lay(ink(moved(G[f'tusks{level}_{V}'], round(s * .4), 0)), front)
    hand = {q for q in px if part[q] == 'hand'}; hand |= {(x + a, y + b) for x, y in hand for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if part.get((x + a, y + b)) == 'ink'}
    if level > 2:                                    # his own cape is under the hide: where a blow throws it out it is hide too, only its edge still red
        for (x, y), c in px.items():
            if part[x, y] == 'cloth' and (x, y) not in front and (y > ay + 2 or V == 'right' and x < ax - 3) and (level > 3 or x < ax - 1 and y < ay + 6): body[x, y] = 'r' if px.get((x, y + 1), 'k') == 'k' else 'w' if c != 'r' else 'u'
    for q in [q for q in front if q in hand and V != 'up' or part.get(q) in ('hair', 'face') and (V != 'up' or q[1] < ay - 1 and (q not in top or q[1] < ay - 9)) and q[1] < ay + (V != 'up')]: del front[q]
    if V == 'down': front = {q: c for q, c in front.items() if q[1] >= ay or q not in px or q in hand}
    return Look(*(mir(p) if left else p for p in (body, behind, front)))
def dress(h, fr, level):
    S = spring(h, fr.head[2] + 10); mix = h.mem.get('mix'); new = worn(h, fr, level, S)
    if not mix: return new
    old = worn(h, fr, level - 1, S) if level > 2 else Look(dict(fr.px)); how, k = mix; ax, ay = fr.head[0] + 6, fr.head[2] + 10      # a level comes over him: from the nape down, or from the scarf outward
    on = lambda q: (q[1] - ay if how == 'down' else abs(q[0] - ax)) <= k
    return Look(*({**{q: c for q, c in a.items() if not on(q)}, **{q: c for q, c in b.items() if on(q)}} for a, b in ((old.body, new.body), (old.behind, new.behind), (old.front, new.front))))
# what falls: bristles, clods, turf: small, drawn, a dark side; they lie a moment and sink into the grass
def art(*T): return [{(x, y): c for y, r in enumerate(t.split('/')) for x, c in enumerate(r) if c != '.'} for t in T]
BITS = dict(bristle=art('uuw/.kk', '..u/.uk/wk.', 'uk/uk/wk', 'u../ku./.kw'), clod=art('uu./uww/.kk', '.uw/uwk/.k.', 'uw/uw/kk'), turf=art('lg./ggw/.wk', '.gl/wgg/.kw', 'gl/wg/kk'))
def shed(c, kind, x, y, up, n, power=1.2, way=0, wide=60, lift=1.3):
    for i in range(n):
        a = math.radians(way + ((i + .5) / n - .5) * wide + random.uniform(-8, 8)); v = power * random.uniform(.7, 1.1); _bit(c, BITS[kind], [x, y, max(1, up), math.cos(a) * v, math.sin(a) * v * .5, lift * random.uniform(.8, 1.2)])
def _bit(c, T, q):
    t0, k0, lie = c.t, random.randrange(4), [None]
    def d(sc, t):
        if lie[0] is None:
            q[0] += q[3]; q[1] += q[4]; q[2] += q[5]; q[5] -= .27; q[3] *= .98
            if q[2] <= 0: q[2] = 0; lie[0] = t if q[5] > -1.4 else None; q[5] *= -.35; q[3] *= .5; q[4] *= .5
        px = T[(k0 + ((lie[0] or t) - t0) // 3) % len(T)]; low = max(b for _, b in px); s = 0 if lie[0] is None else max(0, t - lie[0] - 3) * (low + 1) // 5
        if s <= low: sc.put(Cell({(a - 1, b - low + s): v for (a, b), v in px.items() if b + s <= low}), q[0], q[1], lift=q[2], shadow=False)
    c.each.append(d)
def torn(c, x, y, l, w, way=0, life=40, deep=True):    # the turf rooted up: a ragged furrow, earth in it, trodden grass at its rim
    X, Y, t0, px = round(x), round(y), c.t, {}; u, v = math.cos(math.radians(way)), math.sin(math.radians(way)) * .6
    for a in range(-math.ceil(l) - 2, math.ceil(l) + 3):
        for b in range(-math.ceil(l) - 2, math.ceil(l) + 3):
            p, q = a * u + b * v / .6, -a * v / .6 * .6 + b * u if abs(u) > .5 else a; r = math.hypot(p / l, q / w) + (soft(a * 1.3 + X, b * 1.9 + Y, 4) - .45) * 1.1
            if r < 1: px[a, b] = 'w' if deep and r < .55 else 'g'
    def d(sc, t):
        k = (t - t0 - life * .6) / (life * .4)
        if k < 1: sc.flat(Cell({q: c_ for q, c_ in px.items() if noise2(q[0] + X, q[1] + Y, 9) > k}), X, Y)
    c.each.append(d)
def stand_up(h, n, much, beat=1.0): h.mem['up'] = (h.t, h.t + n, much); h.mem['beat'] = beat

def live(c, h, level):
    if h.act != 'idle': h.mem['calm'] = h.t; return
    k = (h.t + h.phase0 * 5 - 12) % 74
    if h.t - h.mem.get('calm', -99) < 16 or h.t < h.mem.get('up', (0, 0))[1] + 12: return
    if k == 0:
        if level > 3: h.mem['rattle'] = h.t
        else: stand_up(h, 6, .7)
    if k == 9 and level != 3: shed(c, 'bristle', h.x + (-8 * h.f if h.dir in ('left', 'right') else random.choice((-9, 9))), h.y + 1, 9, 1, .35, 90, 180, .8)
def step(c, h, level, run):
    side = h.dir in ('left', 'right'); f = h.f if side else 0; k = h.mem['steps'] = h.mem.get('steps', 0) + 1; back = (180 if f > 0 else 0) if side else 270 if h.dir == 'down' else 90
    x, y = h.x - 5 * f + (0 if side else 4 * (-1) ** k), h.y + (1 if side else -2 if h.dir == 'down' else 2)
    if not run: return level > 4 and torn(c, x, y, 3.4, 1.8, 0, 26, False)
    if level > 3: torn(c, x - 2 * f, y, (4, 5.4)[level - 4], (1.8, 2.4)[level - 4], 0 if side else 90, 30, level > 4)
    if level > 2 and k % (0, 0, 0, 6, 5, 4)[level] == 1: shed(c, 'turf' if k % 8 == 1 else 'clod', x - 3 * f, y, 1, 1, 1.2, back, 40, 1.5)
    if k % 12 == 3: shed(c, 'bristle', h.x - 7 * f, h.y, 9, 1, .8, back, 40, .8)
def rolled(c, h, level):
    f = h.f; back = 180 if f > 0 else 0; shed(c, 'bristle', h.x - 4 * f, h.y, 9, 1, 1.1, back, 80, 1.3)
    stand_up(h, 12, .4, 0)           # out of the roll the ridge still stands and lies down from the nape on
    def on():
        for i in range(14):
            if level > 3 and i in (4, 8, 11): torn(c, h.x, h.y + 1, 4 + (level > 4), 2.2, 0, 34, level > 4)
            if level > 2 and i == 7: shed(c, 'turf', h.x - 3 * f, h.y + 1, 2, 1, 1.2, back, 60, 1.6)
            yield

    c.go(on())
def struck(c, h, level, move):
    big = move in ('heavy', 'heavy2'); a, b = LIGHT[move][1:3]; stand_up(h, (a + b) // 2 + (3 if big else 1), 1.1 if big else .8 if move == 'l3' else .42, .5 if big else .3)
    if big and level > 3:
        def dig():
            for i in range(a // 2):
                if i == a // 2 - 2 and move == 'heavy': torn(c, h.x - 5 * h.f, h.y + 1, 4 + (level > 4) * 1.5, 2.2, 0, 36)       # he digs in
                yield
        c.go(dig())
def landed(c, h, level, move, foe):
    big = move in ('l3', 'heavy', 'heavy2'); f = h.f; way = 0 if f > 0 else 180; h.mem['s'] = h.mem.get('s', 0) - (1.2 if big else .5)
    if big: shed(c, 'bristle', h.x - 6 * f, h.y, 12, 1, 1.7, 180 - way, 70, 1.5)
    if big and level > 2: shed(c, 'clod', foe.x - 2 * f, h.y + 2, 2, 1, 1.5, way, 40, 1.7); level > 3 and shed(c, 'turf', foe.x + 2 * f, h.y + 3, 2, 1, 1.9, way, 50, 1.9)
    if big and level > 3: torn(c, h.x + 17 * f, h.y + 3, (9, 13)[level - 4], (2.2, 3.4)[level - 4], 0, 32); c.jolt = max(c.jolt, level - 2)
def over_him(h, cell, dx, up, z=3): sc_ = lambda sc, m: (m.over.remove(sc_), sc.put(cell, m.x + dx, m.y, lift=up, shadow=False, z=z)); h.over.append(sc_)
def pose(h, act, i, dir): h.act, h.i, h.dir = act, i, dir
def rise(c, h, level):
    m = {}; h.set_level(level); m = h.mem
    if level == 2:                                   # bristles push out from under his scarf, from the throat outward; they stand, then lie
        for i in range(18):
            pose(h, 'chop' if 1 <= i < 6 else 'idle', 1, 'down'); m['mix'] = ('out', max(-1, (i - 3) * 1.5)); i == 5 and stand_up(h, 8, 1.2)
            if i in (6, 8, 10): shed(c, 'bristle', h.x + (-6, 6, 0)[i // 2 - 3], h.y + 2, 8, 1, .8, (180, 0, 90)[i // 2 - 3], 20, 1.2)
            yield
    elif level == 3:                                 # he swings the hide up from his side, round behind his head, and it falls on his shoulders
        hide = Cell(ink({(x, y - 4): v for (x, y), v in G['hide3_up'].items()})); m['mix'] = ('down', -40)
        for i in range(20):
            pose(h, 'chop', 0, 'down') if i < 8 else pose(h, 'chop', 2, 'down') if i < 12 else pose(h, 'idle', 0, 'down')
            if i < 9: k = EASE['both'](i / 8); q = rot(hide, 70 * (1 - k) ** 1.5); over_him(h, q, lerp(14, 0, k), 2 + 15 * math.sin(k * math.pi * .7), -.6)
            if i == 9: m['mix'] = None; stand_up(h, 5, 1.3); m['vg'] = 2.2; c.jolt = 2; c.dust(h.x - 7, h.y, 4, -1); c.dust(h.x + 7, h.y, 4, 1); shed(c, 'bristle', h.x, h.y + 2, 9, 2, 1.2, 90, 200, 1.4)
            yield
    elif level == 4:                                 # he turns his back: the black crest breaks through the hide row by row; then the tusks
        for i in range(22):
            pose(h, 'idle', 0, 'right' if i < 2 or 15 <= i < 17 else 'up' if i < 15 else 'down'); m['mix'] = ('down', -3 + (i - 3) * 1.7) if i < 11 else None; i == 3 and stand_up(h, 10, 1.1, .5)
            if i in (6, 9): shed(c, 'bristle', h.x + (7 if i == 6 else -7), h.y + 2, 8, 1, 1, 0 if i == 6 else 180, 30, 1.4)
            if i == 17: stand_up(h, 4, .9, .3); m['vg'] = 1.6
            yield
    else:                                            # from the side: the hide goes dark down his back, the crest stands row by row, higher than ever; he stamps, it falls and rattles
        for i in range(22):
            pose(h, 'chop' if 13 <= i < 17 else 'idle', 2 if i >= 13 else 0, 'right' if i < 19 else 'down'); m['mix'] = ('down', -4 + (i - 2) * 2) if i < 10 else None; i == 3 and stand_up(h, 10, 1.12, 1.3)
            if i == 13: c.jolt = 4; torn(c, h.x, h.y + 1, 12, 3.2, 0, 44); [shed(c, k, h.x + 8 * e, h.y + 2, 1, 1, 1.4, 0 if e > 0 else 180, 40, 1.8) for e, k in ((-1, 'clod'), (1, 'turf'))]; c.dust(h.x - 8, h.y, 5, -1); c.dust(h.x + 8, h.y, 5, 1); shed(c, 'bristle', h.x - 7, h.y, 10, 1, 1.2, 180, 60, 1.6)
            yield
        m['rattle'] = h.t
    h.act, h.i, h.dir = 'idle', 0, 'down'
