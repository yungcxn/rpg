# export.py <name>: a mob's fight frames as assets/mobs/<name>.png, a row a facing (right, down, up), a last row for what flies or
# lies alone (a ground.py beside its film adds what it does to the ground); prints its line for src/game/art/mob/pack.zig
import sys, os
sys.dont_write_bytecode = True
OUT = '/home/can/Documents/rpg'; ROOT = os.environ.get('TREE', OUT); R = f'{OUT}/agent/workfiles/art/mobs'; n = sys.argv[1]
sys.path[:0] = [f'{R}/fights/{n}', f'{R}/fights', f'{R}/roster']; os.chdir(f'{R}/fights/{n}')
import draw
from show import Cell, RGB
from PIL import Image
F = draw.load()
if os.path.exists('ground.py'): import ground; F = {k: v for k, v in F.items() if k not in getattr(ground, 'LEFT', ('fx_stump',))} | ground.all_()
rows = [{}, {}, {}, {}]; glow = []
for k, v in F.items():
    if k.startswith('_'): continue
    many = v if isinstance(v, (list, tuple)) and v and all(isinstance(q, Cell) for q in v) else None
    if many: cells = [(f'{k}{i + 1}', q) for i, q in enumerate(many)]
    elif isinstance(v, Cell) and v.px: cells = [(k, v)]
    else: print('left out', k, type(v).__name__, file=sys.stderr); continue
    for name, q in cells:
        if name.startswith('fx'): r, pose = 3, name.removeprefix('fx_')
        elif name[-2:] in ('_r', '_d', '_u'): r, pose = 'rdu'.index(name[-1]), name[:-2]
        else: r, pose = 0, name
        rows[r][pose] = q
        if q.glow: glow.append(name)
poses = list(dict.fromkeys(p for r in rows[:3] for p in r)); loose = list(rows[3])
pts = [p for r in rows for q in r.values() for p in q.px]; x0, x1, y0, y1 = min(x for x, _ in pts), max(x for x, _ in pts), min(y for _, y in pts), max(y for _, y in pts)
w, h = -(-(x1 - x0 + 1) // 16), -(-(y1 - y0 + 1) // 16); feet = (-x0, -y0); cols = max(len(poses), len(loose))
im = Image.new('RGBA', (cols * w * 16, (4 if loose else 3) * h * 16))
for r, row in enumerate(rows):
    for pose, q in row.items():
        c = (loose if r == 3 else poses).index(pose)
        for (x, y), v in q.px.items(): im.putpixel((c * w * 16 + x + feet[0], r * h * 16 + y + feet[1]), RGB[v] + (255,))
os.makedirs(f'{ROOT}/assets/mobs', exist_ok=True); im.save(f'{ROOT}/assets/mobs/{n}.png', optimize=True)
z = lambda names: 'enum { ' + ', '.join(names) + ' }' if names else 'enum {}'
print(f"{n}|.{{ .w = {w}, .h = {h}, .feet = .{{ {feet[0]}, {feet[1]} }}, .Pose = {z(poses)}, .Loose = {z(loose)} }},")
if glow: print(n, 'glows:', *glow[:12], file=sys.stderr)
