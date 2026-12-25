# morph_moves.py: the change into the wolf and back for game.py (body.py b, Out of his Back), taken px for px from the picked clip's own script. one side only, as every form's
# change: left is the mirror, up and down turn to the side he last looked. in, back: the man and the wolf in one picture, the drape in his teeth and the hide round the man with it.
# hide: the empty hide once the man is out of it, where the wolf lay, a sprite of its own. fold: the man's skin, thrown (levels 2, 3) or going to dust under him (level 1)
from game import *
import sys, body as him
Screen = stage.Scene
NAMES = ('in', 'back', 'hide', 'fold')
CELLS = 208, 104, 124                                # at level 3 the wind takes the hide 70 px off
X, Y = 88, 66                                        # where he stands on the clip's stage
MINE_ = ('Birth.draw', 'Wolf.draw', 'Man.draw', 'back.<locals>.ground', 'back.<locals>.sinks', 'back.<locals>.s.<locals>.bitten')
LOG = {}
@functools.lru_cache(maxsize=None)
def clip(level):                                     # -> {move: [px a frame]}
    F, H, D, at, log = [], [], [], {}, []; put = Screen.put; stand = him.Wolf.stand; now = lambda: len(F)
    def kept(sc, c, x, y, lift=0, flip=False, shadow=True, z=0, **k):
        who = sys._getframe(1).f_code.co_qualname; t = len(sc.frames)
        while len(F) <= t: F.append([]); H.append([]); D.append([])
        to = D if '.gone' in who and who.startswith('back') else None if not who.startswith(MINE_) else H if 'ground' in who and at.get('free') is not None and t >= at['free'] else F
        if to is not None: to[t].append((y + z, len(to[t]), {(a * (-1 if flip else 1) + round(x) - X, b + round(y) - round(lift) - Y): v for (a, b), v in c.px.items()}))
        return put(sc, c, x, y, lift=lift, flip=flip, shadow=shadow, z=z, **k)
    def stood(me, n): at.setdefault('stand', now()); yield from stand(me, n); at['lies'] = now()
    man = him.Man.stand
    def free(m, n):
        if 'lies' in at: at['up'] = now()
        yield from man(m, n)
    pose = him.pose
    def lifts(m, act, *a, **k):
        yield from pose(m, act, *a, **k)
        if act == 'lift': at['free'] = now()         # from here the hide goes its own way
    Screen.put, him.Wolf.stand, him.Man.stand, him.pose = kept, stood, free, lifts
    try: him.back(level)
    finally: Screen.put, him.Wolf.stand, him.Man.stand, him.pose = put, stand, man, pose
    flat = lambda L: (lambda o: [o.update(p) for _, _, p in sorted(L, key=lambda q: q[:2])] and o or o)({})
    A = [flat(q) for q in F]; trim = lambda L: L[next((i for i, q in enumerate(L) if q), 0):len(L) - next((i for i, q in enumerate(reversed(L)) if q), len(L))]
    LOG[level] = at; return {'in': A[8:at['stand'] + 1], 'back': A[at['lies']:at['up'] + 1], 'hide': trim([flat(q) for q in H]), 'fold': trim([flat(q) for q in D]) if level == 1 else [dict(him.FOLDS[2])]}
WEAR['morph'] = lambda *a: (None, None)
FINISH['morph'] = lambda px, k, f, level, at: {'': clip(level)[k.kit[1][0]][k.kit[1][1]]}
def moves(name, f, level): return [Frame(P(), 2, kit=('morph', (name, i))) for i in range(len(clip(level)[name]))] if f == 'right' else []
def prove():
    for l in (1, 2, 3): print(l, {n: len(v) for n, v in clip(l).items()}, LOG[l])
