"""the land's source: raw.npz, raw.json (the picked cape a tile), places.txt + the decisions of kb/design/world.txt -> map.png (a colour a ground),
map_height.png (tiles over the sea), map_links.txt (the ways into the giant woods, both ends). Checks itself: python3 compose.py"""
import json, os, re, heapq, numpy as np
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
# grounds
g = z['ground']; k = np.full((H, W), K['grass'], np.uint8); wet = z['wet']
k[g == C['lime']] = K['lawn']; k[g == C['purple']] = K['heather']; k[(g == C['sand']) | ((g == C['orange']) & (Y > 780) & (X > 640))] = K['sand']; k[g == C['peach']] = K['flat']
low = (Y > 800) & (X > 320); above = np.maximum.accumulate(k == K['flat'], 0); cold = low & ~z['sea'] & np.isin(g, [C['sky'], C['navy'], C['snow'], C['blue']])
k[cold & ~above] = K['stones']; k[cold & above] = K['creek']; k[low & above & (g == C['orange'])] = K['flat']
pond = ell(198, 352, 122, 54); k[pond & (g == C['green']) | pond & (g == C['navy'])] = K['moss']
k[wet] = K['river']; k[z['sea'] | ((Y > 860) & wet) | ((X > 960) & wet)] = K['sea']; k[wet & pond & np.isin(g, [C['ink'], C['navy']])] = K['pool']; ebb = (X > 940) & (Y > 330) & (Y < 716) & np.isin(g, [C['peach'], C['orange']]); k[ebb] = K['ebb']; k[wet & (Y < 90) & (X > 360) & (X < 730)] = K['pool']
fall = (g == C['sky']) & (Y < 200); k[fall] = K['fall']
for i in range(2): k[z[f'field{i}'] & ~wet] = K['field']
k[z['beds0'] & (k != K['road'])] = K['lawn']
# heights in tiles: each cliff adds its own; what was 5.5 tiles in the sketch is 4 (kb: a piece climbs 2 or 4)
high = np.zeros((H, W), np.uint8)
for i, (px, _) in enumerate(r['cliff']): high[nd.binary_opening(z[f'cliff{i}'], np.ones((3, 3)))] += {12: 2, 22: 4, 30: 6}[px]
def faces(h):
    f = np.zeros((H, W), np.uint8)
    for d in range(1, 11): up = np.zeros_like(h); up[d:] = h[:-d]; q = up.astype(int)-h >= d; f[q] = np.maximum(f[q], d)
    return f > 0
face = faces(high)
# woods
river = nd.distance_transform_edt(~((k == K['river']) & (X < 330)))
for i in range(5):
    m = z[f'wood{i}'] & ~wet
    if i == 0: t = np.full((H, W), K['wood_groves']); t[Y < 262] = K['wood_rowan']; t[river < 34] = K['wood_river']; t[ell(510, 590, 175, 105)] = K['wood_mixed']
    else: t = np.full((H, W), {1: K['wood_rowan'], 2: K['wood_pine'], 3: K['wood_river'], 4: K['wood_shore']}[i])
    if i == 1: t[Y < 70] = K['wood_pine']
    k[m] = t[m]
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
for x, a, b, w in ((522, 140, 200, 3), (396, 94, 142, 3), (546, 306, 332, 3), (507, 280, 312, 3)): lay(line([(x, a), (x, b)], w, True))
lay(line([(546, 330), (558, 334)], 3)); lay(line([(507, 304), (530, 312), (546, 312)], 3))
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
    m = line([((196+x)*3, wall_foot[(196+x)*3]+2), ((194+x)*3, (280+l*.5)*3), ((191+x)*3, (280+l)*3)], 3); box_ = box(m, 1, 0) & (k == K['creek']); k[box_] = K['flat']; k[m & (k != K['sea'])] = K['stones']
# giant woods: a rim seen from outside, the inside set back so that no view shows both, joined by a step through (links)
FLOOR = ('bog', 'floor', 'petals'); links, inside = [], np.zeros((H, W), bool)
places = [(m[1].strip(), int(m[2]), int(m[3]), int(m[4]), int(m[5]), bool(m[6])) for m in re.finditer(r'^ *\d+ (.+?)  +was .+? at +(\d+) +(\d+) +(\d+) x (\d+) *(new)?', open(OUT+'places.txt').read(), re.M)]
rng = np.random.default_rng(12); INSET = (29, 23)                              # twice the widest view (420 x 240 px, layout.max_view) and a crown
gates = {0: ((276, 559), (188, 427)), 1: ((513, 451), (508, 345)), 2: ((750, 558), (856, 427))}; moved = {}; ends = []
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
    mids = []
    for n, x, y, w, h, new in places:
        if new and giant[y, x] == i+1:
            fit = shut(room, w//2+2, h//2+2); fy, fx = np.nonzero(fit); j = np.argmin(np.hypot(fx-x, fy-y)); moved[n] = (int(fx[j]), int(fy[j]), w, h); mids.append(moved[n])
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
# rooms cut into the woods for the mobs to come, each with a way 3 wide to the nearest open ground
def solid(): return ~WALK[k] | (faces(high) & (k != K['road']) & (k != K['bridge']))
def reach():
    f = ~solid(); lab, _ = nd.label(f); s = {lab[594, 510]}; more = True
    while more:
        more = False
        for (ax, ay), (bx, by) in links:
            p, q = lab[ay-2:ay+4, ax-2:ax+3], lab[by-2:by+3, bx-2:bx+3]; p, q = set(p[p > 0]), set(q[q > 0])
            if (p & s and not q <= s) or (q & s and not p <= s): s |= p | q; more = True
    return np.isin(lab, [v for v in s if v])
for n, x, y, w, h, new in places:
    if not new or n in moved: continue
    if giant[y, x]: continue
    R = reach() & (giant == 0); d, (iy, ix) = nd.distance_transform_edt(~R | np.isin(k, [K['bridge']]), return_indices=True); to = (int(ix[y, x]), int(iy[y, x])); wob = rng.integers(-6, 7)
    room = ((X-x)/(w/2+2.5))**4+((Y-y)/(h/2+2.5))**4 <= 1; way = line([(x, y), ((x+to[0])/2+wob, (y+to[1])/2+wob), to], 3); woods = (k >= K['wood_mixed']) & (k <= K['wood_shore'])
    k[(room | way) & woods] = K['grass']; moved[n] = (x, y, w, h); print('cut', n, (x, y), 'way to', to, round(float(d[y, x])))
# a fight needs open ground: no loose tree inside a place
ground = nd.distance_transform_edt(k == K['tree'], return_indices=True)[1]
for n, x, y, w, h, new in places:
    x, y = moved.get(n, (x, y))[:2]; b = (slice(y-h//2, y-h//2+h), slice(x-w//2, x-w//2+w)); t = k[b] == K['tree']; k[b][t] = k[ground[0][b][t], ground[1][b][t]]
# side ways to land that no road reached: the lowest step's west lawn, three hills
for pts in (((208, 223), (208, 212), (222, 202), (224, 188)), ((388, 664), (388, 680), (366, 678), (353, 664), (338, 646)), ((600, 670), (600, 686), (566, 692), (524, 686)), ((872, 880), (872, 897))):
    lay(line(pts, 3))
# high land that ends to the north: a closed wood below it, its crowns cut by the rim, no way behind (the user 2026-12-23)
rim = np.zeros((H, W), bool); rim[1:] = high[1:] > high[:-1]; deep = 3+np.round(3*nd.gaussian_filter1d(np.random.default_rng(5).random(W), 2.5, mode='wrap').clip(.3, .7)*2.5-2.25).astype(int)
WOODS = (k >= K['wood_mixed']) & (k <= K['wood_shore']); kind = k[tuple(nd.distance_transform_edt(~WOODS, return_indices=True)[1])]; kind[Y > 780] = K['wood_shore']
kept = np.zeros((H, W), bool)
for n, x, y, w, h, new in places: x, y = moved.get(n, (x, y))[:2]; kept[y-h//2:y-h//2+h, x-w//2:x-w//2+w] = True
SOFT = np.isin(k, [K[q] for q in ('grass', 'lawn', 'heather', 'moss', 'sand', 'flat', 'petals', 'tree')]); behind = np.zeros((H, W), bool)
for y, x in zip(*np.nonzero(rim)):
    for d in range(1, deep[x]+1):
        for e in ((0,) if d > 1 else (-1, 0, 1)):
            if 0 <= y-d and 0 <= x+e < W and high[y-d, x+e] == high[y-1, x]: behind[y-d, x+e] = True
side = nd.maximum_filter(np.where(behind, high+1, 0), (1, 5)) == high+1; behind |= side & (nd.maximum_filter(high, (1, 7)) > high)  # its ends stand round the corner
print('behind the rims', int((behind & SOFT).sum()), 'left open for a place', int((behind & kept & SOFT).sum()), 'not soft', {KINDS[v][0] for v in np.unique(k[behind & ~SOFT])})
behind &= SOFT & ~kept; k[behind] = kind[behind]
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
k[~below] = K['none']; high[~below] = 0
if __name__ == '__main__':
    im = Image.fromarray(k, 'P'); im.putpalette([int(c[i:i+2], 16) for _, c, _ in KINDS for i in (0, 2, 4)]); im.save(OUT+'map.png', optimize=True)
    Image.fromarray(high*16).save(OUT+'map_height.png', optimize=True); os.makedirs(SCRATCH, exist_ok=True); np.savez_compressed(SCRATCH+'land.npz', k=k, high=high, reach=R)
    with open(OUT+'map_links.txt', 'w') as f: how = {(x, y): h for x, y, h in ends}; f.write('the giant woods: a step from one tile to the other, both ways (tiles x y). what stands there (ends.txt):\nring: he goes in to the north, its foot row is y + 1. trunk: to the south, its corner row is y + 2\n'+''.join(f'{a[0]} {a[1]} {how[a]}  {b[0]} {b[1]} {how[b]}\n' for a, b in links))
    n = np.bincount(k.ravel(), minlength=len(KINDS)); print({KINDS[i][0]: int(v) for i, v in enumerate(n)}); wood = n[K['wood_mixed']:K['wood_shore']+1].sum(); print('wood', wood, 'reach', int(R.sum()), 'kept', round(float((k > 0).mean()), 3))
    S = solid() | False; bad = []
    for n, x, y, w, h, new in places:
        x, y = moved.get(n, (x, y))[:2]; b = (slice(y-h//2, y-h//2+h), slice(x-w//2, x-w//2+w)); hit = [KINDS[v][0] for v in np.unique(k[b][S[b]])]
        if hit or not R[b].any(): bad.append((n, x, y, w, h, hit, bool(R[b].any())))
    F_ = walked(); lost = R & ~F_; lab, n = nd.label(lost); big = [(int(v), *(int(q) for q in nd.center_of_mass(lost, lab, i+1)[::-1])) for i, v in enumerate(np.bincount(lab.ravel())[1:]) if v > 40]
    print('reached only over an edge', int(lost.sum()), sorted(big, reverse=True)[:20]); print('open behind a rim', int((np.roll(rim, -1, 0) & F_).sum()))
    print('places not walked to', [n for n, x, y, w, h, new in places if not F_[moved.get(n, (x, y))[1], moved.get(n, (x, y))[0]]])
    both = box(R & inside, 14, 8) & box(R & ~inside, 14, 8); print('tiles seen from inside and outside', int(both.sum()))
    print('places', len(places), 'moved', len(moved), 'bad', *bad, sep='\n  ')
