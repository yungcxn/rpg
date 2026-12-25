# stand_moves.py: the planted tree for game.py, a sprite of its own beside him (tree.py Stand): feet of the cell = where it stands. it falls the way he strikes it,
# so 'down' falls towards us, 'up' away; to his other side the right one is mirrored. a move ending in a digit: that much earth in its foot. layers: mound (the roots' hold and torn-up
# earth, over its foot), torn (the bare patch), under (its smear; falling towards us the mound too), far and farunder (level 3 facing right: what lies past CUT)
from game import *
import tree as R, types
from tree_moves import steep, band, crows
def steep_(f): steep(f); R.SINK = .56 if f != 'right' else R.SINK      # at .72 the lying crown left its cell at level 3
CROWN = {1: 9, 2: 14, 3: 19}                         # half as wide as the crown is
NAMES = (*(f'stand{w}' for w in range(4)), *(f'shake{w}' for w in range(4)), *(f'fall{w}' for w in range(4)), 'rode', 'lie')
def built(level, f, load):
    c = types.SimpleNamespace(each=[], t=0, seed=0); me = types.SimpleNamespace(T=R.Tree(level, 0, load, False), c=c, level=level, f=1, x=0, y=0, st=None, where={}); st = R.Stand(me); st.x = st.y = 0; st.T.fat = float(load); st.args = lambda: ((0, 0, st.z), 0, st.el, beast.YAW[f], 0); return c, me, st
def shot(st, level, t):                              # its px as it stands now
    f = st.side; T = st.T; T.tw = {'right': 0, 'down': -90, 'up': 90}[f]; q, _ = T.drawn(*st.args()); R_ = T.ball * 1.35 + 3; got = []
    body = {k: v[0] for k, v in R.inkz(q).items() if k[1] < 7 and (k[1] < 2 or k[1] <= 6.5 * math.sqrt(max(0, 1 - (k[0] / R_) ** 2)) or abs(k[0]) > R_)}      # its ball stays sunk in the turf
    mound = {(x, y + 1): c for (x, y), c in st.mound.items()}; A = [(a, p[8]) for a, p in st.arc if t - a < 6]
    if f == 'down':                                  # it comes over the turf towards us: only what is above the ground, and its roots' hold lies behind it
        T.earth = False; wood, _ = T.drawn(*st.args(), 0); T.earth = True; body.update({k: v[0] for k, v in R.inkz(wood).items() if k[1] >= 2 and st.el < 55})
    if f == 'right': R.smear(types.SimpleNamespace(put=lambda c, *a, **k: got.append(c.px)), st); low = got[0] if got else {}
    else: low = band(A, t, level, CROWN[level], 7) if len(A) > 2 else {}
    back = f == 'down' and st.el < 55; return {'': body, 'under': {**mound, **low} if back else low, 'mound': {} if back else mound}
def played(level, f, load, el, shake, t, arc=(), notch=0, fist=0):
    steep_(f); c, me, st = built(level, f, load); T = st.T; st.el = el; st.z = lerp(-4, 3, (1 - el / 90) ** 2); T.t = t; T.bend = [shake, 0]; T.notch = notch; T.fist = fist; c.t = t; st.c = c; st.side = f; st.arc = list(arc); st.seed = 7; E = sorted((e for e in T.ends if e[0] > 20), key=lambda e: -e[0])[:12:4] if level == 3 and el == 90 else []; L = shot(st, level, t); q = T.place(*st.args()); return halved({**L, 'torn': st.torn, **crows([(q(*e[1])[0], q(*e[1])[1] - 1) for e in E], f)}, level, f)
def halved(L, level, f):                             # lying it is 90 px long at level 3, the store takes 80: what lies past CUT is a picture of its own, layers far and farunder
    if level < 3 or f != 'right': return L
    return {**L, **{n: {q: c for q, c in L[n].items() if q[0] <= CUT} for n in ('', 'under')}, **{'far' + n: {q: c for q, c in L[n].items() if q[0] > CUT} for n in ('', 'under')}}
CUT = 30
def wear(level, st, f, pose): return None, None
def finish(px, k, f, level, at): return played(level, f, *k.kit[1])
WEAR['stand'], FINISH['stand'] = wear, finish
def fall(level, f, load, notch, n):                  # tree.py fall: it hangs, then it comes; ends lying
    steep_(f); c, me, st = built(level, f, load); L = R.LEN[level]; arc = []; out = []
    for i in range(n):
        for j in range(6):
            e = 90 * (1 - ((i + (j + 1) / 6) / n) ** 2.6); st.el = e; st.z = lerp(-4, 3, (1 - e / 90) ** 2); q = st.T.place(*st.args())
            if i > n * .45: arc.append((i, tuple(q(L * (.35 + .65 * m / 8))[:2] for m in range(9))))
        out.append((load, st.el, 4 * math.sin(i * 1.6) * .6 ** i if i < 6 else 0, i, tuple(arc[-40:]), notch, 0))
    for i in range(5): out.append((0 if i else load, 0, (3, -2, 1, 0, 0)[i], n + i, tuple(arc[-14:]) if i < 4 else (), notch, 1 if i < 3 else 0))      # it strikes and springs; its load is gone
    return out
SWAY = {1: 18, 2: 48.3, 3: 57.1}
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    w = int(name[-1]) if name[-1].isdigit() else 0; rest = P()
    if w > level or name[:5] in ('stand', 'shake', 'lie') and f != 'right' and name != 'lie': return []      # upright it looks alike from all sides
    if name[:5] == 'stand': S_ = [(w, 90, 0, i / 12 * SWAY[level]) for i in range(12)]; n = {1: 3, 2: 8, 3: 10}[level]
    elif name[:5] == 'shake': S_ = [(w, 90, 4 * math.sin(i * 1.6) * .8 ** i, i) for i in range(10)]; n = 2
    elif name == 'lie': S_ = [(0, 0, 0, i / 12 * SWAY[level], (), 1) for i in range(12)]; n = {1: 3, 2: 8, 3: 10}[level]
    else: S_ = fall(level, f, w if name != 'rode' else level, max(1, w) if name != 'rode' else level, 15 - 2 * w if name != 'rode' else 12); n = 2
    fr = [Frame(rest, n, kit=('stand', q)) for q in S_]
    if name[:4] in ('fall', 'rode'): fr[-5].hit = name
    return fr
