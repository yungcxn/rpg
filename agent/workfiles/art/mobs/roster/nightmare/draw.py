# writes cells.txt: the poses kept from ../../nightmare, the eyes laid in and widened, the cat sized one and the dead one by hand
import os, sys; sys.path[:0] = [os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'nightmare')]
from pen import *
OLD = old('nightmare')
def kept(name):
    px = {p: c for p, c in OLD[name].px.items()}; eyes = OLD[name + '_eyes'].px
    if '36' in name: eyes = {**eyes, **{(x + 1, y): c for (x, y), c in eyes.items() if c == 'W'}}; eyes = {q: c for q, c in eyes.items() if c == 'W'}
    px.update(eyes); return Cell(px)
SMALL = '''
.......kkkkkkk....
.....kkknnnnkkk...
....kknnkkkkkkkk..
...kknkkkkkkkkkkk.
..kkkkkkkkkkkkkkk.
..kkkkkWWkkkkkkkk.
.kkk.kkkkkkkWWkk..
.knk.kkkkkkkkkkk..
.knk.kkkkkkkkknkk.
.kkk..kkkkkkk.knk.
..kkk.kkkkkkk.kkk.
.kkkk.kkk.kkk.kkkk
kk.kk.kkk.kkk.kk.k
'''
DEAD = '''
...............kkkk.......
.kk........kkkknnnkkk.....
kkkk....kkknnnkkkkkkkkk...
kk.kkkkkknkkkkkkkkkWkkkkk.
....kkkkkkkkkkkrkkkkkk.kkk
..kkkkkkkkkkkkkkrrkkk..kkk
.kkkkkkkkkkkkkkkkkkk..kkk.
'''
dump('nightmare', {'big1': kept('stand52'), 'big2': kept('drag52'), 'wind': kept('up52'), 'hit': kept('slam52'),
      'mid1': kept('stand36'), 'mid2': kept('drag36'), 'small': text(SMALL, 9, False), 'dead': text(DEAD, 13, False)}, 'glow')
