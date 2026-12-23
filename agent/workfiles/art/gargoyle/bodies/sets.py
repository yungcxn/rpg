import sys; from ape import *
from math import hypot
def wave(H, M, L, D=None):      # light that runs out from the shoulder: zones 0 to 3, brighter at the root
    D = D or L
    return dict(zip(Z, (H + H + M * 5 + H, M + H + H + M * 3 + L + M, L + M + H + H + M + L * 3, D + L + M + M + M + L + D + D)))
def far(root, step): return lambda x, y: min(3, hypot(x - root[0], y - root[1]) / step)
def roots(p, fc, a=3.4, b=5): rezone(p['wingl'], far((25, 25), a)) if fc == 'down' else rezone(p['wing'], far((27, 25), b))
class Base(Set):
    tones = {l: {'*': 'Wyp'} for l in (1, 2, 3)}; skin = {1: 'npW', 2: 'npW', 3: 'nyW'}; headtone = 'Wyp'
    lights = dict(zip('5678', ('ouuuuuuo', 'oouuuuuu', 'uoouuuuu', 'uuoouuuu')))
class Flint(Set):
    eyes = 'W'; dim = dict(W='y', y='b', b='n')
    head = ['..WWWWWyyy..', '.WWWyyyybbb.', 'yyyyyyybbbbb', 'kkyyyybbbbkk', 'bkkkyybbkkkn', 'bb13yybb24bn', 'ybkkyybbkkbn', '.yybkkkkbbn.', 'yyybbbbbbbnn', 'ybkkkkkkkkbn', 'bkbbbbbbbbkn', '..bbbbbnnn..']
    side = ['..WWWWWWW...', '.byyyyyyWW..', 'bbbyyyyyyyy.', 'nbbbyyyyyyyy', 'nbbbyykkyyyy', 'nnbbbykkkkky', 'nnbbbbb13ky.', 'nnnbbbykkyy.', 'nnnbbbyyyyyy', '.nnnbbbyyyyy', '..nnbkkkkkkk', '..nnkbbbbbb.', '....nnnnnn..']
    tones = {1: {'*': 'bnk', 'arm': 'bnn', 'horn': 'Wyb'}, 2: {'*': 'bnk', 'arm': 'bnn', 'horn': 'Wyb', 'wing': 'Wyb', 'rwing': 'ybn'}, 3: {'*': 'bnk', 'horn': 'Wyb', 'arm': 'bnn', 'rarm': 'bnn', 'wing': 'Wyb', 'rwing': 'ybn'}}
    skin = {1: 'nbW', 2: 'nbW', 3: 'nnW'}
    def glass(s, w): w.g = {q: '6' if c == 'F' else c for q, c in w.g.items()}
    def ripple(s, p, o, step=2.0):    # a flake scar: rings round the blow, as flint breaks
        for q, c in list(p.g.items()):
            if c == 'k' or q[1] > 42: continue
            r = int(hypot(q[0] - o[0], (q[1] - o[1])) / step); p.g[q] = 'WWbyybnbbnnnnnnn'[min(r, 15)] if c != 'C' else 'n' if r < 6 else 'C'
    lights = {Z[i]: ''.join({0: 'W', 1: 'y', 7: 'y', 2: 'b'}.get((f - i) % 8, 'n') for f in range(8)) for i in range(8)}
    def shard(s, w, x, y, n):   # a splinter: base n px on the wing's edge at x, its tip n px out and level with its top
        for j in range(n):
            for i in range(n - j): w.g[x - i, y + j] = 'y' if j >= n - 2 else 'W'
    def dress(s, p, fc, l):
        if fc == 'down':
            w, g, a = p['wingl'], p['legl'], p['arml']
            if l == 1: edge(g, 'y', 13, 27, 20, 30); edge(w, 'W', 12, 17, 16, 21)
            if l < 3: a.on_('k', (30, 34), (31, 34), (31, 43), (30, 40))
            if l > 1: g.on_('y', (13, 27), (20, 27), (21, 30), (18, 32), (17, 36), (13, 36)).on_('W', (13, 27), (20, 27), (19, 29), (15, 31), (14, 34), (13, 34)).line('y', (12, 43), (17, 43))
            if l == 2: s.shard(w, 12, 23, 5)
            if l == 3:
                s.shard(w, 12, 20, 5); s.shard(w, 10, 27, 6); s.glass(w); rezone(w, lambda x, y: (x + y - 40) / 3 % 8)
                s.ripple(g, (13, 27), 1.6); w.line('k', (17, 18), (16, 24), (14, 30)); a.on_('W', (23, 33), (26, 35), (27, 41), (26, 41))
        else:
            w, h, a, m = p['wing'], p['haunch'], p['arm'], p['shin']
            if l == 1: edge(h, 'y', 17, 33, 29, 40); edge(w, 'W', 15, 17, 20, 22); edge(m, 'y', 36, 32, 42, 35); w.on_('b', (14, 26), (16, 20), (18, 20), (15, 38), (14, 38))
            if l > 1:
                h.on_('y', (17, 41), (20, 34), (25, 32), (30, 34), (24, 37), (21, 42)).on_('W', (17, 38), (20, 34), (25, 32), (28, 33), (22, 36), (19, 40)); m.on_('y', (35, 32), (43, 32), (43, 36), (39, 36)).on_('W', (36, 32), (41, 32), (42, 34), (38, 34))
            if l == 2: s.shard(w, 12, 26, 5)
            if l == 3:
                s.shard(w, 11, 21, 5); s.shard(w, 9, 29, 6); s.glass(w); rezone(w, lambda x, y: (x + y - 43) / 3.4 % 8)
                for q in list(w.g):
                    if w.g[q] in Z and q[0] < 15 and q[1] > 26: w.g[q] = 'n'
                s.ripple(h, (19, 33), 1.7); w.line('k', (18, 19), (16, 25), (12, 36)); s.ripple(m, (38, 31), 1.6)
                a.on_('W', (27, 34), (29, 35), (30, 41), (29, 41))
class Rose(Set):
    eyes = 'W'; headtone = 'seu'; dim = dict(s='e', e='u', u='w', i='p')
    tones = {1: {'*': 'seu', 'wing': 'euw'}, 2: {'*': 'seu', 'leg': 'euw', 'wing': 'euw'}, 3: {'*': 'seu', 'leg': 'unn', 'rleg': 'nnk', 'arm': 'euw', 'wing': 'seu'}}
    skin = {1: 'nwW', 2: 'nus', 3: 'nus'}
    lights = wave('e', 'i', 'p', 'n')
    def dress(s, p, fc, l):
        if fc == 'down':
            w, g, a = p['wingl'], p['legl'], p['arml']
            if l == 2: g.on_('s', (10, 34), (22, 30), (22, 32), (10, 36))
            if l == 3: g.on_('e', (10, 34), (22, 30), (22, 32), (10, 36)).on_('u', (10, 37), (22, 33), (22, 34), (10, 38)); roots(p, fc)
        else:
            w, h, a, m = p['wing'], p['haunch'], p['arm'], p['shin']
            if l == 2: h.on_('s', (15, 42), (32, 37), (32, 39), (15, 44))
            if l == 3: h.on_('e', (15, 42), (32, 37), (32, 39), (15, 44)); roots(p, fc)
LIT = ('uuuuuw', 'uuuuuw', 'uuuuuw', 'eeeeuw', 'kkkkkk')
HOT = ('uuuuuw', 'uuuuuw', 'uuuuuw', 'eeeeuw', 'XXXXXX')
def tiles(p, box, x0=0, y0=0, lit=LIT):
    """beaver tail roof tiles, 5 px wide, courses of 5 px half a tile aside, a pale round lip below; the shade stays flat"""
    a, b, c, d = box
    for (x, y), t in list(p.g.items()):
        if a <= x <= c and b <= y <= d and t in 'AB': j = y - y0; p.g[x, y] = lit[j % 5][(x - x0 + j // 5 % 2 * 3) % 6]
def eaves(p, y0):                # what stands under the roof stands in its shade
    for q, c in p.g.items():
        if q[1] >= y0 and c in 'ABCe': p.g[q] = 'u' if q[1] == 43 else 'w'
class Tile(Set):
    eyes = 'r'; dim = dict(e='u', u='w', w='w')
    headtone = 'euw'
    tones = {1: {'*': 'uww', 'leg': 'uuw', 'horn': 'euw'}, 2: {'*': 'uww', 'leg': 'uuw', 'wing': 'euw', 'horn': 'euw'}, 3: {'*': 'uuw', 'wing': 'euw', 'horn': 'euw'}}
    skin = {1: 'wke', 2: 'wue', 3: 'wue'}
    lights = {**wave('o', 'r', 'r', 'w'), 'X': 'rrrrwwrr'}
    def dress(s, p, fc, l):
        if fc == 'down':
            w, g, a = p['wingl'], p['legl'], p['arml']
            if l == 1: edge(g, 'e', 13, 27, 20, 32); edge(w, 'e', 12, 17, 16, 24)
            if l > 1: tiles(g, (12, 27, 23, 37), 13, 27, HOT if l > 2 else LIT); g.line('e', (12, 43), (17, 43)); g.rows(9, 32, '...ee', '.eeuu', 'euuuu', 'uuuuw', 'www..')
            if l > 2: tiles(a, (23, 28, 31, 43), 24, 28, HOT); roots(p, fc); w.rows(8, 19, '...eeeeu', '.eeeeuuu', 'eeuuuuuu', 'uuuuuuuw', '...XXXXX'); g.rows(8, 27, '...eee', '.eeuuu', 'euuuuu', 'uuuuuw', 'www...').rows(7, 33, '....eee', '..eeuuu', 'eeuuuuu', 'uuuuuww', 'www....'); eaves(g, 38)
        else:
            w, h, a, m = p['wing'], p['haunch'], p['arm'], p['shin']
            if l == 1: edge(h, 'e', 17, 33, 29, 40); edge(w, 'e', 14, 17, 20, 26); edge(a, 'e', 26, 26, 31, 30); edge(m, 'e', 36, 32, 42, 35)
            if l > 1: q = HOT if l > 2 else LIT; tiles(h, (15, 30, 32, 42), 17, 33, q); tiles(m, (32, 32, 44, 38), 33, 32, q); h.rows(13, 37, '...ee', '.eeuu', 'euuuu', 'uuuuw', 'www..')
            if l > 2: tiles(a, (26, 26, 35, 43), 26, 26, HOT); roots(p, fc); w.rows(7, 22, '....eeeeu', '..eeeeuuu', 'eeeuuuuuu', 'uuuuuuuuw', '...XXXXXX'); h.rows(14, 32, '...eee', '.eeuuu', 'euuuuu', 'uuuuuw', 'www...').rows(11, 38, '....eee', '..eeuuu', 'eeuuuuu', 'uuuuuww', 'www....'); eaves(h, 43); eaves(m, 38)
class Violet(Set):
    eyes = 'W'; headtone = 'ipn'; dim = dict(e='i', i='p', p='n')
    tones = {1: {'*': 'pnn', 'leg': 'ipn', 'horn': 'ipn'}, 2: {'*': 'pnn', 'leg': 'ipn', 'horn': 'eip', 'wing': 'ipn'}, 3: {'*': 'ipn', 'leg': 'pnn', 'rleg': 'nnn', 'horn': 'eip', 'wing': 'eip', 'rwing': 'ipn'}}
    skin = {1: 'nke', 2: 'npe', 3: 'npe'}
    lights = {**wave('s', 'o', 'r', 'w'), 'X': 'sooooooo', 'Y': 'orrrrroo'}
    def crack(s, p, y, xs):         # a split two or three px wide: red at its left lip, bright inside, ink at its right
        for j, x in enumerate(xs):
            for q, c in (((x, y + j), 'Y'), ((x + 1, y + j), 'X'), ((x + 2, y + j), 'k')):
                if q in p.g: p.g[q] = c
    def dress(s, p, fc, l):
        if fc == 'down':
            w, g, a = p['wingl'], p['legl'], p['arml']
            if l == 2:
                g.on_('e', (13, 27), (20, 27), (17, 33), (13, 35)).on_('i', (20, 27), (22, 30), (18, 37), (17, 33)).on_('i', (13, 35), (17, 33), (16, 39), (13, 39)); g
            if l == 3:
                edge(g, 'e', 13, 27, 20, 31); edge(g, 'i', 13, 32, 14, 42); g; roots(p, fc); s.crack(g, 28, (18, 18, 17, 16, 15, 15, 16, 17, 16, 15, 14, 14, 15, 15, 14))
        else:
            w, h, a, m = p['wing'], p['haunch'], p['arm'], p['shin']
            if l == 2:
                h.on_('e', (16, 42), (20, 34), (25, 32), (26, 36), (19, 44)).on_('i', (25, 32), (31, 34), (28, 40), (26, 36)).on_('i', (26, 36), (28, 40), (23, 44), (20, 43)); m.on_('e', (35, 31), (42, 31), (40, 36), (38, 35)).on_('i', (42, 32), (44, 38), (40, 40), (40, 36))
                h
            if l == 3:
                edge(h, 'e', 17, 33, 29, 40); edge(m, 'e', 36, 32, 42, 35); roots(p, fc); s.crack(h, 33, (26, 26, 25, 24, 23, 22, 22, 23, 24, 23, 22, 21, 21)); s.crack(m, 36, (38, 39, 39, 38, 37, 37, 38, 38))
def shaft(p, x, y0, y1, slope=0):
    """a bare bone in a dark hollow: knob, shaft 3 px wide, knob"""
    for y in range(y0, y1 + 1):
        o = x + round(slope * (y - y0)); knob = y - y0 < 2 or y1 - y < 1
        for i in range(-3, 5):
            q = (o + i, y)
            if q not in p.g: continue
            c = 'W' if i in (0,) or (knob and i in (-1, 0)) else 's' if i == 1 or (knob and i == 1) else 'u' if i == 2 and not knob else 's' if knob and i == 2 else None
            p.g[q] = c or 'w' if c or i in (-1, 3) else p.g[q]
class Bone(Set):
    eyes = 'o'; headtone = 'Wsu'; dim = dict(W='s', s='u', p='w')
    tones = {1: {'*': 'pwn', 'horn': 'Wsu', 'wing': 'Wsu'}, 2: {'*': 'pwn', 'horn': 'Wsu', 'wing': 'Wsu'}, 3: {'*': 'pwn', 'horn': 'Wsu', 'wing': 'Wsu'}}
    skin = {1: 'wuW', 2: 'wuW', 3: 'wsW'}
    lights = wave('o', 'o', 'u', 'w')
    def ends(s, *q):                # hands and feet of bone
        for p in q:
            for k, c in p.g.items():
                if k[1] >= 43 and c in 'ABC': p.g[k] = {'A': 'W', 'B': 's', 'C': 'u'}[c]
    def dress(s, p, fc, l):
        if fc == 'down':
            w, g, a = p['wingl'], p['legl'], p['arml']
            if l > 1: g.on_('s', (12, 26), (20, 26), (22, 31), (17, 35), (12, 36)).on_('W', (12, 26), (20, 26), (19, 29), (15, 31), (14, 34), (12, 34)).line('u', (13, 36), (17, 35), (21, 32)); s.ends(g, a)
            if l > 2:
                w.g = {}; w.poly('6', (14, 17), (24, 24), (24, 31), (12, 31), (9, 29)); w.poly('B', (12, 22), (13, 16), (16, 16), (15, 21), (8, 36), (6, 38), (6, 34)).on_('A', (13, 16), (16, 16), (12, 24), (6, 35), (6, 33)).line('B', (16, 17), (24, 24)).line('B', (15, 20), (13, 32)).line('B', (17, 19), (19, 34)).rows(10, 13, 'AA..', '.AAA', '..AA').down(1)
                roots(p, fc); shaft(a, 26, 33, 42); shaft(g, 14, 38, 42)
        else:
            w, h, a, m = p['wing'], p['haunch'], p['arm'], p['shin']
            if l > 1: h.on_('s', (16, 42), (19, 33), (26, 31), (31, 35), (24, 38), (20, 43)).on_('W', (16, 39), (19, 33), (26, 31), (28, 33), (22, 36), (18, 41)); m.on_('s', (35, 31), (43, 31), (44, 38), (38, 37)).on_('W', (36, 31), (42, 31), (42, 34), (38, 34)); s.ends(m, a)
            if l > 2:
                w.g = {}; w.poly('6', (15, 17), (26, 24), (25, 34), (18, 35), (13, 32), (9, 32), (11, 24)); w.poly('B', (12, 23), (14, 16), (17, 16), (15, 23), (8, 35), (5, 39), (5, 36)).on_('A', (14, 16), (17, 16), (12, 25), (6, 36), (5, 36)).line('B', (17, 17), (26, 24)).rows(11, 13, 'AA..', '.AAA', '..AA')
                for q in (((16, 20), (13, 34)), ((17, 20), (14, 34)), ((18, 20), (18, 38)), ((19, 20), (19, 38))): w.poly('W' if q[0][0] == 16 else 's' if q[0][0] < 19 else 'u', *q)
                w.down(1); roots(p, fc); shaft(a, 30, 32, 42); shaft(m, 38, 37, 42)
S = dict(z=Base, a=Flint, b=Rose, c=Tile, d=Violet, e=Bone)
if __name__ == '__main__':
    for k in sys.argv[1]: S[k]().make(k)
