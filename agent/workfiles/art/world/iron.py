"""the iron set: mast, humming line, cable car, lighthouse, quay, crane, wreck, groyne, stakes, buoy.
python3 iron.py -> iron.png iron_height.png iron.txt, then the check: every accepted picture laid again from those
files alone (cut/iron/), and a scene each by the laying rules. drawing code copied from agent/scratch/world/tiles
(iron mast iron2 coast2 rest shore_old solid) and coast/tower.py; every part is drawn where it stood in its picture."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_fill_holes
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))+'/'
AGENT = os.path.abspath(HERE+'../../..')+'/'
OUT, TILES, PICKS = AGENT+'scratch/world/cut/iron/', AGENT+'scratch/world/tiles', AGENT+'workfiles/art/picks/world-%s.png'
NAMES = 'clear ink wine navy red rust green orange lime sand purple blue pink sky peach snow'.split()
RGB = [0x000000, 0x0a080d, 0x4d2536, 0x373461, 0xd41c3d, 0x9e5252, 0x3f9e59, 0xf2825c, 0x88c44d, 0xffc76e,
       0x782c96, 0x4854a8, 0xd4689a, 0x7199d9, 0xf7aaa8, 0xdfe9f5]
C = {n: i for i, n in enumerate(NAMES)}
PAL = np.array([[c >> 16, c >> 8 & 255, c & 255] for c in RGB], np.uint8)
DOWN = np.array([0, 1, 1, 1, 2, 2, 3, 5, 6, 7, 2, 3, 10, 11, 12, 13])
GLYPH = dict(zip('.kwnrugolspbiyeW', range(16)))
TAU = 2*np.pi

# helpers ---------------------------------------------------------------------------------------------------------
def grid(text):
    rows = text.strip('\n').split('\n'); w = max(map(len, rows))
    return np.array([[GLYPH.get(c, 0) for c in r.ljust(w, '.')] for r in rows], np.uint8)
def grow(m, n=1):
    for _ in range(n): p = np.pad(m, 1); m = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return m.copy()
def shrink(m, n=1): return ~grow(~m, n)
def shift(a, dy=0, dx=0):
    o = np.zeros_like(a); h, w = a.shape
    o[max(0, dy):h+min(0, dy), max(0, dx):w+min(0, dx)] = a[max(0, -dy):h-max(0, dy), max(0, -dx):w-max(0, dx)]; return o
def onto(im, a, x, y):
    h, w = a.shape; x, y = int(round(x)), int(round(y)); x0, y0 = max(x, 0), max(y, 0)
    x1, y1 = min(x+w, im.shape[1]), min(y+h, im.shape[0])
    if x1 > x0 and y1 > y0: s = a[y0-y:y1-y, x0-x:x1-x]; d = im[y0:y1, x0:x1]; d[s > 0] = s[s > 0]
def blank(w, h): return np.zeros((h, w), np.uint8)
def upright(im, foot):
    """height of a thin thing that stands up from row foot"""
    return np.where(im > 0, np.maximum(foot-np.arange(im.shape[0])[:, None], 0), 0)

# bars of iron: 1 ink, 2 lit, 3 body, 4 shade ----------------------------------------------------------------------
IRON = dict(rust=('ink', 'orange', 'rust', 'wine'), red=('ink', 'orange', 'red', 'wine'),
            white=('ink', 'snow', 'sky', 'blue'), blue=('ink', 'sky', 'blue', 'navy'), far=('ink', 'red', 'wine', 'navy'))
class Bars:
    def __init__(s, w, h): s.i = np.zeros((h, w), np.uint8)
    def bar(s, x0, y0, x1, y1, n=3, side=0):
        up = abs(y1-y0) >= abs(x1-x0); L = max(abs(y1-y0), abs(x1-x0), 1); h, w = s.i.shape
        for t in range(int(L)+1):
            x, y = x0+(x1-x0)*t/L, y0+(y1-y0)*t/L; X, Y = int(np.floor(x+.5)), int(np.floor(y+.5))
            for k in range(-1, n+1):
                c = 1 if k in (-1, n) else side or (2 if k == 0 else 4 if k == n-1 and n > 2 else 3)
                px, py = (X+k-n//2, Y) if up else (X, Y+k-n//2)
                if 0 <= px < w and 0 <= py < h and not (c == 1 and s.i[py, px]): s.i[py, px] = c
    def paint(s, k):
        o = np.zeros_like(s.i)
        for i, c in enumerate(IRON[k]): o[s.i == i+1] = C[c]
        return o
def seg():
    """a length of mast that repeats: two legs, a cross, a tie"""
    w, h = 32, 32; b = Bars(w, h+2); b.bar(4, 1, w-5, h-1, 1, 4); b.bar(w-5, 1, 4, h-1, 1, 3); b.bar(2, 0, w-3, 0, 2)
    b.bar(3, 0, 3, h+1, 3); b.bar(w-4, 0, w-4, h+1, 3); return b.paint('red')[:h]
def foot():
    w = h = 64; b = Bars(w, h); c = w/2-.5; ys = (0, 26, 46); W = lambda y: 10+(w/2-15)*(y/(h-5))**1.25
    for y0, y1 in zip(ys, ys[1:]): b.bar(c-W(y0), y0, c+W(y1), y1, 1, 4); b.bar(c+W(y0), y0, c-W(y1), y1, 1, 3)
    for y in ys: b.bar(c-W(y), y, c+W(y), y, 2)
    for y0, y1 in zip(range(0, h-5, 6), [*range(6, h-5, 6), h-5]):
        b.bar(c-W(y0), y0, c-W(y1), y1, 3); b.bar(c+W(y0), y0, c+W(y1), y1, 3)
    a = b.paint('rust')
    for x in (int(c-W(h-5)), int(c+W(h-5))):
        a[h-6:h, x-4:x+5] = C['ink']; a[h-5:h-1, x-3:x+4] = C['blue']; a[h-5, x-3:x+4] = C['sky']
    return a
def neck():
    w = h = 32; b = Bars(w, h+2); c = w/2-.5; b.bar(c-9, 1, c+9, h-1, 1, 4); b.bar(c+9, 1, c-9, h-1, 1, 3)
    b.bar(c-9, 0, c+9, 0, 2); b.bar(c-9, 0, c-9, h+1, 3); b.bar(c+9, 0, c+9, h+1, 3); return b.paint('rust')[:h]
def arms():
    """two pairs of arms and the tip, strings of bells under them"""
    w, h = 96, 48; b = Bars(w, h); c = w/2-.5; b.bar(c-9, 12, c+9, h-1, 1, 4); b.bar(c+9, 12, c-9, h-1, 1, 3)
    b.bar(c, 1, c-9, 13, 2); b.bar(c, 1, c+9, 13, 2); b.bar(c-9, 12, c-9, h, 3); b.bar(c+9, 12, c+9, h, 3)
    for y, r in ((12, 30), (29, 44)):
        b.bar(c-r, y+4, c, y, 2); b.bar(c+r, y+4, c, y, 2); b.bar(c-r, y+5, c, y+8, 1, 3); b.bar(c+r, y+5, c, y+8, 1, 4)
    a = b.paint('rust')
    for y, r in ((12, 30), (29, 44)):
        for s in (-1, 1):
            x = int(round(c+s*(r-1)))
            for i in range(3):
                a[y+7+i*3:y+9+i*3, x-1:x+2] = C['sky']; a[y+7+i*3, x-1] = C['snow']; a[y+9+i*3, x] = C['ink']
    return a

# the one camera: screen y = Y - z ---------------------------------------------------------------------------------
STEP = .5
SUN = np.array([-.52, .28, .81])
def light(Z, m):
    zz = np.where(m > 0, Z, np.nan); gx = np.nan_to_num((np.roll(zz, -1, 1)-np.roll(zz, 1, 1))/2)
    gy = np.nan_to_num((np.roll(zz, -1, 0)-np.roll(zz, 1, 0))/2); gx, gy = np.clip(gx, -3, 3), np.clip(gy, -3, 3)
    n = np.stack([-gx, -gy, 1+gy]); n = n/np.sqrt((n**2).sum(0)+1e-9); return np.clip((n*SUN[:, None, None]).sum(0), 0, 1)
class Cam:
    def __init__(s, w, h): s.im = blank(w, h); s.z = np.zeros((h, w)); s.yy, s.xx = np.mgrid[0:h, 0:w]
    def solid(s, fn, zmax, paint, z0=0, jump=4):
        """fn(x, Y, z) -> part numbers, 0 is air; paint -> colours; an ink line round it and where it steps back"""
        m = np.zeros(s.im.shape, int); Z = np.full(s.im.shape, -99.); near = ((1, 0), (-1, 0), (1, 1), (-1, 1))
        for z in np.arange(z0+zmax, z0-STEP/2, -STEP):
            q = fn(s.xx+.5, s.yy+.5+z, z-z0); hit = (m == 0) & (q > 0); m[hit] = q[hit]; Z[hit] = z
        on = (m > 0) & (Z >= s.z-.01); s.lum = light(Z, m); col = paint(m, s.xx+.5, s.yy+.5+Z, Z-z0); s.im[on] = col[on]
        far = np.zeros_like(on)
        for d, ax in near: far |= on & np.roll(on, d, ax) & (np.roll(Z, d, ax)-Z > jump)
        s.im[far] = C['ink']; s.z[on] = Z[on]; o = grow(on, 1) & ~on
        near_z = np.max([np.roll(np.where(on, Z, -99), d, ax) for d, ax in near], 0); o &= near_z+.6 >= s.z
        s.im[o] = C['ink']; s.z[o] = np.maximum(s.z[o], near_z[o])
def tone_of(names, lum):
    i = np.clip(lum*len(names), 0, len(names)-.01); return np.array([C[n] for n in names])[i.astype(int)]
def tubes(L):
    S = [(np.array(a, float), np.array(b, float)) for q in L for a, b in zip(q, q[1:])]
    def f(x, Y, z):
        m = np.zeros(np.shape(x), bool)
        for a, b in S:
            d = b[:3]-a[:3]; n = d @ d+1e-9; t = np.clip(((x-a[0])*d[0]+(Y-a[1])*d[1]+(z-a[2])*d[2])/n, 0, 1)
            r = a[3]+(b[3]-a[3])*t; m |= (x-a[0]-d[0]*t)**2+(Y-a[1]-d[1]*t)**2+(z-a[2]-d[2]*t)**2 < r*r
        return m
    return f

# the mast ---------------------------------------------------------------------------------------------------------
def mast_base(x=112, Y=476):
    """the footing: a stone block with a top, a step before it"""
    def fn(X, Q, z):
        b = (abs(X-x) < 26) & (abs(Q-Y) < 13) & (z < 9); c = (abs(X-x) < 32) & (abs(Q-Y) < 18) & (z < 4)
        return np.where(b, 1, np.where(c, 2, 0))
    def paint(m, X, Q, z):
        t = np.where(m == 1, 9, 4); up = z > t-1.2
        edge = (np.abs(X-x) > np.where(m == 1, 24, 30)) | (Q-Y < np.where(m == 1, -11, -16))
        o = np.where(up, np.where(edge, C['snow'], C['sky']), np.where((X-x) % 17 < 1, C['navy'], C['blue']))
        o[up & (((X*3+Q*7).astype(int) % 23) < 2)] = C['blue']; return o
    v = Cam(224, 520); v.solid(fn, 10, paint); return v.im, v.z
def climber(h=64, w=48):
    """a trunk that winds round the mast and repeats: in front, behind, in front"""
    a = blank(w, h); hid = np.zeros((h, w), bool)
    for y in range(h):
        p = TAU*y/h; x = w/2+15*np.sin(p); r = 4.6+.8*np.sin(p*2+1); X0, X1 = int(round(x-r)), int(round(x+r))
        for X in range(X0, X1+1):
            u = (X-x)/r; a[y, X] = C['ink' if X in (X0, X1) else 'orange' if u < -.55 else 'rust' if u < .2 else 'wine']
            if (y+X*2) % 9 == 0 and X not in (X0, X1): a[y, X] = C['wine' if u < .2 else 'navy']
        hid[y] = not np.cos(p) > -.15
    return np.where(hid, 0, a), np.where(hid, a, 0)
def mast_crown(w=94, h=70):
    """the one closed crown that the iron comes out of"""
    def ring(cx, cy, a, b, n, rx, ry, seed, mid=()):
        rg = np.random.default_rng(seed)
        p = [(cx+np.cos(t)*a, cy+np.sin(t)*b, rx*rg.uniform(.9, 1.1), ry*rg.uniform(.9, 1.1)) for t in np.arange(n)*TAU/n+rg.random()]
        return sorted(p, key=lambda q: q[1])+list(mid)
    lobes = ring(47, 34, 30, 21, 11, 14, 12, 4)+ring(47, 33, 15, 10, 6, 13, 11, 7, ((47, 32, 13, 11),))
    amp, comb, body = .16, .36, .62; yy, xx = np.mgrid[0:h, 0:w]+.0; im = blank(w, h); ticks = ('g..g.\n.gg.g', '.g..g\ng.gg.')
    for i, (x, y, rx, ry) in enumerate(lobes):
        ux, uy = (xx-x)/rx, (yy-y)/ry; an = np.arctan2(uy, ux); d = np.hypot(ux, uy); r = (rx+ry)/2; e = abs(np.sin((an+i)*r*.46))
        m = d < 1-amp+amp*e*1.35; lit = -(ux*.55+uy*.83); q = np.hypot(ux-.36, uy-.46); im[m] = C['green']
        b = q+comb*(e-.5)*.6 > body; core = m & (d < 1-1.3/r-amp+amp*e*1.35); im[core & b] = C['lime']
        im[core & (d+.12*e > .64) & (lit > .80*np.maximum(d, .01))] = C['sand']
        if i % 2 == 0:
            g = grid(ticks[i//2 % 2]); o = np.zeros_like(im)
            onto(o, g, int(x-g.shape[1]/2+rx*.12), int(y-g.shape[0]/2+ry*.02)); im[(o > 0) & core] = C['green']
        X, Y = xx.astype(int), yy.astype(int)
        im[core & ~b & (q > body-.3) & ((X+Y) % 2 == 0) & ((X//2+Y//2) % 2 == 0)] = C['lime']
    for px, py in ((.32, .5), (.66, .42), (.52, .7)):
        for t, n in ((-2.2, 4), (-.75, 5), (.7, 3), (2.4, 4)):
            for l in range(n):
                x, y = int(round(w*px+np.cos(t)*l*1.1)), int(round(h*py+np.sin(t)*l*1.1))
                if 0 <= x < w and 0 <= y < h and im[y, x]: im[y, x] = C['navy']
    im[binary_fill_holes(im > 0) & (im == 0)] = C['navy']
    im[(im > 0) & (sum(np.roll(im > 0, s, a).astype(int) for s in (1, -1) for a in (0, 1)) < 2)] = 0
    p = np.pad(im, 1); p[grow(p > 0) & (p == 0)] = C['ink']; return p
def hoop(im, x, y, rx, ry, k, half, thick=3):
    ink, li, bo, sh = (C[c] for c in IRON[k])
    for X in range(int(-rx), int(rx)+1):
        q = np.sqrt(max(0, 1-(X/rx)**2))*ry; Y = int(round(y-q if half == 'back' else y+q)); xx = int(x+X)
        if half == 'back': im[Y-1:Y+3, xx] = ink, bo, sh, ink
        else: im[Y-1, xx] = ink; im[Y:Y+thick, xx] = li if X < -rx*.6 else bo; im[Y, xx] = li; im[Y+thick:Y+thick+2, xx] = sh, ink
RINGS = ((-14, 40, 15), (-44, 28, 10), (-68, 17, 6))                                   # rows over the neck's line, radii
def rings(im, x=112, y=184):
    """three hoops round a banded rod, held by the old bells"""
    for dy, rx, ry in RINGS: hoop(im, x, y+dy, rx, ry, 'far', 'back')
    b = Bars(64, 30); c = 31.5; b.bar(c-12, 29, c-2, 2, 3); b.bar(c+12, 29, c+2, 2, 3); b.bar(c-12, 29, c+7, 15, 1, 4)
    b.bar(c+12, 29, c-7, 15, 1, 3); b.bar(c-7, 15, c+7, 15, 2); onto(im, b.paint('red'), x-32, y-28)
    for Y in range(y-92, y-26):
        c0, c1 = ('red', 'wine') if (y-26-Y)//8 % 2 == 0 else ('snow', 'sky')
        im[Y, x-2] = im[Y, x+2] = C['ink']; im[Y, x-1:x+2] = C[c0], C[c0], C[c1]
    for dy, rx, ry in RINGS:
        Y = y+dy
        for s in (-1, 1):
            for q in range(3, rx): Q = Y-6+int(q/rx*5); im[Q-1:Q+2, x+s*q] = C['ink'], C['orange' if s < 0 else 'red'], C['ink']
            for q in (rx-9, rx-6):
                X = x+s*q; im[Y-5:Y+2, X-1:X+2] = C['ink']; im[Y-4:Y+1, X] = C['sky' if s > 0 else 'snow']
        hoop(im, x, Y, rx, ry, 'red', 'front')
LAMP = grid("..kkkk..\n.krrrrk.\nkrWrrruk\nkrrrrruk\nkrrrruuk\n.kkkkkk.\n.kybbnk.\n.kkkkkk.")

# the line's red pylon ---------------------------------------------------------------------------------------------
def pylon(x=176, Y=150):
    """four feet: the back pair stands 16 px up the ground, its legs run behind the front ones to the same neck"""
    W, HH = 104, 150; back, f = Bars(W, HH), Bars(W, HH); c = W/2-.5; g = HH-6; d = 16; wide = lambda t: 9+17*t**1.25
    def legs(b, base, n):
        for q in range(12):
            t0, t1 = q/12, (q+1)/12
            for s in (-1, 1): b.bar(c+s*wide(t0), 82+(base-82)*t0, c+s*wide(t1), 82+(base-82)*t1, n)
    legs(back, g-d, 2); w = wide(1); r = 82+(g-d-82)*.66; back.bar(c-wide(.66), r, c+wide(.66), r, 1, 4)
    ys = [82+(g-82)*q/3 for q in range(4)]
    for q in range(3):
        w0, w1 = wide(q/3), wide((q+1)/3); f.bar(c-w0, ys[q], c+w1, ys[q+1], 1, 4); f.bar(c+w0, ys[q], c-w1, ys[q+1], 1, 3)
    for q in (1, 2): f.bar(c-wide(q/3), ys[q], c+wide(q/3), ys[q], 2)
    legs(f, g, 3)
    for y in (34, 58): f.bar(c-9, y, c+9, y+24, 1, 4); f.bar(c+9, y, c-9, y+24, 1, 3)
    for y in (34, 58, 82): f.bar(c-9, y, c+9, y, 2)
    f.bar(c-9, 24, c-9, 83, 3); f.bar(c+9, 24, c+9, 83, 3); f.bar(c, 4, c-9, 25, 2); f.bar(c, 4, c+9, 25, 2)
    for y, r in ((26, 32), (46, 46)):
        f.bar(c-r, y+3, c, y-3, 2); f.bar(c+r, y+3, c, y-3, 2); f.bar(c-r, y+4, c-9, y+6, 1, 3); f.bar(c+r, y+4, c+9, y+6, 1, 4)
    X, T = int(x-W/2), int(Y-HH+1); A, B = blank(320, 180), blank(320, 180)
    block = grid("..kkkkkkkk..\n.kyyyyyyyyk.\nkyyyyyyyyybk\nkybbbbbbbbnk\nkybbbbbbbnnk\nkkkkkkkkkkkk")
    for s in (-1, 1): onto(A, block, X+c+s*w-6, T+g-d-3); onto(B, block, X+c+s*w-6, T+g-2)
    onto(A, back.paint('far'), X, T); onto(B, f.paint('red'), X, T)
    for s in (-1, 1):
        q = int(round(X+c+s*45))
        for i in range(3): onto(B, grid("Wyb\nkbk"), q-1, T+52+i*3)
    return np.where(B > 0, B, A), np.where(B > 0, upright(B, T+g+3), upright(A, T+g-d+2))

# the cable car ----------------------------------------------------------------------------------------------------
def cabin():
    im = Image.new('L', (60, 78), 0); d = ImageDraw.Draw(im)
    k, u, w, o, y, b, n, r, s = (C[c] for c in 'ink rust wine orange sky blue navy red snow'.split())
    d.rectangle((22, 0, 37, 7), fill=k); d.ellipse((23, 1, 28, 6), fill=y); d.ellipse((31, 1, 36, 6), fill=y)
    d.rectangle((28, 7, 31, 25), fill=k); d.line((29, 8, 29, 24), fill=u)
    d.polygon([(8, 24), (51, 24), (56, 31), (3, 31)], fill=k); d.polygon([(9, 25), (50, 25), (54, 30), (5, 30)], fill=u)
    d.line((10, 25, 48, 25), fill=o); d.line((22, 25, 20, 30), fill=w); d.line((38, 25, 40, 30), fill=w)
    d.rounded_rectangle((3, 31, 56, 74), 6, fill=k); d.rounded_rectangle((5, 32, 54, 72), 5, fill=r)
    for a, c in ((7, 21), (24, 35), (38, 52)): d.rectangle((a-1, 34, c+1, 51), fill=k)
    d.rectangle((7, 35, 21, 50), fill=b); d.rectangle((24, 35, 35, 71), fill=k); d.rectangle((25, 36, 34, 50), fill=n)
    d.rectangle((38, 35, 52, 50), fill=n)
    d.polygon([(7, 35), (15, 35), (7, 46)], fill=y); d.polygon([(40, 50), (44, 41), (47, 45), (51, 35), (52, 50)], fill=b)
    d.rectangle((25, 53, 34, 70), fill=w); d.rectangle((25, 53, 27, 70), fill=r)
    d.rectangle((5, 54, 22, 57), fill=s); d.rectangle((37, 54, 54, 57), fill=s)
    for p in ([(5, 72), (5, 64), (9, 62), (12, 66), (17, 65), (20, 72)],
              [(40, 72), (43, 67), (47, 68), (50, 58), (54, 57), (54, 72)], [(38, 54), (45, 54), (43, 59), (40, 58)]):
        d.polygon(p, fill=u)
    d.line((44, 72, 50, 62), fill=w); d.line((52, 58, 54, 66), fill=w); d.line((50, 33, 53, 33), fill=w)
    d.line((5, 72, 54, 72), fill=w); d.rectangle((0, 74, 59, 76), fill=k); d.line((2, 75, 57, 75), fill=b)
    return np.array(im)
def reef(w, h, seed, weed):
    """a loose block at the pillar's foot: a flat lit top, a dark front"""
    rg = np.random.default_rng(seed); im = blank(w+2, h+2); p = Image.new('L', (w+2, h+2), 0); j = lambda a, b: a+int(rg.integers(0, b))
    ImageDraw.Draw(p).polygon([(1, j(h//2, 2)), (j(w//4, 2), 1), (w-j(w//4, 3), j(1, 2)), (w, j(h//2-1, 3)), (w-j(1, 2), h), (j(2, 2), h)], fill=1)
    m = np.array(p) > 0; yy, xx = np.mgrid[0:h+2, 0:w+2]; im[m] = C['navy']; top = m & (yy < h*.62+(xx-w/2)*.08); im[top] = C['blue']
    im[top & (yy < h*.36) & (xx < w*.72)] = C['green' if weed else 'sky']
    if weed: im[top & (yy < h*.62) & (xx % 5 < 3)] = C['green']; im[top & (yy < h*.3) & (xx < w*.5)] = C['lime']
    return im

# the lighthouse: final, 224 px ------------------------------------------------------------------------------------
W_, H_, X_, BAY = 128, 224, 64, (77, 96, 115, 134, 153, 172)
LIP, BASE, FOOT = 172, 178, 204
RED, WHITE = dict(m='red', l='orange', d='wine', s='rust'), dict(m='snow', l='snow', d='blue', s='sky')
def half(y): return 15+9*((y-BAY[0])/(BAY[-1]-BAY[0]))**1.25
def line(im, x0, y0, x1, y1, c):
    n = int(max(abs(x1-x0), abs(y1-y0)))
    for i in range(n+1): t = i/max(n, 1); im[int(np.floor(y0+(y1-y0)*t+.5)), int(np.floor(x0+(x1-x0)*t+.5))] = C[c]
def ringed(im): im[grow(im > 0) & (im == 0)] = C['ink']
def lattice(im):
    X = X_
    def cross(x0, y0, x1, y1, k):
        n = int(y1-y0)
        for i in range(n+1):
            x, y = int(np.floor(x0+(x1-x0)*i/n+.5)), int(y0+i); im[y, x] = C[k['m']]
            if abs(x-X) <= 6: im[y+1, x] = C[k['d']]
    for i in range(5):
        k = RED if i % 2 == 0 else WHITE; y0, y1 = BAY[i], BAY[i+1]-1
        for j, t in enumerate('dmlmmmmmmssdd'): im[y0:y1+1, X-6+j] = C[k[t]]
        im[y0, X-6:X+7] = C[k['d']]; a0, a1 = half(y0), half(y1); b0, b1 = a0*.52, a1*.52
        for s in (-1, 1):
            c = k['m'] if s < 0 or k is RED else 'sky'; line(im, X+s*b0, y0+1, X+s*(a1-1), y1-2, c)
            line(im, X+s*(a0-1), y0-1, X+s*b1, y1, c); line(im, X+s*b1, y1, X+s*a1, y1-2, c)
        cross(X-b0, y0+1, X+b1, y1-1, k); cross(X+b0, y0+1, X-b1, y1-1, k); line(im, X-b1, y1, X+b1, y1, k['m'])
        for s in (-1, 1):
            for y in range(y0, y1+1):
                a = half(y); xi, xo = X+s*int(round(a*.52)), X+s*int(round(a)); im[y, xi] = C[k['m']]
                im[y, xi+1] = C[k['m'] if s < 0 else k['d']]; im[y-2, xo] = C[k['m'] if s < 0 else k['s']]; im[y-2, xo-s] = C[k['m']]
            im[y0:y0+2, X+s*int(round(b0))-1:X+s*int(round(b0))+3] = C[k['m']]
            im[y1-1:y1+1, X+s*int(round(b1))-1:X+s*int(round(b1))+3] = C[k['m']]
def head(im):
    """watch room, gallery, lantern, roof"""
    X = X_; bow = lambda x, r: int(round(3*np.sqrt(max(0, 1-(x/r)**2))))
    for y0, y1, front, right in ((61, 77, 'snow', 'sky'), (47, 61, 'red', 'rust')):       # six sided: the sides climb outward
        for y in range(y0-2, y1+1):
            for x in range(-15, 16):
                a = abs(x); up = 0 if a <= 7.5 else int(round((a-7.5)/7.5*2))
                if y0-up <= y <= y1-up: im[y, X+x] = C[front if a <= 7.5 or x < 0 else right]
    for y in range(45, 51):
        for x in range(16, 21-(y-45)): im[y, X-x] = C['red']; im[y, X+x] = C['rust']
    for y in (66, 72): im[y, X-7:X+8] = C['sky']; line(im, X-15, y-2, X-8, y, 'sky'); line(im, X+8, y, X+15, y-2, 'blue')
    for y in range(47, 78): im[y, X-8] = im[y, X+8] = C['wine' if y < 61 else 'blue']
    for y0 in (49, 63):
        im[y0:y0+9, X-3:X+4] = C['ink']; im[y0+1:y0+8, X-2:X+3] = C['navy']; im[y0+1:y0+8, X] = C['ink']; im[y0+4, X-2:X+3] = C['ink']
        im[y0+1:y0+3, X-2] = C['sky']; im[y0+1, X-1] = C['sky']
    for s in (-1, 1):
        for i in range(12): im[47+i, X+s*(22-int(i*.6))] = C['red' if s < 0 else 'rust']
    for x in range(-23, 24):
        d = bow(x, 23.5); im[41+d:44+d, X+x] = C['ink'], C['wine'], C['ink']
        if abs(x) < 20: im[44+d, X+x] = C['wine']
    for x in range(-17, 18):
        d = bow(x, 17.5); im[21:41+d, X+x] = C['sky' if x > 10 else 'snow']; g0, g1 = 25+d, 31+d
        if abs(x) <= 15:
            im[g0:g1+1, X+x] = C['navy']; im[g0, X+x] = C['ink']
            if (x+15) % 10 == 0: im[g0:g1+1, X+x] = C['ink' if x > 10 else 'snow']
            if (x+15) % 10 in (2, 3): im[g0+2:g0+5, X+x] = C['blue']
    for y in range(11, 27):
        h = 1+(y-11)*2.15
        for x in range(-21, 22):
            d = bow(x, 21.5)
            if abs(x) <= h and y <= 20+d:
                f = x/max(h, 1); im[y, X+x] = C['ink' if y == 20+d else 'rust' if f < -.72 else 'navy' if f < .25 else 'wine']
    for f in (-.55, 0, .55): line(im, X, 12, X+f*20, 21+(2 if f == 0 else 1), 'ink')
    im[8:12, X-1:X+2] = C['ink']
VANE = grid("........k.......\n........k.......\n........k.......\n........k.....k.\nkkkk....k.....kk\nkkkkkkkkkkkkkkk.\nkkkkk..kk.......\nkk.....kk.......")
def tower_base(im):
    """the painted foot: sky over sea, arches, dark lip"""
    X = X_
    for y in range(BASE-4, FOOT+1):
        for x in range(-32, 33):
            t = np.clip((y-BASE)/(FOOT-BASE), 0, 1); h = 26+5*t; f = h*.52; a = abs(x)
            if a > h: continue
            q = y+(0 if a <= f else (a-f)/(h-f)*4)-BASE
            if not 0 <= q <= FOOT-BASE: continue
            c = 'sky' if q < 9 else 'snow' if q < 12 else 'sand' if q < 14 else 'navy' if q < 15.5 else 'blue'
            im[y, X+x] = C[dict(sky='blue', snow='sky', sand='orange').get(c, c) if x > f else c]
    for n in ((0, 9, BASE+10, FOOT-1, 0), (-22, 3, BASE+7, FOOT-3, 1), (22, 3, BASE+7, FOOT-3, 0)): niche(im, *n)
    for y in range(BASE, FOOT+1):
        f = int(round((26+5*(y-BASE)/(FOOT-BASE))*.52)); im[y, X+f] = C['navy']; im[y, X-f] = C['snow' if y < 192 else 'sky']
    for x in range(-12, 13, 3): im[BASE:BASE+2, X+x] = C['navy']
    for y in range(BASE+3, FOOT): im[y, X+16+(y-BASE)//10] = C['red' if y//3 % 2 else 'snow']
    for x, y, a in ((-13, 195, 'oso.\nooo'), (10, 197, 'rr\nrr'), (-12, 187, '.r\nrr')): onto(im, grid(a), X+x, y)
    for x in range(-30, 31):
        a = abs(x); up = 0 if a <= 15 else int(round((a-15)/15*4)); im[LIP-up:LIP+5-up, X+x] = C['navy']
        im[LIP-up:LIP+2-up, X+x] = C['rust' if x < 16 else 'wine']; im[LIP+5-up, X+x] = C['ink']
def niche(im, cx, r, top, bot, door):
    X = X_; rr = r*.75; ins = lambda x, y: abs(x) <= r and (y >= top or (x/(r+.3))**2+((y-top)/rr)**2 <= 1)
    for y in range(top-8, bot+1):
        for x in range(-r, r+1):
            if not ins(x, y): continue
            if not (ins(x-1, y) and ins(x+1, y) and ins(x, y-1)): im[y, X+cx+x] = C['navy']; continue
            q = y-top; c = 'peach' if q < -2 else 'snow' if q < 3 else 'sand' if q < 4 else 'navy' if q < 6 else 'blue' if q < 10 else 'navy'
            if door: c = 'ink'
            elif x == -r+1: c = 'blue' if q < 4 else 'ink'
            im[y, X+cx+x] = C[c]
    if r > 4:
        im[top+2, X-1:X+5] = C['wine']; im[top+1, X+3:X+5] = C['wine']; im[top+8, X-3:X+7] = C['sky']
        im[top+12, X+2:X+4] = C['pink']; im[top+12, X-3] = C['orange']
def lighthouse():
    X = X_; cy, rx, ry = 201, 46, 10; yy, xx = np.mgrid[0:H_, 0:W_]; x = xx-X; a = np.abs(x)
    bow = lambda r, k: np.sqrt(np.clip(1-(x/r)**2, 0, 1))*k                            # the mound: flat top, a wall of set stone
    edge = np.where(a <= rx, cy+bow(rx, ry), cy+(a-rx)*1.5).round(); ft = (cy+11+bow(rx+7, ry+1)).round(); im = blank(W_, H_)
    top = (a <= rx) & (yy <= edge) & (yy >= cy-bow(rx, ry)); wall = (a <= rx+6) & (yy > edge) & (yy <= ft)
    im[top] = C['sand']; im[top & (yy >= edge-1)] = C['orange']; d = (yy-edge).astype(int)-1; row = d//4; g = d % 4
    u = np.arcsin(np.clip(x/(rx+9), -1, 1))*(rx+9)+row*3.5+500; k = np.floor(u % 7).astype(int); n = (u//7).astype(int)*5+row*3
    im[wall] = C['rust']; im[wall & (g == 0) & (k > 0) & (n % 4 != 1)] = C['orange']; im[wall & (k == 1) & (g < 3) & (n % 4 == 0)] = C['orange']
    im[wall & ((k == 0) | (g == 3))] = C['wine']; im[wall & (x > 34) & (im == C['orange'])] = C['rust']; ringed(im)
    z = np.where(top, 11, np.clip(ft-yy, 0, 11))*(im > 0); edge = edge[0]
    b, s, h = blank(W_, H_), blank(W_, H_), blank(W_, H_); tower_base(b); ringed(b); lattice(s); head(h); ringed(h)
    for y in range(75, 172): q = int(round(half(y+2) if y > 74 else 15)); s[y, X-q-1] = s[y, X+q+1] = C['ink']
    for l in (s, b, h): im[l > 0] = l[l > 0]; z[l > 0] = (FOOT+11-yy)[l > 0]
    def put(ys, xs, c, zz): im[ys, xs] = c; z[ys, xs] = zz
    for q in range(-23, 24):                                                           # the gallery's rail, the vane
        e = 41+int(round(3*np.sqrt(max(0, 1-(q/23.5)**2)))); l = 8 if q % 4 == 3 or abs(q) == 23 else 1
        for y in range(e-8, e-8+l): put(y, X+q, C['ink'], FOOT+11-y)
    onto(im, VANE, X-8, 0); z[:8][im[:8] > 0] = (FOOT+11-yy)[:8][im[:8] > 0]
    for i in range(7):                                                                 # the stair on its left
        q, y = X-40-i*3, 207+i*2; h_ = max(0, 11-1.6*i); put(slice(y, y+4), slice(q-2, q+5), C['wine'], h_)
        im[y, q-2:q+4] = C['peach']; im[y+1, q-2:q+4] = C['rust']
    for i in range(20): y = 199+int(i*.7); put(slice(y, y+(9 if i in (0, 9, 19) else 1)), X-40-i, C['ink'], 19-i*.5)
    for q in range(-45, 46):
        e = int(edge[X+q])-1
        for y in range(e-8, e+1 if q % 11 == 0 or abs(q) == 45 else e-7): put(y, X+q, C['ink'], 11+e-y)
    return im, z

# the quay: paved top, wall, sea wall of set stone, steps ----------------------------------------------------------
LAND, YL, YQ, QX = 28, 98, 134, 120
def cobble(w=48, h=32, sx=9.6, sy=6.4):
    rg = np.random.default_rng(5); yy, xx = np.mgrid[0:h, 0:w]; P = []
    for j in range(5):
        for i in range(5): P.append(((i+.5*(j % 2)+rg.uniform(-.22, .22))*sx, (j+.5+rg.uniform(-.16, .16))*sy))
    dx = lambda x: (xx-x+w/2) % w-w/2; dy = lambda y: ((yy-y+h/2) % h-h/2)*1.45
    D = np.array([np.hypot(dx(x), dy(y)) for x, y in P]); o = np.sort(D, 0); who = D.argmin(0)
    x, y = dx(np.array([p[0] for p in P])[who]), dy(np.array([p[1] for p in P])[who]); kind = rg.random(len(P))[who]
    im = np.full((h, w), C['blue'], np.uint8); im[(x+y*1.3 < -2.2) & (kind > .4)] = C['sky']
    im[(kind < .25) | (x*.5+y > 2.6)] = C['navy']; im[o[1]-o[0] < 1.5] = C['ink']; return im
def set_block(w=48, h=16):
    q = np.full((h, w), C['blue'], np.uint8); q[7::8] = C['navy']; q[:8, [10, 34]] = C['navy']; q[8:, [22, 46]] = C['navy']; return q
def face(tex, foot_row, xs, mid, teeth=False):
    """a wall 28 px high seen from the south: ink lip, texture, the weed line of the last water, wet stone, dark foot.
    columns xs..xs+47 of the picture; the weed's wave closes over 48 px and is true to the picture at x = mid"""
    h, w = tex.shape; x = np.arange(xs, xs+48); o = blank(48, LAND); wave = 1.5*np.sin(mid*.4+(x-mid)*TAU/16)
    for r in range(LAND):
        z = LAND-1-r; y = foot_row-1-z; a = tex[(r+1) % h, x % w].copy()
        if r == 0: a[:] = C['ink']
        if teeth and r < 3: a[(r == 0) | (r == 1) & (x//3*5 % 7 < 5) | (r == 2) & (x//3*7 % 3 < 2)] = C['green']
        if z < 3: a = DOWN[a]
        if 0 < z < 15: a[a == C['sky']] = C['blue']; a[(a == C['blue']) & ((x*3+y) % 9 < 3)] = C['navy']
        o[r] = np.where(np.abs(z-15-wave) < 1.2, C['green'], a)
    return o
def paving(worn=None):
    """slabs 16 x 12, each row half a slab on: closes after 1 x 3 tiles. worn = one slab hatched: 1 lies in one tile, 2 in two"""
    yy, xx = np.mgrid[6:70, 48:64]; r = yy//12; o = np.full(yy.shape, C['sky'], np.uint8); o[(xx*3+(yy-6) % 48*5+30) % 29 < 1] = C['blue']
    if worn: o[(r == 2*worn) & ((xx+yy) % 2 == 0)] = C['blue']
    o[(yy % 12 < 1) | ((xx+r*8) % 16 < 1)] = C['blue']; return o[slice(*{None: (0, 48), 1: (16, 32), 2: (32, 64)}[worn])]
def kerb(part):
    """the quay's white edge and the joint behind it: front (toward you), side (over land), side_drop (over the flat), corner"""
    o = blank(16, 16)
    if part != 'front': o[:, 0] = C['sky']; o[:, 1] = C['blue']; o[:, 2:8] = C['snow']; o[:, 8] = C['blue' if part == 'side' else 'ink']
    if part == 'corner': o[13, :2] = C['blue']; o[14:, :2] = C['snow']
    if part == 'front': o[13] = C['blue']; o[14:] = C['snow']
    return o
def rails():
    """the crane's two rails, 26 px apart; rows 54..102 of the picture"""
    o = blank(16, 48)
    for y in (12, 38): o[y:y+3] = np.array([C['ink'], C['rust'], C['ink']])[:, None]
    return o
def quay_wall():
    """columns 64..111 repeat, 112..120 end it; four rows of the kerb on top"""
    o = blank(64, 32); o[4:, :48] = face(set_block(), YQ, 64, 60); o[4:, 48:] = face(set_block(), YQ, 112, 60)[:, :16]; o[:4] = C['snow']
    o[:, 56] = C['ink']; o[:, 57:] = 0; z = np.maximum(31-np.arange(32), 0)[:, None].clip(0, LAND)*(o > 0); return o, z
def steps():
    """six treads down the sea wall between two low walls; rows 0..70 of the picture's 70..140"""
    o, z = blank(45, 71), np.zeros((71, 45)); cols = [C[c] for c in ('ink', 'snow', 'sky', 'blue', 'ink')]
    o[2:5, 5:40] = C['navy']; x = np.arange(210, 255)
    for i in range(6):
        zt = LAND-(i+1)*4.67; y0, y1 = (int(round(YL+(i+k)*7-zt))-70 for k in (0, 1)); y2 = int(round(YL+(i+1)*7-max(0, zt-4.67)))-70
        o[y0:y1, 5:40] = C['sky']; o[y0, 5:40] = C['blue']; o[y1-1, 5:40] = C['snow']; o[y1:y2, 5:40] = C['navy']
        o[y0+1:y1-1, np.arange(11+(i % 2)*6, 39, 12)] = C['blue']; z[y0:y1, 5:40] = max(zt, 0); z[y1:y2, 5:40] = max(zt-2, 0)
    for x0 in (0, 40): o[:, x0:x0+5] = cols; z[:, x0:x0+5] = np.maximum(0, LAND*(1-np.arange(71)/70)+2)[:, None]
    for x0 in (0, 40): o[25:28, x0:x0+5] = DOWN[o[25:28, x0:x0+5]]
    o[[36, 38, 39], 4] = C['green']; o[70, :5] = o[70, 40:] = C['ink']; o[70, 5:40] = 0; z[:5, 5:40] = LAND-2
    o[0] = C['green']; o[1, (x//3*5 % 7 < 5) | (x > 224)] = C['green']; o[1, 12:15] = C['blue']; o[2, (x//3 % 3 < 2) & ((x < 215) | (x > 249))] = C['green']
    return o, z*(o > 0)

# crane, wreck, groyne, stakes, buoy -------------------------------------------------------------------------------
def crane(x=56, Y=98):
    """astride its rails: four legs, a deck, a house whose roof you see, the jib out over the water. the rope is code"""
    z0 = LAND; Lx, Ly, hL = 27, 11, 32; T = z0+hL
    def fn(X, Q, z):
        o = np.zeros(X.shape, int); ax, ay = np.abs(X-x), np.abs(Q-Y); lx, ly = np.abs(ax-Lx), np.abs(ay-Ly)
        o[(lx < 2.6) & (ly < 2.6) & (z < hL)] = 1; o[(lx < 4.6) & (ly < 4) & (z < 5)] = 2
        o[(ax < Lx+5) & (ay < Ly+4) & (z >= hL) & (z < hL+5)] = 3
        o[(ly < 1) & (ax < Lx) & (np.abs(z-(hL-2-ax*.8)) < 1.2) & (o == 0)] = 4; hx = np.abs(X-(x-4))
        o[(hx < 19) & (ay < 8) & (z >= hL+5) & (z < hL+22)] = 5; o[(hx < 21) & (ay < 10) & (z >= hL+22) & (z < hL+25)] = 6; return o
    def paint(m, X, Q, z):
        c = lambda *a: np.select(a[:-1:2], [C[k] if isinstance(k, str) else k for k in a[1::2]], a[-1] if not isinstance(a[-1], str) else C[a[-1]])
        lx = X-x-np.sign(X-x)*Lx; hx, hz = X-(x-4), z-hL-5; wall = c(hx < -17, 'snow', hx > 14, 'rust', (hx % 5 < 1) | (hz < 1.5), 'orange', 'sand')
        win = (hz > 6) & (hz < 13) & (hx > -13) & (hx < 9); frame = (hz > 5) & (hz < 14) & (hx > -14) & (hx < 10)
        wall = c(win & (np.abs((hx+13) % 7.4) > 1), c((hx+hz) % 9 < 3, 'snow', 'sky'), frame, 'ink', wall)
        wall = c((hz < 12) & (hx > 10.5) & (hx < 14), 'wine', wall)
        roof = c(z <= hL+23.8, 'wine', hx % 6 < 1, 'wine', hx < 6, 'red', 'wine')
        deck = c(z > hL+3.8, c((X-x) % 8 < 1, 'rust', 'orange'), z > hL+2.6, 'red', 'wine')
        return c(m == 1, c(lx < -1, 'orange', lx < 1.2, 'red', 'wine'), m == 2, c(z > 3.6, 'blue', 'navy'), m == 3, deck,
                 m == 4, 'wine', m == 5, wall, m == 6, roof, 0)
    v = Cam(320, 180); v.solid(fn, 60, paint, z0=z0, jump=5); z = np.maximum(v.z-z0, 0)
    A, B = (x+14, Y+7-T-12), (x+92, Y+30-T-30); b = Bars(140, 90); ox, oy = int(x+4), int(min(A[1], B[1])-10)
    a0, a1, b0, b1 = A[0]-ox, A[1]-oy, B[0]-ox, B[1]-oy; n = 9
    for i in range(n):
        p, q = i/n, (i+1)/n; hp, hq = 9*(1-p)+2, 9*(1-q)+2; X0, Y0, X1, Y1 = a0+(b0-a0)*p, a1+(b1-a1)*p, a0+(b0-a0)*q, a1+(b1-a1)*q
        b.bar(X0, Y0, X1, Y1-hq, 1, 4) if i % 2 else b.bar(X0, Y0-hp, X1, Y1, 1, 4)
    b.bar(a0, a1-11, b0, b1-2, 2); b.bar(a0, a1, b0, b1, 2); j = blank(320, 180); onto(j, b.paint('red'), ox, oy)
    t = np.clip((v.xx-A[0])/(B[0]-A[0]), 0, 1); z = np.where(j > 0, (hL+12+18*t).round(), z); return np.where(j > 0, j, v.im), z
HOOK = grid("..kkk..\n.kssok.\n.kook..\n..kok..\n.kk.k..\n.k..k..\n..kk...")
def wreck(X0=168, Y0=128):
    """a keel, ribs up on both its sides, planks left on the near one, the stem still high"""
    v = Cam(320, 180); L = 78; near_, far_ = [], []; rg = np.random.default_rng(2)
    bw = lambda u: 25*np.sqrt(np.clip(1-((u+.10)/1.12)**2, 0, 1))*(1-.25*np.clip(u, 0, 1))
    for i, u in enumerate(np.linspace(-.86, .74, 10)):
        x = X0+u*L; w = bw(u)
        for sd in (-1, 1):
            cut = rg.uniform(.80, 1.06) if not (sd > 0 and i in (3, 6)) else .62
            (near_ if sd > 0 else far_).append([(x+q*2+16*u*q**1.6, Y0+sd*w*np.sin(q*1.45), 2+34*(1-np.cos(q*1.45))**.9, 2.8-q) for q in np.linspace(0, cut, 7)])
    keel = [[(X0-L*.98, Y0, 1, 3.4), (X0+L*.78, Y0, 1.5, 3.4), (X0+L*.98, Y0, 14, 3.4), (X0+L*1.09, Y0, 34, 3.2), (X0+L*1.12, Y0, 46, 3)],
            [(X0-L*.97, Y0, 2, 3.2), (X0-L*1.02, Y0, 24, 2.8)]]
    A, K, B = tubes(far_), tubes(keel), tubes(near_)
    def plank(x, Y, z):
        u = (x-X0)/L; w = bw(u); r = np.zeros(x.shape, bool)
        for k, (a, u0, u1) in enumerate(((.50, -.9, .55), (.74, -.74, .22), (.95, -.5, -.06))):
            cy, cz = Y0+w*np.sin(a)+2.4, 2+34*(1-np.cos(a))**.9; jag = .03*np.sin(z*3+k*2)
            r |= (np.abs(Y-cy) < 2.2) & (np.abs(z-cz) < 3.3) & (u > u0+jag) & (u < u1+jag)
        return r
    fn = lambda x, Y, z: np.select([A(x, Y, z), K(x, Y, z), B(x, Y, z), plank(x, Y, z)], [1, 2, 3, 4], 0)*(z >= 0)
    def paint(m, x, Y, z):
        l = v.lum; o = tone_of(('wine', 'wine', 'rust', 'rust', 'orange'), np.clip(l*1.05-.05, 0, .99)); far, p = m == 1, m == 4
        o[far] = tone_of(('navy', 'wine', 'wine', 'rust', 'rust'), np.clip(l, 0, .99))[far]
        o[p] = np.where(((x+np.floor(z/6)*9) % 21) < 1, C['ink'], np.where((x*.5+np.floor(z)) % 7 < 2, C['wine'], C['rust']))[p]
        o[(z < 7) & ((x*3+z*5).astype(int) % 5 < 2)] = C['green']; return o
    v.solid(fn, 52, paint, jump=5); return v.im, v.z
def boulder(w, h, seed, moss):
    """a stone of the groyne: ink all round, a lit top, a body, a shaded side, a crack"""
    rg = np.random.default_rng(seed); k, d, m, l, t = (C[c] for c in ('ink', 'navy', 'blue', 'sky', 'snow')); H, W = h+2, w+2
    yy, xx = np.mgrid[0:H, 0:W]; u, v = (xx-W/2+.5)/(w/2), (yy-H/2+.5)/(h/2); a = np.arctan2(v, u); rg.uniform(0, TAU, 7); r = np.full(a.shape, 9.)
    for A in np.linspace(0, TAU, 8)[:-1]+rg.uniform(-.25, .25, 7): r = np.minimum(r, rg.uniform(.88, 1.02)/np.maximum(np.cos(a-A), .05))
    inside = np.hypot(u, v) < np.minimum(r, 1.06); o = blank(W, H); o[inside] = m; ridge = -.12+.18*u+.10*np.sin(u*4+seed); top = inside & (v < ridge)
    o[top] = l; o[top & (u+v < -.75)] = t; o[inside & ((u > .42+.2*v) & ~top | (v > .62))] = d; o[top & (u > .5)] = m; c = int(W*.55+rg.integers(-2, 3))
    for y in range(int(H*.45), int(H*.8)):
        c += int(rg.integers(-1, 2)); q = np.clip(c, 1, W-2)
        if inside[y, q]: o[y, q] = d
    if moss:
        g = inside & (v < ridge+.05+.22*np.sin(xx*1.9+seed)); o[g] = C['green']; o[g & (v < ridge-.35) & ((xx*3+yy*5) % 7 < 4)] = C['lime']
        o[g & ~shift(g, -1)] = C['green']
    e = np.pad(inside, 1); o[(grow(e) & ~shrink(e))[1:-1, 1:-1] & inside] = k; return o
STONES = ((20, 15, 3, 0), (16, 13, 8, 0), (12, 10, 11, 0), (20, 15, 5, 1), (16, 13, 9, 1), (12, 10, 14, 1))
REEFS = ((21, 14, 3, 0), (13, 9, 11, 0), (17, 12, 9, 1))
def stake(t):
    """a pile: you look onto its cut end"""
    a = blank(8, t+6); a[4:t+5, 1:7] = C['rust']; a[4:t+5, 5] = C['wine']; a[np.arange(6, t+4, 5), 3] = C['wine']
    a[[4, t+4], 1:7] = C['ink']; a[4:, 0] = a[4:, 7] = C['ink']; a[4:, 1] = C['orange']; a[4:, 6] = C['wine']; a[-1] = 0; a[-1, 1:7] = C['ink']
    e = grid(".kkkkkk\nkssssook\nksoossok\nkssssook"); a[:4] = e; return a
BUOY = grid("""
...........kk...........
..........kWWk..........
..........kyyk..........
.........kkkkkk.........
........knnnnnnk........
........kWnbnbnk........
........kWbnbnnk........
.......kkWnnnnnkk.......
.......krrrrrrruk.......
.......krWrWWruuk.......
.......krWrWWruuk.kkkkk.
......kkkkkkkkkkkkkr.rk.
......korrrrrrrruuk..rk.
.......korrrrrruukrrrrk.
........korrrruuk.kr.rk.
.........korrruk..kr.rk.
.........korrruk..krrrk.
.........korrruk..kr.rk.
.........korrruk..kr.rk.
.........korrruk..krrrk.
........kkorrrukk.kr.rk.
.......kkkkkkkkkkkkr.rk.
......korrrrrrrrruukrk..
.....korrrrrrrrrrruuk...
....kkkkkkkkkkkkkkkkkk..
...korrrrrrrrrrrrrrruuk.
..korrrrrrrrrrrrrrrrruuk
..korrrrrrrrrrrrrrrrruuk
..korrrrrrrrrrrrrrrruuuk
..kuurrrrrrrrrrrrruuuuwk
...kwuuuuuuuuuuuuuuuwwk.
....kkwwwwwwwwwwwwwwkk..
......kkkkkkkkkkkkkk....""")

# the pieces: name, art, height, where its corner lies in its picture, the grid it is cut on, its words ------------
def parts():
    L = []
    def add(name, art, z, x=0, y=0, gx=0, gy=0, *words): L.append((name, art, z, x, y, gx, gy, words))
    def up(name, art, x=0, y=0, gx=0, gy=0, *words): f = np.flatnonzero(art.any(1))[-1]; add(name, art, upright(art, f), x, y, gx, gy, *words)
    paints = {k: ' '.join(f'{a}={b}' for a, b in zip(('orange', 'rust', 'wine'), IRON[k][1:]) if a != b) for k in ('red', 'white', 'blue')}
    b, z = mast_base(); add('base', b, z, 0, 0, 0, 6, 'once'); front, back = climber()
    s_ = seg(); add('seg', s_, upright(s_, 31), 96, 438, 0, 6, 'repeat_y', 'swap orange=snow red=sky wine=blue')
    add('climb_front', front, upright(front, 63), 88, 406, 0, 6, 'repeat_y')
    back = np.roll(back, -2, 0); add('climb_back', back, upright(back, 63), 88, 406, 0, 6, 'repeat_y')
    up('mast_crown', mast_crown(), 64, 272, 0, 6, 'once'); r = blank(224, 520); rings(r); up('rings', r, 0, 0, 0, 6, 'once')
    up('lamp', LAMP, 108, 87, 0, 6, 'once', 'swap red=orange')
    p, z = pylon(); add('pylon', p, z, 0, 0, 0, 14, 'once', *(f'swap {paints[k]}'.replace('rust=', 'red=') for k in ('white', 'blue')), 'swap red=rust')
    for n, a, x, y, w in (('foot', foot(), 194, 87, 'once'), ('neck', neck(), 210, 55, 'repeat_y'), ('arms', arms(), 178, -21, 'once')):
        add(n, a, upright(a, a.shape[0]-1), x, y, 2, 7, w, *(f'swap {paints[k]}' for k in paints))
    up('cabin', cabin(), 0, 0, 14, 8, 'once')
    for i, q in enumerate(REEFS): up(f'reef{i}', reef(*q), 0, 0, 1, 1, 'mirror')
    t, z = lighthouse()
    for n, a, b in (('tower_top', 0, 64), ('tower_shaft', 64, 160), ('tower_foot', 160, 224)): add(n, t[a:b], z[a:b], 0, a, 9, 0, 'once')
    p = paving(); add('pave', p, p*0, 96, 54, 0, 6, 'repeat_x', 'repeat_y'); p = paving(1); add('pave_worn', p, p*0, 96, 70, 0, 6, 'once')
    p = paving(2); add('pave_worn2', p, p*0, 96, 86, 0, 6, 'once')
    for n, x, y, w in (('front', 96, 86, 'repeat_x'), ('side', 112, 70, 'repeat_y'), ('side_drop', 112, 70, 'repeat_y'), ('corner', 112, 86, 'once')):
        k = kerb(n); add('kerb_'+n, k, k*0, x, y, 0, 6, w)
    k = rails(); add('rails', k, k*0, 96, 54, 0, 6, 'repeat_x'); w, z = quay_wall()
    add('wall', w[:, :48], z[:, :48], 64, 102, 0, 6, 'repeat_x'); add('wall_end', w[:, 48:], z[:, 48:], 112, 102, 0, 6, 'once')
    b = face(cobble(), YL, 128, 220, True); add('bank', b, upright(b, LAND-1), 128, 70, 0, 2, 'repeat_x')
    s_, z = steps(); add('steps', s_, z, 210, 70, 0, 2, 'once')
    c, z = crane(); add('crane', c, z, 0, 0, 8, 6, 'once'); up('hook', HOOK, 0, 0, 0, 0, 'once')
    w, z = wreck(); add('wreck', w, z, 0, 0, 5, 13, 'once')
    for i, q in enumerate(STONES): up(f'stone{i}', boulder(*q), 0, 0, 0 if i % 3 != 1 else 1, 0, 'mirror')
    up('stake_low', stake(14), 0, 0, 0, 0, 'mirror'); up('stake', stake(19), 0, 0, 0, 0, 'mirror'); up('buoy', BUOY, 0, 0, 0, 1, 'once')
    return L

# where each part lies in its structure, tiles from the structure's corner: (px in the picture), parts -------------
GROUPS = dict(mast=((112, 470), 'base climb_back seg climb_front'), mast_top=((112, 182), 'mast_crown rings lamp'),
              pillar=((226, 151), 'foot neck'), pillar_top=((226, 23), 'arms'), sea_wall=((128, 98), 'bank steps'),
              tower=((9, 0), 'tower_top tower_shaft tower_foot'),
              quay=((112, 102), 'pave pave_worn pave_worn2 rails kerb_side kerb_side_drop kerb_front kerb_corner wall wall_end'))
STEPS = dict(climb_back='up 4', climb_front='up 4', seg='up 2', neck='up 2', bank='right 3', pave='left 1 up 3', rails='left 1',
             kerb_side='up 1', kerb_side_drop='up 1', kerb_front='left 1', wall='left 3')
FEET = dict(wreck=128, steps=140)                                                       # the row in the picture, where the lowest px is not it
def build():
    """cuts, drops the tiles already drawn, packs, writes the png, the heights and the text"""
    seen, piece, order = {}, {}, []
    for name, a, z, x, y, gx, gy, words in parts():
        px, py = (x-gx) % 16, (y-gy) % 16; a, z = (np.pad(q, ((py, -(q.shape[0]+py) % 16), (px, -(q.shape[1]+px) % 16))) for q in (a, z))
        ys, xs = np.flatnonzero(a.any(1)), np.flatnonzero(a.any(0)); y0, y1, x0, x1 = ys[0]//16, ys[-1]//16+1, xs[0]//16, xs[-1]//16+1
        ox, oy = x-px+x0*16, y-py+y0*16; a, z = a[y0*16:y1*16, x0*16:x1*16].copy(), z[y0*16:y1*16, x0*16:x1*16]; w, h = x1-x0, y1-y0; cells = []
        for j in range(h):
            for i in range(w):
                t = a[j*16:j*16+16, i*16:i*16+16]
                if not t.any(): continue
                if t.tobytes() in seen: q, m = seen[t.tobytes()], ''
                elif t[:, ::-1].tobytes() in seen: q, m = seen[t[:, ::-1].tobytes()], ' mirror'
                else: seen[t.tobytes()] = (name, i, j); continue
                cells.append(f'cell {i} {j}{m or " same"}{"" if q[0] == name else " "+q[0]} {q[1]} {q[2]}'); t[:] = 0
        words, feet = list(words), FEET.get(name)
        if z.any(): q = xs[a[ys[-1]-y0*16, xs-x0*16] > 0][0]-x0*16; words.insert(1, f'stands {int(round(ys[-1]-y0*16+z[ys[-1]-y0*16, q])) if feet is None else feet-oy}')
        else: words.insert(0, 'flat')
        words.append(f'box {xs[0]-x0*16} {ys[0]-y0*16} {xs[-1]-xs[0]+1} {ys[-1]-ys[0]+1}'); piece[name] = dict(a=a, z=z, w=w, h=h, at=(ox, oy), words=words+cells); order.append(name)
    used = np.zeros((40, 32), bool)
    for n in sorted(order, key=lambda n: (-piece[n]['h'], -piece[n]['w'])):
        p = piece[n]; p['tx'], p['ty'] = next((x, y) for y in range(40) for x in range(33-p['w']) if not used[y:y+p['h'], x:x+p['w']].any())
        used[p['ty']:p['ty']+p['h'], p['tx']:p['tx']+p['w']] = True
    H = (np.flatnonzero(used.any(1))[-1]+1)*16; im, hz = blank(512, H), np.zeros((H, 512, 4), np.uint8)
    for p in piece.values():
        at = np.s_[p['ty']*16:(p['ty']+p['h'])*16, p['tx']*16:(p['tx']+p['w'])*16]; im[at] = p['a']; hz[at][..., 0] = np.clip(np.round(p['z']), 0, 255)
    hz[..., 3] = np.where((hz[..., 0] > 0), 255, 0); out = Image.fromarray(im, 'P'); out.putpalette(PAL.tobytes()); out.save(HERE+'iron.png', transparency=0)
    Image.fromarray(hz, 'RGBA').save(HERE+'iron_height.png'); lines = []
    def wrap(head, words):
        for w in words:
            if len(head)+2+len(w) > 100: lines.append(head); head = '     '+w
            else: head += '  '+w
        lines.append(head)
    groups = {}
    for g, ((X, Y), names) in GROUPS.items():
        groups[g] = [f'{n} {(piece[n]["at"][0]-X)//16} {(piece[n]["at"][1]-Y)//16}'+(' '+STEPS[n] if n in STEPS else '') for n in names.split()]
        for n in names.split(): assert all((piece[n]['at'][k]-(X, Y)[k]) % 16 == 0 for k in (0, 1)), n
    for part in TEXT.split('\n'):
        if part.startswith('@piece '):
            for n in part.split()[1:]: p = piece[n]; order.remove(n); wrap(f'{n} {p["tx"]} {p["ty"]} {p["w"]} {p["h"]}', p['words'])
        elif part.startswith('@lay '): [wrap(f'lay {g}', groups[g]) for g in part.split()[1:]]
        else: lines.append(part)
    assert not order, order; text = '\n'.join(lines)+'\n'; assert max(map(len, lines)) <= 100, max(lines, key=len); open(HERE+'iron.txt', 'w').write(text)
    n = sum(im[y:y+16, x:x+16].any() for y in range(0, H, 16) for x in range(0, 512, 16)); assert n <= 400, n; return n, im

# the text ---------------------------------------------------------------------------------------------------------
TEXT = """iron: mast, humming line, cable car, lighthouse, quay, crane, wreck, groyne, stakes, buoy.
made by iron.py, never by hand. read a line as in land.txt: name tx ty w h, then words two spaces
apart; a line that starts blank goes on. words here:
  stands r       r = the row of the piece its feet are on, under the piece when more of the thing
                 comes below it. iron_height.png: px over the ground there, by the one camera
  repeat_x / _y  laid again and again that way; heights of a repeat_y count from its own lowest row
  cell x y mirror [piece] X Y   that tile is empty in iron.png: it is tile X Y of the same piece, or
                 of the named one, mirrored (same = as it is). its height is in iron_height.png
  box x y w h    the art's own px inside its tiles.  old = already on assets/sheet.png, not here
  swap a=b ..    another paint of that iron, all swaps at once; the build makes it
  lay <thing>    piece x y in tiles from the thing's corner (y down); up 2 = again 2 tiles higher
Not tiles but code: wires, ropes, light, shades, foam. their numbers stand with each thing, in px,
rows counted down. wire a to b: row = a + (b - a) t + sag 4 t (1 - t), one px of ink.

mast: n lengths high, any n from 6; drawn first to last. corner: the ground line, its middle.
  seg n times, from the foot two red, two white and so on. mast_top is laid 2 n tiles over the
  ground line. the tree: climb k times, k = (2 n - 6) / 4 rounded down, ends inside the crown.
  its lamp ends 32 n + 95 px over the ground line. picture: n 9
@lay mast mast_top
  order: base, climb_back, seg, climb_front, far guys, mast_crown, near guys, rings, lamp
  guys   4 rocks (land rock), feet 92 px left and right on row -19, 88 px on row 33. from each two
         wires, sag 0, from 7 px over the rock's feet to the mast's middle 24 and 150 rows under
         mast_top's line; no wire within 13 px of the middle
  hum    a light runs round each ring: 12 px of its line, 2 rows high: 4 snow, 4 sky, 4 blue; once
         in 32 frames, each ring a third later. rings: middle rows -12 -42 -66 from mast_top's line,
         radii 40 x 15, 28 x 10, 17 x 6
  lamp   on 14 of 32 frames: the swap, and a ring of sand px, every second one, 8 to 13 px round it
@piece base seg climb_front climb_back mast_crown rings lamp

the line: a pole every 4 to 5 tiles, its feet up to a tile higher or lower than the last one's,
  every second one mirrored. rarely (one in ten or fewer) the red pylon takes a pole's place: then
  6 to 11 tiles to the next pole on both sides. any length.
  wires  two, 5 px left and right of a pole's middle, 58 rows over its feet. at the pylon they end
         under the bells: 45 px left and right of its middle, 86 rows over its front feet, and go
         on from there. sag 1 px per 9 px of way between poles, per 11 px to and from a pylon
  hum    picture line-poles: a knot of 26 px every 320 px, 10 px a frame: 10 blue, 10 sky, 6 snow,
         sky over the snow. decided later (few effects) and in line-red-pylon: a spark of 5 px,
         3 sky, 2 snow, on one wire, once in 64 frames, 16 px a frame, then dark for two thirds
pole 2 51 1 4 old  stands 63  mirror
@piece pylon

the cable car: a pillar is the foot, the neck k times (any k from 1), the arms; the arms reach 4 px
  down over the last neck. corner: the ground line, its middle; pillar_top is 4 + 2 k tiles over
  it. picture: k 2. in the sea the foot goes 2 px under and reefs lie round it, cut there too
@lay pillar pillar_top
  cables two, 9 px apart, the upper one runs over pillar_top's line; sag 1 px per 17 px of way,
         half a sine. no light on them
  cabin  hangs at any px: its rollers' top 3 px over the upper cable, its box 30 px left of it. it
         sways: row i leans by 3 sin(t) (i - 6) / 70 px. on the water its shade, 56 x 12, one step
         down the ramp
  missing: the station houses and how the cable ends. never drawn for this look (a first sketch
         is in scratch/world/b/views.py wheelhouse, never picked)
@piece foot neck arms cabin reef0 reef1 reef2

the lighthouse: final, 224 px, one thing in three parts under each other. nothing in it repeats:
  the shaft gets 3 px wider with every bay, so no two bays share a tile
@lay tower
@piece tower_top tower_shaft tower_foot

the quay: a wall 28 px high, its top paved, w tiles wide, d deep (any). corner: the lip's line at
  the right end, over the flat. the left end is wall_end, kerb_corner, kerb_side_drop mirrored, a
  tile left of the last slab
@lay quay
  pave to the left and up over all; pave_worn on 1 in 5 of its places (x any, y -2 -5 -8 ..),
  pave_worn2 on 1 in 5 (y -1 -4 ..), never two beside each other; then rails, then the edges.
  rails and kerb_front w times, wall as often as it takes, its first piece at the right end.
  kerb_side where the land beside it is as high, kerb_side_drop where it falls to the flat.
  the top's tiles are flat: the land under them is 28 px high
@piece pave pave_worn pave_worn2 rails kerb_side kerb_side_drop kerb_front kerb_corner wall wall_end

the sea wall: set stone under a grass lip, 28 px high, any length to the right. the steps lie over
  it where a way comes down, anywhere. corner: the foot of the wall. its ends other than at a quay
  were never drawn
@lay sea_wall
@piece bank steps

the crane: anywhere along the rails, whole px. its box begins 7 tiles over the quay's lip line
  rope   ink, 1 px, from the jib's tip (140 px from the box's left, row 50) 42 rows down, the hook's
         box on row 92, 3 px left of it; both swing by 1 px, once in 64 frames
  shade  on the paving, one step down the ramp: columns 23 to 83 of the box, rows 70 to 96
@piece crane hook

the wreck: once, any place on the flat. its keel is its stands row.
  shade  where it lies dry: every second px of an ellipse 160 x 48 goes to orange
@piece wreck

groyne, stakes, buoy: stand at any px, cut where the water is.
  groyne a row of stones every 5 px down, in turn 3 (17 and 1 px left, 15 right of the line) and 2
         (12 left, 8 right), each off by up to 2 px, any stone; the line goes 2.6 px left a row and
         sways 4 px. sorted by feet
  stakes one every 13 px, low and high in turn, the row sways 4 px
  shade  on the dry flat, peach goes to orange, sky to blue: an ellipse, half as wide as the piece's
         tiles, a sixth as high, 2 px right of it
  water  cut at the water's row, there a line of snow, 2 to 4 px wider than the thing on both sides,
         one more under it 1 px shorter; it breathes 1 px. the pillar's reefs have the same
@piece stone0 stone1 stone2 stone3 stone4 stone5 stake_low stake buoy"""


# the check: the pictures laid again from iron.png, iron_height.png and iron.txt alone ------------------------------
class Kit:
    """what the build will do: reads the three files, fills the empty cells, swaps paints"""
    def __init__(s):
        im = np.array(Image.open(HERE+'iron.png')); hz = np.array(Image.open(HERE+'iron_height.png'))[..., 0].astype(int); s.a, s.z, s.foot, s.lays, s.nudged = {}, {}, {}, {}, ''
        rows = []; sheet = np.array(Image.open(AGENT+'../assets/sheet.png').convert('RGBA'))
        for l in open(HERE+'iron.txt').read().split('\n')[14:]:
            if l.startswith('     ') and rows and rows[-1] is not None: rows[-1] += '  '+l.strip()
            else: q = l.split(); rows.append(l if q[:1] == ['lay'] or len(q) > 4 and all(c.isdigit() for c in q[1:5]) and l[0] != ' ' else None)
        rows = [[w for w in l.split('  ') if w] for l in rows if l]
        for head, *words in rows:
            q = head.split()
            if q[0] == 'lay': s.lays[q[1]] = {w.split()[0]: tuple(int(v) for v in w.split()[1:3]) for w in words}; continue
            n = q[0]; x, y, w, h = (int(v)*16 for v in q[1:5]); at = np.s_[y:y+h, x:x+w]; s.foot[n] = h-1
            if q[5:] == ['old']:
                t = sheet[at]; d = (t[:, :, None, :3].astype(int)-PAL[1:].astype(int)[None, None]); s.a[n] = np.where(t[..., 3] > 0, (d*d).sum(-1).argmin(-1)+1, 0).astype(np.uint8)
            else: s.a[n] = im[at].copy(); s.z[n] = hz[at]
            for w in words:
                q = w.split()
                if q[0] == 'stands': s.foot[n] = int(q[1])
                if q[0] == 'cell':
                    i, j, how = int(q[1]), int(q[2]), q[3]; X, Y = int(q[-2]), int(q[-1]); src = s.a[q[4] if len(q) == 7 else n][Y*16:Y*16+16, X*16:X*16+16]
                    s.a[n][j*16:j*16+16, i*16:i*16+16] = src[:, ::-1] if how == 'mirror' else src
    def art(s, n, swap=''):
        a = s.a[n]; o = a.copy()
        for p in swap.split(): x, y = p.split('='); o[a == C[x]] = C[y]
        return o
WHITE_, LIT = 'orange=snow red=sky wine=blue', 'red=orange'
def ink(im, x, y, c='ink'):
    if 0 <= x < im.shape[1] and 0 <= y < im.shape[0]: im[y, x] = C[c]
def lay(im, kit, group, X, Y, name, i=0, up=0, right=0, swap='', only=None):
    """a part of a group at its tile, i times its step further; X, Y the group's corner in px"""
    x, y = kit.lays[group][name]; a = kit.art(name, swap); onto(im, a if only is None else a[only], X+(x+i*right)*16, Y+(y-i*up)*16+(only.start if only else 0))
def lay_mast(im, kit, X, Y, n, f=0, lit=True):
    top = Y-32*n; L = lambda *a, **k: lay(im, kit, *a, **k); L('mast', X, Y, 'base'); k = (2*n-6)//4
    for i in range(k): L('mast', X, Y, 'climb_back', i, 4)
    for i in range(n): L('mast', X, Y, 'seg', i, 2, swap='' if i//2 % 2 == 0 else WHITE_)
    for i in range(k): L('mast', X, Y, 'climb_front', i, 4)
    def guy(px, py, ty):
        m = int(max(abs(py-ty), abs(px-X)))
        for q in range(m):
            x, y = int(X+(px-X)*q/m), int(ty+(py-ty)*q/m)
            if abs(x-X) > 13: ink(im, x, y)
    for d, row in ((92, -19), (88, 33)):
        if row > 0: L('mast_top', X, top, 'mast_crown')
        for s in (-1, 1):
            for t in (24, 150): guy(X+s*d, Y+row-7, top+t)
    L('mast_top', X, top, 'rings')
    for i, (mid, rx, ry) in enumerate(((-12, 40, 15), (-42, 28, 10), (-66, 17, 6))):
        for k in range(12):
            a = TAU*(f/32+i*.33)-k*1.2/rx; x, y = int(round(X+rx*np.cos(a))), int(round(top+mid+ry*np.sin(a)))
            for j in (0, 1): ink(im, x, y+j, 'snow' if k < 4 else 'sky' if k < 8 else 'blue')
    L('mast_top', X, top, 'lamp', swap=LIT if lit else '')
    if lit:
        yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]; d = np.hypot(xx-X+.5, yy-top+92)
        im[(d < 13) & (d > 8) & ((xx+yy) % 2 == 0) & np.isin(im, (C['lime'], C['green']))] = C['sand']
def wire(im, a, b, sag, thick=1):
    (x0, y0), (x1, y1) = a, b; xs = np.arange(int(x0), int(x1)+1); t = (xs-x0)/(x1-x0); ys = np.round(y0+(y1-y0)*t+sag*4*t*(1-t)).astype(int)
    for x, y in zip(xs, ys): ink(im, x, y)
    return list(zip(xs, ys))
def knot(im, pts, f):
    for x, y in pts:
        d = (x-f*10.) % 320
        if d < 26: ink(im, x, y, 'snow' if d > 20 else 'sky' if d > 10 else 'blue')
        if 20 < d < 26 and y > 0: ink(im, x, y-1, 'sky')
def spark(im, pts, f):
    for x, y in pts:
        d = -10+f/64*1020-x
        if 0 <= d < 5: ink(im, x, y, 'snow' if d < 2 else 'sky')
def stand(im, kit, n, x, y, flip=False, half_=None):
    """a piece with its middle on x and its feet on row y"""
    a = kit.a[n]; a = a[:, ::-1] if flip else a; onto(im, a[:kit.foot[n]+1], x-a.shape[1]//2, y-kit.foot[n])
def lay_pillar(im, kit, X, Y, k):
    lay(im, kit, 'pillar', X, Y, 'foot')
    for i in range(k): lay(im, kit, 'pillar', X, Y, 'neck', i, 2)
    lay(im, kit, 'pillar_top', X, Y-(4+2*k)*16, 'arms')
def cabin_at(im, kit, x, y, lean):
    a = boxed(kit, 'cabin'); w = a.shape[1]; o = blank(72, a.shape[0])
    for i in range(a.shape[0]): j = 5+int(round(lean*max(0, i-6)/70)); o[i, j:j+w] = a[i]
    onto(im, o, x-35, y-3)
def boxed(kit, n):
    """the art's own px, without its tiles' empty border"""
    a = kit.a[n]; xs, ys = np.flatnonzero(a.any(0)), np.flatnonzero(a.any(1)); a = a[ys[0]:ys[-1]+1, xs[0]:xs[-1]+1]; return np.pad(a, ((0, 0), (n == kit.nudged, 0)))
def in_water(im, a, x, y, deep, r=1, W=0, left=None, shade=False):
    """on the flat or in the sea: dry, or cut and ringed with foam. shade = only its shade, laid before all things.
    W the width of its tiles"""
    h, w = a.shape; W = W or -(-w//16)*16; d = int(round(deep)); X = int(round(x-W/2))+((W-w)//2 if left is None else left)
    if d >= h-3: return
    if shade:
        if d > 0: return
        yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]; m = np.hypot((xx-x-2)/(W*.52), (yy-y+1)/(W*.17)) < 1; o = im.copy()
        im[m & (o == C['peach'])] = C['orange']; im[m & (o == C['sky'])] = C['blue']; return
    y = int(round(y))
    if d <= 0: onto(im, a, X, y-h+1); return
    a = a[:h-d]; xs = np.flatnonzero(a[-3:].any(0)); onto(im, a, X, y-h+1); row = int(y)-d
    for q in range(X+xs[0]-1-r, X+xs[-1]+2+r):
        if not (0 <= q-X < w and a[-1, q-X]): ink(im, q, row, 'snow')
    for q in range(X+xs[0]-r, X+xs[-1]+1+r): ink(im, q, row+1, 'snow')
def lay_quay(im, kit, X, Y, w, d, land=99, worn=(), worn2=(), left=False):
    """w tiles of paving, d tiles deep behind the lip's line; the land beside it is as high from row land on.
    worn: (tiles left of the corner, times 3 rows up)"""
    L = lambda *a, **k: lay(im, kit, 'quay', X, Y, *a, **k); px, py = kit.lays['quay']['pave']; slab = kit.a['pave']
    for j in range(d):
        for i in range(w): t = 2-j % 3; onto(im, slab[t*16:t*16+16], X+(px-i)*16, Y-(j+1)*16)
    for n, at in (('pave_worn', worn), ('pave_worn2', worn2)):
        for i, j in at: lay(im, kit, 'quay', X-i*16, Y-j*48, n)
    for i in range(w): L('rails', i, right=-1); L('kerb_front', i, right=-1)
    for i in range(w): x = 2-i % 3; onto(im, kit.a['wall'][:, x*16:x*16+16], X-(i+1)*16, Y)
    for i in range(d-1): L('kerb_side' if i+2 >= land else 'kerb_side_drop', i, 1)
    L('kerb_corner'); L('wall_end')
    if left:
        for n, y in [('kerb_side_drop', -2-i) for i in range(d-1)]+[('kerb_corner', -1), ('wall_end', 0)]: onto(im, kit.a[n][:, ::-1], X-(w+1)*16, Y+y*16)
def crane_on(im, kit, x, lip, f=0):
    """x the crane's middle, lip the row of the quay's lip line (its corner)"""
    a = kit.a['crane']; X, Y = x-48, lip-112; yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]
    sh = (np.abs(xx-x-5) < 31) & (np.abs(yy-lip+29) < 14); im[sh] = DOWN[im[sh]]; onto(im, a, X, Y); tip = X+140
    for q in range(42): ink(im, int(round(tip+np.sin(TAU*f/64)*(q+2)/44)), Y+50+q)
    onto(im, boxed(kit, 'hook'), int(round(tip+np.sin(TAU*f/64)))-2, Y+92)

def pictures(kit):
    """the seven pictures; the land under them is the scratch code's, everything of iron comes from the kit"""
    sys.path[:0] = [TILES]; os.chdir(TILES)
    import coast2 as K, rest, iron as I1
    P, cell, onto_ = K.P, K.cell, onto; hero = cell(11, 11, 1, 2)
    side = lambda n: (np.flatnonzero(P[n].any(0))[0], P[n].shape[1])                       # where the picture's code had its left px
    ALIAS = dict([(f'st{i}', f'stone{i}') for i in range(6)]+[(f'rk{2*i}', f'reef{i}') for i in range(3)]+[('pl0', 'stake_low'), ('pl1', 'stake'), ('buoy', 'buoy')])
    def wet(im, n, x, y, d, flip=False, r=None, shade=False):
        a = boxed(kit, ALIAS[n]); l, W = side(n); w = a.shape[1]
        if flip: a = a[:, ::-1]; l = W-l-w
        in_water(im, a, x, y, d, int(round(1+np.sin(x*.3))) if r is None else r, W, l, shade)
    def all_wet(im, L):
        for q in L: wet(im, *q, shade=True)
        for q in sorted(L, key=lambda q: q[2]): wet(im, *q)
    def mast():
        w, h, x, g = 224, 520, 112, 476; s = K.Scene(w, h); s.ground('dark', lambda X, Y: np.hypot((X-w/32)/6, (Y-(h-40)/16)/2.1) < 1, 5, ('green_a',), .5)
        s.ground('path', lambda X, Y: abs(X-w/32) < 1.6 and Y > (h-30)/16, 3, ('mid0', 'mid2'), .12); s.lay('hatch', [(1, h//16-3), (12, h//16-2)]); s.lay('fl0', [(3, h//16-2)])
        im = s.im[:h, :w].copy()
        for px, py in ((20, 451), (204, 451), (24, 503), (200, 503)): onto(im, P['rock'], px-8, py-15)
        lay_mast(im, kit, 112, 470, 9); onto(im, hero, x-46-8, g+26-31); return im
    def poles():
        s = K.Scene(base='green'); I1.heath_floor(s, low=0); at = [(-30, 110), (44, 120), (118, 114), (192, 122), (266, 114), (340, 120)]
        s.put('rock', 218, 134); s.put('rock', 100, 172); s.hero(150, 152)
        for i, (x, y) in enumerate(at): s.things.append((y, x-8, y-63, kit.a['pole'][:, ::-1] if i % 2 else kit.a['pole']))
        im = s.draw()
        for (x0, y0), (x1, y1) in zip(at, at[1:]):
            for d in (-5, 5): knot(im, wire(im, (x0+d, y0-58), (x1+d, y1-58), 9), 8)
        return im
    def red_pylon():
        s = K.Scene(base='green'); I1.heath_floor(s)
        for i, (x, y) in enumerate(((-24, 122), (44, 120), (304, 116))): s.things.append((y, x-8, y-63, kit.a['pole'][:, ::-1] if i % 2 else kit.a['pole']))
        s.put('birch', 96, 104); s.tree('rowan', 252, 100); s.put('rock', 218, 140); s.put('rock', 70, 174); im = s.draw(); stand(im, kit, 'pylon', 176, 148); onto(im, hero, 86, 130)
        L, R = (130, 62), (220, 62)
        for a, b, g, d in (((-29, 64), (39, 62), 6, 5), ((-19, 64), (49, 62), 6, 0), ((39, 62), L, 9, 5), ((49, 62), R, 16, 0), (L, (299, 58), 14, 5), (R, (309, 58), 9, 0),
                           ((299, 58), (380, 60), 5, 5), ((309, 58), (380, 60), 5, 0)):
            pts = wire(im, a, b, g)
            if d: spark(im, pts, 0)
        return im
    def cable():
        f = 40; s = K.Scene(base='deep'); t = f/16; im = s.im; rg = np.random.default_rng(4)
        for y in range(12):
            for x in range(21): s.tile('deep', x, y, (x*3+y) % 2 == 0)
        im[:] = np.roll(im, int(round(2*np.sin(TAU*t))), 1)
        for i in range(16):
            x, y, l, q = int(rg.integers(0, 300)), int(rg.integers(6, 176)), int(rg.integers(8, 22)), (t+rg.random()) % 1; k = int(l*np.sin(np.pi*q))
            if k > 1: im[y, x+(l-k)//2:x+(l+k)//2] = C['snow' if i % 3 == 0 else 'sky']
        im = im[:180, :320].copy(); lay_pillar(im, kit, 226, 151, 2)
        at = [(y, i, x) for i, (x, y) in enumerate(((190, 148), (206, 154), (224, 158), (244, 155), (262, 149), (198, 160), (232, 164), (252, 162)))]
        for y, i, x in sorted(at): wet(im, f'rk{(i*2) % 6}', x, y+4, 2, i % 2 == 1, int(round(1+np.sin(TAU*t+x*.3))))
        x = -44+f*408/96; row = lambda X: 22.5+20*np.sin(np.pi*np.clip((X+120)/346., 0, 1)) if X <= 226 else 22.5+(X-226)*.10; yy, xx = np.mgrid[0:180, 0:320]
        im[(np.hypot((xx-x)/28, (yy-162)/6) < 1) & (im == C['blue'])] = C['navy']
        for off in (0, 9):
            for X in range(320): ink(im, X, int(round(row(X)+off)))
        cabin_at(im, kit, x, row(x), 3*np.sin(TAU*t))
        for gx, gy, p in ((110, 140, 0), (282, 90, .4)): onto(im, P['gull' if np.sin(TAU*(2*t+p)) > .2 else 'gull_b'], gx+4*np.sin(TAU*(t+p)), gy)
        return im
    def light_house():
        im = np.full((250, 180), C['lime'], np.uint8); lay_tower(im, kit, 44, 14); onto(im, hero, 14, 204); return im
    def quay():
        f, level = 0, .1; s = K.Scene(); s.im[:] = C['peach']
        for y in range(4, 12):
            for x in range(0, 21):
                if (x*7+y*5) % 5 < 2: s.tile(('wet_a', 'wet_b')[(x+y) % 2], x, y)
        xx, yy = np.meshgrid(np.arange(s.w), np.arange(s.h)); n = K.noise(s.h, s.w, 60, 4); e = np.clip(1.02-(yy-(YL+2))/92+(n-.5)*.42-np.clip((190-xx)/110, 0, 1)*.42, .0, 1.4)
        D = K.sea_at(s, e, level, f)*26; im = s.im[:180, :320].copy()
        t = K.Scene(); t.ground('road', lambda x, y: abs(y-1.7-.2*np.sin(x*.5)) < 1.35 and x > 6.4 or (x > 13 and x < 16 and y < 4.6 and y > 1), 3, ('mid0', 'mid2'), .1)
        t.lay('fl0', [(9, 3)]); t.lay('fl2', [(18, 3)]); im[:YL-LAND, QX:] = t.im[:YL-LAND, QX:320]
        for i in range(-1, 4): lay(im, kit, 'sea_wall', 128, 98, 'bank', i, right=3)
        lay(im, kit, 'sea_wall', 128, 98, 'steps'); lay_quay(im, kit, 112, 102, 7, 7, 3, ((6, 0),), ((0, 1), (5, 0), (6, 2)))
        G, rg = [], np.random.default_rng(6)
        for i in range(15):
            cx, cy = 176-i*2.6+4*np.sin(i*.7), 106+i*5.
            for j, dx in enumerate((-12, 8) if i % 2 else (-17, -1, 15)): G.append((cy+rg.uniform(-1, 1)+j*.3, cx+dx+rg.uniform(-2, 2), int(rg.integers(0, 6))))
        deep = lambda y, x: D[int(np.clip(y, 0, 179)), int(x)]                          # the picture drew a wet stone 1 px lower than a dry one
        all_wet(im, [(f'st{k}', cx, cy+(deep(cy, cx) > .5), deep(cy, cx), k % 2 == 0) for cy, cx, k in G]
                + [(f'st{k}', x, Y, D[Y, x]) for x, Y, k in ((284, 118, 0), (298, 122, 4), (270, 158, 5))]+[('buoy', 300, 166, 3 if D[166, 300] > 2 else 0)]); crane_on(im, kit, 56, 102)
        for gx, gy, p in ((196, 40, 0), (268, 96, .4)): onto(im, P['gull' if np.sin(TAU*p) > .2 else 'gull_b'], gx+int(5*np.sin(TAU*p)), gy)
        onto(im, hero, 228, 129); return im
    def wreck_():
        s = K.Scene(); s.ground('sands', lambda x, y: y > .9+.4*np.sin(x*.6), 1, ('beach_a',), .5); s.ground('tideflat', lambda x, y: y > 2.5+.5*np.sin(x*.42+1), 2, ('wet_a', 'wet_b'), .45)
        xx, yy = np.meshgrid(np.arange(s.w), np.arange(s.h)); n = K.noise(s.h, s.w, 70, 9); e = np.clip(1.1-(yy-28)/150+(n-.5)*.8-.35*np.exp(-((xx-60)**2/2400+(yy-120)**2/500)), .02, 1.3)
        D = K.sea_at(s, e, .1, 0)*26; im = s.im[:180, :320].copy(); xx, yy = xx[:180, :320], yy[:180, :320]
        im[(np.hypot((xx-172)/(78*1.02), (yy-133)/24) < 1) & (im == C['peach']) & ((xx+yy) % 2 == 0)] = C['orange']; L = []
        for i in range(11): x, y = 18+i*13, 78+int(4*np.sin(i*.8))+(i*7 % 3); L.append((f'pl{i % 2}', x, y, D[y, x]))
        for i, (x, y) in enumerate(((268, 152), (284, 158), (274, 165), (66, 160), (50, 155), (294, 84), (306, 90))): L.append((f'st{i % 6}', x, y, D[min(179, y), x], i % 2 == 1))
        all_wet(im, L); onto(im, kit.a['wreck'], *WRECK)
        for a, x, y in ((K.stand(K.CROWN['shorepine', 'night'], K.B['red'], 8), 292, 52), (P['reeds'], 30, 30), (P['reeds'], 40, 34), (hero, 226, 164)): onto(im, a, x-a.shape[1]//2, y-a.shape[0]+1)
        return im
    return {'mast-rings': mast, 'line-poles': poles, 'line-red-pylon': red_pylon, 'cable-car': cable, 'lighthouse': light_house, 'quay': quay, 'wreck': wreck_}
def lay_tower(im, kit, x, y):
    for n in ('tower_top', 'tower_shaft', 'tower_foot'): lay(im, kit, 'tower', x+9, y, n)
WRECK = (85, 61)
WHY = (((0, 106, 0, 113), 'paving: slabs 16 px wide, not 18, so that 1 x 3 tiles repeat (9 x 3 before); other slabs are worn'),
       ((106, 134, 0, 120), 'quay wall: the weed line waves every 16 px, not every 15.7'),
       ((70, 98, 121, 320), 'sea wall: the grass teeth and the weed line close after 48 px, not after 63'),
       ((70, 98, 120, 121), 'the ink line at the quay end has no weed on it, and starts a px higher'),
       ((0, 21, 120, 121), 'the joint beside the land runs on to the top; the picture left it out for 21 px'))
def check(kit):
    total = 0
    for n, fn in pictures(kit).items():
        im = fn(); want = np.array(Image.open(PICKS % n).convert('RGB')); off = (PAL[im] != want).any(2); Image.fromarray(PAL[im]).save(OUT+f'relaid_{n}.png')
        total += off.sum()
        Image.fromarray(np.where(off[..., None], [255, 0, 255], want//3).astype(np.uint8)).save(OUT+f'off_{n}.png'); print(f'{n}: {off.sum()} px of {off.size} differ', flush=True)
        if n == 'quay':
            left = off.sum()
            for (y0, y1, x0, x1), why in WHY: q = off[y0:y1, x0:x1].sum(); left -= q; print(f'    {q} {why}')
            print(f'    {left} anywhere else')
    return total
def scenes(kit):
    """one scene of each thing by the rules of iron.txt alone, in sizes no picture has; the land is the scratch code's"""
    import coast2 as K
    rock, hero, any_ = K.P['rock'], K.cell(11, 11, 1, 2), np.random.default_rng(7)
    def mast():
        s = K.Scene(480, 640, 'green'); im = s.im[:640, :480].copy()
        for x, n in ((128, 14), (352, 6)):
            for d, row in ((92, -19), (88, 33)):
                for q in (-1, 1): onto(im, rock, x+q*d-8, 576+row-15)
            lay_mast(im, kit, x, 576, n, 5)
        return im
    def line():
        s = K.Scene(960, 180, 'green'); s.ground('road', lambda x, y: y > 8.6+.8*np.sin(x*.3), 3, ('mid0', 'mid2'), .1); im = s.im[:180, :960].copy(); x, y, at = -2, 7, []
        while x < 64:
            red = len(at) == 5; x += 9 if red or at and at[-1][2] else int(any_.integers(4, 6)); y = int(np.clip(y+any_.integers(-1, 2), 6, 8)); at.append((x*16, y*16, red))
        ends = []
        for i, (x, y, red) in enumerate(at):
            if red: stand(im, kit, 'pylon', x, y+16-1); ends.append(((x-45, y+15-86), (x+45, y+15-86)))
            else: stand(im, kit, 'pole', x, y-1, i % 2 == 1); ends.append(((x-5, y-1-58), (x+5, y-1-58)))
        for i, (a, b) in enumerate(zip(ends, ends[1:])):
            for k in (0, 1): d = b[k][0]-a[k][0]; pts = wire(im, a[k], b[k], round(d/(11 if at[i][2] or at[i+1][2] else 9))); k or spark(im, pts, 14)
        return im
    def cable():
        s = K.Scene(640, 320, 'deep'); im = s.im[:320, :640].copy(); P_ = ((160, 288, 5), (512, 272, 2)); tops = [(x, y-(4+2*k)*16) for x, y, k in P_]
        for (x, y, k) in P_:
            lay_pillar(im, kit, x, y, k)
            for i, (dx, dy) in enumerate(((-36, -3), (-20, 3), (-2, 7), (18, 4), (36, -2), (-28, 9), (6, 13), (26, 11))): in_water(im, boxed(kit, f'reef{i % 3}')[:, ::-1 if i % 2 else 1], x+dx, y+dy+4, 2)
        hang = [(tops[0][0]-352, tops[0][1]+40), *tops, (tops[1][0]+352, tops[1][1]+20)]; row = {}
        for (x0, y0), (x1, y1) in zip(hang, hang[1:]):
            for x in range(x0, x1+1): t = (x-x0)/(x1-x0); row[x] = y0+(y1-y0)*t+(x1-x0)/17*np.sin(np.pi*t)
        yy, xx = np.mgrid[0:320, 0:640]; im[(np.hypot((xx-330)/28, (yy-290)/6) < 1) & (im == C['blue'])] = C['navy']
        for x in range(640): ink(im, x, int(round(row[x]))); ink(im, x, int(round(row[x]+9)))
        cabin_at(im, kit, 330, row[330], -2); return im
    def quay():
        w, d, X, Y = 11, 8, 240, 144; s = K.Scene(560, 280); s.ground('road', lambda x, y: abs(y-3) < 1.5 and x > 15, 3, ('mid0',), .1); im = s.im[:280, :560].copy()
        im[Y:] = C['peach']; im[:, :X-(w+1)*16+8] = C['peach']
        for i in range(-1, 7): lay(im, kit, 'sea_wall', X+16, Y, 'bank', i, right=3)
        steps_x = X+16+8*16; onto(im, kit.a['steps'], steps_x, Y+kit.lays['sea_wall']['steps'][1]*16)
        lay_quay(im, kit, X, Y, w, d, 3, ((1, 0), (7, 0), (4, 1), (9, 1)), ((3, 0), (9, 0), (1, 1), (6, 2)), True); G = []
        for i in range(16):
            cx = X+92-i*2.6+4*np.sin(i*.7)
            for dx in ((-12, 8) if i % 2 else (-17, -1, 15)): G.append((int(any_.integers(0, 6)), cx+dx+any_.uniform(-2, 2), Y+12+i*5+any_.uniform(-1, 1)))
        G += [('stake_low' if i % 2 else 'stake', X+130+i*13, Y+84+int(4*np.sin(i*.8))) for i in range(9)]; G.append(('buoy', X-90, Y+80))
        for shade in (True, False):
            for n, x, y in sorted(G, key=lambda q: q[2]): in_water(im, boxed(kit, n if isinstance(n, str) else f'stone{n}'), x, y, 0, shade=shade)
        crane_on(im, kit, 176, Y, 16); onto(im, hero, steps_x+16, Y+20); return im
    for n, fn in dict(mast=mast, line=line, cable=cable, quay=quay).items(): Image.fromarray(PAL[fn()]).save(OUT+f'rule_{n}.png')
def bite(kit):
    """moves one piece by 1 px at a time: every picture it is in must get worse, and every piece must be in one"""
    laid, whole = set(), dict(kit.a); L = pictures(kit)
    count = lambda n: int((PAL[L[n]()] != np.array(Image.open(PICKS % n).convert('RGB'))).any(2).sum())
    for n in L:
        base = count(n); rise = {}
        for p in whole:
            for ax in (1, 0):                                                          # down where it repeats sideways
                kit.a[p] = np.roll(whole[p], 1, ax); kit.nudged = p; d = count(n)-base; kit.a[p] = whole[p]; kit.nudged = ''
                if d: break
            if d: rise[p] = d
        laid |= set(rise); print(f'{n}: '+'  '.join(f'{p} {d:+}' for p, d in rise.items()), flush=True); assert min(rise.values()) > 0, n
    print('in no picture:', *sorted(set(whole)-laid))
def sound(kit):
    """needs no scratch folder: the files give back every px that was drawn, no tile is there twice"""
    im = np.array(Image.open(HERE+'iron.png')); T = [im[y:y+16, x:x+16] for y in range(0, im.shape[0], 16) for x in range(0, im.shape[1], 16)]; T = [t for t in T if t.any()]
    assert len({min(t.tobytes(), t[:, ::-1].tobytes()) for t in T}) == len(T) <= 400 and im.max() < 16
    def plain(t): u = [c for c in dict.fromkeys(t.ravel().tolist()) if c > 1]; return bytes([0, 1, *range(2, 2+len(u))][([0, 1]+u).index(c)] for c in t.ravel().tolist())
    seen = {}; [seen.setdefault(min(plain(t), plain(t[:, ::-1])), []).append(t) for t in T]; twin = [v for v in seen.values() if len(v) > 1]
    for name, a, z, *_ in parts():
        k = kit.a[name]; assert (k > 0).sum() == (a > 0).sum() and (np.sort(k[k > 0]) == np.sort(a[a > 0])).all(), name
        ys, xs = np.nonzero(a); Y, X = np.nonzero(k); assert (k[Y, X] == a[ys, xs]).all() and k.shape[0] <= 160 and k.shape[1] <= 192, name
        want = np.clip(np.round(z[ys, xs]), 0, 255); assert (kit.z[name][Y, X] == want).all(), name
    return len(T), sum(len(v)-1 for v in twin)
if __name__ == '__main__':
    n, _ = build(); kit = Kit(); os.makedirs(OUT, exist_ok=True); print('tiles %d, equal but for their colours %d' % sound(kit))
    if not os.path.isdir(TILES): print('no scratch folder: the land under the pictures is missing, they are not laid')
    elif 'bite' in sys.argv: bite(kit)
    else: check(kit); scenes(kit)
