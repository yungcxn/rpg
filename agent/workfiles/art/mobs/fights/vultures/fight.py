# fight.py: how they are beaten: run or strike at their shadows and one stoops on you; lie still and they take you for dead:
# each round over you cracks all three shields at once; hot, one after the other comes down to eat: get up and cut it
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 7); me = c.hero(28, 84); SHADE = [F['fx_shade1'], F['fx_shade2']]
LIE = Cell({(-y - 10, x - 4): v for (x, y), v in player('idle', 'down').px.items()}); mid = dict(x=80, y=66, r=54, v=.085, a=0); lying = []
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def par(*gs):
    gs = list(gs)
    while gs:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        yield
def clear(own, x, y, deep=1.0):                 # a shadow and the shield on it keep off him, the birds that stand and each other: a point pushed out of their rings
    for o in [b for b in birds if b is not own and not b.hidden] + [me]:
        cy, rx, ry = (o.y, 38, 28) if o is me else (o.y, 32, 20) if o.air else (o.y - 12, 40, 38); a, b = (x - o.x) / rx, (y - cy) / ry; d = math.hypot(a, b) or .01
        if d < 1: k = 1 + (1 / d - 1) * deep; x, y = o.x + a * rx * k, cy + b * ry * k
    return x, y
class Vulture(Body):                            # up high only its shadow is there, and the shield rides on that
    def __init__(v, i): super().__init__(c, F, -40, 40, 'right'); v.a = i * 2.1; v.air = v.free = True; v.w = 14; v.shadow = False; v.sg = Sign(c, v); v.stand_ = v.sg.spot; v.sg.spot = v.spot; v.sg.shown = True; v.n = i
    def spot(v): x, y = v.stand_(); return (v.x, v.y - 7) if v.lift > 16 or v.air else (x, y - (dict(down=10, up=0).get(v.dir, 6) if v.pose == 'wind' else 0))      # the neck goes up, the shield with it
    def tick(v):
        super().tick()
        if v.air and v.free and not v.dead:
            a = mid['a'] + v.a; x, y = mid['x'] + math.cos(a) * mid['r'], mid['y'] + math.sin(a) * mid['r'] * .55; x, y = clear(v, x, y); v.x += (x - v.x) * .14; v.y += (y - v.y) * .14; v.x, v.y = clear(v, v.x, v.y, .5)
    def draw(v, sc):
        if v.hidden: return
        if v.air or v.lift > 5: sc.flat(SHADE[(c.t + v.n * 5) // 7 % 2], v.x, v.y + 2)
        if not v.air: v.shadow = v.lift <= 5; super().draw(sc)
birds = []; birds += [Vulture(i) for i in range(3)]; A, B, C = birds; SHAPE['plume'] = ((0, 0), (1, 0), (2, 0), (3, 0), (1, -1), (2, -1), (3, -1), (4, -1), (5, -2))
def clock(sc, t): mid['a'] += mid['v']              # one clock for the round, so the three keep apart
c.each.append(clock)
def feathers(x, y, up, n, power=1.0):
    for i in range(n): a = i * 2.4; c.bit(x, y + 1, up + i % 9, math.cos(a) * 2.4 * power, math.sin(a) * .8 * power, (.3 + i % 5 * .22) * power, .03, 200, ('n', 'k', 'n', 'b')[i % 4], shape='plume' if i % 3 else 'quill', drag=.95, sway=.5, rest=150, bounce=0, glow=False)
def beat(v): c.dust(v.x - 9, v.y + 1, 6, -1); c.dust(v.x + 9, v.y + 1, 6, 1); c.burst('turf', v.x, v.y, 1, 5, 1.8, lift=1.1, shape='leaf', rest=16, glow=False)
def down(v, x, y, dir, n=12):                   # out of the round, straight down, two beats, stands
    v.free = False; x0, y0 = v.x, v.y
    for i in range(12): k = ease((i + 1) / 12); v.x, v.y = clear(v, x0 + (x - x0) * k, y0 + (y - y0) * k, 1 - k ** 4); yield
    v.dir = dir; v.air = False
    for i in range(n): k = (i + 1) / n; v.lift = 96 * (1 - k) ** 1.6 + 3; v.pose = 'dive' if k < .35 and dir != 'down' else 'land' if i // 3 % 2 == 0 else 'flap'; feathers(v.x, v.y, v.lift + 20, 1, .5) if i % 3 == 0 else None; beat(v) if k > .6 and i % 3 == 2 else None; yield
    v.lift = 0; v.pose = 'land'; c.thud(v.x, v.y, .7); yield; yield; v.pose = 'flap'; yield; yield; v.pose = 'walk1'
def off(v, n=16):                               # up and away
    v.pose = 'wind'; yield; yield; beat(v)
    for i in range(n): k = (i + 1) / n; v.lift = 100 * k ** 1.7; v.pose = 'flap' if i // 3 % 2 == 0 else 'land'; v.x += (mid['x'] - v.x) * .02; v.x, v.y = clear(v, v.x, v.y, .25 * k); beat(v) if i < 5 and i % 3 == 2 else None; feathers(v.x, v.y, v.lift + 16, 1, .4) if i % 4 == 0 else None; yield
    v.lift = 0; v.air = v.free = True; v.pose = 'walk1'
def stoop(v, lands=True, n=8):                  # the shadow tears loose, runs to you, the bird comes down it head first
    v.free = False; x0, y0 = v.x, v.y; w = 1 if me.x > x0 else -1
    for i in range(9): k = heavy((i + 1) / 9); v.x, v.y = x0 + (me.x - w * 34 - x0) * k, y0 + (me.y - y0) * k; yield
    v.dir = 'right' if w > 0 else 'left'; v.air = False; v.pose = 'dive'; x0, y0 = v.x, v.y; tx, ty = me.x - w * 15, me.y
    for i in range(n): k = (i + 1) / n; v.lift = 84 * (1 - k); v.x, v.y = x0 + (tx - x0) * k, y0 + (ty - y0) * k; c.ghost(v, 'n', 3) if i % 3 == 1 else None; yield
    v.lift = 0
    if lands: me.hurt(v, 16); c.stop = 4; c.jolt = 5; c.burst('blood', me.x, me.y, 12, 12, 2.6, 0 if w > 0 else 180, 100)
    c.thud(v.x + w * 8, v.y, 1); feathers(v.x, v.y, 14, 5, .7); v.pose = 'flap'; yield; yield; yield; v.pose = 'walk1'
def peck(v, n=8, step=8):
    yield from v.pose_for('wind', n, shake=3); a, b = WAY[v.dir]; yield from v.lunge('hit', 5, a * step, b * step)
def lie(): me.hidden = True; me.solid = False; me.act = 'idle'; lying.append(1); c.thud(me.x, me.y, .6); c.burst('dirt', me.x, me.y, 1, 6, 1.5, lift=1, shape='flake', glow=False)
def rise(dir): lying.clear(); me.hidden = False; me.solid = True; me.dir = dir; c.dust(me.x - 4, me.y, 5, -1); c.dust(me.x + 4, me.y, 5, 1)
c.each.append(lambda sc, t: sc.put(LIE, me.x, me.y + 2) if lying else None)
def crack():
    for v in birds:
        if not v.dead: v.sg.step()
def glint():
    for v in birds: v.sg.drop(0)
def close(v0, r, x=None, y=None): mid['x'], mid['y'], mid['r'], mid['v'] = x or me.x - 2, y or me.y - 6, r, v0
def eat(v, x, y, dir, hops, peep=5):            # comes down beside the dead man, walks up to him, draws the neck back; that is the moment
    yield from down(v, x, y, dir); a, b = WAY[dir]; yield from wait(peep)
    for i in range(hops): v.x += a * 1.5; v.y += b * 1.1; v.lift = (0, 1, 2, 1)[i % 4]; v.pose = ('walk1', 'walk2')[i // 4 % 2]; yield
    v.lift = 0; yield from v.pose_for('wind', 7, shake=3)
def kill(v, dir, last=False):                   # up from the grass and through it
    rise(dir); a, b = WAY[dir]; gap = dict(right=30, down=45, up=28)[dir]; x, y = v.x - a * gap, v.y - b * gap + (1 if a else 0); me.act = 'run'
    while math.hypot(x - me.x, y - me.y) > 3.6: d = math.hypot(x - me.x, y - me.y); me.x += (x - me.x) / d * 3.6; me.y += (y - me.y) / d * 3.6; me.steps += 1; me.i = me.steps // 2; yield
    v.sg.smash()
    def on(q): c.hit(q.x - a * 8, q.y + 1 - b * 3, 34 if b > 0 else 18, {'right': 0, 'left': 180, 'down': 90, 'up': 270}[dir], False, 20 if last else 14, 9 if last else 7)
    yield from until_i(v, on); c.flash = 2 if last else 1; c.jolt = 7; c.burst('blood', v.x, v.y, 18, 18, 2.6, {'right': 0, 'left': 180, 'down': 90, 'up': 270}[dir], 160, lift=1.4, rest=30); q = v.cell(); v.hidden = v.dead = True
    for px, mx, my in parts(q, 11, 5 + v.n):         # the coat is all feathers; only what is meat and bone falls
        if sum(i in 'knb' for i in px.values()) > .74 * len(px): feathers(v.x + mx, v.y, -my, 3, .8); continue
        c.pieces.append(Piece(px, v.x + mx, v.y + random.uniform(-3, 4), -my, mx * .06 + a * 1.1, b * .5 + random.uniform(-.3, .3), random.uniform(.8, 2), spin=random.choice((-.15, .15, .2)), rest=80))
    feathers(v.x, v.y, 16, 44 if last else 24, 1.25 if last else .9); yield from rest_()
_cut = {}
def until_i(v, on):                             # the thrust as far as it lands
    g = me.thrust(v, reach=60, on=lambda q: (on(q), _cut.update(hit=1))); _cut.clear(); _cut['g'] = g
    while 'hit' not in _cut: next(g); yield
def rest_(): yield from _cut['g']
def play():
    close(.075, 50, 104, 58); yield from par(me.walk(66, 82, 1.2), wait(26)); mid['v'] = .1                                  # three shadows and nothing else
    mid['x'] = 92; me.toward(A.x, A.y); yield from me.run(84, 72, 2.7); near_ = min(birds, key=lambda v: math.hypot(v.x - me.x, v.y - me.y)); me.face(near_); yield from me.swing(); glint(); yield from me.swing()   # cutting at shadows
    w = me.x; c.go(me.run(108, 78, 2.4)); g = max((A, B, C), key=lambda v: abs(v.x - 108) + (30 if v.x < 100 else 0)); yield from stoop(g); yield from wait(4)
    c.go(peck(g, 8, 10)); yield from wait(6); w = 'right' if g.dir == 'right' else 'left'; yield from me.roll(w, 34); me.face(g); yield from wait(1); g.pose = 'walk1'       # its beak falls where he stood
    yield from me.run(g.x + (28 if g.x < me.x else -28), g.y + 1, 2.8); me.face(g)
    def on(q): q.flash = 2; q.sg.hit(True); c.hit(q.x + (12 if me.x > q.x else -12), q.y + 1, 20, 0 if me.dir == 'right' else 180, True, 8, 2); feathers(q.x, q.y, 18, 3, .6)
    yield from me.swing(g, reach=60, on=on); glint(); c.go(off(g)); yield from wait(4)
    yield from me.run(96, 70, 2.2); me.dir = 'down'; close(.12, 50); yield from me.stand(6); lie(); yield from wait(6)                                                   # now he lies still
    for i in range(3):
        close(.125, 50 - 5 * i)
        yield from wait(22); crack()
    D = sorted(birds, key=lambda v: -v.x); X = D[0]; far_()
    yield from eat(X, 136, 71, 'left', 11); yield from kill(X, 'right')                                                     # from the side
    rest = [v for v in birds if not v.dead]; far_(1.1); yield from me.run(112, 46, 2.8); me.dir = 'down'; yield from wait(3); lie(); far_(); yield from wait(9)
    Y = max(rest, key=lambda v: v.y); yield from eat(Y, 108, 108, 'up', 6, 3); yield from kill(Y, 'down')                    # from below
    Z = [v for v in birds if not v.dead][0]; far_(1.1); yield from me.run(70, 91, 3); me.dir = 'up'; yield from wait(3); lie(); far_(); yield from wait(9)
    yield from eat(Z, 67, 61, 'down', 6, 3); yield from kill(Z, 'up', True); me.dir = 'down'; yield from me.stand(30)      # from above
def far_(k=1.0): close(.1, 60 * k, me.x, 62)
c.run(play(), n=520); c.save(__file__); sheet(__file__, F)
