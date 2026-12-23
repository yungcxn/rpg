# rep.py <set> < blocks: replaces (or adds before the strips) layers by name
import sys
p = f'sets/{sys.argv[1]}.txt'; s = open(p).read()
for b in ('\n' + sys.stdin.read()).split('\nlayer ')[1:]:
    b = 'layer ' + b.strip(); n = b.split()[1]; i = s.find('layer ' + n + ' ')
    if i < 0: k = s.index('strip '); s = s[:k] + b + '\n' + s[k:]; continue
    j = min(k for k in (s.find('\nlayer', i + 5), s.find('\nstrip', i + 5)) if k > 0); s = s[:i] + b + s[j:]
open(p, 'w').write(s)
