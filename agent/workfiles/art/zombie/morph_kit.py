# morph_kit.py: what every idea of the page zombie-morph shares: the player's own man and the zombie as one actor who shows one of the two, or a picture made of
# both; the clips' lengths. a file of ideas: SCENES = {name: fn(level)}, build.py builds it
from scene import *
from scene import stage, _all
import zombie, heapq
REST, STAY, END = 8, 20, 12                          # frames of 33 ms: the man before, the zombie between, the man after
COAT = [3]                                           # the coat the man wears: 1 to 5, his own level; the clips show 3
@functools.lru_cache(maxsize=None)
def men(coat=3):                                     # the player's frames: {(move, facing, i): px}, feet on 0, his idle's middle on 0
    rows = [l.split() for l in open(f'{ROOT}/assets/player/bodies.txt')]; im = Image.open(f'{ROOT}/assets/player/level_{coat}.png').convert('RGBA'); let = {v: k for k, v in stage.RGB.items() if k != '.'}; out = {}
    cut = lambda at: im.crop((int(at.split(',')[0]) * 48, int(at.split(',')[1]) * 32, int(at.split(',')[0]) * 48 + 48, int(at.split(',')[1]) * 32 + 32))
    rest = {w[1]: cut(w[4]).getbbox() for w in rows if w[0] == 'idle' and int(w[2]) == 0}
    for w in rows:
        if w[1] not in rest: continue
        c = cut(w[4]); x0, _, x1, y1 = rest[w[1]]; mid = (x0 + x1 - 1) // 2
        out[w[0], w[1], int(w[2])] = {(x - mid, y - y1 + 1): let[c.getpixel((x, y))[:3]] for x in range(48) for y in range(32) if c.getpixel((x, y))[3]}
    return out
def man(move='idle', i=0, facing='right'): return men(COAT[0])[move, facing, i]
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
    p, q = parted(a, b, k, seeds, soft_, edge); return {**p, **q}
def parted(a, b, k, seeds, soft_=5, edge=None, wide=None, far_=None):      # (what is left of a, what there is of b) and the edge with him: wide, far_: the a and the b it is measured through, where the man wears another coat
    both = {**(wide or a), **(far_ or b)}; d = far(both, seeds); r = k * (max(d.values()) + soft_ + 2) - 1; old, new = {}, {}
    for q in {**a, **b}:
        deep = d[q] if q in d else d[min(d, key=lambda p: math.dist(p, q))]; e = deep + (soft(q[0], q[1], 3) - .5) * soft_; v = b.get(q) if e < r else a.get(q)
        if v: glows = edge and v != 'k' and r - 1.6 <= e < r; (new if e < r else old)[q] = edge if glows else v
    return old, new
class Both(Zombie):
    """the zombie of the kit, and the man: .pic px shows a picture instead of him, .lit without the night; .on [fn(me, sc)] draws over him, .low [(px, dx, dy)] on the grass"""
    def __init__(s, c, x, y, level, face='right'): super().__init__(c, x, y, level, face, chains=False); s.face = face; s.pic = man('idle', 0, face); s.lit = True; s.on = []; s.low = []; s.warm = True; s.wear(s.pic)
    def wear(s, man=None, body=None, rear=None, fore=None):      # shown now: what is left of the man, what there is of him, the sword behind and before; .L says it to the game's sheets (game/change_moves.py)
        s.L = dict(man=man or {}, body=body or {}, usteel=rear or {}, steel=fore or {}); s.pic = {**s.L['usteel'], **s.L['man'], **s.L['body'], **s.L['steel']}
    def stands(s, pic, p, k=1): s.pic = pic; s.L = dict(pose=p, k=k)      # he himself in a pose, k 0..1 of his thorn out of him
    def cell(s): return Cell(s.pic, True) if s.pic is not None else super().cell()
    def tick(s):                                     # no petal falls off a living man
        lv = s.level; s.level = 1 if s.warm else lv; super().tick(); s.level = lv
    def draw(s, sc):
        for px, dx, dy in s.low: sc.flat(Cell(px, True), s.x + dx, s.y + dy)
        s.low = []; super().draw(sc)
        for fn in list(s.on): fn(s, sc)
    def zom(s, p=None): q = copy.copy(s.turned_(p or s.p)); q.t = s.c.t; return zombie.cell(s.level, s.face, q).px        # him as a picture
    def turned_(s, p): return p if s.face == 'right' else zombie.faced(p, 1 if s.face == 'down' else -1)
    def live(s): return s.turned_(super().live())
    def man(s, move='idle', i=0): return man(move, i, s.face)
    def man3(s, move='idle', i=0): return men()[move, s.face, i]      # in the coat of the clips, whatever he wears
    def as_man(s, n, move='idle', i=None):
        for _ in range(n): s.wear(s.man(move, s.c.t // 16 % 2 if i is None and move == 'idle' else i or 0)); yield
    def fetters(s, at=None):                         # his own chains, laid from where they hang
        s.warm = False
        for q in ('wrist', 'ankle')[:s.level - 1]: s.chains[q] = sets.lay(s.anchor(q), *dict(right=((176, 8), (176, 8)), down=((150, 8), (12, 8)), up=((-28, 8), (242, 8)))[s.face][q == 'ankle'], 1, C.LINKS[q])
CUES = []                                            # (frame of the clip, word): what is heard, written by the scripts, read by cues.py
def heard(c, word): CUES.append((len(c.sc.frames), word))
def morph(level, into, back, w=128, h=96, x=58, y=74, n=140, tell=True, face='right', night=False):
    """one clip: the man, into(c, me), him, back(c, me), the man; both are generators"""
    CUES.clear(); c = Stage(w, h, night, seed=5); me = Both(c, x, y, level, face); at = {}
    def go():
        yield from me.as_man(REST); at['in'] = c.t; yield from into(c, me); at['him'] = c.t; me.pic = None; me.p = me.rest; me.calm = True
        for _ in range(STAY): yield
        at['back'] = c.t; me.warm = True; yield from back(c, me); at['man'] = c.t; me.chains.clear(); yield from me.as_man(END); at['end'] = len(c.sc.frames) + 1; CUES.append((at['end'], 'end'))
    fr = c.film(go(), n=n); tell and print({k: v for k, v in at.items()}, 'in', at.get('him', 0) - at['in'], 'back', at.get('man', 0) - at.get('back', 0)); return fr[:at.get('end', n)]
def fx(c, n, fn, wait=0):                            # fn(k, sc) for n frames
    t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
