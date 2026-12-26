# the cyborg's body levels 2 and 3 for the game: python3 agent/workfiles/art/cyborg/levels.py <px> <out>
# base_<level>.png: the drawn band of the sheet (sheet.txt) at that level, the same tiles; beside it
# the arms' and the change's pngs of levels/ (px bodies <arm> render <level>)
import glob
import os
import shutil
import subprocess
import sys

from PIL import Image

px, out = sys.argv[1:]
HERE = "agent/workfiles/art/cyborg"
BLENDER = "agent/workfiles/blender"
TILE, ROW, WIDE = 16, 26, 96
os.makedirs(out, exist_ok=True)

for level in ("2", "3"):
    tri = f"{out}/{level}.tri"
    env = dict(os.environ, CYBORG_LEVEL=level)
    subprocess.run(["blender", "-b", "--factory-startup", "-P", f"{BLENDER}/export.py", "--",
                    f"{BLENDER}/cyborg/game.py", tri], env=env, check=True, capture_output=True)
    band = Image.new("RGBA", (WIDE * TILE, 3 * TILE))
    for line in open(f"{HERE}/sheet.txt"):
        words = line.split()
        if not words or words[0].startswith("#"):
            continue
        shot, tx, ty, options = words[0], int(words[1]), int(words[2]), words[3:]
        assert ty == ROW, line
        # the first change's frames, the sheet has them no more
        if tx >= WIDE:
            continue
        if level == "3":
            options = [w.replace(".txt", "_3.txt") for w in options]
        grid = subprocess.run([px, "raster", tri, shot, *options], capture_output=True).stdout
        with open(f"{out}/strip.txt", "wb") as f:
            f.write(grid)
        subprocess.run([px, "view", f"{out}/strip.txt", f"{out}/strip.png", "1"], check=True,
                       capture_output=True)
        band.paste(Image.open(f"{out}/strip.png").convert("RGBA"), (tx * TILE, 0))
    band.save(f"{out}/base_{level}.png")
    for name in (tri, f"{out}/strip.txt", f"{out}/strip.png"):
        os.remove(name)
for drawn in glob.glob(f"{HERE}/levels/*.png"):
    shutil.copy(drawn, out)
