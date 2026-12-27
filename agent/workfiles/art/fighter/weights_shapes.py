# weights_shapes.py: the shapes sheet of the style: looks, black shapes, particles, key poses, elements; prints the box of every cell
from weights_man import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/weights'; INV = {c: q[:3] for q, c in stage.BACK.items()}
def cell(w, h, *what, at=None, bare=False):         # px dicts (or (px, x, y)) on the game's grass, his feet at at
    sc = Stage(176, 100).sc; sc.frame(); im = sc.ground.crop((8, 10, 8 + w, 10 + h)).convert('RGB'); X, Y = at or (w // 2, h - 8)
    if im.size != (w, h) or w > 168: im = Image.new('RGB', (w, h), INV['l'])
    for q in what:
        px, x, y = q if isinstance(q, tuple) else (q, 0, 0)
        for (a, b), c in px.items():
            a, b = round(a), round(b)
            if 0 <= X + a + round(x) < w and 0 <= Y + b + round(y) < h: im.putpixel((X + a + round(x), Y + b + round(y)), INV[c])
    return im
def row(ims): h = max(i.height for i in ims); o = Image.new('RGB', (sum(i.width + 1 for i in ims), h), (10, 10, 14)); x = 0; [(o.paste(i, (sum(j.width + 1 for j in ims[:n]), 0))) for n, i in enumerate(ims)]; return o
from weights_fx import *
def shade(x, r=12, y=0): return {(round(x) + a, round(y) + b): 'g' for a in range(-r, r + 1) for b in range(-2, 4) if (a / r) ** 2 + ((b - .5) / 2.8) ** 2 <= 1}
def foe(x, up=0, big=False, turn=0, hurt=True, dir='left', i=0, lean=0):      # the game's crab or banger, one frame, its shadow with it
    K = BANG if big else CRAB; q = K('hurt' if hurt else 'walk')[i]; q = bend(q, lean) if lean else q; q = q.flip() if dir == 'left' else q; h = 12 if big else 9; px = q.px
    if turn: px = {(a, b - h): v for (a, b), v in rot(Cell({(a, b + h): v for (a, b), v in px.items()}), turn).px.items()}
    return over((shade(0, 13 if big else 11 - min(4, up // 8)), x, 0), (px, x, -up))
def him(level, pose, up=0, x=0, only=False, **k):
    w = k.pop('worn', (1, 1, 1, 1)); z = k.pop('slip', (0, 0)); return Trainer(level, S[pose].but(**k), Loads(level, w, slip=z))
def put(m, x=0, up=0, r=13, shadow=True): return over((shade(0, r - min(5, up // 5)) if shadow else {}, x, 0), (m.px, x, -up))
def lean_(px, deg): c, u = math.cos(math.radians(deg)), math.sin(math.radians(deg)); return [(x * c - (y + 20) * u, x * u + (y + 20) * c - 20) for x, y in px]      # a path tilted round his chest
def furrow(x0, x1, seed=1):                         # what a loaded heel ploughs when it is pushed back, earth heaped at its end
    return over(ink({(x, y): 'w' if soft(x, y * 3, seed) > .35 else 'u' for x in range(x0, x1) for y in (0, 1, 2) if 0 < y + soft(x, 3, seed) * 1.6 < 2.4}), (clod(5, seed), x0 - 1, 0))
GRIT = {1: 1, 2: 2, 3: 3}
def tip(m, n): return m.handat[n] if n < 2 else m.footat[n - 2]
def a_press(l):
    m = him(l, 'press'); h = m.handat[0]; X = round(h[0]) + 12
    return (100, 58, (30, 50), [furrow(-26, -15), (burst('press', l, 1), h[0] + 4, h[1]), foe(X, 2, i=0), hop((X + 18, X + 26), 3, .7), put(m)])
def a_toss(l):
    m = him(l, 'toss', worn=(1, 1, 0, 1)); f = m.footat[0]; P_ = line((f[0] + 3, f[1] - 1), (34, -42), (54, -48), (69, -40))
    return (146, 74, (26, 66), [foe(84, 0, big=True, hurt=False), swing(P_, 11, SWING[l], 4), (fallen(l), 77, -33), put(m)])
def a_safe(l):
    m = him(l, 'stand', worn=(1, 1, 0, 1)); x = 62
    return (150, 74, (32, 60), [foe(x + 36, 26, turn=60), foe(x - 24, 20, turn=-50, dir='right'), hop((x - 30, x + 40, x + 52), 2, 1), (down(l, 1), x, 0), (clod(4, 2), x - 16, -34), (clod(5, 3), x + 17, -38), (clod(3.4, 5), x + 5, -44), put(m)])
def a_light(l):
    m = him(l, 'light', worn=(0, 0, 0, 0)); f = m.footat[0]; X = f[0] + 12; U = 14
    return (128, 74, (44, 64), [(slab(15, 11, 4, 2), -28, -3), (slab(9, 6, -4, 3), -38, -2), (fallen(l, True), -30, -3), (burst('light', l, 1), f[0] + 4, f[1] - U), foe(X, U + 10, turn=-25), shade(0, 9), wind(round_((-1, -24 - U), f[0] + 1, 27, 150, 18), 8, AIR[l], 3, cuts=False), put(m, 0, U, shadow=False)])
TILT = ((-34, 12), (22, 0), (70, 8), (118, -14))    # the four loads that hang where he was, none like another: how each is turned
def hung(l, A):                                     # their places, near wrist, far wrist, near ankle, far ankle: (px, x, y)
    q = []
    for n in (0, 1): E, H = A.elbow[n], A.handat[n]; d = math.dist(E, H) or 1; q.append((solid(l, A.arm_ang[n] + TILT[n][0]) if l != 2 else solid(l, A.arm_ang[n], 90 + TILT[n][0]), H[0] - (H[0] - E[0]) / d * 5 + (-1, 2)[n], H[1] - (H[1] - E[1]) / d * 5 - (3, 7)[n]))
    for n in (0, 1): F = A.footat[n]; q.append((solid(l, TILT[2 + n][0], small=True), F[0] + (1, 0)[n], F[1] - (4, 7)[n]))
    return q
def empty(l): return over((dent(6, 3, 2), -10, 1), (dent(6, 3, 5), 9, 1), *hung(l, him(l, 'stand')))      # what hangs where he stood; his two prints
def a_empty(l):
    m = him(l, 'last', worn=(0, 0, 0, 0)); X = 71; x = X + 45; mm = {(-a, b): c for (a, b), c in m.px.items()}; A = AIR[l]
    return (168, 78, (25, 64), [shade(0, 14), empty(l), wind(line((25, -15), (40, -18), (X - 14, -24)), 8, A, 2, cuts=False), (burst('empty', l, 1), X, -23), foe(X, 14, turn=-14), (over(shade(0, 11), mm), x, 0)])
def b_low(l):
    m = him(l, 'low', slip=(3, 0)); h = m.handat[0]; X = h[0] + 13
    return (116, 62, (42, 52), [shade(0, 13), swing(line((-24, -34), (-29, -18), (-16, -3), (6, 0), (h[0] - 4, h[1] + 2)), 13, SWING[l], 3, side=1), (burst('low', l, 1), h[0] + 6, h[1]), foe(X, 3, turn=-10), put(m, shadow=False), hop((X + 14,), 5, .5)])
def b_wide(l):
    m = him(l, 'wide', slip=(3, 3)); h, f = m.handat; X = h[0] + 12
    return (156, 72, (70, 60), [swing(line((f[0], f[1] - 6), (-26, -36), (0, -47), (24, -40), (h[0], h[1] - 4)), 13, SWING[l], 5), (burst('wide', l, 1), h[0] + 5, h[1]), (burst('wide', l, 1, .8, 180), f[0] - 3, f[1]), foe(X, 12, turn=-35), foe(f[0] - 12, 3, turn=20, dir='right'), put(m)])
def b_one(l):
    m = him(l, 'one', slip=(3, 3)); f, h = m.handat
    return (154, 66, (77, 56), [swing(line((h[0], h[1] - 4), (20, -38), (0, -45), (-20, -36), (f[0], f[1] - 4)), 11, SWING[l], 7, side=-1), swing(line((f[0], f[1] + 4), (-12, 3), (8, 5), (h[0] - 2, h[1] + 7)), 10, SWING[l], 9, side=-1), (burst('one', l, 1), h[0] + 6, h[1]), foe(f[0] - 12, 6, turn=25, dir='right'), foe(h[0] + 12, 9, turn=-25), put(m, r=10)])
def b_pull(l):
    m = him(l, 'pull', slip=(0, 5)); U = 15; h = m.handat[1]; X = h[0] + 12
    return (140, 84, (50, 74), [swing(line((-40, -16), (-38, -38), (-18, -58), (h[0] - 2, h[1] - U - 5)), 14, SWING[l], 6), (burst('pull', l, 1), h[0] + 3, h[1] - U), foe(X, 0, big=True, lean=.25), put(m, 0, U), hop((X - 14, X + 18), 2, .7)])
def b_fourth(l):
    m = him(l, 'fourth', slip=(3, 0)); h = m.handat[0]; X = h[0] + 14
    return (134, 80, (46, 68), [swing(line((-30, -22), (-24, -44), (0, -56), (24, -44), (h[0], h[1] - 5)), 15, SWING[l], 8), (burst('fourth', l, 1), h[0] + 4, h[1]), foe(X, 0, big=True, lean=.35), (slab(11, 16, 4, 2), X + 19, 0), (slab(8, 8, 7, 5), X + 28, 4), (crack(4, 24, 2, 8), X + 4, 5), put(m)])
PEAKS = dict(a_press=a_press, a_toss=a_toss, a_safe=a_safe, a_light=a_light, a_empty=a_empty, b_low=b_low, b_wide=b_wide, b_one=b_one, b_pull=b_pull, b_fourth=b_fourth)
def peak(n, l=2): w, h, at, L = PEAKS[n](l); return cell(w, h, *L, at=at)
def stand(l, dark=False, pose='stand'):
    m = him(l, pose); a, b = sunk(l, m); return cell(64, 54, *([{p: 'k' for p in m.px}] if dark else [shade(0, 14), a, m.px, b, motes(l)]), at=(32, 45))
def dark(n):                                        # a key pose alone, black
    p, k = dict(a_press=('press', {}), a_toss=('toss', dict(worn=(1, 1, 0, 1))), a_light=('light', dict(worn=(0, 0, 0, 0))), a_empty=('last', dict(worn=(0, 0, 0, 0))), b_low=('low', dict(slip=(3, 0))), b_wide=('wide', dict(slip=(3, 0))), b_one=('one', dict(slip=(3, 3))), b_pull=('pull', dict(slip=(0, 7))), b_fourth=('fourth', dict(slip=(3, 0))))[n]
    return cell(66, 48, {q: 'k' for q in him(2, p, **k).px}, at=(30, 42))
def arc(l, k): P_ = round_((0, 0), 24, 22, 178, 178 + (190 if k else 75)); return swing(P_, 13, SWING[l], l + 2, tear=(0, 0, .5)[k])
def rows():
    R = [[(f'look_{l}', stand(l)) for l in (1, 2, 3)] + [(f'black_{l}', stand(l, True)) for l in (1, 2, 3)], [(f'motes_{l}', cell(64, 34, motes(l), at=(32, 26))) for l in (1, 2, 3)] + [(f'other_{l}', stand(l, pose='beam')) for l in (1, 2, 3)]]
    R += [[(n, peak(n)) for n in q] for q in (('a_press', 'a_toss', 'a_safe'), ('a_light', 'a_empty'), ('b_low', 'b_wide'), ('b_one', 'b_pull'), ('b_fourth',))]
    R += [[('black_' + n, dark(n)) for n in ('a_press', 'a_toss', 'a_light', 'a_empty', 'b_low')], [('black_' + n, dark(n)) for n in ('b_wide', 'b_one', 'b_pull', 'b_fourth')]]
    R += [[(f'a_empty_{l}', peak('a_empty', l)) for l in (1, 3)], [(f'b_pull_{l}', peak('b_pull', l)) for l in (1, 3)], [(f'a_safe_{l}', peak('a_safe', l)) for l in (1, 3)]]
    R += [[(f'load_{l}_{n}', cell(28, 28, fallen(l) if n == 'off' else solid(l, a), at=(14, 14 if n == 'off' else 10))) for l in (1, 2, 3) for n, a in (('ahead', 0), ('up', -45), ('back', 180), ('off', 0))]]
    R += [[(f'land_{l}_{n}', cell(64, 50, land(l, k), at=(28, 41))) for k, n in enumerate(('birth', 'peak', 'end'))] + [(f'swing_{l}_{n}', cell(62, 46, arc(l, k), at=(31, 34))) for k, n in enumerate(('birth', 'peak', 'end'))] for l in (1, 2, 3)]
    R += [[(f'burst_{n}', cell(56, 50, burst(n, 2, 1), at=(26, 28))) for n in BURST]]
    W_ = lambda l, a1, t: wind(round_((0, -14), 20, 20, 160, a1), 8, AIR[l], 3, tear=t, cuts=False)
    R += [[(f'wind_{n}', cell(50, 40, W_(l, a, t), at=(24, 24))) for n, l, a, t in (('birth', 2, 80, 0), ('1', 1, 18, 0), ('2', 2, 18, 0), ('3', 3, 18, 0), ('end', 2, 18, .8))] + [('shake', cell(60, 34, hop((-22, -9, 6, 21), 3), at=(30, 26)))]]
    return R
def shapes(name='shapes', k=5, only=None):
    R = [r for i, r in enumerate(rows()) if only is None or i in only]; I = [row([c for _, c in r]) for r in R]; o = Image.new('RGB', (max(i.width for i in I) * k, sum(i.height * (k + 1) + 12 for i in I)), (40, 40, 48)); y = 0; box = []
    for r, i in zip(R, I):
        o.paste(i, (0, y)); Y = y + i.height + 3; o.paste(i.resize((i.width * k, i.height * k), 0), (0, Y)); x = 0
        for n, c in r: box.append(f'{n} {x * k} {Y} {(x + c.width) * k} {Y + c.height * k}'); x += c.width + 1
        y = Y + i.height * k + 9
    o.save(f'{OUT}/{name}.png'); return o.size, box
def beside(names, name='musts', k=4):              # the old shape over the new one, at 1x and at kx
    old = Image.open(f'{OUT}/old/shapes.png'); box = {q[0]: tuple(map(int, q[1:])) for q in (r.split() for r in open(f'{OUT}/boxes.txt'))}; C = {n: c for r in rows() for n, c in r}; O = {n: (lambda i: i.resize((i.width // 5, i.height // 5), 0))(old.crop(box[n])) if n in box else None for n in names}
    W = 1500; o = Image.new('RGB', (W, 3000), (40, 40, 48)); x = y = 0; h = 0
    for n in names:
        a, b = O[n], C[n]; w = max(a.width if a else 0, b.width); H = b.height + 2; need = w * k + 6
        if x + need > W: x = 0; y += h + 6; h = 0
        o.paste(b, (x, y)); o.paste(a, (x + b.width + 4, y)) if a else 0
        if a: o.paste(a.resize((a.width * k, a.height * k), 0), (x, y + H)); 
        z = a.height * k + 4 if a else 0; o.paste(b.resize((b.width * k, b.height * k), 0), (x, y + H + z)); h = max(h, H + z + b.height * k); x += need
    o.crop((0, 0, W, y + h)).save(f'{OUT}/{name}.png')
if __name__ == '__main__': size, box = shapes(); print(*box, sep='\n')
