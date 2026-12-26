# hanged.py: the rule for all that hangs on the gallows (gallowsmix.py): the dead one and its rope, the nooses and who is in them, what it holds when it runs. real physics, two ticks a frame, in px of the ground: x,
# y toward us, z up; on the screen x, y * D - z. all of it is the pen's: 1500 px at most. the parts are the picked ones and are to be ported as they stand:
#   gallows.py Hung (tick, px: him, her, it), gallowsroom.py Line (tick, draw: a noose) and knocks, gallowsround.py Wake (what a swing leaves in the air), gallowshungry.py Maw (step, hair, rakes, the rope round
#   those it holds), Trail, scuttle, leap, on, nails, gallowsmix.py reeled, stilled, butt, onto
# new here: Gibbet, the post by the numbers of gallows_moves.py and the pictures of post_moves.py; and each move's part that hangs, for any way he looks: ready, noose, haul (light); swings (light held); let_go
# (heavy); loose, out, drag_home, done, home_ (held). ahead(me): where he looks, on the ground; side(me): 1 or -1, on which side of a foe it sits: always seen from the side
# python3 hanged.py: scratch/zombie/tight/hanged.txt, runs to port against: the level, the frame, hook, each joint of the dead one, a noose with a foe in it; pictures of it every 24th frame
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import gallows as G, gallowsround as R, gallowsroom as O, gallowshungry as H, gallowsmix as M
from gallows import D, LV
from scene import Cell, EASE, lerp, wait
import post_moves as PM
def ahead(me): return dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))[me.dir]
def side(me): return 1 if me.dir in ('right', 'down') else -1
class Gibbet(G.Gallows):
    """the post from his frame's numbers. me: x, y, dir, level (the gallows'), lift, f (side(me)), c, maw, lines, swinging; exact: drawn by its true angles, as the pick, not by the pictures"""
    exact = False
    def __init__(s, me, num):
        s.me, s.c, s.L = me, me.c, me.level; s.stood = None; s.shows = True; s.z = -.4; s.flat = None; s.guests = []; s.free = False; s.bent = 0.0; me.ga = s; s.count = 0; s.paid = 0; s.rate = 0; s.reel_ = 1.0; me.lines = []; me.swinging = False; s.read(num)
        s.who = G.Hung(s.c, s.L, s.hook(), LV[s.L]['rope']); H.Maw(me); [s.tick() for _ in range(50)]
    def read(s, num):                                # num: the line of his frame for this level; left is mirrored
        a, y, h, px, py, pz, reel, sag, way = map(float, num.split()[2:]); hung = sum(1 for l in s.me.lines if l.f and not l.f.big); s.bent += (hung - s.bent) * .2; s.ang = a - 3 * s.bent * sag; s.yaw = (180 - y) % 360 if s.me.dir == 'left' else y; s.hold = h; s.pivot = (-px if s.me.dir == 'left' else px), py, pz; s.way = int(way); s.reel_ = reel
    def base(s): x, y, z = s.pivot; m = s.me; a, b = math.radians(s.ang), math.radians(s.yaw); r = math.cos(a) * s.hold; return [m.x + x - math.cos(b) * r, m.y / D + y - math.sin(b) * r, z + m.lift - math.sin(a) * s.hold]
    def tick(s):                                     # free: the rope runs out and in by itself (out, home_), else as his frame says
        if not s.free: s.who.reel = s.reel_
        s.who.tick(s.hook())
    def picture(s):
        """name, number in it, the px its foot lies on, the row it is cut off below"""
        i, k = PM.steps(s.L, s.yaw, s.ang); lo, hi = PM.used(s.L).get(i, (k, k)); k = max(lo, min(hi, k)); a, b = math.radians(LV[s.L]['ang'] + k * PM.STEP[1]), math.radians(i * PM.STEP[0]); x, y, z = s.pivot; r = math.cos(a) * s.hold
        return f'p{i}', k - lo, round(x - math.cos(b) * r), round((y - math.sin(b) * r) * D - z - s.me.lift + math.sin(a) * s.hold), 3
    def draw(s, sc, t):
        m, W = s.me, s.who; X0, Y0 = round(m.x), round(m.y)
        if s.exact: s.z = -.4 if m.dir in ('right', 'left', 'up') else .9; keep = s.hang; s.hang = lambda *a: None; tick, s.tick = s.tick, lambda: None; st, s.stood = s.stood, s.base(); super().draw(sc, t); s.stood = st; s.hang, s.tick = keep, tick; s.hang(sc, W); return
        n, k, x, y, cut = s.picture(); i = int(n[1:]); lo = PM.used(s.L).get(i, (0, 0))[0]; g = {(a + x, b + y): c for (a, b), c in PM.picture(s.L, i, k + lo).items() if b + y <= cut}; P_, A = LV[s.L]['post'], LV[s.L]['arm']
        foot, top = s.at(2), s.at(P_ - 3, A); sh = {}; G.line(sh, (foot[0] - X0, foot[1] * D - Y0 + 1), (top[0] - X0, top[1] * D - Y0 + 1), 2.2, 'gg'); sc.flat(Cell({q: v for q, v in sh.items() if G.noise2(*q, 3) > .15}), X0, Y0); g.update(s.stumps(t))
        lay = (s.at(P_ * .6)[1] * D - m.y) * .9; sc.put(Cell(g, True), X0, Y0, shadow=False, z=(.9 if s.way > 0 else -.4) if s.way or abs(lay) < 2 else lay); s.hang(sc, W)
    def stumps(s, t):                                # beam 3: the ropes of those before, cut off
        out = {}; W = s.who; m = s.me
        for i, (v, l) in enumerate(((7, 8), (LV[3]['arm'] - 4, 11)) if s.L == 3 else ()): p = s.at(LV[3]['post'] - 5, v); x, y = p[0] - round(m.x), p[1] * D - p[2] - round(m.y); w = (W.N[f'r{W.n}'][0] - W.N['r0'][0]) * .1; n = {}; G.cord(n, [(x, y), (x + w * .4 + math.sin(t * .05 + i) * .5, y + l * .5), (x + w + math.sin(t * .05 + i) * 1.2, y + l)], 'uuw'); G.ringed_(out, n)
        return out
def step(me): [l.tick() for l in me.lines]; O.knocks(me)      # a frame of the nooses, after Gibbet.tick
def ground(me, a, b=0): u, v = ahead(me); return me.x + u * a - v * b, me.y / D + v * a + u * b      # so far ahead of him, so far aside
# light: ready on its first frame, noose on 'noose', haul on 'haul'
def ready(me): v, long = O.PLACE[me.level][len(O.full(me)) % me.level]; l = O.Line(me, v, long, .5); me.lines.append(l); me.ga.who.push(1.2 * side(me), 0, 0); return l
def noose(me, l, f, n=6, high=9):                    # it flies to him who is ahead, or falls in the grass; f None: a miss
    c = me.c; h = me.ga.hook(l.v); tx, ty = (f.x, f.y / D) if f else ground(me, 84); tz = f.high * 1.4 if f else 5; far = math.dist((tx, ty), h[:2]) + (14 if n == 5 else 0); far = far if n == 5 else min(46 + 8 * me.level, far + 14) + 14; l.back = l.long; l.long = max(l.long, far); l.reel = 1; h = l.end()[:]
    for i in range(n): q = (i + 1) / n; x, y = (f.x, f.y / D if n == 5 else ty) if f else (tx, ty); l.aim = [lerp(h[0], x, q), lerp(h[1], y, q), lerp(h[2], (f.high * 1.4 if f else tz), q) + high * math.sin(q * math.pi)]; l.open = min(1, .4 + q); yield
    if f and not f.hidden: l.take(f); f.flash = 2; c.stop = 2 if n == 6 else 1; c.jolt = 2; c.burst('su', f.x, f.y + 1, f.high * 1.4, 6, 1.6, lift=1, life=12, shape='flake')
    else: l.aim = None; c.dust(l.end()[0], l.end()[1] * D, 4, side(me)); yield from wait(4)
def haul(me, l, n=12):                               # up with it; an empty one is taken off, a big one stays where it is
    a = l.long
    if l.f and l.f.big: return
    for i in range(n): l.long = lerp(a, l.back, EASE['both']((i + 1) / n)); yield
    if not l.f and l in me.lines: me.lines.remove(l)
def swings(me): me.swinging = True; return R.Wake(me, None, 4)      # light held: from sway_in on; wake.on = False and swinging = False end it. who hangs there strikes by itself (knocks)
# heavy: from its first frame; let_go on 'let'
def tugged(me): [slip(me, l) for l in O.full(me) if l.f.big]
def slip(me, l):                                     # gallowsmix.py slip: a big one is pulled a step along, then its arm comes out
    f, c = l.f, me.c; h = me.ga.hook(l.v); over = math.dist(h, l.end()) - l.long
    if over <= 0: return
    u, v = ahead(me); f.pulled = getattr(f, 'pulled', 0) + 1; f.x -= 1.3 * u; f.y -= 1.3 * v * D; l.long += over; f.lean = -.05 * min(6, f.pulled) * u
    if f.pulled < 7: return
    l.drop(); f.lift = 0; f.vu = 0; f.stunned = 34; c.jolt = 3; c.burst('su', f.x + 9 * f.f, f.y + 1, f.high * 1.5, 7, 1.8, lift=1, life=14, shape='flake'); c.go(stumble(me, f))
def stumble(me, f, far=8):
    x, y, a = f.x, f.y, f.lean; u, v = ahead(me)
    for i in range(12): q = EASE['out']((i + 1) / 12); f.x, f.y = x - far * q * u if u else f.x, y - far * q * v * D if v else f.y; f.lean = a * (1 - q) * math.cos(i * .5); i % 3 == 0 and me.c.dust(f.x, f.y, 4, -side(me)); yield
    f.lean = 0
def let_go(me):                                      # ahead of him in a fan, whirling; whom they meet goes with them
    c, L = me.c, me.level; u, v = ahead(me); w = side(me); G_ = O.full(me); out = []; c.stop = 2; c.jolt = 5
    for i, l in enumerate(G_):
        q = l.f; go = 6.2 - .5 * i; dx, dy = q.x - me.x, (q.y - me.y) / D; along = 100 - (dx * u + dy * v); a = O.ROW[len(G_)][i] / D - (dy * abs(u) + dx * abs(v)); cross = a / max(24, along) * go; f = l.drop(u * go + abs(v) * cross, (v * go + abs(u) * cross) * D, 2.2); f.spin = 26 * w; f.lift = min(f.lift, 14); out.append(f); c.burst('su', f.x, f.y, f.lift + 8, 5, 1.8, lift=1, life=12, shape='flake')
    def fly():
        for i in range(24):
            for f in list(out):
                if f.hidden: out.remove(f); continue
                c.t % 3 == 0 and c.puff(f.x - f.vx, f.y, f.lift + 6, 3.4, ('uwn', 'suw', 'uwk')[L - 1], 9); met = [q for q in c.foes if q is not f and not q.hidden and not q.grip and q not in out and abs(q.x - f.x) < 13 and abs(q.y - f.y) < 9 and f.lift < 18]
                if met or i > 5 and f.lift <= .5: c.thud(f.x, f.y, 1.2); c.stop = max(c.stop, 1 + L // 2); c.jolt = 5; O.me_print(c, f.x, f.y + 1, 8 + L); [M.away(q, w) for q in met]; M.away(f, w); out.remove(f)
            yield
    c.go(fly()); me.lines and c.go(M.reeled(me, list(me.lines)))
# held: after heavy, plant and down; from 'falls' on
def loose(me):                                       # on the frames of down: the rope runs out, it falls on its hands
    ga, L = me.ga, me.level; W = ga.who; ga.free = True; W.wild = 1; r0 = W.reel; u, v = ahead(me)
    for i in range(6): W.reel = lerp(r0, (2.5, 2.5, 2.1)[L - 1], (i + 1) / 6); W.push(.45 * u, .45 * v, 0); yield
    ga.paid = W.reel; yield from wait(2); W.wild = 0; me.c.thud(W.mid()[0], W.mid()[1] * D, .7)
def out(me, foes):                                   # a run: at the first of them, and what it can hold more by its level; ends when he may pull
    L, m = me.level, me.maw; f = foes[0]; yield from H.scuttle(me, lambda: (f.x, f.y / D + 1), M.SPEED[L - 1], 20, 30, lambda n: M.paid(me)); yield from M.onto(me, f)
    if L < 3: yield from M.butt(me, f)
    if L == 2 and foes[1:]: [m.lock(o) for o in foes[1:]]; yield from wait(7); [o.hit(0, stun=20, size=.8) for o in foes[1:]]
    if L == 3:
        for o in foes[1:]: m.tied.append(f); m.arms = None; yield from M.onto(me, o, 6, 14); yield from M.butt(me, o); f = o
def drag_home(me, pulls):                            # on the frames of pull1, 2, 3: home with all it holds; before him it sits beside them as always, only the way is his
    ga, c, m = me.ga, me.c, me.maw; W = ga.who; w = side(me); u, v = ahead(me); foes = m.all(); T = H.Trail(c, foes); W.hands = None; W.lead = 0; W.N[W.neck][2] = max(4, W.N[W.neck][2]); x0, y0, z0 = W.N[W.neck]; x1, y1 = me.x + 36 * u, me.y / D + 2 + 36 * v; off = {q: (q.x - x0, q.y - y0 * D) for q in foes}; r0 = W.reel
    for e in range(pulls):
        for i in range(9):
            q = EASE['out'](max(0, i - 2) / 6); p = (e + q) / pulls; b = EASE['both'](p); X, Y = lerp(x0, x1, p if u else b), lerp(y0, y1, p if v else b); k = min(1, (i + 1) / 3)
            W.pin = [X, Y, lerp(z0, 9, min(1, i / 4 + e)) - 3 * math.sin(q * math.pi)]; r1 = max(.3, math.dist(ga.hook(), W.pin) / (W.seg * W.n) * 1.02); W.reel = lerp(r0, r1, k) if not e else r1; ga.paid = 0
            for o in foes: g = 1 - p * .55; o.x += (X + (abs(off[o][0]) * g + 7) * w - o.x) * .7; o.y += (W.pin[1] * D + off[o][1] * g - o.y) * .5; o.lean = -.22 * u * (3 <= i < 7)
            if i in (3, 5, 7) and foes: o = foes[i % len(foes)]; c.burst('turf', o.x + 6 * w, o.y + 1, 0, 4, 1.5, 0 if w > 0 else 180, 60, lift=1.2, shape='leaf', rest=16, glow=False)
            yield
        c.jolt = 2
    T.on = False; c.go(M.healed(T))
    for o in foes: o.lean = 0
def done(me, pulls):                                 # there it is done with them, he stands as the pull left him
    c, m = me.c, me.maw; w = side(me); held = m.all()
    if pulls > 1 and held: yield from M.butt(me, held[0], 2)
    c.stop = 2; c.jolt = 6
    for i, o in enumerate(m.free()): o.hit(1.6 * w, (o.y - me.y) * .05, up=1.2, stun=30, scrap=False); o.hits += 2; c.go(M.after(1 + 2 * i, M.broken(o, w)))
def home_(me):                                       # on the frames of back
    ga = me.ga; W = ga.who; W.grab = None; yield from H.let(me, 9); ga.free = False; W.wild = 0; ga.paid = 0; me.c.go(M.stilled(me))
if __name__ == '__main__':
    import pickle, scene; from game import GAME; out_ = []; say = lambda v: ','.join(f'{e:.3f}' for e in v)
    class He: lift = 0; f = 1
    for L in (1, 2, 3):
        film = {(n, f): [k[6][min(L, len(k[6]) - 1)] for k in fr for _ in range(k[0] // 2)] for n, f, fr in pickle.load(open(f'{GAME}/gallows_1.pkl', 'rb'))}
        for d in ('right', 'down', 'up'):
            c = scene.Stage(); c.thud = c.burst = c.dust = c.puff = lambda *a, **k: None; c.scripts = []; me = He(); me.c, me.level, me.dir, me.x, me.y = c, L, d, 88., 60.; me.f = side(me); T = 0; ga = Gibbet(me, film[f'idle{L}', d][0])
            f = O.mob(c, me.x + 60 * ahead(me)[0], me.y + 60 * D * ahead(me)[1]); f.held_ = True; l = None
            for name in ('light', 'sway_in', 'sway', 'sway_outb', 'heavy', 'plant', 'down', 'back'):
                run = None
                for i, n in enumerate(film[name, d]):
                    if name == 'light' and i == 0: l = ready(me)
                    if name == 'light' and i == 12: run = noose(me, l, f)
                    if name == 'light' and i == 18: run = haul(me, l)
                    if name == 'sway_in' and not i: swings(me)
                    if name == 'heavy' and i == 25: l.drop(); l.gone = True; me.swinging = False
                    if name == 'down' and i == 0: run = loose(me)
                    if name == 'back' and i == 0: run = home_(me)
                    run and next(run, None); [next(g, 0) == 0 and c.scripts.remove(g) for g in list(c.scripts)]; ga.read(n); ga.tick(); [q.tick() for q in me.lines]; c.t += 1; T += 1; W = ga.who; out_.append(f'{L} {d} {name} {i} : {say(ga.hook())} : ' + ' '.join(k + '=' + say(p) for k, p in W.N.items()) + (' : ' + ' '.join(say(p) for p in l.p) if l and not l.gone else ' : -') + ' : ' + ' '.join(map(str, ga.picture())))
                    if T % 24 == 0: x, y, z = W.mid(); out_.append('px : ' + ' '.join(f'{a},{b},{v}' for (a, b), v in sorted(W.px(round(x), round(y * D)).items())))
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'scratch/zombie/tight/hanged.txt'), 'w').write('\n'.join(out_) + '\n'); print(len(out_), 'lines')
