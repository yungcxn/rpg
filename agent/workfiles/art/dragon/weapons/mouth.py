# mouth.py: chapter 5 of round 4, THE MAGMA: THE MOUTH. his melt behind his teeth stays (magma_look.py a); three new plays: a the boulder he drives, b the kick that throws him back, c what runs under the grass
# matter and actors: mouth_rock.py, mouth_kick.py, mouth_turf.py. the rules and numbers: agent/scratch/dragon/weapons/mouth/plan.txt
import molten
from magma_look import *
from magma import arms
from mouth_play import *
from mouth_fights import *
def shape_boulder(L):                               # spat, shut, knocked: from face to face on its way, it stands; broken
    c = bare(L)
    def g():
        yield from wait(3); r = spat(c, 40, 82, L, (18, 82, 24)); yield from wait(30); c.stop = 2; r.heat = 1.; yield from r.tumble(2 + L); yield from wait(10)
        for i in range(7): r.heat = min(1.3, r.heat + .1); yield
        burst(c, r); yield; c.stop = 2; c.jolt = 5; yield from wait(100)
    return film(c, g(), 190)
SCENES = dict(shape_boulder=shape_boulder); LEVELS = {}
def shape_kick(L):                                  # the slap alone: to the front, then down, to all sides; what is left lies, skins over
    c = bare(L); p = Pool(c, 95, 4, 1.5, (1, 0)); n = (36, 42, 48)[L - 1]
    def g(): yield from wait(5); Slap(c, (30, 80, 22), 82, 1, n, L, p); yield from wait(2); c.stop = 2; yield from wait(30); Slap(c, (138, 80, 22), 82, 1, n * .85, L, p, deep=True); yield from wait(2); c.stop = 2; yield from wait(110)
    return film(c, g(), 170)
def shape_slab(L):                                  # the vein runs, a plate flies open, hinged on his side, a second beyond it; they are slammed shut
    c = bare(L); n = SIZE[L][0]
    def g():
        yield from wait(4); Vein(c, 20, 56, 84, L); yield from wait(4); s = Slab(c, 56, 84, L, 1, 1); yield from s.rise(); yield from wait(6); q = Slab(c, 62 + n, 84, L, 1, 2); yield from q.rise(); yield from wait(18)
        yield from s.slam(); yield from wait(4); yield from q.slam(); yield from wait(90)
    return film(c, g(), 190)
SCENES.update(shape_kick=shape_kick, shape_slab=shape_slab)

SCENES.update(arms_a=arms('a'), light_a=light_a, light_b=light_b, light_c=light_c, heavy_a=heavy_a, heavy_b=heavy_b, heavy_c=heavy_c); LEVELS.update(arms_a=(1, 2, 3), **{f'{k}_{s}': (1, 2, 3) for k in ('light', 'heavy') for s in 'abc'})
SCENES.update(big_a=big_a, big_b=big_b, big_c=big_c, fight_a=fight_a, fight_b=fight_b, fight_c=fight_c, rule_b=rule_b); LEVELS.update(rule_b=(1,), **{f'big_{s}': (2,) for s in 'abc'}, **{f'fight_{s}': (3,) for s in 'abc'})
