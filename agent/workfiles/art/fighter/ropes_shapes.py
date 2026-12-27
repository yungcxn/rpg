# ropes_shapes.py: the shapes sheet of the style: looks, black shapes, particles, key poses, elements; prints the box of every cell
from ropes_man import *
from ropes_line import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/ropes'; INV = {c: q[:3] for q, c in stage.BACK.items()}; BOX = []
def cell(name, w, h, *what, at=None, off=(8, 10)):   # px dicts (or (px, x, y)) on the game's grass, his feet at at
    sc = Stage(w + 20, h + 20).sc; sc.frame(); im = sc.ground.crop((off[0], off[1], off[0] + w, off[1] + h)).convert('RGB'); X, Y = at or (w // 2, h - 8)
    for q in what:
        px, x, y = q if isinstance(q, tuple) else (q, 0, 0)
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
    o.save(f'{OUT}/{out}.png'); print(out, o.size); return o
def shade(x=0, y=0, r=10): return {(x + a, y + b): 'g' for a in range(-13, 14) for b in range(-2, 4) if (a / r) ** 2 + ((b - .5) / 2.6) ** 2 <= 1}
def him(level, p, left=None, **k): return Pit(level, p if isinstance(p, Pose) else S[p], Corner(level, left), **k)
black = lambda px: {q: 'k' for q in px}
def foe(big=False, kind='hurt', i=0, turn=0, flip=True, sq=1.0):
    c = (BANG if big else CRAB)(kind)[i]; c = c.flip() if flip else c; c = squash(c, sq, 2 - sq) if sq != 1 else c; h = 12 if big else 9
    return {(x, y - h): v for (x, y), v in rot(Cell({(x, y + h): v for (x, y), v in c.px.items()}), turn).px.items()} if turn else dict(c.px)
TONE = {1: 'Wsu', 2: 'Wrw', 3: 'Wor'}; AIR = {1: 'Wyb', 2: 'Wyb', 3: 'orw'}
class Pic:                                          # one drawn moment: px laid one over the other round his feet; only: his and the foe's black shapes
    def __init__(s, level=2): s.l, s.q, s.who = level, [], []
    def put(s, px, x=0, y=0, who=False): s.q.append((px, x, y)); s.who.append((px, x, y)) if who else None; return s
    def man(s, pose, left=None, x=0, y=0): s.m = him(s.l, pose, left); s.put(shade(0, 0, 11), x, 0); return s.put(s.m.px, x, y, True)
    def foe(s, x, y=0, big=False, **k): s.put(shade(0, 0, 9), x, 0); return s.put(foe(big, **k), x, y, True)
    def burst(s, x, y, *spec): k = (.82, 1, 1.2)[s.l - 1]; return s.put(wedges([(a, round(l * k), w, *b) for a, l, w, *b in spec], TONE[s.l]), x, y)
    def cell(s, name, w, h, at): return cell(name, w, h, *s.q, at=at)
    def black(s, name, w, h, at): return cell(name, w, h, *[(black(px), x, y) for px, x, y in s.who], at=at)
def chop(l=2): return Pic(l).put(torn([(8, -40), (16, -36), (21, -29), (22, -22)], 1, 4, AIR[l], 3)).man('chop').foe(37, sq=1.18).burst(28, -19, (70, 12, 3), (12, 17, 3.4, -2), (-40, 11, 3), (-88, 8, 2.4), (165, 6, 2))
def back(l=2): return Pic(l).put(torn([(-14, -20), (-4, -13), (10, -13), (22, -20)], 1, 5, AIR[l], 5)).man('back').foe(45, -6, turn=24).burst(29, -20, (-6, 13, 3, -2), (-58, 13, 3), (52, 14, 3, 2), (170, 5, 2.4))
def boot(l=2):
    p = Pic(l); a, b = span(l, (68, -18), (79, 13), blow=.2, sag=4); p.put(a).man('boot', l - 1).put(torn([(8, -12), (14, -17), (19, -23)], 1, 4, AIR[l], 2)).foe(42, -11, turn=-30).put(b)
    return p.burst(25, -24, (0, 9, 3), (-64, 16, 3.2, -2), (58, 14, 3.4, 2), (-112, 9, 2.4), (118, 8, 2.4))
def inrope(l=2):
    p = Pic(l); a, b = span(l, (47, -19), (57, 13), push=(82, -14), blow=.6); p.man('stand', l - 1); p.put(torn([(44, -18), (56, -13), (66, -14)], .6, 5, AIR[l], 4)).put(a)
    if l == 3: p.put(line(3, hang((50, -33), (86, -34), 6), 3)).put(post(3, (90, -21), (85, -41), 9))
    p.foe(72, -5, turn=8); p.put(b); return p.put(spray(l, (84, -14), 0, 8, 3, 13))
def arm(l=2):
    p = Pic(l); a, b = span(l, (64, -19), (75, 13), push=(60, -15), lean=.6, blow=-.5); p.put(a).put(b).put(torn([(60, -12), (52, -13), (42, -17)], .8, 7, AIR[l], 8)).man('arm', l - 1).foe(41, -9, turn=-62, flip=False)
    return p.burst(25, -21, (-98, 17, 3, 3), (-46, 11, 3), (100, 13, 3, -2), (150, 6, 2.4), (48, 10, 3))
def ram(l=2):
    p = Pic(l); T = (17, 5); old = post(l, (6, -27), (3, -48), 4); h = hang((4, -40), (T[0] + 1, T[1] - 15), 5); p.put(old).put(line(l, h, 1, (.12, .3) if l == 2 else (), blow=-.4)); p.man('ram', l - 1).put(ramming(l), T[0], T[1] - 1)
    M = p.m; p.put(post(l, T, (T[0] + 2, T[1] - 24), 2, root=False)); fists = {}
    for n in (1, 0): q = {}; stamp(HANDS['fist'][n], M.handat[n], 60, q); fists.update(ink(q))
    return p.put(fists).foe(46, -10, turn=35)
def loaded(l=2):
    p = Pic(l); m = him(l, 'loaded', 0); a, b, near_, g = drawn(l, m); a2 = {}
    if l == 3: c, d = span(3, (66, -20), (78, 12), sag=3); p.put(c); a2 = d
    p.put(a).put(furrows(S['loaded'])).man('loaded', 0).put(near_).put(b)
    return p.foe(62, kind='walk').put(a2)
def drawn(l, m, A=(33, -19), B=(44, 14), blow=-.4):    # he has the line in both fists at his hip: far half and far post | near post | the near half, over his thigh, with the fists | where he holds it
    H = m.handat; g = ((H[0][0] + H[1][0]) / 2, (H[0][1] + H[1][1]) / 2); a, b = span(l, A, B, push=g, blow=blow, half=3); fists = {}
    for n in (1, 0): q = {}; stamp(HANDS['fist'][n], H[n], m.arm_ang[n], q); fists.update(ink(q))
    return a, b, {**{q: c for q, c in a.items() if q[1] > g[1] + 1 and q[0] < A[0] - 7}, **line(l, [H[0], g, H[1]], 3), **fists}, g
def furrows(pose): return {(x, y): 'w' if (x + y) % 3 else 'u' for x0 in (pose.feet[0][0], pose.feet[1][0]) for x in range(round(x0) - 1, round(x0) + 9) for y in (1, 2) if soft(x, y, 4) > .42}
def shot(l=2):
    p = Pic(l); a, b = span(l, (-41, -19), (-30, 14), push=(-27, -15), lean=.5, blow=.6); p.put(a).put(b); p.put(torn([(-26, -17), (-14, -20), (0, -19)], 1, 9, AIR[l], 6)).put(torn([(-24, -8), (-14, -10), (-4, -12)], .6, 3, AIR[l], 9)).man('shot', 0, y=-6)
    return p.foe(39, -9, turn=48).burst(24, -27, (-32, 18, 3.2, -2), (20, 11, 3), (80, 12, 3), (-92, 13, 3), (-150, 6, 2.4))
def knee(l=2): return Pic(l).man('knee', 0).foe(31, -19, turn=-14, flip=False).burst(20, -12, (78, 12, 2.8), (128, 9, 2.4), (30, 8, 2.2))
def hip(l=2):
    p = Pic(l); p.put(torn([(-8, -34), (8, -40), (24, -30), (27, -18)], .6, 2.6, AIR[l], 7)); return p.man('hip', 0).foe(27, -5, turn=112)
def over(l=2):
    p = Pic(l); p.put(torn([(-19, -28), (-14, -42), (-2, -49), (12, -46)], .6, 2.6, AIR[l], 9)); return p.man('over', 0).foe(20, -34, turn=195)
def lift(l=2, big=False): return Pic(l).man('lift', 0).foe(1, -34, turn=180)
FIELD = {1: ((-13, -15), (52, 12)), 2: ((-8, -19), (58, -8), (52, 22)), 3: ((-14, -20), (62, -14), (56, 20))}      # three at most, never a square
def slam(l=2):
    p = Pic(l); D = (7, 11, 15)[l - 1]; F = FIELD[l]; C_ = (29, -2); four = {1: ((-14, -13), (52, -8), (20, 16)), 2: F, 3: F}[l]; p.put(hide(four, C_, D, l, 3)); H = 22; tops = []
    for i, (x, y) in enumerate(F): dx, dy = C_[0] - x, C_[1] - y; d = math.hypot(dx, dy); tops.append((x + dx / d * (7, 3, 9)[i], y - (22, 29, 15)[i] + dy / d * 3))
    tie = [(x + (t[0] - x) * .7, y + (t[1] - y) * .7) for (x, y), t in zip(F, tops)]; pairs = {1: (), 2: ((0, 1),), 3: ((0, 1),)}[l]; front = {1: (), 2: (), 3: ()}[l]
    for i, j in pairs: p.put(line(l, hang(tie[i], tie[j], 5), i, (.25, .55, .8) if l == 2 else (), 1 if l == 3 else 0))
    for i in sorted(range(len(F)), key=lambda i: F[i][1]):
        if F[i][1] < 0: p.put(post(l, F[i], tops[i], i + 1))
    p.put(clods((C_[0] + 2, D - 8), 7, l, (8, 14, 20)[l - 1], (15, 19, 24)[l - 1]))
    p.man('slam', 0, y=2).foe(C_[0] + 2, D - 3, sq=1.25, turn=0, flip=False)
    for i, j in front: p.put(line(l, hang(tie[i], tie[j], 4), i + 4, (.4,) if l == 2 else (), 1 if l == 3 else 0))
    for i in range(len(F)):
        if F[i][1] >= 0: p.put(post(l, F[i], tops[i], i + 1))
    if l > 1: p.put(torn([(27, -18), (26, -30), (24, -42)], .8, 6, AIR[l], 4)).foe(23, -42, turn=-40)
    return p
def ride(l=2):
    p = Pic(l); p.put(shade(0, 0, 11)); p.foe(22, 1, True, turn=-24, flip=False); p.m = him(l, 'ride', 0); return p.put(p.m.px, 0, 0, True)
A = [(chop, 80, (26, 50)), (back, 84, (26, 50)), (boot, 104, (20, 50)), (inrope, 122, (22, 50)), (arm, 100, (18, 50)), (ram, 96, (38, 50)), (loaded, 92, (26, 50)), (shot, 102, (46, 50))]
B = [(knee, 62, (18, 54)), (hip, 68, (20, 54)), (over, 72, (28, 60)), (lift, 50, (24, 62)), (ride, 66, (22, 54))]
def poses(what, level=2, h=70): return [f(level).cell(f'{f.__name__.strip("_")}{level}', w, h, at) for f, w, at in what], [f(level).black(f'{f.__name__}{level}_black', w, h, at) for f, w, at in what]

def motes(l, k):                                    # what is always round him at a level: chaff, rust and a torn thread, drops that climb
    q = {}; r = random.Random(l * 5)
    for i in range(6):
        x, y = -16 + i * 6.5 + r.uniform(-2, 2), -8 - (r.uniform(0, 22) + k * (1 if l < 3 else 2)) % 26; a = {1: ((0, 0, 's'), (1, 0, 's'), (2, 1, 'u')), 2: ((0, 0, 'r'), (1, 0, 'r'), (0, 1, 'w'), (1, 1, 'r'), (0, 2, 'r')) if i % 2 else ((0, 0, 'W'), (1, 0, 'y'), (1, 1, 'b')), 3: ((0, 0, 'W'), (0, 1, 's'), (0, 2, 'o'), (0, 3, 'r')) if i % 2 else ((0, 0, 'o'), (0, 1, 'r'))}[l]
        q.update({(round(x) + a_, round(y) + b): c for a_, b, c in a})
    return q
def looks():
    P_ = [shade(0, 0, 11)]; go = lambda l: him(l, 'stand')
    return [cell(f'look{l}', 64, 54, *P_, motes(l, 3), go(l).px, at=(32, 47)) for l in (1, 2, 3)] + [cell(f'black{l}', 64, 54, black(go(l).px), at=(32, 47)) for l in (1, 2, 3)]
def spent(): return [cell(f'left{n}', 56, 54, shade(0, 0, 11), him(2, 'stand', n).px, at=(28, 47)) for n in (3, 2, 1, 0)] + [cell(f'motes{l}', 48, 54, motes(l, 3), at=(24, 47)) for l in (1, 2, 3)]
def lines():
    out = []
    for l in (1, 2, 3):
        for n, k in (('slack', dict(sag=4)), ('push', dict(push=(14, -15), blow=.5)), ('back', dict(push=(-14, -15), lean=.5, blow=-.5))): a, b = span(l, (-9, -17), (2, 13), seed=1, **k); out.append(cell(f'{n}{l}', 42, 58, a, b, at=(20, 42)))
    return out
def posts():
    down = lambda l, h, r: cell(f'post{l}_{("birth", "peak", "end")[r]}', 34, 44, ramming(l) if r == 1 else {}, post(l, (0, 0), ((1, -h), (3, -h), (12, -h + 9))[r], l, root=r != 1, tie=r > 0), at=(15, 36))
    return [down(l, h, r) for l in (1, 2, 3) for r, h in enumerate((10, 25, 22))]
def turf():
    F = ((-34, -14), (32, -17), (38, 13), (-28, 16)); return [cell(f'turf{l}_{n}', 92, 56, hide(F, (2, -2), z, l, 3), at=(42, 25)) for l, n, z in ((1, 'peak', 7), (2, 'peak', 11), (3, 'birth', 6), (3, 'peak', 15))]
def air():
    W = [(-15, -4), (-6, -9), (4, -9), (15, -3)]; S1 = ((-32, 18, 3.2, -2), (20, 11, 3), (80, 12, 3), (-92, 13, 3), (-150, 6, 2.4)); S2 = ((-98, 17, 3, 3), (-46, 11, 3), (100, 13, 3, -2), (150, 6, 2.4), (48, 10, 3)); big = lambda S_, k: [(a, round(l * k), w, *b) for a, l, w, *b in S_]
    out = [cell(f'air{l}_peak', 36, 40, torn(W, 3.5, 6, AIR[l], 3), at=(17, 26)) for l in (1, 2, 3)] + [cell('air2_end', 36, 40, torn(W, 3.5, 6, AIR[2], 3, .8), at=(17, 26))]
    return out + [cell(f'burst{l}_peak', 40, 40, wedges(big(S_, (.82, 1, 1.2)[l - 1]), TONE[l]), at=(18, 22)) for l, S_ in ((1, S1), (2, S2), (3, S1))] + [cell('burst2_birth', 24, 40, wedges(big(S2, .55), TONE[2]), at=(11, 22))] + [cell(f'spray{l}', 28, 40, spray(l, (0, 0), -20, 9, l, 14), at=(9, 24)) for l in (1, 2, 3)]
def rows():
    a, a_ = poses(A[:4]); b, b_ = poses(A[4:]); c, c_ = poses(B); wide = {1: (106, (28, 68)), 2: (112, (28, 68)), 3: (118, (38, 68))}
    return [looks(), spent(), a, a_, b, b_, c + [ride(2).black('ride2_black', 66, 70, (22, 54))], c_[:-1], [loaded(l).cell(f'loaded{l}_big', 108, 66, (30, 46)) for l in (1, 3)], [inrope(l).cell(f'inrope{l}_big', 128, 66, (30, 46)) for l in (1, 3)],
        [slam(l).cell(f'slam{l}', wide[l][0], 92, wide[l][1]) for l in (1, 2, 3)], lines(), posts(), turf(), air()]
if __name__ == '__main__': sheet(rows(), 'shapes'); [print(*b) for b in BOX]
