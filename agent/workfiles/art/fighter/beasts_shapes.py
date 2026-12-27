# beasts_shapes.py: the shapes sheet of the ink beasts; prints the box of every cell
from beasts_man import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/beasts'; INV = {c: q[:3] for q, c in stage.BACK.items()}; BOX = []
def cell(name, w, h, *what, at=None):
    sc = Stage(208, 112).sc; sc.frame(); im = Image.new('RGB', (w, h), INV['l']); im.paste(sc.ground.crop((4, 0, 204, 112)).convert('RGB'), (0, 0)); X, Y = at or (w // 2, h - 8)
    for px, x, y in what:
        for (a, b), c in px.items():
            if 0 <= X + a + round(x) < w and 0 <= Y + b + round(y) < h: im.putpixel((X + a + round(x), Y + b + round(y)), INV[c])
    im.name = name; return im
def sheet(rows, out, k=5):
    ws = [sum(i.width + 1 for i in r) for r in rows]; hs = [max(i.height for i in r) for r in rows]; o = Image.new('RGB', (max(ws) * k, sum(h * (k + 1) + 12 for h in hs)), (40, 40, 48)); y = 0; BOX.clear()
    for r, h in zip(rows, hs):
        for s in (1, k):
            x = 0
            for i in r: o.paste(i.resize((i.width * s, i.height * s), 0), (x, y)); BOX.append((i.name + ('@5x' if s > 1 else ''), x, y, x + i.width * s - 1, y + i.height * s - 1)); x += (i.width + 1) * s
            y += h * s + (3 if s == 1 else 9)
    o.save(f'{OUT}/{out}.png'); return o
def shade(r=10): return {(a, b): 'g' for a in range(-24, 25) for b in range(-2, 4) if (a / r) ** 2 + ((b - .5) / 2.6) ** 2 <= 1}
def foe(big=False, kind='hurt', i=0, turn=0, flip=True, sq=1, lean=0):
    c = (BANG if big else CRAB)(kind)[i]; c = c.flip() if flip else c; c = squash(c, 2 - sq, sq) if sq != 1 else c; c = bend(c, lean) if lean else c; h = 12 if big else 9
    return {(x, y - h): v for (x, y), v in rot(Cell({(x, y + h): v for (x, y), v in c.px.items()}), turn).px.items()} if turn else dict(c.px)
HEART = {1: 'y', 2: 'r', 3: 'W'}
def bite(l, k, n=1, ang=0, size=1.0):               # what a blow leaves on the shell, another drawing each; n: 0 birth, 1 peak, 2 thinning, 3 almost gone
    q, W_ = {}, {}; g = (.6, 1, 1, 1)[n]; z = (1, 1, .62, .34)[n] * size ** .6; B_ = INKS[l]['body']; H = HEART[l]; cut = lambda a, b, w, bow=0, hot=1: (q.update(K((*a, w * .5 * z), ((a[0] + b[0]) / 2 + bow, (a[1] + b[1]) / 2, w * z), (*b, .9), seed=3).draw(3 if l == 3 else 2, g, fat=1)), n < 3 and hot and W_.update(K((*a, .8), ((a[0] + b[0]) / 2 + bow, (a[1] + b[1]) / 2, w * z * .42), ((a[0] + 2 * b[0]) / 3, (a[1] + 2 * b[1]) / 3, .8), seed=3).draw(0, g, fat=1))); s = size
    if k == 'snake':                                # two holes and a drag
        for y in (-5, 4): cut((-2 * s, y * s), (15 * s, y * 1.5 * s), 3, hot=0); n < 3 and [(q if a * a + b * b > 1.5 else W_).update({(round(-1 * s) + a, round(y * s) + b): B_}) for a in range(-3, 4) for b in range(-3, 4) if a * a + b * b <= 5.5]
    elif k == 'crane': [cut((math.cos(math.radians(a)) * 3, math.sin(math.radians(a)) * 3), (math.cos(math.radians(a)) * r * s, math.sin(math.radians(a)) * r * s), 2.8, hot=i % 2) for i, (a, r) in enumerate(((-78, 14), (-44, 19), (-12, 16), (20, 19), (52, 13)))]     # a fan of thin cuts
    elif k == 'tiger': [cut(((-7 + i * 7) * s, (-13 + (i == 1) * -3) * s), ((-11 + i * 7) * s, (11 + i * 2) * s), 4.6, 4) for i in range(3)]     # three torn rakes across the shell
    else: cut((9 * s, -14 * s), (-9 * s, 9 * s), 7.4, 8 * s); cut((3 * s, 1 * s), (13 * s, 8 * s), 3.6, 0)     # one hook that pulls it open
    q = {p: (c if l == 3 and c == 'W' else B_) for p, c in q.items()}; q.update({p: H for p in W_}); c_, s_ = math.cos(math.radians(ang)), math.sin(math.radians(ang)); return q if not ang else {(x, y): q[r] for x in range(-28, 29) for y in range(-28, 29) if (r := (round(x * c_ + y * s_), round(-x * s_ + y * c_))) in q}
def hit(l, k, size=1): return bite(l, 'tiger' if k == 'loose' else k, 1, 0, size)
class Pic:
    def __init__(s, level=2): s.l, s.q, s.who = level, [], []
    def put(s, px, x=0, y=0, who=True): s.q.append((px, x, y)); s.who.append(({q: c for q, c in px.items() if who != 'ink' or c not in 'rW'}, x, y)) if who else None; return s
    def man(s, pose, x=0, y=0, sh=12): s.m = Painter(s.l, S[pose]); s.put(shade(sh), x, 0, False); return s.put(s.m.px, x, y)
    def foe(s, x, y=0, lift=0, big=False, **k): s.put(shade(9), x, y, False); return s.put(foe(big, **k), x, y - lift)
    def ink(s, *strokes, grow=1, gone=0): [s.put(k.draw(s.l, grow, gone), who='ink') for k in strokes]; return s
    def cell(s, name, w, h, at): return cell(name, w, h, *s.q, at=at)
    def black(s, name, w, h, at): return cell(name, w, h, *[({p: 'k' for p in px}, x, y) for px, x, y in s.who], at=at)
def look(l, k='stand'):
    p = Pic(l); m = Painter(l, S[k]); u, o = worn(l, k, m); p.put(u).man(k); return p.put(o)
# a: each strike leaves its stroke in the air
def viper(at, to, l=2, open=1):                     # the long snake: off his shoulder, over the arm, never round his head; its jaws close on to
    (x, y), (X, Y) = at, to; w = X - 17 - x; m = lambda t, d: (x + w * t, y + (Y - 5 - y) * t + d)
    return [K((*m(0, 0), 4), (*m(.22, 5), 7), (*m(.48, -3), 8), (*m(.76, 1), 7), (*m(1.05, 0), 6), seed=3, run=.12), K((X - 18, Y - 5, 9), (X - 11, Y - 8 - open, 9), (X - 4, Y - 7 - 2 * open, 6), (X + 2, Y - 4 - open, 2.4), seed=8, run=0), K((X - 16, Y - 1, 5), (X - 9, Y + 3 + open, 4.4), (X - 1, Y + 4 + open, 1.8), seed=2, run=0)]
def a_snake(l=2):
    p = Pic(l).man('thrust').foe(66, 0, 2, turn=12); return p.ink(*viper((4, -17), (58, -13), l)).put(bite(l, 'snake', 1), 61, -12).put({(46 + i, -21 + j): {1: 'y', 2: 'r', 3: 'r'}[l] for i, j in ((0, 0), (1, 0), (1, 1), (2, 1))})
def a_crane(l=2):
    p = Pic(l).man('hop', 0, -10).foe(68, 0, 26, turn=-30); [p.ink(*q) for q in wing((3, -27), (58, -38), l)]; return p.put(bite(l, 'crane', 1), 60, -38)
def wings(x, y, k, right=True): return [q.at(x + (2 if right else -2) * -k, y + 24 * k, k, 0, right) for q in CRANE.strokes[:2]]
def rake(x, y, k=1, seed=2, f=1):                   # three claws: apart from top to end, each set down at another height, thick in the middle
    return [K(*[(x + (a + i * 9 + (i == 1) * 2) * k * f, y + (b + (0, -4, 3)[i]) * k, w * k) for a, b, w in ((-6, -15, 1.4), (1, -10, 4.4), (6, -1, 5), (8, 9, 3.6), (6, 17, 1))], seed=seed + i, dry=.5, split=.15) for i in range(3)]
def a_tiger(l=2):
    p = Pic(l).man('rake').foe(50, 0, sq=.8); return p.ink(*rake(29, -20, 1.05)).put(bite(l, 'tiger', 1, 0, .8), 46, -9)
def a_mantis(l=2):
    p = Pic(l).man('pull').foe(38, 0, 4, turn=-24, flip=False); p.ink(K((17, -17, 7), (20, -29, 6), (29, -41, 5), (38, -43, 7), (48, -34, 6), (50, -22, 4), (45, -13, 1.6), seed=6, dry=.7, split=.12, cuts=((.42, 2.6, 1, .7), (.52, 2.6, 1, .7), (.62, 2.6, 1, .7)))); return p.put(bite(l, 'mantis', 1, 0, .7), 44, -13)
def a_three(l=2):
    p = Pic(l); p.man('ready'); p.put(TIGER.draw(l), 62, 0, 'ink'); return p
def a_loose(l=2):
    p = Pic(l).man('let'); x = (52, 64, 76)[l - 1]; k = (.8, 1, 1.35)[l - 1]
    p.put(shade((9, 16, 23)[l - 1]), x, 0, False).put(LEAP.at(k).draw(l), x, -4, 'ink'); n = {1: 1, 2: 2, 3: 3}[l]; X = x + (42, 52, 66)[l - 1]
    for i in range(n): p.foe(X + 4 + (0, 15, 22)[i], (0, -8, 5)[i], (2, 26, 12)[i], turn=(14, -50, 60)[i])
    return p.put(hit(l, 'loose', (.65, .9, 1.25)[l - 1]), X - (13, 16, 20)[l - 1], (-13, -14, -19)[l - 1])
def a_four(l=2):
    p = Pic(l); B_ = {n: BEASTS[n].at((.8, .95, 1.1)[l - 1], n in ('crane', 'mantis')) for n in BEASTS}; p.put(B_['crane'].draw(l), -22, -36); p.put(shade(13), -66, 14, False).put(B_['mantis'].draw(l), -66, 14); p.put(shade(17), 60, 26, False).put(B_['tiger'].draw(l), 60, 26); p.put(B_['snake'].draw(l), 54, -28); return p.man('out')
# b: he is one beast
def b_snake(l=2):
    p = Pic(l).ink(K((-26, -7, 3), (-22, -20, 6), (-10, -33, 7), (4, -34, 8), (14, -29, 7), seed=3, dry=1)); p.man('jaws'); p.foe(49, 0, 7, turn=10)
    p.ink(K((16, -27, 6), (25, -36, 13), (40, -39, 14), (55, -37, 12), (66, -31, 8), seed=8, cap=False, run=.12, white=False), K((20, -4, 5), (32, 1, 8), (47, 2, 7), (60, -1, 5), (66, -5, 3), seed=2, white=False), K((21, -13, 1.4), (27, -10, 1.4), (32, -13, 1.4), red=True)); p.put(dab('...rr\nrrr..\n...rr', 31, -11, l))
    fang = '####\n####\n.###\n.###\n..##\n..##\n...#'; fang = fang.replace('#', 'W') if l == 3 else fang; p.put(ink(dab(fang, 55, -24, l)) if l == 3 else dab(fang, 55, -24, l)).put(dab('.#\n.#\n##\n##', 60, -4, l)); E_ = {1: 'y', 2: 'r', 3: 'r'}[l]; return p.put({(38 + x, -41 + y): E_ for x, y in ((0, 0), (1, 0), (2, 0), (2, 1), (3, 1), (4, 1), (4, 2), (5, 2), (3, 2))}).put({(62, -33): 'l', (63, -33): 'l'})
def b_crane(l=2):
    p = Pic(l); y = -20; p.ink(*[q.at(-2, 24).at(-16, y - 21, .95, -34) for q in CRANE.strokes[:2]]).ink(*wings(12, y - 26, .95)); p.man('stoop', 0, y, 9)
    p.foe(38, 0, sq=.85).ink(K((14, y + 1, 7), (22, y + 5, 5), (31, y + 12, 1.4), seed=5)); return p.put(dab('rrr\n.rr', 13, y - 3, l)).put(hit(l, 'crane', .7), 34, -8)
def b_tiger(l=2):
    p = Pic(l).ink(*rake(26, -33, .95)); p.ink(*rake(-27, -9, .72, 6, -1)); p.man('tear').foe(75, 0, 8, turn=30).foe(-69, 0, 1, turn=-16, flip=False); return p.put(hit(l, 'tiger', .8), 58, -20).put(hit(l, 'mantis', .65), -53, -12)
def b_mantis(l=2):                                  # two hooks of unlike size, each with an elbow, wet at his hand and dry at its end; they do not meet
    c = ((.4, 2.6, 1, .7), (.52, 2.6, 1, .7)); p = Pic(l).ink(K((18, -22, 8), (21, -36, 6), (31, -49, 5.4), (41, -47, 7.6), (52, -36, 5), (56, -26, 1.8), seed=6, dry=.6, split=.3, cuts=c)); p.man('shear').foe(41, 0, 10, turn=-90); return p.ink(K((19, -3, 6), (26, 5, 4.6), (37, 4, 6), (46, -3, 1.6), seed=7, dry=.6, split=.35)).put(bite(l, 'mantis', 1, 0, .6), 46, -22)
def b_behind(l=2):                                  # the beast stands a body's width behind and above him, grass between them; it strikes down on what he strikes
    p = Pic(l); k = (.8, .95, 1.15)[l - 1]; p.put(shade((13, 16, 19)[l - 1]), -14, -34, False).put(TIGER.at(k).draw(l), -14, -34); p.man('loom')
    for h in (p.m.handat[1], p.m.handat[0]): p.ink(*[c.at(h[0], h[1]) for c in CLAW])
    x = (44, 46, 50)[l - 1]; p.foe(x, 0, 2, turn=14) if l < 3 else p.foe(x + 3, 0, big=True); return p.ink(*rake(x - 7, -22, (.7, .85, 1.1)[l - 1])).put(bite(l, 'tiger', 1, 0, .8), x - 4, -12)
A = ('a_snake', 'a_crane', 'a_tiger', 'a_mantis'); B = ('b_snake', 'b_crane', 'b_tiger', 'b_mantis')
W = dict(a_snake=(122, 66, (30, 50)), a_crane=(122, 100, (20, 90)), a_tiger=(136, 74, (28, 58)), a_mantis=(94, 66, (28, 52)), a_three=(134, 66, (26, 52)), a_four=(206, 124, (106, 92)), b_snake=(108, 72, (30, 54)), b_crane=(112, 100, (52, 88)), b_tiger=(172, 78, (82, 62)), b_mantis=(96, 78, (28, 62)))
WL = {1: (138, 66, (24, 52)), 2: (172, 80, (22, 64)), 3: (208, 92, (26, 74))}; WB = {1: (114, 86, (46, 78)), 2: (124, 96, (56, 88)), 3: (138, 106, (62, 98))}
def pick_(n, l=2, black=False, w=None): p = globals()[n](l); return (p.black if black else p.cell)(f'{n}{l}' + '_black' * black, *(w or W[n]))

PRINT = dict(tiger=('..##.##..\n#.##.##.#\n#.......#\n...###...\n..#####..\n..##.##..', 0), crane=('#...#...#\n.#..#..#.\n..#.#.#..\n...###...\n....#....\n....#....', 0), mantis=('..###....#\n##......#.\n......##..\n...###....', 0), snake=('.####......##.\n##..##...##...\n......###.....', 0))
def print_(l, k, wet=1):                            # what a beast leaves in the grass: its own foot, wet, then the ink goes out of it
    q = dab(PRINT[k][0], -5, 2, l); r = {(x, y): 'g' for (a, b) in q for x in (a - 1, a, a + 1) for y in (b, b + 1)}; r.update(q if wet == 1 else {p: 'n' if l < 3 else 'k' for p in q if soft(*p, 4) < wet}); return r
def climb(l, k, seed=3):                            # ink that falls up: hairs at 1, thrown drops with red at 2, tall drops and scraps of paper at 3
    q = {}; R = random.Random(seed)
    for i in range((5, 9, 14)[l - 1]):
        x, y = R.uniform(-20, 20), -R.uniform(0, 14) - k * R.uniform(10, (12, 20, 34)[l - 1]); n = R.randrange(3) if l > 1 else 2
        if l == 1: q.update(K((x, y, 1), (x + 1, y - 3, 1.2), (x + 3, y - 5, 1), dry=1).draw(1, fat=1))
        else: d = dab(DROP[max(0, n - (l == 3))], x, y, l); q.update({p: 'r' if l == 2 and i % 4 == 0 else 'W' if l == 3 and i % 4 == 0 else c for p, c in d.items()})
    return q
def one(name, w, h, at, *px): return cell(name, w, h, *[(q, 0, 0) for q in px], at=at)
def strokes(l=2):                                   # each blow's own stroke: set down, whole, going
    Q = dict(snake=[K((-22, 4, 3), (-14, -4, 5), (-4, -3, 6), (5, 3, 6), (13, -2, 5), seed=3), K((11, -5, 8), (18, -5, 7), (24, -1, 2.6), seed=8), K((12, 2, 4), (18, 5, 3.4), (22, 9, 1.6), seed=2)], crane=[k.at(8, 34) for k in CRANE.strokes[:2]], tiger=rake(-8, 0, 1), mantis=[HOOK.at(-14, 6, 1.4)]); o = []
    for n, S_ in Q.items():
        for m, g, d in (('birth', .4, 0), ('peak', 1, 0), ('end', 1, .55)): q = {}; [q.update(k.draw(l, g, d)) for k in S_]; o.append(one(f'stroke_{n}{l}_{m}', 60, 50, (32, 30), q))
    return [o[:6], o[6:]]
def gather(l):                                      # one beast in its strokes: they come one by one, stand, and climb away
    n = len(TIGER.strokes); return [one(f'tiger{l}_{m}', 78, 60, (38, 50), TIGER.draw(l, g, d)) for m, g, d in (('stroke1', 1 / n, 0), ('stroke2', 2 / n, 0), ('stroke3', .99, 0), ('whole', 1, 0), ('end', 1, .45))]
def bursts(): return [one(f'bite_{k}{l}_{n}', 44, 40, (18, 20), bite(l, k, n)) for l, k, n in [(2, k, n) for k in BEASTS for n in (0, 1, 2)]]
def ground(l): return [one(f'print_{k}{l}', 25, 18, (12, 10), print_(l, k)) for k in PRINT] + [one(f'print_tiger{l}_end', 25, 18, (12, 10), print_(l, 'tiger', .45))]
def motes(): return [one(f'motes{l}_{i}', 60, 54, (30, 48), climb(l, k)) for l in (1, 2, 3) for i, k in ((1, .2), (2, 1))]
def rows():
    F = (90, 68, (46, 58)); G = (84, 62, (36, 48)); L = [look(l) for l in (1, 2, 3)]; T = [look(2, k) for k in BEASTS]; z = lambda n, l: {'a_loose': WL, 'b_behind': WB}[n][l]
    p1 = [[one(f'{n}_black', 76, 66, (39, 58), b.draw(0)) for n, b in BEASTS.items()]] + [[one(f'{n}{l}', 76, 66, (39, 58), b.draw(l)) for n, b in BEASTS.items()] for l in (1, 2, 3)]
    p2 = [[p.cell(f'look{p.l}', *F) for p in L], [p.black(f'look{p.l}_black', *F) for p in L], [p.cell(f'worn_{k}2', *G) for k, p in zip(BEASTS, T)], [p.black(f'worn_{k}2_black', *G) for k, p in zip(BEASTS, T)], [look(l, k).cell(f'worn_{k}{l}', *G) for l, k in ((1, 'snake'), (1, 'tiger'), (3, 'crane'), (3, 'mantis'))]]
    p3 = [r for A_ in (A, B) for h in (A_[:2], A_[2:]) for r in ([pick_(n) for n in h], [pick_(n, 2, True) for n in h])]; p3 = [p3[0] + p3[1][:0], p3[1], p3[2], p3[3], p3[4], p3[5], p3[6], p3[7]]
    p4 = [[pick_('a_three'), pick_('a_four', 2)], [pick_('a_four', 3), pick_('a_four', 1, False, (186, 112, (94, 82)))], [pick_('a_loose', 1, False, WL[1]), pick_('a_loose', 2, False, WL[2])], [pick_('a_loose', 3, False, WL[3]), pick_('a_loose', 2, True, WL[2])], [pick_('b_behind', l, False, WB[l]) for l in (1, 2, 3)], [pick_('b_behind', l, True, WB[l]) for l in (1, 2, 3)]]
    p5 = [*strokes(2), gather(1), gather(2), gather(3), bursts(), motes(), ground(1) + ground(2) + ground(3)]
    return [p1, p2, p3, p4, p5]
