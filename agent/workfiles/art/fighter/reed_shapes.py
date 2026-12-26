# reed_shapes.py [lo|la|ka|kb|el|all]: the sheet of shapes, scratch/fighter/reed/<part>.png, all: shapes.png. every row at 1x, then at 5x
from reed_moves import *
from PIL import Image
OUT = os.path.join(ROOT, 'agent/scratch/fighter/reed'); INV = {c: q[:3] for q, c in stage.BACK.items()}
def cell(w, h, *layers, at=None, black=False):         # layers: px, (px, dx, dy); on the game's grass
    c = Show(w, h, False, seed=5); c.sc._close() if False else None; c.run(iter(()), n=1); im = c.sc.frames[0].convert('RGB'); ax, ay = at or (w // 2, h - 8); p = im.load()
    for l in layers:
        q, dx, dy = l if isinstance(l, tuple) else (l, 0, 0)
        for (x, y), ch in q.items():
            X, Y = round(x + dx + ax), round(y + dy + ay)
            if 0 <= X < w and 0 <= Y < h: p[X, Y] = INV['k'] if black else INV[ch]
    return im
def row(ims):
    w, h = sum(i.width + 1 for i in ims), max(i.height for i in ims); a = Image.new('RGB', (w, h), (40, 40, 48)); x = 0
    for i in ims: a.paste(i, (x, 0)); x += i.width + 1
    o = Image.new('RGB', (w * 5, h * 6 + 4), (40, 40, 48)); o.paste(a, (0, 0)); o.paste(a.resize((w * 5, h * 5), 0), (0, h + 2)); return o
def sheet(rows, name):
    o = Image.new('RGB', (max(r.width for r in rows), sum(r.height + 4 for r in rows)), (40, 40, 48)); y = 0
    for r in rows: o.paste(r, (0, y)); y += r.height + 4
    o.save(f'{OUT}/{name}.png'); print(name, o.size)
SHADE = {(x, y): 'g' for x in range(-12, 13) for y in range(-2, 4) if (x / 9) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}
def him(p, l): return Body(l, p, Canes(l)).px
def looks():
    R = []
    for p in (REST, Q['stance']): A = [him(p, l) for l in (1, 2, 3)]; R.append(row([cell(52, 48, SHADE, q) for q in A] + [cell(52, 48, q, black=True) for q in A]))
    return R
def ladder(l=2): A = [him(Q[n], l) for n in 'back3 back2 back1 stance fore1 fore2 fore3'.split()]; return [row([cell(72, 56, SHADE, q) for q in A]), row([cell(72, 56, q, black=True) for q in A])]
I = ink
def elements():
    A = [cell(76, 56, I(blow(-70, 80, 30, k, l)), at=(38, 46)) for l in (1, 2, 3) for k in (0, 1, 2)]
    B = [cell(84, 74, I(breaker(k, 2)), at=(42, 66)) for k in range(6)] + [cell(84, 74, I(breaker(3, 3)), at=(42, 66))]
    C = [cell(62, 56, I(burst(k, 0, l)), at=(24, 28)) for l in (1, 2, 3) for k in (0, 1, 2)]
    D = [cell(72, 40, combed(ph - 135, ph), *map(I, sickle(ph, 2, k)), at=(36, 22)) for ph, k in ((60, 0), (100, 1), (190, 1), (280, 1), (330, 2))] + [cell(72, 40, *map(I, sickle(100, 3, 1)), at=(36, 22))]
    E = [cell(66, 30, I(flat(52, k)), at=(60, 15)) for k in (0, 1, 2, 3)] + [cell(48, 36, I(turf(k)), at=(30, 28)) for k in (0, 1, 2, 3)] + [cell(48, 20, dent(k), at=(24, 10)) for k in (0, 1, 2)]
    return [row(q) for q in (A, B, C, D, E)]
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); w = sys.argv[1:] or ['all']
    if 'lo' in w: sheet(looks(), 'lo')
    if 'la' in w: sheet(ladder(), 'la')
    if 'el' in w: sheet(elements(), 'el')
