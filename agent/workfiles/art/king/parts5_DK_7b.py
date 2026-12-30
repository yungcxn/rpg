# parts5_DK_7b.py: what DK_7b, DK_7c, DK_7d share: a film of chosen steps, and the compare with DK_7 (python3 parts5_DK_7b.py film <key> <level> <act> <dirs> <t,t,..> [scale] | same <t..>)
from set_DK_7 import *
G = GRASS.load(); FIELD_ = max(GRASS.getcolors(), key=lambda c: c[0])[1]
def speck(x, y): return G[(x + CX) % 64, (y + FEET) % 48] != FIELD_      # the grass's own light blades at a place of the world: light lies on grass that passes under him
SC = f'{OUT}/r5/DK_7b'
def film(key, level, act, ds, ts, k=5):
    m = load(key); o = Image.new('RGB', (66 * len(ts), 64 * len(ds)))
    for j, d in enumerate(ds):
        for i, t in enumerate(ts): o.paste(paint(look(m, act, d, level, t), t, act, d).crop((7, 6, 73, 70)), (i * 66, j * 64))
    big(o, k).save(f'{SC}/f.png'); print(f'{SC}/f.png', o.size)
def same(a='DK_7', b='DK_7b'):                        # px of the painted cell that differ, a level and act, all sides and steps
    A, B = load(a), load(b)
    for l in (1, 2, 3):
        for act in ('idle', 'walk'):
            n = {}; man = {}
            for d in DIRS:
                for t in range(N):
                    p, q = look(A, act, d, l, t), look(B, act, d, l, t); u, v = paint(p, t, act, d).tobytes(), paint(q, t, act, d).tobytes()
                    n[t] = n.get(t, 0) + sum(u[i:i + 3] != v[i:i + 3] for i in range(0, len(u), 3)); r, s = flat(p), flat(q)
                    man[t] = man.get(t, 0) + sum(r.get(z) != s.get(z) for z in set(r) | set(s))
            print(l, act, 'px different', sum(n.values()), 'on him', sum(man.values()), '| a step, four sides:', *n.values())
if __name__ == '__main__':
    a = sys.argv[1:]
    if a[0] == 'same': same()
    else: film(a[1], int(a[2]), a[3], a[4].split(','), [int(x) for x in a[5].split(',')], int(a[6]) if len(a) > 6 else 5)
