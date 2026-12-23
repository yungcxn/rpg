# scarf.py: the skull scarf, the cutthroat: a the wedge, b rum and fire, c the wreckers' lamp (plans/form-pirate.txt 5)
from moves import *
import stage
LEVELS = {f'{s}_{k}': (n,) for s in 'abc' for k, n in (('big', 2), ('fight', 3))}
class Cut(Him):                                      # his other hand smears too; his head tips back for a drink or out of a blow
    tilt = 0; sip = None
    def __init__(s, *a, **k): super().__init__(*a, **k); s.trail2 = []; s.reach2 = 0
    def cell(s):
        if abs(s.tilt) < 4 and s.sip is None: return super().cell()
        p = s.live(); q = copy.copy(p); q.head = (p.head[0] + 100, p.head[1]); at = (round(p.head[0] + 12 * p.lean) - 1, round(p.head[1]) + round(p.sink) - 9); a = math.radians(s.tilt); m = (at[0] + 6.5 * math.cos(a) + 2 * math.sin(a), at[1] + 6.5 * math.sin(a) - 2 * math.cos(a)); u = math.radians(s.sip or 0)
        if s.sip is not None: q.near = (m[0] + 6 * math.cos(u), m[1] + 6 * math.sin(u) + 1)
        px = cell('right', s.look, s.hat, q, (lambda at_: s.weapon(at_, s.ang)) if s.weapon and s.show and s.sip is None else None, (lambda at_: s.offhand(at_, s.ang2)) if s.offhand else None).px
        head = {(x - 100, y): v for (x, y), v in px.items() if x > 60}; px = {k: v for k, v in px.items() if k[0] <= 60}; px.update(tilted(head, s.tilt, at))
        if s.sip is not None: px.update(flask(s.lv, s.left, True)[0]((round(m[0]), round(m[1])), s.sip)); px.update(arm('right', s.look, q.near, 0, q)[1])
        for g in s.over: px.update(g(s))
        c = Cell(px, True); return c.flip() if s.f < 0 else c
    def tick(s):
        super().tick()
        if s.offhand and s.reach2: s.trail2 = (s.trail2 + [(s.x, s.y, s.lift, s.hand(1), s.ang2, s.smear, s.f)])[-5:]
        else: s.trail2 = []
        if not s.weapon: s.trail = []
    def draw(s, sc):
        super().draw(sc)
        if s.trail2 and s.reach2 and not s.hidden:
            keep, r = s.trail, s.reach_; s.trail, s.reach_ = s.trail2, s.reach2; sw = ink(s.swept()); s.trail, s.reach_ = keep, r
            if sw: sc.put(Cell({(x * s.f, y): v for (x, y), v in sw.items()}, True), s.x, s.y, shadow=False, z=.3)
def tilted(px, deg, at):                             # turned in three shears, so no px of his face is lost
    a = math.radians(deg); t, n = -math.tan(a / 2), math.sin(a); out_ = {}
    for (x, y), c in px.items(): u, v = x - at[0], y - at[1]; u += round(t * v); v += round(n * u); u += round(t * v); out_[u + at[0], v + at[1]] = c
    return out_
class Wide(Stage):                                   # the field is wider than the view, the view goes along with him as in the game
    W = 330
    def __init__(s, night=False, seed=5): super().__init__(176, 100, night, seed); s.sc = Scene(s.W, 100, night, 7); s.cam = 0; s.cams = {}; s.each.insert(0, s.follow); s.lead = 24; s.fix = None; s.away = False
    def follow(s, sc, t): k = s.me.x + s.lead * s.me.f - 88 if s.fix is None else s.fix; s.cam += max(-2.6, min(2.6, (k - s.cam) * .055)); s.cam = max(0, min(s.W - 176, s.cam)); s.cams[len(sc.frames)] = round(s.cam)
    def film(s, *scripts, n=140):
        def told(g): yield from g; print(sys._getframe(1).f_code.co_name, 'end', len(s.sc.frames), 'of', n) if 'ENDS' in os.environ else None
        fr = super().film(*map(told, scripts), n=420 if 'ENDS' in os.environ else n)[:n]; x = 0; out_ = []
        for i, f in enumerate(fr): x = s.cams.get(i, x); out_.append(f.crop((x, 0, x + 176, 100)))
        return out_
# a. two boarding axes: one stays in the foe, the other hammers on its back
AXE = {1: 12, 2: 13, 3: 15}
def axe_fn(level, edge=1, bite=99):                  # bite: how much of the blade is still out of the wood
    L = AXE[level]
    def fn(u, v):
        v *= edge; top = L + (.6, .6, 2.5)[level - 1]
        if -3.4 <= u < L - 3.5 and abs(v) <= .9: return 's' if level == 3 and int(u) in (3, 7) else 'r' if level > 1 and -1 < u < 2.4 else 'o' if v < 0 else 'u'
        if L - 4.2 <= u <= L - .4 and -1.4 <= v <= 1.4: return 'n' if v > 0 else 'b'
        if L - 4.4 <= u <= L - .2 and -(2.6, 4.8, 5)[level - 1] <= v < -1.4: return ('W' if v < -(1.8, 3.8, 4)[level - 1] else 'b') if level < 3 or v > -3 or v < -4 else 's'
        end = (6.4, 7.2, 8.6)[level - 1]
        if 1.4 < v <= min(end, bite):
            k = (v - 1.4) / (end - 1.4); lo, hi = L - 3.8 - (1.2, 4.6, 5.6)[level - 1] * k ** 1.5, L - .8 + (.9, 1.2, 3.4)[level - 1] * k ** 1.3; m = (lo + hi) / 2
            if lo <= u <= hi and v <= end - ((u - m) / 6) ** 2 * 1.6: return 'W' if v > end - 1.7 - ((u - m) / 6) ** 2 * 1.6 else 'y' if u > m - 1 else 'b'
    return fn
def axe(level, edge=1, bite=99): return lambda at, ang: ink(shape(axe_fn(level, edge, bite), ang, (AXE[level] + 5, 10), at))
JAG = (0, 0, 1, 1, 0, -1, -1, 0, 1, 2, 1, 0, 0, -1, 0, 1, 1, 0, -1, 0, 0, 1, 0, 0)
class Log(Foe):                                      # a foe that can be split: the wedge in its top, the crack down its body, both halves apart
    def __init__(s, *a, **k): super().__init__(*a, **k); s.depth = 0; s.two = False; s.struck = -99; s.side = 1; s.axe_level = 1; s.fire = 0; s.off = 0
    def wreck(s, power=1.8, n=12, way=0):            # no smoke: shell, flesh, a stain
        if s.hidden: return
        s.stunned = 0; s.depth = min(s.depth, 0); shatter(s.c, s, min(n, 8), power, None, 1.9, 34, 3, way); s.c.burst('blood', s.x, s.y + 1, s.high, 9, 2.4, 0 if way > 0 else 180, 200, lift=1.7, life=18); s.c.burst('meat', s.x, s.y + 1, s.high, 4, 1.8, lift=2.2, shape='chip', rest=50, life=26); wound_on_ground(s.c, s.x, s.y, 3)
    @property
    def top(s): return -19 if s.big else -15
    def tick(s):
        super().tick()
        if s.grip or s.hidden: return
        for o in s.c.foes:                           # bodies do not stand in one another
            if o is s or o.hidden or abs(o.y - s.y) > 9 or not 0 <= abs(o.x - s.x) < 21: continue
            if not s.held_ and s.lift <= 0: s.x += .7 if s.x >= o.x else -.7
    def wedge_at(s): return s.top - 7 + s.depth * 2.6
    def drive(s, side, n=1): s.depth = min(3, s.depth + n); s.struck = s.c.t; s.side = side
    def free(s): s.depth = 0; s.two = False
    def split(s, q):                                 # the gap is the count: 2, 4, 6 px wide, a third, two thirds, all the way down
        d = s.depth; new = s.c.t - s.struck; H = -s.top; end = s.top + H * (.5, .78, 1)[d - 1] * min(1, .45 + new * .25); out_ = {}; x0 = -1 if s.big else 2
        def span(y): k = max(0, (y - s.top + 4) / (end - s.top + 5)); w = round((d * 1.7 + .4 + (2 if new < 4 else 0)) * (1 - k * .72)); cx = x0 + JAG[int(y) % 24]; return cx - w // 2, cx + w - w // 2, cx
        for (x, y), v in q.items():
            if y > end or y < s.top - 6: out_[x, y] = v; continue
            a, b, cx = span(y); lean_ = d * .5 * (1 - (y - s.top) / H) if d > 1 else 0; out_[round(x + (a - cx - lean_ if x < cx else b - cx + lean_)), y] = v
        for y in range(s.top + 1, round(end) + 1):
            a, b, cx = span(y); m = (a + b) // 2
            for x in range(a - 1, b + 1): out_[x, y] = 'k' if x in (a - 1, b) else 'W' if new < 2 else 'i' if x == m and b - a > 2 and (y % 5 or new < 6) else 'r'
        if d > 1:
            for sg in ((1,), (1, -1))[d - 2]:
                for i in range(6 + d): p = ((x0 + 3 + d + i) if sg > 0 else x0 - 3 - d - i, round(s.top + 6 + 2 * (sg < 0) + i * .5 + JAG[i + 3])); p in out_ and out_.__setitem__(p, 'k')
        return out_
    def cell(s):
        own, s.over = s.over, []
        if s.depth and not s.big: k, s.stunned = s.stunned, 0; q = super().cell(); s.stunned = k      # held by the wedge it keeps its clean shell
        else: q = super().cell()
        s.over = own; rim = getattr(s, 'rim', 0)
        if getattr(s, 'char', 0): q = q.recolour(CHAR)
        if rim:                                      # the lamp's light on the side it falls on
            for y in {p[1] for p in q.px}: row = [p for p in q.px if p[1] == y and q.px[p] != 'k']; row and q.px.__setitem__(max(row, key=lambda p: p[0] * rim), 's')
        for g in own: q.px.update(g(s))
        if getattr(s, 'scar', 0): q.px.update({(x, y): ('k' if (x + y * 2) % 7 == 0 else 'w' if x * s.side > 0 or y % 3 == 0 else 'r') for x in range(-4, 4) for y in range(-18, -7) if abs(x) + abs(y + 13) * .5 < 5 and q.px.get((x, y), 'k') != 'k'})      # where the iron came off it is raw
        if not s.depth: return q
        px = s.split(q.px); L = AXE[s.axe_level]
        if getattr(s, 'bare', 0): return Cell(px, q.glow)
        y = round(s.wedge_at() + (1 if 0 <= s.c.t - s.struck < 2 else 0)); f = s.side; x0 = -1 if s.big else 2
        for i, dx in enumerate((0, 6) if s.two else (0,)):
            a = axe(s.axe_level, 1, (6, 4.4, 2.8)[s.depth - 1])((round(-L + 2), 0), (4, -14)[i] - (3 if s.c.t - s.struck < 3 else 0)); px.update({(x0 + (u + dx) * f, y + v): c for (u, v), c in a.items()})
        return Cell(px, q.glow)
def chips(c, x, y, up, way, n=6, power=2.4): c.burst('splinter', x, y + 1, up, n, power, 0 if way > 0 else 180, 200, lift=2.2, shape='shard', rest=50, streak=0, life=30); c.burst('blood', x, y + 1, up, n, power, 0 if way > 0 else 180, 150, lift=1.5, life=16)
def wound_on_ground(c, x, y, n=7, s=0):              # what ran out of it stays: a few torn flat stains
    r = random.Random(round(x) + s)
    for _ in range(n): a, b, w = r.gauss(0, 6), r.gauss(0, 2.4), r.randint(2, 5); c.floor(Cell({(i + j % 2, j): 'r' if j else 'w' for i in range(w) for j in range(1 + w // 4)}), x + a, y + b)
BOWLS = ('.....kkkkkk......\n..kkknnbnnnkk....\n.knnwwwrrwwnnkk..\nknuwrrrrrrrwwnnk.\nknwrriirrrrrrwunk\nkuuwrrrrrirrwwunk\n.kuuwwrrrrwwwuuk.\n..kkuuwwwwuuukk..\n.kn.kkkuuukkk.kk.\nknk...kkkk.....nk', '...kkkkk.......\n.kknnnnnkkk....\nknnwwwwwnnnkk..\nknwwrrrrrwwnnk.\nkuuwrriirrrwunk\n.kuuwwrrrrwwuuk\n..kkuuuwwwwuuk.\nknk.kkkuuuukkk.\nkk.....kkkk.knk')
def fall_apart(c, foe, way=1):                       # both halves keel over outward and stay: two dark open shells, no eye, no claw
    foe.bare = True; q = foe.cell().px; foe.hidden = True; t0 = c.t; x, y = foe.x, foe.y; cx = -1 if foe.big else 2; A, B = ({p: v for p, v in q.items() if (p[0] < cx + JAG[int(p[1]) % 24]) == bool(k)} for k in (1, 0)); foe.apart = True; big = 1.4 if foe.big else 1
    for h, sg in ((A, 1), (B, -1)):                  # flesh on the cut side alone
        for y_ in {p[1] for p in h}: row = [p for p in h if p[1] == y_ and (p[0] - cx) * sg > -6]; y_ > -14 and [h.__setitem__(p, c_) for p, c_ in zip(sorted(row, key=lambda p: -p[0] * sg), 'krrw')]
    lie = [Cell(rows(CX - 8, FEET - 8, r)) for r in BOWLS]; lie = [squash(b, big, big) for b in lie]
    def d(sc, t):
        k = t - t0
        if k > 76: return
        u = heavy(min(1, k / 11))
        for i, (h, s_) in enumerate(((A, -1), (B, 1))):
            X, Y = x + s_ * (1 + 9 * big * u), y + (s_ > 0) * 3
            if k < 10: sc.put(ground_(rot(Cell(h), 78 * u * s_)), X, Y, z=-1); continue
            b = lie[i]; j = k - 10; b = squash(b, 1.15, .7) if j < 2 else squash(b, .95, 1.1) if j < 5 else b; g = Cell({p: {'i': 'r', 'r': 'w'}.get(v, v) if j > 14 + noise2(*p) * 12 else v for p, v in b.px.items() if k < 64 or not kept(*p, (k - 64) / 12)}); sc.flat(g, X, Y - 1)
        if k == 10: c.thud(x - 9 * big, y, .5); c.thud(x + 10 * big, y, .5); wound_on_ground(c, x, y, 4)
    c.each.append(d); foe.wound = True
def fissure(c, x, y, f, l, on=None):                 # the ground splits on in the line of the blow, jagged, lips of turf
    t0 = c.t; pts = []; r = random.Random(7); b = 0
    for i in range(l): b += r.choice((-1, 0, 0, 1)) if i % 3 == 0 else 0; b = max(-3, min(3, b)); pts.append((i * f, b))
    had = set()
    def d(sc, t):
        k = t - t0; n = min(l, round(k * 5.5)); px = {}; shut = max(0, k - 46)
        if shut > 14: return
        for i, (a, e) in enumerate(pts[:n]):
            w = max(0, 3.4 * math.sin(min(1, (n - i + 4) / 16) * 1.57) * (1 - i / l * .7) - shut * .28)
            if w < .5: continue
            for j in range(-round(w / 2) - 1, round(w / 2) + 2): px[a, e + j] = 'g' if abs(j) > w / 2 + .3 and j < 0 else 'w' if j > w / 2 - .4 else 'k'
        sc.flat(Cell(px), x, y)
        if n < l:
            a, e = pts[n - 1]; c.burst('dirt', x + a, y + e, 1, 4, 1.5, lift=2.6, shape='chip', rest=26, glow=False); c.burst('turf', x + a, y + e, 1, 2, 1.8, lift=2, shape='leaf', rest=26, glow=False); c.jolt = max(c.jolt, 2)
            for q in near(c, x + a, y + e, 9, 12):
                if id(q) not in had and on: had.add(id(q)); on(q)
    c.each.append(d)
LOW = P(sink=1, lean=.08, near=(5, -6), far=(9, -12), feet=((6, 0), (-5, 0)))
ONE = P(sink=1, lean=.06, near=(6, -8), feet=((6, 0), (-5, 0)))
BARE = P(sink=1, lean=.12, near=(5, -8), far=(9, -10), feet=((6, 0), (-6, 0)))
def axes(level, foes, x=40, y=68):
    c = Wide(seed=100 + level); me = Cut(c, x, y, 'scarf', level); me.lv = level; both(me); me.p = me.rest; me.ang, me.ang2 = me.restang, me.restang2; return c, me, [Log(c, *f) for f in foes]
def both(me): me.weapon, me.offhand = axe(me.lv), axe(me.lv); me.reach_ = me.reach2 = AXE[me.lv] + 2; me.base = AXE[me.lv] - 6; me.rest = LOW; me.restang, me.restang2 = -28, -72
def one(me): me.offhand = None; me.reach2 = 0; me.rest = ONE; me.restang = -40
def bare(me): me.weapon = me.offhand = None; me.rest = BARE
def gap(me, foe, d=23, most=14): return max(-6, min(most, (foe.x - me.x) * me.f - d))
def struck_(c, me, foe, big=1.0):                    # iron on iron on bone: felt in the whole body of the foe
    y = -foe.wedge_at() + 5; x = foe.x + (1 if not foe.big else -1); c.hit(x, foe.y + 3, y + foe.lift, 0, True, round(4 * big), 2 + (big > 1.3)); chips(c, x, foe.y, y - 5, me.f, round(2 * big + 1), 1.8 + big * .5); c.jolt = max(c.jolt, round(2 * big + 1)); foe.stunned = 50; foe.flash = 1; foe.hits += 1
    foe.sq = .8 if not foe.big else .92; c.go(unsquash(foe)); c.thud(foe.x, foe.y, .45 * big)
def unsquash(foe):
    a = foe.sq
    for i in range(7): foe.sq = lerp(a, 1, EASE['out']((i + 1) / 7)) + (.05 if i in (2, 3) else 0); yield
    foe.sq = 1
def plant(me, foe, n=(7, 2, 6)):                     # the far hand, short and hard from over the brow; the hand lets go
    c = me.c; yield from me.play(Key(P(sink=0, lean=-.24, near=(-7, -8), far=(-3, -21), feet=((6, -2), (-5, 0)), plait=-1), n[0], 130, -1, ang2=-150), Key(P(sink=3, lean=.3, near=(-9, -8), far=(10, -16), feet=((10, 0), (-8, 0))), n[1], 150, gap(me, foe) + 1, 'line', True, ang2=2))
    if foe: foe.axe_level = me.lv; foe.drive(me.f); foe.held_ = True; foe.vx = 0; struck_(c, me, foe, .8); one(me)
    yield from me.play(Key(P(sink=3, lean=.26, near=(-7, -7), far=(8, -12), feet=((10, 0), (-8, 0))), n[2], 110))
def hammer(me, foe, n=(6, 3, 5)):                    # round over the back like on a tent peg, the blunt side first
    c = me.c; me.weapon = axe(me.lv, -1); y = foe.wedge_at() + 5; yield from me.play(Key(P(sink=2, lean=-.26, near=(-9, -8), far=(7, -13), feet=((5, 0), (-8, 0)), elbow=-1), n[0], -212, 0), Key(P(sink=2, lean=.24, near=(10, y + 2), far=(-7, -8), feet=((9, 0), (-8, -1))), n[1], -17, gap(me, foe, 22), 'into', True)); foe.drive(me.f); struck_(c, me, foe, 1.15)
    yield from me.play(Key(P(sink=2, lean=.2, near=(9, y - 3), far=(-6, -8), feet=((9, 0), (-8, 0))), 2, -34), Key(P(sink=2, lean=.12, near=(7, -13), far=(-5, -7), feet=((8, 0), (-7, 0))), n[2], -48))
def sledge(me, foe, n=(5, 5, 2, 7)):                 # both hands, off the ground, his whole weight on it
    c = me.c; me.weapon = axe(me.lv, -1); y = foe.wedge_at() + 5; yield from me.play(Key(P(sink=4, lean=.1, near=(-5, -9), far=(-1, -10), feet=((6, 0), (-6, 0)), elbow=-1), n[0], -190, -1), Key(P(sink=0, lean=-.3, near=(-4, -22), far=(-1, -22), feet=((6, -3), (-6, -2)), tail=4, plait=-3), n[1], -165, gap(me, foe, 24) * .6, lift=11), Key(P(sink=5, lean=.42, near=(9, y + 6), far=(7, y + 8), feet=((9, 0), (-8, 0)), tail=9, plait=3), n[2], -14, gap(me, foe, 22) * .4, 'line', True, lift=0)); foe.drive(me.f); struck_(c, me, foe, 1.9); c.dust(me.x + 6, me.y, 7, 1); c.dust(me.x - 6, me.y, 7, -1)
    yield from me.play(Key(P(sink=4, lean=.3, near=(8, -11), far=(6, -9), feet=((9, 0), (-8, 0))), n[3], -30))
def tear(me, foe, on=None, pull=9):                  # a boot on it, the haft in the fist, his back does the rest
    c = me.c; d = foe.depth; two = foe.two; h = foe.wedge_at(); g = (foe.x - me.x) * me.f; yield from me.play(Key(P(sink=2, lean=.2, near=(-6, -7), far=(11, h + 1), feet=((8, 0), (-6, 0))), 4, 120 if me.weapon else None, gap(me, foe, 24)))
    pose = P(sink=3, lean=-.2, near=(-8, -6) if not two else (9, h + 2), far=(10, h + 1), feet=((12, -7), (-6, 0)), plait=2); yield from me.play(Key(pose, 4, 150 if me.weapon else None)); x = foe.x; me.tremble = 1
    for i in range(pull): foe.x = x - me.f * (1.5 * i / pull + i % 2); foe.lean = -.03 * me.f * i / 2; foe.struck = c.t - 5; me.p = pose.mix(P(sink=4, lean=-.34, near=pose.near, far=(9, h + 1), feet=pose.feet, hat=(0, 0)), i / pull); c.burst('blood', foe.x, foe.y + 1, -h, 1, 1.4, -90, 90, lift=1.5, life=14) if i % 3 == 0 else None; yield
    me.tremble = 0; foe.lean = 0; foe.x = x; both(me) if me.weapon or two else None
    if not me.weapon: me.offhand = axe(me.lv); me.reach2 = AXE[me.lv] + 2
    me.ang2 = 5; f = me.f; up = -h
    if on: on(foe, d)
    foe.held_ = False; c.stop = max(c.stop, 2 + (d > 2)); yield from me.play(Key(P(sink=1, lean=-.42, near=(-10, -9), far=(-2, -21), feet=((8, -3), (-4, 0)), tail=5, plait=4), 3, 160, -5, 'line', True, ang2=-125), Key(P(sink=3, lean=-.2, near=(-9, -8), far=(-4, -20), feet=((8, 0), (-8, 0))), 6, 170, -5, ang2=-150)); c.dust(me.x + 6 * f, me.y, 6, f)
def opened(c, me, level):                            # what tearing out does, by how deep it sat
    def on(foe, d):
        f = me.f; up = 12 if not foe.big else 16; x, y = foe.x, foe.y
        chips(c, x, y, up, f, 5 * d, 2 + d * .6); spray(c, x, y, up, f, d); wound_on_ground(c, x + 6 * f, y, 1 + d)
        if foe.big: plate(c, foe, d); foe.free(); foe.hit(2.5 * d * f, stun=20 + 16 * d, size=1 + d * .3); foe.lean = .06 * d * f; return
        if level == 3 and d == 3: foe.struck = -99; fall_apart(c, foe, f); fissure(c, x + 4 * f, y + 1, f, 70, lambda q: (q.hit(1.4 * f, 0, 3.6, 30, 9 * f, None, 1.4), c.go(after(2, iter_(lambda: q.wreck(1.6, 12, f)))) if q.hits > 0 and not q.big else None)); c.jolt = 6; return
        foe.free()
        if d >= 2 and level >= 2: foe.wreck(2.1 + .3 * d, 12, 2.2 * f); wedge_burst(c, me, x, y, up, f, 34 + 10 * level)
        else: foe.hit((1.4 + .7 * d) * f, -2.4 if level == 1 else -.75, 2 + .5 * d, 46, (3 + 2 * d) * f, None, 1.4); level == 1 and d > 1 and spent(c, foe)      # whole, and so far up the field that he does not run into it
    return on
def iter_(fn): fn(); yield
def spent(c, foe, n=30): c.go(after(n, iter_(lambda: foe.hidden or heap(c, foe, 9, 34, {'o': 'u', 'u': 'w', 's': 'u', 'W': 'y', 'y': 'b', 'b': 'n'}))))      # thrown whole it lies a while, then its legs give
def plate(c, foe, d):                                # the big one keeps its body, but a slab of its iron comes off with the axe
    r = random.Random(d); 
    for i in range(d): w = 5 - i; c.pieces.append(Piece(ink({(a, b): 's' if b < -1 else 'o' if a < 1 else 'u' for a in range(-w // 2, w // 2 + 2) for b in range(-3, 3) if abs(a * 1.2 + b * .7) + abs(b) < 5 - (a + b) % 2}), foe.x - 4, foe.y + 3, 14 + i * 3, -1.6 + i * 1.1, .5, 3 + .4 * i, .28, .15, 80))
    foe.scar = True
def spray(c, x, y, up, f, d):                        # the wound opens: a torn fan of red out of the crack, that way the axe went
    t0 = c.t; seed = random.randrange(99); n = 5 + d
    def dr(sc, t):
        k = t - t0
        if k >= n: return
        L = (9 + 6 * d) * EASE['out'](min(1, (k + 1) / 3)); px = {}
        def fn(u, v):
            if u < (k - 2) * 4 or u > L: return
            q = u / L; h = (1.2 + d) * math.sin(min(1, q * 1.3 + .1) * 2.6) ; j = abs(v - (soft(u + seed, k, 3) - .5) * 3)
            if j > h * (1.2 - .5 * q) or soft(u * 1.3 + seed, v * 2 + 20, 4) < (k - 1) * .13 + q * .22: return
            return 'i' if j < h * .3 and k < 2 else 'r' if v < h * .3 else 'w'
        for a in (-118, -62): px.update(shape(fn, a, (L, 8)))
        sc.put(Cell({(a * f, b): v for (a, b), v in (ink(px) if k < 4 else px).items()}, True), x, y + 2, lift=up, shadow=False, z=3)
    c.each.append(dr)
def wedge_burst(c, me, x, y, up, f, far):            # what is split flies on as a wedge of splinters: the ones behind it take it
    t0 = c.t; had = set(); seed = random.randrange(50); bits = [(random.uniform(-1, 1), random.uniform(.75, 1.15), random.choice('sooy')) for _ in range(9)]; c.jolt = 4
    def d(sc, t):
        k = t - t0
        if k > 8: return
        head = far * EASE['out']((k + 1) / 7)
        for side, v, tone in bits:
            u = head * v; l = (10, 12, 10, 7, 5, 4, 3, 2, 1)[k]; w = side * u * .42; a = math.atan2(side * .3, 1); px = {}
            for i in range(l):
                for j in range(-1, 2):
                    if abs(j) < 2 * (1 - abs(i / l - .3)): px[round(-math.cos(a) * i), round(-math.sin(a) * i * .8) + j] = 'W' if i < 2 else tone if j < 1 else 'u'
            sc.put(Cell({(p * f, q): z for (p, q), z in ink(px).items()}, True), x + u * f, y + w * .5, lift=up - side * u * .16 - k * .6, shadow=k < 6, z=2)
        for q in c.foes:
            if q.hidden or id(q) in had or not 0 < (q.x - x) * f < head + 6 or abs(q.y - y) > 8 + (q.x - x) * f * .3: continue
            had.add(id(q)); q.hit(3.4 * f, (q.y - y) * .06, 2.2, 28, 8 * f, None, 1.5); chips(c, q.x, q.y, 9, f, 5)
    c.each.append(d)
class Fly:                                           # the wedge knocked on through: it turns over in the air and bites into the next
    def __init__(s, c, me, foe, level, depth): s.c, s.me, s.level, s.depth, s.x, s.y, s.f, s.t, s.up, s.done = c, me, level, depth, foe.x, foe.y, me.f, 0, 14, False; s.had = {id(foe)}; s.stuck = None; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.done: return
        s.t += 1; s.x += 6.2 * s.f; a = axe(s.level); L = AXE[s.level]
        for i in (2, 1, 0):
            q = a((0, 0), s.t * 62 - i * 38 - 30); m = math.radians(s.t * 62 - i * 38 - 30); q = {(x - round(math.cos(m) * L * .6), y - round(math.sin(m) * L * .6)): v for (x, y), v in q.items()}
            if i: q = {p: 'y' if i == 1 else 'b' for p, v in q.items() if v in 'Wyb' and (i == 1 or (p[0] + p[1]) % 2)}
            sc.put(Cell({(x * s.f, y): v for (x, y), v in q.items()}, True), s.x - i * 3.4 * s.f, s.y + 2, lift=s.up, shadow=i == 0, z=3 - i)
        rest = [q for q in s.c.foes if not q.hidden and id(q) not in s.had and -4 < (q.x - s.x) * s.f < 72 and abs(q.y - s.y) < 13]
        for q in rest:
            if abs(q.x - s.x) > 7: continue
            s.had.add(id(q)); last = len(rest) == 1
            if s.level == 3 and not last and not q.big: q.drive(s.f, 3); q.axe_level = 3; chips(s.c, q.x, q.y, 12, s.f, 9); spray(s.c, q.x, q.y, 12, s.f, 2); s.c.stop = 2; q.free(); fall_apart(s.c, q); s.y = lerp(s.y, max(rest, key=lambda z: abs(z.x - s.x)).y, .5)
            else: q.axe_level = s.level; q.drive(s.f, s.depth); q.held_ = True; struck_(s.c, s.me, q, 1.3); q.vx = 2.4 * s.f; s.done = True; s.stuck = q
            return
def flat_turn(c, me, n=5, R=21):                     # the smear of a blow that goes round him level: a torn oval band, open at its tail
    t0 = c.t; f = me.f
    def d(sc, t):
        k = t - t0
        if k > n + 2: return
        head = -200 + 250 * min(1, (k + 1) / n); tail = head - (150 if k < n else 150 - (k - n + 1) * 45); back, front = {}, {}; a = tail
        while a < head:
            q = (a - tail) / (head - tail); r = math.radians(a); w = 1 + 4.5 * q
            for j in range(round(w * 2)):
                rr = R - j / 2; x, y = round(math.cos(r) * rr * f), round(math.sin(r) * rr * .42)
                if noise2(int(a / 9), j // 2, 6) > q * 2.2 + .1: continue
                (front if math.sin(r) > 0 else back)[x, y] = 'W' if j < 2 and q > .4 else 'y' if q > .3 else 'b'
            a += 1.5
        if back: sc.put(Cell(ink(back), True), me.x, me.y - 2, lift=9, shadow=False, z=-1)
        if front: sc.put(Cell(ink(front), True), me.x, me.y + 3, lift=12, shadow=False, z=2)
    c.each.append(d)
def through(me, foe, hold=8, depth=1):               # held: once round on his heel, and the wedge goes on into the next
    c = me.c; me.weapon = axe(me.lv, -1); g = gap(me, foe, 25, 10); yield from me.play(Key(P(sink=4, lean=-.22, near=(-10, -8), far=(-5, -9), feet=((8, 0), (-7, 0)), elbow=-1), 7, -186, g * .3)); me.tremble = 1; yield from me.play(Key(P(sink=5, lean=-.3, near=(-11, -8), far=(-6, -9), feet=((8, 0), (-7, 0)), elbow=-1), hold, -192)); me.tremble = 0; flat_turn(c, me)
    me.dir = 'left' if me.f > 0 else 'right'; turn = P(sink=3, lean=-.1, near=(10, -10), far=(7, -11), feet=((6, 0), (-6, -1)), tail=9, plait=-5); me.p = turn; me.ang = -8; yield from me.play(Key(turn, 2, -4)); me.dir = 'left' if me.f > 0 else 'right'; me.ang = -4
    hitp = P(sink=3, lean=.3, near=(11, -14), far=(8, -13), feet=((11, 0), (-9, 0)), tail=9, plait=4); me.p = hitp.mix(turn, .3); yield from me.play(Key(hitp, 1, -4, g * .7, 'line')); d = max(depth, foe.depth); struck_(c, me, foe, 1.6); c.stop = 3; x = foe.x; foe.held_ = False; spray(c, x, foe.y, 12, me.f, min(3, d)); w = Fly(c, me, foe, me.lv, depth)
    if me.lv == 3 and not foe.big: foe.drive(me.f, 3); foe.free(); fall_apart(c, foe)
    elif me.lv == 2 and not foe.big: foe.free(); foe.wreck(2.4, 13, 1.6 * me.f)
    else: foe.free(); foe.hit(2.4 * me.f, -2.4 if me.lv == 1 else -1, 3, 40, 9 * me.f, None, 1.6); spent(c, foe)
    yield from me.play(Key(P(sink=3, lean=.34, near=(9, -16), far=(6, -15), feet=((11, 0), (-9, 0)), tail=6), 7, -40, 2))
    for _ in range(16):
        if w.done: break
        yield
    return w
def rush(me, foe, far=22, run=16, n=12):                   # held light: in behind both axes, both go in, he shoves it before him
    c = me.c; back_ = P(sink=3, lean=.2, near=(-8, -8), far=(-3, -10), feet=((6, 0), (-6, 0))); yield from me.play(Key(back_, 6, -196, -1, ang2=-170)); yield from me.go(max(4, (foe.x - me.x) * me.f - 34) * me.f, 3.6, True, back_, False)
    yield from me.play(Key(P(sink=1, lean=.1, near=(-3, -20), far=(1, -21), feet=((8, -3), (-6, 0)), tail=8), 3, -130, 4, 'line', ang2=-120), Key(P(sink=4, lean=.42, near=(10, -14), far=(11, -16), feet=((12, 0), (-9, 0)), tail=9), 2, 8, gap(me, foe, 23), 'line', True, ang2=0)); foe.axe_level = me.lv; foe.two = True; foe.drive(me.f, 2); foe.held_ = True; struck_(c, me, foe, 1.5); bare(me)
    if foe.big: far = 5
    x0, m0 = foe.x, me.x
    for i in range(n):                               # it goes backwards, heels in the turf
        k = EASE['out']((i + 1) / n); foe.x, me.x = x0 + far * k * me.f, m0 + far * k * me.f; st = RUN[i // 2 % 6]; me.p = P(sink=4, lean=.42, near=(9, foe.wedge_at() + 2), far=(11, foe.wedge_at()), feet=(st[0], st[1]), tail=7); foe.lean = .12 * (1 - k) * me.f
        if i % 2 == 0 and i < 9: c.burst('dirt', foe.x + 8 * me.f, foe.y, 1, 4, 1.8, 0 if me.f > 0 else 180, 90, lift=1.6, shape='chip', rest=30, glow=False); c.burst('turf', foe.x + 8 * me.f, foe.y, 1, 3, 1.8, lift=1.5, shape='leaf', rest=24, glow=False)
        yield
    foe.lean = 0; [c.gouge(x0 + far * .5 * me.f + 2, foe.y - 1 + 3 * i, 0, far) for i in range(2)] if far > 9 else None
def close(me, foe, d=27, run=False, speed=2.0): dx = foe.x - me.x - d * (1 if foe.x > me.x else -1); return me.go(dx, speed, run, me.rest) if abs(dx) > 3 else iter(())
def a_light(level):
    c, me, (A, B, C) = axes(level, ((72, 68), (190 + 14 * (level == 1), 68), (214 + 22 * (level == 1), 76)), 34); come(me, B, C, d=44); B.speed = C.speed = .5
    def run():
        yield from me.stand(9); yield from close(me, A); yield from plant(me, A); yield from hammer(me, A)
        yield from sledge(me, A) if level > 1 else hammer(me, A)
        yield from me.settle(4); yield from tear(me, A, opened(c, me, level), 6); yield from me.settle(5)
        q = next(f for f in (B, C) if not f.hidden); yield from rush(me, q, 14 + 6 * level); yield from tear(me, q, opened(c, me, level), 5); yield from me.settle(8); yield from me.stand(16)
    return c.film(run(), n=(196, 200, 200)[level - 1])
def come(me, *foes, d=26, speed=.45):                # they walk at him and stop a body's length off
    for i, q in enumerate(foes): q.speed = speed; y = q.y; q.way = lambda q=q, y=y: (me.x + (d + 4 * foes.index(q)) * (1 if q.x > me.x else -1), lerp(q.y, me.y, .6) if abs(q.x - me.x) < 50 else y)
def lunge(foe, me, reach_=20, n=(9, 3, 9), on=None): # a foe's blow with the frames it has: it leans back, then its whole body comes
    foe.held_ = True; f = 1 if me.x > foe.x else -1; foe.dir = 'right' if f > 0 else 'left'; x = foe.x
    for i in range(n[0]): foe.lean = -.24 * f * ease((i + 1) / n[0]); foe.x = x - 4 * f * ease((i + 1) / n[0]); foe.sq = 1 - .08 * (i + 1) / n[0]; yield
    for i in range(n[1]): foe.sq = 1; foe.lean = .42 * f; foe.x += (reach_ + 4) / n[1] * f; yield
    foe.c.thud(foe.x + 9 * f, foe.y, .9 if foe.big else .5)
    if on: on()
    for i in range(n[2]): foe.lean = .42 * f * (1 - ease((i + 1) / n[2])); yield
    foe.lean = 0; foe.held_ = False
def a_heavy(level):
    c, me, (A, B, C, D) = axes(level, ((66, 68), (134, 67), (166, 70), (194, 68)), 41); B.solid = True; A.axe_level = level; A.drive(1); A.held_ = True; A.struck = -50; one(me); me.p = me.rest; me.ang = me.restang
    if level == 1: D.hidden = True
    def run():
        yield from me.stand(4); yield from hammer(me, A, (6, 3, 3))
        if level > 1: yield from sledge(me, A, (3, 4, 2, 4))
        yield from tear(me, A, opened(c, me, level), 8); yield from me.settle(4)
        N = next(q for q in (B, C) if not q.hidden); come(me, N, d=27); yield from close(me, N, 25, True, 3.6); level == 2 or (setattr(N, 'way', None), setattr(N, 'dir', 'left')); yield from plant(me, N, (5, 2, 5 if level == 3 else 2)); w = yield from through(me, N, 5, min(2, level))
        q = w.stuck; yield from me.settle(4)
        if q: yield from close(me, q, 24, True, 3.6); yield from tear(me, q, opened(c, me, level), 4)
        yield from me.settle(6); yield from me.stand(13)
    return c.film(run(), n=(180, 192, 200)[level - 1])
def a_big(level):
    c, me, (G,) = axes(level, ((104, 68, True),), 30)
    def run():
        yield from me.stand(5); yield from close(me, G, 27); yield from plant(me, G); yield from hammer(me, G); G.drive(1, 0); c.go(lunge(G, me, 14)); yield from wait(5)
        yield from me.dash(52, 8); me.dir = 'left'; G.dir = 'right'; one(me); yield from me.play(Key(ONE, 5, -40)); G.held_ = True; yield from wait(5); G.lean = 0
        yield from sledge(me, G); yield from me.settle(4); yield from tear(me, G, opened(c, me, level), 12); yield from me.settle(8); c.go(lunge(G, me, 6)); yield from me.go(16, 1.4, hold=LOW, turn=False); yield from me.settle(6); yield from me.stand(16)
    return c.film(run(), n=192)
def a_fight(level):
    c, me, (A, B, C, D, G) = axes(level, ((78, 66), (150, 73), (180, 66), (-12, 72, False, 'right'), (270, 68, True)), 30); C.speed = .4; on = opened(c, me, level)
    def run():
        yield from me.stand(4); come(me, B, C, d=30); C.speed = .3; yield from me.go(12, 3, hold=LOW); yield from plant(me, A, (5, 2, 1)); w = yield from through(me, A, 2, 2); q = w.stuck or next((z for z in (C, B, G) if not z.hidden))
        yield from close(me, q, 26, True, 4); yield from sledge(me, q, (2, 5, 2, 1)); yield from tear(me, q, on, 3)
        D.x = max(D.x, me.x - 56); D.way = lambda: (me.x - 24, me.y); D.speed = 1.6; me.dir = 'left'; yield from rush(me, D, 8, 8, 5); G.x = min(G.x, me.x + 60); G.way = lambda: (me.x + 30, 68); G.speed = 1; yield from tear(me, D, on, 1)
        me.dir = 'right'; yield from close(me, G, 26, True, 4.2); yield from plant(me, G, (4, 2, 1)); c.go(lunge(G, me, 7, (6, 3, 8), lambda: (hurt(me), c.hit(me.x + 7, 71, 18, 0, True, 6, 3)))); yield from me.play(Key(P(sink=2, lean=-.06, near=(-5, -9), far=(8, -15), feet=((7, 0), (-6, 0))), 5, 150, -1), Key(P(sink=3, lean=.04, near=(-6, -9), far=(8, -17), feet=((7, 0), (-6, 0))), 6, 155), Key(P(sink=2, lean=-.56, near=(-11, -12), far=(4, -17), feet=((9, -4), (-4, 0)), head=(-2, 1), hat=(-1, -2), tail=6, plait=4), 4, 175, -15, 'out'), Key(P(sink=5, lean=.16, near=(-7, -8), far=(6, -5), feet=((8, 0), (-9, 0)), plait=-3), 2, 120, -4)); G.held_ = True
        yield from sledge(me, G, (3, 4, 2, 1)); G.drive(-1); c.flash = 2; yield from tear(me, G, big_end(c, me), 3); yield from me.settle(6); yield from me.stand(9)
    return c.film(run(), n=230)
def hurt(me):
    me.flash = 2; me.c.jolt = 4; me.c.stop = 2; me.c.burst('blood', me.x, me.y + 1, 14, 9, 2.6, 180 if me.f > 0 else 0, 90, lift=1.4, life=18)
def big_end(c, me):                                  # level 3, all the way in: even the big one comes apart, where it stands
    def on(foe, d): f = me.f; chips(c, foe.x, foe.y, 16, f, 12, 3.4); spray(c, foe.x, foe.y, 17, f, 4); plate(c, foe, 3); foe.struck = -99; fall_apart(c, foe, f); fissure(c, foe.x + 6 * f, foe.y + 1, f, 60); c.jolt = 6
    return on
# b. the flask empties into him: he sways, his blows go wide and low, and all he drank comes back out over the match as fire
BOTTLE = {1: 10, 2: 12, 3: 14}
def flask(level, d, tipped=False):                   # held by the neck; what is left in it is the count; tipped, the rum runs to the neck
    L = BOTTLE[level]; body = (3.2, 4.4, 5.2)[level - 1]
    def draw(at, ang):
        def fn(u, v):
            if -2 <= u < -.6 and abs(v) < 1.2: return 's' if tipped else 'u'
            if -.6 <= u < L * .36: return 's' if -.6 <= u < .5 and abs(v) < 2 else ('o' if tipped and v > -.5 else 'b') if abs(v) < 1.3 else None
            k = (u - L * .36) / (L * .64)
            if not 0 <= k <= 1: return
            w = body * (min(1, .45 + k * 1.6) if level == 1 else math.sin(min(1, k * 1.15 + .2) * math.pi * .86) ** .6 if k < .95 else .6)
            if abs(v) > w: return
            if level == 3 and .3 < k < .42: return 's' if int(v + 9) % 3 else 'o'
            if v < -w + 1.3: return 'W' if .3 < k < .7 else 'y'
            return ('s' if v < 0 else 'o') if (k < .96 - d / 3 * .9 if tipped else k > d / 3 * .86 + .04) else 'n' if v > w - 1.4 else 'b'
        return ink(shape(fn, ang, (L + 2, 7), at))
    return draw, L
def match(c):
    def draw(at, ang):
        a = math.radians(ang); px = {(at[0] + round(math.cos(a) * i), at[1] + round(math.sin(a) * i)): 'u' if i < 5 else 'k' for i in range(-1, 6)}; x, y = at[0] + round(math.cos(a) * 6), at[1] + round(math.sin(a) * 6); b = c.t % 6 < 3; px = ink(px)
        px.update({(x, y): 'W', (x, y - 1): 's', (x - 1, y): 'o', (x + 1, y): 'o' if b else 's', (x, y - 2): 'o' if b else 's', (x - b, y - 3): 'r' if b else 'o', (x, y + 1): 'r'}); return px
    return draw
class Drunk(Cut):                                    # what he drank sways him from the feet up: he steps after his own weight, the head comes late
    d = 0; still = False; left = 0; y0 = 68
    def live(s):
        p = super().live(); t = s.c.t * .15; k, m = math.sin(t), math.sin(t - .9); d = s.d
        if d and not s.still:
            p.lean += k * (.05 + .1 * d); p.head = (p.head[0] + m * .8 * d, p.head[1] + abs(m) * .45 * d); p.sink += .6 * d * abs(k); p.plait += -m * 1.3 * d; p.tail = max(p.tail, -k * 1.3 * d); p.near = p.near and (p.near[0] - m * d * .9, p.near[1] + k * .8 * d); p.far = p.far and (p.far[0] - k * .5 * d, p.far[1] - m * .8 * d)
            if s.calm and p.feet: (a, b), (e, g) = p.feet; p.feet = ((a + (1.2 * d * max(0, k)), b - (k > .3) * (math.cos(t) > 0) * (d > 1)), (e + 1.2 * d * min(0, k), g - (k < -.3) * (math.cos(t) < 0) * (d > 1)))
        return p
    def tick(s):
        super().tick()
        if s.d and s.calm is False and abs(s.vx) > .5 and not s.still: s.y += (s.y0 + 1.6 * s.d * math.sin(s.c.t * .15) - s.y) * .3
        elif s.d == 0: s.y += (s.y0 - s.y) * .1
def rum(level, foes, x=40, y=68, **k):
    c = Wide(seed=140 + level, **k); me = Drunk(c, x, y, 'scarf', level); me.lv = level; me.d = 0; c.wet = []; me.offhand = match(c); me.rest = P(sink=1, lean=.06, near=(4, -8), far=(10, -11), feet=((5, 0), (-5, 0))); me.p = me.rest; me.restang = me.ang = 18; me.restang2 = me.ang2 = -62; me.tone = ('s', 'o', 'u'); me.base = 5; fill(me); return c, me, [Log(c, *f) for f in foes]
def fill(me): me.weapon, me.reach_ = flask(me.lv, me.d)
def spill(c, x, y, f, n):                            # drops off a wide blow lie wet in the grass; from level 2 they take fire
    c.burst('ssoo', x, y, 7, n, 2, 0 if f > 0 else 180, 90, lift=1.2, streak=3, life=20, glow=False)
    for i in range(n): a, b = x + f * random.uniform(-4, 16), y + random.uniform(-5, 6); c.wet.append((a, b)); c.floor(Cell({(0, 0): 'o', (1, 0): 's', (2, 0): 'o', (1, 1): 'u', (0, 1): 'u'}), a, b)
def drink(me, n=1):                                  # the neck at his lips, his head goes back with it, a third goes down at each swallow
    c = me.c; me.still = True; yield from me.play(Key(P(sink=1, lean=.02, near=(7, -11), far=(7, -5), feet=((5, 0), (-6, 0)), head=(0, 1)), 4, -30, how='both', ang2=-20)); me.sip = -28; me.tilt = -5; me.left = me.d
    for i in range(n):
        d0 = me.left; a0, b0 = me.tilt, me.sip; up = P(sink=1, lean=-.16 - .04 * i, near=(7, -12), far=(3, -4), feet=((6, 0), (-6, 0)), plait=1); p0 = me.p
        for j in range(8 if i == 0 else 9): k = EASE['both'](min(1, (j + 1) / 5)); g = j > 4; me.p = p0.mix(up, k); me.p.sink += (0, 1, 0)[min(2, j - 5)] if g else 0; me.tilt = lerp(a0, -24 - 3 * i, k) + (2 if j == 6 else 0); me.sip = lerp(b0, -44 - 8 * i, k) + (3 if j == 6 else 0); me.left = d0 + min(1, max(0, j - 2) / 5); j == 6 and c.burst('ssoo', *me.world((9, -11))[:2], 10, 2, .5, lift=.3, streak=0, life=14, glow=False); yield
        me.d = min(3, me.d + 1)
    for j in range(3): me.tilt *= .5; me.sip += 14; yield
    me.sip = None; me.tilt = 0; fill(me); me.ang = 0; me.p = P(sink=1, lean=-.06, near=(8, -11), far=(4, -5), feet=((6, 0), (-6, 0))); yield from me.play(Key(P(sink=3, lean=.2, near=(4, -5), far=(8, -8), feet=((9, 0), (-5, 0)), head=(2, 1), plait=-3), 5, 40, ang2=-50)); me.still = False
def oval(c, me, n, R, a0, a1, up=8, tones='Wso', flat=.42, wide=4.5):       # the torn band of a level blow, in what the weapon is made of
    t0 = c.t; f = me.f; seed = random.randrange(40)
    def d(sc, t):
        k = t - t0
        if k > n + 3: return
        head = lerp(a0, a1, min(1, (k + 1) / n)); tail = lerp(a0, a1, max(0, (k - n * .4) / (n + 3) * 1.1)); px = {}; m = max(8, round(abs(head - tail) * R / 40))
        for i in range(m + 1):
            q = i / m; r = math.radians(lerp(tail, head, q)); w = .6 + wide * math.sin(min(1, q * 1.12) * math.pi * .8)
            for j in range(round(w * 2)):
                rr = R - j / 2
                if noise2(int(q * 14), j // 2, seed) < (k - n + 1) * .2 or noise2(int(q * 20), j // 2, seed) > q * 3 + .25: continue
                px[round(math.cos(r) * rr * f), round(math.sin(r) * rr * flat)] = tones[0] if j < 2 and q > .35 else tones[1] if j < w * 1.3 else tones[2]
        if px: sc.put(Cell(ink(px), True), me.x, me.y + 4, lift=up + 4, shadow=False, z=2)
    c.each.append(d)
def struck2(c, me, reach_, power, up=0, back=0, dy=12, ang=None, spill_=3):
    got = ahead(c, reach_, dy, back)
    for q in got: q.hit(power * (1 if q.x >= me.x else -1), 0, up, 18, 6 * me.f if up else 0, ang, 1); c.stop = 2; c.jolt = max(c.jolt, 2)
    if me.lv > 1 or got: spill(c, me.x + 14 * me.f, me.y, me.f, spill_ + me.d)
    return got
def fist(me, n=(4, 2, 5)):                           # the match hand: short and straight sober, from far behind drunk
    d = me.d; me.still = True; yield from me.play(Key(P(sink=1 + d * .5, lean=-.14 - .05 * d, near=(-6, -7), far=(-4 - d, -10), feet=((5, 0), (-7, 0)), elbow=-1), n[0] + d, 30, -1, ang2=-150), Key(P(sink=2 + d * .6, lean=.32 + .05 * d, near=(-9, -8), far=(13, -11 + d), feet=((10 + d, 0), (-8, 0))), n[1], 60, 6 + 3 * d, 'line', True, ang2=-10)); X, Y, U = me.world((13, -11 + d)); got = struck2(me.c, me, 20, 1.6 + .5 * d, spill_=0)
    if got: me.c.hit(X + 5 * me.f, Y + 3, U, 0, True, 4, 2)
    yield from me.play(Key(P(sink=2 + d * .6, lean=.24, near=(-7, -7), far=(10, -9 + d), feet=((10 + d, 0), (-8, 0))), n[2], 40, 1, ang2=-30)); me.still = False; return got
def sweep(me, n=(5, 4, 7)):                          # the bottle low through the legs of all that is round him, wider the more he drank
    d = me.d; c = me.c; f = me.f; me.still = True; yield from me.play(Key(P(sink=2 + d, lean=-.1 - .08 * d, near=(-10, -8), far=(6, -9), feet=((6, 0), (-7 - d, 0)), elbow=-1), n[0] + d, 172, -1)); R = 19 + 4 * d; oval(c, me, n[1], R, 200, -20 - 40 * (d > 1) - 60 * (d > 2), 3, 'Wso', .4, 3 + d)
    yield from me.play(Key(P(sink=4 + d, lean=.12, near=(-2, -4), far=(-3, -10), feet=((8, 0), (-7, 0)), tail=4), 1, 60, 3, 'line'), Key(P(sink=3 + d, lean=.3 + .06 * d, near=(11, -6), far=(-8, -11), feet=((11, 0), (-8, 0)), tail=7, plait=3), 1, -8, 5 + 2 * d, 'line')); got = struck2(c, me, R + 3, 2 + .6 * d, 1.2 * (d > 0), 18 if d > 1 else 0, 10 + 3 * d, 8)
    yield from me.play(Key(P(sink=3 + d, lean=.34 + .05 * d, near=(8, -13), far=(-7, -9), feet=((11, 0), (-6, -1)), tail=4, head=(1, d * .5)), n[2], -70, 3 + d, 'out')); me.still = False; return got
def topple(me, n=(6, 3, 8)):                         # he goes over forward, and at the last the bottle comes round over his head
    d = me.d; c = me.c; me.still = True; me.base = me.reach_ - 6; me.tone = ('W', 's', 'o'); yield from me.play(Key(P(sink=3, lean=.2, near=(-9, -12), far=(7, -9), feet=((2, 0), (-8, 0)), head=(1, 1)), n[0], -150, 2, 'both'), Key(P(sink=2, lean=.5, near=(-3, -22), far=(11, -7), feet=((7, 0), (-10, -3)), tail=8), 2, -115, 6 + 2 * d, 'into'), Key(P(sink=6, lean=.56, near=(11, -9), far=(9, -4), feet=((12, 0), (-10, -1)), tail=10, plait=4), n[1], 24, 5 + 2 * d, 'line', True)); got = struck2(c, me, 29, 3 + .5 * d, 1.8, 0, 12, 35, 5); c.thud(me.x + 22 * me.f, me.y, .7 + .15 * d); c.stop = 3 if got else 0
    yield from me.play(Key(P(sink=6, lean=.5, near=(10, -7), far=(8, -3), feet=((12, 0), (-9, 0)), head=(0, 1)), n[2] - 3, 34, 1), Key(P(sink=4, lean=.2, near=(6, -6), far=(9, -8), feet=((9, 0), (-6, 0))), 5, 26, how='both')); me.still = False; me.base = 5; return got
class Flame:                                         # fire as it is: hot lumps shot from his mouth that swell, roll over, slow down, rise and tear
    def __init__(s, c, y, z=1): s.c, s.y, s.b, s.z = c, y, [], z; c.each.append(s.draw); s.seed = random.randrange(90)
    def add(s, x, h, vx, vh, r0, r1, life, wait=0): s.b.append([x, h, vx, vh, r0, r1, life, -wait, random.uniform(-1, 1)])
    def draw(s, sc, t):
        px = {}; live = []
        for b in s.b:
            b[7] += 1
            if b[7] <= 0: live.append(b); continue
            k = b[7] / b[6]
            if k >= 1: continue
            b[0] += b[2]; b[1] += b[3]; b[2] *= .87; b[3] = b[3] * .87 + .1 * k * 1.6; b[1] = max(b[1], 1); live.append(b); r = lerp(b[4], b[5], EASE['out'](min(1, k * 1.5))) * (1 if k < .6 else 1 - (k - .6) * 1.1); hot = 1.18 - k * .95; sp = min(1.5, abs(b[2]) * .24); X, H = b[0], -b[1]; ca, sa = math.cos(b[8] * 3 + t * .3 * b[8]), math.sin(b[8] * 3 + t * .3 * b[8])
            for x in range(math.floor(X - r * (1 + sp)) - 1, math.ceil(X + r * (1 + sp)) + 2):
                for y in range(math.floor(H - r) - 1, min(4, math.ceil(H + r) + 2)):
                    u, v = (x - X) / (r * (1 + sp)), (y - H) / r; q = u * u + v * v
                    if q > 1.3: continue
                    n_ = soft((x - X) * .42 + (u * ca - v * sa) * 1.6 + s.seed + b[8] * 50 - t * .5, (y - H) * .95 + (u * sa + v * ca) * 1.6 + 30, 4) - .5; e = hot * (1 - q * .55) + n_ * (.55 + 1.15 * k)
                    if e > px.get((x, y), .3): px[x, y] = e
        s.b = live
        if not px: return
        out_ = {p: 'W' if e > 1.0 else 's' if e > .74 else 'o' if e > .54 else 'r' for p, e in px.items()}
        for p in list(out_):                         # no lone px, a wine edge on the grass
            if sum((p[0] + a, p[1] + b) in px for a, b in N4) < 2: del out_[p]
        for x, y in list(out_):
            for a, b in N4: out_.setdefault((x + a, y + b), 'w')
        x0 = round(s.c.me.x); sc.put(Cell({(x - x0, y): v for (x, y), v in out_.items()}, True), x0, s.y + s.z, shadow=False)
class Blaze:                                         # what burns on in the grass: a few tongues that lean, split and go out one by one
    def __init__(s, c, x, y, life=50, size=1.0, wait=0): s.c, s.x, s.y, s.life, s.size, s.t0, s.seed = c, x, y, life, size, c.t + wait, random.randrange(99); c.each.append(s.draw); s.black = False
    def draw(s, sc, t):
        k = t - s.t0
        if k < 0 or k > s.life: return
        if not s.black: s.black = True; s.c.scorch(s.x, s.y, 5 * s.size)
        g = min(1, k / 4) * min(1, (s.life - k) / 14); px = {}; W = 5 * s.size
        for x in range(-round(W) - 1, round(W) + 2):
            h = (1 - (x / (W + 1)) ** 2) * 13 * s.size * g * (.35 + .95 * soft(x * 1.7 + s.seed, t * .8 + s.seed, 7))
            for j in range(round(h)): q = j / h; px[x + round(math.sin(t * .4 + j * .4 + s.seed) * q * 1.6), -j] = 'W' if q < .22 and h > 5 else 's' if q < .5 else 'o' if q < .78 else 'r'
        for x, y in list(px):
            for a, b in N4[:2] + N4[3:]: px.setdefault((x + a, y + b), 'w')
        sc.put(Cell(px, True), s.x, s.y, shadow=False)
        if k % 9 == 0: s.c.rise_('ember', s.x, s.y, 9 * s.size, 1, 3, .8, 22, shape='flake')
CHAR = {'o': 'u', 'u': 'w', 's': 'o', 'W': 'y', 'y': 'b', 'b': 'n'}
def ablaze(c, foe, life=46, die=True, run=True):     # it burns: runs, black shell, tongues on its back, then falls to ash
    if getattr(foe, 'lit_', False): return
    foe.lit_ = True; t0 = c.t; top = -20 if foe.big else -12
    def d(s):
        k = c.t - t0; px = {}
        if k > life + (0 if die else 30): return px
        for i, x in enumerate((-6, -1, 4) if not s.big else (-4, 1, 5)):
            h = (8 + 7 * soft(i * 9, c.t * .9, 3)) * min(1, k / 3) * min(1, (life + 30 - k) / 20)
            for j in range(round(h)):
                w = 2 if j < h * .5 else 1
                for a in range(-w, w + 1): px[x + a + round(math.sin(c.t * .5 + j * .5 + i) * j * .16) - round(s.vx * j * .12), top + (i % 2) * 3 - j] = 'w' if abs(a) == w else 'W' if j < h * .25 else 's' if j < h * .55 else 'o' if j < h * .85 else 'r'
        return px
    foe.over.append(d); foe.char = True; away = 1 if foe.x > c.me.x else -1; y0 = foe.y
    if run and not foe.big: foe.speed = 1.3; foe.way = lambda: (foe.x + 20 * away, y0 + 9 * math.sin(c.t * .25 + foe.x * .05))
    def g():
        for i in range(life):
            if i % 5 == 0: c.rise_('ember', foe.x, foe.y + 1, 16, 1, 5, .9, 22, shape='flake')
            if foe.hidden: return
            if c.me.lv > 1 and i > 8 and not foe.big: [ablaze(c, o, life) for o in near(c, foe.x, foe.y, 15, 9) if o is not foe]
            yield
        if die and not foe.big: foe.way = None; foe.over.clear(); heap(c, foe, 12, 26, {**CHAR, 'o': 'w', 'u': 'k', 's': 'u', 'y': 'n', 'W': 'b', 'r': 'k'}); c.rise_('ash', foe.x, foe.y, 8, 7, 7, .6, 30, shape='flake', glow=False)
        else: foe.char = False
    c.go(g())
def catch(c, x, y, r):                               # the wet drops take
    for w in [w for w in c.wet if abs(w[0] - x) < r and abs(w[1] - y) < 14]: c.wet.remove(w); Blaze(c, w[0], w[1], random.randrange(34, 58), random.uniform(.6, 1), random.randrange(5))
def breathe_(me, dur=None, rest=8):                          # heavy: cheeks full, the match before his mouth, then all of it
    c = me.c; d = max(me.d, 0); me.still = True; yield from me.play(Key(P(sink=1, lean=-.16, near=(5, -15), far=(8, -9), feet=((5, 0), (-6, 0))), 5, -50, ang2=-40), Key(P(sink=3, lean=-.38, near=(-7, -9), far=(8, -13), feet=((8, 0), (-7, 0)), head=(-2, 1), plait=2), 6, 60, -2, 'out', ang2=-35)); yield from wait(2)
    n = dur or (7, 10, 13, 17)[d]; far = (2.6, 4.6, 6.4, 8.2)[d]; big = (2.6, 4.4, 5.8, 7.4)[d]; f = me.f; spit = P(sink=4, lean=.36, near=(-9, -8), far=(12, -13), feet=((11, 0), (-9, 0)), head=(2, 0), tail=5, plait=3); yield from me.play(Key(spit, 2, 90, 4, 'line', ang2=-40)); X, Y, U = me.world((16, -15)); F = Flame(c, me.y); c.jolt = 2 + d; c.stop = 1; had = set(); x0 = me.x
    for i in range(n):
        X, Y, U = me.world((17, -15)); m = min(1, .55 + i * .2) * (1 if i < n - 4 else .75)
        for j in range(2 + (d > 1)): a = math.sin(i * .9 + j * 2.2) * (.09 + .045 * d) + random.uniform(-.06, .06); v = far * m * random.uniform(.72, 1.08); F.add(X + f * j * 2, U - j, f * v * math.cos(a), v * math.sin(a) - .25 * d * .3, 1.7, big * random.uniform(.7, 1.15) * m, round((13 + 2.4 * d) * random.uniform(.8, 1.15)), j % 2)
        head = min(far * 7.4, 9 + i * far * .9)
        for q in ahead(c, 16 + head, 10 + 4 * d):
            if id(q) in had: continue
            had.add(id(q)); q.hit((1.6 + d * .7) * f, 0, 0, 14, 0, None, .6, False); ablaze(c, q, 30 + 6 * d, not q.big, True)
        if me.lv > 1: catch(c, X + f * head * .7, me.y, head * .5 + 8)
        if i % 3 == 0: c.lit(X + f * head * .55, me.y + 2, 14 + head * .5, 4); c.scorch(X + f * head * random.uniform(.5, 1), me.y + random.uniform(-2, 4), 4 + d) if i > 3 else None
        c.burst('ember', X + f * head * .8, me.y, U, 2, 2, 0 if f > 0 else 180, 90, lift=1, life=18); me.p = spit.mix(P(sink=5, lean=.44, near=(-10, -7), far=(11, -10), feet=((12, 0), (-9, 0)), head=(3, 1), tail=7, plait=4), i / n); me.x = x0 - f * 3.5 * i / n * (d > 1); yield
    me.d = 0; fill(me); yield from me.play(Key(P(sink=3, lean=.12, near=(-3, -7), far=(8, -9), feet=((8, 0), (-7, 0)), head=(1, 1)), rest, 30, ang2=-55)); me.still = False
def hurl(me, dist=58, n_=(6, 9)):                               # heavy held: a rag in the neck, lit, the whole flask goes
    c = me.c; f = me.f; me.still = True; hot = me.weapon; n = me.d; yield from me.play(Key(P(sink=2, lean=.02, near=(6, -12), far=(10, -15), feet=((6, 0), (-6, 0)), head=(0, 1)), n_[0], 60, ang2=-20))
    tip = lambda: me.hand(); me.over = [lambda s: {(me.hand()[0] + a, me.hand()[1] - 2 - b): 'W' if b < 2 else 's' if b < 4 else 'o' for b in range(6) for a in range(-1 + b // 3, 2 - b // 3)}]; yield from me.play(Key(P(sink=3, lean=-.34, near=(-10, -13), far=(8, -13), feet=((8, -1), (-7, 0))), n_[1], 150, -3, 'both', ang2=-50), Key(P(sink=2, lean=.4, near=(9, -17), far=(-7, -8), feet=((11, 0), (-9, 0)), tail=8), 3, -10, 6, 'line', True, ang2=-90)); me.over = []; me.weapon = None; me.rest_ = me.rest; X, Y, U = me.world((12, -17)); x1 = me.x + dist * f; T = 13; t0 = c.t; draw, L = flask(me.lv, me.d)
    def fly(sc, t):
        k = (t - t0) / T
        if k > 1: return
        x, up = lerp(X, x1, k), lerp(U, 2, k) + 44 * k * (1 - k); q = draw((0, 0), t * 47); sc.put(Cell({(a * f, b): v for (a, b), v in q.items()}, True), x, Y + 2, lift=up, z=3)
        for i in range(1, 7): kk = max(0, k - i * .035); w = 3 - i // 2; sc.put(Cell({(a, b): 'WssoOr'[min(5, i - 1)].replace('O', 'o') for a in range(-w + 1, w) for b in range(-w + 1, w)}, True), lerp(X, x1, kk), Y + 1, lift=lerp(U, 2, kk) + 44 * kk * (1 - kk) + 2, shadow=False, z=2)
    c.each.append(fly); c.go(after(T, iter_(lambda: smash(c, me, x1, Y, f)))); yield from me.play(Key(P(sink=3, lean=.34, near=(7, -8), far=(-6, -7), feet=((11, 0), (-8, 0))), 9)); yield from me.play(Key(P(sink=1, lean=.0, near=(-3, -7), far=(8, -9), feet=((6, 0), (-5, 0))), 6)); me.d = 0; fill(me); me.ang = 80; me.still = False
def smash(c, me, x, y, f):
    lv = me.lv; F = Flame(c, y + 3); c.jolt = 3 + lv; c.stop = 2; c.burst('steel', x, y, 4, 8, 2.8, lift=2.2, shape='shard', rest=60, streak=0, life=26); c.lit(x, y, 26 + 12 * lv, 5)
    for i in range(9 + 5 * lv): a = i / (9 + 5 * lv) * math.tau; v = (2.2 + .7 * lv) * random.uniform(.6, 1.1); F.add(x, 5, math.cos(a) * v, abs(math.sin(a)) * v * .9, 3, (4.5 + 1.4 * lv) * random.uniform(.7, 1.1), random.randrange(12, 20), i % 3)
    for q in near(c, x, y, 16 + 8 * lv, 14):
        q.hit(1 * (1 if q.x > x else -1), 0, 1, 10, scrap=False)
        if lv == 3: q.big or c.go(after(8, caged(c, q, x, y + 1))); q.big and burnt_out(c, me, q)
        else: ablaze(c, q, 40, not q.big, True)
    if lv == 1: [Blaze(c, x + a, y + b, 40 + 3 * i, 1, i) for i, (a, b) in enumerate(((0, 1), (-9, -2), (9, 3)))]
    if lv == 2: [Blaze(c, x + a, y + b, 48 + 3 * i, 1.1, i) for i, (a, b) in enumerate(((0, 2), (-11, -3), (11, 4), (3, -7), (-6, 7)))]; catch(c, x, y, 60)
    if lv == 3:                                      # the burning ground closes round it, tall, from behind to the front; it goes out in pieces
        for i in range(14): a = -1.57 + (i // 2 + .5) / 7 * math.pi * (1 if i % 2 else -1); Blaze(c, x + math.cos(a) * 29, y + math.sin(a) * 13, 27 + (i * 7) % 15, 1.5 + .4 * (math.sin(a) < 0), 2 + i // 2)
        catch(c, x, y, 80)
def burnt_out(c, me, G):                             # the big one in the ring: it jerks, breaks out through the fire at him, and goes down on the way
    c.wet[:] = [w for w in c.wet if abs(w[0] - me.x) > 20]; G.lit_ = False; G.over.clear(); ablaze(c, G, 90, False); G.held_ = True
    def g():
        x = G.x; f = 1 if me.x > x else -1
        for i in range(16): G.stunned = 0; G.lean = .3 * math.sin(i * 1.15) * (1 - i / 40); G.x = x + 3 * math.sin(i * .8); G.dir = 'left' if (i // 5 % 2) == (f > 0) else 'right'; G.sq = 1 - .06 * (i % 5 < 2); yield
        G.sq = 1; G.held_ = False; G.way = lambda: (me.x - 60 * f, me.y)
        for i in range(20): G.speed = (2.6 if i % 10 < 6 else .5) * (1 - i / 50); G.lean = f * (.2 + .16 * math.sin(i * .63)); i % 10 == 5 and c.thud(G.x + 5 * f, G.y, .5); yield
        G.held_ = True; a = G.lean
        for i in range(5): G.sq = 1 - .05 * (i + 1); G.lean = lerp(a, .5 * f, (i + 1) / 5); yield
        c.scorch(G.x, G.y, 12); G.over.clear(); heap(c, G, 16, 50, {**CHAR, 'o': 'w', 'u': 'k', 's': 'u', 'y': 'n', 'W': 'b', 'r': 'k'}); c.thud(G.x, G.y, 1.1); c.jolt = 4; c.burst('ember', G.x, G.y, 12, 14, 2.4, lift=2, life=26); [Blaze(c, G.x + a_, G.y + b_, 22 + 5 * i, .7, i) for i, (a_, b_) in enumerate(((-6, 1), (5, 2), (0, -3)))]; c.rise_('ash', G.x, G.y, 12, 9, 8, .6, 30, shape='flake', glow=False); yield
    c.go(g())
def b_light(level):
    c, me, (A, B, C) = rum(level, ((66, 68), (176, 66), (204, 76)), 36)
    def run():
        yield from me.stand(6); yield from fist(me); yield from sweep(me); yield from me.settle(5)
        yield from drink(me, level); yield from me.settle(4); yield from me.stand(12); come(me, A, B, C, speed=.7); q = A if not A.hidden else B; yield from me.go(max(6, q.x - me.x - 27), 1.5); yield from fist(me); yield from sweep(me); got = yield from topple(me)
        [q.wreck(1.8, 11, 1.4 * me.f) for q in got[:level - 1 or 1]]; yield from me.settle(9); yield from me.stand(18)
    return c.film(run(), n=(168, 182, 196)[level - 1])
def b_heavy(level):
    c, me, (A, B, C, D) = rum(level, ((104, 68), (126, 74), (146, 63), (250, 70)), 46); [setattr(q, 'speed', .25) or setattr(q, 'way', lambda: (me.x + 42, 68)) for q in (A, B, C)]
    def run():
        yield from me.stand(4); yield from drink(me, level); yield from (sweep(me, (3, 4, 6)) if level == 2 else me.stand(3 * level))
        yield from me.play(Key(me.rest, 4, 18, ang2=-62)); yield from breathe_(me); yield from me.settle(6); d = 62 if level < 3 else 66; x = me.x + d; D.x = min(D.x, x + 50); D.way = lambda: (x, 68); D.speed = 1.6; D.lit_ = True; yield from me.stand(8); c.go(after(29, iter_(lambda: setattr(D, 'lit_', False)))); yield from hurl(me, d); yield from me.settle(9); yield from me.stand((44, 48, 56)[level - 1])
    return c.film(run(), n=(160, 192, 200)[level - 1])
def lean_out(me, n=6, tilt=-26):                     # his feet stay, all above them goes back: the blow sweeps over the place his head was
    me.still = True; me.solid = False; A, B = P(sink=1, lean=-.62, near=(-10, -5), far=(5, -13), feet=((9, 0), (-6, 0)), head=(-3, 2), plait=5), P(sink=2, lean=-.56, near=(-10, -4), far=(3, -14), feet=((9, 0), (-6, 0)), head=(-3, 3), plait=-3)
    for i, g in enumerate((me.play(Key(A, 3, 100, 0, 'out')), me.play(Key(B, n, 95, 0, 'both')), me.play(Key(P(sink=2, lean=.14, near=(-4, -8), far=(7, -10), feet=((8, 0), (-6, 0)), head=(1, 1), plait=-3), 4, 60, 0, 'both')))):
        for _ in g: me.tilt = lerp(me.tilt, (tilt, tilt, 0)[i], .55); yield
    me.tilt = 0; me.solid = True; me.still = False
def caged(c, q, x, y, r=15, life=24):                # alive in the ring: it runs at the fire, shies, runs at the other side, then it burns
    q.way = None; q.held_ = True; way = -1; q.char = False
    for i in range(life):
        if i % 10 == 0: way = -way; q.dir = 'right' if way > 0 else 'left'
        j = i % 10; q.x += way * (2.4 if j < 5 else -.9 if j < 8 else 0); q.x = max(x - r, min(x + r, q.x)); q.y += (y - q.y) * .2; q.lean = way * (.12 if j < 5 else -.24 if j < 8 else 0); q.lift = 3 if j in (5, 6) else 0; q.steps += 2; yield
    q.lean = 0; q.lift = 0; ablaze(c, q, 15, not q.big, False)
def leap_over(q, me, to=30):                         # it jumps at his throat, and he is not there: it comes down behind him
    q.held_ = True; q.way = None; f = 1 if me.x > q.x else -1; q.dir = 'right' if f > 0 else 'left'; x = q.x
    for i in range(6): q.sq = 1 - .22 * ease((i + 1) / 6); q.x = x - 3 * f * ease((i + 1) / 6); yield
    q.sq = 1; x0, x1, y0 = q.x, me.x + to * f, q.y; q.grip = me; T = 13; q.c.dust(x0, y0, 6, -f)
    for i in range(T): k = (i + 1) / T; q.x, q.lift = lerp(x0, x1, k), 24 * math.sin(k * math.pi) ** .7 if k < 1 else 0; q.y = lerp(y0, me.y, k); q.turn = 26 * f * (k - .4); yield
    q.grip = None; q.lift = 0; q.vu = 0; q.turn = 0; q.sq = .8; q.c.thud(q.x, q.y, .5); q.dir = 'left' if f > 0 else 'right'
    for i in range(6): q.sq = lerp(.8, 1, (i + 1) / 6); yield
    q.held_ = False
def swing_at(G, me, n=(10, 3, 9), d=17, on=None):    # its bone ends where his head stood, then it steps back out of it
    f = 1 if me.x > G.x else -1; yield from lunge(G, me, max(4, abs(G.x - me.x) - d), n, on)
    for _ in range(8): G.x -= 1.5 * f; G.steps += 1; yield
def b_big(level):
    c, me, (G,) = rum(level, ((122, 68, True),), 66); G.speed = .6
    def run():
        yield from me.stand(5); G.way = lambda: (me.x + 34, 68); yield from drink(me, 2); yield from me.settle(4); c.go(swing_at(G, me)); yield from wait(8); yield from lean_out(me); yield from sweep(me, (2, 4, 5)); G.held_ = True; yield from me.play(Key(me.rest, 6, 18, -12, ang2=-62)); yield from breathe_(me)
        G.held_ = False; G.stunned = 0; G.speed = .9; G.way = lambda: (me.x + 34, 68); yield from me.stand(10); c.go(swing_at(G, me, (9, 3, 9))); yield from wait(7); me.d = 1; yield from lean_out(me, 5); me.d = 0; G.way = None; yield from sweep(me, (3, 4, 5)); G.stunned = 34; yield from me.go(-20, 1.6, hold=me.rest, turn=False); yield from me.settle(8); yield from me.stand(18)
    return c.film(run(), n=190)
def b_fight(level):
    c, me, (A, B, C, D, G) = rum(level, ((104, 67), (142, 71), (196, 63), (220, 72), (310, 68, True)), 50)
    def run():
        yield from me.stand(2); come(me, A, B, d=30, speed=.7); come(me, C, D, d=58, speed=.6); yield from drink(me, 3); c.go(leap_over(A, me, 27)); yield from wait(5); yield from lean_out(me, 9); c.go(after(14, iter_(lambda: A.wreck(1.8, 11, -1)))); yield from sweep(me, (2, 4, 3)); G.x = me.x + 132; G.way = lambda: (me.x + 72, 68); G.speed = 1.1; got = yield from topple(me, (3, 3, 4)); [q.wreck(1.8, 11, 1.2 * me.f) for q in got if q is B]; yield from breathe_(me, None, 3); G.held_ = False; G.stunned = 0; G.speed = 1.8
        yield from me.dash(-30, 7); me.dir = 'right'; c.go(after(16, iter_(lambda: setattr(G, 'way', None)))); yield from hurl(me, 73, (4, 5)); yield from me.settle(7); yield from me.go(-16, 1.2, hold=me.rest, turn=False); yield from me.settle(5); yield from me.stand(28)
    return c.film(run(), n=225)
# c. the wreckers' lamp: what lives comes to its light as ships did
class Lit(stage.Scene):                              # by night the day comes back where a lamp shines, on ground and bodies
    lamps = ()
    def bright(s, x, y): return any(((x - a) / r) ** 2 + ((y - b) / (r * .5)) ** 2 < 1 for a, b, r in s.lamps)
    def _draw(s, p, cell, x, y, lit=False):
        for (dx, dy), v in cell.px.items():
            q = (x + dx, y + dy + s.sky)
            if 0 <= q[0] < s.w and 0 <= q[1] < s.h: p[q] = RGB[NIGHT[v] if s.night and not (cell.glow or lit or s.bright(q[0], y)) else v]
class Glow:                                          # the light on the grass: by night the day comes back, by day only the blades next to the flame turn pale
    def __init__(s, c): s.c, s.src = c, []; c.each.insert(1, s.draw); s.day = stage.Scene(c.W, 100, False, 7).ground.load()
    def draw(s, sc, t):
        L = [q for q in (f() for f in s.src) if q]; sc.lamps = L
        for x, y, r in L:
            r = r * (1 + .05 * math.sin(t * .7) + .03 * math.sin(t * 1.9)); r = r if sc.night else min(15, r * .4); px = {}; X, Y = round(x), round(y)
            for a in range(-round(r) - 2, round(r) + 3):
                for b in range(-round(r * .5) - 2, round(r * .5) + 3):
                    q = math.hypot(a / r, b / (r * .5)) + (soft(a + X, (b + Y) * 2, 3) - .5) * (.22 if sc.night else .5)
                    if q > 1: continue
                    if not sc.night:
                        if (a + X) % 3 == 0 and noise2((a + X) // 3, (b + Y + (a + X) % 2) // 2, 9) < .5 * (1 - q): px[a, b] = 's'
                        continue
                    if 0 <= X + a < s.c.W and 0 <= Y + b < 100: px[a, b] = stage.BACK.get(s.day[X + a, Y + b], 'l')
                    if noise2(a + X, (b + Y + (a + X) % 3) // 3, 9) < .5 * (1 - q) ** 1.2 + .02: px[a, b] = 'W' if q < .16 else 's'
            sc.now['flat'].insert(0, (Cell(px, True), X, Y))
        for q in s.c.foes + [s.c.me]:
            q.rim = 0
            for x, y, r in L:
                d = math.hypot(q.x - x, (q.y - y) * 2)
                if q.hidden or d > r * (1.15 if sc.night else .8) or d < 5: continue
                q.rim = -1 if q.x > x else 1; ux, uy = (q.x - x) / d, (q.y - y) * 2 / d; l = 9 + d * .35; px = {}
                if not sc.night: continue
                for i in range(round(l)):
                    w = 6 * (1 - i / l * .55)
                    for j in range(-round(w * .5), round(w * .5) + 1): px[round(ux * (i + 5)), round(uy * (i + 5) * .5) + j] = 'n'
                sc.now['flat'].append((Cell(px, True), round(q.x), round(q.y)))
def band(c, pts, life=5, wide=6, up=0, tones='Wso'):  # what a flying lamp leaves in the air: one clean band along its way, widest at the lamp, torn at its tail
    t0 = c.t; seed = random.randrange(60)
    def d(sc, t):
        P_ = pts[-9:]; k = t - t0; px = {}; M = len(P_) - 1
        if M < 1 or not P_[-1]: return
        x0, y0 = round(P_[-1][0]), P_[-1][1]; m = 14
        for i in range(M):
            for j in range(m):
                q = (i + j / m) / M; x, u = lerp(P_[i][0], P_[i + 1][0], j / m), lerp(P_[i][2], P_[i + 1][2], j / m); w = 1 + wide * q ** 1.3
                if q < .4 and noise2(i * 3 + j // 5, 0, seed) > q * 2 + .2: continue
                dx, dy = P_[i + 1][0] - P_[i][0], P_[i][2] - P_[i + 1][2]; l = math.hypot(dx, dy) or 1; nx, ny = -dy / l, dx / l
                for v in range(round(w * 2)): o = v / 2 - w / 2; px[round(x + nx * o) - x0, round(-u + ny * o)] = tones[0] if q > .5 and abs(o) < w * .22 else tones[1] if q > .3 and abs(o) < w * .36 else tones[2]
        if px: sc.put(Cell(ink(px), True), x0, y0, shadow=False, z=-.5)
    c.each.append(d); return lambda: c.each.remove(d)
def links(sc, a, b, y, sag=0, n=None, z=1):           # a chain between two points (x, height), hanging or lying
    n = n or max(4, round(math.hypot(b[0] - a[0], b[1] - a[1]))); px = {}
    for i in range(n + 1): k = i / n; u = max(0, lerp(a[1], b[1], k) - sag * 4 * k * (1 - k)); px[round(lerp(a[0], b[0], k)), -round(u)] = 'y' if i % 3 else 'k'
    x0 = round(a[0]); sc.put(Cell({(x - x0, v): c for (x, v), c in px.items()}, True), x0, y, shadow=False, z=z)
def lamp_fn(level, n, t):                            # hung by its ring at 0, down to its foot; the flame fills it by the count
    H = (10, 12, 14)[level - 1]; W = (3.4, 4, 5)[level - 1]
    def fn(u, v):
        if u < -.5: return
        if u < 1.2: return 's' if abs(v) < 1.6 and (u > .2 or abs(v) > .6) else None
        k = (u - 1.2) / (H - 1.2)
        if k > 1: return
        if k < .24: return ('b' if v < 0 else 'n') if abs(v) < W * (.4 + k * 3.2) else None
        if k > .84: return ('b' if v < 0 else 'n') if abs(v) < W * (.9 if level < 3 or int(v + 9) % 3 else .3) + .4 else None
        w = W * (1 - .28 * (k - .24)); 
        if abs(v) > w: return
        if w - abs(v) < 1 or (level > 1 and abs(v) < .5 and k < .4) or (level == 3 and .5 < k < .58): return 'n'
        f = (.84 - k) / .6; return 'W' if f < n * .2 and abs(v) < w * .5 else 's' if f < .25 + n * .22 else 'o' if n > 1 or f < .7 else 'u'
    return fn, H
def lamp_px(level, n, t, at, ang, chain):            # chain, lamp and what of the flame stands out of its roof
    a = math.radians(ang); fn, H = lamp_fn(level, n, t); px = {}; m = round(chain); x, y = at[0] + math.cos(a) * chain, at[1] + math.sin(a) * chain
    for i in range(m + 1): px[at[0] + round(math.cos(a) * i), at[1] + round(math.sin(a) * i)] = 'y' if i % 3 else 'k'
    body = shape(fn, ang, (H + 1, 7), (round(x), round(y))); px.update(ink(body)); tx, ty = x + math.cos(a) * 4, y + math.sin(a) * 4
    h = (0, 7, 12)[n - 1] * (.8 + .3 * math.sin(t * .8)) if n > 1 else 0; fire = {}          # past one the flame stands out of the roof, torn and leaning
    for j in range(round(h)):
        q = j / h; w = (1.4 + n * .5) * math.sin(min(1, q + .25) * math.pi * .8) * (.6 + .8 * soft(j * 1.3, t * 1.1, 6)); o = math.sin(t * .45 + j * .5) * q * 2
        for d in range(-round(w), round(w) + 1): fire[round(tx + o) + d, round(ty) - j] = 'W' if q < .3 and abs(d) < w * .6 else 's' if q < .55 and abs(d) < w * .9 else 'o' if q < .8 else 'r'
    for (a_, b_) in list(fire): [fire.setdefault((a_ + p, b_ + q_), 'w') for p, q_ in N4 if (a_ + p, b_ + q_) not in body]
    px.update(fire)
    return px
class Wrecker(Cut):
    n = 1; chain = 3; want = 3; pend = 0; pv = 0; dark = False
    def tick(s):
        super().tick(); s.chain += (s.want - s.chain) * .45; s.reach_ = s.chain + 11 + s.lv; s.pv += -s.pend * .09 - s.vx * s.f * 2.2; s.pv *= .9; s.pend += s.pv
        if s.calm and s.weapon: s.ang = 90 + max(-40, min(40, s.pend)) + 4 * math.sin(s.c.t * .12)
    def light(s):
        if not s.weapon: return
        x, y, u = s.world(s.tip(s.chain + 7)); return x, s.y + 1, 15 + 7 * s.n + (8 if s.dark else 0)
    def take(s): s.weapon = lambda at, ang: lamp_px(s.lv, s.n, s.c.t, at, ang, s.chain)
    def flare(s): s.n = min(3, s.n + 1); x, y, u = s.world(s.tip(s.chain + 8)); s.c.burst('ember', x, s.y + 2, max(3, u), 7, 2.4, lift=1.4, life=18)
def lamps(level, foes, x=40, night=False):
    c = Wide(night, seed=180 + level); W = c.W; c.sc = Lit(W, 100, night, 7); me = Wrecker(c, x, 68, 'scarf', level); me.lv = level; me.take(); me.rest = P(sink=1, lean=.04, near=(8, -17), far=(-6, -6), feet=((5, 0), (-5, 0))); me.p = me.rest; me.ang = me.restang = 90; me.tone = ('W', 's', 'o'); me.base = 9; me.dark = night; c.glow = Glow(c); c.glow.src.append(me.light); return c, me, [Log(c, *f) for f in foes]
def scorched(me, reach_, power, up=0, dy=12, back=0, ang=None):
    c = me.c; got = ahead(c, reach_, dy, back)
    for q in got: q.hit(power * (1 if q.x >= me.x else -1), 0, up, 20, 7 * me.f if up else 0, ang, 1)
    if got: me.flare(); c.stop = 2; c.jolt = max(c.jolt, 2)
    return got
def under(me):                                       # up from below like a bell, out to the end of its chain
    me.want = 2; yield from me.play(Key(P(sink=2, lean=-.12, near=(-8, -17), far=(7, -9), feet=((4, 0), (-7, 0)), elbow=-1), 6, 150, -1)); me.want = 5; yield from me.play(Key(P(sink=1, lean=.2, near=(9, -18), far=(-7, -8), feet=((9, 0), (-7, 0))), 4, -4, 6, 'into', True)); scorched(me, 30, 1.4, ang=-30); yield from me.play(Key(P(sink=0, lean=-.06, near=(5, -22), far=(-7, -7), feet=((8, 0), (-7, 0))), 6, -66, 1, 'out', True))
def over(me):                                        # on over his head and down on them with all the chain
    me.want = 10; yield from me.play(Key(P(sink=1, lean=-.3, near=(-4, -22), far=(8, -12), feet=((7, -2), (-6, 0)), plait=3), 6, -170, 0, 'both')); yield from me.play(Key(P(sink=4, lean=.36, near=(9, -14), far=(-8, -10), feet=((11, 0), (-9, 0)), tail=8), 3, 16, 7, 'line', True)); scorched(me, 38, 2, 1, ang=30); x, y, u = me.world(me.tip()); me.c.thud(x, me.y, .7); yield from me.play(Key(P(sink=3, lean=.3, near=(7, -13), far=(-7, -8), feet=((11, 0), (-8, 0))), 5, 20)); me.want = 3; yield from me.play(Key(me.rest, 6, 90, how='both'))
def whirl(me, turns=1.5, R=30, power=2.4, on=None):   # round and round over his head at the end of the chain: one bright crescent behind the lamp
    c = me.c; w, me.weapon = me.weapon, None; st = {'a': 180.0, 'R': 10.0, 'v': 0}; had = {}; end = 180 + 360 * turns
    pos = lambda a, r: (me.x + me.f * math.cos(math.radians(a)) * r, me.y + math.sin(math.radians(a)) * r * .42); src = lambda: (*pos(st['a'], st['R']), 20 + 7 * me.n); c.glow.src.append(src); fade = [0]
    def d(sc, t):
        if st['a'] >= end: fade[0] += 1
        if fade[0] > 5: return
        long_ = min(125, 20 + st['v'] * 4) * (1 - fade[0] / 6); lay_ = {0: {}, 1: {}}; m = round(long_ * st['R'] / 28) + 2
        for i in range(m):
            q = i / (m - 1); a = st['a'] - 6 - long_ * (1 - q); r = math.radians(a); W_ = (1 + 7 * q ** 1.4) * (1 - fade[0] / 7); px = lay_[int(math.sin(r) > 0)]
            if q < .35 and noise2(int(a / 7), 1, 5) > q * 2.4 + .1: continue
            for j in range(round(W_ * 2)): rr = st['R'] + 1 - j / 2; px[round(me.f * math.cos(r) * rr), round(math.sin(r) * rr * .42)] = 'W' if j < W_ * .7 and q > .45 else 's' if j < W_ * 1.4 and q > .2 else 'o'
        for part, px in lay_.items():
            if px: sc.put(Cell(ink(px), True), me.x, me.y + (6 if part else -4), lift=18 + (6 if part else -4), shadow=False, z=0)
        if st['a'] < end:
            x, y = pos(st['a'], st['R']); X, Y, U = me.world(me.hand()); links(sc, (X, U), (x, 17 + me.y - y), me.y + (3 if y > me.y else -3), -2, z=.6 if y > me.y else -1)
            sc.put(Cell(lamp_px(me.lv, me.n, t, (0, -4), 60 if math.cos(math.radians(st['a'])) * me.f > 0 else 120, 0), True), x, y + 3, lift=16, z=1)
    c.each.append(d); i = 0
    while st['a'] < end:
        v = st['v'] = lerp(13, 32, min(1, i / 8)); st['R'] += (R - st['R']) * .24; st['a'] += v; i += 1; x, y = pos(st['a'], st['R']); a = math.radians(st['a']); me.p = P(sink=2, lean=.16 * math.cos(a), near=(3 + 3 * math.cos(a), -22 + 2 * math.sin(a)), far=(-7 + 3 * math.sin(a), -8), feet=((7, 0), (-7, 0)), head=(-math.cos(a) * 1.4, 0), tail=5, plait=-3 * math.cos(a)); me.calm = False
        for q in near(c, x, y, 13, 13):
            if had.get(id(q), -9) < i - 8: had[id(q)] = i; q.hit(power * (1 if q.x > me.x else -1), 0, 1.4, 18, 0, None, 1); me.flare(); c.stop = 1; c.jolt = 2
        if on: on(x, y)
        yield
    c.glow.src.remove(src); me.weapon = w; me.ang = -20
def haul(me, h):                                     # let go: the chain snaps taut and the lamp comes home through all that stand round it
    c = me.c; f = me.f; yield from me.play(Key(P(sink=3, lean=.22, near=(11, -9), far=(10, -8), feet=((9, 0), (-7, 0))), 5)); me.p = P(sink=3, lean=-.42, near=(-7, -13), far=(-3, -12), feet=((10, -1), (-7, 0)), tail=4, plait=4); x0 = h.x; T = 9; off = band(c, h.pts, wide=6); h.pts.clear(); had = set(); got = []; c.jolt = 2
    for i in range(T):
        k = (i + 1) / T; X, Y, U = me.world(me.hand()); h.x = lerp(x0, X, k ** 1.5); h.up = 3 + 6 * math.sin(k * 3.1) + U * k ** 3; h.tilt = 70 * f; h.pts.append((h.x, h.y, h.up + 6))
        for q in near(c, h.x, h.y, 15 if i or me.lv == 1 else 24, 15):
            if id(q) not in had: had.add(id(q)); got.append(q); q.way = None; q.lean = 0; vx, vy, up = getattr(q, 'fling', (1.1, (q.y - h.y) * .06, 2.9)); q.hit(vx * f, vy, up, 30, 9 * f, None, 1.3); me.flare(); h.n = me.n; c.stop = 2; c.jolt = 3
        yield
    off(); h.gone = True; me.take(); me.rest = P(sink=1, lean=.04, near=(8, -17), far=(-6, -6), feet=((5, 0), (-5, 0))); me.ang = 160; me.want = 3; return got
def fish(me, h, n):                                  # he gives and takes a little chain: the light hops, and they keep to it
    c = me.c; t0 = c.t
    while c.t - t0 < n:
        k = (c.t - t0) % 16; me.p = PULL.mix(P(sink=2, lean=-.3, near=(3, -12), far=(2, -10), feet=((8, 0), (-7, 0)), plait=1), math.sin(max(0, k - 9) / 7 * math.pi)); me.p.i = c.t // 6
        if k >= 11: h.up = 4 * math.sin((k - 10) / 6 * math.pi); h.x -= .5 * me.f; h.tilt = -9 * me.f * math.sin((k - 10) / 6 * math.pi)
        else: h.up = 0; h.tilt = 0
        yield
def cast_(me, dist=48):                              # held: out over the grass with it, all the chain, and there it stands and shines
    c = me.c; me.want = 3; yield from me.play(Key(P(sink=3, lean=-.24, near=(-9, -14), far=(7, -10), feet=((5, 0), (-8, 0)), elbow=-1), 7, 150, -1)); yield from me.play(Key(P(sink=2, lean=.32, near=(11, -14), far=(-7, -8), feet=((11, 0), (-8, 0)), tail=6), 2, 10, 4, 'line', True)); X, Y, U = me.world(me.tip(4)); me.weapon = None; h = Laid(c, me, X, me.y, U); x1 = me.x + dist * me.f; off = band(c, h.pts, wide=5)
    for i in range(8): k = (i + 1) / 8; h.x = lerp(X, x1, EASE['out'](k)); h.up = max(0, U * (1 - k ** 2) + 7 * math.sin(k * math.pi)) if k < 1 else 0; h.tilt = 30 * me.f * (1 - k); h.pts.append((h.x, h.y, h.up + 6)); me.p = me.p.mix(PULL, k * .5); yield
    off(); c.thud(h.x, h.y, .45); me.rest = PULL; return h
PULL = P(sink=2, lean=-.16, near=(9, -10), far=(7, -8), feet=((8, 0), (-6, 0)))
class Laid(Act):                                     # the lamp far out in the grass at the end of its chain, the other end in his fist
    def __init__(s, c, me, x, y, up): super().__init__(c, {}, x, y, 'right'); s.me, s.n, s.lv, s.up, s.pts, s.tilt, s.gone = me, me.n, me.lv, up, [], 0, False; s.H = lamp_fn(me.lv, 1, 0)[1]; c.acts.append(s); c.glow.src.append(s.light)
    def light(s): return None if s.gone else (s.x, s.y + 1, 24 + 7 * s.n + 6 * s.lv)
    def draw(s, sc):
        if s.gone: return
        X, Y, U = s.me.world(s.me.hand()); far = abs(X - s.x); links(sc, (X, U), (s.x, s.up + s.H), s.me.y + 2, min(U, 14) * (1.2 if s.up < 3 and s.me.p.lean > -.25 else .2), z=.8); sc.put(Cell(lamp_px(s.lv, s.n, s.c.t, (0, 0), 90 + s.tilt, 0), True), s.x, s.y + 1, lift=s.up + s.H)
class Hung(Act):                                     # it hangs from a wrecker's staff driven into the turf, and rocks as in a swell
    glow = 1.0
    def __init__(s, c, me, x, y): super().__init__(c, {}, x, y, 'right'); s.me, s.n, s.lv, s.age, s.gone, s.f = me, me.n, me.lv, 0, False, me.f; s.H = (35, 39, 44)[me.lv - 1]; s.lift_ = 9; c.acts.append(s); c.glow.src.append(s.light)
    @property
    def at(s): return s.x + 8 * s.f
    def light(s): return None if s.gone else (s.at + math.sin(s.c.t * .11) * 3, s.y, (22 + 7 * s.n + 6 * s.lv) * s.glow)
    def draw(s, sc):
        if s.gone: return
        f, H = s.f, s.H; px = {(a, -v): 'u' if a == 0 else 'w' for v in range(H) for a in (0, 1)}
        for i in range(13): r = math.radians(180 + i * 15); px[round((4.5 + 4.5 * math.cos(r)) * f), -H + round(5 * math.sin(r))] = 'y'; px[round((4.5 + 3.6 * math.cos(r)) * f), -H + round(4 * math.sin(r))] = 'b'
        for v in (5, 6, H - 1, H - 2): px[0, -v] = px[1, -v] = 'b'
        sc.put(Cell(ink(px)), s.x, s.y, lift=s.lift_, z=-.2); a = 90 + 17 * math.sin(s.c.t * .11); sc.put(Cell(lamp_px(s.lv, s.n, s.c.t, (0, 0), a, 3), True), s.at, s.y + 1, lift=H + s.lift_, shadow=False)
    def burst(s, rocks=(), life=46):
        if s.gone: return
        s.gone = True; s.c.burst('splinter', s.x, s.y, 20, 8, 2.2, lift=2.4, shape='shard', rest=60, streak=0, life=30); founder(s.c, s.me, s.at, s.y, s.H - 14, rocks, life)
def hang(me, n=None):                                # off his back, both fists on it, down into the turf
    c = me.c; me.n = n or me.n; h = Hung(c, me, me.x + 13 * me.f, me.y + 1); me.weapon = None; me.rest = P(sink=1, lean=.06, near=(5, -7), far=(8, -10), feet=((5, 0), (-5, 0))); up = P(sink=0, lean=-.1, near=(10, -17), far=(9, -22), feet=((6, 0), (-6, 0)))
    for i, _ in enumerate(me.play(Key(up, 5))): h.lift_ = lerp(3, 11, (i + 1) / 5); yield
    for i, _ in enumerate(me.play(Key(P(sink=4, lean=.2, near=(10, -9), far=(11, -14), feet=((7, 0), (-7, 0))), 2, None, 0, 'line'))): h.lift_ = (5, 0)[i]; yield
    c.thud(h.x, h.y, .6); yield from me.play(Key(P(sink=2, lean=.04, near=(7, -12), far=(8, -14), feet=((6, 0), (-6, 0))), 4)); return h
def founder(c, me, x, y, up, rocks=(), life=46):     # the light goes out over them, and they are where it wanted them: on the rocks
    F = Flame(c, y + 3); c.jolt = 4 + me.lv; c.stop = 2; c.burst('steel', x, y, up, 10, 2.6, lift=1.8, shape='shard', rest=60, streak=0, life=30); c.lit(x, y, 26 + 6 * me.lv, 4)
    for i in range(8): a = i / 8 * math.tau; v = 2.2 * random.uniform(.6, 1.1); F.add(x, up, math.cos(a) * v, math.sin(a) * v * .7, 3, 5 * random.uniform(.7, 1.1), random.randrange(7, 11), i % 2)
    S = [(x + a, y + b, z) for a, b, z in rocks if abs(x + a - me.x) > 26]; reef(c, S, life)
    for i, q in enumerate(near(c, x, y, 40 if me.lv > 1 else 28, 16)):
        way = 1 if q.x > x else -1; q.way = None; q.lean = 0; home = c.away and way != me.f and not q.big
        if q.big: q.hit(0, 0, 0, 50, scrap=True); continue
        q.hit(*((.6 * me.f, -1.8, 3.3) if home else (1.1 * way, -.5 * c.away, 3.6 + .7 * me.lv)), 40, 8 * way, scrap=False); (c.go(after(15 + 5 * i, iter_(lambda q=q: q.wreck(2, 9)))) if me.lv > 1 else spent(c, q, 34 + 8 * i - 16 * (c.t > 120)))
def long_blow(me, on=None, n=(7, 4), reach_=34):     # all the chain let out: he stays where he is, the lamp comes down far ahead, and he springs back
    c = me.c; me.want = 12; yield from me.play(Key(P(sink=2, lean=-.32, near=(-6, -20), far=(8, -12), feet=((7, -2), (-7, 0)), plait=3), n[0], -190, 0, 'both')); me.want = reach_; me.chain = reach_ * .7; me.base = reach_ + 6; yield from me.play(Key(P(sink=4, lean=.4, near=(10, -15), far=(-8, -10), feet=((12, 0), (-9, 0)), tail=9), n[1], 0, 4, 'into', True)); on and on(); me.want = 3; me.base = 9; x = me.x
    yield from me.play(Key(P(sink=1, lean=-.2, near=(6, -16), far=(6, -10), feet=((7, -2), (-5, -2)), tail=3, plait=3), 5, 60, -11, 'out', lift=6), Key(P(sink=4, lean=.1, near=(7, -13), far=(-5, -8), feet=((8, 0), (-7, 0))), 3, 90, -4, 'line', lift=0)); c.dust(me.x, me.y, 6, me.f)
SLOTS = ((-7, -10), (17, 2), (-9, 12), (13, 13), (32, -6))
def drawn(c, q, target, slot, delay=0, speed=1.0):   # it stops, turns to the light and goes to it, rocking like a hull; him it does not see any more
    def way():
        T = target(); m = c.me
        if not T: return
        gx, gy = T[0] + slot[0], T[1] + slot[1]
        if min(q.x, gx) - 14 < m.x < max(q.x, gx) + 14 and abs(q.x - m.x) < 46: gy = m.y + (17 if slot[1] > 5 else -15)
        return gx, gy
    def g():
        q.way = None; q.held_ = False; yield from wait(delay); T = target()
        if T: q.dir = 'right' if T[0] > q.x else 'left'; q.lift = 2; yield from wait(3); q.lift = 0; yield from wait(4)
        q.way = way; q.speed = speed * (.8 if q.big else 1); t0 = c.t
        while q.way is way and not q.hidden and q.stunned <= 0:
            T = target(); q.lean = .13 * math.sin((c.t - t0) * .17 + slot[0])
            if T and abs(q.x - T[0] - slot[0]) < 4: q.dir = 'right' if T[0] > q.x else 'left'
            yield
        q.lean = 0
    c.go(g())
def relight(me, n=1): me.n = n; me.take(); me.rest = P(sink=1, lean=.04, near=(8, -17), far=(-6, -6), feet=((5, 0), (-5, 0))); me.ang = 90; me.want = 3
def reef(c, S, life=46):                             # black rocks stand up out of the grass, the sea on them
    t0 = c.t; S = sorted(S, key=lambda q: q[1])
    def rock(i, k):                                  # split slate: a leaning slab with a slanted broken top, a lower one split off its side
        z = S[i][2]; up = EASE['snap'](min(1, k / 5)) if k < life else 1 - EASE['into'](min(1, (k - life) / 12)); px = {}; g = 1 if i % 2 else -1
        for x0, W, H, tilt_, fall in ((-g * 7.5 * z, 5.5 * z, 14 * z, -g * .22, .5), (0, 7.5 * z ** .8, 25 * z, g * (.2 - .05 * (i % 3)), .34)):
            sunk = round(25 * z * (1 - up)); slab = {}
            for v in range(round(H)):
                k_ = v / H; l = x0 - W * (1 - k_ * .5) + tilt_ * v + (1.5 if k_ > .45 else 0); r_ = x0 + W * (1 - k_ * .35) + tilt_ * v - (1.5 if k_ > .6 else 0); m = l + (r_ - l) * (.3 + .2 * k_)
                for a in range(round(l), round(r_) + 1):
                    e = (a - l) / max(1, r_ - l); e = e if g > 0 else 1 - e
                    if v > H * (1 - fall * e) or v < sunk: continue
                    slab[a, sunk - v] = 'W' if v > H * (1 - fall * e) - 1.3 else 'y' if a < l + 1.5 and k_ > .12 else 'b' if a < m else 'k' if (a - round(m) - v // 2) % 7 == 0 and v % 5 > 1 else 'n'
            px.update(ink(slab))
        return px
    def d(sc, t):
        for i, (a, b, z) in enumerate(S):
            k = t - t0 - 2 - i * 3
            if k < 0 or k > life + 12: continue
            px = rock(i, k)
            if px: sc.put(Cell(ink(px)), a, b, z=0)
            if k == 0: c.thud(a, b, .7 + .2 * z); c.burst('WWyyb', a, b + 1, 6, 6, 2, lift=3.2, streak=4, life=24, glow=False); c.jolt = 4
            if k < 36:                               # surf breaks at its foot, white, torn, and once more lower
                h = (8 * math.sin(min(1, k / 7) * math.pi * .5) * (1 - k / 20) if k < 18 else 4 * math.sin((k - 18) / 18 * math.pi)) * z; q = {}; w = round(10 * z)
                for u in range(-w, w + 1):
                    e = h * (.4 + 1.1 * soft(u * 1.3 + i * 9, k * .7, 8)) * (1 - (u / (w + 1)) ** 2)
                    for v in range(round(e)): q[u, -v] = 'W' if v > e - 2.2 else 'y' if v > e * .4 else 'b'
                if q: sc.put(Cell(ink(q), True), a, b + 3, shadow=False)
    c.each.append(d)
REEF = {1: ((1, 1, 1.05),), 2: ((-7, -3, 1.35), (10, 3, .95)), 3: ((-15, -4, 1.1), (1, -6, 1.75), (15, 3, 1.3), (31, -2, .9))}
def c_light(level):
    c, me, (A, B, C, D) = lamps(level, ((104, 68), (166, 60), (172, 78), (24, 66, False, 'right')), 66); c.fix = 12 + 4 * level; B.hidden = level < 2; C.hidden = level < 3
    def run():
        D.speed = .6; D.way = lambda: (me.x - 44, 67); yield from me.stand(6); yield from under(me); yield from over(me)
        if level > 1: come(me, A, d=24, speed=.8); yield from wait(2); yield from whirl(me, 1.25, 25 + 3 * level)
        yield from me.settle(5); h = yield from cast_(me, 50); F = [q for q in (D, A, B, C) if not q.hidden]; lamp = lambda: (h.x, h.y); [drawn(c, q, lamp, SLOTS[i], 3 * i, 2.1 if i == 0 else 1.5) for i, q in enumerate(F)]
        if level > 1: D.fling, A.fling, C.fling = (.8, -1.8, 3.3), (2.2, -.6, 2.5), (1.9, .9, 3.8); B.fling = (-.2, -.5, 2.0)      # each lands on ground of its own
        yield from fish(me, h, 60 if level < 3 else 54); got = yield from haul(me, h)
        if level > 1: c.go(after(18 if level == 2 else 20, iter_(lambda: B.wreck(1.8, 9, 1.6))))
        if level == 2: yield from over(me)
        if level == 3: yield from whirl(me, 1.25, 33, 3)
        if level == 1: yield from me.play(Key(P(sink=0, lean=-.06, near=(2, -20), far=(-7, -7), feet=((8, 0), (-7, 0))), 6, 40, 1, 'out', True))
        for i, q in enumerate(q for q in got if not q.hidden): spent(c, q, 12 + 9 * i) if i < level else None
        yield from me.settle(8); yield from me.stand(16)
    return c.film(run(), n=(180, 200, 200)[level - 1])
def shine(c, hs, period=44):                         # two lamps on one swell: as one sinks the other flares, and they turn round to that
    t0 = c.t
    def g():
        while not all(h.gone for h in hs):
            k = (c.t - t0) / period; up = int(k) % 2; j = min(1, (k % 1) * 6)
            for i, h in enumerate(hs): on = j if i == up else 1 - j; h.glow = .5 + .6 * on; h.n = 1 + round(2 * on)
            yield
    c.go(g()); return lambda: hs[int((c.t - t0) / period) % 2]
def c_heavy(level):
    c, me, F = lamps(level, ((104, 60), (150, 62), (168, 75), (28, 66, False, 'right'), (204, 68), (224, 73)), 128 if level == 2 else 74); c.away = level != 2; E = F[4:]; F = F[:4]; [setattr(q, 'hidden', i >= (1, 0, 2)[level - 1]) for i, q in enumerate(E)]; c.fix = 12; c.cam = 12; F[2].hidden = level < 2; F[1].hidden = level < 3
    if level == 2: F[0].x = 164; F[1].x = 182; F[2].x = 150; F[2].y = 82; F[3].x = 30
    def tap():                                       # one lamp: he hangs it, walks off the other way, they go past him to it
        yield from me.stand(3); yield from under(me); me.n = level; h = yield from hang(me); T = lambda: (h.at, h.y); [drawn(c, q, T, SLOTS[i], 3 * i, 1.5) for i, q in enumerate([q for q in (F[3], F[0], F[2], F[1]) if not q.hidden])]
        yield from me.go(-26, 1.9); me.dir = 'right'; yield from me.settle(4); relight(me, 1); yield from me.stand(16); yield from me.go(max(3, h.at - me.x - 53), 1.6); yield from long_blow(me, lambda: h.burst(REEF[level], 34)); yield from me.settle(5); [setattr(q, 'speed', 1.9) or setattr(q, 'way', lambda q=q, i=i: (me.x + 53 + 23 * i, 68 + 5 * i)) for i, q in enumerate(E)]; yield from me.stand(24 + 5 * level); me.n = level
        yield from whirl(me, 1.0, 27); yield from slam(me, level, 20 if level == 3 else 30); yield from me.settle(8); yield from me.stand(44)
    def two():                                       # two lamps, he between them, and they go to and fro; then the whirl takes both
        yield from me.stand(2); h = yield from hang(me, 3); [drawn(c, q, lambda: lit()[0:2], SLOTS[i], 2 * i, 2.5) for i, q in enumerate(F) if not q.hidden]; me.dir = 'left'; yield from me.go(-64, 3.6, True); h2 = yield from hang(me, 3); pick[:] = [shine(c, [h2, h])]
        yield from me.go((h.at + h2.at) / 2 - me.x, 2.2); me.dir = 'right'; relight(me, 2); yield from me.settle(4); yield from me.stand(68)
        for q in F: q.speed = 0
        yield from whirl(me, 1.6, abs(h.at - me.x) - 2, 1, lambda x, y: [g.burst(REEF[2], 30) for g in (h, h2) if abs(x - g.at) < 14 and abs(y - g.y) < 14]); yield from me.settle(8); yield from me.stand(50)
    pick = []
    def lit():
        if pick: g = pick[0](); return g.at, g.y
        g = next((a for a in c.acts if isinstance(a, Hung)), None); return (g.at, g.y) if g else (me.x, me.y)
    return c.film(two() if level == 2 else tap(), n=200)
def slam(me, n, life=30):                            # out of the whirl down ahead with all the chain: the rocks run away from him in a line
    c = me.c; me.want = 12; yield from me.play(Key(P(sink=0, lean=-.3, near=(-3, -24), far=(5, -20), feet=((7, -3), (-6, 0))), 5, -160)); me.want = 24; me.base = 28; yield from me.play(Key(P(sink=5, lean=.44, near=(10, -11), far=(9, -9), feet=((12, 0), (-9, 0)), tail=9), 3, 10, 5, 'into', True)); x = me.x + 44 * me.f; me.weapon = None; me.base = 9; founder(c, me, x, me.y, 5, tuple(((4 + 19 * i) * me.f, (0, -4, 3)[i], (.95, 1.2, 1.55)[i]) for i in range(n)), life)
    yield from me.play(Key(P(sink=4, lean=.3, near=(8, -7), far=(7, -6), feet=((12, 0), (-9, 0))), 9)); relight(me)
def c_big(level):
    c, me, (G, A) = lamps(level, ((20, 66, True, 'right'), (176, 66)), 88); c.fix = 12; c.cam = 12
    def run():
        yield from me.stand(4); me.n = 3; h = yield from hang(me); T = lambda: (h.at, h.y); drawn(c, G, T, (-13, -2), 0, 1.9); drawn(c, A, T, (22, 3), 8, .9); yield from me.go(-34, 1.8); me.dir = 'right'; yield from me.stand(36); G.way = None; G.lean = 0
        def down(): h.burst(((-19, -6, 1.35), (7, 5, 1.1)), 80); G.stunned = 60
        c.go(strike_lamp(G, h, down)); yield from wait(22); relight(me); yield from me.settle(6); yield from me.stand(6)
        yield from me.go(max(4, G.x - me.x - 34), 1.8); G.stunned = 0; yield from under(me); yield from over(me); G.stunned = 30; yield from me.go(-14, 1.6, turn=False); yield from me.settle(8); yield from me.stand(18)
    return c.film(run(), n=184)
def strike_lamp(G, h, on):                           # it strikes the light it came to, and that is the end of it
    G.held_ = True; f = 1 if h.at > G.x else -1; G.dir = 'right' if f > 0 else 'left'; x = G.x
    for i in range(11): G.lean = -.24 * f * ease((i + 1) / 11); G.x = x - 3 * f * ease((i + 1) / 11); yield
    for i in range(3): G.lean = .4 * f; G.x += 2.4 * f; yield
    on()
    for i in range(60): G.lean = .4 * f * (1 - ease(i / 12)) if i < 12 else .09 * math.sin(i * .7) * (1 if i % 24 < 12 else 0); G.x = G.x + (.5 if i % 2 else -.5) * (i % 24 < 12); yield      # wedged between two rocks it tears at them
    G.lean = 0
def c_fight(level):
    c, me, (A, B, C, D, G) = lamps(level, ((100, 68), (196, 60), (214, 79), (-14, 70, False, 'right'), (-44, 66, True, 'right')), 56, True)
    def run():
        yield from me.stand(4); come(me, A, d=26); yield from me.go(8, 1.6); yield from under(me); c.go(lunge(A, me, 8, (5, 3, 6), lambda: hurt(me))); yield from wait(7); yield from me.play(Key(P(sink=3, lean=-.35, near=(-4, -16), far=(6, -13), feet=((8, -1), (-7, 0)), hat=(0, -2)), 3, 120, -9)); yield from over(me); yield from whirl(me, 1.2, 29); A.hidden or A.wreck(1.8, 9, 1)
        yield from me.dash(34, 7); me.n = 3; h = yield from hang(me); c.fix = h.at - 112; T = lambda: (h.at, h.y); D.x = max(D.x, me.x - 74); G.x = max(G.x, me.x - 96); [drawn(c, q, T, s_, w_, v_) for q, s_, w_, v_ in ((D, SLOTS[2], 0, 1.7), (B, SLOTS[1], 0, 1.1), (C, SLOTS[3], 5, 1.1), (G, (-5, -11), 0, 2.4))]
        yield from me.go(-34, 2.4); me.dir = 'right'; relight(me); yield from me.settle(4); yield from me.stand(28); yield from me.go(max(3, h.at - me.x - 53), 2)
        def out_(): c.flash = 2; h.burst(((-21, -5, 1.2), (12, -9, 1.8), (28, 3, 1.25), (3, 7, .8)), 58); G.stunned = 70
        yield from long_blow(me, out_); yield from me.settle(5); yield from me.stand(6); yield from me.go(max(3, G.x - me.x - 38), 2.4); me.want = 10; yield from over(me); yield from me.go(-10, 2.4, turn=False); yield from me.settle(5); yield from me.stand(12)
    return c.film(run(), n=224)
SCENES = {k: v for k, v in list(globals().items()) if re.fullmatch('[abc]_(light|heavy|big|fight)', k)}
if __name__ == '__main__': pass
