# round_shapes.py: the shapes sheet of the round hands; prints the box of every cell
from round_man import *
from round_band import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/round'; INV = {c: q[:3] for q, c in stage.BACK.items()}; BOX = []
def cell(name, w, h, *what, at=None):
    sc = Stage(w + 20, h + 20).sc; sc.frame(); im = sc.ground.crop((8, 10, 8 + w, 10 + h)).convert('RGB'); X, Y = at or (w // 2, h - 8)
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
    o.save(f'{OUT}/{out}.png'); return o
def shade(r=10): return {(a, b): 'g' for a in range(-14, 15) for b in range(-2, 4) if (a / r) ** 2 + ((b - .5) / 2.6) ** 2 <= 1}
def foe(big=False, kind='hurt', i=0, turn=0, flip=True, sq=1, lean=0):
    c = (BANG if big else CRAB)(kind)[i]; c = c.flip() if flip else c; c = squash(c, 2 - sq, sq) if sq != 1 else c; c = bend(c, lean) if lean else c; h = 12 if big else 9
    return {(x, y - h): v for (x, y), v in rot(Cell({(x, y + h): v for (x, y), v in c.px.items()}), turn).px.items()} if turn else dict(c.px)
class Pic:
    def __init__(s, level=2): s.l, s.q, s.who = level, [], []
    def put(s, px, x=0, y=0, who=False): s.q.append((px, x, y)); s.who.append((px, x, y)) if who else None; return s
    def man(s, pose, x=0, y=0): s.m = Round(s.l, S[pose] if isinstance(pose, str) else pose); s.put(shade(13), x, 0); return s.put(s.m.px, x, y, True)
    def foe(s, x, y=0, lift=0, big=False, **k): s.put(shade(9), x, y); return s.put(foe(big, **k), x, y - lift, True)
    def cell(s, name, w, h, at): return cell(name, w, h, *s.q, at=at)
    def black(s, name, w, h, at): return cell(name, w, h, *[({p: 'k' for p in px}, x, y) for px, x, y in s.who], at=at)
def flow(l, pts, w, seed=0, **k):                    # the band as this style wears it; at 3 it carries what it tore out
    K = dict(tail=.5, split=5, head=.3, lip=-1, slits=5, peel=2); K.update(k); f = (.62, 1, 1.05)[l - 1]
    if l == 3 and 'load' not in K: K['load'] = ((.38, 0, 'leaf', 2), (.62, .1, 'stone', 3), (.8, .3, 'leaf', 2))
    return band(l, pts, w[0] * f, w[1] * f, seed, **K)
def strand(l, a, b, sag=3, seed=0, wide=6, **k):   # what sticks: a sheet from his palm (b) to the foe (a), wide and torn open where it holds on
    x, y = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + sag; K = dict(tail=.75, split=4, slits=3, peel=1, head=.12, lip=1, load=()); K.update(k); return flow(l, [a, (x, y), b], (wide, 2.2), seed, **K)
def look(l):
    p = Pic(l)
    if l == 3: p.put(flow(3, [(34, -6), (20, -11), (0, -13), (-22, -10), (-34, -2), (-37, -12), (-31, -20)], (1, 6), 13, tail=.4, load=((.62, .1, 'stone', 2.6), (.8, -.3, 'leaf', 2))), who=True)
    return p.put(flow(l, [(-32, -1), (-14, 9), (8, 10), (27, 4), (34, -7), (29, -19)], (2, 7), (12, 3, 12)[l - 1], tail=.55, head=.34), who=True).man('stand')
INCH = {1: [(-10, 17, 3.6, 6), (42, 11, 3.2, 4), (-62, 12, 3.2, 5), (165, 5, 2.6, 2)], 2: [(-14, 24, 4, 9), (28, 17, 4, 7), (-56, 16, 4, 7), (78, 10, 3.4, 4), (170, 7, 3, 3)],
    3: [(-8, 29, 4, 11), (26, 19, 3.6, 8), (-42, 22, 3.8, 9), (62, 15, 3.4, 6), (-84, 13, 3.4, 6), (112, 8, 3, 3), (180, 8, 3, 3)]}
def push(l=2): return Pic(l).man('push').foe(62, 0, 7, turn=12).put(flow(l, [(27, -20), (31, -8), (43, 2), (60, 4), (78, 0), (84, -7)], (1.2, 5.5), 4, tail=.35, head=.4, slits=4, load=()))
def turned(l=2):
    p = Pic(l).man('turned').foe(-54, 0, 17, turn=-24, flip=False); return p.put(flow(l, [(56, -12), (42, 4), (14, 12), (-16, 12), (-40, 6), (-58, -3), (-66, -14)], (1, 6.5), (4, 6, 9)[l - 1], tail=.6, head=.36, lip=1))
def dart(at): return ink({(x + at[0], y + at[1]): c for y, r in enumerate(('rrr........nb....', '.rrr.......nbbb..', '..rbbbbbbbbbbyyyW', '.rww.......nnbb..', 'rww........nn....')) for x, c in enumerate(r) if c != '.'})      # what was shot at him: a bolt of iron, red at its tail
def shotback(l=2):
    p = Pic(l).put(flow(l, [(52, -20), (28, -17), (0, -15), (-20, -13)], (.6, 3.5), 3, tail=.7, head=.1, lip=1, load=())); p.man('back')
    return p.put(flow(l, [(-24, -13), (-34, -5), (-26, 6), (0, 12), (30, 8), (54, 1), (68, -5), (76, -14)], (3, 6), 7, tail=.08, head=.4, lip=-1, slits=6)).put(dart((76, -24)), who=True)
def shove(l=2):
    p = Pic(l); X = (62, 82, 98)[l - 1]; p.man('shove'); K = [(-22, 1), (-10, 9), (12, 11), (X * .6, 7), (X - 10, 0), (X, -13), (X - 5, -26)][:7 if l > 1 else 6]
    if l == 3: p.put(flow(3, [(24, 3), (50, -2), (72, -8), (82, -22), (76, -34)], (1, 7), 8, tail=.5, head=.4, load=((.6, 0, 'stone', 3), (.8, 0, 'leaf', 2))))
    p.put(flow(l, K, (1.5, (6, 9, 10)[l - 1]), (4, 5, 4)[l - 1], tail=.45, head=.32, split=6, slits=7, peel=3, **({} if l < 3 else dict(load=((.35, 0, 'leaf', 2), (.55, .2, 'stone', 4), (.7, -.4, 'stone', 2.6), (.75, .5, 'leaf', 2), (.9, 0, 'stone', 3))))))
    for i in range(l): p.foe(X + (21, 24, 45)[i], (0, -8, 6)[i], (3 if l == 1 else 9, 36, 25)[i], turn=(18, -50, 120)[i])
    return p
def lay(l=2): return Pic(l).man('lay').foe(50, kind='walk').put(strand(l, (48, -7), (26, -19), 0, 4))
def lead(l=2):
    p = Pic(l).put(flow(l, [(44, -2), (30, 12), (6, 18), (-20, 20), (-46, 17), (-62, 7)], (1, 6), 9, tail=.6, slits=4, head=.35)); p.man('lead'); return p.foe(-42, 12, turn=-12, flip=False).put(strand(l, (-42, 2), (-23, -20), 2, 2))
def down(l=2):
    p = Pic(l).put(flow(l, [(8, -37), (28, -36), (46, -28), (54, -13), (50, 0)], (1, 6.5), 8, tail=.5, lip=1)); return p.man('down').foe(38, 1, sq=.62)
def inch(l=2):
    p = Pic(l).man('inch').foe(92, 0, 15, turn=65).put(strand(l, (86, -20), (62 + l * 2, -19), -2, 5, 5)); return p.put(whirl(INCH[l], l), 33, -18)
def draw(l=2):
    p = Pic(l).put(flow(l, [(98, -5), (86, 3), (70, 5), (48, 2)], (1, 5), 5, tail=.7, slits=3, head=.1, load=())); return p.man('draw').foe(50, turn=-14).put(strand(l, (47, -9), (24, -16), 2, 4, 6))
def out(l=2): return Pic(l).man('out').foe(80, 0, 5, turn=100).put(strand(l, (68, -10), (30, -14), 0, 7, 10, split=6, tail=.8, slits=5, peel=2))
def big(l=2): return Pic(l).man('turned').foe(-54, 0, big=True, flip=True, lean=-.5).put(flow(l, [(56, -10), (42, 5), (14, 13), (-14, 14), (-36, 9), (-50, 5)], (1, 6), 11, tail=.6))
def ringed(l=2):
    p = Pic(l); p.put(flow(l, [(42, 2), (36, -10), (14, -18), (-14, -18), (-36, -9), (-44, 4)], (1, 7), 11)).foe(-46, -20, 4, turn=20); p.man('lead'); return p.put(flow(l, [(-46, 4), (-32, 17), (-4, 21), (26, 17), (42, 6), (46, -8)], (1, 8), 3)).foe(44, 14, 6, turn=-30)
PATH = [(-32, -1), (-14, 9), (8, 10), (27, 4), (34, -7), (29, -19)]
def kept(n):                                        # how many he has turned is how many bands go round him, each further out
    p = Pic(2)
    if n > 1: p.put(flow(2, [(36, -7), (20, -12), (0, -14), (-24, -11), (-37, -3), (-39, -14)], (1, 5.5), 14, tail=.4), who=True)
    p.man('stand'); p.put(flow(2, PATH, (2, 7) if n else (1, 3.4), 3, **(dict(tail=.55, head=.34) if n else dict(slits=3, peel=1, tail=.8, head=.5))), who=True)
    if n > 2: p.put(flow(2, [(-46, -6), (-34, 10), (-8, 19), (22, 18), (45, 6), (52, -12)], (1.5, 6), 6, tail=.6, head=.4), who=True)
    return p
def one(name, w, h, at, *px): return cell(name, w, h, *px, at=at)
def cycle(l):                                       # the band born, whole, going: it tears along its way and lies down again in the furrow it came from
    F = (40, 26); R = ring(l, 1, 27, a0=20); z = (12, 3, 12)[l - 1]
    return [one(f'band{l}_birth', 82, 44, F, R, flow(l, PATH[:4], (.8, 3), z, tail=.7, slits=2, peel=1, load=())), one(f'band{l}_peak', 82, 44, F, flow(l, PATH, (2, 7), z, tail=.55, head=.34)),
            one(f'band{l}_end', 82, 44, F, R, flow(l, PATH, (1, 4.6), z + 1, tail=.98, head=.75, slits=12, peel=3, load=() if l < 3 else ((.4, .2, 'leaf', 2), (.8, .8, 'leaf', 1))))]
def bits(l):
    A = (30, 26); S1 = [(-14, 3), (14, -9)]
    return [one(f'sheet{l}_birth', 44, 40, (22, 24), strand(l, (2, 0), (14, -9), 1, 3, 3)), one(f'sheet{l}_peak', 44, 40, (22, 24), strand(l, *S1, 1, 4, 7)), one(f'sheet{l}_end', 44, 40, (22, 24), strand(l, (-16, 6), (-3, -1), 1, 4, 5, head=.6), strand(l, (17, -12), (8, -8), -1, 5, 3, head=.6)),
            one(f'burst{l}_birth', 34, 40, (14, 22), whirl([(-14, 11, 3, 4), (40, 8, 3, 3), (-80, 7, 3, 3)], l)), one(f'burst{l}_peak', 56, 48, (18, 24), whirl(INCH[l], l)), one(f'burst{l}_end', 56, 48, (18, 24), torn_(l)), one(f'motes{l}', 60, 48, (30, 40), motes(l, 9, 4))]

def torn_(l):                                       # the burst going: its wedges have left the middle, bent, thin, no two as long
    q = {}
    for a, n, w, b in INCH[l][:5]: t = math.radians(a); u, v = math.cos(t), math.sin(t); q.update(band(l, [(u * n * k - v * b * k * k, v * n * k + u * b * k * k) for k in (.55, .8, 1.05, 1.3)], .6, w * .55, round(a) % 9, tail=.5, split=2, slits=0, peel=0, head=.3))
    return q
def ground(l): return [one(f'print{l}_{n}', 80, 40, (40, 18), q) for n, q in (('birth', ring(l, 1, 27, a0=20, open_=230)), ('peak', ring(l, 1, 27, a0=20)))]
def rows():
    F = (42, 48); L = [look(l) for l in (1, 2, 3)]; W = {'push': (114, 66, (28, 48)), 'turned': (142, 72, (82, 50)), 'shotback': (138, 72, (42, 46)), 'lay': (100, 64, (28, 50)), 'lead': (118, 80, (68, 50)), 'down': (92, 64, (28, 50)), 'inch': (134, 64, (28, 50)), 'draw': (130, 66, (28, 50)), 'out': (118, 66, (28, 50)), 'big': (150, 72, (80, 50))}
    f = lambda n, l=2, w=None: (lambda b: globals()[n](l).cell(f'{n}{l}', *b))(w or W[n]); b = lambda n, l=2: globals()[n](l).black(f'{n}{l}_black', *W[n]); X = {1: (136, 92, (32, 70)), 2: (152, 92, (30, 70)), 3: (186, 92, (30, 70))}
    return [[[p.cell(f'look{p.l}', 86, 66, F) for p in L] + [p.black(f'look{p.l}_black', 86, 66, F) for p in L[:1]], [p.black(f'look{p.l}_black', 86, 66, F) for p in L[1:]] + [Pic(p.l).man('stand').black(f'man{p.l}_black', 60, 66, (28, 48)) for p in L], [kept(n).cell(f'turned_{n}', 100, 72, (45, 48)) for n in range(4)]],
            [[f('push'), f('turned'), f('shotback')], [b('push'), b('turned'), b('shotback')], [f('shove', 1, X[1]), f('shove', 2, X[2])], [f('shove', 3, X[3]), shove(3).black('shove3_black', *X[3])]],
            [[f('turned', 1), f('turned', 3), big().black('big2_black', 100, 72, (76, 50))], [f('lay'), f('lead'), f('down')], [f('inch'), f('inch', 1), f('inch', 3)], [f('draw'), f('out'), f('big')]],
            [[b('lay'), b('lead'), b('down')], [b('inch'), b('draw'), b('out')], [ringed(l).cell(f'ringed{l}', 122, 84, (60, 50)) for l in (1, 2, 3)]],
            [cycle(1)] , [cycle(2)], [cycle(3)], [bits(1)], [bits(2)], [bits(3)], [ground(1) + ground(2)[1:] + ground(3)[1:]]]
if __name__ == '__main__':
    P_ = rows(); el = [r for q in P_[4:] for r in q]; PAGES = P_[:4] + [el]; whole = []
    for i, q in enumerate(PAGES, 1): o = sheet(q, f'page_{i}'); print(f'page_{i}', o.size, *(' '.join(map(str, x)) for x in BOX), sep=' | ')
    for q in PAGES: whole += q
    o = sheet(whole, 'shapes'); open(f'{OUT}/boxes.txt', 'w').write('\n'.join(' '.join(map(str, x)) for x in BOX) + '\n'); print(o.size)
