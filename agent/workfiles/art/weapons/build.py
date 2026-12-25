# build.py <chapter> [<scene regex on name_level>] [look <frames a:b:step or f1,f2> [cols] [x,y,w,h]]: films a chapter to scratch/weapons/<chapter>/<name>_<level>.png
# (rows of 80 frames, 176x122 with the key strip) and look.png, chosen frames enlarged; many scenes: look one at a time
import importlib, os, re, sys
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arms
from arms import keys, BACK, Image
S = os.path.join(arms.HERE, *['..'] * 4, 'agent/scratch/weapons'); COLS = 80
def one(job):
    ch, name, level = job; os.nice(5); m = importlib.import_module(ch); fr = keys.under(m.SCENES[name](level), {c: q[:3] for q, c in BACK.items()}); d = f'{S}/{ch}'; os.makedirs(d, exist_ok=True); w, h = fr[0].size
    o = Image.new('RGB', (w * min(COLS, len(fr)), h * -(-len(fr) // COLS))); [o.paste(f, (i % COLS * w, i // COLS * h)) for i, f in enumerate(fr)]; o.quantize(colors=32, dither=0).save(f'{d}/{name}_{level}.png')
    open(f'{d}/{name}_{level}.txt', 'w').write(f'{len(fr)} {w} {h} {COLS}\n'); return f'{name}_{level} {len(fr)}'
if __name__ == '__main__':
    ch = sys.argv[1]; a = sys.argv[2:]; look = a[a.index('look') + 1:] if 'look' in a else None; rx = a[0] if a and a[0] != 'look' else '.'
    m = importlib.import_module(ch); jobs = [(ch, n, l) for n in m.SCENES for l in getattr(m, 'LEVELS', {}).get(n, (1, 2, 3)) if re.search(rx, f'{n}_{l}')]
    with ProcessPoolExecutor(3) as ex: print(' | '.join(ex.map(one, jobs)))
    if look:
        ims = []
        for _, n, l in jobs:
            im = Image.open(f'{S}/{ch}/{n}_{l}.png').convert('RGB'); q, W, H, C = map(int, open(f'{S}/{ch}/{n}_{l}.txt').read().split()); x, y, w, h = map(int, look[2].split(',')) if len(look) > 2 else (0, 0, W, H)
            F = range(*map(int, look[0].split(':'))) if ':' in look[0] else map(int, look[0].split(',')); ims += [im.crop((f % C * W + x, f // C * H + y, f % C * W + x + w, f // C * H + y + h)) for f in F if f < q]
        cols = int(look[1]) if len(look) > 1 else 4; k = max(1, 1500 // (cols * (w + 1))); o = Image.new('RGB', (cols * (w + 1), -(-len(ims) // cols) * (h + 1)), (255, 0, 255))
        [o.paste(i, (j % cols * (w + 1), j // cols * (h + 1))) for j, i in enumerate(ims)]; o.resize((o.width * k, o.height * k), 0).save(f'{S}/{ch}/look.png'); print(f'{len(ims)} frames at {k}x -> scratch/weapons/{ch}/look.png')
