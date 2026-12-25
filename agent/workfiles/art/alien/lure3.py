# lure3.py: the Lure, He Calls Them Home (set a of lure.py), as the user asked 2026-12-25: a lamp goes out as it comes home, its light runs over the grass and burns who
# stands in the way ("exactly the back route visuals and hit should also occur when placing the eyes"). the beast is not touched. the coat's three new releases build on
# this: tide.py, lastone.py, walks.py
import moves, keys, lure as base
from lure import *
LOW = P(sink=5, lean=.24, head=(2, 2), tilt=8, near=(14, -3), far=(12, -7), feet=((-7, 0), (6, 0)))      # his hand goes to the grass, off it the light runs
class From:
    """the stage as stream() sees it, its beginning another place than he"""
    def __init__(s, c, x, y): s.c = c; s.me = lambda: 0; s.me.x, s.me.y = x, y
    def __getattr__(s, n): return getattr(s.c, n)
def scorch(c, o, f):                                 # the hit of the way home, away from him; the fire goes out by itself
    l = c.lu.l; sting(c, o, .9 * f, up=1.2, stun=22, plain=True); o.flash = 3; o.call = o.way = None; c.jolt = max(c.jolt, 2)
    if o.big: return
    n = o.lit_ = c.t; o.burn = l
    def dies():                                      # a tongue after the other
        yield from wait(26)
        while o.lit_ == n and o.burn and not o.doom: o.burn -= 1; yield from wait(11)
    c.go(dies())
def send(c, L, x, n=8, up=19, y=None, vx=2.0, high=8, hit=True):      # the lamp rides the head of its light over the grass, burns, rises where it stays
    me = c.me; y = me.y + 1 if y is None else y; f = 1 if x >= L.x else -1; x0, y0 = (L.x, L.y) if L.out else (me.x + 7 * f, me.y); u0 = L.up; L.out = True; L.want = 1; met = set(); n = max(n, round(math.hypot(x - x0, y - y0) / 7)); side = 1 if (y > y0) == (f > 0) else -1
    run = stream(From(c, x0, y0), x, y, n, side, (.85, 1, 1.15)[c.lu.l - 1], out=True)
    for i in range(n):
        next(run); k = EASE['into']((i + 1) / n) * .6 + (i + 1) / n * .4; L.x = lerp(x0, x, k); L.y = lerp(y0 + 1, y, k) + side * math.sin(k * math.pi) * 7 + math.sin(k * 11) * 2.2 * (1 - k); L.up = lerp(u0, 7, min(1, (i + 1) / 4)) if k < .8 else lerp(7, up * .7, (k - .8) / .2)
        for o in c.foes:
            if hit and o not in met and not o.hidden and not o.grip and abs(o.x - L.x) < 15 and abs(o.y - L.y) < 15: met.add(o); scorch(c, o, f)
        yield
    for _ in run: pass
    L.want = None
def call(c, L, x, line=None, key='light', y=None, n=8):
    keys.tap(key) if key else 0; keys.say(line) if line else 0; yield from c.me.play(Key(BACK, 5, how='both')); yield from both(c.me.play(Key(LOW, 3, 3, 'snap'), Key(LOW, 6)), send(c, L, x, n, y=y)); c.go(bob(c, L))
def spread(c, spots, line=None, gap=3):
    keys.tap('light'); keys.say(line) if line else 0; yield from c.me.play(Key(BACK, 5, how='both')); Q = c.lu.lamps[::-1][:len(spots)]
    for i in range(1, len(spots)): c.go(after(i * gap + 1, once(lambda: keys.tap('light'))))
    yield from both(c.me.play(Key(LOW, 3, 3, 'snap'), Key(LOW, 7 + gap * len(spots))), *(after(i * gap, send(c, L, x, 9, y=y)) for i, (L, (x, y)) in enumerate(zip(Q, spots)))); [c.go(bob(c, L)) for L in Q]; return Q
def home(c, Q, n=14, gap=2):                         # heavy held: the lights run home and shut round him, a skin each. press before, let after
    me = c.me
    def pull():
        for i, L in enumerate(Q): x, y = L.x, L.y; c.go(back(c, L, n, True)); yield from stream(c, x, y, n, 1 if i % 2 == 0 else -1, burns=True); keys.stage(i + 1); yield from wait(gap)
    yield from both(me.play(Key(OPEN, 6, how='both'), Key(GATHER, 9, how='both'), Key(GATHER, 3)), pull())
NEW = dict(send=send, call=call, spread=spread)
def anew(fn):                                        # a scene of lure.py with the light that runs out
    def f(level):
        was = {k: getattr(base, k) for k in NEW}; [setattr(base, k, v) for k, v in NEW.items()]
        try: return fn(level)
        finally: [setattr(base, k, v) for k, v in was.items()]
    return f
def light_two(level):                                # a_light at 2, the lamps come to rest behind whom they burnt
    c, me, lu = start(level, 40, 72, seed=4); L, L2 = lu.lamps; a, b, d = Prey(c, 88, 70, 'collie'), Prey(c, 132, 50, 'kite'), Prey(c, 82, 96, 'grazer')
    def go():
        a.nears(24, .6); b.nears(24, .5); d.nears(24, .6); yield from me.stand(4); yield from call(c, L, 122, 'each light burns its way out to its place', y=86); a.lured(L); d.lured(L); yield from rest(c, 4); yield from call(c, L2, 152, y=54); b.lured(L2); yield from rest(c); keys.say('they turn from him and walk to them'); yield from me.stand(26)
        keys.tap('light'); keys.say('third: one comes home through them'); yield from me.play(Key(CALL, 4)); yield from both(me.play(Key(BACK, 9, how='both')), send(c, L, me.x + 26, 9, 11, y=74)); c.go(back(c, L, 7)); yield from rest(c, 5)
        [o.lured(L2) for o in (a, d)]; keys.press('light'); keys.say('held: the stick moves the light, they follow'); yield from lead(c, L2, ((116, 52, 16), (122, 76, 18))); yield from me.play(Key(GATHER, 10, how='both')); keys.let('light'); keys.say('let go: it goes up in fire'); yield from me.play(Key(SHUT, 3, how='snap')); burstlight(c, L2, 27); yield from me.stand(1)
        yield from me.play(Key(SHUT, 7)); yield from both(back(c, L2), me.play(Key(CALL, 8))); yield from rest(c); yield from me.stand(16)
    return whole(c, go())
SCENES = {'light': anew(lambda l: light_two(l) if l == 2 else base.a_light(l)), **{n: anew(base.SCENES[f'a_{n}']) for n in ('heavy', 'big')}}
LEVELS = dict(big=(2,))
