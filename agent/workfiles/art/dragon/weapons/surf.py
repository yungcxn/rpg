# surf.py: chapter 7, two fires, round 3: fronts.py b with its heavies as they were. the light press through the claws; held: a on its back, b in it
from surf_play import *
import fronts_moves as kept, arena
arena.Each.blue = {**arena.BLUE, 'r': 'p'}         # his fires end in violet: navy at the tips is water
def paws(L):
    """the paw alone, no wave: near, far, both"""
    c, me, st = start(L, 60, 90)
    def g(): yield from wait(3); yield from tears(c, me, 0, lambda x, y: None); yield from rest(me, 8); yield from tears(c, me, 1, lambda x, y: None); yield from rest(me, 8); yield from tears(c, me, 2, lambda x, y: None); yield from rest(me, 10)
    return done(c, g(), 90)
def done(c, g, n): c.run(g, n=n); c.sc._close(); return c.sc.frames[:n]
def pose_a(L):
    """held, a: torn out of the ground, then he is on it"""
    c, me, st = start(L, 46, 90); [Low(c, x, y, i + 3, s, 200) for i, (x, y, s) in enumerate(((112, 94, 1.2), (128, 84, 1.)))]
    def g(): yield from wait(3); strip.press('light'); w = yield from mount(c, me, L, 26 + 2 * L); yield from rides(c, me, w, ((40, 3), (62, -3)), 24); strip.let('light'); yield from leaps(c, me, w); yield from wait(12)
    return done(c, g(), 84)
def pose_b(L):
    """held, b: he goes down into it and runs, and it goes on without him"""
    c, me, st = start(L, 40, 88)
    def g(): yield from wait(3); strip.press('light'); w = yield from closes(c, me, L, 24 + 2 * L); yield from runs(c, me, w, ((34, 7), (30, -7)), .8, L); strip.let('light'); yield from digs(c, me, w); yield from wait(14)
    return done(c, g(), 84)
SCENES = dict(paws=paws, pose_a=pose_a, pose_b=pose_b, a_light=a_light, b_light=b_light, a_big=a_big, b_big=b_big, a_fight=a_fight, b_fight=b_fight, heavy=kept.b_heavy)
LEVELS = dict(pose_a=(2,), pose_b=(2,), a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,))
