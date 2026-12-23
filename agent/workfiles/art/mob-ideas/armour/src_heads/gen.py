# gen.py: src/<set>.txt -> parts/<set><level>_<facing>.txt. In a section "== <down|right|both> <level>" the part format of parts.py, and
#   a level takes the parts of the level before it, a part named again replaces it, drop <part> ..
#   flip <name> of <part> at x y <options> [dim ab cd]: the mirrored shape, still lit from the left; dim: letter a becomes b
#   flame <name> at x y <options> seq n x8, then its frames one after the other, a line with - between them
import glob, os, re, sys
D = os.path.dirname(os.path.abspath(__file__)); KEYS = '0123456789ABCDEFGHIJKLMNOPQRSTUV'
def mirror(r, dim):
    out = ''.join(q if q[0] in 'k.' else q[::-1] for q in re.findall(r'[k.]+|[^k.]+', r))[::-1]
    return ''.join(dim.get(c, c) for c in out)
#   dye <part ..> : ab cd     letter a of these parts becomes b (now and at the levels above); every set takes body.txt first
for f in sorted(glob.glob(D + '/src/?.txt')):
    s = os.path.basename(f)[0]; sec = {}; cur = None
    for l in open(D + '/src/body.txt').readlines() + open(f).readlines():
        l = l.split('#')[0].rstrip()
        if l.startswith('=='): w = l.split(); cur = sec.setdefault((w[1], w[2]), [])
        elif l: cur.append(l)
    for face in ('down', 'right'):
        parts, beats = {}, {}
        pad = lambda rows: [r if r == '-' else r.ljust(max(map(len, rows)), '.') for r in rows]
        for lv in '123':
            p = None
            for l in sec.get(('both', lv), []) + sec.get((face, lv), []):
                w = l.split()
                if w[0] == 'beat': beats[w[1]] = l
                elif w[0] == 'drop':
                    for q in w[1:]: del parts[q]
                elif w[0] == 'dye':
                    i = w.index(':'); t = str.maketrans({q[0]: q[1] for q in w[i + 1:]})
                    for q in w[1:i]: parts[q] = [parts[q][0], [r.translate(t) for r in parts[q][1]], *parts[q][2:]]
                    p = None
                elif w[0] == 'part': p = parts[w[1]] = [' '.join(w[2:]), []]
                elif w[0] == 'flip':
                    dim = {}
                    if 'dim' in w: i = w.index('dim'); dim = {q[0]: q[1] for q in w[i + 1:]}; w = w[:i]
                    parts[w[1]] = [' '.join(w[4:]), [mirror(r, dim) for r in pad(parts[w[3]][1])]]; p = None
                elif w[0] == 'flame':
                    i = w.index('seq'); p = parts[w[1]] = [' '.join(w[2:i]), [], [int(q) for q in w[i + 1:i + 9]]]
                else: p[1].append(w[0])
            if ('both', lv) not in sec and (face, lv) not in sec: continue
            keys = {}; out = []
            for k, q in parts.items():
                rows = pad(q[1])
                if len(q) > 2:
                    fr = [t.split() for t in '\n'.join(rows).split('\n-\n')]; rows = []
                    for y in range(len(fr[0])):
                        r = ''
                        for x in range(len(fr[0][0])):
                            c = ''.join(fr[i][y][x] for i in q[2])
                            r += c[0] if len(set(c)) == 1 else keys.setdefault(c, KEYS[len(keys)])
                        rows.append(r)
                out += [f'part {k} {q[0]}'] + rows
            head = list(beats.values()) + [f'light {v} {k}' for k, v in keys.items()]
            open(f'{D}/parts/{s}{lv}_{face}.txt', 'w').write('\n'.join(head + out) + '\n')
