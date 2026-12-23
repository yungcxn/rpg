# fight.py: how it is beaten: it runs with the saw and can not stop. steel only rings on it; stand before a tree and step
# aside: the saw bites and sticks, it is open; then it saws on, and the tree comes down the way it ran. three trees, three
# stumps; the fourth run ends on a stump, and its own saw, which can not stop either, fells it like a tree
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 5); me = c.hero(143, 101, 'left'); rnd = random.Random(8); CUT = draw.CUT
class Jack(Body):
    running = True; hot = False; turned = 0
    def cell(s):
        q = super().cell(); t = s.c.t
        if s.running and s.pose not in ('walk1', 'bare', 'fear') and t % 2: q = Cell({p: 'k' if v == 'W' and p[1] > -34 and not (abs(p[0]) < 5 and s.dir == 'down') and s.dir != 'up' or v == 'W' and s.dir == 'up' and p[0] % 2 else v for p, v in q.px.items()})
        return q.recolour({'r': 'o', 'w': 'r'}) if s.hot and t % 8 < 3 else q
    def tick(s): super().tick(); sign.over = -max(0, 66 - s.y + s.lift)                # high up on the field the shield stays in the picture
f = Jack(c, F, 84, 101, 'right'); sign = Sign(c, f); f.w = 14; f.per = 4; f.calm = 6
LEAFY = dict(pine='lggn', apple='lggn', birch='sggn')
class Tree:
    def __init__(s, kind, x, y, way): s.kind, s.x, s.y, s.way, s.k, s.cut, s.shake, s.down, s.gone = kind, x, y, way, None, 0, 0, None, False
    def draw(s, sc, t):
        n = 'fx_' + s.kind; sway = .035 * math.sin(t * 1.9) * min(1, s.shake / 8) if s.shake > 0 else 0; s.shake -= 1
        if s.k is None:
            q = F[n]
            if s.cut:                           # the cut goes in from the side the saw came from
                px = dict(q.px); xs = [x for x, y in px if y == -CUT]; a, b = min(xs), max(xs); m = round((b - a) * s.cut)
                for x in (range(b - m, b + 1) if s.way == 'left' else range(round((a + b - m) / 2), round((a + b + m) / 2) + 1)): px[x, -CUT] = 'k'; px[x, -CUT + 1] = 's' if x not in (a, b) else 'k'
                q = Cell(px)
            sc.put(bend(q, sway) if sway else q, s.x, s.y, z=1 if s.way == 'left' else 0)
            if s.cut and s.way == 'up': sc.put(Cell({p: v for p, v in q.px.items() if abs(p[0]) < 6 and -26 < p[1] < -CUT}), s.x, s.y + 30, lift=30, shadow=False)
            return
        sc.put(F[n + '_stump'], s.x, s.y, z=-1 if s.way != 'down' else -21)
        if s.gone or s.down is not None and t - s.down > 46 and t % 4 < 2: return
        if s.down is not None and t - s.down > 60: s.gone = True; return
        i = max(i for i, k in enumerate(draw.FALL) if s.k >= k - .02); q = F[f'{n}_{i}']; sc.put(bend(q, sway) if sway and i == 0 else q, s.x, s.y, shadow=i == 5 and s.way == 'left', z=2 if s.way == 'left' else -2 if s.way == 'up' else 1)
    def leaves(s, n, up=38, power=1.6): c.burst(LEAFY[s.kind], s.x, s.y, up, n, power, lift=.7, g=.05, life=46, shape='leaf', sway=.4, drag=.96, rest=16, glow=False)
    def fall(s, n=14):
        s.k = 0; s.shake = 7
        for _ in range(3): yield
        for i in range(n): s.k = heavy((i + 1) / n) ** .8; s.leaves(1, 38 * (1 - s.k) + 4) if i % 2 else None; yield
        s.down = c.t; c.jolt = 8; c.stop = 3
        spots = dict(left=[(s.x - d, s.y + 2) for d in (12, 28, 44)], up=[(s.x + d, s.y - 14) for d in (-10, 0, 10)], down=[(s.x + d, s.y + 16) for d in (-7, 0, 7)])[s.way]
        for x, y in spots: c.thud(x, y, .9); c.burst(LEAFY[s.kind], x, y, 5, 11, 2.3, lift=2, g=.07, life=50, shape='leaf', drag=.95, sway=.4, rest=30, glow=False)
        if s.kind == 'apple': apples(s.x, s.y - 12, 5)
PINE, APPLE, BIRCH = Tree('pine', 62, 90, 'left'), Tree('apple', 112, 64, 'up'), Tree('birch', 160, 87, 'down')
for q in (PINE, APPLE, BIRCH): c.each.append(q.draw)
def apples(x, y, n, up=8):
    px = ink({(0, 0): 'i', (1, 0): 'r', (0, 1): 'r', (1, 1): 'w'})
    for i in range(n): c.pieces.append(Piece(px, x + rnd.uniform(-9, 9), y + rnd.uniform(0, 5), up, rnd.uniform(-1.1, 1.1), rnd.uniform(.1, .7), rnd.uniform(.4, 2), .24, .2, 44, .45))
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def pipe(): return f.x + {'left': 11, 'right': -11, 'down': 5, 'up': -3}[f.dir], f.y
def fume(n=1, black=False): x, y = pipe(); c.rise_('kwnnp' if black else 'nppi', x, y, 46, n, 2, .7, 24, shape='chip' if black else 'flake', glow=False)
def idle(sc, t):
    if not f.hidden and f.pose != 'trip' and t % 7 == 0: fume()
c.each.append(idle)
def rev(n):                                     # it pulls the cord: twice it coughs, then the chain runs
    f.pose = 'wind'
    for i in range(n):
        f.shake = 1 if i > n - 6 or i % 5 < 2 else 0; f.lean = -.05 if i % 5 < 2 else 0; fume(2, True) if i % 5 == 0 or i > n - 5 else None
        if i > n - 6: a, b = WAY[f.dir]; c.dust(f.x - a * 12, f.y - b * 4, 5, a or 1) if i % 2 else None; c.jolt = max(c.jolt, 1)
        yield
    f.shake = 0
def charge(x, y, speed=3.4, hit=False, on=None):
    keep = f.feet; f.feet = ('run1', 'run2'); a, b = WAY[f.dir]; n = 0; back = {'left': 0, 'right': 180, 'down': 270, 'up': 90}[f.dir]
    for _ in f.walk(x, y, speed, False):
        n += 1; f.lift = (0, 1, 2, 1)[n % 4]; c.burst('turf', f.x - a * 12, f.y, 1, 2, 2, back, 70, lift=1.5, shape='leaf', rest=14, glow=False); c.burst('dirt', f.x - a * 10, f.y, 1, 1, 1.8, back, 70, lift=1.6, shape='chip', rest=20, glow=False)
        if n % 3 == 1: c.dust(f.x - a * 12, f.y, 5, -a or 1); fume(2)
        if n % 6 == 0: c.jolt = max(c.jolt, 1)
        if hit and me.stun == 0 and abs(me.x - f.x) < 40 and abs(me.y - f.y) < 14:
            me.hurt(f, 0); me.push = (-1.5, 2.9, 8); c.hit(me.x, me.y + 1, 14, 0, False, 18, 5); c.flash = 2; c.jolt = 6; f.running = True
        if on: on()
        yield
    f.feet = keep; f.lift = 0; f.pose = 'walk1'
def spot(tr): return dict(left=(tr.x + 5, tr.y + 2, 0), up=(tr.x, tr.y + 2, 90), down=(tr.x - 3, tr.y + 2, 270))[tr.way]
def chips(tr, n=3): x, y, w = spot(tr); c.burst('Wsso' if tr.kind != 'pine' else 'ssou', x, y, CUT, n, 3, w, 60, lift=1.5, life=30, shape='chip' if c.t % 2 else 'flake', rest=46, glow=False)
def bite(tr, n=7):                              # it runs in: the trunk takes the saw and does not give it back
    f.pose = 'saw'; x, y, w = spot(tr); c.stop = 4; c.jolt = 7; tr.shake = 14; tr.cut = .2; c.hit(x, y, CUT, w, True, 6, 4); tr.leaves(16); a, b = WAY[f.dir]
    if tr.kind == 'apple': apples(tr.x, tr.y, 4, 28)
    for i in range(n): tr.cut = .2 + .3 * i / n; tr.shake = 6; f.shake = 1; chips(tr); f.x += a * .4; f.y += b * .2; yield
    f.shake = 0; f.running = False; c.go(tug(tr))
struck = [False]
def tug(tr):                                    # stuck: it heaves, the chain stands, black smoke
    struck[0] = False; f.pose = 'stuck'; a, b = WAY[f.dir]; i = 0; x, y = f.x, f.y
    while not struck[0]:
        k = i % 9; f.x, f.y = x - a * (k > 4) - a * (k > 6), y - b * (k > 5); f.shake = k > 6
        if k == 8: tr.shake = 6; tr.leaves(2); fume(3, True); c.dust(f.x + a * 12, f.y + 2, 5, a or 1); c.jolt = 1
        i += 1; yield
    f.x, f.y, f.shake = x, y, 0
def strike(at, way):                            # held fast like this it feels it
    def on(q): struck[0] = True; q.flash = 2; sign.hit(); sign.step(); c.hit(q.x + at[0], me.y + 1 if at[1] is None else q.y + 1, me.y - q.y + 18 if at[1] is None else at[1], way, True, 12, 5); c.jolt = 4; q.lean = -.12
    yield from me.swing(f, reach=60, on=on)
def through(tr, dx, dy, n=11):                  # and it saws on, all the way
    f.pose = 'saw'; f.running = True; x, y = f.x, f.y; u = tr.cut
    for i in range(n): k = (i + 1) / n; f.x, f.y = x + dx * k, y + dy * k; f.shake = 1; tr.cut = u + (1 - u) * k; tr.shake = 4; chips(tr, 5); tr.leaves(1) if i % 3 == 0 else None; fume(1) if i % 2 else None; c.jolt = max(c.jolt, i % 4 == 0); yield
    f.shake = 0
def mark(w): print(w, len(c.sc.frames), 'hearts', c.hearts)
def ring_cut():                                 # on the running machine a blade only rings
    def on(q): q.flash = 1; sign.hit(True); sign.drop(sign.k); clang(c, me.x - 15, me.y + 1, 13, 0, 3); me.push = (1.1, 0, 6)
    yield from me.swing(f, reach=70, on=on)
# --- the saw alone
class Saw:
    on = False; x = y = up = 0; turn = 0; name = 'fx_saw'; left = False; runs = True; z = 0
    def draw(s, sc, t):
        if not s.on: return
        q = F[s.name]; q = Cell({p: 'k' if v == 'W' and t % 2 and s.runs else v for p, v in q.px.items()}); q = q.flip() if s.left else q
        if s.turn: q = Cell({(x, y + 6): v for (x, y), v in q.px.items()}); q = rot(q, s.turn); q = Cell({(x, y - 6): v for (x, y), v in q.px.items()})
        sc.put(q, s.x, s.y + (t % 2 if s.runs and s.up < 1 else 0) * 0, lift=s.up + (t % 2 if s.runs and s.up < 1 else 0), z=s.z)
S = Saw(); c.each.append(S.draw)
def grip(way): c.burst('turf', S.x, S.y, 1, 3, 2.4, way, 60, lift=1.7, shape='leaf', rest=16, glow=False); c.burst('dirt', S.x, S.y, 1, 2, 2, way, 60, lift=1.8, shape='chip', rest=24, glow=False)
def flight():                                   # torn off; up over the machine, down on its own chain, round, and back
    S.on = True; x0, y0 = f.x - 24, f.y; S.left = True; n = 15
    for i in range(n): k = (i + 1) / n; S.x, S.y, S.up = x0 + (146 - x0) * k, y0 + (101 - y0) * k, 10 * (1 - k) + 4 * 42 * k * (1 - k); S.turn = 540 * k; c.burst('spark', S.x, S.y, S.up + 6, 1, 1.2, lift=.6, life=10) if i % 2 else None; yield
    S.turn = 0; S.left = False; S.up = 0; c.thud(S.x, S.y, 1); f.dir = 'right'
    for i in range(3): grip(180); S.up = (3, 4, 1)[i]; S.x += 1.5; yield
    for i in range(11):
        a = math.radians(90 - 180 * (i + 1) / 11); S.x, S.y = 150 + 32 * math.cos(a), 84 + 17 * math.sin(a); S.name = 'fx_sawup' if 3 <= i < 8 else 'fx_saw'; S.left = i >= 8; S.up = 0; grip(180 if i < 3 else 90 if i < 8 else 0); yield
    f.pose = 'fear'
    while S.x > 128: S.x -= 4.4; S.y = 67; f.shake = 1; grip(0); yield
    for i in range(4): S.x -= 4.4; S.up = (4, 8, 11, 12)[i]; c.burst('splinter', 116, 65, 10, 4, 2, 0, 90, lift=1.4, life=18); yield          # the stump throws it up, to the height it always cuts at
def felled():
    top = {(x, y + 16): v for (x, y), v in F['fear_r'].px.items() if y < -15}; top.update({(x, 0): 'o' for x, y in list(top) if y == 0 and top[x, y] != 'k'}); x, y = f.x, f.y; st = dict(k=0, dark=False); f.hidden = True
    def d(sc, t):
        sc.put(F['fx_legs'], x, y); i = max(i for i, k in enumerate(draw.FALL) if st['k'] >= k - .02); k = draw.FALL[i]
        if i == 5: sc.put(ground_(F['fx_cab_off' if st['dark'] else 'fx_cab']), x - 34, y + 2, lift=st.get('hop', 0), z=1)
        else: sc.put(rot(Cell(top), -97 * k) if i else Cell(top), x - 24 * k * k - 4 * (i > 0), y, lift=17 * (1 - k * k), shadow=False, z=1)
    c.each.append(d); return st
def bird(x, y, up):                             # somebody sits down on it, as on any stump
    q = dict(x=206, up=74); t0 = c.t
    def d(sc, t):
        k = min(1, (t - t0) / 15); a = q['x'] + (x - q['x']) * k; h = q['up'] + (up - q['up']) * out(k); sc.put(F['fx_birdup' if k < 1 and t // 2 % 2 or t - t0 in (26, 27) else 'fx_bird'], a, y + 1, lift=h + (2 if t - t0 in (26, 27) else 0), shadow=False, z=6)
    c.each.append(d)
def play():
    yield from me.walk(127, 101, 2.6); yield from ring_cut(); yield from ring_cut(); mark('cut')                       # steel on it: it rings
    c.go(delay(5, away())); yield from rev(9); yield from charge(153, 101, 3.5, hit=True); f.pose = 'saw'; c.dust(f.x + 12, f.y, 7); mark('hit')
    for i in range(6): f.x += (3, 2, 1, 1, 0, 0)[i]; c.burst('dirt', f.x + 8, f.y, 1, 2, 1.6, 0, 80, lift=1.6, shape='chip', rest=20, glow=False); yield          # it can not stop
    f.pose = 'walk1'; c.go(to_pine()); yield from wait(3); f.dir = 'left'; yield from f.walk(164, 90, 2.6, turn=False); yield from rev(9); yield from until(lambda: me.act == 'idle')
    c.go(aside(lambda: f.x < 146, 'down', 17, behind())); yield from charge(105, 90, 3.6); yield from bite(PINE); yield from until(lambda: me.act == 'idle' and me.x > 126)                 # the pine, from the side
    yield from strike((8, 18), 180); mark('pine'); yield from wait(2); yield from through(PINE, -13, 0); c.go(PINE.fall()); yield from wait(5); f.pose = 'walk1'; c.go(to_apple()); yield from wait(3)
    f.dir = 'down'; f.feet = ('walk1', 'walk2'); yield from f.walk(96, 109, 3, turn=False); f.dir = 'up'; yield from until(lambda: PINE.down); yield from rev(7)
    c.go(aside(lambda: f.y < 105, 'right', 34, beside())); yield from charge(96, 90, 2.6); yield from bite(APPLE, 6); yield from until(lambda: me.act == 'idle' and me.x < 130)             # the apple tree, from below
    yield from strike((8, 18), 180); mark('apple'); yield from wait(2); yield from through(APPLE, 0, -7, 10); c.go(APPLE.fall(13)); yield from wait(3); c.go(to_birch()); f.pose = 'walk1'; yield from until(lambda: APPLE.down); f.dir = 'right'
    yield from charge(176, 56, 4.2); f.dir = 'down'; yield from rev(7); yield from charge(176, 67, 2.6); c.go(under()); yield from bite(BIRCH, 6); yield from until(lambda: me.act == 'idle' and me.y < 92)     # the birch, from above
    yield from strike((-3, 16), 270); mark('birch'); c.go(retreat()); yield from wait(2); yield from through(BIRCH, 0, 5, 10); c.go(BIRCH.fall(15)); yield from wait(6); f.pose = 'walk1'; f.feet = ('walk1', 'walk2')
    yield from until(lambda: BIRCH.down); c.go(over_stump()); f.dir = 'left'; f.hot = True; yield from f.walk(178, 67, 2, turn=False); yield from rev(8); yield from charge(129, 67, 3.8); yield from trip(); yield from end()
def away(): me.dir = 'right'; yield from me.run(160, 101, 2.2); me.dir = 'left'
def to_pine(): yield from me.run(82, 101, 4.3); yield from me.run(80, 92, 3.6); me.dir = 'right'
def aside(when, way, far, then): yield from until(when); yield from me.roll(way, far); yield from then
def behind(): yield from me.run(118, 109, 4.2); yield from me.run(131, 94, 4); me.dir = 'left'
def to_apple(): yield from me.run(122, 80, 2.6); yield from me.run(115, 71, 2); me.dir = 'down'
def beside(): yield from me.run(127, 91, 3.8); me.dir = 'left'
def to_birch(): yield from me.run(160, 104, 3); me.dir = 'up'
def under(): yield from me.stand(4); yield from me.run(172, 90, 2.6); me.dir = 'up'
def retreat():                                  # the shadow of it grows round him
    yield from me.walk(166, 104, 1.5, turn=False); me.dir = 'up'; yield from until(lambda: BIRCH.k is not None); c.spot(160, 101, 21, 13); yield from until(lambda: BIRCH.k > .22); yield from me.roll('left', 40); me.dir = 'right'
def over_stump():
    yield from me.run(130, 74, 4.2); me.dir = 'left'; c.go(hop()); yield from me.roll('left', 50); yield from me.run(36, 71, 4.4); me.dir = 'right'
def hop():
    for i in range(12): me.lift = 44 * (i + 1) / 12 * (1 - (i + 1) / 12); yield
def trip():                                     # the first tree it did not see any more
    c.stop = 3; c.jolt = 6; c.burst('splinter', 118, 66, 8, 14, 2.4, lift=1.8, shape='chip', rest=30, glow=False); f.pose = 'trip'; f.running = True; x = f.x
    for i in range(10): k = (i + 1) / 10; f.x = x - 33 * k; f.lift = 4 + 4 * 12 * k * (1 - k) - 4 * k; yield
    f.x = x - 33; f.lift = 0; c.thud(f.x - 30, f.y, 1.4); c.thud(f.x, f.y, 1.4); c.stop = 4; c.jolt = 8; f.shake = 1; f.running = True
    c.gouge(f.x - 38, f.y + 1, 175, 20)
def end():
    mark('trip'); me.dir = 'right'; c.go(dig()); yield from wait(2); sign.smash()
    def on(q): c.hit(f.x - 27, f.y + 6, 14, 330, True, 22, 7); c.flash = 2; c.jolt = 7; struck[0] = True; f.hot = False; f.flash = 2
    struck[0] = False; yield from me.swing(f, reach=70, on=on); mark('blow'); c.go(watch()); f.shake = 0; f.pose = 'bare'; f.x = 88; f.lean = -.2; yield from flight()
    st = None; c.stop = 3; c.jolt = 6; f.running = False; S.z = 3; c.hit(f.x + 10, f.y + 3, 15, 0, True, 16, 5); c.flash = 1
    for i in range(11): S.x -= 2.4; c.burst('spark', f.x + 6 - i, f.y + 3, 14, 5, 3, 0, 70, lift=1.4, life=16); c.burst('ember', f.x, f.y + 3, 14, 2, 1.6, lift=1.2, life=24); f.shake = 1; c.jolt = 1; yield
    st = felled(); mark('through'); c.go(sputter())
    for _ in range(5): yield
    for i in range(12): st['k'] = heavy((i + 1) / 12) ** .8; c.rise_('ember', f.x, f.y, 17, 1, 5, .8, 18); yield
    st['k'] = 1; c.thud(f.x - 42, f.y + 2, 1.8); c.jolt = 8; c.stop = 5; c.burst('steel', f.x - 40, f.y + 3, 6, 14, 2.4, lift=2.2, shape='chip', rest=60, glow=False); c.burst('spark', f.x - 36, f.y + 3, 8, 12, 2.6, lift=1.6); c.go(bird(f.x - 1, f.y + 2, 21) or wait(1)); mark('felled')
    for i in range(34): st['hop'] = (2, 3, 2, 1)[i] if i < 4 else 0; st['dark'] = i > 10; c.rise_('kwnb', f.x - 60, f.y + 3, 14, 1, 2, .7, 26, shape='chip', glow=False) if i % 5 == 0 and i < 26 else None; c.rise_('ash', f.x, f.y + 3, 18, 1, 4, .5, 22, glow=False) if i % 6 == 0 else None; yield
def dig():
    while not struck[0]: c.burst('dirt', f.x - 42, f.y + 2, 1, 3, 2.4, 20, 90, lift=2, shape='chip', rest=24, glow=False); c.burst('turf', f.x - 42, f.y + 2, 1, 2, 2, 20, 90, lift=1.8, shape='leaf', rest=16, glow=False); yield
def watch(): yield from me.stand(12); yield from me.run(82, 104, 2.6); me.dir = 'right'; yield from until(lambda: S.x < 110); me.dir = 'up'
def sputter():                                  # through it, down, and away: nobody ever showed it how to stop
    x, u = S.x, S.up
    for i in range(9): k = (i + 1) / 9; S.x = x - 34 * k; S.up = u * (1 - k * k); yield
    c.dust(S.x, S.y, 6); S.up = 0
    while S.x > -44: S.x -= 4.6; grip(0); yield
    S.on = False
c.run(play(), n=int(os.environ.get('N', 530))); print('hearts', c.hearts, 'cracks', sign.k, 'end at', c.t); c.save(__file__); sheet(__file__, F)
