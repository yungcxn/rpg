# the cyborg's body levels 2 and 3 for the game: python3 agent/workfiles/art/cyborg/levels.py <px> <out>
# base_<level>.png: the drawn band of the sheet (sheet.txt) at that level, the same tiles, and
# base_<level>_burning.png: only what shines by itself; beside them the arms' and the change's pngs
# of levels/ (px bodies <arm> render <level>)
import glob
import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

px, out = sys.argv[1:]
HERE = "agent/workfiles/art/cyborg"
BLENDER = "agent/workfiles/blender"
TILE, ROW, WIDE = 16, 26, 96
os.makedirs(out, exist_ok=True)



def shots():
    for line in open(f"{HERE}/sheet.txt"):
        words = line.split()
        if not words or words[0].startswith("#"):
            continue
        shot, tx, ty, options = words[0], int(words[1]), int(words[2]), words[3:]
        assert ty == ROW, line
        # the first change's frames, the sheet has them no more
        if tx < WIDE:
            yield shot, tx, options


def band(level, tri, burning):
    own = f"{out}/{level}{'_burning' if burning else ''}"
    whole = Image.new("RGBA", (WIDE * TILE, 3 * TILE))
    for shot, tx, options in shots():
        if level == "3":
            options = [w.replace(".txt", "_3.txt") for w in options]
        if burning:
            # of the head only the lens of level 3
            options = options + ["burning", "s" if level == "3" else "."]
        grid = subprocess.run([px, "raster", tri, shot, *options], capture_output=True).stdout
        with open(f"{own}.txt", "wb") as f:
            f.write(grid)
        subprocess.run([px, "view", f"{own}.txt", f"{own}.png", "1"], check=True,
                       capture_output=True)
        whole.paste(Image.open(f"{own}.png").convert("RGBA"), (tx * TILE, 0))
    whole.save(f"{out}/base_{level}{'_burning' if burning else ''}.png")
    os.remove(f"{own}.txt")
    os.remove(f"{own}.png")


def draw(level):
    tri = f"{out}/{level}.tri"
    env = dict(os.environ, CYBORG_LEVEL=level)
    subprocess.run(["blender", "-b", "--factory-startup", "-P", f"{BLENDER}/export.py", "--",
                    f"{BLENDER}/cyborg/game.py", tri], env=env, check=True, capture_output=True)
    for burning in (False, True):
        band(level, tri, burning)
    os.remove(tri)


with ThreadPoolExecutor() as pool:
    list(pool.map(draw, ("2", "3")))
for drawn in glob.glob(f"{HERE}/levels/*.png"):
    shutil.copy(drawn, out)
