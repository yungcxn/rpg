# plough_px.py: pictures of the plough on its rope out of its moves, to port plough.py plough_px and Plough.draw in the dress of ploughwheat.py, and furrow.py Share.traces and strap against:
# python3 plough_px.py [all]: src/game/art/form/zombie/test_ploughshare.txt. a line, all px of the world:
# <level> <frame> <streaks> <him x> <y> <1: he looks right or left> <-1: left> : <x> <y> <yaw> <pitch> <lift> <sunk> <live> (now, then the frames before it, the oldest last) : <sag of each rope> : <its frame's rope, 7 numbers> : <x,y,letter> ..
import math, os, pickle, random, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import plough as K
from furrow import *
from game import GAME
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 5)
film_ = {(n, f): [(k[3], k[6][1]) for k in fr] for n, f, fr in pickle.load(open(f'{GAME}/plough_1.pkl', 'rb'))}; out = []
class Rec:
    def __init__(s): s.px = {}
    def put(s, c, x, y, lift=0, flip=False, shadow=True, z=0): s.px.update({(a + round(x), b + round(y) - round(lift)): v for (a, b), v in c.px.items()})
    def flat(s, c, x, y): pass
class He:
    lift = 0; p = K.REST; side_ = 'right'; f = property(lambda s: -1 if s.dir == 'left' else 1)
    def world(s, q): return s.x + q[0], s.y, -q[1]
class Kept(Share):                                   # what each rope hangs through as it is drawn
    def __setattr__(s, n, v): n == 'sag' and s.__dict__.setdefault('sags', []).append(v); s.__dict__[n] = v
for L in (1, 2, 3):
    for d in ('right', 'left', 'down', 'up'):
        random.seed(5); c = K.Ground(176, 112); me = He(); me.c, me.level, me.dir, me.x, me.y = c, L, d, 88., 60.; c.me = me; pl = Kept(me); u, v = WAYS[d]; pl.R = 50; pl.x, pl.y, pl.yaw = 88. - 50 * u, 60. - 50 * v * D, math.degrees(math.atan2(v, u)); c.t = 0; c.scripts = []; was = []; s_ = 'right' if u else d
        def run(name, fx=None, turn=None):
            for i, (go, line) in enumerate(film_[name, s_]):
                w = WAYS[me.dir if name != 'about' else d]; me.x += go * w[0]; me.y += go * w[1]; fx and next(fx, None); pl.line = line
                if turn and i == 5: me.dir = turn
                for g in list(c.scripts):
                    try: next(g)
                    except StopIteration: c.scripts.remove(g)
                for r in c.rows: r.step()
                r = Rec(); pl.sags = []; streaks = pl.streak; pl.draw(r, c.t); was.insert(0, ' '.join(f'{q:.8g}' for q in (pl.x, pl.y, pl.yaw, pl.pitch, pl.lift, pl.sunk, pl.live))); del was[4:]
                out.append(f'{L} {c.t} {streaks} {me.x:.8g} {me.y:.8g} {1 if me.dir in ("right", "left") else 0} {-1 if me.dir == "left" else 1} : ' + ' '.join(was) + ' : ' + ' '.join(f'{q:.8g}' for q in pl.sags) + ' : ' + ' '.join(line.split()[1:]) + ' : ' + ' '.join(f'{a},{b},{q}' for (a, b), q in sorted(r.px.items(), key=lambda q: (q[0][1], q[0][0]))))
                c.t += 1; c.bits.clear(); c.puffs.clear()
        run('walk'); run('light', yank(me, pl)); on = [1]; fx = pull(me, pl, until=lambda: not on[0]); run('pull1', fx); me._at = me.x, me.y; run('pull', fx); on[0] = 0; next(fx, None); run('pull2'); run('stamp', stamp(me, pl)); n = max(2, L); run(f'haul{n}', haul(me, pl, n)); run('burst', burst(me, pl, n)); run('about', swing(me, pl), dict(right='left', left='right', down='up', up='down')[d]); run('walk')
n = len(out); keep = out if 'all' in sys.argv else [q for i, q in enumerate(out) if i % 29 == 9]
p = os.path.join(ROOT, 'src/game/art/form/zombie/test_ploughshare.txt'); open(p, 'w').write('\n'.join(keep) + '\n'); print(n, len(keep), 'lines', os.path.getsize(p) // 1024, 'KB')
