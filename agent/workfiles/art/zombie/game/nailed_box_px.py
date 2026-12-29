# nailed_box_px.py: the box's arms, the threads behind a hand and its chain out of the moves of jaws.py, to port boxjaw.py Limb.px, whip and jaws.py Share.chain against:
# python3 nailed_box_px.py [all]: src/game/art/form/zombie/test_nailed_box.txt. a line, all px of the world:
# <level> <frame> <1: seen from behind> <-1: it opens left> <box x> <y> <jump> <tilt> <chain x> <y> <x> <y> : <nth> <tip x> <y> <open> <bow> <where its hand was, 4 frames at most, x y ..> , .. : <x,y,letter> ..
import os, random, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import jaws as Q, scene
from jaws import *
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 5); out = []; n8 = lambda *v: ' '.join(f'{q:.8g}' for q in v)
class Pen:
    def __init__(s): s.px = {}
    def flat(s, c, x, y): pass
    def put(s, c, x, y, lift=0, flip=False, shadow=True, z=0): z in (0, -.2, .15, .2) or s.px.update({(a + round(x), b + round(y) - round(lift)): v for (a, b), v in c.px.items()})
class He:
    lift = 0; f = property(lambda s: -1 if s.dir == 'left' else 1); side_ = property(lambda s: 'right' if s.dir in ('left', 'right') else s.dir)
    def world(s, q): return s.x + s.f * q[0], s.y, -q[1]
    def hand(s, n): return (0, -2) if s.side_ == 'right' else (-5, -2)
for L in (1, 2, 3):
    for d in ('right', 'left', 'down', 'up'):
        random.seed(5); c = scene.Stage(176, 112); c.scripts = []; me = He(); me.c, me.level, me.dir, me.x, me.y = c, L, d, 88., 60.; c.me = me; b = Share(c, me); wx, wy = WAYS[d]
        def foe(a, e, big=False): return scene.Foe(c, me.x + wx * a + (e if wy else 0), me.y + wy * a * .7 + (e if wx else 0), big, dir='left' if wx > 0 else 'right')
        def run(fx):
            for _ in fx:
                for g in list(c.scripts):
                    try: next(g)
                    except StopIteration: c.scripts.remove(g)
                for a in list(c.acts): a.tick()
                c.bits.clear(); c.puffs.clear(); c.pieces.clear(); r = Pen(); w = b.what; b.what = None; b.draw(r); b.what = w
                p = me.world(me.hand(0)); q = (b.x + b.f * (SIZE[L][1] - 1), b.y, SIZE[L][0] * .55); arms = sorted((q for q in b.limbs if q.out), key=lambda q: -abs(q.tip[0] - b.x) - abs(q.tip[1] - b.y))
                out.append(f'{L} {c.t} {int(d == "up")} {b.f} {n8(b.x, b.y, b.jump, b.tilt, p[0], p[1] - p[2], q[0], q[1] - q[2])} : ' + ' , '.join(f'{a.n} {n8(*a.tip, a.open_)} {a.bow} {n8(*(v for t in a.last for v in t))}' for a in arms) + ' : ' + ' '.join(f'{x},{y},{v}' for (x, y), v in sorted(r.px.items(), key=lambda q: (q[0][1], q[0][0])))); c.t += 1
        for a, e in ((38, -8), (45, 10), (50, -4), (52, 14)): foe(a, e)
        run(light(me, b)); [setattr(f, 'hidden', True) for f in c.foes]; run(light(me, b)); f = foe(44, 2); run(fetch(me, b, f)); run(bite(b, f, BITES[L]))
        def go():
            for i in range(20): me.x += wx; me.y += wy * D; yield
        run(go()); run(spit(me, b, f, FEAR[L])); f.hidden = True; f = foe(56, 0, True); run(grab(me, b, f))
busy = [q for q in out if q.split(' : ')[1].strip()]; keep = out if 'all' in sys.argv else busy[7::23] + [q for q in out if q not in busy][5::90]
p = os.path.join(ROOT, 'src/game/art/form/zombie/test_nailed_box.txt'); open(p, 'w').write('\n'.join(keep) + '\n'); print(len(out), len(busy), len(keep), 'lines', os.path.getsize(p) // 1024, 'KB')
