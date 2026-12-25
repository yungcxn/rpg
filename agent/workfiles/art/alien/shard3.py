# shard3.py: every scene of shard.py on each of the three that wear a metal (metal.py, body_metal.py): <kind>_<scene>; python3 build.py shard3 [regex]
import moves, shard, metal, functools
from scene import stage
AWAY = {('a_heavy', 3): 14}                          # px the view stands further left, so that what reaches out behind him is seen whole
def seen(by, fn, level):
    S = stage.Scene; was = {n: getattr(S, n) for n in ('put', 'flat', 'over')}
    for n, g in was.items(): setattr(S, n, functools.partialmethod(lambda s, g, cell, x, y, *a, **k: g(s, cell, x + by, y, *a, **k), g))
    try: return fn(level)
    finally: [setattr(S, n, g) for n, g in was.items()]
def on(kind, name):
    def f(level): metal.wear(kind); return seen(AWAY.get((name, level), 0), shard.SCENES[name], level)[:229 if name == 'a_fight' else None]
    return f
SCENES = {f'{k}_{n}': on(k, n) for k in metal.OF for n in shard.SCENES}
LEVELS = {f'{k}_{n}': v for k in metal.OF for n, v in shard.LEVELS.items()}
