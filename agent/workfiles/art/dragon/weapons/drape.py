# drape.py: chapter drape of the dragon's weapons, round 4: the melt wings, three new plays. a The Furnace Door, b The Mould, c Low Over Them
from drape_wing import *
from drape_light import *
from drape_cast import *
from drape_low import *
from drape_play import *
from drape_band import *
from drape_pass import *
from drape_door import *
import magma
def arms_c(L):                                      # the look at rest, proof only: the same script as round 3 with the new class
    old = magma.him, magma.Melted; magma.him = lambda L, set_, x=70, y=88: him(L, x, y)
    try: return magma.arms('c')(L)
    finally: magma.him, magma.Melted = old
SCENES = dict(arms_c=arms_c, shape_light=shape_light, shape_low=shape_low, shape_band=shape_band, pose_a=pose_a, pose_c=pose_c, light_a=light_a, light_c=light_c, heavy_a=heavy_a, heavy_c=heavy_c, big_a=big_a, big_c=big_c, fight_a=fight_a, fight_c=fight_c, rule_a=rule_a)      # b, The Mould, is dropped: its code stays in drape_cast.py and drape_play.py
LEVELS = dict(pose_a=(2,), pose_c=(2,), big_a=(2,), big_c=(2,), fight_a=(3,), fight_c=(3,), rule_a=(1,))
