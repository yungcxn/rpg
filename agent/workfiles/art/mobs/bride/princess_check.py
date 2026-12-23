# look_t.py: the player, the princess (down, right) and the bride side by side, princess_check.png
from gown import *
s = Scene(150, 44); s.frame()
for i, c in enumerate((player('idle', 'down'), cut(0, 528, 16, 32), cut(32, 528, 16, 32))): s.put(c, 12 + i * 20, 36)
t = Train(0, 0); t.p = [(78, 32), (84, 34), (89, 36), (94, 38), (99, 39), (104, 39)]; s.flat(t.cell(76, 34), 76, 34); s.put(front(), 76, 36)
t = Train(131, 35, n=5); s.flat(t.cell(136, 35), 136, 35); s.put(side(STAND), 136, 36)
s._close(); s.frames[0].resize((900, 264), 0).save(f'{D}/princess_check.png')
