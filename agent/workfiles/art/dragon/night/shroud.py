"""shroud: His Cloak, second round. a black dragon whose folded wings hang round him as the red cloak hangs on the man; his own skin in all, nothing worn. shroud.l1 on four legs, shroud.l1w the wyvern on arms.rig
the thought: every crest of the cloak is a finger bone, every valley skin that hangs in and shows the red inside at the hem; thrown open the bones swing out and the valleys are the panels. near wing seen from inside, far wing from outside
A VERSION: a file shroud_<v>.py beside this one (shroud_l3.py is shroud.l3 and shroud.l3w); from night import * for its shapes. it may have any of these, none is needed; all are asked for both bodies (q.w) and all levels (q.lv)
  COATS = ('black', 'white')   its coats, best first       TONES = {'white': dict(C='y')}   letters of its own in a coat
  cloth(p, q) -> letter   one px of the cloak. p.c what l1 has there (keep it, or match on it: A B C D outside, r w inside); p.inside the lining, else outside; p.u across 0 front edge to 1 back edge (open: 0 at his flank, 1 the first, longest finger); p.v along 0 shoulder to 1 hem; p.d px to the hem;
                          p.x p.y on him; p.sx p.sy still on the screen while he moves (stars); p.light 0 lit to 1 deep in the fold; p.wide px of this fold; p.open 0 to 1; p.panel p.across p.far p.s (1 or -1, from the front its side)
  hem(u, q, far) -> px    cut off the hem at u, less than 0 lets it grow longer (what is too long lies on the grass behind him); without it the old tears: worn(u, q)
  gap(u, v, q, far) -> True   no cloth here: strips, holes, slits          swing(u, v, q, far) -> (dx, dy)   moves a place of the cloth: strips by int(u * n), much at v 1, none at v 0
  laid(s, q) -> False     the cloak is thrown back on this side, arm and flank bare: s -1 his right, the near one from the side and left on the screen from the front; s 1 the other
  hide(x, y, c, part, q) -> letter   one px A B C D of his body; part: head ear neck trunk leg paw tail arm claw finger
  crack(x, y, q)          the crack in his cheek     mark(x, y, c, q)   px of the head counted from its corner (side) or middle (front)
  eye(q) -> dict(E=, S=, V=)   ears(q, x, y, side, up, s) as head.ears     hair(q) -> three letters lit, base, shade; '' for none
  after(px, q, P)         painted last. P: skull eye mouth nape nose breast shoulder elbow wrist hip tail (x, y), fingers [ends, the longest first], back [the curve, nape to hip], hem [(x, y, u, far) ..] every px of the hem: fire stands here
  under(put, q) over(put, q) flat(put, q)   particles as night.py has them; q.P is there in over
his own since the fix round: q.open is paced() (33 to 47, not night's 34 to 38), arms.pose and arms.rig give his bones while q.cloaked is set (elbow high, forearm steep, 2 lower than 3), 3 wears a second red hem round the shoulders (MANTLE: asked in cloth() as inside, p.v .38 to .48), the hair is drawn by hand (MANE)
switches for a look: EYES=pale in the environment (the other eye that was tried)"""
import copy
from night import *
import head as head_, arms
from arms import sol, knee
from kit import blade
COAT = 'black'
class Coats(dict):
    def get(s, v, other=None): m = look(v); return getattr(m, 'COATS', ('violet', 'white', 'black', 'pink', 'red')) if v else other
COATS_OF = Coats()
LOOKS = {}
def look(v):
    if v not in LOOKS:
        try: LOOKS[v] = importlib.import_module('shroud_' + v)
        except ModuleNotFoundError as e:
            if e.name != 'shroud_' + v: raise
            LOOKS[v] = None
    return LOOKS[v]
def ask(q, name, other=None): f = getattr(q, 'worn', None); return f[name] if f and name in f else getattr(look(q.v), name, other)      # worn: what a weapon makes of his cloak (weapons/him.py)
def toned(q, px): t = ask(q, 'TONES', {}).get(q.coat); return {k: t.get(c, c) for k, c in px.items()} if t else px
def paced(q):
    """how far he is open: over 14 frames and not in four, so that the eye sees elbow, fingers, skin one after another"""
    if moving(q): return q.m['open']
    t = q.t % LOOP; return .5 * ease(t, 33, 47) + .5 * snap(t, 33, 47) - ease(t, 66, 82)
def moving(q): return getattr(q, 'm', None) is not None
def flat_out(q): return moving(q) and q.m['fly'] > .6
def at(q, t):
    p = copy.copy(q)
    if moving(q): p.m = q.old if t == q.t - 5 else {**q.m, 'open': 1, 'low': 0} if t == 60 else q.m; return p
    if getattr(q, 'still', False): p.c = q.c + t - q.t; return p
    n = look_at(q.lv, q.side, t % LOOP); p.__dict__.update(n.__dict__); p.open = paced(p); p.cloaked = True; return p
def hide(q, part, o):
    f = ask(q, 'hide')
    if f: o = {(x, y): f(x, y, c, part, q) if c in 'ABCD' else c for (x, y), c in o.items()}
    return o
# ---- the cloth
def bez(a, b, c, v):
    if v <= 1: return tuple(p * (1 - v) ** 2 + 2 * m * v * (1 - v) + r * v * v for p, m, r in zip(a, b, c))
    return tuple(r + 2 * (r - m) * (v - 1) for m, r in zip(b, c))
TEARS = {1: ((.42, .05, 3),), 2: ((.13, .04, 4), (.45, .05, 5), (.8, .05, 4)), 3: ((.22, .035, 5), (.52, .03, 3), (.66, .05, 7), (.9, .03, 4))}
def worn(u, q): return sum(d * max(0, 1 - abs(u - a) / w) for a, w, d in TEARS[q.lv])
def MANTLE(u): return .38 + .1 * abs(math.sin(math.pi * u * 3))
class Px(types.SimpleNamespace): pass
def cloth(px, q, ribs, open_, face, far=False, s=1, pocket=None, P=None, ridge=None):
    """ribs [(root, bend, end)] front one first; open_ 0 to 1 for each; face 'out' or 'in'"""
    n = len(ribs); hem, gap, swing, paint = (ask(q, k) for k in ('hem', 'gap', 'swing', 'cloth')); info = {}; lifted = lift(q); ends = {}; floor = q.m['lift'] * q.m['fly'] if moving(q) else 0
    pocket = {1: 3, 2: 4, 3: 5.5}[q.lv] if pocket is None else pocket
    for i in range(n - 2, -1, -1):
        A, B = ribs[i], ribs[i + 1]; g = (open_[i] + open_[i + 1]) / 2; la, lb = (math.dist(r[0], r[1]) + math.dist(r[1], r[2]) for r in (A, B)); w = max(math.dist(A[2], B[2]), math.dist(A[1], B[1])); across = int(w * 1.9) + 3; steps = int(max(la, lb) * 1.9) + 4
        for a in range(across + 1):
            f = a / across; u = (i + f) / (n - 1); ln = max(1, mix(la, lb, f)); bow = mix((0, 1, 1.4, 1.8)[q.lv], (0, 3, 4.5, 6)[q.lv], g) * min(1, w / 8) * math.sin(math.pi * f) ** .8
            cut = bow + (hem(u, q, far) if hem else worn(u, q) * mix(.7, 1, g)); cut *= .55 if flat_out(q) else 1; end = 1 - cut / ln; ends[i] = end
            for b in range(int(steps * max(1, end)) + 2):
                v = b / steps
                if v > end: break
                if gap and gap(u, v, q, far): continue
                x, y = mix(bez(*A, v), bez(*B, v), f); wide = math.dist(bez(*A, v), bez(*B, v))
                if swing: dx, dy = swing(u, v, q, far); x += dx; y += dy
                if y > floor: x -= min(4, y - floor) * (1 if q.side else -s) * (.8 if g < .15 or q.side else 0); y = floor
                t = f if s == 1 and (q.side or True) else f
                k = (round(x), round(y)); off = abs(x - k[0]) + abs(y - k[1]); old = info.get(k)
                if old is None or old[0] != i or off < old[7]: info[k] = (i, f, v, (end - v) * ln, g, wide, u, off)
    for x, y in list(info):
        for p in ((x + 1, y), (x, y + 1)):
            if p not in info and sum(e in info for e in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1))) > 2: info[p] = info[x, y]
    out = {}; about = {}; turned = not q.side and s == 1
    for (x, y), (i, f, v, d, g, wide, u, _) in info.items():
        t = 1 - f if turned != (g >= .3) else f; inside = face == 'in'
        if not inside and g < .3:
            h = pocket * max(0, 1 - abs(t - .72) / .34) * min(1, wide / 4)
            if d < h: inside = True
        if inside:
            if face == 'in' and g >= .3:
                c = 'w' if t * wide < 1.6 or v < .22 or t > .86 and wide > 5 else 'r'
                if wide > 6 and abs(t - .56) < .55 / wide and d < 3 + 3 * q.lv: c = 'w'
            elif face == 'in': c = 'w' if t > .5 or v < .5 else 'r'
            else: c = 'w' if d > pocket * .55 or t > .85 else 'r'
        else:
            if v < .5 + .12 * (i // 2 % 2) and g < .3 and i ^ 1 < n - 1: t = (i % 2 + f) / 2; t = 1 - t if turned else t; wide *= 2          # every other fold begins half way down
            if far and g > .3: t = clamp(t * 1.7); wide = max(wide, 3.1)
            c = 'A' if t * wide < 1 and wide > 3 and v > .25 else 'B' if t < .6 or v < .12 else 'C' if t * wide < wide - 1.1 else 'D'
            if ridge:                              # the arm under the cloth
                (ax, ay), (bx, by), w_ = ridge; ux, uy = bx - ax, by - ay; l_ = ux * ux + uy * uy or 1; k = clamp(((x - ax) * ux + (y - ay) * uy) / l_); off = (y - ay - uy * k, x - ax - ux * k); z = math.hypot(*off)
                if z < w_: c = 'A' if off[0] + off[1] * -.3 < -w_ * .35 and k > .02 else 'B'
                elif z < w_ + 1.3 and off[0] > 0: c = 'D'
            if d < 1 and g < .3: c = 'r' if t < .7 else 'w'
            if (getattr(q, 'back', False) or moving(q) and q.m['fly'] > .3) and g > .3 and d < 1.6 and v > .3: c = 'r'          # from behind the lining turns over the open hem
            if q.lv == 3 and g < .3 and (q.side or not ridge or getattr(q, 'back', False)):          # the great one wears a second, shorter cloak over the first: its red hem runs round his shoulders
                m = (v - MANTLE(u)) * d / max(.01, ends.get(i, 1) - v)
                if -1.3 <= m < 0: c, inside = 'r', True
                elif 0 <= m < 1.4: c = 'D'
                elif m < 0 and c == 'C': c = 'B'
            if q.coat == 'red' and c == 'D': c = 'i'
            if q.coat == 'violet' and c == 'B' and t * wide < 2.2: c = 'A'
            if turned: c = {'A': 'B'}.get(c, c if c != 'B' or t < .45 or v < .2 else 'C')
        if far and not (g > .3 and not inside): c = {'r': 'w', 'A': 'B', 'B': 'C'}.get(c, c)
        if far and g > .3 and not inside: c = c if c == 'r' and moving(q) else 'w' if d < 1 else {'A': 'B'}.get(c, c)
        out[x, y] = c; about[x, y] = inside, t, wide
    for (x, y), c in list(out.items()):                          # no lone px
        near = [out[e] for e in ((x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b) if e in out]
        if near and c not in near: out[x, y] = max(sorted(set(near)), key=near.count)
    if paint:
        for (x, y), (i, f, v, d, g, _, u, _) in info.items(): inside, t, wide = about[x, y]; out[x, y] = paint(Px(c=out[x, y], inside=inside, u=u, v=v, d=d, x=x, y=y, sx=x, sy=y - lifted, panel=i, across=f, light=t, wide=wide, open=g, far=far, s=s), q)
    lay(px, out)
    if P is not None: P.hem += [(x, y, a[6], far) for (x, y), a in info.items() if a[3] < 1]
    return info
def bones(px, q, ribs, open_, face, far=False, s=1):
    """the fingers on the lining, tapered, and their points in the hem"""
    r = {1: 1., 2: 1.3, 3: 1.6}[q.lv]; T = 'BBCD' if face == 'in' else 'ABCD'
    if far: T = 'ABCD'
    for i, R in list(enumerate(ribs))[::-1]:
        if open_[i] < .3 or i == 0: continue
        o = sol([(*bez(*R, v / 8), r * (1 - .72 * v / 8)) for v in range(9)], T, raw=True); px.update(hide(q, 'finger', o)); x, y = R[2]; dx, dy = x - R[1][0], y - R[1][1]; l = math.hypot(dx, dy) or 1
        for k in (0, 1)[:q.lv]: px[round(x + dx / l * k), round(y + dy / l * k)] = 'B' if k == 0 else 'k'
# ---- hair, head
def hair(px, q, line_, s=1, long=None):
    """tufts along a line, brow first, laid back; the hindmost first"""
    f = ask(q, 'hair'); T = f(q) if f else 'uww'
    if not T: return
    o = {}; w = 5 * wave(q.t, 1, .1)
    for i, (x, y, d, l) in list(enumerate(line_))[::-1]: o.update(blade((x, y), d + w * math.sin(i * 1.7 + 1) - 10 * q.open, l + q.open, 3.2, .5, T, blunt=.25))
    lay(px, o)
MANE = {1: (-5, '''
u..uuu.uuu.
.uu.wuuuuuw
..wuuuwwu..
....wwu....'''), 2: (-7, '''
......u.....u..
u..uuu.uuuu.uuu
.uu.wuuuuwuuuuw
..wuuuwwuuuw...
....wwuuw......'''), 3: (-8, '''
.......u..........
...u...uuu..uu....
....uu..uuuu.uuu..
u...wuuu.wuuuuwuuu
.uuu..wuuuuwuuuuw.
..wuuuuwwuuuww....
.....wwuuuw.......''')}
def mane(px, q, x, y, head, sky=0):
    """his hair, brow at the right: it begins over the eye and leaves the flat brow bare (the user's loved side head), locks that grow out of the skull (no line between hair and hide, a shaded root), swept back over the nape; hair u base, w shade"""
    f = ask(q, 'hair'); T = f(q) if f else 'uuw'
    if not T: return
    o = {}; left, rows = MANE[q.lv]; g = {}; grid(g, rows, left, 3 - len(rows.split())); up = int(wave(q.t, 2, .1) > .5) + int(q.open > .5)
    for (a, b), c in g.items(): o[x + a, y + b - (up if a < 1 else min(up, 1) if a < 4 else 0) - sky * (a > 9)] = T[2] if c == 'w' else T[1] if (a, b - 1) in g else T[0]
    for a, b in o:
        for e in ((a + 1, b), (a - 1, b), (a, b - 1), (a, b + 1)):
            if e not in o and e not in head: px[e] = 'k'
    px.update(o)
NAPE = {1: [], 2: [(0, 8, 196, 6), (0, 10, 214, 5)], 3: [(-1, 8, 194, 8), (0, 10, 212, 7)]}
TUFT = {1: '''
..uuw.
.uuuw.
..uww.
...w..''', 2: '''
..uu.u..
.uuuuuw.
..uuuww.
..uuuw..
...uww..
...uw...
....w...''', 3: '''
..uu..u...
.uuuuuuww.
..uuuuuw..
.w.uuuww..
...uuuw...
...uuww...
....uw....
....uw....
....w.....'''}
CREST = {1: '''
..u.uu..
.uuuuuu.
...ww...''', 2: '''
..u..u...
.uuu.uuu.
..uuuuuw.
...wuww..''', 3: '''
...u...u....
..uuu.uuu.u.
.uuuuuuuuuuw
..wuuuuuuww.
....wuuw....'''}         # over a broad face: only what stands up behind the crown is seen, his brow stays bare as from the side
def eye(q): f = ask(q, 'eye'); return f(q) if f else EYES[os.environ.get('EYES', 'gold')]
EYES = dict(gold=dict(E='s', S='W', V='k'), pale=head_.EYE)
def tilt(o, x, y, q, n):
    """he looks up: the same head, its columns a px higher the further ahead"""
    w = {1: 6, 2: 6, 3: 6}[q.lv]; return {(a, b - n * max(0, (a - x - 3) // w)): c for (a, b), c in o.items()}
def his_head(px, q, x, y, up, jaw, P, sky=0):
    mark, crack = ask(q, 'mark') or (pale if not q.side and q.coat in ('white', 'pink', 'red') else None), ask(q, 'crack'); E = ask(q, 'ears'); own = lambda s=1: hide_all(q, 'ear', E(q, x, y, q.side, up, s) if E else head_.ears(q, x, y, q.side, up, s))
    kw = dict(jaw=jaw, eye=eye(q), hot=q.glow if jaw else 0., mark=(lambda a, b, c: mark(a, b, c, q)) if mark else None)
    if crack: kw['crack'] = lambda a, b: crack(a, b, q)
    if q.side:
        far = own(); lay(px, *[]); [lay(px, {(a + 4, b - 1): {'A': 'B', 'B': 'C'}.get(c, c) for (a, b), c in e.items()}) for e in far[-1:]]
        o = {}; head_.head(o, q, x, y, True, **kw); o = tilt(o, x, y, q, sky); px.update(hide(q, 'head', o)); mane(px, q, x, y, o, sky); [lay(px, e) for e in own()]; q.open < .5 and hair(px, q, [(x + a, y + b, d, l) for a, b, d, l in NAPE[q.lv]])
        S = head_.SEAT[q.lv]; P.eye = (x + {1: 8, 2: 8, 3: 9}[q.lv], y + 6); P.mouth = (x + S['mouth'][0], y + S['mouth'][1]); P.nape = (x + S['nape'][0], y + S['nape'][1]); P.skull = (x + S['crown'][0], y); P.nose = (x + S['nose'][0], y + S['nose'][1])
    else:
        [lay(px, e) for s in (1, -1) for e in own(s)]; o = {}; head_.head(o, q, x, y, False, **kw); px.update(hide(q, 'head', o)); f = ask(q, 'hair'); T = f(q) if f else 'uuw'
        if T: g = {}; grid(g, *((CREST[q.lv], x - {1: 4, 2: 5, 3: 6}[q.lv], y + head_.CROWN - {1: 1, 2: 2, 3: 3}[q.lv]) if head_.MOUTH else (TUFT[q.lv], x - {1: 3, 2: 4, 3: 5}[q.lv], y - 1))); g = {k: {'u': T[1], 'w': T[2]}[c] for k, c in g.items()}; [px.setdefault(e, 'k') for a, b in g for e in ((a + 1, b), (a - 1, b), (a, b - 1)) if e not in g]; px.update(g)
        low = max(b for a, b in o); P.eye = (x - {1: 5, 2: 6, 3: 6}[q.lv], y + 7); P.mouth = (x, y + head_.MOUTH[q.lv] if head_.MOUTH else low - 3); P.nape = P.skull = (x, y + head_.CROWN); P.nose = (x, low - 6)
LID = head_.LID
def pale(x, y, c, q):
    """the light coats from the front: the snout is a lit ridge with falling sides, a shade lies over the lid, no blaze: a white face without planes is a cow's"""
    if c not in 'ABC' or head_.MOUTH: return c
    m = -x - 1 if x < 0 else x + head_.ODD[q.lv]; a, b = LID[q.lv]
    if y <= a: return 'C' if y == a - 1 and m > 1 and c != 'A' else c
    return 'C' if y > b + 1 and (m > 1 or x > 0) else c
def hide_all(q, part, parts): return [hide(q, part, o) for o in parts]
# ---- four legs
PAW = {1: '''
.kkkk.
kBBBBk
kBCBCk
kkkkkk''', 2: '''
.kkkkk..
kBBBBBk.
kBBCBCBk
kkkkkkkk''', 3: '''
..kkkkk..
.kABBBBk.
kBBCBBCBk
kBCkBCkBk
.kkkkkkkk'''}
PAWF = {1: '''
.kkkk.
kBBBBk
kBkBkk
.kkkk.''', 2: '''
.kkkkk.
kBBBBBk
kBkBkBk
.kkkkk.''', 3: '''
..kkkkk..
.kABBBBk.
kABBBBBCk
kBkBBkBCk
.kkkkkkk.'''}
FOUR = {
 1: dict(head=(3, -20), trunk=[(-7, -7, 4), (-2, -8, 4.2), (3, -8.5, 4.4)], neck=[(3, -9, 4), (6, -11, 3.6), (7, -13, 3.2)], fore=[(4, -8, 3), (5, -4.5, 2), (5, -2, 1.8)], fpaw=3, fore2=[(7, -7, 2.6), (9, -4, 1.8), (9, -2, 1.6)], fpaw2=7,
         hind=[(-7, -6, 3.6), (-5, -4, 2.4), (-7, -2, 1.8)], hpaw=-9, hind2=[(-4, -6, 3), (-2, -4, 2), (-3, -2, 1.6)], hpaw2=-5, tail=[(-10, -6, 2.4), (-15, -3, 1.8), (-20, -2, 1.3), (-23, -4, .8)],
         ribs=[[(4, -13), (2, -7), (1, -2)], [(3, -14), (-2, -8), (-4, 0)], [(2, -14), (-6, -9), (-10, 0)], [(1, -14), (-10, -11), (-16, 0)], [(0, -14), (-12, -13), (-22, 0)]],
         open=[[(-7, -23), (-13, -33), (-23, -33)], [(-7, -23), (-17, -27), (-27, -23)], [(-7, -23), (-15, -21), (-24, -14)], [(-7, -23), (-12, -15), (-17, -7)], [(-2, -11), (-6, -9), (-10, -7)]],
         fopen=[[(-3, -25), (-6, -34), (-14, -37)], [(-3, -25), (-11, -32), (-20, -33)], [(-3, -25), (-11, -27), (-20, -25)], [(-3, -25), (-9, -20), (-15, -16)], [(0, -11), (-4, -9), (-7, -8)]],
         arm=[(1, -12), (-5, -14), (3, -14)], up=[(-1, -12), (-7, -16), (-7, -23)], fup=[(2, -12), (-1, -17), (-3, -25)], far=(5, -4)),
 2: dict(head=(7, -27), trunk=[(-10, -13, 3.8), (-3, -13.5, 3.5), (4, -14, 4.3)], neck=[(5, -15, 3.7), (8, -17.5, 3), (11, -20, 2.8)], fore=[(5, -12, 3.1), (3, -7.5, 2), (6, -2.5, 1.6)], fpaw=4, fore2=[(8, -12, 2.5), (11, -7, 1.8), (11, -2, 1.5)], fpaw2=9,
         hind=[(-11, -12, 3.7), (-7, -8, 2.5), (-12, -5, 1.8), (-11, -2, 1.6)], hpaw=-13, hind2=[(-7, -11, 3), (-3, -7.5, 2), (-7, -5, 1.5), (-6, -2, 1.4)], hpaw2=-8, tail=[(-13, -13, 2.6), (-18, -8, 2), (-23, -6, 1.4), (-27, -9, .9)],
         ribs=[[(4, -18), (1, -13), (0, -8)], [(3, -19), (-3, -13), (-5, -6)], [(2, -19), (-6, -15), (-10, -7)], [(1, -19), (-9, -16), (-15, -7)], [(0, -19), (-12, -18), (-20, -8)]],
         open=[[(-12, -36), (-21, -53), (-36, -53)], [(-12, -36), (-27, -44), (-41, -37)], [(-12, -36), (-24, -33), (-36, -22)], [(-12, -36), (-19, -23), (-27, -11)], [(-4, -16), (-9, -15), (-14, -13)]],
         fopen=[[(-5, -39), (-9, -54), (-21, -60)], [(-5, -39), (-18, -52), (-32, -53)], [(-5, -39), (-18, -42), (-32, -41)], [(-5, -39), (-14, -31), (-25, -25)], [(0, -16), (-5, -15), (-10, -14)]],
         arm=[(2, -17), (-7, -18), (3, -19)], up=[(-2, -18), (-11, -24), (-12, -36)], fup=[(3, -17), (-2, -26), (-5, -39)], far=(9, -6)),
 3: dict(head=(6, -31), trunk=[(-13, -13, 5), (-4, -13.5, 5), (5, -14, 6)], neck=[(6, -15, 5.4), (10, -18, 4.6), (11, -22, 4)], fore=[(6, -13, 4.4), (3.5, -7.5, 2.8), (7, -3, 2)], fpaw=3, fore2=[(10, -12, 3.4), (14, -7, 2.3), (14, -3, 1.9)], fpaw2=11,
         hind=[(-14, -12, 5), (-9, -7, 3.4), (-14, -5, 2.4), (-13, -3, 2)], hpaw=-16, hind2=[(-9, -11, 4), (-4, -7, 2.6), (-7, -4, 2), (-7, -3, 1.8)], hpaw2=-9, tail=[(-17, -12, 3.6), (-22, -6, 2.6), (-26, -4, 1.7), (-28, -7, 1)],
         ribs=[[(5, -20), (2, -12), (1, -4)], [(4, -21), (-4, -13), (-6, -3)], [(2, -22), (-8, -16), (-13, -4)], [(0, -22), (-12, -18), (-20, -2)], [(-2, -21), (-16, -19), (-25, -1)]],
         open=[[(-13, -41), (-23, -60), (-40, -62)], [(-13, -41), (-31, -51), (-47, -44)], [(-13, -41), (-28, -38), (-42, -27)], [(-13, -41), (-23, -27), (-33, -13)], [(-4, -18), (-10, -16), (-16, -14)]],
         fopen=[[(-5, -45), (-9, -62), (-24, -69)], [(-5, -45), (-20, -59), (-37, -62)], [(-5, -45), (-20, -48), (-38, -48)], [(-5, -45), (-16, -36), (-30, -30)], [(0, -18), (-6, -17), (-12, -16)]],
         arm=[(3, -18), (-7, -21), (4, -22)], up=[(-2, -20), (-13, -27), (-13, -41)], fup=[(4, -19), (-3, -30), (-5, -45)], far=(10, -8))}
FOURF = {
 1: dict(top=-19, chest=[(0, -8, 5), (0, -5, 4.6)], haunch=(5, -4, 2.6), hpaw=4, fore=[(3.4, -6, 2.4), (3.6, -2, 1.7)], tail=[(6, -4, 2), (12, -3, 1.6), (15, -6, 1)],
         ribs=[[(4, -11), (6, -7), (6, -1)], [(7, -12), (9, -7), (9, 0)], [(9, -12), (12, -8), (12, 0)], [(10, -11), (14, -7), (15.5, 0)]],
         open=[[(12, -22), (17, -30), (27, -33)], [(12, -22), (21, -23), (30, -20)], [(12, -22), (18, -14), (24, -8)], [(5, -11), (8, -7), (11, -4)]], arm=[(4, -9), (8, -13), (6, -12)], up=[(4, -10), (10, -14), (12, -22)]),
 2: dict(top=-29, chest=[(0, -13, 5), (0, -10.5, 4)], haunch=(5.2, -7, 2.8), hpaw=4, fore=[(4, -11, 2.6), (4.4, -6, 1.7), (4.2, -2, 1.5)], tail=[(5, -10, 2.2), (12, -6, 1.7), (16, -7, 1.2), (18, -11, .8)],
         ribs=[[(5, -14), (8, -11), (8, -6)], [(8, -16), (10.5, -12), (10.5, -5)], [(10.5, -17), (13, -12), (13, -5.5)], [(12, -16), (15.5, -12), (15.5, -7)]],
         open=[[(18, -34), (25, -46), (37, -50)], [(18, -34), (30, -37), (41, -33)], [(18, -34), (27, -25), (33, -17)], [(5, -17), (7, -13), (10, -10)]], arm=[(5, -14), (9.5, -16), (11.5, -17)], up=[(5, -16), (14, -22), (18, -34)]),
 3: dict(top=-31, chest=[(0, -13, 7.4), (0, -9, 6.4)], haunch=(9, -6, 3.8), hpaw=8, fore=[(6.5, -11, 4), (8.4, -7, 2.7), (7, -3, 2.1)], tail=[(8, -8, 3), (15, -3, 2.3), (18, -5, 1.6), (19.5, -10, 1), (18, -14, .7)],
         ribs=[[(7, -16), (11, -11), (11, -4)], [(11, -18), (13.5, -12), (13, -1)], [(14, -19), (16.5, -12), (15.5, -1)], [(15.5, -18), (18, -12), (18.8, -2)]],
         open=[[(24, -43), (31, -56), (43, -61)], [(24, -43), (36, -48), (44.5, -43)], [(24, -43), (34, -33), (41, -23)], [(7, -20), (10, -16), (14, -13)]], arm=[(7, -15), (13, -18), (15, -19)], up=[(6, -19), (18, -28), (24, -43)])}
def spread(q, n):
    """how far each finger is out (first one first), and the arm; the elbow goes first, the skin last, a small overshoot"""
    u = q.open; past = .08 * math.sin(math.pi * clamp((q.t - 45) / 7)) - .03 * math.sin(math.pi * clamp((q.t - 52) / 7)); live = .015 * math.sin(q.t * .5) * u; late = .6
    return ease(u, 0, .7) + past * .5, [ease(u * (1 + late) - late * i / (n - 1), 0, 1) + past * u + live for i in range(n)]
def swung(A, B, g, out):
    """a finger from A to B: its root goes straight, the rest turns round it over the outer side (out: the sign of x there), never through itself"""
    r = mix(A[0], B[0], g); o = [r]
    for a, b in zip(A[1:], B[1:]):
        u, v = ((p[0] - q_[0], p[1] - q_[1]) for p, q_ in ((a, A[0]), (b, B[0]))); s, e = math.atan2(u[1], u[0] * out), math.atan2(v[1], v[0] * out); s = mix(s, e + (2 * math.pi if e - s < -math.pi else 0), g); l = mix(math.hypot(*u), math.hypot(*v), g); o.append((r[0] + math.cos(s) * l * out, r[1] + math.sin(s) * l))
    return o
def fore_skin(px, q, S, E, K, s):
    """the sheet before the arm, from the shoulder to the wrist: shoulder, elbow and wrist are one limb"""
    lv = q.lv; paint = ask(q, 'cloth'); a = (S[0] + lv, S[1] - 1); e = mix(mix(a, K, .5), E, .4); o = {p: 'w' for p in poly([*(bez(a, e, K, j / 8) for j in range(9)), E, S])}
    for x, y in list(o):
        if (x + 1, y) not in o: o[x, y] = 'r'
    if paint: o = {(x, y): paint(Px(c=c, inside=True, u=.02, v=.3, d=9, x=x, y=y, sx=x, sy=y - lift(q), panel=0, across=.5, light=.5, wide=4, open=q.open, far=False, s=s), q) for (x, y), c in o.items()}
    lay(px, o)
def thrown(q, s): f = ask(q, 'laid'); return bool(f) and not f(s, q)
def wing(px, q, V, far, s, P):
    """one wing of the four legged one"""
    side_ = q.side; b = q.b; crouch = {1: 1, 2: 2, 3: 2}[q.lv] * bump(q.t, 24, 33, 34, 40); n = len(V['ribs']); arm, G = spread(q, n); old = at(q, q.t - 5); O, U = (V.get('fopen', V['open']), V.get('fup', V['up'])) if far and side_ else (V['open'], V['up'])
    def place(p, k, lag=0): x, y = p; return (s * x - (0 if side_ else (s < 0)), y - b * (1 - k) * (y < -8) + crouch * (y < -9) * (1 - k))
    run = lambda i, v: (1.1 * math.sin(2 * math.pi * (q.c / 48 - i * .22)), .5 * math.sin(2 * math.pi * (q.c / 48 - i * .22)))
    G = G[::-1]; R = []; shut = V['ribs']; bare = thrown(q, s if not side_ else (-1 if not far else 1))
    for i in range(n):
        A = [tuple(p) for p in shut[i]]
        if bare: A = [mix(p, r, .82) for p, r in zip(A, shut[-1 if side_ else 1])]
        if far and side_: A = [(x + 4, y + (0 if j else 1)) for j, (x, y) in enumerate(A)]
        B = O[n - 1 - i]; g = G[i]; dx, dy = run(i, 1); rib = [place(v, clamp(g)) for v in swung(A, B, g, -1 if side_ else 1)]; rib[2] = (rib[2][0] + dx * (1 - clamp(g)) * (.6 if q.lv < 3 else 1), rib[2][1] - max(0, dy) * (1 - clamp(g))); R.append(rib)
    wide = arm > .3; face = ('out' if far else 'in') if side_ and wide else 'in' if wide else ('in' if far and side_ else 'out')
    if not (far and side_): q.edge = {**getattr(q, 'edge', {}), s: R[0]}
    cloth(px, q, R, G, face, far and side_, s, P=P); bones(px, q, R, G, face, far and side_, s)
    S, E, K = (place(mix(p, r, arm), arm) for p, r in zip(V['arm'], U))
    w = {1: 1.7, 2: 2.1, 3: 2.9}[q.lv]
    if far and side_ and arm > .3:                                    # the far arm is the front rim of its sail, no second post beside the near one
        o = sol([(*bez(S, mix(E, mix(S, K, .5), .35), K, j / 8), w * (1 - .55 * j / 8)) for j in range(9)], 'BBCD', raw=True); lay(px, hide(q, 'arm', o))
    elif arm > .08:
        if side_ and arm > .3: fore_skin(px, q, S, E, K, s)
        lay(px, hide(q, 'arm', sol([(*S, w * 1.25), (*mix(S, E, .6), w), (*E, w * .8)], 'ABCD'))); lay(px, hide(q, 'arm', sol([(*E, w * .8), (*mix(E, K, .35), w * .95), (*K, w * .6)], 'ABCD')))
    x, y = round(K[0]), round(K[1]); m = 1 if side_ else -s
    if q.lv > 1 and not (far and side_) or arm > .3: lay(px, {(x + m, y - 1): 's', (x, y - 1): 'o', (x + 2 * m, y): 's'} if q.lv > 2 else {(x + m, y - 1): 's', (x, y - 1): 'o'})
    if not far: P.shoulder, P.elbow, P.wrist, P.fingers = S, E, K, [r[2] for r in R[::-1]]
def lapel(px, q, s=1, V=None):
    """the front edge of the cloak turned out: from the neck down along the first finger, thinner and thinner"""
    k = ease(q.open, .02, .4); R = q.edge[s]; w = {1: 1.4, 2: 1.7, 3: 2.3}[q.lv]; V = V or {1: .8, 2: .9, 3: .86}[q.lv]; paint = ask(q, 'cloth')
    if k > .85 or not q.side and thrown(q, s): return
    C = [(*bez(*R, V * j / 9), w * (1 - .75 * (j / 9) ** 1.5) * (1 - k)) for j in range(10)]; o = sol(C, 'rrrw', cut=(.3, 0, -.35), raw=True)
    if s == 1 and not q.side: o = {p: 'r' if c == 'r' and (p[0] - 1, p[1]) not in o else 'w' if c == 'w' or (p[0] + 1, p[1]) not in o else 'r' for p, c in o.items()}
    if paint: o = {(x, y): paint(Px(c=c, inside=True, u=0., v=clamp((y - R[0][1]) / (R[2][1] - R[0][1] or 1)), d=9, x=x, y=y, sx=x, sy=y - lift(q), panel=0, across=0., light=0., wide=3, open=q.open, far=False, s=s), q) for (x, y), c in o.items()}
    lay(px, o)
LIT = (.3, -.2, -.6)
def four(px, q, P):
    V = (FOUR if q.side else FOURF)[q.lv]; lv = q.lv; b, h, u = q.b, q.h, q.open; cr = {1: 1, 2: 2, 3: 2}[lv] * bump(q.t, 24, 33, 34, 40); rise = {1: 1, 2: 2, 3: 3}[lv] * u; w = wave(q.t, 2); up = lambda v, k=1.: (v[0], v[1] - (b - cr + rise) * k, *v[2:])
    tail = [(x + (0 if q.side else 0), y + math.sin(2 * math.pi * q.c / 48 - j) * j * .45, r) for j, (x, y, r) in enumerate(V['tail'])]; P.tail = tail[-1][:2]; put = lambda part, o: lay(px, hide(q, part, o)); T, D = 'ABCD', 'BCDD'
    if q.side:
        jaw = int(42 <= q.t < 66); hx, hy = V['head']; hx, hy = hx + round(2 * u), round(hy - h + cr - rise * 1.2); nk = [up(v) for v in V['neck']]; nk[-1] = (nk[-1][0] + 2 * u, hy + {1: 7, 2: 7, 3: 9}[lv], nk[-1][2])
        wing(px, q, V, True, 1, P); put('tail', sol(tail, T))
        for leg, paw, far in ((V['hind2'], V['hpaw2'], 1), (V['fore2'], V['fpaw2'], 1)): put('leg', sol(leg, D)); g = {}; grid(g, PAW[lv], paw, -3 - (lv == 3)); px.update(hide(q, 'paw', {k: {'A': 'B', 'B': 'C', 'C': 'D'}.get(c, c) for k, c in g.items()}))
        tr = [up(v, j / 2) for j, v in enumerate(V['trunk'])]; put('trunk', sol(tr, T, (.3, -.3, -.7))); put('leg', sol(V['hind'], T, LIT)); g = {}; grid(g, PAW[lv], V['hpaw'], -3 - (lv == 3)); px.update(hide(q, 'paw', g))
        if u > .3: wing(px, q, V, False, 1, P)                       # open, his arm leaves the shoulder blade: foreleg, neck and ear lie before it
        put('leg', sol([up(V['fore'][0])] + V['fore'][1:], T, LIT)); g = {}; grid(g, PAW[lv], V['fpaw'], -3 - (lv == 3)); px.update(hide(q, 'paw', g))
        N = sol(nk, T, (.3, -.45, -.8)); put('neck', N); px.update(throat(q, N)); P.back = [v[:2] for v in crv([(x, y - r) for x, y, r in tr], 6)][::-1]; P.breast = (tr[-1][0] + tr[-1][2], tr[-1][1]); P.hip = V['hind'][0][:2]
        if u <= .3: wing(px, q, V, False, 1, P); lapel(px, q)
        his_head(px, q, hx, hy, ease(q.t, 36, 44) - ease(q.t, 68, 82), jaw, P)
        return
    jaw = int(42 <= q.t < 66); put('tail', sol(tail, T)); top = round(V['top'] - h + cr - rise)
    if u > .3: wing(px, q, V, True, 1, P); wing(px, q, V, False, -1, P)
    for s in (1, -1): x, y, r = V['haunch']; put('leg', sol([(s * x - (s < 0), y, r)], D)); g = {}; grid(g, PAWF[lv], (V['hpaw'] if s > 0 else -V['hpaw'] - len(PAWF[lv].split()[1])), -5 - (lv == 3)); px.update(hide(q, 'paw', {k: {'A': 'B', 'B': 'C', 'C': 'D'}.get(c, c) for k, c in g.items()}))
    if u <= .3: Z = V['ribs'][0]; U = [Z[0], Z[1], Z[2], (V['fore'][-1][0] - 1, Z[2][1]), (2, Z[0][1] + 3)]; under_arm(px, q, U, 1, b); under_arm(px, q, U, -1, b)
    put('trunk', belly([up((x, y, r * .85)) for x, y, r in V['chest']], V['chest'][0][2] * .85, V['chest'][0][1] - b + cr - rise, q))
    for s in (1, -1):
        L = V['fore']; put('leg', sol([(s * x - (s < 0), y - (b - cr + rise) * (j == 0), r) for j, (x, y, r) in enumerate(L)], T if s < 0 else D)); n = len(PAWF[lv].split()[1]); g = {}; grid(g, PAWF[lv], round(s * L[-1][0] - (s < 0)) - n // 2, -3 - (lv == 3)); px.update(hide(q, 'paw', g if s < 0 else {k: {'A': 'B'}.get(c, c) for k, c in g.items()}))
    if u <= .3: wing(px, q, V, True, 1, P); wing(px, q, V, False, -1, P)
    lapel(px, q, 1, .5); lapel(px, q, -1, .72); P.breast = (0, V['chest'][0][1]); P.back = [(0, top)]; P.hip = V['haunch'][:2]
    his_head(px, q, 0, top, ease(q.t, 36, 44) - ease(q.t, 68, 82), jaw, P)
ARMF = {1: 1.7, 2: 1.9, 3: 2.7}
SLEEVE = {                                                             # his cloak at rest, hung on the arms: front one first
 1: {True: [[(4, -12), (5, -7), (7, -3)], [(2, -13), (0, -7), (2, 0)], [(0, -14), (-5, -8), (-5, 0)], [(-2, -14), (-9, -9), (-12, 0)], [(-3, -14), (-12, -11), (-20, 0)]],
     False: [[(4, -10), (7, -8), (8, -5)], [(6, -12), (10, -7), (11, -1)], [(9, -14), (13, -8), (14, 0)], [(10.5, -14), (15, -7), (17, 0)], [(10.5, -14), (15, -7), (17, 0)]]},
 2: {True: [[(5, -16), (5, -11), (7, -6)], [(3, -17), (-1, -12), (-2, -5)], [(0, -18), (-5, -13), (-8, -5)], [(-2, -18), (-10, -14), (-14, -4)], [(-4, -17), (-14, -14), (-21, -4)]],
     False: [[(6, -14), (9, -12), (11, -10)], [(8, -16), (11, -12), (12, -7)], [(12, -19), (15, -12), (15, -5)], [(13.5, -19), (17, -11), (17, -6)], [(13.5, -19), (17, -11), (17, -6)]]},
 3: {True: [[(5, -18), (6, -11), (10, -4)], [(2, -20), (-1, -12), (2, 0)], [(-2, -21), (-7, -13), (-6, 0)], [(-6, -22), (-13, -15), (-14, 0)], [(-9, -20), (-18, -14), (-24, 0)]],
     False: [[(8, -17), (12, -15), (14, -11)], [(11, -20), (14, -14), (15, -6)], [(15, -23), (17, -12), (16.5, 0)], [(17, -23), (19, -12), (19, -1)], [(17, -23), (19, -12), (19, -1)]]}}
def under_arm(px, q, V, s, y0=0.):
    """from the front: the inside of the cloak behind the arm or the leg"""
    paint = ask(q, 'cloth'); o = {}; low = max(v[1] for v in V); high = min(v[1] for v in V)
    if thrown(q, s): return
    rise = 1 - .55 * ease(q.open, .02, .3)                              # as the arm lifts the lining goes up with it, no curtain stays behind
    for x, y in poly([(s * a - (s < 0), b * (rise if b > -8 else 1) - y0) for a, b in V]): k = clamp((y - high) / (low - high)); t = (abs(x + .5) % 4) / 4; c = 'r' if k > .5 + .3 * abs(t - .5) and t > .2 else 'w'; o[x, y] = paint(Px(c=c, inside=True, u=t * .3, v=k, d=low - y, x=x, y=y, sx=x, sy=y - lift(q), panel=0, across=t, light=t, wide=4, open=q.open, far=False, s=s), q) if paint else c
    lay(px, o)
UNDER = {1: [(2, -9), (10, -8), (12, -1), (3, -2)], 2: [(3, -12), (12, -11), (13, -5), (10, -3), (4, -5)], 3: [(4, -15), (15, -14), (17, -1), (13, -2), (10, -1), (4, -3)]}
SLIM = {1: .78, 2: .72, 3: .68}; APART = {1: 1, 2: 1, 3: 1.5}
def heat(q, k):
    """the fire on its way up through the breast, k 0 at the belly to 1 at the throat: a letter, None where it is dark"""
    z = bump(q.t, 38 + 8 * k, 45 + 8 * k, 58 + 6 * k, 66 + 6 * k); return None if z < .3 else 'H' if z < .75 else 'G'
def throat(q, *parts):
    """from the side: seams down the front of neck and breast, two px each"""
    o = {}; [o.update(p) for p in parts]; ys = sorted({y for x, y in o}); out = {}; w = {1: 1, 2: 2, 3: 3}[q.lv]
    if not ys: return out
    for y in ys[2:]:
        if (y - ys[0]) % 3 == 0:
            x = max(a for a, b in o if b == y); c = heat(q, 1 - (y - ys[0]) / max(1, len(ys))) or 'D'; out.update({(x - i, y): 'H' if i == w - 1 and c == 'G' else c for i in range(w)})
    return out
def belly(T, r, top, q):
    """the breast from the front: plates, a seam every third row"""
    o = sol(T, 'BBCD', cut=(.5, -.25, -.7)); d = {'B': 'C', 'C': 'D'}; low = round(top) + 2; o = {(x, y): 'C' if y > low and c == 'B' else c for (x, y), c in o.items()}; return {(x, y): (heat(q, 1 - (y - top) / 12) or d.get(c, c)) if (y - round(top)) % 3 == 0 and (x, y - 1) in o and abs(x + .5) < r * .75 else c for (x, y), c in o.items()}
def bent(a, b, k): x, y = mix(a, b, .5); dx, dy = b[0] - a[0], b[1] - a[1]; return x - dy * k, y + dx * k
def width(q, a): return getattr(a, 'open', q.open)                      # how far this wing is out: a weapon throws one and stands on the other (weapons/shade_wing.py)
def sleeve(px, q, r, a, far, P):
    """his arm and the cloak that hangs on it"""
    true = q.open; q.open = width(q, a); _sleeve(px, q, r, a, far, P); q.open = true
def _sleeve(px, q, r, a, far, P):
    lv = q.lv; sd = q.side; s = a.s; m = 1 if sd else s; back = getattr(q, 'back', False); HANG = behind.HUNG[lv] if back else SLEEVE[lv][sd]
    if not sd: z = APART[lv] * (1 - q.open); a = types.SimpleNamespace(**{**a.__dict__, 'kn': (a.kn[0] + s * z, a.kn[1]), 'el': (a.el[0] + s * z * .2, a.el[1] + (0, 3, 5)[lv - 1] * (1 - q.open))})
    n = 5; k = ease(q.open, 0, .8); inner = far and sd; arm, G = spread(q, n); R = []; old = rig(at(q, q.t - 5)); o = old.far if a is r.far else old.near; bare = thrown(q, s if not sd else (-1 if not far else 1))
    rest = (SIDE_KN if sd else FRONT_KN)[lv]; loose = 1 if sd else 1 - ease(q.open, .05, .4); off = (a.kn[0] - m * rest[0] - (3 if inner else 0) , min(0, a.kn[1] - rest[1]) * loose); lag = (o.kn[0] - m * rest[0] - (3 if inner else 0), min(0, o.kn[1] - rest[1])); T = 'BCDD' if inner else 'ABCD'; w = ARMF[lv]
    U = pose(at(q, 60)); z = ease(q.open, .55, 1); tips = [mix((a.kn[0] + m * (x - U['kn'][0]), a.kn[1] + y - U['kn'][1]), v, z) for (x, y), v in zip(U['tips'], a.tips)]          # on the way up the fingers point where they will stand: a half open fan, no rag
    mid = mix(tips[2], a.at, .62 if sd else .55); far_end = (mix(tips[2], a.at, .9)); K = a.kn; up = -m if sd else m
    opened = [[K, bent(K, tips[0], .14 * up), tips[0]], [K, bent(K, tips[1], .08 * up), tips[1]], [K, bent(K, tips[2], .03 * up), tips[2]], [a.el, bent(a.el, mid, -.05 * up), mid], [a.sh, mix(a.sh, a.at, .5), a.at]][::-1]; G = G[::-1]     # the hindmost fold is the first finger: he opens like a fan, nothing crosses
    low = ({1: 1.5, 2: 3, 3: 4}[lv] if sd else {1: 1, 2: 2, 3: 3}[lv]) * bump(q.t, 24, 34, 34, 40) + .5 * bump(q.t, 76, 82, 83, 94)
    for i, A in enumerate(HANG):
        if bare: A = [mix(x, z, .82) for x, z in zip(A, HANG[-1 if sd else 2])]
        hold = i / 4 if back else 1 - i / 4; beat = a.set and a.set < 1 and max(0, 1 - abs((1 - a.set) * 5 - i) / 1.1) * (1 if lv < 3 else 1.6) or 0; stir = .8 * math.sin(2 * math.pi * (q.c / 48 - i * .21))
        x = lambda v: m * v + (3 if inner else 0) - (0 if sd else s < 0); A = [(x(A[0][0]), A[0][1] + low - q.b * .6 + (1 if inner else 0)), (x(A[1][0]) + off[0] * .45 * hold, A[1][1] + low * .5 + off[1] * .4 * hold), (x(A[2][0]) + mix(lag[0], off[0], hold) * (.35 + .4 * hold) + stir * (1 - hold), A[2][1] + off[1] * hold * .9 - beat)]
        if moving(q): A = going.blown(q, A, i, m, sd, back)
        if not sd: z = ease(q.open, .05, .4); dx, dy = (opened[i][0][j] - A[0][j] for j in (0, 1)); A = [(x + dx * z, y + dy * z) for x, y in A]          # the roots go to the arm first: no sheet stands up behind the shoulder
        R.append(swung(A, opened[i], G[i], -1 if sd else s))
    q.ribs = {**getattr(q, 'ribs', {}), (inner, s): R}
    wide = k > .3; face = ('out' if inner else 'in') if wide and sd else 'out' if wide and back else 'in' if wide else ('in' if inner else 'out'); lifted = max(0, -off[1])
    fore = lambda: (lay(px, hide(q, 'arm', sol([(*a.sh, w * 1.25), (*mix(a.sh, a.el, .6), w), (*a.el, w * .85)], T, LIT) if sd or wide else sol([(*a.sh, w), (*a.el, w * .8)], 'BCDD'))), lay(px, hide(q, 'arm', sol([(*a.el, w * .85), (*mix(a.el, a.kn, .3), w), (*a.kn, w * .62)], T, LIT))))
    def hand():
        if a.hand: g = {}; arms.claw(g, q, a.kn, inner); px.update(hide(q, 'claw', g))
    if inner:
        if getattr(a, 'face', None) and wide: face = a.face
        cloth(px, q, R, G, face, True, 1, P=P); bones(px, q, R, G, face, True, 1)
        if wide: lay(px, hide(q, 'arm', sol([(*bez(a.sh, mix(a.el, mix(a.sh, a.kn, .5), .35), a.kn, j / 8), w * (1.1 - .55 * j / 8)) for j in range(9)], 'BBCD', raw=True)))          # one curve, no second post
        else: fore()
        hand(); return
    if a is r.near or s == -1: P.shoulder, P.elbow, P.wrist, P.fingers = a.sh, a.el, a.kn, [v[2] for v in R[::-1]]
    if not wide: fore(); hand()
    if not sd or True: q.edge = {**getattr(q, 'edge', {}), (1 if sd else s): R[0]}
    if getattr(a, 'face', None) and wide: face = a.face
    ridge = (a.el, mix(a.el, a.kn, .6), w * .9) if not wide else None
    cloth(px, q, R, G, face, False, 1 if sd else s, pocket={1: 3, 2: 4, 3: 5.5}[lv] + lifted * 1.5, P=P, ridge=ridge); bones(px, q, R, G, face, False, 1 if sd else s)
    if wide: fore(); hand()
    elif back: pass          # from behind the forearm stands ahead of the cloak
    else: z = .34 if sd else .45; lay(px, hide(q, 'arm', sol([(*mix(a.el, a.kn, z), w * (.85 if sd else .72)), (*mix(a.el, a.kn, .65), w * (.9 if sd else .78)), (*a.kn, w * .55)], T, LIT))); hand()
    if k > .6: return
    x, y = a.el if sd else mix((R[3][0][0], R[3][0][1] + w), a.el, k); d = (160 if sd else 90 - 35 * s) - 20 * k * m; ln = {1: 2.4, 2: 3.4, 3: 4.4}[lv] * (1 - .8 * k); lay(px, {(u, v): 'o' if c == 'B' else 's' for (u, v), c in blade((x - (.5 if sd else 0), y - w * .5), d, ln, 1.9, .3, 'ABB', blunt=.15).items()})
SIDE_KN = {n: v['rest']['kn'] for n, v in arms.SIDE.items()}; FRONT_KN = {n: v['rest']['kn'] for n, v in arms.FRONT.items()}
BARE_POSE, BARE_RIG = arms.pose, arms.rig
SMALL = 3                                                              # px the half grown one stands lower than arms has him: 2 is a bit smaller than 3
STAND = {True: {1: ((-3, -12), (8, -1)), 2: ((-4.5, -20), (8, -1)), 3: ((-6, -22.5), (10, -1))}, False: None}   # from the side: elbow and knuckle he stands with, the forearm steep
FTAIL = {1: [(4, -7, 2.4), (10, -6, 1.8), (15, -9, 1.1)], 2: [(3, -14, 2.8), (10, -11, 2.2), (17, -11, 1.6), (22, -17, 1)], 3: [(4, -17, 3.4), (13, -12, 2.8), (22, -12, 2), (28, -19, 1.2)]}          # open, from the front: it leaves behind the hip and swings out beside him, no hook between the feet
def pose(q):
    """arms.pose for a dragon of this file: the same bones, the rise and the spread slower (q.open as paced), the push off the ground first"""
    if not getattr(q, 'cloaked', False): return BARE_POSE(q)
    P = (arms.SIDE if q.side else arms.FRONT)[q.lv]; r, l, u = (dict({**P['rest'], **P[n]}) for n in ('rest', 'low', 'up')); t = q.t; o = {}
    if q.side:
        r['kn'] = l['kn'] = STAND[True][q.lv][1]; n = q.lv; u['kn'] = (u['kn'][0] - 3 * n, u['kn'][1] + n); u['sh'] = (u['sh'][0] - 1.5 * n, u['sh'][1] + .7 * n); u['tips'] = [(x - n, y + n) for x, y in u['tips']]; u['far'] = (3 * n, -1.5 * n)          # open, the arm leaves the shoulder blade behind neck and ear
    else: u['tail'] = FTAIL[q.lv]
    a = bump(t, 24, 34, 34, 40) + .55 * bump(t, 76, 82, 83, 94); k = paced(q); over = .07 * bump(t, 44, 48, 49, 56); late = .5 * ease(t, 36, 48) + .5 * snap(t, 36, 48) if t < 50 else k
    if moving(q): a, k, over, late, t = q.m['low'], q.m['open'] * (1 - q.m['fly']), 0, q.m['open'] * (1 - q.m['fly']), 48
    for n in r:
        if n != 'tips': o[n] = mix(mix(r[n], l[n], a), u[n], late if n in ('kn', 'U', 'F', 'far', 'hind', 'knee') else k)
    if q.side: z = math.sin(math.pi * late) * (1, 1.5, 2)[q.lv - 1]; o['kn'] = (o['kn'][0] - 5 * z, o['kn'][1] - 3 * z)          # the wrist swings up behind the breast, not past the throat
    o['late'] = late; o['tips'] = []; s = late + over
    for i, tip in enumerate(r['tips']):
        e = clamp(s * 1.18 - .09 * i) if late < 1 else 1 + over; g, m = arms.turn(r['kn'], mix(tip, l['tips'][i], a), u['kn'], u['tips'][i], e); g += math.sin((t - 48) * .3 - i * .5) * .08 * late * (-1 if u['kn'][0] < u['sh'][0] or u['sh'][0] < 0 else 1); o['tips'].append((o['kn'][0] + math.cos(g) * m, o['kn'][1] + math.sin(g) * m))
    if q.lv == 2:
        d = SMALL * (1 - k); down = lambda v: (v[0], v[1] + d, *v[2:])
        for n in ('trunk', 'neck'): n in o and o.update({n: [down(v) for v in o[n]]})
        o['sh'] = down(o['sh']); o['at'] = down(o['at']); o['tail'] = [down(v) if j == 0 else v for j, v in enumerate(o['tail'])]
        if 'top' in o: o['top'] += d
    return o
def rig(q):
    r = BARE_RIG(q)
    if not getattr(q, 'cloaked', False): return r
    r = going.moved(q, set_right(q, r)) if moving(q) else set_right(q, r); f = getattr(q, 'bent', None); f and f(r); return r
def set_right(q, r):
    late = pose(q)['late']
    if not q.side:                                                     # on the way up the elbow stays out at the side, it does not fold in before the throat
        F = arms.FRONT[q.lv]; A, B = F['rest'], {**F['rest'], **F['up']}; z = math.sin(math.pi * late) ** .5 if 0 < late < 1 else 0; e = mix(*(knee(P['sh'], P['kn'], P['U'], P['F'], 1) for P in (A, B)), late)
        for a in (r.near, r.far): a.el = mix(a.el, (e[0] * a.s, e[1]), z)
        return r
    e, k = STAND[True][q.lv]; z = 1 - ease(late, 0, .5)
    for a in (r.near, r.far):
        if a is r.far:                                                 # the far arm stands behind the near one, half hidden: never a paw stretched out ahead of him
            x = -6 * z; a.kn = (a.kn[0] + x, a.kn[1]); a.tips = [(i + x, j) for i, j in a.tips]; a.el = (a.el[0] + x, a.el[1])
        a.el = mix(a.el, (e[0] + (a.kn[0] - k[0]) * .3, e[1] - q.b + (SMALL if q.lv == 2 else 0) * z + a.kn[1] * .2), z)
    return r
arms.pose, arms.rig = pose, rig                                        # every version asks arms itself: they all get his own bones; the other dragons keep theirs
def wyvern(px, q, P):
    true = q.open; q.open = q.m['open'] if moving(q) else pose(q)['late']; stand(px, q, P); q.open = true
def cue(q, name, px, P, r):
    """what a weapon draws into him between his parts (weapons/him.py): back tail body wing crest head"""
    f = getattr(q, 'cue', None); f and f(name, px, P, r)
def stand(px, q, P):
    if getattr(q, 'back', False): return behind.stand(px, q, P)
    r = rig(q); cue(q, 'back', px, P, r); lv = q.lv; put = lambda part, o: lay(px, hide(q, part, o)); T = 'ABCD'; q.edge = {}; u = ease(q.open, .1, .5); r.tail = [(v[0] * (1. if q.side else {1: 1, 2: .9, 3: .88}[lv]), *v[1:]) for j, v in enumerate(r.tail)]; P.tail = r.tail[-1][:2]; P.hip = r.trunk[0][:2]; P.breast = r.trunk[-1][:2]
    P.back = [v[:2] for v in crv([(x, y - w) for x, y, w in r.trunk], 6)][::-1] if q.side else [(0, r.trunk[0][1])]
    if q.side:
        sleeve(px, q, r, r.far, True, P); g = {}; (going.trailing if flat_out(q) else arms.leg)(g, q, *r.legs[0]); px.update(hide(q, 'leg', g)); put('tail', sol(r.tail, T)); cue(q, 'tail', px, P, r); put('trunk', sol(r.trunk, T, (.3, -.3, -.7))); g = {}; (going.trailing if flat_out(q) else arms.leg)(g, q, *r.legs[1]); px.update(hide(q, 'leg', g)); N = sol(r.neck, T, (.3, -.45, -.8))
        shut = width(q, r.near) <= .3 or getattr(r.near, 'over', False)
        if not shut: sleeve(px, q, r, r.near, False, P)               # open, neck and ear lie before the arm
        put('neck', N); px.update(throat(q, N)); cue(q, 'body', px, P, r)
        if shut: sleeve(px, q, r, r.near, False, P)
        width(q, r.near) > .3 or lapel(px, q) if hasattr(r.near, 'open') else lapel(px, q); cue(q, 'wing', px, P, r); his_head(px, q, *r.head, r.up, r.jaw, P, 1); cue(q, 'head', px, P, r)
        return
    put('tail', sol(r.tail, T)); cue(q, 'tail', px, P, r)
    wide = {a.s: width(q, a) > .3 for a in (r.far, r.near)}; [sleeve(px, q, r, a, a is r.far, P) for a in (r.far, r.near) if wide[a.s]]
    [under_arm(px, q, UNDER[lv], s, q.b) for s in (1, -1) if not wide[s]]
    for hip, (x, y), far, kn in r.legs: z = 1 - .3 * (1 - q.open); put('leg', sol([(x * z, y - 1.5 - 1.5 * (1 - q.open), 1.5), (kn[0] * z, kn[1], 2.1 * z), (hip[0] * z, hip[1], 3 * z)], 'CCDD' if q.open < .5 else 'BCCD')); q.open > .5 and lv > 1 and px.update({(round(x) + i, round(y)): 'y' for i in (-1, 1)})
    top = r.trunk[0][1]; put('trunk', belly([(x, y, w * SLIM[lv]) for x, y, w in r.trunk[::-1] + r.neck], r.trunk[0][2] * SLIM[lv], top, q)); cue(q, 'body', px, P, r)
    [sleeve(px, q, r, a, a is r.far, P) for a in (r.far, r.near) if not wide[a.s]]
    r.top = r.head[1] + round({1: 1, 2: 3, 3: 4}[lv] * (1 - q.open)); cue(q, 'wing', px, P, r); cue(q, 'crest', px, P, r); his_head(px, q, r.head[0], r.top, r.up, r.jaw, P); cue(q, 'head', px, P, r)
def lift(q): return arms.lift(q) if q.w else 0
def lick(o, x, y, deg, ln, r, t, seed):
    """one torn tongue of his blue fire, three tones, from its root on"""
    a = lambda d, n: (x + math.cos(math.radians(d)) * n, y - math.sin(math.radians(d)) * n); w = 7 * math.sin(t * .8 + seed * 2.1)
    for up, k, c in ((1, 1, 'H'), (.74, .62, 'G'), (.46, .34, 'F')): o.update({p: c for p in tube([(x, y, r * k * .55), (*a(deg + w * .4, ln * up * .5), r * k), (*a(deg + w, ln * up), .3)], 'HH')})
def fire(px, q, P):
    """he breathes once, 46 to 68: it leaves the open mouth with a gap, spreads, tears; 1 only hiccups"""
    k = bump(q.t, 46, 52, 60, 68); o = {}; t = q.t; x, y = P.mouth
    if k < .12 or not q.side: return
    if q.side:
        deg = 14 if q.w else -10; L = {1: 7, 2: 16, 3: 21}[q.lv] * k; gap = 3
        for i, (d, n, r) in enumerate(((19, .7, 1.5), (-20, .62, 1.5), (-7, .9, 1.7), (6, 1, 1.9))[-1 if q.lv == 1 else 0:]): u = deg + d; lick(o, x + gap + math.cos(math.radians(u)), y - math.sin(math.radians(u)) * 2, u, L * n * (.88 + .16 * math.sin(t * 1.1 + i * 2.2)), r * (.5 + .5 * k) * (1 if q.lv > 1 else .7), t, i)
        for i in range(q.lv):
            a = ((t * 1.3 + i * 9) % 22) / 22; u = deg + (i - 1) * 17; n = gap + L * (.9 + .5 * a)
            if k > .5: lick(o, x + math.cos(math.radians(u)) * n, y - math.sin(math.radians(u)) * n, u + 10, 4 * (1 - a) + 1, 1.4 * (1 - a) + .4, t, i + 5)
    px.update({p: c for p, c in o.items() if p[1] < (4 if q.w else -1)})
def towards(put, q):
    """the same breath from the front, foreshortened: a torn blaze that stands in the open mouth and comes at us, wider than high; never a beard, never a stream"""
    k = bump(q.t, 46, 52, 60, 68); t = q.t; o = {}
    if k < .12: return
    x, y = q.P.mouth; K = {1: .45, 2: .8, 3: 1.05}[q.lv] * k; beat = 1 + .12 * math.sin(t * 1.3)
    for i, (d, n) in enumerate(((128, 6.5), (52, 6.5), (152, 13), (28, 13), (176, 10), (4, 10), (198, 16), (342, 16), (220, 10), (320, 10), (242, 13), (298, 13), (270, 8.5))):
        n *= K * beat * (.82 + .3 * math.sin(t * .95 + i * 2.3)); u = math.radians(d); lick(o, x - .5 + math.cos(u) * 2 * K, y + 1 - math.sin(u) * 1.5 * K, d, n, 2.1 * K, t, i)
    o.update({p: 'F' for p in tube([(x - .5 - 1.6 * K, y + 1, 2.3 * K), (x - .5 + 1.6 * K, y + 1, 2.3 * K)], 'FF')})
    for i in range(6):                                                 # shreds that tear off and fly on, out to the sides
        a = ((t * 1.4 + i * 3.7) % 22) / 22; d = (150, 30, 185, 355, 222, 318)[i]; u = math.radians(d); n = (14 + 11 * a) * K
        if k > .5 and a < .85: lick(o, x + math.cos(u) * n, y - math.sin(u) * n * .8, d, (4 * (1 - a) + 1) * K, (1.5 * (1 - a) + .4) * K, t, i + 3)
    put({(a, b - 9): c for (a, b), c in o.items()}, 0, 9, lift(q))
def body(px, q):
    q.cloaked = True; q.open = paced(q); P = Px(hem=[]); (wyvern if q.w else four)(px, q, P); fire(px, q, P); f = ask(q, 'after'); f and f(px, q, P); q.P = P; px.update(toned(q, px)); m = dict(px); close(m); q.mass = set(m)
def over(put, q):
    """grass: blades jump where a knuckle comes down and as the wings are thrown open; from the front his fire stands on it before him"""
    f = ask(q, 'over'); f and f(put, q); g = []; q.side or getattr(q, 'back', False) or towards(put, q)
    if q.w:
        r = rig(at(q, 19)); r2 = rig(at(q, 32)); g += [(19, r.near.kn[0], 4), (32, r2.far.kn[0], 4), (82, r.near.kn[0], 4), (82, r2.far.kn[0], 4)]
    if q.lv > 1: g += [(41, -9, 4), (42, 9, 4)]
    for at_, x, n in g:
        age = q.t - at_
        if 0 <= age < 18:
            for i in range(n):
                vx = (i - (n - 1) / 2) * .32; z, h, lies = fly(age, vx, 1.05 + .35 * noise(i, at_), .14)
                if lies >= 3: continue
                a, b = round(x + z), 1 + i % 2; o = {k: 'g' for k in ((0, 0), (0, -1) if (age + i) % 6 < 3 else (1, 0)) if not any((a + k[0], b + k[1] - f(h) + lift(q)) in q.mass for f in (math.floor, math.ceil))}          # behind him: on a paw it is a hole
                if o: put(o, a, b, h)
def under(put, q): f = ask(q, 'under'); f and f(put, q)
def flat(put, q): f = ask(q, 'flat'); f and f(put, q)
import behind, going
