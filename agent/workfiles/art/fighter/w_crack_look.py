# w_crack_look.py: the look of Cracked Air as a clip, each level breaks more of the picture: 1 a line (Rift: a crack stays in the air, the crab
# walks into it and hangs), 2 a sheet (Slab: a pane of splinters taller than he, it comes down on the crab), 3 a hole (Fallen: the picture round
# the big one breaks in a star, night behind it, the piece with the foe on it tips out). white lines two px wide in the blow, dark after
from w_crack_plate import *
from w_crack_play import *
from w_crack_b import drop, tufts
def piece(a, c, snap, q, dx=0, dy=0, rot_=0, sx=1, sy=1, see=(0, 0), tone=CLEAR, rim=1, glint=None, hot=False):      # a piece of the picture turned about its middle, each way its own size: dark outline, lit upper edge, its thickness below
    cx, cy = centre(q); X, Y = XX - cx - dx, YY - cy - dy; s, o = math.sin(rot_), math.cos(rot_); U, V = (X * o + Y * s) / max(.05, sx) + cx, (-X * s + Y * o) / max(.05, sy) + cy; M = inside(q, U + .01, V + .013)
    if not M.any(): return M
    v = tone[snap[np.clip(np.round(V + see[1]).astype(int), 0, H - 1), np.clip(np.round(U + see[0]).astype(int), 0, W - 1)]]
    if glint is not None: w = U - cx + (V - cy) * .8 - glint; v = np.where((np.abs(w) < 1.8) | (np.abs(w - 5) < .7), GLINT[v], v)
    R = np.zeros_like(M)
    for j in range(1, rim + 1): R |= rolled(M, 0, j)
    R &= ~M; k = edge(M | R); a[k] = NUM['W' if hot else 'k']; a[R] = NUM['b']; a[M] = v[M]; a[M & (~rolled(M, 0, 1) | ~rolled(M, 1, 0))] = NUM['W']; c.lit |= M | R | k; return M
def at_(p, x, y, k=1): return [(x + u * k, y + v * k) for u, v in p]
class Rift:
    """level 1: one crack that stands in the air where the fist stopped"""
    MID = ((9, -34), (4, -23), (9, -19), (0, -7), (6, -2), (-3, 9), (2, 12), (-4, 24)); WIDE = (0, 4, 5, 8, 9, 6, 4, 0)
    ARMS = ((2, (17, -24), (24, -34)), (5, (-11, 13), (-14, 22)))
    def __init__(s, c, x, y): s.c, s.x, s.y, s.t0 = c, x, y, c.t; on(c, s.draw)
    def draw(s, a, t):
        k = t - s.t0; g = min(1, (k + 1.4) / 3); z = ease((k - 3) / 6) * (1 + .1 * math.sin(t * .16)); mid = at_(s.MID, s.x, s.y, g); arms = [[mid[i]] + at_(p, s.x, s.y, g) for i, *p in s.ARMS]
        if z > 0:                                    # the field right of it stands three px higher
            m = np.abs(YY - s.y + 5) < 21; xl = np.interp(YY, [p[1] for p in mid], [p[0] for p in mid]); m &= (XX > xl) & (XX < xl + 15 - np.abs(YY - s.y + 5) * .4); a[m] = rolled(a, 0, -round(3 * z))[m]
        if k < 5: [trace(a, q, 'W', w, s.c.lit) for q, w in [(mid, 3 if k < 3 else 2)] + [(q, 2) for q in arms]]; return
        for q in arms: trace(a, [(u + 1, v + 1) for u, v in q], 'W', 1, s.c.lit); trace(a, q, 'k', 1, s.c.lit); trace(a, q[:2], 'k', 2, s.c.lit)
        M = inside([(u - w * z * .5, v) for (u, v), w in zip(mid, s.WIDE)] + [(u + w * z * .5 + .6, v + 1.5) for (u, v), w in list(zip(mid, s.WIDE))[::-1]], XX, YY); [M.__setitem__((min(H - 1, max(0, v)), u), True) for u, v in dots(mid)]
        night(a, M, t, s.c.lit, seed=4, cloud=1.05); l, r = rolled(M, -1, 0) & ~M, rolled(M, 1, 0) & ~M; a[r] = NUM['n']; a[l] = NUM['W']; s.c.lit |= l | r
class Hung:
    """the crab in the crack: cut where it stands, its fore part five px higher, both off the ground; it kicks, it swings"""
    def __init__(s, c, R, f): s.c, s.R, s.f, s.t0 = c, R, f, c.t; f.hidden = True; f.grip = True; f.hits += 1; on(c, s.draw)
    def draw(s, a, t):
        k = t - s.t0; f = s.f; w = CRAB('walk'); q = w[t // (2 if k < 40 else 4) % len(w)]; q = q.flip() if f.f < 0 else q; X = s.R.x + 3; up = 5 * ease((k + 1) / 5) + math.sin(t * .22) * .8 * min(1, k / 9); e = (2 if k in (1, 2) else 0); y = f.y
        m = ((XX - X) / 11) ** 2 + ((YY - y - .5) / 2.6) ** 2 < 1; a[m & (a == NUM['l'])] = NUM['g']; L, F = {}, {}
        for (u, v), n in q.px.items(): d = u + (v + 9) * .42; (L if d < -.5 else F if d > .5 else {})[u, v] = 'W' if n != 'k' and abs(d) < 1.7 else n
        for part_, dx, dy in ((F, 5 + e, 1), (L, -4 - e, -6 - e)):
            for (u, v), n in ink(part_).items():
                x_, y_ = round(X + u + dx), round(y + v + dy - up)
                if 0 <= x_ < W and 0 <= y_ < H and n != '.': a[y_, x_] = NUM['W' if k < 2 and n != 'k' else n]; s.c.lit[y_, x_] = True
class Slab:
    """level 2: a pane of splinters, all from the place of his fist; hit twice it comes down on its far edge and goes to pieces there"""
    FALL = 9; V = dict(s=(-29, -14), a=(-40, 1), b=(-25, 2), c=(-9, 2), d=(4, 1), e=(-44, -23), f=(-35, -26), g=(-37, -42), h=(-28, -36), i=(-22, -59), j=(-14, -42), k=(0, -54), l=(1, -33), m=(8, -25), n=(3, -13), p=(-14, -20), q=(-20, -31))
    CUT = (('sab', 0), ('sbcp', 1), ('sea', 1), ('sfe', 0), ('spq', 2), ('sqhf', 0), ('pcdn', 0), ('qplj', 0), ('fhg', 1), ('qjih', 1), ('pnml', 1), ('jlk', 2))
    def __init__(s, c, x, y): s.c, s.x, s.y, s.t1, s.t2, s.snap = c, x, y, c.t, None, None; s.tri = [[s.V[k] for k in w] for w, _ in s.CUT]; s.off = [((7, 5), (-6, 3), (5, -7), (8, 2))[i % 4] for i in range(len(s.tri))]; s.TONE = [(CLEAR, SKY, LEAN)[k] for _, k in s.CUT]; on(c, s.draw)
    def again(s): s.t2 = s.c.t
    def ang(s): u = 0 if s.t2 is None else s.c.t - s.t2 - 4; return 0 if u < 0 else 1.5 * min(1, u / s.FALL) ** 2.1
    def way(s, p, A): return s.x + p[0] * math.cos(A) - p[1] * math.sin(A) + 2, s.y + p[0] * math.sin(A) * .25 + p[1] * math.cos(A)
    def polys(s): A = s.ang(); return [[s.way(p, A) for p in q] for q in s.tri]
    def draw(s, a, t):
        k = t - s.t1; j = -1 if s.t2 is None else t - s.t2
        if s.snap is None: s.snap = nums(s.c.sc.ground)
        if j >= 4 + s.FALL: s.c.front.remove(s.draw); return
        n = len(s.tri); hot = k < 4 or 0 <= j < 4; Q = [inset(q, .9) for q in s.polys()] if j >= 0 else s.polys(); I = np.full((H, W), -1); kick = (2, 3, 2, 1)[j] if 0 <= j < 4 else 0
        for i, q in enumerate(Q):
            if i > (k + 1) * n / 3: continue
            I[inside([(u + kick, v) for u, v in q], XX + .01, YY + .013)] = i
        for i in range(n):
            m = I == i
            if m.any(): o = s.off[i]; v = s.TONE[i][rolled(s.snap, *o)]; g = (XX + YY * .8 - t * 2.2 + i * 17) % 60; a[m] = np.where((g < 4) | (g > 6) & (g < 8), GLINT[v], v)[m]
        M = I >= 0
        if j >= 0: O = M | rolled(M, 1, 0) & rolled(M, -1, 0) | rolled(M, 0, 1) & rolled(M, 0, -1) | rolled(M, 1, 0) & rolled(M, 0, -1); a[O & ~M] = NUM['W' if hot else 'k']; M = O; I = np.where(M & (I < 0), 99, I)
        e = ((I != rolled(I, -1, 0)) | (I != rolled(I, 0, -1))) & M & rolled(M, -1, 0) & rolled(M, 0, -1); R = (rolled(M, 1, 0) | rolled(M, 1, 1) | rolled(M, 2, 1)) & ~M; o = edge(M | R); a[R] = NUM['b']; a[o] = NUM['k']; a[M & (~rolled(M, 0, 1) | ~rolled(M, 1, 0))] = NUM['W']
        if hot: a[(e | rolled(e, 1, 0)) & M] = NUM['W']; a[rolled(e, 2, 1) & M & ~e & ~rolled(e, 1, 0)] = NUM['n']
        else: a[e] = NUM['k']; a[rolled(e, 1, 1) & M & ~e] = NUM['W']
        s.c.lit |= M | R | o
FACET = table(W='y', y='b', b='n', l='g', g='n')
class Shower:
    """the pieces of a pane go up off the ground, turn edge on and come down small; the long ones stay in the turf (stay: x, y, width, height, slant, frame it lands)"""
    def __init__(s, c, Q, x, y, stay=(), seed=3, tones=(SKY, CLEAR), n=24, power=2.5):
        s.c, s.Q, s.t0, s.stay, s.n, s.y, s.snap, s.tones = c, Q, c.t, stay, n, y, nums(c.sc.ground), tones; r = random.Random(seed); s.v = [((centre(q)[0] - x) * .05 + r.uniform(-1, 1.6), -power * r.uniform(.5, 1.2), r.uniform(-.2, .2), r.uniform(.2, .4)) for q in Q]; on(c, s.draw); on(c, s.stood, True); s.b = nums(c.sc.ground)
    def draw(s, a, t):
        k = t - s.t0
        if k >= s.n: s.c.front.remove(s.draw); return
        for i, (q, (vx, vy, w, f)) in enumerate(zip(s.Q, s.v)):
            z = 1 - (k / s.n) ** 1.5; dy = vy * k + .16 * k * k
            if z > .15 and centre(q)[1] + dy < s.y + 7: piece(a, s.c, s.snap, q, vx * k, dy, w * k, z * .9, z * max(.2, abs(math.sin(k * f + .3))), s.v[i][2:], s.tones[i % len(s.tones)], 1, (k * 5 + i * 9) % 50 - 25)
    def stood(s, a, t):
        k = t - s.t0
        for i, (x, y, w, h, sl, late) in enumerate(s.stay):
            u = k - late
            if u < -2: continue
            up = 0 if u >= 0 else -u * 7; tw = math.exp(-u / 3) * math.sin(u * 2.4) * 2 if u >= 0 else 0; q = [(x - w * .45, y + 1 - up), (x - w * .5 + sl * .55, y - h * .55 - up), (x + sl + tw, y - h - up), (x + w * .5 + sl * .4, y - h * .4 - up), (x + w * .4, y + 2 - up)]
            m = ((XX - x + sl * .2) / (w * .9)) ** 2 + ((YY - y - 1) / 2.6) ** 2 < 1; a[m & (a == NUM['l'])] = NUM['g']; piece(a, s.c, s.b, q, see=(6, -4), tone=SKY if i % 2 == 0 else CLEAR, rim=0, glint=(t * 1.2 + i * 40) % 110 - 40)
            m = inside([q[2], ((q[0][0] + q[4][0]) / 2 + 1, y), q[4], q[3]], XX, YY); a[m] = FACET[a[m]]
            if u >= 0:
                for j in range(-w // 2 - 2, w // 2 + 3): X = min(W - 1, max(0, round(x + j))); Y = round(y) + (j * 7 % 3) - 1; a[Y:Y + 1, X] = NUM['n']; a[Y + 1:Y + 3, X] = NUM['g']; a[Y + 3:Y + 5, X] = s.b[Y + 3:Y + 5, X]
            if u == 0: s.c.shake(3)
class Fallen:
    """level 3: from the fist one crack runs to the star; its plates jump out of place, go, night; the middle one hangs with the foe on it, tips over and falls in; the hole shuts"""
    MID = ((-21, -20), (3, -27), (22, -15), (20, 13), (3, 23), (-18, 16)); VAL = ((-26, -25), (4, -34), (28, -20), (26, 17), (4, 30), (-23, 21))
    GO, DROP, SHUT, END = 12, 19, 43, 57
    def __init__(s, c, x, y, f, seed=4):
        s.c, s.x, s.y, s.f, s.t0, s.snap = c, x, y, f, c.t, None; r = random.Random(seed); at = lambda p: (x + p[0], y + p[1]); n = len(s.MID); s.mid = [at(p) for p in s.MID]; s.out = []; s.q = []
        for i in range(n): p, q = s.MID[i], s.MID[(i + 1) % n]; g = r.uniform(.35, .65); m = (p[0] + (q[0] - p[0]) * g, p[1] + (q[1] - p[1]) * g); s.q += [[at(p), at(s.VAL[i]), at(s.TIP2(i)), at(m)], [at(m), at(s.TIP2(i)), at(s.VAL[(i + 1) % n]), at(q)]]; s.out += [at(s.VAL[i]), at(s.TIP2(i))]
        s.off = [(r.choice((-1, 1)) * r.uniform(3, 5), r.choice((-1, 1)) * r.uniform(2, 4)) for _ in s.q]; s.jump = [(r.uniform(-1.4, 1.4), r.uniform(-1.4, 1.4), r.uniform(-.07, .07)) for _ in s.q]; s.w = [r.uniform(-.13, .13) for _ in s.q]; f.z = 1600; f.tint = {q: 'k' for q in LET[1:]}; f.shake = True; s.late = [abs((i - 11 + 6) % 12 - 6) * .7 for i in range(12)]; f.stunned = 99; f.way = None; on(c, s.draw)
    def TIP2(s, i): return ((-13, -52), (39, -46), (60, -7), (19, 45), (-29, 38), (-37, 5))[i]
    def seam(s, a, t):                               # what stays where the hole shut: a thin crack in the turf, the grass before it does not fit on
        X, Y = s.x + 2, s.f.y; q = [(X + u, Y + v) for u, v in ((-31, 1), (-21, -2), (-14, 3), (-3, -1), (4, 4), (15, 0), (21, 3), (35, -1))]; w = (0, 2.5, 3, 3, 4.5, 2.5, 2, 0); yl = np.interp(XX[0], [p[0] for p in q], [p[1] for p in q]); m = (YY > yl) & (YY < yl + 12 - np.abs(XX - X) * .25) & (np.abs(XX - X) < 30); a[m] = rolled(a, 5, 0)[m]
        for p in ([q[2], (X - 18, Y + 8), (X - 25, Y + 10)], [q[4], (X + 9, Y + 9), (X + 8, Y + 13)], [q[5], (X + 19, Y - 5), (X + 27, Y - 7)]): trace(a, [(u + 1, v + 1) for u, v in p], 'W', 1, s.c.lit); trace(a, p, 'k', 1, s.c.lit)
        M = inside(q + [(u, v + e) for (u, v), e in list(zip(q, w))[::-1]], XX, YY); [M.__setitem__((min(H - 1, v), min(W - 1, u)), True) for u, v in dots(q)]; a[M] = NUM['k']; a[M & (STAR > .97)] = NUM['y']; lo = rolled(M, 0, 1) & ~M; a[lo] = NUM['W']; s.c.lit |= M | lo
    def pic(s, k):                                   # the field with the foe on it, he is cut too: above the line three px off
        b = s.snap.copy(); f = s.f; w = BANG('hurt'); q = w[k // 3 % len(w)]; q = q.flip() if f.f < 0 else q
        for (u, v), n in ink(q.px).items():
            d = 3 if v + u * .5 < -13 else 0; X, Y = round(f.x + u + d), round(f.y + v)
            if 0 <= X < W and 0 <= Y < H and n != '.': b[Y, X] = NUM[n]
        return b
    def runs(s, a, k):                               # each point of the star runs on into the field as a hairline
        z = min(1, (k - 1) / 3) * (1 if k < s.SHUT else max(0, 1 - (k - s.SHUT) / 5))
        for i in range(5): u, v = s.TIP2(i); d = math.hypot(u, v); L = (15, 11, 9, 14, 19)[i] * z; e = (-1) ** i * .3; q = jag(s.x + u, s.y + v, s.x + u + (u / d - v / d * e) * L, s.y + v + (v / d + u / d * e) * L, .4, i + 3, 5); trace(a, [(X + 1, Y) for X, Y in q], 'W', 1, s.c.lit); trace(a, q, 'k', 1, s.c.lit)
    def draw(s, a, t):
        k = t - s.t0; c = s.c; x, y = s.x, s.y
        if k >= s.END: c.front.remove(s.draw); return
        if s.snap is None: s.snap = nums(c.sc.ground)
        if k == s.SHUT + 8: on(c, s.seam, True)
        if k < 2:                                    # the lines run out from the point at his fist, thick
            p0 = s.out[-1]; S = [(x - 6, y + 1), *s.out]; z = (.72, 1.12)[k]; M = np.zeros((H, W), bool)
            for n, q in enumerate(s.out):            # needles from one point behind him, long and short, a thick one back to the fist
                l = z if n % 2 else z * 1.15; u, v = (q[0] - x + 4) * l, (q[1] - y) * l; d = math.hypot(u, v); w = (3.2, 2.2)[k] * (1.2 if n % 2 else .8); M |= inside([(x - 4 - v / d * w, y + u / d * w), (x - 4 + u, y + v), (x - 4 + v / d * w, y - u / d * w)], XX, YY)
            M |= inside([(p0[0] - 6, p0[1] - 1), (x, y - 5), (x, y + 5)], XX, YY); r = rolled(M, 1, 1) & ~M; a[r] = NUM['n']; a[M] = NUM['W']; c.lit |= M | r
            return
        s.runs(a, k); s.f.hidden = True; pic = s.pic(k); all_ = s.q + [s.mid]; O = inside(s.out, XX + .01, YY + .013)
        if k < s.GO:                                 # broken, still there: white gaps, then night in them
            hot = k < 5; z = 1 if k > 2 else 1.5; a[O] = NUM['W' if hot else 'k']; c.lit |= O; e = edge(O); a[e] = NUM['W' if hot else 'k']; c.lit |= e
            for i, q in enumerate(all_): j = s.jump[i] if i < 12 else (0, 0, 0); o = s.off[i] if i < 12 else (0, 0); plate(a, c, pic, inset(q, .9 + .06 * max(0, k - 5)), j[0] * z, j[1] * z, j[2] * z, see=o, tone=(LEAN if i % 5 == 1 else SKY if i in (3, 8) else CLEAR), white=not hot, glint=(k * 9 + i * 13) % 90 - 45)
            return
        z = 1 if k < s.SHUT else max(0, 1 - ((k - s.SHUT + 1) / (s.END - s.SHUT)) ** 1.35); m = inside(at_([(u - x, v - y) for u, v in s.out], x, y) if z == 1 else [(x + (u - x) * (.62 + .38 * z), y + (v - y) * z + (1 - z) * (s.f.y - y)) for u, v in s.out], XX, YY); night(a, m, t, c.lit, seed=8, cloud=.82); r = m & ~rolled(m, 0, 2); e = edge(m); a[e] = NUM['W']; a[r] = NUM['b']; c.lit |= e
        if z < .22: a[m] = NUM['W']
        for i, q in enumerate(s.q):
            u = k - s.GO - s.late[i]
            if u > 24: continue
            u_ = max(0, u); X, Y = centre(q); d = math.hypot(X - x, Y - y) + 1; j = s.jump[i]; size = max(0, 1 - (u_ / 25) ** 1.5)
            if size > .12: piece(a, c, s.snap, inset(q, 1), j[0] + (X - x) / d * 1.5 * u_, j[1] + (Y - y) / d * 1.1 * u_ + .11 * u_ * u_, j[2] + s.w[i] * u_, size, size * max(.25, abs(math.cos(u_ * .17))), s.off[i], (LEAN if i % 5 == 1 else SKY if i in (3, 8) else CLEAR), 1 if u > 0 else 0, (k * 6 + i * 13) % 90 - 45)
        u = k - s.DROP
        if u < 22:                                   # the middle one: it leans, hangs on its lower edge, goes over
            v = max(0, u); e = (v / 22) ** 2; size = 1 - .82 * e; piece(a, c, pic, inset(s.mid, 1), -2 * math.sin(v * .5) * (v < 8) + 9 * e, 1.0 * v * .3 + 26 * e, .1 * math.sin(v * .7) * (v < 9) + 1.5 * e, size, size * (1 - .5 * e), tone=CLEAR, rim=2, glint=(k * 5) % 110 - 55)
        elif u < 26: spot(a, c, x + 9, y + 32, 4 - (u - 22))
class Knuckles(Glass):                               # at rest, twice what the clips of a b c wear: 1 a crack stands on the fist, runs up, goes out; 2 long splinters in the wraps
    def hand(s, at, ang, which, man):
        out = super().hand(at, ang, which, man); t = s.c.t if s.c else 0; x, y = math.floor(at[0]), math.floor(at[1])
        if s.level == 1 and which:
            k = t % 30; q = ((2, 0), (3, -1), (3, -2), (5, -3), (5, -4), (4, -5), (6, -6), (7, -7), (7, -8), (9, -9))
            for i, (u, v) in enumerate(q):
                if 0 <= k - i < 13: out[x + u + 1, y + v] = 'k'; out[x + u, y + v] = 'W'
        if s.level == 2: out.update(s.long(at, which, t))
        return out
    def long(s, at, which, t):
        out = {}; x, y = at; hot = t // 6 % 8 == which * 4
        for dx, l, g in ((1, 10, -.95), (-1.5, 7, -2.0)):
            for j in range(1, l + 1):
                X, Y = round(x + dx + math.cos(g) * j), round(y + math.sin(g) * j); out[X, Y] = 'W' if hot or j > l - 3 else 'y'
                if j < l * .6: out[X + 1, Y] = 'W' if hot else 'b'
        return {**{(p + d, q + f): 'k' for p, q in out for d, f in N4 if (p + d, q + f) not in out}, **out}
LOOSE = ((0, 18, -15, .34, 0, ((-5, 2), (2, -12), (5, 0), (0, 7))), (0, 24, -5, .22, 1, ((-6, -5), (4, -9), (5, 2), (-1, 12))), (0, 15, 0, .15, 0, ((-4, -3), (3, -5), (1, 6))), (1, -16, -12, .26, 1, ((-4, -10), (4, -4), (2, 7), (-4, 3))), (1, -22, -2, .17, 0, ((-4, 1), (3, -8), (4, 4))))      # look 3: loose glass before each fist (which, its place at rest, how late it follows, night in it)
def look():
    c = Air(seed=5); tufts(c, (32, 32), (48, 32), (48, 16), (64, 96), (80, 80), (96, 96), (144, 48), (160, 64), (176, 48), (144, 80), (176, 80), (160, 16), (144, 16), (192, 32), (80, 48))
    A, B, C = (Lad(c, x, y, l, Knuckles(l)) for x, y, l in ((20, 41, 1), (28, 104, 2), (108, 70, 3))); bits = Bits(c)
    for m in (A, B, C): m.gear.c = c; m.bits = bits; c.lamp[id(m)] = lambda m=m: (m.x + 6, m.y - 8, 30)
    T1, T2, T3 = 3, 36, 82; S = NS(rift=None, hung=None, slab=None, big=None)
    one = crab(c, 88, A.y + 2, lambda: (20, A.y + 2), 1.15); two = crab(c, 150, B.y, lambda: (101, B.y), .9); three = big(c, 208, C.y + 2, lambda: (169, C.y + 2), .5)
    def watch(sc, t):
        if S.rift and not S.hung and one.x <= S.rift.x + 6: S.hung = Hung(c, S.rift, one); c.shake(3); bits.spray(S.rift.x + 3, one.y - 9, one.y, 9, 180, 220, 2.2, 1.4, .3)
        if S.hung and t % 26 == 0 and t < 140: bits.spray(S.rift.x + 4, one.y - 10, one.y, 2, -90, 120, 1.0, .9, 0)
    c.each.append(watch)
    loose = [NS(x=C.x + q[1], y=C.y + q[2], u=0, v=0) for q in LOOSE]
    def fists(a, t):
        sky = a.copy(); night(sky, np.ones_like(sky, bool), t, seed=11, cloud=.8)
        for n, ((i, dx, dy, late, dark, p), q) in enumerate(zip(LOOSE, loose)):
            h = C.man().handat[1 - i]; w = (C.x + dx, C.y + dy) if C.calm else (C.x + h[0] + dx * .5, C.y + h[1] + (dy + 7) * .8); q.u = (q.u + (w[0] - q.x) * late) * .66; q.v = (q.v + (w[1] + math.sin(t * .13 + n * 2) * 2 - q.y) * late) * .66; q.x += q.u; q.y += q.v; g = math.sin(t * .08 + n * 1.7) * .25 + q.u * .09
            shard(a, c, moved(p, q.x, q.y), a, 0, 0, g, deep=1, band=None, see=sky) if dark else shard(a, c, moved(p, q.x, q.y), a, 0, 0, g, deep=1, face=None, band=None)
    on(c, fists)
    def h1(x, y): S.rift = Rift(c, x + 9, y); c.lay(lambda a, k: star_hit(a, c, x + 5, y, k, .8, 3), 5); bits.spray(x + 6, y, A.y, 10, 0, 160, 2.6, 1.2, .4); c.shake(3)
    def h2(x, y): S.slab = Slab(c, x + 37, B.y - 1); c.lay(lambda a, k: star_hit(a, c, x + 4, y, k, .8, 5), 5); bits.spray(x + 4, y, B.y, 10, 0, 130, 2.6, 1.2, .3); c.shake(4)
    def h2b(x, y):
        S.slab.again(); c.lay(lambda a, k: star_hit(a, c, x + 4, y, k, 1.1, 7), 5); bits.spray(x + 4, y, B.y, 14, 0, 150, 3.2, 1.4, .3); c.shake(5)
        def down():
            yield from wait(3 + S.slab.FALL); x_, y_ = two.x, two.y; Q = [at_([(u - centre(o)[0], v - centre(o)[1]) for u, v in o], centre(q)[0], centre(q)[1] - 3, .8) for q, o in zip(S.slab.polys(), S.slab.tri)]; two.flash = 2; c.shake(8); c.ringout(x_, y_, 62, 9, 'W'); c.turf(x_, y_, 8, 2.8); bits.spray(x_, y_ - 6, y_, 26, -90, 190, 3.6, 1.9, .5); two.x -= 11; drop(c, two, 8, (39, 3, 40), 1.2)
            Shower(c, Q, x_, y_, ((x_ + 6, y_ - 1, 11, 31, 7, 5), (x_ - 27, y_ - 4, 7, 12, -5, 10), (x_ + 17, y_ - 5, 7, 14, 6, 8)), 5)
        c.go(down())
    def h3(x, y): S.big = Fallen(c, x + 39, y - 5, three); c.want = .75; c.white(1, 5); c.lay(lambda a, k: star_hit(a, c, x + 5, y, k, 1.3, 7), 5); bits.spray(x + 6, y, C.y, 18, 0, 150, 3.6, 1.5, .3); c.shake(9)
    def play1(): yield from me_(A); yield from blow(A, 'wind', 5, 'jab', 4, 1, h1, 7, 'f', 1.4); yield from A.play(Key(P['guard'], 6, -4, 'both')); yield from A.settle(7); yield from A.stand(200)
    def me_(m): yield from m.stand({id(A): T1, id(B): T2, id(C): T3}[id(m)])
    def play2():
        yield from me_(B); B.flare = .3; yield from blow(B, 'wind', 6, 'jab', 4, 1, h2, 4, 'f', 1.4); yield from blow(B, P['wind'].but(lean=-.3), 5, 'cross', 4, 0, h2b, 8, 'n', 2.2); yield from B.play(Key(P['guard'], 5)); yield from B.keep(5, P['guard']); B.flare = 0; yield from B.play(Key(P['guard'], 5, -5, 'both')); yield from B.settle(7); yield from B.stand(200)
    def play3():
        yield from me_(C); c.want = .4; C.flare = .5; yield from C.play(Key(P['wind'].but(lean=-.35, sink=2), 7, how='both')); C.flare = 1; yield from C.keep(3, tremble=1); C.gust = (-3, .6); yield from C.play(Key(P['cross'].but(lean=.55), 2, 6, 'snap', smear='n')); h3(*C.hand(0)); yield from C.keep(12)
        def pull(i): C.gust = (.9, .35)
        yield from C.keep(6, fn=pull); yield from C.play(Key(P['guard'], 8, 0, 'both')); yield from C.keep(14, P['guard'], pull); C.flare = .4; c.want = .3; yield from C.keep(6, P['guard']); c.want = 0; C.flare = 0; yield from C.play(Key(P['guard'], 5, -6, 'both')); yield from C.settle(8); yield from C.stand(200)
    def words():
        keys.say('1: the crack stays in the air'); yield from wait(T1); keys.tap('light'); yield from wait(T2 - T1); keys.say('2: the whole pane comes down'); keys.tap('light'); yield from wait(13); keys.tap('light'); yield from wait(T3 - T2 - 13); keys.say('3: he breaks the picture'); keys.tap('heavy')
    return c.film(play1(), play2(), play3(), words(), n=170)
