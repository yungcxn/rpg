"""the ends set: the hollow giant (both ways into a giant wood) and the sea wall's two buried ends.
python3 ends.py -> ends.png ends_height.png ends.txt, then the check: the five accepted pictures laid again from those
files (cut/ends/). drawing code copied from agent/scratch/world/ends/{dark,wall}; packing and reading are iron.py's."""
import os, sys
sys.dont_write_bytecode = True
import iron as K
from iron import *
import land as L
from land import noise
K.SET = 'ends'; OUT = AGENT+'scratch/world/cut/ends/'; ENDS = AGENT+'scratch/world/ends/'

# a trunk that lies on the ground, seen by the land's one camera: x, y, height z shows at x, y - z ----------------
R, IN, ZC = 44, 36, 18                                                              # outer and inner radius, height of the axis
TOP = ZC+R; HALF = (IN*IN-ZC*ZC)**.5                                                # half the way inside
CX, UP, DOWN_Y = 160, 108, 150                                                      # where the pictures have it: middle, the ring's foot, the lying end
MID = L.Set().p['mid_red']; EDGE = [(np.flatnonzero(r > 1)[0], np.flatnonzero(r > 1)[-1]) for r in MID]
GRAIN = noise(400, 200, 5, 2)
# part colours, so that each wood paints bark, bare wood and the moss's edge apart
WOOD = np.arange(16, dtype=np.uint8); WOOD[C['orange']], WOOD[C['rust']] = C['red'], C['purple']; RIM = int(C['blue'])
def skin_row(dx, y): return int(np.floor(y-ZC-max(R*R-dx*dx, 0)**.5))
def log_():
    """48 px of the trunk behind the ring, cut straight 18 px over the ring's foot"""
    a, z = blank(320, 240), np.zeros((240, 320))
    for dx in range(-R, R+1):
        for y in range(0, 300):
            r = skin_row(dx, y)
            if not UP-ZC-48 <= r < UP-ZC: continue
            lo, hi = EDGE[y % 48]; c = MID[y % 48, int(round(lo+(dx+R-1)*(hi-lo)/(2*R-2)))]
            a[r, CX+dx] = C['ink'] if abs(dx) == R else c or C['ink']; z[r, CX+dx] = y-r
    return a, z
END = -54                                                                            # where a trunk ends that lies in the open, in the picture's rows
def log_end():
    """its far end, torn, from behind: a band of bare wood over the arch. four tiles that go on in log"""
    a, z, up, last = blank(320, 240), np.zeros((240, 320)), 160, UP-ZC-144
    for dx in range(-R+1, R):
        x = CX+dx+.5; torn = 2.5*GRAIN[60, CX+dx-100]*np.sin(x*.9)
        for y in range(END-4, 100):
            r = skin_row(dx, y); q = y-END; k = q+1.5*np.sin(x*.8)
            if q+torn < 0 or r >= last: continue
            lo, hi = EDGE[y % 48]; c = MID[y % 48, int(round(lo+(dx+R-1)*(hi-lo)/(2*R-2)))] or C['ink']
            if k < 8+3*np.sin(x*.45): c = C['sand'] if k < 3 and dx <= 24 else WOOD[C['orange']] if k < 6.5 else WOOD[C['rust']]; c = WOOD[C['rust']] if np.arctan2(y-r-ZC, dx)*21 % 5 < .8 and k > 1 else c
            a[r+up, CX+dx] = c; z[r+up, CX+dx] = y-r
    e = grow(a > 0) & (a == 0); e[last+up:] = False; a[e] = C['ink']; return a, np.where(e, np.roll(z, -1, 0), z)
def runner(dx, y):
    wide = 12+4*np.sin(y/11.+1)+2*np.sin(y/4.7)+3*(GRAIN[int(y) % 400, 90]-.5)
    mid = 7-5*np.sin(y/27.)
    if y < 49:                                                                      # over the picture it tears off to one side
        q = 49-y; wide = wide*max(0, 1-(q/42)**2.2)+1.6*np.sin(y/2.9)*min(1, q/9); mid += .004*q*q+1.2*np.sin(y/5.3)*min(1, q/9)
    return wide > 4*(y >= 49)+2*(y < 49) and abs(dx+mid) < wide
def moss_up():
    a, z, up = blank(320, 240), np.zeros((240, 320)), 60
    for dx in range(-R+1, R):
        for y in range(0, UP):
            if not runner(dx, y): continue
            r = skin_row(dx, y)
            if r >= UP-ZC: continue
            c = 'lime' if not runner(dx-2, y) or not runner(dx, y-2) or (y*5+dx*3) % 23 in (0, 8) and GRAIN[int(y) % 400, int(dx+60)] > .45 else 'green'
            a[r+up, CX+dx] = RIM if not runner(dx+1, y) or not runner(dx, y+1) else C[c]; z[r+up, CX+dx] = y-r
    return a, z
SPIKES, BITES = ((1.12, 5, 60), (1.36, 3, 40), (1.95, 6, 70), (2.2, 3, 40)), ((.78, .10, 5), (.93, .06, 3), (2.62, .08, 4))
def ring():
    """the torn end that looks at him, upright over row UP"""
    a = blank(320, 240); tear = np.repeat(np.random.default_rng(4).integers(-1, 3, 40), 6)
    for z in range(0, TOP+3):
        for dx in range(-R-2, R+3):
            d, t = np.hypot(dx, z-ZC), np.arctan2(z-ZC, dx); k = int((t+np.pi)/TAU*239)
            outer = R+min(tear[k], 1)-sum(b for g, w, b in BITES if abs(t-g) < w*(d-IN)/6)
            inner = IN+tear[(k+77) % 240]*.6-.6-sum(max(0, n-abs(t-g)*w) for g, n, w in SPIKES)
            if not inner <= d <= outer: continue
            sun = -dx*.55+(z-ZC)*.83
            if d > R-2: a[UP-z, CX+dx] = C['orange' if sun > 18 else 'rust' if sun > -8 else 'wine']; continue
            c = 'orange' if abs(d-IN-3) < .6 else 'sand'; c = {'orange': 'rust', 'sand': 'orange'}[c] if sun < -6 else c; a[UP-z, CX+dx] = WOOD[C[c]]
    for t in (.35, .9, 1.35, 2.0, 2.5, 3.0):
        for d in np.arange(IN-1, R-2-2*(t % .5), .5):
            x, y = int(round(CX+np.cos(t)*d)), int(round(UP-ZC-np.sin(t)*d))
            if a[y, x]: a[y, x] = WOOD[C['rust']]
    m = a > 0; m &= sum(np.roll(m, k, ax).astype(int) for k in (1, -1) for ax in (0, 1)) > 1; e = grow(m) & ~m; e[UP+1:] = False
    a = np.where(m, a, 0).astype(np.uint8); a[e] = C['ink']; yy, xx = np.mgrid[0:240, 0:320]; d = np.hypot(xx-CX, UP-yy-ZC)
    a[(a == 0) & (d > IN+3) & (d <= R) & (yy <= UP-ZC) & (yy >= UP-ZC-np.sqrt(np.maximum(R*R-(xx-CX)**2, 0)))] = C['sand']; return a, upright(a, UP)   # bare wood in the bites

# the road into the dark: every step comes in over 7 px of hatch ---------------------------------------------------
YY, XX = np.mgrid[0:240, 0:320]; SOFT = noise(400, 400, 22, 12)[:240, :320]
NIGHT = np.array([C[n] for n in ('sand', 'orange', 'rust', 'wine', 'ink')], np.uint8)
def levels(d, at):
    e, x, o = np.floor(d+(SOFT-.5)*10).astype(int), XX, np.zeros(d.shape, int)
    for t in at: k = e-t; o += np.select([k < 0, k == 0, k == 1, k == 2, k == 3, k < 6, k == 6], [0, x % 4 == 3, x % 4 == 0, x % 2, ~np.isin(x % 12, (0, 4, 5, 8, 9)), x % 4 != 2, x % 4 != 0], 1).astype(int)
    return o
def inside():
    """the floor seen through the ring, ink beside it"""
    dx, z = XX-CX, UP-YY; hole = (np.hypot(dx, z-ZC) < IN+2) & (z >= 0); way = hole & (abs(dx) < HALF-z*.05)
    a = np.where(hole, C['ink'], 0).astype(np.uint8); a[way] = NIGHT[levels(z+2.-(31-abs(dx))*.12, (0, 13, 28, 42))][way]; return a, a*0
def dusk():
    """the road before the lying trunk: only the px that are darker than the road"""
    dx = XX-CX; top = DOWN_Y-ZC-np.sqrt(np.maximum(R*R-dx*dx, 0)); lv = levels(YY-top+26+5*(SOFT-.5), (0, 9, 18, 25)); m = (lv > 0) & (dx >= -40) & (dx < 40) & (YY < top+2)
    return np.where(m, NIGHT[lv], 0).astype(np.uint8), blank(320, 240)*0

# the lying trunk, from behind and above --------------------------------------------------------------------------
N1, N2 = noise(500, 300, 5, 31), noise(500, 300, 13, 32)
def bark_round(dx, along):
    """light falls off to both sides, cracks and moss go round it and so bend over it"""
    t = np.array([C[n] for n in 'sand orange rust wine navy ink'.split()]); n = np.clip(dx/R, -1, 1); arc = np.arcsin(n)*44+100
    a, y = np.clip(arc, 0, 299).astype(int), np.clip(along, 0, 499).astype(int); lum = np.sqrt(1-n*n)*.9-n*.32+(N1[y, a]-.5)*.10
    tone = np.select([lum > .93, lum > .55, lum > .28], [1, 2, 3], 4); wob = arc+3.2*np.sin(along*.10+arc*.05)+1.6*np.sin(along*.23+1)
    groove = (wob % 13 < 1.5) & (N2[y, a] > .34); beside = ((wob-1.5) % 13 < 1.2) & (N2[y, a] > .5) & (lum > .5)
    tone = np.where(beside, np.maximum(tone-1, 1), tone); tone = np.where(groove, np.minimum(tone+2, 5), tone)
    for at, lo, hi in ((17, 112, 146), (52, 58, 96), (56, 118, 150), (78, 100, 140), (104, 50, 84)):
        bend = at+1.2*np.sin(arc*.16+at); on = (arc > lo) & (arc < hi)
        tone = np.where(on & (abs(along-bend) < .8), np.where(lum > .55, 3, 4), tone); tone = np.where(on & (abs(along-bend-1.5) < .6) & (lum > .6), 1, tone)
    c = t[tone]
    for at, wide, lo, hi in ((34, 8, 26, 150), (92, 7, 26, 96), (128, 9, 80, 172)):
        half = wide*(1-abs((arc-(lo+hi)/2)/((hi-lo)/2))**5)+5*(N1[y, a]-.5)+7*(N2[y, a]-.5); d = half-abs(along-at-5*np.sin(arc*.06)); m = (d > 0) & (arc > lo) & (arc < hi)
        k = np.where(d < 1.3, np.where(along < at, C['lime'], RIM), np.where((a*3+y*5) % 23 < 2, C['lime'], np.where(lum < .38, RIM, C['green']))); c = np.where(m, k, c)
    return c
CUT = DOWN_Y-TOP-4+160                                                               # ten tiles of it are drawn
def lying():
    v = Cam(320, CUT)
    def fn(x, Y, z): dx = x-CX; q = Y-DOWN_Y+2.5*N2[60, np.clip(x, 0, 299).astype(int)]*np.sin(x*.9); return ((q >= 0) & (np.hypot(dx, z-ZC) < R) & (np.hypot(dx, z-ZC) >= IN)).astype(int)
    def paint(m, x, Y, z):
        q, dx = Y-DOWN_Y, x-CX; c = bark_round(dx, q); k = q+1.5*np.sin(x*.8); t = np.arctan2(z-ZC, dx); s, o, r = C['sand'], int(WOOD[C['orange']]), int(WOOD[C['rust']])
        band = np.select([k < 3, k < 6.5], [s, o], r); band = np.where((dx > 24) & (band == s), o, band); band = np.where((t*21 % 5 < .8) & (k > 1), r, band); return np.where(k < 8+3*np.sin(x*.45), band, c)
    v.solid(fn, 100, paint); return v.im, np.maximum(v.z, 0)*(v.im > 0)

# the sea wall under a dune -----------------------------------------------------------------------------------------
def drift():
    """ground run over the wall: its foot at the left, over the lip at the right, ink on the stones along it"""
    X = np.arange(112); t = np.clip((X-6)/92, 0, 1); wob = np.round(1.1*np.sin(X*.55)+.9*np.sin(X*.23)).astype(int)
    d = np.where(X >= 98, 32, 28*t*t*(3-2*t)+wob*((X > 10) & (X < 98))); r = np.arange(32)[:, None]; m = (32-r <= d[None]) & (X > 6)
    a = blank(112, 32); a[m] = C['sand']; p = np.pad(m, 1, mode='edge'); o = grow(p)[1:-1, 1:-1] & ~m; o[:7] = False; a[o] = C['ink']; a[m & grow(~p)[1:-1, 1:-1] & (X < 97)] = C['orange']
    out = 8+X*.36; low = np.maximum(0, (r-32+d)/(1+d/out)); return a, np.where(m, np.clip(d*(1-low/out), 0, 32), 0)+(a == C['ink'])*np.maximum(31-r, 0)
TUFT = grid(""".l...l...
.g.l.g..l
.gl..gl.g
..g.lg.g.
l.gg.g.g.
.g.ggggg.
..ggggg..""")
FOOT_ = 96
def dune_line(x0, x1, h):
    """a dune's own height line, as it runs in the picture"""
    a = blank(320, 240); x = np.arange(320); t = np.clip((x-104)/92, 0, 1); d = np.where(x > 196, 28, 28*t*t*(3-2*t)); toe = np.where(x/16 < 7, 5.5, 6+3*np.sin(np.clip((x/16-7)/9, 0, 1)*1.57)+.2*np.sin(x/16*1.1))*16-6
    for X in range(x0, x1): a[int(round(FOOT_+(toe[X]-FOOT_)*(1-h/d[X])-h+1.3*np.sin(X*.16+h))), X] = C['orange']
    return a
LINES = dict(dune_steep=(149, 175, 7), dune_slope=(160, 186, 14), dune_bend=(252, 278, 14), dune_flat=(206, 232, 14))

# the pieces ------------------------------------------------------------------------------------------------------
SWAPS = dict(up=('orange=blue rust=navy wine=navy navy=ink red=orange purple=rust blue=ink', 'orange=rust rust=wine wine=navy navy=wine red=orange purple=rust green=pink lime=peach blue=purple'),
             down=('orange=blue rust=navy wine=navy navy=ink red=orange purple=rust blue=ink', 'orange=rust rust=wine wine=navy red=orange purple=rust green=pink lime=peach blue=purple'))
RED = 'red=orange purple=rust blue=navy'
def used(swap, a): return ' '.join(p for p in swap.split() if (a == C[p.split('=')[0]]).any())
def parts():
    o = []
    def add(n, az, gx, gy, *words): o.append((n, az[0], az[1], 0, 0, gx, gy, words))
    for n, fn, gx, gy, k, w in (('ring', ring, 2, 13, 'up', 'once'), ('log', log_, 0, (UP-ZC) % 16, 'up', 'repeat_y'), ('log_moss', moss_up, 10, 13, 'up', 'once'), ('log_end', log_end, 4, 10, 'up', 'once'), ('trunk', lying, 2, CUT % 16, 'down', 'once')):
        a, z = fn(); L_ = [used(s, a) for s in (RED, *SWAPS[k])]; add(n, (a, z), gx, gy, w, *(f'{m} {s}' for m, s in zip(('red', 'dark', 'pink'), L_) if s))
    add('inside', inside(), 9, 13, 'once'); add('dusk', dusk(), 8, (DOWN_Y-ZC) % 16, 'once'); add('drift', drift(), 9, 0, 'once', 'mirror', 'swap sand=lime orange=green')
    add('tuft', (TUFT, TUFT*0), 0, 0, 'mirror')
    for n, q in LINES.items(): a = dune_line(*q); ys, xs = np.nonzero(a); add(n, (a, a*0), xs.min() % 16, ys.min() % 16, 'mirror')
    return o

# the text. every piece's first px in its picture gives where it is laid ---------------------------------------------
def first(n):
    """px in its picture where the piece's tiles begin"""
    a, gx, gy = next((q[1], q[5], q[6]) for q in PARTS if q[0] == n); ys, xs = np.nonzero(a); return (xs.min()-gx)//16*16+gx, (ys.min()-gy)//16*16+gy
PARTS = parts(); K.parts = lambda: PARTS; K.GROUPS = K.STEPS = K.FEET = {}
def at(names, X, Y, up=()): return '  '.join('%s %d %d' % (n, first(n)[0]-X, first(n)[1]-Y-dict(up).get(n, 0)) for n in names)
HEAD = """ends: the hollow giant, the way into a giant wood, and where the sea wall is buried.
made by ends.py, never by hand. read a line as in land.txt: name tx ty w h, then words two spaces
apart; a line that starts blank goes on. words here, as in iron.txt:
  stands r       the row of the piece its feet are on. ends_height.png: px over the ground there
  once, repeat_y whether it is laid again and again upward
  mirror         laid both ways round
  cell x y mirror [piece] X Y   that tile is empty in ends.png: it is tile X Y of the same
                 piece, or of the named one, mirrored (same = as it is)
  box x y w h    the art's own px inside its tiles
  red, dark, pink a=b ..   the wood's paint, all swaps at once; no wood shows it unpainted: red,
                 purple and blue stand for bare wood lit, bare wood dark and the moss's edge
  lay <thing>    piece x y in px, x right, y down from the corner; parts lie off each other's grid
""".split('\n')
assert len(HEAD) == 13
K.TEXT = '\n'.join(HEAD)+f"""

up into the hollow giant: the road runs north into the ring. corner: the ring's middle, its foot row
lay up  {at(('log', 'log_moss', 'log_end'), CX, UP, dict(log_moss=60, log_end=160).items())}
     {at(('ring', 'inside'), CX, UP)}
  order  road, shade, inside, him while he is in it, log, log_moss, ring, him before the foot row
  log    again every 48 px to the top of the view. log_moss once; again from 160 px higher. at the
         turn it lies in the open: log three times, then log_end, its ground {UP-END} px long
  road   sand under the ring, 80 px wide, its middle in the corner's column
  inside no ground: the ring's sides stop him, 31 px left and right of the middle. behind him the
         picture darkens with his way: a step at 6, 16 and 26 px, then the link
  shade  beside the log, on its right, from 40 px to 51 + 0 .. 6: a step and a half of land dark
  round it  as in the picture hollow-up: the row of far giants behind, their feet 4 tiles or more
         over the foot row, one near giant on each side, 9 tiles off. nothing of the inside shows
@piece ring log log_moss log_end inside

down into it: he comes from the north, goes in under the edge. corner: the trunk's middle, the row
  its end stands on
lay down  {at(('dusk', 'trunk'), CX, DOWN_Y)}
  order  road, dusk, him, trunk (it covers him from its edge on: its heights say where)
  dusk   on the road only, 80 px wide; grass beside it stays
  trunk  ten tiles are drawn, {CUT-DOWN_Y} px south of the corner. he is hidden whole once his feet are {TOP-31} px
         north of it; the widest view ends 120 px south of him, so its cut end never shows
@piece dusk trunk

where which: the ring wherever the road enters to the north. inside a giant wood, where it leaves to
  the south, the lying trunk. outside, on a giant wood's north rim, the turn (hollow-turn): the road
  passes the ring on its open side, bends below it and enters to the north, 128 px from middle to
  middle. a giant hides all land north of its foot, to the top of the view: so where he can walk
  north of a giant wood own trees with cool crowns stand first, 9 rows deep (map wood_night: land
  c_his, cool), the ground dark, by hatch, from 54 px under the ring's foot row on
in map.png: hollow = the floor he walks on, log = solid; which end stands where: map_links.txt

the sea wall's end: iron's bank runs in under the drift, any column. corner: the wall's foot
  row, the drift's right end. bank stops 14 px left of it; from there on the dune is the ground
lay buried  {at(('drift',), 112, 32)}
  dune   sand all round, flat before the toe; its lines lie loose, 30 to 45 px apart, steep ones
         near the wall, flat ones away from it, never across a tuft
  grass  the river's end: drift mirrored and swapped, lawn all round, no lines
  jog    where the wall steps a tile south: ink, 1 px, all 28 rows of the nearer wall's right end
@piece {' '.join(['drift', 'tuft', *LINES])}"""

# the check ---------------------------------------------------------------------------------------------------------
def scratch(where, name):
    """a drawing script of the pictures, with its own base.py"""
    import importlib; sys.modules.pop('base', None); sys.path.insert(0, ENDS+where); here = os.getcwd(); own = {n: sys.modules.pop(n, None) for n in ('land', 'iron')}
    try: return importlib.import_module(name)
    finally: sys.path.remove(ENDS+where); os.chdir(here); sys.modules.update({n: m for n, m in own.items() if m})
def put(im, kit, thing, n, X, Y, swap='', up=0, rows=None):
    x, y = kit.lays[thing][n]; onto(im, kit.art(n, swap), X+x, Y+y-up)
def up_into(kit, X, Y, wood, h=196, w=336, open_=False):
    """by ends.txt's rules: the hollow giant with its foot row Y, the floor under it"""
    im = blank(w, h); s = lambda n: kit.paint[n].get(wood, '')
    for k in range(3 if open_ else -(-Y//48)): put(im, kit, 'up', 'log', X, Y, s('log'), 48*k)
    if open_: put(im, kit, 'up', 'log_end', X, Y, s('log_end'))
    put(im, kit, 'up', 'log_moss', X, Y, s('log_moss')); put(im, kit, 'up', 'inside', X, Y); put(im, kit, 'up', 'ring', X, Y, s('ring')); return im
def paints(kit):
    kit.paint = {}; name = None
    for l in open(HERE+'ends.txt').read().split('\n')[14:]:
        if not l.startswith(' ') and len(l.split()) > 4 and all(c.isdigit() for c in l.split()[1:5]): name = l.split()[0]; kit.paint[name] = {}
        elif not l.startswith('     '): name = None
        if name:
            for q in (w.strip() for w in l.split('  ')):
                if q.split(' ')[0] in ('red', 'dark', 'pink') and '=' in q: kit.paint[name][q.split(' ')[0]] = q.split(' ', 1)[1]
WHY = {'hollow-up': 'dashes and little stones of the road do not reach into the dark; the shade beside the trunk is code',
       'hollow-turn': 'one drawing for both rings: bark, moss and the hatch stand 10 px lower than in this picture',
       'hollow-lying': 'the same dashes; the dusk stays on the road, 80 px, it no longer darkens the grass beside it',
       'wall-dunes': 'four height lines for thirteen, some mirrored; no dashes on the drift', 'wall-river': 'the thin lip over the drift runs 2 px shorter'}
def scenes(kit):
    """by the rules alone, in the tallest view the game has (420 x 240), him where the picture turns dark"""
    P = L.Set()
    for wood, base, bark in (('red', 'lime', 'red'), ('dark', 'navy', 'drowned'), ('pink', 'green', 'cherry')):
        s = L.Scene(P, base, 432, 304); s.h, s.w = 240, 420; s.ground('road', lambda x, y: 10.6 < x < 15.4 and y > 5, 2); X = 208
        for x, f in ((60, 176), (120, 172), (300, 174), (362, 176)): s.giant(x, f, bark, True)
        for x, f in ((26, 214), (394, 210)): s.giant(x, f, bark)
        s.things += [(196, 0, 0, up_into(kit, X, 196, wood, 304, 432)), (230, X-8, 199, L.cell(11, 11, 1, 2))]; Image.fromarray(PAL[s.draw()]).save(OUT+f'rule_up_{wood}.png')
        s = L.Scene(P, base, 432, 304); s.h, s.w = 240, 420; s.ground('road', lambda x, y: 10.6 < x < 15.4 and y < 9.5, 2); put(s.im, kit, 'down', 'dusk', X, 151)
        t = blank(432, 304); put(t, kit, 'down', 'trunk', X, 151, kit.paint['trunk'][wood]); s.things += [(230, 0, 0, t), (60, X-8, 29, L.cell(11, 11, 1, 2))]
        for x, f in ((26, 214), (394, 210)): s.giant(x, f, bark)
        Image.fromarray(PAL[s.draw()]).save(OUT+f'rule_down_{wood}.png')
    s = L.Scene(P, 'lime', 432, 320); s.h, s.w = 288, 420; way = L.near([(9, -2), (9, 15), (10, 17), (16, 17), (17, 15)], 5); s.ground('road', way, 2)
    s.things += [(230, 0, 0, up_into(kit, 280, 230, 'red', 320, 432, True)), (120, 136, 89, L.cell(33, 0, 1, 2))]; Image.fromarray(PAL[s.draw()]).save(OUT+'rule_turn.png')
def check_ends(kit):
    os.makedirs(OUT, exist_ok=True); low = scratch('dark', 'lying'); low.log.mouth = low.mouth = lambda s, foot, cx=160: low.add(s, up_into(kit, cx, foot, wood), 0, 0, foot); got = {}
    for wood in ('red', 'dark', 'pink'):
        got['hollow-up', wood] = low.log.draw(wood, 'north'); low.log.on_moss = low.ON_MOSS; got['hollow-turn', wood] = low.front(wood)
        def solid(im, kind, y1, roots):
            v = low.S3.Cam(im); sand = np.isin(im, [C['sand'], C['orange']]) & (abs(low.XX-CX+.5) < 40); d = blank(336, 196); put(d, kit, 'down', 'dusk', CX, y1); im[(d > 0) & sand] = d[(d > 0) & sand]; v.im = im.copy()
            t = blank(336, 196); put(t, kit, 'down', 'trunk', CX, y1, kit.paint['trunk'][wood]); x, y = kit.lays['down']['trunk']; z = kit.z['trunk']; v.im[t > 0] = t[t > 0]
            for j, i in zip(*np.nonzero(t)): v.z[j, i] = z[j-y1-y, i-CX-x]
            return v
        low.giant_solid = solid; keep = low.levels; low.levels = lambda d, a: keep(d, a)*(a != (0, 9, 18, 25)); v, t = low.scene3(wood, False); low.levels = keep; got['hollow-lying', wood] = low.pose(v, t, 60, (33, 0), 163)
    right = scratch('wall', 'right'); left = scratch('wall', 'left'); D, G = kit.art('drift'), kit.art('drift', 'sand=lime orange=green')[:, ::-1]
    off = 112+kit.lays['buried']['drift'][0]
    def over(im, before, a, x, y): b = x == 71; onto(im, G if b else D, x-off if b else x+off, y)
    right.run_over = left.run_over = over; right.tick = lambda *a: None; right.TUFT = kit.art('tuft')[:7, :9]
    def lines(q, T, d, on):
        for n, x, y, m in (('steep', 149, 93, 0), ('slope', 160, 87, 0), ('slope', 175, 77, 0), ('flat', 217, 84, 0), ('flat', 263, 84, 1), ('bend', 252, 100, 0), ('flat', 206, 101, 0), ('flat', 198, 117, 1), ('flat', 241, 117, 1), ('flat', 287, 122, 1), ('flat', 304, 86, 0), ('flat', 302, 104, 0)):
            a = kit.art('dune_'+n); ys, xs = np.nonzero(a); a = a[ys.min():ys.max()+1, xs.min():xs.max()+1]; onto(q, a[:, ::-1] if m else a, x, y)
    right.lines = lines; got['wall-dunes', ''] = right.buried().draw(); got['wall-river', ''] = left.buried().draw()
    got.pop(('hollow-up', 'pink')); L_ = sorted(got.items())                       # that picture was never drawn
    for (n, wood), im in L_:
        im = PAL[im[:180, :320]]; f = PICKS % n if wood in ('', 'red') else ENDS+{'hollow-up': 'dark/tmp/log_', 'hollow-turn': 'dark/tmp/front_', 'hollow-lying': 'dark/tmp/lie_'}[n]+wood+'.png'
        want = np.array(Image.open(f).convert('RGB')); bad = (im != want).any(2); ys, xs = np.nonzero(bad); o = f'{n}_{wood}'.rstrip('_'); Image.fromarray(im).save(OUT+o+'.png'); d = im//3; d[bad] = (255, 0, 255); Image.fromarray(d.astype(np.uint8)).save(OUT+o+'_diff.png')
        print(o, 'px that differ', len(ys), tuple(map(int, (xs.min(), ys.min(), xs.max(), ys.max()))) if len(ys) else '', WHY[n] if wood in ('', 'red') else '')
if __name__ == '__main__':
    n, _ = K.build(); kit = K.Kit(); paints(kit); print('tiles %d, equal but for their colours %d' % K.sound(kit))
    if os.path.isdir(ENDS): check_ends(kit); scenes(kit)
    else: print('no scratch folder: the land under the pictures is missing, they are not laid')
