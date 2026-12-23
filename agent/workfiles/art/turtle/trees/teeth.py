# teeth.py: d, The Sown Teeth: he swings his shell and the teeth fly out of it into foes and ground; bare he is quick, runs past
# them all, stands with his back to them, and every tooth tears loose and comes home through whoever is between
from fight import *
c = Clip(208, 112, seed=5); c.prop('rock', 196, 26); c.prop('bush', 10, 106); g = Grass(c, 30, 108)
me = Him(c, 44, 66, 'right'); me.high = 20
foes = [c.mob(GOB, x, y, 'left') for x, y in ((150, 52), (168, 70), (186, 88), (206, 62))]
HOME = {0: (-10, -15), 1: (-14, -19), 2: (-13, -24), 3: (-15, -29), 4: (-9, -35)}
def spear(a, n=11, w=2.7, bloody=False):  # a tooth in flight, its tip towards a (degrees)
    u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); return Cell(tooth(-u * n / 2, -v * n / 2, u * n / 2, v * n / 2, w, 'Wei' if not bloody else 'Wer'))
def stuck(shake=0):  # it stands in the ground, its point up, the turf burst open round it
    px = ink({q: {'T': 'W', 'U': 'e', 'V': 'i'}[v] for q, v in horns.horn([(-1, 2), (-3, -5), (-1, -10), (4, -14)], 3.7, .2).items()}); px = {(x + shake, y): v for (x, y), v in px.items() if y <= 0}
    for x, y, v in ((-5, 0, 'u'), (-4, -1, 'u'), (-4, 0, 'w'), (-3, 0, 'w'), (3, 0, 'w'), (4, 0, 'w'), (4, -1, 'u'), (5, 0, 'u'), (-3, 1, 'k'), (-2, 1, 'k'), (-1, 1, 'k'), (0, 1, 'k'), (1, 1, 'k'), (2, 1, 'k'), (3, 1, 'k')): px[x, y] = v
    return Cell(px)
class Tooth:
    def __init__(s, k, to, foe=None): s.k, s.to, s.foe, s.st, s.t, s.cut = k, to, foe, 'on', 0, set(); c.each.append(s.draw)
    def throw(s): s.st, s.t = 'out', 0; me.has.discard(s.k); a = HOME[s.k]; s.a = me.x - a[0] - 2, me.y, -a[1]
    def home(s): s.st, s.t = 'back', 0; x, y, z = s.at(); s.a = x, y, z; clod(c, x, y, 5, s.k * 7, 'uuw', 7, 9) if not s.foe else c.blood(x, y, 1, 12)
    def at(s):
        if s.foe: return s.foe.x - 3, s.foe.y + 1, 12
        return s.to[0], s.to[1], 0
    def draw(s, sc, t):
        s.t += 1
        if s.st == 'out':
            n = 8; q = min(1, s.t / n); x0, y0, z0 = s.a; x1, y1, z1 = s.at(); x, y, z = x0 + (x1 - x0) * q, y0 + (y1 - y0) * q, z0 + (z1 - z0) * q + 34 * q * (1 - q)
            dz = (z1 - z0) + 34 * (1 - 2 * q); a = math.degrees(math.atan2(-dz + (y1 - y0), x1 - x0)); s.streak(sc, x, y, z, a); sc.put(spear(a), x, y, lift=z, z=1)
            if q >= 1:
                s.st = 'in'
                if s.foe: s.foe.hurt(me, 9); s.foe.stun = 10
                else: clod(c, x1, y1, 6, s.k, 'uuw', 8, 11); g.press(lambda X, Y: math.hypot(X - x1, (Y - y1) * 1.5) < 13, 1, 20)
        elif s.st == 'in':
            x, y, z = s.at(); sh = (s.t % 2 * 2 - 1) if getattr(s, 'shiver', False) else 0
            if s.foe and not s.foe.dead: sc.put(moved(spear(196, 9, 2.5), sh), x + 6, y, lift=z, shadow=False, z=1)
            else: sc.put(stuck(sh), x, y, shadow=False)
        elif s.st == 'back':
            n = 9; q = min(1, s.t / n) ** 1.7; x0, y0, z0 = s.a; hx, hz = HOME[s.k]; x1, y1, z1 = me.x + hx - 4, me.y, -hz; x, y, z = x0 + (x1 - x0) * q, y0 + (y1 - y0) * q, z0 + (z1 - z0) * q + 16 * q * (1 - q)
            a = math.degrees(math.atan2(-(z1 - z0) + (y1 - y0), x1 - x0)); s.streak(sc, x, y, z, a); sc.put(spear(a + (180 if s.t > n - 2 else 0), bloody=bool(s.cut)), x, y, lift=z, z=2)
            for f in foes:
                if not f.dead and f not in s.cut and x > f.x - 8 and abs(y - f.y) < 22:
                    s.cut.add(f); f.hp -= 1; f.dir = 'left'
                    if f.hp <= 0: f.die(s); f.push = (f.push[0], 0, f.push[2])
                    else: f.hurt(s, 12); f.push = (f.push[0], 0, f.push[2])
            if s.t >= n: s.st = 'on'; me.has.add(s.k); me.jolt = 4; ringing(c, x1, y1 - z1, -1, 7, .7); me.kick = 3
    x = y = 0
    def streak(s, sc, x, y, z, a):
        u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); px = {}; s.x, s.y = x - u * 9, y
        for q in range(6, 22):
            for e in (0, 1) if q < 12 else (0,): px[round(-u * q), round(-v * q) + e] = 'W' if q < 11 else 'e' if q < 16 else 'i'
        sc.put(Cell(px, True), x, y, lift=z, shadow=False, z=1)
me.kick = 0
T = [Tooth(4, (126, 50)), Tooth(3, None, foes[0]), Tooth(2, (118, 88)), Tooth(1, None, foes[1]), Tooth(0, (96, 72))]
thrown, called = [False], [False]
def foe(k):
    f = foes[k]; f.hp = 2 if k != 3 else 1; x, y = ((98, 54), (112, 70), (126, 90), (142, 60))[k]; yield from f.stand(2 + 3 * k)
    for _ in f.walk(x, y, 1.7):
        if thrown[0]: break
        yield
    f.pose = 'walk1'; yield from until(lambda: thrown[0]); yield from f.pose_for('walk1', 30 + 2 * k)
    q = 0
    while not f.dead:  # after him, he is quicker than they thought
        f.face(me); d = math.hypot(me.x - f.x, me.y - f.y); goal = 44 + 9 * k
        if d > goal and q > 4 and f.stun >= 0: f.x += (me.x - f.x) / d * 1.7; f.y += (min(me.y + (-20, -2, 14, -10)[k], 98) - f.y) / d * 1.7; f.steps += 1; f.pose = f.feet[f.steps // 4 % 2]
        elif called[0]: f.pose = 'wind'
        q += 1; yield
def him():
    yield from me.rest(8); yield from until(lambda: foes[0].x < 112)
    yield from me.hold(5, lambda i: moved(body('right', 3, 0), -min(i, 3)))
    for k, n in (('down', 2), ('left', 2)):
        me.dir = k
        for _ in range(n): yield
    thrown[0] = True; me.look = lambda: moved(body('left', 3, 0, me.has), 3); c.dust(me.x, me.y, 8)
    for j in range(5): T[j].throw(); yield; yield
    yield from me.hold(5, lambda i: moved(body('left', 3, 0, me.has), 3 - i // 2))
    yield from me.turn('down', each=1)
    for x, y in ((66, 100), (150, 106), (184, 82)): yield from me.go(x, y, 2.9, slow=2)
    c.dust(me.x, me.y, 8, -1); me.dir = 'right'; me.look = lambda: moved(body('right', 3, c.t // 6, me.has), (me.kick > 0) + (me.kick > 1)); yield from until(lambda: foes[0].x > 120); called[0] = True
    for i in range(14):  # he does not look round
        for q in T: q.shiver = i > 3
        me.jolt = 2 if i > 6 else 0; yield
    for j in (2, 1, 4, 3, 0):
        T[j].home()
        for _ in range(6): me.kick -= 1; yield
    for i in range(40): me.kick -= 1; yield
c.run(him(), *[foe(k) for k in range(4)], n=222); wide(c, 'd_teeth', [6, 34, 41, 45, 49, 53, 62, 74, 86, 104, 112, 118, 124, 132, 150])
