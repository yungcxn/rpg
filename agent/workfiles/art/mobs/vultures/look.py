# look.py [name...]: cells.txt on grass at 4x -> cells_look.png
from pen import *
M = cells(__file__); N = [n for n in M if not sys.argv[1:] or any(n.startswith(a) for a in sys.argv[1:])]
W, k, x, y, h, put = 300, 5, 2, 0, 0, []
for n in N:
    px = M[n].px; x0, x1 = min(a for a, _ in px), max(a for a, _ in px); y0, y1 = min(b for _, b in px), max(b for _, b in px)
    if x + x1 - x0 > W: x, y, h = 2, y + h + 4, 0
    put.append((n, x - x0, y - y0 + 2)); x += x1 - x0 + 6; h = max(h, y1 - y0 + 2)
s = Scene(W, y + h + 4); s.frame()
for n, X, Y in put: s.over(M[n], X, Y)
s._close(); s.frames[0].resize((W * k, (y + h + 4) * k), 0).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells_look.png'))
