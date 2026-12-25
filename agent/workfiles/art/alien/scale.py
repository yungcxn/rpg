# scale.py: every scene of shard.py played by the Shoal in his own scales (body_scale.py, metal_scale.py); python3 build.py scale [regex]
import moves, shard, metal_scale, functools
from scene import stage
AWAY = {('a_heavy', 3): 14}                          # px the view stands further left, so that what reaches out behind him is seen whole
def seen(by, fn, level):
    S = stage.Scene; was = {n: getattr(S, n) for n in ('put', 'flat', 'over')}
    for n, g in was.items(): setattr(S, n, functools.partialmethod(lambda s, g, cell, x, y, *a, **k: g(s, cell, x + by, y, *a, **k), g))
    try: return fn(level)
    finally: [setattr(S, n, g) for n, g in was.items()]
SAY = {'hold light on a pigeonhole: a jaw of boards': 'hold light on a pigeonhole: its open box', 'hold light on a grazer: a row of shears': 'hold light on a grazer: a row of blades', 'light: two snips, low': 'light: two cuts, low'}
def on(name):
    def f(level):
        def run():
            metal_scale.wear(level); say = shard.keys.say; shard.keys.say = lambda q, *a, **k: say(SAY.get(q, q), *a, **k)
            try: return shown()
            finally: shard.keys.say = say
        def shown(): return seen(AWAY.get((name, level), 0), shard.SCENES[name], level)
        metal_scale.LOOP[0] = 115; fr = run(); n = len(fr) if level > 1 else 0
        if n and name.startswith('a') and level > 1: metal_scale.LOOP[0] = n / max(1, round(n / 115)); fr = run()      # what swims round him ends its rounds where the clip begins
        return fr
    return f
SCENES = {n: on(n) for n in shard.SCENES}
LEVELS = dict(shard.LEVELS)
