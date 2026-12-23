# build.py [sets]: the base z.py and each set's table -> parts/ -> strips; after parts.py's drawing it inks holes of 1 px and gives a
# lone px its neighbours' colour (fighter_ae's clean). prove: the base must draw fighter_ae's set b to the px
import sys, os, subprocess, glob, collections
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(D))
import glyph, parts
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))
FACE = {'down': (28, 32, 35, 34), 'right': (29, 32, 38, 34)}
def clean(g, box):
    g = [list(r) for r in g]; at = lambda x, y: g[y][x] if 0 <= x < 64 and 0 <= y < 48 else '.'
    for y in range(47):
        for x in range(64):
            if g[y][x] == '.' and all(at(x + a, y + b) != '.' for a, b in N4): g[y][x] = 'k'
    x0, y0, x1, y1 = box
    for y in range(48):
        for x in range(64):
            c = g[y][x]
            if c in '.k' or (x0 - 1 <= x <= x1 + 1 and y0 - 1 <= y <= y1 + 2): continue
            if any(at(x + a, y + b) == c for a, b in N8): continue
            n = collections.Counter(at(x + a, y + b) for a, b in N4 if at(x + a, y + b) not in '.k')
            if n: g[y][x] = n.most_common(1)[0][0]
    return [''.join(r) for r in g]
def run(s):
    subprocess.run([sys.executable, f'{s}.py'], cwd=D, check=True)
    for p in sorted(glob.glob(f'{D}/parts/{s}?_*.txt')):
        k, f = os.path.basename(p)[:-4].split('_'); yield f, k[1], [clean(c, FACE[f]) for c in parts.draw(p)]
for f, l, c in run('z'):
    if c != glyph.load('fighter_ae', f'b_{f}_{l}'): sys.exit(f'the base differs: {f} {l}')
print('base: the same px as fighter_ae b, 6 strips, 8 frames')
for s in sys.argv[1] if len(sys.argv) > 1 else '':
    for f, l, c in run(s): glyph.save(c, 'r5_fighter', f'{s}_{f}_{l}')
