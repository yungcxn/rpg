# shard3.py: every scene of shard.py on each of the three that wear a metal (metal.py, body_metal.py): <kind>_<scene>; python3 build.py shard3 [regex]
import moves, shard, metal
from scene import stage
def on(kind, name):
    def f(level): metal.wear(kind); return shard.SCENES[name](level)
    return f
SCENES = {f'{k}_{n}': on(k, n) for k in metal.OF for n in shard.SCENES}
LEVELS = {f'{k}_{n}': v for k in metal.OF for n, v in shard.LEVELS.items()}
