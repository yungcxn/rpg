# heads.py: the player's own head, dead. DOWN / RIGHT are his px (p_down_1, p_right_1 frame 0, rows 25 to 35); o his skin, w x shade in the face
import sys; sys.path.insert(0, '/home/can/Documents/rpg/agent/scratch/bodies')
import glyph
def cutp(n, y1):
    g = glyph.load('player', n)[0]; return [r[24:40] for r in g[25:y1]]
def head(f, skin, eye=None, hair=None, fix=()):
    """skin: light, shade. fix: (x, y, letter) at most 6, cell px"""
    L, S = skin; rows = [list(r) for r in cutp('p_down_1' if f == 'down' else 'p_right_1', 36)]
    if f == 'right': rows[10] = list('...kkkk.........')  # his scarf and the jaw's shadow go: a body draws its own neck
    base = [r[:] for r in rows]
    face = ({(x, y) for y in range(6, 11) for x in range(4, 12)} | {(3, 7), (3, 8), (12, 7), (12, 8), (12, 9), (4, 9)}) if f == 'down' else \
           {(x, y) for y in range(5, 11) for x in range(5, 15)}
    for y, r in enumerate(base):
        for x, c in enumerate(r):
            if c == 'o': rows[y][x] = L
            elif (x, y) in face and c == 'u': rows[y][x] = S
            elif hair and c in hair: rows[y][x] = hair[c]
    for x, y, c in fix: rows[y - 25][x - 24] = c
    return [''.join(r) for r in rows]
