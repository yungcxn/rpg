# dfan.py: the webbed fins of set d as rows (membrane p, rays w, tips i)
from frill import fan
def f(cx, cy, x0, x1, y0, y1, ribs, dip, w0=.75):
    t = {'p': 'w', 'w': 'p', '1': 'i', '.': '.'}
    return [''.join(t[c] for c in r) for r in fan(cx, cy, x0, x1, y0, y1, ribs, dip, w0, 1.3)]
o = []
o += ['= d2_down fin at 14 26 on armL z 2 sym -'] + f(25, 38, 14, 31, 26, 44, [(116, 7), (150, 8.4), (186, 6.5)], .8)
o += ['= d3_down fin at 11 22 on armL z 2 sym -'] + f(25.5, 38, 11, 31, 22, 46, [(108, 9), (136, 11.3), (164, 10.8), (194, 7.5)], 1.6)
o += ['= d2_right fin at 14 26 on arm z 1'] + f(30, 38, 14, 31, 26, 44, [(128, 8), (160, 9.5), (194, 7.5)], 1)
o += ['= d3_right fin at 14 26 on arm z 1'] + f(30, 39, 14, 31, 26, 46, [(150, 9), (178, 9.8), (206, 7)], 1.5)
o += ['= d2_right crest at 14 14 on head z 5'] + f(30, 25, 14, 34, 14, 34, [(62, 9), (90, 9.8), (120, 10.5), (150, 9)], .6)
o += ['= d3_right crest at 12 14 on head z 5'] + f(30, 27, 12, 34, 14, 38, [(72, 10.5), (97, 12), (124, 13.6), (150, 14.2), (176, 13), (202, 10.5)], 2)
print('\n'.join(o))
