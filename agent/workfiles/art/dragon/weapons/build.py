# build.py <chapter> ['<regex on name_level>'] [look <f1,f2,.. or a:b:step> [cols] [x,y,w,h]] : the clips of <chapter>.py to agent/scratch/dragon/weapons/<chapter>/<name>_<level>.png (a strip of its
# frames, key strip under them); look: those frames of every clip that matches, enlarged, row by row, into <chapter>/look.png (no new build when the word is only look: build.py <chapter> '<regex>' only look ..)
# BODY=2 or 3 before it: the weapon on that body, <name>_on3_<level>.png; COAT=white: he by night, <name>_night_<level>.png
# black: every arms* scene that matches, 1 2 3 as black shapes, 1x and 2x -> <chapter>/black.png, black_a.png for arms_a. each clip prints: frames, px that differ between its last and first frame (it loops: under 200), hits as frame:foe, captions as frame 'text'
import importlib, os, re, sys, traceback
from concurrent.futures import ProcessPoolExecutor
os.environ.setdefault('OPENBLAS_NUM_THREADS', '1'); sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from PIL import Image, ImageChops
S = os.path.join(os.path.abspath(os.path.join(HERE, *['..'] * 5)), 'agent/scratch/dragon/weapons'); W, H = 200, 134
def pair(name): return name + ('_on' + os.environ['BODY'] if os.environ.get('BODY') else '') + ('_night' if os.environ.get('COAT') == 'white' else '')      # BODY=3: the weapon's level on a grown body; COAT=white: he by night
def high(m): return getattr(m, 'HIGH', 112) + 22          # a chapter with a taller view says HIGH = 150: its Stage(h=HIGH), its page.txt cell 200,172
def faults(name, fr, off, hits):              # what every critic of the first round had to say by hand
    most = 300 if 'fight' in name else 150 if 'rule' in name else 130 if name.startswith('arms') else 280 if 'big' in name else 230; last = max([h[0] for h in hits], default=len(fr))
    F = [f'{len(fr)} frames, {most} at most'] * (len(fr) > most) + [f'loop {off}, under 200 asked'] * (off >= 200) + [f'{len(fr) - last} frames after the last hit, 45 at most'] * (len(fr) - last > 45)
    same = run = 0
    for a, b in zip(fr, fr[1:]): run = run + 1 if a.tobytes() == b.tobytes() else 0; same = max(same, run)
    return ''.join('\n    FAULT ' + f for f in F + [f'{same + 1} equal frames in a row, 4 at most'] * (same > 3))
def one(job):
    name_, name, level = job
    try:
        import arena, strip
        m = importlib.import_module(name_); arena.HITS.clear(); strip.LOG.clear(); bare = m.SCENES[name](level); fr = strip.under(bare, arena.RGB)
        H = high(m)
        if fr[0].height != H: o_ = []; [o_.append(Image.new('RGB', (W, H))) or o_[-1].paste(f, (0, 0)) for f in fr]; fr = o_
    except Exception: return f'{name}_{level} FAILED\n' + '\n'.join(traceback.format_exc().split('\n')[-7:])
    name = pair(name); d = f'{S}/{name_}'; os.makedirs(d, exist_ok=True); o = Image.new('RGB', (W * len(fr), H)); [o.paste(f, (i * W, 0)) for i, f in enumerate(fr)]; o.quantize(colors=32, dither=0).save(f'{d}/{name}_{level}.png')
    off = sum(1 for p in ImageChops.difference(bare[0], bare[-1]).get_flattened_data() if p != (0, 0, 0)); bad = faults(name, bare, off, arena.HITS); return f"{name}_{level}: {len(fr)} frames, loop {off}, hits {' '.join(f'{f}:{k[0]}{i}' for f, k, i in arena.HITS)}, " + ' '.join(f"{e[0]} '{e[2]}'" for e in strip.LOG if e[1] == 'say') + bad
if __name__ == '__main__':
    name_, *a = sys.argv[1:]; rx = a[0] if a and a[0] not in ('look', 'only', 'black') else '.'; only = 'only' in a; m = importlib.import_module(name_); jobs = [(name_, n, l) for n in m.SCENES for l in getattr(m, 'LEVELS', {}).get(n, (1, 2, 3)) if re.search(rx, f'{n}_{l}')]
    if 'black' in a:
        for n in [n for n in m.SCENES if n.startswith('arms') and any(j[1] == n for j in jobs)]:
            o = Image.new('RGB', (200 * 5, 112 * 3), (255, 255, 255))
            for i, l in enumerate((1, 2, 3)):
                f = f'{S}/{name_}/{n}_{l}.png'
                if not os.path.exists(f): continue
                im = Image.open(f).convert('RGB').crop((0, high(m) - 134, 200, high(m) - 22)); g = {im.getpixel((x, y)) for x in (0, 1, 2) for y in range(112)}; q = Image.new('RGB', im.size, (255, 255, 255)); [q.putpixel((x, y), (0, 0, 0)) for x in range(200) for y in range(112) if im.getpixel((x, y)) not in g]
                o.paste(q, (0, i * 112)); o.paste(q.resize((400, 224), 0).crop((0, 78, 400, 190)), (210, i * 112)); o.paste(im.resize((400, 224), 0).crop((0, 78, 400, 190)), (610, i * 112))
            out = f'{S}/{name_}/black{n[4:]}.png'; o.save(out); print(out)
        sys.exit()
    if not only:
        with ProcessPoolExecutor(int(os.environ.get('N', 3))) as ex: [print(l) for l in ex.map(one, jobs)]
    if 'look' in a:
        look = a[a.index('look') + 1:]; ims = []; x, y, w, h = map(int, look[2].split(',')) if len(look) > 2 else (0, 0, W, high(m)); q = look[0]
        for _, n, l in jobs: im = Image.open(f'{S}/{name_}/{pair(n)}_{l}.png').convert('RGB'); ims += [im.crop((f * W + x, y, f * W + x + w, y + h)) for f in (range(*map(int, q.split(':'))) if ':' in q else map(int, q.split(','))) if f * W < im.width]
        cols = int(look[1]) if len(look) > 1 else 5; k = max(1, 1600 // (cols * (w + 1))); o = Image.new('RGB', (cols * (w + 1), -(-len(ims) // cols) * (h + 1)), (255, 0, 255)); [o.paste(i, (j % cols * (w + 1), j // cols * (h + 1))) for j, i in enumerate(ims)]; o.resize((o.width * k, o.height * k), 0).save(f'{S}/{name_}/look.png'); print(f'{len(ims)} frames at {k}x: {S}/{name_}/look.png')
