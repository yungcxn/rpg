# morph_cues.py: the cues of the four changes, out of the films themselves, for the sound band (scratch/zombie/morph/sound/cues) and their strips (scratch/zombie/morph)
import importlib, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
import morph_kit
OUT = os.path.join(morph_kit.ROOT, 'agent/scratch/zombie/morph')
def one(job):
    name, level = job; m = importlib.import_module('morph_' + name); fr = m.SCENES[name](level); w, h = fr[0].size; o = Image.new('RGB', (w * len(fr), h)); [o.paste(f, (i * w, 0)) for i, f in enumerate(fr)]; o.quantize(colors=32, dither=0).save(f'{OUT}/{name}_{level}.png'); return name, level, len(fr), f'{name}_{level} ' + ' '.join(f'{f}:{w}' for f, w in morph_kit.CUES)
if __name__ == '__main__':
    os.makedirs(OUT + '/sound/cues', exist_ok=True); names = sys.argv[1:] or ('wound', 'breath', 'years', 'crows')
    with ProcessPoolExecutor(8) as ex: R = list(ex.map(one, [(n, l) for n in names for l in (1, 2, 3)]))
    for n in names: open(f'{OUT}/sound/cues/{n}.txt', 'w').write('\n'.join(q[3] for q in R if q[0] == n) + '\n')
    print([(q[0], q[1], q[2]) for q in R])
