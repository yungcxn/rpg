# foe.py: the dead man on his back, head from his own standing pose -> cells_body.txt
from pen import *
M = cells(__file__); p = Pen(60, 40); ox, oy = 26, 30
R = lambda y, x, t: p.row(ox + x, oy + y, t)
R(-6, -19, 'nnk'); R(-5, -19, 'nnkwwwwwww'); R(-4, -19, 'nkkwwwwwwwww'); R(-3, -18, 'kkwwwwkkwwww')
R(-3, -21, 'nnk'); R(-2, -21, 'nnkkwwwwwwwwww'); R(-1, -21, 'nkkwwwwwwwwww'); R(0, -20, 'kkkkwwwwkk')
R(-7, -7, 'sssssssss'); R(-6, -8, 'ssssssssssy'); R(-5, -8, 'sssssrrssWWy'); R(-4, -8, 'ssrrrrrsyWWy'); R(-3, -8, 'uusrrrrryyyy'); R(-2, -8, 'uusssrrkyyyk'); R(-1, -7, 'uuuuuukyyk')
R(0, -1, 'kooek'); R(1, -2, 'koook'); R(2, -3, 'keook'); R(3, -3, 'eeek')
h = M['man_up'].flip().px; h = {(x, y): c for (x, y), c in h.items() if y <= -16}
x0 = min(x for x, _ in h); h = {(-y - 13, x): c for (x, y), c in h.items()}; m = max(y for _, y in h)
for (x, y), c in h.items(): p.g[ox + x + 1, oy + y - m - 0] = c
c = p.cell(ox, oy + 3)
xs = [x for x, _ in c.px]; ys = [y for _, y in c.px]
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells_body.txt'), 'w') as f:
    f.write(f'cell man_dead at {-min(xs)} {-min(ys)} noink\n' + '\n'.join(''.join(c.px.get((x, y), '.') for x in range(min(xs), max(xs) + 1)) for y in range(min(ys), max(ys) + 1)) + '\n')
