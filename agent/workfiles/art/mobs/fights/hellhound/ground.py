# ground.py: the hellhound for the game's sheet: the ribs his fire leaves, as his film draws them (fight.py RIBS)
import re, os
from draw import ink
from show import Cell
SRC = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fight.py')).read()
def all_():                                     # read out of the film: importing it would start a show
    rows = re.search(r"RIBS = '''\n(.*?)'''", SRC, re.S).group(1).split('\n')
    return {'fx_ribs': Cell(ink({(i - 15, j - 7): q for j, l in enumerate(rows) for i, q in enumerate(l) if q != '.'}))}
