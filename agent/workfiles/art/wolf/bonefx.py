"""bonefx.py: what the bone and its grave leave, out of the picked clips' own drawing (bone.py burst_, mark, wall, quake, thrust_, chips, wisp, snapped, mend; scene.py slashmark), as clawfx.py's sheet:
bonefx_<level>.png, .txt; tight.py bonefx_1 bonefx_2 bonefx_3 after it. throw, cut, thru, crush: a blow where it lands, blunt, chipped, sharp, shut; slash, thrust: the cut on a body, the spike's light out of its back;
dents<n>: the ground where the point broke, where he landed, where the arm fell; crown: clods thrown up there; wall: earth along the arm; point: the broken point stands in the turf and sinks; bit<n>: what flies off it, turning, lie<n>:
that on the ground; whirl: torn air round the bone as he throws it up; level 3: wisp<n>, mote<n>: cold light that lets go; furrow<n>: what the spine's end draws"""
from game import *
import types, clawfx, bone as B
from clawfx import tape, shots, gone
QUIET = lambda *a, **k: None
WAYS = dict(right=0, down=90, up=-90); KINDS = ((('sliver', 'Wsou'),), (('drop', 'rrw'), ('tooth', 'Wse')), (('sliver', 'Wyyb'),))
WISP = B.wisp; B.chips = B.wisp = QUIET                             # those are bodies of their own here
def laid_(px, f): return px if f == 'right' else {(y, round(x * .75) * (1 if f == 'down' else -1)): v for (x, y), v in px.items()}      # what lies along his line, for the way he looks
def bit(kind, ramp, n, t, lie=0):                    # bone.py Fly.draw, t frames in the air, lie on the ground
    q = B.FLY[kind][(n + t // 3) % 4]; p = {a: ramp[min(len(ramp) - 1, t // 9 + (i > 1))] for i, a in enumerate(q)} if lie < 4 else {a: ramp[-1] for a in q[:2]}
    if lie: p = {(a, b // 2): v for (a, b), v in p.items()}
    return B.rim(p, 'w' if ramp[-1] != 'b' else 'n') if lie < 4 else p
def whirl(l, f):                                     # mend, only the torn air of it, round his feet
    c = Stage(176, 100); me = B.Beast(c, 60, 62, l, f); got = {}; old = B.streak_
    def note(c_, l_, x, y, up, a, r):
        t, shot = tape(); old(t, l_, x - 60, y - 62 - up, 0, a, r); [got.setdefault(n + k, {}).update(shot(k)) for k in range(5)]
    B.streak_ = note; me.st = 3; me.az, me.el = (B.AZ0[l - 1] if f == 'right' else 64), B.EL0[l - 1]; n = 0
    for _ in B.mend(me): me.tick(); c.t += 1; n += 1
    B.streak_ = old; return [(got.get(i, {}), 2) for i in range(max(got) + 1)]
def wall(l, f):
    random.seed(30); c, shot = tape(); R = (49, 59, 66)[l - 1]; high = (9, 12, 15)[l - 1]
    B.wall(c, l, 8, R * 1.05, 0 if f != 'right' else -4, high); fr = shots(c, shot, 18)
    if f == 'right': return fr
    g = 1 if f == 'down' else -1; return [({(s * (6 + round(x / 14 - y * .8)), round(x * .75) * g): v for (x, y), v in px.items() for s in (-1, 1)}, t) for px, t in fr]      # it lies along his line: the earth goes out to both sides of it
def rows(l):
    foe = types.SimpleNamespace(x=0, y=-2, high=0, lift=0, big=False)
    for n, way, size in (('throw', -25, 1), ('cut', 0, 1), ('thru', 0, 1.25)):
        for f, a in WAYS.items(): random.seed(10); c, shot = tape(); B.burst_(c, l, 0, -4, 0, a + (way if f == 'right' else 0), size); yield n, f, shots(c, shot, 6)
    random.seed(11); c, shot = tape(); B.burst_(c, l, 0, -4, 0, -90, 1.3); yield 'crush', 'right', shots(c, shot, 6)
    c, shot = tape(); B.slashmark(c, foe, 24, 13); yield 'slash', 'right', shots(c, shot, 5)
    foe.y = -3; c, shot = tape(); B.thrust_(c, l, foe, 1); fr = shots(c, shot, 6); foe.y = -2
    for f in WAYS: yield 'thrust', f, [(laid_(px, f), t) for px, t in fr]
    for i, size in enumerate((.8, 1, .8 + .15 * l)):
        random.seed(20 + i); c, shot = tape(); B.mark(c, l, 0, 0, 1, size); px = shot(0)
        for f in WAYS: yield f'dents{i}', f, gone(laid_(px, f), 20 + i)
    keep = B.mark; B.mark = QUIET; random.seed(31); c, shot = tape(); c.me = types.SimpleNamespace(f=1); c.thud = QUIET; B.quake(c, l, 0, 0, .8 + .15 * l, False); B.mark = keep; yield 'crown', 'right', shots(c, shot, 10)
    for f in WAYS: yield 'wall', f, wall(l, f)
    for f, (x, y) in dict(right=(-5, -11), down=(1.5, -12), up=(-1.5, -9.5)).items():
        q = {k: v[0] for k, v in B.splat([((0, 2, 0), (x, y, 0), 1.9, .4 if l < 3 else .5, B.RB[l - 1]['b'], 0)]).items() if k[1] <= 0}
        yield 'point', f, [(q, 46)] + [({(a, b + s): v for (a, b), v in q.items() if b + s <= 0}, 4) for s in range(1, 12)]
    for i in range(4): kind, ramp = KINDS[l - 1][i % len(KINDS[l - 1])]; yield f'bit{i}', 'right', [(bit(kind, ramp, i, 3 * j), 6) for j in range(12)]; yield f'lie{i}', 'right', [(bit(kind, ramp, i, 27, 1), 6), (bit(kind, ramp, i, 27, 5), 8)]
    if l < 3:
        for f in WAYS: yield 'whirl', f, whirl(l, f)
        return
    for n, size, life in (('wisp', 1.1, 20), ('mote', .7, 18)):
        for i in range(3): random.seed(50 + i); c, shot = tape(); WISP(c, 0, 0, 0, 0, life, size, vu=0); yield f'{n}{i}', 'right', shots(c, shot, life)
    for i in range(3):
        px = {(a, b): v for a in range(-26, 27) for b in range(-7, 8) if (v := B.furrows(60 + i, 1, .5, ((0, (-2, .5, 2)[i], -9, 9, 1.5),), 'nbg')(a, b))}
        for f in WAYS: yield f'furrow{i}', f, gone(laid_(px, f), i)
if __name__ == '__main__': [clawfx.sheet(l, rows, 'bonefx') for l in (1, 2, 3)]
