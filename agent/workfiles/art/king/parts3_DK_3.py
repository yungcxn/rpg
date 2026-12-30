# parts3_DK_3.py: what DK_3, DK_4, DK_5 share: cloth between keyed edges out of patch, hems in tongues with a lit edge, drops
from parts3_DK_26 import *
from parts3_DK_1 import tongues, fingers, ringed, clock, biggest, late as before
from parts2_o import cloth, folds, hang
def tide(t, *keys): return round(keyed(t, keys))      # whole px, eased between (step, value)
def lag(fr, t, n): return at(fr.act, fr.dir, (t - n) % N).bob if fr.act == 'walk' else 0
def fall(t, t0, x, y, to, shapes, land, life=3, pull=.55):     # a drop: hangs at x, y, falls to row `to`, lies there `life` steps
    a = (t - t0) % N; hold = len(shapes) - 1
    if a < hold: return rows(x, y, shapes[a])
    yy = y + 1 + pull * (a - hold) ** 2
    if yy < to: return rows(x, round(yy), shapes[-1])
    n = a - hold - math.ceil(math.sqrt(max(0, to - y - 1) / pull)); return rows(x - 1, to, land[min(len(land) - 1, n)]) if n < life else {}
