# set_DK_7b.py: DK_7 px for px without the one who passed behind the window; at level 3 the window opens instead till he stands all in gold
import set_DK_7 as old
from set_DK_7 import *
NAME = old.NAME
LINE = 'The light of a window falls on him, and there is no window.'
LEVELS = (old.LEVELS[0], old.LEVELS[1], 'the light turns to gold; when he stands the window opens slowly, the bars grow together till he stands all in gold, crown and red cape in full colour, then they are bars again')
old_dress, old_bars, old_someone = old.dress, old.bars, old.someone
OPEN = ((0, 0), (5, 0), (13, 1), (17, 1), (22, 0))    # how far the window stands open, 0 the bars .. 1 one field of gold
def wide(X, Y, k, him, w=1):                           # the bars of old, each grown towards the other: on him they meet, on the grass a thin line stays between them and each runs out into its own point
    u = (X + 2 * Y) % PER; q = 0
    for a, z in ((0, 10), (18, 24)) if him else ((0, 10), (18, 25)):
        h0 = (z - a) / 2; h = (h0 + ((9 if him else 7.4) - h0) * k) * (1 if him else min(1, w * (1 + .5 * k))); d = abs(u + .5 - (a + z) / 2); d = min(d, PER - d)
        if d < h: q = max(q, 1 if him and d > h - 1 else 3 if not him and h > 3.6 and d < h - 2.6 + 1.2 * k else 2)
    return q
def dress(fr, level, t):
    if level < 3: return old_dress(fr, level, t)
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    k = keyed(t, *OPEN) if fr.act == 'idle' else 0
    def bars(level, X, Y, him=False, shut=(0, 0), w=1):
        if k <= 0: return old_bars(level, X, Y, him, shut, w)
        return wide(X, Y, k, him, w)
    old.bars, old.someone = bars, lambda t, walk: ()
    try: q = old_dress(fr, level, t)
    finally: old.bars, old.someone = old_bars, old_someone
    return q
