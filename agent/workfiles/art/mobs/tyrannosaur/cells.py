# cells.py: writes cells.txt, every pose the clips use as clean px (facing right; left is the mirror)
from body import *
P = [('front', front()), ('front_breath', front(1)), ('stand', rex(STAND)), ('up', rex(UP)), ('catch', rex(CATCH)), ('trip', rex(TRIP)), ('fall', rex(FALL)),
     ('down_tail', rex(tail(DOWN, 1))), ('down', rex(DOWN)), ('fold', rex(FOLD)), ('kick', rex(KICK)), ('push', rex(PUSH)), ('lift', rex(LIFT)), ('prowl', rex(PROWL)), ('wind', rex(WIND)), ('snap', rex(SNAP)), ('stuck', rex(STUCK)), ('tug', rex(TUG)), ('loose', rex(LOOSE, mud=1))]
P += [(f'walk{i}', rex(walk(i * 2))) for i in range(8)] + [(f'run{i}', rex(run(i))) for i in range(10)]
if __name__ == '__main__': write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), P); contact('', [c for _, c in P], 'cells', 4, 6)
