# stroll4.py: the strips of round 4 (his picked body, d under hat a) out of fits.py, by stroll.py's scenes -> scratch/fighter/body
import os, sys; from concurrent.futures import ProcessPoolExecutor
import stroll, fits, man as kit
stroll.figure = fits.figure; stroll.OUT = f'{kit.ROOT}/agent/scratch/fighter/body'
def line(view):                                      # player, cyborg, pirate, then he at level 1 2 3
    fr = []
    for i in range(32):
        im = stroll.floor(200, 48); stroll.put(im, kit.stage.player('idle', view, i // 8 % 2).px, 16, 42); stroll.put(im, stroll.picked(f'cyborg-body-{view}-2', i // 4), 42, 42); stroll.put(im, stroll.picked(f'pirate-body-tricorn-{view}-2', i // 4), 74, 42); [stroll.put(im, fits.figure('d', l, view, 'idle', i // 4), 80 + 32 * l, 42) for l in (1, 2, 3)]; fr.append(im)
    return stroll.save(f'line_{view}', fr)
def freeze():                                        # the pick as the others' are kept: 64x48 cells, soles at 32,46, 8 frames of rest; walk and run beside it
    for v in ('down', 'right', 'up'):
        for l in (1, 2, 3):
            for m, n in (('idle', 8), ('walk', 6), ('run', 6)):
                o = stroll.Image.new('RGBA', (64 * n, 48))
                for i in range(n): [o.putpixel((i * 64 + 32 + x, 46 + y), (*stroll.INV[c], 255)) for (x, y), c in fits.figure('d', l, v, m, i).items()]
                o.save(f'{stroll.PICKS}/fighter-mane-{v}-{l}{"" if m == "idle" else "-" + m}.png')
if __name__ == '__main__':
    if 'freeze' in sys.argv: freeze(); sys.exit()
    os.makedirs(stroll.OUT, exist_ok=True)
    with ProcessPoolExecutor(6) as ex: list(ex.map(stroll.trio, [('d', v, m) for v in ('down', 'right', 'up') for m in ('idle', 'walk', 'run')])); print(list(ex.map(stroll.field, [('d', l) for l in (1, 2, 3)])), list(ex.map(line, ('right', 'down'))))
