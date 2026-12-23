import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
P = cells(__file__); q = lambda n, x=0, y=0: (P['part_' + n], x, y); D = lambda x, y: (P['fx_drum'], x, y)
F = frames(__file__, 13, {
    **{f'walk{i}_{s}': stack(q(f'walk{i}_{s}'), q('head_' + s, 0, -14 + i), *([q('gun_low', *((1, -10 + i) if s == 'd' else (3, -8 + i)))] if s != 'u' else [])) for i in (1, 2) for s in 'dru'},
    'wind_r': stack(q('wind_r'), q('head_r', 1, -11), q('gun_up', 10, -9), D(5, -4)), 'hit_r': stack(q('hit_r'), q('head_r', -4, -10), q('gun_r', 3, -9)),
    'wind_d': stack(q('wind_d'), q('head_d', 0, -11), q('gun_up', 10, -8), D(0, -5)), 'hit_d': stack(q('hit_d'), q('head_d', 0, -10), q('gun_down', -1, -8)),
    'wind_u': stack(q('gun_up', 10, -10), q('wind_u'), q('head_u', 0, -10)), 'hit_u': stack(q('gun_up', 5, -18), q('hit_u'), q('head_u', -1, -9))})
if 'sheet' in sys.argv: sheet(__file__, F); sys.exit()
