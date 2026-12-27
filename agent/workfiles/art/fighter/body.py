# body.py: the small body for the page: beside the player, cyborg, pirate and zombie, then each level standing, walking, running, striking
from blaze import *
PICKS = os.path.join(ROOT, 'agent/workfiles/art/picks')
def picked_(name, i=0):
    im = Image.open(f'{PICKS}/{name}.png').convert('RGBA').crop((i * 64, 0, i * 64 + 64, 48)); p = im.load(); return Cell({(x - 32, y - 46): stage.BACK[p[x, y][:3]] for x in range(64) for y in range(48) if p[x, y][3]}, True)
def row():                                           # all of them on one line, breathing
    c = Air(seed=5); me = Lad(c, 104, GY, 1); c.me = None; b = Lad(c, 134, GY, 2); d = Lad(c, 170, GY, 3); c.me = None
    c.each.append(lambda sc, t: [sc.put(stage.player('idle', 'right', t // 12 % 2), 14, GY, shadow=False)] + [sc.put(picked_(n, t // 6 % 8), x, GY, shadow=False) for n, x in (('cyborg-body-right-2', 38), ('pirate-body-tricorn-right-2', 62), ('zombie-body-right-1', 84))])
    def go(): keys.say('player, cyborg, pirate, zombie | he'); yield from c.hold(96)
    keys.GLYPH.setdefault('|', ['#'] * 5); return c.film(go(), n=96)
def level(L):
    c = Air(seed=8); me = Lad(c, 40, GY, L)
    def go():
        yield from me.stand(30); keys.stick(1); yield from me.go(40); yield from me.go(56, 2.4, True); keys.stick(); yield from me.stand(8); yield from me.play(Key(P['wind'], 4), Key(P['cross'], 2, go=3, smear='n')); yield from me.keep(6); yield from me.play(Key(P['guard'], 4), Key(P['front'], 2, smear='N')); yield from me.keep(6); yield from me.play(Key(P['guard'], 5)); yield from me.settle(); keys.stick(-1); me.dir = 'left'; yield from me.slip(-44); yield from me.go(-52, 2.4, True); keys.stick(); me.dir = 'right'; yield from me.stand(20)
    return c.film(go(), n=196)
SCENES = dict(row=row, level_1=lambda: level(1), level_2=lambda: level(2), level_3=lambda: level(3))
