# cells.py: writes cells.txt, every pose the clips use as clean px (facing right; left is the mirror)
from body import *
P = [('front', front()), ('front_breath', front(1)), ('front_tilt', front(0, 1))]
P += [(n, ram(p)) for n, p in dict(stand=STAND, wait=WAIT, paw=PAW, low=LOW, rear=REAR, lie=LIE, clash=CLASH, flung=FLUNG, sit=SIT).items()]
P += [(f'run{i}', ram(p)) for i, p in enumerate(RUN)] + [(f'back{i}', ram(walk(i, LOW, True, 8))) for i in range(8)]
if __name__ == '__main__': write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), P); contact('', [c for _, c in P], 'cells', 5, 6)
