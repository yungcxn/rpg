# build.py <chapter file> [<scene regex>] [look <frames> [cols] [x,y,w,h]]: every scene of a chapter to scratch/wolf/<hat>/<name>_<level>.png,
# a strip of its frames; look: chosen frames enlarged into scratch/wolf/<hat>/look.png
import importlib, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import keys, beast
from multiprocessing import get_context
from PIL import Image
S = os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'agent/scratch/wolf'); LOOK = os.environ.get('WOLF_LOOK'); S = f'{S}/levels/{LOOK}' if LOOK else S
def drawn(j):
    f, l, P, i, *r = beast.TODO[j]; return beast.cell_(f, l, P, i, *r)[0]
def film(fn, level):                                 # dry, then every pose drawn on N cores, then the film
    beast.DRY = []; fn(level); beast.TODO, beast.DRY = beast.DRY, None; seen, first = {}, []
    for j, (f, l, P, i, props, draw, cl, key, bare) in enumerate(beast.TODO):
        k = (round((beast.YAW[f] + P.spin) % 360 / 5) * 5 % 360, l, P.key(), i % 8, key) if key is not None or not (props or draw or cl) else j
        first.append(seen.setdefault(k, j))
    todo = sorted(set(first))
    with get_context('fork').Pool(int(os.environ.get('N', 4))) as p: px = dict(zip(todo, p.map(drawn, todo, 4)))
    beast.FEED = iter([((q[0], q[1], q[2].key(), q[3]), px[first[j]]) for j, q in enumerate(beast.TODO)]); fr = fn(level); beast.FEED = None; return fr
def one(job):
    hat, name, level = job; m = importlib.import_module(hat); fr = keys.under(film(m.SCENES[name], level), {c: q[:3] for q, c in m.stage.BACK.items()}); d = f'{S}/{hat}'; os.makedirs(d, exist_ok=True); w, h = fr[0].size
    o = Image.new('RGB', (w * len(fr), h)); [o.paste(f, (i * w, 0)) for i, f in enumerate(fr)]; o.quantize(colors=32, dither=0).save(f'{d}/{name}_{level}.png'); return f'{name}_{level} {len(fr)}'
if __name__ == '__main__':
    hat = sys.argv[1]; a = sys.argv[2:]; look = a[a.index('look') + 1:] if 'look' in a else None; rx = a[0] if a and a[0] != 'look' else '.'
    m = importlib.import_module(hat); jobs = [(hat, n, l) for n in m.SCENES for l in m.LEVELS.get(n, (1, 2, 3)) if re.search(rx, f'{n}_{l}')]
    print(' | '.join(map(one, jobs)))
    if look:
        ims = []; W0 = 176
        for _, n, l in jobs:
            im = Image.open(f'{S}/{hat}/{n}_{l}.png').convert('RGB'); H = im.height; x, y, w, h = map(int, look[2].split(',')) if len(look) > 2 else (0, 0, W0, H)
            q = look[0]; fr = range(*map(int, q.split(':'))) if ':' in q else map(int, q.split(','))
            ims += [im.crop((f * W0 + x, y, f * W0 + x + w, y + h)) for f in fr if f * W0 < im.width]
        cols = int(look[1]) if len(look) > 1 else 4; k = max(1, 1500 // (cols * (w + 1))); o = Image.new('RGB', (cols * (w + 1), -(-len(ims) // cols) * (h + 1)), (255, 0, 255))
        [o.paste(i, (j % cols * (w + 1), j // cols * (h + 1))) for j, i in enumerate(ims)]; o.resize((o.width * k, o.height * k), 0).save(f'{S}/{hat}/look.png'); print(f'{len(ims)} frames at {k}x')
