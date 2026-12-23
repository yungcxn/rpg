# align.py <artist> [<set> ..]: measures every strip, every frame; prints only faults (and one line of numbers with -v).
# what it holds: whole ink outline, no hole, island or lone px; feet planted on row 46 (ink under them on 47) in every frame and level; the
# head moves as one block; head, trunk and feet stay on level 1's middle; size; no jump at the loop
import os, sys
import glyph
a, *r = sys.argv[1:]; v = '-v' in r; r = [q for q in r if q != '-v']
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))
names = sorted(n[:-4] for n in os.listdir(f'{glyph.D}/{a}/raw')); sets = list(''.join(r)) or sorted({n[0] for n in names})
def mid(xs): return (min(xs) + max(xs)) / 2 if xs else 0
OWN = {(m, q) for m, q in ((m, q) for m in ('vampire', 'vampire_ae') for q in ((35, 34), (35, 35)))}  # accepted: his throat
FLY = open(f'{glyph.D}/{a}/float.txt').read().split() if os.path.exists(f'{glyph.D}/{a}/float.txt') else []  # sets that hover: no feet to measure
BOX = os.path.exists(f'{glyph.D}/{a}/face.txt')
bad = 0
for s in sets:
    first = {}; tall = {}
    for f in ('down', 'right'):
        for l in '123':
            n = f'{s}_{f}_{l}'
            if n not in names: continue
            fr = [{(x, y): c for y, q in enumerate(g) for x, c in enumerate(q) if c != '.'} for g in glyph.load(a, n)]; out = []
            say = lambda *t: out.append(' '.join(str(q) for q in t))
            seen = {}
            for i, p in enumerate(fr):
                if '?' in p.values(): seen.setdefault('colour outside the 16', []).append(i)
                xs = [q[0] for q in p]; ys = [q[1] for q in p]
                if min(xs) < 1 or max(xs) > 62 or min(ys) < 1: seen.setdefault('cut at the cell edge', []).append(i)
                o = [q for q, c in p.items() if c != 'k' and q[1] < 47 and (a, q) not in OWN and any((q[0] + d, q[1] + e) not in p for d, e in N4)]
                if o: seen.setdefault('no ink outside ' + ' '.join(f'{x},{y}' for x, y in sorted(o)[:5]), []).append(i)
                h = [(x, y) for x in range(min(xs), max(xs)) for y in range(min(ys), 46) if (x, y) not in p and all((x + d, y + e) in p for d, e in N4)]
                if h: seen.setdefault('hole of 1 px ' + ' '.join(f'{x},{y}' for x, y in h[:4]), []).append(i)
                lone = [q for q, c in p.items() if c not in 'k' and all(p.get((q[0] + d, q[1] + e)) != c for d, e in N8)]
                if len(lone) > (22 if a.startswith('leopard') else 9): seen.setdefault('noise: over 9 px that touch no px of their colour', []).append(i)
                todo = set(p); isl = []
                while todo:
                    st = [todo.pop()]; k = 1
                    while st:
                        x, y = st.pop()
                        for d, e in N8:
                            if (x + d, y + e) in todo: todo.remove((x + d, y + e)); st.append((x + d, y + e)); k += 1
                    isl.append(k)
                if len(isl) > 1: seen.setdefault(f'parts that float free {sorted(isl)[:-1]}', []).append(i)
                if s in FLY and max(ys) > 44: seen.setdefault(f'hovers, but its lowest px is on row {max(ys)}: 44 at most', []).append(i)
                if s not in FLY and max(ys) not in (46, 47): seen.setdefault(f'lowest px on row {max(ys)}, not 46 or 47', []).append(i)
            for t, fs in seen.items(): say(t, f'[frames {",".join(map(str, fs))}]')
            p0 = fr[0]; top = min(y for _, y in p0); xs = [x for x, _ in p0]
            foot = lambda p: frozenset(x for x, y in p if y == 46)
            sole = [i for i, p in enumerate(fr) if len(foot(p) ^ foot(p0)) > 2]
            if sole and s not in FLY: say('feet slide or change on row 46', sole)
            hd = lambda p, t: {(x, y - t): c for (x, y), c in p.items() if y < t + 9}
            for i, p in enumerate(fr[1:], 1):
                t = min(y for _, y in p)
                if abs(t - top) > 2: say(f'the top jumps by {t - top} px in frame', i)
            steps = [sum(fr[i].get(q) != fr[(i + 1) % len(fr)].get(q) for q in set(fr[i]) | set(fr[(i + 1) % len(fr)])) for i in range(len(fr))]
            moved = [q for q in steps if q]
            if not moved: say('nothing moves')
            elif steps[-1] > 2.2 * max(sorted(moved)[len(moved) // 2], 1) and steps[-1] > 60: say(f'a jump at the loop: {steps[-1]} px, the others {steps[:-1]}')
            if max(steps) > 0.62 * len(p0) and s not in FLY: say(f'{max(steps)} of {len(p0)} px change in one step: the whole figure jumps')
            head = mid([x for x, y in p0 if y < top + 9]); feet = mid([x for x, y in p0 if y > (43 if s not in FLY else max(ys) - 4)])
            box = (max(xs) - min(xs) + 1, 47 - top); num = (head, feet, len(p0), box)
            tall[f, l] = box[1]
            if f not in first: first[f] = num
            b = first[f]
            if abs(head - b[0]) > 1 and not BOX: say(  # with a face box apart.py measures the face itself
                f'the head stands {head - b[0]:+.1f} px off level 1 (its top 9 rows)')
            if abs(feet - b[1]) > 1.5: say(f'the feet stand {feet - b[1]:+.1f} px off level 1')
            if len(p0) > 1.25 * b[2]: say(f'grew: {len(p0) / b[2]:.2f} times the px of level 1')
            if box[1] > b[3][1] + 3: say(f'taller by {box[1] - b[3][1]} px than level 1')
            if v: print(f'  {n}: head x {head} feet x {feet} px {len(p0)} box {box[0]}x{box[1]} steps {steps}')
            bad += len(out)
            for t in out: print(f'{n}: {t}')
    for l in '123':
        if ('down', l) in tall and ('right', l) in tall and abs(tall['down', l] - tall['right', l]) > 3:
            print(f'{s}{l}: down is {tall["down", l]} px tall, right {tall["right", l]}'); bad += 1
print(f'{a}: {bad} faults')
