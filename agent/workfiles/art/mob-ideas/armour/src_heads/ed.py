# ed.py <set> < blocks: replaces or adds parts in src/<set>.txt. a block: "@ <facing> <level>" then part/flip/flame text; a part of the same name goes
import re, sys
f = f'src/{sys.argv[1]}.txt'; src = open(f).read().split('\n'); new = sys.stdin.read().split('\n')
def chunks(lines):
    out = []; key = None
    for l in lines:
        w = l.split()
        if not w: continue
        if w[0] in ('==', '@'): key = (w[1], w[2]); out.append([key, None, []])
        elif w[0] in ('part', 'flip', 'flame', 'beat', 'drop', 'dye'): out.append([key, w[1] if w[0] not in ('beat', 'dye', 'drop') else w[0] + ' ' + w[1], [l]])
        else: out[-1][2].append(l)
    return out
a, b = chunks(src), chunks(new)
for k, n, t in b:
    if n is None:
        if not any(q[0] == k for q in a): a.append([k, None, []])
        continue
    hit = [i for i, q in enumerate(a) if q[0] == k and q[1] == n]
    if hit: a[hit[0]][2] = t
    else: i = max(i for i, q in enumerate(a) if q[0] == k); a.insert(i + 1, [k, n, t])
open(f, 'w').write('\n'.join('\n'.join(([f'== {k[0]} {k[1]}'] if n is None else []) + t) for k, n, t in a) + '\n')
