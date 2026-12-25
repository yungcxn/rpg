# lace.py: every scene of shard.py played by the Wirewright in his own wire (body_lace.py, metal_lace.py); python3 build.py lace [regex]
import moves, shard, metal_lace, functools, os, math
from scene import stage
AWAY = {('a_heavy', 3): 14}                          # px the view stands further left, so that what reaches out behind him is seen whole
def seen(by, fn, level):
    S = stage.Scene; was = {n: getattr(S, n) for n in ('put', 'flat', 'over')}
    for n, g in was.items(): setattr(S, n, functools.partialmethod(lambda s, g, cell, x, y, *a, **k: g(s, cell, x + by, y, *a, **k), g))
    try: return fn(level)
    finally: [setattr(S, n, g) for n, g in was.items()]
RAW = [0]
def keepers(n, top): d = n - top; a = n - 14 - 2 * d; return lambda i: d <= 0 or not (a <= i < a + 2 * d and (i - a) % 2)      # too long: his way home at the end goes by quicker, the last frames stay
def fit(fr, top): RAW[0] = len(fr); ok = keepers(len(fr), top); return [f for i, f in enumerate(fr) if ok(i)]
def on(name):
    def f(level): metal_lace.wear(level); metal_lace.REST[0] = 26 if (name, level) == ('a_heavy', 2) else 0; return fit(seen(AWAY.get((name, level), 0), shard.SCENES[name], level), 229 if name == 'a_fight' else 210)
    def g(level):
        fr = f(level); M = list(metal_lace.METER)
        if os.environ.get('METER'): n = RAW[0]; cut = [M[i] for i in range(n) if keepers(n, 229 if name == 'a_fight' else 210)(i)]; print(name, level, len(fr), [(i, round(math.dist(cut[i][:2], cut[i - 1][:2]))) for i in range(1, len(cut)) if not cut[i][2] and not cut[i - 1][2] and math.dist(cut[i][:2], cut[i - 1][:2]) > 8])
        return fr
    return g
SCENES = {n: on(n) for n in shard.SCENES}
LEVELS = dict(shard.LEVELS)
