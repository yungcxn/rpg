# rep.py <set>: stdin "= <block> <part>" + rows: the part's rows in src/<set>.txt replaced ("= <block> <part> <new header rest>" too)
import re, sys
p = f'src/{sys.argv[1]}.txt'; t = open(p).read(); it = re.split(r'^= ', sys.stdin.read(), flags=re.M)[1:]
for s in it:
    h, rows = s.split('\n', 1); w = h.split(' ', 2); i = t.index('@ ' + w[0] + '\n'); e = t.find('\n@ ', i); e = len(t) if e < 0 else e + 1
    j = t.find('part ' + w[1] + ' ', i, e)
    assert j >= 0 or len(w) > 2, (h, 'a new part needs its at')
    if j < 0: j = e; k = e; end = e; head = ''
    else:
        k = t.index('\n', j) + 1; m = re.compile(r'(?:[^\s@]+\n)+').match(t, k); end = m.end(); head = t[j:k]
    if len(w) > 2: head = f'part {w[1]} {w[2]}\n'
    t = t[:j] + head + rows.strip('\n') + '\n' + t[end:]
open(p, 'w').write(t)
