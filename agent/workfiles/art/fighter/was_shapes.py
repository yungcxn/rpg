# was_shapes.py: the shapes sheet of the style: looks, black shapes, what is left behind, key poses, elements; prints the box of every cell
from was_air import *
from was_wake import Wake, turf, shred, ghost
def way(dx, l, seed=0, fade=0, h=0):                  # the quick way of a level, laid out from 0 to dx, for the sheet
    px = {}; w = 1 if dx > 0 else -1; me = {(a * 2, b): 1 for a in range(-6, 7) for b in range(-1, 2)}
    for n, x in enumerate(range(4, abs(dx), Wake.STEP[l])): px.update({(w * x + a, b - (h + 5) * (l == 2)): c for (a, b), c in (turf(n, 1 + int(fade * 5), w, seed) if l == 1 else shred(n, 1 + int(fade * 5), w, seed) if l == 2 else ghost(me, n, 1 + int(fade * 5), w, seed)).items()})
    return px
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/was'; INV = {c: q[:3] for q, c in stage.BACK.items()}; H, G = 62, 52
class Pic:                                           # one cell: things put on the grass from the back to the front
    def __init__(s, name, w, h=H, g=G): s.name, s.w, s.h, s.g, s.what, s.black = name, w, h, g, [], []
    def put(s, px, x=0, y=0, flip=False, black=False): s.what.append(({(-a if flip else a, b): c for (a, b), c in px.items()}, x, y)); s.black.append(black); return s
    def him(s, x, pose, level=2, y=0, flip=False, lift=0, shadow=True, **k):
        m = Quick(level, S[pose] if isinstance(pose, str) else pose, Rags(level)); s.m = m
        if shadow: s.put(BLOB(8 if lift else 10), x, y)
        return s.put(m.px, x, y - lift, flip, True)
    def left(s, x, pose, level=2, y=0, flip=False, **k): s.put(BLOB(9), x, y); return s.put(left(level, S[pose] if isinstance(pose, str) else pose, **k), x, y, flip, True)
    def foe(s, x, kind='hurt', i=0, y=0, flip=True, big=False, lift=0, turn=0, white=False):
        c = (BANG if big else CRAB)(kind)[i]; c = rot(Cell({(a, b + 9): v for (a, b), v in c.px.items()}), turn) if turn else c; px = {(a, b - 9): v for (a, b), v in c.px.items()} if turn else c.px
        if white: px = {p: 'W' if v != 'k' else v for p, v in px.items()}
        s.put(BLOB(11 if big else 9), x, y); return s.put(px, x, y - lift, flip, True)
    def image(s, black=False):
        im = Image.new('RGB', (s.w, s.h), INV['l']); sc = Stage(176, 100).sc; sc.frame(); g = sc.ground.convert('RGB'); [im.paste(g.crop((8, 10, 168, 90)), (x, y)) for x in range(0, s.w, 160) for y in range(0, s.h, 80)]
        for (px, x, y), b in zip(s.what, s.black):
            if black and not b: continue
            for (a, q), c in px.items():
                if 0 <= x + a < s.w and 0 <= s.g + y + q < s.h: im.putpixel((round(x + a), round(s.g + y + q)), INV['k' if black else c])
        return im
def kit_rows(rows, name, k=5, wide=1990, say=False): # rows of cells at 1x, each under it at 5x (black key poses at 2x); a row too wide for the sheet is broken
    R = []; K = lambda r: 2 if k == 5 and len(r) > 0 and r[0][0].endswith('_black') and r[0][0][:4] != 'look' else k
    for r in rows:
        cur = []; 
        for p in r:
            if cur and (sum(q.width + 1 for _, q in cur) + p[1].width) * K(r) > wide: R.append(cur); cur = []
            cur.append(p)
        R.append(cur)
    W = max(sum(i.width + 1 for _, i in r) * K(r) for r in R); T = sum(max(i.height for _, i in r) * (K(r) + 1) + 14 for r in R); o = Image.new('RGB', (W, T), (40, 40, 48)); y = 0; box = []
    for r in R:
        h = max(i.height for _, i in r); x = 0; z = K(r)
        for n, i in r: o.paste(i, (x, y)); box.append(f'{n}@1 {x} {y} {x + i.width} {y + i.height}'); x += i.width + 1
        y += h + 4; x = 0
        for n, i in r: o.paste(i.resize((i.width * z, i.height * z), 0), (x, y)); box.append(f'{n}@{z} {x} {y} {x + i.width * z} {y + i.height * z}'); x += (i.width + 1) * z
        y += h * z + 10
    o.save(f'{OUT}/{name}.png'); print('\n'.join(box) if say else (name, o.size)); return o
def stand(l):
    p = Pic(f'look{l}', 66, 66, 50)
    if l == 3: m = Quick(3, S['jab'], Rags(3)); p.put(shade(m.px, m.head), 32, 0)
    return p.him(32, 'stand', l)
def shed(l): return Pic(f'shed{l}', 48, 46, 38).put(way(40, l, 2), 4).put(scraps(l, 9, 19, l, up=20), 24)
def a_jab(l=2): return Pic('a_jab', 84).put(laid(20), 6).put(burst('tap', l), 46, -19).foe(60, lift=5).put(swish((-6, -24), (18, -20), 3, l), 24).him(24, 'jab', l)
def a_step(l=2): return Pic('a_step', 112).put(way(-26, l, 1), 50, -6).him(20, 'stand', l, y=-7, back=-1).left(68, 'jab', l, seed=3).foe(101, 'idle', 0)
def a_twice(l=2): return Pic('a_twice', 134, 70, 60).left(18, 'jab', l, seed=3).put(burst('twice', l, flip=True), 77, -19).foe(63, 'jab', 2, flip=True).him(106, 'heel', l, flip=True)
def a_walk(l=2): return Pic('a_walk', 74).put(press(l), 10, 1).put(press(l), 27, 1).him(50, 'walk', l, long=.45)
def a_all(l=2):
    h = {1: 62, 2: 92, 3: 96}[l]; p = Pic(f'a_all{l}', 128, h, h - 9)
    for x, pose, y, f, sd in ((62, 'drop', -35, False, 4), (104, 'kick', -41, True, 1))[:l - 1]: p.left(x, pose, l, y=y, flip=f, seed=sd, hot='foot' if pose == 'drop' else True); p.what.pop(-2); p.black.pop(-2)      # left in the air, where he struck in the air: no shadow at its feet
    p.put(burst('all', l), 64, -18).foe(64, big=True); p.left(26, 'jab', l, y=0, seed=2, hot=True); return p.him(102, 'hand', l, y=3, flip=True)
def a_ring(l=3):
    n = {1: 3, 2: 4, 3: 6}[l]; P = Pic(f'a_ring{l}', (124, 124, 170)[l - 1], 106, 70); A = [math.radians(q * 360 / n + (45, 45, 60)[l - 1]) for q in range(n)]; done = False; X = P.w // 2
    for q in sorted(range(n), key=lambda q: math.sin(A[q])):
        x, y = X + (44, 42, 61)[l - 1] * math.cos(A[q]), 4 + 25 * math.sin(A[q]); fl = math.sin(A[q]) > 0
        if y > 4 and not done: P.foe(X, 'walk', 0, y=4, big=True); done = True
        (P.him(round(x), 'run', l, y=round(y), flip=fl) if q == 0 else P.left(round(x), ('run', 'jab', 'hand', 'kick', 'run', 'jab')[q], l, y=round(y), flip=fl, seed=q))
    return P
def b_offer(l=2): return Pic('b_offer', 80).foe(60, 'jab', 0).him(24, 'offer', l)
def b_answer(l=2): return Pic('b_answer', 116).left(28, 'offer', l, seed=5, tear=.42).put(burst('answer', l, flip=True), 74, -21).foe(56, 'hurt', 0, lift=14, turn=-25).him(98, 'jab', l, flip=True)
def b_hand(l=2): return Pic('b_hand', 84).put(burst('back', l), 48, -20).foe(61, lift=6).put(swish((2, -34), (20, -23), -5, l), 24).him(24, 'hand', l)
def b_through(l=2): return Pic('b_through', 128).put(laid(76), 22).left(20, 'run', l, seed=2).put(way(76, l, 2, h=6), 24).foe(62, 'walk', 1, big=True).him(106, 'jab', l)
def b_feels(l=2): return Pic(f'b_feels{l}', 136, 68, 58).put(crack(l, 3), 66, 2).put(burst('out', l, (-28, -30, -46)[l - 1], (.85, 1, 1.25)[l - 1]), 62, -16).foe(58, big=True).put(scraps(l, 6 + l * 2, 19, 4, up=22), 24).him((110, 112, 118)[l - 1], 'stand', l)
def b_row(l=2):
    p = Pic('b_row', 172, 78, 68); Z = ((0, 0), (32, -5), (68, 5), (100, -4), (132, 0)); p.left(14, 'run', l, seed=2).put(zig(way(132, l, 2), Z), 18)
    for x, y, up, i, t, f in ((48, -5, 25, 1, -22, 0), (82, 5, 34, 0, 30, 1), (114, -4, 20, 1, -12, 0)): p.put(burst('heel', l, -8, .8, flip=f), x, y - 8).foe(x, 'hurt', i, y=y, lift=up, turn=t)
    return p.him(150, 'walk', l)
def elements():
    A = [Pic(f'left{l}_{n}', 52).left(26, 'jab' if n == 'hot' else 'stand', l, seed=l, **k) for l in (1, 2, 3) for n, k in (('birth', dict(born=(.6, .3, .6)[l - 1])), ('peak', {}), ('hot', dict(hot=True)), ('end', dict(tear=.45)))]
    B = [Pic(f'way{l}_{n}', 64, 30, 22).put(way(d, l, 1, f), 8) for l in (1, 2, 3) for n, d, f in (('birth', 22, 0), ('peak', 50, 0), ('end', 50, .5))]
    C = [Pic(f'burst_{b}', 72, 68, 42).put(burst(b, 2), 30) for b in BLOW if b not in ('behind', 'answer')] + [Pic(f'answer{l}_{n}', 66, 58, 32).put(burst('answer', l, 0, s, open=o), 26) for l in (1, 2, 3) for n, s, o in (('birth', .55, 0), ('peak', 1.1, 0), ('end', 1.15, .5))]
    D = [Pic(f'crack{l}', 56, 32, 16).put(crack(l), 14) for l in (1, 2, 3)] + [Pic(f'press{l}', 30, 20, 12).put(press(l), 16) for l in (1, 2, 3)] + [Pic('laid', 56, 20, 12).put(laid(44), 6)]
    return A, B, C, D
POSES = (a_jab, a_step, a_twice, a_walk, a_all, b_offer, b_answer, b_hand, b_through, b_feels, b_row)
def musts():                                         # the notes' musts as they stand now; the old ones are pasted beside them out of shapes.png
    return [stand(l) for l in (1, 2, 3)] + [Pic(f'left{l}{n}', 60, 62, 54).left(30, q, l, seed=s) for l in (1, 3) for n, q, s in (('a', 'stand', l), ('b', 'jab', 5))] + [Pic(f'way{l}', 64, 30, 22).put(way(48, l, 1), 8) for l in (1, 2, 3)] + [Pic(f'b_{b}{l}', 76, 66, 44).put(burst(b, l), 34) for b, l in (('tap', 2), ('twice', 2), ('meet', 2), ('crown', 3), ('answer', 2), ('heel', 2), ('out', 3))]
if __name__ == '__main__':
    what = sys.argv[1:] or ['all']; im = lambda ps, black=False: [(p.name + ('_black' if black else ''), p.image(black)) for p in ps]
    if 'must' in what: kit_rows([im(musts())], '_must', 4, 1300)
