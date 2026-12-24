# measure.py [<look> ..] (default now): is a level up a reward? outline shared and px changed between levels 1-2, 2-3, 1-3 (as bodies-tools/levels.py; lower outline, higher changed: better)
# and a sheet: black outlines at 1x and 3x, in colour at 6x -> scratch/dragon/levels/<look>/measure.png
import importlib, os, subprocess, sys
if len(sys.argv) != 2: [subprocess.run([sys.executable, os.path.abspath(__file__), n]) for n in sys.argv[1:] or ['now']]; sys.exit()
os.environ['DRAKE_LOOK'] = name = sys.argv[1]
from see import *
import scene
def cmp(p, q):
    best = max(((a, b) for a in range(-2, 3) for b in range(-2, 3)), key=lambda d: len(set(p) & {(x + d[0], y + d[1]) for x, y in q})); q = {(x + best[0], y + best[1]): c for (x, y), c in q.items()}; u = set(p) | set(q); return len(set(p) & set(q)) / len(u), sum(p.get(k) != q.get(k) for k in u) / len(u)
W, H = 84, 72; o = Image.new('RGB', (W * 3 * 6, 2 * H * 6 + 2 * H * 3 + 2 * H), (136, 196, 78)); at = 2 * H * 6
for r, f in enumerate(('down', 'right')):
    fr = {l: cell(f, l, Pose(), 0)[0] for l in (1, 2, 3)}; print(f'{name:10} {f:5}', '  '.join('%d-%d outline %.2f changed %.2f' % (a, b, *cmp(fr[a], fr[b])) for a, b in ((1, 2), (2, 3), (1, 3))), ' px', *[len(v) for v in fr.values()])
    for l, px in fr.items():
        a, b = Image.new('RGBA', (W, H)), Image.new('RGBA', (W, H))
        for (x, y), c in px.items():
            if 0 <= x + W // 2 < W and 0 <= y + H - 6 < H: a.putpixel((x + W // 2, y + H - 6), (*stage.RGB[c], 255)); b.putpixel((x + W // 2, y + H - 6), (0, 0, 0, 255))
        for im, k, X, Y in ((a, 6, (l - 1) * W * 6, r * H * 6), (b, 3, (l - 1) * W * 3, at + r * H * 3), (b, 1, (l - 1) * W, at + 2 * H * 3 + r * H), (a, 1, (l + 3) * W, at + 2 * H * 3 + r * H)): im = im.resize((W * k, H * k), 0); o.paste(im, (X, Y), im)
d = f'{ROOT}/agent/scratch/dragon/levels/{name}'; os.makedirs(d, exist_ok=True); o.save(f'{d}/measure.png')
