# ground.py: the vultures for the game's sheet: the shadow with its wings folded as one comes down, what is left of a dead one,
# the eyes by night, of the bird and of its shadow
import draw
from draw import P, Cell, DARK, RUST, ROTHEAD, ink, neck
DART = '''
nnn..............
.nnnnn...........
..nnnnnnn........
nn.nnnnnnnnnnn...
nnnnnnnnnnnnnnnnn
nn.nnnnnnnnnnn...
..nnnnnnn........
.nnnnn...........
nnn..............'''.strip().split('\n')
DROP = '''
n...nnn...n
nn..nnn..nn
.nnnnnnnnn.
.nnnnnnnnn.
..nnnnnnn..
..nnnnnnn..
...nnnnn...
...nnnnn...
....nnn....
....nnn....
.....n.....'''.strip().split('\n')
def flat(rows): w, h = len(rows[0]), len(rows); return Cell(ink({(x - w // 2, y - h // 2): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}))
def heap():                                     # the coat gone flat, one wing up, the neck laid out, the head on its side
    p = P()
    for e in ((-13, -17), (-19, -13), (-22, -7)): p.shape(DARK, (-3, -4), e, (-9, -1))
    p.shape(DARK, (-15, -2), (-12, -6), (-5, -9), (3, -8), (9, -5), (12, -1), (6, 0), (2, -1), (-2, 0), (-7, -1), (-11, 0), d=2)
    p.dots('W', (0, -5), (0, -4), (3, -5), (3, -4), (6, -4), (6, -3)); p.dots('s', (0, -3), (3, -3), (6, -2))
    neck(p, (9, -4, 2), (14, -4, 1.7), (18, -3, 1.5)); p.shape(RUST, (4, -8), (9, -8), (12, -4), (9, -2), (8, -5))
    p.dots('W', (6, -7), (8, -7)); p.art(ROTHEAD, 17, -7); return Cell(ink(p.px))
def eyes():                                     # the px of the eye alone, in every pose and way
    F = draw.load(); return {f'fx_eyes_{k}': Cell({p: 'o' for p, v in F[k].px.items() if v == 'o'}, True) for k in F if k[-2:] in ('_r', '_d', '_u') and any(v == 'o' for v in F[k].px.values())}
def all_(): return eyes() | dict(fx_gleam=Cell({(x, -1): 's' for x in (-3, -2, 2, 3)}, True), fx_fold_r=flat(DART), fx_fold_d=flat(DROP), fx_fold_u=flat(DROP[::-1]), fx_heap=heap())
if __name__ == '__main__':
    from draw import contact
    contact(list(all_().items()) + [(k, v) for k, v in draw.load().items() if k in ('hit_r', 'fx_shade1')], '/home/can/Documents/rpg/agent/scratch/mobs/check/vul_ground.png', 5, 390)
