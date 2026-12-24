# sleeper.py: The Sleeper, a second older head on his shoulders. level 2: it hangs asleep at the end of its long neck, a dead weight over his wing; level 3: it has risen, awake, and looks where he does not.
# st: (out, fwd, up of its skull, look in 15 degrees, pitch in 10, jaw 0 1 2, lid 0 shut 1 slit 2 open, free 1: the place is not turned with the trunk, his yaw in 15 degrees); Nap: its own mind
from scene import *
import skulls
from drake import neckline, unit, cr, smoothstep, YAW
FORM = {2: Form(1.45, head=2), 3: Form(1.75, head=3)}
mat('old', 'kwwu', .5, True); mat('tuft', 'kk', 1.4)
DOWN = {2: ((22, 2, 17), (-1, -25, 17)), 3: ((17, -3, 27), (-1, -22, 27))}; UP = {2: ((-4, -7, 35), (-1, -12, 38)), 3: ((-4, -12, 35), (-1, -11, 37))}      # hanging, risen; each from the front and from the side
def spot(table, me): return V(*table[me.level][me.dir in ('left', 'right')])
DYE = dict(M='w', L='u', D='w', T='W', H='s', h='u', u='u')
def old(lv, lid):                                   # an older skull in wine and umber, always told in profile: turned to us or from us it is only shorter, the far horn behind it
    def draw(view, jaw, short):
        z = (.8, 1)[lv - 2]; f = skulls.bare('side', jaw, lv, 0); f = {q: {0: 'u', 1: 's', 2: 'o'}[lid] if c == 'E' else DYE.get(c, c) for q, c in f.items()}; h = lambda *p, **k: skulls.horn(f, [(x * z, y * z, r * z) for x, y, r in p], **{'light': 'u', 'dark': 'w', **k})
        if view != 'side': f = {(x - 2 * (x > 9), y): c for (x, y), c in f.items() if x not in (8, 9)}; h((3, -4, 1.1), (0, -6.2, .8), (-3, -7, .4), light='w', under=True)
        h((0, -2, 1.9), (-4, -4.4, 1.5), (-8, -5, 1), (-12, -3.6, .4))
        return skulls.rotated(f, -18 * short) if short else f       # the kit turns only heads seen from the side
    return draw
HANG = {(2, 0): """...kkkk.....
..kwwuukk...
.kwwwwuuuk..
.kwwwwwuuuk.
kwwwwwkkuuk.
kwwwwkssskk.
kwwwwwkkkuk.
kwwkwwwwwuk.
.kwkkwwwwuk.
.kwwkwwwwuk.
..kwwkwkwuk.
..kkwwkwwwk.
....kkwkWk..
......kk....""", (2, 1): """...kkkk.....
..kwwuukk...
.kwwwwuuuk..
.kwwwwwuuuk.
kwwwwwkkuuk.
kwwwwkssskk.
kwwwwwkkkuk.
kwwkwwwwwuk.
.kwkkwwwwuk.
.kwwkkwwwuk.
.kwwukkkwuk.
..kwwukwwwk.
..kkwwkkWk..
....kkk.....""", (3, 0): """....kkkkk.....
...kwwuuukk...
..kwwwwuuuuk..
.kwwwwwwuuuk..
.kwwwwwwuuuuk.
kwwwwwwkkkuuk.
kwwwwwksssskk.
kwwwwwwkkkkuk.
kwwwkwwwwwwuk.
.kwwkwwwwwwuk.
.kwwwkwwwwwuk.
.kwwwwkwwwwuk.
..kwwWkwwkwuk.
..kwwwkwwkwuk.
...kwwkkwwwwk.
...kkwwkkwwWk.
.....kkk.kkWk."""}                                  # asleep: the skull hangs by its nape, lid down; the jaw slides
def hang(lv):
    def draw(view, jaw, short):
        z = (.85, 1)[lv - 2]; f = {(x - 4, y - 2): c for y, r in enumerate(HANG[lv, int(jaw > 0 and lv == 2)].split()) for x, c in enumerate(r) if c != '.'}; skulls.horn(f, [(2 * z, -1, 1.8), (1, -6 * z, 1.4), (-2, -9.4 * z, 1), (-7 * z, -11 * z, .4)], 'u', 'w'); return f
    return draw
LIMP = {lv: hang(lv) for lv in (2, 3)}
OLD = {(lv, lid): old(lv, lid) for lv in (2, 3) for lid in (0, 1, 2)}
def risen(lv, up, q): a, b = (t[lv][0][2] * (1 - q) + t[lv][1][2] * q for t in (DOWN, UP)); return max(0, min(1, (up - a) / (b - a)))
def mass(B, F, lv, i, P):
    k = F.k; z = F.q; mix = lambda a, b, t: V(*a) * (1 - t) + V(*b) * t; d = {2: 0, 3: 1 + 2 * z}[lv]; B.drop('mane'); n = B.get('neck')      # his red head goes lower: room for the other over it
    u = np_ramp(len(n.pts)); n.pts = n.pts.copy(); n.pts[:, 2] -= d * u; F.neckline = F.neckline.copy(); F.neckline[:, 2] -= d * np_ramp(len(F.neckline)); F.heads[0].c = F.heads[0].c - (0, 0, d); F.head = F.head - (0, 0, d); F.mouth = F.mouth - (0, 0, d)
    s = P.st or ((*DOWN[2][z > .5], 11.5 if z > .5 else 6, 5, 0, 0, 0, 6 * (z > .5)) if lv == 2 else (*UP[3][z > .5], 11 if z > .5 else 6, 0, 0, 2, 0, 6 * (z > .5))); a = math.radians(s[3] * 15); b = math.radians(s[4] * 10); way = V(math.sin(a) * math.cos(b), math.cos(a) * math.cos(b), -math.sin(b))
    c = V(*s[:3]) + (0, 0, (0, 0, 1, 1, 1, 0, 0, 0)[(i + 3) % 8]); t = F.f['trunk']; o = V(0, -5, t[2][2]); c = c if s[7] else c + F.T(o) - o; up = risen(lv, s[2], z)
    base = F.T(mix((-1.5, t[2][1] + 1 + 4 * up, t[2][2] + 1.5), (0, -5 - 2 * (lv == 3), t[2][2] + .5), z)); d0 = F.D(mix(mix((.6, -.1, 1), (-.35, -1, 1.1), up), mix((0, -.7, 1), (0, .1, 1), up), z)); L = max(({2: 43, 3: 36}[lv] * (1 - up) + {2: 27, 3: 26}[lv] * up) * k, 1.08 * math.dist(base, c))
    q = neckline(base, d0, c - way * 1.5 * k, way * 1 + (0, 0, .5 * up), L, V(0, 0, 9 * k * s[7]), n=9); q = [V(p[0], p[1], max(p[2], 2)) for p in q]; r = [3.7, 3.4, 3.1, 2.8, 2.6, 2.4, 2.3, 2.3, 2.3]; B.tube('old', [(*p, z_ * k) for p, z_ in zip(q, r)], 'old', 'old', 3)
    for j in range(2, 7):                            # the mane stands on the back of the old neck
        g = unit(q[j + 1] - q[j - 1]); o = V(0, -1, .4) if abs(g[1]) < .8 else V(0, -.3, 1); o = unit(o - (o @ g) * g); B.thorn(f'tuft{j}', q[j] + o * 1.6 * k, o - g * (.5 + .4 * (up < .5)), (5.6 - .4 * j) * k * (.8 + .2 * up), (1 + .6 * up) * k, 'tuft', 'tuft')
    y = math.radians(s[8] * 15); near = 5 + 17 * z; dn = V(-math.sin(a) * math.sin(b), -math.cos(a) * math.sin(b), -math.cos(b)); F.old = c; F.oldway = way; F.oldmouth = c + way * (10, 13)[lv - 2] + dn * 3      # nearer to us along the line of sight: his wing never cuts through the old skull
    limp = s[6] == 0 and s[4] > 3; F.heads.append(Head(c + V(-math.sin(y), math.cos(y), .25) * near, s[3] * 15, 0 if limp else s[4] * 10, (0, .4, 1)[s[5]], 'old', LIMP[lv] if limp else OLD[lv, s[6]]))
def wing(w, F, lv, st, i):                           # folded he holds them lower than ever, room for the other neck; at level 2 the left one is pressed down by it
    z, o = F.q, 1 - w.open; g = (1 - risen(2, st[2], z)) if lv == 2 and st else lv == 2
    for j, p in enumerate(w.tips):
        top = p[2] - max(0, p[2] - 20) * .5 * z * o; x = p[0]
        if lv == 2 and w.side > 0: top -= max(0, p[2] - 14) * .5 * (1 - z) * o * g; x -= 4 * (1 - z) * o * g
        w.tips[j] = V(x, p[1] + 3 * z * o * (lv == 2), top)
def np_ramp(n): import numpy as np; return np.linspace(0, 1, n)
def head(face, view, jaw, lv, st, size):            # the red one: one pair laid back, at 3 a short second pair
    z = (.8, 1)[lv - 2]; h = lambda *p, **k: skulls.horn(face, [(x * z, y * z, r * z) for x, y, r in p], **k)
    if view in ('side', 'away') and lv == 2: h((-1, -2, 1.9), (-5, -5, 1.4), (-10, -6, .4))
    elif view in ('side', 'away'): h((-1, -3, 1.8), (-4, -5.4, 1.4), (-7, -7, 1), (-10, -9.6, .4)); lv == 3 and h((-1, 3, 1.2), (-4, 5, .9), (-6, 8, .4))
    elif view == 'quarter': h((-4, -1, 1.8), (-9, -4, 1.5), (-12, -8, .4), under=True); h((4, -2, 1.5), (7, -5, 1.2), (8, -9, .4), under=True)
    else:
        for s in (-1, 1): h((s * 4, 0, 1.9), (s * 9, -3, 1.6), (s * 12, -8, .4), under=view == 'front'); lv == 3 and h((s * 5, 3, 1.4), (s * 9, 3, 1.1), (s * 11, 1, .4), under=view == 'front')
    return face
class Nap:
    """the mind of the old head. at: its place standing; it swings there like a weight on a spring. play: [(frames, how)] a script that goes over its own will, how(nap, u 0 to 1)"""
    def __init__(s, me): s.me, s.at, s.v, s.look, s.vl, s.pitch, s.jaw, s.lid, s.free, s.play, s.t, s.k, s.hold = me, spot(DOWN if me.level == 2 else UP, me), V(0, 0, 0), None, 0, 0, 0, 0 if me.level == 2 else 2, 0, [], 0, (.1, .66), None
    def yaw(s): return YAW[s.me.dir] + s.me.p.spin
    def to(s, at, world=None, pitch=0, k=None, quick=.1):
        k, d = k or s.k; s.v = s.v * d + (V(*at) - s.at) * k; s.at = s.at + s.v
        if world is not None:
            g = ((world - s.yaw() + 180) % 360) - 180; g = g - 360 if g > 160 and (s.look or 0) < -20 else g + 360 if g < -160 and (s.look or 0) > 20 else g
            if s.look is None: s.look = g
            s.vl = s.vl * .6 + (g - s.look) * quick; s.look += s.vl
        s.pitch += (pitch - s.pitch) * .3
    def place(s, x, y, up):                          # a place on the stage -> his own axes, the trunk's turns left out
        a = math.radians(s.yaw()); dx, h = x - s.me.x, up - s.me.lift - (y - s.me.y) + 1; return V(dx * math.cos(a), dx * math.sin(a), h)
    def st(s):                                       # a number changes only when it is well past the half: no px that tremble
        new = [*s.at, s.look / 15, s.pitch / 10]; s.hold = [o if o is not None and abs(q - o) < .72 else round(q) for q, o in zip(new, s.hold or [None] * 5)]; return (*s.hold, s.jaw, s.lid, s.free, round(s.yaw() / 15) % 24)
def wisp(me, x, y, f):                               # a torn wisp of smoke, off the ground fast, then it hangs, tears and is gone
    A = ('yy', '.y/yy', '.yy/yy./.yy', 'yy../.yy./..yy/.yy.', '.yy./yy../..yy/...y', '.yy/yy.', 'yy'); t0 = me.c.t
    def d(sc, t):
        k = (t - t0) // 3
        if k >= len(A) or t < t0: return
        u = 1 - (1 - (t - t0) / 21) ** 2; q = A[k].split('/'); sc.put(Cell({(i * f, j - len(q)): c for j, r in enumerate(q) for i, c in enumerate(r) if c != '.'}, True), x + f * 2 * u, y, lift=1 + 9 * u, shadow=False, z=-6)
    me.c.each.append(d)
def drip(me, x, y, up):                              # spit: a thread draws out of the jaw, tears, falls and burns a black scar into the grass, that smokes once and closes
    t0 = me.c.t; fall = max(3, round(math.sqrt(up / .22)))
    def d(sc, t):
        k = t - t0 - 5; h = up - .22 * k * k
        if k < 0: sc.put(Cell({(0, j): 'o' if j == k + 5 else 's' for j in range(k + 6)}, True), x, y, lift=up, shadow=False, z=11)
        elif k < fall: sc.put(Cell(ink({(0, 0): 'o', (0, -1): 'o', (0, -2): 's', (1, 0): 's', (1, -1): 'o'}), True), x, y, lift=max(0, h), shadow=False, z=11)
        elif k < fall + 50:
            n = k - fall; R = 3.2 if n < 3 else 5.4 if n < 30 else 4 if n < 42 else 2.4; sc.flat(Cell({(a, b): 'o' if n < 9 and abs(a) + 2 * abs(b) < 3.4 - n * .25 else 'k' if abs(a) + abs(b) * 2.2 < R - 1.4 else 'w' for a in range(-6, 7) for b in range(-2, 3) if abs(a + (b > 0) - (b < 0)) + abs(b) * 1.8 < R}, True), x, y)
            if n < 5: sc.put(Cell(ink({(s * (2 + n), -round(4 * math.sin((n + 1) / 6 * math.pi)) - (s > 0)): 'o' for s in (-1, 1)}), True), x, y, shadow=False, z=1)
            if n == 6: wisp(me, x, y, 1 if x >= me.x else -1)
    me.c.each.append(d)
def cut(c, foe, f):                                  # its bite: one thin white cut, three frames
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > 2: return
        L = (6, 8, 4)[k]; sc.put(Cell(ink({(f * i, -round(i * 1.1 + 2.6 * (1 - (i / L) ** 2)) + b): 'W' for i in range(-L, L + 1) for b in range(1 + (abs(i) < L * .6 and k < 2))}), True), foe.x + f * 3, foe.y + 3, lift=foe.high + foe.lift, shadow=False, z=7)
    c.each.append(d)
def nap(me): return me.mind.get('nap') or me.mind.setdefault('nap', Nap(me))
BACK = dict(right=265, left=95, up=270, down=90)
def will3(me, n, t):                                 # awake: scans what he does not see; its head nods, the lid falls, it jerks up
    d = me.dir; back = BACK[d]; side = dict(right=100, left=260, up=92, down=268)[d]; f = [q for q in me.c.foes if not q.hidden]; run = math.hypot(me.vx, me.vy); high, low = spot(UP, me), spot(DOWN, me)
    if f or not me.calm:
        g = None
        if f: q = max(f, key=lambda q: ((q.x - me.x) * me.f < 0) * 90 - math.hypot(q.x - me.x, q.y - me.y)); g = 90 if q.x > me.x else 270; near = math.hypot(q.x - me.x, q.y - me.y) < 62
        n.lid = 2; n.jaw = 1 if f and near else 0; n.to(high + V(0, -min(5, run * 2), -min(8, run * 2.6)), back if g is None else g, -4 + run * 3); return
    if t < 40: n.lid = 2; n.jaw = 0; n.to(high + (0, 0, 1 if t % 40 > 20 else 0), back, 0)
    elif t < 70: n.jaw = 1 if 50 < t < 64 else 0; n.to(high + (2, 4, 1), side, 12 if t > 48 else 0, (.16, .62), .2)
    elif t < 118: u = smoothstep((t - 76) / 26); n.jaw = 0; n.lid = 2 if t < 82 else 1 if t < 90 or 95 < t < 99 else 0; n.to(high * (1 - u) + low * u, back, 42 * u, (.2, .5), .2)
    else: n.lid = 2; n.jaw = 1 if t < 126 else 0; n.to(high + (0, -2 if t < 124 else 0, 3 if t < 124 else 0), back, -14 if t < 127 else 0, (.26, .62))
def will2(me, n, t):                                 # asleep: heavy breath against his own, the jaw slides; steps make it swing
    run = math.hypot(me.vx, me.vy); b = math.sin(t / 72 * math.tau); n.lid = 0; n.jaw = 1 if 58 < t % 72 < 72 and t < 72 else 0; n.to(spot(DOWN, me) + (0, -min(3, run), .9 * b + .2), BACK[me.dir], 50)
def live(me):
    if 'near' not in me.__dict__: me.near = lambda foes, reach, dy=14, back=6: Drake.near(me, foes, reach + (13 if me.level == 2 else 8), dy, back)      # his k is smaller than today's level 3: the same reach in px
    n = nap(me); W = will3 if me.level == 3 else will2
    if n.look is None: [W(me, n, t % 144) for t in range(-60, 0)] if me.calm else W(me, n, 0)
    if n.play:
        m, how = n.play[0]; n.t += 1; how(n, n.t / m)
        if n.t >= m: n.play.pop(0); n.t = 0
    else: n.free = 0; W(me, n, me.c.t % 144)
    q = n.st(); away = me.dir == 'up' and me.level == 3 and not n.free; me.st = (q[0], q[1] + 6 * away, q[2] + 7 * away, *q[3:])      # from behind it stands higher: the neck is seen
    if me.calm and not n.play and me.F is not None and 'old' in me.F.at:
        if me.c.t % 144 in ((58, 130) if me.level == 2 else (22, 128)): x, y, u = me.world('oldmouth'); drip(me, x, y + 1, max(3, u - 2))
def paint(px, F, S, dep, lv, i, P, view):
    F.at['old'] = S(F.old)[:2]; F.at['oldmouth'] = S(F.oldmouth)[:2]; F.at['oldway'] = (F.at['oldmouth'][0] - F.at['old'][0], F.at['oldmouth'][1] - F.at['old'][1])
    if 120 < F.yaw < 240:                            # from behind a lone px of the red head's horn shows through the shoulder
        for (x, y), c in [*px.items()]:
            near = [px.get((x + a, y + b)) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if c in 'su' and 'r' in near and not {'s', 'u'} & {*near}: px[x, y] = 'r'
def step(me, i, run):
    n = nap(me); n.v = n.v + V(0, -.3, -.9 if i % 2 == 0 else .5) * (2 if run else 1)
    me.mind['s'] = me.mind.get('s', 0) + 1
    if me.level == 3 and me.mind['s'] % 8 == 2 and me.F is not None and 'oldmouth' in me.F.at: x, y, u = me.world('oldmouth'); drip(me, x, y + 2, max(4, u - 3))
def blow(me, foe, way, size):
    n = nap(me)
    if n.play or me.mind.get('again'): return
    c = me.c; w = 90 if foe.x > me.x else 270
    if me.level == 2:                                # torn out of its sleep: it whips up, glares, hisses, and falls back like a dead weight
        up = spot(UP, me); down = spot(DOWN, me)
        def wake(n, u): n.lid = 1 if u < .3 else 2; n.jaw = 0; n.to(up + (0, 0, 3), w, -16, (.42, .44), .24)
        def glare(n, u): n.lid = 2; n.jaw = 2 if .1 < u < .8 else 1; n.to(up + (0, 2, 1 if n.t % 4 < 2 else 0), w, 4, (.3, .5), .24)
        def sink(n, u): n.lid = 2 if u < .15 else 1 if u < .4 else 0; n.jaw = 0; n.to(down, None if u < .2 else BACK[me.dir], 50 * min(1, u * 1.6), (.09 + .1 * u, .72))
        n.play = [(7, wake), (13, glare), (17, sink)]; n.t = 0; return
    s = 1 if w == 90 else -1
    def goal(): return n.place(foe.x - s * (foe.w * .5 + 9), foe.y, foe.high + foe.lift + 7)
    def aim(n): n.look = n.look + ((((w - n.yaw() + 180) % 360) - 180) - n.look) * .6
    def cock(n, u): n.lid = 2; n.jaw = 2; aim(n); n.to(spot(UP, me) + (0, 0, 6), None, -20, (.5, .3))
    def dart(n, u): n.free = 1; n.jaw = 2; aim(n); n.at = n.at + (goal() - n.at) * (.55 if u < .6 else 1); n.pitch = 20; n.v = V(0, 0, 0)
    def shut(n, u):
        n.jaw = 0; me.z = 12
        if n.t == 1 and not foe.hidden: me.mind['again'] = 1; foe.hit(.5 * s, 0, .4, stun=16, size=.7, scrap=False); me.mind['again'] = 0; cut(c, foe, s); c.burst('spark', foe.x + s * 4, foe.y + 1, foe.high, 4, 2.4, 0 if s > 0 else 180, 90, lift=1.6, life=12); c.stop = max(c.stop, 1)
        n.at = goal(); n.pitch = 20
    def tug(n, u): n.jaw = 0; n.at = goal() + V(0, -2 * s * (1 if me.f * s > 0 else -1) * u, 3 * u); n.pitch = 20 - 34 * u
    def back(n, u): me.z = 0; n.free = 0; n.jaw = 0; n.to(spot(UP, me), None, -6, (.16, .62))
    n.play = [(4, cock), (3, dart), (4, shut), (3, tug), (10, back)]; n.t = 0
BIG = P(tilt=-20, squat=2, chest=(0, 1, 1), rh=(10, -12, 24), lh=(10, -2, 30), ro=1, lo=1, head=(0, 3, 3), pitch=-20, jaw=1, tail=(0, 8, 0), rf=(1, 3, 0), lf=(1, -1, 0))
def PEAK(level):                                    # it sleeps. something comes from behind, where he does not look
    c = Stage(); me = Drake(c, 104, 88, level); f = Foe(c, 6, 88, dir='right'); f.speed = 1.15; n = nap(me); held = [0]; hit = {}
    def carry(sc, t):                                # what it has in its jaws goes where they go
        if held[0] == 1 and me.F is not None: x, y, u = me.world('oldmouth'); a, b = me.at('oldway'); f.x, f.y, f.lift = x + a * .75, me.y - .4, max(0, u - b * .6 - f.high - 1); f.turn = math.sin(t * 1.1) * 12; f.stunned = 9
        if held[0] == 2: hit['u'] += 1; u = hit['u'] / 11; f.turn += 26; f.x = lerp(hit['x'], me.x + 31, u); f.lift = lerp(hit['up'], 9, u) + 34 * u * (1 - u)
    c.each.append(carry)
    L, H = spot(DOWN, me), spot(UP, me)
    def rest_(n, u): n.lid = 2; n.to(H, 270, 0)
    def doze(n, u): e = smoothstep(u * 1.3); n.lid = 2 if u < .25 else 1 if u < .5 else 0; n.jaw = 0; n.to(H * (1 - e) + L * e, 270, 44 * e, (.2, .5))
    def eye(n, u): n.lid = 1 if u < .3 else 2; n.to(L, 270, 40)
    def coil(n, u): n.lid = 2; n.jaw = 1; n.to(L + (0, 6, -5), 270, 10, (.4, .4))
    def rear(n, u): n.lid = 2; n.free = 1; n.jaw = 2; n.to((-2, -9, 49), 270, -30, (.34, .46))
    def dart(n, u): n.pitch = 40; n.at = n.at + (n.place(f.x + 13, f.y, 13) - n.at) * (.55 if u < .6 else 1); n.v = V(0, 0, 0)
    def shut(n, u):
        n.jaw = 1; n.pitch = 30
        if n.t == 1: held[0] = 1; f.grip = True; f.flash = 2; f.way = None; f.held_ = True; cut(c, f, -1); c.thud(f.x, f.y, 1); c.burst('spark', f.x, f.y + 1, 9, 9, 2.8, 200, 200, lift=1.8, life=16); c.stop = 2
    def lift(n, u): n.jaw = 1; n.to((-2, -15, 50), 270, -22, (.2, .62))
    def shake(n, u):
        w = math.sin(n.t * 1.1); n.jaw = 1; n.to((-2, -14 + w * 5, 52 - abs(w) * 3), 270, -18 + w * 16, (.5, .4))
        if n.t % 6 == 1: x, y, up = me.world('oldmouth'); c.burst('spark', x, y, up, 3, 2.2, 90, 300, lift=1, life=16); c.burst('steel', x, y, up, 1, 1.4, 180, 200, lift=1.6, shape='shard', rest=40, streak=0, life=26)
    def toss(n, u):                                  # round in one arc, the prey in the jaws all the way, then the jaws open
        e = smoothstep(n.t / 8); n.jaw = 1 if n.t < 8 else 2; n.look = lerp(-172, -12, e); n.pitch = -14 - 60 * math.sin(math.pi * e) ** .7 + 12 * (n.t > 8); n.at = lerp(V(-2, -15, 50), V(-2, 0, 50), e); n.v = V(0, 1, -1)
        if n.t == 8: held[0] = 2; hit.update(u=0, x=f.x, up=f.lift); f.z = 0
    def watch(n, u): n.jaw = 2 if u < .5 else 0; n.to((-2, -11, 45), 90, 16, (.2, .6))
    def home(n, u): n.free = 0; n.jaw = 0; n.to(H, 270, 0, (.1, .66))
    n.play = [(4, rest_), (32, doze), (9, eye), (4, coil), (8, rear), (3, dart), (5, shut), (9, lift), (18, shake), (12, toss), (11, watch), (20, home)]
    def walk(): yield from wait(8); f.way = (56, 88); yield
    def s():
        yield from me.stand(62); yield from me.play(Key(P(squat=3, look=-20, head=(0, -2, 2)), 4), Key(P(BIG, ro=.2, lo=.2, jaw=0), 5, 0, 'both'), Key(P(BIG, jaw=.3), 7)); me.tremble = 1; c.jolt = max(c.jolt, 3)
        for i in range(23): w = math.sin(i * .9); me.p = P(BIG, pitch=-22 + w * 4, head=(w, 3, 4), jaw=1, ro=1 - .06 * w); yield
        me.tremble = 0; yield from me.play(Key(P(COCK, rh=(10, -12, 22), lh=(10, -2, 28), ro=1, lo=1), 8, 0, 'both'), Key(P(SNAP, head=(0, 9, 1), pitch=-6), 3, 0, 'line')); held[0] = 0; f.grip = None; me.mind['again'] = 1; shatter(c, f, 18, 2.4, None, 1.9, 16, 3, 1); c.burst('spark', f.x, f.y, 14, 14, 3.2, 0, 150, lift=1.6, life=16); c.puff(f.x, f.y, 12, 7, 'suwk', 16); c.stop = 2; c.thud(*me.ahead(26), 1.3)
        yield from me.play(Key(P(SHUT, squat=6), 2), Key(P(SHUT, look=8), 5, 0, 'both')); yield from me.settle(9); yield from me.stand(10)
    return c.film(s(), walk(), n=170)
