"""the bridge set: red bow, moon bridge, crooked planks, felled giant, and what stands by them
(format.txt). the drawing code comes from agent/scratch/world/tiles (solid.py, bridges.py,
bridges3.py); what a repeat changes is marked 'repeat:'. python3 bridge.py makes png, height png and
txt, reads them back, lays every accepted picture from them and compares."""
import pathlib
import re
import sys
import textwrap

import numpy as np
from PIL import Image

NAMES = ('clear ink wine navy red rust green orange lime sand purple blue pink sky peach '
         'snow').split()
RGB = [0x000000, 0x0a080d, 0x4d2536, 0x373461, 0xd41c3d, 0x9e5252, 0x3f9e59, 0xf2825c, 0x88c44d,
       0xffc76e, 0x782c96, 0x4854a8, 0xd4689a, 0x7199d9, 0xf7aaa8, 0xdfe9f5]
C = {n: i for i, n in enumerate(NAMES)}
DOWN = np.array([0, 1, 1, 1, 2, 2, 3, 5, 6, 7, 2, 3, 10, 11, 12, 13])  # the game's shade ramp
GLYPH = dict(zip('.kwnrugolspbiyeW', range(16)))
T = 16
HERE = pathlib.Path(__file__).resolve().parent


def grid(text):
    rows = text.strip('\n').split('\n')
    w = max(map(len, rows))
    return np.array([[GLYPH[c] for c in r.ljust(w, '.')] for r in rows], np.uint8)


def grow(m, n=1):
    for _ in range(n):
        p = np.pad(m, 1)
        m = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return m


def moved(a, dy, dx):
    """a moved down and right, empty where nothing comes in"""
    h, w = a.shape
    o = np.zeros_like(a)
    if abs(dy) < h and abs(dx) < w:
        o[max(dy, 0):h+min(dy, 0), max(dx, 0):w+min(dx, 0)] = \
            a[max(-dy, 0):h-max(dy, 0), max(-dx, 0):w-max(dx, 0)]
    return o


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
        X, top = int(round(x-w/2)), int(round(Y-z))-h+1
        for j in range(max(0, -top), min(h, s.h-top)):
            for i in range(max(0, -X), min(w, s.w-X)):
                zz = Y-(top+j)
                if a[j, i] and zz >= s.z[top+j, X+i]-1.5:
                    s.im[top+j, X+i], s.z[top+j, X+i] = a[j, i], zz


# the bow and the moon bridge ------------------------------------------------------------------
KIND = dict(  # ink, dark, mid, lit, top
    red=('ink', 'wine', 'red', 'orange', 'peach'), stone=('ink', 'navy', 'blue', 'sky', 'snow'),
    sandstone=('ink', 'wine', 'rust', 'orange', 'sand'))
CAP = grid('..k..\n.ksk.\nkssok\nksook\n.kkk.')
MORE = 32                        # a longer bridge grows by this many px, level, at its crest
POST = dict(we=27, ns=22)        # from post to post


def boards(u, level):
    """number, place 0..1 and px of the board at u; repeat: level ones are 5, 5 and 6 px wide"""
    if not level:
        s = np.floor(u/5)
        return s, u/5-s, np.floor(u-s*5)
    a = np.floor(u)
    i, k = (a % 16).astype(int), a//16
    s = np.array([0]*5+[1]*5+[2]*6)[i]+3*k
    px = np.array([0, 1, 2, 3, 4]*2+[0, 1, 1, 2, 3, 4])[i]
    return s, (px+.5)/5, px


class Bow:
    """axis we: west to east; ns: south to north. level: endless at the crest's height"""
    def __init__(s, axis, kind, A, L, c, cover=5, moon=0, wall=0, level=False, marks=None,
                 bricks=None, yellow=None, D=88):
        s.axis, s.kind, s.A, s.L, s.c, s.D = axis, kind, A, L, c, D
        s.cover, s.moon, s.wall, s.level = cover, moon, wall, level
        s.marks, s.bricks, s.yellow = marks, bricks, yellow
        s.w, s.rail, s.E, s.nails, s.bare = axis == 'we', 15, D/2-1, True, False
        s.posts = MORE if level else POST[axis]
        s.last = 4*MORE if level else int(L/2//s.posts)*s.posts
        s.zmax = 4+A+s.rail+6

    def uq(s, x, Y):
        cx, cy = s.c
        return (x-cx, Y-cy) if s.w else (-(Y-cy), x-cx)

    def top(s, u):
        if s.level:
            return np.full(np.shape(u), 3.99+s.A)
        return 4+s.A*np.clip(1-(u/(s.L/2))**2, 0, 1)

    def parts(s, x, Y, z):
        """1 boards 2 beam 3 rail 4 post 5 pier 6 the stone under a moon bridge 7 wall 8 its post"""
        u, q = s.uq(x, Y)
        t, o, aq = s.top(u), np.zeros(x.shape, int), np.abs(q)
        on = np.abs(u) < (999 if s.level else s.L/2)
        k, D, E, rail = np.round(u/s.posts)*s.posts, s.D, s.E, s.rail
        o[on & (aq < D/2) & (z < t) & (z > t-2)] = 1
        o[on & (np.abs(aq-E) < 2) & (z < t+1.2) & (z > t-s.cover)] = 2
        if s.moon:
            o[on & (aq < E) & (z < t-1) & (z >= 0) & (s.ring(u, z) > s.moon)] = 6
        if s.bare:
            o[o == 2] = 0
            return o
        if s.wall:
            o[on & (np.abs(aq-(D/2-2)) < 2.2) & (z >= t) & (z < t+s.wall)] = 7
            o[(np.abs(u-k) < 3) & (np.abs(k) <= s.last) & (np.abs(aq-(D/2-2)) < 3) & (z >= t-1)
              & (z < t+s.wall+4)] = 8
            return o
        bars = ((z > t+rail-3) & (z < t+rail)) | ((z > t+rail*.45) & (z < t+rail*.45+1.6))
        o[(np.abs(aq-E) < 1.1) & on & bars] = 3
        o[(np.abs(u-k) < 2.2) & (np.abs(aq-E) < 1.6) & (np.abs(k) <= s.last) & (z > t-1)
          & (z < t+rail+2)] = 4
        if not s.level:
            zp, pu = s.top(s.L*.26)-10, np.abs(np.abs(u)-s.L*.26)
            o[(pu < 2.6) & ((np.abs(aq-(D/2-5)) < 2.6) | (aq < 2.6)) & (z < t-2) & (z >= -8)] = 5
            o[(pu < 1.6) & (aq < D/2-2) & (np.abs(z-zp) < 1.6)] = 5
        return o

    def ring(s, u, z):
        return z if s.level else np.hypot(u, z)

    def paint(s, m, x, Y, z):
        u, q = s.uq(x, Y)
        o, t, rail = np.zeros(m.shape, int), s.top(u), s.rail
        n = np.array([C[k] for k in KIND[s.kind]])
        b, f, px = boards(u, s.level)
        k = np.round(u/s.posts)*s.posts
        P1 = m == 1
        if s.kind != 'red':
            if s.bricks:
                joint, snow, rare = s.bricks(b, q, f, x, Y-z)
            else:
                course = (q+b*5) % 13
                hue = (b*3+np.floor((q+b*5)/13)*5) % 7
                joint, snow, rare = (f < .2) | (course < 1), hue < 2, (hue == 1) & (b % 2 == 0)
            if s.kind == 'stone':
                o[P1] = np.where(joint, n[2], np.where(snow, n[4], n[3]))[P1]
            else:
                o[P1] = np.where(joint, C['orange'], np.where(rare, C['peach'], C['sand']))[P1]
        else:
            alt = s.yellow(b) if s.yellow else b % 3 == 0 if s.level else b*7 % 5 < 2
            o[P1] = np.where(alt, C['sand'], C['orange'])[P1]
            g = P1 & s.grain(b, q, x, Y-z) & (px == 2)
            o[g] = np.where(alt, C['orange'], C['rust'])[g]
            o[P1 & (f < .22)] = C['rust']
            o[P1 & (f > .8) & ~alt] = C['sand']
            nail = (np.abs(np.abs(q)-(s.D/2-6)) < .6) & (np.abs(f-.55) < .15)
            o[P1 & nail & s.nails] = C['wine']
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
            g, ro, cs = m == 6, s.ring(u, z), np.floor(z/6)
            joint = ((u+cs*7) % 14 < 1) | (z % 6 < 1)
            light_ = (np.floor((u+cs*7)/14)*5+cs*3) % 7 < 2
            o[g] = np.where(joint, n[1], np.where(light_, n[3], n[2]))[g]
            stones = g & (ro < s.moon+7)
            round_ = u % 8 if s.level else (np.arctan2(z, u)*s.moon) % 8
            o[stones] = np.where((round_ < 1) | (ro < s.moon+1.4), n[1], n[3])[stones]
            if not s.w:
                o[g] = n[1]
        if s.wall:
            g = m == 7
            dark = np.isin(np.floor(u) % 32, (11, 22)) if s.level else u % 12 < 1
            dark |= z < t+2
            o[g] = np.where(z > t+s.wall-1.2, n[4], np.where(dark, n[1], n[2]))[g]
            e = (u-k) if s.w else (q-np.sign(q)*(s.D/2-2))
            g = m == 8
            side = np.where(e < -1.4, n[3], np.where(e < 1.4, n[2], n[1]))
            o[g] = np.where(z > t+s.wall+2.8, n[4], side)[g]
        g = m == 5
        o[g] = np.where((x-s.c[0]) % 5 < 1.5, n[2], n[1])[g]
        return o

    def grain(s, b, q, x, y):
        """a short dark line on a board: 9 px of every 37 in the picture"""
        return s.marks(b, x, y) if s.marks else (q+luck(b)*60) % 37 < 9

    def is_near(s, o, x, Y, z):
        """what stands on the player's near side: rails and beams, west to east the south ones"""
        return (o >= 2) & (Y > s.c[1]) if s.w else (o >= 2) & (o != 6)

    def draw(s, h, w, with_near=True, caps=True):
        v = Cam(h, w)
        def fn(x, Y, z):
            o = s.parts(x, Y, z)
            return o if with_near else np.where(s.is_near(o, x, Y, z), 0, o)
        v.solid(fn, s.zmax, s.paint, zmin=-8, jump=5)
        if caps and not s.wall and s.last > 0:
            for k in np.arange(-s.last, s.last+1, MORE) if s.level else (-s.last, 0, s.last):
                for sd in (-1, 1):
                    if with_near or (s.w and sd < 0):
                        x, Y = (s.c[0]+k, s.c[1]+sd*s.E) if s.w else (s.c[0]+sd*s.E, s.c[1]-k)
                        v.stand(CAP, x, Y+1.6, float(s.top(k))+s.rail+1)
        return v


def luck(b):
    r = np.sin(b*37.7)*437
    return r-np.floor(r)


DRY = 16                         # added to a colour: a px that has no image in the water
LINE = 2*DRY                     # added to a colour: the lit edge that the far wall does not show


def master(looks):
    """one drawing for looks that differ only in colour: {name: image} -> image, {name: swap};
    a pixel two looks colour each in its own way gets the nearest colour nobody uses. third: the
    colours of the drawing that the water does not show, and those of the lit edge"""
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
        want = kinds[i][0] % DRY
        use[i] = min(free, key=lambda c: ((rgb[c]-rgb[want])**2).sum()+(c != want))
    out = np.array([use[i] for i in range(len(kinds))], np.uint8)[at.reshape(a.shape[:2])]
    swaps = {m: {use[i]: int(kinds[i][j]) % DRY for i in use if use[i] != kinds[i][j] % DRY}
             for j, m in enumerate(names)}
    return out, swaps, [[use[i] for i in use if kinds[i][0]//DRY == k] for k in (1, 2)]


def swapped(a, d):
    lut = np.arange(16, dtype=np.uint8)
    for p, q in d.items():
        lut[p] = q
    return lut[a]


# the pieces -----------------------------------------------------------------------------------
H, W, CX, CY = 288, 320, 160, 140       # the drawing board; the middle of every bridge on it


class Set:
    """pieces on whole tiles; a tile that is there already, also mirrored (m) or turned over (t), is
    named, not drawn again. free = px something nearer always covers, they may be anything;
    crumbs = a tile of no more px than that is left out"""
    def __init__(s):
        s.pieces, s.tiles, s.builds = [], [], {}

    def find(s, a, free):
        for t in s.tiles:
            for flip, b in t['flips']:
                if (b == a)[~free].all():
                    return t, flip

    def cut(s, name, im, z, at, size, words, free=None, lift=None, swaps=None, crumbs=0):
        """name lies at (x, y) of im, size (w, h) in tiles; column c lies lift[c] px lower"""
        (x0, y0), (w, h), p = at, size, 40
        free = np.zeros(im.shape, bool) if free is None else free
        im, z = (np.pad(a, p) for a in (im, np.clip(np.floor(z+.5), 0, 255).astype(np.uint8)))
        free = np.pad(free, p, constant_values=True)
        q = dict(name=name, w=w, h=h, words=words, lift=lift or [0]*w, swaps=swaps or {}, cells={})
        order = []
        for r in range(h):
            for c in range(w):
                y, x = y0+p+r*T+q['lift'][c], x0+p+c*T
                a = (slice(y, y+T), slice(x, x+T))
                if (im[a][~free[a]] > 0).sum() > crumbs:
                    order.append((free[a].sum(), r, c, im[a], free[a], z[a]))
        up = min(e[1] for e in order)
        h = q['h'] = max(e[1] for e in order)+1-up
        q['at'] = x0-CX, y0+up*T-CY
        order = [(n, r-up, *e) for n, r, *e in order]
        q['im'], q['z'] = np.zeros((h*T, w*T), np.uint8), np.zeros((h*T, w*T), np.uint8)
        s.pieces.append(q)
        for _, r, c, a, f, za in sorted(order, key=lambda e: e[:3]):
            hit = s.find(a, f)
            if not hit:
                t = dict(piece=q, at=(c, r))
                t['flips'] = [('', a), ('m', a[:, ::-1]), ('t', a[::-1]), ('mt', a[::-1, ::-1])]
                s.tiles.append(t)
                hit = t, ''
            q['cells'][c, r] = hit
            b = dict(hit[0]['flips'])[hit[1]]
            q['im'][r*T:r*T+T, c*T:c*T+T] = b
            q['z'][r*T:r*T+T, c*T:c*T+T] = np.where(b > 0, za, 0)
        return q

    def build(s, name, step, note, *lay):
        """how a bridge is laid: (part, piece, dx, dy, words) in this order"""
        s.builds[name] = step, note, list(lay)

    def count(s, name=''):
        return sum(t['piece']['name'].startswith(name) for t in s.tiles)


def lifts(im, free, x0, w):
    """the lift of each column that needs the fewest tiles; the top row the columns start at"""
    s, out = Set(), []
    seen = np.where(free, 0, im)
    first = [np.flatnonzero(seen[:, x0+c*T:x0+c*T+T].any(1)) for c in range(w)]
    y0 = min(f[0] for f in first if len(f))//T*T
    last = max(f[-1] for f in first if len(f))
    for c in range(w):
        tries = []
        for d in range(T):
            t = Set()
            t.tiles = list(s.tiles)
            t.cut('', im, im*0, (x0+c*T, y0+d-T), (1, (last-y0)//T+2), '', free)
            tries.append((len(t.tiles), min(d, T-d), d))
        d = min(tries)[2]
        s.cut('', im, im*0, (x0+c*T, y0+d-T), (1, (last-y0)//T+2), '', free)
        out.append(d)
    return y0, out, len(s.tiles)


BOWS = dict(
    bow=dict(kinds=['red'], we=dict(A=34, L=164), ns=dict(A=30, L=138)),
    moon=dict(kinds=['stone', 'sandstone'], we=dict(A=40, L=164, cover=4, moon=36, wall=7),
              ns=dict(A=32, L=138, cover=4, moon=26, wall=7)))


def far_of(wall):
    """how far north of the near rail the far one lies"""
    return 84 if wall else 86


def side_by_side(kind, args, level, **k):
    """west to east. deck, near side and what of the deck the two rails cover"""
    b = Bow('we', kind, c=(CX, CY), level=level, **args, **k)
    full, only = b.draw(H, W), b.draw(H, W, False)
    near = (full.im != only.im) | ((full.z != only.z) & (full.im > 0))
    n_im, n_z = np.where(near, full.im, 0), np.where(near, full.z, 0)
    off = far_of(b.wall)
    if kind == 'red':               # the caps in colours of their own: the water does not show them
        cap = b.draw(H, W, True, False).im != full.im
        n_im[cap & (n_im > C['ink'])] += DRY
    else:
        n_im[near & (full.m == 2) & (n_im == C[KIND[kind][4]])] += LINE
    f_im, f_z = moved(n_im, -off, 0), moved(n_z, -off, 0)
    board = only.m == 1
    # the lit edge of the near beam: at the far wall the boards lie over it
    over = board & (f_im >= LINE) & (full.im != C[KIND[kind][1]]) & ~near
    d_z = np.where(over, np.maximum(only.z, f_z+1), only.z)
    hidden = (near & (n_z >= d_z)) | ((f_im > 0) & (f_z >= np.where(board, d_z, 0)))
    d_im = np.where(hidden, np.where(board, only.im, 0), full.im)
    return (d_im, np.where(d_im > 0, d_z, 0)), (n_im, n_z), hidden


TURN = 16                        # repeat: 16 boards are 5 tiles; the picture's order never repeats


def yellow_down(b):
    """which boards are yellow: the picture's order from the middle to the east, then again"""
    b = b % TURN
    return (b*7 % 5 < 2) & (b != TURN-1)


def grain_down(args, y0, lift):
    """repeat: a column has two tiles, one mark a board every 32 px (37 in the picture), each second
    pair turned over; each column starts where it comes nearest the picture's marks"""
    b0 = Bow('we', 'red', c=(CX, CY), **args)
    want = {}
    for i in range(-20, 20):                    # the row of a board's mark nearest the middle
        q = min((-luck(i)*60 % 37+37*k for k in range(-3, 4)), key=lambda q: abs(q+4))
        want[i] = int(np.ceil(q+CY-b0.top(5*i+2.5)-.5))
    def rows(b, first):                         # rows of a column's tiles where board b is marked
        tile, start = [(0, 5), (1, 2), (0, 1), (1, 6), (0, 7), (1, 4), (1, 0), (0, 3)][b*5 % 8]
        return [T*r+(7-start if (r+first) % 4 > 1 else start) for r in range(-4, 16)
                if (r+first) % 2 == tile]
    first = []
    for c in range(12):
        own = [i for i in range(-16, 17) if 0 <= CX+5*i+2-(CX-96+c*T) < T]
        first.append(min(range(4), key=lambda f: sum(
            min(abs(r+y0+lift[c]-want[i]) for r in rows(i % TURN, f)) for i in own)))
    def marks(b, x, y):
        on = np.zeros(b.shape, bool)
        for i in np.unique(b):
            c = int((5*i+2+96)//T)
            for r in rows(int(i) % TURN, first[c]) if 0 <= c < 12 else ():
                at = y0+lift[c]+r
                on |= (b == i) & (y > at) & (y < at+9)
        return on
    return marks


# the pale bricks: board from the middle to the end * 5 + brick; chosen so that both halves come
# nearest the picture's and no two lie side by side
SNOW = (0, 6, 8, 14, 16, 22, 24, 25, 32, 35, 38, 41, 48, 51, 54, 57, 61, 64, 65, 67, 73, 75)
RARE = (0, 14, 22, 41, 54, 73, 81)          # those of the sandstone bridge


def bricks_we(args):
    """repeat: five bricks in 64 px (91 in the picture); the west half is the east one mirrored and
    32 px further down, so no brick has its mirror image beside it"""
    b0 = Bow('we', 'stone', c=(CX, CY), **args)
    def bricks(b, q, f, x, y):
        px = np.floor(x)-CX
        y = np.where(px < 0, y+32, y)
        u = np.abs(px)+.5
        b, q = np.floor(u/5), y+b0.top(u)-CY
        v = np.floor(q+b*5) % 64
        j = np.minimum(v//13, 4)
        k = b*5+j
        return (u/5-b < .2) | (v % 13 < 1), np.isin(k, SNOW), np.isin(k, RARE)
    return bricks


LEVEL = 50                       # the row of the board where the tiles of a level deck start


def grain_level(b, x, y):
    """the marks of the three boards a longer bridge repeats: two tiles as above, the first has
    the nails and no mark, the second column starts with the other tile"""
    c, row = ((np.floor(x)-CX)//T).astype(int), np.floor(y).astype(int)-LEVEL
    row0, row, start = row, row+T*(c % 2), np.array([3, 6, 1])[(b % 3).astype(int)]
    in_t = np.where(row//T % 4 > 1, 15-row % T, row % T)
    tile = np.array([1, 0, 1])[(b % 3).astype(int)]
    return (row//T % 2 == tile) & (in_t >= start) & (in_t < start+9) & (row0 >= T) & (row0 < 5*T)


def bricks_down(b, q, f, x, y):
    """repeat: five bricks in 64 px, 13 px each and one of 12"""
    c = (np.floor(x)-CX)//T
    v = (np.floor(y)+b % 3*5+32*(c % 2)) % 64
    j = np.minimum(v//13, 4)
    k = b % 3*5+j
    return (f < .2) | (v % 13 < 1), np.isin(k, (0, 3, 6, 10)), k == 3


def bow_we(S, name):
    s = BOWS[name]
    args, kinds, decks, nears, k = s['we'], s['kinds'], {}, {}, {}
    red = name == 'bow'
    if red:
        (d, _), _, hidden = side_by_side('red', args, False, marks=lambda b, x, y: b != b,
                                          yellow=yellow_down)
        y0, lift, _ = lifts(d, hidden, CX-96, 12)
        k = dict(marks=grain_down(args, y0, lift), yellow=yellow_down)
    else:
        k = dict(bricks=bricks_we(args))
    for kind in kinds:
        (d, dz), (n, nz), hidden = side_by_side(kind, args, False, **k)
        (e, ez), (o, oz), hid = side_by_side(kind, args, True, marks=grain_level if red else None,
                                             bricks=None if red else bricks_down)
        decks[kind] = np.concatenate([d, e], 1)
        left, right, more = n[:, :CX], n[:, CX:][:, ::-1], o[:, CX:CX+MORE]
        keep = (left != C['ink']) & (right != C['ink']) & (right > 0)
        nears[kind+'_left'] = np.concatenate([left, more], 1)
        nears[kind+'_right'] = np.concatenate([np.where(keep, right, left), more], 1)
    d, d_swaps, _ = master(decks)
    n, n_swaps, (dry, line) = master(nears)
    if line:                                    # the far wall shows its dark foot there
        for kind in kinds:
            n_swaps[kind+'_far'] = {c: C[KIND[kind][1]] for c in line}
    # repeat: the moon's west tiles start 1 px further east, on the mirrored boards' lines
    side, west = int(not red), d[:, :W].copy()
    w_hid = hidden.copy()
    if side:
        w_hid[:, CX:] = True
        y0, lift, _ = lifts(d[:, :W], hidden, CX, 6)
        lift = lift[::-1]+lift
    at = dict(bow=LEVEL, moon=48)[name]
    n_at = dict(bow=14, moon=9)[name]
    out = {}
    def cut(part, *a, **k):
        out[part] = S.cut(f'{name}_we_{part}', *a, **k)['at']
    cut('deck_right', d[:, :W], dz, (CX, y0-T), (6, 12), 'flat', hidden, lift[6:], d_swaps, 5)
    cut('deck_left', west, dz, (CX-6*T+side, y0-T), (6, 12), 'flat', w_hid, lift[:6], d_swaps, 5)
    cut('deck_more', d[:, W:], ez, (CX, at), (2, 6), 'flat repeat_x', hid, None, d_swaps)
    cut('near', n[:, :CX], nz, (CX-96, n_at+32), (6, 14), 'stands', None, None, n_swaps)
    S.pieces[-1]['dry'] = dry
    cut('near_more', np.pad(n[:, CX:], ((0, 0), (CX, 0))), oz, (CX, n_at+32), (2, 14),
        'stands repeat_x', None, None, n_swaps)
    S.pieces[-1]['dry'] = dry
    x, y = out['near']
    m, my = out['near_more']
    lay = [('start', 'deck_left', *out['deck_left'], ''),
           ('more', 'deck_more', *out['deck_more'], ''),
           ('end', 'deck_right', *out['deck_right'], '')]
    for off in (far_of(args.get('wall')), 0):
        far = ' far' if off and not red else ''
        lay += [('start', 'near', x, y-off, 'left'+far),
                ('more', 'near_more', m, my-off, 'left'+far),
                ('end', 'near', 0, y-off, 'mirror right'+far)]
    water = f" rise {args['A']} half 82 hole {args.get('moon', 0)} down {-1 if red else 0}"
    S.build(f'{name}_we', (MORE, 0), water, *[(p, f'{name}_we_{n}', *r) for p, n, *r in lay])


def away(kind, args, at, level=False, **k):
    """south to north. the boards alone | the rails, with the boards' outermost px under them"""
    b = Bow('ns', kind, c=(CX, at), level=level, **args, **k)
    full = b.draw(H, W)
    b.bare = True
    plain = b.draw(H, W, False)
    side = np.abs(full.xx+.5-CX) > (40 if b.wall else 41)
    near = (full.im != plain.im) | ((full.z != plain.z) & (full.im > 0)) | (side & (full.im > 0))
    return (np.where(side, 0, plain.im), plain.z), (np.where(near, full.im, 0),
                                                    np.where(near, full.z, 0)), near


ACROSS = ('side', -41, ''), ('mid', -25, ''), ('mid', 9, ''), ('one', -9, ''), ('one', -7, ''), \
    ('side', 25, 'mirror')                      # the red deck: three columns laid six times


def grain_across(args, y0):
    """repeat: a board has its marks in one of the three columns, 9 px each and inside a tile.
    args None: the three boards a longer bridge repeats"""
    b0 = Bow('ns', 'red', c=(CX, CY), **args) if args else None
    def marks(b, x, y):
        on = np.zeros(b.shape, bool)
        row = (np.floor(y).astype(int)-y0)//T
        for i in np.unique(b):
            u = 5*i+2.5
            r = 0 if b0 is None else int((CY-u-b0.top(u)-y0)//T)
            start = int(luck(i)*7.99) if int(i) % 4 != 2 else 2+int(luck(i)*5.99)
            for p, end in (((-25, 0), (9, 0)), ((-41, 0), (32, 0)), ((-9, 0), (-7, 2)),
                           ((-25, 0), (9, 0)))[int(i) % 4]:
                p += 7-start if p == 32 else start
                on |= (b == i) & (row == r) & (x-CX > p) & (x-CX < p+9-end)
        return on
    return marks


def bricks_across(b, q, f, x, y):
    """repeat: four bricks of 12 px in 48"""
    a = (np.floor(x)-(CX-40)+b*5) % 48
    hue = (b*3+a//12*5) % 7
    return (f < .2) | (a % 12 < 1), hue < 2, (hue == 1) & (b % 2 == 0)


RAILS = dict(        # by row of the board: the level rail, a post, one with a cap, both ends
    bow=dict(bar=(110,), post=112, cap=88, far=49, near=179, foot=209, over=17),
    moon=dict(bar=(110, 140), post=91, tall=14, cap=91, far=55, near=184, foot=209, over=11))


def rails_ns(S, name, args, crest, n, nz, oz, looks, lay):
    """repeat: the rail south to north is one tile of plain rail, its posts one tile each: all have
    the size of the one at the crest. each part keeps its own heights"""
    R, b, x0 = RAILS[name], Bow('ns', 'red', c=(CX, CY), **args), CX-3*T
    split = crest-R['over']-6                   # a longer bridge opens its rails here
    sides = (-3*T, 'left'), (2*T, 'mirror right')
    def column(row):                            # a stripe one tile high
        return np.repeat(n[row:row+1, x0:x0+T], T, 0)
    def heights(level):                         # those of a rail without posts
        r = Bow('ns', BOWS[name]['kinds'][0], c=(CX, CY), level=level, **args)
        r.last = -1
        return r.draw(H, W).z
    def put(part, im, z, row, where, h=1):
        free = np.zeros(im.shape, bool)
        q = S.cut(f'{name}_ns_{part}', np.pad(im, ((row, H), (x0, W))), np.pad(z, ((0, H), (0, W))),
                  (x0, row), (1, h), 'stands'+' repeat_y'*(where == 'more'), None, None, looks)
        lay.extend((where, q['name'], x, q['at'][1], words) for x, words in sides)
    first = crest-R['over']                     # the row of the crest's post
    rows = {k: first+int(round(-k-float(b.top(k))+4+args['A'])) for k in (44, 22, 0, -22, -44)}
    z0, z1 = heights(False), heights(True)
    bar = column(R['bar'][0])
    south = column(R['bar'][-1])
    far = R['far']+T
    k = -(-(split-far)//T)
    put('bar_far', np.tile(bar, (k, 1)), z0, split-k*T, 'end', k)
    put('bar_more', np.tile(bar, (2, 1)), z1, split-MORE, 'more', 2)
    k = -(-(R['near']-split)//T)
    mid = np.tile(bar, (k, 1))
    mid[3*T:] = np.tile(south, (k-3, 1))
    put('bar', mid, z0, R['near']-k*T, 'start', k)
    def post(part, row, src, where, z, h=1):
        a = n[src:src+h*T, x0:x0+T].copy()
        a[R.get('tall', 99):h*T if h == 1 and src == R['post'] else 0] = 0
        put(part, a, np.maximum(z, z1 if where == 'more' else z0), row, where, h)
    post('end_far', R['far'], R['far'], 'end', nz)
    post('post_a', rows[44], R['post'], 'end', nz)
    post('post_b', rows[22], R['post'], 'end', nz)
    post('cap_more', rows[0]-MORE, R['cap'], 'more', oz)
    post('cap', rows[0], R['cap'], 'start', nz)
    post('post_c', rows[-22], R['post'], 'start', nz)
    post('post_d', rows[-44], R['post'], 'start', nz)
    post('end', R['near'], R['near'], 'start', nz, 2)


def bow_ns(S, name):
    s = BOWS[name]
    args, kinds, red = s['ns'], s['kinds'], name == 'bow'
    crest = CY-4-args['A']
    b = Bow('ns', kinds[0], c=(CX, CY), **args)
    # where a longer bridge opens its deck: between two boards, near the crest
    u = -5 if red else -10
    cut = int(round(CY-u-float(b.top(u))))
    decks, rails = {}, {}
    k = dict(marks=grain_across(args, cut % T)) if red else dict(bricks=bricks_across)
    k2 = dict(marks=grain_across(None, cut-T)) if red else dict(bricks=bricks_across)
    for kind in kinds:
        (d, dz), (n, nz), near = away(kind, args, CY, **k)
        (e, ez), _, _ = away(kind, args, cut+3+args['A'], True, **k2)
        _, (o, oz), _ = away(kind, args, CY, True, **k2)
        decks[kind] = np.concatenate([d, e], 1)
        left = np.concatenate([n[:, :CX], o[:, :CX]], 1)
        right = np.concatenate([n[:, CX:][:, ::-1], o[:, CX:][:, ::-1]], 1)
        ink = (left == C['ink']) | (right == C['ink']) | (right == 0)
        rails[kind+'_left'], rails[kind+'_right'] = left, np.where(ink, left, right)
    d, d_swaps, _ = master(decks)
    n, n_swaps, _ = master(rails)
    d_swaps = {k: v for k, v in d_swaps.items() if v}
    lay = []
    def put(part, im, z, x, y, w, h, where, sides, *a):
        """one piece and how it lies: sides = (x, words) of each time it is laid"""
        words = ('flat' if 'deck' in part else 'stands')+' repeat_y'*(where == 'more')
        q = S.cut(f'{name}_ns_{part}', im, z, (CX+x, y), (w, h), words, *a)
        for x, words in sides:
            lay.append((where, q['name'], x, q['at'][1], words))
            if part.startswith('deck') and where == 'more':       # 16 px long: laid twice a step
                other = 'mirror' if words != 'mirror' else ''
                lay.append((where, q['name'], x, q['at'][1]-T, other if not red else words))
    m, half = slice(W, None), slice(CX, None)
    for part in ('side', 'mid', 'one') if red else ('',):
        sides = [(x, words) for p, x, words in ACROSS if p == part] if red else [(-40, '')]
        x, w, part = sides[0][0], 1 if red else 5, 'deck'+'_'*red+part
        put(part+'_far', d[:, :W], dz, x, cut-6*T, w, 6, 'end', sides, near, None, d_swaps)
        put(part+'_more', d[:, m], ez, x, cut-T, w, 1, 'more', sides, None, None, d_swaps)
        put(part, d[:, :W], dz, x, cut, w, 8, 'start', sides, near, None, d_swaps)
    rails_ns(S, name, args, crest, n, nz, oz, n_swaps, lay)
    S.build(f'{name}_ns', (0, -MORE), f" rise {args['A']} half 69", *lay)


# the crooked planks, and what stands and swims by the water -----------------------------------
PLANKS = [(48, 116, 64, 88, 1), (100, 124, 82, 118, 0), (116, 188, 100, 124, 1),
          (176, 200, 92, 140, 0), (190, 268, 118, 142, 1)]          # the picture's runs
RUN, OVER = 96, 48                          # repeat: the boards come back after so many px


def wood(u, q):
    """boards 6 px wide, a joint every 38 px, one in three dark; u along them, q across"""
    s = np.floor(q/6)
    f = q-s*6
    r = np.sin(s*91.7+np.floor((u+s*23)/38)*17)*437
    r = r-np.floor(r)
    o = np.where(r < .3, C['rust'], C['orange'])
    g = ((u+s*31) % 29 < 9) & (np.floor(f) == 3)
    o = np.where(g, np.where(o == C['rust'], C['wine'], C['rust']), o)
    o[f < 1] = C['wine']
    o[(f >= 1) & (f < 2) & (r > .3)] = C['sand']
    o[np.abs((u+s*23) % 38) < 1] = C['wine']
    return o


def joined(runs, long):
    """repeat: the boards of some of the picture's runs in one strip of long px. runs = (first px of
    the strip, its px in the picture, how many boards further across); each board changes from one
    to the next at a joint of either, never in a line with its neighbours"""
    def seam(b, a, i):
        """where board b goes over from run i-1 to run i, near a: not close to another joint"""
        def joint(run, p):
            _, at, more = run
            return (p-run[0]+at+(b+more)*23) % 38 == 0
        old, new = runs[i-1], runs[i]
        old = (old[0]-(long if i == 0 else 0), *old[1:])
        def free(run, p, step):
            return next(k for k in range(1, 39) if joint(run, p+k*step))
        spots = [p for p in range(a-26, a+27) if (joint(old, p) and free(new, p, 1) > 9)
                 or (joint(new, p) and free(old, p, -1) > 9)]
        return min(spots, key=lambda p: abs(p-a))

    def paint(u, q):
        o = np.zeros(u.shape, int)
        s, p = np.floor(q/6).astype(int), np.floor(u).astype(int) % long
        for b in np.unique(s):
            at = [seam(b, a, i) for i, (a, _, _) in enumerate(runs)]
            for i, (a, start, more) in enumerate(runs):
                end = at[(i+1) % len(runs)]+(long if i == len(runs)-1 else 0)
                for turn in (-long, 0, long):
                    on = (s == b) & (p >= at[i]+turn) & (p < end+turn)
                    k = p-turn+.5-a+start
                    o[on] = wood(k, q+more*6)[on]
                    o[on & (p == at[i]+turn)] = C['wine']
        return o
    return paint


class Planks:
    """straight runs of low boards on posts, 24 px across"""
    H = 6

    def __init__(s, x0, x1, Y0, Y1, along, posts=True, paint=None):
        s.x0, s.x1, s.Y0, s.Y1, s.along, s.posts, s.wood = x0, x1, Y0, Y1, along, posts, paint

    def parts(s, x, Y, z):
        o = np.zeros(x.shape, int)
        H = s.H
        o[(x >= s.x0) & (x < s.x1) & (Y >= s.Y0) & (Y < s.Y1) & (z < H) & (z > H-3)] = 1
        for px in (s.x0+3, s.x1-3) if s.posts else ():
            for py in (s.Y0+2, s.Y1-2):
                o[(np.abs(x-px) < 1.6) & (np.abs(Y-py) < 1.6) & (z < H+2.5) & (z >= -2)] = 3
        return o

    def paint(s, m, x, Y, z):
        o = s.wood(x, Y) if s.along else s.wood(Y, x)
        o[(m == 1) & (z < s.H-1.1)] = C['wine']
        p = m == 3
        side = np.where((x-s.x0) % 3 < 1, C['rust'], C['wine'])
        o[p] = np.where(z > s.H+1.4, C['orange'], side)[p]
        return o

    def draw(s, h, w):
        v = Cam(h, w)
        m, _, on = v.solid(s.parts, s.H+4, s.paint, zmin=-2, jump=3)
        v.z = np.where(on, np.maximum(v.z, 1), 0)                # a line loses to a board or a post
        return v


def planks(S):
    """a run's boards, laid over its whole length and cut there; its two ends are posts and ink"""
    h, w, x0, Y0 = 200, 320, 32, 64
    # along: the picture's third run (y 118) and its first (y 64), 9 boards further north
    along = joined([(0, 190, 9), (56, 48, 0)], RUN)
    across = joined([(0, 92, 0)], OVER)
    a = Planks(x0-32, x0+RUN+32, Y0, Y0+24, 1, False, lambda x, Y: along(x-x0, Y)).draw(h, w)
    S.cut('planks_mid', a.im, a.z, (x0, Y0-8), (6, 2), 'flat repeat_x')
    b = Planks(x0, x0+RUN, Y0, Y0+24, 1, True, lambda x, Y: along(x-x0, Y)).draw(h, w)
    c = Planks(x0, x0+RUN, Y0, Y0+24, 1, False, lambda x, Y: along(x-x0, Y)).draw(h, w)
    post = (b.im != c.im) | (b.m == 3) | ((b.xx < x0) & (b.im > 0))
    S.cut('planks_end', np.where(post, b.im, 0), b.z, (x0-1, Y0-9), (1, 3), 'stands')
    x0, Y0 = 176, 60                                # its place on the picture: the boards' lines
    a = Planks(x0, x0+24, Y0-32, Y0+OVER+32, 0, False, lambda Y, x: across(Y-Y0, x)).draw(h, w)
    S.cut('planks_over', a.im, a.z, (x0-4, Y0-6), (2, 3), 'flat repeat_y')
    ends = [Planks(x0, x0+24, Y0, Y0+OVER, 0, k, lambda Y, x: across(Y-Y0, x)).draw(h, w)
            for k in (True, False)]
    b, c = ends
    front = (b.m == 1) & (b.z < Planks.H-1.1)
    post = (b.im != c.im) | (b.m == 3) | ((b.im != a.im) & (b.im > 0)) | front
    im = np.where(post, b.im, 0)
    S.cut('planks_far', im, b.z, (x0-4, Y0-9), (2, 1), 'stands')
    S.cut('planks_fore', im, b.z, (x0-4, Y0+OVER-12), (2, 1), 'stands')


IRIS = """
..i.p..
.iipip.
ipisppi
.ppipp.
..ppp..
...g...
l..g..l
.l.gl.g
.gllglg
..glgg.
..glgg.
...gg.."""
PAD = '..lllll..\n.llllggl.\nllllg..gg\n.gllllgg.\n..ggggg..'
KOI = '..rr....\nWrrWWr.r\n.WrrW.r.', '..rr....\nWrrWWrr.\n.WrrW..r'
LANTERN = """
.......kk.......
......kyyk......
....kkyybbkk....
..kkyyyybbbbkk..
.kyyyybbbbbnnnk.
kkkkkkkkkkkkkkkk
...kybbbbbbnk...
...kykssssknk...
...kykssooknk...
...kykssooknk...
...kybkkkkbnk...
..kkkkkkkkkkkk..
.kyyybbbbbbnnnk.
..kkkkkkkkkkkk..
.....kybbnk.....
.....kybbnk.....
.....kybbnk.....
.....kybgnk.....
.....kyblgk.....
.....kybbnk.....
....kyybbnnk....
...kyybbbbnnk...
..kylbbbbbgnnk..
..klgllbbglgnk..
...kkkkkkkkkk..."""


def props(S):
    """what stands by the bridges and lives in the water"""
    looks = dict(sandstone={C['sky']: C['sand'], C['blue']: C['orange'], C['navy']: C['wine']})
    for name, text, words, d in (
            ('lantern', LANTERN, 'stands', looks), ('iris', IRIS, 'stands', None),
            ('pad', PAD, 'flat', None), ('koi_a', KOI[0], 'flat', None),
            ('koi_b', KOI[1], 'flat', None)):
        a = grid(text)
        up = -a.shape[0] % T if words == 'stands' else 0        # the feet on the tile's last row
        im = np.pad(a, ((up, 0), (0, 0)))
        z = np.arange(im.shape[0])[::-1, None]*np.ones(im.shape) if up else im*0
        S.cut(name, im, z, (0, 0), (-(-im.shape[1]//T), im.shape[0]//T or 1), words, None, None, d)


# the felled giant -----------------------------------------------------------------------------
CZ, RZ, RY, DK = 5, 28, 33, 26              # its heart's height, its radii, the hewn top's height
HALF = RY*np.sqrt(1-((DK-CZ)/RZ)**2)
BARK = ('ink', 'navy', 'wine', 'rust', 'rust', 'orange')


def tone_of(names, lum):
    return np.array([C[n] for n in names])[np.clip(lum*len(names), 0, len(names)-.01).astype(int)]


def bark(u, a, lum):
    """u along the trunk, a round it: long plates with dark grooves"""
    g = np.sin((a+3.2*np.sin(u*.045)+1.4*np.sin(u*.13))*.62)
    knob = np.sin(u*.21+np.floor(a/5)*2.1) > .86
    lum = lum-.20*(g > .55)-.10*knob+.10*(g < -.72)
    return tone_of(BARK, np.clip(lum, .02, .99))


def hewn(u, w, knots=HALF*.35):
    """the flat top: pale wood, long grain, a worn lighter middle; knots: how far off the middle"""
    c, k = np.full(u.shape, C['orange']), np.floor(w/3.)
    r = np.sin(k*37.7+1)*43758
    r = r-np.floor(r)
    c[((u+r*90) % (34+r*40) < 9+r*14) & (np.floor(w) % 3 == 0)] = C['rust']
    c[(np.abs(w) < HALF*.45) & ((u*.5+r*50) % 23 < 9) & (np.floor(w) % 3 == 1)] = C['sand']
    knot = np.hypot(u % 71-34, (w-knots)*1.6)
    for d, n in ((5, 'rust'), (3.4, 'wine'), (1.6, 'ink')):
        c[knot < d] = C[n]
    c[(np.abs(w) > HALF-1.4) | (w > HALF-1.2)] = C['sand']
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


GX0, GX1, GY = 84, 246, 112             # the giant's ends and its middle line on the picture


def banks(axis, h, w):
    """the heights of the ramps as they are laid: the trunk is drawn against them, so its ink runs
    where the earth ends"""
    z = np.zeros((h, w))
    for way, (x0, _, tw, _, lift) in RAMPS.items():
        if (way == 'we') == (axis == 'we'):
            v = ramp(way, x0, lift, h, w)
            one, rim = np.where(v.on, v.z, 0), v.bank & (v.yy < GY-DK)
            one, rim = one[:, x0:x0+tw*T], rim[:, x0:x0+tw*T]
            for x, a in ((x0, one), (GX1-2 if axis == 'we' else 2*GNX-x0-tw*T, one[:, ::-1])):
                if x == GX1-2:                  # the small root lies over the east bank's rim
                    a = np.where(rim[:, ::-1] & (np.arange(tw*T) > 17), 0, a)
                z[:, x:x+tw*T] = np.maximum(z[:, x:x+tw*T], a)
    return z


def trunk_we(knots=HALF*.35, h=200, w=320, x0=GX0, x1=GX1, Y0=GY):
    """broken end left, hewn top, bark on its south side, roots right"""
    def jag(Y, z):
        return (x0-6+11*np.abs(((Y*.13+z*.11) % 1)-.5)*2
                + 8*np.abs(((Y*.049+z*.05+.3) % 1)-.5)*2)
    roots = tubes([
        ((x1-26, Y0+16, 10, 15), (x1+4, Y0+28, 10, 10), (x1+24, Y0+44, 3, 4), (x1+34, Y0+48, 0, 2)),
        ((x1-26, Y0-14, 12, 15), (x1+2, Y0-26, 18, 10), (x1+20, Y0-38, 30, 5),
         (x1+24, Y0-40, 42, 2)),
        ((x1-6, Y0-26, 12, 9), (x1+22, Y0-34, 8, 5), (x1+38, Y0-44, 6, 2)),
        ((x1-20, Y0+26, 0, 10), (x1-2, Y0+46, 0, 5), (x1+16, Y0+58, 0, 2))])

    def parts(x, Y, z):
        a = np.arctan2(z-CZ, Y-Y0)
        rr = np.hypot((Y-Y0)/RY, (z-CZ)/RZ)/(1+.022*np.sin(a*9+x*.03))
        body = (rr < 1) & (x > jag(Y, z)) & (x < x1-2) & (z < DK)
        top = np.abs(Y-Y0) < HALF+1
        r2 = roots(x, Y, z) & ~(top & (z > DK-3)) & (z >= 0)
        o = np.where(r2, 4, 0)
        o = np.where(body, np.where(x < jag(Y, z)+7, 3, 2), o)
        return np.where(body & (z >= DK-1.1), np.where(top, 1, 2), o)

    v = Cam(h, w)
    v.z = banks('we', h, w)

    def paint(m, x, Y, z):
        a = np.arctan2((z-CZ)/RZ, (Y-Y0)/RY)
        o = bark(x, a*34, np.clip(.40+.62*np.sin(a), 0, 1))
        o = np.where(m == 1, hewn(x, Y-Y0, knots), o)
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


GNX, GNS, GNN, RX = 160, 152, 58, 33        # south to north: its middle line, its south and north


def trunk_ns(knots=4.5, h=180, w=320):
    """the cut end faces you, the hewn top runs away from you, both flanks fall off"""
    X0, Ys, Yn = GNX, GNS, GNN
    def parts(x, Y, z):
        a = np.arctan2(z-CZ, x-X0)
        rr = np.hypot((x-X0)/RX, (z-CZ)/RZ)/(1+.022*np.sin(a*9+Y*.03))
        jag = (Yn-6+11*np.abs(((x*.13) % 1)-.5)*2+8*np.abs(((x*.049+.3) % 1)-.5)*2)
        body = (rr < 1) & (Y < Ys) & (Y > jag) & (z <= DK)
        o = np.where(body, np.where(Y > Ys-1.4, 3, 2), 0)
        return np.where(body & (z >= DK-1.1), 1, o)

    def paint(m, x, Y, z):
        a = np.arctan2((z-CZ)/RZ, (x-X0)/RX)
        o = bark(Y*1.3, a*34, np.clip(.46+.30*np.sin(a)-.36*np.cos(a), .12, 1))
        o = np.where(m == 1, hewn(Y, -(x-X0), knots), o)
        q, r = m == 3, np.hypot((x-X0)/RX, (z-CZ)/RZ)*30+1.2*np.sin(a*5)
        ring = np.where(r % 5 < 1.4, C['orange'], C['sand'])
        ring = np.where(r > 27, C['wine'], np.where(r > 25.5, C['rust'], ring))
        ring[(np.abs(np.sin(a*2.5+.4)) < .05) & (r > 9)] = C['rust']
        o[q] = ring[q]
        return o
    v = Cam(h, w)
    v.z = banks('ns', h, w)
    v.solid(parts, 30, paint)
    return v


NONE = 99                                       # no knot on the wood


def trunks(S):
    """the giant from west to east as the picture has it, and from south to north; a longer one
    repeats a stretch that ends as it begins, without its knot"""
    v, plain = trunk_we(), trunk_we(NONE)
    for a in (v, plain):                        # repeat: one tile for the ink under the trunk
        a.im[142, 94:213], a.im[143:145, 94:213], a.im[145, 94:213] = C['wine'], C['ink'], 0
        a.z[142:146, 94:213] = 0
        rim = a.z[:GY-DK, GX1+16:]              # and so it stands higher there
        rim[a.im[:GY-DK, GX1+16:] > 0] += DK
    looped = (('west', v, 73, 5, 'start'), ('more', plain, 153, 3, 'more'),
              ('mid', v, 153, 3, 'end'))
    lay = []
    for part, a, x, w, where in looped:
        q = S.cut(f'giant_we_{part}', a.im, a.z, (x, 62), (w, 6),
                  'stands'+' repeat_x'*(where == 'more'))
        lay.append((where, q['name'], x-GX0, q['at'][1]+CY-GY, ''))
    body = (v.xx < 249) & (v.yy >= 62) & (v.yy < 142)
    for part, x, y, m in (('east', 201, 62, body), ('root', 225, 21, ~body & (v.yy < 111)),
                          ('foot', 201, 109, ~body & (v.yy >= 111))):
        im = np.where(m & (v.xx >= 201), v.im, 0)
        q = S.cut(f'giant_we_{part}', im, v.z, (x, y), (6, 8), 'stands')
        lay.append(('end', q['name'], x-GX0, q['at'][1]+CY-GY, ''))
    S.build('giant_we', (48, 0), ' shadow 1', *lay)
    v, plain = trunk_ns(), trunk_ns(NONE)
    for a in (v, plain):
        for k in (a.im, a.z):
            for x in (slice(120, 136), slice(184, 200)):
                k[89:121, x] = k[57:89, x]      # repeat: the bark comes back after 32 px
            k[57:, 168:184] = k[57:, 136:152][:, ::-1]      # and the wood's east is its west
    lay = []
    for part, a, y, h, where in (('far', v, 25, 4, 'end'), ('more', plain, 57, 2, 'more'),
                                 ('near', v, 89, 4, 'start')):
        q = S.cut(f'giant_ns_{part}', a.im, a.z, (120, y), (5, h),
                  'stands'+' repeat_y'*(where == 'more'))
        lay.append((where, q['name'], 120-GNX, q['at'][1]+CY-GNS, ''))
    S.build('giant_ns', (0, -32), ' shadow 1', *lay)


# the earth ramps up to the giant --------------------------------------------------------------
def wob(x, s=0):
    return 2.4*np.sin(x*.11+s)+1.6*np.sin(x*.23+s*2)


def ramp(way, x0, lift, h=200, w=320):
    """the west ramp ('we'), or both of the other giant ('far', 'near'): a road with log steps
    between grass banks that end in blades. grass that is as light as the ground stays empty"""
    v = Cam(h, w)
    def height(x, Y):
        if way == 'we':
            r, out = (DK-2)*np.clip((x-26)/44, 0, 1), np.abs(Y-GY)-25-wob(x)*.5
            return np.where((x > 26) & (x < 100), np.clip(r-np.maximum(0, out)*1.1, 0, DK), 0)
        near = way == 'near'
        r = (GNS+34-Y)/32 if near else (Y-6)/34
        half = 13+np.clip(Y-GNS, 0, 40)*.32 if near else 21
        out = np.abs(x-GNX)-half-wob(Y)*.4
        here = (Y > GNS-4) if near else Y < GNN+8
        rise = np.clip(r, 0, 1)*(DK-2)-np.maximum(0, out)*(2.6 if near else 1.2)
        return np.where(here, np.clip(rise, 0, DK), 0)
    on = np.zeros((h, w), bool)
    for z in np.arange(DK+3, -.01, -STEP):
        up = height(v.xx+.5, v.yy+.5+z)
        hit = ~on & (up >= z-.01) & (up > .2) & (up-z <= 1.7)
        air = ~on & (up >= z-.01) & (up > .2) & ~hit
        on |= hit | air
        v.z[hit] = z
        v.m = np.where(air, 2, v.m) if z < DK+3 else np.where(air, 2, 0)
    on &= v.m == 0
    Yw = v.yy+v.z
    if way == 'we':
        d, along, every = np.abs(Yw-GY)-21-wob(v.xx, 1)*.4, v.xx*.9, 12
    else:
        near = way == 'near'
        side = 14+np.clip(Yw-GNS, 0, 40)*.32 if near else 19
        d, along, every = np.abs(v.xx+.5-GNX)-side-wob(v.yy, 1)*.4, -Yw if near else Yw, 9
    v.im[on] = C['sand']
    # the log steps: a lit top, a dark foot
    step = (along+wob(v.xx, 1)*.4)/every
    f, hole = step-np.floor(step), (v.xx*7+np.floor(step)*31) % 97 < 6
    road = on & (d < 0)
    v.im[road & (f > .72) & (f <= .86) & ~hole] = C['orange']
    v.im[road & (f > .60) & (f <= .72)] = C['rust']
    v.im[road & (f > .48) & (f <= .6) & ((v.xx+v.yy) % 2 == 0)] = C['orange']
    bank = on & (d > 0)
    v.im[bank] = C['green']
    blades = 3+3.*((v.xx*5) % 7 < 3)+2.*((v.xx*3) % 5 < 2)+wob(v.xx)
    v.im[bank & (v.z < blades)] = 0
    if way == 'we':                             # where a road's side would show through
        v.im[bank & (v.im == 0) & (v.xx < 66) & (np.abs(v.yy-GY) < 32)] = C['lime']
    v.im[on & (d > -1.2) & (d <= .2)] = C['rust']
    v.im[on & (d > .2) & (d < 2.6) & (v.yy % 4 < 2)] = C['green']
    v.im[on & (d > -4) & (d <= -1.2) & ((v.yy*5+v.xx*3) % 13 < 2)] = C['green']
    # repeat: the light blades of the bank are one tile, a few dashes lie on the road's upper side
    speck = on & (d > 5) & (v.z > blades+1)
    row = (v.yy-np.array(lift)[np.clip((v.xx-x0)//T, 0, len(lift)-1)]) % T
    for x, y, long in SPECKS:
        v.im[speck & ((v.xx-x0) % T == x) & (row >= y) & (row < y+long)] = C['lime']
    for x, y in DASHES[way]:
        v.im[road & (v.im == C['sand']) & (v.yy == y) & (v.xx >= x) & (v.xx < x+3)] = C['orange']
    v.on, v.bank = on, bank
    return v


# a west ramp's speck: its px in the tile and how long it is
SPECKS = ((1, 3, 2), (2, 5, 1), (5, 10, 2), (6, 12, 1), (8, 1, 1), (9, 2, 2), (11, 7, 1),
          (12, 8, 3), (15, 13, 2), (0, 15, 1), (3, 15, 1), (7, 6, 1))
DASHES = dict(we=((34, 97), (47, 86), (65, 72), (82, 66)), far=((146, 20), (150, 33)),
              near=((148, 133), (141, 152)))


# way: x and y of the piece on the picture, its size in tiles, each column's lift
RAMPS = dict(we=(30, 48, 4, 8, (0, 0, 14, 14)), far=(112, 6, 3, 4, (0, 0, 0)),
             near=(128, 118, 2, 5, (0, 0)))


def ramps(S):
    """the giant's ramps. west to east: the west one, its mirror is the east one; south to north:
    the west half of each, its mirror is the other half"""
    for way, (x0, y0, w, h, lift) in RAMPS.items():
        v = ramp(way, x0, lift)
        name = dict(we='giant_we_ramp', far='giant_ns_ramp_far', near='giant_ns_ramp')[way]
        free = np.zeros(v.im.shape, bool)
        if way != 'we':
            free[:, GNX:] = True
        q = S.cut(name, v.im, v.z, (x0, y0), (w, h), 'flat', free, lift, None, 12)
        base = (GX0, GY) if way == 'we' else (GNX, GNS)
        x, y = x0-base[0], q['at'][1]+CY-base[1]
        build = S.builds['giant_we' if way == 'we' else 'giant_ns']
        where = 'end' if way == 'far' else 'start'
        # the east ramp begins where the trunk ends
        east = ('end', name, GX1-GX0-2, y, 'mirror') if way == 'we' else \
            (where, name, -x-w*T, y, 'mirror')
        first = [(where, name, x, y, ''), east]
        build[2][:0] = first


# the files ------------------------------------------------------------------------------------
def pack(pieces):
    """shelves of 32 tiles, high pieces first"""
    x = y = high = 0
    for q in sorted(pieces, key=lambda q: -q['h']):
        if x+q['w'] > 32:
            x, y, high = 0, y+high, 0
        q['tx'], q['ty'] = x, y
        x, high = x+q['w'], max(high, q['h'])
    return y+high


def write(S):
    rows = pack(S.pieces)
    im, z = np.zeros((rows*T, 32*T), np.uint8), np.zeros((rows*T, 32*T, 3), np.uint8)
    lines = []
    for q in S.pieces:
        x, y, own = q['tx'], q['ty'], []
        z[y*T:(y+q['h'])*T, x*T:(x+q['w'])*T, 0] = q['z']
        for (c, r), (t, flip) in sorted(q['cells'].items()):
            u, v = t['piece']['tx']+t['at'][0], t['piece']['ty']+t['at'][1]
            if (u, v) == (x+c, y+r):
                im[v*T:v*T+T, u*T:u*T+T] = q['im'][r*T:r*T+T, c*T:c*T+T]
            else:
                own.append(f'{c},{r}={u},{v}{flip}')
        lines.append(f"{q['name']} {x} {y} {q['w']} {q['h']} {q['words']}")
        if any(q['lift']):
            lines.append('  lift '+' '.join(map(str, q['lift'])))
        for i in range(0, len(own), 8):
            lines.append('  like '+' '.join(own[i:i+8]))
        if q.get('dry'):
            lines.append('  dry '+' '.join(NAMES[c] for c in q['dry']))
        for look, d in q['swaps'].items():
            d = [f'{NAMES[a]}={NAMES[b]}' for a, b in d.items()]
            lines += [f'  look {look} '+' '.join(d[i:i+6]) for i in range(0, len(d), 6)]
    lines += ['', 'builds']
    for name, (step, note, lay) in S.builds.items():
        lines.append(f'build {name} {step[0]} {step[1]}{note}')
        lines += [f'  {part} {piece} {x} {y} {words}'.rstrip() for part, piece, x, y, words in lay]
    text = HEAD.strip('\n').split('\n')+[f'{len(S.tiles)} tiles drawn.', '', 'pieces']+lines
    assert max(map(len, text)) <= 100, [n for n in text if len(n) > 100]
    img = Image.fromarray(im)
    img.putpalette([c >> k & 255 for c in RGB for k in (16, 8, 0)])
    img.save(HERE/'bridge.png', transparency=0)
    Image.fromarray(z).save(HERE/'bridge_height.png')
    (HERE/'bridge.txt').write_text('\n'.join(text)+'\n')


# read back and lay ----------------------------------------------------------------------------
def load():
    """name -> piece, name -> build, from the three files alone"""
    im = np.array(Image.open(HERE/'bridge.png'))
    z = np.array(Image.open(HERE/'bridge_height.png'))[..., 0]
    P, B, now, text = {}, {}, None, (HERE/'bridge.txt').read_text()
    for line in text[text.index('\npieces\n')+8:].split('\n'):
        w = line.split()
        if len(w) < 2:
            continue
        if w[0] == 'build':
            now = B[w[1]] = dict(step=(int(w[2]), int(w[3])), lay=[])
            now.update({w[i]: int(w[i+1]) for i in range(4, len(w), 2)})
        elif line[0] != ' ':
            tx, ty, cw, ch = map(int, w[1:5])
            a = (slice(ty*T, (ty+ch)*T), slice(tx*T, (tx+cw)*T))
            now = P[w[0]] = dict(name=w[0], im=im[a].copy(), z=z[a], lift=[0]*cw, looks={},
                                  dry=[], words=w[5:])
        elif w[0] == 'lift':
            now['lift'] = list(map(int, w[1:]))
        elif w[0] == 'dry':
            now['dry'] = [C[c] for c in w[1:]]
        elif w[0] == 'like':
            for cell in w[1:]:
                c, r, u, v, flip = re.match(r'(\d+),(\d+)=(\d+),(\d+)(\w*)', cell).groups()
                c, r, u, v = map(int, (c, r, u, v))
                t = im[v*T:v*T+T, u*T:u*T+T]
                t = t[:, ::-1] if 'm' in flip else t
                now['im'][r*T:r*T+T, c*T:c*T+T] = t[::-1] if 't' in flip else t
        elif w[0] == 'look':
            now['looks'].setdefault(w[1], {}).update(
                {C[a]: C[b] for a, b in (p.split('=') for p in w[2:])})
        else:
            now['lay'].append((w[0], w[1], int(w[2]), int(w[3]), w[4:]))
    for q in P.values():                            # the lift: each column at its own height
        h = q['im'].shape[0]+max(q['lift'])
        for k in ('im', 'z'):
            q[k] = np.concatenate([np.pad(q[k][:, c*T:c*T+T], ((d, h-q[k].shape[0]-d), (0, 0)))
                                   for c, d in enumerate(q['lift'])], 1)
    return P, B


WATER = (C['blue'], C['sky'], C['navy'])
DIM = np.array([C[n] for n in ('clear ink navy navy red rust navy orange green orange navy navy '
                               'purple blue pink sky').split()])       # a colour seen in the water


class Land:
    """a ground with a height a px. where two pieces meet the higher px wins, at a tie the later"""
    def __init__(s, im):
        s.im, s.z, s.on = im.copy(), np.zeros(im.shape), np.zeros(im.shape, bool)
        s.h, s.w = im.shape
        s.yy, s.xx = np.mgrid[0:s.h, 0:s.w]
        s.wet, s.laid = np.isin(im, WATER), []
        s.tall = np.zeros(im.shape, bool)
        s.who, s.names = np.zeros(im.shape, int), ['none']      # which piece a px comes from

    def put(s, im, z, x, y, dry, flat, name):
        a, b = max(0, -y), max(0, -x)
        im, z = im[a:s.h-y, b:s.w-x], z[a:s.h-y, b:s.w-x].astype(float)
        dry = dry[a:s.h-y, b:s.w-x]
        at = (slice(y+a, y+a+im.shape[0]), slice(x+b, x+b+im.shape[1]))
        m = (im > 0) & ((z >= s.z[at]) | ~s.on[at])
        s.im[at][m], s.z[at][m] = im[m], z[m]
        s.on[at] |= m
        s.tall[at] |= m & (not flat) & (z > 0)
        s.names.append(name)
        s.who[at][m] = len(s.names)-1
        r, c = np.nonzero((im > C['ink']) & ~dry)
        s.laid.append((y+a+r, x+b+c, z[r, c], im[r, c], flat))

    def piece(s, q, x, y, words=(), look='', cut=None):
        z, dry = q['z'], np.isin(q['im'], q['dry'])
        side = [w for w in words if w in ('left', 'right')]
        swap = dict(q['looks'].get('_'.join([look]*bool(look)+side), {}))
        if 'far' in words:
            swap.update(q['looks'][look+'_far'])
        im = swapped(q['im'], swap)
        if cut:
            im, z, dry = im[cut], z[cut], dry[cut]
        if 'mirror' in words:
            im, z, dry = im[:, ::-1], z[:, ::-1], dry[:, ::-1]
        s.put(im, z, x, y, dry, 'flat' in q['words'], q['name'])

    def down(s, m, soft=False):
        """a shadow: a step down the shade ramp"""
        s.im[m] = np.where(s.im[m] == C['lime'], C['green'], np.where(
            s.im[m] == C['green'], C['green'], DOWN[s.im[m]]))

    def bridge(s, P, B, name, x, y, n=0, look='', f=0, nudge=None):
        """a build n steps longer: its start at (x, y), n times more, its end n steps on"""
        b, west = B[name], name.endswith('_we')
        (dx, dy), rise, half = b['step'], b.get('rise'), b.get('half')
        if rise:                                                    # its shadow on the water
            u = s.xx-x if west else y-s.yy
            u = np.where(u < 0, u, np.maximum(0, u-n*MORE))
            if west:
                top = 4+rise*np.clip(1-(u/half)**2, 0, 1)
                m = (np.abs(u) < half-6) & (s.yy > y-44) & (s.yy < y+44+top*.22)
            else:
                wave = 1.2*np.sin(s.yy*.8+2*np.pi*f/32)
                m = (np.abs(s.xx-x-7) < 46+wave) & (np.abs(u) < half-4)
            s.down(m & np.isin(s.im, (C['blue'], C['sky'])))
        for part, piece, px, py, words in b['lay']:
            for i in dict(start=[0], end=[n], more=range(n))[part]:
                s.piece(P[piece], x+px+i*dx+(piece == nudge), y+py+i*dy, words, look)
        if rise and west:
            seen = s.mirror(y+44, f, b['down'])
            hole = np.hypot(np.where(u < 0, u+.5, u+.5*(u > 0)), np.maximum(0, s.yy-(y+44)))
            hole = s.wet & ~s.on & ~seen & (hole < b['hole']) & (s.yy > y) & \
                (s.yy < y+44+b['hole']) & ((s.yy*3+f//8) % 7 != 0)
            s.im[hole] = C['navy']
        if 'shadow' in b:
            s.down(moved(s.tall, 7, 5) & ~s.tall & (s.z <= .5))

    def run(s, P, x0, x1, Y0, Y1, begin=0, nudge=None):
        """one straight run of planks; begin = the px of the boards' piece it starts with"""
        def boards(q, long, px, py, axis):
            k = begin % q['im'].shape[axis]
            while long > 0:
                now = min(long, q['im'].shape[axis]-k)
                cut = [slice(None)]*2
                cut[axis] = slice(k, k+now)
                s.piece(q, px, py, cut=tuple(cut))
                px, py = (px+now, py) if axis else (px, py+now)
                long, k = long-now, 0
        t = lambda n: int(nudge == n)
        if x1-x0 > 24 or Y1-Y0 == 24:
            boards(P['planks_mid'], x1-x0, x0+t('planks_mid'), Y0-8, 1)
            s.piece(P['planks_end'], x0-1+t('planks_end'), Y0-9)
            s.piece(P['planks_end'], x1-15, Y0-9, ('mirror',))
        else:
            boards(P['planks_over'], Y1-Y0+1, x0-4+t('planks_over'), Y0-6, 0)
            s.piece(P['planks_far'], x0-4, Y0-9)
            s.piece(P['planks_fore'], x0-4+t('planks_fore'), Y1-12)

    def planks(s, P, runs, f=0, nudge=None):
        for r in runs:
            s.run(P, *r, nudge)
        low = s.on & (s.z >= 1)
        s.down(moved(low, 5, 1) & ~s.on & np.isin(s.im, (C['blue'], C['sky'])))
        s.mirror(min(r[2] for r in runs)-4, f, 0)

    def mirror(s, Y1, f, off):
        """the water shows what stands over it: a px at height z lies 2 z further down, the lower
        one is seen; the walkway shows its dark underside. further from Y1 ripples pull it apart"""
        near, col = np.full(s.im.shape, 999.), np.zeros(s.im.shape, int)
        for flat in (False, True):
            for r, c, z, k, of in s.laid:
                if of != flat:
                    continue
                for up in (0, 1):                       # a slope leaves no gap between its px
                    y = (r+2*z+off-up).astype(int)
                    ok = (y >= 0) & (y < s.h) & (z > 0)
                    order = np.argsort(-z[ok], kind='stable')
                    yy, xx, zz = y[ok][order], c[ok][order], z[ok][order]+up*.6
                    kk = np.full(len(yy), C['navy']) if flat else DIM[k[ok][order]]
                    better = zz < near[yy, xx]
                    near[yy[better], xx[better]], col[yy[better], xx[better]] = \
                        zz[better], kk[better]
        wave = np.round(1.4*np.sin(s.yy*.55+2*np.pi*f/32)*np.clip((s.yy-Y1+8)/20, 0, 1)).astype(int)
        col = col[s.yy, np.clip(s.xx+wave, 0, s.w-1)]
        far = np.clip((s.yy-Y1)/60, 0, 1)
        gap = ((s.yy*3+f//8) % 7 == 0) | ((s.yy*5+(s.xx+f//4)//9*3) % 11 < 1+4*far)
        on = s.wet & (col > 0) & ~gap & ~s.on
        s.im[on] = col[on]
        s.laid = []
        return on

    def stand(s, a, x, Y, z=0):
        """a sprite upright at (x, Y) on height z, hidden where something nearer covers it"""
        c = Cam.__new__(Cam)
        c.im, c.z, c.h, c.w = s.im, s.z, s.h, s.w
        c.stand(a, x, Y, z)


# the check ------------------------------------------------------------------------------------
ROOT = HERE.parents[3]
OUT = ROOT/'agent/scratch/world/cut/bridge'


def scratch():
    """the code that drew the accepted pictures: for the ground, the trees and the hero"""
    folder = str(ROOT/'agent/scratch/world/tiles')
    sys.dont_write_bytecode = True
    if folder not in sys.path:
        sys.path[:0] = [folder]
    import bridges
    import bridges3
    return bridges, bridges3


def whole(q):
    """a small piece without its empty rows and columns"""
    ys, xs = np.nonzero(q['im'])
    return q['im'][ys.min():ys.max()+1, xs.min():xs.max()+1]


def garden(s, P, irises, pads, f, koi=()):
    """irises with their image in the water, lily pads, koi that swim round"""
    a = whole(P['iris'])[::-1]
    a = np.where(a > 0, DIM[a], 0)
    for x, Y in irises:
        for j in range(a.shape[0]):
            o = int(round(1.2*np.sin(j*.7+2*np.pi*f/32)*min(1, j/4)))
            for i in range(a.shape[1]):
                X, y = int(round(x-a.shape[1]/2))+i+o, Y+1+j
                if (j*3+f//8) % 7 and a[j, i] and 0 <= y < s.h and s.wet[y, X] and not s.on[y, X]:
                    s.im[y, X] = a[j, i]
    def swims(k, X, Y, water):
        at = np.s_[Y:Y+k.shape[0], X:X+k.shape[1]]
        if (s.z[at] < .5).all() and (not water or np.isin(s.im[at], WATER).all()):
            s.im[at] = np.where(k > 0, k, s.im[at])
    for x, y in pads:
        swims(whole(P['pad']), x, int(y+round(.6*np.sin(2*np.pi*f/64+x))), False)
    for i, (r, p, cx, cy) in enumerate(koi):
        t = 2*np.pi*(f/64+p)
        k = whole(P['koi_'+'ab'[(f//6+i) % 2]])
        swims(k if np.sin(t) > 0 else k[:, ::-1], int(cx+r*np.cos(t)), int(cy+r*.4*np.sin(t)), True)
    for x, y in irises:
        s.stand(whole(P['iris']), x, y)


BEGIN = (56, 0, 72, 0, 0)                       # where in the boards' piece each run begins


def pictures(P, B, nudge=None):
    """every accepted picture and its sisters from south to north, laid from the pieces:
    name -> (laid, drawn by the scratch code), each with .im and .z"""
    B2, B3 = scratch()
    keep = {(m, n): getattr(m, n) for m, n in (
        (B3, 'bow'), (B3, 'LAN'), (B3, 'WLAN'), (B2, 'planks'), (B2, 'grow_'), (B2, 'terrain'),
        (B2, 'tread'), (B2, 'verge'), (B2, 'dress'), (B2, 'cast'), (B2.Cam, 'solid'))}
    shots = {
        'bow-red': lambda: B3.red3(), 'moon-blue': lambda: B3.moon3(),
        'moon-sandstone': lambda: B3.moon3('sandstone'), 'bridge-planks': lambda: B3.zig3(),
        'giant-bridge': lambda: B2.giant_we(), 'ns bow': lambda: B3.red3('red', 'ns'),
        'ns moon blue': lambda: B3.moon3('stone', 'ns'),
        'ns moon sandstone': lambda: B3.moon3('sandstone', 'ns'),
        'ns giant': lambda: B2.giant_ns(), 'ns planks': lambda: B3.zig3('ns')}
    drawn = {n: fn() for n, fn in shots.items()}

    def to_cam(land):
        v = B2.Cam(land.im)
        v.im, v.z, v.wet, v.solid_on, v.land = land.im, land.z, land.wet, land.on, land
        return v

    def bow(axis, kind, D, A, L, f=0, low=None, c=None, *_, wall=0, **__):
        land = Land(low)
        land.bridge(P, B, f"{'moon' if wall else 'bow'}_{axis}", *c, 0, kind, f, nudge)
        v = to_cam(land)
        v.top_ = lambda u: 4+A*np.clip(1-(u/(L/2))**2, 0, 1)
        return v

    def red_bow(axis='we', kind='red', D=88, A=34, L=164, **k):
        return bow(axis, kind, D, A, L, **k)

    def any_bow(*a, **k):
        names = ('axis', 'kind', 'D', 'A', 'L', 'f', 'low', 'c', 'posts')
        k = {**dict(zip(names, a)), **k}
        k.pop('posts', 0)
        return red_bow(**k)

    def planks_(v, runs, hor):
        land = Land(v.im)
        order = [(*r[:4], b) for r, b in zip(runs, BEGIN)]
        land.planks(P, order, 0, nudge)
        v.__dict__.update(to_cam(land).__dict__)

    def terrain(low, *_, **__):
        v = to_cam(Land(low))
        v.slope = np.zeros(low.shape, bool)
        return v

    def solid(v, *_, **__):
        we = v.im.shape == (180, 320) and v.name == 'giant_we'
        v.land.bridge(P, B, v.name, *((GX0, GY) if we else (GNX, GNS)), nudge=nudge)
        no = np.zeros(v.im.shape, bool)
        return no.astype(int), no*0., no

    none = lambda *_, **__: None
    lamp = P['lantern']
    out = {}
    try:
        B3.bow, B3.LAN = any_bow, whole(lamp)
        B3.WLAN = swapped(whole(lamp), lamp['looks']['sandstone'])
        B2.planks = planks_
        B2.grow_ = lambda v, i, p, f, koi=(): garden(v.land, P, i, p, f, koi)
        for n in shots:
            if 'giant' in n:
                B2.terrain, B2.tread, B2.verge, B2.dress, B2.cast = terrain, none, none, none, none
                B2.Cam.solid, B2.Cam.name = solid, 'giant_ns' if 'ns' in n else 'giant_we'
                out[n] = shots[n](), drawn[n]
                for (m, k), old in keep.items():
                    if k in ('terrain', 'tread', 'verge', 'dress', 'cast', 'solid'):
                        setattr(m, k, old)
                continue
            out[n] = shots[n](), drawn[n]
    finally:
        for (m, k), v in keep.items():
            setattr(m, k, v)
    return out


def save(im, name, scale=1):
    img = Image.fromarray(im.repeat(scale, 0).repeat(scale, 1).astype(np.uint8))
    img.putpalette([c >> k & 255 for c in RGB for k in (16, 8, 0)])
    img.save(OUT/f'{name}.png')


WHY = {
    'bow_we_deck': 'west of the middle the yellow and orange boards come in another order (16 '
                   'boards are 5 tiles, the picture\'s never repeat); the short dark lines of a '
                   'board every 32 px, not 37',
    'bow_we_near': 'the east half is the west one mirrored, its posts lit from the west by a swap',
    'moon_we_deck': 'which bricks are pale: five bricks in 64 px, not 91, and the west half is the '
                    'east one mirrored and moved 32 px, the pale ones chosen near the picture\'s',
    'moon_we_near': 'as bow_we_near; the joints of its side are mirrored too',
    'planks': 'the boards of the picture\'s third and first run in one strip of 96 px (across: its '
              'second one, 48 px), begun at another px for each run',
    'giant_we_ramp': 'the east ramp is the west one mirrored, 2 px nearer the trunk; the light '
                     'blades of the bank are one tile; its light rim is left to the ground',
    'giant_we': 'one tile for the ink under the trunk',
    'bow_ns': 'the dark lines of the boards; every post has the size of the one at the crest',
    'moon_ns': 'bricks of 12 px, not 13, so that they come back after 48; the posts as bow_ns',
    'giant_ns': 'the wood\'s east is its west mirrored, the bark comes back after 32 px, the ramps '
                'are halves; no rock under the far ramp',
    'water': 'the mirror image is made from the pieces, a px or two off where a slope is steep; no '
             'caps in it',
    'ground': 'shadow or the rim of a bank on the ground beside a piece'}


def loose(on):
    """px of a bridge that hang on nothing"""
    got = np.zeros_like(on)
    r, c = np.nonzero(on)
    got[r[len(r)//2], c[len(r)//2]] = True
    while True:
        p = np.pad(got, 1)
        more = on & np.any([p[1+a:p.shape[0]-1+a, 1+b:p.shape[1]-1+b]
                            for a in (-1, 0, 1) for b in (-1, 0, 1)], 0)
        if (more == got).all():
            return on & ~got
        got = more


def of_pick(name):
    """an accepted picture as colour numbers"""
    a = np.array(Image.open(ROOT/f'agent/workfiles/art/picks/world-{name}.png').convert('RGB'))
    a = a.astype(int)
    rgb = np.array([[c >> 16, c >> 8 & 255, c & 255] for c in RGB])
    return ((a[..., None, :]-rgb[1:])**2).sum(-1).argmin(-1)+1


def check():
    P, B = load()
    every = pictures(P, B)
    total = {}
    for name, (v, was) in every.items():
        him = was.im if name.startswith('ns') else of_pick(name)
        differ, land = v.im != him, v.land
        total[name] = int(differ.sum())
        by = {}
        for r, c in zip(*np.nonzero(differ)):
            k = land.names[land.who[r, c]] if land.on[r, c] else \
                'water' if land.wet[r, c] else 'ground'
            by[k] = by.get(k, 0)+1
        kind = 'the drawing (no accepted picture)' if name.startswith('ns') else 'the picture'
        print(f'{name}: {total[name]} of {differ.size} px differ from {kind}')
        parts = ', '.join(f'{k} {n}' for k, n in sorted(by.items(), key=lambda e: -e[1]))
        print(textwrap.fill(parts, 96, initial_indent='   ', subsequent_indent='   '))
        for k in sorted({max((w for w in WHY if n.startswith(w)), key=len) for n in by}):
            print(textwrap.fill(f'why {k}: {WHY[k]}', 96, initial_indent='   ',
                                subsequent_indent='      '))
        tall = land.on & (was.z > 0) & (him == v.im) & (v.im != C['ink'])
        off = np.abs(np.maximum(was.z, 0)-v.z)[tall] > 1.5
        print(f'   heights more than a px off: {off.sum()} of {tall.sum()} px (no ink); loose px:',
              int(loose(land.on).sum()))
        line = np.full((v.h, 4), C['ink'], np.uint8)
        save(np.concatenate([him, line, v.im], 1), 'side_'+name.replace(' ', '_'), 3)
        far = np.where(differ, C['red'], np.where(land.on, C['navy'], 0))
        save(far, 'differ_'+name.replace(' ', '_'), 3)
    print('a piece one px too far east, px more that differ:')
    for piece in ('bow_we_deck_right', 'bow_we_near', 'moon_we_deck_left', 'moon_we_near',
                  'planks_mid', 'planks_over', 'giant_we_mid', 'giant_we_ramp', 'bow_ns_deck_mid',
                  'moon_ns_deck', 'giant_ns_near'):
        now = pictures(P, B, piece)
        more = {n: int((v.im != (was.im if n.startswith('ns') else of_pick(n))).sum())-total[n]
                for n, (v, was) in now.items()}
        print('  ', piece, *[f'{n} {k:+}' for n, k in more.items() if k])


def scene():
    """each bridge in two lengths, laid by the rules alone"""
    P, B = load()
    B2, B3 = scratch()
    size = B3.W_, B3.H_
    trees = B2.P
    lamp = whole(P['lantern'])
    def panel(way, kind, n, road=88/32+.05):
        """a river, a bridge n steps longer over it, what stands beside it"""
        name = 'giant' if kind == 'giant' else 'bow' if kind == 'red' else 'moon'
        look = '' if kind == 'giant' else kind
        step = 48 if name == 'giant' and way == 'we' else 32
        road, more = 1.9 if name == 'giant' else road, n*step
        if way == 'we':
            B3.W_, B3.H_ = 320+more, 240
            low = B3.low_ns(0, 160+more/2, 3.4+more/32, 7 if name == 'giant' else 6.6, road,
                            (5.9, 14.7+more/16) if name != 'giant' else (3, 17+more/16))
            at = (GX0-4, GY) if name == 'giant' else (160, 104)
        else:
            B3.W_, B3.H_ = 320, 240+more
            low = B3.low_we(0, 112+more/2 if name != 'giant' else 104+more/2, 2.3+more/32, 10, road,
                            (3.4, 11.2+more/16) if name != 'giant' else (2.5, 12.8+more/16))
            at = (160, 176+more) if name == 'giant' else (160, 118+more)
        v = Land(low)
        v.bridge(P, B, f'{name}_{way}', *at, n, look)
        if name == 'moon':
            post = swapped(lamp, P['lantern']['looks'].get(kind, {}))
            for x, Y in ((66, 58), (254+more, 58)) if way == 'we' else \
                    ((104, 56), (216, 56), (104, 204+more), (216, 204+more)):
                v.stand(post, x, Y)
        v.stand(trees['willow'], 28, 226)
        v.stand(trees['rock'], v.w-40, v.h-30)
        return v.im
    def pond(runs):
        s = Land(B2.pond(0, lambda x, y: np.hypot((x-10)/(8.4+.5*np.sin(y*1.3)), (y-6)/(
            4.3+.4*np.sin(x*.9))) < 1, lambda x, y: (x < 3 and abs(y-4.9) < 1.3) or
            (x > 17 and abs(y-7.4) < 1.3)))
        s.planks(P, runs)
        garden(s, P, ((116, 58), (124, 60), (64, 128), (72, 131), (80, 127), (222, 100),
                      (230, 103)), ((140, 50), (152, 56), (128, 146), (116, 152), (236, 76)), 0,
               ((22, 0, 190, 70), (18, .5, 150, 150)))
        return s.im
    def row(*panels):
        h = max(a.shape[0] for a in panels)
        line = np.full((h, 4), C['ink'], np.uint8)
        fit = [np.pad(a, ((0, h-a.shape[0]), (0, 0)), constant_values=1) for a in panels]
        return np.concatenate([b for a in fit for b in (a, line)], 1)
    rows = [row(panel('we', 'red', 0), panel('we', 'red', 2)),
            row(panel('we', 'stone', 0), panel('we', 'sandstone', 1)),
            row(panel('we', 'giant', 0), panel('we', 'giant', 1)),
            row(pond([(32, 144, 64, 88, 0), (136, 160, 82, 118, 0), (152, 288, 106, 130, 40)]),
                pond([(32, 96, 64, 88, 16), (80, 104, 82, 134, 0), (96, 288, 122, 146, 64)])),
            row(panel('ns', 'red', 0), panel('ns', 'red', 2)),
            row(panel('ns', 'sandstone', 0), panel('ns', 'stone', 1)),
            row(panel('ns', 'giant', 0), panel('ns', 'giant', 1))]
    B3.W_, B3.H_ = size
    w = max(a.shape[1] for a in rows)
    save(np.concatenate([np.pad(a, ((0, 4), (0, w-a.shape[1])), constant_values=1) for a in rows]),
         'scene', 2)


HEAD = """
the bridge set: bow, moon bridge, crooked planks, felled giant, lantern, iris, pad and koi. written
by bridge.py, which reads it back, lays every accepted picture from it and compares; never by hand.

a piece: name tx ty w h, then its words. below it, where needed:
  lift a b ..   px each column of tiles lies lower than the piece's top
  like c,r=u,v  tile c,r of the piece is empty in the png: it is the png's tile u,v; m mirrored,
                t turned over (top to bottom). its heights are in the height png at c,r all the same
  look <kind>_<side> a=b  colours of the png that the build changes, all at once; right = the half
                that is mirrored, so its posts are lit from the west again; <kind>_far = on top of
                it for the far wall, which does not show the lit edge
  dry a ..      colours of the png (before the look) that have no image in the water: the caps
a build: name dx dy (what one step more adds), then numbers for the water and the shadow. below it
the pieces in the order they are laid: part piece x y words. x y = px from the build's point:
  bow and moon  the middle line of the way, 88 px wide, and the middle of the shortest bridge: its
                ends lie half (below) px off
  giant         west to east its broken west end and middle line; south to north its south end
  part          start: once. end: once, n steps on. more: n times, a step apart. n = 0 is the
                picture's length. bow up to 3 steps, moon 1 or 2 (its hole gets a flat crown)
everything lies by its px. where two pieces meet the higher px (height png) wins, at a tie the
later one.

planks: straight runs 24 px wide, north west corner x0 Y0, end x1 Y1, any length, laid in order.
  along   planks_mid from x0 to x1 at Y0-8, begun at any of its 96 px and cut at x1; planks_end at
          x0-1 Y0-9 and its mirror at x1-15 Y0-9
  across  planks_over at x0-4 from Y0-6 to Y1-5, begun at any of its 48 px and cut there;
          planks_far at x0-4 Y0-9, planks_fore at x0-4 Y1-12
  let each run begin at another px: that is the variety

water, all made by the build, nothing drawn (class Land in bridge.py does it, f = the frame):
  shadow  under a bridge blue turns navy and sky blue: west to east within half-6 px of the middle,
          from 44 px north of the middle line to 44 px south of it and .22 of the way's height more;
          south to north 46 px to both sides, moved 7 px east. planks: their shape moved 1 east 5
          south. the way's height at u px from the crest: 4 + rise * (1 - (u/half)^2)
  image   a px at height z is seen 2 z (+ down) px further south, of two the lower one; ink has
          none, the way itself shows navy; colours go through DIM. then rows shift by a wave and
          some px stay water, more so further from the bridge. through a moon bridge's hole (its
          radius: hole) the water is navy
  iris    seen upside down from the px under its feet, through DIM, every seventh row left out
shadow 1 (giant): its shape moved 5 east 7 south on flat ground: lime turns green, the rest a step
down the shade ramp.
"""


def main():
    S = Set()
    for name in BOWS:
        bow_we(S, name)
        bow_ns(S, name)
    planks(S)
    props(S)
    trunks(S)
    ramps(S)
    write(S)
    per = {n: S.count(n) for n in ('bow_we', 'bow_ns', 'moon_we', 'moon_ns', 'planks', 'giant_we',
                                   'giant_ns')}
    print(len(S.tiles), 'tiles:', per, 'lantern, iris, pad, koi', len(S.tiles)-sum(per.values()))
    if (ROOT/'agent/scratch/world/tiles').is_dir():
        OUT.mkdir(parents=True, exist_ok=True)
        scene()
        check()
    else:
        print('no agent/scratch/world/tiles: the files are written, the check is left out')


if __name__ == '__main__':
    main()
