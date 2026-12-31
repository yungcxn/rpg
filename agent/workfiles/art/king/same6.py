# same6.py: what a mended king changed against the one it came from: python3 same6.py <old> <new>: px of the outline that moved, px in another letter, the pairs of letters
from kingkit import *
import collections
A, B = (load(k) for k in sys.argv[1:3]); n = out = 0; pairs = collections.Counter(); at_ = collections.Counter(); all_ = lambda q: {**q.ground, **q.behind, **q.body, **q.front, **q.glow}
for act in ('idle', 'walk'):
    for d in DIRS:
        for l in (1, 2, 3):
            for t in range(N):
                f, g = all_(look(A, act, d, l, t)), all_(look(B, act, d, l, t)); n += len(f); m = len(set(f) ^ set(g)); out += m; at_[act, d, l] += m; pairs.update(f[p] + g[p] for p in f if p in g and f[p] != g[p])
print(*sys.argv[1:3], n, 'px, outline moved', out, [q for q in at_.most_common(4) if q[1]], 'recoloured', sum(pairs.values()), pairs.most_common(12))
