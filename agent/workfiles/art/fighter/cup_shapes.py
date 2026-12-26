# cup_shapes.py: step 1's sheet, scratch/fighter/cup/shapes.png: looks, silhouettes, the lean, key poses, elements, at 1x and 5x on the game's grass
from cup import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/cup'
def sheet(w, h, *things):                           # (kind, px, x, y, lift): 'flat' on the ground or 'put'
    if w > 200:
        o = Image.new('RGB', (w, h)); [o.paste(sheet(min(200, w - a), h, *[(k, p, x - a, y) for k, p, x, y in things]), (a, 0)) for a in range(0, w, 200)]; return o
    c = Stage(w, h)
    def d(sc, t):
        for z, (kind, px, x, y) in enumerate(things):
            if kind == 'flat': sc.flat(Cell(px, True), x, y)
            elif kind == 'black': sc.put(Cell({q: 'k' for q in px}, True), x, y, shadow=False, z=z)
            else: sc.put(Cell(px, True), x, y + z * .001, shadow=False, z=z)
    c.each.append(d); return c.film(n=1)[0].convert('RGB')
SH = {(x, y): 'g' for x in range(-10, 11) for y in range(-2, 4) if (x / 9) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}
def tail(level, m, wind=0):                         # his cloth hangs from the knot in the world, whatever he leans; wind: px back a joint
    x, y = m.knot; return [[(x, y)] + [(x - 1 - wind * i, min(-1, y + 4 * i)) for i in (1, 2, 3)]] if level == 2 else [[(x, y)] + [(x - 4 * i, y - 2 + (i > 2)) for i in (1, 2, 3, 4)], [(x, y)] + [(x - 4 * i, y + 2 + i) for i in (1, 2, 3)]] if level == 3 else None
def him(level, pose, x, y, foot=None, wind=0, **k):  # foot: that foot is set on x, y
    g = Vessel(level, **k); m = Man(level, pose, g); m = Man(level, pose, g, tail(level, m, wind)) if pose.roll else m; dx, dy = plant(pose, foot) if foot is not None else (0, 0)
    return m, [('flat', SH, x + dx, y), ('put', move(m.px, dx, dy), x, y)]
def looks(black=False):
    out = []
    for i, l in enumerate((1, 2, 3)):
        for j, v in enumerate(('right', 'down', 'up')):
            m, q = him(l, Pose(view=v), 30 + (i * 3 + j) * 46, 40)
            out += [('black', q[1][1], q[1][2], 40)] if black else q
    return sheet(430, 50, *out)
def lean():
    out = []
    for i, n in enumerate(('lean0', 'lean1', 'lean2', 'lean3')): out += him(2, Q[n], 30 + i * 58, 44, (None, 0, 0, 1)[i], hang=(0, 4, 0, 6)[i], cord=(6, 6, 5, 3)[i])[1]
    return sheet(250, 54, *out)
def rows():
    return [looks(), looks(True), lean(), scenes('a'), scenes('b'), *[elements(i) for i in (1, 2, 3, 6, 4, 5)]]
KEYS = (('shoulder', 0, dict(hang=75)), ('elbow', 0, dict(hang=62, cord=9)), ('back', 1, dict(hang=150)), ('fall', None, dict(hang=170)), ('gulp', 0, dict(hang=197, cord=2, open=True)), ('spit', 0, dict(hang=None, full=True)), ('slide', None, dict(gone=True)))
def keys_():
    out = []
    for i, (n, f, k) in enumerate(KEYS): out += him(2, Q[n], 34 + i * 58, 48, f, 1, **k)[1]
    return sheet(420, 58, *out)
def hurt(big=False): q = (BANG if big else CRAB)('hurt')[0]; return q.flip().px
def scenes(which):                                  # the key poses as they will be seen: the way behind him, the foe, where it lands
    out = []
    def put(px, x, y): out.append(('put', px, x, y))
    if which == 'a':
        x, y = 40, 74; put(ink(wash(-34, 26, 28, 1)), x, y); m, q = him(2, Q['shoulder'], x, y, 0, 2, hang=75); put(ink(splash(1, -8, 2, .8)), x + 33, y - 15); put(hurt(), x + 40, y - 3); out += q
        x = 136; put(ink(wash(-14, 60, 29, 1)), x, y); m, q = him(2, Q['back'], x, y, 1, 2, hang=150); put(ink(splash(1, 20, 2, .9)), x + 36, y - 10); put(hurt(), x + 44, y - 1); out += q
        x = 230; out.append(('flat', dent(1, 22), x + 16, y + 1)); put(ink(wash(10, 82, 34, 1)), x - 4, y); put(ink(splash(1, -40, 2, 1.1)), x + 38, y - 6); put(rot(Cell(hurt()), 60).px, x + 52, y - 12); out += him(2, Q['fall'], x + 14, y, None, 3, hang=170)[1]
        x = 334; u, v = coil(1); m, q = him(2, Q['risen'], x, y - 22, None, 0, gone=False); out.append(('flat', SH, x, y)); put(ink(u), x, y); put(rot(Cell(hurt()), 120).px, x + 15, y - 56); put(q[1][1], x, y - 20); put(ink(v), x, y)
    else:
        x, y = 36, 74; out += him(2, Q['gulp'], x, y, 0, 0, hang=197, cord=2, open=True)[1]
        x = 110; m, q = him(2, Q['spit'], x, y, 0, 2, full=True); dx, dy = plant(Q['spit'], 0); h = m.handat[0]; put(hurt(), x + 60, y); put(ink(breaker(1)), x + round(h[0] + dx) + 3, y + round(h[1] + dy) - 1); out += q
        x = 254; f, u = puddle(1); out.append(('flat', f, x, y + 1)); [put(q, x + a, y + 1 + b) for a, b, q in u if b < 0]; out += him(2, Q['slide'], x + 6, y, None, 2, gone=True)[1]; [put(q, x + a, y + 3 + b) for a, b, q in u if b >= 0]; put(ink(splash(1, -20, 1, .7)), x + 30, y - 7); put(hurt(), x + 40, y - 2)
    return sheet(380, 86, *out)
def elements(part):                                 # each alone: birth, peak, end
    out = []; x = 26
    if part == 1:
        for l in (1, 2, 3):
            for k in (0, 1, 2): out.append(('put', ink(wash((-14, -34, -30)[k], (14, 44, 50)[k], 26, k, l)), x, 48)); x += 46
    if part == 2:
        for l in (1, 2, 3):
            for k in (0, 1, 2): out.append(('put', ink(splash(k, -10, l, (.7, .9, 1.1)[l - 1])), x, 32)); x += 46
    if part == 3:
        for l in (2, 3):
            for k in (0, 1, 2): out.append(('put', ink(breaker(k, l)), x - 18, 52)); x += 60
    if part == 4:
        for l in (2, 3):
            for k in (0, 1, 2): f, u = puddle(k, l); out += [('flat', f, x + 4, 42)] + [('put', q, x + 4 + a, 42 + b) for a, b, q in u]; x += 58
    if part == 6:
        for l in (1, 2, 3):
            for k in (0, 1, 2): u, v = coil(k, l); out += [('put', ink(u), x, 52), ('put', ink(v), x, 52)]; x += 46
    if part == 5:
        for l in (1, 2, 3): out.append(('put', shards(1, l), x, 40)); x += 46
        out.append(('put', shards(2), x, 40)); x += 56
        for k in (0, 1, 2): out.append(('flat', dent(k), x, 40)); x += 46
    return sheet(430, 62, *out)
if __name__ == '__main__':
    A = rows()
    for i, a in enumerate(A): a.save(f'{OUT}/row{i}.png'); a.resize((a.width * 4, a.height * 4), 0).save(f'{OUT}/row{i}_big.png')
