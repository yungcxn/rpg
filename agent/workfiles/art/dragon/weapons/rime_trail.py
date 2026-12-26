"""rime_trail: the way of the tines through the air, the one frame of a turn seen from the front, the antlers black on the white frame"""
import show
from rime_air import *

WAYS_ = {1: (0, 1), 2: (0, 4, 3), 3: (0, 2, 4, 6)}                 # the boughs whose ends leave a stroke
def swathe(me, name, n, w):
    """a stroke for each of a few tines: it begins at the tip and bends back along the way the tip came: the head goes ahead while the antlers come round it. thick and white at the tip, thin and blue at its torn end"""
    S = []
    def d(sc, t):
        q = me.ant; P = getattr(q, 'pen', None); L = me.level
        if P and P[-1] == t and (not S or S[-1][0][-1] != t): S.append((P, me.smearing))
        del S[:-7]; runs = []
        for (A, _), (B, on) in zip(S, S[1:]):
            if on and not through(me) and A[3] == B[3] and B[-1] - A[-1] == 1 and t - B[-1] < 5: runs.append((A, B))
        if not runs: return
        C, _ = bent(q.set, L); px = {}; old = t - runs[-1][1][-1]
        for j, i in enumerate(WAYS_[L]):
            if q.W['near'] is None or not q.bare and not q.half and q.W['near'][i] < .6: continue
            tip = C[i][-1]; way = []
            for A, B in runs:
                a, b = (Pen(p[0], p[1], p[2], p[3]).at(tip) for p in (A, B)); far = math.dist(a, b)
                if far < 8: continue
                m = math.ceil(far * 1.6); way += [Pen(lerp(A[0], B[0], u / m), lerp(A[1], B[1], u / m), lerp(A[2], B[2], u / m), B[3]).at(tip) for u in range(m)] + [b] * (B is runs[-1][1])
            N = len(way)
            if N < 14: continue
            cut0 = .1 + .3 * noise2(j, 3, S[0][0][-1]) + old * .2; w0 = (1.1, 1.5, 1.9)[L - 1] * (1, .75, .9, .6)[j] * (1 - .12 * old)
            for k, (x, y) in enumerate(way):
                s = (k + 1) / N
                if s < cut0: continue
                u = (s - cut0) / (1 - cut0); r = w0 * u ** .8 + .15
                if u < .35 and noise2(k // 7, j, 7) > .5 + u * 1.5: continue
                for a in range(-2, 3):
                    for b in range(-2, 3):
                        if math.hypot(a, b) <= max(.5, r): p = (math.floor(x + a + .5), math.floor(y + b + .5)); v = 'W' if u > .5 and b < 1 else 'y' if u > .28 else 'b'; px[p] = v if px.get(p) != 'W' else 'W'
        X = round(me.x); px and sc.put(Cell({(x - X, y - round(me.y)): v for (x, y), v in px.items() if y <= me.y + 3}, True), X, round(me.y), shadow=False, z=.45)
    return d
white0 = show.impact
def white(im):
    """the white frame: his antlers are ink like he, also when they have just left him"""
    out = white0(im); c = LAST[0]; q = getattr(c.me, 'ant', None); M = getattr(q, 'mask', None)
    if not M: return out
    o = out.load(); x0, y0, f, px, face = M; at = lambda x, y: (math.floor(x0 + .5) + f * x, math.floor(y0 + .5) + y); keep = {at(x, y) for x, y in face}
    A = {at(x, y) for x, y in px} - keep; inside = lambda q: 0 <= q[0] < im.width and 0 <= q[1] < im.height
    for q in {(x + a, y + b) for x, y in A for a in (-1, 0, 1) for b in (-1, 0, 1)} - keep: inside(q) and o.__setitem__(q, RGB['W'])         # a white rim parts them from who stands behind
    for q in A: inside(q) and o.__setitem__(q, RGB['k'])
    return out
def comes_round(q):
    """a turn that went from one side to the other in one frame: that one frame is seen from the front. only the picture: where he looks, for the play, stays"""
    me = q.me; draw = me.draw; was = [me.dir]
    def d(sc):
        w = me.dir; front = {w, was[0]} == {'left', 'right'}; was[0] = w
        if not front: return draw(sc)
        m = me.m; me.dir = 'down'; me.m = {k: lerp(v, me.rest[k], .65) if isinstance(v, (int, float)) and not isinstance(v, bool) else tuple(lerp(a, b, .65) for a, b in zip(v, me.rest[k])) if isinstance(v, tuple) else v for k, v in m.items()}      # half risen, else he is only a heap of ice
        try: draw(sc)
        finally: me.dir = w; me.m = m; me.cell()
    me.draw = d
