# beasts.py: The Ink Beasts. a, Three Strokes (beasts_a.py) | b, Worn (beasts_b.py, set b's artist); the brush beasts_ink.py, the beasts beasts_four.py, the man beasts_man.py, how it moves beasts_play.py
from beasts_a import *
try: from beasts_b import *
except ImportError: pass
def look(level):                                     # it lives: he stands, lays one stroke that climbs away, walks, runs, slips
    c = Air(); me = Inker(c, 44, 84, level); hold = me.rest.but(feet=None); kind = ('snake', 'tiger', 'crane')[level - 1]
    def go():
        keys.say(('a thin grey line winds up his arms', 'black to the elbow, it climbs, red runs in it', 'black with paper in it, it never stands still')[level - 1]); yield from me.stand(16); yield from me.play(Key(Q[kind][0], 6, -2, 'both'), Key(Q[kind][1].but(feet=Q[kind][0].feet, sink=-7), 2, 3, 'line', 'n')); L = lay(kind, me, me.x + 50, me.y - 12 - 14 * (level == 3)); I = Ink(c, level, [q for g in L for q in g], me.y, 3, z=-1 if level == 3 else 2, seq=level == 3); yield from me.play(Key(me.p, 7)); I.go(11); yield from me.settle(6)
        keys.stick(1); yield from me.go(26, pose=hold); yield from me.go(42, 2.6, run=True, pose=hold.but(lean=.3)); keys.stick(-1); yield from me.dash(-36); keys.stick(); yield from me.settle(4); yield from me.stand(4); me.dir = 'left'; keys.stick(-1); yield from me.go(-33, 1.9, pose=hold); keys.stick(); me.dir = 'right'
    return film(c, go(), 18, 130)
SCENES = {k: v for k, v in globals().items() if k in ('look', 'a_light', 'a_heavy', 'b_light', 'b_heavy', 'a_big', 'b_big', 'a_fight', 'b_fight')}
LEVELS = dict(a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,))
