# w_crack_shapes.py: the twelve stills of Cracked Air (w_crack.py), each a frame of a clip: (scene, frame). slot: the cut in the turf a pane stands in
from w_crack_glass import *
def slot(a, c, p, u0=0, u1=None):                     # the cut in the turf a pane stands in
    for u in range(round(u0), round(p.w if u1 is None else u1)):
        x, y = map(round, p.at(u, 0)); a[y:y + 2, x] = NUM['n']; a[y + 2, x] = NUM['w' if u % 3 else 'g']
        if u % 5 == 1: a[y + 2:y + 4, x - 1] = NUM['g']
AT = dict(look_1=('look', 23), look_2=('look', 62), look_3=('look', 111), a_birth=('a_rule', 66), a_peak=('a_fight', 240), a_end=('a_fight', 340), b_birth=('b_rule', 38), b_peak=('b_fight', 268), b_end=('b_fight', 330), c_birth=('c_rule', 36), c_peak=('c_fight', 199), c_end=('c_fight', 360))
def __getattr__(n):
    if n == 'SHAPES': import w_crack_clips; S = w_crack_clips.SCENES; return {k: (S[c], f) for k, (c, f) in AT.items()}
    raise AttributeError(n)
