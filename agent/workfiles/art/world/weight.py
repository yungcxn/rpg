"""the weight set: what stands at both ends of the cable car. a stone block sinks in a shaft and pulls the cabin home.
python3 weight.py -> weight.png weight_height.png weight.txt, then the check: both accepted pictures laid again from
those files alone (cut/weight/). drawing code copied from agent/scratch/world/missing/station/station.py (idea b),
packing, reading and the files' checks are iron.py's."""
import os, sys
sys.dont_write_bytecode = True
import iron as K
from iron import *
from land import noise
K.SET = 'weight'; OUT = AGENT+'scratch/world/cut/weight/'; STATION = AGENT+'scratch/world/missing/station'
W, H = 320, 192

# helpers ---------------------------------------------------------------------------------------------------------
class Cam(K.Cam):
    def solid(s, parts, zmax=112, zmin=0, jump=4):
        """parts = (inside(x, Y, z), colour(x, Y, z)), the first one wins; may go below the ground"""
        def fn(x, Y, z):
            z = z+zmin; o = np.zeros(x.shape, int)
            for i, (f, _) in enumerate(parts): o[(o == 0) & f(x, Y, z)] = i+1
            return o
        def paint(m, x, Y, z):
            z = z+zmin; o = np.zeros(m.shape, int)
            for i, (_, p) in enumerate(parts): q = m == i+1; o[q] = np.broadcast_to(p(x, Y, z), m.shape)[q]
            return o
        super().solid(fn, zmax-zmin, paint, zmin, jump)
    def put(s, a, X, T, Y, bias=1.5):
        """a sprite in the upright plane Y, its corner at X, T; what is nearer hides it"""
        for j, i in zip(*np.nonzero(a)):
            if Y-(T+j) >= s.z[T+j, X+i]-bias: s.im[T+j, X+i] = a[j, i]; s.z[T+j, X+i] = Y-(T+j)
NZ = noise(400, 400, 9, 21)*.6+noise(400, 400, 5, 8)*.4
def box(x0, x1, Ya, Yb, z0, z1): return lambda x, Y, z: (x >= x0) & (x < x1) & (Y >= Ya) & (Y < Yb) & (z >= z0) & (z < z1)
def tube(a, b, r):
    """crisp bands along a round bar as the eye sees it"""
    ax, ay, bx, by = a[0], a[1]-a[2], b[0], b[1]-b[2]; L = np.hypot(bx-ax, by-ay)+1e-9; n = np.array([-(by-ay), bx-ax])/L; n = n if n @ (-.6, -.8) > 0 else -n
    def p(x, Y, z): q = ((x-ax)*n[0]+(Y-z-ay)*n[1])/r; o = np.full(x.shape, C['rust']); o[(q > .30) & (q < .88)] = C['orange']; o[q < -.35] = C['wine']; return o
    return tubes([[(*a, r), (*b, r)]]), p
FOOT = grid("..kkkkkkkkkk..\n.kyyyyyyyyyyk.\nkyyyyyyyyyyybk\nkyyyyyyyyyybbk\nkybbbbbbbbbbnk\nkybbbbbbbbbnnk\nkybbbbbbbbbnnk\nkkkkkkkkkkkkkk")
EYE = grid("..kkkkkk..\n.kooouuwk.\nkookkkkuwk\nkook..kuwk\nkook..kuwk\nkuukkkkuwk\nkkkkkkkkkk")
WATER = np.full((16, 16), C['blue']); WATER[5, 2:6] = WATER[12, 10:12] = C['sky']

# the parts, px in the picture ------------------------------------------------------------------------------------
BX, BY0, BY1, BW, KERB = 86, 99, 127, 23, 4                                         # the shaft: middle, its north and south edge, half its width
FX0, FX1, FY0, FY1, FZ = 53, 127, 92, 136, 82                                       # the frame: posts and beams, their height
SHR = 15; SHX, SHZ = BX+SHR, FZ+8                                                   # the wheel: radius, middle
WX, WY0, WY1, WH = 18, 105, 122, 36                                                 # the block: half its width, its north and south side, its height
def shaft(wet):
    v = Cam(W, H); x0, x1 = BX-BW, BX+BW; r = (v.xx >= x0) & (v.xx < x1) & (v.yy >= BY0) & (v.yy < BY1); dep = v.yy-BY0
    def st(x, Y, z): o = np.full(x.shape, C['blue']); u = z > KERB-1; o[u] = C['sky']; o[u & ((x < x0-5) | (Y < BY0-5))] = C['snow']; j = np.where((x > x0) & (x < x1), (x-x0) % 12 < 1, (Y-BY0) % 11 < 1); o[j & u] = C['blue']; o[~u & (((x-x0) % 12 < 1) | (z < 1))] = C['navy']; return o
    ring = lambda x, Y, z: (x >= x0-7) & (x < x1+7) & (Y >= BY0-7) & (Y < BY1+7) & ~((x >= x0) & (x < x1) & (Y >= BY0) & (Y < BY1)) & (z >= 0) & (z < KERB)
    v.solid([(ring, st)], 6); r &= v.z < KERB-1; t = v.im
    if not wet:
        n = (dep//8 % 2)*7; k = (dep//8*2+(v.xx-x0+n)//14) % 3 == 0; joint = (dep % 8 == 7) | ((v.xx-x0+n) % 14 == 0); wall = np.where(joint, C['ink'], np.where(k & (dep < 8), C['blue'], C['navy']))
        t[r] = np.where(dep < 13, wall, np.where((dep < 17) & ~joint & k, C['navy'], C['ink']))[r]
    else:
        w = r & (dep >= 8); t[r] = C['navy']; t[r & ((v.xx-x0) % 13 == 0)] = C['ink']; t[r & (dep > 5) & (NZ[3, v.xx] > .5)] = C['green']; t[w] = np.tile(WATER, (12, 20))[w]; t[r & (dep == 8)] = C['snow']
    v.z[r] = 0; t[r & (~shift(r, 1) | ~shift(r, 0, 1) | ~shift(r, 0, -1))] = C['ink']; return v
def block(wet):
    """its underside on the ground"""
    v = Cam(W, H); h, a, b = WH, BX-WX, BX+WX
    def p(x, Y, z):
        c = np.floor(z/12); u = x-a+(c % 2)*9; top_ = z > h-1; o = np.full(x.shape, C['blue']); k = (np.floor(u/18)*3+c*5) % 4; o[k == 0] = C['sky']; o[(z % 12 < 1) | (u % 18 < 1)] = C['navy']; o[x > b-4] = C['navy']; o[(x < a+1.5) & ~top_] = C['sky']; o[top_] = C['sky']; o[top_ & ((x < a+1.5) | (Y < WY0+1.5))] = C['snow']; o[(z > h-2) & ~top_] = C['snow']
        for q in (a+7, b-8): s = np.abs(x-q) < 2.6; o[s] = np.where(x < q-1.5, C['orange'], np.where(x < q+1.3, C['rust'], C['wine']))[s]; e = (np.abs(np.abs(x-q)-3.1) < .6); o[e] = C['ink']; o[s & ~top_ & (z % 12 > 5) & (z % 12 < 6.6) & (np.abs(x-q) < 1)] = C['sand']
        if wet:                                                                    # weed in clumps of uneven length, water still running off it
            n = NZ[7, np.clip(np.floor(x).astype(int)+40, 0, 399)]; e = 12-np.clip((n-.47)*90, 0, 14)+(np.floor(x) % 3 == 0)*2; g = ~top_ & (z < 12+np.floor(np.sin(np.floor(x)*.9)*1.4+.6)) & (z > e) & (n > .5); o[g] = C['green']; o[g & (z > 9.6) & (np.sin(np.floor(x)*.9) > -.3)] = C['lime']; o[g & (np.floor(x) % 4 == 1) & (z < 10)] = C['navy']; o[g & (x > b-5)] = C['navy']
        return o
    v.solid([(box(a, b, WY0, WY1, 0, h), p)], h+2); v.put(EYE, BX-5, 113-h-6, 114, 3); return v
def beam(x0, x1, Ya, Yb, z0, z1):
    """a square beam: its top is a broad lit face, its front a dark one"""
    long = Yb-Ya > x1-x0
    def p(x, Y, z):
        o = np.full(x.shape, C['orange']); up = z > z1-1; o[~up] = C['rust']; o[~up & (z < z0+1.5)] = C['wine']; e = np.floor(np.where(long, x-x0, Y-Ya)); o[up & (e == 0)] = C['sand']; o[up & (np.floor(np.where(long, Y-Ya, x-x0)) % 14 == 6) & (np.abs(e-(x1-x0 if long else Yb-Ya)/2) < 1)] = C['wine']; return o
    return box(x0, x1, Ya, Yb, z0, z1), p
def post(x, Y):
    def p(X, Y_, z): o = np.full(X.shape, C['rust']); o[X < x-1.5] = C['orange']; o[X > x+1] = C['wine']; return o
    return box(x-3, x+3, Y-2, Y+2, 4, FZ), p
def frame():
    v = Cam(W, H)
    for x in (FX0, FX1, FX1+46): v.put(FOOT, x-7, FY1-5, FY1+3)
    v.solid([post(FX0, FY1), post(FX1, FY1), tube((FX1+45, FY1, 5), (FX1+3, FY1, FZ-4), 2.4)], FZ+2); return v
def beams():
    v = Cam(W, H); v.solid([beam(FX0-4, FX0+4, FY0-3, FY1+3, FZ, FZ+5), beam(FX1-4, FX1+4, FY0-3, FY1+3, FZ, FZ+5), beam(FX0+4, FX1-4, 123, 127, FZ, FZ+4)], FZ+6, FZ-2); return v
def bearing():
    v = Cam(W, H); x0, x1, z1 = SHX-2.5, SHX+2.5, SHZ-3
    def p(x, Y, z): o = np.full(x.shape, C['blue']); o[x < x0+1.2] = C['sky']; o[x > x1-3] = C['navy']; o[z > z1-1] = C['sky']; return o
    v.solid([(box(x0, x1, 122, 125, FZ+4, z1), p)], SHZ, FZ+2); return v
def wheel(a):
    """one drum with a groove for each cable; six spokes over a dark disc"""
    v = Cam(W, H); Ya, Yb = 107, 121
    def w(x, Y, z): return (Y >= Ya) & (Y < Yb) & (np.hypot(x-SHX, z-SHZ) < SHR)
    def p(x, Y, z):
        d = np.hypot(x-SHX, z-SHZ); t = np.arctan2(z-SHZ, x-SHX); o = np.full(x.shape, C['red']); f = Y > Yb-1; o[~f] = np.where(t > 1.9, C['orange'], np.where(t > .9, C['red'], C['wine']))[~f]; gr = ~f & np.isin(np.floor(Y), (109, 111, 117, 119)); o[gr] = C['wine']
        o[f] = C['red']; o[f & (d > SHR-1.6) & (np.cos(t-2.2) > .1)] = C['orange']; o[f & (d <= SHR-3.6)] = C['wine']; q = np.abs(np.sin((t-a)*1.5))/1.5*d; s = f & (d <= SHR-3.6) & (q < 1.5) & (np.cos((t-a)*3) > 0); o[s] = np.where(np.cos(t-2.2) > -.2, C['orange'], C['rust'])[s]; o[f & (d < 4.2)] = C['navy']; o[f & (d < 3.2)] = C['sky']; o[f & (d < 1.6)] = C['blue']; return o
    v.solid([(w, p)], SHZ+SHR+2, SHZ-SHR-2, jump=6); return v

# the pieces ------------------------------------------------------------------------------------------------------
TURNS = 4                                                                           # drawings a third of a turn, then it looks the same
DRAW = dict(shaft=lambda: shaft(False), shaft_wet=lambda: shaft(True), frame=frame, beams=beams, bearing=bearing, block=lambda: block(False), block_wet=lambda: block(True),
            **{f'wheel{i}': (lambda i=i: wheel(i*TAU/3/TURNS)) for i in range(TURNS)})
WORDS = dict(frame=('swap orange=rust rust=wine wine=navy',), shaft=('flat in the ground',), shaft_wet=('flat in the ground',))
def cells(a, ox, oy):
    a = np.pad(a, ((16-oy, 16), (16-ox, 16))); h, w = (n//16*16 for n in a.shape); return [t for y in range(0, h, 16) for x in range(0, w, 16) if (t := a[y:y+16, x:x+16]).any()]
def corners():
    """a part stands at any px, so each is cut at the corner that needs the fewest tiles the set has not got yet"""
    key = lambda t: min(t.tobytes(), t[:, ::-1].tobytes()); have, o = set(), {}
    for n, fn in DRAW.items():
        v = fn(); new = {(x, y): {key(t) for t in cells(v.im, x, y)}-have for y in range(16) for x in range(16)}; best = min(new, key=lambda q: (len(new[q]), len(cells(v.im, *q)), q)); have |= new[best]; o[n] = (v, *best)
    return o
CUT = corners()
def parts(): return [(n, v.im, np.maximum(v.z, 0)*(v.im > 0), 0, 0, x, y, ('once', *(w for w in WORDS.get(n, ()) if w.startswith('swap')))) for n, (v, x, y) in CUT.items()]
def corner(n):
    """px in the picture where the piece's tiles begin"""
    v, x, y = CUT[n]; ys, xs = np.nonzero(v.im); return (xs.min()-x)//16*16+x, (ys.min()-y)//16*16+y
AT = lambda n: '%s %d %d' % (n, corner(n)[0]-BX, corner(n)[1]-BY1)
HEAD = """weight: what stands at both ends of the cable car.
made by weight.py, never by hand. read a line as in land.txt: name tx ty w h, then words two spaces
apart; a line that starts blank goes on. words here, as in iron.txt:
  stands r       the row of the piece its feet are on. weight_height.png: px over the ground there
  once           no part of it repeats
  cell x y mirror [piece] X Y   that tile is empty in weight.png: it is tile X Y of the same
                 piece, or of the named one, mirrored (same = as it is)
  box x y w h    the art's own px inside its tiles
  swap a=b ..    another paint, all swaps at once; the build makes it
  lay <thing>    piece x y in px, not in tiles as in iron.txt: a part is cut where it needs the
                 fewest tiles, so parts lie off each other's grid
Not tiles but code: ropes, cables, shades. their numbers stand below, in px, rows counted down.
""".split('\n')
assert len(HEAD) == 13; K.TEXT = '\n'.join(HEAD)+f"""

the weight: one at each end of the cable, at any px. corner: the shaft's middle on its front edge.
  lay px, a piece's tiles begin there: x right, y down from the corner
@at
  order  shade, shaft, frame (its back pair: {FY1-FY0} px higher, swap orange=rust rust=wine
         wine=navy), block, back beam (the beam across alone, of beams, 22 px higher), rope, wheel,
         frame, beams, bearing, stones, cables, cabin
  high   shaft and block. beach: shaft_wet and block_wet, the water begins at row -{BY1-BY0-8}
  block  drawn with its underside on the ground. u = px the cabin is away from this end: the block
         hangs {WH-13} - u px lower. cut at row -{KERB+1}, the shaft's front edge, never beside the shaft
  wheel  wheel0 to wheel{TURNS-1} are a third of a turn, then it looks the same: turned by u / {SHR} the
         way the cable runs, a drawing every {SHR*TAU/3/TURNS:.1f} px of u
  rope   ink, 2 px wide, from the block's eye straight up to the wheel, column 0 and 1
  cables two, ink, 1 px, from the wheel's top: column {SHX-BX}, rows {110-SHZ-SHR-BY1} and {118-SHZ-SHR-BY1}, down round its
         left side in the drum's grooves, and right to the next pillar's arms, sag as in iron.txt
  cabin  stops {220-BX} px right of the corner, under the upper cable. u moves cabin, block, wheel
  shade  every post, beam and strut throws a bar 30 px right and 12 down: grass by hatch, sand to
         orange
@piece {' '.join(DRAW)}"""
def at_lines():
    q, o = [AT(n) for n in DRAW], ['lay weight']
    for w in q:
        if len(o[-1])+2+len(w) > 100: o.append('     '+w)
        else: o[-1] += '  '+w
    return '\n'.join(o)
K.TEXT = K.TEXT.replace('@at', at_lines()); K.parts = parts; K.GROUPS = K.STEPS = K.FEET = {}

# the check: both accepted pictures laid again from the files alone -------------------------------------------------
def lay(v, kit, u, wet):
    """by weight.txt's rules, onto a picture that has its shade"""
    at = kit.lays['weight']
    def on(n, dx=0, dy=0, swap='', keep=None):
        a = kit.art(n, swap); x, y = BX+at[n][0]+dx, BY1+at[n][1]+dy
        for j, i in zip(*np.nonzero(a)):
            if keep is None or keep(y+j, x+i): v.im[y+j, x+i] = a[j, i]; v.z[y+j, x+i] = max(0, kit.z[n][j, i])
    w = '_wet' if wet else ''; far = 'orange=rust rust=wine wine=navy'; drop = WH-13-u; on('shaft'+w); on('frame', 0, FY0-FY1, far); on('block'+w, 0, drop, keep=lambda r, c: r < BY1-KERB-1)
    on('beams', 0, -22, keep=lambda r, c: FX0+4 <= c < FX1-4 and r >= 101-FZ-5); top = 114-WH-7+drop
    v.im[SHZ and 114-SHZ:top, BX:BX+2] = C['ink']; on(f'wheel{round(-u/SHR/(TAU/3/TURNS)) % TURNS}'); on('frame'); on('beams'); on('bearing')
def check_weight(kit):
    os.makedirs(OUT, exist_ok=True); sys.path.insert(0, STATION); own = {n: sys.modules.pop(n) for n in ('iron', 'land')}; import station as S; sys.modules.update(own)  # tiles/ has an iron.py too
    for place, name in (('top', 'high'), ('low', 'beach')):
        f = 12; want = np.array(Image.open(PICKS % f'weight-{name}').convert('RGB')); v = (S.top if place == 'top' else S.low)(f); S.ground_shade(v, S.frame_shade(v)); u = S.out(f) if place == 'top' else S.away(f)
        lay(v, kit, u, place == 'low'); q0, q1 = S.FAR[place]; A, B_ = (SHX, 110, SHZ+SHR), (SHX, 118, SHZ+SHR)
        for Y in (110, 118): S.draw(v, [(SHX-SHR*np.sin(t), Y+.9-SHZ-SHR*np.cos(t), SHZ+SHR*np.cos(t)) for t in np.linspace(0, 1.45, 200)], bias=99); S.rope(v, (SHX, Y, SHZ+SHR), (SHX+1, Y, SHZ+SHR), bias=99)
        if place == 'low': S.stones(v, ((44, 150, 3, 0), (140, 148, 4, 1), (153, 142, 2, 0)))
        S.cabin_shade(v, S.DOCK+u, place); S.rope(v, A, q0, 3); S.rope(v, B_, q1, 3); S.hang(v, place, A, q0, f); v.hero(*((200, 143) if place == 'top' else S.HERO_LOW['b']))
        if place == 'low': S.gull(v, 284, 146, f)
        got = PAL[v.im[:180]]; bad = (got != want).any(2); ys, xs = np.nonzero(bad); Image.fromarray(got).save(OUT+name+'.png'); d = got.copy(); d[bad] = (255, 0, 255); Image.fromarray(d).save(OUT+name+'_diff.png')
        drum = np.hypot(xs+.5-SHX, 121-ys-.5-SHZ) < SHR-3; print(name, 'px that differ', len(ys), 'of them in the wheel, its turn in steps', int(drum.sum()), 'box', (xs.min(), ys.min(), xs.max(), ys.max()) if len(ys) else '')
if __name__ == '__main__':
    n, _ = K.build(); kit = K.Kit(); print('tiles %d, equal but for their colours %d' % K.sound(kit))
    if os.path.isdir(STATION): check_weight(kit)
    else: print('no scratch folder: the land under the pictures is missing, they are not laid')
