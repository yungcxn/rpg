# build.py <chapter file> [<scene regex>] [look <frames> [cols] [x,y,w,h]]: every scene of a chapter to scratch/zombie/<chapter>/<name>_<level>.png,
# a strip of its frames; look: chosen frames enlarged into scratch/zombie/<chapter>/look.png
import importlib, os, re, sys
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import keys
from PIL import Image
S = os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'agent/scratch/zombie')
def one(job):
    hat, name, level = job; m = importlib.import_module(hat); import scene; fr = m.SCENES[name](level); me = scene.LAST[0].me; p = getattr(me, 'pl', None); scene.START.update(chains=dict(me.chains), x=me.x, y=me.y, pl=p and (p.x, p.y, p.yaw, p.sag)); fr = m.SCENES[name](level); scene.START.clear(); fr = keys.under(fr, {c: q[:3] for q, c in m.stage.BACK.items()}); d = f'{S}/{hat}'; os.makedirs(d, exist_ok=True); w, h = fr[0].size
    o = Image.new('RGB', (w * len(fr), h)); [o.paste(f, (i * w, 0)) for i, f in enumerate(fr)]; o.quantize(colors=32, dither=0).save(f'{d}/{name}_{level}.png'); top = 130 if name == 'arms' else 240 if len(name) == 1 or name.endswith('_big') else 230 if name.endswith('fight') else 210; return f'{name}_{level} {len(fr)}' + (f' TOO LONG, {top} at most' if len(fr) > top and hat != 'himself' else '')
if __name__ == '__main__':
    hat = sys.argv[1]; a = sys.argv[2:]; look = a[a.index('look') + 1:] if 'look' in a else None; rx = a[0] if a and a[0] != 'look' else '.'
    m = importlib.import_module(hat); jobs = [(hat, n, l) for n in m.SCENES for l in m.LEVELS.get(n, (1, 2, 3)) if re.search(rx, f'{n}_{l}')]
    with ProcessPoolExecutor(int(os.environ.get("N", 10))) as ex: print(' | '.join(ex.map(one, jobs)))
    if look:
        ims = []; W0 = 176
        for _, n, l in jobs:
            im = Image.open(f'{S}/{hat}/{n}_{l}.png').convert('RGB'); H = im.height; x, y, w, h = map(int, look[2].split(',')) if len(look) > 2 else (0, 0, W0, H)
            q = look[0]; fr = range(*map(int, q.split(':'))) if ':' in q else map(int, q.split(','))
            ims += [im.crop((f * W0 + x, y, f * W0 + x + w, y + h)) for f in fr if f * W0 < im.width]
        cols = int(look[1]) if len(look) > 1 else 4; k = max(1, 1500 // (cols * (w + 1))); o = Image.new('RGB', (cols * (w + 1), -(-len(ims) // cols) * (h + 1)), (255, 0, 255))
        [o.paste(i, (j % cols * (w + 1), j // cols * (h + 1))) for j, i in enumerate(ims)]; o.resize((o.width * k, o.height * k), 0).save(f'{S}/{hat}/look.png'); print(f'{len(ims)} frames at {k}x')
