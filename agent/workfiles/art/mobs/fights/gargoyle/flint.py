# flint.py: the picked gargoyle's parts (picked/gargoyle/parts) as px round his feet, put together with each part moved
import os
HERE = os.path.dirname(os.path.abspath(__file__)); P = os.path.join(HERE, '..', '..', 'picked', 'gargoyle', 'parts')
def read(level, facing):                        # {name: (z, {(x, y): letter})}; the lit skin's digits stay
    out, lights, cur = {}, {}, None
    for l in open(f'{P}/a{level}_{facing}.txt'):
        w = l.split()
        if not w or w[0] == 'beat': continue
        if w[0] == 'light': lights[w[1]] = w[2]
        elif w[0] == 'part': cur = [int(w[w.index('z') + 1]), {}]; ax, ay = int(w[3]), int(w[4]); row = 0; out[w[1]] = cur
        else:
            for x, c in enumerate(w[0]):
                if c != '.': cur[1][ax + x - 32, ay + row - 47] = c
            row += 1
    return {k: (z, px) for k, (z, px) in out.items()}, lights
def lay(parts, lights, moves={}, drop=(), i=0): # moves: name -> (dx, dy); i: the beat of the glass
    out = {}
    for k, (z, px) in sorted(parts.items(), key=lambda q: q[1][0]):
        if k in drop: continue
        dx, dy = moves.get(k, (0, 0))
        for (x, y), c in px.items(): out[x + dx, y + dy] = lights[c][i] if c in lights else c
    return out
