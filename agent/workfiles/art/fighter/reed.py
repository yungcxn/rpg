# reed.py: The Drawn Bow's clips. a man who is a bow: drawn, then let go. drawn things: reed_art.py, body: reed_body.py, gear: reed_gear.py, poses and blows: reed_moves.py, set a: reed_a.py, set b: reed_b.py, the sheet of shapes: reed_shapes.py
from reed_a import *
def a_light(level):
    c, me = begin(level, 40); K = dict(vx=.9, stun=60)
    def one():
        w = cast(c, 92, me.y, me, off=30); keys.say('each blow out of a deeper draw'); yield from me.stand(14)
        if level == 1: keys.tap('light'); yield from elbow(c, me, K, n=7); yield from me.ready(3); keys.tap('light'); yield from me.play(Key(Q['draw3'], 7, -2, 'both')); yield from palm(c, me, dict(vx=3, up=3, stun=40, spin=9), 'draw3', 3)
        if level == 2: keys.tap('light'); yield from mule(c, me, K); keys.tap('light'); yield from elbow(c, me, K, 'draw2'); keys.tap('light'); keys.say('the last: round once, heel head high'); yield from spin_kick(c, me)
        if level == 3:
            keys.tap('light'); yield from palm(c, me, dict(vx=.8, stun=70)); keys.tap('light'); yield from mule(c, me, K); keys.tap('light'); yield from elbow(c, me, K, 'draw3'); keys.tap('light'); keys.say('the last: round twice, heel head high'); yield from spin_kick(c, me, turns=2)
        c.go(fallen(c, w)); yield from me.ready(8)
    def two():
        ws = [cast(c, me.x + 78 + i * 40, me.y, me, off=[34, 40, 44][level - 1] + i * 40) for i in range(min(2, level))]; keys.say(('held: he is drawn', 'held: two depths', 'held: three depths, the air bends')[level - 1]); yield from draw(c, me, level, (15, 14, 9)[level - 1])
        keys.say(('let go', 'let go: the air flies on', 'let go: the air flies on through two')[level - 1]); yield from let_go(c, me, level, dict(vx=2.2 + level * .5, up=2 + level * .4, stun=40, spin=10), reach=[24, 26, 22][level - 1], air=[0, 48, 66][level - 1]); [c.go(fallen(c, w)) for w in ws]; yield from me.ready(10)
    def go(): yield from one(); yield from two(); yield from calm(c, me, 60 if level < 3 else 64, 15)
    return whole_(c, go())
SCENES = dict(look=look, a_light=a_light); LEVELS = dict(a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,))
from reed_b import *
def shove(c, me, r=48):                                 # the wind of his turn shoves what stands too near
    def blow(n, i):
        for f in alive(c):
            if abs(f.x - me.x) < r and i % 2 == 0 and not f.big: f.vx += .5 * (1 if f.x > me.x else -1)
    return blow
def wound(c, me, turns, slow=4, fast=2):                # held heavy: a turn a stage
    keys.press('heavy', turns); me.held = 'heavy'
    def blow(n, i): keys.stage(n + 1) if i == 3 else None; shove(c, me)(n, i)
    yield from me.play(Key(Q['draw1'], 5, room(c, me, 44, 14), 'both')); yield from turning(c, me, turns, slow, fast, blow)
def a_heavy(level):                                     # 1 it stands before him, 2 it comes from behind and he turns into the kick, 3 he runs up to it
    c, me = begin(level, (40, 84, 24)[level - 1])
    def one():
        w = cast(c, (92, 24, 78)[level - 1], me.y, me, off=(32, 34, 50)[level - 1]); v = cast(c, 134, me.y, me) if level == 3 else None; keys.say(('one foot straight up, it goes up too', 'behind him: round, and up with it', 'out of the run, and up with it')[level - 1]); yield from me.stand((12, 12, 5)[level - 1])
        if level == 3: v.way = w.way = None; keys.stick(1); yield from me.go(16, 2.6, True); keys.stick()
        if level == 2: keys.stick(-1); yield from pivot(me, 3); keys.stick()
        keys.tap('heavy'); yield from kick_up(c, me, dict(vx=.35, up=(5.2, 5.4, 6.2)[level - 1], stun=60, spin=9))
        next_ = lambda: setattr(me, 'next', [cast(c, 188, me.y, me, off=(48, 42, 48)[level - 1])] + ([cast(c, -12, me.y, me, off=44)] if level == 2 else []) + ([cast(c, 212, me.y, me, off=76)] if level == 3 else []))
        if level == 1: next_(); c.go(fallen(c, w)); yield from me.ready(16)
        if level == 2:
            keys.say('drawn while it falls, then: light'); yield from me.play(Key(Q['draw3'], 7, room(c, me, 38, 8), 'both'))
            while w.lift > 13: yield
            keys.tap('light'); yield from hits(c, me, Q['loose'], 'n', dict(vx=4, up=2, stun=50, spin=15), who=[w], size=.8, tail=.42, reach=16, hold=7); c.go(fallen(c, w)); keys.say(''); yield from me.ready(3); yield from pivot(me, 4); next_(); yield from me.ready(4)
        if level == 3:
            keys.tap('light'); keys.say('after it, and round in the air'); yield from after_it(c, me, w)
            for _ in range(20):
                if abs(w.x - v.x) < 17 and w.lift < 17 or w.lift <= 0: break
                yield
            struck(c, me, v, dict(vx=2, up=2, stun=40, spin=8), 0, .7); c.go(flown(c, w, 1)); c.go(fallen(c, v)); next_(); yield from me.ready(3)
    def two():
        ws = me.next; keys.say(('held: one turn winds the wind', 'held: two turns, it shoves them off', 'held: three turns wind it up')[level - 1]); yield from waited(c, me, ws); yield from wound(c, me, level, 4, 2)
        keys.let('heavy'); keys.say('let go: he pulls the wind down on it'); yield from fall(c, me, size=.6 + .14 * level); [c.go(flown(c, w, 4 + 3 * i)) for i, w in enumerate(me.got)]
        if level == 2 and (l := [w for w in alive(c) if w not in me.got]): keys.stick(-1); keys.tap('light'); keys.say('and the heel for the one behind'); yield from me.play(Key(Q['draw1'], 5, 0, 'both')); yield from hits(c, me, Q['heel'], 'N', dict(vx=3, up=2.4, stun=40, spin=10), who=l, lo=-30, hi=6); keys.stick(); [c.go(flown(c, w, 4)) for w in l]
        yield from me.ready(8)
    def go(): yield from one(); yield from two(); yield from calm(c, me, min(max(me.x, 48), 72), 18)
    return whole_(c, go())
def a_big(level):
    c, me = begin(level, 44)
    def go():
        w = cast(c, 120, me.y, me, True, off=42); keys.say('too heavy to lift: under its blow'); yield from me.stand(16); yield from draw(c, me, 2, 12); c.go(butt(c, w, me, 14, True)); yield from me.ready(9, Q['draw3']); keys.say('so low that it swings over him'); yield from me.play(Key(Q['low'], 4, 0, 'both'), Key(Q['low'], 12)); keys.say('and then let go')
        yield from let_go(c, me, 3, dict(vx=9, stun=40), reach=16, air=30, air_kw=dict(vx=5, stun=40)); yield from me.ready(8); keys.say('held: the wind he winds up falls on it'); w.off = 0; yield from wound(c, me, 2, 4, 2); keys.let('heavy'); keys.say('let go: he pulls the wind down on it'); yield from fall(c, me, dict(vx=3, stun=60)); c.go(flown(c, w, 4)); yield from me.ready(12); yield from calm(c, me, 60, 18)
    return whole_(c, go())
def a_fight(level):
    c, me = begin(level, 70)
    def go():
        a = cast(c, 128, me.y, me, off=32); b = cast(c, 4, me.y, me, off=30); keys.say('one before him, one behind'); yield from me.stand(8)
        keys.tap('light'); yield from elbow(c, me, dict(vx=.7, stun=60)); keys.tap('light'); keys.stick(-1); yield from hits(c, me, Q['heel'], 'N', dict(vx=3, up=2.6, stun=50, spin=10), who=[b], lo=-14, hi=8, mid=(Q['draw1'],), size=.7, stop=1); c.go(fallen(c, b)); keys.stick()
        keys.tap('heavy'); keys.say('up with it, after it, round'); yield from kick_up(c, me, dict(vx=.3, up=6.2, stun=60, spin=9), n=4); keys.tap('light'); g = cast(c, 206, me.y, me, True, off=38); g.speed = 2.3; c.go(breaks(c, a, 6, 1)); yield from after_it(c, me, a, dict(vx=4.4, up=2, stun=50, spin=16))
        keys.say('struck: shoved, but on his feet'); c.go(butt(c, g, me, 9, go=8)); yield from me.ready(11); yield from shoved(c, me, 20); s = cast(c, 192, me.y, me, off=76); s.speed = 1.8
        keys.say('held: drawn all the way, under its blow'); yield from draw(c, me, 3, 6); c.go(butt(c, g, me, 9, True)); yield from me.play(Key(Q['low'], 5, 0, 'both'), Key(Q['low'], 11)); keys.say('let go: he, and then the air'); yield from let_go(c, me, 3, dict(vx=8, stun=40), reach=26, air=70, air_kw=dict(vx=2.4, up=3, stun=40, spin=10), most=2); c.go(fallen(c, s)); yield from me.ready(3)
        keys.say('and he pulls the whole wind down on it'); yield from wound(c, me, 3, 2, 1); keys.let('heavy'); yield from fall(c, me, dict(vx=2, stun=60), size=1.1, stop=4); c.go(flown(c, g, 3)); yield from me.ready(4); yield from calm(c, me, None, 16)
    return whole_(c, go(), 236)
def sunk(c, w, n):                                       # pressed into the turf n px deeper: what is under the grass is not drawn
    w.deep = getattr(w, 'deep', 0) + n
    if not hasattr(w, 'whole'): w.whole = w.cell; w.cell = lambda: Cell({(x, y + w.deep): v for (x, y), v in w.whole().px.items() if y + w.deep <= 1}, True)
def b_light(level):
    c, me = begin(level, 26); me.guard = Q['ready']
    def one():
        w = cast(c, 84, me.y, me, off=44); keys.say('each landing dents the turf deeper'); yield from me.stand(13); keys.stick(1); N = {1: ('bound', 'ram'), 2: ('ram', 'heels', 'bound'), 3: ('heels', 'bound')}[level]
        for i, n in enumerate(N):
            keys.tap('light'); last = i == len(N) - 1 and level < 3; yield from bound(c, me, n, dict(vx=(1.3 + .5 * i) * (2 if last else 1), up=(1.8, 2.4)[last], stun=60, spin=10 * last), i + 1, size=.55 + .12 * i)
            if i == 1 and level > 1: keys.say('and goes further')
        me.next = [cast(c, 188 + i * 26, me.y, me, off=44 + i * 28) for i in range(min(2, level))]
        if level == 3: keys.tap('light'); keys.say('the last: up, and down on it'); yield from tread(c, me, w, clear=1); yield from off(c, me, -30); me.dir = 'right'
        else: c.go(fallen(c, w))
        keys.stick(); yield from me.ready(2)
    def two():
        if me.x > 60: keys.stick(-1); me.dir = 'left'; yield from me.dash(-min(60, me.x - 34)); keys.stick(); me.dir = 'right'
        ws = me.next; keys.say('held: pressed down ' + ('once', 'two stages deep', 'three stages deep')[level - 1]); keys.stick(1); yield from waited(c, me, ws); yield from loaded(c, me, level, (16, 12, 7)[level - 1]); keys.let('light'); keys.say(('and off, flat ahead', 'and off, through both', 'and off, through both')[level - 1]); z = None
        if level == 3: z = cast(c, -8, me.y, me); z.speed = 3.2; z.way = lambda: (72, me.y) if abs(z.x - 72) > 3 else None
        yield from arrow(c, me, past(me, ws[-1]), dict(vx=.8, up=4.6, stun=60, spin=12), n=(7, 9, 9)[level - 1], ends='stride'); [c.go(flown(c, w, 1 + 4 * i, -me.f)) for i, w in enumerate(ws)]
        if level == 3:
            keys.stick(-1); keys.say('turned on his heel, and back again'); me.dir = 'left'; yield from me.play(Key(Q['start'], 5, 0, 'both')); spring(c, me, 2, 6); yield from me.play(Key(Q['start'], 6)); yield from arrow(c, me, past(me, z), dict(vx=.8, up=4.6, stun=50, spin=12), n=8, ends='stride'); c.go(flown(c, z, 1, -me.f))
        keys.stick(); yield from me.ready(6)
    def go(): yield from one(); yield from two(); yield from calm(c, me, None, 16)
    return whole_(c, go())
def b_heavy(level):                                     # 1 out of a run on to the one, 2 they come from behind: he turns and goes over both, 3 three in a row, no grass between
    c, me = begin(level, (22, 100, 34)[level - 1], 80); me.guard = Q['ready']
    def one():
        ws = [cast(c, 76 + 30 * i, me.y, me, off=38 + 30 * i) for i in range(3)] if level == 3 else [cast(c, 34 - 30 * i, me.y, me, off=38 + 30 * i) for i in range(2)] if level == 2 else [cast(c, 106, me.y, me, off=66)]; side = -1 if level == 2 else 1
        keys.say(('out of the run, up, and down on it', 'two behind him: round, up, and down', 'up, and down on it with both heels')[level - 1]); yield from me.stand((6, 14, 12)[level - 1]); keys.stick(side)
        if level == 1: ws[0].way = None; yield from me.go(22, 2.6, True)
        if level == 2: yield from pivot(me, 3)
        for i, w in enumerate(ws):
            keys.tap('heavy'); i and keys.say(('', 'off it, on to the next', 'and the third, no grass between')[i]); w.way = None; yield from tread(c, me, w, 30, 6 if i else 7, size=.65 + .12 * i, clear=-side if i < level - 1 else side)
        me.next = [cast(c, 188 + 24 * i, me.y, me, off=q) for i, q in enumerate(((40,), (38, 76), (34, 70, 90))[level - 1])]
        yield from off(c, me, (-26, -36, -70)[level - 1]); me.dir = 'right'; keys.stick(); yield from me.ready(3)
    def two():
        ws = me.next; keys.say('held: ' + ('a turn', 'two turns', 'three turns')[level - 1] + ' drawn'); yield from waited(c, me, ws); yield from loaded(c, me, level, (14, 11, 7)[level - 1], 'heavy')
        keys.say('shot up, turning'); yield from shot_up(c, me, level); t = ws[0].x - 20 if level == 1 else (ws[0].x + ws[1].x) / 2; keys.stick(1, 1); keys.say('he hangs drawn, then down where he aims'); flicker(c, me, min(level, 2), 8); yield from me.play(Key(Q['draw3'].but(feet=((-12, -3), (10, -1)), hip=(-1, -9)), 3, 0, 'out'), Key(Q['draw3'].but(feet=((-12, -3), (10, -1)), hip=(-1, -9)), 6, 0, lift=38))
        yield from dive(c, me, t, r=(24, 34, 40)[level - 1]); [c.go(flown(c, w, 3 + 4 * i, 1 if w.x > me.x else -1)) for i, w in enumerate(me.got)]; keys.stick(); yield from me.ready(8)
    def go(): yield from one(); yield from two(); yield from calm(c, me, None, 17)
    return whole_(c, go())
def pit(c, w):                                          # the pit it stands in stays open round it, torn sod along its lip, until it breaks
    rim = {}; back = dent(1, 24, 9); [rim.update(slab(x, y, a, b, g, 1, i + 3)) for i, (x, y, a, b, g) in enumerate(((-17, 3, 9, 5, -30), (16, 4, 10, 5, 26), (-5, 5, 8, 3, -8), (6, 5, 7, 4, 14)))]
    a, b, e = Cell(back), Cell(rim, True), Cell(dent(2, 24, 9)); k = [0]
    def d(sc, t):
        k[0] += w.hidden
        if k[0] < 16: sc.flat(e if k[0] > 6 else a, w.x, w.y + 1)
        if not k[0]: sc.put(b, w.x, w.y, shadow=False, z=.2)
    c.each.append(d)
def b_big(level):
    c, me = begin(level, 40, 80); me.guard = Q['ready']
    def go():
        w = cast(c, 120, me.y, me, True, off=44); keys.say('too heavy to throw: so down on its head'); yield from me.stand(14); keys.stick(1); w.held_ = True
        for i in range(3):
            keys.tap('heavy'); keys.say(('too heavy to throw: so down on its head', 'he bounces off, it sinks into the turf', 'and deeper')[i]); yield from tread(c, me, w, 32, 8, kill=False, size=.7 + .1 * i, wide=5 * i); sunk(c, w, 5); film(c, w.x, w.y + 3, [lambda k=k: rift(k, 1, 2 + i, 2 + i) for k in range(6)], 0, 1, (1, 2, 3, 3, 3, 3), -.7, inked=True); w.stunned = 0; pit(c, w) if i == 2 else None
        yield from off(c, me, -52, 30); me.dir = 'right'; keys.say('held: and now it stands still for him'); yield from loaded(c, me, 2, 13); keys.let('light'); c.go(breaks(c, w, 6, 1)); yield from arrow(c, me, shot(me, w) + 3, dict(vx=0, stun=40), n=5, low=13); keys.say('it breaks'); keys.stick(); yield from me.ready(14); yield from calm(c, me, None, 24)
    return whole_(c, go())
def b_fight(level):
    c, me = begin(level, 34, 80); me.guard = Q['ready']
    def go():
        a = cast(c, 80, me.y, me, off=42); b = cast(c, 122, me.y, me, off=84); keys.say('never two steps on the same grass'); yield from me.stand(7); keys.stick(1); keys.tap('light'); yield from bound(c, me, 'heels', dict(vx=.5, up=1.4, stun=60), 1); keys.tap('light'); yield from bound(c, me, 'bound', dict(vx=.3, up=3, stun=60, spin=9), 2)
        for i, w in enumerate((a, b)): keys.tap('heavy'); keys.say(('and up', 'off one on to the next', 'and the next')[i]); w.way = None; w.stunned = 40; yield from tread(c, me, w, 30, 5, size=.65, clear=(-1, 1)[i])
        g = cast(c, -8, me.y, me, True, off=34); g.speed = 2.6; keys.stick(-1); yield from off(c, me, -26); keys.say('struck out of the bound: he lands standing'); g.way = None; me.dir = 'left'; c.go(butt(c, g, me, 7)); yield from coil(c, me, 1, 5); leaves_ground(c, me); yield from me.play(Key(Q['bound'], 5, 12, 'out', 'n', lift=6)); yield from thrown(c, me, 30)
        keys.say('held: three stages, the turf gives'); yield from loaded(c, me, 3, 5); keys.let('light'); keys.say('off, into it, and off it'); yield from arrow(c, me, shot(me, g), dict(vx=3, stun=50), n=6)
        keys.press('heavy', 3); me.held = 'heavy'; keys.stage(3); keys.say('shot up, turning, drawn in the air'); yield from coil(c, me, 3, 5); yield from shot_up(c, me, 2); keys.stick(me.f, 1); flicker(c, me, 2, 8); H = Q['draw3'].but(feet=((-12, -3), (10, -1)), hip=(-1, -9)); yield from me.play(Key(H, 3, 0, 'out'), Key(H, 6, 0, lift=38)); keys.say('and down: the turf bursts under it')
        yield from dive(c, me, g.x - 24 * me.f, r=40, big=1.25, kw=dict(vx=4 * me.f, stun=60)); sunk(c, g, 4); c.go(flown(c, g, 5)); keys.stick(); yield from me.ready(4); yield from calm(c, me, None, 16)
    return whole_(c, go(), 236)
SCENES.update(b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight)
SCENES.update(a_heavy=a_heavy, a_big=a_big, a_fight=a_fight)
