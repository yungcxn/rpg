# fall.py: chapter 4, round 4: the tail, the light of slash a, the leap and the fall of slash c with a splash of its own (plan: agent/plans/form-dragon.txt part 3, 4). fall_kit.py what the splashes share,
# fall_break.py a, fall_crown.py b, fall_swell.py c, fall_play.py he falls into them, fall_fights.py the big foe and the fight
from fall_kit import *
def alone(kind):
    def go(L):
        """the splash alone on the grass, from the blow to the last thing that lies still"""
        import fall_play; c = bare(L); T = Turf(c); d = dusk.Dusk(c); 
        def g(): yield from wait(3); yield from d.to(1, 9); B = fall_play.KINDS[kind](c, T, 96, 80, L); yield from wait(HOLD); d.light(96, 74, 64, 4); go_(c, d.to(0, 12)); yield from wait(B.life + 2)
        return done(c, g, 78)
    return go
def pose(kind):
    def go(L): import fall_play; return fall_play.pose(kind, L)
    return go
def heavy(kind):
    def go(L): import fall_play; return fall_play.heavy(kind, L)
    return go
def play(name):
    def go(L): import fall_play; return getattr(fall_play, name)(L)
    return go
def battle(name, *a):
    def go(L): import fall_fights; f = getattr(fall_fights, name); return (f(*a) if a else f)(L)
    return go
import dusk
from slash_play import go_
SCENES = dict(shape_break=alone('break'), shape_crown=alone('crown'), shape_swell=alone('swell'), pose_a=pose('break'), pose_b=pose('crown'), pose_c=pose('swell'), heavy_a=heavy('break'), heavy_b=heavy('crown'), heavy_c=heavy('swell'), light=play('light'), size=play('size'), big_a=battle('big', 'break'), big_b=battle('big', 'crown'), big_c=battle('big', 'swell'), fight_a=battle('fight_a'), fight_b=battle('fight_b'), fight_c=battle('fight_c'))
LEVELS = dict(pose_a=(3,), pose_b=(3,), pose_c=(3,), size=(2,), **{f'big_{q}': (2,) for q in 'abc'}, **{f'fight_{q}': (3,) for q in 'abc'})
