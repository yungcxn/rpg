# morph_kit.py: what every idea of the page zombie-morph shares: the player's own man and the zombie as one actor who shows one of the two, or a picture made of
# both; the clips' lengths. a file of ideas: SCENES = {name: fn(level)}, build.py builds it
from scene import *
from scene import stage, _all
import zombie, heapq
REST, STAY, END = 8, 20, 12                          # frames of 33 ms: the man before, the zombie between, the man after
@functools.lru_cache(maxsize=None)
def men():                                           # the player's frames (coat 3): {(move, facing, i): px}, feet on 0, his idle's middle on 0
    rows = [l.split() for l in open(f'{ROOT}/assets/player/bodies.txt')]; im = Image.open(f'{ROOT}/assets/player/level_3.png').convert('RGBA'); let = {v: k for k, v in stage.RGB.items() if k != '.'}; out = {}
    cut = lambda at: im.crop((int(at.split(',')[0]) * 48, int(at.split(',')[1]) * 32, int(at.split(',')[0]) * 48 + 48, int(at.split(',')[1]) * 32 + 32))
    rest = {w[1]: cut(w[4]).getbbox() for w in rows if w[0] == 'idle' and int(w[2]) == 0}
    for w in rows:
        if w[1] not in rest: continue
        c = cut(w[4]); x0, _, x1, y1 = rest[w[1]]; mid = (x0 + x1 - 1) // 2
        out[w[0], w[1], int(w[2])] = {(x - mid, y - y1 + 1): let[c.getpixel((x, y))[:3]] for x in range(48) for y in range(32) if c.getpixel((x, y))[3]}
    return out
def man(move='idle', i=0, facing='right'): return men()[move, facing, i]
def far(px, seeds):                                  # how far each px of a body lies from the seeds, through the body
    d = {min(px, key=lambda p: math.dist(p, q)): 0 for q in seeds}; Q = [(0, q) for q in d]
    while Q:
        n, (x, y) = heapq.heappop(Q)
        if n > d[x, y]: continue
        for a, b, w in ((1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (1, 1, 1.41), (-1, -1, 1.41), (1, -1, 1.41), (-1, 1, 1.41)):
            q = x + a, y + b
            if q in px and n + w < d.get(q, 1e9): d[q] = n + w; heapq.heappush(Q, (n + w, q))
    top = max(d.values()); return {q: d.get(q, top) for q in px}
PALE = dict(r='w', o='u', s='o', u='w', e='y', w='n')    # the colour is out of him
def blend(a, b, k, seeds, soft_=5, edge=None):       # picture a turns into b from the seeds on, k 0..1; edge: the letter of the px it is just passing
    both = {**a, **b}; d = far(both, seeds); r = k * (max(d.values()) + soft_ + 2) - 1; out = {}
    for q in both:
        e = d[q] + (soft(q[0], q[1], 3) - .5) * soft_; v = b.get(q) if e < r else a.get(q)
        if v: out[q] = edge if edge and v != 'k' and r - 1.6 <= e < r else v
    return out
class Both(Zombie):
    """the zombie of the kit, and the man: .pic px shows a picture instead of him, .lit without the night; .on [fn(me, sc)] draws over him, .low [(px, dx, dy)] on the grass"""
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, chains=False); s.pic = man(); s.lit = True; s.on = []; s.low = []; s.warm = True
    def cell(s): return Cell(s.pic, True) if s.pic is not None else super().cell()
    def tick(s):                                     # no petal falls off a living man
        lv = s.level; s.level = 1 if s.warm else lv; super().tick(); s.level = lv
    def draw(s, sc):
        for px, dx, dy in s.low: sc.flat(Cell(px, True), s.x + dx, s.y + dy)
        s.low = []; super().draw(sc)
        for fn in list(s.on): fn(s, sc)
    def zom(s, p=None): q = copy.copy(p or s.p); q.t = s.c.t; return zombie.cell(s.level, 'right', q).px        # him as a picture
    def as_man(s, n, move='idle', i=None):
        for _ in range(n): s.pic = man(move, s.c.t // 16 % 2 if i is None and move == 'idle' else i or 0); yield
    def fetters(s, at=None):                         # his own chains, laid from where they hang
        s.warm = False
        for q in ('wrist', 'ankle')[:s.level - 1]: s.chains[q] = sets.lay(s.anchor(q), 176, 8, 1, C.LINKS[q])
CUES = []                                            # (frame of the clip, word): what is heard, written by the scripts, read by cues.py
def heard(c, word): CUES.append((len(c.sc.frames), word))
def morph(level, into, back, w=128, h=96, x=58, y=74, n=140, tell=True):
    """one clip: the man, into(c, me), him, back(c, me), the man; both are generators"""
    CUES.clear(); c = Stage(w, h, seed=5); me = Both(c, x, y, level); at = {}
    def go():
        yield from me.as_man(REST); at['in'] = c.t; yield from into(c, me); at['him'] = c.t; me.pic = None; me.p = me.rest; me.calm = True
        for _ in range(STAY): yield
        at['back'] = c.t; me.warm = True; yield from back(c, me); at['man'] = c.t; me.chains.clear(); yield from me.as_man(END); at['end'] = len(c.sc.frames) + 1; CUES.append((at['end'], 'end'))
    fr = c.film(go(), n=n); tell and print({k: v for k, v in at.items()}, 'in', at.get('him', 0) - at['in'], 'back', at.get('man', 0) - at.get('back', 0)); return fr[:at.get('end', n)]
def fx(c, n, fn, wait=0):                            # fn(k, sc) for n frames
    t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
