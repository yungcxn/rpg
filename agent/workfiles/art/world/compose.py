"""the land's source: raw.npz, raw.json (the picked cape a tile), places.txt + the decisions of kb/design/world.txt -> map.png (a colour a ground),
map_height.png (tiles over the sea), map_floor.png (the shore under the tide), map_links.txt (the ways into the giant woods, both ends). Checks itself: python3 compose.py"""
import json, math, os, re, heapq, numpy as np
from PIL import Image
from scipy import ndimage as nd
OUT = os.path.dirname(os.path.abspath(__file__))+'/'; SCRATCH = OUT+'../../../scratch/world/land/'
z = np.load(OUT+'raw.npz'); r = json.load(open(OUT+'raw.json')); C = {v: int(k) for k, v in r['colours'].items()}
H, W = z['wet'].shape; Y, X = np.mgrid[0:H, 0:W]
# name, colour in the png, may he walk there
KINDS = [('none', '000000', 0), ('grass', '3ba05a', 1), ('lawn', '8bc848', 1), ('heather', '7a3a78', 1), ('moss', '2c6e54', 1), ('road', 'f0c890', 1), ('sand', 'ffe6b0', 1),
    ('flat', 'eeb090', 1), ('creek', '9cd8e8', 1), ('ebb', 'd89878', 1), ('stones', '8a94a8', 1), ('field', 'e0a040', 1), ('petals', 'ffc8d8', 1), ('floor', '1f4a3c', 1), ('bog', '3c6a7a', 1), ('bridge', 'c03838', 1),
    ('sea', '3050a8', 0), ('river', '4a78d0', 0), ('pool', '26304c', 0), ('fall', 'd8f4ff', 0),
    ('wood_mixed', '5a8a20', 0), ('wood_groves', '3a7020', 0), ('wood_river', '70a878', 0), ('wood_rowan', '9a5a30', 0), ('wood_pine', '184a38', 0), ('wood_shore', '58602c', 0),
    ('giant_drowned', '143028', 0), ('giant_red', '80402c', 0), ('giant_sakura', 'd87898', 0), ('trunk', '401820', 0), ('tree', 'b8e020', 0),
    ('wall', '5a6480', 0), ('stairs', 'c8d0dc', 1), ('hollow', 'a05828', 1), ('log', '6a3420', 0), ('wood_night', '1c3448', 0)]
K = {n: i for i, (n, _, _) in enumerate(KINDS)}; WALK = np.array([w for *_, w in KINDS], bool)
def ell(cx, cy, rx, ry): return ((X-cx)/rx)**2+((Y-cy)/ry)**2 <= 1
def box(m, x, y): return nd.maximum_filter(m, (2*y+1, 2*x+1), mode='constant')
def shut(m, x, y): return nd.minimum_filter(m, (2*y+1, 2*x+1), mode='constant')
def line(pts, width, straight=False):
    p = [np.array(q, float) for q in pts]
    if not straight:
        for _ in range(3): p = [p[0]]+[v for a, b in zip(p, p[1:]) for v in (.75*a+.25*b, .25*a+.75*b)]+[p[-1]]
    m = np.zeros((H, W), bool); R = width/2
    for a, b in zip(p, p[1:]):
        for t in np.linspace(0, 1, int(np.hypot(*(b-a))*2)+2):
            x, y = a+(b-a)*t; w = R(x, y)/2 if callable(R) else R; x0, x1, y0, y1 = (int(np.floor(v)) for v in (x-w-1, x+w+2, y-w-1, y+w+2)); x0, y0 = max(x0, 0), max(y0, 0)
            m[y0:y1, x0:x1] |= np.hypot(X[y0:y1, x0:x1]-x, Y[y0:y1, x0:x1]-y) <= w
    return m
def rough(cell, seed): n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal((H, W)), cell); return n/n.std()
# grounds
g = z['ground']; k = np.full((H, W), K['grass'], np.uint8); wet = z['wet']
k[g == C['lime']] = K['lawn']; k[g == C['purple']] = K['heather']; k[(g == C['sand']) | ((g == C['orange']) & (Y > 780) & (X > 640))] = K['sand']; k[g == C['peach']] = K['flat']
low = (Y > 800) & (X > 320); above = np.maximum.accumulate(k == K['flat'], 0); cold = low & ~z['sea'] & np.isin(g, [C['sky'], C['navy'], C['snow'], C['blue']])
k[cold & ~above] = K['stones']; k[cold & above] = K['creek']; k[low & above & (g == C['orange'])] = K['flat']
pond = ell(198, 352, 122, 54); k[pond & (g == C['green']) | pond & (g == C['navy'])] = K['moss']
k[wet] = K['river']; k[z['sea'] | ((Y > 860) & wet) | ((X > 960) & wet)] = K['sea']; k[wet & pond & np.isin(g, [C['ink'], C['navy']])] = K['pool']; ebb = (X > 940) & (Y > 330) & (Y < 716) & np.isin(g, [C['peach'], C['orange']]); k[ebb] = K['ebb']; k[wet & (Y < 90) & (X > 360) & (X < 730)] = K['pool']
k[(g == C['sky']) & (Y < 200)] = K['fall']
for i in range(2): k[z[f'field{i}'] & ~wet] = K['field']
k[z['beds0'] & (k != K['road'])] = K['lawn']
def faces(h):
    f = np.zeros((H, W), np.uint8)
    for d in range(1, 11): up = np.zeros_like(h); up[d:] = h[:-d]; q = up.astype(int)-h >= d; f[q] = np.maximum(f[q], d)
    return f > 0
places = [(m[1].strip(), int(m[2]), int(m[3]), int(m[4]), int(m[5]), bool(m[6])) for m in re.finditer(r'^ *\d+ (.+?)  +was .+? at +(\d+) +(\d+) +(\d+) x (\d+) *(new)?', open(OUT+'places.txt').read(), re.M)]
# heights in tiles: each cliff adds its own; what was 5.5 tiles in the sketch is 4 (kb: a piece climbs 2 or 4).
# a cliff's outline is drawn again as the rock pieces lay it (rock.txt): level runs, a step to the side between two
RISE = [{12: 2, 22: 4, 30: 6}[px] for px, _ in r['cliff']]; INNER = {1: 2, 0: 1, 3: 4}
WAYS_UP = [(396, 112, 1), (522, 167, 0), (507, 291, 4), (546, 314, 3), (388, 673, 5), (600, 679, 6), (872, 890, 7)]    # a road's middle column, the rim's row, the cliff
FALLS = [(534, 557, 79, 2), (463, 473, 127, 1), (429, 441, 170, 0)]                          # first and last column, the rim's row, the cliff
def drawn(m, h, straight, seed):
    """the cheapest line along the sketch's own: runs of 3 to 8 tiles, 1 to 3 rows between two, a bigger corner where the sketch has one. straight: (first column, last, row) of
    a rim that stays one run. low ground under a rim is never shorter than the face and its shade"""
    E = 14; at = [(a+E, b+E, y+E) for a, b, y in straight]; m = np.pad(m, E, 'edge')
    def pin():
        for a, b, y in at: m[y-12:y+1, a:b+1] = True; m[y+1:y+13, a:b+1] = False
    pin(); m = nd.gaussian_filter(m.astype(float), 1) > .5; m = nd.binary_opening(nd.binary_closing(m, np.ones((h+5, 7))), np.ones((5, 7))); pin()
    m[:2] = m[-2:] = False; m[:, :2] = m[:, -2:] = False; lab, _ = nd.label(m); m = nd.binary_fill_holes(lab == 1+np.argmax(np.bincount(lab.ravel())[1:]))
    # once round it, the high land on the left hand: column, line and way of every tile's edge
    y, x = (int(v) for v in np.argwhere(m)[0]); x += int(np.argmin(m[y, x:])); p, go, path = (x, y), (-1, 0), []; left = lambda d: (d[1], -d[0])
    def edge(p, d): c = lambda q: m[p[1]+(d[1]+q[1]-1)//2, p[0]+(d[0]+q[0]-1)//2]; l = left(d); return c(l) and not c((-l[0], -l[1]))
    while not path or p != (x, y):
        if go[0]: path.append((min(p[0], p[0]+go[0]), p[1], go[0]))
        p = p[0]+go[0], p[1]+go[1]; go = next(d for d in (left(go), go, (-left(go)[0], -left(go)[1])) if edge(p, d))
    X_, Y_, D_ = np.array(path).T; n = len(X_); corner = np.r_[np.where(D_ > 0, X_, X_+1), x]; rng = np.random.default_rng(seed)
    level = np.zeros(n, int); long = np.full(n, 11)
    for a, b, y in at: q = (D_ > 0) & (Y_ == y+1) & (X_ >= a) & (X_ <= b); level[q] = y+1; long[(X_ >= a-9) & (X_ <= b) & (abs(Y_-y) < 9) & (D_ > 0)] = b-a+9
    free = np.ones(n+1, bool); free[1:n] = (level[1:] == 0) | (level[:-1] == 0); whim = rng.random((n, 48))*3.5; runs = [[] for _ in range(n)]
    for i in np.flatnonzero(free[:n]):
        for j in range(i+2, min(n, i+long[i]+6)+1):
            l = int(corner[j]-corner[i]); w = abs(l)
            if not free[j] or w < 2 or w > long[i]: continue
            hold = level[i:j].max(); mean = int(round(Y_[i:j].mean()))
            for v in ((int(hold),) if hold else (mean-1, mean, mean+1)):
                runs[i].append((j, v, 1 if l > 0 else -1, w, .35*abs(Y_[i:j]-v).sum()+(0 if hold else [9, 9, 4, 1, 0, 0, 0, 0, .5, 2, 4, 6][w])+whim[i, w]))
    into = [[] for _ in range(n+1)]                                         # what ends there: its cost if its own first step went up, or down; the run; where it came from
    for i in range(n):
        if not runs[i] or i and not into[i]: continue
        out = np.array([q[1:4] for q in runs[i]]); cost = np.array([q[4] for q in runs[i]])
        if i == 0: best, back = np.stack([cost, cost], 1), np.full((len(out), 2), -1)
        else:
            c, q = np.array([e[0] for e in into[i]]), np.array([e[1][1:4] for e in into[i]]); d = out[None, :, 0]-q[:, None, 0]; same = out[None, :, 1] == q[:, None, 1]; a = abs(d)
            turn = np.where((d < 0) == (q[:, None, 1] > 0), 5, h+5); bad = np.where(same, a == 0, a < turn)
            step = np.where(bad, 1e9, np.where(a == 1, 1, .3*np.maximum(a-4, 0)+.12*np.maximum(a-9, 0)**2))+whim[i, 44+np.minimum(a, 3)]*.8
            tooth = np.array([1e9, 1e9, 1e9, 5, 2, 1.2, .8, .4]+[0]*37)[np.minimum(q[:, 2], 44)][:, None]; t = np.stack([c[:, None, s]+step+np.where(same & ((d > 0) != s), tooth*(1+a/3), 0) for s in (0, 1)], 2); best, back = [], []
            for s in (0, 1): u = np.where(((d > 0) == s)[..., None], t, 1e12).transpose(1, 0, 2).reshape(len(out), -1); w = u.argmin(1); best.append(u[np.arange(len(out)), w]+cost); back.append(w)
            best, back = np.stack(best, 1), np.stack(back, 1)
        for o, run in enumerate(runs[i]): into[run[0]].append((best[o], run, i, back[o]))
    o, s = divmod(int(np.argmin([e[0] for e in into[n]])), 2); i, line_ = n, np.zeros(m.shape, bool)
    while i > 0: _, run, i0, back = into[i][o]; a, b = sorted((corner[i0], corner[i])); line_[run[1], a:b] ^= True; o, s = divmod(int(back[s]), 2); i = i0
    return np.logical_xor.accumulate(line_, 0)[E:-E, E:-E]
def footing(m, h):
    """what the land under a cliff must hold: its face, a row of shade and one more, two columns beside it"""
    a = box(m, 3, 0); o = a.copy()
    for d in range(1, h+4): o[d:] |= a[:-d]
    for d in range(1, 4): o[:-d] |= a[d:]
    return o
# the river: it runs on its step until it falls, straight over a level rim, a bank of 3 tiles beside it, then on in its old bed
def rect(x0, x1, y0, y1): return (X >= x0) & (X <= x1) & (Y >= y0) & (Y <= y1)
def bed(i, pts, width, basin):
    """from the foot of fall i to the next one's rim, or into the old bed"""
    a, b, y, c = FALLS[i]; y += RISE[c]+1; m = line(pts, width) & (Y >= y) | ell((a+b)/2, y+basin*.3, (b-a+1)/2+2, basin) & (Y >= y) | rect(a-1, b+1, y, y+1)
    if i+1 < len(FALLS): a, b, y, _ = FALLS[i+1]; m = m & (Y <= y-4) | rect(a, b, y-4, y)
    return m
BEDS = [bed(0, ((545.5, 84), (545.5, 98), (545.5, 109), (541, 116.5), (528, 118), (511, 114), (493, 118), (477, 115), (468, 120), (468, 128)), 11.6, 11),
    bed(1, ((468, 130), (468, 150), (464, 157), (449, 159), (438, 162), (435, 171)), 11.6, 6), bed(2, ((435, 174), (435, 186), (433, 192), (430, 197)), 12.6, 6)]
def spot(x, y, w, h, more=0): return rect(x-w//2-more, x-w//2+w-1+more, y-h//2-more, y-h//2+h-1+more)
sketch = [nd.binary_opening(z[f'cliff{i}'], np.ones((3, 3))) for i in range(len(RISE))]; cliff = {}
for i in (2, 1, 0, 4, 3, 5, 6, 7):
    sway = 2.5 if RISE[i] > 2 else 1                                            # tiles an even slope swings in and out
    m = nd.map_coordinates(sketch[i].astype(float), [Y+sway*rough(5, 80+i), X+sway*rough(5, 90+i)], order=1, mode='nearest') > .5; pins = [(x-6-RISE[i], x+5+RISE[i], y) for x, y, c in WAYS_UP if c == i]+[(a-5, b+5, y) for a, b, y, c in FALLS if c == i]
    for n, x, y, w, h, new in places:                                           # a place stays on its step, no face in it
        if not new and spot(x, y, w, h, 4)[sketch[i]].any(): m = m | spot(x, y, w, h, 3) if sketch[i][y, x] else m & ~spot(x, y, w, h+4, 3)
    if i in INNER: m |= footing(cliff[INNER[i]], RISE[INNER[i]])
    if i < 2: m |= box(line(r['ways'][(10, 13)[i]][0], 3), 5, 4) | box(BEDS[1-i], 5, 4) & (Y <= FALLS[2-i][2])     # its long road and its river lie on it
    cliff[i] = drawn(m, RISE[i], pins, 70+i)
high, was = (sum(m[i].astype(np.uint8)*RISE[i] for i in range(len(RISE))) for m in (cliff, sketch))
old_pool = (k == K['pool']) & (Y < 90); inner = lambda y, x: nd.minimum_filter(cliff[2], (y, x), mode='nearest'); lake = inner(5, 3) & (nd.binary_closing(old_pool, np.ones((7, 7))) | inner(7, 7))
bare = np.isin(k, [K['river'], K['fall']]) & (Y < 189) & (X > 400) & (X < 600) | (k == K['fall']) | old_pool & ~lake; k[bare] = K['grass']
k[lake | rect(*FALLS[0][:2], 70, FALLS[0][2])] = K['pool']; k[BEDS[0] | BEDS[1] | BEDS[2]] = K['river']
for a, b, y, c in FALLS: k[y+1:y+1+RISE[c], a:b+1] = K['fall']
WET = np.isin(k, [K['river'], K['pool'], K['fall']]); wet = wet & ~bare | WET
face = faces(high)
# woods
river = nd.distance_transform_edt(~((k == K['river']) & (X < 330)))
for i in range(5):
    m = z[f'wood{i}'] & ~wet
    if i == 0: t = np.full((H, W), K['wood_groves']); t[Y < 262] = K['wood_rowan']; t[river < 34] = K['wood_river']; t[ell(510, 590, 175, 105)] = K['wood_mixed']
    else: t = np.full((H, W), {1: K['wood_rowan'], 2: K['wood_pine'], 3: K['wood_river'], 4: K['wood_shore']}[i])
    if i == 1: t[Y < 70] = K['wood_pine']
    k[m] = t[m]
# the ground of what rose or sank, of the old river and of the bright edge along the old rims: the nearest of its height; then the new rims' own edge
border = lambda m, n: m & ~nd.minimum_filter(m, 2*n+1, mode='nearest'); dirty = (box(bare, 3, 3) | (high != was) | (k == K['lawn']) & (border(sketch[0], 4) | border(sketch[1], 4)) | (high > 0) & (Y > 780) & np.isin(k, [K[q] for q in ('flat', 'sand', 'stones', 'creek')])) & ~WET
for v in np.unique(high[dirty]): at = dirty & (high == v); near = nd.distance_transform_edt((high != v) | dirty | WET, return_indices=True)[1]; k[at] = k[near[0][at], near[1][at]]
k[cliff[2] & (Y < 100) & ~WET] = K['lawn']; broad = nd.gaussian_filter(np.random.default_rng(9).random((H, W)), 2); broad = broad > np.quantile(broad, .55)
ends_ = np.zeros((H, W), bool); ends_[:, 1:] = high[:, 1:] > high[:, :-1]; ends_[:, :-1] |= high[:, :-1] > high[:, 1:]
for i in (0, 1): k[(border(cliff[i], 1) | border(cliff[i], 2) & broad) & WALK[k] & ~ends_] = K['lawn']
GIANT = ('giant_drowned', 'giant_red', 'giant_sakura'); giant = np.zeros((H, W), np.uint8)
for i in range(3): m = nd.binary_opening(z[f'giants{i}'], np.ones((5, 5))); k[m] = K[GIANT[i]]; giant[m] = i+1
# loose trees: a pixel each, its foot
for x, y, *_ in r['trees']:
    if 0 <= x < W and 0 <= y < H and WALK[k[y, x]] and k[y, x] != K['field'] and not face[y, x]: k[y, x] = K['tree']
# roads: 5 the rule, 7 round the hub and before a mouth or the harbour, 3 a side way (kb)
MAIN = (0, 1, 2, 14, 15, 16, 17); spots = [(510, 596, 22)]+[(x, y+6, 14) for x, y in r['mouths']]+[(546, 806, 14), (786, 678, 10)]
def wide(x, y): near = min(max(np.hypot(x-a, y-b)-c, 0) for a, b, c in spots); return 7-2*min(near/10, 1)
def lay(m, what='road'):
    over = m & np.isin(k, [K['river'], K['pool'], K['creek'], K['fall']]); k[m & ~over & (k != K['sea'])] = K[what]; k[over] = K['bridge']
def wide2(x, y): return wide(x, y)
class Two:                                                                 # line() halves its width: a callable is asked per point
    def __truediv__(s, o): return wide2
for i, (pts, _) in enumerate(r['ways']): lay(line(pts, Two() if i in MAIN else 3))
for x, a, b, w in ((522, 140, 200, 3), (396, 94, 142, 3), (546, 306, 332, 3), (507, 280, 303, 3)): lay(line([(x, a), (x, b)], w, True))
lay(line([(546, 330), (558, 334)], 3)); lay(line([(507, 300), (507, 303), (530, 308), (546, 308)], 3))
lay(line([(1011, 702), (1002, 732), (978, 762), (942, 798)], 3))                        # up from the ebb way to the beach
# the sea wall: two rows on the band's upper edge, the beach below it; it jogs a row at a time, buried by grass at the river, by the dune in the east
END_W, END_E = 341, 640; band = nd.label(cold & ~above)[0]; band = band == band[838, 500]; tops = np.array([np.flatnonzero(band[:, x])[0] for x in range(END_W, END_E)]); want = nd.gaussian_filter1d(tops.astype(float), 3); foot, runs = int(round(want[-1]))+1, []
for x in range(END_E-1, END_W-1, -1):                                       # a run is 5 tiles or more
    if not runs or runs[-1][1]-x >= 5 and abs(want[x-END_W]+1-foot) > .8 and x-END_W >= 9: foot += 0 if not runs else int(np.sign(want[x-END_W]+1-foot)); runs.append([x, x+1, foot])
    runs[-1][0] = x
wall_foot = {x: f for a, b, f in runs for x in range(a, b)}; far = np.array([max(np.flatnonzero(band[:, x])[-1] if band[:, x].any() else 0, 0) for x in range(W)])
sea_top = np.array([np.flatnonzero(k[820:, x] == K['sea'])[0]+820 if (k[820:, x] == K['sea']).any() else H for x in range(W)])
for x in range(316, END_W): t = (END_W-x)/(END_W-326); k[820:sea_top[x], x] = np.where(Y[820:sea_top[x], x] <= wall_foot[END_W]+(sea_top[326]-wall_foot[END_W])*t**1.3+np.sin(x*.9), K['lawn'], K['flat'])
for x, f in wall_foot.items():
    up = k[820:f-1, x]; up[np.isin(up, [K['stones'], K['tree']])] = K['lawn']; low_ = k[f+1:sea_top[x], x]; low_[np.isin(low_, [K['stones'], K['grass'], K['lawn'], K['tree']])] = K['flat']; k[f-1:f+1, x] = K['wall']
for x in range(END_E, END_E+26): toe = wall_foot[END_E-1]+1+14*np.sin((x-END_E+4)/30*np.pi/2)+.6*np.sin(x*1.1); c_ = k[820:880, x]; c_[(Y[820:880, x] > toe) & np.isin(c_, [K['sand'], K['stones'], K['grass']])] = K['flat']; c_[(Y[820:880, x] <= toe) & np.isin(c_, [K['stones'], K['flat'], K['grass']])] = K['sand']
STAIRS = (392, 470, 546)
for x in STAIRS: f = wall_foot[x]; lay(line([(x, 812), (x, f-2)], 3, True)); k[f-1:f+1, x-1:x+2] = K['stairs']
for x, l in ((-48, 13), (-30, 20), (-11, 26)):                             # the groynes, stones he can walk on
    m = line([((196+x)*3, wall_foot[(196+x)*3]+2), ((194+x)*3, (280+l*.5)*3), ((191+x)*3, (280+l)*3)], 3); box_ = box(m, 1, 0) & (k == K['creek']); k[box_] = K['flat']; k[m & (k != K['sea']) & (k != K['wall'])] = K['stones']
# the two creeks of the flat are trees: a trunk at the sea, forks, thin arms toward the land, threads a tile wide. x, y, width
TREES = [[[(604, 917, 12), (606, 906, 10), (599, 896, 8.4), (601, 886, 7), (607, 877, 6), (603, 866, 5), (611, 854, 3.6), (616, 847, 2.2), (615, 841, 1)], [(599, 892, 5), (595, 885, 4.4), (587, 877, 3.6), (578, 867, 2.7), (566, 858, 1.2)], [(606, 878, 4.4), (618, 873, 3.8), (631, 863, 2.8), (645, 856, 1.2)],
    [(580, 869, 1.4), (582, 861, 1), (579, 856, 1), (582, 851, 1)], [(572, 862, 1), (564, 864, 1), (559, 862, 1)], [(610, 855, 1.4), (620, 851, 1), (626, 846, 1)], [(604, 866, 1.4), (597, 861, 1), (596, 854, 1)], [(612, 875, 1.4), (617, 866, 1), (624, 862, 1)], [(632, 862, 1), (633, 856, 1), (638, 851, 1)], [(603, 901, 2), (612, 896, 1.4), (616, 890, 1)]],
    [[(703, 933, 15), (707, 922, 11.4), (703, 911, 9.6), (711, 900, 8), (708, 887, 6.4), (717, 875, 5), (718, 863, 3.4), (723, 855, 1.2)], [(708, 887, 4.6), (700, 881, 4), (694, 873, 3), (690, 866, 2.2), (683, 860, 1)], [(711, 900, 5), (722, 895, 4.6), (734, 887, 4), (747, 878, 3), (758, 869, 2), (771, 863, 1)],
    [(734, 886, 1.4), (735, 879, 1), (731, 874, 1), (733, 868, 1)], [(750, 875, 1.4), (750, 867, 1), (755, 860, 1)], [(745, 879, 1), (755, 879, 1), (763, 875, 1)], [(695, 874, 1), (688, 876, 1), (680, 873, 1)], [(718, 867, 1.4), (727, 863, 1), (732, 857, 1)], [(708, 907, 2.4), (701, 900, 1.6), (698, 893, 1)]]]
def tree(limbs, rng):
    m = np.zeros((H, W), bool)
    for p in limbs:
        p = [np.array(q, float) for q in p]
        for _ in range(3): p = [v for a, b in zip(p, p[1:]) for v in (a, (a+b)/2+np.array([a[1]-b[1], b[0]-a[0], 0])*rng.uniform(-.16, .16))]+[p[-1]]
        p = [p[0]]+[v for a, b in zip(p, p[1:]) for v in (.75*a+.25*b, .25*a+.75*b)]+[p[-1]]; was = None
        for a, b in zip(p, p[1:]):
            for t in np.linspace(0, 1, 8):
                x, y, w = a+(b-a)*t; at = int(round(y)), int(round(x)); near = slice(at[0]-9, at[0]+10), slice(at[1]-9, at[1]+10); m[near] |= np.hypot(X[near]-x, Y[near]-y) <= w/2; m[at] = True
                if was: m[was[0], at[1]] = True                            # never joined by a corner only
                was = at
    return m
lab, n = nd.label(k == K['creek'], np.ones((3, 3))); size = np.bincount(lab.ravel()); k[(k == K['creek']) & ((size[lab] > 400) | (size[lab] < 25))] = K['flat']
for i, limbs in enumerate(TREES): k[tree(limbs, np.random.default_rng(60+i)) & (k == K['flat'])] = K['creek']
# the beach's west end: round above the wall's buried end, its toe runs a few tiles along the wall's foot
for y in range(816, 834): x = END_E+int(round(15*((833-y)/17)**2.2)); s_ = k[y, END_E:x]; s_[s_ == K['sand']] = K['lawn']; k[y, END_E-1] = K['lawn']; k[y, x-1] = K['grass'] if y < 827 and k[y, x-1] == K['lawn'] else k[y, x-1]
for i, d in enumerate((1, 1, 2, 2, 2, 3)): x = END_E-6+i; k[wall_foot[x]+1:wall_foot[x]+1+d, x] = K['sand']
# the green in the flat was cut at x 640: its west half
k[(X < END_E) & (Y > 900) & (k == K['flat']) & ((abs(X-END_E)/(15+1.2*np.sin(Y*1.3)))**1.7+(abs(Y-912.6)/(7.1+.5*np.sin(X*.9)))**1.7 <= 1)] = K['grass']
# the ebb way: no water but its pools, 5 wide and more where it narrows
lab, n = nd.label((k == K['sea']) & (X > 940) & (Y > 330) & (Y < 716), np.ones((3, 3)))
for i, (b, a) in enumerate(nd.find_objects(lab)):
    if b.stop-b.start < 99 and (b.stop-b.start > 6 or a.stop-a.start < 6): k[lab == i+1] = K['ebb']   # a pool lies flat, what ran along the wood was none
for y, x in zip(range(686, 707), np.interp(np.arange(686, 707), (686, 690, 694, 698, 706), (1006, 1008.4, 1010, 1010.6, 1010))): s_ = k[y, int(round(x)):1016]; s_[np.isin(s_, [K['wood_groves'], K['grass']])] = K['ebb']
# giant woods: a rim seen from outside, the inside set back so that no view shows both, joined by a step through (links)
FLOOR = ('bog', 'floor', 'petals'); links, inside = [], np.zeros((H, W), bool)
rng = np.random.default_rng(12); INSET = (29, 23)                              # twice the widest view (420 x 240 px, layout.max_view) and a crown
gates = {0: ((276, 559), (188, 427)), 1: ((513, 451), (508, 345)), 2: ((750, 558), (856, 427))}; ends = []
ROUND = {0: [(250, 505, 13, 7)], 1: [(470, 409, 13, 7), (520, 400, 14, 9), (570, 409, 16, 10), (430, 385, 14, 9)], 2: [(810, 480, 13, 8), (755, 523, 14, 7)]}   # what the road inside goes round by: x, y, w, h
PASS = {0: (180, 412), 1: (517, 341), 2: (864, 425)}                        # where the road from the north comes down beside the ring
def hollow(x, y, how, far=12):
    """the hollow giant (ends.txt): x, y the tile he changes woods on. ring: the way goes in to the north, foot row y + 1. trunk: to the south, corner row y + 2"""
    top, end = (y-far, y+2) if how == 'ring' else (y+1, y+8); k[top:end, x-3:x+4] = K['log']; k[(y-2 if how == 'ring' else y-1):y+2, x-1:x+2] = K['hollow']; ends.append((x, y, how))
def turn(px, py, x, y):
    """the road from the north passes the ring on its open side, bends under it, goes in"""
    f = y+1; w = line([(px, py), (px, f), (px, f+3.5), (x, f+3.5), (x, f+1)], 5) & (Y > py) | (abs(X-x) <= 2) & (Y > f) & (Y <= f+3); rim_ = box(w, 2, 1) & ~WALK[k]; k[rim_] = K['grass']; k[w] = K['road']; hollow(x, y, 'ring', 9)
for i in range(3):
    room = shut(giant == i+1, *INSET); lab, n = nd.label(room); room = lab == 1+np.argmax(np.bincount(lab.ravel())[1:]); inside |= room
    k[room] = K[('moss', 'floor', 'petals')[i]]; ys, xs = np.nonzero(room)
    (sx, sy), (nx_, ny_) = gates[i]
    a = min(zip(xs, ys), key=lambda q: abs(q[0]-sx)*3-q[1]); b = min(zip(xs, ys), key=lambda q: abs(q[0]-nx_)*3+q[1]); a, b = (int(a[0]), int(a[1])-2), (int(b[0]), int(b[1])+2)
    mids = ROUND[i]
    stops = [(q[0], q[1]+q[3]//2) for q in mids]                             # the shortest round, with bends where nothing asks for one
    import itertools; hop = lambda p: sum(np.hypot(u[0]-v[0], u[1]-v[1]) for u, v in zip(p, p[1:])); stops = min(([a, *q, b] for q in itertools.permutations(stops)), key=hop)
    stops[1:1], stops[-1:-1] = [(a[0], a[1]-8)], [(b[0], b[1]+8)]; bent = [stops[0]]
    for u, v in zip(stops, stops[1:]):
        if np.hypot(u[0]-v[0], u[1]-v[1]) > 50: s_ = 1 if len(bent) % 2 else -1; bent += [(u[0]+(v[0]-u[0])*t-(v[1]-u[1])*.28*q, u[1]+(v[1]-u[1])*t+(v[0]-u[0])*.16*q) for t, q in ((.3, s_), (.7, -s_))]
        bent.append(v)
    road = line(bent, 5) & room; k[road] = K['road']
    clear = box(road, 4, 3); 
    for x, y, w, h in mids: clear |= (abs(X-x) <= w//2+3) & (abs(Y-y) <= h//2+3)
    for (x, y), n, e in ((a, 8, 9), (b, 13, 11)): clear |= (abs(X-x) <= 9) & (Y > y-n) & (Y < y+e)   # no giant before a way out
    fy, fx = np.nonzero(shut(room, 3, 2) & ~clear); got = []
    for j in rng.permutation(len(fy)):
        x, y = int(fx[j]), int(fy[j])
        if all(max(abs(x-p)/12, abs(y-q)/8) > 1 for p, q in got): got.append((x, y)); k[y-1:y+1, x-2:x+3] = K['trunk']
    if i == 0:                                                             # the drowned wood stands in water between its trunks
        n = nd.gaussian_filter(rng.random((H, W)), 5); k[room & (k == K['moss']) & (n > np.quantile(n[room], .55))] = K['bog']
    hollow(*a, 'trunk'); hollow(*b, 'ring'); k[sy+2:sy+7, sx-2:sx+3] = K['road']; hollow(sx, sy, 'ring'); turn(*PASS[i], nx_, ny_)
    links += [((sx, sy), a), ((nx_, ny_), b)]; print(GIANT[i], 'inside', int(room.sum()), 'trunks', len(got), 'from', a, 'to', b)
def solid(): return ~WALK[k] | (faces(high) & (k != K['road']) & (k != K['bridge']))
def reach():
    f = ~solid(); lab, _ = nd.label(f); s = {lab[594, 510]}; more = True
    while more:
        more = False
        for (ax, ay), (bx, by) in links:
            p, q = lab[ay-2:ay+4, ax-2:ax+3], lab[by-2:by+3, bx-2:bx+3]; p, q = set(p[p > 0]), set(q[q > 0])
            if (p & s and not q <= s) or (q & s and not p <= s): s |= p | q; more = True
    return np.isin(lab, [v for v in s if v])
# glades for the mobs to come, cut into the woods: the box and 2 tiles round it, then an edge that swings; a way 3 wide or more to the nearest open ground
ROOMY = {'lumberjack': 2.5}                                                 # tiles more: his four trees stand beside the box
woods = (k >= K['wood_mixed']) & (k <= K['wood_shore']); trunks = nd.label(k == K['trunk'])[0]; outside = reach() & (giant == 0); hidden = ~box(outside, 28, 16)   # no view shows a glade in a giant wood and the land outside
for i, (n, x, y, w, h, new) in enumerate(places):
    if not new: continue
    deep_in = giant[y, x]; cut = (giant == deep_in) & hidden & np.isin(k, [K[q] for q in GIANT+('trunk', 'bog')]) if deep_in else woods; off = nd.distance_transform_edt(~spot(x, y, w, h))
    room = spot(x, y, w, h, 2) | (off <= 2+ROOMY.get(n, 0)+np.clip(1.8+1.7*rough(2.6, 200+i), 0, 4.5)); room = nd.binary_fill_holes(nd.binary_opening(room & (cut | WALK[k]), np.ones((3, 3)))); lab, _ = nd.label(room); room = lab == lab[y, x]
    R = reach() & ~room & ((giant == deep_in) & inside if deep_in else giant == 0) & (k != K['bridge']); d, (iy, ix) = nd.distance_transform_edt(~R, return_indices=True); to = (int(ix[y, x]), int(iy[y, x])); wob = np.random.default_rng(300+i).integers(-6, 7) if d[y, x] > 24 else 0
    m = (room | line([(x, y), ((x+to[0])/2+wob, (y+to[1])/2+wob), to], 4)) & cut; m |= np.isin(trunks, trunks[m & (trunks > 0)])         # never half a trunk
    k[m] = K[('grass', 'moss', 'floor', 'petals')[deep_in]]; inside |= m & (deep_in > 0)
    if deep_in: k[box(m, 15, 15) & WALK[k] & ~reach() | box(m, 15, 10) & woods] = K[GIANT[deep_in-1]]     # the wood it now shows is closed, all giants
    print('glade', n, (x, y), 'way to', to, round(float(d[y, x])))
# a fight needs open ground: no loose tree inside a place
ground = nd.distance_transform_edt(k == K['tree'], return_indices=True)[1]
for n, x, y, w, h, new in places:
    b = (slice(y-h//2, y-h//2+h), slice(x-w//2, x-w//2+w)); t = k[b] == K['tree']; k[b][t] = k[ground[0][b][t], ground[1][b][t]]
# side ways to land that no road reached: the lowest step's west lawn, three hills
for pts in (((208, 223), (208, 212), (222, 202), (224, 188)), ((388, 664), (388, 688), (366, 680), (353, 664), (338, 646)), ((600, 670), (600, 694), (566, 694), (524, 686)), ((872, 880), (872, 897))):
    lay(line(pts, 3))
# the wall of light on the way to the burnt clearing (src/game/overworld/things/burnt.zig): no crown hangs before its two posts
k[644, 844] = K['lawn']; k[643:646, 849:851] = K['grass']
# the butcher's clearing over the north road, shut by a field of crows that drives off who lives (src/game/overworld/things/shambles.zig): its wall is the clearing's south side, open
# ground before it so that no crown hangs over the crows, a trodden way up to it. above it the wood stays two rows deep. it runs far to the west, where he lives: he sees 128 px and is to strike only once the crows have closed up
butchery = [(215, 254, 276), (216, 253, 279), (217, 252, 279), (218, 252, 279), (219, 252, 280), (220, 252, 280), (221, 253, 279), (222, 253, 279), (223, 255, 278), (224, 258, 276), (225, 264, 276), (226, 263, 277), (227, 262, 278), (228, 261, 278), (229, 262, 277)]
for y, x0, x1 in butchery: k[y, x0:x1] = K['grass']
k[223:232, 269:271] = K['road']
# high land that ends to the north: a closed wood below it, its crowns cut by the rim, no way behind (the user 2026-12-23)
rim = np.zeros((H, W), bool); rim[1:] = high[1:] > high[:-1]; deep = 3+np.round(3*nd.gaussian_filter1d(np.random.default_rng(5).random(W), 2.5, mode='wrap').clip(.3, .7)*2.5-2.25).astype(int)
WOODS = (k >= K['wood_mixed']) & (k <= K['wood_shore']); kind = k[tuple(nd.distance_transform_edt(~WOODS, return_indices=True)[1])]; kind[Y > 780] = K['wood_shore']
kept = np.zeros((H, W), bool)
for n, x, y, w, h, new in places: kept[y-h//2:y-h//2+h, x-w//2:x-w//2+w] = True
SOFT = np.isin(k, [K[q] for q in ('grass', 'lawn', 'heather', 'moss', 'sand', 'flat', 'petals', 'tree')]); behind = np.zeros((H, W), bool)
for y, x in zip(*np.nonzero(rim)):
    for d in range(1, deep[x]+1):
        for e in ((0,) if d > 1 else (-1, 0, 1)):
            if 0 <= y-d and 0 <= x+e < W and high[y-d, x+e] == high[y-1, x]: behind[y-d, x+e] = True
side = nd.maximum_filter(np.where(behind, high+1, 0), (1, 5)) == high+1; behind |= side & (nd.maximum_filter(high, (1, 7)) > high)  # its ends stand round the corner
print('behind the rims', int((behind & SOFT).sum()), 'left open for a place', int((behind & kept & SOFT).sum()), 'not soft', {KINDS[v][0] for v in np.unique(k[behind & ~SOFT])})
behind &= SOFT & ~kept; k[behind] = kind[behind]
# a crown hides what stands up to 6 rows north of its foot: no wood so near south of a bridge that lies across, its ends stay in sight
spans, n = nd.label(k == K['bridge']); woods = (k >= K['wood_mixed']) & (k <= K['wood_shore']); bare = k[tuple(nd.distance_transform_edt(~np.isin(k, [K['grass'], K['lawn'], K['heather']]), return_indices=True)[1])]
for i, (rows, cols) in enumerate(nd.find_objects(spans)):
    if cols.stop-cols.start <= rows.stop-rows.start: continue
    near = np.round(6.5+1.5*np.sin(X/2.3+i)+np.maximum(0, np.maximum(cols.start-X, X-cols.stop+1)-3)*-1.6); m = woods & (Y >= rows.start) & (Y < rows.stop+near) & (X >= cols.start-7) & (X < cols.stop+7)
    k[m] = bare[m]; print('wood cut back at the bridge', (cols.start, rows.start), int(m.sum()))
# what the game's map puts down by hand (overworld/map.zig): x0, y0, x1, y1
def by_hand():
    for t in open(os.environ.get('MAP_ZIG', OUT+'../../../../src/game/overworld/map.zig')):
        n = [int(v) for v in re.findall(r'(?<![\w.])\d+(?![\w.])', t.split('//')[0])]
        if 'builder.stamp(' in t: yield n[0], n[1], n[0]+11, n[1]+11
        elif 'field.flower_field(' in t: yield n[0], n[1], n[2], n[3]
        elif 'ledge_row(' in t or '.fence(' in t: yield n[0], n[2], n[1], n[2]
        else:
            for x, y in re.findall(r'(?<![\w.])(\d+), (\d+)', t.split('//')[0]): yield int(x), int(y), int(x)+1, int(y)+1
LOOSE = OUT+'loose_trees.txt'       # x y, eight a line; without the file all are sown anew
# trees on open ground, alone or two and three together: thick in one stretch, bare in the next. never in a fight's place, its crown over none, off every way, rim, water, bridge and link
def loose_trees():
    rng = np.random.default_rng(77); open_ground = np.isin(k, [K[q] for q in ('grass', 'lawn', 'heather')]); off = ~open_ground & (k != K['tree']); keep = box(off, 1, 1)
    step = np.zeros((H, W), bool); step[1:] |= high[1:] != high[:-1]; step[:, 1:] |= high[:, 1:] != high[:, :-1]; keep |= box(step | faces(high), 3, 5)
    for m, wide, south in ((kept, 1, 5), (k == K['bridge'], 4, 7), (k == K['field'], 2, 5)):       # a crown hides 4 rows north of its foot
        keep |= box(m, wide, 1)
        for d in range(1, south+1): keep[d:] |= box(m, wide, 0)[:-d]
    for a, b in links:
        for x, y in (a, b): keep |= rect(x-6, x+6, y-6, y+8)
    for x0, y0, x1, y1 in by_hand(): keep[max(y0-3, 0):y1+6, max(x0-3, 0):x1+4] = True
    keep |= rect(366, 402, 806, 840) | box(np.isin(k, [K['wall'], K['stairs']]), 3, 5)       # the harbour and the sea wall
    keep |= ell(510, 596, 26, 20)
    if os.path.exists(LOOSE):       # the land's trees stay where they were sown: only one in the way of something new goes
        old = np.array(open(LOOSE).read().split(), int).reshape(-1, 2); out = np.zeros((H, W), bool); out[old[:, 1], old[:, 0]] = True; gone = out & (keep | ~open_ground)
        print('loose trees in the way', [(int(x), int(y)) for y, x in np.argwhere(gone)]); return out & ~gone
    taken = box(k == K['tree'], 5, 4) | keep; thick = rough(16, 78); out = np.zeros((H, W), bool)
    spots = np.argwhere(~taken); rng.shuffle(spots)
    for y, x in spots:
        if taken[y, x] or thick[y, x] < -.75: continue
        near = 6 if thick[y, x] > .5 else 9; group = [(0, 0)]
        for _ in range(rng.choice([0, 0, 0, 1, 1, 2])):
            for _ in range(8):
                dx, dy = int(rng.integers(-5, 6)), int(rng.integers(-3, 4)); q, p = y+dy, x+dx
                if all(max(abs(dx-a), abs(dy-b)*1.5) >= 3 for a, b in group) and 0 <= q < H and 0 <= p < W and not taken[q, p]: group.append((dx, dy)); break
        for dx, dy in group: out[y+dy, x+dx] = True
        taken |= rect(x-near-3, x+near+3, y-near+1, y+near-1)
    return out
m = loose_trees(); k[m] = K['tree']; print('loose trees', int(m.sum()))
# the red bow's two waters, outside the woods (kb), laid last so no other tree moves: a stream out of the trees into a pond on the way to the
# sakura wood, a pond the west road crosses. the bow lies west to east only: x, y the first column right of its middle and the road's middle row
BOWS = [(634, 603), (394, 612)]; NECK, SPAN = 4, 9; wob = .16*rough(5, 61)
def pond(x, y, a, b): return np.hypot((X-x)/a, (Y-y)/b)+wob < 1
WATERS = [line([(646, 572), (641, 582), (635, 592), (634, 603), (633, 614), (629, 624)], 6) | pond(627, 629, 11, 6.5),
    line([(395, 600), (394, 612), (390, 622)], 9) | pond(400, 598, 12, 6) | pond(388, 599, 7, 4) | pond(386, 625, 13, 6.5) | pond(396, 622, 7, 5)]
for (x, y), m in zip(BOWS, WATERS):
    m = m & ~rect(x-15, x+14, y-3, y+3) | rect(x-NECK, x+NECK-1, y-4, y+4); at = rect(x-SPAN, x+SPAN-1, y-2, y+2); way = rect(x-SPAN, x+SPAN-1, y-9, y+9) & (k == K['road'])
    trees = (k == K['tree']) | (k >= K['wood_mixed']) & (k <= K['wood_shore']); hides = trees & (box(m, 2, 1) | rect(x-SPAN-3, x+SPAN+2, y-3, y+8+int(x) % 2))
    assert (high[box(m, 2, 2)] == 0).all() and not (kept & box(m, 1, 1)).any(), 'the bow\'s water'; free = np.isin(k, [K['grass'], K['lawn'], K['heather']])
    near = nd.distance_transform_edt(~free, return_indices=True)[1]; bare = k[near[0], near[1]]; k[way | hides] = bare[way | hides]; k[m] = K['river']; lay(at)
def walked():
    """from the great tree on foot: a step up or down only on a road, a bridge or through a link"""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    f = ~solid(); up = np.isin(k, [K['road'], K['bridge']]); q = np.arange(H*W).reshape(H, W); a, b = [], []
    for A, B in (((slice(1, None), slice(None)), (slice(None, -1), slice(None))), ((slice(None), slice(1, None)), (slice(None), slice(None, -1)))):
        ok = f[A] & f[B] & ((high[A] == high[B]) | up[A] & up[B]); a.append(q[A][ok]); b.append(q[B][ok])
    for (ax, ay), (bx, by) in links:
        a.append(q[ay, ax:ax+1]); b.append(q[by, bx:bx+1])
    a, b = np.concatenate(a), np.concatenate(b); lab = connected_components(coo_matrix((np.ones(len(a)), (a, b)), (H*W, H*W)), False)[1].reshape(H, W); return f & (lab == lab[594, 510])
# a giant hides all land north of its foot, to the top of the view: where he can walk there, dark crowns stand for 9 rows, then the giants
open_ = WALK[k]; near_ = np.zeros((H, W), bool)
for d in range(1, 10): near_[d:] |= open_[:-d]
k[nd.maximum_filter(near_, (1, 9)) & np.isin(k, [K[q] for q in GIANT])] = K['wood_night']
# what his screen never reaches is nothing (the user 2026-12-23)
R = reach(); view = box(R, 15, 9); below = view.copy()                   # half the widest view and a tile of camera lag
for d in range(1, 7): below[:-d] |= view[d:]; 
for d in range(1, 7): below[d:] |= view[:-d]
k[~below] = K['none']
# the floor of the tide (map_floor.png): how high the ground of the shore stands, in Counters.sea_level's own unit and zero (0 low water).
# a byte a tile: FLOOR_ZERO+100*floor, LAND where the tide never comes. a tile is under water as deep as sea_level-floor; a tile's corner is the
# mean of the four tiles round it, LAND if one of them is LAND. sea and creek tiles hold wet feet's water at low water too, also the pools
SRC = OUT+'../../../../src/'
def code(path, name): return float(re.search(r'const '+name+r'(?:: \w+)? = (?:fixed\.sub\()?([\d_.]+)', open(SRC+path).read())[1].replace('_', ''))
TIDE = code('game/world/Counters.zig', 'tide_ticks'); COMMON = code('game/world/Counters.zig', 'common_flood'); FULL = code('game/world/Counters.zig', 'full_moon_flood')
DAY = code('engine/daylight.zig', 'hours_per_day')*code('game/world/lighting.zig', 'ticks_per_hour'); TPS = code('engine/shader/layout.zig', 'ticks_per_second')
WALK_PACE, RUN_PACE = (code('game/player/pace.zig', n)*TPS/16 for n in ('walk_speed', 'run_speed'))    # tiles a second
FLOOR_ZERO, LAND = 60, 255
WET, SLOW, CARRIED = 0, .10, .30                                            # assumed: wet feet from the first water, slow from .10, carried away from .30 (where the mock's water turns dark blue)
SLOW_PACE = .5                                                              # assumed: his pace in slow water
SHORE, BERM = .02, 1.12                                                     # the flat at the low water line, and at the foot of wall and dune: slow there at a full moon's flood, never carried
BANK, CUT = .055, .24                                                       # how steep a creek's side starts, a tile: a soft one, a painted one
FORD, MARSH, REST, WAY = .44, .92, 1.15, .45                                # a sill in a creek, a green top, a resting bank on the ebb way, the ebb way between them
CREEKS = [[(712, 908, 4, .0), (698, 904, 3, .12), (684, 903, 3, .20)], [(771, 863, .5, .22), (783, 866, 1.2, FORD), (795, 867, 3, .33), (808, 870, 3, .32), (834, 870, 3, .32), (843, 862, 2.4, FORD), (854, 853, 3, .34), (874, 851, 3, .36), (890, 847, 2.6, .40), (912, 852, 2.6, FORD), (930, 862, 3, .34), (942, 874, 3.4, .14), (948, 890, 4, -.05)],
    [(526, 898, 3.4, -.02), (529, 882, 2.8, .14), (528, 868, 3, .28)], [(470, 884, 3, -.02), (467, 866, 2.2, .18), (473, 852, 1.4, .44)], [(984, 874, 3.6, -.03), (978, 856, 2.6, .18), (984, 840, 2, .34), (996, 829, 1.4, .50)], [(740, 893, 3, .08), (750, 897, 2.4, .20), (757, 901, 1.6, .36)], [(700, 890, 2.6, .10), (706, 876, 2.2, .24), (716, 864, 1.6, .42)]]
BANKS = [(778, 896, 20, 24, .22), (572, 884, 13, 16, .16), (604, 860, 50, 22, .17), (722, 866, 42, 20, .17), (650, 869, 26, 13, .13), (772, 873, 15, 12, -.27), (782, 881, 17, 5, .28)]   # x, y, half sizes, what they stand higher than the flat round them
RESTS = (440, 535, 622)
stands = lambda name: [(x, y) for n, x, y, *_ in r['put'] if n == name]
def dist(m): return nd.distance_transform_edt(~m)
def sea_floor():
    is_ = lambda *names: np.isin(k, [K[n] for n in names]); low_land = high == 0
    lab, n = nd.label(is_('sea') | is_('river') & (Y > 640) & (X < 340)); size = np.bincount(lab.ravel()); size[0] = 0; sea = size[lab] > 1000; ebb = is_('ebb') | is_('sea') & ~sea
    dry = WALK[k] & ~is_('flat', 'creek', 'stones', 'ebb') | is_('wall', 'tree'); lab, n = nd.label(dry | ~low_land | is_('wood_shore')); size = np.bincount(lab.ravel()); marsh = dry & (Y > 880) & (size[lab] < 700) & ~is_('road') & low_land
    lab, n = nd.label(high > 0); hill = lab == lab[875, 885]; fringe = is_('grass', 'lawn', 'tree') & box(ebb, 3, 1) & (Y > 354) & (Y < 698) & (X > 960); ebb |= fringe
    flat = (is_('flat', 'creek', 'stones') | marsh) & low_land; beach = is_('sand') & (Y > 780); none = k == K['none']; tidal = flat | ebb | sea
    # the flat: from the low water line up to wall and dune, uneven in its middle
    shore = dist(sea & (Y > 700)); inland = dist(~(tidal | none | hill | is_('wood_shore') & (Y > 840)) & (Y > 780)); up = nd.gaussian_filter(shore/(shore+inland), 3)
    e = SHORE+(BERM-SHORE)*np.minimum(up/.93, 1); mid = np.sin(np.pi*np.clip(up, 0, 1)); e += mid*(.075*rough(11, 21)+.022*rough(3.5, 22))
    
    for x, y, a_, b_, more in BANKS: e += more*np.clip(1.25-np.hypot((X-x)/a_, (Y-y)/b_)+.12*rough(5, 24), 0, 1)**1.2
    e = np.maximum(e, MARSH+.02*rough(3, 23)-.026*dist(marsh)); e = np.maximum(e, .90-.05*dist(hill)); e = np.minimum(e, SHORE+.10*shore)
    # creeks: a painted one is its own bed, the others go on from it; their banks are soft
    wx, wy = (2.6*rough(7, s)+.9*rough(2.6, s+1) for s in (31, 33)); painted = is_('creek') & low_land; lab, n = nd.label(painted); size = np.bincount(lab.ravel()); size[0] = 0; main = size[lab] > 400; d = dist(main); d = np.maximum(d+.7*rough(2.2, 35)*np.minimum(d/3, 1), d*.4)
    far_, front, n = np.zeros((H, W)), box(sea, 1, 1) & main, 0             # tiles up the creek from the sea: its bed climbs with them
    while front.any(): n += 1; far_[front] = n; front = box(front, 1, 1) & main & (far_ == 0)
    bed = .03+.0011*far_
    e = np.minimum(e, np.where(main, bed-.02, bed[tuple(nd.distance_transform_edt(~main, return_indices=True)[1])]+CUT*d+.02*d*d))
    rng = np.random.default_rng(7); gullies = []
    for pts in CREEKS:                                                      # side gullies, thin, up to the higher ground
        for (ax, ay, aw, ab), (bx, by, bw, bb) in zip(pts, pts[1:]):
            if aw < 2.4: continue
            x, y, a, turn = (ax+bx)/2, (ay+by)/2, -np.pi/2+rng.choice((-1, 1))*rng.uniform(.3, 1.2), rng.uniform(-.35, .35); l = rng.uniform(3, 6.5); g_ = [(x, y, 1.3, (ab+bb)/2+.03)]
            for i in range(1, 5): a += turn+rng.uniform(-.3, .3); x += np.cos(a)*l; y += np.sin(a)*l; g_.append((x, y, 1.3-.22*i, (ab+bb)/2+.03+.075*i))
            gullies.append(g_)
    S_ = slice(770, H); X_, Y_ = X[S_]+wx[S_], Y[S_]+wy[S_]
    for pts in CREEKS+gullies:
        best = np.full(X_.shape, 9.)
        for (ax, ay, aw, ab), (bx, by, bw, bb) in zip(pts, pts[1:]):
            t = np.clip(((X_-ax)*(bx-ax)+(Y_-ay)*(by-ay))/((bx-ax)**2+(by-ay)**2), 0, 1); q = np.maximum(np.hypot(X_-ax-(bx-ax)*t, Y_-ay-(by-ay)*t)-aw-(bw-aw)*t, 0); best = np.minimum(best, ab+(bb-ab)*t+BANK*q+.012*q*q)
        e[S_] = np.minimum(e[S_], best)
    ring = np.ones((7, 7)); ring[1:6, 1:6] = 0; e = np.where(flat & ~marsh, np.minimum(e, nd.maximum_filter(e, footprint=ring)), e)   # no lone top of a few tiles
    groyne = is_('stones'); e = np.maximum(e, np.minimum(e+.17, BERM)*groyne)
    # the ebb way: its landward side is the way, three banks to rest on, its seaward side goes down to the low water line
    rows = np.arange(H); on = [np.flatnonzero(ebb[y]) for y in rows]; ys = np.array([y for y in rows if len(on[y])]); x0 = np.interp(rows, ys, [on[y][0] for y in ys]); x1 = np.interp(rows, ys, [on[y][-1] for y in ys]); x0, x1 = (nd.gaussian_filter1d(v.astype(float), 2) for v in (x0, x1))
    along = np.interp(rows, (352, 372, 676, 696), (BERM, WAY, WAY, BERM))+.012*(1+np.clip(rough(6, 41)[:, 500], -1, 1)); side = np.clip((X-x0[:, None])/(x1-x0+1)[:, None], 0, 1); way = np.repeat(along[:, None], W, 1)
    for y in RESTS: way = np.maximum(way, REST-.055*np.maximum(np.hypot((Y-y)*.75, (side-.25)*9+.35*rough(3, 42))-2.5, 0))
    e = np.where(ebb, way+(SHORE-way)*np.clip((side-.6)/.4, 0, 1)**1.4*np.interp(Y, (352, 366, 684, 694), (0, 1, 1, 0)), e)
    e = np.where(sea, 9, e)
    # under low water: down from the shore line; the south river has the same bed, so the tide runs up it
    iy, ix = nd.distance_transform_edt(none, return_indices=True)[1]; water = sea | none & sea[iy, ix]; e = np.where(water, np.maximum(-.03-.036*dist(~water)-.02*np.clip(rough(6, 51), 0, 2), -.60), e)
    # the beach climbs from the berm; no water at a road or at the cable car's foot
    e = np.where(beach, BERM+.042*dist(flat | ebb | sea), e); e = np.where(water, e, nd.gaussian_filter(np.where(tidal & ~water | beach, e, 0), .8)/np.maximum(nd.gaussian_filter((tidal & ~water | beach).astype(float), .8), 1e-6))
    keep = is_('road') & (Y > 780)
    for x, y in stands('b_station'): keep |= (abs(X-x) <= 4) & (Y <= y+2) & (Y > 815) & (y > 780)
    away = dist(keep); e = np.where(water, e, np.maximum(e, 1.50-.045*np.maximum(away+.9*wx*np.clip(away/4-.5, 0, 1), 0))); floor = np.where(tidal | beach | water, e, 9)
    b = np.where(floor > 1.94, LAND, np.round(FLOOR_ZERO+100*np.maximum(floor, -.60))).astype(int)
    # no hole the sea has no way into, but the painted pools: those hold wet feet's water at any tide
    pool = nd.binary_opening((painted | is_('sea') & ~sea) & (b < LAND), np.ones((3, 3))) & ~main; full = np.full((H, W), 999); q = [(int(b[y, x]), int(y), int(x)) for y, x in zip(*np.nonzero(sea))]; full[sea] = b[sea]; heapq.heapify(q)
    while q:
        v, y, x = heapq.heappop(q)
        for yy, xx in ((y-1, x), (y+1, x), (y, x-1), (y, x+1)):
            if 0 <= yy < H and 0 <= xx < W and full[yy, xx] == 999 and b[yy, xx] < LAND: u = max(v, int(b[yy, xx])); full[yy, xx] = u; heapq.heappush(q, (u, yy, xx))
    filled = (full > b) & (full < 999); full[full == 999] = LAND; out = full-np.where(pool & (full < LAND), np.minimum(2*nd.distance_transform_edt(pool), 5).astype(int), 0)*(full >= FLOOR_ZERO+10)
    print('floor: tiles', int(((out < LAND) & ~none).sum()), 'tiles in holes, filled', int((filled & ~pool).sum()), 'by at most', int((full-b)[filled & ~pool].max(initial=0)), 'over 3', int(((full-b > 3) & filled & ~pool).sum()), 'pool tiles', int(pool.sum()))
    # a lone tree of the wood stands out in the flat: its tile lies as high as the flat round it, else a dry square stays in the flood
    sides = np.array([[0, 1, 0], [1, 0, 1], [0, 1, 0]]); wet_ = (out < LAND).astype(int); trunk = ((k >= K['wood_mixed']) & (k <= K['wood_shore']) | (k == K['tree'])) & (out == LAND) & (nd.convolve(wet_, sides, mode='constant') >= 3)
    out = np.where(trunk, nd.convolve(out*wet_, sides, mode='constant')//np.maximum(nd.convolve(wet_, sides, mode='constant'), 1), out); print('lone trunks in the flood', int(trunk.sum()))
    return out.astype(np.uint8), dict(sea=sea, ebb=ebb, flat=flat, beach=beach, hill=hill, marsh=marsh, pool=pool, tidal=tidal)
def since_low(level, flood):
    """seconds from low water until a rising tide of that height stands at level; inf: it never does"""
    return np.where(np.asarray(level) >= flood, np.inf, TIDE/TPS/(2*np.pi)*np.arccos(np.clip(1-2*np.asarray(level, float)/flood, -1, 1)))
def check_tide(b, zones):
    """walks the tide: what must stay dry does, every bank warns before it is cut off, the ebb way opens and shuts, nobody stays cut off"""
    top_byte = FLOOR_ZERO+int(np.ceil(100*FULL)); half = TIDE/TPS/2; ground = (~solid() & (high == 0) | (b < LAND) & (k == K['sea']) | zones['ebb']) & (k != K['none'])
    def around(x, y, w, h): y, x = int(y), int(x); return b[y-h//2:y-h//2+h, x-w//2:x-w//2+w]
    # what must stay dry at the highest flood of all
    for n, x, y, w, h, new in places: assert around(x, y, w, h).min() == LAND, n
    for u, v in links: assert min(around(*u, 9, 9).min(), around(*v, 9, 9).min()) == LAND, u
    for n in ('road', 'bridge', 'stairs', 'wall', 'hollow', 'log', 'trunk'): assert b[k == K[n]].min() == LAND, n
    for n in ('art38x86', 'art38x92'):
        for x, y in stands(n): assert around(x, y-2, 9, 5).min() == LAND, 'lighthouse'
    for x, y in stands('b_station'): assert around(x, y, 7, 5).min() > top_byte, 'cable car'
    assert (b[high > 0] == LAND).all()
    ways = nd.label(nd.binary_opening(ground & (b > FLOOR_ZERO) & (box(zones['ebb'], 3, 3)), np.ones((4, 4))), np.ones((3, 3)))[0]; assert ways[344, 975] == ways[703, 1011] > 0, 'the ebb way is under 4 wide at low water'
    lab_, n = nd.label(np.isin(k, [K['sea'], K['creek']]) & (zones['ebb'] | zones['flat'] | zones['sea']), np.ones((3, 3))); assert np.bincount(lab_.ravel()).min() >= 25, 'a puddle nobody drew'
    # a flood fill for each hundredth of the level, then a day and two moons of Counters.sea_level looked up in them
    S = slice(330, 960), slice(300, W); B, G, ebb, flat = b[S].astype(int), ground[S], zones['ebb'][S], zones['flat'][S]; lab = lambda m: nd.label(m, np.ones((3, 3)))[0]; at = lambda x, y: (y-S[0].start, x-S[1].start)
    land = lab(G & (B == LAND)); size = np.bincount(land.ravel()); size[0] = 0; home = size[land] > 2000; road_end, beach, north, south = at(872, 897), at(510, 800), at(975, 344), at(1011, 703); strip = G & box(ebb, 3, 3); cut_off, way_open, dry = {}, {}, {}
    for v in range(FLOOR_ZERO, top_byte+1):
        deep = lab(G & (B > v-100*CARRIED)); feet = lab(strip & (B > v-100*SLOW)); cut_off[v] = deep[road_end] != deep[beach]; way_open[v] = feet[north] == feet[south] > 0; dry[v] = int((G & (B > v) & (flat | ebb)).sum())
        if v == FLOOR_ZERO: assert (deep[G & (flat | ebb)] == deep[beach]).all(), 'out of reach at low water'
        wet = B <= v; into = lab(wet & (B < LAND)); sea_ = np.isin(into, np.unique(into[wet & zones['sea'][S]])); late = wet & (B < LAND) & ~sea_; assert (v-B[late]).max(initial=0) <= 5, 'water without a way in'
    moon = np.floor(DAY*2*TIDE/(2*TIDE-DAY)); t = np.arange(0, 2*moon, 30); level = (COMMON+(FULL-COMMON)*np.maximum(0, -np.cos(2*np.pi*t/moon)))*(1+np.cos(2*np.pi*t/TIDE))/2; seen = np.ceil(FLOOR_ZERO+100*level-1e-6).astype(int); day = slice(0, int(DAY//30))
    def spells(x): e = np.diff(np.r_[0, x.astype(int), 0]); return (np.flatnonzero(e < 0)-np.flatnonzero(e > 0))*30/TPS
    hill_, way_ = (np.array([m[v] for v in seen]) for m in (cut_off, way_open)); print('tiles of the flat dry at low water', dry[FLOOR_ZERO], 'middle', dry[FLOOR_ZERO+round(50*COMMON)], 'common flood', dry[FLOOR_ZERO+round(100*COMMON)], 'full moon', dry[top_byte])
    print('the hill in the flat is cut off: over a day', spells(hill_[day]), 's, over the moon', spells(hill_)[1:-1].min(), 'to', spells(hill_).max(), 's'); print('the ebb way is open, wet feet at most: over a day', spells(way_[day]), 's, over the moon', spells(way_)[1:-1].min(), 'to', spells(way_).max(), 's')
    assert max(spells(m).max() for m in (hill_, way_, ~way_)) < TIDE/TPS and len(spells(way_)) >= 2*moon//TIDE-1, 'cut off for good, or never'
    # him on the tiles: best() spreads the highest value of a rule from tile to tile
    ty, tx = np.nonzero(G); index = np.full(G.shape, -1); index[ty, tx] = np.arange(len(ty)); value = B[ty, tx]; V = value.tolist(); edge = np.pad(index, 1, constant_values=-1); where = lambda i: (int(tx[i])+S[1].start, int(ty[i])+S[0].start)
    beside = [(edge[1+dy:edge.shape[0]-1+dy, 1+dx:edge.shape[1]-1+dx][ty, tx].tolist(), float(np.hypot(dy, dx))) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]
    def best(seed, rule):
        s = seed.tolist(); q = [(-v, i) for i, v in enumerate(s) if v > NEVER]; heapq.heapify(q)
        while q:
            v, i = heapq.heappop(q); v = -v
            if v < s[i]: continue
            for n, dl in beside:
                j = n[i]
                if j >= 0 and s[j] < v:
                    u = rule(v, i, j, dl)
                    if u > s[j]: s[j] = u; heapq.heappush(q, (-u, j))
        return np.array(s)
    NEVER = -1e9; at_home = home[ty, tx]; on_flat = flat[ty, tx]; on_ebb = ebb[ty, tx]; way_out = best(np.where(at_home, float(LAND), NEVER), lambda v, i, j, dl: min(v, V[j])); lift = lambda add: np.maximum((np.arange(256)-FLOOR_ZERO)/100+add, 0); left = {}
    for name, flood in (('common', COMMON), ('full moon', FULL)):
        slow, shut = (np.minimum(since_low(lift(d), flood), half).tolist() for d in (SLOW, CARRIED)); stay = [v > FLOOR_ZERO+100*(flood-CARRIED) for v in range(256)]; warned = since_low(lift(WET), flood)[np.maximum(way_out, 0).astype(int)]
        for pace_name, pace in (('walks', WALK_PACE), ('runs', RUN_PACE)):
            def leave(v, i, j, dl):                                           # the last second he can leave j for i, on a rising tide
                m = min(V[i], V[j]); y, w, d = min(v, shut[m]), slow[m], dl/pace; return y-d if y <= w else y-d/SLOW_PACE if y-d/SLOW_PACE >= w else w-d+(y-w)*SLOW_PACE
            safe = best(np.where(at_home, half, NEVER), lambda v, i, j, dl: v if stay[V[j]] else NEVER); rest = np.where(np.array(stay)[value], half, NEVER)
            for goal, seed, who in (('land', safe, on_flat), ('where he can stand', rest, on_ebb)):
                m = np.where(who & (seed < 0) & (value >= FLOOR_ZERO), best(seed, leave)-warned, np.inf); left[name, pace_name, goal] = m; i = int(np.argmin(m)); print(f'{name} flood, he {pace_name} to {goal} at the first wet feet on his way out: {m[i]:.0f} s to spare at the worst tile {where(i)}, too late on {int((m < 0).sum())} of {int(np.isfinite(m).sum())}')
    # across the ebb way from the north, a start every 6 s of a tide
    in_strip = strip[ty, tx].tolist(); start, goal = index[north], index[south]
    for name, flood, pace_name, pace in (('common', COMMON, 'walks', WALK_PACE), ('full moon', FULL, 'walks', WALK_PACE), ('full moon', FULL, 'runs', RUN_PACE)):
        def go(v, i, j, dl):
            depth = flood*(1-math.cos(-v*turn))/2-(min(V[i], V[j])-FLOOR_ZERO)/100
            return NEVER if depth > CARRIED or not in_strip[j] else v-dl/pace/(SLOW_PACE if depth > SLOW else 1)
        turn = 2*math.pi*TPS/TIDE; took = []
        for t0 in range(0, int(2*half), 6): seed = np.full(len(V), NEVER); seed[start] = -t0; arrives = -best(seed, go)[goal]; took.append(arrives-t0 if arrives < -NEVER else np.inf)
        took = np.array(took); print(f'ebb way, {name} tide, he {pace_name}: across in {took.min():.0f} s, from {int(np.isfinite(took).sum())*6} s of the {2*half:.0f} s of a tide'); left['way', name, pace_name] = took.min()
    # the banks: a top of 25 tiles or more that a dip of .05 or more parts from land
    root, top, count, tiles, hers, banks = list(range(len(V))), list(V), [1]*len(V), {}, at_home.tolist(), []
    def find(a):
        while root[a] != a: root[a] = root[root[a]]; a = root[a]
        return a
    for i in np.argsort(-value, kind='stable').tolist():
        tiles[i] = [i]
        for n, _ in beside:
            if n[i] < 0 or n[i] not in tiles and root[n[i]] == n[i]: continue
            p, q = find(i), find(n[i])
            if p == q: continue
            if (hers[p], top[p]) > (hers[q], top[q]): p, q = q, p
            if top[p]-V[i] >= 5 and count[p] >= 25 and not hers[p]: banks.append((count[p], top[p], V[i], i, tiles[p][0]))
            root[p] = q; count[q] += count[p]; tiles[q] += tiles.pop(p)
    print('banks: top, tiles, exit (its height): from wet feet at the exit to the exit shut, to the whole bank wet; common | full moon flood')
    for n, t_, e_, i, j in sorted(banks, reverse=True):
        out = []
        for flood in (COMMON, FULL): a, c, d = (float(since_low(max((v-FLOOR_ZERO)/100+up_, 0), flood)) for v, up_ in ((e_, WET), (e_, CARRIED), (t_, WET))); out.append(', '.join('never' if np.isinf(v) else f'{v-a:.0f} s' for v in (c, d)))
        print(f'  {where(j)}', 'dry' if t_ == LAND else f'{(t_-FLOOR_ZERO)/100:.2f}', n, f'{where(i)} ({(e_-FLOOR_ZERO)/100:.2f}):', ' | '.join(out))
    assert min(left[q].min() for q in (('common', 'walks', 'land'), ('full moon', 'runs', 'land'), ('common', 'walks', 'where he can stand'), ('full moon', 'walks', 'where he can stand'))) >= 0, 'no way back in time'
    assert left['way', 'common', 'walks'] < spells(way_[day]).max() and left['way', 'full moon', 'runs'] < spells(way_)[1:-1].min(), 'the ebb way shuts before he is across'
def check_places(on_foot):
    """every place's box is open ground of one height he can walk to, no road through it but where the place is one; a glade has 2 tiles more on each side"""
    paved = {'spawn': 'road', 'puddle': 'road', 'plank bridge': 'bridge'}
    for n, x, y, w, h, new in places:
        b = spot(x, y, w, h); s = spot(x, y, w, h, 2) if new else b; on = {KINDS[v][0] for v in np.unique(k[s])} & {'road', 'bridge', 'stairs', 'creek', 'stones', 'ebb'}
        assert on <= {paved.get(n)} and (on_foot | (k == K['tree']))[s].all() and on_foot[b].all() and np.ptp(high[s]) == 0, f'{n} at {x} {y} is not free: {on or "not walked to"}'
    print('places free and walked to', len(places))
def check_outline():
    """every edge of the high land can be laid with the rock pieces (rock.txt), roads and river cross it only where WAYS_UP and FALLS say so"""
    t = high.astype(int); down, side = t[:-1]-t[1:], t[:, :-1]-t[:, 1:]; rock = faces(high); passes, mouths = np.zeros((2, H, W), bool); is_ = lambda *names: np.isin(k, [K[n] for n in names])
    def none(m, what): assert not m.any(), f'{what}: {int(m.sum())} spots, the first at column {np.argwhere(m)[0][1]} row {np.argwhere(m)[0][0]}'
    for d in (down, side): none(~np.isin(abs(d), (0, 2, 4, 6)), 'a drop that is not 2, 4 or 6')
    for h in (2, 4, 6):
        for d in range(2, h+3): none((down[:H-d] == h) & (t[1:H-d+1] != t[d:]), f'under a rim {h} high the land is not level for {h+2} rows')
    none(side[:, :-1]*side[:, 1:] < 0, 'a tooth or notch one column wide'); none(down[:-1]*down[1:] < 0, 'a tooth or notch one row high')
    none(side[:, :-1]*side[:, 1:] > 0, 'two sides in neighbouring columns'); none((side[:-1] != 0) & (side[1:] != 0) & (side[:-1] != side[1:]), 'a side whose step changes on the way')
    for x, y, c in WAYS_UP:
        h, top = RISE[c], t[y, x]; s = slice(x-3-h, x+3+h); assert (t[y-h:y+1, s] == top).all() and (t[y+1:y+h+4, s] == top-h).all(), f'the rim is not straight where the road at column {x} row {y} climbs'
        road = k[y-h:y+h+4, s] == K['road']; assert road[:, h+2:h+5].all() and road.sum() == 3*len(road), f'the road at column {x} row {y} does not run straight up'; passes[y+1:y+h+1, x-1:x+2] = True
    for a, b, y, c in FALLS:
        h, top = RISE[c], t[y, a]; s = slice(a-1, b+2); assert (t[y-3:y+1, s] == top).all() and (t[y+1:y+h+3, s] == top-h).all(), f'the rim is not straight over the fall at column {a} row {y}'
        assert (k[y+1:y+h+1, a:b+1] == K['fall']).all() and is_('river', 'pool')[y-3:y+1, a:b+1].all() and is_('river')[y+h+1:y+h+4, s].all(), f'the fall at column {a} row {y} does not go from water to water'; passes[y+1:y+h+1, a:b+1] = mouths[y-3:y+1, a:b+1] = True
    none((k == K['fall']) & ~(rock & passes), 'a fall that is not on a face'); water, way = is_('river', 'pool', 'creek', 'sea', 'fall'), is_('road', 'bridge', 'stairs'); none((water | way) & rock & ~passes, 'water or road on a face')
    for m, what in ((water, 'water'), (way, 'road')): none((side != 0) & m[:, 1:] & m[:, :-1], f'{what} over a side')
    none(is_('bridge') & box(rock, 0, 4), 'a bridge nearer than 4 rows to a face'); bank, side_bank = is_('river')*3+is_('pool')*2, is_('river')*3+is_('pool')
    for d in (1, 2, 3): none((bank[:-d] >= d) & (t[:-d] > t[d:]) & ~mouths[:-d], 'no bank between water and rim'); none((side_bank[:, :-d] >= d) & (t[:, :-d] > t[:, d:]) | (side_bank[:, d:] >= d) & (t[:, d:] > t[:, :-d]), 'no bank between water and side')
    runs = lambda d: [int(b-a) for v in (2, 4, 6) for q in d == v for e in (np.flatnonzero(np.diff(np.r_[0, q.astype(int), 0])),) for a, b in zip(e[::2], e[1::2])]
    for d, what in ((down, 'south'), (-down, 'north')): n = np.bincount(runs(d)); print('rims to the', what, 'by the width of their runs', {i: int(v) for i, v in enumerate(n) if v})
    n = np.bincount(np.array(runs(side.T)+runs(-side.T))); print('sides by their rows', {i: int(v) for i, v in enumerate(n) if v})
if __name__ == '__main__':
    check_outline()
    im = Image.fromarray(k, 'P'); im.putpalette([int(c[i:i+2], 16) for _, c, _ in KINDS for i in (0, 2, 4)]); im.save(OUT+'map.png', optimize=True)
    Image.fromarray(high*16).save(OUT+'map_height.png', optimize=True); os.makedirs(SCRATCH, exist_ok=True); np.savez_compressed(SCRATCH+'land.npz', k=k, high=high, reach=R)
    with open(OUT+'map_links.txt', 'w') as f: how = {(x, y): h for x, y, h in ends}; f.write('the giant woods: a step from one tile to the other, both ways (tiles x y). what stands there (ends.txt):\nring: he goes in to the north, its foot row is y + 1. trunk: to the south, its corner row is y + 2\n'+''.join(f'{a[0]} {a[1]} {how[a]}  {b[0]} {b[1]} {how[b]}\n' for a, b in links))
    n = np.bincount(k.ravel(), minlength=len(KINDS)); print({KINDS[i][0]: int(v) for i, v in enumerate(n)}); wood = n[K['wood_mixed']:K['wood_shore']+1].sum(); print('wood', wood, 'reach', int(R.sum()), 'kept', round(float((k > 0).mean()), 3))
    F_ = walked(); lost = R & ~F_; lab, n = nd.label(lost); big = [(int(v), *(int(q) for q in nd.center_of_mass(lost, lab, i+1)[::-1])) for i, v in enumerate(np.bincount(lab.ravel())[1:]) if v > 40]
    print('reached only over an edge', int(lost.sum()), sorted(big, reverse=True)[:20]); print('open behind a rim', int((np.roll(rim, -1, 0) & F_).sum()))
    check_places(F_)
    both = box(R & inside, 14, 8) & box(R & ~inside, 14, 8); assert not both.any(), 'a view shows a giant wood and the land outside'
    b, zones = sea_floor(); Image.fromarray(b).save(OUT+'map_floor.png', optimize=True); check_tide(b, zones)
