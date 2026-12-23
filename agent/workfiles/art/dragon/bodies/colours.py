# colours.py: Violet Elder (r5_dragon a) to the px, other colours. a letter map a set; WING the skin, SPAR the bones in it, UNDER the underside and far legs, p hide,
# s horns and claws, u their shade, n the mane, o eyes; what is not named stays
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import glyph
SETS = {'a': dict(), 'b': dict(p='r', n='k'),
        'c': dict(p='l', WING='n', UNDER='n', s='W', u='y', o='r'),
        'd': dict(p='n', WING='k', UNDER='k', SPAR='l', s='l', n='l', u='g', o='s'),
        'e': dict(p='b', WING='n', UNDER='n', s='W', n='y', u='y', o='s'),
        'f': dict(p='n', WING='r', UNDER='k', s='W', n='r', u='y', o='r'),
        'g': dict(p='W', WING='y', UNDER='y', s='w', n='b', u='k', o='r'),
        'h': dict(p='s', WING='u', UNDER='u', s='W', n='r', u='y', o='r'),
        'i': dict(p='o', WING='w', UNDER='w', s='W', n='k', u='y', o='s'),
        'j': dict(p='i', WING='p', UNDER='p', s='W', n='n', u='y', o='s')}
N8 = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
def wing(g, facing, level):
    seen, out = set(), set()
    for y in range(48):
        for x in range(64):
            if g[y][x] != 'w' or (x, y) in seen: continue
            st, c = [(x, y)], []; seen.add((x, y))
            while st:
                a, b = st.pop(); c.append((a, b))
                for d, e in N8:
                    q = (a + d, b + e)
                    if 0 <= q[0] < 64 and 0 <= q[1] < 48 and q not in seen and g[q[1]][q[0]] == 'w': seen.add(q); st.append(q)
            xs, ys = [q[0] for q in c], [q[1] for q in c]
            if facing == 'down': ok = min(abs(q - 31.5) for q in xs) > 8 + 2 * int(level) and max(ys) < 40 and max(xs) - min(xs) > 1
            else: ok = max(xs) < 27 and max(ys) < 42 and len(c) > 12
            if ok: out |= set(c)
    return out
if __name__ == '__main__':
    for f in ('down', 'right'):
        for l in '123':
            src = glyph.load('r5_dragon', f'a_{f}_{l}'); w = [wing(g, f, l) for g in src]; print(f, l, [len(q) for q in w])
            for s, m in SETS.items():
                near = [{(x + a, y + b) for x, y in q for a, b in N8} for q in w]
                pick = lambda i, x, y, c: m.get('WING' if (x, y) in w[i] else 'UNDER', c) if c == 'w' else m['SPAR'] if c == 'p' and 'SPAR' in m and (x, y) in near[i] else m.get(c, c)
                glyph.save([[''.join(pick(i, x, y, c) for x, c in enumerate(r)) for y, r in enumerate(g)] for i, g in enumerate(src)], 'r6_dragon', f'{s}_{f}_{l}')
