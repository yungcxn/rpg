# ape.py: the Hunker's form (gargoyle_ae set a) without colour. tokens: A light B mid C dark, D skin, F finger over skin, K claw,
# 5 6 7 8 the lit skin from top to root; a set gives tones a part and level, its head rows, and extra planes and shapes
from carve import *
HEAD = ['..AAAAAAAA..', '.AAAAAAAABB.', 'AAAAAAAAABBB', 'kkAAAAABBBkk', 'BkkkAABBkkkC', 'BB13AABB24BC', 'ABkkAABBkkBC', '.AABkkkkBBC.', 'AAAABBBBBBCC',
        'ABkkkkkkkkBC', 'BkBBBBBBBBkC', '..BBBBBCCC..']
SIDE = ['..AAAAAAA...', '.AAAAAAAAA..', 'AAAAAAAAAAA.', 'BAAAAAAAAAAA', 'BBBAAkkAAAAA', 'CBBBAAkkkkkA', 'CBBBBBB13kA.', 'CCBBBBAkkAA.', 'CCBBBBAAAAAA',
        '.CCBBBAAAAAA', '..CCBkkkkkkk', '..CCkBBBBBB.', '....CCCCCC..']
def geo_down(f, l):
    w = f.part('wingl', z=0)
    if l == 1: w.poly('D', (15, 19), (25, 24), (23, 34), (17, 32), (13, 33), (13, 25)).poly('B', (12, 26), (14, 17), (16, 17), (16, 25), (14, 33), (12, 33)).on_('A', (14, 17), (16, 17), (15, 23), (13, 26)).line('B', (16, 19), (22, 24))
    if l == 2: w.poly('D', (16, 18), (26, 24), (24, 36), (18, 34), (12, 36), (13, 25)).poly('B', (13, 23), (15, 17), (17, 17), (16, 24), (14, 36), (12, 36)).on_('A', (15, 17), (17, 17), (16, 21), (13, 24)).line('B', (17, 18), (22, 24)).line('F', (17, 19), (19, 34)).rows(12, 14, 'AA..', '.AAA', '..AA')
    if l == 3:
        w.poly('6', (14, 17), (26, 24), (24, 36), (18, 34), (14, 38), (12, 32), (8, 34), (11, 25)).on_('5', (14, 17), (22, 21), (22, 24), (12, 24)).on_('7', (8, 29), (24, 29), (24, 32), (8, 32)).on_('8', (8, 33), (24, 33), (24, 38), (8, 38))
        w.poly('B', (11, 23), (13, 16), (16, 16), (15, 22), (9, 34), (8, 34)).on_('A', (13, 16), (16, 16), (14, 21), (11, 24)).line('B', (16, 17), (22, 24)).line('F', (15, 20), (13, 37)).line('F', (17, 19), (19, 34)).rows(10, 13, 'AA..', '.AAA', '..AA')
    if l > 1: w.down(1)
    f.part('back', z=1).poly('B', (21, 26), (25, 24), (38, 24), (42, 26), (42, 38), (21, 38)).on_('A', (21, 26), (25, 21), (32, 21), (25, 26)).on_('C', (38, 22), (42, 26), (42, 38), (37, 38)).on_('C', (22, 34), (41, 34), (41, 38), (22, 38))
    g = f.part('legl', z=3).poly('B', (13, 29), (16, 27), (20, 27), (22, 30), (22, 34), (19, 38), (18, 42), (20, 44), (20, 46), (11, 46), (12, 43), (14, 41), (13, 35)).on_('A', (13, 29), (16, 27), (20, 27), (20, 29), (16, 31), (15, 35), (13, 35)).on_('C', (22, 31), (22, 34), (19, 38), (18, 42), (17, 42), (17, 37), (20, 34)).line('A', (12, 43), (17, 43))
    g.rows(11, 45, 'BBkBBkBBBB', 'BBkBBkBBBB') if l == 1 else g.rows(10, 45, 'KKkKKkKKkB', 'KKkKKkKKkB')
    a = f.part('arml', z=2).poly('B', (23, 28), (28, 30), (31, 34), (31, 46), (25, 46), (26, 41), (23, 34)).on_('A', (23, 28), (26, 29), (27, 36), (27, 40), (25, 38), (23, 34)).on_('C', (28, 33), (31, 34), (31, 43), (30, 43), (29, 36)).line('A', (26, 43), (30, 43))
    a.rows(24, 45, 'BBkBBkBB', 'BBkBBkBB') if l == 1 else a.rows(24, 44, 'BBBBBBBB', 'KKkKKkKK', 'KKkKKkKK')
    f.part('hornl', z=6).rows(22, 19, 'AA...', 'AAAA.', '.BAAA', '..BBB')
def geo_right(f, l):
    w = f.part('wing', z=2)
    if l == 1: w.poly('D', (18, 18), (22, 20), (27, 27), (23, 36), (15, 38), (15, 27)).poly('B', (14, 27), (17, 17), (20, 17), (17, 27), (16, 38), (14, 38)).on_('A', (17, 17), (20, 17), (17, 25), (15, 25))
    if l == 2: w.poly('D', (17, 18), (27, 25), (24, 37), (19, 36), (12, 40), (13, 27)).poly('B', (12, 26), (15, 17), (18, 17), (16, 26), (13, 40), (11, 40)).on_('A', (15, 17), (18, 17), (16, 22), (13, 25)).line('B', (18, 18), (24, 23)).line('F', (18, 20), (19, 35)).rows(12, 14, 'AA..', '.AAA', '..AA')
    if l == 3:
        w.poly('6', (15, 17), (27, 24), (24, 37), (19, 36), (14, 41), (12, 35), (8, 37), (11, 26)).on_('5', (14, 16), (24, 21), (24, 24), (11, 24)).on_('7', (8, 30), (26, 30), (26, 33), (8, 33)).on_('8', (8, 34), (24, 34), (24, 42), (8, 42))
        w.poly('B', (10, 26), (14, 16), (17, 16), (15, 24), (9, 37), (8, 37)).on_('A', (14, 16), (17, 16), (14, 22), (11, 26)).line('B', (17, 17), (25, 23)).line('F', (16, 20), (14, 40)).line('F', (18, 20), (20, 35)).rows(11, 13, 'AA..', '.AAA', '..AA')
    if l > 1: w.down(1)
    f.part('fleg', z=0).poly('D', (36, 36), (41, 36), (41, 44), (45, 45), (45, 46), (36, 46))
    f.part('body', z=1).poly('B', (20, 34), (23, 27), (28, 23), (37, 24), (38, 32), (36, 42), (20, 44)).on_('A', (20, 34), (23, 27), (28, 23), (32, 23), (25, 30)).on_('C', (31, 32), (38, 32), (36, 42), (28, 44))
    s = f.part('shin', z=3).poly('B', (32, 34), (37, 32), (42, 34), (43, 37), (40, 41), (40, 43), (44, 45), (44, 46), (35, 46), (36, 41), (33, 40)).on_('A', (35, 33), (38, 32), (42, 34), (43, 36), (38, 35)).on_('C', (32, 35), (36, 37), (39, 41), (38, 43), (36, 45), (33, 41))
    s.rows(36, 45, 'BBBkBBkBB', 'BBBkBBkBB') if l == 1 else s.rows(36, 45, 'BKKkKKkKKk', 'BKKkKKkKKk')
    f.part('haunch', z=4).poly('B', (17, 40), (20, 35), (25, 33), (30, 35), (31, 41), (28, 46), (18, 46), (16, 43)).on_('A', (17, 40), (20, 35), (25, 33), (29, 34), (22, 37), (18, 42)).on_('C', (31, 38), (31, 41), (28, 46), (19, 46), (26, 42))
    a = f.part('arm', z=5).poly('B', (26, 27), (31, 26), (34, 29), (33, 35), (33, 43), (35, 45), (35, 46), (28, 46), (29, 38), (27, 33)).on_('A', (26, 27), (31, 26), (32, 28), (29, 31), (30, 40), (29, 40), (27, 33)).on_('C', (34, 29), (33, 35), (33, 43), (32, 43), (32, 33)).line('A', (29, 43), (33, 43))
    a.rows(28, 45, 'BBkBBkBB', 'BBkBBkBB') if l == 1 else a.rows(28, 45, 'KKkKKkKK', 'KKkKKkKK')
    f.part('horn', z=8).rows(29, 18, 'AA...', 'AAAA.', '.BAAA', '..BBB')
Z = '56789PQR'
def rezone(w, fn):              # the lit skin: a new zone (0 to 7) for each of its px
    w.g = {q: Z[max(0, min(7, int(fn(*q))))] if c in Z else c for q, c in w.g.items()}
def edge(p, c, *box):           # the part's own upper left rim, one px, inside a box
    x0, y0, x1, y1 = box; r = [q for q in p.g if (q[0] - 1, q[1]) not in p.g or (q[0], q[1] - 1) not in p.g]
    for q in r:
        if x0 <= q[0] <= x1 and y0 <= q[1] <= y1: p.g[q] = c
class Set:
    """tones[level]: part -> 'ABC' letters, 'r' + part the mirrored one (else B B C); '*' the rest. skin[level] D F K; lights; dim: a drawn
    letter on the left -> on the right; head side: letter rows; dress(parts, facing, level): planes and shapes, drawn before the mirror"""
    lights = {}; dim = {}; eyes = 'o'; head = HEAD; side = SIDE; headtone = None
    def dress(s, p, f, l): pass
    def right_half(s, p, l): pass
    def make(s, key):
        for l in (1, 2, 3):
            t = s.tones[l]; get = lambda n: t.get(n, t['*'])
            for fc in ('down', 'right'):
                f = Fig({}); e = s.eyes; f.lights = {'1': e * 3 + 'k' * 5, '3': 'kkkk' + e * 4, '2': e * 3 + 'k' * 5, '4': 'kkkk' + e * 4, **(s.lights if l == 3 else {})}
                (geo_down if fc == 'down' else geo_right)(f, l); p = {q.name: q for q in f.parts}; s.f = f; s.dress(p, fc, l)
                skin = dict(zip('DFK', s.skin[l]))
                def tone(q, m):
                    m = {**skin, **dict(zip('ABC', m))}; q.g = {k: m.get(c, c) for k, c in q.g.items()}
                if fc == 'down':
                    for n in ('wing', 'leg', 'arm', 'horn'):
                        q = p[n + 'l']; r = q.mir(n + 'r', shade=False); r.g = {k: s.dim.get(c, c) for k, c in r.g.items()}; p[r.name] = r
                    for q in [q for q in f.parts if q.name[:3] == 'cry']: r = q.mir('r' + q.name, shade=False); r.g = {k: s.dim.get(c, c) for k, c in r.g.items()}
                    s.right_half(p, l)
                    for n in ('wing', 'leg', 'arm', 'horn'):
                        m = get(n); tone(p[n + 'l'], m); tone(p[n + 'r'], t.get('r' + n, m[1] + m[2] + m[2] if n == 'horn' else m[1] + m[1] + m[2]))
                    tone(p['back'], get('back'))
                else:
                    for q in f.parts:
                        n = {'haunch': 'leg', 'shin': 'shin' if 'shin' in t else 'leg', 'fleg': 'fleg', 'body': 'back'}.get(q.name, q.name)
                        if n == 'fleg': q.g = {k: t.get('fleg', s.skin[1][0]) if c == 'D' else c for k, c in q.g.items()}
                        else: tone(q, get(n))
                h = f.part('head', z=5 if fc == 'down' else 7); h.rows(*((26, 22) if fc == 'down' else (33, 21)), *(s.head if fc == 'down' else s.side))
                if s.headtone: h.g = {k: dict(zip('ABC', s.headtone)).get(c, c) for k, c in h.g.items()}
                f.save(f'{key}{l}_{fc}')
