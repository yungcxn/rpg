# beast.py: round 4, chapter 1, it has a head: a bones in the fire, b smoke and ember, c one long flame. the bodies: beast_ink.py, how it is carried: beast_look.py, its ways and what they leave: beast_moves.py
from beast_fights import *
SCENES = {f'{n}_{k}': fn(k) for n, fn in (('arms', arms), ('shape', shape), ('pose', pose), ('pose_burst', pose_burst)) for k in 'abc'}
SCENES['pose_burst'] = SCENES.pop('pose_burst_c'); [SCENES.pop('pose_burst_' + k) for k in 'ab']
LEVELS = dict(pose_a=(2,), pose_b=(2,), pose_c=(2,), pose_burst=(2,))
SCENES |= dict(light_a=light('a'), light_b=light('b'), light_c=light('c'), heavy_c=heavy('c')); LEVELS |= dict(light_a=(2,), light_b=(2,), light_c=(1, 2, 3), heavy_c=(1, 2, 3))      # c is his pick: a and b only here; light_c and heavy_c go to 1 2 3 with their deeds
SCENES |= dict(big_c=big('c'), fight_c=fight('c'), rule_c=rule('c')); LEVELS |= dict(big_c=(2,), fight_c=(3,), rule_c=(2,))
