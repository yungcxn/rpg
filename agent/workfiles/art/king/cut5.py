# cut5.py: chosen pictures at 6x and 1x: python3 cut5.py <out> <set:act:dir:level:t> ..: 6 a row
from kingkit import *
out, *S = sys.argv[1:]; C = 66; R = -(-len(S) // 6); o = Image.new('RGB', (C * 6, C * R))
for i, s in enumerate(S):
    k, a, d, l, t = s.split(':'); l, t = int(l), int(t); o.paste(paint(look(load(k), a, d, l, t), t, a, d).crop((7, 5, 7 + C, 5 + C)), (i % 6 * C, i // 6 * C))
z = Image.new('RGB', (C * 30, C * 5 * R + C * R)); z.paste(big(o, 5), (0, 0)); z.paste(o, (0, C * 5 * R)); z.save(f'{OUT}/r5/{out}.png')
