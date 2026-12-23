# puppet.py: the count in every pose. the rig (blender/vampire/game.py) moves, the drawn px are worn: a layer a part, back to
# front: legs, wings, the far arm, the coat, the near arm, the head. the coat (count_coat_<facing>_<level>.txt) hangs row by
# row between the neck and the hem marks: sheared, its middle rows dropped or doubled, its edges kept; the head
# (count_head_<facing>_<level>.txt) sits on the neck mark; standing, both are the pick px for px. the letter m: the wine that
# stays wine at night (the lining's shade, the lips, the boots), every other w turns purple
import functools, glob, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
sys.path[:0] = ['agent/workfiles/art/bodies-tools', 'agent/workfiles/art/vampire']; import cape, glyph
S, A = 'agent/scratch/vampire-levels', 'agent/workfiles/art/vampire'
W, H = 64, 48
AT = {'down': 1, 'right': 1, 'up': 1}  # the picks' cell to the game's, px
TOP, KNEE, HEM, FEET = 34, 40, 45, 46
@functools.lru_cache(maxsize=None)
def grid(name):
    p = f'{A}/{name}.txt'
    return [l for l in open(p).read().split('\n')[1:] if l] if os.path.exists(p) else None
def lay(out, rows, x, y, over=lambda c: True):
    for j, r in enumerate(rows):
        for i, c in enumerate(r):
            if c != '.' and 0 <= y + j < H and 0 <= x + i < W: out[y + j][x + i] = c
@functools.lru_cache(maxsize=None)
def parse(l):
    """shot -> frames: marks and the parts shown; and the .tri's lines a frame"""
    head, frames, names = [], {}, {}
    for line in open(f'{S}/l{l}.tri'):
        w = line.split()
        if w[0] == 'frame': cur = dict(marks={}, parts=set(), lines=[]); frames.setdefault(w[1], []).append(cur); cur['head'] = line; continue
        if not frames: head.append(line); names.update({w[1]: w[2]} if w[0] == 'part' else {}); continue
        if w[0] == 'mark': cur['marks'][w[1]] = (float(w[2]), float(w[3]), float(w[4]))
        if w[0] == 'tri': cur['parts'].add(names[w[1]])
        cur['lines'].append((names[w[1]] if w[0] == 'tri' else '', line))
    return head, frames
LAYERS = {'legs': r'thigh|shin|boot', 'wings': r'wing', 'arm_r': r'(upperarm|forearm|hand)\.R', 'arm_l': r'(upperarm|forearm|hand)\.L',
          'suit': r'(?!cloak|hem|wing|neck).*'}
def split(l, head, frames):
    for k, rx in LAYERS.items():
        with open(f'{S}/l{l}_{k}.tri', 'w') as o:
            o.writelines(head)
            for fs in frames.values():
                for f in fs: o.write(f['head']); o.writelines(t for n, t in f['lines'] if not n or re.match(rx, n))
def raster(px, l, layer, shot):
    a = subprocess.run([px, 'raster', f'{S}/l{l}_{layer}.tri', shot], capture_output=True, text=True)
    rows = [q.replace(' ', '') for q in a.stdout.split('\n') if q and q[0] != '#']
    if not rows: return None
    n = len(rows[0]) // W
    return [[r[i * W:i * W + W] for r in rows][-H:] for i in range(n)]
def rnd(v): return int(v + 0.5) if v >= 0 else -int(-v + 0.5)
def hang(coat, neck, back, front, sink, lift):
    """the coat's rows: neck and lift move its top and its hem (px down), back and front its hem's two edges sideways"""
    top, hem = TOP + sink, HEM + lift
    n, have = hem - top + 1, HEM - TOP + 1
    pick = list(range(have)); mid = [k for k in range(2, have - 3)]
    while len(pick) > n: pick.remove([k for k in pick if k in mid][len([k for k in pick if k in mid]) // 2])
    k = 0
    while len(pick) < n: pick.insert(pick.index(mid[len(mid) // 2 - 1 + k % 3]), mid[len(mid) // 2 - 1 + k % 3]); k += 1
    edges = []
    for i, k in enumerate(pick + [have]):
        ink = [x for x, c in enumerate(coat[k]) if c != '.']
        if not ink: continue
        a, b = ink[0], ink[-1]; t = min(1.0, max(0.0, i / max(1, n - 1))) ** 1.3
        a2, b2 = a + rnd(neck + (back - neck) * t), b + rnd(neck + (front - neck) * t)
        if edges and i < n - 2:  # where the drawn edge runs outwards it still does: no teeth
            _, _, _, c, d, c2, d2 = edges[-1]; a2, b2 = min(a2, c2) if a <= c else a2, max(b2, d2) if b >= d else b2
        edges.append([i, k, t, a, b, a2, b2])
    for p, q, r in zip(edges, edges[1:], edges[2:]):  # nor a row standing out alone where none is drawn so
        if q[0] >= n - 1: break
        if not (q[3] < p[3] and q[3] < r[3]): q[5] = max(q[5], min(p[5], r[5]))
        if not (q[4] > p[4] and q[4] > r[4]): q[6] = min(q[6], max(p[6], r[6]))
    out = []
    for i, k, t, a, b, a2, b2 in edges:
        w, w2 = b - a + 1, max(6, b2 - a2 + 1); row = {}
        for x in range(w2):
            if x < 3: q = x
            elif x >= w2 - 3: q = w - (w2 - x)
            else:  # a px wider or narrower shows at the back edge alone, the folds stay straight
                q = w - (w2 - x) if abs(w2 - w) < 2 else 3 + int((x - 3 + 0.5) * (w - 6) / max(1, w2 - 6))
                q = min(w - 4, max(3, q))
            row[a2 + x] = coat[k][a + min(w - 1, max(0, q))]
        out.append((top + i, row))
    return out
# the feet as the picks draw them, cell px: facing down and up the soles' left px at level 1 and above, facing right one shape
SOLES = {1: (17, 20), 2: (16, 20)}
# the walk's own keys, a frame each: he rides up a px as he passes, coat, collar and head as one; the cloth is cape.py's
RIDE = (0, 0, -1, 0, 0, -1)
def feet(out, f, l, at, near, far, hem):
    """near and far: (sideways, up) of the two feet off their rest; a lifted one is under the coat unless the coat is up too"""
    def put(x, y, c):
        if 0 <= y < H and 0 <= x < W: out[y][x] = c
    if f == 'right':
        if l > 1 and near == far == (0, 0):  # at rest both boots side by side, as picked
            for j, g in enumerate(('mmmmuuk', 'kkkkkk.')):
                for i, c in enumerate(g):
                    if c != '.': put(29 + at + i, 46 + j, c)
            return
        for (dx, dy), glyphs in ((d, g) for d, g in ((far, ('kmmk', '.kk.')), (near, ('mmuuk', 'kkkk.'))) if abs(d[0]) < (3 if d is far else 4) and d[1] > -2 and (d is near or hem >= HEM)):
            for j, g in enumerate(glyphs):
                for i, c in enumerate(g):
                    if c != '.': put((19 if len(g) == 5 else 20) + 12 + at + dx + i, 46 + j + dy, c)
        return
    pairs = zip(SOLES[min(l, 2)], (near, far) if f == 'down' else (far, near))
    for x0, (dx, dy) in pairs:
        if dy < 0 and 46 + dy <= hem: continue
        for i in (0, 1): put(x0 + 12 + at + dx + i, 46 + dy, 'm'); put(x0 + 12 + at + dx + i, 47 + dy, 'k')
# facing right, a frame each, px: the neck ahead, the hem ahead, the hem up, the neck up; then his boot: the glyph, its left px from the hem's
# front edge (or back edge, trailing), its top from the hem. the leap lies along its flight, the pull leans back on a braced boot
BOOT = {'braced': ('kkk..', 'mmmk.', 'kmuuk', 'kkkkk'), 'kick': ('..kkk', 'kkmuk', 'mmmuk', 'kkmuk', '..kkk'), 'trail': ('.kkk', 'kumm', '.kkk')}
LEAN = {('bite', 1): (3, -3, -3, -3, 'trail', -1, -2), ('bite', 2): (3, -3, -2, -2, 'trail', -1, -2), ('bite', 3): (3, -2, -1, -2, 'trail', -1, -2),
        ('bite', 4): (-1, 1, -1, 0, 'kick', -1, -7), ('tear', 1): (0, 2, 0, 0, 'braced', -1, -2), ('tear', 2): (-1, 2, 0, 0, 'braced', -1, -2),
        ('tear', 4): (-1, 3, 0, 0, 'braced', 0, -2), ('tear', 5): (-2, 3, 0, 0, 'kick', -1, -6)}
# the coat thrown open, by level: the hem's reach from his middle, its points and how deep it is cut between them
WING = {1: (10, 1, 1), 2: (14, 2, 2), 3: (18, 3, 3)}
def wing(out, f, l, at, side, shoulder, hand, hem):
    """one half of the open coat, hung from the arm: the lining facing down, the cloth from behind; ribs run from the hand"""
    reach, points, cut = WING[l]; mid = 32 + at; sx, sy = mid + side * 4, shoulder; hx, hy = hand; hx = max(hx * side, (sx + side * 4) * side) * side
    far = mid + side * reach; shape = set()
    tips = [mid + side * (3 + (reach - 3) * k / points) for k in range(points + 1)]
    for x in range(W):
        u = (x + 0.5 - mid) * side
        if u < 2: continue
        for y in range(H):
            v = min(1.0, max(0.0, (y - hy) / max(1.0, hem - hy)))
            edge = (hx - mid) * side + (reach - (hx - mid) * side) * v ** 0.7
            if u > edge: continue
            along = min(1.0, max(0.0, (x + 0.5 - sx) / (hx - sx) if hx != sx else 0)); top = sy + (hy - sy) * along
            q = max(0.0, (u - 3) / max(1, reach - 3)) * points; low = hem - cut * (1 - abs(2 * (q % 1) - 1)) - (1 if l == 1 and u > 7 else 0)
            if top <= y <= low: shape.add((x, y))
    lit = side < 0
    for x, y in shape:
        rim = any((x + a, y + b) not in shape for a, b in ((side, 0), (0, 1), (0, -1)))
        near = (x + side, y) in shape and (x + 2 * side, y) not in shape
        rib = any(abs((hx + (t - hx) * (y - hy) / max(1, hem - hy)) - (x + 0.5)) < 0.6 for t in tips[1:-1]) and y > hy + 1
        if f == 'up': c = 'k' if rim else 'w' if (near and lit) or rib or (lit and abs(x - hx) < 3 and y < hy + 5) else 'k'
        else: c = 'k' if rim else 'm' if near and lit or rib or (x + 0.5 - mid) * side < 6 or y < hy + 2 else 'r'
        out[y][x] = c
def loose(g):
    """px hanging on the figure by one corner alone"""
    at = lambda x, y: 0 <= x < W and 0 <= y < H and g[y][x] != '.'
    return [(x, y) for y in range(H) for x in range(W) if at(x, y) and sum(at(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)) == 2
            and not any(at(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
def clean(g):
    """a lone speck off the body goes, a hole of one px in it is ink"""
    left = {(x, y) for y in range(H) for x in range(W) if g[y][x] != '.'}; parts = []
    while left:
        todo = [left.pop()]; part = set(todo)
        while todo:
            x, y = todo.pop()
            for a in (-1, 0, 1):
                for b in (-1, 0, 1):
                    if (x + a, y + b) in left: left.remove((x + a, y + b)); part.add((x + a, y + b)); todo.append((x + a, y + b))
        parts.append(part)
    for part in sorted(parts, key=len)[:-1]:
        for x, y in part: g[y][x] = '.'
    for y in range(1, H - 1):
        for x in range(1, W - 1):
            if g[y][x] == '.' and all(g[y + b][x + a] != '.' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): g[y][x] = 'k'
    return [len(p) for p in sorted(parts, key=len)[:-1]]
def neck(shot, f, i, fr, rest):
    """the head's way from its rest, px: the rig's, the lean's or the walk's own"""
    x, y = (rnd(fr['marks']['neck'][a] - rest['marks']['neck'][a]) for a in (0, 1))
    lean = LEAN.get((shot[5:].rsplit('_', 1)[0], i)) if f == 'right' else None
    if lean: return x + lean[0], y + lean[3]
    return (x, RIDE[i]) if '_walk_' in shot else (x, y)
def bows(shot, i): return shot == 'vamp_bite_right' and i in (1, 2, 3)  # the teeth lead: the head bowed over them
def bow(row): return 2 if row < 5 else 1 if row < 9 else 0
def hand_px(arm, at):
    """the hand's own px of a rastered arm, its ink rim with it; a hand turned away has none: the sleeve's end at the mark"""
    ink = {(x, y): c for y, r in enumerate(arm) for x, c in enumerate(r) if c != '.'}; white = [q for q, c in ink.items() if c == 'W']
    if not white: return {q for q in ink if abs(q[0] + 0.5 - at[0]) <= 2 and abs(q[1] + 0.5 - at[1]) <= 2}
    return {q for q in ink if any(abs(q[0] - a) < 2 and abs(q[1] - b) < 2 for a, b in white)}
@functools.lru_cache(maxsize=None)
def head_px(f, nx, ny, bowed=False):
    return {(20 + AT[f] + nx + x + (bow(y) if bowed else 0), 21 + ny + y + bowed) for h in (1, 2) for y, r in enumerate(grid(f'count_head_{f}_{h}')) for x, c in enumerate(r) if c != '.'}
FAR = 6
def clear(f, arm, at, nx, ny, bowed=False):
    """how far an arm moves so the drawn head and collar, wider than the rig's, cut nothing of its hand: outwards, then down. None:
    it is behind the head, or too far in to come out"""
    hand, head = hand_px(arm, at), head_px(f, nx, ny, bowed); hid = len(hand & head)
    if not hid: return 0, 0
    if f == 'right' and hid == len(hand): return None
    if not any('W' in r for r in arm): return None if 2 * hid >= len(hand) else (0, 0)  # a sleeve with no hand to show stays or goes
    side = 1 if f == 'right' or at[0] > 32 else -1
    ways = [(x + 1.2 * y, side * x, y) for x in range(FAR + 1) for y in range(4) if not {(a + side * x, b + y) for a, b in hand} & head]
    return min(ways)[1:] if ways else None
def pose(l, f, fr, rest, layers, i, shot):
    m, r = fr['marks'], rest['marks']; d = lambda k, a: m[k][a] - r[k][a]
    out = [['.'] * W for _ in range(H)]; at = AT[f]; h = min(l, 2)
    L = lambda k: layers[k][i] if layers.get(k) and i < len(layers[k]) else None
    nx, ny = neck(shot, f, i, fr, rest)
    hands = {'arm_r': m['hand'], 'arm_l': m['hand_l']}; still = {'arm_r': r['hand'], 'arm_l': r['hand_l']}
    cloak, spread = 'cloak' in fr['parts'], any('wing' in p for p in fr['parts']) and f != 'right' and all(abs(h[0] - 32) >= 8.5 and h[1] < 39 + ny for h in hands.values())
    # an arm at his side is under the coat; one held out lies over it, from behind too
    def out_there(k):
        h, q = hands[k], still[k]
        if not L(k): return False
        if f == 'right': return h[0] - q[0] > 2.5 or h[1] - q[1] < -4
        return abs(h[0] - 32) >= 7 or (f == 'down' and h[1] - q[1] < -5)
    shown = [k for k in ('arm_l', 'arm_r') if out_there(k) and '_walk_' not in shot]  # walking, the hand rests on his chest
    up = set(shown); moved = {k: clear(f, L(k), hands[k], nx, ny, bows(shot, i)) if cloak else (0, 0) for k in shown}; shown = [k for k in shown if moved[k]]
    hands = {k: (h[0] + moved[k][0], h[1] + moved[k][1], h[2]) if moved.get(k) else h for k, h in hands.items()}
    if not cloak:
        lay(out, [r if y < 44 else [c if c != 'w' else 'm' for c in r] for y, r in enumerate(L('suit'))], 0, 0)
    else:
        if f != 'right': lay(out, L('legs'), 0, 0)
        sink, lift = ny, min(0, rnd(d('hips', 1)))
        if spread:
            for x, y, _ in hands.values(): wing(out, f, l, at, 1 if x > 32 else -1, 35 + ny, (x + at, y), HEM + lift)
        if f == 'right' and 'arm_l' in shown: lay(out, L('arm_l'), *moved['arm_l'])
        coat = grid('count_coat_down_open') if spread and f == 'down' else ('arm_r' in up and grid(f'count_coat_{f}_{l}_bare')) or grid(f'count_coat_{f}_{l if not spread else 1}')
        back, front = (d('hem', 0), d('hips', 0)) if f == 'right' else (d('hem', 0),) * 2
        lean = LEAN.get((shot[5:].rsplit('_', 1)[0], i)) if f == 'right' else None
        ahead, back, front = d('neck', 0), max(-6, min(3, back)), max(-3, min(3, front))
        if lean: ahead += lean[0]; back = front = lean[1]; lift += lean[2]
        step = lambda k: (rnd(d(k, 0) * 1.4), min(0, rnd(d(k, 1) + 0.2)))
        near, far = step('foot'), step('foot_l')
        if '_walk_' in shot:
            lift = RIDE[i]
            if f != 'right': near, far = (0, -(i in (1, 2))), (0, -(i in (4, 5)))
            for (x, y), c in cape.flow(coat, f, l, i).items():
                if 0 <= TOP + y + lift < H and 0 <= x + 12 + at + nx < W: out[TOP + y + lift][x + 12 + at + nx] = c
            hung = []
        else: hung = hang(coat, ahead, back, front, sink, lift)
        for y, row in hung:
            for x, c in row.items():
                if y == FEET + lift and c in 'wmu': c = 'k'
                if y <= FEET + lift and c != '.' and 0 <= y < H and 0 <= x + 12 + at < W: out[y][x + 12 + at] = c
        if lean:
            boot, dx, dy = lean[4:]; row = dict(hung).get(HEM + lift + dy + 2, hung[-3][1]); edge = min(row) if boot == 'trail' else max(row)
            lay(out, BOOT[boot], edge + dx + 12 + at, HEM + lift + dy)
        if not lean or lean[4] == 'braced': feet(out, f, l, at, near, (9, 0) if lean else far, HEM + lift)
        for k in ('arm_r',) if f == 'right' else ('arm_l', 'arm_r'):
            if k in shown: lay(out, L(k), *moved[k])
    while '_change_' not in shot and (hanging := loose(out)):  # the change is picked as it is
        for x, y in hanging: out[y][x] = '.'
    head = grid(f'count_head_{f}_{h}')
    if bows(shot, i):
        for j, row in enumerate(head): lay(out, [row], 20 + at + nx + bow(j), 22 + ny + j)
    else: lay(out, head, 20 + at + nx, 21 + ny)
    worn_head = head_px(f, nx, ny, bows(shot, i))
    for x, y in [(x, y) for y in range(1, H - 1) for x in range(1, W - 1) if out[y][x] == 'r' and (x, y) not in worn_head and '.' in (out[y][x - 1], out[y][x + 1], out[y - 1][x], out[y + 1][x])]: out[y][x] = 'k'
    clean(out)
    return [''.join(q) for q in out]
def worn(g, night): return [r.replace('w', 'p').replace('m', 'w') if night else r.replace('m', 'w') for r in g]
got = {}  # the rig's layers, rastered once for every level and coat
def render(level, rx='.', night=False):
    px = max(glob.glob('.zig-cache/o/*/px'), key=os.path.getmtime); head, frames = parse(1)
    shots = [s for s in frames if re.search(rx, s)]; jobs = [(k, s) for s in shots for k in LAYERS]
    todo = [j for j in jobs if j not in got]
    with ThreadPoolExecutor(12) as p: got.update(zip(todo, p.map(lambda j: raster(px, 1, *j), todo)))
    out = {}
    for s in shots:
        f = s.rsplit('_', 1)[1]; rest = frames[f'vamp_idle_{f}'][0]
        out[s] = [pose(level, f, fr, rest, {k: got[k, s] for k in LAYERS}, i, s) for i, fr in enumerate(frames[s])]
        if '_idle_' in s:  # the pick itself: standing and breathed out
            for i, src in enumerate((0, 6)): drawn = out[s][i]; out[s][i] = pick(level, f, src, night) or worn(drawn, night)
        else: out[s] = [worn(g, night) for g in out[s]]
    return out
def pick(l, f, i, night=False):
    from PIL import Image
    p = f'agent/workfiles/art/picks/vampire-body-{"night" if night else "count"}-{f}-{l}.png'
    if not os.path.exists(p): return None
    a = Image.open(p).convert('RGBA').crop((i * W, 0, i * W + W, H)); q = a.load()
    return [''.join('.' if x < AT[f] or not q[x - AT[f], y][3] else glyph.BACK[q[x - AT[f], y][:3]] for x in range(W)) for y in range(H)]
def marks(shot):
    """shot -> a frame each: hand, hand_l, neck, eyes, mouth, px in the 48 px cell (64 less 8 a side): the drawn head's place, not the rig's"""
    _, frames = parse(1); f = shot.rsplit('_', 1)[1]; rest = frames[f'vamp_idle_{f}'][0]['marks']; out = []
    for i, fr in enumerate(frames[shot]):
        m = dict(fr['marks']); nx, ny = neck(shot, f, i, fr, dict(marks=rest))
        if 'cloak' in fr['parts'] and '_walk_' not in shot:
            for k, a in (('hand', 'arm_r'), ('hand_l', 'arm_l')):
                g = got.get((a, shot)); way = clear(f, g[i], m[k], nx, ny, bows(shot, i)) if g and i < len(g) else None
                if way: m[k] = (m[k][0] + way[0], m[k][1] + way[1], m[k][2])
        bowed = (1, 1) if bows(shot, i) else (0, 0); x, y = 12 + AT[f] + nx, 21 + ny
        at = {'neck': (11, 14), 'eyes': EYES[f], 'mouth': MOUTH[f]}
        out.append({**{k: (rnd(m[k][0]) - 8, rnd(m[k][1])) for k in ('hand', 'hand_l')},
                    **{k: (x + a + (bowed[0] if k != 'neck' else 0), y + b + (bowed[1] if k != 'neck' else 0)) for k, (a, b) in at.items()}})
    return out
# in the drawn heads' own px: between the eyes, and the lips; facing up behind the head
EYES, MOUTH = {'down': (11, 9), 'right': (14, 9), 'up': (11, 9)}, {'down': (11, 11), 'right': (14, 11), 'up': (11, 10)}
def sheet(rows, path, K=3, per=12, w=52):
    """rows: [(label, cell)] in a page of cells on grass"""
    from PIL import Image, ImageDraw
    o = Image.new('RGB', (per * w, (len(rows) + per - 1) // per * 50), (140, 200, 80))
    for k, (n, g) in enumerate(rows):
        for y in range(H):
            for x in range(6, 6 + w):
                if g and g[y][x] in glyph.RGB and g[y][x] != '.': o.putpixel((k % per * w + x - 6, k // per * 50 + y), glyph.RGB[g[y][x]])
    o = o.resize((o.width * K, o.height * K), 0); d = ImageDraw.Draw(o)
    for k, (n, g) in enumerate(rows): d.text((k % per * w * K + 2, k // per * 50 * K + 1), n, fill=(0, 0, 0))
    o.save(path); print(path, o.size, len(rows))
if __name__ == '__main__' and sys.argv[1] == 'split': split(1, *parse(1))  # after look.sh: a .tri a layer
elif __name__ == '__main__':  # puppet.py <regex> <out> [scale] [levels] [cells a row]: each shot (NIGHT=1: the night coat), its levels under each other
    rx, path = sys.argv[1:3]; K = int(sys.argv[3]) if len(sys.argv) > 3 else 4; ls = [int(c) for c in (sys.argv[4] if len(sys.argv) > 4 else '123')]
    per = int(sys.argv[5]) if len(sys.argv) > 5 else 0; cells = {l: render(l, rx, 'NIGHT' in os.environ) for l in ls}; rows = []
    if per:
        for s in cells[ls[0]]:
            for l in ls: rows += [(f'{s[5:]} {i} L{l}' if len(ls) > 1 else f'{s[5:].rsplit("_", 1)[0]} {i}', c) for i, c in enumerate(cells[l][s])]
    else:
        per = max(len(c) for c in cells[ls[0]].values())
        for s in cells[ls[0]]:
            for l in ls: c = cells[l][s]; rows += [(f'{s[5:]} {i} L{l}', q) for i, q in enumerate(c)] + [('', None)] * (per - len(c))
    sheet(rows, path, K, per)
