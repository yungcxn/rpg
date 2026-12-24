# build.py <set> [<scene regex>] [look <f1,f2,.. or a:b:step> [cols] [x,y,w,h]] | <set> rest | <set> check | <set> cover: the clips every set shows, the same for all.
# clips go to agent/scratch/player/<set>/<scene>.png (a strip of 176x100 frames, 33 ms each); look enlarges chosen frames into <set>/look.png
import importlib, os, re, sys
from concurrent.futures import ProcessPoolExecutor
from him import *
ROOT_ = os.path.abspath(os.path.join(HOME, *['..'] * 5)); S_ = f'{ROOT_}/agent/scratch/player'
XS = (20, 54, 88, 122, 156)
def five(c, S, y=62, dir='down'): return [Man(c, S, l, XS[l - 1], y, dir) for l in (1, 2, 3, 4, 5)]
def line(S, night=False):                            # all five at rest, turned through the four sides
    c = Field(night=night); M = five(c, S)
    for i, m in enumerate(M): m.phase0 = i * 7
    def turn(m):
        for d, n in (('down', 52), ('right', 40), ('up', 40), ('left', 40), ('down', 7)): yield from m.stand(n, d)
    return c.film(*[turn(m) for m in M], n=180)
def night(S): return line(S, True)
def gait(S):                                         # all five side by side, the ground runs: walk and run right, then down, then up
    c = Field(); M = five(c, S, 60, 'right')
    def script():
        for d, run, n in (('right', False, 36), ('right', True, 48), ('down', False, 24), ('down', True, 36), ('up', True, 35)):
            v = 3.5 if run else 2; dx, dy = {'right': (v, 0), 'down': (0, v), 'up': (0, -v)}[d]; k0 = 5 if run else 4
            for k in range(n):
                c.run_ground(dx, dy)
                for m in M:
                    m.dir, m.act, m.i = d, 'run' if run else 'walk', k * k0 // 12 % 6; m.last = (m.x - dx, m.y - dy)
                    if k * k0 % 36 < k0: m.tell('step', run)
                yield
    return c.film(script(), n=180)
def fight(S, level):                                 # the same fight for every level: runs in, three lights, a roll through, heavy and heavy, stands
    c = Field(); m = Man(c, S, level, 18, 62); a, b = Foe(c, 86, 62), Foe(c, 150, 66); a.way = lambda: (m.x + 14, m.y) if a.x - m.x > 17 else None; b.way = lambda: (m.x + 15, m.y + 1) if c.t > 60 and abs(b.x - m.x) > 18 else None
    def go():
        yield from m.stand(8, 'right'); yield from m.go(42, 0, True); yield from m.strike('l1'); yield from m.strike('l2'); yield from m.strike('l3', last=True, up=2.4, vx=2)
        yield from m.stand(4); yield from m.roll(30, 14); m.dir = 'right' if b.x > m.x else 'left'; yield from m.stand(5); yield from m.strike('heavy', vx=1.6); yield from m.strike('heavy2', last=True, vx=2.6, up=2); yield from m.stand(12); yield from m.stand(30, 'down')
    return c.film(go(), n=190)
def climb(S):                                        # one man, level by level: rise(c, h, level) of the set plays the change (it calls h.set_level itself)
    c = Field(); m = Man(c, S, 1, 88, 66, 'down'); end = []
    def go():
        yield from m.stand(20)
        for l in (2, 3, 4, 5): yield from S.rise(c, m, l); m.level == l or m.set_level(l); yield from m.stand(24, 'down')
        yield from m.stand(10, 'right'); yield from m.stand(10, 'up'); yield from m.stand(16, 'left'); m.dir = 'down'; end.append(c.t)
    return c.film(go(), n=320)[:end[0]]          # as long as his script is, so his last turn is in it
def scenes(S):
    return {'line': line, 'gait': gait, **{f'fight_{l}': (lambda S, l=l: fight(S, l)) for l in (1, 2, 3, 4, 5)}, 'climb': climb, 'night': night, **{f'passive_{n}': (lambda S, f=f: f()) for n, f in getattr(S, 'PASSIVES', {}).items()}}
def one(job):
    name, n = job; S = importlib.import_module(name); fr = keys.under(scenes(S)[n](S), {c: q[:3] for q, c in BACK.items()}); d = f'{S_}/{name}'; os.makedirs(d, exist_ok=True); w, h = fr[0].size; cols = 80; o = Image.new('RGB', (w * min(cols, len(fr)), h * -(-len(fr) // cols)))
    [o.paste(f, (i % cols * w, i // cols * h)) for i, f in enumerate(fr)]; o.save(f'{d}/{n}.png'); open(f'{d}/{n}.txt', 'w').write(f'{len(fr)} {w} {h} {cols}\n'); return f'{n} {len(fr)}'
def frames_of(name, n):
    q, w, h, cols = map(int, open(f'{S_}/{name}/{n}.txt').read().split()); im = Image.open(f'{S_}/{name}/{n}.png').convert('RGB'); return [im.crop((i % cols * w, i // cols * h, i % cols * w + w, i // cols * h + h)) for i in range(q)]
def sheet(ims, path, cols, pad=(255, 0, 255)):
    w, h = ims[0].size; k = max(1, 1500 // (cols * (w + 1))); o = Image.new('RGB', (cols * (w + 1), -(-len(ims) // cols) * (h + 1)), pad); [o.paste(i, (j % cols * (w + 1), j // cols * (h + 1))) for j, i in enumerate(ims)]; o.resize((o.width * k, o.height * k), 0).save(path); print(f'{len(ims)} frames at {k}x -> {path}')
class Still:                                         # a man without a stage, worn in for some frames so that hanging things hang
    def __new__(cls, S, level, act, dir, i):
        c = Field(w=64, h=64); m = Man(c, S, level, 32, 48, dir); m.act = act
        for t in range(14): m.last = (m.x, m.y); m.t = t; m.i = i; q = m.look()
        return q
def cover(name):                                     # every set of strips he has, worn at level 5 (and 3): does the dress hold in every pose
    S = importlib.import_module(name); ims = []
    for act, T in STRIPS.items():
        for d in ('down', 'right', 'up'):
            for i in range(T[d][2]):
                q = Still(S, 5, act, d, i); im = Image.new('RGB', (56, 48), RGB['l']); [im.putpixel((x + 28, y + 42), RGB[c]) for (x, y), c in q.all().items() if 0 <= x + 28 < 56 and 0 <= y + 42 < 48]; ims.append(im)
    n = 12
    for p in range(0, len(ims), n * 8): sheet(ims[p:p + n * 8], f'{S_}/{name}/cover_{p // (n * 8) + 1}.png', n)
OLD = ('hood', 'iron', 'summer', 'pelt', 'ember', 'road'); HEAD = 15   # round 1 was bigger; from round 2 on he stays small (the user 2026-12-24)
LOW, HIGH = .24, (.45, .45, .6, 1)                                 # a step's changed share: ember's .14 to .21 were too light for the user, hood's .5 to .7 another man
def rest(name):                                      # the five at rest as he stands in the grass, a row a side: rest.png at 6x, rest_1x.png as in the game
    S = importlib.import_module(name); o = Image.new('RGB', (5 * 32, 4 * 36), RGB['l']); p = o.load()
    for r, d in enumerate(('down', 'right', 'up', 'left')):
        for l in (1, 2, 3, 4, 5):
            px = Still(S, l, 'idle', d, 0).all(); [p.__setitem__((l * 32 - 16 + a, r * 36 + 31), RGB['g']) for a in range(-6, 7)]
            for (x, y), c in px.items():
                if 0 <= l * 32 - 16 + x < 160 and 0 <= r * 36 + 31 + y < 144: p[l * 32 - 16 + x, r * 36 + 31 + y] = RGB[c]
    os.makedirs(f'{S_}/{name}', exist_ok=True); o.save(f'{S_}/{name}/rest_1x.png'); o.resize((960, 864), 0).save(f'{S_}/{name}/rest.png'); print(f'{S_}/{name}/rest.png')
def check(name):                                     # numbers, faults only: palette, face, outline, one body, each level a step
    S = importlib.import_module(name); bad = 0; black = []; W, H = (26, 30) if name in OLD else (20, 25)
    for d in ('down', 'right', 'up', 'left'):
        A = {l: Still(S, l, 'idle', d, 0).all() for l in (1, 2, 3, 4, 5)}; F = frame('idle', d, 0); black += [A[l] for l in A]
        for l, px in A.items():
            wrong = {c for c in px.values() if c not in RGB}; open_ = [q for q, c in px.items() if c != 'k' and F.px.get(q) != c and any((q[0] + a, q[1] + b) not in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]; eyes = [q for q, c in F.px.items() if c == 'W' and px.get(q) != 'W']
            todo = set(px); n = 0
            while todo:
                st = [todo.pop()]; n += 1
                while st:
                    x, y = st.pop()
                    for q in [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]:
                        if q in todo: todo.remove(q); st.append(q)
            for t, v in (('colour off the 16', wrong), ('no ink outside', sorted(open_)[:6] if l > 1 else 0), ('eyes covered or moved', eyes), ('parts float free', n - 1), (f'wider than {W} px', max(x for x, _ in px) - min(x for x, _ in px) >= W), (f'taller than {H} px', max(y for _, y in px) - min(y for _, y in px) >= H), (f'head too big: over {HEAD} px wide above the neck', name not in OLD and max(x for x, y in px if y < F.neck[1] - 2) - min(x for x, y in px if y < F.neck[1] - 2) >= HEAD)):
                if v: bad += 1; print(f'{d} {l}: {t} {v if v is not True else ""}')
        def step(a, b): p, q = A[a], A[b]; u = set(p) | set(q); return len(set(p) & set(q)) / len(u), sum(p.get(k) != q.get(k) for k in u) / len(u)
        print(d, *['%d-%d outline %.2f changed %.2f' % (a, b, *step(a, b)) for a, b in ((1, 2), (2, 3), (3, 4), (4, 5), (1, 5))], sep='  ')
        if name not in OLD:
            for a, b in ((1, 2), (2, 3), (3, 4), (4, 5)):
                o, g = step(a, b)
                if g < LOW: bad += 1; print(f'{d} {a} to {b}: too light, changed {g:.2f} under {LOW}')
                if g > HIGH[a - 1]: bad += 1; print(f'{d} {a} to {b}: too much at once, changed {g:.2f} over {HIGH[a - 1]}')
    ims = []
    for px in black:
        im = Image.new('RGB', (36, 40), RGB['l']); [im.putpixel((x + 18, y + 35), RGB['k']) for x, y in px if 0 <= x + 18 < 36 and 0 <= y + 35 < 40]; ims.append(im)
    os.makedirs(f'{S_}/{name}', exist_ok=True); sheet(ims, f'{S_}/{name}/black.png', 5); print(bad, f'faults; goal a step: outline 0.93 or less, changed {LOW} or more, at most {HIGH} by step, all four sides; 1-5: outline 0.80, changed 0.55')
if __name__ == '__main__':
    name = sys.argv[1]; a = sys.argv[2:]
    if a[:1] == ['check']: sys.exit(check(name))
    if a[:1] == ['rest']: sys.exit(rest(name))
    if a[:1] == ['cover']: os.makedirs(f'{S_}/{name}', exist_ok=True); sys.exit(cover(name))
    look = a[a.index('look') + 1:] if 'look' in a else None; rx = a[0] if a and a[0] != 'look' else '.'; N = [n for n in scenes(importlib.import_module(name)) if re.search(rx, n)]
    os.nice(10)
    with ProcessPoolExecutor(2) as ex: print(' | '.join(ex.map(one, [(name, n) for n in N])))
    if look:
        ims = []
        for n in N:
            F = frames_of(name, n); x, y, w, h = map(int, look[2].split(',')) if len(look) > 2 else (0, 0, *F[0].size); q = range(*map(int, look[0].split(':'))) if ':' in look[0] else map(int, look[0].split(',')); ims += [F[f].crop((x, y, x + w, y + h)) for f in q if f < len(F)]
        sheet(ims, f'{S_}/{name}/look.png', int(look[1]) if len(look) > 1 else 4)
