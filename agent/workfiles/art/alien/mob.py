# mob.py: the game's other mobs as foes on the alien's stage, frames cut from assets/ as they are: Mob(c, x, y, 'collie').
# KINDS: weight and frames of each; LIGHT and HEAVY: the first eleven, SOON the light ones after them, NEW the rest
import functools, os
from PIL import Image
import scene
from scene import Foe, Cell, ROOT, rot, bend, squash
from show import stage
SHEET = f'{ROOT}/assets/sheet.png'
# sheet kinds: walk, hurt (tile x, y, frames), cell in tiles, feet px in the cell, high px of the middle, big
ON_SHEET = dict(grazer=(((36, 29, 4, 3)), ((92, 1, 1, 3)), (3, 1), (24, 14), 7, False), collie=((32, 24, 4, 4), (76, 24, 2, 4), (4, 2), (32, 27), 7, False),
    kite=((52, 117, 4, 2), (94, 117, 1, 2), (2, 2), (16, 27), 9, False), pigeonhole=((37, 60, 4, 4), (37, 60, 1, 4), (4, 3), (32, 44), 14, True), tripod=((60, 3, 3, 3), (60, 3, 1, 3), (3, 3), (24, 42), 16, True))
# packed kinds (assets/mobs): cell in px, feet, frames of walk, wind, hit, hurt by column; high, big
PACKED = dict(imp=(48, 48, (21, 30), (0, 1), 1, 3, 5, 8, False), wolf=(48, 32, (21, 28), (0, 1), 2, 3, 6, 7, False), vulture=(80, 64, (37, 54), (0, 1), 2, 3, 5, 12, False), skeleton=(64, 64, (28, 55), (0, 1), 2, 3, 0, 12, False),
    ogre=(96, 96, (39, 70), (0, 1), 2, 3, 0, 20, True), cobra=(80, 64, (31, 42), (0, 1), 2, 3, 0, 14, True), suit=(80, 80, (39, 60), (0, 1), 2, 3, 5, 18, True), demon=(96, 80, (44, 51), (0, 1), 2, 3, 0, 16, True),
    berserker=(96, 64, (54, 57), (0, 1), 2, 3, 0, 18, True), butcher=(80, 64, (39, 52), (0, 1), 2, 3, 6, 18, True), sackman=(80, 80, (37, 56), (0, 1), 4, 5, 6, 18, True), lumberjack=(112, 96, (50, 61), (0, 1), 4, 5, 6, 20, True),
    headless=(80, 80, (32, 58), (0, 1), 2, 5, 3, 16, True), hellhound=(64, 64, (29, 41), (0, 2), 4, 5, 6, 12, True), gunslinger=(64, 64, (28, 51), (0, 1), 2, 3, 6, 18, True), beekeeper=(64, 64, (20, 42), (0, 1), 2, 3, 4, 16, True),
    hag=(80, 64, (27, 50), (0, 1), 2, 3, 0, 18, True), cursed=(144, 128, (54, 77), (0, 1), 2, 3, 6, 18, True), cowboy=(64, 80, (30, 60), (0, 1), 2, 3, 8, 16, True), mecha=(112, 112, (43, 78), (0, 1), 2, 3, 12, 24, True))
FILE = dict(wolf='wolves', vulture='vultures')
LIGHT, HEAVY, SOON = ('grazer', 'crab', 'collie', 'kite'), ('banger', 'tripod', 'pigeonhole', 'ogre', 'cobra', 'suit', 'demon'), ('imp', 'wolf', 'vulture', 'skeleton')
NEW = ('berserker', 'butcher', 'sackman', 'lumberjack', 'headless', 'hellhound', 'gunslinger', 'beekeeper', 'hag', 'cursed', 'cowboy', 'mecha')      # in the game since, more poses in src/game/art/mob/pack.zig: pose(kind, column)
def cut(im, x, y, w, h, feet):
    q = im.load(); return Cell({(i - feet[0], j - feet[1]): stage.BACK[q[x + i, y + j][:3]] for j in range(h) for i in range(w) if q[x + i, y + j][3]})
@functools.lru_cache(maxsize=None)
def frames(kind, what):                             # what: walk, wind, hit, hurt; the wind up and the blow of a sheet kind are its walk
    if kind in ON_SHEET:
        walk, hurt, (w, h), feet, _, _ = ON_SHEET[kind]; tx, ty, n, step = hurt if what == 'hurt' else walk; im = Image.open(SHEET).convert('RGBA'); return [cut(im, (tx + i * step) * 16, ty * 16, w * 16, h * 16, feet) for i in range(n)]
    w, h, feet, walk, wind, hit, hurt, _, _ = PACKED[kind]; im = Image.open(f'{ROOT}/assets/mobs/{FILE.get(kind, kind)}.png').convert('RGBA'); return [cut(im, i * w, 0, w, h, feet) for i in dict(walk=walk, wind=(wind,), hit=(hit,), hurt=(hurt,))[what]]
@functools.lru_cache(maxsize=None)
def pose(kind, column, row=0):                      # any cell of a packed png: row 0 right, 1 down, 2 up, 3 what flies or lies alone
    w, h, feet = PACKED[kind][:3]; return cut(Image.open(f'{ROOT}/assets/mobs/{FILE.get(kind, kind)}.png').convert('RGBA'), column * w, row * h, w, h, feet)
class Mob(Foe):
    """a Foe that is another mob: .kind, .show = 'wind' or 'hit' holds that frame, None walks; hit, wreck, way, grip, lift as Foe"""
    def __init__(s, c, x, y, kind, dir='left', hp=9):
        big, high = (ON_SHEET[kind][5], ON_SHEET[kind][4]) if kind in ON_SHEET else (PACKED[kind][8], PACKED[kind][7]); super().__init__(c, x, y, big, dir, hp); s.kind, s.high, s.show = kind, high, None
    def cell(s):
        w = frames(s.kind, 'walk'); h = frames(s.kind, 'hurt'); q = h[min(len(h) - 1, max(0, len(h) - 1 - s.stunned // 5))] if s.stunned > 0 else frames(s.kind, s.show)[0] if s.show else w[s.steps // 4 % len(w)]
        q = q.flip() if s.f < 0 else q; q = bend(q, s.lean) if s.lean else q; q = squash(q, 2 - s.sq, s.sq) if s.sq != 1 else q
        if s.turn: q = Cell({(x, y - s.high): v for (x, y), v in rot(Cell({(x, y + s.high): v for (x, y), v in q.px.items()}), s.turn).px.items()})
        px = dict(q.px); [px.update(g(s)) for g in s.over]; return Cell(px, q.glow)
if __name__ == '__main__':                          # a row a kind: walk, wind, hit, hurt
    ks = list(ON_SHEET) + list(PACKED); o = Image.new('RGB', (660, len(ks) * 90), (120, 176, 60))
    for j, k in enumerate(ks):
        x = 50
        for w in ('walk', 'wind', 'hit', 'hurt'):
            for q in frames(k, w)[:2]:
                for (a, b), c in q.px.items():
                    if 0 <= x + a < 660: o.putpixel((x + a, max(0, j * 90 + 76 + b)), stage.RGB[c])
                o.putpixel((x, j * 90 + 77), (255, 0, 0)); x += 75
    o.save(f'{ROOT}/agent/scratch/alien/mobs.png'); print(o.size)
