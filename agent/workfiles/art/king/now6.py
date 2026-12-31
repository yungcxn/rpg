# now6.py: kings one under the other at one moment: python3 now6.py <out> <t> <sets..>: standing front 1 2 3, right 3, up 3, walking front right up 3, right 2 -> scratch/king/r6/<out>.png
from kingkit import *
out, t, *ks = sys.argv[1:]; t = int(t); C = 66; S = [('idle', 'down', 1), ('idle', 'down', 2), ('idle', 'down', 3), ('idle', 'right', 3), ('idle', 'up', 3), ('walk', 'down', 3), ('walk', 'right', 3), ('walk', 'up', 3), ('walk', 'right', 2)]; o = Image.new('RGB', (C * 9, C * len(ks)))
for y, k in enumerate(ks):
    m = load(k)
    for x, (a, d, l) in enumerate(S): o.paste(paint(look(m, a, d, l, t), t, a, d).crop((7, 5, 7 + C, 5 + C)), (x * C, y * C))
os.makedirs(f'{OUT}/r6/{os.path.dirname(out)}', exist_ok=True); big(o, 3).save(f'{OUT}/r6/{out}.png'); print(f'{OUT}/r6/{out}.png')
