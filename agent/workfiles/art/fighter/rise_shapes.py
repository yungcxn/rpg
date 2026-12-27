# rise_shapes.py: the shapes sheet of the style, rows at 1x and below at 5x, cut into shapes_1.png, shapes_2.png ..; prints the box of every cell
from rise_man import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/rise'; INV = {c: q[:3] for q, c in stage.BACK.items()}; I = ink
def cell(w, h, *what, at=None):
    sc = Stage(176, 112).sc; sc.frame(); im = sc.ground.crop((8, 0, 8 + w, h)).convert('RGB'); X, Y = at or (w // 2, h - 8)
    for px in what:
        for (a, b), c in px.items():
            if 0 <= X + a < w and 0 <= Y + b < h: im.putpixel((X + a, Y + b), INV[c])
    return im
def film(fn, w, h, x, y, level, foe=None, more=0, warm=8):     # a short scene shot for real, its last frame. foe: x ahead, big
    c = Stage(w, h); me = Riser(c, x, y, level); f = Foe(c, x + foe[0], y, big=foe[1]) if foe else None; end = []
    def go():
        yield from me.stand(warm); yield from fn(c, me, f); end.append(len(c.sc.frames))
        while True: yield
    return c.film(go(), n=70)[end[0] - 1 + more].convert('RGB')
def black(im):                                       # all that is not grass, black
    p = im.load(); out = cell(im.width, im.height); q = out.load(); G = {INV['l'], INV['g']}; [q.__setitem__((x, y), INV['k']) for x in range(im.width) for y in range(im.height) if p[x, y] not in G]; return out
def alone(name, level, w=60, h=62, x=26, y=54, lift=0): c = Stage(w, h); me = Riser(c, x, y, level); p = me.do(name) if name else me.p; me.p = p; me.gear.t = 4; return cell(w, h, {(a, b - lift): 'k' for a, b in me.man().px}, at=(x, y))
def put(c, fn, x, y, up=0, z=1, inked=True):         # an element on the stage by its age
    t0 = c.t; c.each.append(lambda sc, t: (lambda q: sc.put(Cell(ink(q) if inked else q, True), x() if callable(x) else x, y, lift=up, shadow=False, z=z) if q else None)(fn(t - t0)))
def lie(c, px, x, y): c.lies.append((Cell(px), x, y))
def air(f, x, lift, turn=0): f.grip = True; f.x, f.lift, f.turn, f.stunned = x, lift, turn, 12
def up(c, me, name, load=None, go=0, lift=0, n=3):       # from the load into the blow, held on its last frame
    a = me.do(load or 'load'); me.fire(0, 0); yield from me.play(Key(a, 4)); p = me.do(name); me.fire(0, 0); yield from me.play(Key(p, n, go, 'snap', '', lift)); me.smear = ''
def land(c, me, f, ang=-90, turn=0, far=19, R=None, seed=0):   # the crown round what struck (fist, or the pushed joint), the foe an arm's length on along the blow
    m = me.man(); g = me.gear.tip; q = getattr(m, g[0])[g[1]] if g and (g[0] == 'elbow' and g[3] or g[0] == 'kneeat' and g[1] == 0) else m.handat[1]; x, y, u = me.at(q); a = math.radians(ang)
    air(f, x + math.cos(a) * far, max(1, u - math.sin(a) * far - 9), turn); put(c, lambda k: crown(k + 1, me.level, R, ang, seed), x, me.y, u, z=-.6, inked=False)
S = lambda c, me, z=.4, **k: put(c, lambda t: sweep(me.level, t, **k), lambda: me.x, me.y, me.lift, z=z)
def a_short(c, me, f): yield from up(c, me, 'short', go=4); S(c, me, a=(-10, -3), b=(14, -15), bow=8); land(c, me, f, -50, -12); yield
def a_long(c, me, f): yield from up(c, me, 'long', go=8); S(c, me, a=(-12, -3), b=(22, -21), bow=12); land(c, me, f, -42, -25, seed=2); yield
def a_leap(c, me, f): yield from up(c, me, 'leap', 'short', go=2, lift=18); lie(c, print_(me.level), me.x - 2, me.y); S(c, me, a=(6, 14), b=(8, -28), bow=5); land(c, me, f, -66, 35, seed=3); yield
def a_slide(c, me, f): yield from me.play(Key(me.do('slide'), 5, 12)); c.burst('turf', me.x - 12, me.y, 1, 6, 1.6, 180, 70, lift=1.1, shape='leaf', rest=20, glow=False); yield from me.play(Key(me.do('slide'), 4, 6))
def a_under(c, me, f): yield from up(c, me, 'under', 'slide', go=2); me.fire(0, 0); S(c, me, a=(-9, -1), b=(4, -26), bow=16); land(c, me, f, -90, 180, 20, seed=1); yield
def a_load(c, me, f): yield from me.play(Key(me.do('load'), 6)); yield
def a_great(c, me, f):
    L = me.level; yield from up(c, me, 'great', go=6, lift=(29, 36, 43)[L - 1]); x = me.x - 3; lie(c, print_(L), x, me.y); put(c, lambda k: pillar(k + 3, L), x, me.y, 5, z=-1, inked=False); L == 3 and put(c, lambda k: hung(k), x, me.y, 5, z=-1.2)
    land(c, me, f, -54, 50, 20, seed=4); yield
def a_stands(c, me, f):                              # he is long down again; who falls into it is thrown again
    L = me.level; x = me.x + 32; yield from me.play(Key(me.do('short').but(near=(-12, -12), far=(13, -17)), 4)); lie(c, print_(L), x, me.y); put(c, lambda k: pillar(k + 9, L), x, me.y, 5, z=-1, inked=False); L == 3 and put(c, lambda k: hung(k), x, me.y, 5, z=-1.2); h = (30, 38, 46)[L - 1]; air(f, x + 3, h + 14, 160); put(c, lambda k: crown(k + 1, L, seed=5), x, me.y, h + 3, z=-.6, inked=False); yield; yield
def a_knee(c, me, f): yield from up(c, me, 'knee', go=5); S(c, me, a=(-4, 0), b=(12, -14), bow=9, w=4); land(c, me, f, -40, -15, 20, (8, 9, 11)[me.level - 1], 6); yield
def a_elbow(c, me, f): yield from up(c, me, 'elbow', 'knee', go=5); S(c, me, a=(2, -4), b=(15, -24), bow=9, w=4); land(c, me, f, -52, -35, 20, seed=2); yield
def a_sky(c, me, f):
    L = me.level; yield from up(c, me, 'sky', 'elbow', go=8, lift=(32, 40, 46)[L - 1]); x = me.x - 13; lie(c, print_(L), x, me.y); put(c, lambda k: pillar(k + 3, L, (32, 41, 50)[L - 1]), x, me.y, 4, z=-1, inked=False); L == 3 and put(c, lambda k: hung(k, 54, 3), x, me.y, 4, z=-1.2)
    land(c, me, f, -56, 70, 21, (11, 13, 16)[L - 1], 3); yield
def b_down(c, me, f, far=46):
    L = me.level; yield from me.play(Key(me.do('row').but(far=(9, -30), near=(-13, -12), feet=((-9, 0), (6, -3)), front=None), 5), Key(me.do('down'), 3, 3, 'into')); lie(c, crack(L), me.x + 18, me.y); h = (26, 34, 44)[L - 1]; x = me.x + far + 10; lie(c, crack(L, 9, -1), x, me.y + 1); put(c, lambda k: spout(k + 3, L), x, me.y, 0, z=-.5, inked=False); air(f, x + 1, h + 4, 30); yield; yield
def b_row(c, me, f):
    L = me.level; yield from me.play(Key(me.do('row'), 5)); lie(c, crack(L), me.x + 14, me.y); H = (26, 34, 44)[L - 1]; put(c, lambda k: spout(k + 7, L, H * .5, 1, .45), me.x + 31, me.y + 2, 0, z=1, inked=False); put(c, lambda k: spout(k + 5, L, H * .72), me.x + 52, me.y - 1, 0, z=-.5, inked=False); put(c, lambda k: spout(k + 3, L, H), me.x + 77, me.y, 0, z=-.5, inked=False); air(f, me.x + 78, H + 4, 200); yield; yield
def b_ride(c, me, f):
    L = me.level; H = (24, 30, 38)[L - 1]; yield from up(c, me, 'ride', 'grip', lift=H - 3); lie(c, crack(L, 9), me.x, me.y); put(c, lambda k: spout(k + 4, L, H), me.x, me.y, 0, z=-1, inked=False); land(c, me, f, -60, 45, 20, seed=1); yield
def b_grip(c, me, f): yield from me.play(Key(me.do('grip'), 5)); lie(c, crack(me.level), me.x + 17, me.y); lie(c, crack(me.level, 0, -1), me.x + 40, me.y + 1); c.burst('turf', me.x + 26, me.y, 1, 6, 1, -90, 120, lift=1.4, shape='leaf', rest=20, glow=False); yield; yield
def b_pull(c, me, f):
    L = me.level; yield from me.play(Key(me.do('grip'), 4), Key(me.do('pull'), 4)); x = me.x + 42; H = (20, 26, 34)[L - 1]; lie(c, crack(L, 9, -1), x + 4, me.y + 1)
    for i, d in enumerate((-8, 8, 0)): put(c, lambda k, i=i, d=d: spout(k + i * 3, L, H * (.8, .7, 1)[i]), x + d, me.y + (0, 1, 2)[i], 0, z=-.8 + i * .1, inked=False)
    put(c, lambda k: plate(L), x, me.y, H + 4, z=.5); air(f, x + 1, H + 7); L == 3 and put(c, lambda k: hung(k, 50, 2), x + 2, me.y, 4, z=-1); yield; yield
def key(level=2):
    F = (34, False)
    return ([('short', film(a_short, 72, 56, 20, 48, level, F)), ('long', film(a_long, 88, 60, 22, 52, level, F)), ('leap', film(a_leap, 66, 90, 20, 82, level, F)), ('slide', film(a_slide, 64, 44, 16, 36, level)), ('under', film(a_under, 54, 70, 26, 62, level, F))],
        [('load', film(a_load, 48, 50, 24, 42, level)), ('great', film(a_great, 84, 112, 24, 104, level, F)), ('stands', film(a_stands, 80, 86, 20, 78, level, F))],
        [('knee', film(a_knee, 74, 56, 20, 48, level, F)), ('elbow', film(a_elbow, 76, 64, 20, 56, level, F)), ('sky', film(a_sky, 94, 112, 24, 104, level, F))],
        [('down', film(b_down, 96, 66, 20, 58, level, F)), ('row', film(b_row, 118, 66, 18, 58, level, F))],
        [('ride', film(b_ride, 70, 100, 28, 92, level, F)), ('grip', film(b_grip, 72, 46, 20, 38, level)), ('pull', film(b_pull, 90, 66, 24, 58, level, F))])
def look(l): return film(lambda c, me, f: (yield from me.stand(12)), 60, 56, 26, 48, l, warm=20)
def motes(l): c = Stage(60, 56); me = Riser(c, 26, 48, l); me.hidden = True; return c.film(me.stand(99), n=61)[-1].convert('RGB')
def table():
    n = lambda pre, ims: [(f'{pre}{i}', im) for i, im in enumerate(ims, 1)]; nn = lambda pre, q: [(pre + a, im) for a, im in q]
    R = [n('look_', [look(l) for l in (1, 2, 3)]), n('look_black_', [alone(None, l, 60, 56, 26, 48) for l in (1, 2, 3)]) + n('motes_', [motes(l) for l in (1, 2, 3)])]
    for q in key(2): R += [nn('', q), nn('black_', [(a, black(im)) for a, im in q])]
    R += [[(f'man_{a}', alone(a, 1, 54, 62, 24, 50)) for a in Q]]
    for l in (1, 3): R += [nn(f'big{l}_', [('great', film(a_great, 90, 112, 28, 104, l, (34, False))), ('sky', film(a_sky, 98, 112, 28, 104, l, (34, False))), ('row', film(b_row, 118, 78, 18, 70, l, (34, False))), ('pull', film(b_pull, 90, 78, 24, 70, l, (34, False)))])]
    R += [[(f'torch_{l}_{i}', cell(24, 34, I(torch(t, l, h)), at=(12, 26))) for l in (2, 3) for i, (t, h) in enumerate(((1, 6), (4, 14), (7, 17), (9, 8)), 1)]]
    for l in (1, 2, 3):
        H = (30, 38, 46)[l - 1]; h = H + 26; R += [[(f'pillar_{l}_{i}', cell(38, h, {(x, y): 'g' for x in range(-7, 8) for y in range(4, 7) if x * x / 50 + (y - 5) ** 2 / 2 < 1}, {**(I(hung(t)) if l == 3 and i > 1 else {}), **pillar(t, l, H * k, e)}, at=(19, h - 10))) for i, (t, k, e) in enumerate(((1, .5, 0), (4, 1, 0), (12, 1, .3), (16, 1, .7)), 1)] + [(f'spout_{l}_{i}', cell(38, h, spout(t, l, None, k, e), at=(19, h - 8))) for i, (t, k, e) in enumerate(((1, .4, 0), (4, 1, 0), (9, 1, .5)), 1)]]
    R += [[(f'crown_{l}_{i}', cell(40, 34, crown(t, l), at=(20, 26))) for t, i in ((0, 1), (1, 2), (3, 3))] for l in (1, 2, 3)]
    R += [[(f'crack_{l}', cell(50, 16, crack(l), at=(15, 7))) for l in (1, 2, 3)] + [(f'print_{l}', cell(40, 14, print_(l), at=(20, 8))) for l in (1, 2, 3)], [(f'plate_{l}', cell(40, 24, I(plate(l)), at=(20, 8))) for l in (1,)] + [(f'sweep_{l}', cell(50, 36, I(sweep(l, 0)), at=(24, 26))) for l in (1, 2, 3)]]
    out = []
    for r in R:                                      # no row wider than 299 px: 5x stays under 1500
        w = 400
        for name, im in r:
            if w + im.width > 299: out.append([]); w = 0
            out[-1].append((name, im)); w += im.width + 1
    return out
def sheets(rows, k=5, top=2480):
    pages = []; y = top
    for r in rows:
        h = max(im.height for _, im in r); need = h * (k + 1) + 12
        if y + need > top: pages.append([]); y = 0
        pages[-1].append((y, r)); y += need
    for f in os.listdir(OUT): os.remove(f'{OUT}/{f}') if f.startswith('shapes_') else None
    for n, pg in enumerate(pages, 1):
        y, r = pg[-1]; o = Image.new('RGB', (1495, y + max(im.height for _, im in r) * (k + 1) + 6), (40, 40, 48))
        for y, r in pg:
            x = 0; h = max(im.height for _, im in r)
            for name, im in r: o.paste(im, (x, y)); o.paste(im.resize((im.width * k, im.height * k), 0), (x * k, y + h + 3)); print(f'{n} {name} {x * k} {y + h + 3} {(x + im.width) * k} {y + h + 3 + im.height * k}'); x += im.width + 1
        o.save(f'{OUT}/shapes_{n}.png'); print('page', n, o.size, file=sys.stderr)
if __name__ == '__main__': sheets(table())
