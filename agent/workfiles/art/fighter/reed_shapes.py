# reed_shapes.py [part ..|all]: the sheet of shapes (lo looks, po every new pose and its black shape, ka kb key poses, kl levels 1 and 3, el elements), scratch/fighter/reed/<part>.png, all: shapes.png. every row at 1x, then at 5x;
# it prints where each picture's 5x box lies
from reed_moves import *
from PIL import Image
OUT = os.path.join(ROOT, 'agent/scratch/fighter/reed'); INV = {c: q[:3] for q, c in stage.BACK.items()}
def cell(w, h, *layers, at=None, black=False):         # layers: px, (px, dx, dy); on the game's grass
    c = Show(w, h, False, seed=5); c.run(iter(()), n=1); im = c.sc.frames[0].convert('RGB'); ax, ay = at or (w // 2, h - 8); p = im.load()
    for l in layers:
        q, dx, dy = l if isinstance(l, tuple) else (l, 0, 0)
        for (x, y), ch in q.items():
            X, Y = round(x + dx + ax), round(y + dy + ay)
            if 0 <= X < w and 0 <= Y < h: p[X, Y] = INV['k'] if black else INV[ch]
    return im
def row(named):
    ims = [i for _, i in named]; w, h = sum(i.width + 1 for i in ims), max(i.height for i in ims); a = Image.new('RGB', (w, h), (40, 40, 48)); x = 0; box = []
    for n, i in named: a.paste(i, (x, 0)); box.append((n, x * 5, h + 2, (x + i.width) * 5, h + 2 + i.height * 5)); x += i.width + 1
    o = Image.new('RGB', (w * 5, h * 6 + 4), (40, 40, 48)); o.paste(a, (0, 0)); o.paste(a.resize((w * 5, h * 5), 0), (0, h + 2)); return o, box
def sheet(rows, name):
    o = Image.new('RGB', (max(r.width for r, _ in rows), sum(r.height + 4 for r, _ in rows)), (40, 40, 48)); y = 0
    for r, box in rows: o.paste(r, (0, y)); print('; '.join(f'{n} {a} {b + y} {c} {d + y}' for n, a, b, c, d in box)); y += r.height + 4
    o.save(f'{OUT}/{name}.png'); print(name, o.size)
SHADE = {(x, y): 'g' for x in range(-12, 13) for y in range(-2, 4) if (x / 9) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}
I = ink
def him(p, l): return Body(l, p, Canes(l)).px
def looks():
    L = (1, 2, 3); A = [him(Q['stance'], l) for l in L]; B = [him(Q['draw2'], l) for l in L]
    return [row([(f'{n}{l}', cell(64, 52, SHADE, q)) for n, A_ in (('look', A), ('drawn', B)) for l, q in zip(L, A_)]), row([(f'{n}{l} black', cell(64, 52, q, black=True)) for n, A_ in (('look', A), ('drawn', B)) for l, q in zip(L, A_)]),
        row([(f'air{l}' + ' him' * w, cell(64, 52, *([SHADE, him(Q['stance'], l)] if w else []), motes(l, 4))) for w in (0, 1) for l in L])]
def poses(l=2):
    R = []
    for names in ('draw1 draw2 draw3 low loose', 'start wheel skyward palms', 'turn1 turn2 turn3 turn4'):
        A = [(n, him(Q[n], l)) for n in names.split()]; R += [row([(n, cell(68, 54, SHADE, q)) for n, q in A] + [(n + ' black', cell(68, 54, q, black=True)) for n, q in A])]
    return R
def elements():
    L = (1, 2, 3); A = [(f'blow{l}.{k}', cell(92, 62, blow(-70, 80, 30, k, l), at=(44, 54))) for l in L for k in (0, 1, 2)]
    B = [(f'breaker2.{k}', cell(88, 78, breaker(k, 2), at=(46, 70))) for k in range(6)] + [('breaker3.3', cell(88, 78, breaker(3, 3), at=(46, 70)))]
    C = [(f'burst{l}.{k}', cell(62, 56, I(burst(k, 0, l)), at=(24, 28))) for l in L for k in (0, 1, 2)]
    D = [(f'whirl{l}.{k}', cell(68, 52, whirl(l, k), at=(34, 46))) for l, k in ((1, 1), (2, 0), (2, 1), (2, 2), (3, 1))]
    E = [(f'flat2.{k}', cell(80, 30, flat(52, k), at=(60, 22))) for k in (0, 1, 2)] + [(f'turf{k}', cell(48, 36, I(turf(k)), at=(30, 28))) for k in (0, 1, 2, 3)] + [(f'dent{k}', cell(48, 20, dent(k), at=(24, 10))) for k in (0, 1, 2)]
    return [row(q) for q in (A, B, C, D, E)]
def foe(big, k='hurt', i=0, turn_=0, lean=0):
    q = (BANG if big else CRAB)(k)[i].flip(); h = 12 if big else 9
    if lean: q = bend(q, lean)
    if turn_: q = Cell({(x, y - h): v for (x, y), v in rot(Cell({(x, y + h): v for (x, y), v in q.px.items()}), turn_).px.items()})
    return q.px
def key(w, h, x, p, l, back=(), hits=(), foes_=(), floor=()):    # one picture: floor, winds behind, bursts, foes, him, the white of the contact
    return cell(w, h, *floor, SHADE, *[(SHADE, f[1], 0) for f in foes_], *back, *[(I(burst(1, a, l, s)), u, v) for a, s, u, v in hits], *foes_, him(p, l), *[(I(burst(0, 0, 1, .45)), u, v) for _, _, u, v in hits], at=(x, h - 8))
def whip(l): return key(80, 60, 34, Q['whip'], l, [blow(-62, 50, 33, 1, l)], [(0, .8, 25, -16)], [(foe(0), 34, -4)])
def fly(l): return key(116, 60, 66, Q['arrow'], l, [(flat(56, 1, l), 0, -13)], [(0, .8, 29, -12)], [(foe(0), 38, -3)])
def fall(l): return key(100, 88, 46, Q['pulls'], l, [breaker(3, l)], [(60, .9, 32, -26)], [(foe(1), 37, 0)])
def keys_a(l=2):
    back = {(-x, y): c for (x, y), c in foe(0).items()}
    A = [('whip', whip(l)), ('heel', key(80, 60, 50, Q['heel'], l, [blow(-140, -62, 22, 1, l, (3, -16))], [(210, .8, -16, -23)], [(back, -25, -12)])), ('loose', key(92, 60, 36, Q['loose'], l, [(flat(34, 1, l), 6, -18)], [(0, 1, 30, -16)], [(foe(1), 39, 0)])),
         ('low', key(92, 60, 36, Q['low'], l, foes_=[(foe(1, 'walk', 0, 0, -.32), 36, 0)]))]
    B = [('wheel', key(92, 72, 34, Q['wheel'], l, [blow(-74, 62, 38, 1, l, (5, -4))], [(60, .8, 25, -24)], [(foe(1), 36, 0)])), ('skyward', key(84, 84, 36, Q['skyward'], l, [blow(122, 30, 32, 1, l, (1, -8))], [(-70, .8, 16, -40)], [(foe(0, 'hurt', 0, 40), 22, -44)])), ('brow', fall(l))]
    C = [(n + ' wind', key(68, 56, 34, Q[n], l, [whirl(l, 1, s)], floor=[combed(-60, 200, 27, l)])) for n, s in (('turn1', 1), ('turn2', 1), ('turn3', -1), ('turn4', 1))]
    return [row(A), row(B + C)]
def keys_b(l=2):
    return [row([('start', key(64, 48, 32, Q['start'], l, floor=[(dent(1, 13), -2, 1)])), ('bound', key(88, 62, 46, Q['bound'], l, [(flat(34, 1, l), -2, -22)], [(-20, .75, 15, -16)], [(foe(0), 24, -8)], [(I(turf(1, l)), -30, 0)])), ('heels', key(88, 60, 42, Q['heels'], l, [(flat(30, 1, l), -4, -22)], [(10, .9, 18, -16)], [(foe(1), 28, 0)])),
        ('arrow', key(124, 56, 74, Q['arrow'], l, [(flat(62, 1, l), 0, -13)], [(0, .8, 29, -12)], [(foe(0, 'hurt', 0, 60), -30, -22), (foe(0, 'hurt', 0, -40), -50, -12), (foe(0), 38, -3)])), ('tread', key(72, 78, 36, Q['tread'].but(hip=(0, -39), near=(-13, -47), far=(14, -49), feet=((-3, -24), (4, -23))), l, hits=[(90, .8, 1, -22)], foes_=[(foe(1), 1, 0)]))])]
def keys_l(): return [row([(f'{n}{l}', f(l)) for l in (1, 3) for n, f in (('whip', whip), ('arrow', fly), ('pulls', fall))])]      # the same blows at 1 and at 3
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); w = sys.argv[1:] or ['all']; F = dict(lo=looks, po=poses, ka=keys_a, kb=keys_b, kl=keys_l, el=elements)
    for n in w: sheet([r for f in F.values() for r in f()] if n == 'all' else F[n](), 'shapes' if n == 'all' else n)
