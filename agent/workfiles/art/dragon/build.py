# build.py <chapter file> [<scene regex>] [look <frames 3,9,12 or 0:60:4> [cols] [x,y,w,h]]: every scene of a chapter to scratch/dragon/<file>/<name>_<level>.png, or with
# DRAKE_LOOK=<set> to scratch/dragon/levels/<set>/: a strip of its frames; look: chosen frames enlarged into look.png beside them. N processes (default 2), a scene each
import importlib, os, re, sys, time
os.environ.setdefault('OPENBLAS_NUM_THREADS', '1'); sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import keys
from multiprocessing import get_context
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4)); LOOK = os.environ.get('DRAKE_LOOK')
def place(hat): return f'{ROOT}/agent/scratch/dragon/levels/{LOOK}' if LOOK else f'{ROOT}/agent/scratch/dragon/{hat}'
def one(job):                                        # a scene that quits must not leave the pool waiting
    try: return film(job)
    except SystemExit as e: return f'{job[1]}_{job[2]} QUIT: {e}'
def film(job):
    hat, name, level = job; t = time.time(); m = importlib.import_module(hat); fr = keys.under(m.SCENES[name](level), {c: q[:3] for q, c in m.stage.BACK.items()}); w, h = fr[0].size; pal = Image.new('P', (1, 1)); rgb = list(m.stage.BACK) + [keys.RGB['k']]; pal.putpalette([v for q in rgb for v in q[:3]])
    o = Image.new('RGB', (w * len(fr), h)); [o.paste(f, (i * w, 0)) for i, f in enumerate(fr)]; o.quantize(palette=pal, dither=0).save(f'{place(hat)}/{name}_{level}.png'); a, b = fr[0], fr[-1]
    off = sum(p != q for p, q in zip(a.get_flattened_data() if hasattr(a, 'get_flattened_data') else a.getdata(), b.get_flattened_data() if hasattr(b, 'get_flattened_data') else b.getdata())); return f'{name}_{level} {len(fr)}f {time.time() - t:.1f}s loop off {off}px'
if __name__ == '__main__':
    hat = sys.argv[1]; a = sys.argv[2:]; look = a[a.index('look') + 1:] if 'look' in a else None; rx = a[0] if a and a[0] != 'look' else '.'; m = importlib.import_module(hat); os.makedirs(place(hat), exist_ok=True)
    jobs = [(hat, n, l) for n in m.SCENES for l in m.LEVELS.get(n, (1, 2, 3)) if re.search(rx, f'{n}_{l}')]
    if len(jobs) > 1:
        with get_context('fork').Pool(min(len(jobs), int(os.environ.get('N', 2)))) as p: print(' | '.join(p.imap(one, jobs, 1)))
    else: print(' | '.join(map(one, jobs)))
    if look:
        ims = []; W0 = 216
        for _, n, l in jobs:
            im = Image.open(f'{place(hat)}/{n}_{l}.png').convert('RGB'); x, y, w, h = map(int, look[2].split(',')) if len(look) > 2 else (0, 0, W0, im.height); q = look[0]; fr = range(*map(int, q.split(':'))) if ':' in q else map(int, q.split(',')); ims += [im.crop((f * W0 + x, y, f * W0 + x + w, y + h)) for f in fr if f * W0 < im.width]
        cols = int(look[1]) if len(look) > 1 else 4; k = max(1, 1560 // (cols * (w + 1))); o = Image.new('RGB', (cols * (w + 1), -(-len(ims) // cols) * (h + 1)), (255, 0, 255)); [o.paste(i, (j % cols * (w + 1), j // cols * (h + 1))) for j, i in enumerate(ims)]; o.resize((o.width * k, o.height * k), 0).save(f'{place(hat)}/look.png'); print(f'{len(ims)} frames at {k}x: {place(hat)}/look.png')
