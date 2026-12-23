# fight.py: how he is beaten: count the raised blades, parry them; each parry heats him and the blade over his head;
# white hot his back opens, one stab goes through and his own four blades come down round him
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 48: sys.exit('over 48 body frames')
HEAT = (None, {'r': 'o', 'o': 's'}, {'w': 'r', 'r': 'o', 'o': 's'}, {'w': 'o', 'r': 's', 'o': 'W'})
def side_of(foe): return {'left': 'r', 'right': 'r', 'down': 'd', 'up': 'u'}[foe.dir]
TIP = {'r': ((8, -60), (-19, -60), (31, -44), (-39, -41)), 'd': ((18, -59), (-18, -59), (38, -40), (-38, -40)), 'u': ((18, -59), (-18, -59), (38, -40), (-38, -40))}
def tip(foe, n): x, y = TIP[side_of(foe)][n - 1]; return (-x if foe.dir == 'left' else x) + foe.x, -y - 2
def glint(c, foe, n):                           # the tip of the blade that just rose
    x, up = tip(foe, n); fx(c, [F['fx_glint']], x, foe.y, up, 3, 5); c.burst('spark', x, foe.y, up, 4, 1.1, lift=.5, life=9, streak=3)
def raise_(c, foe, n, each=6):                  # one click a blade
    foe.aim = -.1
    for k in range(1, n + 1): foe.pose = f'up{k}'; foe.lean -= .05; glint(c, foe, k); yield from foe.pose_for(f'up{k}', each)
END = {'r': (30, 0, 25), 'd': (0, 16, 90), 'u': (0, -22, 270)}
def strike(c, foe, me, k, wait, step=5, reach=66):   # the k-th raised blade comes down after its own wait
    foe.due = c.t + wait; foe.aim = -.16
    for i in range(wait):
        foe.shake = i >= wait - 3
        if i == max(0, wait - 4): x, up = tip(foe, k); fx(c, [F['fx_glint']], x, foe.y, up, 2, 5)
        yield
    foe.shake = 0; foe.due = None; foe.aim = .1; foe.lean = .22; foe.pose = f'cut{k}'; w = side_of(foe); a, b = WAY[foe.dir]; f = -1 if foe.dir == 'left' else 1
    fx(c, [F[f'fx_cut{k}a_{w}'], F[f'fx_cut{k}b_{w}']], 0, 0, 0, 2, 3, f < 0, foe); ex, ey, way = END[w]; c.dust(foe.x + a * 8, foe.y + b * 4, 5, -a or 1)
    met = me and math.hypot(me.x - foe.x, me.y - foe.y) < reach and me.solid
    if met and getattr(me, 'guard', False):
        clang(c, me.x + (foe.x - me.x) * .3, me.y + (1 if b >= 0 else -1), 14, 180 if a < 0 else 0, 3); foe.heat = min(3, foe.heat + 1); foe.tint = HEAT[foe.heat]; me.push = (a * 1.1, b * 1.1, 5); foe.push = (-a * 1.4, -b * 1.4, 4); foe.lean = -.3; foe.aim = -.05
        if foe.sign: foe.sign.step(foe.heat)
        c.burst('ember', foe.x, foe.y, 24, 5 * foe.heat, 1.6, lift=1.3, life=26, streak=3)
    else:
        c.gouge(foe.x + ex * f, foe.y + ey + 2, way if f > 0 else 180 - way, 16); c.burst('turf', foe.x + ex * f, foe.y + ey + 2, 1, 8, 1.8, way if f > 0 else 180 - way, 120, lift=1.6, shape='leaf', rest=26, glow=False); c.burst('dirt', foe.x + ex * f, foe.y + ey + 2, 1, 5, 1.4, lift=1.5, shape='chip', rest=26, glow=False)
        if met:
            me.hurt(foe, 16); c.stop = 3; c.jolt = 4; c.burst('blood', me.x, me.y, 13, 9, 2.6, 180 if a < 0 else 0, 90)
            if foe.sign: foe.heat = max(0, foe.heat - 1); foe.tint = HEAT[foe.heat]; foe.sign.drop(foe.heat)      # his blow cools him again
    yield from foe.lunge(f'cut{k}', 5, a * step, b * step); foe.aim = 0
def dash(c, foe, x, y, wind=9):                 # low, then through you
    foe.aim = -.2; c.dust(foe.x, foe.y, 6, 1 if foe.dir == 'left' else -1); yield from foe.pose_for('dash', wind, shake=5); x0, y0 = foe.x, foe.y; foe.aim = foe.lean = .3; c.thud(x0, y0, .8)
    for i in range(7):
        c.ghost(foe, 'b' if i % 2 else 'y', 8); t = out((i + 1) / 7); foe.x, foe.y = x0 + (x - x0) * t, y0 + (y - y0) * t
        c.burst('turf', foe.x, foe.y, 1, 3, 1.6, 0 if x < x0 else 180, 60, lift=1.3, shape='leaf', rest=18, glow=False); c.dust(foe.x, foe.y, 5, 1 if x < x0 else -1) if i % 2 == 0 else None; yield
    foe.aim = 0; c.gouge(foe.x - (6 if x < x0 else -6), y + 2, 0, 20)
def vent(c, foe, n):                            # the back is open: smoke and heat pour out until he is cold
    foe.pose = 'vent'; foe.aim = .06; a = {'left': 9, 'right': -9}.get(foe.dir, 0); c.thud(foe.x, foe.y, 1); c.burst('ember', foe.x + a, foe.y, 22, 26, 3, 180 if a < 0 else 0, 120, lift=2, life=30); c.stop = 3
    for i in range(n):
        if foe.dead or foe.hidden: return
        if i % 7 == 0: c.smoke(foe.x + a, foe.y - 14, 8)
        if i % 2 == 0: c.rise_('ember', foe.x + a, foe.y + 1, 24, 1, 4, 1.3, 26, shape='dot')
        yield
def steel(c, foe):                            # he is iron: sparks, never blood
    old = foe.hurt; foe.hurt = lambda by, push=10, blood=True: (old(by, 3, False), clang(c, foe.x + (by.x - foe.x) * .4, foe.y + 1, 16, 0 if by.x > foe.x else 180))[0]; c.pool = lambda x, y, size=0: c.smoke(x, y, 12)
def glowing(c, foe):                            # the hotter, the more rises off him
    while not foe.hidden and not foe.dead:
        if foe.heat and c.t % (7 - 2 * foe.heat) == 0: c.rise_('ember', foe.x, foe.y + 1, 26, 1, 9, .9, 24, shape='dot')
        if foe.heat > 1 and c.t % 10 == 0: c.rise_('smoke', foe.x, foe.y + 1, 38, 1, 6, .7, 24)
        yield
def kill(c, foe, me):                           # one stab through the open back; he comes apart, his blades fall back to earth
    x, y = foe.x, foe.y; way = 0 if me.dir == 'right' else 180; f = 1 if way == 0 else -1; foe.sign.smash(); beam = {}
    for i in range(54):
        w = 2.6 * min(1, i / 16) * (1 - max(0, i - 16) / 38) ** .8
        for j in range(-3, 4):
            if abs(j) <= w: beam[(i * f, j)] = 'W' if abs(j) < max(1, w * .6) else 's'
    fx(c, [Cell(beam, True), Cell({q: 's' for q in beam if abs(q[1]) < 2 and abs(q[0]) > 12}, True), Cell({q: 'o' for q in beam if not q[1] and abs(q[0]) > 26}, True)], x - 14 * f, y, 21, 2, 8); c.stop = 7; c.flash = 3; c.jolt = 7; yield
    c.burst('spark', x + 12 * f, y, 21, 30, 4.4, way, 70, lift=1.4, life=26); yield; yield; c.stop = 2
    for i in range(12): foe.shake = 1; foe.tint = {**HEAT[3], 'n': 'r', 'b': 'o'} if i % 4 < 2 else HEAT[3]; c.burst('ember', x, y, 20, 3, 2.4, lift=1.7, life=26); yield
    foe.shake = 0; shell = foe.cell(); shell = Cell({q: v for q, v in shell.px.items() if v not in 'yW' or q[1] > -30}); foe.hidden = True; c.flash = 1; c.jolt = 8; c.stop = 3
    for px, mx, my in parts(shell, 13, 5): d = math.hypot(mx, my + 16) or 1; c.pieces.append(Piece(px, x + mx, y + random.uniform(-2, 4), -my, mx / d * 1.9 + .2 * f, random.uniform(-.3, .5), random.uniform(1.4, 3), .26, random.choice((-.2, .15, .2)), 34))
    c.burst('ember', x, y, 20, 40, 3.4, lift=2.4, life=34); c.burst('spark', x, y, 20, 24, 4.4, lift=1.6, life=22); c.thud(x, y, 1.6); [c.smoke(x + q, y + 1, 11) for q in (-14, 0, 14)]; me.push = (-2.2 * f, 0, 6)
    c.floor(Cell({(i, j): 'n' if (i + j) % 2 or (i / 20) ** 2 + (j / 6) ** 2 < .6 else 'k' for i in range(-20, 21) for j in range(-6, 7) if (i / 20) ** 2 + (j / 6) ** 2 < 1 + .2 * math.sin(i * 1.3)}), x, y); t0 = c.t; land = (22, 28, 33, 41); at = ((-15, 0), (13, -1), (-24, 3), (23, 3))
    def d(sc, t):
        k = t - t0
        if k > 4: sc.put(F['fx_wreck'], x, y)
        for i, (u, v) in enumerate(at):
            q = k - land[i] + 9
            if q < 0: continue
            h = max(0, 96 - q * 10.7); s = F['fx_sword'] if h == 0 else Cell({(b, a): m for (a, b), m in F['fx_sword'].px.items()}) if q % 4 < 2 and h > 40 else F['fx_sword']; w = (1 if t % 2 else -1) if h == 0 and k - land[i] < 7 else 0
            sc.put(bend(s, .04 * (u / 10) + .05 * w), x + u, y + v, lift=h, shadow=h < 60, z=1 if v > 0 else -1)
    c.each.append(d)
    for i in range(80):
        if i in land: u, v = at[land.index(i)]; c.thud(x + u, y + v, .5); c.burst('spark', x + u, y + v, 2, 7, 1.8, lift=1.6, life=14); c.jolt = 3
        if i > 8 and i % 9 == 0: c.smoke(x - 4, y - 2, 7)
        if i % 3 == 0: c.rise_('ember', x, y + 1, 8, 1, 14, .8, 30, shape='dot')
        yield
def whole():
    c = Show(208, 112); c.prop('bush', 14, 40); c.prop('tall', 190, 104); c.prop('rock', 196, 44); me = c.hero(44, 84); foe = Body(c, F, 146, 84, 'left'); steel(c, foe); foe.heat = 0; foe.high = 16; foe.due = None; me.guard = False; done = []
    def mob():
        yield from until(lambda: me.x > 60); Sign(c, foe); yield from raise_(c, foe, 1, 8); yield from strike(c, foe, me, 1, 8); yield from foe.pose_for('cut1', 6)
        yield from foe.walk(141, 84, 1, turn=False); yield from raise_(c, foe, 2); yield from strike(c, foe, me, 2, 7); yield from strike(c, foe, me, 1, 17); yield from foe.pose_for('cut1', 9)
        yield from foe.walk(140, 84, 1.2, turn=False); yield from foe.stand(4); yield from dash(c, foe, 46, 84); yield from foe.pose_for('dash', 5); foe.dir = 'right'
        yield from foe.stand(8); yield from foe.walk(foe.x + 6, 84, 1); yield from raise_(c, foe, 4, 5)
        for k, w in ((4, 8), (3, 6), (2, 14), (1, 8)): yield from strike(c, foe, me, k, w, 3)
        yield from foe.pose_for('cut1', 5); yield from vent(c, foe, 200)
    def hero():
        yield from me.walk(80, 84, 1.7); yield from parry(me, foe); yield from me.stand(3); yield from parry(me, foe); yield from me.stand(3)
        yield from me.walk(me.x + 5, 84, 1); yield from until(lambda: c.hearts < 3); me.act = 'idle'; yield from me.stand(14)
        yield from until(lambda: foe.pose == 'dash'); yield from me.stand(6); c.dust(me.x, me.y, 5); yield from me.roll('right', 36); me.dir = 'left'; yield from me.stand(6); yield from me.walk(108, 84, 1.5)
        for _ in range(4): yield from parry(me, foe)
        yield from until(lambda: foe.pose == 'vent'); yield from me.stand(6); yield from me.run(foe.x, 103, 3.2); yield from me.run(foe.x - 28, 88, 3.2); me.dir = 'right'; yield from me.stand(5)
        c.dust(me.x, me.y, 5, 1); yield from me.thrust(foe, reach=40, on=lambda f: done.append(1)); yield from me.stand(80)
    def end(): yield from until(lambda: done); yield from kill(c, foe, me)
    c.run(hero(), mob(), end(), glowing(c, foe), n=372); c.save(__file__)
def wrong():                                    # his blades crossed, the lens white: a blow now is answered
    c = Show(208, 112); c.prop('bush', 14, 40); c.prop('rock', 196, 44); me = c.hero(56, 84); foe = Body(c, F, 124, 84, 'left'); steel(c, foe); foe.heat = 1; foe.tint = HEAT[1]; foe.due = None; me.guard = False
    def cross():
        foe.pose = 'white'; fx(c, [F['fx_glint']], foe.x - 14, foe.y, 30, 8, 6); c.burst('spark', foe.x - 14, foe.y, 30, 10, 1.6, lift=.8, life=14)
    def mob():
        Sign(c, foe, k=1); yield from foe.stand(10); cross(); yield from until(lambda: me.act == 'swing' and me.i >= 2); clang(c, foe.x - 20, foe.y + 1, 16, 180, 4); me.push = (-1, 0, 4); yield; yield
        yield from strike(c, foe, me, 2, 1, 6); yield from foe.pose_for('cut2', 12); yield from foe.walk(124, 84, 1.2, turn=False); yield from foe.stand(8); cross(); yield from foe.pose_for('white', 34); yield from foe.stand(16)
    def hero(): yield from me.stand(6); yield from me.walk(94, 84, 1.9); yield from me.swing(); yield from until(lambda: c.hearts < 3); me.act = 'idle'; yield from me.stand(14); yield from me.walk(60, 84, 1.4); me.dir = 'right'; yield from me.stand(20)
    c.run(hero(), mob(), glowing(c, foe), n=104); c.save(__file__, 'wrong')
def moves(dir):                                 # everything he can do, on the spot, from one side
    c = Show(136, 112); a, b = WAY[dir]; foe = Body(c, F, 62 if dir == 'right' else 68, {'down': 78, 'up': 92}.get(dir, 86), dir); foe.heat = 0; foe.due = None; x, y = foe.x, foe.y
    def mob():
        for _ in range(4): foe.pose = 'walk1'; yield from (None for _ in range(5)); foe.pose = 'walk2'; yield from (None for _ in range(5))
        yield from raise_(c, foe, 4)
        for k in (4, 3, 2, 1): yield from strike(c, foe, None, k, 7, 2)
        yield from foe.pose_for('cut1', 5); foe.x, foe.y = x, y; yield from foe.stand(5); fx(c, [F['fx_glint']], x, y, 44, 6, 6); yield from foe.pose_for('white', 16)
        foe.aim = -.15; yield from foe.pose_for('dash', 8, shake=5); foe.aim = .25; c.ghost(foe); c.thud(foe.x, foe.y, .7); yield from foe.lunge('dash', 6, a * 10, b * 10); foe.aim = 0; foe.x, foe.y = x, y; foe.heat = 3; foe.tint = HEAT[3]; yield from foe.pose_for('walk1', 5); yield from vent(c, foe, 34); foe.tint = None
    c.run(mob(), glowing(c, foe), n=196); c.save(__file__, f'moves_{dir}')
if __name__ == '__main__':
    whole(); wrong(); [moves(d) for d in ('down', 'right', 'up')]; sheet(__file__, F)
