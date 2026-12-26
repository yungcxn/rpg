# fight_b.py: the flinch. a blade drawn near him and he is stone before he can think: on the ground that saves him, in the air it
# drops him like a block. he loses what he lands on: a wing, a wing, his back
from garg import *
c = Show(208, 112, False, 13); me = c.hero(30, 88); f = Garg(c, 170, 86, 'left'); s = Sign(c, f); HIGH = 34; done = []
def shade_(sc, t):                              # his shadow says where he hangs
    if f.lift > 5 and not f.hidden: r = 17 - f.lift * .12; sc.flat(Cell({(a, b): 'g' for a in range(-22, 23) for b in range(-8, 9) if (a / r) ** 2 + (b / (r * .36)) ** 2 <= 1}), f.x, f.y)
c.each.append(shade_); f.shadow = True
def flap():
    while not done:
        if f.air == 'fly': f.pose = 'fly1' if c.t // 5 % 2 else 'fly2'; (c.rise_('ash', f.x + random.randint(-14, 14), f.y, f.lift - 4, 1, 3, .3, 14, glow=False) if f.wings != 'lr' and c.t % 4 == 0 else 0)
        yield
def up(x, y, n=20):                             # crouches, throws himself up, the wings take him
    f.pose = 'walk1'; f.aim = 0
    for i in range(7): f.y += .3; f.shake = i > 3; yield
    f.shake = 0; c.thud(f.x, f.y, 1.2); f.air = 'fly'; a, b = f.x, f.y
    for i in range(n): u = ease((i + 1) / n); f.lift = HIGH * out((i + 1) / n); f.x, f.y = a + (x - a) * u, b + (y - b) * u; yield
def hang(n, dx=0, dy=0, wob=2):                 # hangs over you and follows
    for i in range(n):
        d = math.hypot(me.x + dx - f.x, me.y + dy - f.y); k = min(1.7, d * .09) / (d or 1); f.x += (me.x + dx - f.x) * k; f.y += (me.y + dy - f.y) * k; f.lift = HIGH + wob * math.sin(i * .35); f.toward(me.x, me.y if abs(me.x - f.x) < 14 else f.y); f.lean = .05 * math.sin(i * .35) * (2 if f.wings != 'lr' else 1); yield
def draw_blade(way, n=0):                       # at nothing at all
    me.dir = way; yield from me.swing()
def flinch():                                   # claws first, then all of him: he hangs a beat, then he falls
    f.air = 'stone'; f.pose = 'fly1'; f.lean = 0; c.burst('spark', f.x, f.y + 1, f.lift + 14, 8, 2, lift=.6, life=10)
    for i in range(5): f.stone = 8 + i * 9; f.shake = 1; yield
    f.shake = 0; f.stone = 60; v = 0
    while f.lift > 0: v += .75; f.lift = max(0, f.lift - v); f.turn = tip[0] * (1 - f.lift / HIGH) ** 2; yield
    f.lift = 0
tip = [0]
def crater(x, y, r=20):                         # the turf where a block fell
    px = {(a, b): 'w' if (a / r) ** 2 + (b / (r * .4)) ** 2 > .55 else 'u' for a in range(-r, r + 1) for b in range(-9, 10) if (a / r) ** 2 + (b / (r * .4)) ** 2 <= 1 + .12 * math.sin(a * 1.3)}; q = random.Random(round(x))
    for g in range(9):
        t = g / 9 * 6.283 + q.random() * .5; l = q.uniform(5, 13)
        for i in range(round(l)): px[round(math.cos(t) * (r - 2 + i) + math.sin(i * .9)), round(math.sin(t) * (r * .4 + i * .55))] = 'k' if i < l * .5 else 'w'
    c.floor(Cell(px), x, y)
def land(loss):
    crater(f.x, f.y); c.thud(f.x, f.y, 2.4); c.stop = 5; c.jolt = 9; c.flash = 1; f.chips(24, 3); s.step(); f.air = None
    if loss in ('l', 'r'):
        w = -1 if loss == 'l' else 1; z = draw.wing(True); z = z if w < 0 else draw.mir(z); z = chalk(Cell(z)).px; f.wings = f.wings.replace(loss, '') or ''; mx, my = w * 14, -8
        c.pieces.append(Piece({(x - mx, y - my): v for (x, y), v in z.items()}, f.x + w * 16, f.y + 2, 24, .95 * w if w < 0 else 2.3, .12, 3.4, .22, w * .16, 34, .35)); c.hit(f.x + w * 9, f.y + 2, 20, 0 if w > 0 else 180, False, 16, 3)
def rise():                                     # comes to: chalk off, on his feet
    yield from wait(9); yield from f.shed(6); f.pose = 'walk1'; f.turn = 0; f.dir = 'left' if me.x < f.x else 'right'
def fall(loss, way='down', far=34, lead=12):    # you draw while he hangs, and step out from under him
    c.go(draw_blade(way)); yield from wait(3); c.go(delay(7, me.roll(AWAY[0], far))); yield from flinch(); land(loss)
AWAY = ['left']
def dive(late=False, n=10):                     # both claws first, onto where you stand
    f.air = 'dive'; f.pose = 'fly1'; yield from wait(9); f.pose = 'fly2'; a, b, l = f.x, f.y, f.lift; x, y = me.x + (0 if late else 0), me.y - 1
    for i in range(n):
        u = heavy((i + 1) / n) * .6 + .4 * (i + 1) / n; f.x, f.y, f.lift = a + (x - a) * u, b + (y - b) * u, l * (1 - u); (c.go(draw_blade(me.dir)) if late and i == 4 else 0); (c.ghost_ if False else None)
        if late and i >= 6: f.stone = 60
        if i % 2: c.ghost(f, 'b', 5)
        yield
    f.lift = 0; f.air = None; c.thud(f.x, f.y, 1.5)
def play():
    c.go(flap()); c.go(me.walk(74, 88, 1.3)); yield from f.tramp(118, 86, 1.25); yield from until(lambda: me.act == 'idle')
    for k in range(2):                          # on the ground: stone before the blade is there
        c.go(quick()); me.dir = 'right'; me.x += 7 if k == 0 else 0; yield from me.swing(f, reach=60, on=lambda q: f.clink(me)); yield from wait(3); yield from f.shed(3)
    c.go(delay(10, me.roll('left', 34))); yield from f.rake(14, 8); me.dir = 'right'
    f.pose = 'walk1'; yield from wait(4); c.go(me.walk(92, 94, 1.1)); yield from up(112, 88); yield from hang(26); me.dir = 'left'; AWAY[0] = 'left'; yield from fall('l'); me.dir = 'right'                                                    # 1: in the air
    c.go(me.walk(f.x - 44, 92, 1)); yield from rise(); yield from up(f.x + 8, 84); yield from hang(18, 14, -2); yield from dive(True); bled(c, me, f, 180, 22, 1); c.go(delay(9, me.walk(44, 90, 1.6))); yield from wait(6); yield from f.shed(6); me.dir = 'right'; f.pose = 'walk1'   # too late: the block lands on you
    yield from wait(4); f.dir = 'left'; c.go(delay(18, me.walk(96, 92, 1.5))); yield from up(92, 84); yield from hang(24, 0, 0, 5); AWAY[0] = 'right'; yield from fall('r', 'right'); me.dir = 'left'                                             # 2
    c.go(me.walk(f.x + 46, 90, 1)); yield from rise(); f.dir = 'right'; yield from wait(3); c.go(delay(11, me.roll('right', 24))); yield from f.rake(12, 10); me.dir = 'left'                                                                  # no wings: he comes on foot
    f.aim = -.1; yield from f.pose_for('walk1', 9, 5); f.aim = 0; c.thud(f.x, f.y, 1.6); a, b = f.x, f.y; x, y = me.x - 4, me.y - 2; f.pose = 'fly1'; f.air = 'leap'; n = 13
    for i in range(n):
        u = (i + 1) / n; f.x, f.y, f.lift = a + (x - a) * u * .8, b + (y - b) * u, HIGH * out(u)
        if i == 5: c.go(draw_blade('left'))
        if i == 10: c.go(delay(5, me.roll('right', 32)))
        yield
    f.dir = 'down'; tip[0] = 180; yield from flinch(); land('back'); me.dir = 'left'                                                                                                                                                                       # 3: on his back
    c.go(kick()); yield from wait(12); yield from me.run(f.x + 25, f.y + 3, 2.6); me.dir = 'left'; s.smash()
    yield from me.swing(f, reach=60, act='chop', on=lambda q: c.hit(f.x + 4, f.y + 4, 12, 180, False, 22, 8)); done.append(1); c.flash = 2; c.jolt = 8
    q = f.cell(); shatter(c, f, 22, 1.9, None, 1.9, 400, 5)                                                                                                                                                                                 # flint breaks in shells: white outside, dark glass inside
    for i, p in enumerate(c.pieces[-22:]): p.px = {k: ({'W': 'b', 'y': 'n'}.get(v, v) if i % 3 == 0 else v) for k, v in p.px.items()}
    c.burst('flint', f.x, f.y, 10, 26, 3, lift=2, shape='shard', rest=300, life=30, glow=False); c.burst('spark', f.x, f.y, 10, 16, 3.4, lift=1.6); yield from wait(74)
def quick():
    f.pose = 'walk1'; f.stone = 12; yield; f.stone = 30; yield; f.stone = 60; f.chips(3, .8); yield
def kick():                                     # legs in the air, the chalk half off him
    f.lift = 0; f.stone = 60
    for i in range(80):
        if done: return
        f.shake = i % 9 < 4; (f.chips(1, 1) if i % 6 == 0 else 0); yield
c.run(play(), n=590); c.save(__file__, 'b')
