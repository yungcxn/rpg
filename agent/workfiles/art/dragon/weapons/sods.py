# sods.py: chapter 3, the whirlwind, round 4, its ground weapon (two clubs). what it is made of: sods_look.py; plan: scratch/dragon/weapons/sods/plan.txt
from sods_scenes import *
import arena
arena.Each.blue = None                              # earth, grass and bone keep their colours; the fire in his bones is blue by hand
def bare(L): c, me, k = set_up(L, 20); me.hidden = True; me.steps_ = False; return c, me, k
def done(c, g, n): c.run(g, n=n); c.sc._close(); return c.sc.frames[:n]
def shape_sheet(L):
    c, me, k = bare(L)
    def g(): strip.say("one blow of a club"); yield from wait(3); Slab(c, k, 60, 84, 118, 14, L, rx=48, ry=13); yield from wait(4); Slab(c, k, 90, 84, -58, 6, L, rx=84, ry=13); yield from wait(18); Dent(c, k, 150, 104); yield from wait(30)
    return done(c, g(), 60)
def shape_funnel(L):
    c, me, k = bare(L); T = [Prop(c, k, n, x, y) for n, x, y in (('bush', 136, 76), ('fence', 48, 92), ('tree', 160, 80), ('rock', 70, 96))[:1 + L]]
    def g():
        yield from wait(3); w = Funnel(c, k, 100, 88, L); [setattr(q, 'w', w) for q in T]
        for i in range(56): [q.torn(w, r, kk, v, tl) for q, at, r, kk, v, tl in zip(T, (12, 18, 24, 15), (2.1, 2.4, 2.5, 1.9), (.4, .3, .45, .15), (.13, .1, .08, .16), (8, -10, 9, 5)) if at == i]; yield
        w.goal = 0; yield from wait(20)
    return done(c, g(), 80)
def shape_surge(L):
    c, me, k = bare(L); T = [Prop(c, k, n, x, y) for n, x, y in (('bush', 40, 76), ('fence', 30, 92), ('tree', 50, 80))[:L]]; A = Foe(c, 130, 90)
    def g():
        yield from wait(3)
        for q in T: q.state = 'in'; c.each.remove(q.draw); q.c_ = q.x, q.y, 20
        Surge(c, k, 52, 88, L, load=T); yield from wait(56)
    return done(c, g(), 60)
SCENES = dict(light=light, held=held, heavy=heavy, big=big, fight=fight, rule=rule, shape_surge=shape_surge, shape_sheet=shape_sheet, shape_funnel=shape_funnel)
LEVELS = dict(big=(2,), fight=(3,), rule=(1,), shape_surge=(2,), shape_sheet=(1, 2, 3), shape_funnel=(2,))
