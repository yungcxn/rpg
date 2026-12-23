"""the bridge set: red bow, moon bridge, crooked planks, felled giant (format.txt).
the drawing code comes from agent/scratch/world/tiles (solid.py, bridges.py, bridges3.py), what a
repeat changes is marked 'repeat:'. python3 bridge.py makes png, height png and txt, then checks
(state 2026-12-23: the check, both ramps and the giant from south to north are not built yet, see
agent/scratch/world/cut/bridge/left.txt)."""
import numpy as np

NAMES = 'clear ink wine navy red rust green orange lime sand purple blue pink sky peach snow'.split()
RGB = [0x000000, 0x0a080d, 0x4d2536, 0x373461, 0xd41c3d, 0x9e5252, 0x3f9e59, 0xf2825c, 0x88c44d,
       0xffc76e, 0x782c96, 0x4854a8, 0xd4689a, 0x7199d9, 0xf7aaa8, 0xdfe9f5]
C = {n: i for i, n in enumerate(NAMES)}
DOWN = np.array([0, 1, 1, 1, 2, 2, 3, 5, 6, 7, 2, 3, 10, 11, 12, 13])  # the game's shade ramp
GLYPH = dict(zip('.kwnrugolspbiyeW', range(16)))


def grid(text):
    rows = text.strip('\n').split('\n')
    w = max(map(len, rows))
    return np.array([[GLYPH[c] for c in r.ljust(w, '.')] for r in rows], np.uint8)


def grow(m, n=1):
    for _ in range(n):
        p = np.pad(m, 1)
        m = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return m


AROUND = ((1, 0), (-1, 0), (1, 1), (-1, 1))
SUN = np.array([-.52, .28, .81])
STEP = .5


def light(Z, m):
    zz = np.where(m > 0, Z, np.nan)
    gx, gy = (np.clip(np.nan_to_num((np.roll(zz, -1, a)-np.roll(zz, 1, a))/2), -3, 3)
              for a in (1, 0))
    n = np.stack([-gx, -gy, 1+gy])
    n = n/np.sqrt((n**2).sum(0)+1e-9)
    return np.clip((n*SUN[:, None, None]).sum(0), 0, 1)


class Cam:
    """the one camera: screen y = Y - z; keeps colour and height a px"""
    def __init__(s, h, w):
        s.im, s.z = np.zeros((h, w), np.uint8), np.zeros((h, w))
        s.h, s.w = h, w
        s.yy, s.xx = np.mgrid[0:h, 0:w]

    def solid(s, fn, zmax, paint, jump=4, zmin=0):
        """fn(x, Y, z) -> part numbers, 0 is air; ink round it and where it steps back"""
        m, Z = np.zeros(s.im.shape, int), np.full(s.im.shape, -99.)
        for z in np.arange(zmax, zmin-STEP/2, -STEP):
            q = fn(s.xx+.5, s.yy+.5+z, z)
            hit = (m == 0) & (q > 0)
            m[hit], Z[hit] = q[hit], z
        on = (m > 0) & (Z >= s.z-.01)
        s.lum = light(Z, m)
        s.im[on] = paint(m, s.xx+.5, s.yy+.5+Z, Z)[on]
        far = np.zeros_like(on)
        for d, ax in AROUND:
            far |= on & np.roll(on, d, ax) & (np.roll(Z, d, ax)-Z > jump)
        s.im[far] = C['ink']
        new = np.where(on, Z, s.z)
        o = grow(on) & ~on
        near_z = np.max([np.roll(np.where(on, Z, -99), d, ax) for d, ax in AROUND], 0)
        o &= near_z+.6 >= s.z
        s.im[o] = C['ink']
        new[o] = np.maximum(new[o], near_z[o])
        s.z, s.m = new, np.where(on, m, 0)
        return m, Z, on

    def stand(s, a, x, Y, z=0):
        """a sprite upright at (x, Y) on height z, hidden where something nearer covers it"""
        a = a[:np.flatnonzero(a.any(1))[-1]+1]
        h, w = a.shape
        X, T = int(round(x-w/2)), int(round(Y-z))-h+1
        for j in range(max(0, -T), min(h, s.h-T)):
            for i in range(max(0, -X), min(w, s.w-X)):
                zz = Y-(T+j)
                if a[j, i] and zz >= s.z[T+j, X+i]-1.5:
                    s.im[T+j, X+i], s.z[T+j, X+i] = a[j, i], zz


# the bow and the moon bridge ------------------------------------------------------------------
KIND = dict(  # ink, dark, mid, lit, top
    red=('ink', 'wine', 'red', 'orange', 'peach'), stone=('ink', 'navy', 'blue', 'sky', 'snow'),
    sandstone=('ink', 'wine', 'rust', 'orange', 'sand'))
CAP = grid('..k..\n.ksk.\nkssok\nksook\n.kkk.')
FLAT = dict(we=(-16, 16), ns=(-13, 5))     # repeat: the middle stands level, so it repeats
BRICK = 12      # repeat: 13 px in the picture; 4 of 12 fill 3 tiles


def boards(u, repeat):
    """number, place 0..1 and px of the board at u; its edge at 15 px moves to 16 (repeat)"""
    s = np.floor(u/5)
    f, px = u/5-s, u-s*5
    if repeat:
        a = np.abs(u)
        k = np.where(a < 16, np.minimum(np.floor(a/5), 2), np.maximum(np.floor(a/5), 3))
        s = np.where(u < 0, -1-k, k)
        lo = np.where(k == 3, 16, k*5)
        wide = np.where(k == 2, 6, np.where(k == 3, 4, 5))
        px = np.where(u < 0, wide-(a-lo), a-lo)
        px = np.where((wide == 6) & (px > 3), px-1, np.where((wide == 4) & (px > 2), px+1, px))
        f = px/5
    return s, f, np.floor(px)


def level_boards(u, top):
    """repeat: the row a longer bridge puts below its level one, from u = top-16 down to top-31.
    its first and last board fit the level row's ends, two of 6 px lie between"""
    first, last = (top-16) % 5+1, 5-(top+1) % 5
    assert first+last == 4, 'the level row must start elsewhere'
    i = np.floor(top-16-u+1e-6).astype(int) % 32
    six = np.array([4, 3, 2, 2, 1, 0])
    b = np.array([(top-16)//5]*first+[(top-16)//5-1]*6+[(top+1)//5+1]*6+[(top+1)//5]*last)
    px = np.array([*range(first-1, -1, -1), *six, *six, *range(4, 4-last, -1)])
    s, p = np.floor(u/5), np.floor(u-np.floor(u/5)*5)
    row = i < 16
    s, p = np.where(row, b[i % 16], s), np.where(row, px[i % 16], p)
    return s, p/5, p


class Bow:
    def __init__(s, axis, kind, D, A, L, c, posts, cover=5, moon=0, wall=0, repeat=True, level=None):
        s.__dict__.update(axis=axis, kind=kind, D=D, A=A, L=L, c=c, posts=posts, cover=cover,
                          moon=moon, wall=wall, repeat=repeat, w=axis == 'we', rail=15, level=level)
        s.x0, s.nails = c[0]-(40 if wall else 41), True
        s.last = int(L/2//posts)*posts
        s.E = D/2-1
        s.zmax = 4+A+s.rail+6

    def uq(s, x, Y):
        cx, cy = s.c
        return (x-cx, Y-cy) if s.w else (-(Y-cy), x-cx)

    def top(s, u):
        t = 4+s.A*np.clip(1-(u/(s.L/2))**2, 0, 1)
        if s.level is not None:
            return np.full(np.shape(u), 4.+s.A)
        lo, hi = FLAT[s.axis]
        return np.where((u > lo) & (u < hi), 4+s.A, t) if s.repeat else t

    def parts(s, x, Y, z):
        """1 boards 2 beam 3 rail 4 post 5 pier 6 the stone under a moon bridge 7 wall 8 its post"""
        u, q = s.uq(x, Y)
        t, on, o, aq = s.top(u), np.abs(u) < s.L/2, np.zeros(x.shape, int), np.abs(q)
        k, D, E, rail = np.round(u/s.posts)*s.posts, s.D, s.E, s.rail
        o[on & (aq < D/2) & (z < t) & (z > t-2)] = 1
        o[on & (np.abs(aq-E) < 2) & (z < t+1.2) & (z > t-s.cover)] = 2
        if s.moon:
            o[on & (aq < E) & (z < t-1) & (z >= 0) & (np.hypot(u, z) > s.moon)] = 6
        if s.wall:
            o[on & (np.abs(aq-(D/2-2)) < 2.2) & (z >= t) & (z < t+s.wall)] = 7
            o[(np.abs(u-k) < 3) & (np.abs(k) <= s.last) & (np.abs(aq-(D/2-2)) < 3) & (z >= t-1)
              & (z < t+s.wall+4)] = 8
            return o
        bars = ((z > t+rail-3) & (z < t+rail)) | ((z > t+rail*.45) & (z < t+rail*.45+1.6))
        o[(np.abs(aq-E) < 1.1) & on & bars] = 3
        o[(np.abs(u-k) < 2.2) & (np.abs(aq-E) < 1.6) & (np.abs(k) <= s.last) & (z > t-1)
          & (z < t+rail+2)] = 4
        zp, pu = s.top(s.L*.26)-10, np.abs(np.abs(u)-s.L*.26)
        o[(pu < 2.6) & ((np.abs(aq-(D/2-5)) < 2.6) | (aq < 2.6)) & (z < t-2) & (z >= -8)] = 5
        o[(pu < 1.6) & (aq < D/2-2) & (np.abs(z-zp) < 1.6)] = 5
        return o

    def paint(s, m, x, Y, z):
        u, q = s.uq(x, Y)
        o, t, rail = np.zeros(m.shape, int), s.top(u), s.rail
        n = np.array([C[k] for k in KIND[s.kind]])
        mid = s.repeat and s.w
        b, f, px = boards(u, mid) if s.level is None else level_boards(u, s.level)
        near_b = np.minimum(b, -1-b) if mid else b          # repeat: the right half as the left
        k = np.round(u/s.posts)*s.posts
        P1 = m == 1
        if s.kind != 'red':
            b, H = near_b, BRICK if mid else 13
            j = np.floor((q+b*5)/H)
            course = (q+b*5) % H
            if s.repeat and not s.w:                    # repeat: bricks of 11, 11 and 10 px
                a = np.floor(x-s.x0+b*5) % 32
                j, course = np.floor(a/11), a % 11
            hue = (b*3+(j % 4 if mid else j)*5) % 7
            joint = (f < .2) | (course < 1)
            if s.kind == 'stone':
                o[P1] = np.where(joint, n[2], np.where(hue < 2, n[4], n[3]))[P1]
            else:
                rare = (hue == 1) & (b % 2 == 0)
                o[P1] = np.where(joint, C['orange'], np.where(rare, C['peach'], C['sand']))[P1]
        else:
            alt = b*7 % 5 < 2
            r = np.sin(near_b*37.7)*437
            r = r-np.floor(r)
            o[P1] = np.where(alt, C['sand'], C['orange'])[P1]
            g = P1 & s.grain(q, r, Y-z, x) & (px == 2)
            o[g] = np.where(alt, C['orange'], C['rust'])[g]
            o[P1 & (f < .22)] = C['rust']
            o[P1 & (f > .8) & ~alt] = C['sand']
            nail = (np.abs(np.abs(q)-(s.D/2-6)) < .6) & (np.abs(f-.55) < .15)
            o[P1 & nail & ((q < 0) | (not mid)) & s.nails] = C['wine']
        g = m == 2
        edge = np.where(z > t, n[4], np.where(z > t-s.cover+1.5, n[2], n[1]))
        o[g] = (edge if s.w else np.where(z > t, n[3], n[2]))[g]
        g = m == 3
        high = np.where((z > t+rail*.7) & (z > t+rail-1.2), n[3], n[2])
        o[g] = (high if s.w else np.where(np.abs(q)-s.E < -.3, n[3], n[2]))[g]
        g = m == 4
        e = (u-k) if s.w else (q-np.sign(q)*s.E)
        o[g] = np.where(e < -.8, n[3], np.where(e < 1, n[2], n[1]))[g]
        o[g & (z > t+rail+1)] = n[4]
        if s.moon:
            g, ro, cs = m == 6, np.hypot(u, z), np.floor(z/6)
            joint = ((u+cs*7) % 14 < 1) | (z % 6 < 1)
            light_ = (np.floor((u+cs*7)/14)*5+cs*3) % 7 < 2
            o[g] = np.where(joint, n[1], np.where(light_, n[3], n[2]))[g]
            ring = g & (ro < s.moon+7)
            dark = ((np.arctan2(z, u)*s.moon) % 8 < 1) | (ro < s.moon+1.4)
            o[ring] = np.where(dark, n[1], n[3])[ring]
            if not s.w:
                o[g] = n[1]
        if s.wall:
            g = m == 7
            dark = (u % 12 < 1) | (z < t+2)
            o[g] = np.where(z > t+s.wall-1.2, n[4], np.where(dark, n[1], n[2]))[g]
            e = (u-k) if s.w else (q-np.sign(q)*(s.D/2-2))
            g = m == 8
            side = np.where(e < -1.4, n[3], np.where(e < 1.4, n[2], n[1]))
            o[g] = np.where(z > t+s.wall+2.8, n[4], side)[g]
        g = m == 5
        o[g] = np.where((x-s.c[0]) % 5 < 1.5, n[2], n[1])[g]
        return o

    def grain(s, q, r, y, x):
        """repeat: 9 px every 37 become 8 every 32, a tile turned over every second time"""
        if not s.repeat:
            return (q+r*60) % 37 < 9
        at = np.floor(y if s.w else x-s.x0) % 32
        at = np.where(at > 15, 31-at, at)
        return np.where(r < .5, at > 11, at < 4)

    def is_near(s, o, x, Y, z):
        """what stands on the player's near side: rails and beams, west to east the south ones"""
        return (o >= 2) & (Y > s.c[1]) if s.w else (o >= 2) & (o != 6)

    def draw(s, h, w, with_near=True, caps=True):
        v = Cam(h, w)
        def fn(x, Y, z):
            o = s.parts(x, Y, z)
            return o if with_near else np.where(s.is_near(o, x, Y, z), 0, o)
        v.solid(fn, s.zmax, s.paint, zmin=-8, jump=5)
        if caps and not s.wall:
            for k in (-s.last, 0, s.last):
                for sd in (-1, 1):
                    if with_near or (s.w and sd < 0):
                        x, Y = (s.c[0]+k, s.c[1]+sd*s.E) if s.w else (s.c[0]+sd*s.E, s.c[1]-k)
                        v.stand(CAP, x, Y+1.6, float(s.top(k))+s.rail+1)
        return v

    def layers(s, h, w):
        """the walking surface with the far rail | what covers him; colours and heights"""
        full, deck = s.draw(h, w), s.draw(h, w, False)
        near = full.im != deck.im
        near |= (full.z != deck.z) & (full.im > 0)
        return (deck.im, deck.z), (np.where(near, full.im, 0), np.where(near, full.z, 0))


def master(looks):
    """one drawing for looks that differ only in colour: {name: image} -> image, {name: swap};
    a pixel two looks colour each in its own way gets the nearest colour nobody uses"""
    names, a = list(looks), np.stack(list(looks.values()), -1).copy()
    a[a[..., 0] == 0] = 0
    for i in range(1, a.shape[-1]):
        hole = (a[..., 0] > 0) & (a[..., i] == 0)
        a[hole, i] = a[hole, 0]
    kinds, at, n = np.unique(a.reshape(-1, len(names)), axis=0, return_inverse=True,
                             return_counts=True)
    assert len(kinds) <= 16, f'{len(kinds)} colours for one drawing'
    rgb = np.array([[c >> 16, c >> 8 & 255, c & 255] for c in RGB], float)
    use = {}
    for i in sorted(range(len(kinds)), key=lambda i: (len(set(kinds[i])) > 1, -n[i])):
        free = [c for c in range(16) if c not in use.values() and (c or not kinds[i][0])]
        want = kinds[i][0]
        use[i] = min(free, key=lambda c: ((rgb[c]-rgb[want])**2).sum()+(c != want))
    out = np.array([use[i] for i in range(len(kinds))], np.uint8)[at.reshape(a.shape[:2])]
    swaps = {m: {use[i]: int(kinds[i][j]) for i in use if use[i] != kinds[i][j]}
             for j, m in enumerate(names)}
    return out, swaps


def swapped(a, d):
    lut = np.arange(16, dtype=np.uint8)
    for p, q in d.items():
        lut[p] = q
    return lut[a]


# the pieces -----------------------------------------------------------------------------------
T = 16


class Piece:
    """a drawing on whole tiles. fill = how a column repeats: '1' the tile above, '1t' the tile
    above turned over, '3' the tile three above; hidden = pixels another piece always covers"""
    def __init__(s, name, im, z, words='', swaps=None, fill='', hidden=None):
        h, w = (-(-n//T) for n in im.shape)
        s.name, s.w, s.h, s.words, s.swaps = name, w, h, words, swaps or {}
        s.im, s.z = np.zeros((h*T, w*T), np.uint8), np.zeros((h*T, w*T), np.uint8)
        s.im[:im.shape[0], :im.shape[1]] = im
        s.z[:im.shape[0], :im.shape[1]] = np.where(im > 0, np.clip(np.floor(z+.5), 0, 255), 0)
        s.fill, s.runs = fill, [None]*w
        s.drawn = np.array([[s.tile(s.im, c, r).any() for c in range(w)] for r in range(h)])
        if fill:
            hid = np.zeros_like(s.im, bool)
            if hidden is not None:
                hid[:hidden.shape[0], :hidden.shape[1]] = hidden
            for c in range(w):
                s.find_run(c, int(fill[0]), fill[1:] == 't', hid)

    @staticmethod
    def tile(a, c, r): return a[r*T:r*T+T, c*T:c*T+T]

    def find_run(s, c, p, turn, hid):
        best = None
        for r0 in range(p, s.h):
            if not all(s.tile(s.im, c, r0-p+i).any() for i in range(p)):
                continue
            r, col = r0, s.im[:, c*T:c*T+T].copy()
            while r < s.h:
                want = col[(r-p)*T:(r-p+1)*T][::-1 if turn else 1]
                differ = want != s.tile(s.im, c, r)
                if (differ & ~s.tile(hid, c, r)).any():
                    break
                col[r*T:r*T+T] = want
                r += 1
            if r > r0 and (best is None or r-r0 > best[1]-best[0]):
                best = (r0, r)
        s.runs[c] = best
        if best:
            s.drawn[best[0]:best[1], c] = False

    def count(s): return int(s.drawn.sum())


def pad_to(a, y0, x0):
    """cut at (y0, x0), which may lie outside"""
    o = np.pad(a, ((T, T), (T, T)))[y0+T:, x0+T:]
    return o


def bow_side_by_side(name, args, extra, kinds, dy):
    """west to east: the left half; the right one is its mirror, its posts lit by a swap"""
    A, L, D = args['A'], args['L'], args['D']
    h, cx, cy = 288, 160, 120+dy
    near, deck, off = {}, {}, 2*(D/2-(2 if extra.get('wall') else 1))
    for kind in kinds:
        b = Bow('we', kind, D, A, L, (cx, cy), 27, **extra)
        only = b.draw(h, 2*cx, False)
        full = b.draw(h, 2*cx)
        (_, _), (n_im, n_z) = b.layers(h, 2*cx)
        u, q = b.uq(only.xx+.5, only.yy+.5+only.z)
        surface = (only.im > 0) & (q > -41.5) & (q < 43) & ((only.m == 1) | (np.abs(u) > L/2))
        deck[kind] = np.where(surface, only.im, 0)[:, :cx]
        left, right = n_im[:, :cx], n_im[:, cx:][:, ::-1]
        post = ((full.m == 4) | (full.m == 8)) & (b.draw(h, 2*cx, caps=False).im == full.im)
        keep = (post & (n_im != C['ink']))[:, cx:][:, ::-1] & (left != C['ink'])
        near[kind, 'left'], near[kind, 'right'] = left, np.where(keep, right, left)
    n, n_swaps = master(near)
    d, d_swaps = master(deck)
    n_z, d_z = n_z[:, :cx], only.z[:, :cx]
    top = min(np.flatnonzero(a.any(1))[0] for a in (n, d))
    x0 = 4*T
    rows = (np.flatnonzero(d.any(1))[0]//T*T, np.flatnonzero(n.any(1))[0]//T*T)
    hidden = n[rows[0]:, x0:] > 0
    P_ = dict(at=(rows[0]-cy, rows[1]-cy), far=int(off))
    return (Piece(name+'_deck', d[rows[0]:, x0:], d_z[rows[0]:, x0:], 'flat', d_swaps,
                  '1t' if len(kinds) == 1 else '3', hidden),
            Piece(name+'_near', n[rows[1]:, x0:], n_z[rows[1]:, x0:], 'stands', n_swaps), P_)


def bow_away(name, args, extra, kinds, dy):
    """south to north: the boards are one or two columns side by side, the rails the left ones;
    the row 'more' goes between the level row and a copy of it, once for every 32 px"""
    A, L, D = args['A'], args['L'], args['D']
    h, cx, cy = 288, 160, 120+dy
    top = (cy-4-A) % T
    row = (cy-4-A)//T                                   # the level row, its first u is top
    wide = 2 if extra.get('wall') else 1
    decks, rails = {}, {}
    for kind in kinds:
        im = []
        for level in (None, top):
            b = Bow('ns', kind, D, A, L, (cx, cy), 22, level=level, **extra)
            if level is not None:
                b.posts, b.last = 32, 32
            (_, _), (n_im, n_z) = b.layers(h, 2*cx)
            nails = b.draw(h, 2*cx, False)
            b.nails = False
            d = b.draw(h, 2*cx, False)
            nail = (nails.im != d.im) & (n_im == 0)
            n_im, n_z = np.where(nail, nails.im, n_im), np.where(nail, d.z, n_z)
            im.append((d.im, d.z, n_im, n_z))
        im = [np.concatenate([a, b_[(row+1)*T:(row+2)*T]]) for a, b_ in zip(*im)]
        x0, xr = b.x0, cx-48
        decks[kind] = im[0][:, x0:x0+wide*T]
        decks[kind] = np.where(im[0][:, x0:x0+wide*T] > 0, decks[kind], 0)
        left, right = im[2][:, xr:cx], im[2][:, cx:2*cx-xr][:, ::-1]
        rails[kind, 'left'], rails[kind, 'right'] = left, np.where(left == C['ink'], left, right)
        d_z, n_z = im[1][:, x0:x0+wide*T], im[3][:, xr:cx]
    d, d_swaps = master(decks)
    n, n_swaps = master(rails)
    return d, d_z, n, n_z, d_swaps, n_swaps, row, x0, xr


# the crooked planks ---------------------------------------------------------------------------
class Planks:
    """one straight run of low boards on posts, 24 px across, its corner at (x0, Y0)"""
    H = 6

    def __init__(s, along, x0, Y0, long):
        s.along, s.x0, s.Y0 = along, x0, Y0
        s.x1, s.Y1 = (x0+long, Y0+24) if along else (x0+24, Y0+long)

    def parts(s, x, Y, z):
        o = np.zeros(x.shape, int)
        H = s.H
        o[(x >= s.x0) & (x < s.x1) & (Y >= s.Y0) & (Y < s.Y1) & (z < H) & (z > H-3)] = 1
        for px in (s.x0+3, s.x1-3):
            for py in (s.Y0+2, s.Y1-2):
                o[(np.abs(x-px) < 1.6) & (np.abs(Y-py) < 1.6) & (z < H+2.5) & (z >= -2)] = 3
        return o

    def wood(s, u, q):
        """repeat: along 48 px (38 in the picture), across 32; a short dark board in two rows"""
        b, long = np.floor((q+4)/6).astype(int), 48 if s.along else 32
        f = np.floor(q+4-b*6)
        # a row's two joints and which of its two boards is dark: 1 between them, 2 the other, 0 none
        rows = ((7, 31, 0), (21, 45, 1), (9, 38, 0), (13, 40, 2), (4, 28, 2)) if s.along else \
            ((9, 9, 0), (13, 30, 1), (20, 20, 0), (3, 22, 2), (16, 16, 0))
        a, b_, k = (np.array(rows)[b % 5, i] for i in range(3))
        p = np.floor(u) % long
        dark = np.where((p > a) & (p < b_), k == 1, k == 2)
        o = np.where(dark, C['rust'], C['orange'])
        g = ((p+b*31) % (long/2) < 9) & (f == 3)
        o = np.where(g, np.where(dark, C['wine'], C['rust']), o)
        o[f < 1] = C['wine']
        o[(f >= 1) & (f < 2) & ~dark] = C['sand']
        o[(p == a) | (p == b_)] = C['wine']
        return o

    def paint(s, m, x, Y, z):
        o = s.wood(x-s.x0, Y-s.Y0) if s.along else s.wood(Y-s.Y0, x-s.x0)
        o[(m == 1) & (z < s.H-1.1)] = C['wine']
        p = m == 3
        side = np.where((x-s.x0) % 3 < 1, C['rust'], C['wine'])
        o[p] = np.where(z > s.H+1.4, C['orange'], side)[p]
        return o

    def draw(s, h, w):
        v = Cam(h, w)
        m, _, on = v.solid(s.parts, s.H+4, s.paint, zmin=-2, jump=3)
        v.z[~on & (v.im > 0)] = np.minimum(v.z, 1)[~on & (v.im > 0)]   # a line loses to a board
        return v


def planks():
    """along: the end (the other one is its mirror) and three columns that repeat; across: the far
    end, two rows that repeat, the near end"""
    y0 = 32
    v = Planks(True, 16, y0, 200).draw(96, 256)
    a = slice(y0-9, y0+39)
    end = Piece('planks_end', v.im[a, 15:31], v.z[a, 15:31])
    mid = Piece('planks_mid', v.im[a, 79:127], v.z[a, 79:127])
    v = Planks(False, 20, y0, 200).draw(280, 64)
    far = Piece('planks_far', v.im[y0-9:y0+7, 16:48], v.z[y0-9:y0+7, 16:48])
    over = Piece('planks_over', v.im[y0+7+32:y0+7+64, 16:48], v.z[y0+7+32:y0+7+64, 16:48])
    near = Piece('planks_fore', v.im[y0+188:y0+204, 16:48], v.z[y0+188:y0+204, 16:48])
    return [end, mid, far, over, near]


# the felled giant -----------------------------------------------------------------------------
CZ, RZ, RY, DK = 5, 28, 33, 26              # its heart's height, its radii, the hewn top's height
HALF = RY*np.sqrt(1-((DK-CZ)/RZ)**2)
LONG = 48                                   # repeat: grain, bark and girth come back every 48 px
WAVE = 2*np.pi/LONG
BARK = ('ink', 'navy', 'wine', 'rust', 'rust', 'orange')


def tone_of(names, lum):
    return np.array([C[n] for n in names])[np.clip(lum*len(names), 0, len(names)-.01).astype(int)]


def bark(u, a, lum):
    """u along the trunk, a round it: long plates with dark grooves"""
    g = np.sin((a+1.3*np.sin(u*WAVE+.6)+.5*np.sin(u*2*WAVE+2))*.62)
    knob = np.sin(u*2*WAVE+np.floor(a/5)*2.1) > .86
    lum = lum-.20*(g > .55)-.10*knob+.10*(g < -.72)
    return tone_of(BARK, np.clip(lum, .02, .99))


def hewn(u, w):
    """the flat top: pale wood, long grain, a worn lighter middle"""
    c, k = np.full(u.shape, C['orange']), np.floor(w/3.)
    r = np.sin(k*37.7+1)*43758
    r = r-np.floor(r)
    c[((u+r*90) % LONG < 9+r*14) & (np.floor(w) % 3 == 0)] = C['rust']
    worn = (np.abs(w) < HALF*.45) & ((u*.5+r*50) % (LONG/2) < 9) & (np.floor(w) % 3 == 1)
    c[worn] = C['sand']
    c[np.abs(w) > HALF-1.4] = C['sand']
    return c


def knot():
    y, x = np.mgrid[0:8, 0:12]
    d = np.hypot(x+.5-6, (y+.5-4)*1.6)
    c = np.zeros(d.shape, np.uint8)
    for r, n in ((5, 'rust'), (3.4, 'wine'), (1.6, 'ink')):
        c[d < r] = C[n]
    return c


def tubes(arms):
    """round arms along bent lines, points (x, Y, z, r)"""
    runs = [(np.array(a, float), np.array(b, float)) for q in arms for a, b in zip(q, q[1:])]
    def inside(x, Y, z):
        m = np.zeros(np.shape(x), bool)
        for a, b in runs:
            d = b[:3]-a[:3]
            t = ((x-a[0])*d[0]+(Y-a[1])*d[1]+(z-a[2])*d[2])/(d @ d+1e-9)
            t = np.clip(t, 0, 1)
            m |= ((x-a[0]-d[0]*t)**2+(Y-a[1]-d[1]*t)**2+(z-a[2]-d[2]*t)**2
                  < (a[3]+(b[3]-a[3])*t)**2)
        return m
    return inside


def trunk_we(h, w, x0, x1, Y0):
    """broken end left, hewn top, bark on its south side, roots right"""
    def jag(Y, z):
        return (x0-6+11*np.abs(((Y*.13+z*.11) % 1)-.5)*2
                + 8*np.abs(((Y*.049+z*.05+.3) % 1)-.5)*2)
    roots = tubes([
        ((x1-26, Y0+16, 10, 15), (x1+4, Y0+28, 10, 10), (x1+24, Y0+44, 3, 4), (x1+34, Y0+48, 0, 2)),
        ((x1-26, Y0-14, 12, 15), (x1+2, Y0-26, 18, 10), (x1+20, Y0-38, 30, 5),
         (x1+24, Y0-40, 42, 2)),
        ((x1-6, Y0-26, 12, 9), (x1+22, Y0-34, 8, 5), (x1+36, Y0-44, 6, 2)),
        ((x1-20, Y0+26, 0, 10), (x1-2, Y0+46, 0, 5), (x1+16, Y0+58, 0, 2))])

    def parts(x, Y, z):
        a = np.arctan2(z-CZ, Y-Y0)
        rr = np.hypot((Y-Y0)/RY, (z-CZ)/RZ)/(1+.022*np.sin(a*9+.03*140))
        body = (rr < 1) & (x > jag(Y, z)) & (x < x1-2) & (z < DK)
        top = np.abs(Y-Y0) < HALF+1
        r2 = roots(x, Y, z) & ~(top & (z > DK-3)) & (z >= 0)
        o = np.where(r2, 4, 0)
        o = np.where(body, np.where(x < jag(Y, z)+7, 3, 2), o)
        return np.where(body & (z >= DK-1.1), np.where(top, 1, 2), o)

    v = Cam(h, w)

    def paint(m, x, Y, z):
        a = np.arctan2((z-CZ)/RZ, (Y-Y0)/RY)
        o = bark(x, a*34, np.clip(.40+.62*np.sin(a), 0, 1))
        o = np.where(m == 1, hewn(x, Y-Y0), o)
        q = m == 3
        split = np.where((Y+z).astype(int) % 4 < 2, C['orange'], C['rust'])
        o[q] = np.where(z > DK-1.2, C['sand'], split)[q]
        lum = np.clip(v.lum-.12+.09*np.sin((Y-z)*1.1+x*.12), .1, .95)
        r = m == 4
        o[r] = tone_of(BARK, lum)[r]
        return o
    m, Z, on = v.solid(parts, 64, paint)
    above = np.roll(on & (m == 1), 1, 0)
    v.im[on & (m == 2) & above] = C['wine']
    v.im[on & (m == 1) & ~np.roll(on, 1, 0)] = C['orange']
    v.m = np.where(on, m, 0)
    return v


# the files ------------------------------------------------------------------------------------
BOWS = dict(bow=dict(kinds=['red'], extra={}, we=34, ns=30, ns_dy=2),
            moon=dict(kinds=['stone', 'sandstone'], we=40, ns=32, ns_dy=2,
                      extra=dict(cover=4, wall=7)))
HOLE = dict(we=36, ns=26)


def cut(name, im, z, words, note, swaps=None):
    """a piece without its empty rows at both ends, in parts of at most 10 rows"""
    rows = np.flatnonzero(im.any(1))//T
    r0, r1 = rows.min(), rows.max()+1
    parts = [(r, min(r+10, r1)) for r in range(r0, r1, 10)]
    for i, (a, b) in enumerate(parts):
        q = Piece(name+('_'+'ab'[i] if len(parts) > 1 else ''), im[a*T:b*T], z[a*T:b*T], words,
                  swaps)
        q.note = note.replace('ROW', str(a*T))
        yield q


def everything():
    for name, s in BOWS.items():
        extra = dict(s['extra'], **(dict(moon=HOLE['we']) if s['extra'] else {}))
        deck, near, at = bow_side_by_side(name+'_we', dict(A=s['we'], L=164, D=88), extra,
                                          s['kinds'], 12)
        deck.note = f'left half; top {at["at"][0]} px from the middle line of the way'
        near.note = f'left half; top {at["at"][1]} px; again {at["far"]} px north as the far rail'
        near.words = 'stands 64'
        yield from (deck, near)
        extra = dict(s['extra'], **(dict(moon=HOLE['ns']) if s['extra'] else {}))
        d, d_z, n, n_z, d_sw, n_sw, row, x0, xr = bow_away(
            name, dict(A=s['ns'], L=138, D=88), extra, s['kinds'], s['ns_dy'])
        body, cy = slice(0, 288), 120+s['ns_dy']
        for part, im, z, sw, x in (('deck', d, d_z, d_sw, x0), ('rail', n, n_z, n_sw, xr)):
            im, z = im[:, :T*2 if part == 'deck' and im.shape[1] > T else T], z[:, :2*T]
            z = z[:, :im.shape[1]]
            words = 'flat' if part == 'deck' else 'stands by height'
            note = f'x {x-160} px from the middle line, its top row ROW-{cy} px; level row {row}'
            yield from cut(f'{name}_ns_{part}', im[body], z[body], words, note, sw)
            yield from cut(f'{name}_ns_{part}_more', im[288:], z[288:], words+' repeat_y',
                           'below the level row, then the level row again: 32 px longer', sw)
    notes = dict(
        planks_end='1 px west of the run, 9 px above its north edge; the east end is its mirror',
        planks_mid='15 px east of the run; as many columns as fit',
        planks_far='4 px west of the run, 9 px above its north edge',
        planks_over='7 px below the run\'s north edge; as many rows as fit',
        planks_fore='4 px west of the run, 12 px above its south edge')
    for q in planks():
        q.words = 'flat'+dict(planks_mid=' repeat_x', planks_over=' repeat_y').get(q.name, '')
        q.note = notes[q.name]
        yield q
    v = trunk_we(200, 320, 84, 246, 112)
    for name, x0, x1 in (('left', 77, 109), ('mid', 109, 157), ('right', 221, 285)):
        for part, y0, y1 in (('top', 12, 108), ('side', 108, 188)):
            words = ('flat' if part == 'top' else 'stands by height')
            words += ' repeat_x' if name == 'mid' else ''
            yield from cut(f'giant_we_{part}_{name}', v.im[y0:y1, x0:x1], v.z[y0:y1, x0:x1],
                           words, f'x {x0-84} px from the broken end, y {y0-112}+ROW px')
    k = knot()
    q = Piece('giant_knot', k, np.where(k > 0, DK, 0), 'flat')
    q.note = 'anywhere on the hewn top'
    yield q


def pack(pieces):
    """shelves of 32 tiles, high pieces first"""
    x = y = high = 0
    for q in sorted(pieces, key=lambda q: -q.h):
        if x+q.w > 32:
            x, y, high = 0, y+high, 0
        q.tx, q.ty = x, y
        x, high = x+q.w, max(high, q.h)
    return y+high


def write(folder):
    from PIL import Image
    pieces = list(everything())
    h = pack(pieces)
    im, z = np.zeros((h*T, 32*T), np.uint8), np.zeros((h*T, 32*T, 3), np.uint8)
    tiles, lines = {}, []
    for q in pieces:
        for r, c in zip(*np.nonzero(q.drawn)):
            a = (slice((q.ty+r)*T, (q.ty+r+1)*T), slice((q.tx+c)*T, (q.tx+c+1)*T))
            im[a], z[a][..., 0] = q.tile(q.im, c, r), q.tile(q.z, c, r)
            tiles.setdefault(q.tile(q.im, c, r).tobytes(), []).append(f'{q.name} {c},{r}')
        lines.append(f'{q.name} {q.tx} {q.ty} {q.w} {q.h} {q.words}')
        lines.append(f'  at {q.note}')
        if q.fill:
            runs = ' '.join(f'{c}:{r[0]}-{r[1]-1}' for c, r in enumerate(q.runs) if r)
            lines.append(f'  fill {q.fill} {runs}')
        for look, d in q.swaps.items():
            if d:
                look = look if isinstance(look, str) else '_'.join(look)
                lines.append(f'  {look} swap '+' '.join(
                    f'{NAMES[a]}={NAMES[b]}' for a, b in d.items()))
    pal = [c >> k & 255 for c in RGB for k in (16, 8, 0)]
    img = Image.fromarray(im)
    img.putpalette(pal)
    img.save(folder/'bridge.png', transparency=0)
    Image.fromarray(z).save(folder/'bridge_height.png')
    drawn, twice = sum(q.count() for q in pieces), [v for v in tiles.values() if len(v) > 1]
    lines[:0] = HEAD.strip('\n').split('\n')+[f'{drawn} tiles drawn.', '']
    assert max(map(len, lines)) <= 100, [n for n in lines if len(n) > 100]
    (folder/'bridge.txt').write_text('\n'.join(lines)+'\n')
    print(drawn, 'tiles, drawn twice:', twice)


HEAD = """
the bridge set, written by bridge.py. NOT FINISHED (2026-12-23): no relay check has run, the laying
rules are a draft, the giant's earth ramps and the giant from south to north are missing.
a piece: name tx ty w h, its words; at = where it lies. everything is laid by its px, not only by
whole tiles. where two pieces meet the higher px (height png) wins, at a tie the later one.
fill P c:a-b = in column c the empty tiles of rows a to b repeat the tile P rows above; t = turned
over (top to bottom) each time.
swap: colours of the png to the look's; left and right are the two halves, right is mirrored first.
"""

if __name__ == '__main__':
    import pathlib
    write(pathlib.Path(__file__).resolve().parent)
