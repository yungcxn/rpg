"""the page's clips: python3 pad.py <chapter>.. from the repo's root, after every build
reads scratch/dragon/weapons/<chapter>/page.txt, writes pad/<chapter>/<step>_<strip>.png in rows of 40 frames
(a browser cuts a longer picture), the clips of a tab equally long: a shorter one stands on its last frame;
and pad/<chapter>/page.txt, which the page's spec includes"""
import os, re, sys
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
S, W, COLS = 'agent/scratch/dragon/weapons', 200, 40

def wrap(source, target, count, high):
    strip = Image.open(source)
    H = strip.height                                       # 134, or more in a chapter with a taller view
    if H < 134 or strip.width % W: sys.exit(f'{source}: {strip.size}, not frames {W} wide')
    have = strip.width // W
    grass = strip.getpixel((0, 0))
    sheet = Image.new(strip.mode, (COLS * W, -(-count // COLS) * high), grass)
    if strip.mode == 'P': sheet.putpalette(strip.getpalette())
    for k in range(count):
        x = min(k, have - 1) * W
        sheet.paste(strip.crop((x, 0, x + W, H)), (k % COLS * W, k // COLS * high + high - H))   # a lower view beside a taller one stands at its foot
    sheet.save(target)

def find(chapter, path): return path if os.path.exists(path) else f'{S}/{chapter}/{path}'

def lettered(lines):
    """the page letters its panes: where the sets of the chapter stand side by side, the clip of before goes behind them, so that a is a"""
    sets = [line.split('|')[0].split(' ', 2)[2].replace('(my pick)', '').strip() for line in lines if line.startswith('set ')]
    out, panes = [], []
    for line in lines + ['']:
        if line.startswith('pane '): panes.append(line); continue
        names = [pane.split('|')[0][5:].strip() for pane in panes]
        out += sorted(panes, key=lambda pane: pane.startswith('pane before')) if len(set(names) & set(sets)) > 1 else panes
        out, panes = out + [line], []
    return out[:-1]

def ordered(lines):
    """the whole fight first (the overview takes its pictures from the first step), then the levels at rest, a tab each"""
    starts = [i for i, line in enumerate(lines) if line.startswith('step ')] + [len(lines)]
    steps = [lines[a:b] for a, b in zip(starts, starts[1:])]
    for step in steps:
        if any('_arms_1' in line for line in step) and not any(line.startswith('tab ') for line in step):
            step[:] = [x for line in step for x in (['tab ' + line.split('|')[0][5:].strip() + '\n', line] if line.startswith('pane ') else [line])]
    if chapter not in ('tide', 'surf', 'rime', 'comet', 'element'): steps.sort(key=lambda step: not any('_fight_' in line for line in step))      # those: the fight shows an old clip, or the same end for every set
    return [line if line.endswith('\n') else line + '\n' for line in lines[:starts[0]] + sum(steps, [])]

for chapter in sys.argv[1:]:
    to = f'{S}/pad/{chapter}'; os.makedirs(to, exist_ok=True)
    out, group, step = [], [], 0
    names = {}                                             # set a <name> | ..: a pane called only a gets the set's name
    def flush():
        global group, step
        if not group: return
        count = max(Image.open(find(chapter, path)).width // W for _, path, _ in group)
        high = max(Image.open(find(chapter, path)).height for _, path, _ in group)
        for at, path, line in group:
            target = f'{to}/{step}_{re.sub(chr(47), "_", os.path.relpath(find(chapter, path), f"{S}/{chapter}")).replace(".._", "")}'
            wrap(find(chapter, path), target, count, high)
            line = re.sub(r' (cols|frames) \d+', '', line)
            out[at] = line.replace(path, f'{target} cols {COLS} frames {count}')
        group, step = [], step + 1
    for line in open(f'{S}/{chapter}/page.txt'):
        word = line.split(' ', 1)[0].strip()
        if word == 'set': names[line.split()[1]] = line.split('|')[0].split(' ', 2)[2].replace('(my pick)', '').strip()
        if word == 'pane' and line.split('|')[0][5:].strip() in names:
            line = f"pane {names[line.split('|')[0][5:].strip()]} |" + line.split('|', 1)[1]
        if word in ('step', 'tab', 'chapter'): flush()
        if word in ('cols', 'frames'): continue
        if word == 'pane': group.append((len(out), line.split('|')[1].split()[0], line))
        out.append(line)
    flush()
    if not any(line.startswith('cell ') for line in out):
        first = re.search(r'\| (\S+)', next(line for line in out if line.startswith('pane '))).group(1)
        rows = -(-int(re.search(r'frames (\d+)', next(line for line in out if line.startswith('pane '))).group(1)) // COLS)
        out.insert(1, f'cell {W},{Image.open(first).height // rows}\n')
    open(f'{to}/page.txt', 'w').writelines(lettered(ordered(out)))
    print(f'{to}/page.txt: {step} tabs')
