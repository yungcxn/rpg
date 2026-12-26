"""Dust, round 3 (chapter 1): Low Tide as he picked it, px for px in play; while he stands or walks a few threads of dust stand up out of it and one or two crumbs of turf hang. m1 clods only (his pick, page three), m2 a little more, old the tide of round 2. what stands: tide_stand.py"""
import aura, aura_moves, aura_feet
from aura import *
from tide_stand import Low, More
MIX = dict(old=aura_feet.Tide, m1=Low, m2=More); PICK = 'm1'
def with_(mix, fn):                                 # the same film, another thing round his feet
    def go(L):
        was = AURA['b']; AURA['b'] = MIX[mix]
        try: return fn(L)
        finally: AURA['b'] = was
    return go
def arms(L):
    """he stands, walks, stands from the front and from behind, runs back"""
    c, me = stage(L, 'b')
    def g():
        yield from me.stand(26); yield from me.go(40); yield from me.turn('down'); yield from me.go(0, 8); yield from me.stand(13); yield from me.turn('up'); yield from me.go(0, -8); yield from me.stand(11)
        yield from me.turn('left', 1); yield from me.go(-40, run=True); yield from me.turn('right'); me.x = 66; yield from me.stand(15)
    return film(c, g(), 130)
SCENES = {**{'arms_' + k: with_(k, looped(arms)) for k in MIX}, **{n: with_(PICK, globals()[n]('b')) for n in ('light', 'heavy', 'fight')}}
LEVELS = {n: (1, 2, 3) if n[:4] == 'arms' else (3,) for n in SCENES}
