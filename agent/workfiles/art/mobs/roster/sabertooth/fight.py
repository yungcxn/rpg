import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 96); c.prop('rock', 24, 34)
me = c.hero(22, 58, 'right'); cat = c.mob(F, 164, 58); cat.hidden = True; cat.high = 9; EYES = Cell(F['fx_eyes'].px, True)
state = {'eyes': 0, 'stir': 0}; tall = prop('tall')
def grass(sc, t):
    for j, y in enumerate((36, 46, 56, 66, 76)):
        for i in range(4):
            x = 142 + i * 15 + (j % 2) * 6; near = abs(x - 164) < 14 and 40 < y < 74
            sc.put(tall, x + (state['stir'] and near and (1, 0, -1, 0)[t // 2 % 4]), y, shadow=False)
    if state['eyes']: sc.put(EYES, 160, 53, shadow=False, z=20)
c.each.append(grass)
def hero():
    yield from me.walk(92, 58, 1.35); yield from until(lambda: cat.pose == 'hit'); yield from me.stand(1); yield from me.roll('down', 26)
    me.dir = 'left'; yield from me.stand(8); yield from me.run(70, 66); me.dir = 'left'
    yield from me.swing(cat); yield from me.stand(2); yield from me.swing(cat, last=True); yield from me.stand(40)
def mob():
    yield from until(lambda: me.x > 62); state['eyes'] = 1
    yield from until(lambda: me.x >= 92); state['stir'] = 1
    for _ in range(14): yield
    state.update(eyes=0, stir=0); cat.hidden = False; c.dust(164, 60, 7); yield from cat.leap('hit', 12, 76, 59, 13)
    cat.pose = 'wind'
    for i in range(14):
        if i % 4 == 0: c.dust(cat.x + 8, 60, 6 - i // 4, -1)
        cat.x -= 3.2 * (1 - i / 14); yield
    yield from cat.pose_for('wind', 60)
c.run(hero(), mob(), n=165); c.save(__file__); sheet(__file__, F)
