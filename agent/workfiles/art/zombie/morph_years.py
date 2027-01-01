# morph_years.py: change c of the page zombie-morph, Years Go By: stiff on his face, and the years pass over him alone: the shadow runs round him, grass, flower,
# straw, snow, again and again, a crow sits on the hilt. a beat of nothing. then a hand. back: the years run off him the other way
from morph_kit import *
from morph_wound import grown, rusted, vars_
import crows
YEAR = 6                                             # frames a year
R_ = random.Random(11)
BLADES = [(round(-13 + 38 * i / 129 + R_.uniform(-1, 1)), R_.choice((-3, -2, -1, 0, 1, 2, 2, 3, 3, 4, 4, 5)), R_.uniform(.55, 1.15), R_.uniform(-1, 1), R_.random()) for i in range(130)]
def plants(year, full, t):                           # [(y, px)] of what stands over him; year runs 0..1 from spring to snow, full 0..1 how far he is grown over by now
    out = {}
    if year < .55: tall = EASE['out'](min(1, year / .35)); tone = 'gg' if year < .4 else 'sg'
    elif year < .75: tall = 1 - .15 * (year - .55) / .2; tone = 'so'
    else: tall = .8 * (1 - EASE['out'](min(1, (year - .75) / .12))); tone = 'ou'
    for x, y, h, lean, s in BLADES:
        if s > .35 + .65 * full: continue
        n = round((4 + (9 if y < 1 else 6 + 1.6 * y) * full) * h * tall * (1 - .5 * abs(x - 6) / 20)); g = out.setdefault(y, {}); late = tone if s > .3 or year > .5 else 'gg'
        pale = s > .84
        for j in range(n): q = j / max(1, n); X = round(x + lean * 3 * q * q + .8 * math.sin(t * .5 + x) * q); g[X, -j] = 'l' if pale and q > .3 and year < .55 else late[0] if q > .45 else late[1]
        if s < .2 and .28 < year < .6 and n > 3: X = round(x + lean * 3); g.update({(X, -n): 'W' if s < .1 else 's', (X + 1, -n): 'W' if s < .1 else 's', (X, -n - 1): 'W' if s < .1 else 'o', (X - 1, -n): 'y' if s < .1 else 'o'})
    return out
def snow(body, k, seed):                             # lies on what looks up: k 0..1 how deep
    out = {}; tops = {}
    for (x, y) in body: tops[x] = min(tops.get(x, 9), y)
    for x, y in tops.items():
        for j in range(round(3 * k + soft(x, seed, 3) * 1.4 * k)): out[x, y + 1 - j] = 'W' if j else 'y'
    for x in range(-15, 27):
        for y in range(-4, 6):
            if ((x - 5) / 20) ** 2 + ((y - 1) / 4.6) ** 2 + (soft(x, y * 2, seed) - .5) * .7 < k: out.setdefault((x, y), 'W' if soft(x, y, seed + 2) > .35 else 'y')
    return out
class Grave:                                         # he on the ground and what grows over him
    def __init__(s, c, me): s.c, s.me, s.on, s.year, s.full, s.turn = c, me, False, 0, 0, 0; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        me = s.me; a = s.turn * math.tau; k = .5 + .5 * abs(math.cos(a)); px = {(round(5 + x + 11 * math.cos(a)), round(y + 3.2 * math.sin(a))): 'g' for x in range(-12, 13) for y in range(-3, 4) if (x / (9 + 3 * k)) ** 2 + (y / 2.6) ** 2 <= 1}; sc.flat(Cell(px), me.x, me.y)      # his shadow, once round him a day, a year, who knows
        for y, g in plants(s.year, s.full, t).items(): g and sc.put(Cell(g), me.x, me.y + y, shadow=False, z=.6 if y > 0 else -.6)
        if s.year > .78: d = snow(me.pic or {}, min(1, (s.year - .78) / .1) * (1 if s.year < .95 else .5), 5); low = {q: v for q, v in d.items() if q[1] > -1 and q not in (me.pic or {})}; high = {q: v for q, v in d.items() if q not in low}; sc.flat(Cell(low, True), me.x, me.y); sc.put(Cell(high, True), me.x, me.y, shadow=False, z=.7)
FACE = P(fall=90, lean=0, head=(0, 0), near=None)
def board(px, deg): return turned(px, (4, -2), deg) if deg > 1 else px
def flat_(px): low = max(y for _, y in px); return moved(px, 0, 1 - low)
HAND = '''..e.e...
.ee.e.e.
.ee.ep.e
.eeeep.e
..eeeepp
..eeepp.
...epp..
...epp..
..wuuw..
..uuwwk.
...uww..
...uww..
...uwwk.
...uww..'''
def hand(k, bent=0): R = HAND.split(); T = len(R); g = {(x - 4 + (bent if y < 7 else 0), y - T): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}; n = round(T * (1 - k)); return ink({(x, y + n): c for (x, y), c in g.items() if y + n < 0})
def into(c, me):
    m = man(); v = Grave(c, me); lv = me.level; dead = flat_(me.zom(P(fall=90, hide=('bush',)))); gone = flat_(board(m, 90))
    heard(c, 'stiff')
    for i in range(3): me.pic = moved(m, i % 2, 0); yield                                             # he goes stiff
    for i in range(6): me.pic = flat_(board(m, 90 * EASE['into']((i + 1) / 6))); yield                # and falls like a board
    heard(c, 'falls'); c.thud(me.x + 8, me.y, 1); me.shade = .5
    for i in range(3): me.pic = moved(gone, 0, (-1, 0, 0)[i]); yield
    v.on = True; bird = crows.Crow(c, 1, lambda: (me.x - 60, me.y + 4, 62, 1)); flock = crows.Flock(c); hilt = min((q for q in dead if q[0] < 6), key=lambda q: q[1]); N = 3 * YEAR
    for i in range(N):                               # three winters in less than a second, each deeper
        i % YEAR == 0 and heard(c, f'year{i // YEAR + 1}'); yr, k = i // YEAR, i % YEAR / YEAR; v.year = k; v.full = (.35, .7, 1)[yr]; v.turn = i * .27; me.pic = blend(gone, dead, min(1, i / (N * .72)), [(-2, -5)], soft_=9)
        if i == 9: flock.all.append(bird); bird.to(lambda: (me.x + hilt[0], me.y + 1, -hilt[1] - 1, 1), 14, 4)
        if .5 <= k < .8: c.rise_('sou', me.x + 6, me.y, 8, 1, 14, .1, 14, glow=False)
        if k > .7: c.bit(me.x + random.uniform(-14, 22), me.y + 2, 20, -.5, 0, -1.4, 0, 12, 'W', shape='dot')
        yield
    v.year = .3; v.full = 1; me.fetters()
    for i in range(9): v.year = .2 + .015 * i; me.pic = dead; bird.t = 32 if i < 6 else 70; yield    # nothing. the crow looks at him
    H = [0]; B_ = [0]; c.each.append(lambda sc, t: H[0] and sc.put(Cell(hand(H[0], B_[0]), True), me.x + 27, me.y + 3, shadow=False, z=1))
    heard(c, 'hand!'); bird.to(lambda: (me.x - 80, me.y - 6, 70, -1), 20, 6); c.jolt = 2; c.burst('dirt', me.x + 27, me.y + 3, 1, 9, 1.6, lift=2.2, shape='chip', rest=26, glow=False); c.burst('turf', me.x + 27, me.y + 3, 1, 7, 1.6, lift=1.8, shape='leaf', rest=24, glow=False)
    for i in range(10): H[0] = (.55, 1, 1, 1, 1, 1, .9, .8, .6, .35)[i]; B_[0] = (0, 0, -1, -1, 0, 1, 1, 1, 1, 1)[i]; me.pic = dead; me.tremble = 1 if i > 3 else 0; yield
    heard(c, 'up'); H[0] = 0; me.tremble = 0; sod = [(x, y, h) for x, y, h, _, s in BLADES if s < .5]; up1 = P(fall=48, sink=2, near=(6, -2), far=(3, -4), hide=('bush',)); up2 = P(sink=4, lean=.45, head=(1, 1), tilt=14, near=(5, 0), far=(4, -2), feet=((-5, 0), (4, 0)))
    for i in range(4): me.pic = flat_(me.zom(P(fall=90, hide=('bush',)).mix(up1, (i + 1) / 4))); v.full = .9 - .2 * i; yield
    v.on = False; me.shade = 8
    tuft = {(0, 0): 'w', (1, 0): 'u', (2, 0): 'w', (0, -1): 'g', (1, -1): 'g', (2, -1): 'g', (0, -2): 'g', (2, -2): 'g', (1, -3): 'g', (3, -3): 'g'}
    for i in range(7): c.pieces.append(Piece(tuft, me.x - 6 + 3 * i, me.y + i % 3 - 1, 9 + i % 4 * 3, (i - 3) * .3, 0, 1.4 + i % 3 * .4, .3, .12, 12 + 2 * i, 0))      # what grew on him falls off him
    c.burst('turf', me.x + 3, me.y, 10, 16, 1.7, lift=1.5, shape='leaf', rest=14, glow=False); c.burst('dirt', me.x + 3, me.y, 8, 8, 1.4, lift=1.3, shape='chip', rest=14, glow=False)
    for i in range(4): me.pic = grown(me, up2, .1 + .2 * i); yield
    heard(c, 'rise')
    for i in range(7): me.pic = grown(me, up2.mix(me.rest, EASE['both']((i + 1) / 7)), min(1, .8 + .1 * i)); yield
def back(c, me):
    m = man(); v = Grave(c, me); me.calm = False; dead = flat_(me.zom(P(fall=90, hide=('bush',)))); gone = flat_(board(m, 90)); rusted(c, me, 22)
    for i in range(5): me.pic = flat_(me.zom(P(fall=90 * EASE['into']((i + 1) / 5), hide=('bush',)))); yield
    heard(c, 'back'); c.thud(me.x + 8, me.y, .9); me.shade = .5; v.on = True; N = 2 * YEAR
    heard(c, 'undone')
    for i in range(N): j = N - 1 - i; k = j % YEAR / YEAR; v.year = k; v.full = (.45, .9)[j // YEAR]; v.turn = j * .27; me.pic = blend(dead, gone, min(1, i / (N * .8)), [(8, -4)], soft_=9); yield
    heard(c, 'wakes'); v.on = False; me.shade = 8; c.burst('turf', me.x + 6, me.y, 2, 12, 1.6, lift=1.6, shape='leaf', rest=20, glow=False)
    for i in range(3): me.pic = flat_(board(m, (66, 40, 18)[i])); me.lift = (1, 2, 1)[i]; yield
    me.lift = 0
    for i in range(6): me.pic = man('roll', 5) if i < 3 else man('lift', 0); yield
SCENES = dict(years=lambda level: morph(level, into, back, x=52, n=170)); LEVELS = {}
