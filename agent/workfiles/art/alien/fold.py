# fold.py: every scene of shard.py played by the Draper in his one sheet (body_fold.py, metal_fold.py); python3 build.py fold [regex]
import moves, shard, metal_fold, functools
from scene import stage
AWAY = {('a_heavy', 3): 14}                          # px the view stands further left, so that what reaches out behind him is seen whole
SAY = {'hold light on a grazer: a row of shears': 'hold light on a grazer: a row of blades', 'hold light on a pigeonhole: a jaw of boards': 'hold light on a pigeonhole: its open box', 'light: two snips, low': 'light: two cuts, low', 'the sail goes to his other hand': 'the sail folds shut, to his hip',
    'light: the hound out of one hand': 'light: the hound out of his hand', 'light again: the sail out of the other': 'light again: the sail unfolds', 'heavy: its shell shuts, he rolls and rebounds': 'heavy: he folds shut, rolls and rebounds', 'hold light: the metal learns the horn': 'hold light: the sheet learns the horn',
    'hold light on a demon: a blade for fire': 'hold light on a demon: its wing, for a blade', 'hold light on a collie: a hound of metal': 'hold light on a collie: a folded hound'}                                             # captions that must say another thing for him
def seen(by, fn, level):
    S = stage.Scene; was = {n: getattr(S, n) for n in ('put', 'flat', 'over')}
    turf = lambda cell: 0 < len(cell.px) < 40 and set(cell.px.values()) <= set('gl')      # torn grass flies behind whoever stands there: green before the metal reads as a hole
    put_ = was['put']; was['put'] = lambda s, cell, x, y, *a, **k: put_(s, cell, x, y, *a, **({**k, 'z': -26} if turf(cell) else k))
    for n, g in was.items(): setattr(S, n, functools.partialmethod(lambda s, g, cell, x, y, *a, **k: g(s, cell, x + by, y, *a, **k), g))
    try: return fn(level)
    finally: was['put'] = put_; [setattr(S, n, g) for n, g in was.items()]
def on(name):
    def f(level):
        was = metal_fold.wear(level); say = shard.keys.say; shard.keys.say = lambda q, *a, **k: say(SAY.get(q, q), *a, **k)
        try: return seen(AWAY.get((name, level), 0), shard.arms if name == 'arms' else shard.SCENES[name], level)[:229 if name == 'a_fight' else None]
        finally: shard.keys.say = say; metal_fold.off(was)
    return f
SCENES = {n: on(n) for n in shard.SCENES}
LEVELS = dict(shard.LEVELS)
