# rise_man.py: what The Way Up wears and how he stands: tall, elbows out, both fists low with the knuckles down: every blow comes up from there.
# 1 one iron strap over the knuckles | 2 iron on both, a blue flame straight up off each | 3 arms black, white fire, bolts that climb them
from rise_fire import *
import man as kit
IRON = ('.uyb.\nuunnk\nuuyb.\nuunnk\n.uyb.', '.uyb.\nuunnk\nuuyb.\nuunnk\n.wyb.')
FORGED = ('nnbk.\nnnnyb\nnnnkk\nnnnyb\n.nnbk', 'nnnk.\nnnnbn\nnnnkk\nnnnbn\n.nnnk')     # level 2: dark iron, three knuckles that glint
DARK = ('.WWWn\nnWynk\nnnnnk\nnpnnk\n.kkk.', '.WyWk\nnnnkk\nnnnnk\nnpnkk\n.kkk.')
TORCH = {1: (0, 0), 2: (0, 0), 3: (0, 0)}                 # nothing burns on a resting fist: raised, cuffed or burning it was named a mug, a bottle, a torch five times (the user's hard rule)
REST = (('.ooo.\nosooo\nsooou\noouuu\n.uuu.', '.oob.\nsooo\nsoobk\nooou\n.uub.'), ('.oon.\nsoobn\nsooon\nooobn\n.uun.',) * 2, DARK)      # at rest: a bare fist, the iron only over the knuckles
class Way(Gear):
    """hot: frames left of a blow: the fist's fire is torn out behind it, along way (degrees, 90 straight down). torch: heights of the flames off (near, far), 0 none; size grows with a blow. t: the clock"""
    fistless = (True, True)
    def __init__(s, level): s.level, s.t, s.torch, s.tip, s.tipk, s.hot, s.way, s.lift, s.lead, s.calm = level, 0, TORCH[level], None, 1, 0, 90, 0, 1, True; s.fore = ('oou', 'uuw') if level < 3 else ('ynn', 'nnk')
    def hand(s, at, ang, which, man):
        L = s.level; q = {}; e = man.elbow[which]; d = math.dist(e, at) or 1; u, v = (at[0] - e[0]) / d, (at[1] - e[1]) / d
        if s.calm: stamp(REST[L - 1][which], at, ang, q); c = (at[0] - u * 3.6, at[1] - v * 3.6); L < 3 and bone(q, (c[0] + v * 1.6, c[1] - u * 1.6), (c[0] - v * 1.6, c[1] + u * 1.6), .8, .8, ('uw', 'bn')[L - 1])
        elif L == 1 and which == 0: stamp(HANDS['fist'][0], at, ang, q)
        else: stamp((IRON, FORGED, DARK)[L - 1][which], at, ang, q)
        if L == 1 and which and not s.calm: e0 = (at[0] - u * 3.4, at[1] - v * 3.4); bone(q, (e0[0] + v * 1.8, e0[1] - u * 1.8), (e0[0] - v * 1.8, e0[1] + u * 1.8), 1.4, 1.4, 'uw'); [q.__setitem__((round(e0[0] - 2 - i), round(e0[1] + 1 + (i > 1) + math.sin(s.t * .4 - i) * .6)), 'uw'[i % 2]) for i in range(5)]        # the strap's loose end
        if L == 2 and not s.calm: c = (at[0] - u * 3.4, at[1] - v * 3.4); bone(q, (c[0] + v * 1.8, c[1] - u * 1.8), (c[0] - v * 1.8, c[1] + u * 1.8), 1.6, 1.6, ('yn', 'bn')[which])
        out = ink(q)
        if L == 3: k = (s.t // 2 + which * 2) % 4 / 4; b = {}; bolt(b, (e[0] + u * d * k * .7, e[1] + v * d * k * .7), (e[0] + u * d * min(1, k * .7 + .5), e[1] + v * d * min(1, k * .7 + .5)), s.t // 2 + which * 7, 3, 1.3, 'W', False); out.update(b)
        return out
    def knee(s, at, ang, which, man):                # iron caps from level 2 on: knee, elbow and fist are one line
        return {} if s.level < 2 else ink(stamp(('.yW.\nybWb\nybbn\n.nn.', '.by.\nbbyn\nbnnn\n.nn.')[which] if s.level == 2 else ('.WW.\nnnWn\nnnnn\n.nn.', '.WW.\nnnWn\nnnnn\n.nn.')[which], at, 0))
    def under(s, man):
        q = {}; man.push()
        if s.level < 2: return q
        for n in (1, 0):
            x, y = man.handat[n]; e = man.elbow[n]
            if n == s.lead and s.hot: k = min(1, s.hot / 3); q.update({(a, b): c for (a, b), c in move(trail(s.t, s.level, 8 + 15 * k, s.way), x, y).items() if b < 3 + s.lift})
            elif s.torch[n] and not (s.tip and s.tip[3] and s.tip[1] == n and s.tip[0] == 'elbow'): q.update(ink(move(torch(s.t + n * 5, s.level, s.torch[n]), x, y - 1)))
        return q
class Climber(Man):
    """the puppet with one joint pushed where a blow needs it: gear.tip = (elbow | kneeat, 0 near 1 far, (x, y), height of the flame on it)"""
    def push(s):
        if s.gear.tip and not getattr(s, 'pushed', False): s.pushed = True; k, n, at, _ = s.gear.tip; q = s.tf(at); o = getattr(s, k)[n]; w = s.gear.tipk; q = (o[0] + (q[0] - o[0]) * w, o[1] + (q[1] - o[1]) * w); getattr(s, k)[n] = q; o = s.handat if k == 'elbow' else s.footat; (s.arm_ang if k == 'elbow' else s.leg_ang)[n] = math.degrees(math.atan2(o[n][1] - q[1], o[n][0] - q[0]))
    def build(s, out, *a):
        s.push(); super().build(out, *a); X = [x for x, _ in out]; Y = [y for _, y in out]; seen = set()      # grass shut in between his limbs reads as a hole: ink
        for p in [(x, y) for x in range(min(X), max(X) + 1) for y in range(min(Y), max(Y) + 1) if (x, y) not in out]:
            if p in seen: continue
            st, grp, open_ = [p], {p}, False
            while st:
                x, y = st.pop()
                for i, j in N4:
                    r = (x + i, y + j)
                    if not (min(X) <= r[0] <= max(X) and min(Y) <= r[1] <= max(Y)): open_ = True
                    elif r not in out and r not in grp: grp.add(r); st.append(r)
            seen |= grp
            if not open_ and len(grp) < 9: out.update({r: 'k' for r in grp})
LEGS = 22                                            # long legs: at rest he stands up tall, squatting he was a man on a toilet (a stranger, 12-27)
STAND = {l: Pose(sink=-10, lean=.04, near=(-11, -3), far=(14, -5), feet=((-8, 0), (6, 0)), knee=(-.3, -.4), elbow=(1, -1)) for l in (1, 2, 3)}
def run(k):                                          # the low run, k quarters of a stride: chest over the front knee, hips up, the back leg drives, his fist low ahead
    a = k * math.pi / 2; ft = lambda a: (math.cos(a) * 11 - 2, min(0, math.sin(a) * 6)); return Pose(sink=1, lean=.68, near=(-12 + math.cos(a) * 4, -10), far=(17, -6), feet=(ft(a), ft(a + math.pi)), head=(0, 1))
E = dict(elbow=(1, -1)); UP = dict(front=(1, 0, 0, 1), elbow=(1, -1))
# a blow: its pose, the flames off (near, far), the pushed joint
Q = dict(
    # a, Higher Each Time: short, long, leaping; the slide and the fist straight up from under it; the great one; knee, elbow, sky
    short=(Pose(sink=0, lean=.2, near=(-12, -9), far=(15, -18), feet=((-8, 0), (6, 0)), **E), (0, 11), ('elbow', 1, (13, -7), 0)),
    long=(Pose(sink=-5, lean=.3, near=(-13, -5), far=(23, -18), feet=((-15, 0), (6, 0)), knee=(-.4, -.6), **E), (0, 15), None),
    show=(Pose(sink=-7, lean=.18, near=(-12, -5), far=(17, -29), feet=((-13, 0), (6, 0)), knee=(-.3, -.5), **E), (0, 15), None), ready=(Pose(sink=-6, lean=.03, near=(12, -12), far=(-14, -6), feet=((-13, 0), (7, 0)), knee=(-.4, -.6)), (0, 12), None),      # in the looks: the long one with no foe at it, upright
    leap=(Pose(sink=-3, lean=0, near=(-7, -3), far=(8, -32), feet=((-3, 3), (1, 5)), head=(-2, 1), **E), (0, 17), None),
    slide=(run(0), (0, 12), None), scoop=(Pose(sink=0, lean=.3, near=(-12, -6), far=(15, -22), feet=((-14, 0), (7, 0)), **E), (0, 12), None),
    # where the fist meets the foe: under it, his knees deep, the arm still bent; a big one's chest
    hook=(Pose(sink=0, lean=.24, near=(-13, -8), far=(17, -5), feet=((-11, 0), (7, 0))), (0, 12), None), jab=(Pose(sink=0, lean=.3, near=(-13, -8), far=(19, -13), feet=((-15, 0), (7, 0)), **E), (0, 12), None),
    under=(Pose(sink=3, lean=-.02, near=(-12, -6), far=(4, -29), feet=((-15, 0), (8, 0)), head=(-2, 1), **E), (0, 16), None),
    load=(Pose(sink=-3, lean=.03, near=(12, -12), far=(-14, -6), feet=((-13, 0), (7, 0)), elbow=(1, 1)), (0, 12), None),
    great=(Pose(sink=-3, lean=.12, near=(-14, -1), far=(14, -31), feet=((-7, 4), (4, -4)), head=(-2, 1), **UP), (0, 0), ('kneeat', 1, (11, -13), 0)),
    knee=(Pose(sink=-2, lean=-.04, near=(-13, -13), far=(-5, -17), feet=((3, -7), (-3, 3)), front=(1, 0, 1, 0), **E), (0, 0), ('kneeat', 0, (12, -16), 0)),
    elbow=(Pose(sink=-1, lean=.1, view='down', near=(-13, -5), far=(7, -19), feet=((-8, 0), (4, -3)), front=(0, 1, 1, 0), **E), (0, 0), ('elbow', 1, (14, -27), 0)),
    sky=(Pose(sink=-3, lean=0, roll=34, near=(-9, -4), far=(5, -33), feet=((-4, 3), (1, 5)), head=(-2, 1), **E), (0, 17), None),
    fall=(Pose(sink=-2, lean=.04, near=(-13, -15), far=(12, -17), feet=((-6, 2), (5, 0)), **E), (0, 10), None),
    land=(Pose(sink=3, lean=.12, near=(-13, -12), far=(13, -14), feet=((-8, 0), (8, 0)), **E), (0, 10), None),
    turn=(Pose(sink=0, lean=.08, view='up', near=(-9, -12), far=(9, -9), feet=((-6, 0), (5, -2)), **E), (0, 10), None),
    air=(Pose(sink=-1, lean=.1, view='down', near=(-12, -8), far=(9, -10), feet=((-4, 1), (5, -3)), **E), (0, 10), None),
    # b, From Below: the fist raised, struck down on one knee; the row called up; on the spout's shoulder; both fists in left and right of the knee
    high=(Pose(sink=-1, lean=-.08, near=(-14, -12), far=(7, -32), feet=((-8, 0), (7, 0)), **E), (0, 14), None),
    down=(Pose(sink=-2, lean=.1, near=(-13, -16), far=(16, 0), feet=((5, 0), (-18, 0)), elbow=(1, 1), front=(1, 0, 1, 0), head=(0, -1)), (11, 0), None),
    row=(Pose(sink=-2, lean=.06, near=(-7, -31), far=(16, 0), feet=((5, 0), (-18, 0)), elbow=(-1, 1), front=(1, 0, 1, 0), head=(0, -1)), (15, 0), None),
    drawn=(Pose(sink=0, lean=.06, near=(9, -11), far=(16, -14), feet=((6, 0), (-13, 0)), elbow=(1, 1), front=(1, 0, 1, 0)), (0, 11), None),
    ride=(Pose(sink=0, lean=.34, near=(23, -23), far=(-9, -7), feet=((-7, 0), (5, 0)), elbow=(1, 1), front=(1, 0, 0, 1), head=(-1, 0)), (0, 0), None),
    grip=(Pose(sink=-2, lean=.1, near=(-4, 0), far=(16, 0), feet=((6, 0), (-18, 0)), elbow=(1, 1), front=(1, 0, 1, 0), head=(0, -1)), (0, 0), None),
    # he lifts: side on, one foot ahead, the trunk back against the weight, both elbows under the fists; heft: the last shove
    pull=(Pose(sink=1, lean=-.13, near=(9, -14), far=(16, -17), feet=((-10, 0), (8, 0)), head=(-1, 0), elbow=(1, 1), front=(1, 0, 1, 0)), (12, 12), None),
    heft=(Pose(sink=-1, lean=-.17, near=(8, -19), far=(15, -23), feet=((-10, 0), (8, 0)), head=(-1, 0), elbow=(1, 1), front=(1, 0, 1, 0)), (14, 14), None))
class Air(Stage):                                    # his stage: what a step or a fall throws up is grass and dark crumbs, no yellow dust
    def dust(s, x, y, n=5, way=0, *a, **k): s.burst('turf', x, y, 1, min(4, n // 2 + 1), 1.2, 180 if way > 0 else 0, 80, lift=1.1, shape='leaf', rest=6, glow=False)
    def thud(s, x, y, size=1, turf=True): s.burst('turf', x, y, 1, round(6 * size), 1.6, -90, 160, lift=1.5, shape='leaf', rest=8, glow=False); s.burst('dirt', x, y, 1, round(4 * size), 1.4, -90, 160, lift=1.6, shape='chip', rest=6, glow=False)
class Riser(Him):
    """him in this style; arms stretch to 21 px on the frame of a blow. me.do(name) -> the pose, sets flames and joint; me.fire(near, far)"""
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, Way(level), tone={1: 'Wss', 2: 'Wyb', 3: 'WWp'}[level]); s.rest = s.p = STAND[level]; s.motes = []; s.want = None; s.up = None
    def man(s):
        was = kit.ARM, kit.LEG; kit.ARM, kit.LEG = 21, LEGS; m = Climber(s.look, s.live(), s.gear, s.chains if not s.calm else None); kit.ARM, kit.LEG = was; return m
    def do(s, name):
        p, s.gear.torch, s.want = Q[name]
        if s.want: s.gear.tipk = s.gear.tipk if s.gear.tip and s.gear.tip[:2] == s.want[:2] else 0; s.gear.tip = s.want
        return p
    def dash(s, dx=40, n=8):                         # the slip on his long legs: a lunge, never a man who sits down
        s.solid = False; back = (dx > 0) != (s.f > 0); s.c.dust(s.x, s.y, 7, s.f); A = dict(elbow=(1, -1), knee=(-.3, -.5))
        low, way = Pose(sink=-6, lean=.12, near=(-12, -4), far=(13, -5), feet=((-9, 0), (7, 0)), **A), Pose(sink=-5, lean=-.12 if back else .3, near=(-14, -7), far=(13, -6), feet=((-14, 0), (9, 0)), **A)
        yield from s.play(Key(low, 2), Key(way, n, abs(dx) * (-1 if back else 1)), Key(low, 4)); s.solid = True; s.c.dust(s.x + 4 * s.f, s.y, 5, -s.f)
    def fire(s, near=10, far=14): s.gear.torch = (near, far)
    def settle(s, n=7): s.p = s.p.but(roll=(s.p.roll + 180) % 360 - 180); s.fire(*(TORCH[s.level])); s.want = None; yield from s.play(Key(s.rest, n, how='both', lift=0)); s.calm = True
    def swept(s, keep=3):                            # the way of the fist from the hip up to it: thinner than his arm, torn open from its lower end, gone two frames after
        q = super().swept(keep) if s.level == 1 or 'f' not in s.smear else {}; m = s._m      # at 2 and 3 the fire he drags behind the fist (trail) is the smear
        if not q or not m: return q
        P = [(s.x + s.f * a, -s.lift + b) for a, b in (*m.handat, *m.footat, *m.kneeat, *m.elbow)]; d = lambda x, y: min(math.dist((x, y), p) for p in (P[:2] if s.smear in ('n', 'f', 'nf') else P))
        return clean({(x, y): c for (x, y), c in q.items() if (k := d(x, y)) < 26 and noise2(x, y // 3, s.c.t) > .12 + k / 34}, 4)
    def tick(s):
        g = s.gear; g.tipk = min(1, g.tipk + .5) if s.want else g.tipk - .34; g.tip = g.tip if g.tipk > 0 else None; g.thigh = ('rrww', 'wwk') if g.tip and g.tip[0] == 'kneeat' else None; g.calm = s.calm; g.fore = ('ynn', 'nnk') if s.level > 2 else ('oou', 'oou' if s.calm else 'uuw'); super().tick(); g.hot = max(0, g.hot - 1); g.lift = s.lift; g.t = t = s.c.t
        if len(s.trail) > 2: (x0, u0), (x1, u1) = s.trail[-3]['nf'[g.lead]], s.trail[-1]['nf'[g.lead]]; dx, dy = (x1 - x0) * s.f, u0 - u1; g.way = math.degrees(math.atan2(-dy, -dx)) if math.hypot(dx, dy) > 5 else 90
        c = s.c
        # what comes off, all of it upward: blades and crumbs of grass (1), blue licks (2), white splinters and whole sods that hang (3)
        if t % (9, 7, 7)[s.level - 1] == 0:
            i = random.randrange(3)
            if s.level == 1 or s.level == 3 and i == 2: x, y, u, v = s.x + random.choice((-1, 1)) * random.uniform(9, 19), s.y + random.uniform(-3, 4), 0, .45
            else: x, y, u = s.at(s.man().handat[t // 7 % 2]); x += random.uniform(-4, 4); u += 14; v = .9
            s.motes.append([x, y, u, v, 0, i])
        for m in s.motes: m[2] += m[3]; m[4] += 1; m[3] *= .985
        s.motes = [m for m in s.motes if m[4] < (30, 22, 30)[s.level - 1]]
    def draw(s, sc):
        super().draw(sc); [sc.put(Cell(mote(s.level, m[5]), True), m[0], m[1], lift=m[2], shadow=False, z=-1) for m in s.motes]
