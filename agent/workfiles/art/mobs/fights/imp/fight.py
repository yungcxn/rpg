# fight.py: how the three are beaten: they share one fire and one shield. Empty hands only glint; strike the one who holds the fire, or
# cut it back at him: it bursts in his hands, he sits burnt and out, and the crack runs to all three. The last has nobody to throw it to
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
HERE = os.path.dirname(os.path.abspath(__file__)); F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 5); me = c.hero(24, 91); rnd = random.Random(3)
SINGED = {'w': 'n', 'r': 'b', 'u': 'w'}
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
class Imp(Body):
    def __init__(s, x, y, dir): super().__init__(c, F, x, y, dir); s.free, s.out, s.room = True, False, 0; s.sg = Sign(c, s); s.high = 14
    def tick(s): super().tick(); s.room += ((44 if fire.big else 20) * (s.pose == 'catch' and not s.out or fire.by is s and fire.kind == 'fire' and abs(fire.off[0]) < 12) - s.room) * .5; s.sg.over = round(s.room) + (-2 if s.out else 3 if s.dir in ('up', 'down') else 0)
    def set(s, pose, dir=None): s.free, s.pose, s.dir = False, pose, dir or s.dir
class Fire:                                     # there is only one
    def __init__(s): s.x, s.y, s.up, s.by, s.kind, s.big, s.hide, s.off = 0, 0, 0, None, 'fire', False, False, (0, 0)
    def draw(s, sc, t):
        if s.hide: return
        if s.by: q = s.by; k = -1 if q.dir == 'left' else 1; s.x, s.y, s.up = q.x + s.off[0] * k, q.y, (35 if s.big else 31) + s.off[1] + q.lift
        cell = F[f'fx_coal{t // 4 % 2 + 1}'] if s.kind == 'coal' else F[f"fx_{'big' if s.big else 'fire'}{t // 3 % 4 + 1}"]
        sc.put(cell, s.x, s.y, lift=s.up, shadow=s.by is None, z=4)
        if t % 2 == 0: c.bit(s.x + random.uniform(-4, 4), s.y, s.up + 5, random.uniform(-.3, .3), 0, random.uniform(.6, 1.2), 0, 14, 'ember', shape='dot')
    def fly(s, x, y, up, n, high=0, hot=True):   # to a place, a tail of flames behind it
        s.by = None; x0, y0, u0 = s.x, s.y, s.up
        for i in range(n):
            k = (i + 1) / n; s.x, s.y, s.up = x0 + (x - x0) * k, y0 + (y - y0) * k, u0 + (up - u0) * k + 4 * high * k * (1 - k)
            if hot: [c.bit(s.x - (x - x0) / n * j, s.y - (y - y0) / n * j, s.up + random.uniform(-3, 3), 0, 0, .25, 0, 9, 'Wsoor', shape='chip') for j in (.3, .8)]
            yield
fire = Fire(); A, B, C = I = [Imp(80, 84, 'right'), Imp(168, 66, 'left'), Imp(128, 105, 'left')]; c.each.append(fire.draw)
def idle(q, k):                                 # empty hands: he looks after the fire and cannot stand still
    while not q.out:
        n = 0
        while q.free and n < 9 + k * 3: n += 1; q.toward(fire.x, fire.y - (fire.y - q.y) * .3) if n % 5 == 1 else None; q.pose = 'walk1'; yield
        for i in range(6):
            if not q.free: break
            q.pose = 'walk2'; q.lift = (2, 4, 5, 5, 3, 1)[i]; yield
        q.lift = 0 if q.free else q.lift; yield
def skip(q, x, y, pose='walk2', far=15, n=6, high=5, look=None):
    q.free = False
    while math.hypot(x - q.x, y - q.y) > 1:
        d = math.hypot(x - q.x, y - q.y); k = min(1, far / d); q.toward(x, y) if not look else setattr(q, 'dir', look); yield from q.leap(pose, n, q.x + (x - q.x) * k, q.y + (y - q.y) * k, high)
    q.x, q.y = x, y
def hold(q, n, dir=None, hop=2):                # over the head, from foot to foot
    fire.by = q; q.set('wind', dir); fire.off = (0, 0)
    for i in range(n): q.lift = (0, 1, hop, hop, 1, 0)[i % 6]; yield
    q.lift = 0
def pull(q, n=6, shake=0): q.set('wind'); q.aim = -.14; yield from q.pose_for('wind', n, shake); q.aim = 0; q.lean = .1; q.pose = 'hit'
def after(q, n=9): yield from wait(n); q.free = not q.out and fire.by is not q
def toss(a, b, n=12, high=15, hop=2):           # one to the other; he waits for it with open hands
    a.toward(b.x, b.y); b.toward(a.x, a.y); d = b.dir; yield from pull(a, 5); b.set('catch', d); c.go(after(a)); yield from fire.fly(b.x, b.y, 31, n, high); caught(b)
def caught(q): fire.by = q; q.set('wind'); fire.off = (0, 0); c.burst('ember', q.x, q.y, 34, 5, 1.2, lift=.8, life=12)
def crack(q):                                   # his crack runs over to the other two: it is one shield
    q.sg.step(); others = [o for o in I if o is not q]
    def run(o):
        x, y, n = q.x, q.y, 8
        for i in range(n): k = (i + 1) / n; a, b = x + (o.x - x) * k, y + (o.y - y) * k; c.bit(a, b, 34 + 40 * k * (1 - k), 0, 0, 0, 0, 9, 'WWsso', shape='chip'); c.bit(a - (o.x - x) / n / 2, b, 34 + 40 * k * (1 - k), 0, 0, .1, 0, 7, 'sso', shape='dot'); yield
        o.sg.step(); o.flash = 1
    for o in others: c.go(run(o))
SCAR = Cell({(i, j): 'n' if (i / 11) ** 2 + (j / 4) ** 2 > .55 else 'w' for i in range(-17, 18) for j in range(-7, 8) if (i / 13) ** 2 + (j / 5) ** 2 < 1 + .25 * math.sin(math.atan2(j * 2.5, i) * 7)})
def burst(q, dx, dy, face, stop=6):             # the fire goes off in his hands: thrown on his seat, burnt
    fire.hide, fire.by = True, None; q.out = True; q.free = False; x, y = q.x, q.y; q.lift = 0; q.aim = 0; q.flash = 2; q.set('catch'); c.stop, c.flash, c.jolt = stop, 2, 7
    c.burst('ember', x, y, 28, 30, 3.6, lift=1.8, life=30, streak=6); c.burst('spark', x, y, 28, 14, 4.4, lift=1.2, life=16); c.smoke(x - 6, y, 11); c.smoke(x + 7, y - 2, 11); crack(q); yield
    q.dir = face; q.tint = SINGED
    for i in range(9): k = (i + 1) / 9; q.x, q.y, q.lift = x + dx * k, y + dy * k, 52 * k * (1 - k); yield
    q.lift = 0; q.tint = None; q.pose = 'burnt'; c.thud(q.x, q.y, 1.1); c.floor(SCAR, q.x, q.y); c.go(fume(q))
    for i in (2, 3, 2, 0): q.lift = i; yield
def fume(q):                                    # out: the hands smoke, now and then he blows on them
    while q.pose == 'burnt' and not q.hidden:
        k = -1 if q.dir == 'left' else 1; hands = ((12 * k, 11),) if q.dir in ('left', 'right') else ((-13, 16), (13, 16)); h = rnd.choice(hands); c.rise_('smoke', q.x + h[0], q.y + 1, h[1], 1, 1, .7, 24, shape='chip'); yield from wait(4)
def spill(b, n=15, high=22): fire.x, fire.y, fire.up, fire.kind, fire.hide = c_at[0], c_at[1], 26, 'coal', False; b.set('catch'); b.toward(fire.x, fire.y); b.dir = 'left' if fire.x < b.x - 8 else 'right' if fire.x > b.x + 8 else 'up'; yield from fire.fly(b.x, b.y, 28, n, high); fire.kind = 'fire'; caught(b); c.burst('ember', b.x, b.y, 32, 12, 1.8, lift=1.4, life=18)
c_at = [0, 0]
def glance(q):                                  # empty hands: nothing, on none of them
    q.flash = 2; q.sg.hit(True); [o.sg.drop(o.sg.k) for o in I]; c.hit(q.x - 10, q.y + 1, 14, 0, True, 8, 3); q.push = (1.2, 0, 5); q.lean = .2
def cutback(on=None):                           # the blade meets the fire on the third frame of the swing
    x, y = fire.x, fire.y; c.hit(x, y, fire.up, {'down': 90, 'up': 270}.get(me.dir, 0), True, 12, 4); c.burst('ember', x, y, fire.up, 14, 2.6, lift=1.4, life=20); c.jolt = 3
def laugh(q, n):
    q.set('taunt')
    for i in range(n): q.lift = (0, 1, 2, 1)[i // 2 % 4]; yield
    q.lift = 0; q.free = not q.out and fire.by is not q
def burning(n):
    for i in range(n): c.rise_('ember', me.x, me.y + 1, 4 + i % 3 * 6, 1, 4, .8, 16, shape='flake'); yield
def fumble(q):                                  # almost: from hand to hand, off the horn, saved
    q.dir = 'left'
    for (x, up), pose in zip(((13, -18), (15, -10), (8, -4), (0, 0)), ('fumble', 'fumble', 'catch', 'catch')):
        q.set(pose); x0, u0 = fire.x, fire.up; x1, u1 = q.x - x, 31 + up
        for i in range(5): k = (i + 1) / 5; fire.by = None; fire.x, fire.y, fire.up = x0 + (x1 - x0) * k, q.y, u0 + (u1 - u0) * k + 30 * k * (1 - k); q.lift = (0, 1, 2, 2, 1, 0)[i]; yield
    caught(q)
def no(q, look, n=3):                                # shakes his head, shows his back
    for d in (look, 'left' if look == 'right' else 'right') * 2: q.dir = d; yield from wait(n)
    q.dir = 'up'
def play():
    # the game among them; you strike the one with empty hands
    c.go(me.walk(58, 86, 1.5)); yield from hold(A, 4, 'right'); yield from toss(A, C); c.go(hold(C, 20, 'left')); yield from until(lambda: me.act == 'idle' and me.x == 58); me.dir = 'right'
    yield from me.swing(A, reach=40, on=glance); A.dir = 'left'; c.go(laugh(A, 26)); yield from wait(2); c.go(delay(5, pull(C, 9, 4))); yield from me.swing(A, reach=40, on=glance); yield from wait(1)
    C.dir = 'left'; c.go(after(C)); yield from fire.fly(me.x + 5, me.y, 14, 10, 13); me.hurt(C, 14); c.stop, c.jolt = 5, 5; c.burst('ember', me.x, me.y, 13, 20, 2.8, lift=1.6, life=24); c.go(burning(34)); me.act = 'idle'
    B.set('catch', 'left'); c.go(delay(10, laugh(C, 26))); c.go(delay(4, laugh(A, 26))); yield from fire.fly(B.x - 13, B.y, 13, 14, 22); yield from fumble(B)
    # 1, from the side: a feint, you roll at nothing; then it is thrown behind you, and he who has it plays with it too long
    B.dir = 'left'; me.dir = 'right'; yield from hold(B, 1); c.go(delay(8, me.roll('down', 22))); yield from pull(B, 7, 3); fire.off = (9, -16); yield from wait(7); c.go(laugh(C, 14)); fire.off = (0, 0); B.pose = 'wind'; yield from hold(B, 2)
    yield from toss(B, A, 12, 18); me.dir = 'right'; c.go(hold(A, 9, 'left', 4)); yield from me.run(60, 88, 2.4); me.dir = 'right'; A.dir = 'left'; c.go(pull_only(A, 8)); yield
    yield from me.swing(A, reach=40, on=lambda q: [c.hit(q.x - 8, q.y + 1, 18, 0, False, 8, 1), c_at.__setitem__(slice(None), (q.x, q.y)), c.go(burst(q, 12, -2, 'left'))]); yield from wait(10)
    # 2, from below: the two others over your head; then down at you, and back up
    c.go(onto(C, 128, 80)); c.go(delay(2, under())); yield from wait(2); yield from until(lambda: fire.by is C); yield from hold(C, 3, 'left'); c.go(delay(16, skip(C, 128, 107, look='up'))); yield from toss(C, B, 10, 14)
    yield from hold(B, 2, 'down', 3); yield from until(lambda: me.act == 'idle'); me.dir = 'up'; yield from pull(B, 11, 6); c.go(after(B, 12)); c.go(delay(5, me.swing())); yield from fire.fly(me.x, me.y - 6, 26, 8); cutback(); B.set('catch', 'down'); yield
    yield from fire.fly(B.x, B.y, 28, 6); c_at[:] = B.x, B.y; c.go(burst(B, 4, 0, 'down')); c.go(delay(5, me.run(135, 52, 2.6))); yield from wait(9)
    # 3, from above: the last of them turns his back on you while it is in the air; cut, and he cuts back, and cut again
    yield from spill(C, 12, 24); c.go(hold(C, 30, 'up')); yield from until(lambda: me.act == 'idle'); me.dir = 'down'
    C.dir = 'up'; C.set('hit'); c.go(fire.fly(C.x, C.y, 31, 20, 15)); yield from wait(3); C.pose = 'taunt'
    for i in range(14): C.lift = (0, 2, 3, 1)[i // 2 % 4]; yield
    C.lift = 0; C.pose = 'catch'; yield from wait(3); caught(C); yield from pull(C, 9, 5); c.go(delay(4, me.swing())); yield from fire.fly(me.x - 1, me.y + 9, 8, 7); cutback(); C.pose = 'catch'; yield
    yield from fire.fly(C.x, C.y, 29, 7); c.hit(C.x, C.y, 28, 270, True, 8, 2); C.pose = 'hit'; yield from wait(1); c.go(delay(3, me.swing())); yield from fire.fly(me.x - 1, me.y + 9, 8, 7); cutback(); C.pose = 'catch'; yield
    yield from fire.fly(C.x, C.y, 28, 5); c_at[:] = C.x, C.y; c.go(burst(C, 0, -1, 'up', 7)); yield from wait(2)
    # the end: one coal is left; nobody wants it, and it grows
    fire.x, fire.y, fire.up, fire.kind, fire.hide = C.x, C.y, 26, 'coal', False; yield from fire.fly(127, 94, 0, 9, 18); yield from wait(2); C.tint = SINGED; yield from skip(C, 138, 95, far=16)
    fire.by = C; C.set('offer', 'left'); fire.off = (14, -20); yield from wait(5); fire.kind = 'fire'; c.burst('ember', C.x - 14, C.y, 14, 10, 1.6, lift=1.2, life=16); fire.off = (15, -15); c.go(round_())
    A.dir = 'right'; yield from skip(C, 122, 88, 'offer', look='left', n=5); yield from no(A, 'right', 2); C.dir = 'right'; yield from skip(C, 142, 84, 'offer', look='right', n=5); c.go(me.run(131, 109, 2)); yield from no(B, 'left', 2)
    fire.big = True; fire.off = (0, 0); C.set('scream', 'down'); c.go(slide(C, 130, 85)); c.burst('ember', C.x, C.y, 36, 18, 2.4, lift=1.4, life=20); c.jolt = 2; me.dir = 'up'
    for i in range(8): C.lift = (0, 3, 4, 2)[i // 2 % 4]; C.dir = 'down'; yield
    C.lift = 0; hit = []; c.go(last(hit)); yield from until(lambda: hit); yield
    for i in range(9): fire.off = ((3, 2), (-3, 1), (0, 3))[i // 3]; C.lean = 0; yield                # it slips
    yield from fire.fly(C.x, C.y + 1, 8, 4, 3); yield from boom()
def round_(): yield from me.run(146, 70, 2.4); yield from me.run(146, 107, 2.4)
def pull_only(q, n): fire.by = q; q.set('wind'); q.aim = -.14; yield from q.pose_for('wind', n, 5); q.aim = 0
def onto(q, x, y): yield from skip(q, x, y, far=14, n=5); yield from spill(q, 10)
def under(): yield from me.run(84, 104, 3); yield from me.run(168, 103, 3)
def last(hit): yield from me.swing(C, reach=40, on=lambda q: [hit.append(1), setattr(q, 'flash', 2), c.hit(q.x, q.y + 1, 12, 270, False, 14, 4)]); yield from me.roll('right', 44); me.dir = 'left'
def bare(p):                                    # a piece over the scorched ground casts no green shadow
    put = lambda sc, *a, **k: sc.put(*a, **{**k, 'shadow': False}); return lambda sc: Piece.draw(p, type('Bare', (), {'put': lambda _, *a, **k: put(sc, *a, **k)})())
def slide(q, x, y):
    for i in range(8): q.x += (x - q.x) * .3; q.y += (y - q.y) * .3; yield
shut = [False]
def soot(q, shut, flip):                         # burnt black where he was; only the eyes are left white
    eye = lambda x, y, v: v == 'W' and abs(x) < 6 and -15 - (q is F['scream_d']) * 4 < y < -8; px = {(x, y): ('k' if shut else 'W') if eye(x, y, v) else dict(w='k', n='k', r='n', b='n', o='w', s='w', u='w', W='u').get(v, v) for (x, y), v in q.px.items()}
    return Cell(px).flip() if flip else Cell(px)
def boom():
    x, y = C.x, C.y; fire.hide = True; [q.sg.smash() for q in I]; c.stop, c.flash, c.jolt = 7, 3, 10; t0 = c.t; big = Cell({(i, j): 'w' if (i / 44) ** 2 + (j / 13) ** 2 < .5 else 'n' for i in range(-70, 71) for j in range(-22, 23) if (i / 56) ** 2 + (j / 16) ** 2 < 1 + .16 * math.sin(math.atan2(j * 2.5, i) * 9)})
    c.floor(big, x, y); c.burst('ember', x, y, 10, 60, 5, lift=2.6, life=36, streak=7); c.burst('spark', x, y, 10, 26, 6, lift=1.8, life=20); c.thud(x, y, 2.2)
    def blaze(sc, t):
        k = t - t0
        if k > 15: return
        px = {}
        for i, (a, b, z) in enumerate(((0, 0, 1.7), (-17, 3, 1.1), (17, 4, 1.2), (A.x - x, A.y - y + 3, 1.2), (B.x - x, B.y - y + 3, 1.2), (-31, 5, .7), (30, -6, 1), (-9, 8, .9), (8, 9, .8), (-52, 3, .5), (50, -9, .6))):
            if i // 3 <= k < 16 - i // 2:
                z *= min(1, .6 + k * .2) * (1 if k < 8 else 1 - (k - 8) * .1)
                for (u, v), t_ in squash(F[f'fx_big{(t // 2 + i) % 4 + 1}'], z, z * 1.15).px.items(): p = (u + round(a), v + round(b - 9 * z)); px[p] = max(px.get(p, 'k'), t_, key='krosW'.index)
        sc.put(Cell(px, True), x, y + 8, shadow=False, z=6)
        sc.flat(Cell(ring(12 + k * 7, 's' if k < 6 else 'o', .42), True), x, y)
    c.each.append(blaze)
    for q, p in ((A, 'burnt'), (B, 'burnt'), (C, 'scream')): q.set(p, 'down'); q.tint = None; q.shadow = False; q.cell = lambda q=q: soot(F[f'{q.pose}_d'], shut[0], q is B)
    yield from wait(12); [c.rise_('smoke', q.x, q.y + 1, 26, 6, 9, .8, 26, shape='chip') for q in I]
    for i in range(11):                         # three of soot; they look, they blink
        shut[0] = i in (5, 6); yield
    for q in (A, B, C):
        was = len(c.pieces); heap(c, q, 14, 40); [setattr(p, 'draw', bare(p)) for p in c.pieces[was:]]; mine = c.pieces[was:]; c.burst('ash', q.x, q.y, 14, 12, 1.4, lift=1, life=26, shape='chip', glow=False); c.go(delay(15, rest(q, mine))); yield from wait(3)
    yield from me.stand(max(0, 529 - len(c.sc.frames)))
def rest(q, mine): c.pieces[:] = [p for p in c.pieces if p not in mine]; c.burst('ash', q.x, q.y, 3, 10, 1.3, lift=.9, life=16, shape='chip', glow=False); c.floor(F['fx_ash'], q.x, q.y); c.dust(q.x, q.y, 5); yield; c.go(embers(q))
def embers(q):
    for i in range(12): c.rise_('ember', q.x, q.y, 6, 1, 6, .6, 22, shape='dot') if i % 4 == 0 else None; yield
c.run(*[idle(q, k) for k, q in enumerate(I)], play(), n=530); c.save(__file__); sheet(__file__, F)
