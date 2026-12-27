"""carried: a px of him followed from frame to frame, so that a star of dusk sits on a part of him and moves with it. Trace() around a draw writes down which part laid each px last: the cloth by its place (which wing, u along the hem, v down), the head by its
corner, tail neck trunk by their curve, an arm by shoulder, elbow, knuckle, all else by its box. hold(trace, p) -> anchor; find(trace, anchor) -> (x, y) on another frame, None: that part is not there. trace.wing: the px of an open wing"""
from night import *
import shroud, behind, going
class Trace:
    def __enter__(s):
        s.tag = {}; s.cloth = {}; s.curve = {}; s.box = {}; s.count = {}; s.arm = None; s.head = (0, 0); s.open = 0.; s.was = (shroud.hide, shroud.cloth, shroud.sleeve, shroud.his_head, shroud.sol, behind.sol, behind.skull); hide, cloth, sleeve, his_head, sol, bsol, skull = s.was; last = [None]
        def _sol(P, *a, **k): last[0] = P; return sol(P, *a, **k)
        def _hide(q, part, o):
            o = hide(q, part, o); n = s.count[part] = s.count.get(part, 0) + 1
            if part in ('arm', 'claw', 'finger'): key = ('arm', s.arm)
            elif part in ('head', 'ear'): key = ('head',)
            elif part in ('tail', 'neck', 'trunk'): key = (part,); s.curve[key] = [v[:2] for v in last[0]]
            else: key = (part, n); s.box[key] = (min(x for x, y in o), min(y for x, y in o), max(x for x, y in o), max(y for x, y in o)) if o else (0, 0, 0, 0)
            s.tag.update(dict.fromkeys(o, key)); return o
        def _cloth(px, q, ribs, open_, face, far=False, sd=1, **k):
            info = cloth(px, q, ribs, open_, face, far, sd, **k); key = ('cloth', far, sd); s.cloth[key] = info; s.tag.update(dict.fromkeys(info, key)); s.open = max(s.open, *open_); return info
        def _sleeve(px, q, r, a, far, P):
            s.arm = 'near' if a is r.near else 'far'; s.curve['arm', s.arm] = [a.sh, a.el, a.kn]; sleeve(px, q, r, a, far, P); s.arm = None
        def _his_head(px, q, x, y, *a): s.head = (x, y); return his_head(px, q, x, y, *a)
        def _skull(q, x, y): s.head = (x, y); return skull(q, x, y)
        shroud.hide, shroud.cloth, shroud.sleeve, shroud.his_head, shroud.sol, behind.sol, behind.skull = _hide, _cloth, _sleeve, _his_head, _sol, _sol, _skull; return s
    def __exit__(s, *a): shroud.hide, shroud.cloth, shroud.sleeve, shroud.his_head, shroud.sol, behind.sol, behind.skull = s.was
def on(C, p):
    """the place of p along a curve: which piece, how far along, how far beside it"""
    best = None
    for i, (a, b) in enumerate(zip(C, C[1:])):
        u, v = b[0] - a[0], b[1] - a[1]; l = math.hypot(u, v) or 1; k = clamp(((p[0] - a[0]) * u + (p[1] - a[1]) * v) / (l * l)); x, y = p[0] - a[0] - u * k, p[1] - a[1] - v * k; d = math.hypot(x, y)
        if best is None or d < best[0]: best = d, i, k, (y * u - x * v) / l
    return best[1:]
def near(S, p): return min(S, key=lambda e: (abs(e[0] - p[0]) + abs(e[1] - p[1]), e))
def hold(t, p):
    key = t.tag.get(p) or t.tag[near(t.tag, p)]
    if key[0] == 'cloth': i = t.cloth[key].get(p) or t.cloth[key][near(t.cloth[key], p)]; return key, (i[6], i[2])
    if key == ('head',): return key, (p[0] - t.head[0], p[1] - t.head[1])
    if key in t.curve: return key, on(t.curve[key], p)
    a, b, c, d = t.box[key]; return key, ((p[0] - a) / max(1, c - a), (p[1] - b) / max(1, d - b))
def find(t, anchor):
    key, at = anchor
    if key[0] == 'cloth':
        S = t.cloth.get(key)
        if not S: return None
        return min(S, key=lambda e: (((S[e][6] - at[0]) * 40) ** 2 + ((S[e][2] - at[1]) * 30) ** 2, e))
    if key == ('head',): return t.head[0] + at[0], t.head[1] + at[1]
    if key in t.curve or key[0] == 'arm':
        C = t.curve.get(key)
        if not C: return None
        i, k, off = at; a, b = C[i], C[i + 1]; u, v = b[0] - a[0], b[1] - a[1]; l = math.hypot(u, v) or 1; return a[0] + u * k - v / l * off, a[1] + v * k + u / l * off
    if key not in t.box: return None
    a, b, c, d = t.box[key]; return a + at[0] * (c - a), b + at[1] * (d - b)
def scattered(px, seed, r=7.5, taken=()):
    """places on his dark px, none nearer than r to another, in the order their stars come out"""
    skin = sorted(px); g = random.Random(seed); g.shuffle(skin); out = []
    for p in skin:
        if all(math.dist(p, e) > r for e in (*taken, *out)): out.append(p)
    return out
