# alien.py: the alien's four bodies (grey, skirt, shell, deep) as puppets of their own picked px (parts/): at rest each is its pick px for px;
# posed, head, trunk, legs, arms and all that hangs (feelers, skirt, collar, blades, fins, crest, mouth arms) move by themselves.
# px are {(x, y): letter} round his feet: x ahead, y down (up is negative), facing right; left mirrors right
import functools, math, os, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(MINE, *['..'] * 4))
sys.path[:0] = [os.path.join(MINE, '..', 'mobs', 'fights'), os.path.join(MINE, '..', 'bodies-tools')]
import parts as partlib
from show import *
CX, FEET = 32, 46
KINDS = ('grey', 'skirt', 'shell', 'deep')
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
# what each part is: legs, trunk, arm (gone when that hand is posed), head, or a hanging thing with its root px and own name in Pose.hang
ROLE = dict(legs='legs', shin='legs', shins='legs', hips='legs', skirt='hang', body='trunk', hide='trunk', shell='trunk', lapel='trunk', heart='trunk', mantle='trunk', shoulders='trunk', spots='trunk',
    gap='trunk', gapn='trunk', gapb='trunk', arm='near', armL='near', armR='far', head='head', chin='head', hornfar='head', feelers='hang', spur='hang', spurs='hang', blade='hang', blades='hang', fin='hang', collar='hang', crest='hang')
TONES = {('grey', 1): dict(arm='Wyn', leg='Wyn', limb='ppw', tip='w', skin='yyn'), ('grey', 2): dict(arm='yyn', leg='yyn', limb='ppw', tip='w', skin='yyn'), ('grey', 3): dict(arm='ynn', leg='ynn', limb='ppw', tip='i', skin='ynn'),
    ('skirt', 1): dict(arm='ipp', leg='rrw', limb='rrw', tip='w', skin='ipw'), ('skirt', 2): dict(arm='ipp', leg='rrw', limb='rrw', tip='w', skin='ipw'), ('skirt', 3): dict(arm='ipp', leg='rww', limb='rww', tip='n', skin='ipw'),
    ('shell', 1): dict(arm='ypp', leg='ypn', limb='ssu', tip='u', skin='ypn'), ('shell', 2): dict(arm='ypp', leg='ypn', limb='ssu', tip='u', skin='ypn'), ('shell', 3): dict(arm='ppn', leg='pnn', limb='ssu', tip='u', skin='pnn'),
    ('deep', 1): dict(arm='ybn', leg='bbn', limb='ybk', tip='p', skin='ybn'), ('deep', 2): dict(arm='bbn', leg='bbn', limb='bbn', tip='p', skin='bbn'), ('deep', 3): dict(arm='bnn', leg='nnn', limb='bnn', tip='p', skin='bnn')}
def lerp(a, b, k): return a + (b - a) * k
def moved(px, dx, dy): dx, dy = round(dx), round(dy); return {(x + dx, y + dy): c for (x, y), c in px.items()} if dx or dy else dict(px)
@functools.lru_cache(maxsize=None)
def picked(kind, level, f):
    p = f'{MINE}/parts/{kind}{level}_{f}.txt'
    if f == 'up' and not os.path.exists(p): return None
    return read(p)
def read(path):                                     # parts.read, 'like x2_down' taken from the same kind here
    name = os.path.basename(path); kind = name[:-len(name.split('_')[1]) - 2]; text = open(path).read(); w = text.split()
    if w[0] == 'like':
        lv, f = w[1][1:].split('_') if not w[1].startswith(kind) else w[1][len(kind):].split('_'); P, B, L = read(f'{MINE}/parts/{kind}{lv}_{f}.txt'); P, B, L = {k: dict(v) for k, v in P.items()}, dict(B), dict(L)
        rest = text.split('\n', 1)[1]
    else: P, B, L, rest = {}, {'still': [(0, 0)] * 8}, {}, text
    names = []
    import tempfile
    for l in rest.split('\n'):
        v = l.split('#')[0].split()
        if v and v[0] == 'drop': [P.pop(q) for q in v[1:]]
    with tempfile.NamedTemporaryFile('w', suffix='.txt', dir=MINE + '/parts', delete=True) as t:
        t.write('\n'.join(l for l in rest.split('\n') if not l.startswith('drop'))); t.flush(); a, b, c = loose(t.name)
    P.update(a); B.update(b); L.update(c); return P, B, L
def loose(path):                                    # parts.read without its check that a parent is in the same file
    try: return partlib.read(path)
    except AssertionError: pass
    P, B, L, cur = {}, {}, {}, None
    for l in open(path):
        w = l.split('#')[0].split()
        if not w: continue
        if w[0] == 'beat': B[w[1]] = [tuple(int(v) for v in s.split(',')) for s in w[2:]]
        elif w[0] == 'light': L[w[1]] = w[2]
        elif w[0] == 'part':
            o = dict(z=0, on=None, move='still', cover=0, rows=[]); i = 2
            while i < len(w):
                if w[i] == 'at': o['x'], o['y'] = int(w[i + 1]), int(w[i + 2]); i += 3
                else: o[w[i]] = int(w[i + 1]) if w[i] in ('z', 'cover') else w[i + 1]; i += 2
            cur = o; P[w[1]] = o
        else: cur['rows'].append(w[0])
    return P, B, L
def piece(p, lights, i):
    rows = p['rows'] + [p['rows'][-1]] * p['cover']; return {(p['x'] + x - CX, p['y'] + y - FEET): lights[c][i % 8] if c in lights else c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
def warp(px, root, turn=0, far=1.0, wave=0, phase=0, drag=0):
    """a hanging thing turned round its root, stretched, waved and dragged: its root stays, its end goes most"""
    if not px or not (turn or far != 1 or wave or drag): return dict(px)
    a = math.radians(turn); u, v = math.cos(a), math.sin(a); R = max(math.hypot(x - root[0], y - root[1]) for x, y in px) or 1; out = {}; m = math.ceil(R * far + abs(wave) + abs(drag)) + 1
    for X in range(-m, m + 1):
        for Y in range(-m, m + 1):
            k = min(1, math.hypot(X, Y) / (R * far)); x = X - (wave * math.sin(phase - k * 4.2) + drag) * k ** 1.3; x, y = (x * u + Y * v) / far, (-x * v + Y * u) / far
            c = px.get((round(x + root[0]), round(y + root[1])))
            if c: out[round(X + root[0]), round(Y + root[1])] = c
    return out
def line(px, a, b, w, tones):                       # w px wide, tones across from the lit upper left to the dark side
    n = max(1, round(math.hypot(b[0] - a[0], b[1] - a[1]) * 2)); d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
    if uy + ux * .6 < 0: ux, uy = -ux, -uy
    for j, c in enumerate(tones):
        o = (j + .5) * w / len(tones) - w / 2
        for i in range(n + 1): k = i / n; px[math.floor(a[0] + (b[0] - a[0]) * k + ux * o + .5), math.floor(a[1] + (b[1] - a[1]) * k + uy * o + .5)] = c
def curve(pts, n=None):                             # a smooth way through the points (catmull rom), a place every half px
    P = [pts[0], *pts, pts[-1]]; out = []
    for a, b, c, d in zip(P, P[1:], P[2:], P[3:]):
        m = n or max(2, round(math.dist(b, c) * 2))
        for i in range(m): t = i / m; out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out + [tuple(pts[-1])]
def tentacle(pts, w0=3.2, w1=1, tones='rrw', tip=None, hooks=None, edge=True):
    """a limb along the points, w0 px thick at the root, w1 at the end, tones across it; tip: letter of its last px; hooks: letter of the suckers or thorns on its dark side"""
    way = curve(pts); N = len(way); px = {}
    for i, (x, y) in enumerate(way):
        k = i / max(1, N - 1); a, b = way[max(0, i - 2)], way[min(N - 1, i + 2)]; d = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; w = lerp(w0, w1, k ** .8)
        if uy + ux * .6 < 0: ux, uy = -ux, -uy
        q = -w / 2
        while q <= w / 2:
            j = min(len(tones) - 1, int((q + w / 2) / max(.6, w) * len(tones))) if w > 1.2 else (0 if k < .8 else -1); px[math.floor(x + ux * q + .5), math.floor(y + uy * q + .5)] = tip if tip and k > .86 else tones[j]; q += .5
        if hooks and i % 6 == 3 and w > 1.4: px[math.floor(x + ux * (w / 2 + .6) + .5), math.floor(y + uy * (w / 2 + .6) + .5)] = hooks
    return ink(px) if edge else px
def joint(a, b, u, l, bend):
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(abs(u - l) + .1, min(math.hypot(dx, dy) or .1, u + l - .1)); k = (u * u - l * l + d * d) / (2 * d); h = math.sqrt(max(0, u * u - k * k)); L = math.hypot(dx, dy) or .1
    return a[0] + dx / L * k - dy / L * h * bend, a[1] + dy / L * k + dx / L * h * bend
def reach(a, b, far): d = math.hypot(b[0] - a[0], b[1] - a[1]); return b if d <= far else (a[0] + (b[0] - a[0]) * far / d, a[1] + (b[1] - a[1]) * far / d)
class Pose:
    """sink px the trunk goes down; lean px of shift a px of height (facing right and left); head (dx, dy) past the trunk, tilt degrees it lies aside;
    near, far: (x, y) of the hands or None (as picked); elbow 1 or -1; feet ((x, y) near, (x, y) far) or None; hang: {part: dict(turn=, far=, wave=, drag=)}
    for feelers skirt collar spur blade fin crest, 'all' for every one; phase of their wave; hide: parts left out (then draw your own with Alien.over, .under)"""
    def __init__(s, sink=0, lean=0, head=(0, 0), tilt=0, near=None, far=None, elbow=1, feet=None, hang=None, phase=0, hide=(), i=0):
        s.sink, s.lean, s.head, s.tilt, s.near, s.far, s.elbow, s.feet, s.hang, s.phase, s.hide, s.i = sink, lean, head, tilt, near, far, elbow, feet, hang or {}, phase, hide, i
    def mix(s, o, k):
        m = lambda a, b: a + (b - a) * k; two = lambda a, b: (m(a[0], b[0]), m(a[1], b[1])); hand = lambda a, b, w: two(a or w, b or w) if (a or b) and 0 < k < 1 else (b if k >= .5 else a); REST = dict(turn=0, far=1, wave=0, drag=0); h = {}
        for n in {*s.hang, *o.hang}: a, b = {**REST, **s.hang.get(n, s.hang.get('all', {}))}, {**REST, **o.hang.get(n, o.hang.get('all', {}))}; h[n] = {q: m(a[q], b[q]) for q in REST}
        flat = ((0, 0), (0, 0)); ft = None if not s.feet and not o.feet or (k >= 1 and not o.feet) else tuple(two(p, q) for p, q in zip(s.feet or LEGS_AT, o.feet or LEGS_AT))
        return Pose(m(s.sink, o.sink), m(s.lean, o.lean), two(s.head, o.head), m(s.tilt, o.tilt), hand(s.near, o.near, (3, -8)), hand(s.far, o.far, (4, -8)), o.elbow if k >= .5 else s.elbow, ft, h, m(s.phase, o.phase), o.hide if k >= .5 else s.hide, o.i)
LEGS_AT = ((-2, 0), (3, 0))
SHOULDER = dict(right=((-1, -13), (2, -13)), down=((-6, -13), (6, -13)), up=((6, -13), (-6, -13)))
ARM = 15                                            # his arms reach farther than a man's
def legs(kind, level, f, feet, sink):
    T = TONES[kind, level]['leg']; out = []; hips = ((-3, -8 + sink), (2, -8 + sink)) if f in ('right',) else ((-3, -8 + sink), (3, -8 + sink))
    for n, ((x, y), hip) in enumerate(zip(feet, hips)):
        px = {}; tones = T[-1] * 2 if n and f == 'right' else T; ankle = (x - .5, y - 1); knee = joint(hip, ankle, 4.6, 4.6, -1 if f == 'right' else (.35 if n else -.35)); line(px, hip, knee, 3, tones); line(px, knee, ankle, 2.4, tones[-2:])
        for q in range(-1, 3 if f == 'right' else 2): px[round(x) + q, round(y)] = tones[-1 if q > 0 else 0]
        out.append(ink(px))
    return out[::-1]
def arm(kind, level, f, hand, which, p):
    """a thin long arm with three fingers: px, the hand's place"""
    k = p.lean if f == 'right' else 0; s = round(p.sink); sh = SHOULDER[f][which]; sh = (sh[0] - sh[1] * k * .6, sh[1] + s); hand = reach(sh, hand, ARM); T = TONES[kind, level]['arm']; T = T[1:] + T[-1] if which and f == 'right' else T; px = {}
    el = joint(sh, hand, 6.8, 7.6, (p.elbow if f == 'right' else (1 if (hand[0] - sh[0] > 0) != (which == 0) else -1))); line(px, sh, el, 2.8, T); line(px, el, hand, 2.2, T[-2:] if which else T[:2]); d = math.dist(el, hand) or 1; ux, uy = (hand[0] - el[0]) / d, (hand[1] - el[1]) / d
    for q in (-1, 0, 1): r = 2.6 if q == 0 else 2; x, y = hand[0] + ux * r - uy * q * 1.7, hand[1] + uy * r + ux * q * 1.7; px[math.floor(x + .5), math.floor(y + .5)] = T[0 if q < 1 else 1]
    px[math.floor(hand[0] + .5), math.floor(hand[1] + .5)] = T[0]; return ink(px), (math.floor(hand[0] + .5), math.floor(hand[1] + .5))
def shifted(P, B, n, i):
    p = P[n]; dx, dy = B[p['move']][i % 8]
    if p['on']: a, b = shifted(P, B, p['on'], i); return dx + a, dy + b
    return dx, dy
def root(n, px, f, kind):                           # where a hanging thing holds on
    xs = [x for x, _ in px]; ys = [y for _, y in px]; mid = (min(xs) + max(xs)) / 2
    if n in ('skirt',): return (0, min(ys))
    if n == 'feelers' and kind == 'deep': return (mid, min(ys))
    if n in ('crest',): return ((max(xs) - 3) if f == 'right' else mid, max(ys))
    if n in ('blade', 'spur') and kind == 'shell': return (max(xs), max(ys) - 1)
    if n in ('blades',): return (0, max(ys))
    return ((max(xs), min(ys) + 3) if f == 'right' else (0, min(ys) + 3))
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    """the whole of him, facing right, down or up. held(hand), off(hand): what the near and the far hand hold; under, over: px laid behind and before him"""
    src = picked(kind, level, f); back = f == 'up' and src is None; P, B, L = src or picked(kind, level, 'down'); i = p.i % 8; s = round(p.sink); k = p.lean if f == 'right' else 0; out = {}
    lean = lambda px: {(x + round(-(y + 7) * k) if y < -7 else x, y): c for (x, y), c in px.items()} if abs(k) > .01 else px
    hands, gone = [], set()
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None: continue
        limb, at = arm(kind, level, f, hand, which, p); g = dict(limb); th = thing(at) if thing else {}; g.update(th); g.update({q: c for q, c in limb.items() if math.dist(q, at) < 2.2 and c != 'k'}); hands.append((which, g)); gone.add('near' if which == 0 else 'far')
    if under: out.update(under)
    for which, g in hands:
        if (f == 'right' and which == 1) or f == 'up': out.update(g)
    own = {}; pose_legs = p.feet and 'skirt' not in P or (abs(p.sink) > 1.4 and 'legs' in P)
    for n, q in sorted(P.items(), key=lambda v: v[1]['z']):
        role = ROLE[n]; base = n if n != 'legs' else 'legs'
        if n in p.hide or role in gone and (f != 'right' or role == 'near'): continue
        if f == 'right' and role == 'near' and p.near is not None: continue
        px = piece(q, L, i); dx, dy = shifted(P, B, n, i)
        if role == 'legs':
            if pose_legs:
                if n in ('legs',): [own.update(g) for g in legs(kind, level, f, p.feet or LEGS_AT, s)]
                continue
            own.update(moved(px, dx, dy)); continue
        if back and n in ('chin', 'spots', 'heart', 'lapel', 'mantle'): continue
        if back and n == 'feelers' and kind == 'deep': continue
        px = moved(px, dx, dy + (0 if n == 'skirt' else s)); rider = q['on'] if q['on'] in ('head', 'arm', 'armL', 'feelers') else None
        if rider in ('arm', 'armL') and 'near' in gone: continue
        if role == 'hang':
            h = p.hang.get(n, p.hang.get('all'))
            if h: px = warp(px, root(n, px, f, kind), h.get('turn', 0), h.get('far', 1), h.get('wave', 0), p.phase, h.get('drag', 0))
            if n == 'skirt' and s:                  # the trunk sinks into it: its lower rows stay, its top goes with him
                lo, hi = min(y for _, y in px), max(y for _, y in px); px = {(x, round(lerp(lo + s, hi, (y - lo) / max(1, hi - lo)))): c for (x, y), c in px.items()}
        if role == 'head' or rider == 'head':
            px = moved(px, p.head[0], p.head[1])
            if p.tilt: px = rot(Cell({(x - 1, y + 17): c for (x, y), c in px.items()}), p.tilt).px; px = {(x + 1, y - 17): c for (x, y), c in px.items()}
        if role == 'trunk' and f != 'right' and gone and n == 'body' and kind != 'deep':
            px = {(x, y): c for (x, y), c in px.items() if not ('near' in gone and x < -4 and y > -13) and not ('far' in gone and x > 3 and y > -13)}
        px = lean(px) if n != 'skirt' else px
        if back and role == 'head': px = blank(px, TONES[kind, level]['skin'])
        own.update(px)
    if back: own = {(-1 - x, y): c for (x, y), c in own.items()}
    out.update(finish(own))
    for which, g in hands:
        if not ((f == 'right' and which == 1) or f == 'up'): out.update(g)
    if over: out.update(over)
    return Cell(out, True)
def blank(px, T):                                   # a stand in for the back of the head until <kind><level>_up.txt is drawn
    xs = [x for x, _ in px]; a, b = min(xs), max(xs); return {(x, y): c if c in 'k' and (x in (a, b)) else T[min(2, int((b - x) / max(1, b - a + 1) * 3))] for (x, y), c in px.items()}
def finish(px):                                     # parts.py's last step: ink round the whole figure, never on what is drawn
    return ink(px)
if __name__ == '__main__':                          # at rest each body is its pick
    from PIL import Image; bad = 0
    for kd in KINDS:
        for f in ('down', 'right'):
            for l in (1, 2, 3):
                im = Image.open(f'{MINE}/../picks/alien-body-{kd}-{f}-{l}.png').convert('RGBA'); q = im.load(); worst = 0
                for i in range(8):
                    want = {(x - CX, y - FEET): stage.BACK[q[i * 64 + x, y][:3]] for x in range(64) for y in range(48) if q[i * 64 + x, y][3]}; got = {a: c for a, c in cell(kd, l, f, Pose(i=i)).px.items() if a[1] <= 1}
                    n = [a for a in set(want) | set(got) if want.get(a) != got.get(a)]; bad += len(n); worst = max(worst, len(n))
                    if n and i == 0: print(kd, f, l, len(n), [(a, want.get(a), got.get(a)) for a in sorted(n)[:6]])
    print('px off the picks:', bad)
