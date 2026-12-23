# split.py <file> ..: "@ a1_down" blocks -> parts/a1_down.txt. a part line ending in "sym <map>": its rows are the left half up to column
# 31, the right half is laid out mirrored with the colours of <map> changed (yb,bn = y to b, b to n; "-" = none).
# "copy <file> <map>": the lines of another block, colours changed.
import sys, os
D = os.path.dirname(os.path.abspath(__file__))
def m(s): return {} if s == '-' else {q[0]: q[1] for q in s.split(',')}
for p in sys.argv[1:]:
    out = {}; cur = None; half = None
    for l in open(p).read().split('\n'):
        w = l.split('#')[0].split()
        if not w: continue
        if w[0] == '@': cur = out.setdefault(w[1], []); half = None; continue
        if w[0] == 'copy':
            t = m(w[2])
            for q in (out[w[1]] if w[1] in out else open(f'{D}/parts/{w[1]}.txt').read().split('\n')[:-1]):
                cur.append(q if len(q.split()) > 1 else ''.join(t.get(c, c) for c in q))
            half = None; continue
        if len(w) > 1:
            half = None
            if 'sym' in w: i = w.index('sym'); half = (32 - int(w[w.index('at') + 1]), m(w[i + 1])); w = w[:i] + w[i + 2:]
            elif w[0] == 'part': half = (0, {})
            cur.append(' '.join(w)); continue
        r = w[0]
        if half and half[0]:
            assert len(r) <= half[0], (p, r, half[0]); r = r.ljust(half[0], '.'); r += ''.join(half[1].get(c, c) for c in reversed(r))
        cur.append(r)
    for k, v in out.items():  # pad the rows of a part to one length
        o = []; blk = []
        def fl():
            n = max([len(q) for q in blk] or [0]); o.extend(q.ljust(n, '.') for q in blk); blk.clear()
        for q in v:
            if len(q.split()) > 1: fl(); o.append(q)
            else: blk.append(q)
        fl(); open(f'{D}/parts/{k}.txt', 'w').write('\n'.join(o) + '\n')
