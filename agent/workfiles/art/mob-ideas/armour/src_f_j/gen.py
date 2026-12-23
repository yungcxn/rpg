# gen.py [sets]: art/<set>.txt ("== <level>_<facing>" blocks in the parts format) -> parts/*.txt; m, M are lit and shaded mail;
# 'part <name>! ..' gets an ink line round itself, 'part <name>^ ..' one that is open at its top; short rows are filled up with clear px on the right
import re, sys
def mail(c, x, y):
    b = int((y * 2 - abs(x - 31.5)) // 2) % 3
    if c == 'm': return 'ppn'[b]
    return 'nnw'[b]
for s in sys.argv[1:] or 'fghij':
    t = open(f'art/{s}.txt').read()
    for blk in t.split('== ')[1:]:
        k, body = blk.split('\n', 1); out = []
        for chunk in re.split(r'(?m)^(?=part |beat |light |like |drop )', body):
            ls = chunk.rstrip('\n').split('\n'); m = re.match(r'part \S+ at (\d+) (\d+)', ls[0])
            if m:
                w = max(map(len, ls[1:])); x0, y0 = int(m[1]), int(m[2])
                ls[1:] = [l.ljust(w, '.') for l in ls[1:]]
                if s == '-': ls[1:] = [''.join(mail(c, x0 + i, y0 + r) if c in 'mM' else c for i, c in enumerate(l)) for r, l in enumerate(ls[1:])]
                mark = ls[0].split()[1][-1]
                if mark in '!^':
                    g = ['.' * (w + 2)] + ['.' + l + '.' for l in ls[1:] if l] + ['.' * (w + 2)]
                    sol = lambda x, y: 0 <= y < len(g) and 0 <= x < w + 2 and g[y][x] not in '.k'
                    ls[1:] = [''.join('k' if c == '.' and any(sol(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) else c for x, c in enumerate(l)) for y, l in enumerate(g)]
                    if mark == '^': ls[1] = '.' * (w + 2)
                    ls[0] = ls[0].replace(mark, '', 1).replace(f' at {x0} {y0}', f' at {x0 - 1} {y0 - 1}')
            out += [l for l in ls if l]
        open(f'parts/{s}{k}.txt', 'w').write('\n'.join(out) + '\n')
