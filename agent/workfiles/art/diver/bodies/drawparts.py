# drawparts.py: a copy of ../parts.py; a part may say "only 0145": it is drawn in these frames alone
# parts.py <artist> [<set><level> ..]: strips out of drawn body parts that hang on each other, so nothing can slip.
# <artist>/parts/<set><level>_<down|right>.txt (a file that starts with "like <file>" takes that one's parts first;
# a part of the same name replaces it, "drop <part>" removes it):
#   part <name> at <x> <y> [on <parent>] [move <beat>] [z <n>] [cover <n>]
#   <rows of letters: glyph.py; a digit is a light>
#     at: the cell px (64x48, feet on row 46, their ink on 47) of the rows' upper left at rest. on: it takes its parent's moves too.
#     move: this part's own beat, on top of the parent's. z: drawn from low to high (order of the file if equal).
#     cover: that many px of its last row are repeated below it, hidden under what lies over it when it rises.
#   beat <name> <dx,dy> x8          e.g.  beat breath 0,0 0,0 0,0 0,0 0,1 0,1 0,1 0,1
#   light <digit> <8 letters>       e.g.  light 1 rrrrooor
#   open <x> <y>                    a px beside grass that needs no ink (rare)
# ink is laid round the whole figure last; a colour never stands on grass.
import glob, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import glyph
from glyph import W, H
def read(path):
    parts, beats, lights = {}, {'still': [(0, 0)] * 8}, {}; cur = None
    for n, l in enumerate(open(path), 1):
        l = l.split('#')[0].rstrip()
        if not l: continue
        w = l.split()
        if w[0] == 'like':
            p, b, t = read(os.path.join(os.path.dirname(path), w[1] + ('' if w[1].endswith('.txt') else '.txt')))
            parts.update(p); beats.update(b); lights.update(t)
        elif w[0] == 'drop':
            for q in w[1:]: del parts[q]
        elif w[0] == 'beat':
            beats[w[1]] = [tuple(int(v) for v in s.split(',')) for s in w[2:]]; assert len(beats[w[1]]) == 8, (path, n, 'a beat has 8 steps')
        elif w[0] == 'light': lights[w[1]] = w[2]; assert len(w[2]) == 8, (path, n)
        elif w[0] == 'part':
            o = dict(z=0, on=None, move='still', cover=0, only='01234567', rows=[]); i = 2
            while i < len(w):
                if w[i] == 'at': o['x'], o['y'] = int(w[i + 1]), int(w[i + 2]); i += 3
                else: o[w[i]] = int(w[i + 1]) if w[i] in ('z', 'cover') else w[i + 1]; i += 2
            cur = o; parts[w[1]] = o
        elif cur is not None and len(w) == 1: cur['rows'].append(w[0])
        else: sys.exit(f'{path}:{n}: not understood: {l}')
    for k, p in parts.items():
        assert len({len(r) for r in p['rows']}) == 1, (path, k, 'rows of unlike length', [len(r) for r in p['rows']])
        assert p['on'] is None or p['on'] in parts, (path, k, 'hangs on nothing')
    return parts, beats, lights
def shift(parts, beats, k, i):
    p = parts[k]; dx, dy = beats[p['move']][i]
    if p['on']: a, b = shift(parts, beats, p['on'], i); return dx + a, dy + b
    return dx, dy
def draw(path):
    parts, beats, lights = read(path); cells = []
    for i in range(8):
        g = [['.'] * W for _ in range(H)]
        for k, p in sorted(parts.items(), key=lambda q: q[1]['z']):
            if str(i) not in p['only']: continue
            dx, dy = shift(parts, beats, k, i); rows = p['rows'] + [p['rows'][-1]] * p['cover']
            for y, r in enumerate(rows):
                for x, c in enumerate(r):
                    if c == '.': continue
                    c = lights[c][i] if c in lights else c
                    X, Y = p['x'] + x + dx, p['y'] + y + dy
                    assert 0 <= X < W and 0 <= Y < H, (path, k, 'out of the cell')
                    g[Y][X] = c
        out = [r[:] for r in g]
        for y in range(H):
            for x in range(W):
                if g[y][x] in '.k': continue
                for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if 0 <= x + a < W and 0 <= y + b < H and g[y + b][x + a] == '.': out[y + b][x + a] = 'k'
        cells.append([''.join(r) for r in out])
    return cells
if __name__ == '__main__':
    a = sys.argv[1]; want = sys.argv[2:]
    for p in sorted(glob.glob(f'{glyph.D}/{a}/parts/*_*.txt')):
        k, f = os.path.basename(p)[:-4].split('_')
        if want and k not in want: continue
        if f in ('down', 'right') and len(k) == 2: glyph.save(draw(p), a, f'{k[0]}_{f}_{k[1]}'); print('ok', k, f)
