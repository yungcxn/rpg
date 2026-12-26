# reed_moves.py: the poses and the blows of The Bent Reed; the scenes that string them: reed.py. taut from heel to nape in every pose, no hand hangs, no stagger
from reed_gear import *
F0 = ((-5, 0), (5, 0)); PALM = ('palm', 'palm')
Q = dict(                                               # the ladder of a: three steps back, three ahead, over feet that never move. one arm points where he looks, the other is drawn to the ear
    stance=Bow((1, -10), (-10, 4), (5, -9), (14, -14), F0, 0, 10, hands=PALM),
    back1=Bow((4, -12), (-14, -50), (4, -17), (18, -21), F0, -20, 13, hands=('fist', 'palm'), tail=-115),
    back2=Bow((7, -12), (-44, -76), (1, -20), (15, -27), F0, -52, 17, hands=('fist', 'palm'), tail=-105),
    back3=Bow((9, -13), (-66, -98), (0, -18), (9, -27), F0, -86, 21, hands=('fist', 'palm'), tail=-90),
    fore1=Bow((-4, -12), (10, 52), (21, -17), (-6, -17), F0, 8, 13),
    fore2=Bow((-7, -14), (36, 98), (17, -4), (-4, -14), F0, 40, 17),
    fore3=Bow((-9, -16), (46, 112), (19, 0), (13, -1), F0, 160, 21, hands=PALM),
)
