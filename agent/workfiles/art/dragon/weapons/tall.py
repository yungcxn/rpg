# tall.py: a view higher than the kit's 112 px, for what happens over their heads, and the game's ogre as a foe, 47 px high, 70 with its club up: what a cloud, a leap or a flight has to clear
# its own frames only: walk1 walk2 wind hit toss. a chapter with this view: HIGH = 150, c = High(h=HIGH), feet between y 100 and 138, page.txt cell 200,172
from arena import *
from PIL import Image
import stage as scenery
LETTER = {v: k for k, v in reversed(list(RGB.items())) if len(k) == 1}
@functools.lru_cache(maxsize=None)
def frames():
    im = Image.open(f'{ROOT}/assets/mobs/ogre.png').convert('RGBA'); return [Cell({(x - 39, y - 70): LETTER[im.getpixel((i * 96 + x, y))[:3]] for x in range(96) for y in range(96) if im.getpixel((i * 96 + x, y))[3]}) for i in range(5)]
class Ogre(Foe):
    """as arena.Foe with big=True; pose: None, or 'wind' 'hit' 'toss' held as long as it is set. TOP: the highest px of it over the ground"""
    TOP = 70; pose = None
    def __init__(s, c, x, y, dir='left', hp=14): super().__init__(c, x, y, True, dir, hp); s.high = 26; s.w = 17
    def cell(s): i = dict(wind=2, hit=3, toss=4).get(s.pose, s.steps // 9 % 2 if s.way is not None and not s.held_ and s.stunned <= 0 else 0); q = frames()[i]; return q.flip() if s.f < 0 else q
class High(Stage):
    def __init__(s, w=200, h=150, night=False, seed=5): super().__init__(w, 112, night, seed); s.sc = scenery.Scene(w, h, night or COAT == 'white', seed); s.high = h
