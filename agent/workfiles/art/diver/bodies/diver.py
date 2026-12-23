# diver.py [facings]: the picked diver, three levels, four facings, 8 frames each.
# level 1 the copper man under the young coral; level 2 the bronze man under the first round's reef and its light; level 3 the iron
# man under the antlers, "Light on Him". facing down the men are the picked px (man<level>_down.txt), the others men.txt in roles.
import math, os, re, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [D, f'{D}/../../bodies-tools']
import glyph, drawparts as P
TAU = 2 * math.pi
METAL = {1: dict(zip('ABCDTUVPQGHMN', 'soowuwwbnoubn')), 2: dict(zip('ABCDTUVPQGHMN', 'ouwnuwnpnuwnn')), 3: dict(zip('ABCDTUVPQGHMN', 'ybnnbnnnnybbn'))}
METAL[1]['C'] = 'u'
WINDOW = {1: ('eeeooooe', 'ooouuuuo'), 2: ('eeeooooe', 'ooouuuuo'), 3: ('yyyWWyyb', 'nnnyynnn')}
text = open(f'{D}/men.txt').read(); FACE = dict(re.findall(r'^face (\w+)\n(.*?)(?=^face |\Z)', text, re.S | re.M))
BEATS = ''.join(l for l in open(f'{D}/man1_down.txt') if l.startswith('beat'))
def corals():
    o = {}
    for h, body in re.findall(r'^(part .*)\n((?:[^p#].*\n)+)', open(f'{D}/corals.txt').read(), re.M):
        w = h.split(); x, y = int(w[3]), int(w[4]); o[w[1]] = {(x + i, y + j): c for j, r in enumerate(body.split('\n')) for i, c in enumerate(r) if c != '.'}
    return o
CORAL = corals()
mirrored = lambda g: {(63 - x, y): c for (x, y), c in g.items()}
def grown(g):  # (tone 0 lit 2 dark, 0 root to 1 tip) a px
    g = {p: c for p, c in g.items() if c != 'k'}; low = max(y for _, y in g); d = {p: 0 for p in g if p[1] >= low - 1}; q = list(d)
    while q:
        x, y = q.pop(0)
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                n = (x + a, y + b)
                if n in g and n not in d: d[n] = d[x, y] + 1; q.append(n)
    m = max(d.values()); dark = dict(b=2, w=2)
    def tone(x, y):
        t = 1 if (x + 1, y) not in g and (x - 1, y) in g else 0
        return 2 if d.get((x, y), 0) / m < .2 and t else max(t, 1 if dark.get(g[x, y]) else 0)
    return {p: (tone(*p), d.get(p, 0) / m) for p in g}
pick = lambda ramp, v: ramp[max(0, min(len(ramp) - 1, math.floor(v)))]
wave = lambda f, ph=0: .5 + .5 * math.sin(TAU * (f / 8 - ph))
CYC = ('eip', 'ipn', 'bpn', 'ybn', 'yyb', 'Wyb', 'ybn', 'ipn'); LIT = ('Wei', 'eip', 'ybp', 'Wyb', 'Wyy', 'Wyb', 'Wyb', 'eip')
REEF = ('rrrrieeW', 'wwwwriie', 'wwwwwrrr')
PAINT = {2: lambda f, t, u: pick(REEF[t], u * 8 + 1.4 * wave(f, u * .6) - .7), 3: lambda f, t, u: LIT[round(f + u * 1.6) % 8][t]}
LAYERS = {(1, 'down'): (('young', 60),), (2, 'down'): (('reef', 60), ('reef2', 60)), (3, 'down'): (('antler', 60), ('antler2', 45)),
          (1, 'right'): (('young', 60),), (2, 'right'): (('reef', 60),), (3, 'right'): (('antler', 60),),
          (1, 'left'): (('young', 45),), (2, 'left'): (('reef', 45), ('reef2', 60, 14)), (3, 'left'): (('antler', 45), ('antler2', 60, 17)),
          (1, 'up'): (('young', 60),), (2, 'up'): (('reef', 60), ('reef2', 45)), (3, 'up'): (('antler', 60), ('antler2', 60))}
def lone(g):  # a px alone in its colour takes a neighbour's
    for (x, y), c in list(g.items()):
        m = [q for q in (g.get((x + a, y + b)) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b) if q]
        if c not in m and m: g[x, y] = max(sorted(set(m)), key=m.count)
    return g
def rows(name, g, z, only):
    x0, x1 = min(x for x, _ in g), max(x for x, _ in g); y0, y1 = min(y for _, y in g), max(y for _, y in g)
    return f'part {name} at {x0} {y0} z {z} move breath only {only}\n' + ''.join(''.join(g.get((x, y), '.') for x in range(x0, x1 + 1)) + '\n' for y in range(y0, y1 + 1))
def man(level, face):
    if face == 'down': return open(f'{D}/man{level}_down.txt').read()
    m = METAL[level]; body = '\n'.join(l if l.startswith('part') else ''.join(m.get(c, c) for c in l) for l in FACE[face].strip().split('\n'))
    return BEATS + f'light 1 {WINDOW[level][0]}\nlight 2 {WINDOW[level][1]}\nlight 3 {"iiirrrri" if level == 1 else "yyyWWyyb"}\n' + body + '\n'
def draw(name, t): q = f'{glyph.ROOT}/agent/scratch/bodies/diver_out/parts'; os.makedirs(q, exist_ok=True); p = f'{q}/{name}.txt'; open(p, 'w').write(t); return [[list(r) for r in c] for c in P.draw(p)]
def closed(c):
    for y in range(1, 46):
        for x in range(1, 63):
            if c[y][x] == '.' and all(c[y + b][x + a] != '.' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): c[y][x] = 'k'
WINDOWS = dict(down=(29, 34, 28, 32), right=(32, 36, 28, 32), left=(27, 31, 28, 32), up=(0, 0, 0, 0))
def window(face, x, y): a, b, c, d = WINDOWS[face]; return a <= x <= b and c <= y <= d
def lit(level, face, out, bare):  # the coral's light on helmet and collar: facing down as picked, else it reaches as far as it glows
    tones = {2: ('ou', ''), 3: ('yb', 'n')}[level]
    for f, c in enumerate(out):
        glow = CYC[f] if level == 3 else 'ir' if wave(f) > .3 else 'eu'; reach = 7 if level == 3 else 3 + 3 * wave(f)
        coral = [(x, y) for y in range(12, 39) for x in range(12, 52) if c[y][x] not in '.k' and c[y][x] != bare[f][y][x]]
        if face != 'down':  # ink where a coral stands before the metal
            for x, y in {(x + a, y + b) for x, y in coral for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}:
                if y < 39 and c[y][x] == bare[f][y][x] and c[y][x] != '.' and not window(face, x, y): c[y][x] = 'k'
        for y in range(39):
            for x in range(22, 44):
                q = c[y][x]
                if window(face, x, y) or q != bare[f][y][x] or q in '.k': continue
                far = min(math.hypot(x - a, y - b) for a, b in coral)
                if q in tones[0] and (far <= reach or level == 3 and face == 'down'): c[y][x] = glow[tones[0].index(q)]
                elif q in tones[1] and far <= reach / 3 and face != 'down': c[y][x] = glow[2]
def strip(level, face):
    t = man(level, face); bare = draw(f'man{level}_{face}', t)
    for n, z, *dx in LAYERS[level, face]:
        g = CORAL[n] if face in ('down', 'right') else mirrored(CORAL[n])
        if dx: g = {(x + dx[0], y): c for (x, y), c in g.items()}
        if level == 1: t += rows(n, g, z, '01234567')
        else:
            g = grown(g); far = level == 3 and face == 'left' and n == 'antler'
            for f in range(8): t += rows(f'{n}{f}_', lone({p: PAINT[level](f, min(2, v[0] + far), v[1]) for p, v in g.items()}), z, f)
    out = draw(f'level{level}_{face}', t)
    if level > 1:
        for c in out: closed(c)
        lit(level, face, out, bare)
    return [[''.join(r) for r in c] for c in out]
if __name__ == '__main__':
    for face in sys.argv[1:] or ('down', 'right', 'up', 'left'):
        for level in (1, 2, 3): glyph.save(strip(level, face), f'{glyph.ROOT}/agent/scratch/bodies/diver_out', f'diver-body-{face}-{level}')
