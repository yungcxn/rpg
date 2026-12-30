# sheet3.py: sets for the eye, a row a set: python3 sheet3.py <out> <sets..>: standing 1 2 3, level 3 standing at t 7 13 19, right, up, walking down right up, level 2 walking right
from kingkit import *
S = [('idle', 'down', 1, 1), ('idle', 'down', 2, 1), ('idle', 'down', 3, 1), ('idle', 'down', 3, 7), ('idle', 'down', 3, 13), ('idle', 'down', 3, 19), ('idle', 'right', 3, 1), ('idle', 'up', 3, 1), ('walk', 'down', 3, 9), ('walk', 'right', 3, 9), ('walk', 'up', 3, 9), ('walk', 'right', 2, 9)]
out, *ks = sys.argv[1:]; w, h = 58, 58; o = Image.new('RGB', (w * len(S), h * len(ks)))
for y, k in enumerate(ks):
    m = load(k)
    for x, (act, d, l, t) in enumerate(S): o.paste(paint(look(m, act, d, l, t), t, act, d).crop((CX - 29, FEET - 42, CX + 29, FEET + 16)), (x * w, y * h))
big(o, 3).save(f'{OUT}/{out}.png'); print(f'{OUT}/{out}.png')
