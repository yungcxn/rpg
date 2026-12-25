# bodylevels.py: proposed level sets in which the man himself changes (the user 2026-12-24: today only sword and chains grow). level 1 is always the pick; 2 and 3 are drawn whole, front and side,
# 23 wide round x 0, the last row is y 1; the sword, his chains and the breath come from the kit. looks only: no weapon uses them. python3 -B bodylevels.py -> scratch/zombie/bodies/<set>_<view>_<level>.png
import math, os, random, sys
from scene import *
from bodysets import SETS
S = os.path.join(ROOT, 'agent/scratch/zombie/bodies'); N = 72
def grid(t): R = t.strip('\n').split('\n'); return {(x - 11, y + 2 - len(R)): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
def breath(g, i):                                    # as his own: chest and arms a row down in frames 4 to 6, the head goes with them
    b = sets.r6sets.BR[i % 8]; return g if not b else {**{(x, y): c for (x, y), c in g.items() if y > -4}, **{(x, y + b): c for (x, y), c in g.items() if y <= -4}}
def body(name, f, level, i, t):
    if level == 1: return zombie.cell(1, f, P(i=i)).px
    st = SETS[name]; g = breath(grid(st[f, level]), i); L = {r: (s, fr) for r, s, fr in zombie.layers(level, f, False)}; out = {}
    back = st.get('back'); out.update(back(f, level, t, i) if back else {})
    zombie.ringed(out, L['sword'][1][i], 'lrud'); own = {q: c for q, c in g.items() if c != 'k'}
    for (x, y) in own: [out.__setitem__((x + a, y + b), 'k') for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in g]
    out.update(g)
    if level == 3:
        for r in ('tip', 'cuff'):
            if r in L: zombie.ringed(out, L[r][1][i], 'lrud' if r == 'tip' else 'lr')
    fr = st.get('front'); out.update(fr(f, level, t, i, out) if fr else {}); return out
class Man(Act):
    def __init__(s, c, name, x, y, level, f): super().__init__(c, {}, x, y, 'right'); s.n, s.level, s.f_ = name, level, f; s.z = 0; c.acts.append(s); s.ch = {p: fr for p, fr in sets.settled(f, ('wrist', 'ankle')[:level - 1], sets.r6sets.BR).items()} if level > 1 else {}
    def tick(s): pass
    def draw(s, sc):
        t = s.c.t; i = t // 9 % 8; sc.flat(Cell({(x, y): 'g' for x in range(-9, 10) for y in range(-2, 4) if (x / 8) ** 2 + ((y - .5) / 2.4) ** 2 <= 1}), s.x, s.y)
        for part, fr in s.ch.items():
            for y, g in C.draw(sets.At(fr[i]), sets.KIND[part]): sc.put(Cell(ink({(x - 32, round(b - 46)): v for (x, b), v in g.items()}), True), s.x, s.y + (y - 46.6) * .3, shadow=False, z=-1 if y < 46.6 else 1)
        sc.put(Cell(body(s.n, s.f_, s.level, i, t), True), s.x, s.y, shadow=False, z=.5)
def strip(name, f, level, n=N):
    c = Stage(64, 60, seed=3); me = Man(c, name, 34 if f == 'down' else 37, 50, level, f); st = SETS.get(name, {}); fx = st.get('air')
    def loop():                                      # one turn before it is filmed: what falls at the end falls at the start
        for _ in range(2 * n - 1): fx(c, me, level, f, c.t % n) if fx and level > 1 else None; yield
    if level > 1 and st.get('ground'): c.floor(Cell(st['ground'](f, level)), me.x, me.y)
    c.run(loop(), n=2 * n); c.sc._close(); return c.sc.frames[n:2 * n]
if __name__ == '__main__':
    os.makedirs(S, exist_ok=True); names = sys.argv[1].split(',') if len(sys.argv) > 1 else list(SETS); sheet = []
    for name in names:
        row = []
        for f in ('down', 'right'):
            for l in (1, 2, 3):
                fr = strip(name, f, l); o = Image.new('RGB', (64 * len(fr), 60)); [o.paste(q, (i * 64, 0)) for i, q in enumerate(fr)]; o.quantize(colors=32, dither=0).save(f'{S}/{name}_{f}_{l}.png'); row.append(fr[20])
        a = [set(body(name, 'down', l, 0, 0).items()) for l in (1, 2, 3)]; print(name, 'px changed a step:', *(f'{100 * len(q - p) // len(q)}%' for p, q in zip(a, a[1:]))); sheet.append(row)
    o = Image.new('RGB', (65 * 6, 61 * len(sheet))); [o.paste(q, (i * 65, j * 61)) for j, r in enumerate(sheet) for i, q in enumerate(r)]; o.resize((o.width * 4, o.height * 4), 0).save(f'{S}/look.png')
