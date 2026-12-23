# draw.py [<set><level> ..]: sets/<set>.txt -> strips. a file is a list of layers, drawn in order, and of strips:
#   layer <name> <x> <y> [head | sq <row> [<8 steps>] | still] [sway <y0> <y1> <8 steps>] ..
#     head: the block sinks with the breath; sq: rows above <row> sink, <row> is lost, the rest stands
#   strip <set><level>_<down|right> [:<8 steps, its own breath>] <layer> ..     light <digit> <8 letters>
# ink is laid round the whole figure last
import glob, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import glyph
W, H = 64, 48; HERE = os.path.dirname(os.path.abspath(__file__)); BREATH = [0, 0, 0, 0, 1, 1, 1, 1]
def num(w): return [int(v) for v in w]
def read(p):
    lay, strips, lights, cur = {}, {}, {}, None
    for l in open(p):
        w = l.split('#')[0].split()
        if not w: continue
        if w[0] == 'light': lights[w[1]] = w[2]
        elif w[0] == 'strip': strips[w[1]] = w[2:]
        elif w[0] == 'layer':
            assert w[1] not in lay, (p, w[1], 'twice')
            cur = lay[w[1]] = dict(x=int(w[2]), y=int(w[3]), sq=-1, dy=[0] * 8, sway=[], rows=[]); i = 4
            while i < len(w):
                if w[i] == 'head': cur['sq'] = 99; cur['dy'] = BREATH; i += 1
                elif w[i] == 'still': i += 1
                elif w[i] == 'sq':
                    cur['sq'] = int(w[i + 1]); i += 2
                    if i + 8 <= len(w) and w[i].isdigit(): cur['dy'] = num(w[i:i + 8]); i += 8
                    else: cur['dy'] = BREATH
                elif w[i] == 'sway': cur['sway'].append((int(w[i + 1]), int(w[i + 2]), num(w[i + 3:i + 11]))); i += 11
                else: sys.exit(l)
        else: assert len(w) == 1, l; cur['rows'].append(w[0])
    return lay, strips, lights
def draw(lay, names, lights):
    br = [int(c) for n in names if n[0] == ':' for c in n[1:]] or BREATH; names = [n for n in names if n[0] != ':']; cells = []
    for i in range(8):
        g = [['.'] * W for _ in range(H)]
        for n in names:
            q = lay[n]; d = (br if q['dy'] is BREATH else q['dy'])[i]
            for k, r in sorted(enumerate(q['rows']), key=lambda t: -t[0]):
                y = q['y'] + k; dx = sum(s[i] for a, b, s in q['sway'] if a <= y <= b)
                Y = y + d if y < q['sq'] else y
                if d and q['sq'] <= y < q['sq'] + d: continue
                for m, c in enumerate(r):
                    if c != '.' and Y < H: g[Y][q['x'] + m + dx] = lights[c][i] if c in lights else c
        out = [r[:] for r in g]
        for y in range(H):
            for x in range(1, W - 1):
                if g[y][x] in '.k': continue
                for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if 0 <= y + b < H and g[y + b][x + a] == '.': out[y + b][x + a] = 'k'
        for y in range(1, 46):  # a hole of one px is ink
            for x in range(1, W - 1):
                if out[y][x] == '.' and all(out[y + b][x + a] != '.' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): out[y][x] = 'k'
        cells.append([''.join(r) for r in out])
    return cells
if __name__ == '__main__':
    for p in sorted(glob.glob(f'{HERE}/sets/*.txt')):
        lay, strips, lights = read(p)
        for n, names in strips.items():
            k, f = n.split('_')
            if sys.argv[1:] and k not in sys.argv[1:] and k[0] not in sys.argv[1:]: continue
            glyph.save(draw(lay, names, lights), 'r5_vampire_fj', f'{k[0]}_{f}_{k[1]}')
