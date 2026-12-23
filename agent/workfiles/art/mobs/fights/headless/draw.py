# draw.py: the headless man's whole frames from three sides: the picked ones as they are, new: the axe up and down, with and without his head
import os, sys, importlib.util
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
ROSTER = os.path.join(HERE, '..', '..', 'roster', 'headless', 'draw.py')
from base import *
import stage
from open7 import GREY
_s = importlib.util.spec_from_file_location('headless_roster', ROSTER); R = importlib.util.module_from_spec(_s); _s.loader.exec_module(R)
UP = dict(hip=(-1, -12), chest=(-3, -24), near=(-8, 0), far=(6, 0), hand=(-9, -36), bend=1, ang=-118, hold=(7, 13), side=1, coat=1)
HIT = dict(hip=(2, -12), chest=(8, -21), near=(-9, 0), far=(11, 0), hand=(16, -15), bend=-1, ang=28, hold=(8, 11), side=1, coat=3, arm=2)
def axes(head):                                 # the two axe poses, three sides, the head in the other hand or gone
    n = '' if head else 'blind'; h = lambda q: q if head else None; F = {}
    F[f'{n}up_r'] = R.side(R.pose(**UP, fist=(14, -24), head=h('right'))); F[f'{n}hit_r'] = R.side(R.pose(**HIT, fist=(-13, -24), fbend=-1, head=h('right')))
    F[f'{n}up_d'] = R.upright(fist=(17, -23), head=h('down'), wide=2, grip=(-12, -37), ang=-104, bend=(-15, -28), hold=(7, 13)); F[f'{n}hit_d'] = R.upright(fist=(17, -29), head=h('down'), wide=3, grip=(-5, -13), ang=74, bend=(-12, -17), hold=(7, 14), sway=1)
    F[f'{n}up_u'] = R.upright(True, 0, (17, -23), h('back'), 2, grip=(-12, -37), ang=-104, bend=(-15, -28), hold=(7, 13)); F[f'{n}hit_u'] = R.upright(True, 0, (17, -20), h('back'), 3, grip=(-9, -33), ang=-74, bend=(-14, -26), hold=(6, 15))
    return F
def load():
    F = stage.cells(ROSTER); F = {n: c.recolour(GREY) for n, c in {**F, **axes(True), **axes(False)}.items()}
    F['_count'] = (len([n for n in F if not n.startswith('fx_')]), 4); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if 'up_' in k or 'hit_' in k], '/home/can/Documents/rpg/agent/scratch/mobs/check/head3.png', 4, 300)
