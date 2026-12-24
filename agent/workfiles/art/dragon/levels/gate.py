# gate.py: The Shut Gate. his wings turn forward and shut before him, finger into finger; a blow throws them open and the fire behind is bare
# st = (right gate, left gate 0 open .. 6 shut, fire phase 0 .. 11, heat 0 .. 3, finger that works 0 none or 1 + 4 * (left) + finger, how far 0 .. 3, how he parts it at rest: a row of PART)
from scene import *
import skulls
from drake import unit, smoothstep, bend
FORM = {2: Form(2), 3: Form(3, .9)}
mat('hook', 'kuss', .72, True); mat('farhook', 'kuu', .8, True); mat('gateskin', 'kkww', .75); mat('farskin', 'kkw', .8); mat('rib', 'kwrr', .75, True); mat('farrib2', 'kww', .9, True); mat('leaf', 'kw', 1.4); mat('dark', 'kk', 1.4); mat('bar', 'kwrr', .95, True)
REST = (6, 6, 0, 1, 0, 0, 0); NOW = [0, Pose()]
def state(st): return st if len(st) == 7 else REST
# how the shut wing stands, level 3's px, (out, fwd, up): front, then side. fingers low to high; the way each hook bends
SHUT = {
    3: dict(el=((15, 0, 31), (3, -6, 31)), wr=((16.5, 7, 24), (6, 2, 24)), kn=((13, 10), (9, 3)), hub=((15.5, 8, 24), (7, 4, 23)),
            tips=(((7, 12, 2.6), (8, 17, 2.6)), ((6.6, 12, 10), (8, 22, 8.6)), ((5.5, 9, 18), (8, 22.5, 16)), ((18.5, 5, 36), (9, -5, 36))),
            hook=(((-1, 0, -.7), (0, 1, .1)), ((-1, 0, -.5), (0, 1, .1)), ((-1, 0, -.3), (0, 1, .1)), ((-1, .3, .3), (0, 1, .3))), long=((3.6, 4.5), (4, 5.5), (4, 5.5), (7.5, 9.5)), root=.3),
    2: dict(el=((12, -2, 27), (9, -5, 27)), wr=((13.5, 5, 13), (10, 3, 14)), kn=((12, 8), (9, 6)), hub=((13, 6, 13), (10, 4, 13)),
            tips=(((18, 12, 5), (9, 16, 4)), ((20, 10, 13), (9, 21, 9)), ((19.5, 7, 22), (9, 21, 15)), ((16.5, 3, 31), (9, -12, 28))),
            hook=(((-.6, .6, .4), (0, 1, .5)), ((-.7, .5, .5), (0, 1, .5)), ((-.7, .4, .7), (0, 1, .7)), ((-1, .3, .5), (0, .5, 1))), long=((3, 3), (4, 4.5), (4, 5), (6, 7)), root=0)}
HEAD = {3: ((0, -3, 5.5), (0, 3, 5)), 2: ((0, -1, 2), (0, 0, 0))}
PART = ((0, 0, 0, 0), (.15, .2, .3, 0), (.35, .5, .6, .1), (.7, .85, .95, .25), (1, 1, 1, .4), (.1, 1, 1, .4), (0, .15, 1, .3), (0, 0, .2, .1))     # rest, finger by finger low to high: ajar, open, shut again from below
_skeleton = drake.skeleton
def skeleton(level, i, P, yaw):                      # the kit gives the hooks neither yaw nor pose, and he carries his head high behind the gate
    if level < 2: return _skeleton(level, i, P, yaw)
    g = sum(state(P.st)[:2]) / 12; NOW[:] = yaw, P; q = abs(math.sin(math.radians(yaw))); return _skeleton(level, i, Pose(P, head=tuple(a + (b + (c - b) * q) * g for a, b, c in zip(P.head, *HEAD[level]))), yaw)
drake.skeleton = skeleton
def wing(w, F, lv, st, i):
    st = state(st); g = st[1 if w.side > 0 else 0]; G = SHUT[lv]; k = F.k / (.84 if lv == 2 else 1); q = F.q; c, sn = math.cos(math.radians(NOW[0])), math.sin(math.radians(NOW[0]))
    pl = lambda ab: V(*(a + (b - a) * q for a, b in zip(*ab))) * k * V(w.side, 1, 1) + (V(0, 3.4, 1.5) * q if w.far else 0); arm = smoothstep(g / 4); own = V(*(NOW[1].lh if w.side > 0 else NOW[1].rh)) * F.k * V(w.side, 1, 1)
    trunk = F.T((0, 0, 20)) - V(0, 0, 20); kn = pl(tuple((*a, 0) for a in G['kn'])); flat = V(w.kn[0], w.kn[1], 0); d = (kn + own - flat) * V(1, 1, 0); d[2] = -.75 * (d[1] * c - d[0] * sn); br = (0, 0, (0, 1, 1, 1, 0, 0, 0, 0)[i % 8])
    w.kn = w.kn + d * arm; mv = lambda a, b, s=1.: a + (pl(b) + trunk * s + own * (1 - s) + br - a) * arm; w.el = mv(w.el, G['el']); w.wr = mv(w.wr, G['wr'], .5); w.hub = mv(w.hub, G['hub'], .5)
    t = list(w.tips); t = [t[0]] * (4 - len(t)) + t; t = t if len(t) == 4 else [t[0], t[1], t[2], t[-1]]; w.fingers = []; soft = [smoothstep((g - j) / 3) for j in range(4)]
    for j in range(4):
        e = pl(G['tips'][j]) + trunk * .5 + own * .5 + br; work = st[5] if st[4] == 1 + j + 4 * (w.side > 0) else 0; r = e - w.hub
        if work: e = e + (V(w.side * 1.3, .6, .5) * (1 - q) + V(0, 1.2, .8) * q) * work
        if lv == 3 and st[6]: e = e + (V(w.side * 5.5, -1, .8 * j) * (1 - q) + V(0, -5, 1.5) * q) * PART[st[6]][j]
        e = V(e[0], e[1], max(e[2], 1)); p = t[j] + (e - t[j]) * soft[j]; away = unit(p - w.hub); way = unit(pl(G['hook'][j]) - (V(0, 3.4, 1.5) * q if w.far else 0)); open_ = unit(away + V(0, 0, .5)); w.fingers.append((p, unit(open_ * (1 - (u := max(soft[j], .55 if j == 3 else 0))) + way * u + V(0, 0, .01)), soft[j], away))
    w.tips = [f[0] for f in w.fingers]; w.skin = w.spar = None; w.g = g
def mass(B, F, lv, i, P):
    G = SHUT[lv]; k = F.k; st = state(P.st)
    for side, w in F.arms.items():
        far = w.far; m, h, s = ('farrib2', 'farhook', 'farskin') if far else ('rib', 'hook', 'gateskin'); fan = f'fan{side}'; T = w.tips; low = w.kn + (w.hub - w.kn) * .25
        if lv == 3: s = 'leaf'; m = m if far else 'bar'
        if lv == 3 and far and w.g > 2 and F.q > .8 and w.kn[2] < 16 * k: continue
        R = [w.hub + (low - w.hub) * G['root'] * (1 - j / 2) * w.fingers[j][2] for j in range(3)] + [w.hub]
        for j in range(3):                           # shut, each finger springs from its own place on the arm: bars, not a fan
            if j == 2 and w.g > 3: continue
            B.skin(f'gate{side}{j}', (R[j] + R[j + 1]) / 2, [R[j], (R[j] + T[j]) / 2, *bend(T[j], T[j + 1], (R[j] + R[j + 1]) / 2, .12 if lv == 2 else .12 + .16 * F.q * min(1, w.g / 4), 6), (R[j + 1] + T[j + 1]) / 2, R[j + 1]], s, fan, .3, -.7, j)
        if lv == 3 and w.g > 3: B.skin(f'gate{side}4', (w.wr + low) / 2, [w.wr, R[0], T[0], low], s, fan, .2, -.7, 4)
        B.skin(f'web{side}', w.hub, bend(T[3], w.el, w.hub, .2, 5), s, fan, .5, -.7, 5)
        for j, (p, way, sh, away) in enumerate(w.fingers):
            l = G['long'][j][0] + (G['long'][j][1] - G['long'][j][0]) * F.q; r = (1.25 if j == 3 or lv == 2 else 1.15) * k ** .5; mid = (R[j] + p) * .5 + V(w.side * 1.6 * (1 if j == 3 else .2), 0, 1.4 if j < 3 else 0) * sh
            B.tube(f'rib{side}{j}', [(*R[j], r), (*mid, r), (*p, r * .9)], m, f'rib{side}{j}', 4); q1 = p + unit(away + way * .8) * l * .5; q2 = q1 + unit(way) * l * .6
            B.tube(f'hook{side}{j}', [(*p, r), (*q1, r * .8), (*q2, .35)], h, f'rib{side}{j}', 3)
    if lv < 3: return
    L, R = F.arms['L'], F.arms['R']
    if min(L.g, R.g) > 3: a = F.T((0, -4, 24)); B.skin('dark', a, [L.el - (0, 3, 1), L.wr - (2, 6, 0), L.kn + V(-3, -6, 8), a - (0, 0, 18), R.kn + V(3, -6, 8), R.wr + V(2, -6, 0), R.el - (0, 3, 1), a + (0, 0, 9)], 'dark', 'dark', 0)      # behind his face it is dark
TONGUES = ((0, .92, .9), (-.82, 1, .42), (.9, .84, .42))       # where it stands across, how high, how wide
def paint(px, F, S, dep, lv, i, P, view):            # the fire in the slit between the leaves: one drawn body, tongues that climb, behind every finger and hook
    st = state(P.st)
    if lv < 3 or st[2] < 0: return
    q = F.q; u = math.tau * st[2] / 12; part = PART[st[6]][1]; wide = (4.6 + 4.2 * part) * (1 - .12 * q); t = F.T((0, 0, 20)) - V(0, 0, 20)
    w = F.arms['L' if math.sin(math.radians(F.yaw)) < 0 else 'R']; shut = smoothstep(w.g / 5); hand = min(max(sum(e[1] for e in w.tips[:3]) / 3 / F.k - 2.6 + 5.5 * PART[st[6]][1] * q, 4), 22); a = V(0, 7 + (hand - 7) * q, 2) + t * .4; b = F.T((0, 5 + 3 * q, 12))
    x0, y0, near = S((b + (a - b) * shut) * F.k); high = (14 + 1.4 * st[3] + 1.6 * math.sin(u) + 5 * part) * F.k * (.62 + .38 * shut) * (1 - .3 * q); fire = {}; lean = (-6 * part if P.calm() else 5) * q * (1 if F.yaw > 180 else -1)
    for n, (ox, h, w) in enumerate(TONGUES):
        h *= high * (1 + .14 * math.sin(u * (1 + n % 2) + n * 2.1)); w *= wide
        for y in range(round(h) + 1):
            v = y / h; half = w * (.6 + 1.6 * v if v < .25 else 1) * (1 - v ** 1.2); mid = x0 + lean * v * v + ox * wide * (.6 + .5 * v) + (1 + 1.2 * part) * math.sin(v * 5 - u + n * 1.7) * v
            for x in range(math.ceil(mid - half), math.floor(mid + half) + 1):
                d = abs(x - mid) / (half + .5); hot = n == 0 and 1 < y < 4 + st[3] + 2 * part and abs(x - mid + .7 * math.sin(y * 1.3 - u)) < (1.7 + part) * (1 - y / (6 + st[3] + 3 * part)); c = 'W' if hot and q < .5 else 'r' if v > .8 or part > .5 and d > .75 and v > .2 else 'o'
                Q = x, round(y0) - y; fire[Q] = min(fire.get(Q, c), c, key='Wor'.index)
    front = lambda Q: dep[Q] > near + 1.5; edge = lambda Q: px.get(Q) == 'k' and any(front(e) and px.get(e, 'k') != 'k' for e in ((Q[0] + 1, Q[1]), (Q[0] - 1, Q[1]), (Q[0], Q[1] + 1), (Q[0], Q[1] - 1)))
    lay = {Q: c for Q, c in ink(fire).items() if Q[1] <= round(y0) and not front(Q) and not edge(Q)}; px.update(lay)
def colour(c, part, m, v, p, lv, st, i, x, y):
    if lv < 3: return None
    st = state(st)
    if m == 'leaf' and part[-1] in '01' and st[0] + st[1] > 8:      # the skin at the slit glows from behind, a hand's breadth more as the fire climbs
        e = p[1] - .74 + .08 * st[3] + .06 * math.sin(math.tau * st[2] / 12 + part.endswith('1') * 2); return 'o' if e > .09 else 'r' if e > 0 else None
    if c == 'r' and part.startswith('arm') and st[0] + st[1] > 6 and abs(p[0]) < 10.5 and p[2] > 24: return 'w'        # behind his face it is dark
def head(face, view, jaw, lv, st, size):             # level 3: the horns lie back and shut over the gate as its top bar
    back, front = skulls.horns(view, size)
    if lv == 3:
        def low(c):
            (x0, y0, _), out = c[0], []
            for x, y, r in c:
                dx, dy = (x - x0) * (.72 if view in ('side', 'away') else 1), (y - y0) * (.72 if view in ('side', 'away') else 1)
                if view in ('side', 'away'): a = math.radians(-30); dx, dy = dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a)
                else: dx *= .7; dy *= .7
                out.append((x0 + dx, y0 + dy, r))
            return out
        back, front = [low(c) for c in back], [low(c) for c in front]
    for c in back: skulls.horn(face, c, under=True)
    for c in front: skulls.horn(face, c)
    return face
WORK = (3, 5, 1, 8, 4, 7); LIFT = (0, 1, 2, 3, 3, 3, 2, 3, 3, 1, 0, 0)     # which finger, how far: it feels, then shuts fast
def parted(b): return next((n for end, n in ((38, 0), (44, 1), (49, 2), (52, 3), (76, 4), (83, 5), (90, 6), (94, 7)) if b < end), 0)
def live(me):
    m, p, t, c = me.mind, me.p, me.c.t, me.c; a = m.setdefault('g', [6., 6.]); fast = math.hypot(me.vx, me.vy)
    bare = 0 if me.calm else 1.6 * max(p.ro, p.lo, 0) + max(0, abs(p.twist) - 13) / 12 + max(0, -p.tilt - 9) / 9 + (p.jaw > .55) + (abs(p.tail[0]) > 45 and (me.level < 3 or p.squat > 4))
    if abs((p.spin + 180) % 360 - 180) > 12 and (abs(p.tail[0]) <= 45 or me.level > 2 and p.squat < 3): bare = 0      # he turns: the gate stays shut
    want = 6 * (1 - min(1, max(0, bare - .12))); want = min(want, 5 if fast > 2 else 6); beat = t % 144
    m['bare'] = 1 if bare > .8 else m.get('bare', 0) * .93
    for j in (0, 1): a[j] += max(-2.2, min(.36 if j == t // 144 % 2 else .29, want - a[j]))
    ph = t // 4 % 12; hot = 3 if m['bare'] > .35 or (me.calm and 'held' not in m and 42 <= beat < 78) else round(1 + math.sin(t / 48 * math.tau)); f = WORK[beat // 24]; k = beat % 24; lift = LIFT[k // 2] if me.calm else 0
    me.st = (round(a[0]), round(a[1]), ph if me.level == 3 else 0, max(0, hot) if me.level == 3 else 0, f if lift else 0, lift, parted(beat) if me.calm and me.level == 3 and 'held' not in m else 0)
def out(me): return dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))[me.dir]
def blast(c, x, y, up, tongues, hold, back=0, squash=.7, rise=0, z=-3, floor=0):
    """the fire let out: one drawn sheet over the ground from one root, tongues (angle on the screen, long, half as wide in degrees). it stands hold frames, then goes back into him in back frames, or tears loose from its root. floor: a round body of that radius under the tongues, rise: how far its ends curl up"""
    t0 = c.t; seed = random.randrange(99); n = hold + (back or 8); far = max(q[1] for q in tongues) * 1.3
    def d(sc, t):
        k = t - t0
        if k >= n: return
        off = max(0, (k - hold + 1) / (n - hold)); size = (.9, .97, 1.03)[min(k, 2)] * (1 - off ** 1.4 if back else 1 + .2 * off); px = {}; R = [(a + 5 * math.sin(k * .5 + j * 2), L * size * (1 + .09 * math.sin(k * .9 + j * 2.3)), w) for j, (a, L, w) in enumerate(tongues)]
        for u in range(-round(far), round(far) + 1):
            for v in range(-round(far * squash), round(far * squash) + 1):
                r = math.hypot(u, (v + rise * (u / far) ** 2) / squash); a = math.degrees(math.atan2((v + rise * (u / far) ** 2) / squash, u)); m = r / (floor * size * (.8 + .2 * abs(math.cos(math.radians(a)))) + .01) if floor and a > -12 or floor and a < -168 else 9
                for b, L, w in R:
                    e = abs((a - b + 180) % 360 - 180) / w
                    if e < 1: m = min(m, r / (L * (1 - e) ** .65 + .01))
                m += (soft(round(a * r * .02) + seed, round(r * .8 - k * 3), 5) - .5) * .22 * min(1, r / 12)
                if m > 1 or not back and off and r / far + (soft(u + seed, v, 7) - .5) * .5 < off * 1.05: continue
                m += off * (.3 if back else .12); px[u, v] = 'W' if m < .2 else 's' if m < (.42 if back else .56) else 'o' if m < (.84 if back else .92) else 'r'
        sc.put(Cell(ink(px), True), x, y, lift=up, shadow=False, z=z)
    c.each.append(d)
def fling(me, foe=None):
    c = me.c; u, v = out(me); base = math.degrees(math.atan2(v, u))
    for s in (-1, 1): c.burst('turf', me.x + u * 12 + s * v * 14, me.y + v * 4 + s * u * 5, 2, 7, 2.8, base + s * 45, 50, lift=1.6, shape='leaf', rest=20, glow=False)
    if me.level == 3 and foe: x, y = me.x + u * 22 * me.k, me.y + v * 8; L = max(24, math.dist((x, y), (foe.x, foe.y)) + 14); h = u or 1; blast(c, x, y + 1, 9 * me.k, [(base + 3 * h, L, 21), (base + 36 * h, L * .86, 19), (base - 27 * h, L * .8, 18), (base - 62 * h, L * .5, 18)], 4)
def blow(me, foe, way, size):
    c = me.c; w = 0 if way > 0 else 180
    if c.t - me.mind.get('flung', -99) > 12: me.mind['flung'] = c.t; fling(me, foe)
    if me.level == 3: c.burst('ember', foe.x, foe.y, foe.high, round(4 * size), 3, w, 80, lift=1.3, life=16); c.puff(foe.x + way * 4, foe.y, foe.high, 5, 'sorw', 11, vx=way * 1.2, vu=.3)
    else: c.burst('stone', foe.x, foe.y, foe.high, 4, 2.2, w, 80, shape='chip', life=14, glow=False)
def under(me, sc):                                   # the gate parts: its light falls out on the grass, one bright wedge
    if me.level < 3 or not me.st or not me.st[6]: return False
    u, v = out(me); g = PART[me.st[6]][0]
    if v < 0 or g < .1: return False
    px = {}; a, b = (15 * g, 7 * g) if v else (15 * g, 4.5 * g)
    for x in range(-18, 19):
        for y in range(-7, 9):
            d = math.hypot(x / a, (y - (0 if v else 1)) / b) + (soft(x + 40, y * 2 + me.st[2] // 3 * 5, 3) - .5) * .3
            if d < 1 and (v or x > -8): px[x + (0 if v else 21), y + (2 if v else 0)] = 's' if d < .72 else 'o'
    me.shadow_(sc); sc.flat(Cell({(x * (u or 1), y): q for (x, y), q in px.items()}, True), me.x, me.y); return True
def PEAK(level):
    c = Stage(); me = Drake(c, 108, 78, level, 'down'); me.mind['held'] = True; foes = [Foe(c, 30, 74, dir='right'), Foe(c, 186, 74), Foe(c, 60, 106, dir='right'), Foe(c, 160, 106)]
    for f, (x, y) in zip(foes, ((76, 80), (140, 80), (92, 100), (124, 100))): f.way = (x, y)
    def s():
        yield from me.stand(56); yield from me.play(Key(P(squat=7, head=(0, -5, -5), pitch=10, chest=(0, -2, -2), tilt=4), 12, 0, 'both')); me.tremble = 1; yield from me.play(Key(P(squat=8, head=(0, -6, -6), pitch=12, chest=(0, -2, -3), tilt=4), 8)); me.tremble = 0
        wide = P(SAIL, tilt=-20, rh=(20, 2, 30), lh=(20, 2, 30), rv=(.5, 0, .4), lv=(.5, 0, .4), pitch=0, head=(0, 5, 0)); yield from me.play(Key(wide, 3, 0, 'into')); c.jolt = 6; c.stop = 2; blaze(me);
        for f in foes: f.way = None; w = 1 if f.x > me.x else -1; f.hit(4.2 * w, .5, 3.6, stun=40, spin=16 * w, size=1.5)
        yield from me.play(Key(P(wide, head=(0, 6, 1), rh=(21, 2, 32), lh=(21, 2, 32)), 16)); [f.wreck(2, 12, 1 if f.x > me.x else -1) for f in foes]; yield from me.play(Key(P(ro=.8, lo=.8, rh=(14, 4, 20), lh=(14, 4, 20), rv=(1.5, -.4, 1.6), lv=(1.5, -.4, 1.6), head=(0, 2, 0)), 5, 0, 'both')); yield from me.settle(9); yield from me.stand(30)
    return c.film(s(), n=144)
def blaze(me):                                       # the fire that was shut in comes out of his breast: wide and low, his left side ahead, and at the end he draws it back in
    me.mind['flung'] = me.c.t + 99; blast(me.c, me.x, me.y, 11, [(-9, 80, 24), (16, 60, 20), (40, 60, 16), (66, 57, 18), (97, 50, 15), (118, 60, 18), (146, 58, 18), (170, 58, 20), (192, 68, 22)], 15, 9, rise=30, floor=47)
