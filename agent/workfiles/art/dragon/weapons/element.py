# element.py: chapter 3, the whirlwind: twister.py's clips with another matter in the wind: a1 fire whirl, a2 the ground, b1 water, b2 ash, c1 thunder, c2 snow. weapon, poses, foes, hits, frames as they are
from arena import *
import element_swap as swap, twister_moves as TM, twister_play as TP, twister_ruff as TR
from element_fire import Fire
from element_ground import Ground
from element_water import Water
from element_ash import Ash
from element_thunder import Thunder
from element_snow import Snow
KITS = dict(fire=Fire, ground=Ground, water=Water, ash=Ash, thunder=Thunder, snow=Snow)
OF = dict(a1='fire', a2='ground', b1='water', b2='ash', c1='thunder', c2='snow'); BASE = {**TM.MOVES, **TP.PLAY, **TR.RUFF}
def bare(c): m = Dragon(c, 20, 82, 1); m.hidden = True; m.steps_ = False; return m
def done(c, g, n): c.run(g, n=n); c.sc._close(); return c.sc.frames[:n]
def whirl(L):                                   # it is born, stands, goes a way, ends
    c = TM.Stage(); bare(c); w = TM.Whirl(c, 74, 96, h=(46, 60, 74)[L - 1], r=(14, 19, 23)[L - 1], n=8); c.each.append(w.draw)
    def g():
        yield from wait(50)
        for i in range(26): w.vx = 1.5 * math.sin(math.pi * (i + 1) / 27) + .4; yield
        w.vx = 0; yield from wait(12); yield from TM.fades(w, 16); yield from wait(30)
    return done(c, g(), 126)
def drill(L):
    c = TM.Stage(); me = bare(c); me.collar = (0, -20, 0, 16); me.brow = (-60, -60); me.x, me.y = 40, 90
    def g():
        w = TR.Bore(c, me, (84, 98, 110)[L - 1], 17 + 2 * L, 8, 'wind', 1, 2.4, 10); w.size = .4; yield from wait(56); yield from TR.ebbs(w, 10); yield from wait(34)
    return done(c, g(), 100)
def ring(L):                                    # the bands round the place where he stands, one for each blow; then the tall eye
    c = TM.Stage(); me = bare(c); me.x = 100; w = TM.Ring(c, 100, 90, 34, 0); c.each.append(w.draw)
    def g():
        for i in range(L): w.goal = i + 1; yield from wait(40 // L + 6)
        w.goal = 0; e = TM.Storm(c, 100, 90, (80, 92, 98)[L - 1], (44, 47, 50)[L - 1], 13); e.foot = False; e.leaning = .04; e.size = .3; c.each.append(e.draw); yield from wait(46)
        yield from TM.fades(e, 12); yield from wait(26)
    return done(c, g(), 146)
def clip(fn, el):
    def f(L): Each.blue = None if el == 'ash' else BLUE; return swap.run(fn, L, KITS[el](L))      # ash stays black and grey violet, his leather brown: element_ash.py burns blue by its own letters
    return f
SCENES = {f'shape_{e}': clip(f, e) for e, f in (('fire', whirl), ('ground', whirl), ('water', drill), ('ash', drill), ('thunder', ring), ('snow', ring)) if e in KITS}
SCENES.update({f'{n[:-1]}{v}': clip(BASE[n], OF[v]) for v in OF for n in BASE if n.endswith('_' + v[0]) and not n.startswith('arms')}); LEVELS = {n: (2,) if n.startswith('big') else (3,) for n in SCENES if n[:3] in ('big', 'fig')}
