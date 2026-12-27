"""coal_c5: Sparks. No fire but a storm: he draws it out of the ground, his cracks fill from the feet up, ears and slabs rise, small arcs come thicker, and full he lets go in one stroke (GO): by the tail on four legs, down the arm on the wyvern, out of wings and jaws in the show"""
from coal import *
WEARS = ('black', 'violet', 'white')
WIDE = .15
SOOT = False
GONE = '~'                                                               # a tongue of the base's fire: taken away again in after()
GO = (19, 46, 82)
DARK = ('black', 'violet')
def since(t): return min((t - g) % LOOP for g in GO)
def charge(t):
    """0 empty, just let go, to 1 full"""
    ago = since(t); wait = min((g - t) % LOOP or LOOP for g in GO); return clamp((ago - 5) / max(1, ago + wait - 6))
def flash(q):
    """the light of a stroke: of a letting go, and of each later stroke of the show"""
    t = q.t % LOOP; ages = [since(t)] + [t - 58] * (t >= 58); return max(0, 1 - min(ages) / 4)
def zig(a, b, seed, amp=2., bow=0.):
    """the corners of a bolt from a to b: uneven, to and fro"""
    far = math.dist(a, b); n = max(6 if bow > 7 else 4 if bow > 3 else 2, round(far / (4.2 + far * .075))); m = math.dist(a, b) or 1; nx, ny = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; o = [a]
    for i in range(1, n):
        u = (i + (noise(i, seed, 1) - .5) * .7) / n; w = amp * (.55 + .9 * noise(i, seed, 2)) * (1 if (i + seed) % 2 else -1); o.append((mix(a[0], b[0], u) + nx * w, mix(a[1], b[1], u) + ny * w - bow * math.sin(math.pi * u)))
    return o + [b]
def track(P):
    o = []; [o.extend(arms.line(a, b)) for a, b in zip(P, P[1:])]; return list(dict.fromkeys(o))
def stroke(q, P, age, big=0, life=5):
    """a bolt of this age -> px: a white heart with a blue edge, thin and blue as it dies; big 1: a thick one"""
    if not 0 <= age < life: return {}
    T = track(P); k = age / life; o = {}; dark = q.coat in DARK; edge = 'b' if dark else 'n'
    if k > .75: T = T[len(T) // 3:]
    side = ((1, 0), (0, 1), (-1, 0), (0, -1)) if (big or not dark) and k < .7 else ((0, 1), (1, 0)) if k < .5 else ()
    for x, y in T:
        for a, b in side: o[x + a, y + b] = edge
    if big and k < .45:
        for x, y in T: o[x + 1, y] = 'y'
    o.update(dict.fromkeys(T, 'W' if k < .6 else 'y' if k < .8 else 'b')); return o
def frame(q):
    k = (q.t, q.lv, q.side, q.w)
    if getattr(q, 'at_', None) != k: q.at_ = k; q.was = {}; q.shut_ = False; q.full = charge(q.t % LOOP); q.fl = flash(q); q.top = {1: 27, 2: 40, 3: 40 if q.side else 44}[q.lv] + 10 * q.open
def keep(q, x, y, c):
    if not q.shut_: q.was[x, y] = c
    return c
def lining(q, x, y, u, v, c, far):
    frame(q)
    if q.lv > 1 and q.open > .5 and q.fl > .2: c = ('b' if c == 'M' else 'n') if q.coat in DARK else ('W' if c == 'M' else 'y')
    return keep(q, x, y, c)
def hide(q, x, y, c, part):
    frame(q)
    if part in ('plate', 'ear', 'thorn', 'fin') and q.coat in DARK and q.lv > 1: c = 'y' if c == 'A' and (q.full > .55 or q.fl > .2) else 'b' if c == 'B' and q.fl > .4 else c
    return keep(q, x, y, c)
def light(q, x, y, v, part):
    frame(q); dark = q.coat in DARK
    if part == 'flame': q.shut_ = True; return GONE
    if part == 'rim': return 'N'
    if part == 'vein': return 'C'
    if v < 0: return 'D'
    if q.fl > .4: return ('W' if q.lv > 1 else 'y') if dark else 'n'
    if q.fl > .1: return 'y' if dark else 'b'
    if q.glow > .5 and v > .3: return ('y' if v > .85 else 'b') if dark else 'n' if v > .7 else 'b'       # in the show they never go quite dark
    d = q.full * q.top * 1.1 + y                                         # how far below the line he is filled to
    return 'D' if d < 0 or q.full < .06 else ('y' if dark else 'n') if d < 5 else 'b'
def ears(px, q, rows, place, up, s=None, far=False, low=0.):
    frame(q); k = (q.full ** 2) * (.4 if q.side else .5) * (1 - up); shake = (q.t % 2) * 5 * (q.full > .8); return splinters(px, q, [(at, tuple(mix(a, b, k) - (shake if i == 0 else 0) for i, (a, b) in enumerate(zip(rest, risen))), risen) for at, rest, risen in rows], place, up, s, far, low)
def breath(px, q, P): pass
def ways(q, P):
    """where a small arc may jump on him: (from, to, bow)"""
    L = q.lv; n = len(P.back) - 1; top = lambda u: (P.back[round(u * n)][0], P.back[round(u * n)][1] - P.back[round(u * n)][2])
    if q.side:
        o = [(P.ears[0], P.brow, 6)]
        if L > 1: e = P.plates[-1][:2] if q.w or q.open > .3 else P.near.elbow; f = P.plates[0][:2] if q.open > .3 else P.near.tips[0]; o = [(P.brow, e, 7), (f, P.tail, -1), (e, f, 5), (P.brow, e, 6), (P.breast, (P.foot[0], P.foot[1] - 2), 0)]
    else:
        o = [(P.ears[0], P.ears[1], 7 + L)]
        if L > 1: o += [(P.near.elbow, (P.breast[0] - 2, P.breast[1]), 0), (P.ears[1], P.far.elbow, -2), (P.ears[0], P.ears[1], 7 + L), (P.ears[0], P.near.elbow, 2)]
    return o
SMALL = {1: (4, 14, 40, 47, 53, 59, 77), 2: (2, 9, 15, 29, 37, 42, 69, 77, 90), 3: (0, 5, 10, 14, 25, 31, 37, 42, 68, 73, 78, 90)}
def sets(q):
    """(frame, whose arm) of each letting go into the ground outside the show"""
    return ((19, 0), (32, 1), (82, 0)) if q.w else ((19, 0), (82, 0))
def ground(q, P, who):
    """the way the stroke takes over him into the ground, and where it goes in"""
    if q.w: a = (P.near, P.far)[who]; return [P.breast, a.shoulder, a.elbow, a.knuckle], (a.knuckle[0] + 1, 1)
    n = len(P.back) - 1; x = P.tail[0] + (-3 if q.side else 3)
    if q.side: return [P.ears[0], *[(P.back[round(u * n)][0], P.back[round(u * n)][1] - P.back[round(u * n)][2] * .8) for u in (.6, .3, .05)], P.tail, (x, 0)], (x, 1)
    return [P.breast, P.far.elbow, P.tail, (x, 0)], (x, 1)
def crooked(P, seed, amp):
    o = [P[0]]
    for i, (a, b) in enumerate(zip(P, P[1:])): o += zig(a, b, seed + i, amp)[1:]
    return o
def after(px, q, P):
    for p in [p for p, c in px.items() if c == GONE]:
        x, y = p
        if p in q.was: px[p] = q.was[p]
        elif any(e in q.was for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))): px[p] = 'k'
        else: del px[p]
    on = set(px); L = q.lv; t = q.t % LOOP; W = ways(q, P)
    for i, at in enumerate(SMALL[L]):
        age = (t - at) % LOOP; a, b, bow = W[i % len(W)]
        if age < 7: px.update(stroke(q, zig(a, b, i + 3 * (age // 4), 1.7, bow), age, 0, 7))
    if L > 1:
        for at, who in sets(q):
            if 0 <= t - at < 8: px.update({k: c for k, c in stroke(q, crooked(ground(q, P, who)[0], at + (t - at) // 4, 1.6), t - at, 1, 8).items() if k[1] < 2})
    if L > 1 and q.open > .5:                                             # the stroke runs out through the fingers of both wings
        for at in (46, 58):
            for j, arm_ in enumerate((P.far, P.near)):
                for i, tip in enumerate(arm_.tips[:L]):
                    age = t - at - i
                    if 0 <= age < 6 and not (q.side and j == 0 and L == 2): px.update({k: c for k, c in stroke(q, zig(arm_.knuckle, tip, at + i + 7 * j, 1.2), age, 0, 6).items() if k in px})
    links(px, q, P); spit(px, q, P); q.loose = {k: px.pop(k) for k in list(px) if k not in on}      # what flies is not his body: over() sets it, so his shadow stays his
def forked(a, b, seed, amp, L):
    """a bolt with its side branches -> [corners ..]"""
    T = zig(a, b, seed, amp); o = [T]; d = math.atan2(b[1] - a[1], b[0] - a[0])
    for i in range(1, len(T) - 1):
        if L > 1 and (i + seed) % 2 == 0: s = 1 if (i // 2 + seed) % 2 else -1; l = math.dist(a, b) * (.34 - .03 * i); e = (T[i][0] + math.cos(d + .75 * s) * l, T[i][1] + math.sin(d + .75 * s) * l); o.append(zig(T[i], e, seed + i, amp * .6))
    return o
def spit(px, q, P):
    """his breath: one forked bolt, struck three times, the last one new"""
    if not q.side: return
    L = q.lv; t = q.t % LOOP; a = rad(P.aim); x, y = P.mouth; long = (13, 24, 36)[L - 1]
    for at, seed in ((49, 4), (54, 4), (61, 9)):
        age = t - at
        if 0 <= age < 6:
            for i, B_ in enumerate(forked((x + 2, y), (x + math.cos(a) * long, y - math.sin(a) * long + 2), seed, (1.6, 2.4, 3)[L - 1], L)): o = stroke(q, B_, age, int(i == 0 and L > 1), 6); [px.setdefault(k, c) for k, c in o.items() if c != 'W']; px.update({k: c for k, c in o.items() if c == 'W'})
# ---- stones the charge lifts, strokes into the grass
STONE = [{(i, j): c for j, r in enumerate(g.split('/')) for i, c in enumerate(r) if c != '.'} for g in ('AB/BD', '.AB./ABCC/BCD.', '..A../.ABC./ABBCD/.CCD.')]
PALE = dict(A='W', B='y', C='b', D='n')
STONES = {1: ((-18, 7, 2), (15, 5, 0)), 2: ((-25, 12, 1), (21, 9, 2), (28, 17, 0), (-31, 5, 0)), 3: ((-33, 14, 1), (-42, 7, 0), (24, 5, 0), (32, 20, 2), (-25, 27, 2), (41, 10, 1))}
def height(q, i, h):
    """a stone's way: it lies, lifts with the charge, hangs and shakes, falls as he lets go"""
    t = q.t % LOOP; ago = since(t); show = 34 <= t < 46 or 46 <= t < 60; h *= 1.7 if show else 1
    if ago < 12: return max(0, h - .22 * ago * ago) if h - .22 * ago * ago > 0 else max(0, 1.6 * math.sin(math.pi * clamp((ago - math.sqrt(h / .22)) / 5)))
    k = clamp((charge(t) - .22 - .05 * (i % 3)) / .55); return h * k * k * (3 - 2 * k) + (math.sin(t * 1.3 + i * 2) * .7 if k > .9 else 0)
def place(q, i): x, h, n = STONES[q.lv][i]; x *= 1 if q.side else .92; return x + (3 if x > 0 else -3) * q.open * (q.lv - 1), height(q, i, h), n
def stones(put, q, front):
    for i in range(len(STONES[q.lv])):
        if (i % 2 == 0) != front: continue
        x, h, n = place(q, i); px = {}; lay(px, {(a - 2, b - n - 1): c if q.coat in DARK else PALE[c] for (a, b), c in STONE[n].items()}); put(px, x, 2 + i % 3 if front else -1 - i % 3, h)
LINK = {1: (), 2: ((16, 0), (43, 3)), 3: ((12, 3), (17, 4), (40, 4), (44, 3), (71, 0), (80, 3))}
def links(px, q, P):
    """just before he lets go it jumps over to the stones that hang round him"""
    for at, i in LINK[q.lv]:
        age = q.t % LOOP - at; i = {3: 0, 5: 1}.get(i, i) if q.side else i       # from the side only those behind him: before his face it is a horn
        if 0 <= age < 5:
            x, h, n = place(q, i); to = (x, (2 + i % 3 if i % 2 == 0 else -1 - i % 3) - h - 2 + lift(q)); a = min((*P.ears, *P.near.tips, *P.far.tips, P.tail), key=lambda p: math.dist(p[:2], to)); px.update({k: c for k, c in stroke(q, zig(a[:2], to, at, 1.8), age).items() if k not in px or c == 'W'})
def under(put, q, P):
    stones(put, q, False); bolts(put, q, P)
def over(put, q, P):
    stones(put, q, True); q.side or down(put, q, P); q.loose and air(put, q, q.loose, 0, 0)
def falls(q, P):
    """the strokes out of the wing ends into the ground: (frame, from, x on the ground)"""
    if q.lv < 3: return ()
    n, f = P.near.tips, P.far.tips; return ((46, n[1], n[1][0] - 5), (58, n[2], n[2][0] - 9)) if q.side else ((46, n[1], n[1][0] - 3), (47, f[1], f[1][0] + 3), (58, n[0], n[0][0] - 2), (59, f[0], f[0][0] + 2))
def bolts(put, q, P):
    t = q.t % LOOP; up = lift(q)
    for at, a, x in falls(q, P):
        if 0 <= t - at < 7:
            for i, B_ in enumerate(forked(a, (x, up), at + (t - at) // 4, 3.4, 3)): air(put, q, stroke(q, B_, t - at, int(i == 0), 7), 0, 0)
def down(put, q, P):
    """from the front he spits it into the grass before him"""
    t = q.t % LOOP; up = lift(q); x, y = P.mouth
    for at, seed in ((49, 4), (54, 4), (61, 9)):
        if 0 <= t - at < 6:
            for i, B_ in enumerate(forked((x, y - 1), (x + (3 if seed == 4 else -4), up + 3), seed, (1.6, 2.4, 3)[q.lv - 1], q.lv)): air(put, q, stroke(q, B_, t - at, int(i == 0 and q.lv > 1), 6), 0, 0)
def forks(q, age, seed):
    """a stroke runs out through the grass: crooked forks, new ones every third frame, then the burnt print they leave"""
    L = q.lv; o = {}; n = (3, 4, 5)[L - 1]; long = (6, 9, 13)[L - 1]
    if age >= 34: return o
    for i in range(n):
        s = seed + i * 5 + (min(age, 6) // 3) * 11; d = 2 * math.pi * (i + .6 * noise(s, 1)) / n + seed; l = long * (.6 + .5 * noise(s, 2)) * min(1, .5 + age / 4) * (1 if age < 9 else 1 - .8 * ease(age, 16, 34)); T = track(zig((0, 0), (math.cos(d) * l, math.sin(d) * l * .42), s, 1.3))
        o.update(dict.fromkeys(T, 'W' if age < 4 else 'y' if age < 7 else 'b' if age < 9 else 'g'))
    return o
def trace(q, age, seed): return forks(q, age, seed)
def flat(put, q, P):
    t = q.t % LOOP; hits = []
    if not q.w and q.lv > 1: hits += [(at, ground(q, P, 0)[1][0], 0) for at, _ in sets(q)]
    hits += [(at, x, 0) for at, a, x in falls(q, P)]
    if not q.side: hits += [(49, 3, 3), (61, -4, 3)]
    for at, x, y in hits:
        age = (t - at) % LOOP; o = forks(q, age, at)
        if o: put(o, x, y + 1)
