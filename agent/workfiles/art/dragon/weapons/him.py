"""him: the wyvern (../night, the Red Lining) as the body under every weapon: the numbers of a Key bend him, a weapon draws between his parts and asks where one is. arena.Dragon stands on it
built(m, lv, dir, ..) -> Him: px {(x, y): letter} feet at 0, looking right; skull the px of his head alone, hair and ears with it; spot(name) -> x, y; p, what a part(name, fn) gets: trunk neck tail (x y radius), head (side: corner, front: its top), sh el wrist tips horn
the numbers: those of night/going.py in px of his own level, and those the weapons were written in (gait.py: px of the grown one) side by side; `own` says which, 1 his own, 0 the weapon's: they are brought to his size here
 fn ff the knuckles, wing 1 the cloak flares .. -1 streams back, flap, mane his ears, grin his jaws. new for a weapon: open 0 .. 1 his wings thrown open on the ground, fly in the air, nod his head alone further down at the end of his neck
levels: lv is the BODY's. what a blow does is the weapon's level alone, and it ends the same px from his middle on every body (kb/design/forms.txt)"""
import functools, math, os, sys, types
HERE = os.path.dirname(os.path.abspath(__file__)); NIGHT = os.path.join(os.path.dirname(HERE), 'night')
def _his():
    """night's files, without their names and paths staying in the way of a weapon's own (there are two sky.py and two kit.py; night.py turns some names of free.py round)"""
    import free
    path, was, mine = sys.path[:], dict(vars(free)), {n: sys.modules.pop(n, None) for n in ('sky', 'kit')}; sys.path[:0] = [NIGHT]
    import night, shroud, going, head, clips
    out = {c: _coat(night, c) for c in ('violet', 'white')}; vars(free).update(was); sys.path[:] = path
    for n, m in mine.items(): sys.modules.pop(n, None); m and sys.modules.__setitem__(n, m)
    return night, shroud, going, head, clips, out
def _coat(night, c):
    old = os.environ.get('COAT'); os.environ['COAT'] = c
    try: return night.load('shroud.l1w')
    finally: os.environ.pop('COAT') if old is None else os.environ.update(COAT=old)
night, shroud, going, head, clips, COATS = _his()
Z = going.Z; OLD = dict(wing=0., flap=0., mane=0., hot=0., grin=0., fn=(0, 0), ff=(0, 0), trail=0., own=0., nod=0.)
REST = {**going.REST, 'sn': 1., 'sf': 1., **OLD}
SIZED = ('hip', 'chest', 'head', 'kn', 'kf', 'hn', 'hf'); LENGTHS = ('stream', 'rise', 'wave', 'flare')
LOW = .5                                           # he stands lower than the old body did: a weapon's crouch goes half as deep, or he is a black heap
HIGH = 5                                           # and seen from the front his head goes up no further than this, or it stands on a stalk
def add(a, b): return a[0] + b[0], a[1] + b[1]
def his(m, lv):
    """a pose in going.py's numbers"""
    o = dict(m); k = Z[lv] + (1 - Z[lv]) * m['own']; z = Z[lv]; w = m['wing'] * (1 - m['own'])
    for n in SIZED: o[n] = m[n][0] * k, m[n][1] * k * (1 if m[n][1] < 0 or n[0] in 'k' or n in ('hn', 'hf') else LOW + (1 - LOW) * m['own'])
    for n in LENGTHS: o[n] = m[n] * k
    o['kn'], o['kf'] = add(o['kn'], (m['fn'][0] * z, m['fn'][1] * z)), add(o['kf'], (m['ff'][0] * z, m['ff'][1] * z)); o['jaw'] = max(m['jaw'], m['grin']); o['ears'] = max(0., min(1., m['ears'] + .7 * m['mane']))
    o['head'] = add(o['head'], (0, m['nod'] * z)); o['rise'] += max(0., w) * 5 * z - m['flap'] * .5 * z; o['flare'] += max(0., w) * 7 * z; o['stream'] += max(0., -w) * 7 * z - max(0., w) * 2 * z; return o
@functools.lru_cache(maxsize=None)
def moves(name, lv):
    F = going.moves(name, lv); out = []
    for i, k in enumerate(F): f = types.SimpleNamespace(m={**REST, **k.m, 'own': 1.}, go=k.go, hit=k.hit, ticks=k.ticks, breath=k.breath, clock=getattr(k, 'clock', 0)); out.append(f)
    return out
def planted(W, t, floor):                           # a finger that reaches the ground ends there, its claw in the turf
    if t[1] <= floor or W[1] >= floor - 4: return t
    k = (floor - W[1]) / (t[1] - W[1]); return W[0] + (t[0] - W[0]) * k, floor
THROWN = {1: .74, 2: .95, 3: 1.05}                    # his wing thrown open, by his body: px of a weapon's numbers
def throw(a, u, v, k, lv, side, floor=0., back=True):
    """for a shape: one wing (r.near, r.far) off the ground, k 0 .. 1 from where it stands: u shoulder to elbow, elbow to wrist, v the fingers, degrees (0 ahead, -90 up) and px. back: from the side its lining shows while it is behind his breast"""
    if k <= .01: return
    o = 1 if side else a.s; z = THROWN[lv]; ray = lambda p, d, l: (p[0] + math.cos(math.radians(d)) * l * z, p[1] + math.sin(math.radians(d)) * l * z); E = ray((a.sh[0] * o, a.sh[1]), *u[:2]); W = ray(E, *u[2:]); T = [planted(W, ray(W, v[i], v[i + 1]), floor) for i in range(0, len(v), 2)]; f = lambda p: (p[0] * o, p[1])
    e = a.el; going.wrap(a, f(W), [f(t) for t in T], k, -1 if side else a.s); a.el = going.mix(e, f(E), k); a.hand = k < .5; a.open = k; a.over = side and a.kn[0] > a.sh[0] + 5
    if side and back: a.face = 'out' if a.over else 'in'
class Him:
    def __init__(s, m, lv, dir, breath=(0, 0), clock=0, old=None, coat='violet', cues=None, bends=(), me=None):
        s.lv, s.dir = lv, dir; s.side = dir in ('right', 'left'); s.m = his(m, lv)
        if dir == 'down' and m['own'] < .5: x, y = s.m['head']; s.m['head'] = x, max(y, -HIGH * Z[lv] - x)
        q = s.q = night.look_at(lv, s.side, 0); q.m = {**s.m, 'i': clock}; q.old = his(old or m, lv); q.b, q.h = breath; q.c = clock; q.back = dir == 'up'; q.blink = s.m['shut'] > .5; q.still = True; q.lines = cues or {}; q.me = me; q.worn = getattr(me, 'worn', None) or {}
        if bends: q.bent = lambda r: [f(r) for f in bends]
        bare = {}
        def cue(name, px, P, r):
            if name == 'wing': bare.update(px)
            s.P, s.r = P, r; me is not None and setattr(me, 'posed', s)      # what a part asks for while he is being drawn: me.posed.spot; mouth, eye and nape only from the head on
            L = [*q.lines.get(name, ()), *(q.lines.get('arm', ()) if name == 'wing' else ())]; s.p = L and s.bones(r) or s.p; [f(px, q, s.p) for f in L]
            if name == 'head': s.skull = {p: c for p, c in px.items() if bare.get(p) != c or p not in bare}
        q.cue = cue; s.skull = {}
        s.p = None; q.grin = s.m['jaw'] > .5; q.hot = m['hot']; q.wag = 0.; q.s = 1; px = {}; C = COATS[coat]; C.body(px, q); low = (9 if q.back else 5 if not s.side else 1) + (s.m['lift'] if s.m['fly'] else 0)
        for p in [p for p in px if p[1] > low]: del px[p]
        px = C.dress(px); night.close(px); s.px = px; s.skull = {} if q.back else {p: px[p] for p in s.skull if p in px}; s.P = q.P; s.r = shroud.rig(q); s.p = s.bones(s.r)
    def bones(s, r):
        """the rig as the weapons know a pose"""
        if s.side: x, y = r.head; S = head.SEAT[s.lv]; c = x + S['crown'][0], y + S['crown'][1]; return types.SimpleNamespace(trunk=r.trunk, neck=r.neck, tail=r.tail, head=r.head, sh=r.near.sh, root=r.near.sh, el=r.near.el, wrist=r.near.kn, tips=r.near.tips, off=r.far, horn=[(c[0], c[1] + 1, 1.8), (c[0] - 5, c[1] - 3, 1.4), (c[0] - 11, c[1] - 5, .5)], rig=r)
        top = getattr(r, 'top', r.head[1]) + head.CROWN; f = r.far; w = r.trunk[0][2]; return types.SimpleNamespace(trunk=r.trunk, neck=r.neck, tail=r.tail, head=top, sh=(abs(f.sh[0]), f.sh[1], w * .7), root=f.sh, el=f.el, wrist=f.kn, tips=f.tips, off=r.near, turn=r.head[0], horn=[(4, 2, 1.8), (9, -2, 1.5), (15, -4, .4)], rig=r)
    def spot(s, name):
        """jaws the end of his snout, maw where fire leaves it, corner 4 px behind that, brow eye nape horn, chest belly, tail (its tip) tail1..tail4, near far (knuckles) hnear hfar (hind feet), wrist (the near wing's), wing1..wing3 its finger ends"""
        P, r, side = s.P, s.r, s.side; at = lambda v: (v[0], v[1])
        if name == 'jaws': return (P.mouth[0] + 1, P.mouth[1] - 1) if side else (P.mouth[0], P.mouth[1] + 1)
        if name == 'maw': return at(P.mouth)
        if name == 'corner': return (P.mouth[0] - 4, P.mouth[1]) if side else (P.mouth[0] + 3, P.mouth[1])
        if name == 'brow': return (P.eye[0] - 1, P.eye[1] - 5) if side else (P.nape[0], P.nape[1] + 2)
        if name in ('eye', 'nape', 'nose'): return at(getattr(P, name))
        if name == 'horn': return at(P.skull)
        if name == 'chest': return at(r.trunk[-1] if side else r.trunk[0])
        if name == 'belly': return at(r.trunk[1])
        if name[:4] == 'tail': return at(r.tail[max(0, len(r.tail) - 1 - int(name[4:] or 0))])
        if name in ('near', 'wrist'): return at(r.near.kn)
        if name == 'far': return at(r.far.kn)
        if name[:4] == 'wing': return at(r.near.tips[min(int(name[4:] or 1), len(r.near.tips)) - 1])
        if name in ('hfar', 'hnear'): return at(next(l for l in r.legs if l[2] == (name == 'hfar'))[1])
        raise KeyError(name)
def shadow(m, lv, side):
    """on the grass under him; his open wings lie in it"""
    m = his(m, lv); r = (12, 15, 18)[lv - 1] if side else (12, 14, 17)[lv - 1]; up = m['lift']; r -= round(min(3, up * .5) + max(0, up - 6) * .16); r = max(6, r); o = {(i, j) for i in range(-r, r + 1) for j in range(-4, 5) if (i / r) ** 2 + (j / 3.4) ** 2 <= 1}; wide = max(m['fly'], m['open'] * .8)
    if wide > .3: w = going.SPAN[lv] * wide * (1 - .35 * abs(min(0, m['beat']))) * max(.4, 1 - up * .008); a, b = (r + 5 * w, 3.4 + 3.6 * w) if side else (38 * w, 4.6); o |= {(i, j) for i in range(-44, 45) for j in range(-9, 10) if (i / a) ** 2 + (j / b) ** 2 <= 1}
    return dict.fromkeys(o, 'g')
