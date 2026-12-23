# state.py: what his body shows, empty to full, for each of the four ideas, facing right and seen from behind -> s_<idea>_<face>.png, 8 idle frames;
# and his picked body from the left and from behind, three levels -> body_<face>.png
import hill
from fight import *
W, HH = 50, 54
def row(name, make, n=6, w=W):
    st = []
    for i in range(8):
        s = Scene(w * n, HH, seed=4); s.frame()
        for k in range(n):
            for c_, dx, dy, z in make(k, i): s.put(c_, k * w + w // 2 + dx, HH - 7 + dy, z=z, shadow=not isinstance(c_, Flat))
        s._close(); st.append(s.frames[0])
    o = Image.new('RGB', (w * n * 8, HH)); [o.paste(f, (i * w * n, 0)) for i, f in enumerate(st)]; o.save(f'{OUT}{name}.png'); return st[0]
class Flat(Cell): pass
looks = []
for f in ('right', 'up'):
    looks.append(row(f's_a_{f}', lambda k, i: [(body(f, 3, i, lit=range(k)), 0, 0, 0)]))
    looks.append(row(f's_d_{f}', lambda k, i: [(body(f, 3, i, has=range(k)), 0, 0, 0)]))
looks.append(row('s_b', lambda k, i: [(hill.hill(k, i // 4), 0, 0, 0)]))
looks.append(row('s_c', lambda k, i: [[(body('right', 3, i), 0, 0, 0)], [(shell(12), 0, 0, 0)], [(body('right', 3, i, bare=True), 0, 0, 0)]][k], 3, 100))
for f in ('left', 'up'): looks.append(row(f'body_{f}', lambda k, i: [(body(f, k + 1, i), 0, 0, 0)], 3, 100))
o = Image.new('RGB', (600, HH * 4)); [o.paste(q, (j % 2 * 300, j // 2 * HH)) for j, q in enumerate(looks)]; o.resize((1800, HH * 12), 0).save(OUT + 'state_look.png')
