"""the rock set of the world: cliffs of any height and outline, a road cut into a step, the way along a face, the turn, the
tunnel. python3 rock.py draws the pieces and writes rock.png, rock_height.png, rock.txt; then it lays the user's picks again
from the pieces alone and counts the px that differ (that part needs agent/scratch/world/tiles for grass, road and trees);
python3 rock.py scene lays a land by the rules alone. All goes to agent/scratch/world/cut/rock.
How: every structure is drawn whole for a few sizes on empty ground, cut into tiles, and each tile gets the name its laying
rule gives it (the lay_ functions, the same rules as in rock.txt). One name with two pictures is an error."""
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.normpath(HERE+'/../../../..'); OUT = ROOT+'/agent/scratch/world/cut/rock'
NAMES = 'clear ink wine navy red rust green orange lime sand purple blue pink sky peach snow'.split(); C = {n: i for i, n in enumerate(NAMES)}
RGB = [0x000000, 0x0a080d, 0x4d2536, 0x373461, 0xd41c3d, 0x9e5252, 0x3f9e59, 0xf2825c, 0x88c44d, 0xffc76e, 0x782c96, 0x4854a8, 0xd4689a, 0x7199d9, 0xf7aaa8, 0xdfe9f5]
PAL = np.array([[c >> 16, c >> 8 & 255, c & 255] for c in RGB], np.uint8); DOWN = np.array([0, 1, 1, 1, 2, 2, 3, 5, 6, 7, 2, 3, 10, 11, 12, 13], np.uint8)
GLYPH = dict(zip('.kwnrugolspbiyeW', range(16))); TAU = 2*np.pi
def grid(text): r = text.split('\n'); w = max(map(len, r)); return np.array([[GLYPH[c] for c in q.ljust(w, '.')] for q in r], np.uint8)
# the user's rock, 64 x 32, from his sheet (tile 81,71)
ROCK = grid("""uwuwwuwouwuuuwwuuuwouuuuuwuuuwwuuuwouuuuuwuuuwwuuuwouuuuowuwwuwu
uwwowwouuwuuwwowuuwwwuuwuwuuwwowuuwwwuuwuwuuwwowuuwwwuuwuowwowwu
uwuuwuuuuwuwowuwuuwoowuwuwuwowuwuuwoowuwuwuwowuwuuwoowuwuuuwuuwu
wwuuwwuuuwwouwuowuwuuuwwuwwouwuowuwuuuwwuwwouwuowuwuuuwwuuwwuuww
owuwwowwuwwuuwuuowwuuwuwuwwuuwuuowwuuwuwuwwuuwuuowwuuwuwwwowwuwo
uwwowuoowwwuuwuuwuwuwuuwwwwuuwuuwuwuwuuwwwwuuwuuwuwuwuuwoouwowwu
wowuwwuuowuwuwuuwuwwouuwowuwuwuuwuwwouuwowuwuwuuwuwwouuwuuwwuwow
wwouuwuuuwouwwuwouwuuuwuuwouwwuwouwuuuwuuwouwwuwouwuuuwuuuwuuoww
oouuwuuuwuuuuwuuwuwuuwowwuuuuwuuwuwuuwowwuuuuwuuwuwuuwowuuuwuuoo
uuuwwuuuwwuuuwwuuwwwwouuwwuuuwwuuwwwwouuwwuuuwwuuwwwwouuuuuwwuuu
uuwuwwwwwowuuwowuuwuuuuuwowuuwowuuwuuuuuwowuuwowuuwuuuuuwwwwuwuu
wwouwoouwuowwwuuwwwwuuuwwuowwwuuwwwwuuuwwuowwwuuwwwwuuuwuoowuoww
wouwwuuuwuuuuwwuwowuwuwuwuuuuwwuwowuwuwuwuuuuwwuwowuwuwuuuuwwuow
wuwuwuuuwuuuwuwwouwuowuuwuuuwuwwouwuowuuwuuuwuwwouwuowuuuuuwuwuw
uwuuwwwuwuuwouwuuuuwuwwuwuuwouwuuuuwuwwuwuuwouwuuuuwuwwuuwwwuuwu
uwuuowowwuwouuwuuuuwuuowwuwouuwuuuuwuuowwuwouuwuuuuwuuowwowouuwu
wuwuuwuwwwouuwwuuuuwuuwowwouuwwuuuuwuuwowwouuwwuuuuwuuwowuwuuwuw
wuwuuwuwuuuuwuwwuuuwuwouuuuuwuwwuuuwuwouuuuuwuwwuuuwuwouwuwuuwuw
owwuuwuwwuuuwuuwwwuwuwuuwuuuwuuwwwuwuwuuwuuuwuuwwwuwuwuuwuwuuwwo
uuwuuwuwwuuuwuuuwowwuwuuwuuuwuuuwowwuwuuwuuuwuuuwowwuwuuwuwuuwuu
uuwwwwuwowuuwwuuwuowuuwuowuuwwuuwuowuuwuowuuwwuuwuowuuwuwuwwwwuu
uuwowuwwuowuwowuwuwouuwwuowuwowuwuwouuwwuowuwowuwuwouuwwwwuwowuu
uuwuwuwouuowwuowwuwuuuwouuowwuowwuwuuuwouuowwuowwuwuuuwoowuwuwuu
uwuuwuwuuuuwwuuowuwuuuwuuuuwwuuowuwuuuwuuuuwwuuowuwuuuwuuwuwuuwu
oouuwuuuwuuuuwuuwuwuuwowwuuuuwuuwuwuuwowwuuuuwuuwuwuuwowuuuwuuoo
uuuwwuuuwwuuuwwuuwwwwouuwwuuuwwuuwwwwouuwwuuuwwuuwwwwouuuuuwwuuu
uuwuwwwwwowuuwowuuwuuuuuwowuuwowuuwuuuuuwowuuwowuuwuuuuuwwwwuwuu
wwouwoouwuowwwuuwwwwuuuwwuowwwuuwwwwuuuwwuowwwuuwwwwuuuwuoowuoww
wouwwuuuwuuuuwwuwowuwuwuwuuuuwwuwowuwuwuwuuuuwwuwowuwuwuuuuwwuow
wuwuwuuuwuuuwuwwouwuowuuwuuuwuwwouwuowuuwuuuwuwwouwuowuuuuuwuwuw
uwuuwwwuwuuwouwuuuuwuwwuwuuwouwuuuuwuwwuwuuwouwuuuuwuwwuuwwwuuwu
uwuuowowwuwouuwuuuuwuuowwuwouuwuuuuwuuowwuwouuwuuuuwuuowwowouuwu""")
JAG = np.array([0, 0, 1, 1, 0, 0, -1, -1, 0, 1, 1, 0, 0, 0, -1, 0])

# drawing -----------------------------------------------------------------------------------------------------------------
def shift(a, dy=0, dx=0):
    o = np.zeros_like(a); h, w = a.shape; o[max(0, dy):h+min(0, dy), max(0, dx):w+min(0, dx)] = a[max(0, -dy):h-max(0, dy), max(0, -dx):w-max(0, dx)]; return o
def grow(m, n=1):
    for _ in range(n): m = m | shift(m, 1) | shift(m, -1) | shift(m, 0, 1) | shift(m, 0, -1)
    return m
def tiled(a, h, w): return np.tile(a, (h//a.shape[0]+1, w//a.shape[1]+1))[:h, :w]
def blocks(a): return a.reshape(a.shape[0]//16, 16, a.shape[1]//16, 16).swapaxes(1, 2)
def onto(d, a, x, y):
    x, y = int(round(x)), int(round(y)); h, w = a.shape; t, l, b, r = max(0, -y), max(0, -x), min(h, d.shape[0]-y), min(w, d.shape[1]-x)
    if b > t and r > l: s = a[t:b, l:r]; d[y+t:y+b, x+l:x+r][s > 0] = s[s > 0]
class Land:
    """im the art (0 = the ground shows), z the height a px, up2 px that stand a bend's step higher, mark px that have a height"""
    def __init__(s, w, h): s.w, s.h = w, h; s.im = np.zeros((h, w), np.uint8); s.z = np.zeros((h, w)); s.up2 = np.zeros((h, w), bool); s.yy, s.xx = np.mgrid[0:h, 0:w]
def bars(v, on, u, w):
    """worn logs across the way: u px up the way (32 a log), w px across it"""
    a = np.arange(32)+.5; WAVE = np.round(1.7*np.sin(TAU*a/32)+.5*np.sin(TAU*a/16+1)).astype(int); W = w % 32; k = (u+WAVE[W]) % 32; v.im[on] = C['sand']
    for k0, gap in ((0, (13, 14)), (16, (25, 26, 27))):
        q = (k-k0) % 32; sk = on & ~np.isin(W, gap); v.im[sk & (q < 2)] = C['orange']; v.im[sk & (q == 2)] = C['rust']; v.im[on & (q == 3) & ((W+k0) % 3 < 2)] = C['rust']; v.im[on & (q == 4) & (w % 2 == 0)] = C['orange']
    for q, a, b in ((9, 4, 8), (11, 22, 25), (24, 14, 18), (26, 1, 3)): v.im[on & (k == q) & (W >= a) & (W < b)] = C['orange']
def verge(v, on, d, along):
    """the way's side: d px outward from it"""
    j = d-JAG[along % 16]; v.im[on & (j >= -1) & (j < 1)] = C['rust']; v.im[on & (j >= 1) & (j < 2)] = C['green']; v.im[on & (j >= 2) & (j < 4) & (along % 4 < 2)] = C['green']
def rockface(v, F, up, dark=None):
    """a whole tile takes the rock by its place on the map (64 x 32), a slanted or bent one always the same 16 px of it, so it
    may lie anywhere"""
    full = blocks(F).all((2, 3))
    for m in [shift(up, d) & F for d in range(1, 6)]+[shift(~F, -d) & F for d in range(1, 5)]+[shift(up, 0, d) & F & shift(shift(up, 0, d), -2) for d in (1, -1)]: b = blocks(m); full &= (b == b[:, :, :, :1]).all((2, 3))
    v.full = full.repeat(16, 0).repeat(16, 1); v.im[F] = np.where(v.full, tiled(ROCK, v.h, v.w), tiled(ROCK[:16, 16:32], v.h, v.w))[F]
    if dark is not None: v.im[F & dark] = DOWN[v.im[F & dark]]
def trim(v, F, T, S, lipof=None):
    """the lip and the foot of a face; T what lies above it, S what lies at its side"""
    yy, xx = v.yy, v.xx; bot = F & ~shift(F, -1) & (yy < v.h-1); ft = np.zeros_like(F)
    for d in range(4): ft |= shift(bot, -d) & F
    v.im[ft] = DOWN[v.im[ft]]; v.im[bot] = C['ink']
    for d in (1, -1): v.im[F & shift(S, 0, d)] = C['ink']
    up = T if lipof is None else T | lipof; n1 = F & (shift(up, 1) | shift(up, 0, 1) | shift(up, 0, -1)); v.im[n1] = C['ink']
    dr = F & ((shift(up, 1) & (xx*3 % 8 < 6)) | (shift(up, 2) & (xx*3 % 8 < 5)) | (shift(up, 3) & (xx % 8 % 5 < 2)) | (shift(up, 4) & (xx % 16 == 9))); v.im[dr] = C['green']; v.im[n1 & ~shift(up, 1)] = C['ink']
    q = F & (shift(up, 4) | shift(up, 5)) & ~dr & (v.im != C['green']); v.im[q] = DOWN[v.im[q]]
def shade(v, m): v.im[m & (v.im == 0) & (v.xx % 2 == 0) & ((v.yy+v.xx//2*3) % 4 < 2)] = C['green']
def under(v, F, G, n=5):
    g = np.zeros_like(F)
    for d in range(1, n+1): g |= shift(F, d)
    shade(v, g & G)
def draw_cut(H, wd, Y0, cx, w, h):
    """the road goes north into a step H tiles high, wd tiles wide: a tile of height is two rows; the walls stand back"""
    v = Land(w, h); half = wd*8; HI = 16*H; base = half+24; yy, xx = v.yy, v.xx; X = np.abs(xx+.5-cx); up = Y0-yy-.5; gs = np.where(up < 0, -1, np.minimum(up/2, HI+1)); zs = np.clip(gs, 0, HI); gt = Y0-(yy+.5+HI); zt = np.clip(gt, 0, HI); J = JAG[yy % 16]
    T = (gt > 0) & ((X > base+HI-zt+J) | (gt > HI)); S = (up > 0) & (up <= 2*HI) & (X < base+HI-zs+J) & ~T; F = (up > 0) & ~T & ~S; L = ~(T | S | F); left = xx < cx; sh = np.zeros_like(S)
    for d in range(1, 11): sh |= shift(F & left, 0, d)
    bars(v, S & (X < half), up.astype(int)+8, xx-cx+half); verge(v, S, X-half, yy); rockface(v, F, T, left & (X < base+HI)); v.im[F & ~left & (X < base+HI) & ((xx+yy*2) % 8 == 0)] = C['orange']
    low = S & (up < 1+np.array([2, 1, 0, 3, 1, 2, 0, 1])[xx % 8]); shade(v, sh & S & (X > half+3) & ~low); trim(v, F, T, S); under(v, F, L); dist = np.clip(base+HI-X, 0, HI)
    v.z = np.where(T, HI, np.where(S, zs, np.where(F, np.clip(up+.5-dist, 0, HI), 0))); v.F, v.S, v.T = F, S, T; v.tufts = S & (X > half+3) & ~sh; return v
def draw_strips(w, h, regs):
    """strips of land by columns: (x0, x1, Yn, Ys, z at x0, z at x1, is it a way); rows between them are the face"""
    v = Land(w, h); yy, xx = v.yy, v.xx; got = np.zeros((h, w), int); z = np.zeros((h, w)); Yw = np.zeros((h, w)); face = np.zeros((h, w), bool); foot = np.zeros((h, w))
    for i, (x0, x1, Yn, Ys, za, zb, way) in enumerate(regs):
        q = np.floor(za+(zb-za)*np.clip((xx+.5-x0)/(x1-x0), 0, 1)); inn = (xx >= x0) & (xx < x1) & (yy+q >= Yn) & (yy+q < Ys); got[inn] = i+1; z[inn] = q[inn]; Yw[inn] = (yy+q)[inn]; face |= (xx >= x0) & (xx < x1) & (yy < Ys) & (yy >= Yn-140)
    F = face & (got == 0); cover = got > 0; S = np.zeros_like(F)
    for y in range(h-2, -1, -1): foot[y] = np.where(F[y], np.where(F[y+1], foot[y+1], y+1+z[y+1]), 0)       # the world row of a face
    for i, (x0, x1, Yn, Ys, za, zb, way) in enumerate(regs):
        m = got == i+1
        if way: S |= m; bars(v, m & (Yw >= Yn+24) & (Yw < Ys-24), (xx-x0 if zb > za else x1-1-xx)+8, yy); verge(v, m, np.floor(np.maximum(Yn+24-Yw, Yw-(Ys-24))), xx if zb > za else x1-1-xx)
    rockface(v, F, cover); trim(v, F, cover, np.zeros_like(F)); sh = np.zeros_like(F)
    for d in range(1, 8): sh |= shift(F, d)
    shade(v, sh & S); under(v, F, ~(S | F)); v.z = np.where(F, foot-yy, z); v.F, v.S, v.T = F, S, cover & ~S; v.tufts = S & (((Yw > Yn[0]+8) & (Yw < Yn[0]+21)) if isinstance(Yn, tuple) else (Yw > 0)); v.Yw = Yw; return v
def field(a, b, c, d):
    """the edge through a tile from its four corners (nw ne sw se), as every edge of the land"""
    q = (np.arange(16)+.5)/16; u, w = np.meshgrid(q, q); f = a*(1-u)*(1-w)+b*u*(1-w)+c*(1-u)*w+d*u*w-.5; win = np.sin(np.pi*u)*np.sin(np.pi*w); s = a+2*b+3*c
    return f+win*2.2/16*(np.sin(u*9+s)+.7*np.sin(w*8+s*2)+.6*np.sin((u-w)*13+s)) > 0
WAVE = np.array([[0, 0, 1, 1, 2, 2, 2, 1, 1, 0, 0, 0, 1, 1, 0, 0], [0, 1, 1, 0, 0, 0, 0, 1, 1, 2, 2, 1, 1, 1, 0, 0]])
_c = np.r_[field(1, 1, 0, 1), field(0, 1, 0, 0)].sum(0)-8; BEND = np.maximum.accumulate(np.clip(_c, 0, 16)); BEND[7] = 7; RIM = np.r_[[0]*4, BEND[:10], [15, 16]]
def draw_bent(lips, hs, wave=True):
    """a face hs tiles high under a lip that bends: lips = the lip's row at each tile border; the corners are rounded, a line runs
    down the front where the face steps back, and the back part lies in its shade there"""
    W = len(lips)-1; rows = max(lips)+hs+2; v = Land(W*16, rows*16); yy, xx = v.yy, v.xx; q = np.arange(W*16); lipy = np.zeros(W*16, int); ln = lipy.copy(); flat = np.zeros(W*16, bool)
    for x in range(W):
        a, b = lips[x], lips[x+1]; s = np.s_[x*16:x*16+16]; e = BEND if b > a else BEND[::-1]; c = RIM if b > a else RIM[::-1]; flat[s] = a == b
        lipy[s] = min(a, b)*16+np.where(e < 8, e, e+16*(abs(a-b)-1)) if a != b else a*16; ln[s] = min(a, b)*16+np.where(c < 8, c, c+16*(abs(a-b)-1)) if a != b else a*16
    ft = lipy+hs*16-np.where(~flat & np.isin(q % 16, (6, 7, 8, 9)) & (lipy % 16 == 7), 4, 0)
    if wave: k = (q//16+lipy//16) % 2; ln = ln+np.where(flat, WAVE[k, q % 16], 0); ft = ft-np.where(flat, WAVE[(k+hs-1) % 2, q % 16], 0)
    T = yy < ln[None]; F = ~T & (yy < ft[None]); base = (lipy+8)//16; prev = np.r_[base[:1], base[:-1]]; nxt = np.r_[base[1:], base[-1:]]
    fr = F & (((base > prev) | (base > nxt))[None]) & shift(F, 0, 0); back = np.zeros_like(F)
    line = [(i, 1) for i in q if base[i] > prev[i]]+[(i, -1) for i in q if base[i] > nxt[i]]                    # the front starts here, its back lies on that side
    rockface(v, F, T)
    for x in range(W):
        if lips[x] != lips[x+1]: s = np.s_[:, x*16:x*16+16]; v.im[s] = np.where(F[s], tiled(ROCK[:16, 16:32], v.h, 16), 0); 
    for i, s in line:
        c = F[:, i-s] & F[:, i]
        for d in range(1, 6): j = i-s*d; m = F[:, j] & (yy[:, j] >= ln[i]-6); v.im[m, j] = DOWN[v.im[m, j]]
        fr[:, i] = c
    trim(v, F, T, np.zeros_like(F)); v.im[fr & ~shift(T, 1) & ~shift(T, 2) & ~shift(T, 3)] = C['ink']; body = F | T; v.im[F & (~shift(body, 0, 1) | ~shift(body, 0, -1)) & (xx > 0) & (xx < v.w-1)] = C['ink']; under(v, F, ~body); v.z = np.where(T, 16*hs, np.where(F, base[None]*16+hs*16-yy, 0))
    for x in range(W):                                               # the near half stands further south: kept apart, the rule adds the step
        a, b = lips[x], lips[x+1]
        if a != b: v.up2[:, x*16:x*16+16] = ((lipy > min(a, b)*16+8*abs(a-b))[None] & (F | T))[:, x*16:x*16+16]
    v.F, v.T, v.S = F, T, np.zeros_like(F); return v
# the tunnel --------------------------------------------------------------------------------------------------------------
SUN = np.array([-.52, .28, .81]); STONE = ('ink', 'navy', 'blue', 'sky', 'snow')
def solid(v, fn, zmax, paint, jump=4):
    """a thing seen through the one camera: screen y = Y - z. fn(x, Y, z) -> part numbers, 0 is air; a line round it"""
    m = np.zeros(v.im.shape, int); Z = np.full(v.im.shape, -99.); roll = lambda a: [np.roll(a, d, ax) for d, ax in ((1, 0), (-1, 0), (1, 1), (-1, 1))]
    for z in np.arange(zmax, -.25, -.5): q = fn(v.xx+.5, v.yy+.5+z, z); hit = (m == 0) & (q > 0); m[hit] = q[hit]; Z[hit] = z
    on = (m > 0) & (Z >= v.z-.01); zz = np.where(m > 0, Z, np.nan); gx, gy = [np.clip(np.nan_to_num((np.roll(zz, -1, a)-np.roll(zz, 1, a))/2), -3, 3) for a in (1, 0)]; n = np.stack([-gx, -gy, 1+gy]); lum = np.clip((n/np.sqrt((n**2).sum(0)+1e-9)*SUN[:, None, None]).sum(0), 0, 1)
    v.im[on] = paint(m, v.xx+.5, v.yy+.5+Z, Z, lum)[on]; far = np.zeros_like(on)
    for a, r in zip(roll(on), roll(Z)): far |= on & a & (r-Z > jump)
    v.im[far] = C['ink']; new = v.z.copy(); new[on] = Z[on]; o = grow(on) & ~on; near = np.max(roll(np.where(on, Z, -99)), 0); o &= near+.6 >= v.z; o[0] = o[-1] = False; v.im[o] = C['ink']; new[o] = np.maximum(new[o], near[o]); v.z = new; v.S = v.S | on | o; return m, on
LAMP = grid(".kkkk.\nkssssk\nksWWsk\nksWWsk\nkossok\n.kkkk.")
BEACH = np.full((16, 16), C['sand'], np.uint8)
for x_, y_, l_ in ((3, 3, 3), (10, 8, 3), (5, 13, 2)): BEACH[y_, x_:x_+l_] = C['orange']
def draw_mouth(v, cx, Y1, half=40, spring=34, rise=22, deep=10):
    """an old road tunnel's mouth: dressed stones round the arch, inside the floor runs into the dark"""
    n = np.array([C[k] for k in STONE]); top = spring+rise+16; wide = half+14; ar = lambda dx, z: (np.abs(dx) < half) & (z < spring+rise*np.sqrt(np.clip(1-(dx/half)**2, 0, 1)))
    yy, xx = v.yy, v.xx; dx = xx+.5-cx; z = Y1-yy-.5; hole = ar(dx, z) & (z >= 0); o = tiled(BEACH, v.h, v.w).copy(); o[np.abs(dx) > half-3] = C['rust']; o[np.abs(dx) > half-1] = C['ink']
    dith = ((xx % 2)*2+(yy % 2)*3+((xx//2+yy//2) % 2)) % 4/4.; lv = np.clip((z-3)/9.+dith-.4, 0, 5).astype(int); lv += (np.abs(dx) > half-9) & (lv > 0)
    for k in range(1, 7): o = np.where(lv >= k, DOWN[o], o)
    v.im[hole] = o[hole]; v.z[hole] = 0; v.S = v.S | hole
    def fn(x, Y, z):
        d = x-cx; q = np.zeros(x.shape, int); near = Y > Y1-deep; q[(np.abs(d) < wide) & (z < top) & (Y < Y1) & near & (z >= 0) & ~ar(d, z)] = 1; q[(np.abs(d) < wide+3) & (z >= top) & (z < top+5) & (Y < Y1+2) & near] = 2; q[(np.abs(d) > wide-9) & (np.abs(d) < wide+2) & (z < top) & (z >= 0) & (Y < Y1+3) & near] = 3; return q
    def paint(m, x, Y, z, lum):
        d = x-cx; o = np.full(m.shape, n[2]); zz = z-spring; r = np.where(z > spring, np.hypot(d/half, zz/rise), np.abs(d)/half); ang = np.arctan2(np.maximum(zz, 0)*half/rise, d); ring = np.where(z > spring, r < 1.30, np.abs(d) < half+7); cs = np.floor(z/8); jo = ((x+cs*9) % 18 < 1) | (z % 8 < 1); b = m == 1
        o[b] = np.where(jo, n[1], np.where((np.floor((x+cs*9)/18)*5+cs*3) % 5 < 2, n[3], n[2]))[b]; q = b & ring; js = np.where(z > spring, (ang*8.0/np.pi*2) % 1 < .12, z % 11 < 1); o[q] = np.where(js, n[1], n[3])[q]; o[q & np.where(z > spring, r < 1.06, np.abs(d) < half+1.4)] = n[4]
        k = b & (np.abs(d) < 6-.1*(zz-rise)) & (z > spring+rise-1); o[k] = n[4]; o[k & (np.abs(d) > 4.6-.1*(zz-rise))] = n[1]; c = m == 2; o[c] = np.where(z >= top+3.6, n[4], np.where(d % 24 < 1, n[1], n[3]))[c]; p = m == 3; e = d-np.sign(d)*(wide-4); o[p] = np.where(z % 14 < 1, n[1], np.where(e < -2, n[3], np.where(e < 3, n[2], n[1])))[p]
        t = c & (z >= top+4) & (Y < Y1+1); o[t] = n[3]; o[t & ((d % 24 < 1) | (np.sin(x*.7)*np.sin((Y-Y1+408)*1.9+x*.2) > .72))] = n[2]
        X = np.floor(x).astype(int); ln = np.array([0, 2, 5, 3, 8, 11, 6, 9, 4, 2, 6, 3]+[1]+[0]*10)[(X-int(cx)+61) % 23]*(np.sin((X-cx)*.055+2.2) > .15); mo = (m > 0) & (z > top+4-ln) & (ln > 0) & (z < top+5); o[mo] = C['green']; o[mo & (z > top+3-ln*.5) & (X % 3 == 0)] = C['lime']; o[mo & (z < top+5.5-ln)] = C['navy']; return o
    solid(v, fn, top+6, paint); onto(v.im, LAMP, cx-3, Y1-72); return hole
def draw_mound(v, cx, Ym):
    """the green hill the road comes out of, its cut front his rock; the mouth stands before it"""
    R, Ry, Rz = 96, 84, 92
    def fn(x, Y, z): q = ((x-cx)/R)**2+((Y-Ym)/Ry)**2+(z/Rz)**2+.05*np.sin(x*.13)+.04*np.sin(x*.31+z*.1); b = (q < 1) & (Y < Ym) & (z >= 0) & ~((np.abs(x-cx) < 60) & (Y > Ym-13) & (z > 66)); return np.where(b & (Y > Ym-2.2), 2, np.where(b, 1, 0))
    def paint(m, x, Y, z, l): o = np.full(m.shape, C['lime']); h = (v.xx % 2 == 0) & ((v.yy+v.xx//2*3) % 4 < 2); g = m == 1; o[g & (l < .80) & h] = C['green']; o[g & (l < .60)] = C['green']; o[g & (l < .46) & h] = C['navy']; r = m == 2; o[r] = ROCK[v.yy % 32, v.xx % 64][r]; return o
    m, on = solid(v, fn, Rz+4, paint); F, G = on & (m == 2), on & (m == 1); v.im[shift(G, 1) & F] = C['ink']
    for q, xs in ((2, 6), (3, 5), (4, 2)): v.im[shift(G, q) & F & (v.xx*3 % 8 < xs)] = C['green']
    v.im[F & ~shift(F, -1)] = C['ink']
def draw_inside(rows):
    """the way through the dark: the logs of the way up, his rock in the shade at both sides, ink beyond"""
    v = Land(320, rows*16); X = np.abs(v.xx+.5-160); v.im[:] = C['ink']; bars(v, X < 40, v.h-v.yy-1+8, v.xx-120); w = (X >= 40) & (X < 56); v.im[w] = DOWN[tiled(ROCK, v.h, v.w)[w]]; v.im[(X >= 40) & (X < 41)] = C['ink']; return v
# what hangs over a lip, grows on a face or lies at a foot ------------------------------------------------------------------
def root(seed, l, w=16):
    a = np.zeros((l+2, w), np.uint8)
    for x0, k, wide in ((4, .55, 1), (11, .7, 1), (7, 1., 3)):
        n = int(l*k)
        for y in range(n): t = y/n; x = x0+(1.8 if wide > 1 else 1.1)*np.sin(y*.21+seed+x0)*min(1, y/8); X = int(np.clip(round(x), 1, w-4)); q = max(1, int(round(wide*(1-t*.8)))); a[y, X:X+q] = C['rust']; a[y, X] = C['sand' if t < .45 and wide > 1 else 'orange']; a[y, X+q] = C['ink']; a[y, X-1] = a[y, X-1] or C['wine']
    return a
LEDGE = grid(""".....l..............l.......
..l..ll.l....l..l...ll.l....
..ll.lglll..lll.ll.lgll.ll..
.lglllgglllllglllgllgglllgl.
lggglggggllgggglgggggglggggl
ggnggggngggggngggggngggggngg
.kggnggkkggngkkkgggkkgngggk.
..kgkkgk.kgkk...kgk..kgkkgk.
...k..k...k......k....k..k..""")
def scree(seed, pal, w=32, h=12):
    a = np.zeros((h, w), np.uint8); rg = np.random.default_rng(seed); k, d, m, l, t = [C[c] for c in pal]
    for x, y, q in sorted(((int(rg.integers(3, w-4)), int(rg.integers(5, h-2)), int(rg.integers(2, 5))) for _ in range(9)), key=lambda z: z[1]): p = np.zeros((q+2, q*2+2), np.uint8); p[1:-1, 1:-1] = m; p[1, 2:-2] = l; p[1, 2:4] = t; p[-2, 1:-1] = d; p[1:-1, -2] = d; p[0, 2:-2] = k; p[-1, 1:-1] = k; p[1:-1, 0] = k; p[1:-1, -1] = k; onto(a, p, x-q, y-q)
    return a
# the laying rules ----------------------------------------------------------------------------------------------------------
class Lay:
    """cells: (tx, ty) -> (piece, cx, cy, mirrored, lift, step); a px stands red + 16*lift high, 16*step more where green is set"""
    def __init__(s): s.c = {}; s.over = {}
    def put(s, tx, ty, name, cx=0, cy=0, mir=False, lift=0, step=0): s.c[tx, ty] = (name, cx, cy, mir, lift, step)
    def shadow(s, tx, ty, *a): s.c.setdefault((tx, ty), a+(False, 0, 0))
def lay_wall(L, x, lip, foot, wave=False, base=0):
    """one column of a cliff, lip = its first row, foot = the first row under it, base = how high the foot lies"""
    w = '_wave' if wave else ''
    for y in range(lip, foot): n = 'lip'+w if y == lip else 'foot'+w if y == foot-1 else 'face'; L.put(x, y, n, x % 4, y % 2, lift=foot-1-y+base)
    if (x, foot) not in L.c: L.shadow(x, foot, *(('shade_wave', (x+foot-1) % 2, 0) if wave else ('shade', 0, 0)))
def lay_bend(L, x, a, b, h):
    """the column where the lip goes from row a (left) to row b; right hand down as drawn, up is the mirror"""
    m = b < a; y, n = min(a, b), abs(a-b); f = y+h
    for k in range(h+n+1):
        if k == h+n: p = 'shade'
        elif n == 1: p = 'lip' if k == 0 else 'foot' if k == h else 'line_one' if h == 2 else 'line_top' if k == 1 else 'line_low' if k == h-1 else 'line'
        elif k == 0: p = 'lip_top'
        elif k < min(n, h): p = 'lip_mid' if k < min(n, h)-1 else 'lip_low' if n < h else 'lip_end' if n == h else 'lip_foot'
        elif k < h: p = 'line'+('_one' if h == n+1 else '_top' if k == n else '_low' if k == h-1 else '')
        elif k < n: p = 'side'+('_one' if n == h+1 else '_top' if k == h else '_low' if k == n-1 else '')
        elif k == h+n-1: p = 'foot_low'
        else: p = 'foot_top' if k == h and n < h else 'foot_top_lip' if k == h and n == h else 'foot_lip' if k == n and n > h else 'foot_mid'
        p = 'bend_'+p
        L.put(x, y+k, p, 0, 0, m, h-1-k, n)
def lay_cliff(L, x, lips, h, wave=True):
    """lips = the lip's row at each tile border from x on"""
    for i, (a, b) in enumerate(zip(lips, lips[1:])):
        if a == b: lay_wall(L, x+i, a, a+h, wave)
        else: lay_bend(L, x+i, a, b, h)
def lay_cut(L, x, y, wd, h):
    """a road wd tiles wide (odd) goes north into a step h high. x = the tile its left edge runs through, y = the row under the
    cliff's foot. It takes the columns x-1-h .. x+wd+1+h; the cliff joins left and right"""
    e = x+wd
    for r in range(1, 2*h+1):
        q = (r-1) % 2; b = (r-1)//2; t = y-r
        L.put(x, t, 'cut_way_left', 0, 1-q, lift=b); L.put(e, t, 'cut_way_right', 0, 1-q, lift=b)
        for c in range(1, wd): L.put(x+c, t, 'cut_way', (c-1) % 2, 1-q, lift=b)
        for m in (0, 1):
            X = (lambda k: e+1+k) if m else (lambda k: x-1-k)              # k tiles out from the grass beside the way
            i = h-1-b                                                     # the wall stands i+1 tiles out from that grass in this row
            for k in range(i+1): L.put(X(k), t, 'cut_grass', 0, 1-q, lift=b)
            if not m: L.put(X(i), t, 'cut_shade', 0, 1-q, lift=b)
            w = 'cut_right_' if m else 'cut_left_'
            for k in range(i+1, h+1):                                     # column k: its foot lies in the rows of b = h-k
                j = h-k; lip = h+j+1; u = r-1-j-1                          # j columns in from the straight cliff
                if r > lip: continue
                if j == h-1: n = 'end' if r == lip else 'end_foot'
                elif r == lip: n = 'lip'; u = h-1
                elif b == j: n = 'foot_low' if q == 0 else 'foot_high'+('_lip' if j == h-2 else '')
                elif r == lip-1: n = 'under'
                else: n = 'face'
                if n == 'face': L.put(X(k), t, 'cut_dark' if not m else 'cut_lit', lift=u)
                else: L.put(X(k), t, w+n, lift=j if n.startswith(('foot', 'end')) else u)
def lay_along(L, x, y, wd, h, m=False, far=True, own=True, base=0):
    """a road wd tiles wide climbs along a face, h tiles up over 2h tiles. x = its first column, y = the row under the far wall's
    foot, the road starts at row y+1 and the own wall's foot stands on row y+wd+3. m: it climbs to the left, x stays the left column; base = how
    high its low end lies, in tiles"""
    s = y+wd+3
    for c in range(2*h):
        j, p = divmod(c, 2); X = x+(2*h-1-c if m else c); put = lambda t, n, cx=0, cy=0, lift=j: L.put(X, t, n, cx, cy, m, lift+base)
        north, south = (y+1-j, s-2-j) if p == 0 else (y-j, s-3-j)
        for t in range(north+1, south): put(t, 'along_way'+('_top' if p and t == north+1 else ''), p if not (p and t == north+1) else 0, t % 2)
        put(north, 'along_north', p, north % 2); put(south, 'along_south', p, south % 2)
        if p == 0: put(y-j, 'along_shade')
        else: put(s-2-j, 'along_grass')
        if far:                                                           # the wall over the road: its foot rises, its lip lies at y-h
            for t in range(y-h, y-1-j if p == 0 else y-2-j): L.put(X, t, 'lip' if t == y-h else 'face', X % 4, t % 2, lift=y-1-t+base)
            if p == 0: put(y-1-j, 'far_foot_a'+('_end' if j == h-1 else ''))
            else:
                put(y-1-j, 'far_foot_b'+('_end' if j == h-1 else ''))
                if j < h-1: put(y-2-j, 'far_over'+('_lip' if j == h-2 else ''), lift=j+1)
        if own:                                                           # the wall under the road: its lip rises, its foot is level
            put(s-1-j, ('own_lip_b' if p else 'own_lip_a')+('_end' if j == 0 else ''))
            if p == 0 and j: put(s-j, 'own_under'+('_foot' if j == 1 else ''), lift=j-1)
            for t in range(s-j+(1 if p == 0 else 0), s): L.put(X, t, 'foot' if t == s-1 else 'face', X % 4, t % 2, lift=s-1-t+base)
            L.shadow(X, s, 'shade_end' if c == 0 else 'shade', 0, 0)
            if c == 0 and m: L.c[X, s] = ('shade_end', 0, 0, True, 0, 0)
def lay_turn(L, x, y, wd, h, h2=None):
    """up along the face, a flat landing, back and up again. x = the first column of the lower way, y = the row under the face at its
    left (the lower way's far foot), h and h2 the tiles each way climbs (h2 = h: both take the same columns). The landing is flat land
    of height h right of x+2h, from row y-h-wd-3 down to y+wd+3-h"""
    lay_along(L, x, y, wd, h, far=False); up = y-h-wd-3                       # the upper way's far foot, on its own low end
    lay_along(L, x, up, wd, h, m=True, own=False, base=h)
    for c in range(2*h):                                                  # the diamond between them: a rising foot under a falling lip
        j, p = divmod(c, 2); X = x+c; J, q = divmod(2*h-1-c, 2); lo = y-1-j; hi = y-h-1-J; base = y-1
        for t in range(hi, lo+1):
            f = ('far_foot_b' if p else 'far_foot_a') if t == lo else 'far_over' if p and t == lo-1 else None; o = ('own_lip_b' if q else 'own_lip_a') if t == hi else 'own_under' if not q and t == hi+1 else None
            if c == 2*h-1: L.put(X, t, 'turn_tip', 0, t-hi, lift=h-1+(lo-t))
            elif f and o: L.put(X, t, 'turn_near', 0, t-hi, lift=j)
            elif f: L.put(X, t, f, lift=j+(f == 'far_over'))
            elif o: L.put(X, t, o, 0, 0, True, h+J-(o == 'own_under'))
            else: L.put(X, t, 'face', X % 4, t % 2, lift=base-t)
def lay_inside(L, x, y0, y1):
    """the dark way between rows y0 and y1, x = the column of the outer wall's left half; all around it is the tile night"""
    for t in range(y0, y1):
        r = (y1-1-t) % 2
        for c in range(8): L.put(x+c, t, *(('dark_wall', c % 2+2*(c > 1), 1-r) if c in (0, 1, 6, 7) else ('cut_way', (c-2) % 2, 1-r)))
def turned(L, x0, x1):
    """the same structure the other way round between the columns x0 and x1: every cell changes side, the rock stays with the map"""
    o = Lay()
    for (tx, ty), (n, cx, cy, m, lift, step) in L.c.items(): X = x0+x1-1-tx; o.c[X, ty] = (n, X % 4, ty % 2, False, lift, step) if n in ('lip', 'face', 'foot', 'lip_wave', 'foot_wave') else (n, (X+ty-1) % 2 if n == 'shade_wave' else cx, cy, n not in ('shade', 'shade_wave') and not m, lift, step)
    return o
# cutting: one name, one tile ---------------------------------------------------------------------------------------------
CELL = {}; ODD = {}; WORDS = {}
SEAM = ('cut_left_lip', 'cut_right_lip', 'cut_left_under', 'cut_right_under', 'cut_left_foot_low', 'cut_right_foot_low')
def take(v, L, tag, skip=()):
    """every laid cell of a drawn structure becomes its piece's tile; a name met again must look the same (ODD keeps what does not)"""
    a, z, up, mk = [blocks(q) for q in (v.im, v.z, v.up2, v.F | v.S)]
    for (tx, ty), (n, cx, cy, m, lift, step) in L.c.items():
        if m or (tx, ty) in skip or not (0 <= tx < a.shape[1] and 0 <= ty < a.shape[0]): continue
        A, K = a[ty, tx], mk[ty, tx]; U = up[ty, tx] & K; Z = np.where(K, np.floor(z[ty, tx])-16*lift-16*step*U, 0).astype(int); k = (n, cx, cy)
        if k not in CELL: assert Z.min() >= 0 and Z.max() < 256, (k, tag, Z.min(), Z.max()); CELL[k] = (A.copy(), K.copy(), Z, U.copy())
        else:
            c = CELL[k]; d = int((c[0] != A).sum())+int(((c[1] != K) | (c[2] != Z)).sum())
            if d: ODD.setdefault(k, []).append((tag, tx, ty, d))
def walls(L, xs, lip, foot, base=0):
    for x in xs: lay_wall(L, x, lip, foot, False, base)
def cut_all():
    """the structures in the sizes the user allows and a few more: a rule that fails for one size fails here"""
    for h, wd in ((4, 5), (2, 5), (4, 3), (2, 7), (3, 5), (2, 3), (4, 7)):
        v = draw_cut(h, wd, 256, 192, 384, 288); L = Lay(); x = 12-(wd+1)//2; lay_cut(L, x, 16, wd, h); walls(L, range(x-1-h), 16-h, 16); walls(L, range(x+wd+2+h, 24), 16-h, 16)
        take(v, L, f'cut {h} high {wd} wide', [k for k, c in L.c.items() if c[0] in SEAM and h > 2 and k[0] in (x-1-h, x+wd+1+h)])
    for h, wd, x, y in ((4, 5, 4, 10), (2, 5, 5, 9), (3, 3, 4, 10), (4, 7, 4, 11), (4, 3, 5, 12)):
        s = y+wd+3; e = x+2*h; W = e+5; H = 16*h; t = 16; v = draw_strips(W*t, (s+1)*t, ((0, x*t, -400, y*t, H, H, 0), (x*t, e*t, -400, y*t, H, H, 0), (x*t, e*t, y*t, s*t, 0, H, 1), (e*t, W*t, -400, s*t, H, H, 0)))
        L = Lay(); lay_along(L, x, y, wd, h); walls(L, range(x), y-h, y); walls(L, range(e, W), s-h, s); take(v, L, f'along {h} high {wd} wide')
    for h in (4, 3, 2):
        x, y = 4, 3*h+12; e = x+2*h; W = e+6; s = y+8; up = y-h-8; H = 16*h; t = 16
        v = draw_strips(W*t, (s+1)*t, ((0, x*t, -400, y*t, 2*H, 2*H, 0), (x*t, W*t, -400, y*t-128, 2*H, 2*H, 0), (e*t, W*t, y*t-128, s*t, H, H, 0), (x*t, e*t, y*t-128, y*t, 2*H, H, 1), (x*t, e*t, y*t, s*t, 0, H, 1)))
        L = Lay(); lay_turn(L, x, y, 5, h); walls(L, range(x), y-2*h, y); walls(L, range(e, W), s-h, s); walls(L, range(e, W), up-h, up, h); take(v, L, f'turn {h} and {h}')
    for h in (2, 3, 4, 5):
        for w, o in ((False, 0), (False, 1), (True, 0), (True, 1)): l = [1, 1, 1, 2, 2, 2, 1, 1, 1, 1]+[3, 3, 1, 1]+[4, 4, 1, 1]*(h > 2)+[5, 5, 1, 1]*(h > 3)+[h+2, h+2, 1, 1, h+3, h+3, 1, 1, h+4, h+4, 1, 1]*(h < 4)+[1, 1, 2, 3, 4, 4, 3, 3, 1]+[1]*4; l = [q+o for q in l]; v = draw_bent(l, h, w); L = Lay(); lay_cliff(L, 0, l, h, w); take(v, L, f'bent {h} high')
    v = draw_inside(4); v.S = np.ones(v.im.shape, bool); v.F = ~v.S; L = Lay(); lay_inside(L, 6, 0, 4); L.c = {k: c for k, c in L.c.items() if c[0] != 'cut_way'}; take(v, L, 'inside'); CELL['night', 0, 0] = (np.full((16, 16), C['ink'], np.uint8),)+(np.zeros((16, 16), bool), np.zeros((16, 16), int), np.zeros((16, 16), bool))
    v = Land(320, 176); v.S = np.zeros(v.im.shape, bool); hole = draw_mouth(v, 160, 168); once('mouth', v, 6, 5, 8, 6)
    # the hill: its cut front stands on the same line as the mouth, 8 px into its last row; what the mouth hides is left out
    v = Land(320, 176); v.yy = v.yy-8; v.S = np.zeros(v.im.shape, bool); draw_mound(v, 160, 160); hid = np.zeros_like(v.im); hid[80:176, 96:224] = np.block([[CELL['mouth', i, j][0] for i in range(8)] for j in range(6)]); v.im[(hid > 0) | shift(hole, 1)] = 0; v.S &= v.im > 0; once('hill', v, 4, 2, 12, 9)
    for n, a in (('root_long', root(3, 45)), ('root_short', root(9, 30)), ('ledge', LEDGE), ('scree', scree(2, ('ink', 'wine', 'rust', 'orange', 'sand')))): h, w = -(-a.shape[0]//16), -(-a.shape[1]//16); v = Land(w*16, h*16); v.im[h*16-a.shape[0]:, (w*16-a.shape[1])//2:(w*16-a.shape[1])//2+a.shape[1]] = a; v.S = v.im > 0; v.z = np.where(v.S, h*16-v.yy, 0); once(n, v, 0, 0, w, h)
def once(n, v, x, y, w, h):
    v.F = np.zeros_like(v.S); L = Lay()
    for i in range(w):
        for j in range(h): L.put(x+i, y+j, n, i, j)
    take(v, L, n); left = v.im.copy(); left[y*16:(y+h)*16, x*16:(x+w)*16] = 0; assert not left.any(), n+' leaves its box'
RULES = """
# how to read it. tx ty = the piece's place in rock.png in tiles, w h its size. A piece is laid
#   cell by cell, an empty cell lays nothing, clear px show the ground: the ground is always the
#   land set's, one colour at every height. land:lime is its plain fill, land:road the road with
#   its edges, land:tuftg the small blades (tuftg in tiles.py).
# by map place = the cell is (map tx mod 4, map ty mod h) of the piece, so the 64 px rock runs on
#   over every joint.
# same i,j=piece:a,b = cell i,j looks like that one and is not in the png, :m mirrored. same piece
#   alone: the whole piece.
# mirror = also laid mirrored (never the pieces by map place). stands n = things: n px from the
#   box's top to the foot line.
# hangs = over a lip or on a face; its box's top lies on the lip's row (roots) or anywhere on the
#   face (ledge).
# height: red + 16 x lift, lift is in the rules; green set: the near half of a bend, + 16 x step
#   more. alpha 0: the px is flat ground, the high one above a lip (it stands at the step's
#   height), the low one under a foot.
# rows count down the map, columns to the right. Bigger rows are nearer. Every rule is a lay_
#   function in rock.py.

# cliff, h tiles high (2 or more), lip on row a, foot under row a+h-1 (lay_wall, lay_cliff)
#   row a lip, rows between face, row a+h-1 foot, row a+h shade. lift = rows down to the foot's
#     row.
#   wavy the same: lip_wave, face, foot_wave, under it shade_wave cx = (tx + a+h-1) mod 2.
#     Straight and wavy meet anywhere: beside roads up straight, everywhere else wavy.
#   bend: the lip goes from row a (left) to a+n (right) inside one column; up instead of down is
#     the same column mirrored, a = the higher lip. Rows from a, k = 0 ..: lift = h-1-k, step = n.
#     All names start with bend_:
#     n = 1 lip | line_one (h = 2) or line_top, line .., line_low | foot | shade
#     1 < n < h lip_top, lip_mid .., lip_low (k = n-1) | line as above for k = n .. h-1, line_one
#       if only one | foot_top, foot_mid .., foot_low (k = h+n-1) | shade
#     n = h lip_top, lip_mid .., lip_end | foot_top_lip, foot_mid .., foot_low | shade
#     n > h lip_top, lip_mid .., lip_foot (k = h-1) | side_top, side .., side_low (k = n-1;
#       side_one if only one) | foot_lip, foot_mid .., foot_low | shade
#   bends may stand side by side. dress it: root_long, root_short from the lip, ledge on the face,
#     scree at the foot.

# road into a step: h = 2 .. 4 high, wd = 3, 5, 7 .. wide (lay_cut). x = the tile the road's left
#   edge runs through, foot row y (the first row under the cliff). It takes columns x-1-h ..
#   x+wd+1+h and rows y-2h .. y-1; the cliffs join left and right.
#   rows r = 1 .. 2h up from the foot, b = (r-1) div 2, cy = 1 for odd r, 0 for even; lift b.
#   way: cut_way_left at x, cut_way cx = (c-1) mod 2 at x+c, cut_way_right at x+wd.
#   grass: cut_grass at the column beside the way and on until the wall; left the last grass
#     column before the wall is cut_shade.
#   walls: column j = 0 .. h-1 in from the cliff, left dark, right lit, each with its own pieces
#     cut_left_, cut_right_:
#     r = 2j+1 foot_low, 2j+2 foot_high (foot_high_lip at j = h-2), then cut_dark or cut_lit, r =
#       h+j under, r = h+j+1 lip.
#     the last column j = h-1 is only end_foot and end. lift: foot and end j, else r-2-j, lip h-1.
#   under a slope lies land:lime; land:tuftg on it where (7tx + 11ty + 3tx.ty) mod 9 < 3 and the
#     whole tuft falls on grass.
#   land:road joins below at row y and above at row y-2h-1, with its left edge in column x.

# way along a face that looks at you: h tiles up over 2h tiles (lay_along). x = first column, y =
#   the row under the far wall's foot, s = y+wd+3 the row under its own wall's foot. The step
#   stands left of it with its foot at y, right of it at s.
#   columns c = 2j+p, p = 0 or 1, lift j:
#     p = 0 y-1-j far_foot_a, y-j along_shade, y+1-j along_north 0, s-2-j along_south 0, s-1-j
#       own_lip_a, s-j own_under
#     p = 1 y-2-j far_over (lift j+1), y-1-j far_foot_b, y-j along_north 1, s-3-j along_south 1,
#       s-2-j along_grass, s-1-j own_lip_b
#     along_way (p, ty mod 2) between the edges; p = 1: along_way_top (0, ty mod 2) right under
#       along_north. along_* cy = ty mod 2
#     over the far foot: lip on row y-h, face; under the own lip: face, foot on row s-1, shade on
#       row s (shade_end at c = 0)
#     ends: far_foot_a_end, far_foot_b_end at j = h-1, far_over_lip at j = h-2; own_lip_a_end,
#       own_lip_b_end at j = 0, own_under_foot at j = 1; no far_over at j = h-1, no own_under at j
#       = 0
#   climbing to the left: every cell mirrored, columns from the right.
#   land:road joins left with its edges in rows y+1 and y+1+wd, right h rows higher.

# turn: along, a flat landing, back (lay_turn). x = first column, y = the row under the face left
#   of it; h each way
#   lower: the way along at y, without its far wall. upper: the same mirrored at y-h-wd-3 without
#     its own wall, all lifts + h.
#   between them the diamond: the far foot of the lower one under the mirrored own lip of the
#     upper one (its lip ends at row y-2h at the left, y-h at the right), face between; where both
#     meet, in column x+2h-1, turn_tip 0,0 over 0,1 on row y-h.
#   left the face is 2h high, foot y. right two cliffs h high: foot y+wd+3, and foot y-h-wd-3
#     (lift + h). Between those the landing, flat land h high: land:road, one tile of grass left
#     of it at the diamond, corners as every road.
#   the other way round: every cell changes side (turned in rock.py).

# tunnel. mouth: 8 wide, the road under it is 5 wide and its left edge runs through the mouth's
#   second column; it stands 8 px before the face's foot: its box's last row is the row under the
#   foot. The face is 5 high or more.
#   hill: 12 wide, on the high land; the mouth's box lies at column 2, row 3 of the hill's box, in
#     front of it.
#   the way inside: (lay_inside) columns dark_wall 0, 1, then cut_way x 4 (cx 0 1 0 1), dark_wall
#     2, 3; cy as in lay_cut, all else night. He walks in the tile dark by dark; the light (his
#     lantern, lamps) is code, as in high4.py dark_view.

# open: the back edge of high land (where it falls away to the north) has no look in any picture,
#   so there is no piece for it.
#   the ends of the way inside are in no picture either. The green of lips, hatch and blades fits
#     grass; on another region's ground the build would swap green for that region's blade colour:
#     not decided.
"""
# the four files ------------------------------------------------------------------------------------------------------------
MAP = 'by map place'; SAY = dict(lip=MAP, face=MAP, foot=MAP, lip_wave=MAP, foot_wave=MAP, shade='repeat_x', shade_wave='repeat_x', cut_way='repeat_x repeat_y', cut_way_left='repeat_y', cut_way_right='repeat_y', cut_grass='repeat_x repeat_y', cut_shade='repeat_y', cut_dark='repeat_x repeat_y', cut_lit='repeat_x repeat_y', along_way='repeat_x repeat_y', along_north='repeat_x', along_south='repeat_x', bend_line='repeat_y', bend_lip_mid='repeat_y', bend_side='repeat_y', bend_foot_mid='repeat_y', night='repeat_x repeat_y', dark_wall='repeat_y')
STAND = dict(hill=136, mouth=88); MIRROR = ('along_', 'turn_', 'far_', 'own_', 'bend_', 'shade_end'); HANG = ('root_long', 'root_short', 'ledge', 'scree')
def look(c, m=False): return tuple((q[:, ::-1] if m else q).astype(np.int16).tobytes() for q in (c[0], c[1], c[2], c[3]))
def write():
    names = []; [names.append(k[0]) for k in CELL if k[0] not in names]; box = {n: (max(k[1] for k in CELL if k[0] == n)+1, max(k[2] for k in CELL if k[0] == n)+1) for n in names}; order = sorted(names, key=lambda n: (-box[n][1], -box[n][0]))
    used = np.zeros((40, 32), bool); at = {}; seen = {}; lines = {}; drawn = 0; im = np.zeros((640, 512), np.uint8); ht = np.zeros((640, 512, 4), np.uint8)
    for n in order:
        w, h = box[n]; same = []; new = []; missing = [(i, j) for j in range(h) for i in range(w) if (n, i, j) not in CELL]; assert not missing, (n, missing)
        for j in range(h):
            for i in range(w):
                c = CELL[n, i, j]
                if not c[0].any() and not c[1].any(): continue
                hit = next((q for q in ((seen.get(look(c)), ''), (seen.get(look(c, True)), ' mirror')) if q[0]), None)
                if hit: same.append((i, j)+hit)
                else: seen[look(c)] = (n, i, j); new.append((i, j)); drawn += 1
        if not new: at[n] = None; lines[n] = (same, w, h); continue
        y, x = next((y, x) for y in range(40) for x in range(33-w) if not used[y:y+h, x:x+w].any()); used[y:y+h, x:x+w] = True; at[n] = (x, y); lines[n] = (same, w, h)
        for i, j in new: c = CELL[n, i, j]; s = np.s_[(y+j)*16:(y+j)*16+16, (x+i)*16:(x+i)*16+16]; im[s] = c[0]; ht[s] = np.dstack([c[2], c[3]*255, 0*c[2], c[1]*255])
    H = (np.flatnonzero(used.any(1))[-1]+1)*16; p = Image.fromarray(im[:H], 'P'); p.putpalette(PAL.reshape(-1).tolist()); p.save(HERE+'/rock.png', transparency=0); Image.fromarray(ht[:H], 'RGBA').save(HERE+'/rock_height.png'); out = []
    for n in names:
        same, w, h = lines[n]; x, y = at[n] if at[n] else (at[same[0][2][0]][0]+same[0][2][1], at[same[0][2][0]][1]+same[0][2][2]); words = SAY.get(n, 'once'); words += f' stands {STAND[n]}' if n in STAND else ' hangs' if n in HANG[:3] else ' stands 12' if n == 'scree' else ' flat'; words += ' mirror' if n.startswith(MIRROR) or n in HANG else ''
        rows = [f'{n} {x} {y} {w} {h} {words}'+(' same '+same[0][2][0] if not at[n] else '')]
        if at[n]:
            for i, j, (a, b, c), m in same: t = f' same {i},{j}={a}:{b},{c}'+(':m' if m else ''); rows.append('  '+t) if len(rows[-1])+len(t) > 98 else rows.__setitem__(-1, rows[-1]+t)
        elif same[0][3]: rows[0] += ':m'
        out += rows
    open(HERE+'/rock.txt', 'w').write('\n'.join(out)+'\n\n'+RULES.strip('\n')+'\n'); print(f'{drawn} tiles in rock.png ({H} px high), {len(names)} pieces')
def load():
    """the pieces from the files alone"""
    im = np.array(Image.open(HERE+'/rock.png')); ht = np.array(Image.open(HERE+'/rock_height.png')); P = {}; L = []
    for l in open(HERE+'/rock.txt').read().split('\n\n')[0].split('\n'): L.append(l) if not l.startswith('  ') else L.__setitem__(-1, L[-1]+l)
    for l in L:
        n, x, y, w, h, *words = l.split(); x, y, w, h = int(x), int(y), int(w), int(h)
        for j in range(h):
            for i in range(w): s = np.s_[(y+j)*16:(y+j)*16+16, (x+i)*16:(x+i)*16+16]; P[n, i, j] = (im[s], ht[s])
    for l in L:
        n, x, y, w, h, *words = l.split()
        for q in words:
            if '=' in q: (i, j), s = map(int, q.split('=')[0].split(',')), q.split('=')[1].split(':'); a, b = map(int, s[1].split(',')); c = P[s[0], a, b]; P[n, i, j] = tuple(k[:, ::-1] for k in c) if s[-1] == 'm' else c
            elif q.endswith(':m'): P[n, 0, 0] = tuple(k[:, ::-1] for k in P[n, 0, 0])
    return P
TUFT = None
def stamp(im, z, L, P, oy=0, nudge=None, ox=0):
    """lays the cells on a ground picture; the grass on a slope gets the land's tufts where a whole one fits"""
    for (tx, ty), (n, cx, cy, m, lift, step) in L.c.items():
        a, h = [q[:, ::-1] if m else q for q in P[n, cx, cy]]; y, x = ty*16+oy, tx*16+ox+(nudge == n); t = max(0, -y); d = im[y+t:y+16, x:x+16]
        if d.size == 0 or y < 0: continue
        a, h = a[:d.shape[0], :d.shape[1]], h[:d.shape[0], :d.shape[1]]
        if TUFT is not None and (tx*7+ty*11+tx*ty*3) % 9 < 3 and d.shape == (16, 16):
            q = TUFT[:, ::-1] if ty % 2 else TUFT
            if ((a == 0) & (h[..., 3] > 0))[q > 0].all(): d[q > 0] = q[q > 0]
        d[a > 0] = a[a > 0]; k = h[..., 3] > 0; z[y:y+16, x:x+16][k] = (h[..., 0].astype(int)+16*lift+16*step*(h[..., 1] > 0))[k]
def whole(P, n): w, h = max(k[1] for k in P if k[0] == n)+1, max(k[2] for k in P if k[0] == n)+1; return [np.block([[P[n, i, j][q] if q == 0 else P[n, i, j][1][..., 0] for i in range(w)] for j in range(h)]) for q in (0, 1)]
# the check -----------------------------------------------------------------------------------------------------------------
def tools():
    """the drawing code of the pictures: for grass, road, trees and the hero"""
    global TUFT
    T = ROOT+'/agent/scratch/world/tiles'; sys.dont_write_bytecode = True; sys.path[:0] = [T, T+'/..']; os.makedirs(OUT, exist_ok=True); import high4, steps, ways3; TUFT = steps.P['tuftg']; return high4, steps, ways3
PICKS = ('rock-own', 'road-up-2', 'road-up-4', 'road-up-along', 'turn', 'tunnel')
def relay(P, nudge=None):
    """name -> (the picture laid again, the laid cells, their offset in px, its cut out of the whole picture)"""
    high4, steps, ways3 = tools(); keep = (ways3.into, ways3.beside, high4.lay_land, high4.portal, high4.Cam.solid, steps.cliff, ways3.scene_, high4.LAMP8); got = {}; R = {}; seen = []; W3 = ways3.W_, ways3.H_
    names = dict(root_a='root_long', root_b='root_short', ledge_moss='ledge', scree_rust='scree'); old = {k: steps.P[k] for k in names}
    for k, n in names.items(): a = whole(P, n)[0]; assert a.shape == old[k].shape and (a == old[k]).all(), n; steps.P[k] = a
    def scene2(a, b): q = keep[6](a, b); seen.append(q); return q
    def ground(v, pick):
        o = np.full(v.im.shape, C['lime'], np.uint8)
        for y in range(0, v.h, 16):
            for x in range(0, v.w, 16):
                s = np.s_[y:y+16, x:x+16]
                if v.S[s].any(): continue
                o[s] = pick(s)[s]
        return o
    def lay(v, pick, L, n): v.im = ground(v, pick); z = np.zeros(v.im.shape); stamp(v.im, z, L, P, 0, nudge); R[n] = (L, 0); return v, z
    def into(prof, *k, **kk): v = keep[0](prof, *k, **kk); a, b = seen[-1]; L = Lay(); h = len(prof); lay_cut(L, 7, 14, 5, h); walls(L, list(range(6-h))+list(range(14+h, 20)), 14-h, 14); v, z = lay(v, lambda s: b if v.T[s].any() else a, L, f'road-up-{h}'); high(v, z, f'road-up-{h}'); return v
    def high(v, z, n): k = (v.F | v.S); got[n] = int((np.abs(z-np.where(v.F, FACE(v), v.z))[k] > 1).sum()), int(k.sum())
    def FACE(v):                                                     # height of a face px: the ground under its column plus the rows up to it
        o = np.zeros(v.im.shape); 
        for y in range(v.h-2, -1, -1): o[y] = np.where(v.F[y], np.where(v.F[y+1], o[y+1]+1, np.floor(v.z[y+1])*(v.S | v.T)[y+1]+1), 0)
        return o
    def beside(*k, **kk): v = keep[1](*k, **kk); a, b = seen[-1]; L = Lay(); lay_along(L, 5, 6, 5, 4); walls(L, range(5), 2, 6); walls(L, range(13, 20), 10, 14); v, z = lay(v, lambda s: b if v.T[s].any() else a, L, 'road-up-along'); high(v, z, 'road-up-along'); return v
    def lay_land(W, H, low, high_, mid, regs):
        v = keep[2](W, H, low, high_, mid, regs); L = Lay()
        if len(regs) == 1: walls(L, range(24), 17, 25); n = 'tunnel'
        else: lay_turn(L, 8, 19, 5, 4); walls(L, range(8), 11, 19); walls(L, range(16, 29), 23, 27); walls(L, range(16, 29), 3, 7, 4); n = 'turn'
        v, z = lay(v, lambda s: (high_ if v.z[s].max() > 100 else mid) if v.T[s].any() else low, L, n); high(v, z, n); return v
    def solid_(s, fn, *k, **kk):
        if fn.__name__ == 'mound': s.kept = s.im.copy()
        return keep[4](s, fn, *k, **kk)
    def portal(v, cx, Y1, **kk):
        im = v.im.copy(); hole = keep[3](v, cx, Y1, **kk)
        if hasattr(v, 'kept'): v.im = v.kept; del v.kept; onto(v.im, whole(P, 'hill')[0], cx-96+(nudge == 'hill'), Y1-128-136)
        else: v.im = im
        sy = Y1-128 if Y1 == 288 else Y1; onto(v.im, whole(P, 'mouth')[0], cx-64+(nudge == 'mouth'), sy-88); return np.zeros_like(hole)
    def cliff(s, inside, h, *k, **kk):
        L = Lay(); lips = [max(y for y in range(14) if inside(x, y)) for x in range(21)]; lay_cliff(L, 2, lips, h); im = s.im; one = np.zeros_like(im); z = np.zeros(im.shape); stamp(one, z, L, P, 8, nudge, -32); top = np.cumsum(one > 0, 0) == 0; im[top] = C['green']; im[one > 0] = one[one > 0]; R['rock-own'] = (L, 8); return None, None
    ways3.into, ways3.beside, ways3.scene_, high4.scene_, high4.lay_land, high4.portal, high4.Cam.solid, steps.cliff, high4.LAMP8 = into, beside, scene2, scene2, lay_land, portal, solid_, cliff, high4.LAMP8*0
    im = {'rock-own': steps.scene('own').draw()}; ways3.W_, ways3.H_ = 320, 256; im['road-up-2'] = ways3.short().im; im['road-up-4'] = ways3.middle().im; im['road-up-along'] = ways3.along_way().im; im['turn'] = high4.whole('hairpin')[4:452, 32:416]; im['tunnel'] = high4.whole('tunnel')[-448:]
    ways3.into, ways3.beside, high4.lay_land, high4.portal, high4.Cam.solid, steps.cliff, ways3.scene_, high4.LAMP8 = keep; high4.scene_ = keep[6]; ways3.W_, ways3.H_ = W3
    for k in old: steps.P[k] = old[k]
    return im, R, got
def pick(n): a = np.array(Image.open(f'{ROOT}/agent/workfiles/art/picks/world-{n}.png').convert('RGB')).astype(int); return ((a[..., None, :]-PAL[None, None].astype(int))**2).sum(-1)[..., 1:].argmin(-1)+1
CUTAT = {'rock-own': (32, 0)}; CUTAT.update(turn=(32, 4), tunnel=(0, 16))
WHY = {'rock-own': ('face and bend_line: the lip now lies on a tile line as in the later pictures (here it ran mid tile), so the same rock sits 8 px off',
    'lip, foot and shade: as in the five later pictures: grass over an ink lip, his hatch at the foot, not the navy band', 'bend: the corner is one tile wide and the same everywhere'),
  'road-up-2': ('cut_way: the dots under a log had a period of 3 px, now they repeat with the log every 32 px', 'cut_right_lip, cut_left_lip, cut_left_foot_low: the first and the last column take the common piece'),
  'road-up-4': ('cut_way: as road-up-2', 'under, dark, lit: a tile that a slanted edge touches takes the one slant rock', 'cut_shade: a grass tuft of 16 px where the shade leaves room for it'),
  'road-up-along': ('along_north: this picture rounds the slope a px lower than the turn does; the set takes the turn', 'own_under, far_over: the one slant rock', 'along_way: the dots under a log'),
  'turn': ('the upper way is the lower one mirrored: its slanted rock, verges and shade are mirrored too', 'along_way: the dots under a log', 'shade: 5 px at the foot over the landing as everywhere, not 7'),
  'tunnel': ('mouth: one piece for both; the weathering of its top and the flecks of the floor were not the same in the two', )}
def check(nudge=None, say=True):
    im, R, got = relay(load(), nudge); tot = {}
    for n in PICKS:
        p = pick(n); d = im[n] != p; tot[n] = int(d.sum())
        if not say: continue
        L, oy = R[n]; ox, dy = CUTAT.get(n, (0, 0)); per = {}
        for y, x in zip(*np.nonzero(d)): k = L.c.get(((x+ox)//16, (y+dy-oy)//16), ('no piece',))[0]; per[k] = per.get(k, 0)+1
        print(f'{n}: {tot[n]} of {d.size} px differ', *[f'{k} {c}' for k, c in sorted(per.items(), key=lambda t: -t[1])]); print(*['   why '+w for w in WHY[n]], sep='\n'); print('   heights more than a px off:', '%d of %d' % got[n] if n in got else 'not compared, the picture has none')
        if n == 'rock-own':                                             # its rock lay 8 px off: moved back, is it the same rock?
            q = []
            for (tx, ty), v in L.c.items():
                x, y = tx*16-32, ty*16+oy
                if v[0] == 'face' and x < 320 and y+24 < 180: a = im[n][y:y+16, x:x+16]; q.append(min(int((a != p[y+t:y+t+16, x:x+16]).sum()) for t in (8, -8)))
            print(f'   {len(q)} face tiles against the picture 8 px up or down: {sum(k == 0 for k in q)} the same, {sum(q)} px differ in the rest, where roots, ledges, scree or an edge lie')
        Image.fromarray(PAL[im[n]]).save(f'{OUT}/{n}.png'); q = PAL[im[n]].copy(); q[~d] = q[~d]//3; q[d] = (255, 0, 255); Image.fromarray(q).save(f'{OUT}/{n}_differ.png')
    return tot
# a land by the rules alone -------------------------------------------------------------------------------------------------
def land(P, w, h, L, roads, seed=4):
    """grass and roads from the land set, then the cells; under a slope lies the plain ground. roads: (x0, y0, x1, y1) in tile borders"""
    high4, steps, ways3 = tools(); s = steps.Scene(w*16, h*16); inside = lambda x, y: any(a <= x <= c and b <= y <= d for a, b, c, d in roads); rg = np.random.default_rng(seed)
    s.lay('hatch', [(int(rg.integers(w)), int(rg.integers(h))) for _ in range(w*h//60)]); s.lay('fl0', [(int(rg.integers(w)), int(rg.integers(h))) for _ in range(w*h//200)]); s.ground('road', inside, seed, ('mid0', 'mid2'), .12); im = s.im[:h*16, :w*16].copy(); z = np.zeros(im.shape)
    for (tx, ty), c in L.c.items():
        a, q = P[c[:3]]
        if 0 <= tx < w and 0 <= ty < h and ((a == 0) & (q[..., 3] > 0)).any(): im[ty*16:ty*16+16, tx*16:tx*16+16] = C['lime']
    stamp(im, z, L, P); return im, z, steps
def dress(im, P, pts):
    for n, x, y, m in pts: a = whole(P, n)[0]; onto(im, a[:, ::-1] if m else a, x*16, y*16+(7 if n == 'scree' else 0))
def scene():
    P = load(); L = Lay(); lay_cliff(L, 0, [9, 9, 10, 10, 10, 8, 8, 8, 8, 8], 4); lay_cut(L, 14, 12, 5, 4); lay_cliff(L, 25, [8, 8, 8, 10, 10, 10, 9, 9, 8, 8, 8, 6, 6, 6, 7, 7], 4)
    lay_cliff(L, 0, [19, 19, 20, 20, 20], 2); lay_cut(L, 7, 22, 3, 2); lay_cliff(L, 14, [20, 20, 21, 21, 21, 20, 20, 20], 2); lay_along(L, 21, 22, 3, 2); lay_cliff(L, 25, [26, 26, 26, 27, 27, 25, 25, 25, 25, 26, 26, 26, 26, 26, 26, 26], 2)
    im, z, steps = land(P, 40, 30, L, [(15, -1, 19, 4), (15, 12, 19, 17), (8, 15, 19, 17), (8, 15, 10, 18), (8, 22, 10, 31), (8, 24, 21, 26), (25, 22, 31, 24), (29, 15, 31, 24), (19, 15, 31, 17)])
    dress(im, P, [('root_long', 0, 9, 0), ('root_short', 6, 8, 1), ('root_short', 26, 8, 0), ('root_long', 34, 8, 1), ('root_short', 37, 6, 0), ('ledge', 2, 12, 0), ('ledge', 28, 13, 1), ('ledge', 32, 10, 0), ('ledge', 37, 8, 1), ('scree', 6, 11, 0), ('scree', 28, 13, 1), ('scree', 18, 21, 0), ('root_short', 32, 25, 1), ('ledge', 25, 27, 0)]); save(im, 'scene', z)
    # every structure of the other sizes: a turn 3 and 3 high with a road of 3, the same the other way round, a cut 7 wide, a step deeper than high
    L = Lay(); lay_turn(L, 4, 17, 3, 3); walls(L, range(4), 11, 17); walls(L, range(10, 16), 20, 23); walls(L, range(10, 20), 5, 8, 3); M = turned(L, 0, 40); L.c.update({k: c for k, c in M.c.items() if k[0] > 19}); lay_cliff(L, 16, [20, 20, 23, 23, 19, 19, 19, 20, 20], 3)
    im, z, steps = land(P, 40, 30, L, [(-1, 19, 4, 21), (11, 10, 13, 18), (10, 10, 10, 12), (10, 16, 10, 18), (-1, 7, 4, 9), (36, 19, 41, 21), (27, 10, 29, 18), (30, 10, 30, 12), (30, 16, 30, 18), (36, 7, 41, 9)]); save(im, 'scene_turns', z)
    # the tunnel: the mouth in a face 6 high, the hill it comes out of, and the dark way between
    L = Lay(); lay_cliff(L, 0, [17, 17, 18, 18]+[17]*12+[16, 16, 16, 16, 17, 17, 17, 17, 17], 6); lay_inside(L, 28, 0, 28)
    im, z, steps = land(P, 40, 30, L, [(6, 23, 10, 31), (6, 12, 10, 15), (6, 13, 20, 15), (18, -1, 20, 15)]); im[:, 384:448] = C['ink']; im[:, 576:] = C['ink']; im[448:, 384:] = C['ink']
    for n, x, y in (('hill', 2, 4), ('mouth', 4, 7), ('mouth', 4, 18)): onto(im, whole(P, n)[0], x*16, y*16)
    save(im, 'scene_tunnel', z)
def save(im, n, z): Image.fromarray(PAL[im]).save(f'{OUT}/{n}.png'); Image.fromarray(np.clip(z, 0, 255).astype(np.uint8)).save(f'{OUT}/{n}_height.png'); print(n, im.shape)
if __name__ == '__main__':
    what = sys.argv[1] if len(sys.argv) > 1 else 'make'
    if what == 'make':
        cut_all(); [print('not the same everywhere:', *k, f'{len(v)} times, most {max(q[3] for q in v)} px') for k, v in ODD.items()]; write()
        if not os.path.isdir(ROOT+'/agent/scratch/world/tiles'): sys.exit('no agent/scratch/world/tiles: the files are written, the check is left out')
        a = check()
        for n in ('face', 'foot', 'own_lip_a', 'cut_way', 'mouth', 'hill'): b = check(n, False); print(f'{n} a px to the right:', *[f'{k} {b[k]-a[k]:+}' for k in a if b[k] != a[k]])
    else: scene()
