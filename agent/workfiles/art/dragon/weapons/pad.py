"""the page's clips: python3 pad.py <chapter>.. from the repo's root, after every build
reads scratch/dragon/weapons/<chapter>/page.txt, writes pad/<chapter>/<step>_<strip>.png in rows of 40 frames
(a browser cuts a longer picture), the clips of a tab equally long: a shorter one stands on its last frame;
and pad/<chapter>/page.txt, which the page's spec includes"""
import os, re, sys
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
S, W, H, COLS = 'agent/scratch/dragon/weapons', 200, 134, 40

def wrap(source, target, count):
    strip = Image.open(source)
    if strip.height != H or strip.width % W: sys.exit(f'{source}: {strip.size}, not {W}x{H} frames')
    have = strip.width // W
    sheet = Image.new(strip.mode, (COLS * W, -(-count // COLS) * H))
    if strip.mode == 'P': sheet.putpalette(strip.getpalette())
    for k in range(count):
        x = min(k, have - 1) * W
        sheet.paste(strip.crop((x, 0, x + W, H)), (k % COLS * W, k // COLS * H))
    sheet.save(target)

def find(chapter, path): return path if os.path.exists(path) else f'{S}/{chapter}/{path}'

for chapter in sys.argv[1:]:
    to = f'{S}/pad/{chapter}'; os.makedirs(to, exist_ok=True)
    out, group, step = [], [], 0
    def flush():
        global group, step
        if not group: return
        count = max(Image.open(find(chapter, path)).width // W for _, path, _ in group)
        for at, path, line in group:
            target = f'{to}/{step}_{os.path.basename(path)}'
            wrap(find(chapter, path), target, count)
            line = re.sub(r' (cols|frames) \d+', '', line)
            out[at] = line.replace(path, f'{target} cols {COLS} frames {count}')
        group, step = [], step + 1
    for line in open(f'{S}/{chapter}/page.txt'):
        word = line.split(' ', 1)[0].strip()
        if word in ('step', 'tab', 'chapter'): flush()
        if word in ('cols', 'frames'): continue
        if word == 'pane': group.append((len(out), line.split('|')[1].split()[0], line))
        out.append(line)
    flush()
    open(f'{to}/page.txt', 'w').writelines(out)
    print(f'{to}/page.txt: {step} tabs')
