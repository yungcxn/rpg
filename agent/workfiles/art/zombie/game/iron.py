# iron.py: the rule for the irons (irons.py a, It Keeps Coming): where iron and chain are, any level, any way he looks. irons.py is the rule itself: Load the iron (tick: two a frame), Rope a chain (tick, fit), Irons.step
# how they hold each other, Irons.gouge the furrow, Load.smear and shine the pen's. here is what is new to it: from the front and behind, and the throws of each move. px of the ground: x, Y = y / Q toward us, z up
#   seen from the side it is the pick, number for number. from the front and behind the iron keeps to the side of the hand it hangs from (left on the screen from the front, right from behind), or he hides it:
#   there it rests (REST), there it is led to while it is dragged (lead), round there it comes past him (Weight.throw), and over his outer shoulder it comes down (AIM)
#   throw_(kind): the iron's part of a move of irons_moves.py, called on its frame 'throw'; spin(): heavy held, before every tick, k 0 to 1 how far it has got; place(): the picture of round
#   picture(): name and number in iron_moves.py; links(): the same for each link, (name, number, x, y, up, z), its row by y + z
# python3 iron.py: scratch/zombie/tight/irons.txt, runs to port against: every tick's iron and every fourth joint, side, front and behind
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import irons as I
from irons import Q, G_, FREE, LEN, LINK_, RAD, sgn, lerp
REST = {1: (30, 13), 2: (30, 17), 3: (30, 23)}       # px behind him, px aside (from the front and behind)
AIM = dict(jerk=(43, 9, None, .2), jerkback=(-34, 9, None, 1), stop=(46, 11, None, .2), heavy=(43, 14, 1, .5), letfly=(44, 8, 1, .4), taken=(15, 11, None, 0))      # px ahead of him (7 more from the front and behind, or it covers his feet, he its), frames, hop, how much of REST's aside; taken: from where it is
SPEED = ((6, 8.4), (5.6, 8.5), (7.2, 11.1))          # heavy held: px a tick as it begins and at its fastest, by level
def ahead(me): return {'right': (1, 0), 'left': (-1, 0), 'down': (0, 1), 'up': (0, -1)}[me.dir]
def out(me): return {'down': -1, 'up': 1}.get(me.dir, 0)      # the side of the hand
class Weight(I.Load):
    lead = None                                      # the x it is led to while it is dragged over the ground
    def throw(s, x, y, n, hop=None, bow=None):
        me = s.w.me; super().throw(x, y, n, hop, bow)
        if not out(me): return
        s.behind = False
        if hop is None: a, b = s.Y - me.y / Q, y / Q - me.y / Q; s.path = dict(t=0, T=2 * n, x0=s.x, y0=s.y, x1=x, y1=y, bow=out(me) * (s.r + 10) if a * b < 0 else 0, wide=s.r * .8 + 17, hold=0, upright=True)
    def steer(s):
        q = s.path
        if not q.get('upright') or q['hold'] > 0: super().steer(); return
        me = s.w.me; q['t'] += 1; e = 1 - (1 - q['t'] / q['T']) ** 1.7; x, y = lerp(q['x0'], q['x1'], e), lerp(q['y0'], q['y1'], e)
        if q['bow']: k = min(1, abs(y - me.y) / Q / q['wide']); x = lerp(x, me.x + q['bow'], .5 + .5 * math.cos(k * math.pi))
        s.vx, s.vy = x - s.x, y / Q - s.Y; m = math.hypot(s.vx, s.vy)
        if m > 9: s.vx *= 9 / m; s.vy *= 9 / m
        if q['t'] >= q['T']: s.path = None
    def tick(s):
        Y0 = s.Y; super().tick(); go = abs(s.Y - Y0)
        if s.lead is not None and s.z <= 0 and not s.path and not s.drive: s.x += max(-.7 * go, min(.7 * go, s.lead - s.x)); s.solid()
class Iron(I.Irons):
    """on a stage c, at me: x, y, dir, level, lift, anchor(wrist | ankle) -> x, y, up"""
    def __init__(s, c, me, level):
        I.Act.__init__(s, c, {}, 0, 0, 'right'); L = s.level = level; s.me = me; s.turns = 0; s.ploughs = []; s.gouges = {}; s.dice = I.random.Random(7); s.lane = 2; s.total = LEN[L]; s.shield = s.tb = 0; s.held = []; s.k = 0
        s.wrist = lambda: me.anchor('wrist'); u, v = ahead(me); b, a = REST[L]; s.load = Weight(s, {1: 'lock', 2: 'ball', 3: 'wall'}[L], me.x - b * u + a * out(me), me.y + (1 if u else 0) - b * v * Q, s.wrist, FREE[L]); s.loads = [s.load]
        if L < 3: s.ropes = [I.Rope(c, L, s.wrist, s.load.top, s.total)]
        else: s.ropes = [I.Rope(c, L, (lambda q=q: me.anchor(q)), s.ring(j), s.total) for j, q in enumerate(('wrist', 'ankle'))]
        s.load.hits = s.struck_; c.acts.append(s); c.shots.append(I.Late(s)); [s.step() for _ in range(120)]; s.ploughs.clear()
    def step(s): me = s.me; s.load.lead = me.x + out(me) * REST[s.level][1] if out(me) and (s.load.y - me.y) * ahead(me)[1] < 0 else None; super().step()
    def throw_(s, kind):
        me, l = s.me, s.load; u, v = ahead(me); far, n, hop, side = AIM[kind]; far += 7 * abs(v) * (kind != 'jerkback'); a = side * REST[s.level][1] * out(me)
        if kind in ('jerk', 'jerkback'): l.heat = min(3, l.heat + 1)
        if kind == 'taken': l.throw(l.x + u * far, l.y + v * far * Q, n); return
        l.throw(me.x + u * far + a, me.y + (0 if v else -1 if hop else s.lane) + v * far * Q, n, hop); l.done = set() if hop else l.done
    def spin(s):                                     # he only gives it speed, the chain holds it; -> the angle it is at, degrees on the ground, 0 right, 90 toward us
        me, l = s.me, s.load; v0, v1 = SPEED[s.level - 1]
        def drive(l): a, k = s.wrist(), s.k; dx, dy = l.x - me.x, l.Y - me.y / Q; m = math.hypot(dx, dy) or 1; v = min(lerp(v0, v1, k ** .7), max(3, m * .34)); tx, ty = -dy / m, dx / m; l.vx += (tx * v - l.vx) * .3 + dx / m * .22; l.vy += (ty * v - l.vy) * .3 + dy / m * .22; l.vz += (((3 + 2 * k) if l.z < 40 else 0) - l.z) * .05 + G_ * .9 - l.vz * .2
        l.drive = drive; l.path = None; l.sm = True; return math.degrees(math.atan2(l.Y - me.y / Q, l.x - me.x))
    def let(s): l = s.load; l.drive = None; l.vx *= .2; l.vy *= .2
    def place(s): return round(math.degrees(math.atan2(s.load.Y - s.me.y / Q, s.load.x - s.me.x)) / 10) % 36
    def picture(s):
        l, t = s.load, s.c.t; h = int(l.heat + .3)
        if l.kind == 'lock': return ('open' if t % 46 in range(30, 37) and not h else f'iron{h}'), round(l.ang / 15) % 24
        if l.kind == 'ball': return f'iron{h}', round((l.roll + 14 * math.sin(t * .07)) / 10) % 36 + 36 * (l.anchor()[0] < l.x)
        k = t % 88; a = max(-5, min(5, round(l.ang / 5))); lamp = math.sin(t * .1) > -.4
        if 30 < k < 60 and not h and not a: return 'who', min(15, round((k - 30) * .5 - 7) + 8) + 16 * (not lamp)
        return (f'iron{h}' if h or lamp else 'dim'), a + 5
    def links(s):
        for r in s.ropes:
            n = len(r.p) - 1; at = {round(q[0]) for q in r.pulses}
            for i in range(n):
                (ax, ay, az), (bx, by, bz) = r.p[i], r.p[i + 1]; a = round(math.degrees(math.atan2((by - ay) * Q - (bz - az), bx - ax)) / 15) % 24; yield ('flat' if i % 2 else 'edge') + ('2' if r.twang > 2 or any(abs(i - k) < 2 for k in at) else ''), a, (ax + bx) / 2, (ay + by) / 2 * Q, (az + bz) / 2, .2 if i % 2 else 0
if __name__ == '__main__':
    import scene; O = []; say = lambda *v: ' '.join(f'{e:.3f}' for e in v)
    class He:                                        # he stands, his wrist goes round a little: only iron and chain are asked here
        lift = 0
        def __init__(s, d, level): s.x, s.y, s.dir, s.level = 88., 60., d, level; s.side_ = 'right' if d in ('right', 'left') else d; s.f = -1 if d == 'left' else 1; s.vx = s.vy = 0
        def anchor(s, q): return (s.x + s.f * 2, s.y + .9, 6.) if q == 'wrist' else (s.x + s.f, s.y - .8, 2.)
    for L in (1, 2, 3):
        for d in ('right', 'down', 'up'):
            c = scene.Stage(); c.thud = c.burst = c.dust = c.puff = lambda *a, **k: None; me = He(d, L); s = Iron(c, me, L); u, v = ahead(me); T = 0
            for kind, n in (('jerk', 26), ('jerkback', 26), ('heavy', 24), ('spin', 40), ('letfly', 20), ('taken', 20), ('drag', 40)):
                if kind not in ('spin', 'drag'): s.throw_(kind)
                for i in range(n):
                    if kind == 'spin': s.k = i / n; s.spin()
                    if kind == 'drag': me.x += u * 1.6; me.y += v * 1.6 * Q
                    for _ in range(2): s.step(); T += 1; l = s.load; O.append(f'{L} {d} {kind} {T} : {say(me.x, me.y)} : {say(l.x, l.Y, l.z, l.vx, l.vy, l.vz)} : ' + ' '.join(say(*p).replace(' ', ',') for r in s.ropes for p in r.p[::4]))
                if kind == 'spin': s.let()
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'scratch/zombie/tight/irons.txt'), 'w').write('\n'.join(O) + '\n'); print(len(O), 'ticks')
