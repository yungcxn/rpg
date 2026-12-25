# morph_moves.py: the change into the wolf and back for game.py (body.py b, Out of his Back), taken px for px from the picked clip's own script. one side only, as every form's
# change: left is the mirror, up and down turn to the side he last looked. in, back: he alone; the hide once the man is out of it, his skin and all that flies are morphfx.py's.
# layers, from the back: '' the wolf and the hide behind the man; man1 to man5 the man, or what is left of him, in the coat of the player's level; front: what lies before him
from game import *
import sys, body as him
Screen = stage.Scene
NAMES = ('in', 'back')
CELLS = 208, 104, 124                                # as morphfx.py's: the wind takes the hide 70 px off
X, Y = 88, 66                                        # where he stands on the clip's stage
COATS = (1, 2, 3, 4, 5)
MINE_ = ('Birth.draw', 'Wolf.draw', 'Man.draw', 'back.<locals>.ground', 'back.<locals>.sinks', 'back.<locals>.s.<locals>.bitten')
LOG = {}
def is_man(who, me, z): return who.startswith('Man') or 'bitten' in who or (who.startswith('Birth') and z in (0, -3) and me.m is not None)
@functools.lru_cache(maxsize=None)
def filmed_(level, coat, longer=0):                  # -> (what is drawn a frame: [(row, order, his part or None, flat, who, its object (dust: the frame it began), px)], where it turns: {stand, lies, free, up})
    him.COAT[0] = coat; F, at = [], {}; put, flat_, stand, man, pose = Screen.put, Screen.flat, him.Wolf.stand, him.Man.stand, him.pose; now = lambda: len(F)
    def keep(sc, c, x, y, lift, flip, z, flat):
        up = sys._getframe(2); who = up.f_code.co_qualname; v = up.f_locals; t = len(sc.frames)
        while len(F) <= t: F.append([])
        mine = who.startswith(MINE_); own = v.get('b') if who == 'Show.run' else t - v['t'] if '.dust' in who else v.get('p') if who.endswith('_smoke') else v.get('s')
        px = {(a * (-1 if flip else 1) + round(x) - X, b + round(y) - round(lift) - Y): w for (a, b), w in c.px.items()}
        part = None if not mine else 'shadow' if flat else 'hide' if 'ground' in who and 'free' in at and t >= at['free'] else 'man' if is_man(who, v.get('s'), z) else 'wolf'
        F[t].append((y + z, len(F[t]), part, flat, who, own, px))
    def kept(sc, c, x, y, lift=0, flip=False, shadow=True, z=0): keep(sc, c, x, y, lift, flip, z, False); return put(sc, c, x, y, lift=lift, flip=flip, shadow=shadow, z=z)
    def laid(sc, c, x, y): keep(sc, c, x, y, 0, False, 0, True); return flat_(sc, c, x, y)
    def stood(me, n): at.setdefault('stand', now()); yield from stand(me, n); at['lies'] = now()
    def free(m, n):
        if 'lies' in at: at['up'] = now()
        yield from man(m, n)
    def lifts(m, act, *a, **k):
        yield from pose(m, act, *a, **k)
        if act == 'lift': at['free'] = now()         # from here the hide goes its own way
    Screen.put, Screen.flat, him.Wolf.stand, him.Man.stand, him.pose = kept, laid, stood, free, lifts
    try: him.back(level, longer)
    finally: Screen.put, Screen.flat, him.Wolf.stand, him.Man.stand, him.pose = put, flat_, stand, man, pose; him.COAT[0] = 1
    LOG[level] = at; return F, at
def over(L): o = {}; [o.update(q[-1]) for q in sorted(L, key=lambda q: q[:2])]; return o
def layered(L, coat):                                # one frame -> {layer: px}
    L = sorted((q for q in L if q[2] in ('wolf', 'man')), key=lambda q: q[:2]); first = next((i for i, q in enumerate(L) if q[2] == 'man'), len(L)); last = max((i for i, q in enumerate(L) if q[2] == 'man'), default=len(L) - 1)
    assert all(q[2] == 'man' for q in L[first:last + 1]), 'the wolf between two parts of the man'
    return {'': over(L[:first]), f'man{coat}': over(L[first:last + 1]), 'front': over(L[last + 1:])}
@functools.lru_cache(maxsize=None)
def clip(level):                                     # -> {move: [{layer: px} a frame]}
    out = {}
    for coat in COATS:
        F, at = filmed_(level, coat)
        for n, (a, z) in {'in': (8, at['stand'] + 1), 'back': (at['lies'], at['up'] + 1)}.items():
            for i, L in enumerate(F[a:z]):
                q = layered(L, coat); d = out.setdefault(n, [{} for _ in range(z - a)])[i]
                assert coat == 1 or all(d.get(k, {}) == q[k] for k in ('', 'front')), f'another wolf: level {level} coat {coat} {n} {i}'
                d.update({k: v for k, v in q.items() if v or not k})
    return out
WEAR['morph'] = lambda *a: (None, None)
FINISH['morph'] = lambda px, k, f, level, at: dict(clip(level)[k.kit[1][0]][k.kit[1][1]])
def moves(name, f, level): return [Frame(P(), 2, kit=('morph', (name, i))) for i in range(len(clip(level)[name]))] if f == 'right' else []
def prove():                                         # the wolf and the man of level 1 are the picked clip's, px for px: against the pictures of before the coats (morph_moves_before.py)
    sys.path.insert(0, os.path.join(ROOT, 'agent/scratch/wolf/morph')); import morph_moves_before as was
    for l in (1, 2, 3):
        a, b = clip(l), was.clip(l); bad = 0
        for n in NAMES: bad += len(a[n]) != len(b[n]); bad += sum({**p.get('', {}), **p.get('man1', {}), **p.get('front', {})} != q for p, q in zip(a[n], b[n]))
        print(l, {n: len(v) for n, v in a.items()}, LOG[l], 'frames that differ from the picked clip:', bad)
