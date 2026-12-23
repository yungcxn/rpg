# lone.py <strip name> [frame]: px that touch no px of their colour
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import glyph
n = sys.argv[1]; i = int(sys.argv[2]) if len(sys.argv) > 2 else 0
g = glyph.load('armour_fj', n)[i]
print(n, *[f'{x},{y}{c}' for y, r in enumerate(g) for x, c in enumerate(r) if c not in '.k' and all(g[y + b][x + a] != c for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b and y + b < 48)])
