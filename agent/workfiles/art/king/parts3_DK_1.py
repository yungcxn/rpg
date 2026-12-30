# parts3_DK_1.py: what DK_1, DK_2, DK_22 share: cloth, crowns with a glint, tongues at a hem, the idle clock, a turned drawing
from parts2_o import *
from eyes3 import eyes
def tongues(px, cuts, letters='', deep=0):            # cut a hem: cuts {x: rows taken off below}; the new lowest cells take letters[0], [1] upward
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    o = {}
    for (x, y), c in px.items():
        m = low[x] - round(cuts(x))
        if y > m: continue
        k = m - y; o[x, y] = letters[k] if k < len(letters) else c
    return o
def crown(text, low, t, start=2, x0=None, on='sou', dx=0, dy=0):   # a letter grid by its lowest row, middle on his middle, the glint once a loop
    g = text.split(); w = max(map(len, g)); return move(glint(grid(text, -(w // 2) if x0 is None else x0, low), t, start, 1.3, 2, on), dx, dy)
def clock(t, *keys):                                  # keys (from t, value): the last one that has begun
    v = keys[-1][1]
    for a, b in keys:
        if t >= a: v = b
    return v
def dimmed(px, m): return {p: m.get(c, c) for p, c in px.items()}
DUSK = dict(s='o', o='u', u='w', w='n', r='w', W='y', y='b', b='n')
def turnq(q): return Look(mirror(q.body), mirror(q.behind), mirror(q.front), mirror(q.glow), mirror(q.ground))
def ringed(px): return {**{p: 'k' for p in grow(px)}, **px}
def cut(px, keep): return {p: c for p, c in px.items() if keep(*p)}
def late(fr, t, by=1): return at(fr.act, fr.dir, (t - by) % N)
def solid(px, n=2):                                   # cells that hang by less than n neighbours fall away
    while True:
        bad = [p for p in px if sum((p[0] + a, p[1] + b) in px for a, b in N4) < n]
        if not bad: return px
        px = {p: c for p, c in px.items() if p not in set(bad)}
def scallop(per, deep, off=0., flat_=0):              # a hem of soft tongues, per px wide, deep px high; the middle flat_ px stay as they are
    return lambda x: 0 if abs(x + .5) < flat_ else deep * (.5 - .5 * math.cos(2 * math.pi * (x + .5 - off) / per)) if deep else 0
@functools.lru_cache(maxsize=None)
def _tufts(seed, many): r = random.Random(seed); return [(r.randrange(64), r.randrange(48), r.randrange(3)) for _ in range(many)]
TUFT = ('l.l lsl', 'l.. sll', '.l. lls')
def lit(fr, t, where, many=190, seed=3):              # blades of grass that shine where where(x, y) says so; they belong to the ground
    vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0); o = {}
    for a, b, k in _tufts(seed, many):
        x, y = (a - round(vx * t) + 32) % 64 - 32, (b - round(vy * t) + 28) % 48 - 28
        if where(x, y): o.update(rows(x, y, TUFT[k]))
    return o
def fingers(t, walk, *spec):                          # a hem of uneven tongues: spec (x0, x1, deep); each lifts and sinks in its own time
    def f(x):
        for i, (a, b, deep) in enumerate(spec):
            if a <= x < b or x < a and i == 0 or i == len(spec) - 1:
                u = min(1, max(0, (x + .5 - a) / (b - a))); lift = .5 + .5 * math.sin(2 * math.pi * (t / 6 if walk else t / N) + i * 1.9)
                return deep * (1 - math.sin(math.pi * u) ** .7) + (.9 if walk else .5) * lift
        return 0
    return f
def biggest(px):                                      # only the largest connected piece
    todo, best = set(px), set()
    while todo:
        st = [todo.pop()]; got = set(st)
        while st:
            x, y = st.pop()
            for a, b in N4:
                p = (x + a, y + b)
                if p in todo: todo.remove(p); st.append(p); got.add(p)
        best = max(best, got, key=len)
    return {p: px[p] for p in px if p in best}
