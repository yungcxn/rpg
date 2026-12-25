# ring_moves.py: the werewolf's own moves with the Ring for game.py (pack.py a). he wears nothing: idle, walk, run and the rest are base_moves.py's pictures. the pack: hound_moves.py
from game import *
import pack as K, base_moves as base
from pack import W1, S1, E1, W2, S2, E2, W3, S3, E3, FLAT, BARK, BARKW, SHOVE
NAMES = ('light1', 'light1_end', 'light2', 'light2_end', 'light3', 'light3_end', 'shove_in', 'shove', 'shove_end', 'bark', 'flat', 'flat_end', 'join_in', 'join', 'out', 'out_end')
class Him(Wolf):
    def __init__(s, c, x, y, level, dir): super().__init__(c, x, y, level, dir); s.tone = K.CLAWS[level]; s.thick = (.9, 1.15, 1.45)[level - 1]; s.long = (3, 5, 7)[level - 1]
    floor = property(lambda s: 30 if s.dir == 'down' else 4)
    def ribbons(s, h, n=4, claws=3): return along_blow(s, h, n, lambda h: Wolf.ribbons(s, h, n, claws))
    def both(s, h, T, i):                            # the leap out of the ring, from the front or behind: both paws tear on as he flies, three streaks a paw run back past his flanks, bowed out, thin at the old end. as ribbons they were two sticks
        l = s.level; back = -1 if s.dir == 'down' else 1; X, Y = T[-1][i][0] + T[-1][0] - s.x, T[-1][i][1] + s.lift - T[-1][2]; side = 1 if X > 0 else -1; late = s.c.t - T[-1][6]; flown = abs(T[-1][1] - T[0][1]); L = min(flown * 1.3, 20 + 5 * l); o_ = {}
        if L < 9: return {}
        for j in range(3):
            n = L * (.8, 1, .72)[j]; old = late * .3
            for z in range(41):
                m = z / 40                           # 0 at the claw, 1 at the old end
                if m < old: continue
                w = (.5 + .2 * l) * min(1, .45 + m * 4) * (1 - m) ** .6; x = X + side * (j * (3.2 + .4 * l) - 1 + (3 + l) * L / (20 + 5 * l) * math.sin(math.pi * .62 * m)); y = Y + 2 + back * (n * m + j * 2.2)
                for u in range(math.floor(x - w), math.ceil(x + w) + 1):
                    for v in range(math.floor(y - w), math.ceil(y + w) + 1):
                        if math.hypot(u - x, v - y) <= max(.55, w): o_.setdefault((u, v), s.tone[0 if m < .35 else 1 if m < .7 else 2])
        return {q: c for q, c in o_.items() if q[1] <= s.floor + s.lift}
def film(level, f, *parts):
    ends = []; n = [0]
    def s(me):
        for p in parts:
            for _ in p(me): n[0] += 1; yield
            ends.append(n[0])
    fr = filmed(Him, level, s, f, lambda me: None); a = [0, *ends]; return [fr[i:j] for i, j in zip(a, a[1:])]
def end(n): return lambda me: me.settle(n)
def one_(me): yield from me.play(Key(W1, 6, -2)); yield from me.play(Key(S1, 2, 7, 'line', 'r')); yield from me.play(Key(E1, 2, 2, 'out', 'r'), Key(E1, 4))
def two(me): yield from me.play(Key(W2, 6, -1)); yield from me.play(Key(S2, 2, 7, 'line', 'l')); yield from me.play(Key(E2, 2, 1, 'out', 'l'), Key(E2, 4))
def three(me): yield from me.play(Key(W3, 7, -4, 'both')); yield from me.play(Key(S3, 3, 18, 'line', lift=2)); yield from me.play(Key(E3, 3, 3, 'out', lift=0), Key(E3, 4, 1))
def shove_in(me): yield from me.play(Key(W3, 6, -2, 'both')); yield from me.play(Key(Pose(**{**RUN[5], **SHOVE}), 2, 2, 'line'))
def shove_end(me): me.p = Pose(**{**RUN[0], **SHOVE}); yield from me.play(Key(S3, 3, 5), Key(E3, 5, 1)); yield from me.settle(6)
def bark(me): yield from me.play(Key(BARKW, 4, 0, 'both'), Key(BARK, 4, 0, 'snap')); yield from me.play(Key(BARK, 4))
def flat(me): yield from me.play(Key(FLAT, 4, 0, 'into')); yield from me.play(Key(FLAT, 4))
def join_in(me): yield from me.play(Key(BARKW, 5, -1, 'both')); yield from me.play(Key(BOUND, 3, 0, lift=5))
FAR = dict(right=80, down=52, up=52)                 # clean through the ring, side to side
def out(me): far = FAR[me.dir]; yield from me.play(Key(W3, 4, -3, 'both')); yield from me.play(Key(BOUND, 2, far * .2, 'line', lift=7), Key(P(BOUND, rh=(3, 18, 11), lh=(3, 18, 5), jaw=1), 5, far * .62, 'line', 'rl', lift=7), Key(LANDED, 2, far * .18, lift=0))
def out_end(me): yield from me.play(Key(E3, 4, 2)); yield from me.settle(8)
RUNS = [(('light1', 'light1_end'), (one_, end(5))), (('light2', 'light2_end'), (two, end(5))), (('light3', 'light3_end'), (three, end(6))), (('shove_in',), (shove_in,)), (('shove_end',), (shove_end,)),
    (('bark', 'flat', 'flat_end'), (bark, flat, end(8))), (('join_in',), (join_in,)), (('out', 'out_end'), (out, out_end))]
HIT = dict(light1=7, light2=7, light3=9, bark=5, out=8)
def held(level, f, hold):                            # the base's gallop with what he holds over it
    return base.gait([dict(g, **hold) for g in RUN], base.LEAPS, f, level, True, (.15,))
@functools.lru_cache(maxsize=None)
def ran(i, level, f): names, parts = RUNS[i]; random.seed(5); return dict(zip(names, film(level, f, *parts)))
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    if name == 'shove': return held(level, f, SHOVE)
    if name == 'join': return held(level, f, dict(mane=1.5, jaw=.4))
    fr = next(ran(i, level, f)[name] for i, (names, _) in enumerate(RUNS) if name in names)
    if name in HIT: fr[HIT[name]].hit = name
    return fr
def prove():                                         # against the picked blows' own scripts, no foe before him, facing right
    c0 = lambda l: K.field(l, 60, 60, 0)
    for l in (1, 2, 3):
        for names, fn in ((('light1', 'light1_end'), K.a_one), (('light2', 'light2_end'), K.a_two), (('light3', 'light3_end'), K.a_three)):
            c, me = c0(l); off = []; mine = [k for n in names for k in moves(n, 'right', l)]
            for k, _ in zip(mine, fn(c, me)): me.tick(); live = me.cell().px; px, _ = one((*k.key('right', l)[:2], k.pose, k.breath, k.cl, k.kit)); off.append(sum(live.get(a) != px.get(a) for a in {*live, *px})); c.t += 1
            print(names[0], l, len(off), 'frames, worst', max(off))
