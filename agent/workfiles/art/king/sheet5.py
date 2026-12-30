# sheet5.py: one king whole, out of the page's cell: python3 sheet5.py <set>: rows standing front 1 2 3, right 3, up 3, walking front right up 3; 12 of the 24 steps across -> scratch/king/r5/see_<set>.png
from kingkit import *
k = sys.argv[1]; m = load(k); C = 66; S = [('idle', 'down', 1), ('idle', 'down', 2), ('idle', 'down', 3), ('idle', 'right', 3), ('idle', 'up', 3), ('walk', 'down', 3), ('walk', 'right', 3), ('walk', 'up', 3)]; o = Image.new('RGB', (C * 12, C * len(S)))
for y, (a, d, l) in enumerate(S):
    for x, t in enumerate(range(1, 24, 2)): o.paste(paint(look(m, a, d, l, t), t, a, d).crop((7, 5, 7 + C, 5 + C)), (x * C, y * C))
big(o, 3).crop((0, 0, C * 36, C * 24)).save(f'{OUT}/r5/see_{k}.png'); print(k)
