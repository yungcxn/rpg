# skulls.py: the dragon's drawn heads for drake.py. letters are roles, not colours: M hide, L its light, D its shade, E eye, T tooth, u tongue,
# H horn, h its shade, k ink. faces shut from the front and the side are the picked ones (bodies/heads.txt), the rest is skulls.txt:
# views front, quarter (turned half to us), side, away (turned half from us), back; every one faces right; a head line: view level pivot rows left out while ajar
import functools, math, os
HERE = os.path.dirname(os.path.abspath(__file__)); FACE, PAW = {}, {}
for path, table in (('bodies/heads.txt', 0), ('skulls.txt', 1)):
    cur = None
    for l in open(f'{HERE}/{path}'):
        w = l.split()
        if not w: continue
        if len(w) == 1: cur[1].append(w[0]) if cur else None; continue
        if table: cur = FACE.setdefault((w[0], int(w[1])), ((int(w[2]), int(w[3])), [], set(map(int, w[4:]))))
        elif w[0] == 'face': cur = FACE.setdefault(({'down': 'front', 'right': 'side'}[w[1]], int(w[2])), ((int(w[3]), int(w[4])), [], set()))
        else: cur = PAW.setdefault(int(w[2]), ((int(w[3]), int(w[4])), [], set())) if w[1] == 'down' else None
_t = {}; exec(open(f'{HERE}/bodies/horns.py').read(), _t); DOWN = {l: _t['HORN']['a', str(l), 'down']['back'] for l in (1, 2, 3)}; SIDE = {l: _t['HORN']['a', str(l), 'right']['front'] for l in (1, 2, 3)}
LIT = [1]                                            # -1 while a head that will be mirrored is drawn: the light stays upper left
def curve(pts, n=16):
    out = []
    for k in range(len(pts) - 1):
        p = [pts[max(k - 1, 0)], pts[k], pts[k + 1], pts[min(k + 2, len(pts) - 1)]]
        for j in range(n + 1): t = j / n; out.append([0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*p)])
    return out
def horn(px, pts, light='H', dark='h', under=False):
    """a tapered curve into px: pts (x, y, radius) round the pivot, root first; its ink where nothing is; under: only where px is empty"""
    own = {}; line = curve(pts); r = max(p[2] for p in pts) + 1; xs = [p[0] for p in line]; ys = [p[1] for p in line]
    for y in range(math.floor(min(ys) - r), math.ceil(max(ys) + r) + 1):
        for x in range(math.floor(min(xs) - r), math.ceil(max(xs) + r) + 1):
            d, q = min(((math.hypot(x - a, y - b) - r_, (a, b, r_)) for a, b, r_ in line), key=lambda v: v[0])
            if d <= 1e-7: own[x, y] = dark if (x - q[0]) * 0.5 * LIT[0] + (y - q[1]) > q[2] * 0.3 else light
    old = dict(px)
    for x, y in own:
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + a, y + b) not in own: px[x + a, y + b] = 'k'
    px.update(own); px.update(old) if under else None; return px
def moved(curves, dx, dy, sx=1, mirror=None):        # curves in grid px -> round the pivot; mirror: the grid's width, for the other side
    return [[((mirror - 1 - x if mirror else x) * sx + dx, y + dy, r) for x, y, r in c] for c in curves]
def horns(view, lv):                                 # -> (curves behind the face, curves over it), round the pivot
    (ax, ay), rows, _ = FACE[view, lv]; w = max(map(len, rows)); D, S = DOWN[lv], SIDE[lv]; bx, by = FACE['side', lv][0]
    if view == 'side': return [], moved(S, -ax, -ay)
    if view == 'front': return moved(D, -ax, -ay) + moved(D, -ax, -ay, mirror=w), []
    if view == 'back': return [], moved(D, -ax, -ay) + moved(D, -ax, -ay, mirror=w)
    if view == 'quarter': return moved(D, -ax + 1, -ay) + [[(x * .7 + w * .36 - (0, 3.6, 2.6)[lv - 1], y, r * .9) for x, y, r in c] for c in moved(D, -ax, -ay, mirror=w)], []
    return [[(x + 2.5 + lv * .6, y - .4, r * .85) for x, y, r in c] for c in moved(S[-1:], -bx, -by, .8)], moved(S, -bx, -by, .8)
@functools.lru_cache(maxsize=None)
def _bare(view, jaw, lv, short):
    (ax, ay), rows, drop = FACE[(view + '_open') if jaw and (view + '_open', lv) in FACE else view, lv]
    rows = [r for y, r in enumerate(rows) if not (jaw == 1 and y in drop)]
    if short: n = len(rows); a = {1: 6, 2: 7, 3: 9}[lv]; rows = rows[:a] + rows[a + short:]
    return {(x - ax, y - ay): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
def bare(view, jaw, lv, short=0): return dict(_bare(view, jaw, lv, short))      # the face alone. jaw 0 shut 1 ajar 2 open; short: rows the muzzle loses, looked at from its tip
def full(view, jaw, lv, short=0):                    # the face with its picked horns
    px = {}; back, front = horns(view, lv); f = bare(view, jaw, lv, short)
    for c in back: horn(px, c)
    px.update(f)
    for c in front: horn(px, c)
    return px
def paw(lv): (ax, ay), rows, _ = PAW[lv]; return {(x - ax, y - ay): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
def rotated(px, deg):                                # turned round 0,0: enlarged by the scale3x rule, turned, the middle px kept
    if not deg: return px
    g = lambda x, y: px.get((x, y), '.'); big = {}
    for x, y in {(x + a, y + b) for x, y in px for a in (-1, 0, 1) for b in (-1, 0, 1)}:
        E_, B_, D_, F_, H_ = g(x, y), g(x, y - 1), g(x - 1, y), g(x + 1, y), g(x, y + 1); o = [[E_] * 3 for _ in range(3)]
        if B_ != H_ and D_ != F_: o[0][0], o[0][2], o[2][0], o[2][2] = (D_ if D_ == B_ else E_), (F_ if B_ == F_ else E_), (D_ if D_ == H_ else E_), (F_ if H_ == F_ else E_)
        for b in range(3):
            for a in range(3):
                if o[b][a] != '.': big[x * 3 + a, y * 3 + b] = o[b][a]
    t = math.radians(deg); u, v = math.cos(t), math.sin(t); xs = [x * u - y * v for x, y in px]; ys = [x * v + y * u for x, y in px]; out = {}
    for x in range(math.floor(min(xs)) - 1, math.ceil(max(xs)) + 2):
        for y in range(math.floor(min(ys)) - 1, math.ceil(max(ys)) + 2):
            c = big.get((round((x * u + y * v) * 3 + 1), round((-x * v + y * u) * 3 + 1)))
            if c: out[x, y] = c
    for q, c in px.items():                          # an eye and a tooth are never lost in a turn
        if c in 'ET':
            x, y = q; k = (round(x * u - y * v), round(x * v + y * u))
            if c == 'E' or out.get(k) == 'k': out[k] = c
    return out
